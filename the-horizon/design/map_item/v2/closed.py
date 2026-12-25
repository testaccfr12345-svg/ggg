# the closed map for the hand of other players: the same model, rolled up, without the faces nobody can see
import os,sys;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)));sys.dont_write_bytecode=True
from anim import *
from mathutils.bvhtree import BVHTree
def main():
    sc=start();M,SP,T0=setup();o=M.build('Open','Open');me=o.data;n=len(me.vertices);V=np.empty(n*3,np.float32);me.vertices.foreach_get('co',V);V=V.reshape(-1,3);pi=np.empty(n,np.int32);me.attributes['part'].data.foreach_get('value',pi);WT=weights(V,[M.names[i] for i in pi],T0)
    for r in range(n):WT[r,np.argsort(-WT[r])[4:]]=0
    WT/=WT.sum(1,keepdims=True);I=Matrix.Identity(4);m,C,B=bones(DC,I,I)
    for i in range(NT+1):m['T%d'%i]=m['LS']
    X=np.array([[list(r) for r in m[q]] for q in BN]);v=np.einsum('vb,bij,vj->vi',WT,X[:,:3,:],np.c_[V,np.ones(n)],optimize=True);v[:,0]-=C.x;v[:,1]-=C.y;me.vertices.foreach_set('co',v.astype(np.float32).ravel());me.update()
    P=[Vector(p) for p in v];T=[tuple(p.vertices) for p in me.polygons];bt=BVHTree.FromPolygons(P,T);D=[]
    for k in range(72):z=1-2*(k+.5)/72;a=k*2.39996;r=math.sqrt(1-z*z);D.append(Vector((r*math.cos(a),r*math.sin(a),z)))
    seen=set()
    for i,t in enumerate(T):
        a,b,c=P[t[0]],P[t[1]],P[t[2]];nn=(b-a).cross(c-a)
        if nn.length<1e-12:continue
        nn.normalize();ct=(a+b+c)/3
        for d in D:
            if d.dot(nn)>.04 and bt.ray_cast(ct+nn*.0012,d)[0] is None:seen.update((i,));break
    bm=bmesh.new();bm.from_mesh(me);bm.faces.ensure_lookup_table();bmesh.ops.delete(bm,geom=[bm.faces[i] for i in range(len(T)) if i not in seen],context='FACES');bmesh.ops.delete(bm,geom=[q for q in bm.verts if not q.link_faces],context='VERTS');bm.to_mesh(me);bm.free();a=me.attributes.get('part');me.attributes.remove(a)
    o.name='Handle';print('closed tris',len(T),'->',len(me.polygons),'size',[round(q,3) for q in o.dimensions]);o.select_set(True)
    bpy.ops.export_scene.fbx(filepath=W+'HorizonMapClosed.fbx',use_selection=True,object_types={'MESH'},apply_unit_scale=True,apply_scale_options='FBX_SCALE_UNITS',mesh_smooth_type='FACE',path_mode='STRIP')
    if mode!='x':studio(sc,o,'closed_'+mode,{'front':(0,math.radians(16),math.radians(14)),'back':(0,math.radians(-14),math.radians(190))}[mode])
main()
