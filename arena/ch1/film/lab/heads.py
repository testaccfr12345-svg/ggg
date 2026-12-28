"""heads.py: the real Roblox head with our painted face, and real shapes for hats, caps, hair and hood. everything in head space (studs, x right, y up, -z front) as triangles + colours"""
import sys, functools, numpy as np, paths
sys.dont_write_bytecode=True; sys.path.insert(0,paths.REPO+'/arena/npc/rbx'); sys.path.insert(0,paths.REPO+'/arena/npc')
import rbxmesh
from PIL import Image
FD=paths.FACES
RES=[.034] # longest edge of a face triangle in studs. export sets it finer
rs=lambda n:np.random.RandomState(n)
@functools.lru_cache(None)
def _head(e):
    ver,V,N,UV,F=rbxmesh.load(paths.REPO+'/arena/npc/rbx/head.mesh'); T=np.array(V,float)[np.array(F)]
    while True: # split long edges on the face side
        L=np.stack([np.linalg.norm(T[:,(i+1)%3]-T[:,i],axis=1) for i in range(3)],1); fr=T[:,:,2].mean(1)<-.12; big=L.max(1)>np.where(fr,e,.30)
        if not big.any(): break
        A=T[big]; j=L[big].argmax(1); n=np.arange(len(A)); a,b,c=A[n,j],A[n,(j+1)%3],A[n,(j+2)%3]; m=(a+b)/2
        r=np.linalg.norm(m[:,[0,2]],axis=1); s=np.linalg.norm(a[:,[0,2]],axis=1)/2+np.linalg.norm(b[:,[0,2]],axis=1)/2; side=(np.abs(m[:,1])<.302)&(r>.4); m[side][:,[0,2]]; q=np.where(side,s/np.maximum(r,1e-6),1); m[:,0]*=q; m[:,2]*=q # keeps it round
        T=np.concatenate([T[~big],np.stack([a,m,c],1),np.stack([m,b,c],1)])
    return T
@functools.lru_cache(64)
def head(who,state,skin,e):
    T=_head(e); c=T.mean(1); n=int(min(512,1.202/e*1.5)); im=Image.open(FD+who+'_'+state+'.png'); a_=np.asarray(im,np.float32); pm=np.concatenate([a_[...,:3]*a_[...,3:]/255,a_[...,3:]],2); pm=np.stack([np.asarray(Image.fromarray(pm[...,i]).resize((n,n),Image.BOX)) for i in range(4)],2); im=np.concatenate([pm[...,:3]/np.maximum(pm[...,3:]/255,1e-3),pm[...,3:]],2); u=((.5-c[:,0]/1.202)*n).astype(int).clip(0,n-1); v=((.5-c[:,1]/1.202)*n).astype(int).clip(0,n-1)
    q=im[v,u]; a=(q[:,3:]/255)*(c[:,2:3]<-.10); a=np.clip(a*(1.0+.35*(e>.015)),0,1); return T,np.array(skin)*(1-a)+q[:,:3]*a
def st3(x,y,z): return np.stack(np.broadcast_arrays(x,y,z),-1).copy()
def grid(P,C): # P (n,m,3) points, C (n-1,m-1,3) or one colour
    a,b,c,d=P[:-1,:-1],P[1:,:-1],P[1:,1:],P[:-1,1:]; T=np.stack([np.stack([a,b,c],-2),np.stack([a,c,d],-2)],2).reshape(-1,3,3); C=np.broadcast_to(np.array(C,float),a.shape); return T,np.repeat(C.reshape(-1,3),2,0)
def out(P,C,center=(0,0,0)): # outside faces look away from the middle
    T,c=grid(P,C); n=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); f=((T.mean(1)-np.array(center))*n).sum(1)<0; T[f]=T[f][:,::-1]; return T,c
