# the map as one skinned mesh, version 2: every rope lies ON the wood and the hide, layers keep apart in the roll
import os,sys;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)));sys.dont_write_bytecode=True
from kit import *
from geo import *
from geo import stitches
FACE,BACK,WOOD,CORD,BONE=reg(0,0,760,846),reg(764,0,260,440),reg(764,444,128,580),reg(896,444,128,470),reg(896,918,62,106);EDGE=[reg(0,850+i*43,760,43) for i in range(4)]
th_of=lambda s:(-R0+math.sqrt(max(0,R0*R0+2*KS*s)))/KS
s_of=lambda th:R0*th+KS*th*th/2
THW=th_of(WID);NB=24
XB=[BW-s_of(THW*i/(NB-1)) for i in range(NB)]
cols=lambda n,a,b:[x for x in (BW-s_of(THW*i/n) for i in range(n+1)) if a<x<b]
def P(x,z,off):
    e=.004;n=Vector((bend(x+e,z)-bend(x-e,z),-2*e,bend(x,z+e)-bend(x,z-e))).normalized();return Vector((x,bend(x,z),z))+n*off
NT=14;TLEN=.47
def thong_rest(anchor):
    return [anchor+Vector((-.012*math.sin(i/NT*3),-.010*i/NT,-TLEN*i/NT)) for i in range(NT+1)]
# ---- sticks: centre line and radius are exact functions, so the ropes can lie on them
def sc_(sg,z):
    return sg*SX+.015*math.sin(z*2.3+sg*1.3)+.006*math.sin(z*5.1+sg),bend(BW,max(-1.05,min(1.05,z)))*.35+.018*math.sin(z*2.7+sg)
def srad(sg,z,a):
    k=(z-LOWZ)/(TOPZ-LOWZ);r=.069-.012*k+.003*math.sin(z*4+sg*2)
    j=1+.085*N3(math.cos(a)*1.3+sg*4,math.sin(a)*1.3,z*2.1)+.05*N3(math.cos(a)*2.6,math.sin(a)*2.6+sg*3,z*5.5)
    for zk,ak,h in KNOTS[sg]:d=(a-ak+math.pi)%6.28319-math.pi;j+=h*math.exp(-((z-zk)/.045)**2-(d/.75)**2)
    e=min(z-LOWZ,TOPZ-z);return r*j*(1 if e>.05 else .80+.20*math.sqrt(max(0,1-(1-max(0,e)/.05)**2)))
def stick2(M,sg,ns=14):
    zs=[LOWZ,LOWZ+.018,LOWZ+.05,-1.42,-1.24]
    for zk,_,_ in KNOTS[sg]:zs+=[zk-.055,zk,zk+.055]
    zs+=[-.80,-.6,-.3,-.12,.2,.48,.80,.95,1.08,1.18,TOPZ-.05,TOPZ-.018,TOPZ];zs=sorted(zs);q=[zs[0]]
    for z in zs[1:]:
        if z-q[-1]>.016:q.append(z)
    v=[];u=[];f=[]
    for z in q:
        cx,cy=sc_(sg,z)
        for i in range(ns+1):a=i/ns*6.28319;r=srad(sg,z,a);v.append(Vector((cx+math.cos(a)*r,cy+math.sin(a)*r,z)));u.append(WOOD(i/ns,1-(z-LOWZ)/(TOPZ-LOWZ)*.98-.01))
    for k in range(len(q)-1):
        for i in range(ns):b=k*(ns+1)+i;c=(v[b]+v[b+ns+2])/2;f.append(M.fix(v,(b,b+1,b+ns+2,b+ns+1),Vector((c.x-sc_(sg,c.z)[0],c.y-sc_(sg,c.z)[1],0))))
    w0=len(M.V);M.add(v,f,u);M.weld.append((w0,len(M.V)))
    for e,dz in((0,-1),(len(q)-1,1)):
        rg=v[e*(ns+1):e*(ns+1)+ns];c=sum(rg,Vector())/ns;cv=[c+Vector((0,0,dz*.012))]+[c+(p-c)*.62+Vector((0,0,dz*.010)) for p in rg]+rg;uu=[GRAIN(.5,.5)]+[GRAIN(.5+.31*math.cos(i/ns*6.283),.5+.31*math.sin(i/ns*6.283)) for i in range(ns)]+[GRAIN(.5+.5*math.cos(i/ns*6.283),.5+.5*math.sin(i/ns*6.283)) for i in range(ns)];ff=[]
        for i in range(ns):j=(i+1)%ns;ff+=[M.fix(cv,(0,1+i,1+j),Vector((0,0,dz))),M.fix(cv,(1+i,1+ns+i,1+ns+j,1+j),Vector((0,0,dz)))]
        M.add(cv,ff,uu)
