"""npcview.py: the soldier (R6 blocks, his real AK meshes) from all sides. Pose = the POSE tables of SoldierAnim (C0 of every joint, C1 = identity)"""
import json,sys,os,re,numpy as np,itertools
sys.path.insert(0,'/tmp/claude-0/s/616169558719/scratchpad/gunsim'); os.environ.setdefault('GUNSIM','')
import view as V
from PIL import Image,ImageDraw
H=os.path.dirname(os.path.abspath(__file__))
def CF(*a):
    M=np.eye(4)
    if len(a)==3: M[:3,3]=a
    elif len(a)==12: M[:3,3]=a[:3]; M[:3,:3]=np.array(a[3:]).reshape(3,3)
    return M
def ang(x=0,y=0,z=0): # CFrame.Angles, degrees
    x,y,z=np.radians([x,y,z]); X=np.array([[1,0,0],[0,np.cos(x),-np.sin(x)],[0,np.sin(x),np.cos(x)]]); Y=np.array([[np.cos(y),0,np.sin(y)],[0,1,0],[-np.sin(y),0,np.cos(y)]]); Z=np.array([[np.cos(z),-np.sin(z),0],[np.sin(z),np.cos(z),0],[0,0,1]]); M=np.eye(4); M[:3,:3]=X@Y@Z; return M
def poses(path='/home/user/ggg/arena/enemies/SoldierAnim.client.lua'):
    s=open(path).read(); P={}
    for n in re.findall(r'\n\t(\w+) = \{\n\t\trs = ',s):
        b=s[s.index('\n\t%s = {\n'%n):]; b=b[:b.index('\n\t},')]; P[n]={k:CF(*[float(x) for x in v.split(',')]) for k,v in re.findall(r'\n\t\t(\w+) = CF\(([^)]*)\)',b)}
    return P
HIP_R=CF(0.5996,-1.9913,0,0.9962,-0.0872,0,0.0872,0.9962,0,0,0,1); HIP_L=CF(-0.5996,-1.9913,0,0.9962,0.0872,0,-0.0872,0.9962,0,0,0,1)
# gun: real parts, moved into handle space like in the game (fit of the built model)
AK=json.load(open(H+'/ak.json')); B=json.load(open('/home/user/ggg/arena/enemies/pose/akparts.json'))
def fit():
    A=[];C=[]
    for p in AK['parts']:
        for q in B['parts']:
            if np.allclose(np.array(p['s'])*1.1,q[12:15],atol=.006) and sum(np.allclose(np.array(p['s'])*1.1,r[12:15],atol=.006) for r in B['parts'])==1: A.append(p['cf'][:3]); C.append(q[:3])
    A=np.array(A)*1.1; C=np.array(C); a0,c0=A.mean(0),C.mean(0); U,_,Vt=np.linalg.svd((A-a0).T@(C-c0)); R=(Vt.T@np.diag([1,1,np.sign(np.linalg.det(Vt.T@U.T))])@U.T); t=c0-R@a0; err=np.abs((R@A.T).T+t-C).max(); return R,t,err,len(A)
FR,FT,FE,FN=fit()
def guntris(K):
    out=[]
    for p in AK['parts']:
        sm=p.get('sm') or {}; mid=p.get('meshId') or sm.get('id'); m=V.mesh(mid) if mid else None; R=np.array(p['cf'][3:]).reshape(3,3); c=np.array(p['cf'][:3])
        if m is None: v,f=V.BV*np.array(p['s']),V.BF
        else:
            v,f=m; v=v*np.array(sm['scale'])+np.array(sm['offset']) if sm else v*(np.array(p['s'])/np.array(p['meshSize']))
        w=((v@R.T+c)*1.1)@FR.T+FT; col=[int(p['c'][i:i+2],16) for i in(0,2,4)]; out.append((w[f].reshape(-1,3)*K,np.array(col,float)))
    return out
GT={}
def gun(K):
    if K not in GT: GT[K]=guntris(K)
    return GT[K]
