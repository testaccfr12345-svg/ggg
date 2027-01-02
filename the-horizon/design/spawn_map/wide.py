from PIL import Image, ImageFilter
import numpy as np
from scipy import ndimage as nd
S='/tmp/claude-0/s/616169558719/scratchpad/'
Y0,Y1,X0,X1=62,1764,52,1590
raw=np.asarray(Image.open(S+'solo/map_paper.png').convert('RGB')).astype(np.float32)
m=raw.copy()
def px(x,z): return 572+(x+2600)*.07625, 250+(z+9199)*.07717
I=[(-4430,992,342),(-6062,66,342),(864,630,810),(-1276,2434,504),(900,-5200,360),(2800,-5202,324),(3666,632,504),(2764,2690,468),(640,3420,468),(-2600,-9199,900),(3800,-9199,950),(-6601,5598,900),(-3400,5700,860),(1960,6671,900),(-674,7932,920),(2051,8409,439),(4000,8398,439),(5810,5469,880),(8447,5712,439),(5763,2762,439),(7729,3565,439),(7976,52,880),(5682,-1523,430),(-4648,-3844,468),(5504,-4476,396)]
C=[(*px(x,z),r*.077*1.55+18) for x,z,r in I]+[(1380,1592,128)]
H,W=m.shape[:2]; yy,xx=np.mgrid[0:H,0:W]
bad=np.zeros((H,W),bool)
for x,y,r in C: bad|=np.hypot(xx-x,yy-y)<r
ok=(~bad).astype(np.float32); ok[:Y0]=0; ok[Y1:]=0; ok[:,:X0]=0; ok[:,X1:]=0
low=np.dstack([nd.gaussian_filter(m[...,c]*ok,45)/np.maximum(nd.gaussian_filter(ok,45),1e-4) for c in range(3)])
hi=m-low
# detail for the holes comes from clean paper
patch=hi[690:890,480:1080]
t=np.tile(np.block([[[patch],[patch[:,::-1]]],[[patch[::-1]],[patch[::-1,::-1]]]]) if False else np.concatenate([np.concatenate([patch,patch[:,::-1]],1),np.concatenate([patch[::-1],patch[::-1,::-1]],1)],0),(6,2,1))[:H,:W]
k=np.clip(nd.gaussian_filter(bad.astype(np.float32),6)*2-.4,0,1)[...,None]
clean=low+hi*(1-k)+t*k
real=m[Y0:Y1,X0:X1]; lo=low[Y0:Y1,X0:X1]; de=(hi*(1-k)+t*k)[Y0:Y1,X0:X1]; w=X1-X0
mean=lo.reshape(-1,3).mean(0)
okk=ok[Y0:Y1,X0:X1,None]
cm=nd.gaussian_filter1d((de*okk).sum(0)/np.maximum(okk.sum(0),1),2,axis=0)[None]; e=np.clip(1-np.minimum(np.arange(w),w-1-np.arange(w))/60,0,1)[None,:,None]
de=de-cm*np.minimum(e*3,1); real=real-cm*np.minimum(e*3,1)
def ext(left):
    n=w+260 if left else w
    L=np.concatenate([lo[:,::-1],lo],1) if left else np.concatenate([lo[:,::-1],lo],1)
    D=np.concatenate([de[:,::-1],de],1)
    L,D=L[:,:n],D[:,:n]                     # distance from the seam grows with x
    other=np.roll(lo[::-1],-520,1); other=np.concatenate([other,other[:,::-1]],1)[:,:n]
    d=np.arange(n,dtype=np.float32); f=np.clip((d-10)/300,0,1); f=f*f*(3-2*f)
    base=L*(1-f)[None,:,None]+(mean+(other-mean)*.55)*f[None,:,None]
    e=base+D
    return e[:,::-1] if left else e
# calm the dark old rim on the real map near the seams
x=np.arange(w,dtype=np.float32); rim=np.clip(1-np.minimum(x,w-1-x)/210,0,1)**1.2
def calm(img,lowpart,r): return img+(mean-lowpart)*(r*.75)[None,:,None]
real=calm(real,lo,rim); lo=calm(lo,lo,rim)
wide=np.concatenate([ext(True)[:, :],real,ext(False)],1)
for q in (w+260,2*w+260):
    for sg,R in ((40,170),(9,60),(2,14)):
        l=nd.gaussian_filter1d(wide[:,q-6:q].mean(1),sg,axis=0); r=nd.gaussian_filter1d(wide[:,q:q+6].mean(1),sg,axis=0); st=(r-l)/2
        f=np.linspace(0,1,R)**1.5
        wide[:,q-R:q]+=st[:,None]*f[None,:,None]; wide[:,q:q+R]-=st[:,None]*f[::-1][None,:,None]
    print('step',np.abs(wide[:,q-3:q].mean(1)-wide[:,q:q+3].mean(1)).mean().round(2),'normal',np.abs(wide[:,q-103:q-100].mean(1)-wide[:,q-100:q-97].mean(1)).mean().round(2))
out=Image.fromarray(np.clip(wide,0,255).astype('uint8')); print(out.size,'map starts at',w+260)
out.save(S+'solo/map_wide.png'); out.filter(ImageFilter.GaussianBlur(20)).save(S+'solo/map_wblur.png'); out.resize((out.width//3,out.height//3)).save(S+'solo/chk.jpg')
