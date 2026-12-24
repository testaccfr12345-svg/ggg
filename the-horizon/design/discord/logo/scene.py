# server logo in Blender: scene.py <A|B|C> <px> <samples> <out.png>
import sys; sys.path.insert(0,'/tmp/claude-0/s/616169558719/scratchpad/leg/avatar'); import bpy,random,json,math
bpy.ops.wm.read_factory_settings(use_empty=True)
from man import *
from mathutils.geometry import delaunay_2d_cdt
from pathlib import Path
V,PX,SPP,OUT=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),sys.argv[4]; HERE=Path(__file__).parent
s=bpy.context.scene; rnd=random.Random(5)
CAM=-20.; FW=5.0; CZ=4.45                                   # camera depth, frame width in studs at y = 0, height of the middle
def at(fx,fy,y): w=FW*(y-CAM)/-CAM; return Vector(((fx-.5)*w,y,CZ+(.5-fy)*w))      # place in the picture (0..1, from the top) at depth y
srgb=lambda h: lin(tuple(int(h[i:i+2],16)/255 for i in(0,2,4)))
LOOK={'A':dict(sky=('3fa0ae','123c4a','050d13'),haze='2a6f7d',rock=('27343b','3d4e55'),key=(1,.60,.30),rim=(.45,.85,1),moon=(.80,.93,1)),
      'B':dict(sky=('ffb347','d9571c','3a0f0a'),haze='e8782c',rock=('2a1714','4a2a20'),key=(1,.74,.52),rim=(1,.55,.20),moon=(1,.95,.88)),
      'C':dict(sky=('4a2410','1c0d07','050303'),haze='3a1a0a',rock=('1d1a1b','38302e'),key=(1,.72,.42),rim=(1,.48,.16),moon=(1,.97,.93))}[V]
MW,MY={'A':(.90,.115),'B':(.90,.115),'C':(.90,.13)}[V]       # width and top of the logo shape in the picture
def nodes(m): m.use_nodes=True; return m.node_tree
def emis(name,c,e=1.):
    m=bpy.data.materials.new(name); t=nodes(m); t.nodes.clear(); o=t.nodes.new('ShaderNodeOutputMaterial'); n=t.nodes.new('ShaderNodeEmission'); n.inputs[0].default_value=(*c,1); n.inputs[1].default_value=e; t.links.new(n.outputs[0],o.inputs[0]); return m,n
def obj(name,v,f,mats,mi=None):
    me=bpy.data.meshes.new(name); me.from_pydata(v,[],f); [me.materials.append(m) for m in mats]
    if mi: me.polygons.foreach_set('material_index',mi)
    o=bpy.data.objects.new(name,me); s.collection.objects.link(o); return o
# sky: soft glow behind the peak
m,n=emis('sky',(1,1,1)); t=m.node_tree; g=t.nodes.new('ShaderNodeNewGeometry'); d=t.nodes.new('ShaderNodeVectorMath'); d.operation='DISTANCE'; c=at(.5,.52,40); d.inputs[1].default_value=c; t.links.new(g.outputs['Position'],d.inputs[0]); mr=t.nodes.new('ShaderNodeMapRange'); mr.inputs[2].default_value=FW*3*.62; t.links.new(d.outputs['Value'],mr.inputs[0]); r=t.nodes.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; e[0].color=(*srgb(LOOK['sky'][0]),1); e[1].color=(*srgb(LOOK['sky'][2]),1); q=e.new(.42); q.color=(*srgb(LOOK['sky'][1]),1); r.color_ramp.interpolation='EASE'; t.links.new(mr.outputs[0],r.inputs[0]); t.links.new(r.outputs[0],n.inputs[0])
o=obj('sky',[at(x,y,40) for x,y in((-.2,-.2),(1.2,-.2),(1.2,1.2),(-.2,1.2))],[(0,1,2,3)],[m]); o.visible_diffuse=o.visible_glossy=False
# mountain: low poly rock, the snow on the ridge is exactly the shape from the logo
P=[Vector(p) for p in json.load(open(HERE/'mountain.json'))]; F=lambda p: Vector((.5+(p[0]-.5)*MW,MY+p[1]*MW))
crest=[F(P[i]) for i in(0,1,2,3,4,5,6)]; sl=(crest[0]-crest[1]); sr=(crest[6]-crest[5]); L_=crest[0]+sl*.6; R_=crest[6]+sr*.6; BOT=1.08
def top(x):
    c=[L_,*crest,R_]
    for a,b in zip(c,c[1:]):
        if a.x<=x<=b.x: return a.y+(b.y-a.y)*(x-a.x)/(b.x-a.x)
    return L_.y if x<L_.x else R_.y
