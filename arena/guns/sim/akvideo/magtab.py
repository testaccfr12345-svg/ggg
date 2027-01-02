"""magtab.py : the NEW magazine in his video. th = angle on the screen of base->lips (degrees, up = plus), L = lips (px), B = base (px), d = distance of the given end (studs, his lens), face = how far it is rolled so that the back shows"""
import numpy as np
from reloadgen import *
D=np.load('facts.npz'); G,M=D['G'],D['M']; I=np.linalg.inv(G)
LL,BB=np.array([-.005,.19,-.38]),np.array([-.01,-.2975,-.6275]); LEN=np.linalg.norm(LL-BB); AG=(LL-BB)/LEN; NG=np.array([-1.,0,0]); NG-=AG*(NG@AG); NG/=np.linalg.norm(NG); FG=np.cross(NG,AG)
K1=F1/F0
def cam(px,d): return np.array([px[0]*d/F0,-px[1]*d/F0,-d*K1])
# hidden lips: (tau, 'L', lips px, lips d, screen angle, slope away (+ = lips further than base), face)  | both seen: (tau, 'B', base px, base d, lips px, face)
TAB=[(.200,'L',(190,760),.66,-4,0,0),(.233,'L',(185,480),.64,-4,0,0),(.267,'L',(180,372),.63,-3,0,0),(.300,'L',(175,335),.62,-2,0,0),(.350,'L',(172,328),.62,-2,0,0),(.433,'L',(172,328),.62,-3,0,0),(.483,'L',(172,345),.62,-10,0,0),(.500,'L',(172,352),.63,-14,0,0),
(.517,'L',(175,300),.76,-13,.05,4),(.533,'L',(165,262),.90,-11,.10,8),(.550,'L',(150,228),1.02,-5,.14,12),(.567,'L',(118,200),1.14,3,.18,18),(.583,'B',(-172,186),1.24,(55,133),20,1),(.600,'B',(-187,175),1.36,(12,100),28,1),(.633,'B',(-213,190),1.40,(-46,80),38,1),(.667,'B',(-220,236),1.46,(-104,100),46,1),(.700,'B',(-229,266),1.48,(-133,113),48,1),(.767,'B',(-240,318),1.48,(-119,167),42,1),(.833,'B',(-211,312),1.50,(-56,195),30,-1),(.867,'B',(-182,288),1.58,(-34,178),20,-1),(.900,'B',(-152,257),1.64,(-8,177),10,-1),(.933,'B',(-114,226),1.56,(32,172),4,-1),(.967,'B',(-84,207),1.42,(56,175),0,-1),(1.0,'B',(-37,200),1.30,(80,186),0,-1)]
def pose(e):
    if e[1]=='L':
        _,_,p,d,th,away,face=e; Lc=cam(p,d); a=np.array([np.cos(np.radians(th)),np.sin(np.radians(th)),0]); a=a*np.sqrt(1-away**2)+np.array([0,0,-away]); Bc=Lc-a*LEN
    else:
        _,_,b,d,l,face,sg=e; Bc=cam(b,d); r=np.array([l[0]/F0,-l[1]/F0,-K1]); A=r@r; Bq=-2*r@Bc; C=Bc@Bc-LEN**2; q=Bq*Bq-4*A*C; dl=(-Bq+sg*np.sqrt(max(q,0)))/(2*A); Lc=r*dl; a=(Lc-Bc)/np.linalg.norm(Lc-Bc)
    mid=(Bc+Lc)/2; c=-mid/np.linalg.norm(mid); n=c-a*(c@a); n/=np.linalg.norm(n); f=np.cross(n,a); ph=np.radians(face); n2=np.cos(ph)*n+np.sin(ph)*f; f2=np.cos(ph)*f-np.sin(ph)*n
    R=np.stack([n2,f2,a],1)@np.stack([NG,FG,AG],1).T; m=np.eye(4); m[:3,:3]=R; m[:3,3]=mid-R@((LL+BB)/2); return m # turns gun space (magazine in its place) into the camera
def gunat(tau):
    T=sorted(GV); 
    if not hasattr(gunat,'c'): gunat.c={t:tomine(GV[t])[0] for t in T}
    from scipy.spatial.transform import Slerp
    x=np.clip(tau,T[0],T[-1]); P=np.array([gunat.c[t][:3,3] for t in T]); S=Slerp(T,Ro.from_matrix([gunat.c[t][:3,:3] for t in T])); m=np.eye(4); m[:3,:3]=S(x).as_matrix(); m[:3,3]=[np.interp(x,T,P[:,k]) for k in range(3)]; return m
def split(Mg): # magazine in gun space -> magP, tilt, yaw, roll of the script
    from scipy.optimize import least_squares
    R0=M[:3,:3]; f=lambda v:Ro.from_euler('ZYX',[v[2],v[1],0],degrees=True).as_matrix()@R0@Ro.from_euler('x',v[0],degrees=True).as_matrix()
    Q=Mg[:3,:3]; best=None
    for z0 in (0,-60,-90,60):
        for a0 in (0,40,-40,90):
            s=least_squares(lambda v:(f(v)-Q).ravel(),[a0,0,z0]); 
            if s.cost<1e-8 and (best is None or np.abs(s.x).sum()<np.abs(best).sum()): best=s.x
    return Mg[:3,3]-M[:3,3],best
def hook(tilt,extra=(0,0,0)):
    LUG=np.array([0,.10,-.50])-M[:3,3]; R=Ro.from_euler('x',tilt,degrees=True).as_matrix(); m=np.eye(4); m[:3,:3]=Ro.from_euler('x',tilt,degrees=True).as_matrix()@M[:3,:3]; m[:3,3]=M[:3,3]+LUG-R@LUG+extra; return m
if __name__=='__main__':
    for tau,ti in ((1.0,25),(1.067,29),(1.133,45),(1.2,52),(1.3,50),(1.333,30),(1.467,0)):
        m=gunat(tau)@hook(ti)@np.linalg.inv(M); q=(m@np.c_[np.array([LL,BB]),[1,1]].T).T[:,:3]; print('hooked',tau,ti,'lips px',np.round(pj(q[:1],F1)[0]),'d %.2f'%-q[0,2],'base px',np.round(pj(q[1:],F1)[0]),'d %.2f'%-q[1,2])
    for t in(.35,.5): g=gunat(t); c=g@np.array([0,.07,-.27,1]); print('catch at',t,np.round(c[:3],3),'px',np.round(pj(c[None,:3],F1)[0]))
    for e in TAB:
        m=pose(e); g=gunat(e[0]); Mg=np.linalg.inv(g)@m@M; p,r=split(Mg); hand=np.linalg.inv(g)@m@np.array([-.089,-.305,-.495,1]); hc=m@np.array([-.089,-.305,-.495,1]); print('%.3f'%e[0],'magP',np.round(p,3),'tilt %.0f yaw %.0f roll %.0f'%tuple(r),'| hand in camera',np.round(hc[:3],2),'px',np.round(pj(hc[None,:3],F1)[0]))
