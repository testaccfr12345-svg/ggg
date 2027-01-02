"""posekit: builds a two hand rifle hold for the R6 soldier from a few numbers. HRP space: x right, y up, z back, origin = torso centre"""
import numpy as np
from npcview import *
BUTT=np.array([-.022,.20,1.57]); GRIP=np.array([-.02,-.12,.06])
def rx(M): return M[:3,:3]
def make(K=.70,B=-45,lean=0,butt=(.62,.70,-.52),pitch=0,yaw=0,roll=0,lh=1.75,dropR=.18,dropL=.30,pr=(1.5,.5,0),pl=(-1.5,.5,0),rollR=0,rollL=0,headP=-4,headY=0,headR=0,outR=0,outL=0,backR=0,sink=0,neckAt=(0,1.5,0)):
    root=CF(0,sink,0)@ang(0,B,0)@ang(lean,0,0); T=root; t3=lambda p:(T@np.append(p,1))[:3]
    G=ang(0,yaw,0)@ang(pitch,0,0)@ang(0,0,roll); Rg=rx(G); g0=t3(np.array(butt))-Rg@(BUTT*K); gun=np.eye(4); gun[:3,:3]=Rg; gun[:3,3]=g0; up=Rg[:,1]; right=Rg[:,0]; back=Rg[:,2]
    hr=g0+Rg@(GRIP*K)-up*dropR+right*outR+back*backR; hl=g0+Rg@(np.array([LG[0],LG[1]-.02,-lh])*np.array([K,K,K]))-up*dropL+right*outL
    def arm(P,h,tw):
        d=h-t3(np.array(P)); n=np.linalg.norm(d); d/=n; Y=-d; ref=rx(T)[:,0]; X=ref-Y*(ref@Y); 
        if np.linalg.norm(X)<.2: ref=back; X=ref-Y*(ref@Y)
        X/=np.linalg.norm(X); Z=np.cross(X,Y); M=np.eye(4); M[:3,:3]=np.column_stack([X,Y,Z])@rx(ang(0,tw,0)); M[:3,3]=h-d; return M,n
    A,nr=arm(pr,hr,rollR); L,nl=arm(pl,hl,rollL); iT=np.linalg.inv(T)
    neck=CF(*neckAt)@ang(headP,-B+headY,headR)
    P=dict(rs=iT@A,ls=iT@L,neck=neck,root=root,gun=np.linalg.inv(A)@gun); P['_reach']=(round(nr,2),round(nl,2)); return P
def show(L,out,**k):
    s=sheet([(n,make(**a),dict(K=a.get('K',.70))) for n,a in L],out,**k)
    for n,a in L: P=make(**a); print(n,P['_reach'],report(P,K=a.get('K',.70)))
    return s
