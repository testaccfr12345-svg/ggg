import sys; sys.path.insert(0,'.'); import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
from man import *
s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=24; s.render.threads_mode='FIXED'; s.render.threads=2; s.cycles.use_denoising=True; s.cycles.max_bounces=3
for i,(k,h) in enumerate((('male',None),('cave2',None),('mc2',None),('mc',None),('male',(.72,.70,.66)))): man(k,h,at=((i-2)*-4.6,0,0),turn=0,hold='spear' if i in(0,4) else ('club' if i==1 else None))
def L(p,e,c,r):
    l=bpy.data.lights.new('l','AREA'); l.energy=e; l.color=c; l.size=r; o=bpy.data.objects.new('l',l); o.location=p; o.rotation_euler=(Vector((0,0,3))-Vector(p)).to_track_quat('-Z','Y').to_euler(); s.collection.objects.link(o)
L((-9,-13,9),2600,(1,.93,.85),5); L((12,-8,5),700,(.7,.82,1),6); w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.05,.07,.065,1)
c=bpy.data.cameras.new('c'); c.lens=70; o=bpy.data.objects.new('c',c); o.location=(0,-42,3.4); o.rotation_euler=(math.radians(90),0,0); s.collection.objects.link(o); s.camera=o
s.render.resolution_x,s.render.resolution_y=1300,480; s.view_settings.view_transform='AgX'; s.render.filepath=A+'t1.png'; bpy.ops.render.render(write_still=True); print('done')
