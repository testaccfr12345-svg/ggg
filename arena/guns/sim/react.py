"""react.py TAG GUN SCENE T_RELOAD : how far the muzzle and the grip move on screen (% of height) and how the gun turns around each contact"""
import json,sys,numpy as np
from metrics import *
tag,g,sc,t0=sys.argv[1:5]; t0=float(t0); evs=[x.split(':') for x in sys.argv[5:]]
d=json.load(open('runs/%s/%s_%s.json'%(tag,g,sc))); F=FRAME[g]; T,M,R,V=series(d,F,MUZ[g]); _,P,_,_=series(d,F,(0,-0.1,0.1)); T=T-t0
k=2*np.tan(np.radians(35)); s=lambda A:np.stack([A[:,0]/-A[:,2],A[:,1]/-A[:,2]],1)/k*100; m,p=s(M),s(P); r=relrot(R,R[np.argmin(np.abs(T+0.03))]); m0=m[np.argmin(np.abs(T+0.03))]; p0=p[np.argmin(np.abs(T+0.03))]
c=np.array([f['cam'] for f in d['frames']]); tc=np.array([f['t'] for f in d['frames']])-t0; C=c[:,3:].reshape(-1,3,3); cp=np.degrees(np.arcsin(np.clip(-C[:,1,2],-1,1))); cr=np.degrees(np.arctan2(C[:,1,0],C[:,1,1])); cp-=cp[np.argmin(np.abs(tc+0.03))]
for n,a,b in evs:
    a,b=float(a),float(b); w=(T>=a)&(T<=b); wc=(tc>=a)&(tc<=b); q=lambda A:'%+.1f..%+.1f'%(A[w].min(),A[w].max())
    print('%-8s %.2f-%.2f muzzle x %s y %s | grip x %s y %s | pitch %s yaw %s roll %s | camera pitch %+.2f..%+.2f roll %+.2f..%+.2f'%(n,a,b,q(m[:,0]-m0[0]),q(m[:,1]-m0[1]),q(p[:,0]-p0[0]),q(p[:,1]-p0[1]),q(r[:,0]),q(r[:,1]),q(r[:,2]),cp[wc].min(),cp[wc].max(),cr[wc].min(),cr[wc].max()))
