import numpy as np
from PIL import Image, ImageFilter
def noise(S,seed,scale=6,oct=5):
    r=np.random.default_rng(seed); out=np.zeros((S,S))
    for o in range(oct):
        n=r.random((scale*2**o+1,scale*2**o+1))
        out+=np.array(Image.fromarray((n*255).astype(np.uint8)).resize((S,S),Image.BICUBIC))/255/(1.7**o)
    out-=out.min(); return out/out.max()
def shade(th,alpha,S):
    th=np.clip(th,0,1)
    dark=np.array([42,2,4.]); mid=np.array([78,5,7.]); thin=np.array([112,12,12.])
    c=np.where(th[...,None]>0.5,mid+(dark-mid)*((th[...,None]-0.5)*2),thin+(mid-thin)*(th[...,None]*2))
    return Image.fromarray(np.dstack([np.clip(c,0,255),np.clip(alpha,0,1)*255]).astype(np.uint8),'RGBA')
def splat(seed,S=512,elong=0.0,pool=0.33,sat=60):
    rng=np.random.default_rng(seed)
    y,x=(np.mgrid[0:S,0:S]-S/2)/(S/2)
    xe=x/(1+elong); R=np.hypot(xe,y); A=np.arctan2(y,xe)
    nz=noise(S,seed,4); nz2=noise(S,seed+7,10)
    edge=pool*(0.82+0.3*nz)
    for k in range(rng.integers(3,6)):
        a=rng.uniform(-np.pi,np.pi); d=np.angle(np.exp(1j*(A-a)))
        edge=edge+pool*rng.uniform(0.1,0.35)*np.exp(-(d/rng.uniform(0.3,0.6))**2)
    body=np.clip((edge-R)/0.012,0,1)
    th=np.clip((edge-R)/edge,0,1)**0.6*(0.7+0.3*nz2)
    ring=np.exp(-((edge-R)/0.02)**2)*0.35
    m=body.copy(); T=th*body+ring*body
    for i in range(sat):
        if elong>0: a=rng.normal(0,0.32)
        else: a=rng.uniform(-np.pi,np.pi)
        d=rng.uniform(pool*0.9,0.95)**0.8; r=rng.uniform(0.004,0.03)*(1-d*0.6)
        cx,cy=np.cos(a)*d*(1+elong),np.sin(a)*d
        st=1+rng.uniform(0.5,2.5)*d*(1+2*elong)
        ux,uy=np.cos(a),np.sin(a)
        px,py=x-cx,y-cy; along=px*ux+py*uy; perp=-px*uy+py*ux
        dd=np.hypot(along/(r*st),perp/r)
        drop=np.clip((1-dd)/0.15,0,1)
        tail=np.exp(-(perp/(r*0.35))**2)*np.clip(-along/(r*st*3),0,1)*np.clip(1+along/(r*st*3+0.02),0,1)*(rng.random()<0.5)
        m=np.maximum(m,np.maximum(drop,tail*0.9)); T=np.maximum(T,drop*0.55)
    alpha=m*(0.9+0.1*nz2)
    return shade(T,alpha,S).filter(ImageFilter.GaussianBlur(0.7))
for k in range(3): splat(10+k).save(f'blood_splat{k+1}.png')
for k in range(2): splat(40+k,elong=0.9,pool=0.16,sat=110).save(f'blood_spray{k+1}.png')
S=256; y,x=(np.mgrid[0:S,0:S]-S/2)/(S/2); R=np.hypot(x,y)
nz=noise(S,77,3)
puff=np.clip(1-R,0,1)**1.5*(0.45+0.75*nz)
Image.fromarray(np.dstack([np.full((S,S),120),np.full((S,S),10),np.full((S,S),12),np.clip(puff,0,1)*255]).astype(np.uint8),'RGBA').filter(ImageFilter.GaussianBlur(2)).save('blood_mist.png')
d=np.clip((0.8-R)/0.08,0,1); hl=np.exp(-(((x+0.3)**2+(y+0.3)**2)/0.03))*0.5
rgb=np.dstack([95+hl*140,6+hl*60,8+hl*60])
Image.fromarray(np.dstack([np.clip(rgb,0,255),d*255]).astype(np.uint8),'RGBA').save('blood_drop.png')
w=splat(90,S=256,pool=0.42,sat=12); a=np.array(w).astype(float)
hole=np.exp(-(R/0.16)**2); a[...,:3]=a[...,:3]*(1-hole[...,None]*0.85); a[...,3]=np.maximum(a[...,3],hole*255)
Image.fromarray(a.astype(np.uint8),'RGBA').save('blood_wound.png')
