import os,sys;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)));sys.dont_write_bytecode=True
from rig import *
sm=lambda x:max(0,min(1,x))**2*(3-2*max(0,min(1,x)))
def bz(x,a,b,c,d):
    x=max(0,min(1,x));lo,hi=0,1
    for _ in range(24):
        m=(lo+hi)/2
        if 3*(1-m)**2*m*a+3*(1-m)*m*m*c+m**3<x:lo=m
        else:hi=m
    return 3*(1-m)**2*m*b+3*(1-m)*m*m*d+m**3
seg=lambda t,a,b,e=(.42,0,.36,1):bz((t-a)/(b-a),*e)
damp=lambda t,f,k:math.exp(-k*t)*math.sin(6.2832*f*t) if t>0 else 0
Tr=Matrix.Translation;Rot=lambda d,a:Matrix.Rotation(math.radians(d),4,a);lp=lambda a,b,k:a+(b-a)*k
DC,DO=GAP,2*SX;yR,yL=bend(BW,0),bend(-BW,0);C0=Vector((SX,bend(BW,0)*.35,0));B0=Vector((-SX,bend(BW,0)*.35,0))
XBv=XB;P0=[Vector((x,bend(x,0),0)) for x in XB];SG=np.linspace(0,WID,900);RX=BW-SG;RY=np.array([bend(x,0) for x in RX]);RA=np.unwrap(np.arctan2(np.gradient(RY,SG),np.gradient(RX,SG)));SB=[BW-x for x in XB]
def solve(D):
    if D-GAP<=WID:return th_of(max(0,WID-(D-GAP))),0
    lo,hi=0,1
    for _ in range(30):
        m=(lo+hi)/2;f=math.pi/2*(1+m);r=lp(R0,GAP,m)
        if WID+GAP-r*math.cos(f)<D:lo=m
        else:hi=m
    return 0,lo
def sheet(D,belly=0,wave=0,ph=0):
    th,b=solve(D);C=Vector((D/2,C0.y,0));se=s_of(th);r=R0+KS*th;f=math.pi/2*(1+b)
    Pt=C+(Vector((0,r,0)) if b==0 else Vector((math.cos(f),math.sin(f),0))*lp(R0,GAP,b));w=sm(b);Pt.y+=(yR-C0.y)*w
    B=Vector((-D/2,lp(Pt.y,B0.y,w),0));Lg=B+Vector((GAP,(yL-B0.y)*w,0));x=np.empty_like(SG);y=np.empty_like(SG);ro=SG<se;F=np.clip((SG-se)/max(1e-6,WID-se),0,1);u=(WID-se)/WID
    T=(-R0+np.sqrt(R0*R0+2*KS*SG))/KS;ph0=math.pi/2-(th-T);rr=R0+KS*T;x[ro]=C.x+(rr*np.cos(ph0))[ro];y[ro]=C.y+(rr*np.sin(ph0))[ro];yr=RY-np.interp(RX,[-BW,BW],[yL,yR]);ye=np.interp(se,SG,yr);fr=~ro
    x[fr]=(Pt.x+(Lg.x-Pt.x)*F)[fr];y[fr]=(Pt.y+(Lg.y-Pt.y)*F+(yr-ye*(1-F))*u*u+belly*np.sin(math.pi*F)*u+wave*np.sin(6.2832*(1.3*F-ph))*4*F*(1-F)*u)[fr]
    an=np.unwrap(np.arctan2(np.gradient(y,SG),np.gradient(x,SG)));k=np.ones(9)/9;an=np.convolve(np.pad(an,4,'edge'),k,'valid');an-=2*math.pi*round((an[-1]-RA[-1])/6.2832);rho=(-math.pi/2-th) if b==0 else f-math.pi
    out=[(np.interp(s,SG,x),np.interp(s,SG,y),np.interp(s,SG,an)-np.interp(s,SG,RA),float(np.interp(s,SG,F))) for s in SB];return C,B,rho,out
def bones(D,TR,TL,belly=0,wave=0,ph=0):
    C,B,rho,st=sheet(D,belly,wave,ph);m={'RS':TR@Tr(C)@Matrix.Rotation(rho,4,'Z')@Tr(-C0),'LS':TL@Tr(B)@Tr(-B0)};qr,ql=TR.to_quaternion(),TL.to_quaternion()
    for i,(x,y,a,f) in enumerate(st):
        p=Vector((x,y,0));q=qr.slerp(ql,f)@Quaternion((0,0,1),a);m['S%d'%i]=Tr((TR@p).lerp(TL@p,f))@q.to_matrix().to_4x4()@Tr(-P0[i])
    return m,C,B
