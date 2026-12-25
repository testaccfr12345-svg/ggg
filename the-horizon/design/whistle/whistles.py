# three whistles: python whistles.py <work dir> build|studio|hand A|B|C   (A horn, B carved wood whistle, C reed pipes)
import os,sys;HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE);sys.dont_write_bytecode=True
_t=open(HERE+'/whistle.py').read();exec(_t[:_t.index('BANDS=')]);exec(_t[_t.index('def cordm('):_t.index('def build():')]);exec(_t[_t.index('def light('):_t.index("if mode=='build':")])
import numpy as np;KIND=sys.argv[3];NM={'A':'Horn','B':'Carved','C':'Pipes','D':'WhistleWood','E':'WhistleBone'}[KIND]+('NC' if os.environ.get('NC') else '');V3=Vector
def vec(s,*a):n=s.nd('CombineXYZ');[s.put(n.inputs[i],v) for i,v in enumerate(a)];return n.outputs[0]
def nov(s,v,sc,d=4,ds=0.):n=s.nd('TexNoise');s.put(n.inputs['Vector'],v);n.inputs['Scale'].default_value=sc;n.inputs['Detail'].default_value=d;n.inputs['Distortion'].default_value=ds;return n.outputs[0]
def aux(s,off=0.,k=1.,rr=.25):
    u=s.nd('UVMap',uv_map='aux');q=s.nd('SeparateXYZ');s.put(q.inputs[0],u.outputs[0]);a=s.ma('MULTIPLY',q.outputs[0],2*pi);L=q.outputs[1];return q.outputs[0],L,vec(s,s.ma('MULTIPLY',s.ma('COSINE',a),rr),s.ma('MULTIPLY',s.ma('SINE',a),rr),s.ma('MULTIPLY',L,k))
def frames(path):
    pa=None;R=[];m=len(path)
    for k,p in enumerate(path):
        d=(path[min(k+1,m-1)]-path[max(k-1,0)]).normalized();a=(pa-d*pa.dot(d)).normalized() if pa else V3((0,1,0));pa=a;R.append((p,a,d.cross(a),d))
    return R
def rings(name,R,n,mats=None):
    v=[];f=[];u=[];mi=[]
    for p,a,b,r,L,e in R:v+=[p+(a*math.cos(i/n*2*pi)+b*math.sin(i/n*2*pi))*(r(i/n*2*pi) if callable(r) else r) for i in range(n)]
    for k in range(len(R)-1):
        for i in range(n):f.append((k*n+i,k*n+(i+1)%n,(k+1)*n+(i+1)%n,(k+1)*n+i));u.append([(i/n,R[k][4]),((i+1)/n,R[k][4]),((i+1)/n,R[k+1][4]),(i/n,R[k+1][4])]);mi.append(R[k+1][5])
    for e in(0,len(R)-1):f.append(tuple(e*n+i for i in range(n)));u.append([(0,R[e][4])]*n);mi.append(R[e][5])
    o=mesh(name,v,f,u)
    for m in mats or []:o.data.materials.append(m)
    if mats:
        for p,q in zip(o.data.polygons,mi):p.material_index=q
    return o
def leather():return cordm('Cord',lin(110,72,42),lin(150,104,64))[1]
def strand(name,pts,r,m,n=7,closed=False):o=tube(name,pts,r,n,closed);o.data.materials.append(m);return o
def coil(name,at,t0,turns,r,m,K=14,pitch=1.93):
    pts=[]
    for i in range(turns*K+1):
        q=i/K*2*pi;p,a,b,d,R=at(t0+i/K*r*pitch);x=a*math.cos(q)+b*math.sin(q);pts.append(p+x*((R(q) if callable(R) else R)+r*.72))
    c0,c1=at(t0)[0],at(t0+turns*r*pitch)[0];pts=[pts[0]+(c0-pts[0])*.35]+pts+[pts[-1]+(c1-pts[-1])*.35];return strand(name,pts,r,m)
def bead(lo,m=None,s=1.,c=((112,40,24),(168,74,44))):
    if m is None:R=N('Bead');f=R.no(16,(1,1,1.5));m=R.done(R.mix(R.step(f,.35,.7),lin(*c[0]),lin(*c[1])),f,.6)
    o=lathe('bead',[-1,-.8,-.35,.35,.8,1],lambda t,q:lo+V3((math.cos(q),math.sin(q),0))*(.018+.022*math.sqrt(max(0,1-t*t*.86)))*s+V3((0,0,t*.034*s)),10);o.data.materials.append(m);return o
