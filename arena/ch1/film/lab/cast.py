"""cast.py: the five actors as dressed blocks, placed from real motion clips. pose = dict torso head ra la rl ll (world 4x4)"""
import numpy as np,functools
from geo import *
import r6, heads
from mocap import clip
SLOWFILE={'62','74','77','79','80','93','103','115','139','141','143'} # these files say 120 pictures a second but are 60: play them half as fast
def _damp(R,fps,turn,roll,nod): # keeps the walk, takes the show out of it: the waves of the chest get smaller, his direction stays
    y=np.unwrap(np.arctan2(R[:,0,2],R[:,2,2])); p=np.arcsin(np.clip(-R[:,1,2],-1,1)); r=np.arcsin(np.clip(R[:,1,0]/np.maximum(np.cos(p),.2),-1,1)); n=int(fps*1.0)|1; o=[]
    for q,k in((y,turn),(p,nod),(r,roll)): m=r6.smooth(q,n); o.append(m+(q-m)*k)
    return np.stack([rot(*np.degrees([o[1][i],o[0][i],o[2][i]])) for i in range(len(y))])
@functools.lru_cache(None)
def body(name):
    """NAME, NAME~calm (serious walk: half the chest swing), NAME~run (a boot in the air follows the thigh, so no leg looks torn out)"""
    base,_,mode=name.partition('~'); c=dict(clip(base)); b=r6.body(c)
    if base.split('_')[0] in SLOWFILE: c['fps']=c['fps']/2; b['fps']=c['fps']
    if mode=='calm': b['torso']=_damp(b['torso'],c['fps'],.5,.6,.8); b['head']=_damp(b['head'],c['fps'],.3,.3,.5)
    if mode=='run':
        P=c['P']; b['torso']=_damp(b['torso'],c['fps'],.6,.6,.8); b['head']=_damp(b['head'],c['fps'],.3,.3,.5)
        for q,k in(('Right','r'),('Left','l')):
            th=P[q+'Leg']-P[q+'UpLeg']; th/=np.linalg.norm(th,axis=1)[:,None]; y=b[k+'ank'][:,1]; h=np.clip((y-np.percentile(y,8)-.10)/.32,0,1); w=.85*h*h*(3-2*h); w=r6.smooth(w,5)[:,None]; d=b[k+'leg']*(1-w)+th*w; b[k+'leg']=d/np.linalg.norm(d,axis=1)[:,None]; b[k+'len']=b[k+'len']*(1-w[:,0])+.97*w[:,0]
    return c,b
def _way(n): # how far the hips have gone along the straight line of the clip, for every picture
    c,b=body(n); h=b['hips'][:,[0,2]]; d=h[-1]-h[0]; d/=np.linalg.norm(d); return c,b,(h-h[0])@d,d
def _face(b,i,d): # chest angle against the way he goes
    f=-b['torso'][i][:,2]; a=np.degrees(np.arctan2(f[0],f[2])-np.arctan2(d[0],d[1])); return (a+180)%360-180
def arrive(n,B,yaw,t,tEnd,k=1.0,rate=1.0): # a real man walks up and stops at B at the time tEnd. every step has its real length, nothing slides
    c,b,s,d=_way(n); e=c['T']-1; i=int(np.clip(round(e-(tEnd-t)*rate*c['fps']),0,e)); y=np.radians(yaw); p=(B[0]-np.sin(y)*(s[e]-s[i])*k,B[1]-np.cos(y)*(s[e]-s[i])*k); return act(n,i/c['fps'],p,yaw+_face(b,i,d),k)
def leave(n,A,yaw,t,k=1.0,rate=1.0,t0=0.0): # a real man starts to walk or run from A
    c,b,s,d=_way(n); i0=int(t0*c['fps']); i=int(np.clip(round((t0+max(0,t)*rate)*c['fps']),0,c['T']-1)); y=np.radians(yaw); p=(A[0]+np.sin(y)*(s[i]-s[i0])*k,A[1]+np.cos(y)*(s[i]-s[i0])*k); return act(n,i/c['fps'],p,yaw+_face(b,i,d),k)
def neck(r,turn,nod): # a neck has limits: against the chest
    T=r['torso'][:3,:3]; k=r['k']; q=T.T@r['head'][:3,:3]; y=np.degrees(np.arctan2(q[0,2],q[2,2])); p=np.degrees(np.arcsin(np.clip(-q[1,2],-1,1))); z=np.degrees(np.arctan2(q[1,0],q[1,1])); Y,P=np.clip(y,-turn,turn),np.clip(p,-nod,nod)
    if Y!=y or P!=p: H=T@rot(P,Y,z); r['head']=M4(H,r['torso'][:3,3]+T@np.array([0,1.0*k,0])+H@np.array([0,.5*k,0]))
    return r