# ---- wound tie cord: a path round the closed roll and the outer stick
def woundpath():
    C,B,_,_=sheet(DC);A=[]
    for k in range(80):
        a=k/80*6.2832;q=(math.pi/2-a)%6.2832;r=R0+KS*(THW-q)+.045;A.append((C.x+r*math.cos(a),C.y+r*math.sin(a)));A.append((B.x+.092*math.cos(a),B.y+.092*math.sin(a)))
    A.sort();cr=lambda o,a,b:(a[0]-o[0])*(b[1]-o[1])-(a[1]-o[1])*(b[0]-o[0]);h=[]
    for S in(A,A[::-1]):
        H=[]
        for p in S:
            while len(H)>1 and cr(H[-2],H[-1],p)<=0:H.pop()
            H.append(p)
        h+=H[:-1]
    ce=(sum(p[0] for p in h)/len(h),sum(p[1] for p in h)/len(h));an=sorted(((math.atan2(p[1]-ce[1],p[0]-ce[0])%6.2832,math.hypot(p[0]-ce[0],p[1]-ce[1])) for p in h));a=np.array([q[0] for q in an]);r=np.array([q[1] for q in an]);hr=lambda t:float(np.interp(t%6.2832,np.r_[a-6.2832,a,a+6.2832],np.r_[r,r,r]))
    pts=[];AA=[];a0,a1=math.radians(200),math.radians(200+452)
    for k in range(241):
        t=lp(a0,a1,k/240);d=math.degrees(t)-200;z=.50+.52*math.exp(-(d/62)**2)-.052*max(0,d-70)/360+.012*math.sin(t*2);r1=hr(t)+.013;pts.append(Vector((ce[0]+r1*math.cos(t),ce[1]+r1*math.sin(t),z)));AA.append(t)
    return pts,AA,Vector((ce[0],ce[1],0)),hr
WP,WA,WC,HR=woundpath();cum=[0]
for a,b in zip(WP,WP[1:]):cum.append(cum[-1]+(b-a).length)
LW=cum[-1];wat=lambda l:(lambda i,k:(WP[i].lerp(WP[i+1],k),lp(WA[i],WA[i+1],k)))(*(lambda i:(i,(l-cum[i])/max(1e-9,cum[i+1]-cum[i])))(min(len(cum)-2,max(0,int(np.searchsorted(cum,l))-1))))
# ---- the game's own arms: torch hold pose from the rblx file, 0.7 thick (drawn .764 with its rounded mesh), 4.4 long
K=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)));Qm=lambda v:Tr(v[:3])@Quaternion((v[6],*v[3:6])).to_matrix().to_4x4();X2=Matrix(((1,0,0,0),(0,0,1,0),(0,-1,0,0),(0,0,0,1)))
hold=Tr((.05,-.01,.1))@Tr((-.379,.277,0));LAT=K@hold@Tr((-1.495,-1.014,-2.405))@K@Qm((.8461,0,.3186,.3171,.1891,.2215,.9026))@Tr((0,1.685,0));RAT=K@hold@Tr((1.505,-1.014,-2.405))@K@Qm((.8375,-.2447,.4574,.4448,.231,.0206,.8651))@Tr((0,1.685,0))
GRT=RAT@Tr((-1.219,-2.821,-.273))@X2@Qm((.817,-.6849,1.1754,-.2743,.0766,-.0865,.9547));UPH,SPH=float(os.environ.get('UP','.90')),float(os.environ.get('SPIN','-20'))
COREH=GRT@Tr((-.02,UPH,0))@Rot(SPH,'Y')@X2;CC,_,_,_=sheet(DC);MH0=COREH@Tr(-CC);RREL=MH0.inverted()@RAT
def split(M):return M@Vector((0,-2.2,0)),M.to_quaternion()
def armat(H,q):R=q.to_matrix().to_4x4();return Tr(H)@R@Tr((0,2.2,0))
def solved(g,S,ref,over=.33):
    Y=(S-g).normalized();X=Y.cross(Vector((0,0,1))).normalized();Z=X.cross(Y);b=None
    for k in range(4):
        a=k*math.pi/2;x=X*math.cos(a)+Z*math.sin(a);z=x.cross(Y);q=Matrix((x,Y,z)).transposed().to_quaternion();d=abs(q.dot(ref))
        if b is None or d>b[0]:b=(d,q if q.dot(ref)>0 else -q)
    return g-Y*over,b[1]
