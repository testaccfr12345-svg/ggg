# server logo, sunset lake with the real Teton mountains: sunset.py <px> <samples> <out.png> [threads]   (free CC0 trees, grass, rocks, textures from Poly Haven)
import sys,os; TR_='/tmp/claude-0/s/616169558719/scratchpad/leg/tribe'; PH='/tmp/claude-0/s/616169558719/scratchpad/ph/'; sys.path.insert(0,TR_); os.chdir(TR_)
import bpy,random,json,math,re,numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
from cast import *
from mathutils import noise as mn
from pathlib import Path
from PIL import Image,ImageDraw
PX,SPP,OUT=int(sys.argv[1]),int(sys.argv[2]),sys.argv[3]; HERE=Path('/home/user/ggg/the-horizon/design/discord/logo'); TMP='/tmp/claude-0/s/616169558719/scratchpad/logo/'
s=bpy.context.scene; rnd=random.Random(11)
CAM=-40.; FW=11.7; CZ=5.05                                 # camera distance, picture width in studs where he stands, camera height
MW,MY=.62,.075                                              # logo shape: width and top in the picture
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

# ---- look
MK=11.0; MO=-60; HAZE='a8788a'; HZE=.62                      # mountain size (units per km), shift, colour of the air
SKY=((.40,'ffcf86'),(.50,'ffb35c'),(.60,'f28a43'),(.72,'a4576a'),(.84,'3d3b69'),(1.,'121d3d')); CLOUD='ffb27a'; AMB=('5f86cc',.50); EXP=0.
SUN=((.80,.50,-.24),5.2,(1,.60,.30),.012); RIM=((-.55,-.80,-.30),2.4,(1,.62,.32),.03)

def mixc(t,a,b,f,mode='MIX'):
    x=t.nodes.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type=mode
    for i,v in((6,a),(7,b),(0,f)):
        if isinstance(v,(tuple,float,int)): x.inputs[i].default_value=v
        else: t.links.new(v,x.inputs[i])
    return x.outputs[2]
def hazed(m,frac,col,e=1.):                                # air between us and the far things (frac = 0..1 or a socket)
    t=m.node_tree; o=[q for q in t.nodes if q.type=='OUTPUT_MATERIAL' and q.is_active_output][0]; src=o.inputs[0].links[0].from_socket; ms=t.nodes.new('ShaderNodeMixShader'); em=t.nodes.new('ShaderNodeEmission'); em.inputs[0].default_value=col; em.inputs[1].default_value=e
    if isinstance(frac,float): ms.inputs[0].default_value=frac
    else: t.links.new(frac,ms.inputs[0])
    t.links.new(src,ms.inputs[1]); t.links.new(em.outputs[0],ms.inputs[2]); t.links.new(ms.outputs[0],o.inputs[0])
