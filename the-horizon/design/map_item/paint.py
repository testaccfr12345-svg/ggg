import numpy as np,math
from PIL import Image,ImageDraw,ImageFilter
R=np.random.default_rng(7);W,H=1536,1056;K=2
def noise(w,h,cx,cy,o=5,s=0):
    r=np.random.default_rng(s);a=np.zeros((h,w),np.float32);m=0
    for i in range(o):
        g=r.random((max(2,int(cy*2**i)+2),max(2,int(cx*2**i)+2)),dtype=np.float32)
        a+=np.asarray(Image.fromarray(g).resize((w,h),Image.BICUBIC))*.5**i;m+=.5**i
    a/=m;return (a-a.min())/(a.max()-a.min())
def mix(a,b,t):return a*(1-t[...,None])+np.array(b,np.float32)*t[...,None]
def ss(x,a,b):x=np.clip((x-a)/(b-a),0,1);return x*x*(3-2*x)
def hide(w,h,s,dark=0):
    big=noise(w,h,3,2,5,s);mid=noise(w,h,14,10,5,s+1);fine=noise(w,h,220,150,2,s+2);st=noise(w,h,9,34,4,s+3)
    c=np.ones((h,w,3),np.float32)*np.array([190,150,101],np.float32)
    c=mix(c,[160,115,70],ss(big,.45,.85)*.75);c=mix(c,[213,180,132],ss(1-big,.5,.95)*.7)
    c=mix(c,[138,96,58],ss(mid,.62,.95)*.5);c*=(1+(st-.5)*.1)[...,None];g=np.random.default_rng(s+5).random((h,w),dtype=np.float32);g=(g+np.roll(g,1,0)+np.roll(g,1,1)+np.roll(np.roll(g,1,0),1,1))/4;g=(g-g.mean())/g.std();c*=(1+g*.035)[...,None];ve=np.abs(noise(w,h,9,7,5,s+6)-.5);c*=(1-.2*(1-ss(ve,0,.028)))[...,None];po=noise(w,h,85,60,2,s+7);c=mix(c,[112,76,46],ss(po,.7,.86)*.42)
    y,x=np.mgrid[0:h,0:w];d=np.minimum(np.minimum(x/w,1-x/w)*w/h,np.minimum(y/h,1-y/h));e=1-ss(d+(mid-.5)*.12,0,.17)
    c=mix(c,[92,58,33],e*.72)
    for q in (1/3,2/3):
        l=np.exp(-((x/w-q+(noise(w,h,2,9,3,s+9)-.5)*.012)*w/5)**2);c*=(1-l*.09)[...,None];l=np.exp(-((x/w-q-.006)*w/5)**2);c*=(1+l*.05)[...,None]
    l=np.exp(-((y/h-.5+(noise(w,h,9,2,3,s+8)-.5)*.014)*h/5)**2);c*=(1-l*.08)[...,None]
    return np.clip(c*(1-dark),0,255),mid,fine
class Ink:
    def __init__(s):s.i=Image.new('L',(W*K,H*K));s.d=ImageDraw.Draw(s.i)
    def line(s,p,w=6,close=False,j=1.6):
        p=[tuple(q) for q in p]
        if close:p=p+[p[0]]
        o=[]
        for a,b in zip(p,p[1:]):
            n=max(2,int(math.dist(a,b)/1.3))
            for k in range(n):o.append((a[0]+(b[0]-a[0])*k/n,a[1]+(b[1]-a[1])*k/n))
        o.append(p[-1]);t=R.random(3)*9
        for k,(x,y) in enumerate(o):
            r=w/2*(1+.28*math.sin(k*.055+t[0])+.14*math.sin(k*.16+t[1])+.12*(R.random()-.5));x+=j*math.sin(k*.045+t[2]);y+=j*math.cos(k*.035+t[1])
            s.d.ellipse([(x-r)*K,(y-r)*K,(x+r)*K,(y+r)*K],fill=255)
    def poly(s,p):s.d.polygon([(x*K,y*K) for x,y in p],fill=255)
    def dot(s,x,y,r):s.d.ellipse([(x-r)*K,(y-r)*K,(x+r)*K,(y+r)*K],fill=255)
    def get(s,b=.7):return np.asarray(s.i.resize((W,H),Image.LANCZOS).filter(ImageFilter.GaussianBlur(b)),np.float32)/255
def blob(cx,cy,rx,ry,s,n=90,a=.2):
    r=np.random.default_rng(s);ph=r.random(7)*6.28;am=r.random(7)
    out=[]
    for k in range(n):
        t=k/n*6.2832;q=1+sum(a*am[i]/(1+i*.55)*math.sin((i+2)*t+ph[i]) for i in range(7));out.append((cx+rx*q*math.cos(t),cy+ry*q*math.sin(t)))
    return out
