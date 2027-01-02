from kit import *
import json
SC=.94/272.75      # the tip stays where the knife moves expect it: 0.94 stud from the middle of the handle
bpy.ops.wm.open_mainfile(filepath='out/game.blend'); P=list(bpy.data.objects); act(P[0]); [o.select_set(True) for o in P]; bpy.ops.object.join(); o=bpy.context.object; o.name=o.data.name='Knife'
o.data.transform(Matrix.Scale(SC,4)@Matrix.Rotation(-math.pi/2,4,'X'))      # tip -Y -> +Z (Roblox +Y), spine +Z -> +Y (Roblox +Z)
v=np.array([x.co for x in o.data.vertices]); lo,hi=v.min(0),v.max(0); c=(lo+hi)/2; print('tip',hi[2],'spine side',hi[1],'edge side',lo[1])
o.data.transform(Matrix.Translation(Vector(-c))); s=hi-lo; rb=lambda y,z,x=0:[x,round(-y*SC,4),round(z*SC,4)]
bpy.ops.export_scene.fbx(filepath='/tmp/claude-0/s/616169558719/scratchpad/knife/out/M_KnifeTac.fbx',use_selection=True,object_types={'MESH'},mesh_smooth_type='FACE',add_leaf_bones=False,bake_anim=False)
g=json.load(open('/tmp/claude-0/s/616169558719/scratchpad/m1/build/show/knife/grip.json')); g.update(file='M_KnifeTac.fbx',triangles=tris(o),mm_to_stud=round(SC,6),size=[round(float(q),5) for q in(s[0],s[2],s[1])],length=round(float(s[2]),4),part_offset=[0,round(float(c[2]),5),round(float(c[1]),5)],points=dict(tip=rb(-272.75,1.9),heel_of_the_edge=rb(-87.7,-18.1),middle_of_the_edge=rb(-180,-18.0),guard_front=rb(-70.4,0),guard_back=rb(-64.6,0),handle_end=rb(65.2,0)))
g['surface']=dict(ColorMap='Knife_C.png',NormalMap='Knife_N.png',RoughnessMap='Knife_R.png',MetalnessMap='Knife_M.png'); json.dump(g,open('out/grip.json','w'),indent=1); print(g['size'],g['part_offset'],g['points'],tris(o))
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.fbx(filepath='/tmp/claude-0/s/616169558719/scratchpad/knife/out/M_KnifeTac.fbx'); q=bpy.data.objects['Knife']; print('back',[round(x,4) for x in q.dimensions],tris(q),len(q.data.uv_layers))
