import numpy as np, cv2, itertools
from scipy.optimize import minimize
from scipy.spatial.transform import Rotation as Rot
from armfit import FACE, POLY, project, unproject, pos, ATT
RW,RH=320,180
GH=np.load('hold_sil2.npy')
def rast(p):
    m=np.zeros((RH,RW),np.uint8); cv2.fillPoly(m,[np.round(p*[RW,RH]).astype(np.int32)],1); return m
REF=rast(POLY).astype(bool)
LG=GH[:3,:3]@pos(ATT['LeftGrip'])+GH[:3,3]; print('LeftGrip',project(LG),-LG[2])
W0,L0,D0=0.495,3.072,0.514
TOP=np.array([0.522,0.606])
def arm(d,phi,t,roll):
    H=unproject(TOP,d); ph=np.radians(phi); tt=np.radians(t)
    v=np.array([np.cos(ph)*np.sin(tt),-np.sin(ph)*np.sin(tt),np.cos(tt)]); y=-v
    x=np.cross(y,np.array([0,0,1.])); x/=np.linalg.norm(x); z=np.cross(x,y)
    return np.stack([x,y,z],1)@Rot.from_euler('y',roll,degrees=True).as_matrix(), H
def mask(d,phi,t,roll,s):
    R,H=arm(d,phi,t,roll); L=L0*s; c=H-R@np.array([0,L/2,0])
    p=FACE*[W0*s,L,D0*s]; p=p@R.T+c; p=p[p[:,2]<-0.1]
    m=np.zeros((RH,RW),np.uint8)
    if len(p)>2: cv2.fillPoly(m,[np.round(cv2.convexHull((project(p)*[RW,RH]).astype(np.float32))).astype(np.int32)],1)
    return m.astype(bool)
def iou(*x): m=mask(*x); return (m&REF).sum()/(m|REF).sum()
dg=-LG[2]
best=(0,None)
for d,phi,t,roll,s in itertools.product([dg-0.15,dg,dg+0.15],range(70,150,6),range(15,90,6),range(0,90,10),[0.8,0.9,1.0,1.1,1.2,1.35,1.5,1.7,1.9,2.1]):
    v=iou(d,phi,t,roll,s)
    if v>best[0]: best=(v,(d,phi,t,roll,s))
print(best)
x=np.array(best[1],float)
r=minimize(lambda x:1-iou(*x)+10*max(0,abs(x[0]-dg)-0.2),x,method='Nelder-Mead',options={'initial_simplex':[x]+[x+np.eye(5)[i]*[0.05,3,3,5,0.05][i] for i in range(5)],'xatol':1e-3,'fatol':1e-4})
x=r.x; print('iou',1-r.fun,np.round(x,3))
R,H=arm(*x[:4]); s=x[4]; c=H-R@np.array([0,L0*s/2,0])
A=np.eye(4); A[:3,:3]=R; A[:3,3]=c
C0=np.linalg.inv(GH)@A
np.save('arm_new.npy',dict(C0=C0,s=s,A=A),allow_pickle=True)
print('size',W0*s,L0*s,D0*s); print('C0',','.join('%.4f'%v for v in [*C0[:3,3],*C0[:3,:3].ravel()]))
im=cv2.resize(cv2.imread('/tmp/claude-0/s/616169558719/scratchpad/vid3/fh/0741.jpg'),(640,360))
c,_=cv2.findContours(cv2.resize(mask(*x).astype(np.uint8),(640,360),interpolation=cv2.INTER_NEAREST),cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE); cv2.drawContours(im,c,-1,(0,255,0),1)
cv2.polylines(im,[np.round(POLY*[640,360]).astype(np.int32)],True,(255,0,255),1); cv2.imwrite('out/armfit4.png',im)
