"""varcheck.py : switching between two versions of the same pistol: is there a real holster and draw, and where is the silencer when it appears?"""
import json,numpy as np
import switchcheck as S
from metrics import *
for a,b in (('USP','USPSD'),('USPSD','USP'),('DEAGLE','GOLD')):
    import suite
    for w in (0.0,):
        d=S.run(b,[[0.3,'equip',suite.GUNS[a]['tool']],[2.0,'equip',suite.GUNS[b]['tool']]],3.6,'var'); F=FRAME[b]; T,P,R,V=series(d,F); r=np.argmin(np.abs(T-1.9)); y=P[:,1]-P[r][1]
        sil=[(f['t'],any(d['statics'][pid-1]['name'] in('Silencer','Suppressor') for pid,_ in f['parts'])) for f in d['frames']]; ch=[t for (t0,x0),(t,x) in zip(sil,sil[1:]) if x!=x0]
        print('%s > %s'%(a,b),'gun height',' '.join('+%.2f:%+.2f'%(q,y[np.argmin(np.abs(T-2.0-q))]) for q in(0,.05,.1,.15,.2,.25,.3,.35,.4,.5,.6,.8)),'| silencer shown/hidden at',[round(t-2.0,3) for t in ch if t>1.5])
