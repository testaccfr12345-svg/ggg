from kit import *
import json
SC=0.00287   # stud per mm: same scale as the AKM in the hand (880 mm = 2.52 studs)
bpy.ops.wm.open_mainfile(filepath='out/game.blend'); R=[]
for o in bpy.data.objects:
    act(o); o.data.transform(Matrix.Scale(SC,4)); v=np.array([x.co for x in o.data.vertices]); lo,hi=v.min(0),v.max(0); c=(lo+hi)/2; o.data.transform(Matrix.Translation(Vector(-c))); o.location=(0,0,0)
    s=hi-lo; R.append(dict(part=o.name,size=[round(float(x),5) for x in(s[0],s[2],s[1])],pos=[round(float(x),5) for x in(-c[0],c[2],c[1])],triangles=tris(o),uv=len(o.data.uv_layers)))
for o in bpy.data.objects: o.select_set(True)
bpy.ops.export_scene.fbx(filepath='/tmp/claude-0/s/616169558719/scratchpad/m4/out/M4A1.fbx',use_selection=True,object_types={'MESH'},mesh_smooth_type='FACE',add_leaf_bones=False,bake_anim=False,use_tspace=False)
json.dump(dict(gun='M4A1',note='origin = bore axis at the front face of the receiver, front = -Z, up = +Y, right = +X (Roblox); pos = middle of each part, sizes in studs; two texture sets: M4A = body and small parts, M4B = Handguard, Barrel, Muzzle, Foregrip, RedDot; Glass = clear, Dot = Neon red',parts=R),open('out/install.json','w'),indent=1)
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.fbx(filepath='/tmp/claude-0/s/616169558719/scratchpad/m4/out/M4A1.fbx')
for r in R:
    o=bpy.data.objects[r['part']]; d=o.dimensions; w=r['size']; e=max(abs(d[0]-w[0]),abs(d[1]-w[2]),abs(d[2]-w[1])); print(r['part'],r['size'],r['pos'],r['triangles'],'back:',round(e,5),tris(o),'uv',len(o.data.uv_layers))
# how every part moves (studs, gun space of the game: right +X, up +Y, back +Z)
q=lambda x,y,z:[round(-x*SC,5),round((z-1)*SC,5),round(-y*SC,5)]   # photo mm -> gun space (x: left side of the gun is +)
mv=dict(BoltCarrier=dict(slide=[0,0,round(94*SC,4)],note='back when fired, locked back when empty'),ChargingHandle=dict(slide=[0,0,round(80*SC,4)],note='takes the bolt carrier with it'),DustCover=dict(hinge=q(-18.0,-52,-8.6),axis=[0,0,1],open=168,note='exported closed, springs open with the first shot or pull, stays open'),Trigger=dict(hinge=q(0,-114,-39),axis=[1,0,0],pull=12),Selector=dict(hinge=q(0,-141,-34),axis=[1,0,0],safe=90,semi=0,auto=-90),BoltCatch=dict(hinge=q(14,-81,-33),axis=[0,0,1],press=8),MagButton=dict(slide=[round(-3*SC,4),0,0]),ForwardAssist=dict(slide=[0,0,round(-8*SC,4)]),Magazine=dict(out=[0,round(-120*SC,4),round(-14*SC,4)],note='Rounds go with it, hide them when it is empty'),Stock=dict(slide=[0,0,round(80*SC,4)]))
d=json.load(open('out/install.json')); d['moves']=mv; json.dump(d,open('out/install.json','w'),indent=1)
