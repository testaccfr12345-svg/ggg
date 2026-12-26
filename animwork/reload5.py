import json, numpy as np
from scipy.spatial.transform import Rotation as R
exec(open('styles.py').read().split('ST=[')[0].replace('L=3.072*0.4493','L=3.072*0.50'))
from geom import project
def cfm2(c): return cfm(c)
HOLD=cfm(json.load(open('hold4.json'))['HOLD'])
P=np.array([0.29,-0.54,-0.36])
def piv(rx,ry,rz,dx=0,dy=0,dz=0):
    M=np.eye(4); M[:3,:3]=R.from_euler('XYZ',[rx,ry,rz],degrees=True).as_matrix()
    T=np.eye(4); T[:3,3]=P+np.array([dx,dy,dz]); Ti=np.eye(4); Ti[:3,3]=-P; return T@M@Ti
TILT=piv(-1,-5,0)@piv(0,0,-5)
C0M=cfm([-0.0068,-0.0859,-0.4770,0.9998,0.0221,0.0028,0.0222,-0.9983,-0.0531,0.0016,0.0531,-0.9986])
LREST=cfm([-0.1916,-0.4165,-0.6440,0.9288,0.2885,0.2324,-0.3586,0.5424,0.7598,0.0931,-0.7890,0.6072])
HTIP=LREST[:3,3]+LREST[:3,1]*L/2
def tr(v): M=np.eye(4); M[:3,3]=v; return M
def key(keys,t):
    ks=[k[0] for k in keys]; vs=[np.array(k[1],float) for k in keys]
    if t<=ks[0]: return vs[0]
    if t>=ks[-1]: return vs[-1]
    i=max(j for j in range(len(ks)) if ks[j]<=t)
    u=(t-ks[i])/(ks[i+1]-ks[i]); u=u*u*(3-2*u)
    p0=vs[max(i-1,0)]; p1=vs[i]; p2=vs[i+1]; p3=vs[min(i+2,len(vs)-1)]
    m1=(p2-p0)*0.25; m2=(p3-p1)*0.25
    h00=2*u**3-3*u**2+1; h10=u**3-2*u**2+u; h01=-2*u**3+3*u**2; h11=u**3-u**2
    return h00*p1+h10*m1+h01*p2+h11*m2
def keyh(keys,t):
    ks=[k[0] for k in keys]; vs=[np.array(k[1],float) for k in keys]; n=len(ks)
    if t<=ks[0]: return vs[0]
    if t>=ks[-1]: return vs[-1]
    i=max(j for j in range(n) if ks[j]<=t); h=ks[i+1]-ks[i]; u=(t-ks[i])/h
    def tan(j):
        if j==0 or j==n-1: return vs[j]*0
        return (vs[j+1]-vs[j-1])/(ks[j+1]-ks[j-1])
    m1=tan(i)*h; m2=tan(i+1)*h
    return (2*u**3-3*u**2+1)*vs[i]+(u**3-2*u**2+u)*m1+(-2*u**3+3*u**2)*vs[i+1]+(u**3-u**2)*m2
CFG=json.load(open('r5cfg.json'))
GK=CFG['gun']; MK=CFG['mag']; EK=CFG['elbow']; GW=CFG['gripw']; GRIP=np.array(CFG['grip']); END=CFG['end']
def magpose(d,rock,tx,ty,tz):
    pv=(C0M@np.array([0,-0.276,0.15,1]))[:3]
    Rr=np.eye(4); Rr[:3,:3]=R.from_euler('X',rock,degrees=True).as_matrix()
    return tr([tx,ty,tz])@tr(pv)@Rr@tr(-pv)@C0M@tr([0,d,0])
FK=[[t,list(HTIP) if v=='H' else (list((magpose(0,0,0,0,0)@np.r_[CFG['grip'],1])[:3]) if v=='G' else v)] for t,v in CFG['free']]
def gripw(t):
    a,b,c,d=GW
    if t<a or t>d: return 0
    if t<b: u=(t-a)/(b-a); return u*u*(3-2*u)
    if t>c: u=1-(t-c)/(d-c); return u*u*(3-2*u)
    return 1
C0R=cfm([0.302885056,-1.27693939,0.532318115,0.966435313,-0.213839844,-0.142391533,0.25135532,0.90165329,0.351911753,0.0531350374,-0.375890821,0.925139308])
RL=2.156853437423706; RREST=C0R@tr([0,(3.072-RL)/2,0]); RTIP=RREST[:3,3]+RREST[:3,1]*RL/2
ER=np.array(CFG['relbow'])
def minrot(a,b):
    v=np.cross(a,b); c=float(np.dot(a,b))
    if np.linalg.norm(v)<1e-9: return np.eye(3)
    K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+K+K@K/(1+c)
G0=TILT@HOLD@IO
LR0=G0[:3,:3]@LREST[:3,:3]; E0=(G0@np.r_[LREST[:3,3]-LREST[:3,1]*L/2,1])[:3]
RR0=G0[:3,:3]@RREST[:3,:3]; ER0=(G0@np.r_[RREST[:3,3]-RREST[:3,1]*RL/2,1])[:3]
EK=[[t,list(E0+np.array(d))] for t,d in CFG['elbowd']]; RK=[[t,list(ER0+np.array(d))] for t,d in CFG['relbowd']]
def armcf(tc,E,R0,Ln):
    Y=tc-E; Y/=np.linalg.norm(Y); Rm=minrot(R0[:,1],Y)@R0
    A=np.eye(4); A[:3,:3]=Rm; A[:3,3]=tc-Rm[:,1]*Ln/2; return A
rows=[]; dbg=[]
n=int(END*30)+1
for j in range(n):
    t=j/30
    Off=piv(*keyh(GK,t)); RW=Off@HOLD; G=TILT@RW@IO
    mp=keyh(MK,t); mp[0]=max(mp[0],0); M=magpose(*mp)
    gt=(M@np.r_[GRIP,1])[:3]; ft=keyh(FK,t); w=gripw(t)
    tip=ft*(1-w)+gt*w
    tc=(G@np.r_[tip,1])[:3]
    Al=np.linalg.inv(G)@armcf(tc,keyh(EK,t),LR0,L)
    rc=(G@np.r_[RTIP,1])[:3]
    Bl=np.linalg.inv(G)@armcf(rc,keyh(RK,t),RR0,RL)
    aw=1
    mw=1 if CFG['mw'][0]<=t<=CFG['mw'][1] else 0
    r=[*RW[:3,3],*RW[:3,:3].ravel(),*Al[:3,3],*Al[:3,:3].ravel(),*M[:3,3],*M[:3,:3].ravel(),aw,mw,*Bl[:3,3],*Bl[:3,:3].ravel()]
    rows.append('{'+','.join('%.4f'%v for v in r)+'}')
    mb=(G@M@np.array([0,0.276,0,1]))[:3]
    dbg.append((round(t,2),np.round(project(tc)[0],2),np.round(project(mb)[0],2)))
mk=CFG['marks']
open('reload_table5.lua','w').write('local RELOAD = { fps = 30, refill = %.3f, magOut = %.3f, magIn = %.3f, frames = {%s} }\n'%(mk[2],mk[0],mk[1],','.join(rows)))
for d in dbg[::6]: print(*d)
