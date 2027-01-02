import numpy as np, cv2, itertools, sys, json
from scipy.optimize import minimize
from scipy.spatial.transform import Rotation as Rot
from geom import GUNV, project
from lmfit import LM
RW,RH=320,180
P=GUNV[::max(1,len(GUNV)//25000)]
K5=np.ones((5,5),np.uint8)
def refmask(n,thr=75):
    im=cv2.resize(cv2.imread('/tmp/claude-0/s/616169558719/scratchpad/vid3/fh/%04d.jpg'%(n+1)),(RW,RH)).astype(int)
    m=(im.max(2)<thr).astype(np.uint8); m[:12]=0; m[:, RW-50:][:20]=0
    m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,K5)
    k,lab,st,_=cv2.connectedComponentsWithStats(m); i=1+np.argmax(st[1:,4]); return lab==i
def sil(G):
    w=P@G[:3,:3].T+G[:3,3]; w=w[w[:,2]<-0.1]; s=project(w)*[RW,RH]; ok=(s[:,0]>=0)&(s[:,0]<RW)&(s[:,1]>=0)&(s[:,1]<RH); s=s[ok].astype(int)
    m=np.zeros((RH,RW),np.uint8); m[s[:,1],s[:,0]]=1; return cv2.morphologyEx(m,cv2.MORPH_CLOSE,K5).astype(bool)
def G_of(x,G0):
    G=G0.copy(); G[:3,:3]=Rot.from_rotvec(x[:3]).as_matrix()@G0[:3,:3]; G[:3,3]=G0[:3,3]+x[3:]; return G
def fitpose(ref,G0,Ft=None,valid=None):
    V=np.ones_like(ref) if valid is None else valid
    def cost(x):
        G=G_of(x,G0); m=sil(G); c=1-(m&ref&V).sum()/max(((m|ref)&V).sum(),1)
        if Ft is not None: c+=3*np.linalg.norm(project(G[:3,:3]@LM['F']+G[:3,3])[0]-Ft)
        return c
    best=None
    for init in [np.zeros(6)]+[np.r_[Rot.from_euler('z',a,degrees=True).as_rotvec(),0,0,0] for a in (-30,-15,15,30)]:
        r=minimize(cost,init,method='Powell',options={'xtol':1e-4,'ftol':1e-5,'maxfev':3000})
        if best is None or r.fun<best.fun: best=r
    r=minimize(cost,best.x,method='Powell',options={'xtol':1e-4,'ftol':1e-6,'maxfev':4000})
    return G_of(r.x,G0),r.fun
def draw(n,G,out):
    im=cv2.resize(cv2.imread('/tmp/claude-0/s/616169558719/scratchpad/vid3/fh/%04d.jpg'%(n+1)),(RW*2,RH*2))
    c,_=cv2.findContours(cv2.resize(sil(G).astype(np.uint8),(RW*2,RH*2),interpolation=cv2.INTER_NEAREST),cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE); cv2.drawContours(im,c,-1,(0,255,0),1)
    cv2.imwrite(out,im)
if __name__=='__main__':
    n=int(sys.argv[1]); Ft=np.array(json.loads(sys.argv[2])) if len(sys.argv)>2 else None
    ref=refmask(n); G0=np.load(sys.argv[3]) if len(sys.argv)>3 else np.load('hold_sil2.npy')
    G,c=fitpose(ref,G0,Ft); print(n,'cost',c); np.save('pose_%d.npy'%n,G); draw(n,G,'out/sp_%d.png'%n)
    m=cv2.resize(ref.astype(np.uint8)*255,(RW*2,RH*2)); cv2.imwrite('out/mask_%d.png'%n,m)