GRAIN=reg(960,918,64,64);RIM=reg(960,984,64,40)
def onstick(sg,z,a,h):
    cx,cy=sc_(sg,z);r=srad(sg,z,a)+h;return Vector((cx+math.cos(a)*r,cy+math.sin(a)*r,z))
def coil(M,sg,z0,turns,a0=0,rc=RC,pitch=1.93,seg=13,dirn=1):
    # rope wound tight round the stick; only the outside half of the rope is drawn
    n=int(turns*seg);h=turns*rc*pitch;v=[];u=[];f=[]
    for k in range(n+1):
        t=k/n;a=a0+dirn*t*turns*6.28319;z=z0-h/2+h*t;e=min(1,min(t,1-t)*n/2.2);dn=-(1-e)*rc*2.1
        for w,(dz,dh) in enumerate(((-1.02,-.1),(-.62,1.45),(.62,1.45),(1.02,-.1))):v.append(onstick(sg,z+dz*rc,a,dh*rc+dn));u.append(CORD(.10+.80*w/3,.03+(k*.055)%.90))
        if k and (k*.055)%.90<((k-1)*.055)%.90:pass
    for k in range(n):
        b=4*k
        for w in range(3):
            c=(v[b+w]+v[b+w+5])/2;x=sc_(sg,c.z);q=(b+w,b+w+4,b+w+5,b+w+1)
            f.append(M.fix(v,q,Vector((c.x-x[0],c.y-x[1],[-.5,0,.5][w]*.05))))
    # texture row must not jump back inside one quad
    vv=[];uu=[];ff=[]
    for k in range(n):
        s=.03+(k%14)*.062
        for j in(0,1):
            for w in range(4):vv.append(v[4*(k+j)+w]);uu.append(CORD(.10+.80*w/3,s+j*.062))
    for k in range(n):
        for w in range(3):
            q=f[3*k+w];mp={4*k+i:8*k+i for i in range(4)};mp.update({4*k+4+i:8*k+4+i for i in range(4)});ff.append(tuple(mp[i] for i in q))
    w0=len(M.V);M.add(vv,ff,uu);M.weld.append((w0,len(M.V)))