pts=[]; edges=[]
def chain(ps,close,step):
    out=[]
    for a,b in zip(ps,ps[1:]+([ps[0]] if close else [])):
        k=max(1,round((b-a).length/step)); out+=[a+(b-a)*i/k for i in range(k)]
    if not close: out.append(ps[-1])
    i0=len(pts); pts.extend(out); n=len(out); edges.extend((i0+i,i0+(i+1)%n) for i in range(n if close else n-1)); return i0,n
mark=[F(p) for p in P]; chain(mark,True,.075); chain([crest[0],L_,Vector((L_.x,BOT)),Vector((R_.x,BOT)),R_,crest[6]],False,.12)
import itertools
fix=list(pts)
for _ in range(6000):
    p=Vector((rnd.uniform(L_.x,R_.x),rnd.uniform(MY,BOT)))
    if p.y>top(p.x)+.02 and all((p-q).length>(.062 if p.y<.62 else .10) for q in pts): pts.append(p)
vv,_,ff,*_r=delaunay_2d_cdt(pts,edges,[],0,1e-6)
def inside(p,poly):
    c=False
    for a,b in zip(poly,poly[1:]+poly[:1]):
        if (a.y>p.y)!=(b.y>p.y) and p.x<(b.x-a.x)*(p.y-a.y)/(b.y-a.y)+a.x: c=not c
    return c
pk=crest[3]; W3=[]
for p in vv:
    dn=max(0,p.y-top(p.x)); mid=max(0,.30-abs(p.x-pk.x)-.0)*1.0; y=15-dn*9-mid*(2.2 if p.y>pk.y+.05 else .6)+rnd.uniform(-.50,.50)*(1 if dn>.004 else .3); W3.append(at(p.x,p.y,y))
tri=[f for f in ff if (lambda c:c.y>top(c.x)-1e-5)(sum((vv[i] for i in f),Vector((0,0)))/len(f))]; mi=[1 if inside(sum((vv[i] for i in f),Vector((0,0)))/len(f),mark) else 0 for f in tri]
rock=plain('rock',(.2,.2,.2),.85); t=rock.node_tree; b=t.nodes['Principled BSDF']; g=t.nodes.new('ShaderNodeNewGeometry'); no=t.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=1.6; no.inputs['Detail'].default_value=8; x=t.nodes.new('ShaderNodeMix'); x.data_type='RGBA'; x.inputs[6].default_value=(*srgb(LOOK['rock'][0]),1); x.inputs[7].default_value=(*srgb(LOOK['rock'][1]),1); t.links.new(g.outputs['Position'],no.inputs[0]); t.links.new(no.outputs[0],x.inputs[0]); t.links.new(x.outputs[2],b.inputs['Base Color'])
bu=t.nodes.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=.35; bu.inputs['Distance'].default_value=.12; t.links.new(no.outputs[0],bu.inputs['Height']); t.links.new(bu.outputs[0],b.inputs['Normal'])
sz=t.nodes.new('ShaderNodeSeparateXYZ'); t.links.new(g.outputs['Position'],sz.inputs[0]); h=t.nodes.new('ShaderNodeMapRange'); h.inputs[1].default_value=at(0,.50,12).z; h.inputs[2].default_value=at(0,.92,9).z; h.inputs[4].default_value=.75; t.links.new(sz.outputs[2],h.inputs[0]); em=t.nodes.new('ShaderNodeEmission'); em.inputs[0].default_value=(*srgb(LOOK['haze']),1); em.inputs[1].default_value=.55; ms=t.nodes.new('ShaderNodeMixShader'); t.links.new(h.outputs[0],ms.inputs[0]); t.links.new(b.outputs[0],ms.inputs[1]); t.links.new(em.outputs[0],ms.inputs[2]); t.links.new(ms.outputs[0],[q for q in t.nodes if q.type=='OUTPUT_MATERIAL'][0].inputs[0])
snow=plain('snow',(.97,.98,1),.6); b=snow.node_tree.nodes['Principled BSDF']; b.inputs['Emission Color'].default_value=(1,1,1,1); b.inputs['Emission Strength'].default_value=.42
obj('mountain',W3,tri,[rock,snow],mi)
# lights
def light(kind,p,to,e,c,size):
    l=bpy.data.lights.new('l',kind); l.energy=e; l.color=c
    if kind=='AREA': l.size=size
    elif kind=='SUN': l.angle=size
    else: l.shadow_soft_size=size
    o=bpy.data.objects.new('l',l); o.location=p; o.rotation_euler=(Vector(to)-Vector(p)).to_track_quat('-Z','Y').to_euler(); s.collection.objects.link(o); return o
