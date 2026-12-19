import numpy as np
from scipy.spatial.transform import Rotation as R
exec(open('reload5.py').read().split("def keyh")[0])
def E(kind,u):
    u=min(max(u,0),1)
    if kind=='io': return u**3*(10-15*u+6*u*u)
    if kind=='snap': v=u**0.6; return v**3*(10-15*v+6*v*v)
    if kind=='out': return 1-(1-u)**3
    if kind=='out2': return 1-(1-u)**2
    if kind=='in2': return u*u
    return u
def seg(keys,t):
    if t<=keys[0][0]: return np.array(keys[0][1],float)
    for a,b in zip(keys,keys[1:]):
        if t<=b[0]:
            k=E(b[2] if len(b)>2 else 'io',(t-a[0])/(b[0]-a[0]))
            return np.array(a[1],float)*(1-k)+np.array(b[1],float)*k
    return np.array(keys[-1][1],float)
def jolt(t,t0,amp,f=8,d=13):
    if t<t0: return 0
    x=t-t0; return amp*np.exp(-d*x)*np.sin(2*np.pi*f*x)
def cr(pts,s):
    n=len(pts)-1
    if n==1: return pts[0]*(1-s)+pts[1]*s
    x=s*n; i=min(int(x),n-1); u=x-i
    p0=pts[max(i-1,0)]; p1=pts[i]; p2=pts[i+1]; p3=pts[min(i+2,n)]
    return 0.5*((2*p1)+(-p0+p2)*u+(2*p0-5*p1+4*p2-p3)*u*u+(-p0+3*p1-3*p2+p3)*u**3)
C0R=cfm([0.302885056,-1.27693939,0.532318115,0.966435313,-0.213839844,-0.142391533,0.25135532,0.90165329,0.351911753,0.0531350374,-0.375890821,0.925139308])
RL=2.156853437423706; RREST=C0R@tr([0,(3.072-RL)/2,0]); RTIP=RREST[:3,3]+RREST[:3,1]*RL/2
GRIPP=np.array([-0.07,0.08,0.04])
def magpose2(d,rock,tx=0,ty=0,tz=0):
    pv=(C0M@np.array([0,-0.276,0.19,1]))[:3]
    Rr=np.eye(4); Rr[:3,:3]=R.from_euler('X',rock,degrees=True).as_matrix()
    return tr([tx,ty,tz])@tr(pv)@Rr@tr(-pv)@C0M@tr([0,d,0])
GS=(magpose2(0,0)@np.r_[GRIPP,1])[:3]
MID1=(HTIP+GS)/2+np.array([-0.09,-0.03,0.04]); MID2=(HTIP+GS)/2+np.array([-0.1,-0.01,0.05])
C=[3,2.5,-10,-0.02,0.045,0.03]
GUN=[[0,[0,0,0,0,0,0]],[0.05,[-0.4,0.3,-0.6,0,-0.004,0],'in2'],[0.3,C,'snap'],[0.4,[2.6,2.8,-10.8,-0.02,0.043,0.026]],[0.5,[2.8,2.4,-10.2,-0.02,0.044,0.03]],[0.62,[3.4,2.5,-10.8,-0.02,0.05,0.03],'out2'],[0.9,[3.0,2.2,-9.6,-0.02,0.046,0.03]],[1.25,[3.3,2.7,-10.4,-0.02,0.047,0.03]],[1.48,[3.6,3.2,-12,-0.025,0.04,0.035]],[1.62,[3.3,3,-11.5,-0.025,0.041,0.035]],[1.70,[4.4,3,-11.8,-0.025,0.05,0.035],'in2'],[1.76,[3.6,3,-11.3,-0.025,0.044,0.035],'out'],[1.80,[4.0,3,-11.4,-0.025,0.048,0.035]],[1.87,[3.0,2.8,-10.8,-0.025,0.04,0.034]],[1.96,[3.2,2.8,-10.5,-0.025,0.043,0.033]],[2.3,[-0.5,-0.3,0.7,0,-0.004,0],'snap'],[2.45,[0.15,0,-0.15,0,0.001,0]],[2.55,[0,0,0,0,0,0]]]
MAG=[[0,[0,0,0,0,0]],[0.38,[0,0,0,0,0]],[0.47,[0,13,0,0,0],'out2'],[0.51,[0,10,0,0,0]],[0.56,[0.01,15,0,0,0]],[0.62,[0.12,17,0,0,0],'in2'],[0.72,[0.34,22,-0.05,-0.12,0.06],'lin'],[0.9,[0.34,34,-0.17,-0.6,0.28],'out'],[1.25,[0.34,30,-0.15,-0.58,0.27]],[1.48,[0.09,19,-0.01,-0.02,0.01],'snap'],[1.54,[0.07,18,0.012,0,0]],[1.58,[0.045,17,0,0,0]],[1.62,[0.04,17,0,0,0]],[1.70,[0,0,0,0,0],'in2']]
HAND=[[0,['H']],[0.06,[('H',(-0.01,0.025,0.015))],'out2'],[0.27,[('A',MID1),('G',(0,0.02,0))],'snap'],[0.33,[('G',(0,0,0))]],[0.38,[('G',(0,0,-0.008))]],[0.42,[('G',(0,0,0))]],[1.70,[('G',(0,0,0))]],[1.74,[('G',(0,0.06,0.02))],'out'],[1.79,[('G',(0,0.03,0))],'in2'],[1.83,[('G',(0,0,0))]],[1.88,[('G',(0,0.005,0))]],[1.93,[('G',(0,0.05,0.02))],'out2'],[2.2,[('A',MID2),('H',(0,-0.02,0.02))],'snap'],[2.32,[('H',(0.006,0.004,-0.006))]],[2.45,['H']],[2.55,['H']]]
ELB=[[0,[0,0,0]],[0.27,[0.05,0.04,0],'snap'],[0.5,[0.04,0.02,0.03]],[0.9,[-0.08,-0.06,0.26],'out'],[1.25,[-0.07,-0.07,0.25]],[1.48,[0.05,0.03,0.01],'snap'],[1.9,[0.06,0.05,0]],[2.3,[0.005,0,0],'snap'],[2.55,[0,0,0]]]
WR=[[0,[0]],[0.27,[-8],'snap'],[0.47,[-14]],[0.62,[-6]],[0.9,[-20]],[1.48,[-12],'snap'],[1.7,[-4]],[1.9,[-6]],[2.3,[2],'snap'],[2.45,[0]]]
RELB=[[0,[0,0,0]],[0.3,[0.02,-0.02,0.02],'snap'],[1.48,[0.03,-0.03,0.02]],[2.3,[0,0,0],'snap']]
END=2.55
def PT(sp,t,M):
    if sp=='H': return HTIP.copy()
    k,v=sp
    if k=='H': return HTIP+np.array(v)
    if k=='A': return np.array(v,float)
    return (M@np.r_[GRIPP+np.array(v),1])[:3]
