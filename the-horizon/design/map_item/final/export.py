# skinned map for Roblox: one MeshPart, bones as flat children of Root, at most 4 weights a vertex
import os,sys;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)));sys.dont_write_bytecode=True
import anim as A
from anim import *
def main():
    sc=start();M,SP,T0=setup();o=M.build('Open','Open');o.name='Handle';me=o.data;me.name='Handle'
    n=len(me.vertices);V=np.empty(n*3,np.float32);me.vertices.foreach_get('co',V);V=V.reshape(-1,3);pi=np.empty(n,np.int32);me.attributes['part'].data.foreach_get('value',pi);WT=weights(V,[M.names[i] for i in pi],T0)
    for r in range(n):
        k=np.argsort(-WT[r])[4:];WT[r,k]=0
    WT/=WT.sum(1,keepdims=True)
    H={'RS':C0,'LS':B0};H.update({'S%d'%i:P0[i] for i in range(NB)});H.update({'T%d'%i:T0[i] for i in range(NT+1)})
    ar=bpy.data.armatures.new('Rig');ao=bpy.data.objects.new('Rig',ar);sc.collection.objects.link(ao);bpy.context.view_layer.objects.active=ao;bpy.ops.object.mode_set(mode='EDIT')
    root=ar.edit_bones.new('Root');root.head=(0,0,0);root.tail=(0,0,.2)
    for k in BN:b=ar.edit_bones.new(k);b.head=H[k];b.tail=Vector(H[k])+Vector((0,0,.2));b.parent=root
    bpy.ops.object.mode_set(mode='OBJECT');ar.bones['Root'].use_deform=True
    for j,k in enumerate(BN):
        g=o.vertex_groups.new(name=k)
        for i in np.nonzero(WT[:,j]>1e-4)[0]:g.add([int(i)],float(WT[i,j]),'REPLACE')
    md=o.modifiers.new('a','ARMATURE');md.object=ao;o.parent=ao
    lo,hi=V.min(0),V.max(0);print('verts',n,'min',lo.tolist(),'max',hi.tolist());a=me.attributes.get('part')
    if a:me.attributes.remove(a)
    for ob in sc.objects:ob.select_set(ob in(o,ao))
    bpy.ops.export_scene.fbx(filepath=W+'HorizonMapOpen.fbx',use_selection=True,object_types={'MESH','ARMATURE'},apply_unit_scale=True,apply_scale_options='FBX_SCALE_UNITS',add_leaf_bones=False,bake_anim=False,mesh_smooth_type='FACE',use_armature_deform_only=False,path_mode='STRIP')
    import json;json.dump({'min':lo.tolist(),'max':hi.tolist(),'bones':{k:list(map(float,H[k])) for k in BN},'maxinf':int((WT>1e-4).sum(1).max())},open(W+'rig.json','w'))
    print('max influences',int((WT>1e-4).sum(1).max()),'tris',sum(len(p.vertices)-2 for p in me.polygons),os.path.getsize(W+'HorizonMapOpen.fbx'))
main()
