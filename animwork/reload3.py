import json, numpy as np
from scipy.spatial.transform import Rotation as Rot, Slerp
from scipy.interpolate import CubicSpline
from armtrack import unpack, L, project, unproject
from smooth_tabs import smooth
K=0.64
D=np.load('reload_np.npy',allow_pickle=True).item()
G=D['G']; fr=list(D['fr']); F0=fr[0]
IDLE_OLD=np.load('idle_old.npy'); GH=np.load('hold_sil2.npy')
d={int(k):v for k,v in {**json.load(open('arm_A.json')),**json.load(open('arm_B.json'))}.items()}
def armA(x):
    H,Y,roll=unpack(np.array(x))
    x0=np.cross(Y,[0,0,1.]); x0/=np.linalg.norm(x0); z0=np.cross(x0,Y)
    R=np.stack([x0,Y,z0],1)@Rot.from_euler('y',roll).as_matrix()
    A=np.eye(4); A[:3,:3]=R; A[:3,3]=(H-R[:,1]*L/2)*K; return A
keys={k:armA(v[0]) for k,v in d.items() if v and (572<=k<=610 or 658<=k<=738)}
hold_local=np.linalg.inv(GH)@keys[730]
for k in (572,738): pass
keys[566]=G[0]@hold_local; keys[742]=G[-1]@hold_local
hid=np.eye(4); hid[:3,:3]=keys[610][:3,:3]; H=unproject(np.array([0.2,1.6]),1.1); hid[:3,3]=H-hid[:3,1]*L*K/2
keys[634]=hid
ks=sorted(keys)
R0=Rot.from_matrix(keys[ks[0]][:3,:3])
RV=[];prev=None
for k in ks:
    r=(R0.inv()*Rot.from_matrix(keys[k][:3,:3])).as_rotvec()
    if prev is not None:
        a=np.linalg.norm(r)
        if a>1e-6:
            for m in (-1,1):
                r2=r*(1+m*2*np.pi/a)
                if np.linalg.norm(r2-prev)<np.linalg.norm(r-prev): r=r2
    RV.append(r); prev=r
P=np.array([keys[k][:3,3] for k in ks])
fa=np.arange(F0,fr[-1]+1)
Pi=CubicSpline(ks,P,axis=0)(fa); RVi=CubicSpline(ks,np.array(RV),axis=0)(fa)
ARMs=[]
for i in range(len(fa)):
    A=np.eye(4); A[:3,:3]=(R0*Rot.from_rotvec(RVi[i])).as_matrix(); A[:3,3]=Pi[i]; ARMs.append(A)
ARMs=smooth(ARMs,1.6); ARMs[0]=keys[566]; ARMs[-1]=keys[742]
ARM={int(f):ARMs[i] for i,f in enumerate(fa)}
def cfm(c):
    M=np.eye(4); M[:3,3]=c[:3]; M[:3,:3]=np.array(c[3:]).reshape(3,3); return M
C0M=cfm([-0.0068,-0.0859,-0.4770,0.9998,0.0221,0.0028,0.0222,-0.9983,-0.0531,0.0016,0.0531,-0.9986])
def Gf(f): return G[f-F0]
OUT,IN=600,688
O1=np.linalg.inv(ARM[OUT])@Gf(OUT)@C0M
O2=np.linalg.inv(ARM[IN])@Gf(IN)@C0M
MAG={};MW={}
def tip(f): A=ARM[f]; return A[:3,3]+A[:3,1]*L*K/2
for f in fr:
    att=Gf(f)@C0M
    if f<OUT or f>IN: MAG[f]=att; MW[f]=0
    else:
        ref=OUT if f<634 else IN
        M=Gf(f)@C0M if f>=634 else Gf(OUT)@C0M
        M=M.copy(); M[:3,3]=Gf(ref)[:3,:3]@C0M[:3,3]+Gf(ref)[:3,3]+tip(f)-tip(ref); MAG[f]=M; MW[f]=1
np.save('reload3_np.npy',dict(G=G,ARM=ARM,MAG=MAG,MW=MW,fr=fr,K=K),allow_pickle=True)
inv=np.linalg.inv(IDLE_OLD)
def cfs(M): R=M[:3,:3]; t=M[:3,3]; return [t[0],t[1],t[2],*R.ravel()]
rows=[]
LNEW=3.072*0.50
SHIFT=np.eye(4); SHIFT[1,3]=(L*K-LNEW)/2
for j in range(0,len(fr),2):
    f=fr[j]; g=G[j]; Gi=np.linalg.inv(g)
    aw=min(1,max(0,(f-F0)/10)); aw=min(aw,max(0,(fr[-1]-f)/12)); aw=aw*aw*(3-2*aw)
    r=cfs(g@inv)+cfs(Gi@ARM[f]@SHIFT)+cfs(Gi@MAG[f])+[aw,MW[f]]
    rows.append('{'+','.join('%.4f'%v for v in r)+'}')
out='local RELOAD = { fps = 30, refill = %.3f, magOut = %.3f, magIn = %.3f, frames = {%s} }\n'%((IN-F0)/60,(OUT-F0)/60,(IN-4-F0)/60,','.join(rows))
open('reload_table3.lua','w').write(out)
print('ARM_SCALE',0.702*K,'HOLDARM',','.join('%.4f'%v for v in cfs(hold_local)), 'O1',np.round(O1[:3,3],2),'O2',np.round(O2[:3,3],2))
