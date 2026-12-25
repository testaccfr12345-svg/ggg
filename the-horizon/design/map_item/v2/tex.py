# all pictures of the map in one 2048 sheet (positions are written in 1024 units, drawn at double size)
import sys,os,numpy as np,math
from PIL import Image,ImageDraw,ImageFilter
H=os.path.dirname(os.path.abspath(__file__))+'/';sys.path.insert(0,H+'..');sys.path.insert(0,H);sys.dont_write_bytecode=True
import paint as P
import geo as Q
W=sys.argv[1]+'/';n=P.noise;ss=P.ss;N=2048
def blur(a,s):return np.asarray(Image.fromarray(np.clip(a*255,0,255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(s))).astype(np.float32)/255
def grain(w,h,s):
    g=np.random.default_rng(s).random((h,w),dtype=np.float32);g=(g+np.roll(g,1,0)+np.roll(g,1,1)+np.roll(np.roll(g,1,0),1,1))/4;return (g-g.mean())/g.std()
class Atlas:
    def __init__(s):s.C=np.zeros((N,N,3),np.float32);s.Z=np.zeros((N,N),np.float32);s.R=np.full((N,N),.85,np.float32);s.box=[]
    def put(s,x,y,c,z,r):x*=2;y*=2;h,w=z.shape;s.C[y:y+h,x:x+w]=c;s.Z[y:y+h,x:x+w]=z;s.R[y:y+h,x:x+w]=r;s.box.append((x,y,x+w,y+h))
    def save(s,name):
        A=s.C.copy();full=np.zeros((N,N),bool)
        for a,b,c,d in s.box:full[b:d,a:c]=1
        v=full.copy()
        for _ in range(6):
            for ax,sh in((0,1),(0,-1),(1,1),(1,-1)):rv=np.roll(v,sh,ax);z=~v&rv;A[z]=np.roll(A,sh,ax)[z];v|=rv
        Image.fromarray(np.clip(A,0,255).astype(np.uint8)).save(W+name+'_base.png');nx=np.zeros((N,N),np.float32);ny=nx.copy()
        for a,b,c,d in s.box:gy,gx=np.gradient(s.Z[b:d,a:c]);nx[b:d,a:c]=-gx*.6;ny[b:d,a:c]=gy*.6
        l=np.sqrt(nx*nx+ny*ny+1);Image.fromarray(((np.dstack([nx/l,ny/l,1/l])*.5+.5)*255).round().astype(np.uint8)).save(W+name+'Normal.png')
        Image.fromarray((np.clip(s.R,0,1)*255).astype(np.uint8)).resize((1024,1024),Image.BOX).save(W+name+'Roughness.png')
def disc(w,h,L,k=3):
    # soft filled ellipses (x,y,rx,ry)
    im=Image.new('L',(w*k,h*k));d=ImageDraw.Draw(im)
    for x,y,a,b in L:d.ellipse([(x-a)*k,(y-b)*k,(x+a)*k,(y+b)*k],fill=255)
    return np.asarray(im.resize((w,h),Image.LANCZOS)).astype(np.float32)/255
def holes(c,z,L,g=1.75):
    h,w=z.shape;i=disc(w,h,L);o=blur(disc(w,h,[(x,y,a*g,b*g) for x,y,a,b in L]),2.2);c=c*(1-.55*o)[...,None];c=P.mix(c,[18,11,7],i*.95);return c,z+o*3-i*7
def hide(w,h,s,px):
    q=lambda k,o,d:n(w,h,max(1,int(k*w/px))+1,max(1,int(k*h/px))+1,o,s+d)
    big=q(2.6,5,0);mid=q(9,5,1);v=np.abs(q(6,6,2)-.5);v2=np.abs(q(22,4,8)-.5);fi=q(60,3,3);g=grain(w,h,s+5);por=q(120,2,9)
    c=np.ones((h,w,3),np.float32)*np.array([140,93,57],np.float32);c=P.mix(c,[90,55,32],ss(big,.42,.85)*.72);c=P.mix(c,[180,132,84],ss(1-big,.5,.95)*.6);c=P.mix(c,[76,46,28],ss(mid,.62,.92)*.42)
    ve=1-ss(v,0,.022);v2=1-ss(v2,0,.05);po=ss(por,.70,.85);c*=(1-.20*ve-.07*v2-.10*po+(fi-.5)*.20+g*.025)[...,None];return c,mid*2.6+fi*1.6-ve*1.4-v2*1.1-po*1.0+g*.08,mid,g
def ochre(c,z,ys,px,s):
    h,w=z.shape;im=Image.new('L',(w*2,h*2));d=ImageDraw.Draw(im);R=np.random.default_rng(s);u=px/100
    for y0,sg in ys:
        for off,wd in((-9,3.4),(23,2.6)):
            pts=[(x,(y0+sg*off*u+1.6*u*math.sin(x*.0105/u*5.4+off))) for x in range(-6,w+12,4)]
            for x,y in pts:r=wd*u*.5*(1+R.normal(0,.10));d.ellipse([(x-r)*2,(y-r)*2,(x+r)*2,(y+r)*2],fill=255)
        st=11*u;pts=[(k*st+R.normal(0,.6*u),y0+sg*(13 if k%2 else 0)*u+R.normal(0,.7*u)) for k in range(int(w/st)+2)]
        for a,b in zip(pts,pts[1:]):
            m=int(math.dist(a,b)/1.5)+1
            for i in range(m+1):x,y=a[0]+(b[0]-a[0])*i/m,a[1]+(b[1]-a[1])*i/m;r=1.5*u*(1+R.normal(0,.09));d.ellipse([(x-r)*2,(y-r)*2,(x+r)*2,(y+r)*2],fill=255)
    a=np.asarray(im.resize((w,h),Image.LANCZOS)).astype(np.float32)/255;wr=ss(n(w,h,max(2,w//30),max(2,h//30),5,s+61)*.6+n(w,h,max(2,w//8),max(2,h//8),2,s+62)*.4,.30,.56)
    return P.mix(c,[128,34,21],a*(.25+.68*wr))
def fur(w,h,s,wear):
    # real short hair: thousands of strands that lie from the paper (top) to the outer edge (bottom)
    R=np.random.default_rng(s);k=2;b=n(w,h,14,2,4,s);cw=np.ones((h,w,3),np.float32)*np.array([124,82,50],np.float32);cw=P.mix(cw,[68,43,28],ss(b,.46,.8)*.85);cw=P.mix(cw,[178,132,86],ss(1-b,.50,.85)*.7)
    im=Image.fromarray(np.clip(cw*.80,0,255).astype(np.uint8)).resize((w*k,h*k),Image.BICUBIC);zi=Image.new('L',(w*k,h*k),70);d=ImageDraw.Draw(im);dz=ImageDraw.Draw(zi);fl=n(w,h,18,2,3,s+3)
    for j in range(int(w*h/22)):
        y=R.uniform(-14,h);x=R.uniform(-6,w+6);xi,yi=int(min(w-1,max(0,x))),int(min(h-1,max(0,y)));L=R.uniform(12,30);a=(fl[yi,xi]-.5)*2.6+R.normal(0,.16);x1,y1=x+math.sin(a)*L,y+math.cos(a)*L;xm,ym=(x+x1)/2+R.normal(0,1.2),(y+y1)/2
        t=cw[yi,xi]*R.choice([.62,.78,.95,1.12,1.34],p=[.13,.21,.28,.23,.15])*R.uniform(.94,1.12);d.line([(x*k,y*k),(xm*k,ym*k),(x1*k,y1*k)],fill=tuple(int(min(255,v)) for v in t),width=int(R.choice([2,2,3])),joint='curve');dz.line([(x*k,y*k),(xm*k,ym*k),(x1*k,y1*k)],fill=int(R.uniform(80,230)),width=2)
    c=np.asarray(im.resize((w,h),Image.LANCZOS)).astype(np.float32);z=np.asarray(zi.resize((w,h),Image.LANCZOS)).astype(np.float32)/255*4.2;y=np.mgrid[0:h,0:w][0].astype(np.float32)
    c=P.mix(c,[44,27,17],ss(y+(b-.5)*16,h-17,h)*.62);c=P.mix(c,[60,38,24],(1-ss(y,0,10))*.35);return c,z,b
def wood(w,h,s):
    y,x=np.mgrid[0:h,0:w].astype(np.float32);f1=n(w,h,16,7,5,s);f2=n(w,h,52,15,4,s+1);f3=n(w,h,120,26,2,s+11);b=n(w,h,3,7,4,s+2);sp=np.abs(n(w,h,12,5,5,s+3)-.5)
    c=np.ones((h,w,3),np.float32)*np.array([156,111,69],np.float32);c=P.mix(c,[106,69,42],ss(f1,.45,.85)*.8);c=P.mix(c,[196,152,103],ss(1-f1,.55,.95)*.6);c*=(1+(f2-.5)*.36+(f3-.5)*.24)[...,None];ck=(1-ss(sp,0,.010))*ss(b,.3,.6);c=P.mix(c,[48,29,18],ck*.8);z=f1*4+f2*2.6+f3*1.3-ck*4
    bn=n(w,h,5,16,6,s+7);t=y/h;zone=ss(t,.10,.16)*(1-ss(t,.62,.70));k=bn+zone*.55;bk=ss(k,.73,.77);rg=n(w,h,21,22,5,s+8);r2=n(w,h,60,40,3,s+9);cr=np.abs(n(w,h,13,10,5,s+10)-.5)
    bc=np.ones((h,w,3),np.float32)*np.array([88,63,44],np.float32);bc=P.mix(bc,[52,36,25],ss(rg,.45,.8)*.85);bc=P.mix(bc,[128,101,74],ss(1-rg,.6,.95)*.6);bc*=(1+(r2-.5)*.4)[...,None];bc=P.mix(bc,[30,20,14],(1-ss(cr,0,.028))*.75);rim=np.exp(-((k-.75)/.018)**2);c=c*(1-bk[...,None])+bc*bk[...,None];c=P.mix(c,[46,30,19],rim*.55);z=z*(1-bk)+(rg*-5+r2*2-(1-ss(cr,0,.028))*4+7)*bk
    for sg in Q.KNOTS:
        for zk,ak,hh in Q.KNOTS[sg]:
            u0=ak/6.28319;v0=1-(zk-Q.LOWZ)/(Q.TOPZ-Q.LOWZ)*.98-.01
            for o in(-1,0,1):
                dx=(x/w-u0-o)*.44/.055;dy=(y/h-v0)*2.87/.060;d=np.sqrt(dx*dx+dy*dy)+(f1-.5)*.35;m=1-ss(d,.75,1.25);rr=.5+.5*np.sin(d*19);kc=np.ones((h,w,3),np.float32)*np.array([112,72,44],np.float32);kc=P.mix(kc,[64,40,25],rr*.75);kc=P.mix(kc,[34,21,14],(1-ss(d,.0,.30))*.8);c=c*(1-m[...,None])+kc*m[...,None];z=z*(1-m)+(3+rr*1.5)*m;c=P.mix(c,[42,27,18],np.exp(-((d-1.05)/.10)**2)*.6)
    e=np.minimum(y,h-1-y);c=P.mix(c,[70,44,27],(1-ss(e,0,20))*.5);return c,z,.74+.12*bk
def endgrain(w,h,s):
    y,x=np.mgrid[0:h,0:w].astype(np.float32);a,b=(x/w-.47)*2,(y/h-.53)*2;r=np.sqrt(a*a+b*b)+(n(w,h,4,4,4,s)-.5)*.16;q=.5+.5*np.sin(r*44);f=n(w,h,40,40,2,s+1);c=np.ones((h,w,3),np.float32)*np.array([198,156,106],np.float32);c=P.mix(c,[142,98,60],q*.62);c*=(1+(f-.5)*.22)[...,None];th=np.arctan2(b,a);ck=np.zeros_like(r)
    for t,l,wd in((.6,.9,.035),(2.5,.75,.028),(-1.3,.85,.03),(-2.6,.5,.025)):ck=np.maximum(ck,np.exp(-(((th-t+np.pi)%(2*np.pi)-np.pi)*r/wd)**2)*(1-ss(r,l-.15,l)))
    c=P.mix(c,[58,36,23],ck*.85);c=P.mix(c,[66,43,28],ss(r,.84,.98)*.85);return c,q*1.6-ck*4+f
def cord(w,h,s):
    y,x=np.mgrid[0:h,0:w].astype(np.float32);ph=y*.18+x*.0981748;tw=.5+.5*np.sin(ph);R=np.random.default_rng(s)
    # thin fibres that follow the twist
    u=(ph/6.28319);fb=n(4096,512,900,14,2,s+5);iu=((u%16)/16*4095).astype(int);iv=((y*.5-x*.9)%512).astype(int);fb=fb[iv,iu];f=n(w,h,40,90,3,s);g=grain(w,h,s+1)
    c=np.ones((h,w,3),np.float32)*np.array([158,124,78],np.float32);c=P.mix(c,[214,183,131],ss(tw,.35,.95)*.85);c=P.mix(c,[70,47,29],(1-ss(tw,.0,.30))*.85);c*=(1+(f-.5)*.26+(fb-.5)*.62+g*.03)[...,None];return c,np.sqrt(np.clip(tw,0,1))*7+(fb-.5)*4+f*.8
def bone(w,h,s):
    b=n(w,h,4,6,5,s);v=n(w,h,20,5,3,s+3);cr=np.abs(n(w,h,8,4,5,s+1)-.5);c=np.ones((h,w,3),np.float32)*np.array([230,217,188],np.float32);c=P.mix(c,[182,148,104],ss(b,.5,.9)*.7);c*=(1+(v-.5)*.16)[...,None];c=P.mix(c,[104,76,50],(1-ss(cr,0,.016))*.55);y=np.mgrid[0:h,0:w][0]/h;c=P.mix(c,[150,112,72],(1-ss(y,.02,.22))*.5);return c,b*2+v-(1-ss(cr,0,.016))*2
# ---------- the paper
A=Atlas();w,h=1520,1692;SW,SH=1.73,1.926;PW,PH=1.64,1.826
src=Image.open(W+'real_map.jpg').convert('RGB');pw,ph=round(w*PW/SW),round(h*PH/SH);px,py=(w-pw)//2,(h-ph)//2
pic=np.asarray(src.resize((pw,ph),Image.LANCZOS).filter(ImageFilter.UnsharpMask(1.4,60,2))).astype(np.float32)
i=round(28*pw/1640);cor=pic[i:ph-i,i:pw-i];face=np.pad(cor,((py+i,h-py-ph+i),(px+i,w-px-pw+i),(0,0)),mode='edge')
yy,xx=np.mgrid[0:h,0:w].astype(np.float32);o=np.maximum(np.maximum(px+i-xx,xx-(px+pw-i-1)),np.maximum(py+i-yy,yy-(py+ph-i-1)));bl=np.dstack([np.asarray(Image.fromarray(np.clip(face[...,k],0,255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(9))) for k in range(3)]).astype(np.float32)
mt=n(w,h,60,66,5,77);fb=n(w,h,300,330,2,78);bl=bl*(1+(mt-.5)*.20+(fb-.5)*.10)[...,None];k=ss(o,-1,5)[...,None];face=face*(1-k)+bl*k
out=np.load(W+'outline.npy');im=Image.new('L',(w,h));ImageDraw.Draw(im).polygon([(x*w,y*h) for x,y in out],fill=255);m=np.asarray(im).astype(np.float32)/255
b1,b2=blur(m,5),blur(m,13);nn=n(w,h,40,44,5,55)-.5;nb=n(w,h,12,13,4,56)-.5
face=P.mix(face,[126,78,40],(1-ss(b2+nb*.32,.55,.99))*.62);face=P.mix(face,[58,33,18],(1-ss(b1+nn*.30,.50,.93))*.86);face=P.mix(face,[24,15,10],(1-ss(b1+nn*.22,.42,.64))*.85)
j=(n(w,h,5,6,3,90)-.5)*32;cr=lambda d,wd:np.exp(-(d/wd)**2);C=-cr(yy-h*.335-j*.35,6)*4.6+cr(yy-h*.668-j*.35,6)*4.2-cr(xx-w*.5-j*.35,5.6)*4.2
wear=np.clip(np.abs(C)-1.6,0,3)*ss(n(w,h,40,44,4,94),.35,.7);face*=(1+wear*.028)[...,None]
FX=lambda x,z:((x/Q.MW+.5)*w,(.5-z/Q.MH)*h);z=n(w,h,120,132,3,91)*1.8+n(w,h,9,10,4,92)*6+C+fb*.8+grain(w,h,93)*.08
face,z=holes(face,z,[(*FX(x1,z1),7.5,7.5) for x0,z0,x1,z1 in Q.stitches()])
Image.fromarray(np.clip(face,0,255).astype(np.uint8)).save(W+'face2x.png');A.put(0,0,face,z,.86)
# ---------- back of the hide (left and right half share it)
w,h=520,880;c,z,mid,g=hide(w,h,3,420);y,x=np.mgrid[0:h,0:w].astype(np.float32);e=np.minimum(np.minimum(y,h-1-y),x);c=ochre(c,z,((92,1),(h-93,-1)),200,5)
c=P.mix(c,[50,31,20],(1-ss(e+(mid-.5)*48,0,48))*.75);s=w-1-x;c=P.mix(c,[60,36,22],(1-ss(s+(mid-.5)*16,2,26))*.6);z=z-(1-ss(s,0,14))*4
im=Image.new('L',(w*2,h*2));d=ImageDraw.Draw(im)
for q in range(22):yq=20+q*40;d.line([((w-34)*2,(yq+10)*2),((w+6)*2,(yq-1.8)*2)],fill=255,width=15);d.ellipse([(w-34-4)*2,(yq+10-4)*2,(w-34+4)*2,(yq+10+4)*2],fill=255)
a=np.asarray(im.resize((w,h),Image.LANCZOS)).astype(np.float32)/255;sh=np.roll(blur(a,3),3,0);c=c*(1-.6*sh*(1-a))[...,None];tw=.5+.5*np.sin(x*.55+y*.9);c=c*(1-a[...,None])+(np.array([196,162,112],np.float32)*(.68+.42*tw)[...,None])*a[...,None];z=z+a*(7+tw*2)
bx=lambda X:(1-X/(Q.BW*1.02))*w;bz=lambda Zz:(.5-Zz/(Q.BH*1.06)*.5)*h
c,z=holes(c,z,[(bx(Q.HX),bz(Q.Z0-k*Q.PIT+.004*t),6.6,6.6) for k in range(7) for t in(-1,1)]);A.put(764,0,c,z,.78+.1*mid)
# ---------- hairy border, one strip for each side
for q in range(4):
    w,h=1520,86;c,z,b=fur(w,h,20+q*7,0);T=[]
    def spot(X,Zz,a,b_):
        # the strip is a slanted band: its length grows from the paper to the outer edge
        if q in(1,3):v=(X-.79)/(.978-.79);u=(1-Zz/(.90+(Q.BH-.90)*v))/2;u=u if q==1 else 1-u
        else:v=(Zz-.90)/(1.083-.90);u=(1+X/(.79+(Q.BW-.79)*v))/2;u=u if q==0 else 1-u
        T.append((u*w,v*h,a,b_))
    if q in(1,3):
        for k in range(7):spot(Q.HX+.003,Q.Z0-k*Q.PIT-.002,5.2,8)
    for x0,z0,_,_ in Q.stitches():
        if q in(1,3) and abs(x0)>.86 and (x0>0)==(q==1):spot(abs(x0),z0,4,6.5)
        if q in(0,2) and abs(z0)>.97 and (z0>0)==(q==0):spot(x0,abs(z0),4.4,6)
    c,z=holes(c,z,T,1.5);A.put(0,850+q*43,c,z,.82)
c,z,r=wood(256,1160,60);A.put(764,444,c,z,r);c,z=cord(256,940,40);A.put(896,444,c,z,.9);c,z=bone(124,212,50);A.put(896,918,c,z,.55);c,z=endgrain(128,128,51);A.put(960,918,c,z,.8);c,z,mid,g=hide(128,80,71,90);A.put(960,984,c*.82,z,.85);A.save('Open')
