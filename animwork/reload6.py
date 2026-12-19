import json, numpy as np
from scipy.spatial.transform import Rotation as R
exec(open('reload5.py').read().split("def keyh")[0])
def E(kind,u):
    u=min(max(u,0),1)
    if kind=='io': return u**3*(10-15*u+6*u*u)
    if kind=='snap': v=u**0.6; return v**3*(10-15*v+6*v*v)
    if kind=='out': return 1-(1-u)**3
    if kind=='out2': return 1-(1-u)**2
    if kind=='in': return u**3
    if kind=='in2': return u*u
    return u
def seg(keys,t):
    if t<=keys[0][0]: return np.array(keys[0][1],float)
    for a,b in zip(keys,keys[1:]):
        if t<=b[0]:
            u=(t-a[0])/(b[0]-a[0]); k=E(b[2] if len(b)>2 else 'io',u)
            return np.array(a[1],float)*(1-k)+np.array(b[1],float)*k
    return np.array(keys[-1][1],float)
def jolt(t,t0,amp,f=9,d=14):
    if t<t0: return 0
    x=t-t0; return amp*np.exp(-d*x)*np.sin(2*np.pi*f*x)
C=[3.5,2.5,-11,-0.02,0.045,0.03]
GUN=[[0,[0,0,0,0,0,0]],[0.06,[0.3,0.3,-0.8,0,0.002,0],'in2'],[0.3,C,'snap'],[0.38,C],[0.52,[2.6,2.5,-12,-0.02,0.038,0.03],'out'],[0.75,[3.2,2.2,-10.5,-0.02,0.044,0.03],'io'],[1.1,[3.6,2.6,-11.2,-0.02,0.046,0.03],'io'],[1.38,C,'io'],[1.52,[4.2,2.5,-11.5,-0.02,0.05,0.03],'out'],[1.7,[3,2,-9.5,-0.02,0.04,0.025],'io'],[2.0,[-0.4,-0.2,0.6,0,-0.004,0],'out'],[2.25,[0,0,0,0,0,0],'io']]
MAG=[[0,[0,0,0,0,0]],[0.3,[0,0,0,0,0]],[0.4,[0,16,0,0,0],'out'],[0.48,[0.08,18,0,0,0],'in2'],[0.62,[0.34,22,-0.04,-0.12,0.06],'lin'],[0.82,[0.34,32,-0.16,-0.58,0.26],'snap'],[1.12,[0.34,30,-0.14,-0.55,0.24]],[1.36,[0.07,16,0,0,0],'snap'],[1.43,[0.05,15,0,0,0],'io'],[1.53,[0,0,0,0,0],'in2']]
GW=[[0,[0]],[0.04,[0]],[0.26,[1],'snap'],[1.57,[1]],[1.64,[0],'in2']]
FREE=[[0,'H'],[1.57,'G'],[1.68,'R',"out"],[1.92,'H','out'],[2.25,'H']]
ELB=[[0,[0,0,0]],[0.26,[0.05,0.04,0.0],'out'],[0.45,[0.03,0.01,0.05]],[0.8,[-0.08,-0.06,0.26],'out'],[1.12,[-0.07,-0.07,0.25]],[1.38,[0.05,0.04,0],'out'],[1.6,[0.06,0.05,0]],[1.95,[0,0,0],'out'],[2.25,[0,0,0]]]
RELB=[[0,[0,0,0]],[0.3,[0.02,-0.02,0.02],'out'],[1.6,[0.02,-0.02,0.02]],[2.1,[0,0,0],'io']]
GRIPP=np.array([-0.07,0.08,0.04])
def minrot(a,b):
    v=np.cross(a,b); c=float(np.dot(a,b))
    if np.linalg.norm(v)<1e-9: return np.eye(3)
    K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+K+K@K/(1+c)
def magpose2(d,rock,tx,ty,tz):
    pv=(C0M@np.array([0,-0.276,0.19,1]))[:3]
    Rr=np.eye(4); Rr[:3,:3]=R.from_euler('X',rock,degrees=True).as_matrix()
    return tr([tx,ty,tz])@tr(pv)@Rr@tr(-pv)@C0M@tr([0,d,0])
C0R=cfm([0.302885056,-1.27693939,0.532318115,0.966435313,-0.213839844,-0.142391533,0.25135532,0.90165329,0.351911753,0.0531350374,-0.375890821,0.925139308])
RL=2.156853437423706; RREST=C0R@tr([0,(3.072-RL)/2,0]); RTIP=RREST[:3,3]+RREST[:3,1]*RL/2
G0=TILT@HOLD@IO
LR0=G0[:3,:3]@LREST[:3,:3]; E0=(G0@np.r_[LREST[:3,3]-LREST[:3,1]*L/2,1])[:3]
RR0=G0[:3,:3]@RREST[:3,:3]; ER0=(G0@np.r_[RREST[:3,3]-RREST[:3,1]*RL/2,1])[:3]
def armcf(tc,El,R0,Ln):
    Y=tc-El; Y/=np.linalg.norm(Y); Rm=minrot(R0[:,1],Y)@R0
    A=np.eye(4); A[:3,:3]=Rm; A[:3,3]=tc-Rm[:,1]*Ln/2; return A
END=2.25; rows=[]; TIPS=[]
for j in range(int(END*30)+1):
    t=j/30
    g=seg(GUN,t); g[0]+=jolt(t,1.53,1.6); g[4]+=jolt(t,1.53,0.006); g[0]+=jolt(t,0.4,-0.8,7,12); g[4]+=jolt(t,0.4,-0.004,7,12)
    Off=piv(*g); RW=Off@HOLD; G=TILT@RW@IO
    mp=seg(MAG,t); mp[0]=max(mp[0],0); M=magpose2(*mp)
    w=seg(GW,t)[0]; gt=(M@np.r_[GRIPP,1])[:3]
    if t<1.57: ft=HTIP
    else:
        Mi=magpose2(0,0,0,0,0); gs=(Mi@np.r_[GRIPP,1])[:3]; rel=gs+np.array([-0.01,-0.07,-0.03])
        u=(t-1.57)/0.11
        if u<1: ft=gs*(1-E('snap',u))+rel*E('snap',u)
        else: ft=rel*(1-E('snap',(t-1.68)/0.3))+HTIP*E('snap',(t-1.68)/0.3)
        w=0
    tip=ft*(1-w)+gt*w
    tc=(G@np.r_[tip,1])[:3]; TIPS.append(tc)
    Al=np.linalg.inv(G)@armcf(tc,E0+seg(ELB,t),LR0,L)
    rc=(G@np.r_[RTIP,1])[:3]; Bl=np.linalg.inv(G)@armcf(rc,ER0+seg(RELB,t),RR0,RL)
    mw=1 if 0.28<=t<=1.6 else 0
    r=[*RW[:3,3],*RW[:3,:3].ravel(),*Al[:3,3],*Al[:3,:3].ravel(),*M[:3,3],*M[:3,:3].ravel(),1,mw,*Bl[:3,3],*Bl[:3,:3].ravel()]
    rows.append('{'+','.join('%.4f'%v for v in r)+'}')
open('reload_table6.lua','w').write('local RELOAD = { fps = 30, refill = %.3f, magOut = %.3f, magIn = %.3f, frames = {%s} }\n'%(1.53,0.36,1.5,','.join(rows)))
T=np.array(TIPS); sp=np.linalg.norm(np.diff(T,axis=0),axis=1)*30
print('tip speed', ' '.join('%.1f'%x for x in sp))
