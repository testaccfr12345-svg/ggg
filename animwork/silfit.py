import cv2, numpy as np, json, sys
from scipy.optimize import minimize
from scipy.spatial.transform import Rotation as Rot
from geom import *
import geom
SW,SH=320,180
V='/tmp/claude-0/s/616169558719/scratchpad/vid3/f/%04d.jpg'
TRIS=[]
for p in parts:
    v,f=open(D+'meshes/'+p['id']+'.txt').read().split('|')
    vs=np.array([tuple(map(float,s.split(','))) for s in v.split(';')])
    fs=np.array([tuple(int(i)-1 for i in s.split(',')) for s in f.split(';')])
    vs=geom._fit(vs,p['s']) if p['mp'] else vs*np.array(p['sc'])+np.array(p.get('off',[0,0,0]))
    m=from_components(p['cf'])
    w=vs@m[:3,:3].T+m[:3,3]
    if p['n']=='Mag':
        o=np.argsort(w[:,1]); 
        for ch in np.array_split(o,4): TRIS.append(w[ch])
    else: TRIS.append(w)
TH=52
def their_mask(n):
    img=cv2.imread(V%(n+1)); g=cv2.cvtColor(img,cv2.COLOR_BGR2GRAY).astype(int)
    b,r=img[...,0].astype(int),img[...,2].astype(int)
    m=((g<TH)&(np.abs(b-r)<40)).astype(np.uint8)
    m[:12]=0; m[:, int(SW*0.88):]=0
    m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((2,2),np.uint8))
    k,lab,st,_=cv2.connectedComponentsWithStats(m)
    if k>1:
        big=1+np.argmax(st[1:,cv2.CC_STAT_AREA]); a=st[big,cv2.CC_STAT_AREA]
        keep=[i for i in range(1,k) if st[i,cv2.CC_STAT_AREA]>=0.15*a]
        m=np.isin(lab,keep).astype(np.uint8)
    return m
def our_mask(g):
    m=np.zeros((SH,SW),np.uint8)
    for P in TRIS:
        w=P@g[:3,:3].T+g[:3,3]
        w=w[-w[:,2]>0.05]
        if len(w)<3: continue
        s=np.clip(project(w)*np.array([SW,SH]),-5000,5000).astype(np.float32)
        h=cv2.convexHull(s).round().astype(np.int32)
        cv2.fillConvexPoly(m,h,1)
    return m
def pose(x):
    g=np.eye(4); g[:3,:3]=Rot.from_rotvec(x[3:]).as_matrix(); g[:3,3]=x[:3]; return g
def vecof(g): return np.concatenate([g[:3,3],Rot.from_matrix(g[:3,:3]).as_rotvec()])
def make_cost(T):
    dT=cv2.distanceTransform(1-T,cv2.DIST_L2,3); 
    def cost(x):
        O=our_mask(pose(x))
        if O.sum()<20: return 1e3
        dO=cv2.distanceTransform(1-O,cv2.DIST_L2,3)
        a=(dT*O).sum()/O.sum(); b=(dO*T).sum()/max(T.sum(),1)
        return a+b
    return cost
def fit(n,x0):
    T=their_mask(n); c=make_cost(T)
    r=minimize(c,x0,method='Powell',options={'xtol':1e-4,'ftol':1e-4,'maxfev':3000})
    return r.x,r.fun
if __name__=='__main__':
    x0=vecof(np.load(sys.argv[1])); frames=json.loads(sys.argv[2]); outp=sys.argv[3]
    res={}
    for n in frames:
        x,f=fit(n,x0); x0=x; res[n]=(x.tolist(),float(f)); print(n,round(f,2),np.round(x,3).tolist(),flush=True)
    json.dump(res,open(outp,'w'))