# ---- lacing: a rope pulled tight round the stick and through the holes, worked out as a real tight string
lim_=lambda x,rc,G:HF+rc+G+.0005+1.0*max(0,x-.988)
def lacing(sg,edge,rc=RC*1.04,G=.0015):
    path=[];pin=[]
    def add(x,y,z,p=False):path.append([x,y,z]);pin.append(p)
    def turn(z0,z1,a0,a1,n,ends=(1,1)):
        # a: 0 = front (-y), grows over the outer side to the back
        for i in range(n):
            t=(i+.5)/n;z=z0+(z1-z0)*t;a=a0+(a1-a0)*t;q=onstick(sg,z,(-math.pi/2+a) if sg>0 else (-math.pi/2-a),rc);add(*q)
    hy=lambda z:bend(sg*HX,z)
    # start: two turns above the first hole, end tucked under
    turn(Z0+.105,Z0+.045,-.2*math.pi*2,1.45*math.pi*2,20)
    for k in range(7):
        z=Z0-k*PIT
        add(sg*(HX+.075),hy(z)+HF+rc,z+.016);add(sg*(HX+.040),hy(z)+HF+rc,z+.010);add(sg*HX,hy(z)+HF+rc*.9,z+.004);add(sg*HX,hy(z)-HF-rc*.9,z-.004,False);add(sg*(HX+.045),hy(z)-HF-rc,z-.012)
        if k<6:turn(z-.065,z-PIT+.085,.35,2*math.pi+2.75,20)
        else:turn(z-.036,z-.078,.35,1.5*math.pi*2,17)
    X=np.array(path);n=len(X);Z=X[:,2].copy()
    ez=np.array(sorted(edge));exz=lambda z:np.interp(z,ez[:,1],ez[:,0])
    hole=[i for i in range(n) if abs(abs(X[i,0])-HX)<1e-9]
    H=X[hole].copy()
    def push(X):
        for i in range(n):
            x,y,z=X[i];cx,cy=sc_(sg,z);dx,dy=x-cx,y-cy;d=math.hypot(dx,dy) or 1e-6;a=math.atan2(dy,dx);m=srad(sg,z,a)+rc+G
            if d<m:x,y=cx+dx/d*m,cy+dy/d*m
            xe=exz(z)
            if abs(x)<xe+rc and i not in hs:
                b=bend(x,z);o=b-y;lim=HF+rc+G
                if abs(x)<xe and abs(o)<lim:y=b-math.copysign(lim,o)
                elif abs(x)>=xe:
                    dx=abs(x)-xe;need=math.sqrt(max(0,lim*lim-dx*dx))
                    if abs(o)<need:y=b-math.copysign(need,o)
            if HX+.004<abs(x)<1.03 and y>bend(x,z) and i not in hs:y=min(y,bend(x,z)+lim_(abs(x),rc,G))
            X[i,0],X[i,1]=x,y
    hs=set(hole)
    for it in range(150):
        Y=X.copy();Y[1:-1]=.5*X[1:-1]+.25*(X[2:]+X[:-2]);Y[:,2]=Z if it<0 else .6*Z+.4*Y[:,2]
        X[1:-1]=Y[1:-1];X[hole]=H;push(X)
        # turns that lie side by side keep one rope apart
        for i in range(n):
            for j in range(i+5,min(n,i+24)):
                d=X[j]-X[i];l=np.linalg.norm(d)
                if l<2*rc+G and i not in hs and j not in hs:
                    s=(2*rc+G-l)/2*(1 if d[2]>0 else -1);X[i,2]-=s;X[j,2]+=s
    push(X)
    def hold(p):
        Y=np.array([[p.x,p.y,p.z]]);z=p.z;cx,cy=sc_(sg,z);d=math.hypot(p.x-cx,p.y-cy);a=math.atan2(p.y-cy,p.x-cx);m=srad(sg,z,a)+rc+G
        if m-.012<d<m:return Vector((cx+(p.x-cx)/d*m,cy+(p.y-cy)/d*m,z))
        return p
    for e,i2 in((0,1),(n-1,n-2)):
        for q,h in((0,-1.6),(1,-.5)):
            i=e+q if e==0 else e-q;x,y,z=X[i];cx,cy=sc_(sg,z);a=math.atan2(y-cy,x-cx);X[i]=onstick(sg,z,a,h*rc)
    return smooth([Vector(p) for p in X],lambda p:hold(p))
def smooth(P,fix,step=.027):
    Q=[]
    for i in range(len(P)-1):
        a,b,c,d=P[max(0,i-1)],P[i],P[i+1],P[min(len(P)-1,i+2)];L=(c-b).length;n=max(1,round(L/step))
        for k in range(n):t=k/n;q=.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3);Q.append(fix(q))
    return Q+[P[-1]]
