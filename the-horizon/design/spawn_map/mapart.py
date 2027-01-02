from PIL import Image, ImageFilter, ImageDraw, ImageChops
import numpy as np
S='/tmp/claude-0/s/616169558719/scratchpad/'
m=Image.open(S+'map/real_map.jpg').convert('RGB')
W,H=m.size
a=np.asarray(m).astype(float)
def px(x,z): return 572+(x+2600)*.07625, 250+(z+9199)*.07717
isl={'grass':(2764,2690,468),'jungle':(5810,5469,880),'savannah':(1960,6671,900),'swamp':(7976,52,880),'snow':(900,-5200,360)}
for k,(x,z,r) in isl.items(): print(k,[round(v) for v in px(x,z)],round(r*.077))
# paper alpha: black outside
lum=np.asarray(m.convert('L')).astype(float)
al=np.clip((np.asarray(Image.fromarray(lum.astype('uint8')).filter(ImageFilter.GaussianBlur(1.2))).astype(float)-26)/22,0,1)
inner=np.zeros((H,W)); inner[60:H-60,50:W-50]=1
al=np.maximum(al,inner)
Image.merge('RGBA',(*m.split(),Image.fromarray((al*255).astype('uint8')))).save(S+'solo/map_paper.png')
bg=m.crop((60,500,1580,1355)).resize((1920,1080)).filter(ImageFilter.GaussianBlur(34))
bg.save(S+'solo/map_bg.png')
im=Image.open(S+'solo/map_paper.png'); arr=np.asarray(im).astype(float).copy()
yy,xx=np.mgrid[0:H,0:W]
off=[(-4430,992,342),(-6062,66,342),(864,630,810),(-1276,2434,504),(900,-5200,360),(2800,-5202,324),(3666,632,504),(640,3420,468),(-2600,-9199,900),(3800,-9199,950),(-6601,5598,900),(-3400,5700,860),(-674,7932,920),(2051,8409,439),(4000,8398,439),(8447,5712,439),(5763,2762,439),(7729,3565,439),(5682,-1523,430),(-4648,-3844,468),(5504,-4476,396)]
for x,z,r in off:
    cx,cy=px(x,z); R=r*.077*1.5+14; d=np.hypot(xx-cx,yy-cy)
    ring=(d>R)&(d<R+14); col=np.median(arr[ring][:,:3],0)
    k=np.clip((R-d)/12,0,1)[...,None]*.52
    arr[...,:3]=arr[...,:3]*(1-k)+col*k
Image.fromarray(arr.astype('uint8')).save(S+'solo/map_paper.png')
