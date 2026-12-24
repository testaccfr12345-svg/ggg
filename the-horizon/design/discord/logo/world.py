# server logo, nature world: world.py <px> <samples> <out.png> [threads]   (free CC0 trees, grass, rocks, textures from Poly Haven)
import sys,os; TR_='/tmp/claude-0/s/616169558719/scratchpad/leg/tribe'; PH='/tmp/claude-0/s/616169558719/scratchpad/ph/'; sys.path.insert(0,TR_); os.chdir(TR_)
import bpy,random,json,math,re,numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
from cast import *
from mathutils import noise as mn
from pathlib import Path
from PIL import Image,ImageDraw
PX,SPP,OUT=int(sys.argv[1]),int(sys.argv[2]),sys.argv[3]; HERE=Path('/home/user/ggg/the-horizon/design/discord/logo'); TMP='/tmp/claude-0/s/616169558719/scratchpad/logo/'
s=bpy.context.scene; rnd=random.Random(11)
CAM=-40.; FW=12.4; CZ=4.85                                 # camera distance, picture width in studs where he stands, camera height
MW,MY=.92,.085                                              # logo shape: width and top in the picture
def at(fx,fy,y): w=FW*(y-CAM)/-CAM; return Vector(((fx-.5)*w,y,CZ+(.5-fy)*w))
def fr(p): w=FW*(p.y-CAM)/-CAM; return p.x/w+.5,.5-(p.z-CZ)/w
sm=lambda a,b,x: (lambda t:t*t*(3-2*t))(min(1,max(0,(x-a)/(b-a))))
hexl=lambda h: (*lin(tuple(int(h[i:i+2],16)/255 for i in(0,2,4))),1)
# ---- free models
def load(a,want):
    with bpy.data.libraries.load(PH+a+'/'+a+'.blend',link=False) as (f,t): t.objects=[n for n in f.objects if re.fullmatch(a+want,n)]
    r=[]
    for i in bpy.data.images:
        if i.library is None and i.filepath and not os.path.exists(bpy.path.abspath(i.filepath)):
            q=PH+a+'/textures/'+os.path.basename(i.filepath.replace('\\','/'))
            if os.path.exists(q): i.filepath=q; i.reload()
    for o in t.objects:
        if o and o.type=='MESH': r.append((o.data,Matrix.LocRotScale(Vector(),o.rotation_euler,o.scale),o.dimensions.copy(),o))
    print(a,[(o.name,tuple(round(v,2) for v in d),len(me.polygons)) for me,_,d,o in r],flush=True); return r
def low(e): return min((e[1]@Vector(c)).z for c in e[3].bound_box)
def high(e): return max((e[1]@Vector(c)).z for c in e[3].bound_box)
def inst(e,p,sc,rz=None,tilt=0,name='i'):
    o=bpy.data.objects.new(name,e[0])
    o.matrix_world=Matrix.Translation(p)@Matrix.Rotation(rnd.random()*6.283 if rz is None else rz,4,'Z')@Matrix.Rotation(tilt,4,'X')@Matrix.Scale(sc,4)@Matrix.Translation((0,0,-low(e)))@e[1]; s.collection.objects.link(o); return o
def imgnode(t,p,nc=False):
    i=bpy.data.images.load(p,check_existing=True); i.colorspace_settings.name='Non-Color' if nc else 'sRGB'; n=t.nodes.new('ShaderNodeTexImage'); n.image=i; return n
def grid(name,nu,nv,f,mat_):
    v=[];q=[];uvs=[]
    for j in range(nv):
        for i in range(nu): p,u=f(i/(nu-1),j/(nv-1)); v.append(p); uvs.append(u)
    for j in range(nv-1):
        for i in range(nu-1): a=j*nu+i; q.append((a,a+1,a+nu+1,a+nu))
    me=bpy.data.meshes.new(name); me.from_pydata(v,[],q); l=me.uv_layers.new(name='u'); idx=np.array(q).ravel(); l.data.foreach_set('uv',np.array(uvs,np.float32)[idx].ravel()); me.materials.append(mat_); me.shade_smooth(); o=bpy.data.objects.new(name,me); s.collection.objects.link(o); return o
def texmat(name,tex,mul,rough=.9,nor=1.,tint=None):
    m=bpy.data.materials.new(name); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=rough; b.inputs['Specular IOR Level'].default_value=.2
    c=imgnode(t,PH+'tex/%s_diff.jpg'%tex); x=t.nodes.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type='MULTIPLY'; x.inputs[0].default_value=1; x.inputs[7].default_value=(*mul,1); t.links.new(c.outputs[0],x.inputs[6]); t.links.new(x.outputs[2],b.inputs['Base Color'])
    import glob; g=glob.glob(PH+'tex/%s_nor.*'%tex)
    if g: q=imgnode(t,g[0],True); w=t.nodes.new('ShaderNodeNormalMap'); w.inputs[0].default_value=nor; t.links.new(q.outputs[0],w.inputs[1]); t.links.new(w.outputs[0],b.inputs['Normal'])
    return m,t,b,x