def hand(t,M):
    if t<=0: return HTIP.copy()
    for a,b in zip(HAND,HAND[1:]):
        if t<=b[0]:
            s=E(b[2] if len(b)>2 else 'io',(t-a[0])/(b[0]-a[0]))
            pts=[PT(a[1][-1],t,M)]+[PT(x,t,M) for x in b[1]]
            return cr(pts,s)
    return HTIP.copy()
def minrot(a,b):
    v=np.cross(a,b); c=float(np.dot(a,b))
    if np.linalg.norm(v)<1e-9: return np.eye(3)
    K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+K+K@K/(1+c)
G0=TILT@HOLD@IO
LR0=G0[:3,:3]@LREST[:3,:3]; E0=(G0@np.r_[LREST[:3,3]-LREST[:3,1]*L/2,1])[:3]
RR0=G0[:3,:3]@RREST[:3,:3]; ER0=(G0@np.r_[RREST[:3,3]-RREST[:3,1]*RL/2,1])[:3]
def armcf(tc,El,R0,Ln,roll=0):
    Y=tc-El; Y/=np.linalg.norm(Y); Rm=minrot(R0[:,1],Y)@R0
    Rm=R.from_rotvec(Y*np.radians(roll)).as_matrix()@Rm
    A=np.eye(4); A[:3,:3]=Rm; A[:3,3]=tc-Rm[:,1]*Ln/2; return A
rows=[]; TIPS=[]
for j in range(int(END*30)+1):
    t=j/30; env=np.sin(np.pi*t/END)
    g=seg(GUN,t)
    g[0]+=jolt(t,1.70,1.2)+jolt(t,1.80,0.6,9,15)+jolt(t,0.62,0.5,7,12)+0.15*np.sin(2*np.pi*0.7*t+1)*env
    g[4]+=jolt(t,1.70,0.004)+jolt(t,1.80,0.002,9,15)+0.0015*np.sin(2*np.pi*0.9*t)*env
    g[2]+=0.2*np.sin(2*np.pi*0.55*t+2)*env
    Off=piv(*g); RW=Off@HOLD; G=TILT@RW@IO
    mp=seg(MAG,t); mp[0]=max(mp[0],0); M=magpose2(*mp)
    tip=hand(t,M); tc=(G@np.r_[tip,1])[:3]; TIPS.append(tc)
    Al=np.linalg.inv(G)@armcf(tc,E0+seg(ELB,t),LR0,L,seg(WR,t)[0])
    rc=(G@np.r_[RTIP,1])[:3]; Bl=np.linalg.inv(G)@armcf(rc,ER0+seg(RELB,t),RR0,RL)
    mw=1 if 0.36<=t<=1.75 else 0
    r=[*RW[:3,3],*RW[:3,:3].ravel(),*Al[:3,3],*Al[:3,:3].ravel(),*M[:3,3],*M[:3,:3].ravel(),1,mw,*Bl[:3,3],*Bl[:3,:3].ravel()]
    rows.append('{'+','.join('%.4f'%v for v in r)+'}')
open('reload_table7.lua','w').write('local RELOAD = { fps = 30, refill = %.3f, magOut = %.3f, magIn = %.3f, frames = {%s} }\n'%(1.70,0.46,1.68,','.join(rows)))
T=np.array(TIPS); sp=np.linalg.norm(np.diff(T,axis=0),axis=1)*30
print(' '.join('%.1f'%x for x in sp)); print('first row arm vs LREST', np.abs(np.array([float(x) for x in rows[0].strip('{}').split(',')][12:24])-np.r_[LREST[:3,3],LREST[:3,:3].ravel()]).max().round(4))