# ---- mountains: real height data of the Teton range, seen over the lake
Q=np.load(TMP+'dem.npz'); H=Q['h'].astype(float); px,py,mp=float(Q['px']),float(Q['py']),float(Q['m']); K=MK/1000.; WATER=-5.2
r0,r1,c0,c1=int(py-520),int(py+520),int(px-170),int(px+640); st_=2; R=H[r0:r1:st_,c0:c1:st_]; nr,nc=R.shape; gy,gx=np.gradient(R,mp*st_); slope=np.hypot(gx,gy)
rr,cc=np.meshgrid(np.arange(r0,r1,st_),np.arange(c0,c1,st_),indexing='ij'); X=-(rr-py-MO)*mp*K; Y=300-(cc-px)*mp*K; Z=WATER-.6+(R-2060)*K*1.18
me=bpy.data.meshes.new('mt'); me.vertices.add(nr*nc); me.vertices.foreach_set('co',np.stack([X,Y,Z],-1).astype('f4').ravel()); a=np.arange(nr*nc).reshape(nr,nc); q=np.stack([a[:-1,:-1],a[:-1,1:],a[1:,1:],a[1:,:-1]],-1).reshape(-1,4); me.loops.add(q.size); me.polygons.add(len(q)); me.loops.foreach_set('vertex_index',q.ravel().astype('i4')); me.polygons.foreach_set('loop_start',np.arange(0,q.size,4,dtype='i4')); me.update(calc_edges=True); me.validate(); me.flip_normals() if me.polygons[0].normal.z<0 else None
from scipy.ndimage import gaussian_filter as gf
rg=np.random.default_rng(3); nz=gf(rg.standard_normal(R.shape),1.2); nz/=nz.std(); n2=gf(rg.standard_normal(R.shape),5); n2/=n2.std()
snow=np.clip((R-2780+130*n2)/420,0,1)*np.clip((1.28-slope+.16*nz)/.30,0,1); wood=np.clip((2760-R+90*n2)/160,0,1)*np.clip((1.15-slope)/.3,0,1)
for n_,v_ in(('snow',snow),('wood',wood)): at_=me.attributes.new(n_,'FLOAT','POINT'); at_.data.foreach_set('value',v_.astype('f4').ravel())
me.shade_smooth(); mo=bpy.data.objects.new('mt',me); s.collection.objects.link(mo)
m=bpy.data.materials.new('mt'); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=.9; b.inputs['Specular IOR Level'].default_value=.1; ge=t.nodes.new('ShaderNodeNewGeometry'); no=t.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=.9; no.inputs['Detail'].default_value=9; t.links.new(ge.outputs['Position'],no.inputs[0]); at1,at2=[t.nodes.new('ShaderNodeAttribute') for _ in 'ab']; at1.attribute_name='snow'; at2.attribute_name='wood'
rk_=mixc(t,(.060,.050,.052,1),(.20,.165,.15,1),no.outputs[0]); t.links.new(mixc(t,mixc(t,rk_,(.018,.032,.018,1),at2.outputs['Fac']),(.86,.88,.93,1),at1.outputs['Fac']),b.inputs['Base Color']); bu=t.nodes.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=.8; bu.inputs['Distance'].default_value=.8; t.links.new(no.outputs[0],bu.inputs['Height']); t.links.new(bu.outputs[0],b.inputs['Normal'])
sz=t.nodes.new('ShaderNodeSeparateXYZ'); t.links.new(ge.outputs['Position'],sz.inputs[0]); mr=t.nodes.new('ShaderNodeMapRange'); [setattr(mr.inputs[i],'default_value',v) for i,v in((1,WATER),(2,WATER+22),(3,.80),(4,.16))]; t.links.new(sz.outputs[2],mr.inputs[0]); hazed(m,mr.outputs[0],hexl(HAZE),HZE); me.materials.append(m)
# ---- lake
wm=bpy.data.materials.new('water'); wm.use_nodes=True; t=wm.node_tree; b=t.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(.008,.045,.075,1); b.inputs['Roughness'].default_value=.03; b.inputs['IOR'].default_value=1.33; b.inputs['Specular IOR Level'].default_value=.9
ge=t.nodes.new('ShaderNodeNewGeometry'); mp_=t.nodes.new('ShaderNodeMapping'); mp_.inputs['Scale'].default_value=(.35,.9,1); no=t.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=1.; no.inputs['Detail'].default_value=4; t.links.new(ge.outputs['Position'],mp_.inputs[0]); t.links.new(mp_.outputs[0],no.inputs[0]); bu=t.nodes.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=.055; bu.inputs['Distance'].default_value=.5; t.links.new(no.outputs[0],bu.inputs['Height']); t.links.new(bu.outputs[0],b.inputs['Normal'])
bpy.ops.mesh.primitive_plane_add(size=1,location=(0,190,WATER)); o=bpy.context.object; o.scale=(700,360,1); o.data.materials.append(wm)
# ---- the grassy hill he stands on
def ground_z(x,y):
    r=math.hypot(x*.50,(y+1.)*.62); h=-.050*max(0,r-1.7)**2.0+.13*mn.noise(Vector((x*.42,y*.42,0)))*sm(1.2,3,r); return max(h,-12)
gm,t,b,x=texmat('grassfloor','leafy_grass',(.26,.32,.10)); grid('ground',130,130,lambda u,v:(lambda y:(lambda X:(Vector((X,y,ground_z(X,y))),(X*.3,y*.3)))((u-.5)*FW*1.6*(y-CAM)/-CAM))(-16+40*v),gm)
fir=load('fir_sapling_medium','_[abc]_LOD1'); fir0=load('fir_sapling_medium','_[abc]_LOD0'); g1=load('grass_medium_01','_(mid|tall)_[abc]_LOD0'); g2=load('grass_medium_02','_[cde]'); rk=load('rock_moss_set_01','.*rock0.'); bo=load('boulder_01','_LOD0'); f2=load('flower_empodium','_[abc]_LOD0')
def lift(L,k):
    for m_ in {m_ for e in L for m_ in e[0].materials if m_ and m_.use_nodes}:
        t=m_.node_tree
        for b in [n for n in t.nodes if n.type=='BSDF_PRINCIPLED']:
            i=b.inputs['Base Color']
            if i.links: src=i.links[0].from_socket; t.links.new(mixc(t,src,(*k,1),1.,'MULTIPLY'),i)
lift(g1+g2,(4.6,4.3,1.3)); lift(fir+fir0,(.9,1.15,.8))
def tree(X,y,z,hs,L): e=rnd.choice(L); inst(e,Vector((X,y,z-.2)),hs/(high(e)-low(e)),name='tree')
for _ in range(900):                                        # forest on the far shore
    y=rnd.uniform(182,205); X=rnd.uniform(-.6,.6)*FW*(y-CAM)/-CAM; tree(X,y,WATER,rnd.uniform(2.2,4.2),fir)