# ---- mountain: the snow is the exact shape from the logo, painted through the camera
P=json.load(open(HERE/'mountain.json')); N=4096; k=N*4//4; im=Image.new('L',(N*2,N*2),0); ImageDraw.Draw(im).polygon([((.5+(x-.5)*MW)*N*2,(MY+y*MW)*N*2) for x,y in P],fill=255); im.resize((N,N),Image.BOX).save(TMP+'mask.png')
cr=[(.5+(x-.5)*MW,MY+y*MW) for x,y in P[:7]]; sl=(cr[0][0]-cr[1][0],cr[0][1]-cr[1][1]); sr=(cr[6][0]-cr[5][0],cr[6][1]-cr[5][1]); cr=[(cr[0][0]+sl[0]*.9,cr[0][1]+sl[1]*.9)]+cr+[(cr[6][0]+sr[0]*.9,cr[6][1]+sr[1]*.9)]
def top(x):
    for a,b in zip(cr,cr[1:]):
        if a[0]<=x<=b[0]: return a[1]+(b[1]-a[1])*(x-a[0])/(b[0]-a[0])
    return 1.
xs=sorted(set([c[0] for c in cr]+list(np.linspace(cr[0][0],cr[-1][0],460)))); NU=len(xs)
def ridged(p,o=5):
    a=1.;r=0.;w=1.
    for _ in range(o): n=1-abs(mn.noise(p)); n=n*n*w; w=min(1,max(0,n*1.6)); r+=n*a; a*=.5; p=p*2.03+Vector((7.1,3.3,1.7))
    return r
def mt(u,v):
    x=xs[round(u*(NU-1))]; a=top(x); b=.74; y=a+(b-a)*v**1.15; d=y-a; q=Vector((x*4.2+ .9*mn.noise(Vector((x*3,y*3,2))),y*2.6,.4)); r=ridged(q); e=sm(0,.035,d); dep=170-d*150-(r-.9)*20*e; p=at(x,y,dep); return p,(x*3.0,-y*3.0)
m,t,b,x=texmat('mount','aerial_rocks_02',(.42,.47,.55),nor=1.3)
wn=t.nodes.new('ShaderNodeTexCoord'); mk=imgnode(t,TMP+'mask.png',True); mk.extension='CLIP'; t.links.new(wn.outputs['Window'],mk.inputs[0]); sn=imgnode(t,PH+'tex/snow_field_aerial_diff.jpg'); hs=t.nodes.new('ShaderNodeMix'); hs.data_type='RGBA'; hs.inputs[0].default_value=.93; hs.inputs[7].default_value=(1,1,1,1); t.links.new(sn.outputs[0],hs.inputs[6]); mx=t.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; t.links.new(mk.outputs[0],mx.inputs[0]); t.links.new(x.outputs[2],mx.inputs[6]); t.links.new(hs.outputs[2],mx.inputs[7]); t.links.new(mx.outputs[2],b.inputs['Base Color'])
em=t.nodes.new('ShaderNodeMath'); em.operation='MULTIPLY'; em.inputs[1].default_value=.50; t.links.new(mk.outputs[0],em.inputs[0]); b.inputs['Emission Color'].default_value=(.93,.97,1,1); t.links.new(em.outputs[0],b.inputs['Emission Strength'])
ms=t.nodes.new('ShaderNodeMixShader'); ez=t.nodes.new('ShaderNodeEmission'); ez.inputs[0].default_value=hexl('7fa9bd'); ez.inputs[1].default_value=.62; ge=t.nodes.new('ShaderNodeSeparateXYZ'); t.links.new(wn.outputs['Window'],ge.inputs[0]); mr=t.nodes.new('ShaderNodeMapRange'); [setattr(mr.inputs[i],'default_value',v) for i,v in((1,.70),(2,.36),(3,.04),(4,.62))]; t.links.new(ge.outputs[1],mr.inputs[0]); t.links.new(mr.outputs[0],ms.inputs[0]); t.links.new(b.outputs[0],ms.inputs[1]); t.links.new(ez.outputs[0],ms.inputs[2]); t.links.new(ms.outputs[0],[q for q in t.nodes if q.type=='OUTPUT_MATERIAL'][0].inputs[0])
grid('mountain',NU,230,mt,m)
# ---- ground: the hill he stands on, then the forest floor up to the mountain
def ground_z(x,y):
    r=math.hypot(x*.62,(y+1.5)*.55); hill=-.0-.085*max(0,r-1.4)**1.75+.10*mn.noise(Vector((x*.5,y*.5,0)))*sm(1.2,3,r); far=at(.5,.80+(.62-.80)*sm(9,100,y)+.045*mn.noise(Vector((x*.16,y*.07,4)))*sm(120,12,y),y).z
    return max(hill,far) if y>4 else max(hill,-9)