def both(P,C,C2=None): T,c=grid(P,C); T2,c2=grid(P,C if C2 is None else C2); return np.concatenate([T,T2[:,::-1]]),np.concatenate([c,c2])
def join(*L): return np.concatenate([a for a,b in L]),np.concatenate([b for a,b in L])
def noise(C,n,m,amp,seed): return np.array(C,float)*(1+rs(seed).uniform(-amp,amp,(n,m,1)))
def shell(top,rim,r,front,n=40,m=14,p=2.6,col=(40,34,30),amp=.05,seed=1,squash=1.0,ribs=0,seam=0): # dome on the head. rim(angle)->y. angle 0 = front, + = his left
    a=np.linspace(-np.pi,np.pi,n+1); f=np.linspace(0,1,m+1)[None,:]; y0=np.array([rim(q) for q in a])[:,None]; R=r*(1-f**p)**(1/2.1)+.004; R=R*(1+ribs*(np.arange(n+1)%2)[:,None]*(1-f)); y=y0+(top-y0)*f; P=st3(-np.sin(a)[:,None]*R,y,-np.cos(a)[:,None]*R*squash); C=noise(col,n,m,amp,seed)
    if ribs: C=C*np.where(np.arange(n)%2,1.10,.84)[:,None,None]
    if seam:
        k=(np.degrees(a[:-1])%(360/seam)); C=C*np.where(k<360/n+.1,.72,1)[:,None,None]
    if front is not None: keep=front(a[:-1,None]+np.pi/n,f[:,:-1]); return P,C,keep
    return P,C,None
def cap(col=(158,52,36),hair=(30,26,26)): # baseball cap, worn backwards: strap gap over the forehead, peak at the neck
    P,C,_=shell(.735,lambda q:.300+.020*np.cos(q),.638,None,48,14,2.4,col,.05,3,1.03,seam=6); a=np.linspace(-np.pi,np.pi,49)[:-1]+np.pi/48; f=(np.arange(14)+.5)/14; gap=(np.abs(a)[:,None]<.40*np.sqrt(np.clip(1-(f/.42)**2,0,1)))&(f[None]>.10); C[gap]=np.array(hair)*.8
    T=out(P,C,(0,.4,0)); b=np.linspace(-.86,.86,17); v=np.linspace(0,1,6); L=.50*(1-.42*(b/.86)**2)
    R=.640+v[None]*L[:,None]; Y=.312-.115*v[None]**1.3-.10*(b/.86)[:,None]**2*(.35+v[None]); Q=st3(np.sin(b)[:,None]*R,Y,np.cos(b)[:,None]*R*1.03); vis=both(Q,noise(col,16,5,.03,4)*.94,noise(col,16,5,.02,4)*.55)
    t=np.linspace(-np.pi,np.pi,9); k=np.stack([np.stack([np.sin(t)*r,np.full(9,y),np.cos(t)*r],1) for r,y in((.05,.728),(.045,.752),(0,.756))],1); return join(T,vis,out(k,np.array(col)*.9,(0,.7,0)))
