import os,sys;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)));sys.dont_write_bytecode=True
from kit import *
FACE,BACK,WOOD,CORD,BONE=reg(0,0,760,846),reg(764,0,260,440),reg(764,444,128,580),reg(896,444,128,470),reg(896,918,128,106);EDGE=[reg(0,850+i*43,760,43) for i in range(4)]
MW,MH=1.73,1.926;BW,BH=.985,1.075;PIT=.288;Z0=.90;SX=1.105
R0=.100;TK=.058;KS=TK/6.28319;WID=2*BW;GAP=SX-BW
th_of=lambda s:(-R0+math.sqrt(max(0,R0*R0+2*KS*s)))/KS
s_of=lambda th:R0*th+KS*th*th/2
THW=th_of(WID);NB=24
XB=[BW-s_of(THW*i/(NB-1)) for i in range(NB)]
cols=lambda n,a,b:[x for x in (BW-s_of(THW*i/n) for i in range(n+1)) if a<x<b]
def bend(x,z):
    q=min(1.2,abs(x)/BW);t=z/BH;y=-.070*q**2.2+.013*math.sin(x*4.1+z*1.6+.6)+.009*math.cos(z*4.7+x*1.9)+.010*math.cos((z-Z0)/PIT*6.283)*q**4
    return y-.040*max(0,-t)**3*(1-q*q*.6)+.040*max(0,t)**4*(1-q*q*.5)
def P(x,z,off):
    e=.004;n=Vector((bend(x+e,z)-bend(x-e,z),-2*e,bend(x,z+e)-bend(x,z-e))).normalized();return Vector((x,bend(x,z),z))+n*off
NT=26;NC=20;TLEN=.74;TAIL=.74*6/26
def thong_rest(anchor):
    return [anchor+Vector((-.012*math.sin(i/NT*3),-.010*i/NT,-TLEN*i/NT)) for i in range(NT+1)]