def feather(lo,FL=.30,BX=.55,BY=.83,s=1.):
    n=12;v=[];f=[];u=[]
    def fe(t,w):b=.052*s*math.sin(pi*min(1,t*1.02)**.62)**.8*(1 if w>0 else .72) if t<1 else .004;h=b*w+.045*t*t;g=.020*math.sin(t*2.6)+.012*abs(w);return lo+V3((g*BX-h*BY,h*BX+g*BY,-.030-FL*t-.030*abs(w)*(1-t*.2)))
    for i in range(n+1):
        t=.10+.90*i/n;v+=[fe(t,-1),fe(t,0)-V3((BX,BY,0))*.004,fe(t,1)]
        if i in(4,7,9):v[-1 if i!=7 else -3]=fe(t-.03,(1 if i!=7 else -1)*.62)
    for i in range(n):
        for j in(0,1):f.append((i*3+j,i*3+j+1,i*3+j+4,i*3+j+3));u.append([(j*.5,i/n),(j*.5+.5,i/n),(j*.5+.5,(i+1)/n),(j*.5,(i+1)/n)])
    m=len(v);v+=[p+V3((BX,BY,0))*.0045 for p in v];ft=mesh('feather',v,f+[tuple(q+m for q in p)[::-1] for p in f],u+[p[::-1] for p in u]);bm=bmesh.new();bm.from_mesh(ft.data)
    for q in bm.faces:
        if (q.normal.x*BX+q.normal.y*BY>0)!=(q.verts[0].index>=m):q.normal_flip()
    bm.to_mesh(ft.data);bm.free();M=N('Feather');a,L,_=aux(M);sd=M.ma('ABSOLUTE',M.ma('SUBTRACT',a,.5));bar=M.ma('PINGPONG',M.ma('ADD',M.ma('MULTIPLY',M.ma('ADD',L,M.ma('MULTIPLY',sd,.22)),5.2),M.ma('MULTIPLY',M.no(20),.35)),.5)
    c=M.mix(M.step(bar,.20,.27),lin(74,46,28),lin(206,184,146));c=M.mix(M.step(L,.80,.90),c,lin(46,28,18));k=M.ma('PINGPONG',M.ma('MULTIPLY',M.ma('SUBTRACT',L,M.ma('MULTIPLY',sd,.30)),34.),.5);c=M.mix(M.ma('MULTIPLY',M.step(k,.30,.0),.35),c,lin(40,26,18));c=M.mix(M.step(sd,.045,.02),c,lin(222,206,172));ft.data.materials.append(M.done(c,k,.8,.5,.004,.0005))
    qs=[fe(t,0) for t in(0,.12,.3,.55,.8)];qs[0]=lo+V3((0,0,.01));G=N('Quill');return[ft,strand('quill',qs,[.0085,.0075,.006,.0045,.002],G.done(lin(214,196,160),G.no(20),.5),5)]
def hang(J,side,CM,drop=.25,f=True,FL=.30,s=1.,tail=0):
    # cord end: knot at J, a loop that falls down, bead and feather
    X=lambda px,o,dz:J+side*o+V3((0,0,1)).cross(side)*px+V3((0,0,dz));lp=[]
    for i in range(24):q=i/24*2*pi;d=(1-math.cos(q))/2;lp.append(X(.055*math.sin(q)*(.6+.4*d),.012+.03*(1-(1-d)**3),-drop*d))
    lo=lp[12]+V3((0,0,-.022));return[strand('loop',lp,.0125,CM,6,True),strand('knot',[X(.032*math.sin(t*2*pi),.006+.020*math.cos(t*2*pi),(t-1)*.028) for t in(i/9 for i in range(19))],.0145,CM,6),bead(lo,None,s)]+(feather(lo,FL,.55,.83,s) if f else [])
