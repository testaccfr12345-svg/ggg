import sys,os,numpy as np,math
from PIL import Image,ImageDraw,ImageFilter
H=os.path.dirname(os.path.abspath(__file__))+'/';sys.path.insert(0,H+'..');sys.dont_write_bytecode=True
import paint as P
W=sys.argv[1]+'/'
n=P.noise;ss=P.ss;N=1024
C=np.zeros((N,N,3),np.float32);Z=np.zeros((N,N),np.float32);R=np.full((N,N),.85,np.float32)
def grain(w,h,s,b=1):
    g=np.random.default_rng(s).random((h,w),dtype=np.float32)
    for _ in range(b):g=(g+np.roll(g,1,0)+np.roll(g,1,1)+np.roll(np.roll(g,1,0),1,1))/4
    return (g-g.mean())/g.std()
def put(x,y,c,z,r):
    h,w=z.shape;C[y:y+h,x:x+w]=c;Z[y:y+h,x:x+w]=z;R[y:y+h,x:x+w]=r
src=Image.open(W+'real_map.jpg').convert('RGB');a=np.asarray(src).astype(np.float32)
lum=a.max(2)-a[...,2]*.0;sat=a[...,0]-a[...,2]
m=Image.fromarray(((sat>9)*255).astype(np.uint8)).filter(ImageFilter.MedianFilter(7));m=np.asarray(m)>127
hh,ww=m.shape;L=np.array([np.argmax(m[y]) for y in range(hh)]);Rr=np.array([ww-1-np.argmax(m[y][::-1]) for y in range(hh)]);T=np.array([np.argmax(m[:,x]) for x in range(ww)]);B=np.array([hh-1-np.argmax(m[::-1,x]) for x in range(ww)])
np.savez(W+'edge.npz',L=L,R=Rr,T=T,B=B,w=ww,h=hh);print('edges',L[200:1600].min(),L[200:1600].max(),(ww-Rr)[200:1600].min(),(ww-Rr)[200:1600].max(),T[100:1500].min(),T[100:1500].max(),(hh-B)[100:1500].max())
inn=np.asarray(Image.fromarray((m*255).astype(np.uint8)).filter(ImageFilter.MinFilter(9)))>127
out=a.copy();v=inn.copy()
for q in range(40):
    if v.all():break
    for ax,sh in((0,1),(0,-1),(1,1),(1,-1)):
        rv=np.roll(v,sh,ax);ro=np.roll(out,sh,ax);z=~v&rv;out[z]=ro[z];v=v|rv
face=np.asarray(Image.fromarray(np.clip(out,0,255).astype(np.uint8)).resize((760,846),Image.LANCZOS)).astype(np.float32)
w,h=760,846;y,x=np.mgrid[0:h,0:w].astype(np.float32);j=(n(w,h,5,6,3,90)-.5)*16
def crease(d,wd):return np.exp(-(d/wd)**2)
cr=-crease(y-h*.335-j*.35,3.2)*2.4+crease(y-h*.668-j*.35,3.2)*2.2-crease(x-w*.5-j*.35,3.0)*2.2
fine=n(w,h,60,66,3,91);big=n(w,h,9,10,4,92);z=fine*.9+big*3.2+cr+grain(w,h,93)*.05
wear=np.clip(np.abs(cr)-.7,0,1.6)*ss(n(w,h,40,44,3,94),.35,.7);face*=(1+wear*.045)[...,None]
put(0,0,face,z,.86-.05*big)
def hide(w,h,s,sc=1.):
    big=n(w,h,3,int(5*h/w)+1,5,s);mid=n(w,h,9,int(9*h/w)+1,5,s+1);v=np.abs(n(w,h,6,int(6*h/w)+1,5,s+2)-.5);fi=n(w,h,40,int(40*h/w)+1,3,s+3);g=grain(w,h,s+5)
    c=np.ones((h,w,3),np.float32)*np.array([126,82,50],np.float32);c=P.mix(c,[82,50,30],ss(big,.42,.85)*.75);c=P.mix(c,[164,116,74],ss(1-big,.5,.95)*.55);c=P.mix(c,[70,42,26],ss(mid,.62,.92)*.45)
    ve=1-ss(v,0,.03);c*=(1-.2*ve+(fi-.5)*.26+g*.03)[...,None];return c,mid*1.4+fi*1.1-ve*.5+g*.06,mid,g