for side in(-1,1):                                          # two points of land with firs, left and right
    for _ in range(46):
        c=rnd.uniform(.27,.62); y=rnd.uniform(34,60); hh=(.05+.30*(c-.27))*FW*(y-CAM)/-CAM*rnd.uniform(.75,1.1); tree(side*c*FW*(y-CAM)/-CAM,y,WATER,hh,fir0)
    for fx,y,h in((.43,9,.30),(.50,7,.42),(.57,9,.46)): w_=FW*(y-CAM)/-CAM; X=side*fx*w_*rnd.uniform(.97,1.03); tree(X,y,ground_z(X,y)-.2,h*w_,fir0)
def scatter(L,n,sc,y0,y1,keep,name):
    c=0
    while c<n:
        y=rnd.uniform(y0,y1); X=rnd.uniform(-.56,.56)*FW*(y-CAM)/-CAM
        if not keep(X,y): continue
        e=rnd.choice(L); inst(e,Vector((X,y,ground_z(X,y)-.05)),sc*rnd.uniform(.65,1.3),tilt=rnd.uniform(-.15,.15),name=name); c+=1
near=lambda x,y: math.hypot(x,y+.2)
scatter(g1,5200,1.9,-9,7,lambda x,y: near(x,y)>1.0 or rnd.random()<.2,'grass'); scatter(g1+g2,900,3.0,-9,6,lambda x,y: near(x,y)>2.2,'grass'); scatter(f2,46,2.6,-8,3,lambda x,y: near(x,y)>1.8,'flower')
def rock(e,x,y,h,rz,sink=.2): inst(e,Vector((x,y,ground_z(x,y)-h*sink)),h/(high(e)-low(e)),rz,name='rock')
rock(bo[0],-3.7,.6,1.25,.6); rock(bo[0],4.3,-.8,1.0,2.4); [rock(rk[i%len(rk)],x,y,h,i*1.3) for i,(x,y,h) in enumerate(((-2.6,-1.4,.5),(3.1,-1.9,.45),(-4.9,-2.2,.7),(5.4,.8,.8)))]
# ---- the elder with the real face of the game, his hand on the spear in the ground
fa=Image.open(TR_+'/../avatar/tex/male_face.png').convert('RGBA'); el=Image.open(TR_+'/tmp/face_elder.png').convert('RGBA').resize(fa.size,Image.LANCZOS); h_=fa.size[1]; band=(0,int(h_*.415),fa.size[0],int(h_*.505)); fa.alpha_composite(el.crop(band),(0,band[1])); fa.save(TR_+'/tmp/face_logo.png')
G=mats(); st=game_stick('spear',1.20); [o.data.transform(Matrix.Diagonal((1.25,1,1.25,1))) for o in st]
HAIR={'white':(.83,.815,.78),'brown':(.20,.115,.065)}[os.environ.get('HAIR','white')]
def fur_only(G,put,hm,out):                                 # normal game hair: only the fur on the shoulders stays, no extra hair or beard pieces
    def p2(o,l,ow,part):
        if part=='head': bpy.data.objects.remove(o); return None
        return put(o,Matrix.Translation((0,-.045,.075))@l,ow,part)      # a little lower and back: nothing pokes through the beard
    elder_extra(G,p2,hm,out)
