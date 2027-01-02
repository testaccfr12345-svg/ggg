import numpy as np
from PIL import Image, ImageFilter, ImageDraw
N=1024
rng=np.random.default_rng(7)
y,x=np.mgrid[0:N,0:N]; cx=cy=N/2
dx=(x-cx)/N; dy=(y-cy)/N; r=np.hypot(dx,dy); th=np.arctan2(dy,dx)
def angnoise(k,amp,seed):
    g=np.random.default_rng(seed); out=np.zeros_like(th)
    for f in range(1,k+1):
        out+=g.normal()*amp/f*np.cos(f*th+g.uniform(0,6.28))
    return out
def fbm(scale,seed,oct=5):
    g=np.random.default_rng(seed); out=np.zeros((N,N))
    for o in range(oct):
        s=int(scale*2**o); a=0.5**o
        small=g.random((s,s))
        img=Image.fromarray((small*255).astype(np.uint8)).resize((N,N),Image.BICUBIC)
        out+=a*np.asarray(img)/255
    return out/ (2-0.5**(oct-1))
n1=fbm(6,1); n2=fbm(12,2)
# radii with irregular edges
r_core=0.055+angnoise(9,0.012,3)
r_crater=0.115+angnoise(11,0.02,4)+ (n1-0.5)*0.03
r_chip=0.17+angnoise(13,0.035,5)+(n2-0.5)*0.05
r_soot=0.30+angnoise(6,0.03,6)
core=np.clip((r_core-r)/0.006,0,1)
crater=np.clip((r_crater-r)/0.012,0,1)
chip=np.clip((r_chip-r)/0.01,0,1)
soot=np.clip(1-(r/r_soot),0,1)**2.2
# chipped light flecks inside chip zone (fresh material)
fleck=((n2>0.55)&(chip>0.5)&(crater<0.5)).astype(float)
fleck=np.asarray(Image.fromarray((fleck*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)))/255
# colour (grayscale value) and alpha
val=np.full((N,N),0.0)
a=np.zeros((N,N))
# soot halo
a=np.maximum(a,soot*0.45); val=np.where(soot>0,0.12,val)
# chipped zone: lighter fresh material
chipv=0.62+0.25*(n1-0.5)
a=np.where(chip>0,np.maximum(a,chip*0.85),a); val=np.where(chip>0, chipv*chip+val*(1-chip), val)
val=np.where(fleck>0, val*(1-fleck)+0.92*fleck, val); a=np.maximum(a,fleck*0.9)
# crater: darker, shaded (light from top-left)
shade=0.5+0.35*(dx*-0.7+dy*-0.7)/np.maximum(r,1e-4)*np.clip(r/0.11,0,1)
craterv=0.18+0.18*shade+0.08*(n2-0.5)
val=np.where(crater>0, craterv*crater+val*(1-crater), val); a=np.where(crater>0,np.maximum(a,crater),a)
# core: near black
val=val*(1-core)+0.02*core; a=np.maximum(a,core)
# radial cracks
img=Image.new('L',(N,N),0); d=ImageDraw.Draw(img)
g=np.random.default_rng(11)
for k in range(9):
    ang=g.uniform(0,2*np.pi); rr=0.10; pts=[]
    L=g.uniform(0.22,0.40)
    while rr<L:
        ang+=g.normal()*0.18; pts.append((cx+np.cos(ang)*rr*N, cy+np.sin(ang)*rr*N)); rr+=g.uniform(0.015,0.03)
    w=int(g.uniform(3,6))
    for i in range(len(pts)-1):
        d.line([pts[i],pts[i+1]],fill=255,width=max(1,int(w*(1-i/len(pts)))))
crack=np.asarray(img.filter(ImageFilter.GaussianBlur(0.8)))/255
val=val*(1-crack)+0.05*crack; a=np.maximum(a,crack*0.9)
rgb=(np.clip(val,0,1)*255).astype(np.uint8)
alpha=(np.clip(a,0,1)*255).astype(np.uint8)
im=Image.fromarray(np.dstack([rgb,rgb,rgb,alpha]),'RGBA').resize((512,512),Image.LANCZOS)
im.save('BulletHole.png')
# preview: on concrete grey, dirt brown, wood, dark; big + real size
def bg(col,tex_seed):
    t=fbm(20,tex_seed)[:512,:512] if False else None
    b=Image.new('RGB',(512,512),col)
    nz=(np.random.default_rng(tex_seed).random((512,512))*30-15).astype(int)
    arr=np.clip(np.asarray(b).astype(int)+nz[:,:,None],0,255).astype(np.uint8)
    return Image.fromarray(arr)
cols=[('concrete',(140,140,135)),('dirt',(110,85,60)),('wood',(150,110,70)),('metal',(70,75,80))]
P=Image.new('RGB',(4*300,300+90),(20,20,20)); dd=ImageDraw.Draw(P)
for i,(n,c) in enumerate(cols):
    b=bg(c,i); b.alpha_composite if False else None
    bb=b.convert('RGBA'); bb.alpha_composite(im); P.paste(bb.convert('RGB').resize((300,300)),(i*300,0))
    dd.text((i*300+8,6),n,fill=(255,255,0))
    small=b.resize((90,90)).convert('RGBA'); hs=im.resize((26,26),Image.LANCZOS); small.alpha_composite(hs,(32,32))
    P.paste(small.convert('RGB'),(i*300+105,300))
P.save('BulletHole_preview.png'); print('ok')
