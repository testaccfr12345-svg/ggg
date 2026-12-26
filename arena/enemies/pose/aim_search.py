# Offline search for the soldier AIM pose (HRP space, -Z forward). Gun points along HRP forward.
import json, numpy as np, itertools, math, sys
d=json.load(open(sys.argv[1] if len(sys.argv)>1 else 'akparts.json'))
K=float(sys.argv[2]) if len(sys.argv)>2 else 1.0   # extra gun scale vs the built model
pts=[]
for p in d['parts']:
    c=np.array(p[:3]);R=np.array(p[3:12]).reshape(3,3);s=np.array(p[12:15])
    for f in itertools.product((-.5,0,.5),repeat=3):
        pts.append(c+R@(s*np.array(f)*0.9))
G=np.array(pts)*K
LG=np.array(d['lg'])*K
STOCK=np.array([0,0.28,1.57])*K
def rotY(a):
    c,s=math.cos(a),math.sin(a); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def armBox(pivot,hand,look):
    dd=(hand-pivot); dist=np.linalg.norm(dd); dd/=dist
    Y=-dd; X=np.cross(Y,look)
    X = X/np.linalg.norm(X) if np.linalg.norm(X)>0.1 else np.array([1.,0,0])
    Z=np.cross(X,Y); R=np.stack([X,Y,Z],1); c=hand-dd*1
    return R,c,dist
def inside(R,c,half,W): return np.all(np.abs((W-c)@R)<half,axis=1)
def hidden(R,c,half,W,cam):
    # gun points whose line to the camera passes through the box (slab test)
    o=(cam-c)@R; dirs=(W-cam)@R
    o=np.broadcast_to(o,dirs.shape)
    with np.errstate(divide='ignore',invalid='ignore'):
        t1=(-half-o)/dirs; t2=(half-o)/dirs
    tmin=np.nanmax(np.minimum(t1,t2),axis=1); tmax=np.nanmin(np.maximum(t1,t2),axis=1)
    return (tmax>=np.maximum(tmin,0))&(tmin<0.98)
best=[]
fwd=np.array([0,0,-1.])
cams=[rotY(math.radians(a))@np.array([0,1.6,-9.]) for a in (-40,-15,15,40)]
for B in range(-75,1,5):
    TR=rotY(math.radians(B)); look=TR@fwd
    Rp=TR@np.array([1.5,0.5,0]); Lp=TR@np.array([-1.5,0.5,0])
    sh=TR@np.array([0.55,0.55,-0.5])
    for gx,gy,gz in itertools.product(np.arange(-0.6,1.21,0.1),np.arange(-0.2,1.01,0.1),np.arange(-2.4,-0.39,0.1)):
        grip=np.array([gx,gy,gz])
        stock=grip+STOCK
        sgap=np.linalg.norm(stock-sh)
        if sgap>0.6: continue
        rh=grip+np.array([0,-0.2,0.05])
        lh=grip+LG+np.array([0,-0.42,0])
        dR=np.linalg.norm(rh-Rp); dL=np.linalg.norm(lh-Lp)
        if abs(dR-2)>0.4 or abs(dL-2)>0.4: continue
        W=G+grip
        RR,rc,_=armBox(Rp,rh,look); LR,lc,_=armBox(Lp,lh,look)
        half=np.array([.5,1,.5])
        # clipping (ignore the bit right at each hand)
        nr=(inside(RR,rc,half*[0.9,0.9,0.9],W)&(np.linalg.norm(W-rh,axis=1)>0.45)).sum()
        nl=(inside(LR,lc,half*[0.9,0.9,0.9],W)&(np.linalg.norm(W-lh,axis=1)>0.45)).sum()
        nt=inside(TR,np.zeros(3),np.array([1,1,.5]),W).sum()+inside(np.eye(3),np.array([0,1.5,0]),np.array([.6,.6,.6]),W).sum()
        hid=0
        for cam in cams:
            hid+=(hidden(RR,rc,half,W,cam)|hidden(LR,lc,half,W,cam)).mean()
        score=nr*0.3+nl*0.3+nt*2+hid*10+sgap*4+abs(dR-2)*3+abs(dL-2)*3+abs(gy-0.5)*0.5
        best.append((round(score,2),B,round(gx,2),round(gy,2),round(gz,2),round(sgap,2),round(dR,2),round(dL,2),int(nr),int(nl),int(nt),round(hid/4,2)))
best.sort()
for b in best[:12]: print(b)
print(len(best))
