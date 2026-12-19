import bpy, json, numpy as np, sys, math
from mathutils import Vector
args=json.load(open(sys.argv[sys.argv.index('--')+1]))
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=8; sc.cycles.use_denoising=False
sc.render.resolution_x,sc.render.resolution_y=args.get('res',[700,700])
w=bpy.data.worlds.new('w'); sc.world=w; w.color=(0.5,0.52,0.55)
for name,(verts,faces,col) in args['meshes'].items():
    me=bpy.data.meshes.new(name); me.from_pydata([(x,-z,y) for x,y,z in verts],[],faces); me.update()
    for p in me.polygons: p.use_smooth=True
    ob=bpy.data.objects.new(name,me); sc.collection.objects.link(ob)
    m=bpy.data.materials.new(name); m.use_nodes=True
    b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=0.6
    me.materials.append(m)
for e,(x,y,z) in enumerate([(3,-4,6),(-4,-3,3),(0,5,4)]):
    L=bpy.data.lights.new('l%d'%e,'SUN'); L.energy=[3,1.5,1.5][e]; o=bpy.data.objects.new('l%d'%e,L); o.location=(x,y,z); o.rotation_euler=(Vector((0,0,0))-Vector((x,y,z))).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(o)
cam=bpy.data.cameras.new('c'); cam.lens=args.get('lens',50); co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co
for i,(pos,tgt) in enumerate(args['views']):
    co.location=(pos[0],-pos[2],pos[1]); d=Vector((tgt[0],-tgt[2],tgt[1]))-co.location
    co.rotation_euler=d.to_track_quat('-Z','Y').to_euler()
    sc.render.filepath=args['out']+'_%d.png'%i; bpy.ops.render.render(write_still=True)
