import sys; sys.path.insert(0,'.'); import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
from man import *
s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=int(sys.argv[2]) if len(sys.argv)>2 else 32; s.render.threads_mode='FIXED'; s.render.threads=2; s.cycles.use_denoising=True; s.cycles.max_bounces=3; s.render.film_transparent=True
v=s.view_layers[0]
for n in('fire','gold','flint'): v.lightgroups.add(name=n)
up=lambda x,z=0: Matrix.Translation((1.5+x,-1.0+z,-.62))
A1={'Right Arm':(28,0,6),'Left Arm':(6,0,-5),'Head':(-4,0,0)}
def hold(o,x,y,z):
    pass
C=[ # kind, hair, skin, x, depth, turn, hat, face, stick, scale
 ('male',(.80,.78,.73),(.78,.55,.41),0,17.2,0,None,None,'spear',1.0),
 ('cave2',(.10,.09,.085),None,3.55,14.6,16,None,'cave2_face','club',1.05),
 ('male',(.33,.17,.09),(.72,.50,.37),-3.55,14.6,-16,None,'male_face','spear',1.0),
 ('male',(.07,.06,.055),(.62,.43,.31),6.5,11.4,28,'mc','cave2_face','spear',1.04),
 ('cave2',(.50,.48,.45),(.80,.58,.43),-6.5,11.4,-28,'mc2','male_face','club',1.04)]
for k,h,sk,x,d,t,hat,fc,st,sc in C:
    man(k,h,skin=sk,pose=A1,at=(-x,0,d-17.2) if False else (-x,0,-(17.2-d)),turn=-t,hat=hat,face=fc,scale=sc)
    # stick stands upright on the ground beside him, in front of his right hand
    o=stick(st); r=math.radians(-t); off=Vector((1.72*math.cos(r)+1.05*math.sin(r)*-1,0,-1.72*math.sin(r)*1-1.05*math.cos(r))); L_={'spear':2.75,'club':1.9}[st]; w=Matrix.Translation((-x+off.x*sc,L_*sc*(1.12 if st=='spear' else .98),-(17.2-d)+off.z*sc))@Matrix.Rotation(math.radians(4),4,'Z')@Matrix.Scale(sc*(1.12 if st=='spear' else 1.02),4)
    if st=='club': w=w@Matrix.Rotation(math.pi,4,'X')
    o.matrix_world=R2B@w
g=bpy.data.materials.new('g'); g.use_nodes=True; g.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.10,.075,.05,1); g.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.95
bpy.ops.mesh.primitive_plane_add(size=80,location=(0,0,0)); bpy.context.object.data.materials.append(g)
def Lt(n,p,e,c,r,grp):
    l=bpy.data.lights.new(n,'POINT'); l.energy=e; l.color=c; l.shadow_soft_size=r; o=bpy.data.objects.new(n,l); o.location=p; o.lightgroup=grp; s.collection.objects.link(o)
# Blender: camera on -Y. The men stand around y = 0 (elder) to y = -6
Lt('f1',(.25,-5.2,1.25),900,(1,.47,.17),.45,'fire'); Lt('f2',(-.6,-4.4,.7),260,(1,.40,.12),.3,'fire')
l=bpy.data.lights.new('g1','AREA'); l.energy=5200; l.color=(1,.66,.24); l.size=5; o=bpy.data.objects.new('g1',l); o.location=(0,7,9.5); o.rotation_euler=(Vector((0,-4,2.5))-Vector((0,7,9.5))).to_track_quat('-Z','Y').to_euler(); o.lightgroup='gold'; s.collection.objects.link(o)
Lt('k1',(-3.2,-8.5,1.4),420,(.8,.9,1),.08,'flint')
c=bpy.data.cameras.new('c'); c.sensor_width=36; c.lens=36*1400/1642; o=bpy.data.objects.new('c',c); o.location=(0,-17.2,2.6); o.rotation_euler=(math.radians(90),0,0); c.shift_y=(640-379.5)/1642; s.collection.objects.link(o); s.camera=o
s.render.resolution_x,s.render.resolution_y=1092,504
im=s.render.image_settings; im.media_type='MULTI_LAYER_IMAGE'; im.file_format='OPEN_EXR_MULTILAYER'; s.render.filepath=A+sys.argv[1]; bpy.ops.render.render(write_still=True); print('done')
