# how big is the film as data? 30 pictures a second, 6 blocks per man, 16 bit numbers, delta, then packed. also checks jumps inside every shot
import sys; import numpy as np, math
import film2 as F, sets, cast, geo
class NG(geo.Geo):
    def box(s,*a,**k): return np.eye(4)
    def cyl(s,*a,**k): pass
def fakeA(state='day',shutter=10.5,car=None,truck=True,lampswing=0,cartOn=True,lampon=True,dead=(3,9),fire=1.0,pole=True):
    g=NG(); L=geo.M4(geo.rot(0,0,lampswing),(-3.4,12.0,-5.2)); g.lamp=(L@np.array([0,-5.45,0,1]))[:3]; return g
F.sets.setA=fakeA; F.sets.setB=lambda *a,**k:NG(); F.ash=lambda g:None; F.nutchain=lambda *a,**k:None
REC=[]; F.draw=lambda g,r,who,**k:REC.append((who,{q:r[q].copy() for q in('torso','head','ra','la','rl','ll')}))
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
        ks=sorted(fr); A=np.array([[np.concatenate([fr[i][p][:3,3],rv(fr[i][p][:3,:3])]) for p in P] for i in ks]); tot+=len(ks)
        # jumps: block centre speed change between frames
        v=np.diff(A[:,:,:3],axis=0)*30; ac=np.linalg.norm(np.diff(v,axis=0),axis=2); j=np.linalg.norm(v,axis=2)
        if len(ac) and ac.max()>float(sys.argv[1] if len(sys.argv)>1 else 14): q=np.unravel_index(ac.argmax(),ac.shape); bad.append((round(float(ac.max()),1),n,w,round(ks[0]/30+q[0]/30,2),P[q[1]]))
        Q=np.concatenate([np.round(A[:,:,:3]*256),np.round(A[:,:,3:]/math.pi*32767)],2).astype(np.int32); D=np.diff(Q,axis=0,prepend=Q[:1]*0); raw.append(D.astype(np.int16).transpose(1,2,0).tobytes())
b=b''.join(raw); print('actor frames',tot,'raw KB',len(b)/1024)
try:
    import zstandard; z=zstandard.ZstdCompressor(level=19).compress(b); print('zstd KB',len(z)/1024,'base64 KB',len(z)*4/3/1024)
except ImportError:
    import zlib,lzma; z=zlib.compress(b,9); print('zlib KB',len(z)/1024,'base64 KB',len(z)*4/3/1024)
print('strong jumps (stud/s per frame):'); [print(' ',x) for x in sorted(bad,reverse=True)[:30]]
# necks: nobody turns the head more than 80 degrees against his chest, or nods more than 55
N={}
for n,(at_,ln) in [(k,(F.START[k],v[0])) for k,v in F.CAM.items() if k!='S01'] if hasattr(F,'CAM') else []:
    for i in range(int(ln*30)):
        REC.clear(); F.SH[n](i/30)
        for w,r in REC:
            q=r['torso'][:3,:3].T@r['head'][:3,:3]; y=np.degrees(np.arctan2(q[0,2],q[2,2])); p=np.degrees(np.arcsin(np.clip(-q[1,2],-1,1))); a=N.setdefault((n,w),[0,0,0,0])
            if abs(y)>abs(a[0]): a[0],a[1]=y,i/30
            if abs(p)>abs(a[2]): a[2],a[3]=p,i/30
bad=[(k,'turn %.0f at %.2f, nod %.0f at %.2f'%tuple(v)) for k,v in N.items() if abs(v[0])>80 or abs(v[2])>57]
print('necks:',len(N),'men checked,',len(bad),'broken'); [print('  ',b) for b in bad]
