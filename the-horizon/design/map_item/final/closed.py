import os,sys;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)));sys.dont_write_bytecode=True
from kit import *
sc=start();random.seed(3);HOUT,INN,WOOD,CORD,BONE,EDGE=reg(0,0,640,926),reg(0,932,640,90),reg(646,0,150,926),reg(800,0,128,700),reg(800,704,128,200),reg(932,0,90,926);M=Mesh(CORD,WOOD);add,fix=M.add,M.fix
L=2.12;TURN=2.7;R0,R1=.098,.205;AE=math.radians(-52);PIT=.288;Z0=.90;t=.024;nx,ny=50,10
def ext(y,x):q=(y-.5)*2;return q*(L/2)*(1+.018*N3(x*7,q*.8,2)+.05*max(0,x-.9)/.1*abs(q)**6)-.05*(1-x)*q*abs(q)**3
def P(x,y,off):
    a=AE-(1-x)*TURN*6.2832;q=(y-.5)*2;r=R0+(R1-R0)*x+off;r*=1+.055*q*q+.020*math.sin(a*2+y*4)+.014*math.sin(a*3-y*7);z=ext(y,x);up=max(0,x-.95)/.05;r+=up*up*(.020+.010*math.cos((z-Z0)/PIT*6.283));return Vector((math.cos(a)*r,math.sin(a)*r,z))
XS=[i/nx for i in range(nx)]+[.99,1.];nn=len(XS)-1;xv=.60;wr=lambda x:max(0,(x-xv)/(1-xv))
for s in(0,1):
    v=[];u=[];f=[]
    for j in range(ny+1):
        for x in XS:v.append(P(x,j/ny,t/2 if s==0 else -t/2));u.append(HOUT(wr(x),1-j/ny) if s==0 else INN((x*3.1)%1 if False else x,min(1,abs((j/ny if j<=ny/2 else 1-j/ny))*5)))
    for j in range(ny):
        for i in range(nn):
            if s==0 and XS[i]<xv-.02 and 0<j<ny-1:continue
            if s==1 and 0<j<ny-1 and XS[i+1]<.94:continue
            a=j*(nn+1)+i;c=(v[a]+v[a+nn+2])/2;d=Vector((c.x,c.y,0))*(1 if s==0 else -1);f.append(fix(v,(a,a+1,a+nn+2,a+nn+1),d))
    add(v,f,u)
def rim(ps,want):
    v=[];u=[];f=[]
    for k,(x,y) in enumerate(ps):v+=[P(x,y,t/2),P(x,y,-t/2)];u+=[EDGE(.1,k/len(ps)),EDGE(.35,k/len(ps))]
    for k in range(len(ps)-1):a=2*k;f.append(fix(v,(a,a+1,a+3,a+2),want))
    add(v,f,u)
rim([(x,0) for x in XS],Vector((0,0,-1)));rim([(x,1) for x in XS],Vector((0,0,1)));T1=Vector((-math.sin(AE),math.cos(AE),0));rim([(1,j/ny) for j in range(ny+1)],T1)
# sticks: one inside the roll, one on the loose end
pa,ra,ka=stickpath(-1,lambda z:0,lambda z:0);ra=[r*.95 for r in ra];stick(M,-1,pa,ra,None)
e=P(1,.5,0);B0=Vector((e.x,e.y,0))+T1*.135+Vector((math.cos(AE),math.sin(AE),0))*-.030;pb,rb,kb=stickpath(1,lambda z:B0.x,lambda z:B0.y);stick(M,1,pb,rb,kb);at=lambda z:onpath(pb,z);er=Vector((math.cos(AE),math.sin(AE),0));path=[]
hole=lambda z,off:P(.955,z/L+.5,off)
for k in range(7):
    z=Z0-k*PIT;c=lambda f:at(z-PIT*f);path+=[hole(z,.0),hole(z-.012,.040),c(.25)+er*.088,c(.5)+T1*.090]
    path+=[c(.75)-er*.086,hole(z-.05,-.034)] if k<6 else [c(.75)-er*.05]
