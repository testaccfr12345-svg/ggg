"""mo.py: contact sheets of real people on six blocks, one or two actors in the same room.
python3 mo.py OUT.png clip[+clip2]:from:to:count[:az[:el[:dist]]] ..."""
import sys,os,ctypes
os.chdir(os.path.dirname(os.path.abspath(__file__))); import paths
import numpy as np
from PIL import Image,ImageDraw,ImageFont
import r6
from mocap import clip
L=ctypes.CDLL(paths.lib('rast'))
FP=np.ctypeslib.ndpointer(np.float32,flags='C'); U8=np.ctypeslib.ndpointer(np.uint8,flags='C')
L.raster.argtypes=[ctypes.c_int,FP,FP,FP,U8,ctypes.c_int,ctypes.c_int,ctypes.c_float]
F=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',10) if os.path.exists('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf') else ImageFont.load_default()
BV=np.array([[x,y,z] for x in(-.5,.5) for y in(-.5,.5) for z in(-.5,.5)],np.float32)
BF=np.array([[0,1,3],[0,3,2],[4,6,7],[4,7,5],[0,4,5],[0,5,1],[2,3,7],[2,7,6],[0,2,6],[0,6,4],[1,5,7],[1,7,3]],np.int32)
def box(size,cen=(0,0,0)): return (BV*np.array(size)+np.array(cen))[BF].reshape(-1,3)
LOOKS=dict(marco=dict(skin=(196,140,100),shirt=(62,82,112),leg=(62,82,112),boot=(60,44,34),hair=(30,26,26),mid=(230,228,222)),vargo=dict(skin=(150,100,70),shirt=(236,232,220),leg=(96,96,104),boot=(26,26,28),hair=(226,208,170),mid=(24,24,28),hat=True))
def man(r,k):
    c=LOOKS[k]; o=[]
    def add(M,t,col): o.append((t@M[:3,:3].T+M[:3,3],np.array(col,float)))
    add(r['torso'],box((2.0,2,1.0)),c['mid'] if k=='vargo' else c['shirt']); add(r['torso'],box((.5,.6,.06),(0,.7,-.5)),(236,232,220))
    for a in('ra','la'): add(r[a],box((1,1,1),(0,-.5,0)),c['skin']); add(r[a],box((1.08,1.1,1.08),(0,.46,0)),c['shirt'])
    for a in('rl','ll'): add(r[a],box((1,1.45,1),(0,.27,0)),c['leg']); add(r[a],box((1.05,.56,1.06),(0,-.73,0)),c['boot'])
    add(r['head'],box((1.15,1.2,1.15)),c['skin']); add(r['head'],box((.14,.2,.04),(-.2,.1,-.58)),(15,15,15)); add(r['head'],box((.14,.2,.04),(.2,.1,-.58)),(15,15,15)); add(r['head'],box((.4,.05,.04),(0,-.26,-.58)),(40,20,20))
    if c.get('hat'): add(r['head'],box((2.1,.12,2.1),(0,.5,0)),c['hair']); add(r['head'],box((1.25,.55,1.25),(0,.8,0)),c['hair'])
    else: add(r['head'],box((1.25,.45,1.25),(0,.5,.02)),c['hair'])
    return o
def ground(cx,cz,n=6,s=2):
    T=[];C=[]
    for i in range(-n,n):
        for j in range(-n,n):
            x,z=(np.floor(cx/s)+i)*s,(np.floor(cz/s)+j)*s; a,b,c,d=[x,0,z],[x+s,0,z],[x+s,0,z+s],[x,0,z+s]; T+=a+b+c+a+c+d; C+=[(96,98,104) if (int(np.floor(cx/s))+i+int(np.floor(cz/s))+j)%2 else (84,86,92)]*2
    return np.array(T,np.float32).reshape(-1,3),np.array(C,np.float32)
