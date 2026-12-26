"""holdcheck.py TAG : is the resting hold still the approved one? compares idle (mean of 2.5-6 s) with runs/base"""
import json,sys,numpy as np
from metrics import *
def mean_pose(d,name):
    T,P,R,V=series(d,name); k=T>2.5
    if k.sum()==0: return None
    M=R[k].mean(0); u,_,vt=np.linalg.svd(M); return P[k].mean(0),u@vt
bad=0
for g in (sys.argv[2].split(',') if len(sys.argv)>2 else ['AKM','USP','USPSD','DEAGLE','GOLD','R870','UZI']):
    try: a=json.load(open('runs/base/%s_idle.json'%g)); b=json.load(open('runs/%s/%s_idle.json'%(sys.argv[1],g)))
    except FileNotFoundError: continue
    s=''
    for n in [FRAME[g],'RightArm','LeftArm']+([MAG[g]] if MAG[g] else []):
        x,y=mean_pose(a,n),mean_pose(b,n)
        if x is None or y is None: s+=' %s:-'%n; continue
        dp=np.linalg.norm(x[0]-y[0]); da=np.degrees(np.arccos(np.clip((np.trace(x[1].T@y[1])-1)/2,-1,1))); ok=dp<0.006 and da<0.45; bad+=not ok
        s+=' %s %.4f studs %.2f deg%s'%(n,dp,da,'' if ok else ' <<<')
    print('%-7s'%g,s)
print('HOLD OK' if not bad else 'HOLD CHANGED: %d'%bad)
