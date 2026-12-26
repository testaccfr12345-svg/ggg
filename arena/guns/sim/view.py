"""Render simulator output. 
python3 view.py sheet out.json sheet.png 0.3 0.35 0.4 ...        (contact sheet at given times)
python3 view.py range out.json sheet.png T0 T1 N [cols]          (N evenly spaced frames)
python3 view.py video out.json out.mp4 [T0 T1] [slow]            (mp4, slow=2 -> half speed)
python3 view.py trail out.json trail.png T0 T1 name:pt ...       (screen paths of tracked points)
"""
import json,sys,os,ctypes,numpy as np
from PIL import Image,ImageDraw,ImageFont
D=os.path.dirname(os.path.abspath(__file__))
L=ctypes.CDLL(D+'/rast.so')
FP=np.ctypeslib.ndpointer(np.float32,flags='C'); U8=np.ctypeslib.ndpointer(np.uint8,flags='C')
L.raster.argtypes=[ctypes.c_int,FP,FP,FP,U8,ctypes.c_int,ctypes.c_int,ctypes.c_float]
MC={}
def mesh(mid):
    if mid in MC: return MC[mid]
    n=mid.split('//')[-1].split('/')[-1]; p=D+'/mesh/'+n+'.json'
    if not os.path.exists(p): MC[mid]=None; return None
    m=json.load(open(p))
    v=np.array([[float(c) for c in x.split(',')] for x in m['v'].split(';')],np.float32)/m['k']
    f=np.array([[int(c) for c in x.split(',')] for x in m['f'].split(';')],np.int32)
    bad=~np.isfinite(v).all(1); v[bad]=0; f=f[~bad[f].any(1)]
    MC[mid]=(v,f); return MC[mid]
BV=np.array([[x,y,z] for x in(-.5,.5) for y in(-.5,.5) for z in(-.5,.5)],np.float32)
BF=np.array([[0,1,3],[0,3,2],[4,6,7],[4,7,5],[0,4,5],[0,5,1],[2,3,7],[2,7,6],[0,2,6],[0,6,4],[1,5,7],[1,7,3]],np.int32)
def geom(st):
    if '_g' in st: return st['_g']
    m=mesh(st['mesh']) if st.get('mesh') else None
    if m is None: v,f=BV*np.array(st['size'],np.float32),BF
    else:
        v,f=m
        if 'scale' in st: v=v*np.array(st['scale'],np.float32)+np.array(st['off'],np.float32)
        else: v=v*(np.array(st['size'],np.float32)/np.array(st['msize'],np.float32))
    t=v[f]; n=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]); l=np.linalg.norm(n,axis=1,keepdims=True); n=n/np.maximum(l,1e-9)
    st['_g']=(t.reshape(-1,3).astype(np.float32),n.astype(np.float32)); return st['_g']
def cf(c):
    return np.array(c[3:12],np.float32).reshape(3,3),np.array(c[:3],np.float32)
FOV=70.0
SUN=np.array([-0.35,0.8,0.5],np.float32); SUN/=np.linalg.norm(SUN)
def backdrop():
    T=[];C=[]
    s=4
    for i in range(-10,10):
        for j in range(-14,6):
            y=-3.0; a=[i*s,y,j*s]; b=[(i+1)*s,y,j*s]; c=[(i+1)*s,y,(j+1)*s]; d=[i*s,y,(j+1)*s]
            col=(104,108,114) if (i+j)%2 else (92,96,102)
            T+=[a+b+c,a+c+d]; C+=[col,col]
    def wall(x0,x1,y0,y1,z,col):
        a=[x0,y0,z];b=[x1,y0,z];c=[x1,y1,z];d=[x0,y1,z]; T.extend([a+b+c,a+c+d]); C.extend([col,col])
    for i in range(-6,6):
        wall(i*8,(i+1)*8,-3,14,-52,(120,122,128) if i%2 else (112,114,120))
        wall(i*8+2.5,i*8+5.5,2,7,-51.9,(74,80,92))
    return np.array(T,np.float32),np.array(C,np.float32)
