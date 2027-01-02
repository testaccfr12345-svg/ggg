"""kickcheck.py TAG GUNS : recoil peaks (gun and camera) against runs/base, first shot and burst"""
import json,sys,numpy as np
from metrics import *
def cam(d):
    c=np.array([f['cam'] for f in d['frames']]); t=np.array([f['t'] for f in d['frames']]); R=c[:,3:].reshape(-1,3,3)
    return t,np.degrees(np.arcsin(np.clip(-R[:,1,2],-1,1)))
for g in sys.argv[2].split(','):
    for sc in ('fire1','burst'):
        o=[]
        for tag in ('base',sys.argv[1]):
            d=json.load(open('runs/%s/%s_%s.json'%(tag,g,sc))); T,P,R,V=series(d,FRAME[g]); k=(T>1.25)&((T<1.68) if sc=='fire1' else (T<99)); r=relrot(R[k],R[k][0]); p=P[k]-P[k][0]; Tm,M,_,_=series(d,FRAME[g],MUZ[g]); m=M[k]-M[k][0]; t,pi=cam(d); pi=pi[(t>1.25)&((t<1.68) if sc=='fire1' else (t<99))]
            tp=T[k][p[:,2].argmax()]
            o.append((p[:,2].max(),r[:,0].max(),m[:,1].max(),pi.max()-pi[0],p[:,2].min(),r[:,0].min()))
        a,b=o
        print('%-7s %-6s back %.3f>%.3f  pitch %.1f>%.1f  muzzle up %.3f>%.3f  camera %.2f>%.2f  dip back %.3f>%.3f pitch %.1f>%.1f'%(g,sc,a[0],b[0],a[1],b[1],a[2],b[2],a[3],b[3],a[4],b[4],a[5],b[5]))
