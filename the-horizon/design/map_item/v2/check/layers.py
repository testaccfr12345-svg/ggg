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
R=[]
for name,D in(('closed',DC),('.1',lp(DC,DO,.1)),('quarter',lp(DC,DO,.25)),('half',lp(DC,DO,.5)),('3/4',lp(DC,DO,.75)),('open',DO)):
    m,C,B=bones(D,I,I)
    for i in range(NT+1):m['T%d'%i]=m['LS']
    XX=np.array([[list(r) for r in m[k]] for k in BN]);v=np.einsum('vb,bij,vj->vi',WT,XX[:,:3,:],V1,optimize=True);bt=BVHTree.FromPolygons([Vector(p) for p in v],T);C=Counter()
    for a,b in bt.overlap(bt):
        if a<b and abs(X[a]-X[b])>.3:
            k=tuple(sorted((lab(a),lab(b))));C[k]+=1
            if name=='closed':q=(a,b) if tp[a]=='lace' else (b,a);R.append((X[q[0]],X[q[1]],v[T[q[0]][0]],v[T[q[1]][0]],k))
    print(name,'D',round(D,3),dict(C))

C,_,_,_=sheet(DC)
rows=[]
m,_,_=bones(DC,I,I)
for i in range(NT+1):m['T%d'%i]=m['LS']
XX=np.array([[list(r) for r in m[k]] for k in BN]);v=np.einsum('vb,bij,vj->vi',WT,XX[:,:3,:],V1,optimize=True);rad=lambda p:math.hypot(p[0]-C.x,p[1]-C.y);ang=lambda p:math.degrees(math.atan2(p[1]-C.y,p[0]-C.x))
L=[i for i in range(n) if part[i]=='laceR']
for x0 in(.88,.91,.94,.97,.985,1.0,1.02,1.04,1.06):
    for sd in(-1,1):
        q=[i for i in L if abs(V[i][0]-x0)<.012 and (V[i][1]-bend(V[i][0],V[i][2]))*sd>0]
        if q:print(x0,'back' if sd>0 else 'front','rest off',round(max((V[i][1]-bend(V[i][0],V[i][2]))*sd for i in q),3),'radius',round(min(rad(v[i]) for i in q),3),round(max(rad(v[i]) for i in q),3),'angle',round(np.mean([ang(v[i]) for i in q])))
for x0 in(.985,.9,.7,.5,.3,.1,0,-.1,-.2,-.3):
    q=[i for i in range(n) if part[i]=='sheet' and abs(V[i][0]-x0)<.03]
    if q:print('sheet',x0,'radius',round(min(rad(v[i]) for i in q),3),round(max(rad(v[i]) for i in q),3),'angle',round(np.mean([ang(v[i]) for i in q])))