w,h=260,578;c,z,mid,g=hide(w,h,3);y,x=np.mgrid[0:h,0:w].astype(np.float32)
e=np.minimum(np.minimum(y,h-1-y),x);k=1-ss(e+(mid-.5)*26,0,30);c=P.mix(c,[46,28,18],k*.75)
s=w-1-x;c=P.mix(c,[60,36,22],(1-ss(s+(mid-.5)*8,1,16))*.7);z-=(1-ss(s,0,9))*3
im=Image.new('L',(w*4,h*4));d=ImageDraw.Draw(im)
for q in range(12,h,26):d.line([((w-26)*4,(q+3)*4),((w+4)*4,(q-3)*4)],fill=255,width=5*4);d.ellipse([((w-30)*4),(q-1)*4,((w-22)*4),(q+7)*4],fill=255)
st=np.asarray(im.resize((w,h),Image.LANCZOS)).astype(np.float32)/255;c=P.mix(c,[186,152,102],st*.92);z+=st*4;put(764,0,c,z,.78+.1*mid)
rng=np.random.default_rng(8)
for i in range(4):
    w,h=760,43;c,z,mid,g=hide(h,w,20+i*7);c=c.transpose(1,0,2);z=z.T;mid=mid.T;y,x=np.mgrid[0:h,0:w].astype(np.float32)
    k=1-ss(y+(mid-.5)*9,0,9);c=P.mix(c,[44,26,16],k*.8);c=P.mix(c,[176,130,86],np.exp(-((y-9-(mid-.5)*6)/3.2)**2)*.35);put(0,850+i*43,c,z,.74+.1*mid)
w,h=128,442;y,x=np.mgrid[0:h,0:w].astype(np.float32);f1=n(w,h,18,5,5,60);f2=n(w,h,46,9,3,61);b=n(w,h,2,4,4,62);sp=np.abs(n(w,h,12,3,4,63)-.5)
c=np.ones((h,w,3),np.float32)*np.array([112,74,45],np.float32);c=P.mix(c,[70,44,27],ss(f1,.5,.85)*.8);c=P.mix(c,[158,114,72],ss(1-f1,.55,.95)*.6);c*=(1+(f2-.5)*.4)[...,None];c=P.mix(c,[176,136,92],ss(b,.56,.8)*.45);ck=1-ss(sp,0,.018);c=P.mix(c,[34,21,14],ck*.8)
put(764,582,c,f1*3+f2*1.5-ck*3.5,.72+.12*f1)
w,h=128,442;y,x=np.mgrid[0:h,0:w].astype(np.float32);tw=.5+.5*np.sin((y*.36+x*.15*1.309)*1.0);f=n(w,h,30,60,3,40);g=grain(w,h,41)
c=np.ones((h,w,3),np.float32)*np.array([150,116,72],np.float32);c=P.mix(c,[204,172,120],ss(tw,.35,.95)*.85);c=P.mix(c,[74,50,30],(1-ss(tw,.0,.34))*.8);c*=(1+(f-.5)*.34+g*.04)[...,None];put(896,582,c,tw*3.2+f*.8,.9)
def edgefill():
    for (x0,y0,x1,y1) in((0,0,760,846),(764,0,1024,578),(764,582,892,1024),(896,582,1024,1024),(0,850,760,1022)):
        for q in range(1,3):
            for A in(C,):
                if x1+q-1<N:A[y0:y1,x1+q-1]=A[y0:y1,x1-1]
                if y1+q-1<N:A[y1+q-1,x0:x1]=A[y1-1,x0:x1]
                if x0-q>=0:A[y0:y1,x0-q]=A[y0:y1,x0]
                if y0-q>=0:A[y0-q,x0:x1]=A[y0,x0:x1]
edgefill()
Image.fromarray(np.clip(C,0,255).astype(np.uint8)).save(W+'base.png')
nx=np.zeros((N,N),np.float32);ny=nx.copy()
for(x0,y0,x1,y1) in((0,0,760,846),(764,0,1024,578),(764,582,892,1024),(896,582,1024,1024),(0,850,760,893),(0,893,760,936),(0,936,760,979),(0,979,760,1022)):
    gy,gx=np.gradient(Z[y0:y1,x0:x1]);nx[y0:y1,x0:x1]=-gx*.55;ny[y0:y1,x0:x1]=gy*.55
l=np.sqrt(nx*nx+ny*ny+1);Image.fromarray(((np.dstack([nx/l,ny/l,1/l])*.5+.5)*255).round().astype(np.uint8)).save(W+'MapNormal.png')
Image.fromarray((np.clip(R,0,1)*255).astype(np.uint8)).save(W+'MapRoughness.png')