def paint():
    c,mid,fine=hide(W,H,3);land,shore,char,red=Ink(),Ink(),Ink(),Ink()
    isl=[(560,470,265,205,1),(1085,325,170,125,5),(1150,725,205,140,12),(345,835,130,80,21),(790,850,75,52,31),(245,215,85,60,44),(1330,520,48,36,50),(830,165,55,38,61)]
    for x,y,a,b,s in isl:
        p=blob(x,y,a,b,s);land.poly(p);char.line(p,8,True)
        q=[(x+(u-x)*1.09+0,y+(v-y)*1.12) for u,v in p]
        for i in range(0,90,15):shore.line([q[(i+k)%90] for k in range(9)],4)
    def mount(x,y,h):
        char.line([(x-h*.72,y),(x-h*.1,y-h),(x+h*.08,y-h*.92),(x+h*.75,y)],7);char.line([(x-h*.1,y-h),(x+h*.03,y-h*.62),(x-h*.08,y-h*.4)],4)
        for k in(.3,.45,.6):char.line([(x+h*k*.75,y-h*(1-k)*.92+4),(x+h*(k*.75-.12),y-h*(1-k)*.45)],3.500)
    for q in((520,400,92),(610,425,72),(445,430,60),(1100,300,70),(1160,325,52)):mount(*q)
    def tree(x,y,h):
        char.line([(x,y),(x,y-h)],5)
        for k in(.35,.6,.85):char.line([(x-h*.34*(1.2-k),y-h*k+h*.14),(x,y-h*k-h*.08),(x+h*.34*(1.2-k),y-h*k+h*.14)],4.500)
    for x,y in((400,545),(445,575),(365,590),(700,560),(745,530),(1050,735),(1095,765),(1010,770),(320,850),(365,860),(1230,690),(790,862)):tree(x,y,58)
    red.line([(560,600),(595,545),(630,600)],8);red.line([(548,603),(642,603)],6);red.line([(595,545),(586,528)],5);red.line([(595,545),(606,528)],5)
    red.line([(655,612),(700,640),(760,655),(800,690),(845,715),(905,722),(960,735)][0:7],0.1)
    P=[(668,612),(735,650),(805,682),(880,694),(955,696),(1030,690)]
    for a,b in zip(P,P[1:]):
        for k in(.08,.5):red.line([(a[0]+(b[0]-a[0])*k,a[1]+(b[1]-a[1])*k),(a[0]+(b[0]-a[0])*(k+.27),a[1]+(b[1]-a[1])*(k+.27))],7)
    red.line([(1150,640),(1196,690)],10);red.line([(1198,638),(1148,692)],10)
    sx,sy=1340,190;red.line(blob(sx,sy,36,36,3,40,.03),8,True);red.dot(sx,sy,10)
    for k in range(10):t=k*.6283;red.line([(sx+math.cos(t)*52,sy+math.sin(t)*52),(sx+math.cos(t)*78,sy+math.sin(t)*78)],7)
    for x,y in((860,540),(130,480),(110,700),(565,775),(530,960),(930,940),(560,150),(985,120),(1385,420),(1130,930),(640,880)):
        [char.line([(x+dx+k*3,y+dy-6*math.sin(k*3*math.pi/18)) for k in range(n)],4,j=.4) for dx,dy,n in((0,0,24),(20,17,15))]
    def fish(x,y,s):char.line([(x+math.cos(t/20*6.28)*34*s,y+math.sin(t/20*6.28)*14*s) for t in range(20)],5,True,.5);char.line([(x+34*s,y),(x+58*s,y-15*s),(x+58*s,y+15*s),(x+34*s,y)],5,j=.5);char.dot(x-17*s,y-3*s,3.500)
    fish(690,985,1);fish(150,360,.85);fish(1375,640,.75)
    hx,hy=1335,870
    pig=ss(noise(W,H,260,180,2,70)*.55+mid*.45,.22,.5);wear=ss(noise(W,H,7,5,5,71),.2,.45)
    c=mix(c,[166,98,43],land.get(3)*(.34+.22*noise(W,H,9,6,4,72)))
    c=mix(c,[100,72,48],shore.get()*pig*.5);c=mix(c,[36,26,20],char.get()*(.5+.5*pig)*(.72+.28*wear)*.93);c=mix(c,[133,38,22],red.get()*(.55+.45*pig)*.92)
    h=Image.new('L',(300*2,300*2));d=ImageDraw.Draw(h);d.ellipse((190,280,420,530),fill=255)
    for a,l,r in((-62,215,32),(-24,235,33),(2,250,34),(27,232,32)):
        t=math.radians(a-90);x0,y0=305+math.cos(t)*90,390+math.sin(t)*90
        for k in range(40):q=k/39;d.ellipse((x0+math.cos(t)*(l-60)*q-r,y0+math.sin(t)*(l-60)*q-r,x0+math.cos(t)*(l-60)*q+r,y0+math.sin(t)*(l-60)*q+r),fill=255)
    for k in range(40):q=k/39;x,y=390+q*105,440-q*75;d.ellipse((x-32,y-32,x+32,y+32),fill=255)
    h=h.rotate(-14,resample=Image.BICUBIC).resize((185,185),Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.4));m=Image.new('L',(W,H));m.paste(h,(1285,790));m=np.asarray(m,np.float32)/255
    c=mix(c,[140,44,24],m*(.3+.62*pig)*.85)
    c*=(1+(fine-.5)*.06)[...,None];return np.clip(c,0,255)
if __name__=="__main__":
  F=paint();Image.fromarray(F.astype(np.uint8)).save('map_front.png')
  B,_,_=hide(768,528,40,.1);Image.fromarray(B.astype(np.uint8)).save('map_back.png')
  y,x=np.mgrid[0:256,0:1024];g=noise(1024,256,3,60,5,90);k=noise(1024,256,10,5,4,91);w=np.ones((256,1024,3),np.float32)*np.array([112,76,46],np.float32);w=mix(w,[62,40,24],ss(g,.45,.8)*.8);w=mix(w,[150,110,70],ss(1-g,.55,.9)*.5);w*=(1+(k-.5)*.3)[...,None];Image.fromarray(np.clip(w,0,255).astype(np.uint8)).save('wood.png')
