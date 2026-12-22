import numpy as np, math, os
from PIL import Image
from scipy.ndimage import gaussian_filter as G, map_coordinates, distance_transform_edt as edt
N=1024
yy,xx=np.mgrid[0:N,0:N].astype(np.float32)
X=(xx-N/2+.5)/(N/2);Y=(yy-N/2+.5)/(N/2)
r=np.hypot(X,Y);th=np.arctan2(Y,X)
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'rings');os.makedirs(OUT,exist_ok=True)
rng=np.random.default_rng(7)
def noise(s,seed,sy=None):
    n=G(np.random.default_rng(seed).standard_normal((N,N)).astype(np.float32),(sy or s,s),mode='wrap');return n/n.std()
def samp(tex,u,v):
    return map_coordinates(tex,[np.mod(v,N),np.mod(u,N)],order=1,mode='wrap')
def fbm(seed):return .5*noise(3,seed)+.7*noise(10,seed+1)+.9*noise(34,seed+2)
def col(stops,t):
    t=np.clip(t,0,1);p=[s[0] for s in stops];return np.stack([np.interp(t,p,[s[1][k] for s in stops]) for k in range(3)],-1).astype(np.float32)
class Lay:
    def __init__(s):s.rgb=np.zeros((N,N,3),np.float32);s.a=np.zeros((N,N),np.float32)
    def put(s,h,alb,m,k=1.0,spec=0.0,ol=5,gloss=18,amb=.5):
        m=np.clip(m,0,1);hs=G(h,1.1)
        gy,gx=np.gradient(hs*k);nz=1/np.sqrt(gx*gx+gy*gy+1);nx,ny=-gx*nz,-gy*nz
        L=np.array([-.48,-.62,.62]);L/=np.linalg.norm(L)
        d=np.clip(nx*L[0]+ny*L[1]+nz*L[2],0,1)
        H=L+np.array([0,0,1]);H/=np.linalg.norm(H)
        sp=np.clip(nx*H[0]+ny*H[1]+nz*H[2],0,1)**gloss*spec
        ao=np.clip(1+(hs-G(hs,14))*.035,.55,1.15)
        c=alb*((amb+d*1.02)*ao)[...,None]
        warm=np.array([1.05,1.0,.92]);cool=np.array([.86,.94,1.06]);c=c*(cool+(warm-cool)*d[...,None])
        c=c+sp[...,None]*np.array([255,244,220])
        inn=edt(m>.5);e=np.clip(inn/ol,0,1)[...,None];c=c*e+np.array([26,18,13])*(1-e)
        sh=G(np.roll(m,(9,5),(0,1)),9)*.62*s.a
        s.rgb*=(1-sh)[...,None]
        s.rgb=s.rgb*(1-m[...,None])+np.clip(c,0,255)*m[...,None];s.a=s.a+m*(1-s.a)
    def save(s,n):
        a=s.a;Image.fromarray(np.dstack([np.clip(s.rgb,0,255),a*255]).astype(np.uint8),'RGBA').resize((512,512),Image.LANCZOS).save(f'{OUT}/{n}.png')
def edge(d,w=1.6):return np.clip(d*N/2/w+.5,0,1)
def rope(L,R,w,turns,stops,seed,wobble=.004,phase=0,spin=1):
    rc=R+wobble*np.sin(th*3+seed)+wobble*.6*np.sin(th*7+seed*2)
    u=(r-rc)/w;s=th/(2*np.pi)*turns*spin+phase+u*.62;f=s-np.floor(s);idx=np.floor(s)
    b=np.sqrt(np.clip(1-(2*f-1)**2,0,1));body=np.sqrt(np.clip(1-u*u,0,1))
    bump=(b-.55)*.09;m=edge((1-np.abs(u)+bump*1.6)*w)
    fib=samp(noise(1.5,seed+5,9),f*150+idx*77,(u*150+f*60+idx*131))
    fib2=samp(noise(5,seed+6),f*120+idx*50,u*90+idx*91)
    h=(body*.75+.25)*(b**.75)*w*N/2*.62+fib*.85
    t=.52+.2*(b-.5)+fib*.075+fib2*.07+np.sin(idx*12.9)*.05
    L.put(h,col(stops,t),m,1.0,.05)
