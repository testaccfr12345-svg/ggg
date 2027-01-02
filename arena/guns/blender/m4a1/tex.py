from kit import *
import time; T0=time.time()
bpy.ops.wm.open_mainfile(filepath='out/parts.blend'); ob=bpy.data.objects; P=list(ob)
for o in P:
    act(o)
    for i in reversed(range(len(o.material_slots))):
        if not o.material_slots[i].material: o.active_material_index=i; bpy.ops.object.material_slot_remove()
    for u in list(o.data.uv_layers): o.data.uv_layers.remove(u)
    o.data.uv_layers.new(name='UV')
act(P[0]); [o.select_set(True) for o in P]
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60),island_margin=.0015,area_weight=0,correct_aspect=True,scale_to_bounds=False)
bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
import bmesh
# hidden or tiny things get fewer pixels
for o in P:
    k={'Handguard':.8,'IronSights':.8,'Laser':.9,'Muzzle':.8}.get(o.name[2:],1)
    if k!=1:
        a=np.empty(len(o.data.uv_layers[0].data)*2,np.float32); o.data.uv_layers[0].data.foreach_get('uv',a); o.data.uv_layers[0].data.foreach_set('uv',a*k)
FRONT={'Handguard','Barrel','Muzzle','Foregrip','RedDot','Glass','Dot'}
for grp in([o for o in P if o.name[2:] not in FRONT],[o for o in P if o.name[2:] in FRONT]):
    act(grp[0]); [o.select_set(True) for o in grp]; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(margin=.003,rotate=True,scale=True,shape_method='AABB'); bpy.ops.object.mode_set(mode='OBJECT')
for o in P:
    if o.name[0]=='S': mod(o,'MIRROR',use_axis=(True,False,False),use_clip=True,merge_threshold=.02,offset_u=1.0)
tot=0
for g in sorted({o.name[2:] for o in P}):
    l=[ob[p+g] for p in('A_','S_') if ob.get(p+g)]; act(l[0]); [x.select_set(True) for x in l]
    if len(l)>1: bpy.ops.object.join()
    o=bpy.context.object; o.name=o.data.name=g; mod(o,'TRIANGULATE',quad_method='BEAUTY',ngon_method='BEAUTY'); act(o); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40)); mod(o,'WEIGHTED_NORMAL',keep_sharp=True,weight=60,mode='FACE_AREA_WITH_ANGLE'); tot+=tris(o); print(g,tris(o),end=' | ')
print('\nTOTAL',tot,round(time.time()-T0,1)); bpy.ops.wm.save_as_mainfile(filepath='/tmp/claude-0/s/616169558719/scratchpad/m4/out/full.blend')
