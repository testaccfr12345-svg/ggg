import cv2, numpy as np, json, sys
from scipy.optimize import least_squares
from scipy.spatial.transform import Rotation as Rot
from geom import *
V='/tmp/claude-0/s/616169558719/scratchpad/vid3/fh/%04d.jpg'
FW,FH=1468.0,828.0
_c={}
def gray(n):
    if n not in _c: _c[n]=cv2.cvtColor(cv2.imread(V%(n+1)),cv2.COLOR_BGR2GRAY)
    return _c[n]
def gunmask(n):
    img=cv2.imread(V%(n+1)); g=cv2.cvtColor(img,cv2.COLOR_BGR2GRAY)
    b,r=img[...,0].astype(int),img[...,2].astype(int)
    m=((g<90)&(np.abs(b-r)<45)).astype(np.uint8)*255
    m[:70]=0; m[:, int(FW*0.9):]=0
    return cv2.erode(m,np.ones((5,5),np.uint8))
LKP=dict(winSize=(31,31),maxLevel=4,criteria=(cv2.TERM_CRITERIA_EPS|cv2.TERM_CRITERIA_COUNT,40,0.01))
def track_seg(ref,a,b):
    p0=cv2.goodFeaturesToTrack(gray(ref),600,0.01,8,mask=gunmask(ref),blockSize=7)
    p0=p0.reshape(-1,2)
    tracks={ref:p0.copy()}; alive=np.ones(len(p0),bool)
    for direction in (1,-1):
        cur=p0.copy(); al=np.ones(len(p0),bool); n=ref
        while True:
            m=n+direction
            if m<a or m>=b: break
            nxt,st,_=cv2.calcOpticalFlowPyrLK(gray(n),gray(m),cur.astype(np.float32),None,**LKP)
            back,st2,_=cv2.calcOpticalFlowPyrLK(gray(m),gray(n),nxt,None,**LKP)
            fb=np.linalg.norm(back-cur,axis=1)
            al&=(st.ravel()==1)&(st2.ravel()==1)&(fb<0.8)
            cur=nxt.reshape(-1,2); tracks[m]=np.where(al[:,None],cur,np.nan); n=m
    return p0,tracks
def solve(gref,p0,tracks,frames):
    s=project(GUNV@gref[:3,:3].T+gref[:3,3]); d=-(GUNV@gref[:3,:3].T+gref[:3,3])[:,2]
    v=d>0.1; s=s[v]; d=d[v]
    sp=s*np.array([FW,FH])
    P3=[]
    for p in p0:
        dd=np.linalg.norm(sp-p,axis=1); k=np.argsort(dd)[:8]
        depth=np.median(d[k]) if dd[k[0]]<60 else np.median(d)
        P3.append(unproject((p[0]/FW,p[1]/FH),depth))
    P3=np.array(P3); Pl=(P3-gref[:3,3])@gref[:3,:3]
    piv=Pl.mean(0)
    def G(x):
        R=np.eye(4); R[:3,:3]=Rot.from_rotvec(x[3:]).as_matrix()
        return gref@cf(*piv)@cf(*x[:3])@R@inv(cf(*piv))
    out={}; x=np.zeros(6)
    for n in frames:
        t=tracks.get(n)
        if t is None: continue
        ok=~np.isnan(t[:,0])
        if ok.sum()<12: continue
        def res(x):
            g=G(x); q=project(Pl[ok]@g[:3,:3].T+g[:3,3])*np.array([FW,FH]); return (q-t[ok]).ravel()
        r=least_squares(res,x,loss='soft_l1',f_scale=2.0); x=r.x
        e=np.median(np.abs(res(x)))
        out[n]=(x.tolist(),float(e),int(ok.sum()))
    return out,piv
if __name__=='__main__':
    gref=np.load(sys.argv[1]); ref,a,b=map(int,sys.argv[2:5])
    p0,tr=track_seg(ref,a,b)
    out,piv=solve(gref,p0,tr,range(a,b))
    json.dump({'piv':piv.tolist(),'f':{str(k):v for k,v in out.items()}},open(sys.argv[5],'w'))
    for n in sorted(out):
        x,e,c=out[n]; print('%4d pos %6.3f %6.3f %6.3f rot %6.2f %6.2f %6.2f e %.2f n %d'%(n,*x[:3],*np.degrees(x[3:]),e,c))