def build_mesh():
    random.seed(11);M=Mesh(CORD,WOOD);M.part=[];add0=M.add;M.now='sheet'
    def add(v,f,u):add0(v,f,u);M.part.extend([M.now]*len(v))
    M.add=add;fix=M.fix
    co=[Vector(p) for p in np.load(W+'outline.npy')];m=len(co)
    gx=[.5+x/MW for x in cols(38,-MW*.46,MW*.46)];gy=6;pts=co+[Vector((x,.07+.86*j/gy)) for j in range(gy+1) for x in gx]
    vv,_,ff,*_=delaunay_2d_cdt(pts,[(i,(i+1)%m) for i in range(m)],[],1,1e-5)
    def lift(u,v):
        e=min(u,1-u,v,1-v);return .016*max(0,(u+(1-v))-1.80)/.2+.014*max(0,((1-u)+v)-1.82)/.18+max(0,.030-e)/.03*(.006+.008*N3(u*13,v*13,4))
    fp=[P((p.x-.5)*MW,(.5-p.y)*MH,.018+lift(p.x,p.y)+.003*N3(p.x*9,p.y*9,1)) for p in vv];add(fp,[fix(fp,f,OUT) for f in ff],[FACE(p.x,p.y) for p in vv]);v=[];u=[];f=[]
    for k in range(m+1):
        p=co[k%m];x,z=(p.x-.5)*MW,(.5-p.y)*MH;v+=[fp[k%m].copy(),P(x*.985,z*.985,.003)];u+=[FACE(p.x,p.y),FACE(p.x+(.5-p.x)*.010,p.y+(.5-p.y)*.010)]
    for k in range(m):a=2*k;f.append(fix(v,(a,a+1,a+3,a+2),v[a]-Vector((0,v[a].y,0))))
    add(v,f,u)
    def bo(s,t):
        a={0:(-1+2*t,1),1:(1,1-2*t),2:(1-2*t,-1),3:(-1,-1+2*t)}[s];w=.016*N3(a[0]*3.1,a[1]*3.1,7)+.010*N3(a[0]*9,a[1]*9,2)+random.uniform(-.006,.006);k=abs(a[0]*a[1])**9;x,z=a[0]*BW,a[1]*BH
        if s in(1,3):x*=1+w+.020*max(-.6,math.cos((z-Z0)/PIT*6.283))*(1-k);z*=1+.055*k
        else:z*=1+w+.055*k-.012*math.cos(a[0]*7);x*=1+w*k
        return x,z
    xs=[(x/BW+1)/2 for x in cols(38,-BW*.99,BW*.99)][::-1];TS=[[0]+xs+[1],[i/28 for i in range(29)],[0]+[1-x for x in xs][::-1]+[1],[i/28 for i in range(29)]];ring=[]
    for s in range(4):
        v=[];u=[];f=[];n=len(TS[s])-1
        for k,t in enumerate(TS[s]):
            random.seed(s*100+k if k<n else ((s+1)%4)*100);x,z=bo(s,t) if k<n else bo((s+1)%4,0);ix,iz={0:((-1+2*t)*.79,.90),1:(.79,(1-2*t)*.90),2:((1-2*t)*.79,-.90),3:(-.79,(-1+2*t)*.90)}[s]
            for q,o in((0,.002),(.22,.012),(.6,.009),(1,.004)):v.append(P(x+(ix-x)*q,z+(iz-z)*q,o));u.append(EDGE[s](t,q))
            if k<n:ring.append((x,z))
        for k in range(n):
            for j in range(3):a=4*k+j;f.append(fix(v,(a,a+4,a+5,a+1),OUT))
        add(v,f,u)
    m2=len(ring);random.seed(5);top=max(q[1] for q in ring if abs(q[0])<.08);bot=min(q[1] for q in ring if abs(q[0])<.08)
    for sg in(-1,1):
        pp=[Vector((x*sg,z)) for x,z in ring if x*sg>.03];pp.sort(key=lambda p:math.atan2(p.y,p.x));lp=[Vector((0,bot))]+pp+[Vector((0,top))]+[Vector((0,bot+(top-bot)*k/7)) for k in range(6,0,-1)];n1=len(lp);al=lp+[Vector((x*sg,-.88+1.76*j/6)) for x in cols(38,-.93,.93) if x*sg>.04 for j in range(7)]
        a2,_,f2,*_=delaunay_2d_cdt(al,[(i,(i+1)%n1) for i in range(n1)],[],1,1e-5);v=[P(p.x*sg,p.y,-.014) for p in a2];add(v,[fix(v,q,-OUT) for q in f2],[BACK(1-min(1,p.x/(BW*1.02)),min(1,max(0,.5-sg*p.y/(BH*1.06)*.5))) for p in a2])
    v=[];u=[];f=[]
    for k in range(m2+1):x,z=ring[k%m2];v+=[P(x,z,.002),P(x,z,-.014)];u+=[EDGE[0](k/m2,.01),EDGE[0](k/m2,.10)]
    for k in range(m2):a=2*k;x,z=ring[k];f.append(fix(v,(a,a+1,a+3,a+2),Vector((x/BW,0,z/BH))))
    add(v,f,u);SP={}
    for sg in(-1,1):
        M.now='LS' if sg<0 else 'RS';p,r,kn=stickpath(sg,lambda z:sg*SX,lambda z:bend(BW,max(-1.05,min(1.05,z)))*.35);SP[sg]=p;stick(M,sg,p,r,kn)
        sleeve(M,p,TOPZ-.14,.075);sleeve(M,p,-1.15,.10)
    at=lambda sg,z:onpath(SP[sg],z)
    for sg in(-1,1):
        M.now='laceL' if sg<0 else 'laceR';path=[]
        for k in range(7):
            z=Z0-k*PIT;hx=sg*(BW-.075);c=lambda f:at(sg,z-PIT*f);path+=[P(hx-sg*.004,z,0),P(hx+sg*.012,z-.012,.030),c(.25)+Vector((-sg*.012,-.088,0)),c(.5)+Vector((sg*.090,0,0))]
            path+=[c(.75)+Vector((-sg*.012,.088,0)),P(hx+sg*.012,z-.05,-.032)] if k<6 else [c(.75)+Vector((0,.06,-.02))]
        M.tube(path,.0145,4,CORD)
    M.now='sheet'
    def stitch(x0,z0,x1,z1):
        d=Vector((x1-x0,z1-z0));s=Vector((-d.y,d.x)).normalized()*.0095;v=[];u=[]
        for t,o1 in((0,-.002),(.26,.032),(.74,.035),(1,.014)):
            c=Vector((x0,z0))+d*t
            for sd,of in((-1,-.004),(0,.007),(1,-.004)):v.append(P(c.x+s.x*sd,c.y+s.y*sd,o1+of));u.append(CORD(.1+.28*(sd+1)/2,.1+t*.12))
        add(v,[fix(v,(3*j+i,3*j+i+1,3*j+i+4,3*j+i+3),OUT) for j in range(3) for i in range(2)],u)
    for ax in(0,1):
        for k in range(8):
            t=(k+.5)/8*2-1+random.uniform(-.03,.03);j=random.uniform(-.02,.02)
            for sg in(-1,1):stitch(*((t*.80,sg*(MH/2+.032),t*.80+j,sg*(MH/2-.052)) if ax==0 else (sg*(MW/2+.026),t*.90,sg*(MW/2-.050),t*.90+j)))
    # tie cord with beads and the tooth: hangs from the top of the left stick, winds round the closed roll
    A=at(-1,TOPZ-.16)+Vector((-.088,-.028,0));T0=thong_rest(A);M.now='tie';kt=int(NT*(1-TAIL/TLEN));path=[]
    for i in range(NT):path+=[T0[i],T0[i].lerp(T0[i+1],.5)]
    M.tube(path+[T0[NT]],.0135,5,CORD,rep=2.3);c=at(-1,TOPZ-.16);M.now='LS';sleeve(M,SP[-1],TOPZ-.235,.026,.094);M.now='tie%d'%(NT-4)
    e=T0[NT-4];q=lambda *a:e+Vector(a)
    M.tube([q(0,0,.028),q(0,0,.012),q(0,0,-.012),q(0,0,-.028)],[.013,.031,.031,.013],6,M.WOOD,along=[.2,.21,.22,.23])
    M.now='tie%d'%(NT-2);e=T0[NT-2];M.tube([q(0,0,.026),q(0,0,.012),q(0,0,-.012),q(0,0,-.026)],[.013,.026,.026,.013],6,BONE,along=[.2,.21,.22,.23])
    M.now='tie%d'%NT;e=T0[NT];M.tube([q(0,0,.014),q(0,-.002,-.030),q(-.004,-.006,-.085),q(-.020,-.010,-.14),q(-.040,-.010,-.175)],[.017,.031,.027,.016,.003],6,BONE,along=[.02,.2,.5,.8,.98])
    return M,SP,T0