def horn():
    m=30;p=V3((0,0,0));path=[];A=math.radians;LN=1.62
    for i in range(m+1):
        t=i/m;path.append(p.copy());g=A(-4)+A(98)*ss(t,.05,1.05)+A(14)*t;p=p+V3((math.cos(g),.05*math.cos(t*4),math.sin(g)))*LN/m
    c=path[m//2+2].copy();path=[q-c for q in path];F=frames(path);rad=lambda t:.047+.172*t**1.55+.020*ss(t,.93,1.)-.010*ss(t,.0,.10)*(1-t)
    rz=lambda t:rad(t)*(1+.018*math.sin(t*95)*ss(t,.60,.72)*(1-ss(t,.90,.96)))
    R=[]
    for i in range(m+1):
        t=i/m
        if t<.05:continue
        R.append((F[i][0],F[i][1],F[i][2],rz(t),t,0))
    e=F[m];R.append((e[0]+e[3]*.012,e[1],e[2],rad(1)-.012,1.0,0));R.append((e[0]+e[3]*.004,e[1],e[2],rad(1)-.032,.985,1))
    for i in range(m-1,m-13,-2):R.append((F[i][0],F[i][1],F[i][2],max(.02,rad(i/m)-.036),i/m,1))
    B=N('Horn');a,L,v=aux(B,k=.10,rr=.55);st=nov(B,v,9,5,.3);fi=nov(B,v,34,3);wr=nov(B,v,3,3);x=B.ma('ADD',L,B.ma('MULTIPLY',B.ma('SUBTRACT',st,.5),.42));c=B.mix(B.step(x,.10,.42),lin(38,27,21),lin(112,76,45));c=B.mix(B.step(x,.38,.80),c,lin(196,160,110));c=B.mix(B.ma('MULTIPLY',B.step(fi,.52,.70),.50),c,lin(70,46,28));c=B.mix(B.ma('MULTIPLY',B.step(L,.955,.99),.75),c,lin(88,58,34))
    g=None;wb=B.ma('ADD',L,B.ma('MULTIPLY',B.ma('SUBTRACT',nov(B,v,5),.5),.010));tri=B.ma('SUBTRACT',B.ma('PINGPONG',B.ma('MULTIPLY',a,11.),.5),.25)
    for l in [B.ma('ABSOLUTE',B.ma('SUBTRACT',wb,q)) for q in(.690,.702,.815,.827)]+[B.ma('MULTIPLY',B.ma('ABSOLUTE',B.ma('SUBTRACT',B.ma('SUBTRACT',wb,.7585),B.ma('MULTIPLY',tri,.135))),.70)]:k=B.ma('SUBTRACT',1.,B.step(l,.0016,.0046));g=k if g is None else B.ma('MAXIMUM',g,k)
    c=B.mix(B.ma('MULTIPLY',g,.95),c,lin(40,22,14));hm=B.done(c,B.ma('SUBTRACT',B.ma('ADD',B.ma('MULTIPLY',st,.35),B.ma('MULTIPLY',fi,.15)),B.ma('MULTIPLY',g,1.2)),B.ma('ADD',.34,B.ma('MULTIPLY',st,.25)),.8,.012,.006)
    I=N('Inner');im=I.done(lin(66,42,26),I.no(14),.85);o=rings('Horn',R,26,[hm,im])
    P=N('Tip');f=P.no(16,(1,1,.5));pm=P.done(P.mix(P.step(f,.35,.7),lin(196,168,122),lin(230,212,174)),f,.5);q=[(F[0][0]-F[0][3]*(.03-.022*k),)+F[0][1:] for k in range(6)];mp=[]
    for k,(p_,a_,b_,d_) in enumerate(q[:6]):mp.append((p_,a_,b_,[.060,.066,.062,.054,.052,.052][k],k*.02,0))
    mp=[(q[0][0]+q[0][3]*.05,q[0][1],q[0][2],.016,.0,1),(q[0][0]+q[0][3]*.012,q[0][1],q[0][2],.040,.0,1),(q[0][0]-q[0][3]*.002,q[0][1],q[0][2],.052,.0,0)]+mp+[(F[2][0],F[2][1],F[2][2],.051,.12,0),(F[3][0],F[3][1],F[3][2],.053,.14,0),(F[3][0]+F[3][3]*.004,F[3][1],F[3][2],.040,.14,0)];o2=rings('mouth',mp,16,[pm,im])
    CM=leather();def_=None
    def at(s):x=min(m-1e-4,max(0,s/LN*m));i=int(x);k=x-i;l=lambda j:F[i][j].lerp(F[i+1][j],k);return l(0),l(1).normalized(),l(2).normalized(),l(3).normalized(),rad(x/m)
    w1=coil('w1',at,.30,4,.0165,CM);w2=coil('w2',at,LN*.865,3,.0175,CM,18);p1,a1,b1,d1,r1=at(.36);p2,a2,b2,d2,r2=at(LN*.89);dn=V3((.10,-.10,-1)).normalized();j1=p1+(dn-d1*dn.dot(d1)).normalized()*(r1+.036);j2=p2+(V3((.6,-.7,-.5))-d2*V3((.6,-.7,-.5)).dot(d2)).normalized()*(r2+.036);j3=p2+(V3((1,.10,0))-d2*V3((1,.10,0)).dot(d2)).normalized()*(r2+.030)
    st_=[j1.lerp(j3,t)+V3((.10*math.sin(t*pi),-.02*math.sin(t*pi),-.36*4*t*(1-t))) for t in(i/20 for i in range(21))];return[o,o2,w1,w2,strand('strap',st_,.0150,CM)]+hang(j2+V3((.0,0,.0)),V3((.5,-.86,0)).normalized(),CM,.20,True,.27)
def carved():
    W_=N('Wood');q=W_.nd('SeparateXYZ');W_.put(q.inputs[0],W_.p);x,y,z=q.outputs;gr=W_.no(7,(.45,3,3),5,.6);f2=W_.no(30,(.25,2,2),3);c=W_.mix(W_.step(gr,.30,.68),lin(112,72,40),lin(182,130,80));c=W_.mix(W_.ma('MULTIPLY',W_.step(f2,.52,.70),.55),c,lin(74,44,24))
    r=W_.ma('SQRT',W_.ma('ADD',W_.ma('POWER',x,2.),W_.ma('POWER',z,2.)));an=W_.ma('ARCTAN2',z,x);sd=W_.step(W_.ma('ABSOLUTE',y),.112,.118);g=None;tri=W_.ma('PINGPONG',W_.ma('ADD',an,10.),pi/8);ls=[W_.ma('ABSOLUTE',W_.ma('SUBTRACT',r,k)) for k in(.045,.092,.215)]+[W_.ma('MULTIPLY',W_.ma('ABSOLUTE',W_.ma('SUBTRACT',r,W_.ma('ADD',.112,W_.ma('MULTIPLY',tri,.205)))),.62)]
    for l in ls:k=W_.ma('SUBTRACT',1.,W_.step(l,.0030,.0085));g=k if g is None else W_.ma('MAXIMUM',g,k)
    g=W_.ma('MULTIPLY',g,W_.ma('MULTIPLY',sd,W_.step(r,.262,.250)));c=W_.mix(W_.ma('MULTIPLY',g,.93),c,lin(38,21,12));edge=W_.step(x,-.60,-.70);c=W_.mix(W_.ma('MULTIPLY',edge,.55),c,lin(66,40,24));wm=W_.done(c,W_.ma('SUBTRACT',W_.ma('ADD',W_.ma('MULTIPLY',gr,.40),W_.ma('MULTIPLY',f2,.22)),W_.ma('MULTIPLY',g,1.3)),W_.ma('ADD',.52,W_.ma('MULTIPLY',gr,.25)),.9,.013,.012)
    I=N('Inner');im=I.done(I.mix(I.no(12),lin(40,24,14),lin(74,46,28)),I.no(12),.9);n=30;nz=lambda q,h:1+.018*NO.noise(V3((math.cos(q)*2,math.sin(q)*2,h*3)))
    o=mesh('Carved',[V3((math.cos(i/n*2*pi)*.262*nz(i/n*2*pi,h),h,math.sin(i/n*2*pi)*.262*nz(i/n*2*pi,h))) for h in(-.135,.135) for i in range(n)],[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+[tuple(range(n)),tuple(range(n,2*n))])
    top=.258;b=mesh('bar',[V3((X,Y*s,Z)) for X,s,Z0 in((-.72,.100,.115),(-.40,.118,.095),(0,.122,.02)) for Y,Z in((-1,Z0),(1,Z0),(1,top-(.012 if X<-.5 else 0)),(-1,top-(.012 if X<-.5 else 0)))],[(0,1,2,3),(8,9,10,11)]+[(k*4+i,k*4+(i+1)%4,k*4+4+(i+1)%4,k*4+4+i) for k in(0,1) for i in range(4)])
    for t in(o,b):t.data.materials.append(wm);t.data.materials.append(im)
    cut(o,b,'UNION')
    m=o.modifiers.new('bv','BEVEL');m.width=.020;m.segments=3;m.limit_method='ANGLE';m.angle_limit=math.radians(38);bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier='bv')
    def dk(c,i=1):
        c.data.materials.append(wm);c.data.materials.append(im)
        for p in c.data.polygons:p.material_index=i
        return c
    cut(o,dk(mesh('cav',[V3((math.cos(i/20*2*pi)*.195,h,math.sin(i/20*2*pi)*.195)) for h in(-.085,.085) for i in range(20)],[(i,(i+1)%20,20+(i+1)%20,20+i) for i in range(20)]+[tuple(range(20)),tuple(range(20,40))])))
    cut(o,dk(prism('slot',[(-.080,.40),(.080,.40),(.080,.10),(-.080,.10)],-.235,-.120)));w=prism('ramp',[(0,0),(0,1),(0,2)],0,1);bpy.data.objects.remove(w)
    rp=mesh('ramp',[V3((X,Y,Z)) for Y in(-.080,.080) for X,Z in((-.13,.165),(.045,.300),(-.13,.300))],[(0,1,2),(3,4,5),(0,1,4,3),(1,2,5,4),(2,0,3,5)]);cut(o,dk(rp,0));cut(o,dk(mesh('mouth',[V3((X,Y,Z)) for X in(-.80,-.42) for Y,Z in((-.062,.168),(.062,.168),(.062,.212),(-.062,.212))],[(0,1,2,3),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)])))
    CM=leather();bx=lambda s:(V3((-.50+s,0,(top-.012+.10)/2+.0)),V3((0,1,0)),V3((0,0,1)),V3((1,0,0)),lambda q:min(.112/max(1e-3,abs(math.cos(q))),.082/max(1e-3,abs(math.sin(q))))*.955);w1=coil('w1',bx,0,3,.0155,CM,20)
    return[o,w1]+hang(V3((-.475,-.128,.085)),V3((0,-1,0)),CM,.22,True,.28,1.)
