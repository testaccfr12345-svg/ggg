# pack.py : bakes the acting of the whole film into player/CutData.lua (one module) and a few exact samples for the test
import sys; import numpy as np, math
import film2 as F, sets, cast, geo
class NG(geo.Geo):
    def box(s,*a,**k): return np.eye(4)
    def cyl(s,*a,**k): pass
def fakeA(state='day',shutter=10.5,car=None,truck=True,lampswing=0,cartOn=True,lampon=True,dead=(3,9),fire=1.0,pole=True):
    g=NG(); L=geo.M4(geo.rot(0,0,lampswing),(-3.4,12.0,-5.2)); g.lamp=(L@np.array([0,-5.45,0,1]))[:3]; return g
F.sets.setA=fakeA; F.sets.setB=lambda *a,**k:NG(); F.ash=lambda g:None; F.nutchain=lambda *a,**k:None
TR=[]; KEEP={}; REC=[]; F.draw=lambda g,r,who,**k:REC.append((who,{q:r[q].copy() for q in('torso','head','ra','la','rl','ll')}))
F.light=lambda state,g,**k:dict(lights=[[0]*14 for _ in range(3)],amb=(0,0,0),fog=((0,0,0),0),sky=(0,0,0))
F.Geo=NG
def rv(R): # rotation vector
    c=(np.trace(R)-1)/2; a=math.acos(max(-1,min(1,c)))
    if a<1e-6: return np.zeros(3)
    if a>math.pi-1e-3: 
        w,v=np.linalg.eigh((R+R.T)/2); return v[:,2]*a
    return np.array([R[2,1]-R[1,2],R[0,2]-R[2,0],R[1,0]-R[0,1]])/(2*math.sin(a))*a
P=['torso','head','ra','la','rl','ll']; tot=0; raw=[]; bad=[]
for n in F.ORDER:
    if n in('S01','S28'): continue
    d=F.CAM[n][0]; N=int(round(d*30))+1; tr={}
    for i in range(N):
        REC.clear()
        try: F.SH[n](min(d-1e-4,i/30))
        except Exception as e: print(n,i,e); break
        for w,r in REC: tr.setdefault(w,{})[i]=r
    for w,fr in tr.items():
        ks=sorted(fr); TR.append((n,w,ks[0],len(ks))); KEEP[(n,w)]=fr; A=np.array([[np.concatenate([fr[i][p][:3,3],rv(fr[i][p][:3,:3])]) for p in P] for i in ks]); tot+=len(ks)
        # jumps: block centre speed change between frames
        v=np.diff(A[:,:,:3],axis=0)*30; ac=np.linalg.norm(np.diff(v,axis=0),axis=2); j=np.linalg.norm(v,axis=2)
        if len(ac) and ac.max()>14: q=np.unravel_index(ac.argmax(),ac.shape); bad.append((round(float(ac.max()),1),n,w,round(ks[0]/30+q[0]/30,2),P[q[1]]))
        Q=np.concatenate([np.round(A[:,:,:3]*256),np.round(A[:,:,3:]/math.pi*32767)],2).astype(np.int32); D=np.diff(Q,axis=0,prepend=Q[:1]*0); raw.append(D.astype(np.int16).transpose(1,2,0).tobytes())
import json,base64,random
try: import zstandard
except ImportError: import paths, zstandard
b=b''.join(raw); z=zstandard.ZstdCompressor(level=19).compress(b); s=base64.b64encode(z).decode(); D=__import__('os').environ.get('OUT','../player/')
o=['-- made by m1/cutscene/lab/pack.py: the acting of the film, 30 pictures a second, 6 blocks per man (torso, head, right arm, left arm, right leg, left leg)','-- order in the data: shot by shot, man by man; per man 6 blocks x 6 numbers (x y z in 1/256 stud, turn as rotation vector in pi/32767), every number as a row of differences','return {','\tsize = %d,'%len(b),'\ttracks = {']
off=0
for n,w,i0,N in TR: o.append('\t\t{ "%s", "%s", %d, %d, %d },'%(n,w,i0,N,off)); off+=N*72
o+=['\t},','\tdata = "%s",'%s,'}']; open(D+'CutData.lua','w').write('\n'.join(o)+'\n'); print('module',len('\n'.join(o)),'characters')
random.seed(1); T=[]
for n,w,i0,N in random.sample(TR,min(12,len(TR))):
    i=random.randrange(N); r=KEEP[(n,w)][i0+i]; T.append(dict(shot=n,who=w,i=i0+i,m={p:[float(x) for x in r[p][:3,3]]+[float(x) for x in r[p][:3,:3].ravel()] for p in P}))
C=[]
for k in range(40): 
    n=random.choice([q for q in F.ORDER if q not in('S01','S28')]); t=random.random()*F.CAM[n][0]; e,a,f=getattr(F,'camat_new',F.camat)(n,t); C.append(dict(shot=n,t=t,pos=[float(x) for x in e],at=[float(x) for x in (a-e)/np.linalg.norm(a-e)],fov=float(f)))
json.dump(dict(pose=T,cam=C),open(D+'check.json','w'))