man_col=bpy.data.collections.new('man'); mt_col=bpy.data.collections.new('mt'); s.collection.children.link(man_col); s.collection.children.link(mt_col); mt_col.objects.link(bpy.data.objects['mountain'])
def only(o,col): o.light_linking.receiver_collection=col
only(light('SUN',(-14,-10,26),(0,14,8),3.2,LOOK['moon'],.05),mt_col); only(light('SUN',(18,-16,10),(0,14,6),.9,LOOK['rim'],.2),mt_col)
w=bpy.data.worlds.new('w'); s.world=w; t=nodes(w); t.nodes['Background'].inputs[0].default_value=(*srgb(LOOK['sky'][1]),1); t.nodes['Background'].inputs[1].default_value=.35
G=[]
def item(kind,M_,sc=1.): o=stick(kind); o.matrix_world=R2B@M_@Matrix.Scale(sc,4); G.append(o); return o
TR=Matrix.Translation; RT=lambda a,ax:Matrix.Rotation(math.radians(a),4,ax)
if V in 'AB':
    Z=1.24; DY=-1.62                                        # him bigger and lower: the head sits under the peak
    pose={'Right Arm':(48,0,10),'Left Arm':(4,0,-5),'Head':(-4,-4,0)} if V=='A' else {'Right Arm':(4,0,5),'Left Arm':(48,0,-10),'Head':(-4,4,0)}
    G+=man('male',pose=pose,at=(-.07,DY,0),turn=(-20 if V=='A' else 20),scale=Z)
    if V=='A': item('spear',TR((1.83,2.16,-2.1))@RT(3,'Z'),1.42)
    else: item('club',TR((-1.74,2.74,-2.1))@RT(-7,'Z')@RT(180,'X'),.96)
    d=1 if V=='A' else -1                                   # warm fire from the weapon side, cold / sunset rims from behind
    light('AREA',((-4.0 if V=='A' else 1.6)*d,-7.2,4.6),(0,0,4.3),(820 if V=='A' else 560),LOOK['key'],1.2); light('AREA',(3.0*d,2.8,6.6),(0,0,4.4),1300,LOOK['rim'],1.1); light('AREA',(-2.2*d,3.6,7.4),(0,.4,5.0),420,LOOK['rim'],.9); light('AREA',((3.5 if V=='A' else -3.5)*d,-9,5),(0,0,4.5),110,LOOK['rim'],3)
else:
    item('spear',TR((-.02,2.90,-.35))@RT(46,'Z'),1.42); item('club',TR((.10,3.02,.35))@RT(-46,'Z')@RT(180,'X'),1.10)
    light('AREA',(-4.4,-5.5,6.4),(0,0,3.6),900,LOOK['key'],1.0); light('AREA',(3.2,3.0,6.4),(0,0,3.4),1500,LOOK['rim'],1.1); light('AREA',(-3.4,3.4,2.2),(0,0,3.4),700,LOOK['rim'],1.1)
for o in G:
    for c in list(o.users_collection): c.objects.unlink(o)
    man_col.objects.link(o)
for o in s.objects:
    if o.type=='LIGHT' and o.data.type=='AREA': only(o,man_col)
em,_=emis('ember',(1,.42,.10),9.)                             # sparks
for i in range(26 if V!='C' else 18):
    p=at(rnd.uniform(.04,.96),rnd.uniform(.42,1.),rnd.uniform(-3,6)); bpy.ops.mesh.primitive_ico_sphere_add(radius=rnd.uniform(.008,.022),location=p); bpy.context.object.data.materials.append(em); bpy.context.object.visible_diffuse=False
c=bpy.data.cameras.new('c'); c.sensor_width=36; c.lens=36*-CAM/FW; c.clip_end=200; o=bpy.data.objects.new('c',c); o.location=(0,CAM,CZ); o.rotation_euler=(math.pi/2,0,0); s.collection.objects.link(o); s.camera=o
s.render.engine='CYCLES'; s.cycles.samples=SPP; s.cycles.use_denoising=True; s.cycles.max_bounces=4; s.render.threads_mode='FIXED'; s.render.threads=int(sys.argv[5]) if len(sys.argv)>5 else 4; s.render.resolution_x=s.render.resolution_y=PX; s.view_settings.view_transform='Standard'
s.render.image_settings.file_format='PNG'; s.render.filepath=OUT; bpy.ops.render.render(write_still=True); print('OK',V)

from PIL import Image,ImageFilter
import numpy as np
im=np.asarray(Image.open(OUT).convert('RGB'),np.float32)/255; n=im.shape[0]; y=np.linspace(0,1,n)[:,None,None]; x=np.linspace(-1,1,n)[None,:,None]
im=im*(1-.62*np.clip((y-.66)/.34,0,1)**1.5)                 # the bottom falls into shadow, the face stays the brightest
br=np.clip(im-.72,0,1); g=np.asarray(Image.fromarray((br*255).astype('uint8')).filter(ImageFilter.GaussianBlur(n*.018)),np.float32)/255; im=np.clip(im+g*.55,0,1)      # small glow on snow and sparks
Image.fromarray((im*255).round().astype('uint8')).save(OUT)
