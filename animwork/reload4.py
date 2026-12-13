import json, numpy as np
from scipy.spatial.transform import Rotation as Rot, Slerp
exec(open('styles.py').read().split('ST=[')[0].replace('L=3.072*0.4493','L=3.072*0.50'))
D=np.load('reload3_np.npy',allow_pickle=True).item()
Gv=D['G']; ARMv=D['ARM']; fr=list(D['fr']); F0=fr[0]; K=D['K']
GN=gun((0.29,-0.54,-0.36),6,0,-12)
HOLDARM=arm(GN,(-0.01,0.14,-1.0),(-0.25,-1.85,0.3))
G0=Gv[0]; S=0.3
def cfm(c):
    M=np.eye(4); M[:3,3]=c[:3]; M[:3,:3]=np.array(c[3:]).reshape(3,3); return M
C0M=cfm([-0.0068,-0.0859,-0.4770,0.9998,0.0221,0.0028,0.0222,-0.9983,-0.0531,0.0016,0.0531,-0.9986])
LOLD=3.072*0.702*K; LNEW=3.072*0.50
SH=np.eye(4); SH[1,3]=(LOLD-LNEW)/2
def s01(x): x=np.clip(x,0,1); return x*x*(3-2*x)
GNs=[];ARMl=[];TIPl=[]
for i,f in enumerate(fr):
    Dl=np.linalg.inv(G0)@Gv[i]
    rv=Rot.from_matrix(Dl[:3,:3]).as_rotvec()*S
    Ds=np.eye(4); Ds[:3,:3]=Rot.from_rotvec(rv).as_matrix(); Ds[:3,3]=Dl[:3,3]*S
    GNs.append(GN@Ds)
    A=np.linalg.inv(Gv[i])@ARMv[f]@SH
    ARMl.append(A); TIPl.append(A[:3,3]+A[:3,1]*LNEW/2)
OUT,IN=600,688
down=C0M[:3,:3]@np.array([0,1.,0]); down/=np.linalg.norm(down)
def magat(d,rock):
    M=C0M.copy(); M[:3,3]=C0M[:3,3]+down*d
    M[:3,:3]=Rot.from_rotvec(np.array([1.,0,0])*np.radians(rock)).as_matrix()@C0M[:3,:3]; return M
idx={f:i for i,f in enumerate(fr)}
O1,O2=OUT+8,IN-12
MAG=[];MW=[]
for i,f in enumerate(fr):
    if f<OUT or f>=IN: MAG.append(C0M); MW.append(0); continue
    MW.append(1)
    if f<=O1: MAG.append(magat(0.32*s01((f-OUT)/(O1-OUT)),0)); continue
    if f>=O2:
        a=s01((f-O2)/(IN-O2)); MAG.append(magat(0.34*(1-a),14*(1-a))); continue
    if f<634:
        M=magat(0.32,0); M[:3,3]+=TIPl[i]-TIPl[idx[O1]]
    else:
        M=magat(0.34,14); M[:3,3]+=TIPl[i]-TIPl[idx[O2]]
    MAG.append(M)
def cfs(M): return [*M[:3,3],*M[:3,:3].ravel()]
rows=[]
for j in range(0,len(fr),2):
    f=fr[j]
    aw=min(1,max(0,(f-F0)/12)); aw=min(aw,max(0,(fr[-1]-f)/14)); aw=aw*aw*(3-2*aw)
    r=cfs(GNs[j]@np.linalg.inv(IO))+cfs(ARMl[j])+cfs(MAG[j])+[aw,MW[j]]
    rows.append('{'+','.join('%.4f'%v for v in r)+'}')
out='local RELOAD = { fps = 30, refill = %.3f, magOut = %.3f, magIn = %.3f, frames = {%s} }\n'%((IN-F0)/60,(OUT-F0)/60,(IN-4-F0)/60,','.join(rows))
open('reload_table4.lua','w').write(out)
json.dump({'HOLD':cfs(GN@np.linalg.inv(IO)),'ARM':cfs(HOLDARM)},open('hold4.json','w'))
np.save('reload4_np.npy',dict(G=GNs,ARM=ARMl,MAG=MAG,fr=fr),allow_pickle=True)
from geom import project
for j in range(0,len(fr),8):
    t=GNs[j][:3,:3]@TIPl[j]+GNs[j][:3,3]; m=GNs[j]@MAG[j]
    print(fr[j],np.round(project(t)[0],2),round(-t[2],2),'mag',np.round(project(m[:3,3])[0],2))
