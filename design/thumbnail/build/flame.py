import numpy as np,time,sys
from scipy.ndimage import map_coordinates as mc,gaussian_filter as gf
import scipy.fft as F
from concurrent.futures import ThreadPoolExecutor
NX,NY,NZ=int(sys.argv[1]),int(sys.argv[2]),int(sys.argv[3]);steps=int(sys.argv[4]);OUT=sys.argv[5];ex=ThreadPoolExecutor(4);rs=np.random.default_rng(7);import os;NO,EC,VI,BR,BU=[float(x) for x in os.environ.get('Q','.1,.05,.5,.02,.12').split(',')]
sh=(NX,NY,NZ);X,Y,Z=np.meshgrid(*[np.arange(n,dtype='f4') for n in sh],indexing='ij');S=NX/112.
u=np.zeros((3,)+sh,'f4');T=np.zeros(sh,'f4');fu=np.zeros(sh,'f4')
kx,ky,kz=[2-2*np.cos(np.pi*np.arange(n)/n) for n in sh];L=(kx[:,None,None]+ky[None,:,None]+kz[None,None,:]).astype('f4');L[0,0,0]=1
cx,cy=NX/2,NY/2
src=np.zeros(sh,'f4')
W=float(os.environ.get('W','1'))
for i in range(15):
    a=i*2.4;q=np.sqrt(i/14.);x0=cx+q*27*W*S*np.cos(a);y0=cy+q*17*W*S*np.sin(a);z0=(5+7*(1-q))*S;R=(8.5-3.5*q)*S*rs.uniform(.85,1.15)
    src=np.maximum(src,np.clip(1.3-np.sqrt((X-x0)**2+(Y-y0)**2+((Z-z0)*1.3)**2)/R,0,1)*(1-.35*q))
def adv(f,bx,by,bz):return mc(f,[bx,by,bz],order=1,mode='nearest',prefilter=False)
def mac(f,b,g):
    a=adv(f,*b);c=adv(a,*g);r=a+.5*(f-c);k=[np.clip(q,0,n-1.001).astype('i4') for q,n in zip(b,sh)];v=[f[np.minimum(k[0]+i,NX-1),np.minimum(k[1]+j,NY-1),np.minimum(k[2]+l,NZ-1)] for i in(0,1) for j in(0,1) for l in(0,1)];lo=np.minimum.reduce(v);hi=np.maximum.reduce(v);return np.clip(r,lo,hi)
t0=time.time();dt=1.
for it in range(steps):
    pul=1+.35*np.sin(it*.55)+.2*rs.standard_normal();n=gf(rs.standard_normal(sh).astype('f4'),4*S)*28*S**1.5*NO*4
    fu=np.maximum(fu,src*np.clip(.85+.5*n,0,1.3));T=np.maximum(T,src*np.clip(.8*pul+.4*n,0,1.2));u[2]+=src*.35*S;u[0]+=src*n*.35*S;u[1]+=src*np.roll(n,5,0)*.35*S
    b=[X-dt*u[0],Y-dt*u[1],Z-dt*u[2]];g=[X+dt*u[0],Y+dt*u[1],Z+dt*u[2]]
    r=list(ex.map(lambda f:mac(f,b,g),[u[0],u[1],u[2],T,fu]));u=np.stack(r[:3]);T,fu=r[3],r[4]
    burn=np.minimum(fu,BR/S*(.4+T));fu-=burn;T=T+burn*2.6;T-=(.010+.030*T**3)/S*1.15;T=np.clip(T,0,1.6);u[2]+=dt*BU*T*S**.5*(T>.02);u[0]+=dt*.012*np.sin(Z/(9*S)-it*.33+1.3*np.sin(it*.07))*T;u[1]+=dt*.010*np.cos(Z/(11*S)-it*.29)*T;u=np.stack(list(ex.map(lambda q:gf(q,VI*S*2,truncate=2),u)))*.997
    gr=lambda f,a:np.gradient(f,axis=a);wx=gr(u[2],1)-gr(u[1],2);wy=gr(u[0],2)-gr(u[2],0);wz=gr(u[1],0)-gr(u[0],1);m=np.sqrt(wx*wx+wy*wy+wz*wz);G=np.stack(np.gradient(m));G/=np.sqrt((G**2).sum(0))+1e-4;e=EC;u[0]+=e*(G[1]*wz-G[2]*wy);u[1]+=e*(G[2]*wx-G[0]*wz);u[2]+=e*(G[0]*wy-G[1]*wx)
    d=np.zeros(sh,'f4')
    for a in range(3):
        s0=[slice(None)]*3;s1=[slice(None)]*3;s0[a]=slice(1,None);s1[a]=slice(None,-1);q=(u[a][tuple(s0)]+u[a][tuple(s1)])*.5;d[tuple(s1)]+=q;d[tuple(s0)]-=q
    p=F.idctn(F.dctn(-d,type=2,workers=4)/L,type=2,workers=4).astype('f4')
    for a in range(3):u[a]-=np.gradient(p,axis=a)
    if it>=steps-60 and it%6==0:np.save(f'{OUT}_{it}.npy',np.stack([T,fu]).astype('f2'))
    if it%20==0:print(it,round(time.time()-t0,1),'top',int((T.max((0,1))>.15).sum()),'vmax',round(float(u[2].max()),1),flush=True)
