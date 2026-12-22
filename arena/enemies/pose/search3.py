"""search3.py : aims around AIM3; counts what you really see of gun and face from the front and the sides, hands must touch grip and wood"""
from kit3 import *
import random,sys,time
from multiprocessing import Pool
ID={'gun':(250,10,10),'face':(10,250,10),'rest':(10,10,250)}
def tr(r,skip=()):
    o=[]; add=lambda M,t,c:o.append((t@M[:3,:3].T+M[:3,3],c))
    add(r['torso'],box((2.04,2,1.04)),ID['rest'])
    if 'arms' not in skip:
        for a in('ra','la'): add(r[a],box((1.04,2,1.04)),ID['rest'])
    for a in('rl','ll'): add(r[a],box((1,2,1)),ID['rest'])
    add(r['head'],box((1.1,1.2,1.1)),ID['rest']); add(r['head'],box((.96,.80,.04),(0,-.06,-.56)),ID['face']); add(r['head'],box((1.24,.52,1.26),(0,.52,.03)),ID['rest'])
    if 'gun' not in skip:
        for t,c in gun(r['K']): add(r['gun'],t,ID['gun'])
    return o
def count(T,az,el=3,dist=14,fov=26,S=170,look=(0,3.3,0)):
    a,e=np.radians([az,el]); at=np.array(look,float); d=np.array([np.sin(a)*np.cos(e),np.sin(e),-np.cos(a)*np.cos(e)]); cam=at+d*dist; x=np.cross([0,1,0],d); x/=np.linalg.norm(x); y=np.cross(d,x); R=np.column_stack([x,y,d]); f=(S/2)/np.tan(np.radians(fov)/2); img=np.zeros((S,S,3),np.uint8); zb=np.zeros((S,S),np.float32)
    V_=np.concatenate([((t-cam)@R).reshape(-1,9) for t,_ in T]).astype(np.float32); C=np.concatenate([np.tile(np.array(c,np.float32),(len(t)//3,1)) for t,c in T]).astype(np.float32); V.L.raster(len(V_),np.ascontiguousarray(V_),np.ascontiguousarray(C),zb,img,S,S,f); return int((img[:,:,0]>150).sum()),int((img[:,:,1]>150).sum())
FR=(-9,0,9)
def score(P,K,full=False):
    r=rig(P,K=K); T=tr(r); base=tr(r,('arms','gun')); g0=[t for t in T if t[1]==ID['gun']]
    front=[count(T,a) for a in FR]; free=[count(base,a)[1] for a in FR]; gunf=np.mean([f[0] for f in front]); face=np.mean([f[1]/max(1,b) for f,b in zip(front,free)])
    side={a:count(T,a)[0]/max(1,count(g0,a)[0]) for a in((38,-38,88,-88) if full else (38,-38))}
    return gunf,face,side
def touch(P,K):
    g=np.linalg.inv(P['ls'])@P['rs']@P['gun']; q=lambda M,p:(M@np.append(np.array(p)*K,1))[:3]; w=q(g,(-.03,.27,-1.78)); a=np.maximum(np.abs(w)-np.array([.5,1,.5]),0); gr=q(P['gun'],(0,-.12,0)); b=np.maximum(np.abs(gr)-np.array([.5,1,.5]),0)
    gap=lambda a:(lambda t:float(np.linalg.norm(np.maximum(np.abs(t)-np.array([1,1,.5]),0))))((P[a]@np.array([0,1,0,1]))[:3]); return float(np.linalg.norm(a)),float(np.linalg.norm(b)),gap('rs'),gap('ls')
def one(seed):
    R=random.Random(seed); u=R.uniform; a=dict(AIM3,B=u(-50,-32),butt=(u(.80,1.02),u(.92,1.10),u(-.30,-.08)),hl=(u(-.34,-.02),u(-.58,-.40),u(-.45,-.12)),el=(u(-.85,-.35),u(-.85,-.35),u(-.6,-.2)),hr=(u(-.04,.12),u(-.46,-.34),u(-.26,-.12)),er=(u(1.2,1.45),u(.05,.30),u(.3,.5)),headP=u(-8,-3),headR=u(-10,-4))
    P=make3(**a); tw,tg,gr,gl=touch(P,a['K'])
    lu=np.degrees(np.arcsin(-(P['root']@P['ls'])[1,1])); ru=np.degrees(np.arcsin(-(P['root']@P['rs'])[1,1]))
    if tw>.02 or tg>.02 or gl>.20 or gr>.20 or not 17<lu<38 or not -4<ru<14: return None
    gf,fa,s=score(P,a['K']); return gf,fa,s[38],s[-38],a,(tw,tg,gr,gl,lu,ru)
if __name__=='__main__':
    OLD=poses('old_anim.lua')['aim']; o=score(OLD,1.0,True); print('OLD   gun px from the front %.0f, face free %.0f%%, gun seen from the sides'%(o[0],o[1]*100),{k:round(v,2) for k,v in o[2].items()}); n=score(make3(**AIM3),AIM3['K'],True); print('IN    gun px from the front %.0f, face free %.0f%%'%(n[0],n[1]*100),{k:round(v,2) for k,v in n[2].items()},'touch',np.round(touch(make3(**AIM3),AIM3['K']),2))
    t=time.time(); N=int(sys.argv[1])
    with Pool(4) as p: L=[x for x in p.imap_unordered(one,range(N),64) if x]
    L.sort(key=lambda x:-(x[0]/n[0]*1.0+x[1]*1.6+x[2]*1.0+x[3]*.7)); print('%d of %d allowed, %.0f s'%(len(L),N,time.time()-t)); import json; json.dump([(x[0],x[1],x[2],x[3],{k:v for k,v in x[4].items()},x[5]) for x in L[:40]],open('search3.json','w'))
    for x in L[:6]: print('gun %.0f face %.0f%% right %.2f left %.2f'%(x[0],x[1]*100,x[2],x[3]),{k:(tuple(round(q,2) for q in v) if isinstance(v,(tuple,list)) else round(v,2)) for k,v in x[4].items() if k not in('neckAt','K')},np.round(x[5],2))