BG=backdrop()
def render(d,fr,W=640,H=296,ss=2,bg=True,only=None):
    w,h=W*ss,H*ss; f=(h/2)/np.tan(np.radians(FOV)/2)
    img=np.empty((h,w,3),np.uint8); img[:]=(150,160,172); zb=np.zeros((h,w),np.float32)
    Rc,pc=cf(fr['cam'])
    if bg:
        T,C=BG; q=(T.reshape(-1,3)-pc*np.array([1,0,1])-np.array([0,pc[1],0]))
        # keep the world still in x/z every 8 studs so walking shows as motion
        q=(T.reshape(-1,3)-np.array([pc[0]%8,pc[1]-1.5+0.0,pc[2]%8],np.float32))@Rc
        L.raster(len(T),np.ascontiguousarray(q.reshape(-1,9),np.float32),np.ascontiguousarray(C),zb,img,w,h,f)
        zb[:]=0
    sun=SUN@Rc
    TT=[];CC=[]
    for pid,c in fr['parts']:
        st=d['statics'][pid-1]
        if only and st['name'] not in only: continue
        t,n=geom(st); R,p=cf(c)
        v=t@R.T+p; nn=n@R.T
        mid=v.reshape(-1,3,3).mean(1); vd=-mid/np.maximum(np.linalg.norm(mid,axis=1,keepdims=True),1e-6)
        s=np.sign((nn*vd).sum(1)); s[s==0]=1; nn=nn*s[:,None]
        lam=np.clip(nn@sun,0,1); head=np.clip((nn*vd).sum(1),0,1)
        k=0.42+0.5*lam+0.22*head
        base=np.array(st['col'],np.float32)*255
        lift=18 if max(st['col'])<0.35 else 0
        TT.append(v.reshape(-1,9)); CC.append(np.clip(base[None]*k[:,None]+lift*k[:,None],0,255))
    if fr.get('wall') and fr['wall']<20: # a brick wall in front of the player
        z=-fr['wall']; q=[];qc=[]
        for i in range(-12,12):
            for j in range(-6,10):
                x0,y0=i*1.0+(.5 if j%2 else 0),j*.5; e=.03; c0=(142,116,98) if (i*7+j*3)%5 else (128,104,90)
                for (a0,b0,a1,b1,cc,dz) in ((x0,y0,x0+1,y0+.5,(96,92,88),0),(x0+e,y0+e,x0+1-e,y0+.5-e,c0,.004)): q+=[[a0,b0,z+dz,a1,b0,z+dz,a1,b1,z+dz],[a0,b0,z+dz,a1,b1,z+dz,a0,b1,z+dz]]; qc+=[cc,cc]
        q=(np.array(q,np.float32).reshape(-1,3)-np.array([pc[0],1.5,pc[2]],np.float32))@Rc; TT.append(q.reshape(-1,9)); CC.append(np.array(qc,np.float32))
    if TT:
        T=np.ascontiguousarray(np.concatenate(TT),np.float32); C=np.ascontiguousarray(np.concatenate(CC),np.float32)
        L.raster(len(T),T,C,zb,img,w,h,f)
    im=Image.fromarray(img)
    return im.resize((W,H),Image.BOX) if ss>1 else im
def font(s):
    return ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',s)
def at(d,t):
    F=d['frames']; return min(F,key=lambda f:abs(f['t']-t))
def sheet(d,times,out,cols=None,W=480,H=222,title=None,marks=True):
    cols=cols or (3 if len(times)<=9 else 4); rows=-(-len(times)//cols)
    top=26 if title else 0
    S=Image.new('RGB',(cols*W,rows*H+top),(20,20,24)); dr=ImageDraw.Draw(S)
    if title: dr.text((8,4),title,font=font(16),fill=(255,220,90))
    for i,t in enumerate(times):
        fr=at(d,t); im=render(d,fr,W,H)
        x,y=(i%cols)*W,(i//cols)*H+top
        S.paste(im,(x,y)); dr.text((x+6,y+4),'%.3f'%fr['t'],font=font(15),fill=(255,255,120),stroke_width=2,stroke_fill=(0,0,0))
        dr.rectangle([x,y,x+W-1,y+H-1],outline=(30,30,34))
    S.save(out); return S
def video(d,out,t0=None,t1=None,slow=1,W=960,H=444,label=True):
    import subprocess
    F=[f for f in d['frames'] if (t0 is None or f['t']>=t0) and (t1 is None or f['t']<=t1)]
    p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(W,H),'-r',str(d['fps']/slow),'-i','-','-c:v','libx264','-pix_fmt','yuv420p','-crf','20',out],stdin=subprocess.PIPE)
    fo=font(16)
    for f in F:
        im=render(d,f,W,H)
        if label: ImageDraw.Draw(im).text((8,6),'%s  %.2f'%(d['gun'],f['t']),font=fo,fill=(255,255,120),stroke_width=2,stroke_fill=(0,0,0))
        p.stdin.write(im.tobytes())
    p.stdin.close(); p.wait()
def proj(c,W,H):
    f=(H/2)/np.tan(np.radians(FOV)/2); z=-c[2]
    return (W/2+f*c[0]/max(z,1e-3),H/2-f*c[1]/max(z,1e-3))
def trail(d,out,t0,t1,names,W=960,H=444):
    F=[f for f in d['frames'] if t0<=f['t']<=t1]; im=render(d,F[len(F)//2],W,H); im=Image.blend(im,Image.new('RGB',im.size,(0,0,0)),0.35); dr=ImageDraw.Draw(im)
    pal=[(255,90,90),(90,220,120),(100,170,255),(255,210,80),(230,120,255),(120,255,240)]
    for i,n in enumerate(names):
        nm,_,pt=n.partition(':'); o=np.array([float(x) for x in pt.split(',')] if pt else [0,0,0],np.float32); P=[]
        for f in F:
            for pid,c in f['parts']:
                if d['statics'][pid-1]['name']==nm:
                    R,p=cf(c); P.append((f['t'],proj(R@o+p,W,H))); break
        for a,b in zip(P,P[1:]): dr.line([a[1],b[1]],fill=pal[i%6],width=2)
        for a in P: dr.ellipse([a[1][0]-2,a[1][1]-2,a[1][0]+2,a[1][1]+2],fill=pal[i%6])
        dr.text((8,6+18*i),n,font=font(14),fill=pal[i%6])
    im.save(out)
if __name__=='__main__':
    c,j,o=sys.argv[1:4]; d=json.load(open(j)); a=sys.argv[4:]
    if c=='sheet': sheet(d,[float(x) for x in a],o,title=d['gun'])
    elif c=='range':
        t0,t1,n=float(a[0]),float(a[1]),int(a[2]); sheet(d,[t0+(t1-t0)*i/(n-1) for i in range(n)],o,int(a[3]) if len(a)>3 else None,title=d['gun'])
    elif c=='video': video(d,o,*( [float(a[0]),float(a[1])] if len(a)>1 else [None,None]),slow=float(a[2]) if len(a)>2 else 1)
    elif c=='trail': trail(d,o,float(a[0]),float(a[1]),a[2:])
