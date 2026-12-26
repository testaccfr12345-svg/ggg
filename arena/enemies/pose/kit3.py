"""kit3: arms given by the point where their back end sits (torso space, 'elbow') and by where the hand end sits on the gun (right, up, back from grip / wood, in gun axes)"""
from posekit import *
WOOD=np.array([-.03,.40,-1.66])
def make3(K=.80,B=-48,lean=0,butt=(.80,.92,-.40),pitch=0,yaw=0,roll=0,hr=(.0,-.36,-.25),hl=(-.10,-.36,-.10),er=(1.30,.25,.45),el=(-.75,-.35,-.25),tr=0,tl=0,headP=-6,headY=0,headR=-7,neckAt=(.04,1.5,-.05)):
    root=ang(0,B,0)@ang(lean,0,0); T=root; t3=lambda p:(T@np.append(p,1))[:3]
    G=ang(0,yaw,0)@ang(pitch,0,0)@ang(0,0,roll); Rg=rx(G); g0=t3(np.array(butt))-Rg@(BUTT*K); gun=np.eye(4); gun[:3,:3]=Rg; gun[:3,3]=g0
    a=g0+Rg@np.array(hr); b=g0+Rg@(WOOD*K+np.array(hl))
    def arm(E,h,tw):
        d=h-t3(np.array(E)); n=np.linalg.norm(d); d/=n; Y=-d; ref=rx(T)[:,0]; X=ref-Y*(ref@Y)
        if np.linalg.norm(X)<.2: ref=Rg[:,2]; X=ref-Y*(ref@Y)
        X/=np.linalg.norm(X); Z=np.cross(X,Y); M=np.eye(4); M[:3,:3]=np.column_stack([X,Y,Z])@rx(ang(0,tw,0)); M[:3,3]=h-d; return M,n
    A,nr=arm(er,a,tr); L,nl=arm(el,b,tl); iT=np.linalg.inv(T); neck=CF(*neckAt)@ang(-lean,0,0)@ang(0,-B+headY,0)@ang(headP,0,headR)
    P=dict(rs=iT@A,ls=iT@L,neck=neck,root=root,gun=np.linalg.inv(A)@gun); P['_n']=(nr,nl); return P
def info(P,K):
    o=[]
    for n,a in(('R','rs'),('L','ls')):
        top=(P[a]@np.array([0,1,0,1]))[:3]; hand=(P[a]@np.array([0,-1,0,1]))[:3]; q=np.abs(top)-np.array([1,1,.5]); gap=np.linalg.norm(np.maximum(q,0)); d=(P['root']@P[a])[:3,:3]@np.array([0,-1,0]); o.append('%s back end %s, %.2f from the chest, points %.0f up'%(n,np.round(top,2),gap,np.degrees(np.arcsin(d[1]))))
    return ' | '.join(o)
def show3(L,out,W=290,Hh=290,views=(('front right',38),('at you',3),('his right',88),('front left',-35),('behind',150))):
    o=Image.new('RGB',((W+3)*len(views),(Hh+3)*len(L)),(16,16,20))
    for j,(n,a) in enumerate(L):
        P=make3(**a) if 'rs' not in a else a; K=a.get('K',.80) if 'rs' not in a else .82; r=rig(P,K=K); print(n,info(P,K),{k:v for k,v in report(P,K=K).items() if k.startswith('gun in')})
        for i,(v,az) in enumerate(views): im=shot(r,az,4,dist=11,fov=31,W=W,Hh=Hh,look=(0,3.0,0)); ImageDraw.Draw(im).text((5,3),n if i==0 else v,fill=(255,220,80) if i==0 else (240,240,240),font=V.font(18 if i==0 else 13)); o.paste(im,(i*(W+3),j*(Hh+3)))
    o.save(out); print(o.size)
# the picked aim (2026-12-22): stock in the shoulder, right arm level like a raised elbow, left arm up from under the left shoulder, hand low on the wood so that
# from the front the face is free (97%) and the gun is seen beside it. Found with search3.py, two arms at the same height look like a zombie
AIM3=dict(K=.82,B=-45,butt=(.96,.98,-.25),el=(-.90,-.37,-.55),hl=(-.12,-.58,-.44),er=(1.28,.15,.47),hr=(.10,-.29,-.36),headP=-4,headR=-9,neckAt=(.04,1.5,-.05))
