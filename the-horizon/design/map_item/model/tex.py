import sys,os,numpy as np,math
H=os.path.dirname(os.path.abspath(__file__))+'/';sys.path.insert(0,H+'..');sys.dont_write_bytecode=True
import paint as P
from PIL import Image,ImageDraw,ImageFilter
N=1024;S=2;n=P.noise;ss=P.ss
C=np.zeros((N,N,3),np.float32);Z=np.zeros((N,N),np.float32);Rg=np.full((N,N),.85,np.float32)
def grain(w,h,s,b=1):
    g=np.random.default_rng(s).random((h,w),dtype=np.float32)
    for _ in range(b):g=(g+np.roll(g,1,0)+np.roll(g,1,1)+np.roll(np.roll(g,1,0),1,1))/4
    return (g-g.mean())/g.std()
def hide(w,h,s,inside=False):
    big=n(w,h,4,3,5,s);mid=n(w,h,17,11,5,s+1);v=np.abs(n(w,h,11,7,5,s+2)-.5);v2=np.abs(n(w,h,26,16,4,s+3)-.5);cr=n(w,h,3,26,4,s+4);g=grain(w,h,s+5)
    c=np.ones((h,w,3),np.float32)*np.array([176,132,86] if not inside else [206,172,126],np.float32)
    c=P.mix(c,[128,84,48],ss(big,.42,.85)*.7);c=P.mix(c,[212,172,122],ss(1-big,.5,.95)*.6);c=P.mix(c,[104,64,36],ss(mid,.62,.92)*.5)
    ve=1-ss(v,0,.03);vf=1-ss(v2,0,.03);c*=(1-.24*ve-.1*vf)[...,None];c*=(1+(cr-.5)*.22+g*.035)[...,None]
    z=mid*.5+cr*.7-ve*.55-vf*.25+g*.05
    y,x=np.mgrid[0:h,0:w].astype(np.float32);e=np.minimum(y,h-1-y)/h;k=1-ss(e+(mid-.5)*.05,.0,.075);c=P.mix(c,[64,38,22],k*.72)
    return c,z,mid,g
# outside 0..1 x 430..1024 (image rows 0..594)
w,h=1024,594;c,z,mid,g=hide(w,h,3)
im=Image.new('L',(w*S,h*S));d=ImageDraw.Draw(im);R=np.random.default_rng(5)
def zig(y0,a,m,wd):
    pts=[(k*m*S,(y0+(a if k%2 else 0)+R.normal(0,1.3))*S) for k in range(int(w/m)+2)]
    d.line(pts,fill=255,width=int(wd*S),joint='curve')
for y0,s in((112,1),(h-112,-1)):
    d.line([(x*S,(y0-s*20+2*math.sin(x*.02))*S) for x in range(0,w+8,8)],fill=255,width=9*S);zig(y0,s*34,26,8)
    d.line([(x*S,(y0+s*56+2*math.sin(x*.017+2))*S) for x in range(0,w+8,8)],fill=255,width=7*S)
    for k in range(int(w/52)+1):d.ellipse([((k*52+26-6)*S),((y0+s*8-6)*S),((k*52+26+6)*S),((y0+s*8+6)*S)],fill=255)
pa=np.asarray(im.resize((w,h),Image.LANCZOS).filter(ImageFilter.GaussianBlur(.8)),np.float32)/255
wr=ss(n(w,h,20,12,4,61)*.6+n(w,h,120,70,2,62)*.4,.3,.56);c=P.mix(c,[124,34,20],pa*(.25+.7*wr))
y,x=np.mgrid[0:h,0:w].astype(np.float32);k=1-ss((w-1-x)/w+(mid-.5)*.03,.0,.03);c=P.mix(c,[70,42,24],k*.65)
C[0:h]=c;Z[0:h]=z
# inside 0..700 x rows 600..824 
c,z,_,_=hide(700,224,30,True);C[600:824,0:700]=c;Z[600:824,0:700]=z
# cord rows 830..1023, 0..700: twisted fibre
y,x=np.mgrid[0:194,0:700].astype(np.float32);t=(x*.09+y*.16);tw=.5+.5*np.sin(t*2);f=n(700,194,110,30,3,40);g=grain(700,194,41)
c=np.ones((194,700,3),np.float32)*np.array([150,118,74],np.float32);c=P.mix(c,[196,164,112],ss(tw,.35,.95)*.8);c=P.mix(c,[78,54,32],(1-ss(tw,.0,.32))*.8);c*=(1+(f-.5)*.34+g*.05)[...,None];C[830:1024,0:700]=c;Z[830:1024,0:700]=tw*1.5+f*.3
# bone 704..1023, rows 600..1023
y,x=np.mgrid[0:424,0:320].astype(np.float32);b=n(320,424,5,4,5,50);cr=np.abs(n(320,424,14,3,4,51)-.5);g=grain(320,424,52)
c=np.ones((424,320,3),np.float32)*np.array([222,208,178],np.float32);c=P.mix(c,[176,142,98],ss(b,.5,.9)*.7);c=P.mix(c,[110,80,52],(1-ss(cr,0,.02))*.55);c*=(1+g*.02)[...,None];C[600:1024,704:1024]=c;Z[600:1024,704:1024]=b*.5-(1-ss(cr,0,.02))*.4;Rg[600:1024,704:1024]=.55
Image.fromarray(np.clip(C,0,255).astype(np.uint8)).save(H+'base.png')
gy,gx=np.gradient(Z);s=1.5;nx,ny=-gx*s,gy*s;l=np.sqrt(nx*nx+ny*ny+1);Image.fromarray(((np.dstack([nx/l,ny/l,1/l])*.5+.5)*255).astype(np.uint8)).save(H+'MapNormal.png')
Image.fromarray((np.clip(Rg-(C.mean(2)-120)/1600,0,1)*255).astype(np.uint8)).save(H+'MapRoughness.png')
