"""curves.py runs/TAG/GUN_sc.json out.png T0 T1 : gun, hands, mag position / speed / rotation over time (camera space)"""
import json,sys,numpy as np
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
from metrics import *
def plot(path,out,t0,t1,path2=None):
    fig,ax=plt.subplots(6,1,figsize=(15,17),sharex=True)
    for q,(pth,ls,al) in enumerate([(path,'-',1.0)]+([(path2,'--',.55)] if path2 else [])):
        d=json.load(open(pth)); g=d['gun']; F=FRAME[g]
        T,P,R,V=series(d,F); k=(T>=t0)&(T<=t1); R0=R[k][0]
        rr=relrot(R[k],R0)
        for i,(c,n) in enumerate(zip('rgb',('x right','y up','z back'))): ax[0].plot(T[k],P[k][:,i]-P[k][0,i],c+ls,lw=1.3,alpha=al,label=('gun '+n) if q==0 else None)
        for i,(c,n) in enumerate(zip('rgb',('pitch','yaw','roll'))): ax[1].plot(T[k],rr[:,i],c+ls,lw=1.3,alpha=al,label=('gun '+n+' deg') if q==0 else None)
        dt=np.diff(T[k]); v=np.linalg.norm(np.diff(P[k],axis=0),axis=1)/dt; w=np.linalg.norm(rotvec(R[k]),axis=1)/dt
        ax[2].plot(T[k][1:],v,'k'+ls,lw=1.2,alpha=al,label='gun speed studs/s' if q==0 else None); ax[2].plot(T[k][1:],w/100,'m'+ls,lw=1.2,alpha=al,label='gun turn speed x100 deg/s' if q==0 else None)
        for a,i in (('LeftArm',3),('RightArm',4)):
            h=handend(d,a,g)
            if not h: continue
            Ta,Pa,Ra,Va=series(d,a,h); m=(Ta>=t0)&(Ta<=t1)
            for j,(c,n) in enumerate(zip('rgb',('x','y','z'))): ax[i].plot(Ta[m],np.where(Va[m],Pa[m][:,j],np.nan)-Pa[m][0,j],c+ls,lw=1.2,alpha=al,label=(a+' hand '+n) if q==0 else None)
            sp=np.linalg.norm(np.diff(Pa[m],axis=0),axis=1)/np.diff(Ta[m]); ax[i].plot(Ta[m][1:],sp/10,'k'+ls,lw=.9,alpha=al*.8,label='speed /10' if q==0 else None)
        if MAG[g]:
            Tm,Pm,Rm,Vm=series(d,MAG[g]); m=(Tm>=t0)&(Tm<=t1)
            for j,(c,n) in enumerate(zip('rgb',('x','y','z'))): ax[5].plot(Tm[m],np.where(Vm[m],Pm[m][:,j],np.nan)-Pm[m][0,j],c+ls,lw=1.2,alpha=al,label='mag '+n if q==0 else None)
        for l in d['logs']:
            if l[1]=='sound' and t0<=l[0]<=t1 and q==0:
                for x in ax: x.axvline(l[0],color='orange',lw=.7)
    for x in ax: x.grid(alpha=.35); x.legend(loc='upper right',fontsize=8,ncol=2)
    plt.tight_layout(); plt.savefig(out,dpi=62)
if __name__=='__main__': plot(sys.argv[1],sys.argv[2],float(sys.argv[3]),float(sys.argv[4]),sys.argv[5] if len(sys.argv)>5 else None)