def capsule(x0,y0,x1,y1,w0,w1,seed,bend=0):
    dx,dy=x1-x0,y1-y0;ln=math.hypot(dx,dy);ux,uy=dx/ln,dy/ln
    s=(X-x0)*ux+(Y-y0)*uy;t=np.clip(s/ln,0,1);w=w0+(w1-w0)*t
    q=(X-x0)*-uy+(Y-y0)*ux-bend*4*t*(1-t)
    rg=samp(noise(26,seed),s*300+seed*31,q*0+seed*57)*.05+samp(noise(8,seed+1),s*300,q*0+seed)*.025
    return s,q,w*(1+rg),ln
WOOD=[(0,(46,29,19)),(.35,(98,65,40)),(.6,(143,99,61)),(.8,(180,133,85)),(1,(212,170,118))]
ROPE=[(0,(70,48,28)),(.4,(146,108,66)),(.65,(190,150,98)),(1,(232,200,146))]
LEA=[(0,(38,22,16)),(.4,(92,54,36)),(.7,(136,84,56)),(1,(178,122,84))]
def stick(L,x0,y0,x1,y1,w0,w1,seed,bend=0,stops=WOOD):
    s,q,w,ln=capsule(x0,y0,x1,y1,w0,w1,seed,bend);u=q/w
    cut=.006*np.sin(np.clip(u,-1.3,1.3)*3+seed)
    d=np.minimum(w-np.abs(q),np.minimum(s-cut,ln-cut-s));m=edge(d)
    g=samp(noise(1.6,seed+11,34),q*N*.55+seed*40,s*N*.5);g2=samp(noise(5,seed+12,80),q*N*.55,s*N*.5+seed*99)
    crack=np.clip(g2-.9,0,1)
    h=np.sqrt(np.clip(1-u*u,0,1))*w*N/2*.8+g*1.3-crack*6
    t=.52+g*.09+g2*.08-crack*.4-.1*np.abs(u)
    a=col(stops,t);L.put(h,a,m,1.0,.04)
    for e,sg in((0,1),(ln,-1)):
        p=(s-e)*sg-cut;c=((p-.012)/.02)**2+u*u;mm=edge((1-c)*.018)*m
        rr=np.sqrt(np.clip(c,0,2));L.put(4+rr*0+g*.3,col([(0,(120,82,48)),(.5,(206,164,110)),(1,(226,190,138))],.6+.25*np.sin(rr*15)),mm*.92,1,0,2)
def lash(L,cx,cy,ang,length,width,n,seed,stops=ROPE,curve=.012):
    ca,sa=math.cos(ang),math.sin(ang);a=(X-cx)*ca+(Y-cy)*sa;b=-(X-cx)*sa+(Y-cy)*ca
    for i in range(n):
        jj=np.random.default_rng(seed*31+i);off=(i-(n-1)/2)*width*1.72+jj.uniform(-.003,.003);tl=jj.uniform(-.1,.1)
        q=(a-off-b*tl+curve*(1-(b/length)**2)*0)/width;v=b/length
        k=np.sqrt(np.clip(1-v**6,0,1));m=edge(np.minimum((1-np.abs(q))*width,(1-np.abs(v))*length))
        tw=np.sin((b*N/2)/7.2+q*1.6+i)
        h=np.sqrt(np.clip(1-q*q,0,1))*width*N/2*.9+tw*1.1+np.sqrt(np.clip(1-v*v,0,1))*13
        fib=samp(noise(1.6,seed+i,6),a*N*.7,b*N*.4)
        L.put(h,col(stops,.55+tw*.09+fib*.07),m,1,.04,4)
def P(a,R):return R*math.cos(a),R*math.sin(a)
def ring_rope():
    L=Lay();rope(L,.80,.105,46,ROPE,3)
    for a in(-90,30,150):
        x,y=P(math.radians(a),.80);lash(L,x,y,math.radians(a+90),.128,.017,5,a+400,LEA)
    return L