SR,SL=Vector((1.75,-1.35,-3.0)),Vector((-1.75,-1.35,-3.0));SX2=Vector((-2.1,.1,-3.6));GZ=-1.40
READY=Tr((.05,1.98,-.02))@Rot(-7,'X')@Rot(3,'Y')@Rot(10,'Z');OPEN=Tr((0,2.02,.10))@Rot(-9,'X')
def mix(A,B,k):
    a,b=A.to_quaternion(),B.to_quaternion()
    if a.dot(b)<0:b=-b
    return Tr(A.translation.lerp(B.translation,k))@a.slerp(b,k).to_matrix().to_4x4()
TO,TH,TC,TE=1.62,2.0,1.36,.75;T0S=.55
# key times (s), opening then closing
O=dict(raise_=(0,.34),tooth=.33,flick=.41,un=(.35,.68),grab=.68,squeeze=(.62,.78),pull=(.77,1.15));Cc=dict(pre=(0,.12),push=(.10,.52),wind=(.54,.92),tap=.94,down=(.94,1.30))
def state(t):
    # returns the keyed state at clip time t: opening 0..TO, open hold, closing
    o=t-T0S;c=o-TO-TH;s={}
    if c<0:
        k=seg(o,*O['raise_'],(.3,0,.25,1));up=seg(o,.0,.34,(.3,0,.25,1));s['M']=mix(MH0,READY,k);s['M']=Tr((0,0,.085*math.sin(math.pi*sm(o/.40))))@s['M']
        s['M']=Tr((0,0,-.035*math.sin(math.pi*sm((o-O['grab']+.03)/.16))))@s['M'];sq=sm((o-O['squeeze'][0])/.12)*(1-sm((o-O['squeeze'][1])/.10));s['M']=Tr((0,-.07*sq,-.03*sq))@s['M']@Rot(3*sq,'X')
        p=seg(o,*O['pull'],(.46,0,.58,.95));e=seg(o,.80,1.26,(.35,0,.2,1));s['M']=mix(s['M'],OPEN,e);q=o-O['pull'][1];s['D']=lp(DC,DO,p)+.020*damp(q,3.4,7);s['M']=Tr((0,.055*damp(q,1.7,5.5),.020*damp(q,2.1,6)))@s['M']@Rot(1.8*damp(q,1.9,5),'X')
        s['open']=p;s['belly']=.055*math.sin(math.pi*p)+.085*damp(q,2.6,5.2);s['wave']=.030*math.exp(-4*q) if q>0 else .030*p;s['ph']=o*3.2;s['w']=1-.27*seg(o,.335,.43,(.3,0,.8,.8))-.73*seg(o,.43,.70,(.15,.12,.7,.8));s['held']=o>.315 and o<.43;s['slide']=seg(o,.10,.36,(.4,0,.3,1));s['rel']=seg(o,.04,.36,(.4,0,.3,1));s['marks']=sm((q-.10)/.28)
    else:
        a=sm(c/.10)*(1-sm((c-.10)/.10));p=seg(c,*Cc['push'],(.5,0,.80,.82));q=c-Cc['push'][1];s['D']=lp(DO,DC,p)+.018*a;R2=Tr((.05,1.96,-.05))@Rot(-6,'X')@Rot(-3,'Y')@Rot(10,'Z');s['M']=mix(OPEN,R2,seg(c,.08,.60,(.4,0,.3,1)));s['M']=Tr((0,.05*a+.03*damp(q,2.6,8),-.045*damp(q,2.4,8)))@s['M']@Rot(-2.2*damp(q,2.2,7),'X')
        tp=c-Cc['tap'];s['M']=Tr((.02*damp(tp,3,9),.05*damp(tp,2.6,9),0))@s['M'];k=seg(c,*Cc['down'],(.45,0,.3,1));ov=.03*damp(c-1.24,1.9,6);s['M']=Tr((0,0,-ov+.05*math.sin(math.pi*sm((c-.90)/.38))))@mix(s['M'],MH0,k)
        s['open']=1-p;s['belly']=-.02*a+.07*math.sin(math.pi*p);s['wave']=.022*(1-p)*p*4;s['ph']=-c*3;s['w']=seg(c,*Cc['wind'],(.35,0,.6,.9));s['slide']=1-seg(c,.96,1.26,(.4,0,.3,1));s['rel']=1-seg(c,.94,1.26,(.4,0,.3,1));s['marks']=1-sm((c-.0)/.12)
    br=math.sin(t*1.9);s['M']=Tr((.004*math.sin(t*1.1),0,.007*br))@s['M']@Rot(.25*math.sin(t*1.3),'Y');s['belly']+=.007*math.sin(t*2.1)*s['open'];s['wave']+=.004*s['open'];s['ph']+=t*.35;return s,o,c
