"""geo.py: boxes, prisms, lights and a fast picture of them (flat light per tile, hard shadows). Studs, y up."""
import numpy as np,ctypes,os,functools,paths
from PIL import Image,ImageDraw,ImageFont
R_=ctypes.CDLL(paths.lib('rast')); S_=ctypes.CDLL(paths.lib('shade'))
FP=np.ctypeslib.ndpointer(np.float32,flags='C'); U8=np.ctypeslib.ndpointer(np.uint8,flags='C')
R_.raster.argtypes=[ctypes.c_int,FP,FP,FP,U8,ctypes.c_int,ctypes.c_int,ctypes.c_float]
S_.shade.argtypes=[ctypes.c_int,FP,FP,ctypes.c_int,FP,ctypes.c_int,FP,FP,FP]
def rot(x=0,y=0,z=0): # CFrame.fromOrientation(x,y,z) in degrees: Y then X then Z
    x,y,z=np.radians([x,y,z]); X=np.array([[1,0,0],[0,np.cos(x),-np.sin(x)],[0,np.sin(x),np.cos(x)]]); Y=np.array([[np.cos(y),0,np.sin(y)],[0,1,0],[-np.sin(y),0,np.cos(y)]]); Z=np.array([[np.cos(z),-np.sin(z),0],[np.sin(z),np.cos(z),0],[0,0,1]]); return Y@X@Z
def M4(R,p): m=np.eye(4); m[:3,:3]=R; m[:3,3]=p; return m
@functools.lru_cache(60000)
def _boxv(sz,tile,skip): # the tiles of a box around 0, made once
    h=np.array(sz)/2; V=[]
    for ax in range(3):
        u,v=(ax+1)%3,(ax+2)%3; nu=max(1,min(60,int(np.ceil(sz[u]/tile)))); nv=max(1,min(60,int(np.ceil(sz[v]/tile))))
        for sg in(-1,1):
            if ('+' if sg>0 else '-')+'xyz'[ax] in skip: continue
            U,W=np.meshgrid(np.linspace(-h[u],h[u],nu+1),np.linspace(-h[v],h[v],nv+1),indexing='ij'); P=np.zeros(U.shape+(3,)); P[...,ax]=sg*h[ax]; P[...,u]=U; P[...,v]=W
            a,b,cc,d=P[:-1,:-1],P[1:,:-1],P[1:,1:],P[:-1,1:]; q=np.stack([a,b,cc,a,cc,d],-2) if sg>0 else np.stack([a,cc,b,a,d,cc],-2); V.append(q.reshape(-1,3))
    return np.concatenate(V)
class Geo:
    def __init__(s): s.t=[];s.c=[];s.e=[];s.b=[];s.sp=[];s.skip=[];s.heads=[];s.sign=None
    def tri(s,T,col,em=0,sp=0): T=np.asarray(T,float).reshape(-1,3,3); s.t.append(T); s.c.append(np.tile(np.array(col,float),(len(T),1))); s.e.append(np.full(len(T),float(em))); s.sp.append(np.full(len(T),float(sp)))
    def box(s,c,sz,col,r=(0,0,0),em=0,M=None,tile=1.6,shadow=True,sp=0,skip=''):
        """centre, size, colour, orientation; M = parent matrix"""
        A=M4(rot(*r),c); A=M@A if M is not None else A; h=np.array(sz,float)/2; V=_boxv(tuple(float(q) for q in sz),float(tile),skip)@A[:3,:3].T+A[:3,3]; s.tri(V,col,em,sp)
        if shadow: s.b.append(np.concatenate([A[:3,3],A[:3,:3].reshape(-1),h]))
        return A
    def cyl(s,c,rad,h,col,axis='y',n=14,em=0,M=None,shadow=True,r2=None,r=(0,0,0),sp=0,cap=True):
        r2=rad if r2 is None else r2; a=np.linspace(0,2*np.pi,n+1); T=[]
        for i in range(n):
            p=lambda k,y,q:np.array([q*np.cos(a[k]),y,q*np.sin(a[k])]); A0,A1,B0,B1=p(i,-h/2,rad),p(i+1,-h/2,rad),p(i,h/2,r2),p(i+1,h/2,r2); T+=[A0,B0,B1,A0,B1,A1]
            if cap: T+=[np.array([0,h/2,0]),B1,B0,np.array([0,-h/2,0]),A0,A1]
        Q={'y':np.eye(3),'x':rot(0,0,-90),'z':rot(90,0,0)}[axis]; A=M4(rot(*r)@Q,c); A=M@A if M is not None else A; s.tri(np.array(T)@A[:3,:3].T+A[:3,3],col,em,sp)
        if shadow: k=max(rad,r2)*.86; s.b.append(np.concatenate([A[:3,3],A[:3,:3].reshape(-1),[k,h/2,k]]))
