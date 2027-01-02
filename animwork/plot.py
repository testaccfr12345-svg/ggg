import json, sys, numpy as np
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
files=sys.argv[2:]; out=sys.argv[1]
fig,ax=plt.subplots(6,1,figsize=(16,14),sharex=True)
lab=['x','y','z','rx','ry','rz']
for f in files:
    d=json.load(open(f))['f']; ks=sorted(d,key=int)
    n=np.array([int(k) for k in ks]); X=np.array([d[k][0] for k in ks]); X[:,3:]=np.degrees(X[:,3:]); e=np.array([d[k][1] for k in ks])
    br=np.where(np.diff(n)>1)[0]+1
    for seg in np.split(np.arange(len(n)),br):
        for i in range(6): ax[i].plot(n[seg],X[seg,i],'.-',ms=3)
for i in range(6): ax[i].set_ylabel(lab[i]); ax[i].grid(True)
ax[-1].xaxis.set_major_locator(matplotlib.ticker.MultipleLocator(10))
plt.tight_layout(); plt.savefig(out,dpi=60)