gm,t,b,x=texmat('grassfloor','leafy_grass',(.40,.60,.20)); grid('ground',150,170,lambda u,v:(lambda y:(lambda X:(Vector((X,y,ground_z(X,y))),(X*.22,y*.22)))((u-.5)*FW*1.5*(y-CAM)/-CAM))(-22+150*v**1.8),gm)
# ---- plants and rocks
fir=load('fir_sapling_medium','_[abc]_LOD1'); fir0=load('fir_sapling_medium','_[abc]_LOD0'); g1=load('grass_medium_01','_(large|mid|tall)_[abc]_LOD1'); g2=load('grass_medium_02','_[cde]'); rk=load('rock_moss_set_01','.*rock0.'); 
def lift(L,k):                                             # greener and brighter plants
    for m_ in {m_ for e in L for m_ in e[0].materials if m_ and m_.use_nodes}:
        t=m_.node_tree
        for b in [n for n in t.nodes if n.type=='BSDF_PRINCIPLED']:
            i=b.inputs['Base Color']
            if i.links: src=i.links[0].from_socket; x=t.nodes.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type='MULTIPLY'; x.inputs[0].default_value=1; x.inputs[7].default_value=(*k,1); t.links.new(src,x.inputs[6]); t.links.new(x.outputs[2],i)
lift(g1+g2,(3.6,4.6,1.5)); lift(fir+fir0,(1.25,1.75,1.15)); bo=load('boulder_01','_LOD0'); fl=load('dandelion_01','_[ab]_LOD1'); f2=load('flower_empodium','_[abc]_LOD0')
def tree(fx,y,hf):
    X=at(fx,.5,y).x; e=rnd.choice(fir0 if hf>.2 else fir); H=high(e)-low(e); inst(e,Vector((X,y,ground_z(X,y)-.3)),hf*FW*(y-CAM)/-CAM/H,name='tree')
for _ in range(520):                                       # forest: thick, small and far in the middle, tall at the sides
    fx=rnd.uniform(-.06,1.06); y=rnd.uniform(46,100); tree(fx,y,rnd.uniform(.06,.095)+.03*sm(.2,.5,abs(fx-.5)))
for _ in range(230):
    c=rnd.uniform(-.56,.56); y=rnd.uniform(15,46); tree(.5+c,y,rnd.uniform(.10,.135)+.10*sm(.16,.5,abs(c)))
for _ in range(70): fx=rnd.uniform(-.06,1.06); tree(fx,rnd.uniform(9,13),rnd.uniform(.025,.07))
for fx,y,h in((.0,13,.40),(.085,15,.33),(.165,17,.255),(1.0,13,.39),(.92,15,.32),(.84,17,.245)): tree(fx,y,h)
def scatter(L,n,sc,y0,y1,keep,name):
    c=0
    while c<n:
        y=rnd.uniform(y0,y1); X=rnd.uniform(-.56,.56)*FW*(y-CAM)/-CAM
        if not keep(X,y): continue
        e=rnd.choice(L); inst(e,Vector((X,y,ground_z(X,y)-.04)),sc*rnd.uniform(.7,1.25),tilt=rnd.uniform(-.12,.12),name=name); c+=1
