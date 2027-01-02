"""r6.py : a real person on six blocks. rigs(clip, frames) -> world matrices in studs (feet on y = 0). local(rigs) -> seen from himself (walks on the spot, looks to -z)"""
import numpy as np,sys
from mocap import clip
S=2/0.94 # his hip joint is 0.94 m high, the soldier's 2 studs
def unit(v): return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
def frame(right,up): # right and up -> rotation matrices [.., 3, 3] with columns right, up, back
    u=unit(up); r=unit(right-u*(right*u).sum(-1,keepdims=True)); return np.stack([r,u,np.cross(r,u)],-1)
def smooth(x,n):
    if n<2: return x
    k=np.hanning(n+2)[1:-1]; k/=k.sum(); p=n//2; y=np.pad(x,((p,n-1-p),)+((0,0),)*(x.ndim-1),mode='edge'); return np.stack([np.convolve(y[:,i],k,'valid') for i in range(y.shape[1])],1) if x.ndim==2 else np.convolve(y,k,'valid')
def body(c,hips=.5):
    P=c['P']; R=c['R']; f=lambda a,b:P[a]-P[b]
    sh=unit(f('RightArm','LeftArm')); hp=unit(f('RightUpLeg','LeftUpLeg')); mid=lambda a,b:(P[a]+P[b])/2
    hipm=mid('RightUpLeg','LeftUpLeg'); up=mid('RightArm','LeftArm')-hipm; T=frame(hp*hips+sh*(1-hips),up); T_h=frame(hp,up); T_s=frame(sh,up)
    H=R['Head']; H=np.stack([-H[...,0],H[...,1],-H[...,2]],-1)
    o=dict(torso=T,hip=T_h,sho=T_s,head=H,hips=hipm*S,T=c['T'],fps=c['fps'])
    for s,k in(('Right','r'),('Left','l')):
        leg=f(s+'Foot',s+'UpLeg'); full=np.linalg.norm(f(s+'Leg',s+'UpLeg'),axis=1)+np.linalg.norm(f(s+'Foot',s+'Leg'),axis=1); o[k+'leg']=unit(leg); o[k+'len']=np.linalg.norm(leg,axis=1)/full
        toe=f(s+'ToeBase',s+'Foot'); o[k+'toe']=toe; arm=f(s+'Hand',s+'Arm'); o[k+'arm']=unit(arm); o[k+'ank']=P[s+'Foot']*S; o[k+'tb']=P[s+'ToeBase']*S
    return o
def M(R,p): m=np.eye(4); m[:3,:3]=R; m[:3,3]=p; return m
def rigs(c,idx,hips=.5,b=None):
    b=b or body(c,hips); out=[]
    for i in idx:
        T=b['torso'][i]; hp=b['hips'][i].copy(); hp[1]=hp[1]+0*S; t=M(T,hp+T@np.array([0,1,0])); r=dict(torso=t,head=M(b['head'][i],hp+T@np.array([0,2.0,0])+b['head'][i]@np.array([0,.5,0])))
        for k,x in(('r',.5),('l',-.5)):
            h=hp+T@np.array([x,0,0]); d=b[k+'leg'][i]; L=2*b[k+'len'][i]; u=-d; fw=b[k+'toe'][i]; right=np.cross(fw,u); r[k+'l']=M(frame(right,u),h+d*(L-1))
            s=hp+T@np.array([3*x,1.8,0]); a=b[k+'arm'][i]; r[k+'a']=M(frame(T[:,0],-a),s+a*.8)
        out.append(r)
    return out
def local(c,b,idx,win=61):
    """heading = smoothed walking direction (or where the hips look when he stands)"""
    p=smooth(b['hips'][:,[0,2]],win); v=np.gradient(p,axis=0)*b['fps']; lk=-b['torso'][:,:,2][:,[0,2]]; lk=smooth(lk,win); sp=np.linalg.norm(v,axis=1); d=np.where(sp[:,None]>.6,v/np.maximum(sp,1e-6)[:,None],lk/np.linalg.norm(lk,axis=1)[:,None]); out=[]
    for i,r in zip(idx,rigs(c,idx,b=b)):
        z=np.array([-d[i,0],0,-d[i,1]]); Rm=np.stack([np.cross([0,1,0],z),[0,1,0],z],0); q=M(Rm,-Rm@np.array([p[i,0],0,p[i,1]])); out.append({k:q@m for k,m in r.items()})
    return out,sp
