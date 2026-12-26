import numpy as np, os
from PIL import Image
N=1024; OUT="/tmp/claude-0/s/616169558719/scratchpad/tex/out3"; os.makedirs(OUT,exist_ok=True)
def noise(p,seed):
    r=np.random.default_rng(seed)
    f=np.fft.fftfreq(N)[:,None]**2+np.fft.fftfreq(N)[None,:]**2; f[0,0]=1
    a=1/(f**(p/2)); a[0,0]=0
    z=np.fft.ifft2(a*np.exp(2j*np.pi*r.random((N,N)))).real
    return (z-z.mean())/z.std()
def blur(a,k=1,axis=None):
    for _ in range(k):
        if axis is None: a=(a+np.roll(a,1,0)+np.roll(a,-1,0)+np.roll(a,1,1)+np.roll(a,-1,1))/5
        else: a=(a+np.roll(a,1,axis)+np.roll(a,-1,axis))/3
    return a
def normal(h,s):
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*s; dy=(np.roll(h,-1,0)-np.roll(h,1,0))*s
    n=np.stack([-dx,dy,np.ones_like(h)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True)
    return (n*0.5+0.5)*255
def save(name,c,h,s):
    Image.fromarray(np.clip(c,0,255).astype(np.uint8)).save(f"{OUT}/{name}_C.png")
    Image.fromarray(normal(h,s).astype(np.uint8)).save(f"{OUT}/{name}_N.png")
def tint_ready(c,t=225):
    m=c.reshape(-1,3).mean(0).mean(); return c/m*t

def brick(name,pal,mort,seed,grime=0.25,chip=3.0,soot=0.0,rows=16,cols=8,mw=6,lift=1.0):
    r=np.random.default_rng(seed)
    bh,bw=N//rows,N//cols
    y,x=np.mgrid[0:N,0:N]
    row=y//bh; off=(row%2)*(bw//2)+((row//2)%2)*0
    col=((x+off)//bw)%cols; ly=y%bh; lx=(x+off)%bw
    ids=row*cols+col; nb=rows*cols
    d=np.minimum(np.minimum(lx-mw/2,bw-mw/2-lx),np.minimum(ly-mw/2,bh-mw/2-ly)).astype(float)
    d+=noise(1.0,seed+1)*0.9+np.clip(noise(1.7,seed+2),-9,0)*chip
    inside=d>0
    pal=np.array(pal,float); pick=r.integers(0,len(pal),nb)
    bc=pal[pick]*(1+0.10*r.normal(0,1,(nb,1)))
    bc=bc[ids]
    gx=r.normal(0,1,nb)[ids]; gy=r.normal(0,1,nb)[ids]
    grad=1+0.06*(gx*(lx/bw-0.5)+gy*(ly/bh-0.5))*2
    burnt=(r.random(nb)<0.15)[ids]
    edge=np.clip(d/6,0,1)
    fine=noise(0.6,seed+3); mid=noise(1.3,seed+4)
    spk=r.random((N,N)); dots=(spk>0.992)*-0.35+(spk<0.004)*0.25
    pits=(r.random((N,N))>0.997); pits=blur(pits.astype(float),1)>0.15
    c=bc*grad[...,None]*(1+0.05*fine[...,None]+0.06*mid[...,None]+dots[...,None])
    c*=np.where(burnt,0.75+0.25*edge,0.9+0.1*edge)[...,None]
    c[pits]*=0.55
    m=np.array(mort,float)[None,None,:]*(1+0.07*noise(0.5,seed+5)[...,None]+0.05*noise(1.5,seed+6)[...,None])
    sand=r.random((N,N)); m*=(1-0.12*(sand>0.9))[...,None]
    ao=np.clip(1+d/5,0.55,1)
    shadow=np.where((~inside)&(np.roll(inside,6,0)),0.7,1.0)
    m=m*ao[...,None]*shadow[...,None]
    c=np.where(inside[...,None],c,m)
    g=noise(2.6,seed+7); streak=blur(noise(1.2,seed+8),40,0)
    dirt=1-grime*np.clip(g*0.5+0.3,0,1)-grime*0.6*np.clip(streak,0,2)/2
    c*=dirt[...,None]
    if soot: c*=(1-soot*np.clip(noise(2.8,seed+9)*0.5+0.5,0,1))[...,None]
    c*=lift
    h=np.where(inside,np.clip(d/4,0,1)*1.0+fine*0.04-pits*0.4,-0.25+0.04*noise(0.5,seed+10))
    save(name,c,blur(h,1),6)

brick("BrickA",[(122,58,44),(108,50,40),(136,70,52),(96,46,38),(128,80,62)],(132,126,116),21,grime=0.3,lift=1.15)
brick("BrickB",[(140,96,70),(118,78,58),(96,64,50),(152,112,80),(124,70,52),(82,56,46)],(150,144,132),22,grime=0.25,chip=2.5,lift=1.1)
brick("BrickC",[(92,60,52),(78,52,46),(104,70,58),(70,48,44),(88,66,60)],(96,92,88),23,grime=0.35,chip=4,soot=0.3,lift=1.25)

# concrete
r=np.random.default_rng(31)
g=noise(2.4,31); mid=noise(1.4,32); fine=noise(0.5,33)
pores=r.random((N,N))>0.993
cr=np.abs(noise(2.5,34))<0.006
v=1+0.06*g+0.04*mid+0.05*fine-0.25*pores-0.3*cr
c=np.stack([v*0.99,v,v*1.0],-1)*200
save("Concrete",tint_ready(c),fine*0.05+mid*0.08-pores*0.6-cr*1.2,3)

# painted worn metal
g=noise(2.3,41); mid=noise(1.2,42); fine=noise(0.4,43)
chips=noise(1.3,44)>2.4
yy=np.arange(N)
scr=np.zeros((N,N))
for k in range(260):
    x0,y0=r.integers(0,N,2); L=r.integers(20,140); a=r.uniform(0,np.pi)
    t=np.arange(L); xs=((x0+t*np.cos(a)).astype(int))%N; ys=((y0+t*np.sin(a)).astype(int))%N
    scr[ys,xs]=r.uniform(0.3,1)
v=1+0.05*g+0.03*mid+0.025*fine+0.18*scr-0.35*chips
c=np.stack([v,v,v],-1)*200
dent=blur(noise(1.8,45),2)
save("Metal",tint_ready(c),dent*0.15-chips*0.4-scr*0.15+fine*0.02,3)

# scuffed plastic
g=noise(2.2,51); fine=noise(0.5,52)
scr2=np.zeros((N,N))
for k in range(120):
    x0,y0=r.integers(0,N,2); L=r.integers(10,60); a=r.uniform(0,np.pi)
    t=np.arange(L); scr2[((y0+t*np.sin(a)).astype(int))%N,((x0+t*np.cos(a)).astype(int))%N]=1
v=1+0.03*g+0.012*fine+0.06*scr2
save("Plastic",tint_ready(np.stack([v,v,v],-1)*200),fine*0.01-scr2*0.1,2)

# fabric weave
y,x=np.mgrid[0:N,0:N]
w=np.sin(x*2*np.pi/8)*np.sin(y*2*np.pi/8)
th=np.where(((x//8)+(y//8))%2==0,np.abs(np.sin(y*2*np.pi/8)),np.abs(np.sin(x*2*np.pi/8)))
v=1+0.10*th+0.04*noise(1.0,61)+0.05*noise(2.2,62)
save("Fabric",tint_ready(np.stack([v,v,v],-1)*200),th*0.5,2)
