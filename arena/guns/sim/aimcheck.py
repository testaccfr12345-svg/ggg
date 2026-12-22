"""aimcheck.py TAG [GUNS] : where does the view point at the end compared with the old scripts? and how far does it lean on the way"""
import json,sys,os,numpy as np
def view(p):
    d=json.load(open(p)); c=np.array([f['cam'] for f in d['frames']]); t=np.array([f['t'] for f in d['frames']]); R=c[:,3:].reshape(-1,3,3)
    return t,np.degrees(np.stack([np.arcsin(np.clip(-R[:,1,2],-1,1)),np.arctan2(R[:,0,2],R[:,2,2]),np.arctan2(R[:,1,0],R[:,1,1])],1)),d
SC=['draw','reload','empty','cancel','fire1','burst','spam','switch','moverl']; bad=0
for g in (sys.argv[2].split(',') if len(sys.argv)>2 else ['AKM','USP','DEAGLE','R870','UZI']):
    for s in SC:
        a,b='runs/base/%s_%s.json'%(g,s),'runs/%s/%s_%s.json'%(sys.argv[1],g,s)
        if not(os.path.exists(a) and os.path.exists(b)): continue
        t0,v0,d0=view(a); t1,v1,d1=view(b); e=v1[-1]-v0[-1]; ok=abs(e[0])<0.12 and abs(e[1])<0.15 and abs(v1[-1][2])<0.02; bad+=not ok
        o=v1-v0[np.clip(np.searchsorted(t0,t1),0,len(t0)-1)]
        print('%-7s %-7s end pitch %+.3f yaw %+.3f roll %+.3f vs old | extra lean: pitch %+.2f..%+.2f yaw %+.2f..%+.2f roll %+.2f..%+.2f %s'%(g,s,e[0],e[1],v1[-1][2],o[:,0].min(),o[:,0].max(),o[:,1].min(),o[:,1].max(),v1[:,2].min(),v1[:,2].max(),'' if ok else '<<<'))
print('AIM OK' if not bad else 'AIM OFF: %d'%bad)