def plain():
    # a normal whistle: round chamber, straight mouthpiece, ring and neck cord
    bn=KIND=='E';K1,K2,K3=((lin(196,168,122),lin(231,213,176),lin(120,88,54)) if bn else (lin(104,66,37),lin(166,116,70),lin(62,37,21)))
    M=N('Body');q=M.nd('SeparateXYZ');M.put(q.inputs[0],M.p);x,y,z=q.outputs;gr=M.no(6,(.40,3,3),5,.5);f2=M.no(28,(.22,2,2),3);c=M.mix(M.step(gr,.30,.70),K1,K2);c=M.mix(M.ma('MULTIPLY',M.step(f2,.54,.70),.42),c,K3);r=M.ma('SQRT',M.ma('ADD',M.ma('POWER',x,2.),M.ma('POWER',z,2.)));sd=M.step(M.ma('ABSOLUTE',y),.122,.130);g=M.ma('MULTIPLY',M.ma('SUBTRACT',1.,M.step(M.ma('ABSOLUTE',M.ma('SUBTRACT',r,.196)),.0035,.0095)),sd)
    c=M.mix(M.ma('MULTIPLY',g,.85),c,lin(60,38,22) if bn else lin(36,20,12));c=M.mix(M.ma('MULTIPLY',M.step(x,-.50,-.64),.45),c,K3);wm=M.done(c,M.ma('SUBTRACT',M.ma('ADD',M.ma('MULTIPLY',gr,.22),M.ma('MULTIPLY',f2,.14)),M.ma('MULTIPLY',g,1.2)),M.ma('ADD',.40 if bn else .48,M.ma('MULTIPLY',gr,.22)),.8,.011,.012)
    I=N('Inner');im=I.done(I.mix(I.no(12),lin(40,24,14),lin(74,46,28)),I.no(12),.9);n=40;R0=.255;H=.145;top=R0-.004
    def dk(c,i=1):
        c.data.materials.append(wm);c.data.materials.append(im)
        for p in c.data.polygons:p.material_index=i
        return c
    cyl=lambda nm,r_,h,k:mesh(nm,[V3((math.cos(i/k*2*pi)*r_,Y,math.sin(i/k*2*pi)*r_)) for Y in(-h,h) for i in range(k)],[(i,(i+1)%k,k+(i+1)%k,k+i) for i in range(k)]+[tuple(range(k)),tuple(range(k,2*k))]);o=dk(cyl('Whistle',R0,H,n),0)
    b=dk(mesh('bar',[V3((X,Y*w,Z)) for X,w,Z0,Z1 in((-.66,.112,.120,top-.020),(-.36,.128,.088,top-.003),(0,.1435,.030,top)) for Y,Z in((-1,Z0),(1,Z0),(1,Z1),(-1,Z1))],[(0,1,2,3),(8,9,10,11)]+[(k*4+i,k*4+(i+1)%4,k*4+4+(i+1)%4,k*4+4+i) for k in(0,1) for i in range(4)]),0);cut(o,b,'UNION')
    m=o.modifiers.new('bv','BEVEL');m.width=.030;m.segments=4;m.limit_method='ANGLE';m.angle_limit=math.radians(40);bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier='bv')
    cut(o,dk(cyl('cav',.190,.092,24)));cut(o,dk(prism('slot',[(-.086,.40),(.086,.40),(.086,.10),(-.086,.10)],-.205,-.095)))
    cut(o,dk(mesh('ramp',[V3((X,Y,Z)) for Y in(-.086,.086) for X,Z in((-.105,.160),(.070,.295),(-.105,.295))],[(0,1,2),(3,4,5),(0,1,4,3),(1,2,5,4),(2,0,3,5)]),0));cut(o,dk(mesh('mouth',[V3((X,Y,Z)) for X in(-.80,-.40) for Y,Z in((-.070,.172),(.070,.172),(.070,.206),(-.070,.206))],[(0,1,2,3),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)])))
    an=math.radians(-52);d=V3((math.cos(an),0,math.sin(an)));c0=d*(R0+.034);e=V3((0,0,1));rg=strand('ring',[c0+d*(math.cos(i/18*2*pi)*.056)+V3((0,0,1)).cross(d).cross(d)*0+V3((-d.z,0,d.x))*(math.sin(i/18*2*pi)*.056) for i in range(18)],.0185,wm,9,True)
    CM=leather();P0=c0+d*.034;lp=[]
    for i in range(34):q=i/34*2*pi;t=(1-math.cos(q))/2;lp.append(P0+V3((.012*math.sin(t*3)+.02*t,(.020+.105*math.sin(t*pi)**.8*(1-.35*t))*math.sin(q) if 0<i<34 else 0,.018-.50*t)))
    lo=lp[17]
    if os.environ.get('NC'):return[o,rg]
    return[o,rg,strand('cord',lp,.0135,CM,7,True),strand('knot',[lo+V3((.024*math.cos(t*2*pi),.024*math.sin(t*2*pi),.030-(t*.026))) for t in(i/9 for i in range(24))],.0125,CM,6)]
