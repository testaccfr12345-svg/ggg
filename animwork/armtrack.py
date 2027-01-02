import numpy as np, cv2, json, sys
from scipy.optimize import minimize
from scipy.spatial.transform import Rotation as Rot
from geom import project, unproject
RW,RH=320,180
AW_,AD_,L=0.495*0.702,0.514*0.702,3.072*0.702
FACE=np.array([[x,y,z] for x in (-.5,.5) for y in (-.5,.5) for z in (-.5,.5)])
def img(n): return cv2.resize(cv2.imread('/tmp/claude-0/s/616169558719/scratchpad/vid3/fh/%04d.jpg'%(n+1)),(RW,RH))
def masks(n):
    im=img(n).astype(int); b,g,r=im[...,0],im[...,1],im[...,2]
    cream=((r>150)&(g>130)&(b>90)&(r-b>18)&(r-b<120)&(r>=g)).astype(np.uint8); cream[:15]=0
    cream=cv2.morphologyEx(cream,cv2.MORPH_OPEN,np.ones((2,2),np.uint8))
    k,lab,st,_=cv2.connectedComponentsWithStats(cream)
    keep=np.zeros_like(cream,bool)
    if k>1:
        i=1+np.argmax(st[1:,4])
        if st[i,4]>=25: keep=lab==i
    dark=(im.max(2)<45)
    return keep,dark
def boxpoly(H,Y,roll,a,b):
    x0=np.cross(Y,[0,0,1.]); 
    if np.linalg.norm(x0)<1e-6: x0=np.array([1.,0,0])
    x0/=np.linalg.norm(x0); z0=np.cross(x0,Y)
    R=np.stack([x0,Y,z0],1)@Rot.from_euler('y',roll).as_matrix()
    c=H-R@np.array([0,(a+b)/2,0]); p=(FACE*[AW_,b-a,AD_])@R.T+c
    return p,R
def rast(p):
    m=np.zeros((RH,RW),np.uint8); p=p[p[:,2]<-0.05]
    if len(p)<3: return m.astype(bool)
    q=project(p)*[RW,RH]
    if np.abs(q).max()>1e4: return m.astype(bool)
    cv2.fillPoly(m,[np.round(cv2.convexHull(q.astype(np.float32))).astype(np.int32)],1); return m.astype(bool)
def unpack(x):
    H=unproject(x[:2],x[2]); el,az=x[3],x[4]
    Y=np.array([np.cos(el)*np.sin(az),np.sin(el),-np.cos(el)*np.cos(az)])
    return H,Y,x[5]
def render(x,fc,fb=0.09):
    H,Y,roll=unpack(x)
    pc,_=boxpoly(H,Y,roll,0,fc*L); pb,_=boxpoly(H,Y,roll,fc*L,(fc+fb)*L); pa,R=boxpoly(H,Y,roll,0,L)
    return rast(pc),rast(pb),rast(pa),R,H
def cost(x,cream,dark,fc):
    mc,mb,ma,_,_=render(x,fc)
    if not mc.any(): return 2
    iou=(mc&cream).sum()/max((mc|cream).sum(),1)
    band=(mb&dark).sum()/max(mb.sum(),1)
    return 1-iou+0.35*(1-band)
def fit(n,x0,fc,iters=2):
    cream,dark=masks(n)
    best=None
    inits=[x0]+[x0+d for d in (np.r_[0,0,0,0,0.5,0],np.r_[0,0,0,0,-0.5,0],np.r_[0,0,0,0.4,0,0],np.r_[0,0,0,-0.4,0,0])]
    for xi in inits:
        r=minimize(cost,xi,args=(cream,dark,fc),method='Powell',options={'xtol':1e-4,'ftol':1e-5,'maxfev':2500})
        if best is None or r.fun<best.fun: best=r
    return best.x,best.fun,cream.sum()