import cast as cast_; cast_.hairmat=lambda n,rgb,*a: hair(n,rgb,.74)      # smooth hair like in the game
C=figure(G,'elder','male',(0,.02,0),-4,1.07,(.76,.53,.39),'logo',HAIR,[('male_hat',(1,1,1),(0,0,0))],pose={'Left Arm':(38,5,-13),'Right Arm':(6,0,4),'Head':(-7,1,0),'Left Leg':(5,0,-2),'Right Leg':(-4,0,2)},hand='Left Arm',stickobjs=st,tilt=1.5,band='fur',headsc=1.0,extra=fur_only)
for o in st: o.matrix_world=Matrix.Translation((0,0,-.35))@o.matrix_world
bpy.context.view_layer.update()
# ---- sunset sky: warm at the horizon, deep and calm at the top where the logo sits
sk=bpy.data.materials.new('sky'); sk.use_nodes=True; t=sk.node_tree; t.nodes.clear(); ou=t.nodes.new('ShaderNodeOutputMaterial'); e_=t.nodes.new('ShaderNodeEmission'); t.links.new(e_.outputs[0],ou.inputs[0]); tc=t.nodes.new('ShaderNodeUVMap'); se=t.nodes.new('ShaderNodeSeparateXYZ'); t.links.new(tc.outputs[0],se.inputs[0]); rp=t.nodes.new('ShaderNodeValToRGB'); t.links.new(se.outputs[1],rp.inputs[0]); q=rp.color_ramp.elements; q[0].position=.40; q[0].color=hexl(SKY[0][1]); q[1].position=1.; q[1].color=hexl(SKY[-1][1])
for p_,c_ in SKY[1:-1]: z_=q.new(p_); z_.color=hexl(c_)
mp_=t.nodes.new('ShaderNodeMapping'); mp_.inputs['Scale'].default_value=(2.2,11,1); mp_.inputs['Rotation'].default_value=(0,0,.10); no=t.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=1.7; no.inputs['Detail'].default_value=8; no.inputs['Roughness'].default_value=.62; no.inputs['Distortion'].default_value=.5; t.links.new(tc.outputs[0],mp_.inputs[0]); t.links.new(mp_.outputs[0],no.inputs[0]); mr=t.nodes.new('ShaderNodeMapRange'); [setattr(mr.inputs[i],'default_value',v) for i,v in((1,.50),(2,.78),(3,0.),(4,.62))]; t.links.new(no.outputs[0],mr.inputs[0]); hg=t.nodes.new('ShaderNodeMapRange'); [setattr(hg.inputs[i],'default_value',v) for i,v in((1,.60),(2,.84),(3,1.),(4,.12))]; t.links.new(se.outputs[1],hg.inputs[0]); mu=t.nodes.new('ShaderNodeMath'); mu.operation='MULTIPLY'; t.links.new(mr.outputs[0],mu.inputs[0]); t.links.new(hg.outputs[0],mu.inputs[1]); t.links.new(mixc(t,rp.outputs[0],hexl(CLOUD),mu.outputs[0]),e_.inputs[0])
me=bpy.data.meshes.new('sky'); co=((-.6,1.),(1.6,1.),(1.6,-.9),(-.6,-.9)); me.from_pydata([at(x,y,470) for x,y in co],[],[(0,1,2,3)]); l=me.uv_layers.new(name='u'); [setattr(l.data[i],'uv',(x,1-y)) for i,(x,y) in enumerate(co)]; me.materials.append(sk); o=bpy.data.objects.new('sky',me); s.collection.objects.link(o); [setattr(o,a,False) for a in('visible_diffuse','visible_shadow','visible_transmission')]
w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=hexl(AMB[0]); w.node_tree.nodes['Background'].inputs[1].default_value=AMB[1]
def sun(d,e,c,a): l=bpy.data.lights.new('sun','SUN'); l.energy=e; l.color=c; l.angle=a; o=bpy.data.objects.new('sun',l); o.rotation_euler=Vector(d).to_track_quat('-Z','Y').to_euler(); s.collection.objects.link(o)
sun(*SUN); sun(*RIM)
col=bpy.data.collections.new('elder'); s.collection.children.link(col)
for k_ in('body','arm','head','stick','fur'):
    for o in C[k_]: col.objects.link(o)
def area(p,to,e,c,size): l=bpy.data.lights.new('a','AREA'); l.energy=e; l.color=c; l.size=size; o=bpy.data.objects.new('a',l); o.location=p; o.rotation_euler=(Vector(to)-Vector(p)).to_track_quat('-Z','Y').to_euler(); s.collection.objects.link(o); o.light_linking.receiver_collection=col
area((-5.5,-11,7.5),(0,0,3.8),900,(1,.82,.62),1.6); area((5.5,5,8),(0,0,4.2),1000,(1,.62,.32),1.4)
c=bpy.data.cameras.new('c'); c.sensor_width=36; c.lens=36*-CAM/FW; c.clip_end=900; o=bpy.data.objects.new('c',c); o.location=(0,CAM,CZ); o.rotation_euler=(math.pi/2,0,0); s.collection.objects.link(o); s.camera=o
s.render.engine='CYCLES'; s.cycles.samples=SPP; s.cycles.use_denoising=True; s.cycles.max_bounces=5; s.cycles.transparent_max_bounces=12; s.cycles.sample_clamp_indirect=4; s.render.threads_mode='FIXED'; s.render.threads=int(sys.argv[4]) if len(sys.argv)>4 else 4; s.render.resolution_x=s.render.resolution_y=PX; s.view_settings.view_transform='Standard'; s.view_settings.exposure=EXP
if os.environ.get('CLOSE'):                                 # close look at the head
    for o in list(s.objects):
        if o.name.startswith(('tree','grass','flower','rock')): bpy.data.objects.remove(o)
    h=C['_head']; a_=float(os.environ['CLOSE']); cam=s.camera; cam.location=(h.x+11*math.sin(a_),h.y-11*math.cos(a_),h.z+.2); cam.rotation_euler=(math.pi/2,0,a_); cam.data.lens=110
s.render.image_settings.file_format='PNG'; s.render.filepath=OUT[:-4]+'_raw.png'; bpy.ops.render.render(write_still=True); print('OK',flush=True)
