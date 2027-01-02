import json
import numpy as np
exec(open('styles7.py').read().split('V=[')[0])
Gi=np.linalg.inv(G)
cam=Gi[:3,3]
print('cam gunlocal',cam.round(3))
def campt(p): return (Gi@np.array([*p,1]))[:3]
V=[('B1',(-0.30,-0.55,-0.25)),('B2',(-0.22,-0.60,-0.15)),('B3',(-0.38,-0.48,-0.30)),('B4',(-0.15,-0.65,-0.35))]
out=[]
for n,e in V:
    E=campt(e); best=None
    for y in np.arange(0.12,-0.3,-0.005):
        tip=np.array([-0.01,y,-1.0]); d=tip-E
        A=armL(tip,d)
        if hits(A)==0: best=(y,A,d); break
    d=best[2]/np.linalg.norm(best[2])
    print(n,round(best[0],3),d.round(2),'len to elbow',round(np.linalg.norm(best[2]),2))
    out.append([n,cfs(G@np.linalg.inv(IO)),cfs(best[1])])
json.dump(out,open('styles8.json','w'))