BN=['RS','LS']+['S%d'%i for i in range(NB)]+['T%d'%i for i in range(NT+1)]
def weights(V,part,T0):
    n=len(V);WT=np.zeros((n,len(BN)),np.float32);S0=2;T00=2+NB
    def strip(i,x,w):
        g=max(0,min(NB-1,th_of(max(0,min(WID,BW-x)))/THW*(NB-1)));c=int(round(g));d=g-c
        for j,q in((c-1,.5*(.5-d)**2),(c,.75-d*d),(c+1,.5*(.5+d)**2)):WT[i,S0+max(0,min(NB-1,j))]+=q*w
    for i,(p,t) in enumerate(zip(V,part)):
        if t in('RS','LS'):WT[i,BN.index(t)]=1
        elif t=='sheet':strip(i,p[0],1)
        elif t[:4]=='lace':
            k=min(1,max(0,(abs(p[0])-BW+.02)/.05));k=k*k*(3-2*k);WT[i,0 if t[4]=='R' else 1]+=k;strip(i,p[0],1-k)
        elif t=='tie':
            g=max(0,min(NT,(T0[0].z-p[2])/TLEN*NT));c=int(round(g));d=g-c
            for j,q in((c-1,.5*(.5-d)**2),(c,.75-d*d),(c+1,.5*(.5+d)**2)):WT[i,T00+max(0,min(NT,j))]+=q
        else:WT[i,T00+int(t[3:])]=1
    return WT/WT.sum(1,keepdims=True)
