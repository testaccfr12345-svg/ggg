"""the planned per-frame maths of SoldierAnim in numpy: does the hold stay right between the poses, up / down, in recoil and reload?"""
from posekit import *
def lerp(A,B,k): # CFrame:Lerp = straight line + shortest turn
    M=np.eye(4); M[:3,3]=A[:3,3]*(1-k)+B[:3,3]*k; R=A[:3,:3].T@B[:3,:3]; c=np.clip((np.trace(R)-1)/2,-1,1); a=np.arccos(c)
    if a<1e-6: M[:3,:3]=A[:3,:3]; return M
    if np.pi-a<1e-4: w,v=np.linalg.eigh((R+R.T)/2); u=v[:,-1]
    else: u=np.array([R[2,1]-R[1,2],R[0,2]-R[2,0],R[1,0]-R[0,1]])/(2*np.sin(a))
    K=np.array([[0,-u[2],u[1]],[u[2],0,-u[0]],[-u[1],u[0],0]]); q=a*k; M[:3,:3]=A[:3,:3]@(np.eye(3)+np.sin(q)*K+(1-np.cos(q))*K@K); return M
def state(I,A,k=0,twist=0,pitch=0,kick=0,rl=0,legs=0,K=.78,PL=None):
    p={n:lerp(I[n],A[n],k) for n in('rs','ls','neck','root','gun')}; r0=p['root'].copy(); r0[:3,3]=0; pt=pitch*k
    rot=ang(0,twist,0)@ang(pt*.55-np.degrees(kick*.04),0,0)@p['root']; hrp=CF(0,3,0); T=hrp@rot
    turn=np.linalg.inv(r0)@ang(pt*.45+np.degrees(kick*.09),0,0)@CF(0,0,kick*.12)@r0; lift=CF(0,.5,0)@turn@CF(0,-.5,0)
    ra=T@lift@p['rs']; la=T@lift@p['ls']
    if PL is not None and rl: la=T@lift@lerp(p['ls'],PL,rl)
    hd=T@p['neck']@ang(pt*.35,0,0); rlg=hrp@HIP_R@CF(0,1,0)@ang(legs,0,0)@CF(0,-1,0); ll=hrp@HIP_L@CF(0,1,0)@ang(-legs,0,0)@CF(0,-1,0)
    return dict(torso=T,ra=ra,la=la,head=hd,rl=rlg,ll=ll,gun=ra@p['gun']@ang(0,0,np.degrees(rl*.25)),K=K)
def strip(L,out,W=230,Hh=270,views=((0,8),(38,8),(-90,8)),cols=1):
    o=Image.new('RGB',((W+2)*len(L),(Hh+2)*len(views)),(16,16,20))
    for i,(n,r) in enumerate(L):
        for j,(az,el) in enumerate(views): im=shot(r,az,el,W=W,Hh=Hh); 
        for j,(az,el) in enumerate(views): im=shot(r,az,el,W=W,Hh=Hh); ImageDraw.Draw(im).text((4,3),n if j==0 else '',fill=(255,220,80),font=V.font(14)); o.paste(im,(i*(W+2),j*(Hh+2)))
    o.save(out); print(o.size)
LOW=dict(K=.82,B=-26,butt=(.76,.74,-.62),pitch=-36,yaw=40,lh=1.92,dropR=.30,backR=-.14,outR=.06,dropL=.33,outL=-.30,pr=(1.45,.45,-.1),pl=(-1.40,.40,-.2),headP=-4)
AIM=dict(K=.82,B=-44,butt=(.80,1.00,-.40),lh=1.85,dropR=.22,backR=-.28,outR=.02,dropL=.52,outL=-.14,pr=(1.2,.48,-.3),pl=(-1.22,.25,-.45),headP=-6,headR=-6,neckAt=(.03,1.5,-.04))
BELT=CF(-1.48,.02,-.42)@ang(34,8,10) # left hand at the magazines on his belt, arm still on the shoulder
if __name__=='__main__':
    I,A=make(**LOW),make(**AIM)
    strip([('idle',state(I,A,0)),('raise 25%',state(I,A,.25)),('raise 50%',state(I,A,.5)),('raise 75%',state(I,A,.75)),('aim',state(I,A,1)),('aim up 30',state(I,A,1,pitch=30)),('aim down 30',state(I,A,1,pitch=-30)),('recoil',state(I,A,1,kick=1.2))],'mv.png')