SUN=np.array([-.4,.8,.45]); SUN/=np.linalg.norm(SUN)
def view(items,eye,look,W,H,fov=35,ss=2,bg=(128,136,148),gnd=None):
    w,h=W*ss,H*ss; f=(h/2)/np.tan(np.radians(fov)/2); z=np.array(eye,float)-np.array(look,float); z/=np.linalg.norm(z); x=np.cross([0,1,0],z); x/=np.linalg.norm(x); R=np.stack([x,np.cross(z,x),z],1)
    img=np.empty((h,w,3),np.uint8); img[:]=bg; zb=np.zeros((h,w),np.float32); TT=[];CC=[]
    if gnd: t,c=gnd; TT.append(((t-eye)@R).reshape(-1,9)); CC.append(c)
    for t,c in items:
        t=np.asarray(t,float); T3=t.reshape(-1,3,3); n=np.cross(T3[:,1]-T3[:,0],T3[:,2]-T3[:,0]); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9); mid=T3.mean(1); vd=eye-mid; vd/=np.linalg.norm(vd,axis=1,keepdims=True); s=np.sign((n*vd).sum(1)); s[s==0]=1; n=n*s[:,None]
        k=.40+.5*np.clip(n@SUN,0,1)+.22*np.clip((n*vd).sum(1),0,1); TT.append(((t-eye)@R).reshape(-1,9)); CC.append(np.clip(c[None]*k[:,None]+8,0,255))
    T=np.ascontiguousarray(np.concatenate(TT),np.float32); C=np.ascontiguousarray(np.concatenate(CC),np.float32); L.raster(len(T),T,C,zb,img,w,h,f)
    return Image.fromarray(img).resize((W,H),Image.LANCZOS)
def scale2(c,k): # both people of a pair must use the same scale, else they do not touch
    for n in c['P']: c['P'][n]=c['P'][n]*k
def main():
    out=sys.argv[1]; J=[a.split(':') for a in sys.argv[2:]]; n=max(int(j[3]) for j in J); W,H=150,170; o=Image.new('RGB',((W+1)*n,(H+1)*len(J)),(14,14,16))
    for a,j in enumerate(J):
        names=j[0].split('+'); C=[clip(x) for x in names]; B=[r6.body(c) for c in C]; idx=np.clip(np.linspace(float(j[1])*C[0]['fps'],float(j[2])*C[0]['fps'],int(j[3])).astype(int),0,min(c['T'] for c in C)-1)
        az=float(j[4]) if len(j)>4 and j[4] else 30; el=float(j[5]) if len(j)>5 and j[5] else 8; dist=float(j[6]) if len(j)>6 and j[6] else (13 if len(C)==1 else 20)
        R=[r6.rigs(c,idx,b=b) for c,b in zip(C,B)]; h0=np.mean([b['hips'][idx[0]] for b in B],0); fw=-B[0]['torso'][idx[0]][:,2]; base=np.degrees(np.arctan2(fw[0],fw[2]))
        for i in range(len(idx)):
            m=np.mean([b['hips'][idx[i]] for b in B],0); y=min(min((r[l]@np.array([sx*.5,-1,sz*.5,1]))[1] for l in('rl','ll') for sx in(-1,1) for sz in(-1,1)) for r in [Q[i] for Q in R])
            A=np.radians(base+az); E=np.radians(el); ctr=np.array([m[0],2.9,m[2]]); eye=ctr+dist*np.array([np.sin(A)*np.cos(E),np.sin(E),np.cos(A)*np.cos(E)])
            it=[]
            for k,Q in enumerate(R):
                r={q:v.copy() for q,v in Q[i].items()}
                for q in r: r[q][1,3]-=0*y
                it+=man(r,['marco','vargo'][k])
            im=view(it,eye,ctr,W,H,gnd=ground(m[0],m[2])); d=ImageDraw.Draw(im); d.text((3,2),('%s '%j[0] if i==0 else '')+'%.2f'%(idx[i]/C[0]['fps']),fill=(255,220,80),font=F); o.paste(im,(i*(W+1),a*(H+1)))
        print(j[0],'len %.1f s'%(C[0]['T']/C[0]['fps']),'dist %.2f'%np.linalg.norm((B[0]['hips']-B[-1]['hips'])[idx[0]][[0,2]]))
    o.save(out); print(o.size)
if __name__=='__main__': main()