def act(name,t,pos,yaw,k=1.0,ref=None,lift=True):
    """a man from clip NAME at second t. pos = (x,z) of his hips at second ref (default t), yaw = where his chest looks: 0 = +z, 90 = +x"""
    c,b=body(name); i=int(np.clip(round(t*c['fps']),0,c['T']-1)); j=i if ref is None else int(np.clip(round(ref*c['fps']),0,c['T']-1)); r=r6.rigs(c,[i],b=b)[0]
    f=-b['torso'][j][:,2]; a=np.arctan2(f[0],f[2]); d=np.radians(yaw)-a; Rm=np.array([[np.cos(d),0,np.sin(d)],[0,1,0],[-np.sin(d),0,np.cos(d)]]); h=b['hips'][j]*np.array([1,0,1]); A=M4(Rm,np.array([pos[0],0,pos[1]])-Rm@h); r={q:A@m for q,m in r.items()}
    if lift: y=min((r[l]@np.array([sx*.5,-1,sz*.5,1]))[1] for l in('rl','ll') for sx in(-1,1) for sz in(-1,1)); 
    else: y=0
    for q in r: r[q][1,3]-=y
    if k!=1: 
        S=np.array([pos[0],0,pos[1]])
        for q in r: r[q][:3,3]=(r[q][:3,3]-S)*k+S
    r['k']=k; return neck(r,65,34)
def stand(pos,yaw,k=1.0,lean=0): # neutral, straight
    A=M4(rot(0,yaw+180,0),(pos[0],0,pos[1])); T=A@M4(rot(-lean),(0,3,0)); r=dict(torso=T,head=T@M4(np.eye(3),(0,1.5,0)),ra=T@M4(np.eye(3),(1.5,0,0)),la=T@M4(np.eye(3),(-1.5,0,0)),rl=A@M4(np.eye(3),(.5,1,0)),ll=A@M4(np.eye(3),(-.5,1,0)))
    S=np.array([pos[0],0,pos[1]])
    if k!=1:
        for q in r: r[q][:3,3]=(r[q][:3,3]-S)*k+S
    r['k']=k; return r
def look(r,at=None,pitch=0,yaw=0,roll=0,mix=1.0): # head: toward a point, then extra degrees
    T=r['torso']; k=r['k']; nk=T[:3,3]+T[:3,:3]@np.array([0,1.0*k,0])
    if at is None: H=T[:3,:3]
    else:
        z=nk+np.array([0,.5*k,0])-np.array(at,float); z/=np.linalg.norm(z); x=np.cross([0,1,0],z); x/=np.linalg.norm(x); H=np.stack([x,np.cross(z,x),z],1)
    H=H@rot(pitch,yaw,roll); r['head']=M4(H,nk+H@np.array([0,.5*k,0])); return neck(r,78,56)
def reach(r,s,p,twist=0,lo=.35,hi=1.15): # straight arm so that the hand end sits on point p
    k=r['k']; T=r['torso']; x=1.5 if s=='r' else -1.5; S=T[:3,3]+T[:3,:3]@np.array([x,.8,0])*k; v=np.array(p,float)-S; n=np.linalg.norm(v); a=v/n; u=-a; rt=T[:3,0]; rr=rt-u*(rt@u); rr/=np.linalg.norm(rr); R=np.stack([rr,u,np.cross(rr,u)],1)@rot(0,twist,0); r[s+'a']=M4(R,S+a*np.clip(n-1.0*k,lo*k,hi*k)); return r
def _sl(A,B,w): # blend of two block positions
    if w<=0: return A.copy()
    if w>=1: return B.copy()
    Q=A[:3,:3].T@B[:3,:3]; an=np.arccos(np.clip((np.trace(Q)-1)/2,-1,1)); v=np.array([Q[2,1]-Q[1,2],Q[0,2]-Q[2,0],Q[1,0]-Q[0,1]])
    if an<1e-7: R=A[:3,:3]
    else:
        if np.linalg.norm(v)<1e-6: e,E_=np.linalg.eigh((Q+Q.T)/2); v=E_[:,-1]
        v=v/np.linalg.norm(v); K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); q=an*w; R=A[:3,:3]@(np.eye(3)+np.sin(q)*K+(1-np.cos(q))*K@K)
    return M4(R,A[:3,3]*(1-w)+B[:3,3]*w)
def mix(a,b,w): # one man, two performances
    o={q:(_sl(a[q],b[q],w) if q!='k' else a[q]) for q in a}; return o
def reachw(r,s,p,w,**k): # the arm goes to a point only by the share w
    if w<=0: return r
    old=r[s+'a'].copy(); reach(r,s,p,**k); r[s+'a']=_sl(old,r[s+'a'],w); return r
def lookw(r,w,**k):
    if w<=0: return r
    old=r['head'].copy(); look(r,**k); r['head']=_sl(old,r['head'],w); return r
