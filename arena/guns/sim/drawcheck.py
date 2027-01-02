"""drawcheck.py TAG : height / pitch / roll of the gun after it becomes visible, compared with the hold"""
import json,sys,numpy as np
from metrics import *
for g in ('AKM','USP','DEAGLE','R870','UZI'):
    for tag in ('base',sys.argv[1]):
        d=json.load(open('runs/%s/%s_draw.json'%(tag,g))); F=FRAME[g]; T,P,R,V=series(d,F,hidden=(F=='Gun')); Tm,M,_,_=series(d,F,MUZ[g],hidden=(F=='Gun')); e=(T>1.35)&(T<1.6); p0=P[e].mean(0); m0=M[e].mean(0); r=relrot(R,R[e][-1]); y=P[:,1]-p0[1]; my=M[:,1]-m0[1]
        z=-M[:,2]; H=2*np.tan(np.radians(35))*z; vis=np.where(M[:,1]>-H/2)[0][0]; t=T-T[vis]
        k=[0,.05,.1,.15,.2,.25,.3,.35,.4,.5,.6]; s=' '.join('%+.3f'%y[np.argmin(np.abs(t-q))] for q in k); u=' '.join('%+5.1f'%(100*my[np.argmin(np.abs(t-q))]/H[np.argmin(np.abs(t-q))]) for q in k); w=(t>0.12)&(T<1.5)
        print('%-6s %-4s visible at %.2f | y %s | muzzle %%H %s | over %.3f under %.3f'%(g,tag,T[vis],s,u,y[w].max(),y[(t>0.25)&(T<1.5)].min()))
