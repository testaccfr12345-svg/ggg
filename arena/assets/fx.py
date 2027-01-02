import numpy as np
from PIL import Image, ImageFilter
S=512
def noise(seed,scale=6):
    r=np.random.default_rng(seed)
    out=np.zeros((S,S))
    for o in range(4):
        n=r.random((scale*2**o+1,scale*2**o+1))
        img=Image.fromarray((n*255).astype(np.uint8)).resize((S,S),Image.BICUBIC)
        out+=np.array(img)/255/(2**o)
    return out/out.max()
def colorize(I):
    I=np.clip(I,0,1)
    r=np.clip(I*2.2,0,1); g=np.clip(I*1.9-0.35,0,1); b=np.clip(I*2.4-1.45,0,1)
    a=np.clip(I*1.6,0,1)
    rgb=np.stack([r,g,b],-1)
    rgb=rgb*np.array([1.0,0.92,0.85])+np.array([0,0,0])
    return Image.fromarray((np.dstack([rgb,a])*255).astype(np.uint8),'RGBA')
y,x=np.mgrid[0:S,0:S]; cx=cy=S/2
dx=(x-cx)/(S/2); dy=(y-cy)/(S/2); R=np.hypot(dx,dy); A=np.arctan2(dy,dx)
for k in range(4):
    rng=np.random.default_rng(100+k)
    n=rng.integers(4,8); base=rng.uniform(0,2*np.pi)
    I=np.exp(-(R/0.15)**2)*1.25
    for i in range(n):
        ang=base+2*np.pi*i/n+rng.uniform(-0.35,0.35)
        L=rng.uniform(0.6,0.98); w=rng.uniform(0.12,0.22)
        d=np.angle(np.exp(1j*(A-ang)))
        petal=np.exp(-(d/(w*(1.15-R/L*0.9)))**2)*np.clip(1-R/L,0,1)**1.3
        I+=petal*rng.uniform(0.8,1.15)
    nz=noise(200+k,5)
    I=I*(0.65+0.55*nz)
    I+=np.exp(-(R/0.42)**2)*0.55*nz
    img=colorize(I*0.8).filter(ImageFilter.GaussianBlur(1.2))
    img.save(f'flash_front{k+1}.png')
for k in range(3):
    rng=np.random.default_rng(300+k)
    u=x/S; v=(y-cy)/(S/2)
    width=0.08+0.5*u**0.8*(1-u)**0.6*rng.uniform(0.9,1.2)
    nz=noise(400+k,4)
    flame=np.exp(-(v/(width*(0.8+0.5*nz)))**2)*np.clip(1-u,0,1)**0.7
    for j in range(rng.integers(2,4)):
        cu=rng.uniform(0.25,0.7); cv=rng.uniform(-0.25,0.25)
        flame+=0.6*np.exp(-(((u-cu)/0.12)**2+((v-cv)/0.08)**2))
    core=np.exp(-((u/0.25)**2+(v/0.06)**2))*1.2
    I=(flame*(0.6+0.6*nz)+core)
    I*=np.clip(u/0.02,0,1)
    colorize(I).filter(ImageFilter.GaussianBlur(1.5)).save(f'flash_side{k+1}.png')
nz=noise(900,3)
sm=np.clip(1-R,0,1)**1.6*(0.5+0.7*nz)
a=np.clip(sm,0,1)
Image.fromarray((np.dstack([np.ones((S,S,3)),a])*255).astype(np.uint8),'RGBA').filter(ImageFilter.GaussianBlur(4)).save('smoke.png')
print('ok')
