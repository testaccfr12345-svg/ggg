import sys,os;sys.path.insert(0,'/home/user/ggg/the-horizon/design/map_item/v2');sys.dont_write_bytecode=True
import anim as A
from anim import *
from mathutils.bvhtree import BVHTree
from collections import Counter
sc=start();M,SP,T0=setup();o=M.build('Open','Open');me=o.data;n=len(me.vertices);V=np.empty(n*3,np.float32);me.vertices.foreach_get('co',V);V=V.reshape(-1,3);pi=np.empty(n,np.int32);me.attributes['part'].data.foreach_get('value',pi)
part=[M.names[i] for i in pi];WT=weights(V,part,T0)
for r in range(n):WT[r,np.argsort(-WT[r])[4:]]=0
WT/=WT.sum(1,keepdims=True);V1=np.c_[V,np.ones(n)];T=[tuple(p.vertices) for p in me.polygons];X=[V[t[0]][0] for t in T];tp=[part[t[0]][:4] for t in T]
def lab(i):
    t=tp[i]
    if t!='shee':return t
    y=V[T[i][0]][1]-bend(*V[T[i][0]][[0,2]]);return 'front' if y<-.004 else 'back'
I=Matrix.Identity(4)

import pickle,json
S0='/tmp/claude-0/s/616169558719/scratchpad/map/v2w/';fr,rest,cam=pickle.load(open(S0+'g.pkl','rb'));Q=json.load(open(S0+'rig.json'));KK=.25
lo,hi=np.array(Q['min']),np.array(Q['max']);mm=(lo+hi)/2;perm=np.array([[-1,0,0],[0,0,1],[0,1,0.]]);L=np.eye(4);L[:3,:3]=perm*KK;L[:3,3]=-perm@mm*KK;U=np.diag([1/KK,1/KK,1/KK,1.]);inv={k:np.linalg.inv(v) for k,v in rest.items()}
step=int(os.environ.get('STEP','14'));off=int(os.environ.get('OFF','0'))
for fi in range(off,len(fr),step):
    f=fr[fi];XX=np.array([(U@rest[k]@f['b:'+k]@inv[k]@L) for k in BN]);v=np.einsum('vb,bij,vj->vi',WT,XX[:,:3,:],V1,optimize=True);bt=BVHTree.FromPolygons([Vector(p) for p in v],T);C=Counter()
    for a,b in bt.overlap(bt):
        if a<b:
            if tp[a][:3]=='tie' and tp[b][:3]=='tie':continue
            if (tp[a][:3]=='tie')!=(tp[b][:3]=='tie'):C[tuple(sorted((lab(a),lab(b))))]+=1
            elif abs(X[a]-X[b])>.3:C[tuple(sorted((lab(a),lab(b))))]+=1
    if C:print(fi,round(f['t'],2),dict(C))
print('done',off)
