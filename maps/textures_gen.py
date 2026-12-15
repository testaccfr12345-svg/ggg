import numpy as np, os
from PIL import Image
N=1024; OUT="/tmp/claude-0/s/616169558719/scratchpad/tex/out"; os.makedirs(OUT,exist_ok=True)
def noise(p,seed):
    r=np.random.default_rng(seed)
    f=np.fft.fftfreq(N)[:,None]**2+np.fft.fftfreq(N)[None,:]**2; f[0,0]=1
    a=1/(f**(p/2)); a[0,0]=0
    z=np.fft.ifft2(a*np.exp(2j*np.pi*r.random((N,N)))).real
    return (z-z.mean())/z.std()
def blur(a,k=1):
    for _ in range(k): a=(a+np.roll(a,1,0)+np.roll(a,-1,0)+np.roll(a,1,1)+np.roll(a,-1,1))/5
    return a
def normal(h,s):
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*s; dy=(np.roll(h,-1,0)-np.roll(h,1,0))*s
    n=np.stack([-dx,dy,np.ones_like(h)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True)
    return (n*0.5+0.5)*255
def save(name,c,h,s):
    Image.fromarray(np.clip(c,0,255).astype(np.uint8)).save(f"{OUT}/{name}_C.png")
    Image.fromarray(normal(h,s).astype(np.uint8)).save(f"{OUT}/{name}_N.png")

# road: worn asphalt with aggregate and cracks
r=np.random.default_rng(2)
h=blur(r.random((N,N)),1)*1.0
st=np.zeros((N,N))
for _ in range(9000):
    x,y,rad=r.integers(0,N),r.integers(0,N),r.uniform(1.2,4.0)
    yy,xx=np.ogrid[-5:6,-5:6]; m=(xx**2+yy**2)<rad**2
    st[np.ix_((y+np.arange(-5,6))%N,(x+np.arange(-5,6))%N)][m]
    ys=(y+np.arange(-5,6))%N; xs=(x+np.arange(-5,6))%N
    sub=st[np.ix_(ys,xs)]; sub[m]=r.uniform(-1,1); st[np.ix_(ys,xs)]=sub
big=noise(2.2,3); mid=noise(1.4,4)
crack=np.abs(noise(2.4,5))<0.011
crack=blur(crack.astype(float),1)>0.25
v=62+big*7+mid*4+st*16+(h-0.5)*14
v[crack]-=28
c=np.stack([v*1.0,v*0.99,v*0.97],-1)
hh=st*0.6+(h-0.5)*0.6-crack*2.5
save("Road",c,blur(hh,1),2.2)

# brick: red running bond
r=np.random.default_rng(3)
rows,cols=16,8; bh,bw=N//rows,N//cols
y,x=np.mgrid[0:N,0:N]
row=y//bh; off=(row%2)*(bw//2); col=((x+off)//bw)%cols
ly=y%bh; lx=(x+off)%bw
edge=noise(1.0,7)*1.6
m=5
inside=(ly>m+edge)&(ly<bh-m-edge)&(lx>m+edge*0.8)&(lx<bw-m-edge*0.8)
ids=row*cols+col
tone=r.normal(0,1,rows*cols)[ids]; hue=r.normal(0,1,rows*cols)[ids]
dark=(r.random(rows*cols)<0.1)[ids]
grain=noise(1.0,8)*0.8+noise(1.8,9)*0.6
base=np.stack([132+tone*12+hue*5,54+tone*6,42+tone*5],-1)*np.where(dark,0.72,1)[...,None]
base+=grain[...,None]*np.array([9,5,4])
mort=np.stack([118,112,102],-1)+(noise(1.0,10)*7)[...,None]
c=np.where(inside[...,None],base,mort)
dist=np.minimum(np.minimum(ly-m,bh-m-ly),np.minimum(lx-m,bw-m-lx))
c=np.where((inside&(dist<4))[...,None],c*0.9,c)
hh=inside*1.0+grain*0.08
save("Brick",c,blur(hh,2),5)

def planks(name,base,seed,n=4,fine=1.0):
    r=np.random.default_rng(seed); pw=N//n
    c=np.zeros((N,N,3)); hh=np.zeros((N,N))
    yy=np.arange(pw)[:,None]
    for p in range(n):
        warp=noise(2.6,seed+p)[p*pw:(p+1)*pw]*9+noise(1.6,seed+20+p)[p*pw:(p+1)*pw]*1.5
        ph=r.random()*9; fr=r.uniform(0.35,0.6)
        g=np.sin((yy+warp)*fr+ph)
        rings=np.abs(np.sin((yy+warp)*fr*0.25+ph))
        fib=noise(1.2,seed+40+p)[p*pw:(p+1)*pw]
        t=np.array(base)*(1+0.08*r.normal())
        blk=t[None,None,:]*(1+0.07*g[...,None]-0.08*rings[...,None]+0.04*fib[...,None]*fine)
        c[p*pw:(p+1)*pw]=blk
        hh[p*pw:(p+1)*pw]=1+g*0.05
        c[p*pw:p*pw+4]*=0.42; hh[p*pw:p*pw+4]=0
        c[p*pw+4:p*pw+7]*=0.8
        for k in range(r.integers(0,3)):
            kx,ky=r.integers(0,N),p*pw+r.integers(16,pw-16)
            X=np.arange(N)[None,:]; Y=np.arange(N)[:,None]
            d=np.sqrt((((X-kx+N/2)%N-N/2)/1.8)**2+(Y-ky)**2)
            c*=(1-0.45*np.exp(-d**2/40))[...,None]
        for k in range(2):
            nx=r.integers(0,N); ny=p*pw+pw//2+r.integers(-pw//4,pw//4)
            c[ny-3:ny+3,(nx-3)%N:(nx-3)%N+6]=(70,70,72)
    save(name,c,blur(hh,1),3)
planks("Planks",(126,88,54),5)
planks("Crate",(170,128,82),6,4,1.5)

r=np.random.default_rng(7)
y=np.arange(N)[:,None]
corr=np.sin(y*2*np.pi/16)
c=np.array([148,110,70.])[None,None,:]*(1+0.025*corr[...,None])+(noise(1.0,11)*4+noise(2.2,12)*5)[...,None]
f=(r.random((N,N))>0.996)*r.uniform(-30,15,(N,N)); c+=f[...,None]
save("Cardboard",c,corr*0.3+noise(1.0,13)*0.05,1.5)