def build_mesh():
    random.seed(11);M=Mesh(CORD,WOOD);M.part=[];add0=M.add;M.now='sheet'
    def add(v,f,u):add0(v,f,u);M.part.extend([M.now]*len(v))
    M.add=add;fix=M.fix
    co=[Vector(p) for p in np.load(W+'outline.npy')];m=len(co);from mathutils.geometry import intersect_point_line
    gx=[.5+x/MW for x in cols(44,-MW*.46,MW*.46)];gy=10;pts=co+[Vector((x,.06+.88*j/gy)) for j in range(gy+1) for x in gx]
    vv,_,ff,*_=delaunay_2d_cdt(pts,[(i,(i+1)%m) for i in range(m)],[],1,1e-5)
    def lift(u,v):
        e=min(u,1-u,v,1-v);return .010*max(0,(u+(1-v))-1.80)/.2+.009*max(0,((1-u)+v)-1.82)/.18+max(0,.030-e)/.03*(.004+.006*N3(u*13,v*13,4))
    poff=lambda u,v:PO+lift(u,v)+.002*N3(u*9,v*9,1)
    fp=[P((p.x-.5)*MW,(.5-p.y)*MH,poff(p.x,p.y)) for p in vv];add(fp,[fix(fp,f,OUT) for f in ff],[FACE(p.x,p.y) for p in vv]);v=[];u=[];f=[]
    for k in range(m+1):
        p=co[k%m];x,z=(p.x-.5)*MW,(.5-p.y)*MH;o=poff(p.x,p.y);v+=[fp[k%m].copy(),P(x*1.0015,z*1.0015,o-.0045),P(x*.990,z*.990,HF*.6)]
        for q in(0,.005,.011):u.append(FACE(p.x+(.5-p.x)*q,p.y+(.5-p.y)*q))
    for k in range(m):
        for j in(0,1):a=3*k+j;f.append(fix(v,(a,a+1,a+4,a+3),v[a]-Vector((0,v[a].y,0))))
    add(v,f,u)
    inside=lambda x,y:sum(1 for i in range(m) if (co[i].y>y)!=(co[(i+1)%m].y>y) and x<(co[(i+1)%m].x-co[i].x)*(y-co[i].y)/(co[(i+1)%m].y-co[i].y)+co[i].x)%2==1
    # hide
    def bo(s,t):
        a={0:(-1+2*t,1),1:(1,1-2*t),2:(1-2*t,-1),3:(-1,-1+2*t)}[s];w=.013*N3(a[0]*3.1,a[1]*3.1,7)+.009*N3(a[0]*9,a[1]*9,2)+random.uniform(-.005,.005);k=abs(a[0]*a[1])**9;x,z=a[0]*BW,a[1]*BH
        if s in(1,3):x*=.984+w*.7+.013*max(-.6,math.cos((z-Z0)/PIT*6.283))*(1-k);z*=1+.045*k
        else:z*=1+w+.045*k-.012*math.cos(a[0]*7);x*=1+w*k
        return x,z
    xs=[(x/BW+1)/2 for x in cols(44,-BW*.99,BW*.99)][::-1];nz=36;TS=[[0]+xs+[1],[i/nz for i in range(nz+1)],[0]+[1-x for x in xs][::-1]+[1],[i/nz for i in range(nz+1)]];ring=[]
    for s in range(4):
        v=[];u=[];f=[];n=len(TS[s])-1
        for k,t in enumerate(TS[s]):
            random.seed(s*100+k if k<n else ((s+1)%4)*100);x,z=bo(s,t) if k<n else bo((s+1)%4,0);ix,iz={0:((-1+2*t)*.79,.90),1:(.79,(1-2*t)*.90),2:((1-2*t)*.79,-.90),3:(-.79,(-1+2*t)*.90)}[s]
            for q,o in((0,HF*.5),(.22,HF),(.6,HF),(.90,HF*.98),(1,HF*.55)):v.append(P(x+(ix-x)*q if q<1 else x,z+(iz-z)*q if q<1 else z,o) if False else P(ix+(x-ix)*q,iz+(z-iz)*q,o));u.append(EDGE[s](t,q))
            if k<n:ring.append((x,z))
        for k in range(n):
            for j in range(4):a=5*k+j;f.append(fix(v,(a,a+5,a+6,a+1),OUT))
        add(v,f,u)
    m2=len(ring);top=max(q[1] for q in ring if abs(q[0])<.08);bot=min(q[1] for q in ring if abs(q[0])<.08)
    for sg in(-1,1):
        pp=[Vector((x*sg,z)) for x,z in ring if x*sg>.03];pp.sort(key=lambda p:math.atan2(p.y,p.x));lp=[Vector((0,bot))]+pp+[Vector((0,top))]+[Vector((0,bot+(top-bot)*k/9)) for k in range(8,0,-1)];n1=len(lp);al=lp+[Vector((x*sg,-.90+1.80*j/8)) for x in cols(44,-.93,.93) if x*sg>.04 for j in range(9)]
        a2,_,f2,*_=delaunay_2d_cdt(al,[(i,(i+1)%n1) for i in range(n1)],[],1,1e-5);v=[P(p.x*sg,p.y,-HF*(1 if abs(p.x)<.90 and abs(p.y)<1.0 else .75)) for p in a2];add(v,[fix(v,q,-OUT) for q in f2],[BACK(1-min(1,p.x/(BW*1.02)),min(1,max(0,.5-sg*p.y/(BH*1.06)*.5))) for p in a2])
    v=[];u=[];f=[]
    for k in range(m2+1):x,z=ring[k%m2];v+=[P(x,z,HF*.55),P(x*1.004,z*1.004,-HF*.1),P(x,z,-HF*.75)]
    vv2=[];uu2=[]
    for k in range(m2):
        x,z=ring[k];b=len(vv2)
        for j in range(3):vv2+=[v[3*k+j].copy(),v[3*k+3+j].copy()];uu2+=[RIM((k%4)/4,.1+.4*j),RIM((k%4+1)/4,.1+.4*j)]
        for j in(0,1):f.append(fix(vv2,(b+2*j,b+2*j+1,b+2*j+3,b+2*j+2),Vector((x/BW,0,z/BH))))
    w0=len(M.V);add(vv2,f,uu2);M.weld.append((w0,len(M.V)))
    # paper stitches: real rope pieces, tight over the paper edge, both ends go down into a hole
    rs=.0088
    for x0,z0,x1,z1 in stitches():
        T=[i/24 for i in range(25)];h=[]
        for t in T:
            x,z=x0+(x1-x0)*t,z0+(z1-z0)*t;uu,vv_=x/MW+.5,.5-z/MH;near=any(inside(uu+dx,vv_+dy) for dx,dy in((0,0),(.006,0),(-.006,0),(0,.006),(0,-.006)));h.append((poff(uu,vv_) if near else HF)+rs*1.02)
        for i in range(25):h[i]=max(h[i],max(h[a]+(h[b]-h[a])*(i-a)/(b-a) if b>a else h[a] for a in range(i+1) for b in range(i,25)))
        S=[(0,-1.9),(.07,-.35),(.2,.0),(.5,.12),(.8,.0),(.93,-.35),(1,-1.9)];path=[P(x0+(x1-x0)*t,z0+(z1-z0)*t,h[round(t*24)]+d*rs) for t,d in S];M.tube(path,rs,5,CORD,rep=1.6)
    # sticks, bindings, lacing
    for sg in(-1,1):
        M.now='LS' if sg<0 else 'RS';stick2(M,sg);coil(M,sg,TOPZ-.115,3.6,a0=1+sg);coil(M,sg,-1.215,4.6,a0=2+sg)
        ed=[(abs(x),z) for x,z in ring if x*sg>BW*.9];M.now='laceL' if sg<0 else 'laceR';M.tube(lacing(sg,ed),RC*1.04,5,CORD,rep=1.6)
    # hanging cord with two beads and a tooth
    A=Vector((-SX,bend(BW,0)*.35,TOPZ-.16));p=sc_(-1,TOPZ-.16);A=Vector((p[0]-.088,p[1]-.028,TOPZ-.16));T0=thong_rest(A);M.now='tie';path=[]
    for i in range(NT):path+=[T0[i],T0[i].lerp(T0[i+1],.5)]
    a=math.atan2(-.028,-.088);path[0]=onstick(-1,TOPZ-.145,a+.5,RC*.2);path[1]=onstick(-1,TOPZ-.165,a+.12,RC*1.5);M.tube(path+[T0[NT]],RC*1.04,6,CORD,rep=1.6)
    q=lambda *a:e+Vector(a)
    def bead(i,r,h,col,al):
        M.now='tie%d'%i;M.tube([q(0,0,h),q(0,0,h*.72),q(0,0,h*.25),q(0,0,-h*.25),q(0,0,-h*.72),q(0,0,-h)],[r*.42,r*.80,r,r,r*.80,r*.42],10,col,along=[al+.012*j for j in range(6)],cap='both',capuv=(.5,al))
    e=T0[NT-4];bead(NT-4,.031,.027,M.WOOD,.20);e=T0[NT-2];bead(NT-2,.027,.024,BONE,.18)
    M.now='tie%d'%NT;e=T0[NT];M.tube([q(0,0,.020),q(0,0,.012),q(0,-.001,-.012),q(0,-.003,-.045),q(-.006,-.006,-.085),q(-.017,-.009,-.125),q(-.031,-.010,-.155),q(-.043,-.010,-.176)],[.010,.020,.0285,.030,.0265,.019,.0105,.0025],9,BONE,along=[.02,.06,.16,.32,.5,.7,.86,.98],cap='both',capuv=(.5,.05))
    return M,{-1:None,1:None},T0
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
            k=min(1,max(0,(abs(p[0])-(BW-.015))/.045));k=k*k*(3-2*k);WT[i,0 if t[4]=='R' else 1]+=k;strip(i,p[0],1-k)
        elif t=='tie':
            g=max(0,min(NT,(T0[0].z-p[2])/TLEN*NT));c=int(round(g));d=g-c
            for j,q in((c-1,.5*(.5-d)**2),(c,.75-d*d),(c+1,.5*(.5+d)**2)):WT[i,T00+max(0,min(NT,j))]+=q
        else:WT[i,T00+int(t[3:])]=1
    return WT/WT.sum(1,keepdims=True)