def cowboy(col=(226,208,168),band=(78,54,38),wide=1.0,seed=5): # cattleman crown with three dents, brim rolled up at the sides
    n=56; a=np.linspace(-np.pi,np.pi,n+1); cx,cz=np.sin(a),-np.cos(a); f=np.linspace(0,1,9)[None,:]; y0=.355; H=.47; pinch=1-.20*np.clip(-cz,0,1)[:,None]*f
    rx,rz=.618*(1-.13*f)*pinch,.668*(1-.10*f); W=st3(-cx[:,None]*rx,y0+H*f,cz[:,None]*rz); C=noise(col,n,8,.03,seed); C[:,:2]=np.array(band)*rs(2).uniform(.92,1.05,(n,2,1)); W[:,:3]*=np.array([1.02,1,1.02]); wall=out(W,C,(0,.6,0))
    g=np.linspace(1,0,11)[None,:]; top=W[:,-1:]; X=top[...,0]*g; Z=top[...,2]*g; Yt=y0+H+.045*(1-g**2)-.17*np.exp(-(X/.125)**2)*np.exp(-((Z-.02)/.44)**4)-.10*np.exp(-((np.abs(X)-.36)/.10)**2-((Z+.20)/.26)**2)*(g<.97); crown=out(st3(X,Yt,Z),noise(col,n,10,.03,seed+1),(0,.3,0))
    v=np.linspace(0,1,8)[None,:]; Rx=.60+(1.10*wide-.60)*v; Rz=.65+(1.16*wide-.65)*v; roll=.30*np.abs(cx)[:,None]**2.4*v**1.7-.055*np.abs(cz)[:,None]**3*v**1.5; Q=st3(-cx[:,None]*Rx*(1-.10*np.abs(cx)[:,None]**3*v),y0+roll,cz[:,None]*Rz); brim=both(Q+np.array([0,.012,0]),noise(col,n,7,.025,seed+2),noise(col,n,7,.02,seed+3)*.70)
    e=np.stack([Q[:,-1]+np.array([0,.020,0]),Q[:,-1]-np.array([0,.020,0])],1); return join(wall,crown,brim,both(e,np.array(col)*.80))
def beanie(col=(34,36,38)): P,C,_=shell(.80,lambda q:.235,.640,None,72,12,2.3,col,.05,7,1.02,ribs=.012); Q=P[:,:2].copy(); a=np.linspace(-np.pi,np.pi,73); R=.672*(1+.012*(np.arange(73)%2)); q=np.stack([np.stack([-np.sin(a)*r,np.full(73,y),-np.cos(a)*r],1) for r,y in((R*.965,.205),(R,.225),(R*1.01,.40),(R*.965,.425))],1); return join(out(P,C,(0,.4,0)),out(q,noise(col,72,3,.04,8)*np.where(np.arange(72)%2,1.12,.86)[:,None,None],(0,.3,0)))
def cloth(col=(24,24,27)): # a plain cloth over mouth and nose
    a=np.linspace(-2.3,2.3,45); f=np.linspace(0,1,9)[None,:]; top=-.075+.055*np.exp(-(a/.22)**2)-.05*np.clip(np.abs(a)-.9,0,2); Y=top[:,None]*(1-f)-.60*f; R=.618+.030*np.sin(np.pi*f)+.008*np.sin(a*9)[:,None]*f+.022*np.exp(-(a/.14)**2)[:,None]*np.exp(-((f-.12)/.16)**2); R=np.minimum(R,.655); C=noise(col,44,8,.06,9)*(1+.14*np.sin(a[:-1]*9+1))[:,None,None]; return out(st3(-np.sin(a)[:,None]*R,Y,-np.cos(a)[:,None]*R),C,(0,-.3,0))
def hair(col=(38,30,26),top=.79,front=.36,side=.02,back=-.26,r=.640,seed=12,fringe=.05,amp=.16,fade=None): # short hair, combed: strands as stripes
    n=84; g=rs(seed); j=g.uniform(-1,1,n+1); j[-1]=j[0]; rim=lambda q:np.interp(abs(q),[0,.62,.95,1.25,1.75,2.3,np.pi],[front+.02,front-.02,front-.06,side+.10,side,back+.10,back])
    a=np.linspace(-np.pi,np.pi,n+1); f=np.linspace(0,1,13)[None,:]; y0=np.array([rim(q) for q in a])[:,None]+fringe*.5*j[:,None]; y=np.minimum(y0,top-.02)+(top+.02*np.sin(a*3)[:,None]-np.minimum(y0,top-.02))*f**.86; R=np.interp(y,[-.6,.30,.416,.513,.578,.62,.655,top+.021],[.600,.600,.585,.540,.470,.385,.26,.01])+(r-.590)+.010*np.sin(np.pi*np.clip(f*1.2,0,1))+.010*j[:,None]*(1-f); sw=.10*f*np.sin(a)[:,None]; P=st3(-np.sin(a)[:,None]*R+.03*f,y,-np.cos(a)[:,None]*R*1.02); C=np.array(col,float)*(1+amp*g.uniform(-1,1,(n,1,1)))*np.linspace(.82,1.22,12)[None,:,None]
    if fade is not None: w=np.array([.62,.44,.27,.12]+[0]*8)[None,:,None]*np.clip((np.abs(a[:-1])-.7)/.5,0,1)[:,None,None]; C=C*(1-w)+np.array(fade)*w # clipped short at the sides and the neck
    return out(P,C,(0,.2,0))
