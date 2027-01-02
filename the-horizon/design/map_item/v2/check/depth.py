# how deep any rope sits inside the wood or the hide, in studs (rest pose)
import sys,os;sys.path.insert(0,'/home/user/ggg/the-horizon/design/map_item/v2');sys.dont_write_bytecode=True
from rig import *
import numpy as np
sc=start();M,SP,T0=build_mesh();V=M.V;part=M.part
from collections import Counter,defaultdict
print('tris',sum(len(f)-2 for f in M.F),Counter(p if p[:3]!='tie' else 'tie' for p in part))
for sg,n in((-1,'laceL'),(1,'laceR')):
    d=[];h=[]
    for p,t in zip(V,part):
        if t!=n:continue
        cx,cy=sc_(sg,p.z);r=math.hypot(p.x-cx,p.y-cy);a=math.atan2(p.y-cy,p.x-cx);d.append(r-srad(sg,p.z,a))
        if abs(p.x)<BW-.02:h.append(HF-abs(p.y-bend(p.x,p.z)))
    d=np.array(d);h=np.array(h);print(n,'verts',len(d),'in wood >.002:',int((d<-.002).sum()),'worst',round(d.min(),4),'| in hide >.002:',int((h>.002).sum()),'of',len(h),'worst',round(h.max(),4))
    P=np.array([list(q) for q in lacing(sg,[(BW,z/50) for z in range(-60,61)])]);
    L=np.linalg.norm(np.diff(P,axis=0),axis=1);print('  path',len(P),'step',L.min().round(4),L.max().round(4),'turn angles max',round(float(np.degrees(np.arccos(np.clip([(np.dot(P[i+1]-P[i],P[i]-P[i-1])/L[i]/L[i-1]) for i in range(1,len(P)-1)],-1,1))).max()),1))