M.tube(path,.0145,4,CORD)
for z in(TOPZ-.14,-1.17):sleeve(M,pa,z,.08,.084);sleeve(M,pb,z,.08,.088)
def hull(z,g):
    c=at(z);A=[];r1=max(P(.62+.37*k/30,z/L+.5,t/2).to_2d().length for k in range(31))+g
    for k in range(40):a=k/40*6.2832;d=Vector((math.cos(a),math.sin(a)));A+=[d*r1,Vector((c.x,c.y))+d*(.074+g)]
    A.sort(key=lambda p:(p.x,p.y));cr=lambda o,a,b:(a-o).cross(b-o);lo=[];hi=[]
    for p in A:
        while len(lo)>1 and cr(lo[-2],lo[-1],p)<=0:lo.pop()
        lo.append(p)
    for p in A[::-1]:
        while len(hi)>1 and cr(hi[-2],hi[-1],p)<=0:hi.pop()
        hi.append(p)
    h=lo[:-1]+hi[:-1];h.append(h[0]);S=[0]
    for a,b in zip(h,h[1:]):S.append(S[-1]+(b-a).length)
    def pt(q):
        q=(q%1)*S[-1]
        for i in range(len(h)-1):
            if S[i+1]>=q:return h[i].lerp(h[i+1],(q-S[i])/max(1e-6,S[i+1]-S[i]))
        return h[0]
    return pt,S[-1]
def tie(z0,loops=3,n=20,cr=.0175):
    for l in range(loops):
        off=(l-(loops-1)/2)*cr*1.95;pt,ln=hull(z0+off,0);v=[];u=[];f=[]
        for k in range(n+1):
            p=pt(k/n);q=pt(k/n+.004)-pt(k/n-.004);d=Vector((q.y,-q.x,0)).normalized();dz=.014*math.sin(k/n*6.283+l*.5+z0*3)
            for w,h in((-1,-.004),(-.45,cr*1.25),(.45,cr*1.25),(1,-.004)):v.append(Vector((p.x,p.y,z0+off+dz+w*cr))+d*h);u.append(CORD(.02+.96*(w+1)/2,k/n*min(.84,ln*.55)+l*.06))
        for k in range(n):
            for w in range(3):a=4*k+w;c=(v[a]+v[a+5])/2;f.append(fix(v,(a,a+4,a+5,a+1),Vector((c.x-.06,c.y+.06,0))))
        add(v,f,u)
KD=Vector((-.30,-1,0)).normalized();tan=Vector((-KD.y,KD.x,0))
def front(z):
    pt,_=hull(z,0);return max((pt(k/200) for k in range(200)),key=lambda p:p.x*KD.x+p.y*KD.y)
for z in(.47,-.47):
    tie(z);p=front(z);c=Vector((p.x,p.y,z))+KD*.018;q=lambda a,b,h:c+tan*a+KD*b+Vector((0,0,h))
    M.tube([q(-.080,-.010,-.030),q(-.03,.030,-.014),q(.03,.032,.016),q(.082,-.008,.034)],.0225,6,CORD);M.tube([q(-.080,-.010,.034),q(0,.044,.002),q(.080,-.010,-.034)],.0205,6,CORD)
    if z>0:charm(M,q(.055,.022,-.012),BONE,.30)
    else:M.tube([q(.05,.018,-.012),q(.095,.016,-.075),q(.108,.008,-.155),q(.100,.004,-.215)],[.0125,.0125,.0125,.018],4,CORD)
    M.tube([q(-.03,.02,-.01),q(-.082,.016,-.06),q(-.100,.006,-.13),q(-.112,.002,-.185)],[.0125,.0125,.0125,.018],4,CORD)
o=M.build('Closed','Closed')
if mode=='bake':bake(sc,o,M.nt,'Closed',[(0,0,640,926,.34),(646,0,796,926,.45)],.14)
elif mode.startswith('hand'):
    K=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)));Q=lambda v:Matrix.Translation(v[:3])@Quaternion((v[6],*v[3:6])).to_matrix().to_4x4();T=Matrix.Translation;X=K;X2=Matrix(((1,0,0,0),(0,0,1,0),(0,-1,0,0),(0,0,0,1)))
    hold=T((.05,-.01,.1))@T((-.379,.277,0));la=(.8461,0,.3186,.3171,.1891,.2215,.9026);ra=(.8375,-.2447,.4574,.4448,.231,.0206,.8651);gp=(.817,-.6849,1.1754,-.2743,.0766,-.0865,.9547)
    LA=hold@T((-1.495,-1.014,-2.405))@X@Q(la)@T((0,1.685,0));RA=hold@T((1.505,-1.014,-2.405))@X@Q(ra)@T((0,1.685,0));GR=RA@T((-1.219,-2.821,-.273))@X2@Q(gp);loc=Matrix(((1,0,0,0),(0,0,1,0),(0,-1,0,0),(0,0,0,1)));sk=skin();arm(K@LA,sk);arm(K@RA,sk)
    up=float(os.environ.get('UP','.75'));o.matrix_world=K@GR@T((-.02,up,0))@Matrix.Rotation(math.radians(float(os.environ.get('SPIN','200'))),4,'Y')@loc;first(sc,'closed_'+mode)
else:studio(sc,o,'closed_'+mode,{'front':(0,math.radians(16),math.radians(14)),'back':(0,math.radians(-14),math.radians(190))}[mode])
