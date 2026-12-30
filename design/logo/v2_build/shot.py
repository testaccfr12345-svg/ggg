import bpy,math,sys,numpy as np
D='/tmp/claude-0/s/349205597810/scratchpad/ns/';sys.path.insert(0,D)
from mathutils import Vector as V,Matrix as MX
import glyphs as GL
mode,px,spp,roll,thick,out=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),float(sys.argv[4]),float(sys.argv[5]),sys.argv[6]
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.fbx(filepath=D+'spear.fbx');s=bpy.context.scene
L,sx,W=GL.word();FW=W/.86;X0=-W/2;zz=lambda f:(.5-f)*FW
sp=[o for o in bpy.data.objects if o.type=='MESH'];k=FW*1.02/1.5396
M=MX.Translation((X0+sx,-.20,zz(.045)-.8253*k))@MX.Rotation(math.radians(roll),4,'Z')@MX.Diagonal((k*thick,k*thick,k,1))
for o in sp:o.matrix_world=M@o.matrix_world
n=420;a=(np.arange(n)/(n-1)-.5)*1.1;X,Y=np.meshgrid(a,a);rs=np.random.default_rng(3);h=np.zeros((n,n))
for o in range(6):
    g=6*2**o;c=rs.standard_normal((g+3,g+3));u=np.linspace(0,g,n);i=u.astype(int);f=u-i;f=f*f*(3-2*f);i1=i+1
    r=lambda A:A[i][:,i]*(1-f)[:,None]*(1-f)+A[i1][:,i]*f[:,None]*(1-f)+A[i][:,i1]*(1-f)[:,None]*f+A[i1][:,i1]*f[:,None]*f
    h+=r(c)*.55**o
h=h/h.std()*.055;co=np.stack([X*FW,.30-h,-Y*FW],-1).reshape(-1,3);q=np.arange(n*n).reshape(n,n);F=np.stack([q[:-1,:-1],q[1:,:-1],q[1:,1:],q[:-1,1:]],-1).reshape(-1,4)
me=bpy.data.meshes.new('w');me.from_pydata(co.tolist(),[],F.tolist());me.shade_smooth();wall=bpy.data.objects.new('w',me);s.collection.objects.link(wall);m=bpy.data.materials.new('w');m.use_nodes=True;m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.22,.10,.04,1);m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.9;me.materials.append(m)
def light(p,to,e,c,z):
    l=bpy.data.lights.new('l','AREA');l.energy=e;l.color=c;l.size=z;o=bpy.data.objects.new('l',l);o.location=p;o.rotation_euler=(V(to)-V(p)).to_track_quat('-Z','Y').to_euler();s.collection.objects.link(o)
light((-3.1,-4.6,-1.7),(.1,0,.1),800,(1,.62,.36),.34);light((3.8,-7,1.5),(0,0,0),40,(1,.70,.50),3.)
w=bpy.data.worlds.new('w');s.world=w;w.use_nodes=True;b=w.node_tree.nodes['Background'].inputs;b[0].default_value=(.10,.07,.06,1);b[1].default_value=.10
c=bpy.data.cameras.new('c');c.sensor_width=36;c.lens=36*26/FW;o=bpy.data.objects.new('c',c);o.location=(0,-26,0);o.rotation_euler=(math.pi/2,0,0);s.collection.objects.link(o);s.camera=o
r=s.render;r.engine='CYCLES';s.cycles.samples=spp;s.cycles.use_denoising=True;s.cycles.max_bounces=5;s.cycles.sample_clamp_indirect=4;r.resolution_x=r.resolution_y=px
if mode=='spear':
    wall.visible_camera=False;r.film_transparent=True;s.view_settings.view_transform='AgX';s.view_settings.look='AgX - Medium High Contrast';r.image_settings.file_format='PNG';r.image_settings.color_mode='RGBA'
else:
    s.view_settings.view_transform='Raw';r.image_settings.file_format='PNG';r.image_settings.color_mode='RGB';r.image_settings.color_depth='16'
    for o in sp:
        o.visible_camera=False
        if mode=='bare':o.hide_render=True
r.filepath=out;bpy.ops.render.render(write_still=True);print('FW',FW,'px/unit',px/FW,'k',k)
