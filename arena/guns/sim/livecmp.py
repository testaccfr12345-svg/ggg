"""livecmp.py : is the motion in the real engine the same as in the simulator?"""
import json,sys,numpy as np
from metrics import *
def rot(m): return np.array(m).reshape(3,3)
def ang(a,b): c=(np.trace(a.T@b)-1)/2; return np.degrees(np.arccos(np.clip(c,-1,1)))
for live,run,part,t0 in (('live_usp.json','USP_reload','Frame',2.1),('live_sg.json','R870_fire1','Gun',1.3)):
    L=json.load(open(live)); R=np.array(L['rows']); tl=R[:,0]-L['at']; Pl=R[:,1:4]; Ml=R[:,4:13].reshape(-1,3,3)
    d=json.load(open('runs/new/%s.json'%run)); T,P,M,V=series(d,part); t=T-t0
    best=None
    for sh in np.arange(-0.06,0.08,0.002):
        e=[]
        for i in range(len(tl)):
            if tl[i]<-0.1 or tl[i]>1.45: continue
            j=np.argmin(np.abs(t-(tl[i]+sh)))
            e.append(np.linalg.norm(P[j]-Pl[i]))
        m=np.mean(e)
        if best is None or m<best[0]: best=(m,sh,max(e))
    sh=best[1]; e=[];r=[]
    for i in range(len(tl)):
        if tl[i]<-0.1 or tl[i]>1.45: continue
        a=tl[i]+sh; j=np.clip(np.searchsorted(t,a),1,len(t)-1); f=np.clip((a-t[j-1])/(t[j]-t[j-1]),0,1)
        e.append(np.linalg.norm(P[j-1]*(1-f)+P[j]*f-Pl[i])); r.append(min(ang(M[j-1],Ml[i]),ang(M[j],Ml[i])))
    print('%-12s shift %.3f s | position off: mean %.4f max %.4f studs | rotation off: mean %.2f max %.2f deg | range of motion %.3f studs'%(run,sh,np.mean(e),max(e),np.mean(r),max(r),np.ptp(P[(t>-0.1)&(t<1.45)],axis=0).max()))