def ring_wood():
    L=Lay();n=8;R=.82;o=-math.pi/2+math.pi/8;ov=.105
    for i in range(n):
        a0=o+i*2*math.pi/n;a1=a0+2*math.pi/n;x0,y0=P(a0,R);x1,y1=P(a1,R);dx,dy=x1-x0,y1-y0;l=math.hypot(dx,dy);dx/=l;dy/=l
        j=rng.uniform(-.018,.018,4);e0=ov*rng.uniform(.75,1.15);e1=ov*rng.uniform(.75,1.15)
        stick(L,x0-dx*e0+j[0],y0-dy*e0+j[1],x1+dx*e1+j[2],y1+dy*e1+j[3],.074+rng.uniform(-.006,.008),.062+rng.uniform(-.006,.008),20+i*5,rng.uniform(-.014,.014))
    for i in range(n):
        a=o+i*2*math.pi/n;x,y=P(a,R);lash(L,x,y,a+math.pi/2+.55,.098,.0135,4,60+i*9);lash(L,x,y,a+math.pi/2-.55,.094,.0135,3,160+i*9)
    return L
def ring_stone():
    L=Lay();n=15;g=np.random.default_rng(12);aa=np.cumsum(g.uniform(.72,1.28,n));aa=aa/aa[-1]*2*np.pi
    base=col(LEA,.35+noise(6,900)*.06);L.put(np.sqrt(np.clip(1-((r-.79)/.075)**2,0,1))*20+noise(2,901)*.6,base,edge(.075-np.abs(r-.79)),1,0)
    A=np.mod(th+np.pi/2,2*np.pi)
    ST=[(0,(52,53,52)),(.4,(108,110,107)),(.7,(152,153,147)),(1,(206,204,193))]
    for i in range(n):
        lo=aa[i-1] if i else 0;hi=aa[i];mid=(lo+hi)/2-np.pi/2;hw=(hi-lo)/2*.79+.006;cx,cy=P(mid,.79+g.uniform(-.008,.008))
        ca,sa=math.cos(mid),math.sin(mid);p=(X-cx)*ca+(Y-cy)*sa;q=-(X-cx)*sa+(Y-cy)*ca;k=g.integers(7,9);d=np.full((N,N),9.,np.float32);f=np.full((N,N),9.,np.float32)
        hh=g.uniform(.098,.12)
        for j in range(k):
            an=(j+g.uniform(-.22,.22))*2*np.pi/k;cn,sn=math.cos(an),math.sin(an);sup=(abs(cn/hh)**3.2+abs(sn/hw)**3.2)**(-1/3.2);sup*=g.uniform(.95,1.05)
            dd=sup-(p*cn+q*sn);d=np.minimum(d,dd);f=np.minimum(f,dd*g.uniform(.62,1.35)+g.uniform(0,.012))
        d=d+samp(noise(9,300+i),xx,yy)*.0018
        n1=samp(noise(2,310+i),xx,yy);n2=samp(noise(22,330+i),xx,yy)
        top=np.minimum(f,g.uniform(.04,.055))*N/2*.92
        t=.52+g.uniform(-.09,.1)+n1*.035+n2*.06+np.clip(.012-f,0,.012)*8
        c=col(ST,t)*np.array([1,1,.97+g.uniform(-.03,.03)]);moss=np.clip(samp(noise(15,360+i),xx,yy)-1.05,0,1)[...,None]*.7;c=c*(1-moss)+np.array([92,110,58])*moss
        L.put(top+n1*.32+n2*1.0,c,edge(d),1.0,.05)
    return L
def metal(L,R,w,stops,seed,spec,rust=None):
    rc=R+.003*np.sin(th*4+1)+.002*np.sin(th*9);u=(r-rc)/w
    chips=np.clip(samp(noise(7,seed+9),xx,yy)-1.7,0,2)*.006;d=(1-np.abs(u))*w-chips
    dent=samp(noise(15,seed),xx,yy);fine=samp(noise(1.4,seed+1),xx,yy);sc=samp(noise(1.1,seed+2,60),r*N*.9,th*300)
    lip=np.exp(-((np.abs(u)-.80)/.10)**2)
    h=np.minimum(d*N/2*1.0,9)+lip*7+dent*1.9+fine*.25
    t=.5+dent*.05+sc*.035+lip*.17+fine*.02;c=col(stops,t)
    if rust is not None:
        q=np.clip(samp(noise(18,seed+4),xx,yy)*.6+samp(noise(4,seed+5),xx,yy)*.35-.55-lip*.5,0,1)[...,None]*.75;c=c*(1-q)+np.array(rust)*q
    L.put(h,c,edge(d),1.0,spec,5,26)