def hermite(keys,t):
    # smooth path through (time, point) keys, stops only at the ends
    if t<=keys[0][0]:return keys[0][1].copy()
    if t>=keys[-1][0]:return keys[-1][1].copy()
    i=max(j for j in range(len(keys)-1) if keys[j][0]<=t);t0,p0=keys[i][:2];t1,p1=keys[i+1][:2];h=t1-t0;x=(t-t0)/h
    def tan(j):
        if j in(0,len(keys)-1) or (len(keys[j])>2 and keys[j][2]):return Vector((0,0,0))
        return (keys[j+1][1]-keys[j-1][1])/(keys[j+1][0]-keys[j-1][0])
    m0,m1=tan(i)*h,tan(i+1)*h;return p0*(2*x**3-3*x*x+1)+m0*(x**3-2*x*x+x)+p1*(3*x*x-2*x**3)+m1*(x**3-x*x)
def simulate(fps=60,sub=6):
    dt=1/(fps*sub);tot=T0S+TO+TH+TC+TE;n=int(round(tot*fps));REST=TLEN/NT;TA=thong_rest(Vector((0,0,0)));spr=[[0,0],[0,0]];pg=[None,None];pv=[Vector(),Vector()];X=None;OUTF=[];LH0,LQ0=split(LAT);AR=thong_rest(Vector((-.088,-.028,0)))
    for fr in range(-40,n+1):
        for ss in range(sub):
            t=max(0,(fr+(ss+1)/sub)/fps) if fr>=0 else 0;s,o,c=state(t);M,D=s['M'],s['D'];op=s['open']
            gx=[M@Vector((D/2,0,GZ)),M@Vector((-D/2,0,GZ))];ax=M.to_3x3()@Vector((1,0,0))
            for i in(0,1):
                v=(gx[i]-pg[i])/dt if pg[i] is not None and fr>-39 else Vector();ac=max(-60,min(60,(v-pv[i]).dot(ax)/dt)) if fr>-38 else 0;pg[i],pv[i]=gx[i].copy(),v;w0=24 if i==0 else 21;spr[i][1]+=(-w0*w0*spr[i][0]-2*.34*w0*spr[i][1]-ac*1.05)*dt;spr[i][0]+=spr[i][1]*dt
            lim=lambda a,sg:max(-.10,min(.045,a*sg))*sg*sm(op*4);aR,aL=lim(spr[0][0],1),lim(spr[1][0],-1);piv=lambda x:Vector((x,0,GZ))
            TR=Tr(piv(D/2))@Matrix.Rotation(aR,4,'Y')@Tr(-piv(D/2));TL=Tr(piv(-D/2))@Matrix.Rotation(aL,4,'Y')@Tr(-piv(-D/2))
            # tie cord
            LSM=M@TL@Tr(Vector((-D/2,sheet_by(D),0)));anc=LSM@Vector((-.088+STK[0],-.028+STK[1],TOPZ-.16));w=s['w'];sp=lp(REST,LW/NC,sm(w*1.25));lens=[sp if i<NC else REST for i in range(NT)]
            if X is None:X=[anc+Vector((0,0,-.03*i)) for i in range(NT+1)];Y=[p.copy() for p in X]
            pin={0:anc};fa=None
            HP=None
            if s.get('held'):
                hq=hermite([(.02,LH0),(.325,READY@Vector((-.17,-.36,.33))),(.43,READY@Vector((-.92,-.30,.10))),(.57,READY@Vector((-.84,-.16,-.80)))],o);HP=hq+(SX2-hq).normalized()*.10+Vector((.12,0,.10))
            if w>.002:
                for i in range(1,NC+1):
                    if i/NC<=w+1e-6:pin[i]=M@TL@wat(i/NC*LW)[0]
                k=max(q for q in pin if q<=NC);bp,ang=wat(max(k/NC,w)*LW);fa=(k,ang)
            g=Vector((0,0,-46*dt*dt))
            if s.get('held') and HP is not None:
                j=max(0,min(1,(o-.315)/.03));pin[NT-3]=X[NT-3].lerp(HP,max(.12,j))
            for i in range(NT+1):
                if i in pin:Y[i]=X[i];X[i]=pin[i].copy();continue
                v=(X[i]-Y[i])*(1-(7 if w>.02 else 13)*dt);vm=7.5*dt;v=v*(vm/v.length) if v.length>vm else v;Y[i]=X[i].copy();X[i]=X[i]+v+g
            whirl=max(0,min(1,w*6))*max(0,min(1,(1-w)*9)) if w>0 else 0
            if fa and whirl>0 and not s.get('held'):
                p=X[fa[0]].copy();R=M.to_3x3()
                for i in range(fa[0]+1,NT+1):
                    a=fa[1]+.05*(i-fa[0]);d=(R@Vector((-math.sin(a),math.cos(a),0))+Vector((0,0,-.35))).normalized();rad=R@Vector((math.cos(a),math.sin(a),0))*.10;p=p+(d+rad).normalized()*lens[i-1];nw=X[i].lerp(p,.5*whirl);Y[i]+=(nw-X[i])*.72;X[i]=nw
            iM=(M@TL).inverted();MT=M@TL
            for it in range(14):
                for i in range(NT):
                    a,b=X[i],X[i+1];d=b-a;l=d.length or 1e-6;e=d*((l-lens[i])/l);pa,pb=i in pin,i+1 in pin
                    if pa and pb:continue
                    if pa:X[i+1]=b-e
                    elif pb:X[i]=a+e
                    else:X[i]=a+e*.42;X[i+1]=b-e*.58
                if it%3==2:
                    for i in range(1,NT+1):
                        if i in pin:continue
                        p=iM@X[i]
                        if op<.05 and w>.03:
                            q=p-WC;q.z=0;r=HR(math.atan2(q.y,q.x))+.018+(.022 if i>=NT-4 else 0)
                            if q.length<r:q=q.normalized()*r;nw=MT@Vector((WC.x+q.x,WC.y+q.y,p.z));Y[i]+=(nw-X[i])*.97;X[i]=nw
                        else:
                            q=Vector((p.x+D/2-STK[0],p.y-sheet_by(D)-STK[1],0));r=.100+(.02 if i>=NT-4 else 0)
                            if q.length<r or q.x>-.02:q=Vector((min(q.x,-.03),q.y-.004,0));q=q.normalized()*max(r,q.length);nw=MT@Vector((-D/2+STK[0]+q.x,sheet_by(D)+STK[1]+q.y,p.z));Y[i]+=(nw-X[i])*.97;X[i]=nw
        if fr<0:continue
        m,C,B=bones(D,TR,TL,s['belly'],s['wave'],s['ph']);bm={k:M@v for k,v in m.items()};q=(M@TL).to_quaternion();dp=q@Vector((0,0,-1))
        for i in range(NT+1):
            d=(X[min(NT,i+1)]-X[max(0,i-1)]).normalized();q=dp.rotation_difference(d)@q;dp=d;bm['T%d'%i]=Tr(X[i])@q.to_matrix().to_4x4()@Tr(-T0R[i])
        # arms
        gz=lp(-UPH,GZ,s['slide']);off=lp(.27,.13,sm(op));RST=M@TR;gR=RST@Vector((D/2+off,C.y,gz));rh,rq=split(M@RREL);sh,sq=solved(gR,SR,rq);k=s['rel'];RH=armat(rh.lerp(sh,k),rq.slerp(sq,k))
        LST=M@TL;gL=LST@Vector((-D/2-off,B.y,GZ));th,tq=solved(gL,SL,LQ0);tooth=lambda x,y,z:M@Vector((x,y,z));Hp=lambda p:p.copy()
        if c<0:
            keys=[(.02,LH0),(.325,Hp(READY@Vector((-.17,-.36,.33)))),(.43,Hp(READY@Vector((-.92,-.30,.10)))),(.57,Hp(READY@Vector((-.84,-.16,-.80)))),(O['grab'],th)]
            if o>=O['grab']:LHp,LQp=th,tq
            else:LHp=hermite(keys,o);k=seg(o,.02,.26);sh2=SL.lerp(SX2,sm((o-.02)/.22)*(1-sm((o-.42)/.24)));LQp=LQ0.slerp(solved(LHp,sh2,LQ0,0)[1],k)
        else:
            w1=Cc['wind'][0];keys=[(w1,th),(w1+.12,Hp(tooth(-.78,-.18,-.35))),(w1+.25,Hp(tooth(-.62,-.22,.30))),(Cc['tap'],Hp(tooth(-.26,-.20,.32))),(Cc['tap']+.10,Hp(R2T@Vector((-.60,-.26,.05)))),(1.30,LH0)]
            if c<=w1:LHp,LQp=th,tq
            else:LHp=hermite(keys,c);k=seg(c,1.0,1.30);sh2=SL.lerp(SX2,sm((c-w1)/.22));LQp=solved(LHp,sh2,LQ0,0)[1].slerp(LQ0,k)
        LHm=armat(LHp,LQp);OUTF.append((bm,RH,LHm,s['marks'],s))
    return OUTF
