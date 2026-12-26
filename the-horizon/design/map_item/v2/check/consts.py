import sys;F='/home/user/ggg/the-horizon/design/map_item/v2';sys.path.insert(0,F);sys.dont_write_bytecode=True
import anim as A
from anim import *
start();M,SP,T0=A.setup();r=lambda m:', '.join('%.6g'%v for v in [m[0][3],m[1][3],m[2][3]]+[m[i][j] for i in range(3) for j in range(3)])
print('LAT',r(LAT));print('RAT',r(RAT));print('MH0',r(MH0));print('STK',A.STK,'TOPZ',TOPZ,'T0',tuple(T0[0]),'C0',tuple(C0),'B0',tuple(B0),'THW',THW,'yR',yR,'yL',yL,'DC',DC,'DO',DO)
import json
if len(sys.argv)>3:pass
Fr=A.simulate();print(len(Fr))
o=M.build('Open','Open');me=o.data;n=len(me.vertices);V=np.empty(n*3,np.float32);me.vertices.foreach_get('co',V);V=V.reshape(-1,3);pi=np.empty(n,np.int32);me.attributes['part'].data.foreach_get('value',pi);WT=weights(V,[M.names[i] for i in pi],T0);idx=np.arange(0,n,37)
np.savez(W+'ref.npz',bm=np.array([[[list(q) for q in f[0][k]] for k in BN] for f in Fr]),R=np.array([[list(q) for q in f[1]] for f in Fr]),L=np.array([[list(q) for q in f[2]] for f in Fr]),mk=np.array([f[3] for f in Fr]),V=V,WT=WT,idx=idx,names=np.array(BN))