def merge(g,h,k=1.0,o=(0,0,0),M=None): # put h into g, scaled about o
    o=np.array(o,float); A=np.eye(4) if M is None else M
    for t in h.t: g.t.append(((t-o)*k+o)@A[:3,:3].T+A[:3,3])
    g.c+=h.c; g.e+=h.e; g.sp+=h.sp
    for b in h.b:
        b=b.copy(); p=(b[:3]-o)*k+o; b[:3]=A[:3,:3]@p+A[:3,3]; b[3:12]=(A[:3,:3]@b[3:12].reshape(3,3)).reshape(-1); b[12:]*=k; g.b.append(b)
def sun(d,col): d=-np.array(d,float); d/=np.linalg.norm(d); return [0,0,0,0,*d,*col,999,0,0,1]
def point(p,col,rng,shadow=0): return [1,*p,0,0,0,*col,rng,0,0,shadow]
def spot(p,to,col,rng,ang,soft=.35,shadow=1): d=np.array(to,float)-np.array(p,float); d/=np.linalg.norm(d); a=np.radians(ang/2); return [2,*p,*d,*col,rng,np.cos(a),np.cos(a*(1-soft)),shadow]
lin=lambda c:(np.asarray(c,float)/255)**2.2
def shot(g,lights,cam,W=660,H=300,amb=(.03,.03,.04),fog=None,sky=(0,0,0),expo=1.0,ss=2,grade=None,bars=None,out_=None):
    """cam = (pos, look at, vertical fov, roll degrees). fog = (colour linear, density per stud)"""
    T=np.concatenate(g.t); C=lin(np.concatenate(g.c)); E=np.concatenate(g.e); SP=np.concatenate(g.sp); eye,at,fov,rl=np.array(cam[0],float),np.array(cam[1],float),cam[2],(cam[3] if len(cam)>3 else 0)
    z=eye-at; z/=np.linalg.norm(z); x=np.cross([0,1,0],z); x/=np.linalg.norm(x); R=np.stack([x,np.cross(z,x),z],1)@rot(0,0,rl)
    n=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); L=np.linalg.norm(n,axis=1); ok=L>1e-9; T,C,E,SP,n=T[ok],C[ok],E[ok],SP[ok],n[ok]/L[ok][:,None]; mid=T.mean(1); vd=eye-mid; ds=np.linalg.norm(vd,axis=1); face=(n*vd).sum(1)>0; cs=(T-eye)@R; front=(cs[:,:,2]<-.05).any(1); keep=face&front; T,C,E,SP,n,mid,ds,cs,vd=T[keep],C[keep],E[keep],SP[keep],n[keep],mid[keep],ds[keep],cs[keep],vd[keep]
    out=np.zeros((len(T),3),np.float32); B=np.ascontiguousarray(np.array(g.b),np.float32) if g.b else np.zeros((1,15),np.float32); Lg=np.ascontiguousarray(np.array(lights),np.float32) if lights else np.zeros((1,14),np.float32)
    S_.shade(len(T),np.ascontiguousarray(mid,np.float32),np.ascontiguousarray(n,np.float32),len(lights),Lg,len(g.b),B,np.array(amb,np.float32),out)
    if out_ is not None: out=out+np.array(out_)[None]*(mid[:,2]>.05)[:,None]*(.7+.3*n[:,1:2]) # open sky in front of the shop
    col=C*out*(E[:,None]<=0)+C*E[:,None]
    if SP.any(): # wet or shiny: mirror the lamps
        v=vd/ds[:,None]; 
        for l in lights:
            if l[0]<.5: continue
            d=np.array(l[1:4])-mid; dl=np.linalg.norm(d,axis=1); d/=dl[:,None]; h=d+v; h/=np.linalg.norm(h,axis=1)[:,None]; col+=SP[:,None]*(np.clip((h*n).sum(1),0,1)**40)[:,None]*np.array(l[7:10])[None]*.5*np.clip(1-dl/(l[10]*1.6),0,1)[:,None]
    if fog: k=np.exp(-ds*fog[1])[:,None]; col=col*k+np.array(fog[0])*(1-k)
    im=lambda q:(np.clip(1-np.exp(-q*expo*1.6),0,1)**(1/2.2))*255
    w,h=W*ss,H*ss; f=(h/2)/np.tan(np.radians(fov)/2); img=np.empty((h,w,3),np.uint8); img[:]=np.clip(im(np.array(sky,float)),0,255).astype(np.uint8) if not callable(sky) else sky(w,h); zb=np.zeros((h,w),np.float32)
    R_.raster(len(cs),np.ascontiguousarray(cs.reshape(-1,9),np.float32),np.ascontiguousarray(im(col),np.float32),zb,img,w,h,f)
    o=Image.fromarray(img).resize((W,H),Image.LANCZOS); return grade(o) if grade else o
