import numpy as np
from PIL import Image, ImageFilter
S=512
y,x=np.mgrid[0:S,0:S]
def fbm(seed,base=4,oct=5):
    r=np.random.default_rng(seed); out=np.zeros((S,S)); amp=1; tot=0
    for o in range(oct):
        n=r.random((base*2**o+1,base*2**o+1))
        out+=np.array(Image.fromarray((n*255).astype(np.uint8)).resize((S,S),Image.BICUBIC))/255*amp; tot+=amp; amp*=0.55
    return out/tot
def sample(img,xx,yy):
    xx=np.clip(xx,0,S-1).astype(int); yy=np.clip(yy,0,S-1).astype(int); return img[yy,xx]
def to_rgba(I,warm=1.0):
    I=np.clip(I,0,1.6)
    r=np.clip(I*1.9,0,1); g=np.clip(I*1.5-0.18,0,1)*0.92; b=np.clip(I*1.7-1.0,0,1)*0.8
    a=np.clip(I*1.25,0,1)
    return Image.fromarray((np.dstack([r,g,b,a])*255).astype(np.uint8),'RGBA')
dx=(x-S/2)/(S/2); dy=(y-S/2)/(S/2)
for k in range(5):
    rng=np.random.default_rng(500+k)
    wx=fbm(600+k,3)*2-1; wy=fbm(700+k,3)*2-1
    X=dx+wx*0.22; Y=dy+wy*0.22
    R=np.hypot(X,Y); A=np.arctan2(Y,X)
    n=rng.integers(3,6); base=rng.uniform(0,6.28)
    lobes=np.zeros_like(R)
    for i in range(n):
        ang=base+6.28*i/n+rng.uniform(-0.5,0.5); L=rng.uniform(0.45,0.95); w=rng.uniform(0.28,0.5)
        d=np.angle(np.exp(1j*(A-ang)))
        lobes=np.maximum(lobes,np.exp(-(d/w)**2)*np.clip(1-R/L,0,1)**0.9)
    turb=fbm(800+k,6)
    I=lobes*(0.55+0.8*turb)+np.exp(-(R/0.16)**2)*1.3
    I*=np.clip(1.15-R,0,1)
    to_rgba(I).filter(ImageFilter.GaussianBlur(2)).save(f'mf_front{k+1}.png')
for k in range(4):
    rng=np.random.default_rng(900+k)
    u=x/S; v=(y-S/2)/(S/2)
    wv=(fbm(950+k,4)*2-1)*0.25
    width=(0.1+0.55*u**0.7*(1-u)**0.9)*rng.uniform(0.85,1.15)
    turb=fbm(990+k,5)
    flame=np.exp(-((v+wv*u)/(width*(0.7+0.6*turb)))**2)*np.clip(1-u,0,1)**0.6*(0.5+0.9*turb)
    core=np.exp(-((u/0.22)**2+(v/0.07)**2))*1.4
    I=(flame+core)*np.clip(u/0.03,0,1)
    to_rgba(I).filter(ImageFilter.GaussianBlur(2.5)).save(f'mf_side{k+1}.png')
R=np.hypot(dx,dy)
g=np.exp(-(R/0.45)**2)
Image.fromarray((np.dstack([np.ones((S,S)),np.ones((S,S))*0.62,np.ones((S,S))*0.25,g])*255).astype(np.uint8),'RGBA').save('mf_glow.png')
sp=np.exp(-(R/0.12)**2)
Image.fromarray((np.dstack([np.ones((S,S)),np.ones((S,S))*0.85,np.ones((S,S))*0.55,sp])*255).astype(np.uint8),'RGBA').save('mf_spark.png')
print('ok')