def pipes():
    LEN=(1.02,.90,.79,.69,.60);R0=(.071,.067,.063,.060,.057);xs=[];x=0
    for i,r in enumerate(R0):x+=(R0[i-1]+r)*.985 if i else 0;xs.append(x)
    mid=xs[-1]/2;TZ=.46;obs=[];B=N('Reed');a,L,v=aux(B,k=.35,rr=.5);oi=B.nd('Attribute',attribute_name='tone').outputs[2];st=nov(B,v,16,4,.2);fi=nov(B,v,48,2);c=B.mix(B.step(st,.32,.68),lin(164,126,70),lin(212,178,112));c=B.mix(B.ma('MULTIPLY',oi,.42),c,lin(126,104,52));c=B.mix(B.ma('MULTIPLY',B.step(fi,.52,.68),.45),c,lin(104,72,36));nd=B.nd('Attribute',attribute_name='node').outputs[2];c=B.mix(B.ma('MULTIPLY',nd,.80),c,lin(84,56,30));c=B.mix(B.ma('MULTIPLY',B.step(L,.05,.0),.55),c,lin(92,60,34))
    rm=B.done(c,B.ma('ADD',B.ma('MULTIPLY',st,.35),B.ma('MULTIPLY',fi,.25)),.52,.7,.010,.005);I=N('Inner');im=I.done(lin(48,30,17),I.no(12),.9)
    for i,(ln,r) in enumerate(zip(LEN,R0)):
        rd=random.Random(i+3);px=xs[i]-mid;sl=.010*rd.uniform(-1,1);tz=TZ+.012*rd.uniform(-1,1);P=lambda s:V3((px+sl*s,.006*math.sin(s*5+i),tz-s));node=.40*ln+.05*rd.uniform(-1,1);S_=sorted(set([0,.012,.06,.16,.28]+[node-.03,node-.012,node,node+.012,node+.03]+[ln*.62,ln*.80,ln-.012,ln]));Rg=[];A_,B_=V3((0,1,0)),V3((-1,0,0));no_=[]
        rr=lambda s,q:r*(1+.13*math.exp(-((s-node)/.012)**2)+.03*NO.noise(V3((math.cos(q),math.sin(q),s*3+i*7))))*(.93 if s in(0,ln) else 1)
        for s_ in(.26,.12,.004):Rg.append((P(s_),A_,B_,r*.70,s_,1));no_.append(0)
        for s_ in S_:Rg.append((P(s_),A_,B_,(lambda q,s_=s_:rr(s_,q)),s_,0));no_.append(1. if abs(s_-node)<.013 else 0.)
        o=rings('reed%d'%i,Rg,14,[rm,im]);n=len(o.data.vertices);t=o.data.attributes.new('tone','FLOAT','POINT');t.data.foreach_set('value',[rd.random()]*n);t=o.data.attributes.new('node','FLOAT','POINT');t.data.foreach_set('value',[no_[k//14] for k in range(n)]);obs.append(o)
    CM=leather()
    def bund(k):
        x0,x1=xs[0]-mid,xs[k]-mid;hx=(x1-x0)/2
        def at(s,z0=0):
            def R(q):
                c,s_=abs(math.cos(q)),abs(math.sin(q));rd=.070;y=1e9
                if c>1e-6:y=rd/c
                xx=y*s_
                return y if xx<hx else (lambda b,cc:b+math.sqrt(max(0,b*b-cc)))(hx*s_,hx*hx-rd*rd)
            return V3(((x0+x1)/2,0,s)),V3((0,1,0)),V3((-1,0,0)),V3((0,0,1)),R
        return at
    w1=coil('w1',bund(4),.115,4,.0165,CM,36);w2=coil('w2',bund(3),-.215,3,.0165,CM,36);sk=N('Stick');f=sk.no(12,(.5,3,3));sm=sk.done(sk.mix(sk.step(f,.35,.68),lin(70,44,26),lin(124,84,50)),f,.7,.8,.01,.004)
    x0,x1=xs[0]-mid-.13,xs[-1]-mid+.13;s1=strand('stick',[V3((x0+(x1-x0)*t,-.098+.006*math.sin(t*9),.175+.012*math.sin(t*5))) for t in(i/8 for i in range(9))],[.018,.023,.024,.023,.025,.023,.024,.022,.016],sm,8);xl=[]
    for i in range(4):
        cx=(xs[i]+xs[i+1])/2-mid if i else xs[0]-mid+.0
    return obs+[w1,w2,s1]+hang(V3((xs[0]-mid-.108,-.104,.160)),V3((-.75,-.66,0)).normalized(),CM,.22,True,.28,1.)
import random
def finish(obs,name,tex=1024):
    for o in bpy.context.scene.objects:o.select_set(o in obs)
    b=obs[0];bpy.context.view_layer.objects.active=b;bpy.ops.object.join();me=b.data;l=me.uv_layers.new(name='UVMap');me.uv_layers.active=l;l.active_render=True;bm=bmesh.new();bm.from_mesh(me);bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=2e-4);bmesh.ops.dissolve_degenerate(bm,edges=bm.edges,dist=1e-4);bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4]);[setattr(f,'smooth',True) for f in bm.faces]
    for ed in bm.edges:ed.smooth=not(len(ed.link_faces)==2 and ed.calc_face_angle(0)>math.radians(46))
    bm.to_mesh(me);bm.free();bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(62),island_margin=.004,area_weight=.3);bpy.ops.uv.select_all(action='SELECT');bpy.ops.uv.average_islands_scale();bpy.ops.uv.pack_islands(margin=.004,rotate=True);bpy.ops.object.mode_set(mode='OBJECT');print('TRIS',name,sum(len(p.vertices)-2 for p in me.polygons),[round(d,3) for d in b.dimensions])
    def bake(n,t,data=True,**k):
        i=bpy.data.images.new(n,tex,tex,alpha=False);i.colorspace_settings.name='Non-Color' if data else 'sRGB'
        for m in me.materials:x=m.node_tree.nodes.new('ShaderNodeTexImage');x.image=i;m.node_tree.nodes.active=x
        bpy.ops.object.bake(type=t,margin=6,**k);i.filepath_raw=W+name+n+'.png';i.file_format='PNG';i.save()
    sc.cycles.samples=6;bake('Normal','NORMAL');sc.cycles.samples=4;bake('Roughness','ROUGHNESS');bake('_base','DIFFUSE',False,pass_filter={'COLOR'});sc.world.light_settings.distance=.10;sc.cycles.samples=14;bake('_ao','AO')
    from PIL import Image,ImageFilter;c=np.asarray(Image.open(W+name+'_base.png').convert('RGB'),np.float32);a=np.asarray(Image.open(W+name+'_ao.png').convert('L').filter(ImageFilter.GaussianBlur(1.4)),np.float32)/255;Image.fromarray(np.clip(c*(.42+.58*np.clip(a*1.15,0,1))[...,None],0,255).astype(np.uint8)).save(W+name+'Color.png');me.materials.clear();me.uv_layers.remove(me.uv_layers['aux']);b.name='Handle';me.name='Handle'
    bpy.ops.export_scene.fbx(filepath=W+name+'.fbx',use_selection=True,object_types={'MESH'},apply_unit_scale=True,apply_scale_options='FBX_SCALE_UNITS',mesh_smooth_type='FACE',path_mode='STRIP');bpy.ops.wm.save_as_mainfile(filepath=W+name+'.blend')