LG=np.array(B['lg']); MZ=np.array(B['mz'])
SKIN=(198,154,112); SHIRT=(34,34,38); JEAN=(44,72,150); BOOT=(92,54,30); HAIR=(26,24,26); WHITE=(225,225,222)
def headmesh():
    try:
        sys.path.insert(0,'/home/user/ggg/arena/npc/rbx'); import rbxmesh; r=rbxmesh.parse(open('/home/user/ggg/arena/npc/rbx/head.mesh','rb').read()) if hasattr(rbxmesh,'parse') else None; return r
    except Exception as e: return None
def box(size,cen=(0,0,0)): return (V.BV*np.array(size)+np.array(cen))[V.BF].reshape(-1,3)
def rig(P,K=1.0,twist=0,pitch=0,legs=0,extra=None):
    """world matrices with the feet on the ground at y=0, he looks to -Z"""
    hrp=CF(0,3,0); rot=ang(0,twist,0)@P['root']@ang(pitch*.55,0,0); T=hrp@rot; inv=np.linalg.inv(rot); ap=ang(pitch*.45,0,0)
    ra=T@CF(0,.5,0)@ap@CF(0,-.5,0)@P['rs']; la=T@CF(0,.5,0)@ap@CF(0,-.5,0)@P['ls']; hd=T@P['neck']@ang(-pitch*.2,0,0); rl=hrp@HIP_R@CF(0,1,0)@ang(legs,0,0)@CF(0,-1,0); ll=hrp@HIP_L@CF(0,1,0)@ang(-legs,0,0)@CF(0,-1,0)
    return dict(torso=T,ra=ra,la=la,head=hd,rl=rl,ll=ll,gun=ra@P['gun'],K=K)
def tris(r):
    o=[]
    def add(M,t,c): o.append((t@M[:3,:3].T+M[:3,3],np.array(c,float)))
    add(r['torso'],box((2.04,2,1.04)),SHIRT); add(r['torso'],box((.5,.62,.06),(0,.72,-.50)),WHITE); add(r['torso'],box((2.06,.22,1.08),(0,-.98,0)),(96,62,30))
    for a in('ra','la'): add(r[a],box((1.0,1.0,1.0),(0,-.5,0)),SKIN); add(r[a],box((1.10,1.12,1.10),(0,.46,0)),SHIRT)
    for a in('rl','ll'): add(r[a],box((1.0,1.45,1.0),(0,.27,0)),JEAN); add(r[a],box((1.06,.56,1.08),(0,-.73,0)),BOOT)
    add(r['head'],box((1.1,1.2,1.1)),SKIN); add(r['head'],box((1.24,.52,1.26),(0,.52,.03)),HAIR); add(r['head'],box((1.24,.7,.5),(0,.12,.42)),HAIR); add(r['head'],box((.14,.10,.04),(-.22,.08,-.56)),(20,20,20)); add(r['head'],box((.14,.10,.04),(.22,.08,-.56)),(20,20,20)); add(r['head'],box((.40,.05,.04),(0,-.28,-.56)),(80,40,30))
    for t,c in gun(r['K']): add(r['gun'],t,c)
    return o
