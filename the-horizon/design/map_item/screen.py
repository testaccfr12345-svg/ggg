import numpy as np
from PIL import Image,ImageFilter
import paint as P
W,H=1500,900;n=P.noise;ss=P.ss
y,x=np.mgrid[0:H,0:W].astype(np.float32)
def g(cx,cy,rx,ry):return np.exp(-(((x-cx)/rx)**2+((y-cy)/ry)**2)**1.35)
b=np.maximum.reduce([g(640,470,340,270),g(960,360,230,170),g(480,650,190,130)*.95,g(1230,690,150,110)*.92,g(230,230,115,85)*.88,g(1290,190,85,62)*.85,g(120,690,60,48)*.8])
h=b*.95+(n(W,H,7,5,6,11)-.5)*.62-.36+(n(W,H,26,16,4,12)-.5)*.08
rv=np.abs(n(W,H,3.2,2.4,5,21)-.5);riv=(1-ss(rv,.004,.012))*(h>.03)*(h<.42)*(b>.35)
l=ss(h,-.004,.004);mt=ss(h,.40,.62)
gy,gx=np.gradient(np.asarray(Image.fromarray(h).filter(ImageFilter.GaussianBlur(0)) if 0 else h));sh=np.clip(1-(gx+gy)*34,.55,1.45)
f=n(W,H,18,11,4,31);fo=ss(f,.5,.62)*(1-mt)*ss(h,.09,.13)
c=np.ones((H,W,3),np.float32)*np.array([26,44,52],np.float32);c=P.mix(c,[44,74,80],ss(h,-.22,0));c=P.mix(c,[66,104,104],ss(h,-.05,0)*.7)
L=np.ones((H,W,3),np.float32)*np.array([196,176,130],np.float32);L=P.mix(L,[112,124,76],ss(h,.04,.09));L=P.mix(L,[72,92,56],fo*.85);L=P.mix(L,[126,116,96],ss(h,.36,.48));L=P.mix(L,[196,192,182],ss(h,.62,.74));L*=sh[...,None];L=P.mix(L,[52,88,94],riv)
o=P.mix(c,[0,0,0],l*0)*(1-l[...,None])+L*l[...,None];Image.fromarray(np.clip(o,0,255).astype(np.uint8)).save('screen_B.png')
# hide version
c,mid,fine=P.hide(W,H,3);pig=ss(n(W,H,240,150,2,70)*.55+mid*.45,.2,.5);wr=ss(n(W,H,8,5,5,71),.15,.42)
c=P.mix(c,[158,98,48],l*(.26+.2*n(W,H,9,6,4,72)));c=P.mix(c,[96,60,34],fo*.0)
e=np.abs(h);s=np.hypot(gx,gy)+1e-5;d=h/s
co=1-ss(np.abs(d),1.7+mid*2.2,3.2+mid*2.2);c=P.mix(c,[36,26,20],co*(.55+.45*pig)*.95)
for k in(11,21):c=P.mix(c,[84,58,38],(1-ss(np.abs(d+k),.6,1.9))*(d<0)*ss(np.asarray(Image.fromarray(l.astype(np.float32)).resize((W//12,H//12),Image.BOX).resize((W,H),Image.BICUBIC)),.02,.1)*pig*(.6-.012*k))
c=P.mix(c,[60,42,28],riv*pig*.75)
I=P.Ink.__new__(P.Ink);P.W,P.H=W,H;I=P.Ink();R=np.random.default_rng(3);pts=[]
def mount(x0,y0,q):
    I.line([(x0-q*.72,y0),(x0-q*.1,y0-q),(x0+q*.08,y0-q*.92),(x0+q*.75,y0)],5.500);I.line([(x0-q*.1,y0-q),(x0+q*.03,y0-q*.6)],3)
    for k in(.3,.5):I.line([(x0+q*k*.75,y0-q*(1-k)*.92+4),(x0+q*(k*.75-.12),y0-q*(1-k)*.45)],3)
def tree(x0,y0,q):
    I.line([(x0,y0),(x0,y0-q)],3.500)
    for k in(.35,.62,.88):I.line([(x0-q*.33*(1.2-k),y0-q*k+q*.14),(x0,y0-q*k-q*.08),(x0+q*.33*(1.2-k),y0-q*k+q*.14)],3)
hm=np.asarray(Image.fromarray(h).filter(ImageFilter.BoxBlur(0))) if 0 else h
for t in range(6000):
    a,bb=int(R.integers(60,W-60)),int(R.integers(60,H-60));v=h[bb,a];q=0
    if v>.47:q=50+int(v*46)
    elif v>.1 and fo[bb,a]>.6:q=34
    if q and all((a-u)**2+((bb-w)*1.25)**2>(q*(.74 if v>.47 else .62)+r*.66)**2 for u,w,r in pts):pts.append((a,bb,q));(mount if v>.47 else tree)(a,bb+q*.4,q)
ink=I.get();c=P.mix(c,[36,26,20],ink*(.5+.5*pig)*(.75+.25*wr)*.92);Image.fromarray(np.clip(c,0,255).astype(np.uint8)).save('screen_A.png');print(len(pts))