def look(o):
    m=bpy.data.materials.new('T');m.use_nodes=True;t=m.node_tree;b=t.nodes['Principled BSDF'];o.data.materials.clear();o.data.materials.append(m)
    def tx(n,cs):i=t.nodes.new('ShaderNodeTexImage');i.image=bpy.data.images.load(W+NM+n);i.image.colorspace_settings.name=cs;return i.outputs[0]
    t.links.new(tx('Color.png','sRGB'),b.inputs['Base Color']);t.links.new(tx('Roughness.png','Non-Color'),b.inputs['Roughness']);n=t.nodes.new('ShaderNodeNormalMap');t.links.new(tx('Normal.png','Non-Color'),n.inputs['Color']);t.links.new(n.outputs[0],b.inputs['Normal'])
if mode=='build':bpy.ops.wm.read_factory_settings(use_empty=True)
else:bpy.ops.wm.open_mainfile(filepath=W+NM+'.blend')
sc=bpy.context.scene;sc.render.engine='CYCLES';sc.render.threads_mode='FIXED';sc.render.threads=int(os.environ.get('THR','2'))
if not sc.world:sc.world=bpy.data.worlds.new('w')
sc.world.use_nodes=True;bg=sc.world.node_tree.nodes.get('Background') or sc.world.node_tree.nodes.new('ShaderNodeBackground')
if mode=='build':finish({'A':horn,'B':carved,'C':pipes,'D':plain,'E':plain}[KIND](),NM)
else:o=bpy.data.objects['Handle'];look(o)
if mode=='studio':
    rx,rz,z0,dist=dict(D=(8,-34,0,5),E=(8,-34,0,5),A=(0,-14,.02,5.6),B=(6,-38,.06,5.0),C=(0,-22,.02,4.9))[KIND];o.rotation_euler=(math.radians(rx),0,math.radians(rz));bb=[o.matrix_basis@V3(c) for c in o.bound_box];bpy.context.view_layer.update();P=[o.matrix_world@v.co for v in o.data.vertices];ct=V3([(min(p[i] for p in P)+max(p[i] for p in P))/2 for i in range(3)]);o.location=-ct;sp=max(max(p[2] for p in P)-min(p[2] for p in P),(max(p[0] for p in P)-min(p[0] for p in P))*.90)
    bg.inputs[0].default_value=(.018,.022,.021,1);light((-2.4,-3.4,3.2),190,1.1,(1,.88,.70));light((3.2,-2.2,.2),34,2,(.70,.82,1));light((.6,3,2.6),150,1.4,(1,.82,.62));cam((0,-5.4,.55),(0,0,0),lens=36*5.4/(sp*1.24));shot(720,720,NM+'_studio')

