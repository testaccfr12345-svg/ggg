import json, numpy as np
from scipy.spatial.transform import Rotation as Rot
from scipy.interpolate import CubicSpline
import newhold
from build_anim import fitM, P_H, SH, IDLE
from smooth_tabs import smooth
HOLDG=np.load('hold_sil2.npy'); IDLE_OLD=np.load('idle_old.npy')
R={int(k):np.array(v[0]) for k,v in {**json.load(open('chainA.json')),**json.load(open('chainB.json'))}.items()}
F0,F1=566,742
keys={}
for f in range(F0,578):
    q=SH[f]; keys[f]=fitM((q[0],q[1],q[2],q[3]),HOLDG,P_H,'H')[0]@HOLDG
for f,G in R.items():
    if 580<=f<=733: keys[f]=G
keys[F1]=HOLDG
ks=sorted(keys); R0=Rot.from_matrix(HOLDG[:3,:3])
P=np.array([keys[k][:3,3] for k in ks]); RV=np.array([(R0.inv()*Rot.from_matrix(keys[k][:3,:3])).as_rotvec() for k in ks])
fr=np.arange(F0,F1+1)
Pi=CubicSpline(ks,P,axis=0)(fr); RVi=CubicSpline(ks,RV,axis=0)(fr)
G=[]
for i in range(len(fr)):
    g=np.eye(4); g[:3,:3]=(R0*Rot.from_rotvec(RVi[i])).as_matrix(); g[:3,3]=Pi[i]; G.append(g)
G=smooth(G,2.0); G[0]=keys[F0]; G[-1]=HOLDG
def cfm(c):
    M=np.eye(4); M[:3,3]=c[:3]; M[:3,:3]=np.array(c[3:]).reshape(3,3); return M
C0M=cfm([-0.0068,-0.0859,-0.4770,0.9998,0.0221,0.0028,0.0222,-0.9983,-0.0531,0.0016,0.0531,-0.9986])
L=3.072*0.702
S=np.array([-1.7,-1.4,0.3])
def arm_from_hand(h):
    y=h-S; y/=np.linalg.norm(y); x=np.array([1.,0,0]); x=x-x.dot(y)*y; x/=np.linalg.norm(x); z=np.cross(x,y)
    A=np.eye(4); A[:3,:3]=np.stack([x,y,z],1); A[:3,3]=h-y*L/2; return A
def t2f(t): return int(round(t))-F0
HAND_ON_MAG=np.array([-0.13,-0.18,-0.05])
OFF=np.eye(4); OFF[:3,3]=[-1.4,-2.3,-0.9]
def smooth01(x): x=np.clip(x,0,1); return x*x*(3-2*x)
MAG=[];MW=[];ARM=[];AW=[]
for i,f in enumerate(fr):
    g=G[i]; att=g@C0M
    down=att.copy(); down[:3,3]=att[:3,3]+g[:3,:3]@np.array([0,-0.32,-0.04])
    if f<600: mag=att; mw=0
    elif f<606: mag=att.copy(); mag[:3,3]=att[:3,3]+(down[:3,3]-att[:3,3])*smooth01((f-600)/6); mw=1
    elif f<616:
        a=smooth01((f-606)/10); mag=down.copy(); mag[:3,3]=down[:3,3]*(1-a)+OFF[:3,3]*a; mw=1
    elif f<654: mag=down.copy(); mag[:3,3]=OFF[:3,3]; mw=1
    elif f<672:
        a=smooth01((f-654)/18); mag=down.copy(); mag[:3,3]=OFF[:3,3]*(1-a)+down[:3,3]*a; mw=1
    elif f<682: a=smooth01((f-672)/10); mag=att.copy(); mag[:3,3]=down[:3,3]*(1-a)+att[:3,3]*a; mw=1
    else: mag=att; mw=0
    hand=mag[:3,:3]@np.array([0,0,0])+mag[:3,3]+g[:3,:3]@HAND_ON_MAG
    proc=arm_from_hand(hand)
    if f<584: aw=0
    elif f<594: aw=smooth01((f-584)/10)
    elif f<688: aw=1
    elif f<708: aw=1-smooth01((f-688)/20)
    else: aw=0
    MAG.append(mag); MW.append(mw); ARM.append(proc); AW.append(aw)
inv=np.linalg.inv(IDLE_OLD)
def cfs(M): R=M[:3,:3]; t=M[:3,3]; return [t[0],t[1],t[2],*R.ravel()]
rows=[]
for i in range(0,len(fr),2):
    Gi=np.linalg.inv(G[i]); r=cfs(G[i]@inv)+cfs(Gi@ARM[i])+cfs(Gi@MAG[i])+[AW[i],MW[i]]
    rows.append('{'+','.join('%.4f'%v for v in r)+'}')
out='local RELOAD = { fps = 30, refill = %.3f, magOut = %.3f, magIn = %.3f, frames = {%s} }\n'%((682-F0)/60,(602-F0)/60,(680-F0)/60,','.join(rows))
open('reload_table.lua','w').write(out); print(len(rows),'rows',len(out),'chars', 'len s',(F1-F0)/60)
np.save('reload_np.npy',dict(G=G,ARM=ARM,MAG=MAG,AW=AW,MW=MW,fr=fr),allow_pickle=True)
