import numpy as np
from PIL import Image,ImageFilter
from scipy.ndimage import gaussian_filter as G
S='/tmp/claude-0/s/349205597810/scratchpad/ach/ref.png'
K=4
c=Image.open(S).convert('RGB').crop((1146-150,394,1146+150,694))
a=np.asarray(c).astype(np.float32);H,W=a.shape[:2]
yy,xx=np.mgrid[0:H,0:W];cx,cy=150,150
inside=np.hypot(xx-cx,yy-cy)<115
plank=(yy>222)
good=inside&~plank
sand=a[196:220,150:182].reshape(-1,3);sand=np.median(sand,0)
low=np.stack([G(np.where(good,a[...,i],0),7)/np.maximum(G(good.astype(np.float32),7),1e-3) for i in range(3)],-1)
rng=np.random.default_rng(3);n=G(rng.standard_normal((H,W)),(1.0,4));n/=n.std()
t=np.clip((yy-218)/14,0,1)[...,None]
fill=(low*(1-t)+sand*t)+n[...,None]*2.2
w=G(good.astype(np.float32),1.2)[...,None];w=np.where(good[...,None],np.clip((w-.5)*2,0,1),0)
out=a*w+fill*(1-w)
im=Image.fromarray(np.clip(out,0,255).astype(np.uint8)).crop((cx-113,cy-116,cx+113,cy+110)).resize((512,512),Image.LANCZOS).filter(ImageFilter.UnsharpMask(3,70,2))
im.save('items/crab.png')
