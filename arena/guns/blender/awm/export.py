from kit import *
import json
SC=0.00287   # stud per mm: same scale as the AKM in the hand (880 mm = 2.52 studs)
bpy.ops.wm.open_mainfile(filepath='out/game.blend'); R=[]
for o in bpy.data.objects:
    act(o); o.data.transform(Matrix.Scale(SC,4)); v=np.array([x.co for x in o.data.vertices]); lo,hi=v.min(0),v.max(0); c=(lo+hi)/2; o.data.transform(Matrix.Translation(Vector(-c))); o.location=(0,0,0)
    s=hi-lo; R.append(dict(part=o.name,size=[round(float(x),5) for x in(s[0],s[2],s[1])],pos=[round(float(x),5) for x in(-c[0],c[2],c[1])],triangles=tris(o),uv=len(o.data.uv_layers)))
for o in bpy.data.objects: o.select_set(True)
bpy.ops.export_scene.fbx(filepath='/tmp/claude-0/s/616169558719/scratchpad/awm/out/AWM.fbx',use_selection=True,object_types={'MESH'},mesh_smooth_type='FACE',add_leaf_bones=False,bake_anim=False,use_tspace=False)
json.dump(dict(gun='AWM',note='origin = bore axis at the trigger, front = -Z, up = +Y, right = +X (Roblox); pos = middle of each part, sizes in studs; textures AWM_C/N/R/M, one set for all parts',parts=R),open('out/install.json','w'),indent=1)
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.fbx(filepath='/tmp/claude-0/s/616169558719/scratchpad/awm/out/AWM.fbx')
for r in R:
    o=bpy.data.objects[r['part']]; d=o.dimensions; w=r['size']; e=max(abs(d[0]-w[0]),abs(d[1]-w[2]),abs(d[2]-w[1])); print(r['part'],r['size'],r['pos'],r['triangles'],'back:',round(e,5),tris(o),'uv',len(o.data.uv_layers))
