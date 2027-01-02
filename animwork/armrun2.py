import numpy as np, json, sys
from scipy.optimize import minimize
from armtrack import *
from geom import GUNV
from armfit import pos, ATT
FC=0.27
D=np.load('reload_np.npy',allow_pickle=True).item(); G=D['G']; fr=list(D['fr'])
GH=np.load('hold_sil2.npy')
P=GUNV[::50]
old={int(k):v for k,v in {**json.load(open('arm_A.json')),**json.load(open('arm_B.json'))}.items()}
def prior(n,s):
    g=G[fr.index(n)] if n in fr else GH
    w=P@g[:3,:3].T+g[:3,3]; q=project(w); dd=np.linalg.norm(q-s,axis=1); i=np.argsort(dd)[:20]
    return -np.median(w[i,2]), dd[i].mean()
out={}
for n,v in sorted(old.items()):
    if v is None: out[n]=None; continue
    x=np.array(v[0]); dp,dist=prior(n,x[:2])
    cream,dark=masks(n)
    if dist>0.08: out[n]=[list(x),v[1],None]; print(n,'far',round(dist,3)); 
    def c2(y): return cost(y,cream,dark,FC)+0.4*((y[2]-(dp+0.12))/0.15)**2
    best=None
    for d0 in (dp+0.12,x[2]):
        xi=x.copy(); xi[2]=d0
        for dz in (0,0.5,-0.5):
            xj=xi.copy(); xj[4]+=dz
            r=minimize(c2,xj,method='Powell',options={'xtol':1e-4,'ftol':1e-5,'maxfev':2500})
            if best is None or r.fun<best.fun: best=r
    out[n]=[list(best.x),cost(best.x,cream,dark,FC),dp]; print(n,round(v[1],3),'->',round(out[n][1],3),'d',round(x[2],2),'->',round(best.x[2],2),'prior',round(dp,2),flush=True)
json.dump(out,open('arm_reg.json','w'))