SUN=np.array([-.45,.8,-.55]); SUN/=np.linalg.norm(SUN)
def shot(r,az,el=8,dist=11,fov=34,W=300,Hh=340,look=(0,2.7,0),ss=2,bg=(150,163,178)):
    """az = where the camera stands around him: 0 in front, 90 = his right side ... degrees"""
    a,e=np.radians([az,el]); at=np.array(look,float); d=np.array([np.sin(a)*np.cos(e),np.sin(e),-np.cos(a)*np.cos(e)]); cam=at+d*dist; z=d; x=np.cross([0,1,0],z); x/=np.linalg.norm(x); y=np.cross(z,x); R=np.column_stack([x,y,z]); w,h=W*ss,Hh*ss; f=(h/2)/np.tan(np.radians(fov)/2); img=np.empty((h,w,3),np.uint8); img[:]=bg; zb=np.zeros((h,w),np.float32)
    g=np.array([[-30,0,-30],[30,0,-30],[30,0,30],[-30,0,-30],[30,0,30],[-30,0,30]],float); G=[(g,np.array([112,114,120.]))]+tris(r); TT=[];CC=[]
    for t,c in G:
        t=t.reshape(-1,3,3); n=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9); vd=cam-t.mean(1); vd/=np.linalg.norm(vd,axis=1,keepdims=True); s=np.sign((n*vd).sum(1)); s[s==0]=1; n=n*s[:,None]; k=.50+.42*np.clip(n@SUN,0,1)+.16*np.clip((n*vd).sum(1),0,1)+.10*n[:,1]; TT.append(((t-cam)@R).reshape(-1,9)); CC.append(np.clip(c[None]*k[:,None]+(10 if c.max()<60 else 0),0,255))
    T=np.ascontiguousarray(np.concatenate(TT),np.float32); C=np.ascontiguousarray(np.concatenate(CC),np.float32); V.L.raster(len(T),T,C,zb,img,w,h,f); return Image.fromarray(img).resize((W,Hh),Image.BOX)
VIEWS=[('front',0),('front left',-40),('his left',-90),('front right',40),('his right',90),('from above',-20)]
def sheet(L,out,W=230,Hh=290,views=VIEWS):
    """L = [(name, pose, kwargs for rig)]"""
    o=Image.new('RGB',((W+2)*len(views),(Hh+2)*len(L)),(16,16,20))
    for j,(n,P,k) in enumerate(L):
        r=rig(P,**k)
        for i,(v,az) in enumerate(views): im=shot(r,az,60 if v=='from above' else 8,W=W,Hh=Hh); ImageDraw.Draw(im).text((4,3),(n if i==0 else v),fill=(255,220,80) if i==0 else (240,240,240),font=V.font(14)); o.paste(im,(i*(W+2),j*(Hh+2)))
    o.save(out); return o.size
def report(P,**k):
    """how far the arm tops are from the shoulders and the hands from grip and handguard, how much gun is buried in the arms, torso, head"""
    r=rig(P,**k); T=r['torso']; K=r['K']; o={}
    for a,sx in(('ra',1),('la',-1)): top=(np.linalg.inv(T)@r[a]@np.array([0,.5,0,1]))[:3]; o[a+'_off_shoulder']=round(float(np.linalg.norm(top-np.array([1.5*sx,.5,0]))),2)
    hand=lambda a:(r[a]@np.array([0,-1,0,1]))[:3]; g=r['gun']; pt=lambda q:(g@np.append(q,1))[:3]
    o['right hand to grip']=round(float(np.linalg.norm(hand('ra')-pt(np.array([0,-.12,.05])*K))),2); o['left hand to handguard']=round(float(np.linalg.norm(hand('la')-pt(LG*K))),2)
    pts=np.concatenate([t for t,_ in gun(K)])[::7]; w=pts@g[:3,:3].T+g[:3,3]
    for n,h in(('ra',(.5,1,.5)),('la',(.5,1,.5)),('torso',(1,1,.5)),('head',(.55,.6,.55))): q=(np.linalg.inv(r[n])@np.c_[w,np.ones(len(w))].T).T[:,:3]; o['gun in '+n]='%d%%'%round(100*(np.abs(q)<np.array(h)).all(1).mean())
    z=pts[:,2]; o['gun length']=round(float((z.max()-z.min())),2); d=g[:3,:3]@np.array([0,0,-1]); o['muzzle']='%d deg up, %d deg to his left'%(round(np.degrees(np.arcsin(d[1]))),round(np.degrees(np.arctan2(-d[0],-d[2])))); return o
if __name__=='__main__':
    P=poses(); print('gun fit: worst %.3f studs over %d parts'%(FE,FN)); print(sheet([('IDLE now',P['idle'],{}),('AIM now',P['aim'],{})],'/tmp/claude-0/s/616169558719/scratchpad/npc/pose/now.png'))
    for n in('idle','aim'): print(n,report(P[n]))