if mode=='hand':
    from pose import ARM_R,ARM_L;AR,AL=Matrix(ARM_R.tolist()),Matrix(ARM_L.tolist());bg.inputs[0].default_value=(.34,.31,.29,1)
    m=bpy.data.materials.new('s');m.use_nodes=True;q=m.node_tree.nodes['Principled BSDF'];q.inputs['Base Color'].default_value=lin(255,204,153);q.inputs['Roughness'].default_value=.8
    for M_ in(AR,AL):
        bpy.ops.mesh.primitive_cube_add(size=1);h=bpy.context.object;h.scale=(.7,4.4,.7);bpy.ops.object.transform_apply(scale=True);h.matrix_world=M_;b=h.modifiers.new('b','BEVEL');b.width=.06;b.segments=4;h.data.materials.append(m)
        for f in h.data.polygons:f.use_smooth=True
    he=AR@V3((0,-2.2,0));ax=(AR.to_3x3()@V3((0,-1,0))).normalized();mouth,up,off,sc_=dict(D=((-.88,-.46,.14),(.12,-.08,1),(-.30,-.02,.22),1.45),E=((-.88,-.46,.14),(.12,-.08,1),(-.30,-.02,.22),1.45),A=((-.88,-.46,-.02),(-.05,-.14,1),(-.26,.02,.26),1.4),B=((-.90,-.42,.16),(.1,-.05,1),(-.26,.02,.20),1.6),C=((-.95,.22,.10),(-.20,-.22,1),(-.20,.06,.24),1.35))[KIND]
    if os.environ.get('P'):mouth,up,off,sc_=eval(os.environ['P'])
    X_=-V3(mouth).normalized();Z_=(V3(up)-X_*V3(up).dot(X_)).normalized();Y_=Z_.cross(X_);o.matrix_world=Matrix.Translation(he+V3(off))@Matrix((X_,Y_,Z_)).transposed().to_4x4()@Matrix.Scale(sc_,4)
    u=bpy.data.lights.new('s','SUN');u.energy=2.5;u.angle=.04;u.color=(1,.90,.76);x=bpy.data.objects.new('s',u);sc.collection.objects.link(x);x.rotation_euler=V3((.45,.75,-.7)).to_track_quat('-Z','Y').to_euler();cam((0,0,0),(0,1,0),sensor_fit='VERTICAL');sc.camera.data.angle=math.radians(70);k=float(os.environ.get('K','.5'));shot(int(1792*k),int(828*k),NM+'_hand',True)

