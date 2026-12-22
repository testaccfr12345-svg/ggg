"""akcmp.py : our AK reload against the measured Modern Warfare 2019 AK (time stretched to our beats, size scaled)"""
import json,sys,numpy as np, re
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
from metrics import *
S=float(sys.argv[2]) if len(sys.argv)>2 else 0.35
D='/tmp/claude-0/s/616169558719/scratchpad/refs2/ak/'
m=np.genfromtxt(D+'pose_mw_tac.csv',delimiter=',',names=True); t0=4.05+0.0
src=open('/home/user/ggg/arena/guns/AKClient.client.lua').read()
T,P,R,V=series(json.load(open('runs/%s/AKM_reload.json'%sys.argv[1])),'Gun'); k=(T>2.05)&(T<4.9); T=T[k]-2.1; P=P[k]; R=R[k]
G=np.array([0.0,-0.18,0.35]) # about where the right hand holds it, gun space
p=np.einsum('nij,j->ni',R,G)+P; p=p-p[0]; r=relrot(R,R[0])
# beats: MW time -> our time
a=np.array([0,.10,.52,.63,.70,.83,1.0,1.15,1.25,1.42,1.83,1.97,2.10,2.38]); b=np.array([0,.08,.265,.40,.47,.86,1.27,1.535,1.68,1.86,2.00,2.155,2.28,2.55])
fig,ax=plt.subplots(3,2,figsize=(17,11)); i0=2
off=np.argmin(np.abs(m['t']-4.10)) # hand opens
for c,(q,s,mine,n) in enumerate((('pitch',1,r[:,0],'pitch deg (+ up)'),('yaw',-1,r[:,1],'yaw deg (+ left)'),('roll',-1,r[:,2],'roll deg (- top tilts right)'),('gx',1/28,p[:,0],'x studs'),('gy',1/28,p[:,1],'y studs'),('gz',-1/28,p[:,2],'z studs (+ back)'))):
    A=ax[c%3][c//3]; tm=np.interp(m['t']-m['t'][off],a,b); A.plot(tm,(m[q]-m[q][off])*s*S,'k--',lw=1.4,label='MW2019 x %.2f'%S); A.plot(T,mine,'r-',lw=1.6,label='ours'); A.set_title(n); A.grid(alpha=.4); A.legend(fontsize=8)
    for x in (0.265,0.46,0.86,1.27,1.6,1.68,2.155): A.axvline(x,color='orange',lw=.6)
plt.tight_layout(); plt.savefig('img/c_akcmp.png',dpi=60)