def rivet(L,x,y,s,stops,seed,spec):
    d=np.hypot(X-x,Y-y);L.put(np.sqrt(np.clip(1-(d/s)**2,0,1))*s*N/2*.85+samp(noise(4,seed),xx,yy)*.5,col(stops,.62+samp(noise(6,seed+1),xx,yy)*.05),edge(s-d),1,spec,4,30)
IR=[(0,(38,40,43)),(.4,(84,88,92)),(.7,(128,133,136)),(1,(196,200,200))]
GO=[(0,(82,46,16)),(.35,(158,102,34)),(.62,(216,160,62)),(.85,(244,204,112)),(1,(255,236,178))]
def ring_iron():
    L=Lay();metal(L,.80,.112,IR,500,.34,(122,68,38))
    for i in range(8):x,y=P(math.radians(i*45+22.5),.80);rivet(L,x,y,.036,IR,520+i,.4)
    return L
def ring_gold():
    L=Lay()
    metal(L,.80,.112,GO,640,.42)
    for i in range(40):
        x,y=P(i*2*math.pi/40,.80);rivet(L,x,y,.019,GO,660,.4)
    return L
def leaf(L,x,y,ang,l,w,seed,stops):
    ca,sa=math.cos(ang),math.sin(ang);s=((X-x)*ca+(Y-y)*sa)/l;q=(-(X-x)*sa+(Y-y)*ca);t=np.clip(s,0,1);wd=w*np.clip(np.sin(np.pi*t**.72),0,1)**.9*(1-.12*t);q=q-.10*l*np.sin(np.pi*t)*(1 if seed%2 else -1)
    d=np.where((s>0)&(s<1),wd-np.abs(q),-1);u=q/np.maximum(wd,1e-4);vein=np.exp(-(q/(.0045))**2)+.55*np.exp(-((np.mod(s*7-np.abs(u)*1.3,1)-.5)/.09)**2)
    h=(1-np.abs(u)**1.5)*w*N/2*.42*np.sign(1)+(q>0)*2.5-vein*1.8+samp(noise(5,seed),xx,yy)*.4
    L.put(h,col(stops,.5+vein*.12+samp(noise(12,seed+1),xx,yy)*.05+(q>0)*.08),edge(d),1,.06,4)
def ring_vine():
    L=Lay();V=[(0,(44,34,20)),(.4,(92,72,42)),(.7,(134,108,64)),(1,(176,148,92))]
    LF=[(0,(24,40,20)),(.4,(62,88,40)),(.7,(104,130,58)),(1,(164,180,98))];LF2=[(0,(40,46,18)),(.4,(98,104,42)),(.7,(148,146,64)),(1,(196,186,104))]
    g=np.random.default_rng(5)
    for j,(k,ph,w) in enumerate(((5,0,.034),(5,2.1,.030),(5,4.2,.026),(8,1,.016))):
        rc=.79+.042*np.sin(th*k+ph);u=(r-rc)/w;b=samp(noise(1.8,700+j,24),(r-rc)*N*.6,th*330)
        L.put(np.sqrt(np.clip(1-u*u,0,1))*w*N/2*.9+b*1.1,col(V,.5+b*.1+j*.05),edge((1-np.abs(u))*w),1,.03,4)
    for i in range(19):
        a=i*2*math.pi/19+g.uniform(-.1,.1);out=i%3!=2;x,y=P(a,.79);leaf(L,x,y,a+(g.uniform(.5,.95) if out else math.pi-g.uniform(.95,1.2)),g.uniform(.17,.215) if out else g.uniform(.11,.14),g.uniform(.038,.05) if out else .032,740+i*3,LF if i%4 else LF2)
    return L
F=dict(rope=ring_rope,wood=ring_wood,stone=ring_stone,iron=ring_iron,gold=ring_gold,vine=ring_vine)
import sys
for n in sys.argv[1:] or F:F[n]().save(n)
