import numpy as np,glob,sys
from PIL import Image,ImageFilter,ImageDraw
from comp import *
def key(p,box=None):
    im=Image.open(p).convert('RGB')
    if box: W0,H0=im.size;im=im.crop([int(box[0]*W0),int(box[1]*H0),int(box[2]*W0),int(box[3]*H0)])
    return np.asarray(im).astype(float)/255
def cutgreen(a):
    ex=a[...,1]-np.maximum(a[...,0],a[...,2]);al=1-np.clip((ex-.04)/.14,0,1);c=a.copy();c[...,1]=np.minimum(c[...,1],np.maximum(c[...,0],c[...,2])*1.02);return np.dstack([c,al])
def toim(a): return Image.fromarray((np.clip(a,0,1)*255).astype('uint8'),'RGBA')
hf=sorted(glob.glob('hut/*.png'));zf=sorted(glob.glob('zom/*.png'))
hut=toim(cutgreen(key(hf[1],(.36,.10,.75,.738))))
zc=key(zf[-3]);zm=key(zf[-1])
ZX=[(.0,.165),(.205,.38),(.42,.59),(.62,.80),(.81,.995)]
zs=[]
for a,b in ZX:
    x0,x1=int(a*zc.shape[1]),int(b*zc.shape[1]);y0,y1=int(.30*zc.shape[0]),int(.70*zc.shape[0])
    c=zc[y0:y1,x0:x1];ex=c[...,1]-np.maximum(c[...,0],c[...,2]);al=1-np.clip((ex-.10)/.12,0,1);c=c.copy();c[...,1]=np.minimum(c[...,1],np.maximum(c[...,0],c[...,2])*1.1)
    im=toim(np.dstack([c,al]));im=im.crop(im.getchannel('A').point(lambda v:255 if v>60 else 0).getbbox());zs.append(im)
def paste(s,im,x,y,h,flip=False,f=None):
    im=im.resize((max(1,round(im.width*h/im.height)),h),Image.LANCZOS)
    if flip: im=im.transpose(Image.FLIP_LEFT_RIGHT)
    a=np.asarray(im).astype(float)/255;rgb=a[...,:3];al=a[...,3:4]
    if f: rgb=f(rgb)
    x=int(x-im.width/2);y=int(y-h);X0,Y0=max(x,0),max(y,0);X1,Y1=min(x+im.width,W),min(y+h,H)
    if X1<=X0 or Y1<=Y0: return
    r=rgb[Y0-y:Y1-y,X0-x:X1-x];l=al[Y0-y:Y1-y,X0-x:X1-x];s[Y0:Y1,X0:X1]=s[Y0:Y1,X0:X1]*(1-l)+r*l
def ridge(s,f,col,soft=1.2,grad=None):
    y=np.arange(H)[:,None];e=f(np.arange(W))[None,:];a=np.clip((y-e)/soft,0,1)[...,None];c=np.array(col)[None,None]
    if grad is not None: c=lerp(np.array(col),np.array(grad),np.clip((y-e)/260,0,1)[...,None])
    return s*(1-a)+c*a
def noise(seed,scale,amp):
    r=np.random.default_rng(seed);n=int(W/scale)+4;v=r.uniform(-1,1,n);x=np.arange(W)/scale;i=x.astype(int);t=x-i;return amp*lerp(v[i],v[i+1],t)
