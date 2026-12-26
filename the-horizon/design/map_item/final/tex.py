import sys,os,numpy as np,math
from PIL import Image,ImageDraw,ImageFilter
H=os.path.dirname(os.path.abspath(__file__))+'/';sys.path.insert(0,H+'..');sys.dont_write_bytecode=True
import paint as P
W=sys.argv[1]+'/';n=P.noise;ss=P.ss;N=1024
def G(a,s):return np.asarray(Image.fromarray(np.clip(a*255,0,255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(s))).astype(np.float32)/255
def grain(w,h,s):
    g=np.random.default_rng(s).random((h,w),dtype=np.float32);g=(g+np.roll(g,1,0)+np.roll(g,1,1)+np.roll(np.roll(g,1,0),1,1))/4;return (g-g.mean())/g.std()
class Atlas:
    def __init__(s):s.C=np.zeros((N,N,3),np.float32);s.Z=np.zeros((N,N),np.float32);s.R=np.full((N,N),.85,np.float32);s.box=[]
    def put(s,x,y,c,z,r):h,w=z.shape;s.C[y:y+h,x:x+w]=c;s.Z[y:y+h,x:x+w]=z;s.R[y:y+h,x:x+w]=r;s.box.append((x,y,x+w,y+h))
    def save(s,name):
        A=s.C.copy();full=np.zeros((N,N),bool)
        for a,b,c,d in s.box:full[b:d,a:c]=1
        v=full.copy()
        for _ in range(4):
            for ax,sh in((0,1),(0,-1),(1,1),(1,-1)):rv=np.roll(v,sh,ax);z=~v&rv;A[z]=np.roll(A,sh,ax)[z];v|=rv
        Image.fromarray(np.clip(A,0,255).astype(np.uint8)).save(W+name+'_base.png');nx=np.zeros((N,N),np.float32);ny=nx.copy()
        for a,b,c,d in s.box:gy,gx=np.gradient(s.Z[b:d,a:c]);nx[b:d,a:c]=-gx*.55;ny[b:d,a:c]=gy*.55
        l=np.sqrt(nx*nx+ny*ny+1);Image.fromarray(((np.dstack([nx/l,ny/l,1/l])*.5+.5)*255).round().astype(np.uint8)).save(W+name+'Normal.png')
        Image.fromarray((np.clip(s.R,0,1)*255).astype(np.uint8)).save(W+name+'Roughness.png')
def hide(w,h,s,px=275):
    f=lambda k:max(1,int(k*w/px)),lambda k:max(1,int(k*h/px))
    q=lambda k,o,d:n(w,h,f[0](k)+1,f[1](k)+1,o,s+d)
    big=q(2.6,5,0);mid=q(9,5,1);v=np.abs(q(6,5,2)-.5);fi=q(42,3,3);g=grain(w,h,s+5)
    c=np.ones((h,w,3),np.float32)*np.array([134,88,54],np.float32);c=P.mix(c,[88,54,32],ss(big,.42,.85)*.75);c=P.mix(c,[174,126,80],ss(1-big,.5,.95)*.6);c=P.mix(c,[74,45,28],ss(mid,.62,.92)*.45)
    ve=1-ss(v,0,.03);c*=(1-.2*ve+(fi-.5)*.26+g*.03)[...,None];return c,mid*1.4+fi*1.1-ve*.5+g*.06,mid,g
def ochre(c,z,ys,px,s):
    h,w=z.shape;im=Image.new('L',(w*3,h*3));d=ImageDraw.Draw(im);R=np.random.default_rng(s);u=px/100
    for y0,sg in ys:
        for off,wd in((-9,3.4),(23,2.6)):d.line([(x*3,(y0+sg*off*u+1.6*u*math.sin(x*.021/u*2.7+off))*3) for x in range(-6,w+12,6)],fill=255,width=int(wd*u*3))
        st=11*u;pts=[(k*st*3,(y0+sg*(13 if k%2 else 0)*u+R.normal(0,.7*u))*3) for k in range(int(w/st)+2)];d.line(pts,fill=255,width=int(3*u*3),joint='curve')
    a=np.asarray(im.resize((w,h),Image.LANCZOS)).astype(np.float32)/255;wr=ss(n(w,h,max(2,w//22),max(2,h//22),4,s+61)*.6+n(w,h,max(2,w//5),max(2,h//5),2,s+62)*.4,.3,.56)
    return P.mix(c,[132,36,22],a*(.3+.66*wr))
def stitches(c,z,x0,x1,y0,dy,wd):
    h,w=z.shape;im=Image.new('L',(w*4,h*4));d=ImageDraw.Draw(im);y=y0
    while y<h:
        d.line([(x0*4,(y+3)*4),(x1*4,(y-3)*4)],fill=255,width=int(wd*4))
        for x,yy in((x0,y+3),(x1,y-3)):
            if 0<=x<w:d.ellipse([(x-wd*.8)*4,(yy-wd*.8)*4,(x+wd*.8)*4,(yy+wd*.8)*4],fill=255)
        y+=dy
    a=np.asarray(im.resize((w,h),Image.LANCZOS)).astype(np.float32)/255;sh=np.roll(G(a,1.6),2,0);c=c*(1-.55*sh*(1-a))[...,None];return P.mix(c,[192,158,108],a*.95),z+a*4
def wood(w,h,s,px=200):
    y,x=np.mgrid[0:h,0:w].astype(np.float32);f1=n(w,h,max(4,w//8),max(2,h//90),5,s);f2=n(w,h,max(8,w//3),max(3,h//40),3,s+1);b=n(w,h,3,max(2,h//90),4,s+2);sp=np.abs(n(w,h,max(4,w//11),max(2,h//120),4,s+3)-.5)
    c=np.ones((h,w,3),np.float32)*np.array([150,106,66],np.float32);c=P.mix(c,[102,66,40],ss(f1,.45,.85)*.8);c=P.mix(c,[190,146,98],ss(1-f1,.55,.95)*.6);c*=(1+(f2-.5)*.34)[...,None];ck=(1-ss(sp,0,.012))*ss(b,.3,.6);c=P.mix(c,[52,32,20],ck*.7);z=f1*2.6+f2*1.3-ck*2.4
    bn=n(w,h,5,max(3,h//36),5,s+7);t=y/h;zone=ss(t,.10,.16)*(1-ss(t,.62,.70));bk=ss(bn+zone*.55,.72,.80);rg=n(w,h,max(6,w//6),max(4,h//26),4,s+8)
    bc=np.ones((h,w,3),np.float32)*np.array([84,60,42],np.float32);bc=P.mix(bc,[52,36,25],ss(rg,.45,.8)*.85);bc=P.mix(bc,[122,96,70],ss(1-rg,.6,.95)*.55);c=c*(1-bk[...,None])+bc*bk[...,None];z=z*(1-bk)+(rg*-3.4+3.6)*bk
    e=np.minimum(y,h-1-y);c=P.mix(c,[70,44,27],(1-ss(e,0,10))*.5);return c,z,.74+.12*bk
def cord(w,h,s):
    y,x=np.mgrid[0:h,0:w].astype(np.float32);tw=.5+.5*np.sin(y*.36+x*.196);f=n(w,h,30,60,3,s);g=grain(w,h,s+1)
    c=np.ones((h,w,3),np.float32)*np.array([156,122,76],np.float32);c=P.mix(c,[210,178,126],ss(tw,.35,.95)*.85);c=P.mix(c,[78,53,32],(1-ss(tw,.0,.34))*.8);c*=(1+(f-.5)*.34+g*.04)[...,None];return c,tw*3.2+f*.8
def bone(w,h,s):
    b=n(w,h,4,4,5,s);cr=np.abs(n(w,h,8,3,4,s+1)-.5);c=np.ones((h,w,3),np.float32)*np.array([226,212,182],np.float32);c=P.mix(c,[178,144,100],ss(b,.5,.9)*.7);c=P.mix(c,[112,82,54],(1-ss(cr,0,.02))*.5);return c,b
def paper(w,h,s):
    b=n(w,h,5,5,5,s);m=n(w,h,22,24,4,s+1);c=np.ones((h,w,3),np.float32)*np.array([196,158,108],np.float32);c=P.mix(c,[150,108,66],ss(b,.45,.9)*.5);return c*(1+(m-.5)*.12+grain(w,h,s+2)*.015)[...,None]
# ---------- opened
A=Atlas();w,h=760,846;SW,SH=1.73,1.926;PW,PH=1.64,1.826;S=2;W2,H2=w*S,h*S
src=Image.open(W+'real_map.jpg').convert('RGB');pw,ph=round(W2*PW/SW),round(H2*PH/SH);px,py=(W2-pw)//2,(H2-ph)//2
pic=np.asarray(src.resize((pw,ph),Image.LANCZOS).filter(ImageFilter.UnsharpMask(1.2,45,2))).astype(np.float32)
i=round(28*pw/1640);cor=pic[i:ph-i,i:pw-i];face=np.pad(cor,((py+i,H2-py-ph+i),(px+i,W2-px-pw+i),(0,0)),mode='reflect' if False else 'edge')
yy,xx=np.mgrid[0:H2,0:W2].astype(np.float32);o=np.maximum(np.maximum(px+i-xx,xx-(px+pw-i-1)),np.maximum(py+i-yy,yy-(py+ph-i-1)));bl=np.dstack([np.asarray(Image.fromarray(np.clip(face[...,k],0,255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(9))) for k in range(3)]).astype(np.float32)
mt=n(W2,H2,60,66,4,77);bl=bl*(1+(mt-.5)*.18)[...,None];k=ss(o,-1,5)[...,None];face=face*(1-k)+bl*k
R=np.random.default_rng(12);pts=[];K=[30,34,30,34];nt={(0,8):13,(0,21):9,(1,12):12,(1,27):10,(2,6):10,(2,19):14,(3,9):11,(3,24):12}
for s in range(4):
    for q in range(K[s]):
        t=(q+R.uniform(-.25,.25)*(q>0))/K[s];d=5+abs(R.normal(0,3.0))+nt.get((s,q),0);c=min(t,1-t);d+=6*math.exp(-(c/.03)**2)
        pts.append({0:(t*w,d),1:(w-d,t*h),2:(w-t*w,h-d),3:(d,h-t*h)}[s])
for a,b,sx,sy in((0,0,1,1),):pass
pts=[(min(max(x,4),w-4),min(max(y,4),h-4)) for x,y in pts];np.save(W+'outline.npy',np.array([(x/w,y/h) for x,y in pts]))
im=Image.new('L',(W2,H2));ImageDraw.Draw(im).polygon([(x*S,y*S) for x,y in pts],fill=255);m=np.asarray(im).astype(np.float32)/255
b1,b2=G(m,5*S/2),G(m,13*S/2);nn=n(W2,H2,40,44,4,55)-.5;nb=n(W2,H2,12,13,4,56)-.5
face=P.mix(face,[126,78,40],(1-ss(b2+nb*.32,.55,.99))*.62);face=P.mix(face,[58,33,18],(1-ss(b1+nn*.30,.50,.93))*.86);face=P.mix(face,[24,15,10],(1-ss(b1+nn*.22,.42,.64))*.85)
y,x=np.mgrid[0:h,0:w].astype(np.float32);j=(n(w,h,5,6,3,90)-.5)*16;cr=lambda d,wd:np.exp(-(d/wd)**2);C=-cr(y-h*.335-j*.35,3.2)*2.4+cr(y-h*.668-j*.35,3.2)*2.2-cr(x-w*.5-j*.35,3.)*2.2
wear=np.clip(np.abs(C)-.7,0,1.6)*ss(n(w,h,40,44,3,94),.35,.7);wr=np.asarray(Image.fromarray((wear*100).astype(np.uint8)).resize((W2,H2),Image.BICUBIC)).astype(np.float32)/100;face*=(1+wr*.05)[...,None]
Image.fromarray(np.clip(face,0,255).astype(np.uint8)).save(W+'face2x.png')
f1=np.asarray(Image.fromarray(np.clip(face,0,255).astype(np.uint8)).resize((w,h),Image.LANCZOS)).astype(np.float32);big=n(w,h,9,10,4,92);A.put(0,0,f1,n(w,h,60,66,3,91)*.9+big*3.2+C+grain(w,h,93)*.05,.86-.05*big)
w,h=260,440;c,z,mid,g=hide(w,h,3,210);y,x=np.mgrid[0:h,0:w].astype(np.float32);e=np.minimum(np.minimum(y,h-1-y),x);c=ochre(c,z,((44,1),(h-45,-1)),100,5)
c=P.mix(c,[50,31,20],(1-ss(e+(mid-.5)*24,0,24))*.75);s=w-1-x;c=P.mix(c,[60,36,22],(1-ss(s+(mid-.5)*8,1,14))*.7);z=z-(1-ss(s,0,8))*3;c,z=stitches(c,z,w-24,w+3,9,20,3.6);A.put(764,0,c,z,.78+.1*mid)
for i in range(4):
    w,h=760,43;c,z,mid,g=hide(h,w,20+i*7,43*1.0);c,z,mid=c.transpose(1,0,2),z.T,mid.T;y,x=np.mgrid[0:h,0:w].astype(np.float32);hr=n(w,h,230,3,3,30+i);c=c*(1+(hr-.5)*.75)[...,None];z=z*.5+hr*3.2
    c=P.mix(c,[50,31,19],(1-ss(y+(mid-.5)*9,0,8))*.7);c=P.mix(c,[196,150,102],np.exp(-((y-10-(mid-.5)*6)/4.)**2)*(.25+.4*hr));A.put(0,850+i*43,c,z,.78+.1*mid)
c,z,r=wood(128,580,60);A.put(764,444,c,z,r);c,z=cord(128,470,40);A.put(896,444,c,z,.9);c,z=bone(128,106,50);A.put(896,918,c,z,.55);A.save('Open')
# ---------- closed
A=Atlas();w,h=640,926;c,z,mid,g=hide(w,h,103,300);y,x=np.mgrid[0:h,0:w].astype(np.float32);c=ochre(c,z,((92,1),(h-93,-1)),205,9)
e=np.minimum(y,h-1-y);c=P.mix(c,[50,31,20],(1-ss(e+(mid-.5)*40,0,38))*.75);c=P.mix(c,[50,31,20],(1-ss(w-1-x+(mid-.5)*30,0,26))*.7);sx=int(w*.42);s=np.abs(x-sx);c=P.mix(c,[60,36,22],(1-ss(s+(mid-.5)*10,1,15))*.7);z=z-(1-ss(s,0,9))*3.2;c,z=stitches(c,z,sx-26,sx+26,16,40,6.5);A.put(0,0,c,z,.78+.1*mid)
w,h=640,90;c=paper(w,h,130);y,x=np.mgrid[0:h,0:w].astype(np.float32);nz=n(w,h,40,6,4,131);c=P.mix(c,[66,40,23],(1-ss(y+(nz-.5)*20,4,30))*.85);A.put(0,932,c,nz,.88)
c,z,r=wood(150,926,160);A.put(646,0,c,z,r);c,z=cord(128,700,140);A.put(800,0,c,z,.9);c,z=bone(128,200,150);A.put(800,704,c,z,.55);c,z,m1,_=hide(90,926,170);A.put(932,0,c,z,.8);A.save('Closed')
