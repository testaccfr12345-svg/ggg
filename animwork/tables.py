from build_anim import *
def lerpG(A,B,t):
    R=Slerp([0,1],Rot.from_matrix([A[:3,:3],B[:3,:3]]))(t).as_matrix(); G=np.eye(4); G[:3,:3]=R; G[:3,3]=A[:3,3]*(1-t)+B[:3,3]*t; return G
def sstep(t): t=np.clip(t,0,1); return t*t*(3-2*t)
def lm_track(keys,hold_p,frames):
    P=np.array([O_fit[k] for k in keys]); f=PchipInterpolator(keys,P,axis=0)(frames)
    out=[]
    for p in f:
        w=np.clip(p[0],0,1); off=(1-w)*hold_p+w*(p150-np.array([1,0,0,0,0,0,0.])); out.append((g_of(p-off),w))
    return out
O_fit={}
seqE=[96,100,104,107,109,110,111,112,113,114,116,118,121,125,150]
seqX=[201,198,195,193,191,190,189,187,185,183,181,179,176,172,150]
for seq in (seqE,seqX):
    p=np.zeros(7)
    for n in seq: p=fit(O[str(n)],p); O_fit[n]=p
def sim_track(S,frames,g,P,key,ref=None):
    out=[]
    for f in frames:
        q=S[f].copy()
        if ref is not None: q=q-ref; q[2]+=1
        M,e=fitM(tuple(q),g,P,key); out.append(M@g)
    return out
def smooth_sims(S,a,b):
    ks=np.arange(a,b+1); X=np.array([S[k] for k in ks])
    from scipy.signal import savgol_filter
    Y=savgol_filter(X,5,2,axis=0); return {k:Y[i] for i,k in enumerate(ks)}
SMs=smooth_sims(SM,118,183); SMs2=smooth_sims(SM,243,331); SHs=smooth_sims(SH,190,231)
E_fr=np.arange(96,150); lmE=lm_track(sorted(seqE),O_fit[96],E_fr)
smE=sim_track(SMs,range(118,150),V,P_M,'V')
E=[];EW=[]
for i,f in enumerate(E_fr):
    G,w=lmE[i]
    if f>=118:
        t=sstep((f-118)/6); G=lerpG(G,smE[f-118],t); w=w*(1-t)+t
    E.append(G);EW.append(w)
X_fr=np.arange(172,215); lmX=lm_track(sorted(seqX),p740,np.minimum(X_fr,201))
smX=sim_track(SMs,range(172,180),V,P_M,'V')
rest=np.mean([SHs[k] for k in range(212,223)],0)
SHn={k:SHs[k]-rest+np.array([0,0,1,0]) for k in range(190,232)}
shX=sim_track(SHn,range(193,215),IDLE,P_H,'H')
X=[];XW=[]
for i,f in enumerate(X_fr):
    G,w=lmX[i]
    if f<=179:
        t=sstep((f-174)/5); G=lerpG(smX[f-172],G,t); w=1*(1-t)+w*t
    if f>=193:
        t=sstep((f-193)/5); G=lerpG(G,shX[f-193],t); w=w*(1-t)
    X.append(G);XW.append(w)
X[-1]=IDLE.copy(); XW[-1]=0
a,b=257.6,295.6; n=38
ks=np.arange(250,302); Q=np.array([SMs2[k] for k in ks]); cs=CubicSpline(ks,Q,axis=0)
tt=np.linspace(a,b,n+1); L=cs(tt); drift=L[-1]-L[0]; L=L[:-1]-np.outer(np.arange(n)/n,drift)
LOOP=[fitM(tuple(q),V,P_M,'V')[0]@V for q in L]
H=np.load('h_burst.npy'); print('h shape',H.shape)
np.save('tables.npy',dict(E=E,EW=EW,X=X,XW=XW,L=LOOP,LQ=L),allow_pickle=True)
for nm,T,W in (('E',E,EW),('X',X,XW)):
    for i,G in enumerate(T):
        f=(E_fr if nm=='E' else X_fr)[i]; s=project(np.stack([point(G,LM['F']),point(G,LM['K'])]))
        o=O.get(str(f)); print(nm,f,'w %.2f F %s K %s'%(W[i],np.round(s[0],3),np.round(s[1],3)),'obs',o and (o.get('F'),o.get('K')))