def hand(r,s): return (r[s+'a']@np.array([0,-1*r['k'],0,1]))[:3]
LOOK,SLEEVE={},{} # people of later films: who -> (top, trousers, boots), who -> length of the sleeve (2 = to the hand)
SK=dict(marco=(210,158,122),you=(234,184,146),vargo=(150,102,72),driver=(176,124,90),heavy=(168,118,88))
def draw(g,r,who,face='flat',brow=0,extra=None):
    k=r['k']; T=r['torso']; sk=SK[who]
    def b(M,c,s,col,**kw): g.box(np.array(c)*k,np.array(s)*k,col,M=M,tile=1.1*k,**kw)
    look_=dict(marco=((58,78,102),(58,78,102),(64,46,34)),you=((44,46,52),(52,66,104),(40,34,32)),vargo=((34,32,34),(98,98,104),(30,26,26)),driver=((30,30,34),(44,44,50),(74,46,30)),heavy=((70,64,48),(48,48,50),(26,24,24)),**LOOK)[who]; top,leg,boot=look_
    b(T,(0,0,0),(2.04,2.0,1.04),top)
    for a in('ra','la'):
        b(r[a],(0,-.02,0),(1,1.96,1),sk)
        sl=dict(vargo=(238,234,224)).get(who,top); L=dict(vargo=1.62,heavy=1.7,marco=.95,you=.95,driver=1.05,**SLEEVE)[who]; b(r[a],(0,1.02-L/2,0),(1.1,L,1.1),sl)
    for a in('rl','ll'): b(r[a],(0,.28,0),(1.02,1.44,1.02),leg); b(r[a],(0,-.72,-.03),(1.08,.56,1.12),boot)
    H=r['head']; hood=who=='you' and extra!='nohood'
    # the painted face: open, narrow, shut, left, right, soft, worry. old names still work
    st=dict(half='narrow',shut='shut').get(face) or ((('soft' if brow<0 else 'worry' if brow>=5 else 'open') if who=='marco' else 'open') if face in('flat','wide','none') else face)
    heads.put(g,who,H,k,st,sk,hood)
    sb=lambda c,hx,hy,hz: g.b.append(np.concatenate([(H@np.array([c[0]*k,c[1]*k,c[2]*k,1]))[:3],H[:3,:3].reshape(-1),[hx*k,hy*k,hz*k]]))
    sb((0,0,0),.41,.57,.41)
    if who in('vargo','driver'): w_=1 if who=='vargo' else .9; sb((0,.36,0),.98*w_,.02,1.06*w_); sb((0,.58,0),.42,.22,.46); [sb((s_*.92*w_,.50,0),.10,.10,.62*w_) for s_ in(-1,1)]
    if who=='marco': sb((0,.50,0),.42,.18,.42); sb((0,.26,.86),.40,.03,.24)
    if hood: sb((0,.1,.25),.66,.66,.50)
    if who=='marco':
        b(T,(0,.78,-.5),(.62,.5,.08),(226,222,212)); b(T,(-.55,.42,-.53),(.62,.24,.04),(226,222,212)); b(T,(0,-.98,0),(2.07,.14,1.07),(40,34,30))
    if who=='vargo':
        b(T,(0,.55,-.51),(.7,.9,.06),(238,234,224)); g.cyl((0,.02*k,-.56*k),.11*k,.05*k,(214,172,64),axis='z',M=T,n=10); b(T,(0,-.94,-.03),(2.06,.16,1.06),(30,24,22)); b(T,(0,-.92,-.55),(.42,.26,.06),(214,172,64))
        for s in(-1,1): b(T,(s*.2,.38,-.545),(.05,.75,.03),(214,172,64),r=(0,0,s*-14)) 
        b(r['la'],(0,-.5,0),(1.12,.07,1.12),(214,172,64)); b(r['ra'],(-.16,-1.0,-.5),(.24,.12,.1),(214,172,64))
    if who=='driver': b(H,(-.165,.120,-.60),(.235,.150,.05),(9,9,11)); b(H,(.165,.120,-.60),(.235,.150,.05),(9,9,11)); b(H,(0,.186,-.615),(.62,.018,.04),(150,118,52)); [b(H,(s_*.47,.150,-.36),(.03,.022,.46),(150,118,52),r=(0,s_*24,0)) for s_ in(-1,1)]; b(T,(0,.75,-.51),(.4,.4,.06),sk)
    if who=='heavy': b(T,(0,.2,-.53),(.16,1.7,.04),(40,36,28)); b(T,(0,-.98,0),(2.07,.16,1.07),(24,22,20))
    if who=='you': 
        if not hood: P_,C_=heads.hooddown(); g.t.append((P_*k)@T[:3,:3].T+T[:3,3]); g.c.append(C_.copy()); g.e.append(np.zeros(len(P_))); g.sp.append(np.zeros(len(P_)))
        b(T,(0,-.98,0),(2.07,.12,1.07),(30,32,36))

# test of the outlines: SIL=1 python3 film2.py sheet ... paints every man black
import os as _os
_draw=draw
def draw(g,r,who,*a,**k):
    i=len(g.c); q=_draw(g,r,who,*a,**k)
    if _os.environ.get('SIL'):
        for j in range(i,len(g.c)): g.c[j][:]=0; g.e[j][:]=0
        g.sil=True
    return q
