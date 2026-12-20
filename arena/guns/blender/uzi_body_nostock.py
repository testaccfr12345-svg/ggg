import bpy, json, pickle, math
import numpy as np
d=json.load(open('up6.json'))
comps=pickle.load(open('comps.pkl','rb'))
REMOVE={12,13,34}
drop=set()
for i,(n,mn,mx,ts) in enumerate(comps):
    if i in REMOVE: drop.update(ts)
def num(v): return v if all(isinstance(x,(int,float)) for x in v) else None
V={k:num(v) for k,v in d['V'].items()}; N={k:num(v) for k,v in d['N'].items()}
verts=[];vidx={};faces=[];loopn=[]
def b(p): return (-p[0], p[2], p[1])   # Roblox (x,y,z) -> Blender (-x, z, y)
kept=0
for fi,fc in enumerate(d['F']):
    if fi in drop: continue
    vs=fc[:3]; ns=fc[3:6]
    if any(V[v] is None for v in vs): continue
    f=[]
    for v in vs:
        if v not in vidx: vidx[v]=len(verts); verts.append(b(V[v]))
        f.append(vidx[v])
    faces.append(f); loopn += [b(N[n]) if N.get(n) else (0,0,1) for n in ns]; kept+=1
bpy.ops.wm.read_factory_settings(use_empty=True)
me=bpy.data.meshes.new('UziBody'); me.from_pydata(verts,[],faces); me.update()
# keep the original shading: custom split normals from the source mesh
nl=[]
for poly in me.polygons:
    for li in poly.loop_indices: nl.append(loopn[li])
me.normals_split_custom_set([tuple(n) for n in nl])
ob=bpy.data.objects.new('UziBody',me); bpy.context.collection.objects.link(ob)
P=np.array(verts); print('kept faces',kept,'of',len(d['F']),'verts',len(verts))
print('blender bbox',P.min(0).round(3),P.max(0).round(3))
json.dump({'min':P.min(0).tolist(),'max':P.max(0).tolist()},open('up6_new_bbox.json','w'))
bpy.context.view_layer.objects.active=ob; ob.select_set(True)
bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY', center='BOUNDS')
bpy.ops.export_scene.fbx(filepath='UziBody.fbx', use_selection=True, apply_unit_scale=True, global_scale=1.0,
    object_types={'MESH'}, mesh_smooth_type='OFF', add_leaf_bones=False, bake_anim=False, path_mode='STRIP')
print('exported')