R2T=Tr((.05,1.96,-.05))@Rot(-6,'X')@Rot(10,'Z');STK=(0,0);_c={}
def sheet_by(D):
    k=round(D,3)
    if k not in _c:_c[k]=sheet(D)[1].y
    return _c[k]
T0R=None
def setup():
    global T0R,STK
    M,SP,T0=build_mesh();T0R=T0;p=onpath(SP[-1],TOPZ-.16);STK=(p.x+SX,p.y-B0.y);return M,SP,T0
def main():
    sc=start();M,SP,T0=setup();o=M.build('Open','Open');me=o.data
    if mode=='bake':bake(sc,o,M.nt,'Open',[(0,0,760,846,.45),(0,850,760,1022,.42)]);return
    n=len(me.vertices);V=np.empty(n*3,np.float32);me.vertices.foreach_get('co',V);V=V.reshape(-1,3);pi=np.empty(n,np.int32);me.attributes['part'].data.foreach_get('value',pi);WT=weights(V,[M.names[i] for i in pi],T0);V1=np.c_[V,np.ones(n)]
    F=simulate();print('frames',len(F));sk=skin();arms=[]
    for k in(0,1):
        bpy.ops.mesh.primitive_cube_add(size=1);a=bpy.context.object;a.scale=(.764,4.4,.764);bpy.ops.object.transform_apply(scale=True);b=a.modifiers.new('b','BEVEL');b.width=.05;b.segments=4;a.data.materials.append(sk);arms.append(a)
        for p in a.data.polygons:p.use_smooth=True
    nt=M.nt;b=nt.nodes['Principled BSDF'];l=b.inputs['Base Color'].links[0];src=l.from_socket;i2=nt.nodes.new('ShaderNodeTexImage');i2.image=bpy.data.images.load(W+'OpenMarks.png');mx=nt.nodes.new('ShaderNodeMix');mx.data_type='RGBA';nt.links.new(src,mx.inputs[6]);nt.links.new(i2.outputs[0],mx.inputs[7]);nt.links.new(mx.outputs[2],b.inputs['Base Color']);mx.inputs[0].default_value=0
    def put(i):
        bm,R,L,mk,s=F[i];A=np.array([[list(r) for r in bm[k]] for k in BN]);v=np.einsum('vb,bij,vj->vi',WT,A[:,:3,:],V1,optimize=True);me.vertices.foreach_set('co',v.astype(np.float32).ravel());me.update();o.matrix_world=Matrix();arms[0].matrix_world=R;arms[1].matrix_world=L;mx.inputs[0].default_value=mk
    cam,cd=camera(sc);cam.rotation_euler=(math.radians(90),0,0);cd.sensor_fit='VERTICAL';cd.angle=math.radians(70);cd.clip_start=.01;sc.render.film_transparent=True;RW=int(os.environ.get('RW','1168'));sc.render.resolution_x,sc.render.resolution_y=RW,int(RW*720/1558)//2*2;bg=sc.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(.62,.74,.9,1);bg.inputs[1].default_value=.75
    su=bpy.data.lights.new('s','SUN');su.energy=2.4;su.angle=.03;su.color=(1,.9,.74);x=bpy.data.objects.new('s',su);sc.collection.objects.link(x);x.rotation_euler=Vector((.45,.75,-.7)).to_track_quat('-Z','Y').to_euler();sc.render.use_persistent_data=True;sc.cycles.max_bounces=3;d=W+os.environ.get('OUT','fr')+'/';os.makedirs(d,exist_ok=True)
    ids=eval(os.environ.get('IDS','range(0,len(F),1)'),{'F':F,'range':range,'len':len})
    import time
    for i in ids:
        i=min(i,len(F)-1);t0=time.time();put(i);sc.render.filepath=d+'%04d.png'%i;bpy.ops.render.render(write_still=True)
    print('last frame s',round(time.time()-t0,2))
if __name__=='__main__':main()