near=lambda x,y: math.hypot(x,y+.2)
scatter(g1*2+g2,1500,2.6,3,12,lambda x,y: True,'grass'); scatter(g1*2+g2,1900,1.35,-9,6,lambda x,y: near(x,y)>.9 or rnd.random()<.25,'grass'); scatter(fl,60,3.0,-8,3,lambda x,y: near(x,y)>1.8,'flower'); scatter(f2,70,3.0,-8,3,lambda x,y: near(x,y)>1.8,'flower')
def rock(e,x,y,h,rz,sink=.18): H=high(e)-low(e); inst(e,Vector((x,y,ground_z(x,y)-h*sink)),h/H,rz,name='rock')
rock(bo[0],-4.1,1.0,1.55,.6); rock(bo[0],4.6,-.6,1.15,2.4); [rock(rk[i%len(rk)],x,y,h,i*1.3) for i,(x,y,h) in enumerate(((-2.9,-1.6,.55),(3.2,-2.2,.5),(-5.2,-2.4,.8),(2.6,1.8,.6),(-1.9,-3.4,.32),(5.6,1.5,.9)))]
# ---- the elder, his hand on the stone spear, the spear in the ground
G=mats(); st=game_stick('spear',1.17); [o.data.transform(Matrix.Diagonal((1.45,1,1.45,1))) for o in st]; C=figure(G,'elder','male',(0,.02,0),-6,1.07,(.76,.53,.39),'elder',(.96,.95,.92),[('male_hat',(1.10,1.06,1.08),(0,0,0))],pose={'Left Arm':(40,4,-13),'Right Arm':(6,0,5),'Head':(-3,1,0),'Left Leg':(5,0,-3),'Right Leg':(-5,0,3)},hand='Left Arm',stickobjs=st,tilt=1.5,band='fur',headsc=1.14,extra=elder_extra)
for o in st: o.matrix_world=Matrix.Translation((0,0,-.35))@o.matrix_world
fo=C['_foot']; dirt=mat('dirt',(.10,.07,.045),(.22,.16,.10),.95,(3,3,3),.8,0.); [rockobj('clod',(fo.x+.26*math.cos(a),fo.y+.26*math.sin(a),.02),(.13,.12,.10),i,dirt,2) for i,a in enumerate((.2,1.2,2.3,3.3,4.3,5.4))]
# ---- sky and light
bpy.context.view_layer.update()
sk=bpy.data.materials.new('sky'); sk.use_nodes=True; t=sk.node_tree; t.nodes.clear(); ou=t.nodes.new('ShaderNodeOutputMaterial'); e_=t.nodes.new('ShaderNodeEmission'); t.links.new(e_.outputs[0],ou.inputs[0]); tc=t.nodes.new('ShaderNodeTexCoord'); se=t.nodes.new('ShaderNodeSeparateXYZ'); t.links.new(tc.outputs['Window'],se.inputs[0]); rp=t.nodes.new('ShaderNodeValToRGB'); t.links.new(se.outputs[1],rp.inputs[0]); t.links.new(rp.outputs[0],e_.inputs[0]); q=rp.color_ramp.elements; q[0].position=.50; q[0].color=hexl('ffd9a0'); q[1].position=1.; q[1].color=hexl('0f4f8c'); c_=q.new(.66); c_.color=hexl('63b0d6'); c_=q.new(.84); c_.color=hexl('2478b5')
me=bpy.data.meshes.new('sky'); me.from_pydata([at(x,y,260) for x,y in((-.3,-.3),(1.3,-.3),(1.3,1.3),(-.3,1.3))],[],[(0,1,2,3)]); me.materials.append(sk); o=bpy.data.objects.new('sky',me); s.collection.objects.link(o); [setattr(o,a,False) for a in('visible_diffuse','visible_glossy','visible_shadow','visible_transmission')]
w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; t=w.node_tree; en=t.nodes.new('ShaderNodeTexEnvironment'); en.image=bpy.data.images.load(PH+'hdr/snow_field_2_puresky.hdr'); t.links.new(en.outputs[0],t.nodes['Background'].inputs[0]); t.nodes['Background'].inputs[1].default_value=.55
def sun(d,e,c,a): l=bpy.data.lights.new('sun','SUN'); l.energy=e; l.color=c; l.angle=a; o=bpy.data.objects.new('sun',l); o.rotation_euler=Vector(d).to_track_quat('-Z','Y').to_euler(); s.collection.objects.link(o)
sun((.80,.62,-.62),4.6,(1,.86,.66),.012)
c=bpy.data.cameras.new('c'); c.sensor_width=36; c.lens=36*-CAM/FW; c.clip_end=600; o=bpy.data.objects.new('c',c); o.location=(0,CAM,CZ); o.rotation_euler=(math.pi/2,0,0); s.collection.objects.link(o); s.camera=o
s.render.engine='CYCLES'; s.cycles.samples=SPP; s.cycles.use_denoising=True; s.cycles.max_bounces=5; s.cycles.transparent_max_bounces=12; s.cycles.sample_clamp_indirect=4; s.render.threads_mode='FIXED'; s.render.threads=int(sys.argv[4]) if len(sys.argv)>4 else 4; s.render.resolution_x=s.render.resolution_y=PX; s.view_settings.view_transform='Standard'
s.render.image_settings.file_format='PNG'; s.render.filepath=OUT; bpy.ops.render.render(write_still=True); 
from PIL import ImageEnhance,ImageFilter
im=Image.open(OUT).convert('RGB'); im=ImageEnhance.Color(im).enhance(1.12); im=ImageEnhance.Contrast(im).enhance(1.05); im=im.filter(ImageFilter.UnsharpMask(PX/1000,60,2)); im.save(OUT); print('OK',flush=True)
