"""fpscheck.py TAG GUNS : same animation at 30, 60 and 144 fps and with uneven frames? biggest difference of the gun pose at the same moment"""
import json,sys,subprocess,numpy as np
from metrics import *
import suite
from concurrent.futures import ThreadPoolExecutor
guns=sys.argv[1].split(','); SC=['draw','reload','look','walk','fire1'] if len(sys.argv)<3 else sys.argv[2].split(',')
V={'f60':(60,0),'f30':(30,0),'f144':(144,0),'jit':(60,0.45)}
with ThreadPoolExecutor(4) as ex: R=list(ex.map(lambda j: suite.run('fps_'+j[2],j[0],j[1],'',V[j[2]][0],V[j[2]][1]),[(g,s,v) for g in guns for s in SC for v in V]))
bad=[r for r in R if ' 0 errors' not in r]
if bad: print('\n'.join(bad))
def interp(d,g,t):
    T,P,Ro,_=series(d,FRAME[g]); i=np.clip(np.searchsorted(T,t),1,len(T)-1); a=((t-T[i-1])/(T[i]-T[i-1]))[:,None]; q=Ro[i-1]+(Ro[i]-Ro[i-1])*a[:,:,None]; return P[i-1]+(P[i]-P[i-1])*a,q
for g in guns:
    for s in SC:
        ref=json.load(open('runs/fps_f144/%s_%s.json'%(g,s))); T,_,_,_=series(ref,FRAME[g]); t=np.arange(T[0]+0.05,T[-1]-0.05,1/60); p0,q0=interp(ref,g,t); o='%-7s %-7s'%(g,s)
        for v in('f60','f30','jit'):
            d=json.load(open('runs/fps_%s/%s_%s.json'%(v,g,s))); p,q=interp(d,g,t); e=np.linalg.norm(p-p0,axis=1); tr=np.clip((np.einsum('nij,nij->n',q,q0)-1)/2,-1,1); a=np.degrees(np.arccos(tr)); o+='  %s max %.3f studs %.1f deg, typical %.4f'%(v,e.max(),a.max(),np.median(e))
        print(o)
