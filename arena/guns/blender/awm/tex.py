"""uv, mirror, notch, normals -> out/full.blend"""
from kit import *
import time; T0=time.time()
bpy.ops.wm.open_mainfile(filepath='out/parts.blend'); ob=bpy.data.objects; nb=ob['NOTCH']
P=[o for o in ob if o.name!='NOTCH']
for o in P:
    o.data.materials.update() if hasattr(o.data.materials,'update') else 0
for o in bpy.context.selected_objects: o.select_set(False)
for o in P: o.select_set(True); [o.data.uv_layers.remove(u) for u in list(o.data.uv_layers)]; o.data.uv_layers.new(name='UV')
bpy.context.view_layer.objects.active=P[0]
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(58),island_margin=.002,area_weight=0,correct_aspect=True,scale_to_bounds=False)
bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
# what the player sees big (back half) gets more pixels, the barrel and the inside less
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(margin=.004,rotate=True,scale=True,shape_method='CONCAVE' if len(P)<3 else 'AABB'); bpy.ops.object.mode_set(mode='OBJECT')
# mirror the halves; their pictures lie one tile to the right while baking
for o in P:
    if o.name[0]!='S': continue
    mod(o,'MIRROR',use_axis=(True,False,False),use_clip=True,merge_threshold=.02,offset_u=1.0)
# the bolt handle notch, only on the right side of the stock
st=ob['S_Stock']; uv=st.data.uv_layers[0]; n0=len(st.data.polygons)
c=[p for p in st.data.polygons if p.area>60 and abs(p.normal.x)>.99][0]; ref=np.array([uv.data[l].uv for l in c.loop_indices]); rc=ref.mean(0); 
if not nb.data.uv_layers: nb.data.uv_layers.new(name='UV')
for p in nb.data.polygons:
    a=p.normal; u=Vector((0,1,0)) if abs(a.x)>.5 or abs(a.z)>.5 else Vector((1,0,0)); w=a.cross(u)
    for l in p.loop_indices:
        q=nb.data.vertices[nb.data.loops[l].vertex_index].co; nb.data.uv_layers[0].data[l].uv=(rc[0]+q.dot(u)*2e-5,rc[1]+q.dot(w)*2e-5)
nb.data.materials.clear(); nb.data.materials.append(st.data.materials[0])
mod(st,'BOOLEAN',operation='DIFFERENCE',solver='EXACT',object=nb); ob.remove(nb)
G=dict(Stock=['S_Stock'],Metal=['A_Metal','S_Metal'],Scope=['A_Scope','S_Scope'],Lens=['S_Lens'],Bolt=['A_Bolt','S_Bolt'],Magazine=['S_Magazine'],Trigger=['S_Trigger'])
tot=0
for g,l in G.items():
    act(ob[l[0]])
    for n in l: ob[n].select_set(True)
    if len(l)>1: bpy.ops.object.join()
    o=bpy.context.object; o.name=o.data.name=g; mod(o,'TRIANGULATE',quad_method='BEAUTY',ngon_method='BEAUTY'); act(o); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(42)); mod(o,'WEIGHTED_NORMAL',keep_sharp=True,weight=60,mode='FACE_AREA_WITH_ANGLE'); tot+=tris(o); print(g,tris(o),len(o.data.materials),end=' | ')
print('\nTOTAL',tot,round(time.time()-T0,1)); bpy.ops.wm.save_as_mainfile(filepath='/tmp/claude-0/s/616169558719/scratchpad/awm/out/full.blend')
