import numpy as np
from PIL import Image, ImageFilter, ImageDraw
N=1024
y,x=np.mgrid[0:N,0:N]; cx=cy=N/2
dx=(x-cx)/N; dy=(y-cy)/N; r=np.hypot(dx,dy); th=np.arctan2(dy,dx)
def angnoise(k,amp,seed,p=1.0):
    g=np.random.default_rng(seed); out=np.zeros_like(th)
    for f in range(1,k+1):
        out+=g.normal()*amp/f**p*np.cos(f*th+g.uniform(0,6.28))
    return out
def fbm(scale,seed,oct=5):
    g=np.random.default_rng(seed); out=np.zeros((N,N))
    for o in range(oct):
        s=int(scale*2**o); a=0.5**o
        img=Image.fromarray((g.random((s,s))*255).astype(np.uint8)).resize((N,N),Image.BICUBIC)
        out+=a*np.asarray(img)/255
    return out/(2-0.5**(oct-1))
grain=np.random.default_rng(9).random((N,N))
grain=np.asarray(Image.fromarray((grain*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.7)))/255
n1=fbm(8,1); n2=fbm(24,2); n3=fbm(48,3)
def edge(rad,w): return np.clip((rad-r)/w,0,1)
r_core=0.05+angnoise(14,0.010,3,0.8)+(n3-0.5)*0.012
r_crater=0.095+angnoise(16,0.016,4,0.8)+(n2-0.5)*0.03
r_chip=0.145+angnoise(20,0.03,5,0.7)+(n2-0.5)*0.07+(n3-0.5)*0.03
r_soot=0.33+angnoise(8,0.04,6)+(n1-0.5)*0.08
core=edge(r_core,0.004); crater=edge(r_crater,0.006); chip=edge(r_chip,0.004)
soot=np.clip(1-r/np.maximum(r_soot,0.05),0,1)**2.6*(0.6+0.8*(n2-0.5))
val=np.zeros((N,N)); a=np.zeros((N,N))
# soot / dust halo: dark, grainy
sa=np.clip(soot*0.42*(0.7+0.6*grain),0,1); a=np.maximum(a,sa); val[:]=0.10
# chipped zone: fresh material slightly lighter, patchy
patch=np.clip((n3-0.38)/0.1,0,1)
chipa=chip*(1-crater)*(0.45+0.45*patch)
chipv=0.78+0.18*(n2-0.5)+0.15*grain*patch
val=val*(1-chipa)+chipv*chipa; a=np.maximum(a,chipa)
# crater walls: shaded (lit from top-left), dark grainy
rr=np.clip(r/0.095,0,1)
light=np.clip(0.5+0.5*((-dx-dy)/np.maximum(r,1e-4))*0.707,0,1)
cv=0.07+0.22*rr*light+0.06*(grain-0.5)
val=val*(1-crater)+cv*crater; a=np.maximum(a,crater)
val=val*(1-core)+0.015*core; a=np.maximum(a,core)
# fine cracks
img=Image.new('L',(N,N),0); d=ImageDraw.Draw(img); g=np.random.default_rng(21)
for k in range(6):
    ang=g.uniform(0,2*np.pi); rr0=0.11; pts=[]; L=g.uniform(0.18,0.30)
    while rr0<L:
        ang+=g.normal()*0.12; pts.append((cx+np.cos(ang)*rr0*N, cy+np.sin(ang)*rr0*N)); rr0+=g.uniform(0.01,0.02)
    for i in range(len(pts)-1):
        w=max(1,int(round(3.2*(1-i/len(pts)))))
        d.line([pts[i],pts[i+1]],fill=255,width=w)
    if g.random()<0.6 and len(pts)>4:
        j=len(pts)//2; a2=ang+g.choice([-1,1])*0.6; p0=pts[j]; q=[p0]
        for s in range(4): a2+=g.normal()*0.15; p0=(p0[0]+np.cos(a2)*0.012*N,p0[1]+np.sin(a2)*0.012*N); q.append(p0)
        d.line(q,fill=180,width=1)
crack=np.asarray(img.filter(ImageFilter.GaussianBlur(0.6)))/255
val=val*(1-crack*0.9)+0.05*crack*0.9; a=np.maximum(a,crack*0.6)
rgb=(np.clip(val,0,1)*255).astype(np.uint8); al=(np.clip(a,0,1)*255).astype(np.uint8)
im=Image.fromarray(np.dstack([rgb,rgb,rgb,al]),'RGBA').resize((512,512),Image.LANCZOS)
im.save('BulletHole.png')
def bg(col,seed):
    nz=(np.random.default_rng(seed).random((512,512))*26-13).astype(int)
    return Image.fromarray(np.clip(np.full((512,512,3),col)+nz[:,:,None],0,255).astype(np.uint8))
cols=[('concrete',(140,140,135)),('dirt',(110,85,60)),('wood',(150,110,70)),('metal',(70,75,80))]
P=Image.new('RGB',(4*300,300+90),(20,20,20)); dd=ImageDraw.Draw(P)
dd.text((8,372),'top: close up   bottom: real size in game',fill=(200,200,200))
for i,(n,c) in enumerate(cols):
    tint=tuple(int(v*1.0) for v in c)
    t=im.copy(); arr=np.asarray(t).astype(float); 
    # decal tint: Color3 multiply by surface colour * 1.6 (so chips look like lighter surface)
    m=np.clip(np.array(c)/255*1.6,0,1); arr[:,:,:3]*=m; t=Image.fromarray(arr.astype(np.uint8),'RGBA')
    b=bg(c,i).convert('RGBA'); b.alpha_composite(t); P.paste(b.convert('RGB').resize((300,300)),(i*300,0)); dd.text((i*300+8,6),n,fill=(255,255,0))
    small=bg(c,i).resize((90,90)).convert('RGBA'); small.alpha_composite(t.resize((22,22),Image.LANCZOS),(34,34)); P.paste(small.convert('RGB'),(i*300+105,300))
P.save('BulletHole_preview.png'); print('ok')
