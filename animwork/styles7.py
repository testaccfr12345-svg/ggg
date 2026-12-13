import json
import numpy as np
exec(open('styles.py').read().split('ST=[')[0].replace('L=3.072*0.4493','L=3.072*0.50'))
from geom import GUNV
P=GUNV[~np.isnan(GUNV).any(1)]
W_,D_=0.495*0.50,0.514*0.50
G=gun((0.29,-0.54,-0.36),6,0,-12)
def armL(tip,d):
    Y=np.array(d,float); Y/=np.linalg.norm(Y); X=np.cross(Y,[0,0,1.]); X/=np.linalg.norm(X); Z=np.cross(X,Y)
    A=np.eye(4); A[:3,:3]=np.stack([X,Y,Z],1); A[:3,3]=np.array(tip)-Y*L/2; return A
def hits(A):
    q=(P-A[:3,3])@A[:3,:3]; return ((np.abs(q[:,0])<W_/2)&(np.abs(q[:,1])<L/2)&(np.abs(q[:,2])<D_/2)).sum()
def cfs(M): return [*M[:3,3],*M[:3,:3].ravel()]
V=[('A',(0.0,1,0.25)),('B',(0.3,1,0.3)),('C',(0.15,1,0.5)),('D',(0.45,1,0.2))]
out=[]
for n,d in V:
    best=None
    for y in np.arange(0.12,-0.3,-0.005):
        A=armL((-0.01,y,-1.0),d)
        if hits(A)==0: best=(y,A); break
    print(n,round(best[0],3))
    out.append([n,cfs(G@np.linalg.inv(IO)),cfs(best[1])])
json.dump(out,open('styles7.json','w'))