if mode=='hold':
    # real grip: python whistles.py <work> hold D   POSES=json list of {n,he,ax,near,off,mouth,up,sc,wrap,cam}
    import json;poses=json.loads(os.environ['POSES']);bg.inputs[0].default_value=(.34,.31,.29,1);u=bpy.data.lights.new('s','SUN');u.energy=2.5;u.angle=.05;u.color=(1,.90,.76);x=bpy.data.objects.new('s',u);sc.collection.objects.link(x);x.rotation_euler=V3((.45,.75,-.7)).to_track_quat('-Z','Y').to_euler();cam((0,0,0),(0,1,0),sensor_fit='VERTICAL');sc.camera.data.angle=math.radians(70)
    m=bpy.data.materials.new('s');m.use_nodes=True;q=m.node_tree.nodes['Principled BSDF'];q.inputs['Base Color'].default_value=lin(255,204,153);q.inputs['Roughness'].default_value=.8;TH=.70;CM=leather();from pose import ARM_L;k=float(os.environ.get('K','.5'))
    def arm(he,ax,near):
        ax=V3(ax).normalized();nr=V3(near);nr=(nr-ax*nr.dot(ax)).normalized();sd=ax.cross(nr);R=Matrix((sd,-ax,-nr)).transposed();bpy.ops.mesh.primitive_cube_add(size=1);h=bpy.context.object;h.scale=(TH,4.4,TH);bpy.ops.object.transform_apply(scale=True);h.matrix_world=Matrix.Translation(V3(he)-ax*2.2)@R.to_4x4();b=h.modifiers.new('b','BEVEL');b.width=.085;b.segments=5;h.data.materials.append(m)
        for f in h.data.polygons:f.use_smooth=True
        return h,R
    for P in poses:
        T=[];h,R=arm(P['he'],P['ax'],P['near']);T.append(h);HM=Matrix.Translation(V3(P['he']))@R.to_4x4();pt=lambda s_,n_,b_:HM@V3((s_,b_,-n_))
        if P.get('left')=='game':z=arm((0,0,0),(0,0,1),(0,-1,0))[0];z.matrix_world=Matrix.Translation(V3(P.get('lsh',(0,0,0))))@Matrix(ARM_L.tolist());T.append(z)
        elif P.get('left'):T.append(arm(*P['left'])[0])
        X_=-V3(P['mouth']).normalized();Z_=(V3(P['up'])-X_*V3(P['up']).dot(X_)).normalized();Y_=Z_.cross(X_);WM=Matrix.Translation(V3(P['he'])+V3(P['ax']).normalized()*P['grip']+V3(P.get('sh',(0,0,0))) if 'grip' in P else pt(*P['off']))@Matrix((X_,Y_,Z_)).transposed().to_4x4()@Matrix.Scale(P['sc'],4);o.matrix_world=WM
        an=math.radians(-52);ring=WM@(V3((math.cos(an),0,math.sin(an)))*(.255+.034+.05))
        if P.get('wrap'):
            w=P['wrap'];r=.020;hf=TH/2+r*.75;cr=.085;n=48;tn=w.get('turns',2);pts=[]
            def rr(q):
                c,s_=math.cos(q),math.sin(q);e=5.;return hf/((abs(c)**e+abs(s_)**e)**(1/e))
            q0=math.radians(w.get('a0',90))
            for i in range(int(n*tn)+1):
                q=q0+i/n*2*pi;d=rr(q);pts.append(pt(math.cos(q)*d,math.sin(q)*d,w['b']+i/n*r*2.15+w.get('tilt',0)*math.cos(q)))
            T.append(strand('wr',pts,r,CM,8));a0=pts[0];sag=w.get('sag',.10)
            if 'face' in w:
                s0,s1=w['face'];h=TH/2+r*.7
                for j,o_ in enumerate((-.024,.024)):T.append(strand('ld%d'%j,[pt(s0+o_,h-.16,-.03),pt(s0+o_,h-.05,-.012),pt(s0+o_,h,.05)]+[pt(s0+(s1-s0)*(t*t*(3-2*t))+o_*(1-.3*t)+.02*math.sin(t*pi)*(1-2*j),h,.05+(w['b']+.02-.05)*t) for t in(i/12 for i in range(1,13))],r*.9,CM,8))
            for j,(e0,dx) in enumerate(((pts[0],-.012),(pts[-1],.012)) if 'face' not in w else ()):
                out=(HM.to_3x3()@V3((math.cos(q0),0,-math.sin(q0)))).normalized();cu=[]
                for i in range(15):
                    t=i/14;p=e0.lerp(ring,t)+V3((dx*math.sin(t*pi)*2,0,-sag*(1+.35*j)*4*t*(1-t)))+out*(w.get('out',.05)*math.sin(t*pi));cu.append(p)
                T.append(strand('ld%d'%j,cu,r*.9,CM,8))
        shot(int(1792*k),int(828*k),NM+'_'+P['n'],True)
        for z in T:bpy.data.objects.remove(z)
if mode=='anim':
    # NC=1 IDS="range(0,266,2)" python whistles.py <work> anim D   -> <work>/an/%04d.png
    import json,motion as MO;from pose import ARM_L;bg.inputs[0].default_value=(.34,.31,.29,1);u=bpy.data.lights.new('s','SUN');u.energy=2.5;u.angle=.05;u.color=(1,.90,.76);x=bpy.data.objects.new('s',u);sc.collection.objects.link(x);x.rotation_euler=V3((.45,.75,-.7)).to_track_quat('-Z','Y').to_euler();cam((0,0,0),(0,1,0),sensor_fit='VERTICAL');sc.camera.data.angle=math.radians(70)
    m=bpy.data.materials.new('s');m.use_nodes=True;q=m.node_tree.nodes['Principled BSDF'];q.inputs['Base Color'].default_value=lin(255,204,153);q.inputs['Roughness'].default_value=.8;TH=.70;CM=leather();k=float(os.environ.get('K','.5'));os.makedirs(W+'an',exist_ok=True)
    def block():
        bpy.ops.mesh.primitive_cube_add(size=1);h=bpy.context.object;h.scale=(TH,4.4,TH);bpy.ops.object.transform_apply(scale=True);b=h.modifiers.new('b','BEVEL');b.width=.085;b.segments=5;h.data.materials.append(m)
        for f in h.data.polygons:f.use_smooth=True
        return h
    hand=bpy.data.objects.new('hand',None);sc.collection.objects.link(hand);hand.matrix_world=Matrix.Identity(4);RA=block();RA.location=(0,2.2,0);LA=block();pt=lambda s_,n_,b_:V3((s_,b_,-n_));w=MO.H['wrap'];r=.020;hf=TH/2+r*.75;pts=[]
    for i in range(97):
        q=math.radians(w['a0'])+i/48*2*pi;c,s_=math.cos(q),math.sin(q);d=hf/((abs(c)**5+abs(s_)**5)**.2);pts.append(pt(c*d,s_*d,w['b']+i/48*r*2.15))
    T=[RA,strand('wr',pts,r,CM,8)];s0,s1=w['face'];h=TH/2+r*.7
    for j,o_ in enumerate((-.024,.024)):T.append(strand('ld%d'%j,[pt(s0+o_,h-.16,-.03),pt(s0+o_,h-.05,-.012),pt(s0+o_,h,.05)]+[pt(s0+(s1-s0)*(t*t*(3-2*t))+o_*(1-.3*t)+.02*math.sin(t*pi)*(1-2*j),h,.05+(w['b']+.02-.05)*t) for t in(i/12 for i in range(1,13))],r*.9,CM,8))
    for z in T:z.parent=hand
    sc.render.use_persistent_data=True
    for i in eval(os.environ['IDS']):
        A,Wm,Lm=MO.at(i/MO.FPS);hand.matrix_world=Matrix(A.tolist());o.matrix_world=Matrix(Wm.tolist());LA.matrix_world=Matrix(Lm.tolist())@Matrix(ARM_L.tolist());shot(int(1792*k),int(828*k),'an/%04d'%i,True)