def hoodup(col=(44,46,52)): # hood: a soft shell, open to the front, a shadow inside
    a=np.linspace(-np.pi,np.pi,53); f=np.linspace(0,1,12)[None,:]; ca=np.cos(a)[:,None]; sa=np.sin(a)[:,None] # rings around an axis from the face to the back of the head
    z=-.46+1.24*f; rr=np.interp(f,[0,.07,.30,.62,.86,1],[.612,.655,.700,.680,.49,.02]); x=-sa*rr*.98; y=ca*rr*1.06*np.where(ca>0,1.05,1)+.06-.03*f+.05*np.clip(ca,0,1)*np.exp(-((f-.30)/.25)**2); P=st3(x,np.maximum(y,-.62),z+.10*np.clip(-ca,0,1)*(1-f)); C=noise(col,52,11,.05,14)*(1+.10*np.sin(a[:-1]*5))[:,None,None]; O=out(P,C,(0,0,.1)); I=np.concatenate([O[0][:,::-1]*.985]),O[1]*.30; return join(O,I)
def hooddown(col=(44,46,52)): # lies behind the neck. in TORSO space
    a=np.linspace(-2.0,2.0,29); t=np.linspace(-np.pi,np.pi,11); c=np.stack([np.sin(a)*.62,.98-.10*np.cos(a)*0,.10+np.cos(a)*.62],1); rr=.17*np.interp(np.abs(a),[0,1.2,2.0],[1.35,1,.45]); n=np.stack([np.sin(a),0*a,np.cos(a)],1); P=c[:,None]+rr[:,None,None]*(np.cos(t)[None,:,None]*n[:,None]+np.sin(t)[None,:,None]*np.array([0,1,0])*.8); T,C=grid(P,noise(col,28,10,.05,15)); m=np.repeat(np.repeat(((c[:-1]+c[1:])/2)[:,None],10,1).reshape(-1,3),2,0); N=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); f=((T.mean(1)-m)*N).sum(1)<0; T[f]=T[f][:,::-1]; return T,C
WEAR={} # people of later films: who -> function that gives hair and hat
CROP=hair((44,36,32),.690,.425,.02,-.34,.609,12,.018,.22,fade=(206,158,126)) # short, close to the head
@functools.lru_cache(None)
def wear(who,hood):
    if who=='marco': return join(cap(),hair((30,26,26),.36,.35,.06,-.18,.614,21,.03))
    if who=='vargo': return join(cowboy(),hair((70,66,62),.42,.40,.06,-.16,.612,22,.03,.10))
    if who=='driver': return join(cowboy((30,30,34),(150,118,52),.90,9),hair((28,24,24),.42,.40,.04,-.18,.612,23,.03))
    if who=='heavy': return join(beanie(),cloth())
    if who in WEAR: return WEAR[who]()
    return join(hoodup(),CROP) if hood else CROP
def put(g,who,H,k,state,skin,hood): # head, face and what he wears into the scene
    for T,C in(head(who,state,tuple(skin),RES[0]),wear(who,hood)): g.t.append((T*k)@H[:3,:3].T+H[:3,3]); g.c.append(C.copy()); g.e.append(np.zeros(len(T))); g.sp.append(np.zeros(len(T)))
