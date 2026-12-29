from world import *
from PIL import ImageChops
MOON=(655,318,60)
_h=np.asarray(hut).astype(float);_n=_h.shape[0];_yy=np.arange(_n)[:,None]/_n;_xx=np.arange(_h.shape[1])[None,:]/_h.shape[1]
_l=_h[...,:3].mean(2);_sat=_h[...,0]-_h[...,2]
_kill=(_yy>.90)&(_xx>.24)&(_l>62)&(_sat<60);_kill|=(_yy>.90)&(_xx>.45)&((_h[...,2]>_h[...,0]+6)|(_yy>.975))
_a=_h[...,3].copy();_a[_kill]=0;_h[...,3]=_a
hut=Image.fromarray(_h.astype('uint8'),'RGBA');hut.putalpha(hut.getchannel('A').filter(ImageFilter.MedianFilter(5)))
def eyes(a):
    im=Image.fromarray((np.clip(a,0,1)*255).astype('uint8'));x0,y0,x1,y1=840,372,1072,474
    c=np.asarray(im.crop((x0,y0,x1,y1))).astype(float)/255;l=c.mean(2);skin=np.asarray(im.crop((x0,y0,x1,y1)).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(9))).astype(float)/255
    k=np.clip((l/skin.mean(2)-.42)/.20,0,1);k=k*k*(3-2*k);o=skin*k[...,None]+np.array([.045,.03,.03])*(1-k[...,None]);b=np.array(a);b[y0:y1,x0:x1]=o;return b

def zomb(lit,side):
    def f(rgb):
        l=(rgb@np.array([.4,.5,.1]))[...,None];w=np.linspace(0,1,rgb.shape[1])[None,:,None]
        if side<0: w=1-w
        return np.array([.01,.025,.05])+l*np.array([.22,.34,.44])*.5+lit*(w**1.5)*(l*np.array([1.5,.72,.28])+np.array([.10,.035,.005]))
    return f
def world(hx=1065,hy=905,hh=265):
    s=moon(sky(),*MOON);yy,xx=np.mgrid[0:H,0:W]
    far=noise(3,150,38)+noise(7,45,12);s=ridge(s,lambda x:630+far,(.10,.29,.45),grad=(.17,.44,.60))
    s=s+np.exp(-((yy-745)/70.)**2)[...,None]*np.array([.10,.20,.26])*.55
    mid=noise(11,190,14)+noise(5,40,5);md=lambda x:752+mid
    s=ridge(s,md,(.035,.12,.22),grad=(.07,.20,.31))
    fx,fy=hx-hh*.42,hy-hh*.14
    g=np.exp(-(((xx-fx)/270)**2+((yy-fy)/170)**2))[...,None];s=s+g*np.array([1,.43,.08])*1.25
    for z,x,h,fl in [(1,470,104,1),(4,545,112,1),(0,1345,104,0),(3,1420,112,0)]:
        paste(s,zs[z],x,md(None)[x]+5,h,fl,f=zomb(.05,1 if fl else -1))
    gr=lambda x:hy-7+noise(21,160,7)
    s=ridge(s,gr,(.03,.07,.12),grad=(.008,.02,.045))
    g2=np.exp(-(((xx-fx)/300)**2+((yy-hy-12)/52)**2))[...,None]*np.clip((yy-gr(None)[None,:])/3,0,1)[...,None];s=s+g2*np.array([1,.45,.12])*.7
    paste(s,hut,hx,hy,hh,f=lambda c:np.clip(c*1.7+np.array([.012,.03,.05]),0,1))
    # soft contact shadow so the hut sits in the ground
    s*=1-(np.exp(-(((xx-hx-30)/150)**2+((yy-hy-1)/9)**2))*.75*(yy>hy-6))[...,None]
    core=np.exp(-(((xx-fx)/62)**2+((yy-fy+25)/78)**2))[...,None];s=s+core*np.array([1,.55,.18])*.32
    for z,x,y,h in [(3,668,908,150),(1,752,914,158),(2,838,910,150)]:
        L=np.zeros((H,W));yy2=yy-y;m=(yy2>0)&(yy2<46);cx=x-(yy2)*1.5;L=np.exp(-((xx-cx)/34.)**2)*m*np.clip(1-yy2/46,0,1);s*=1-L[...,None]*.6
        paste(s,zs[z],x,y,h,True,f=zomb(1.25,1))
    return np.clip(s,0,1)
def compose(w,bgc,out,shade=.5,scale=1.0,dy=0):
    L=M[...,:3]@np.array([.3,.59,.11]);hm=hair>.5;lo,hi=np.percentile(L[hm],[2,99.5]);t=np.clip((L-lo)/(hi-lo),0,1)[...,None]
    yy,xx=np.mgrid[0:H,0:W]
    sh=shade*np.ones((H,W,1));d=np.hypot(xx-MOON[0],yy-MOON[1]);sh=sh*np.clip((d-MOON[2])/10,.12,1)[...,None]
    fade=np.clip((yy-640)/120.,0,1)[...,None];sh=sh*(1-.62*fade)
    ins=np.clip(w*lerp(1,.60+.85*t,sh)+t**2.4*.13*np.array([.6,.8,1])*(1-.95*fade),0,1)
    hi_=Image.fromarray((hair*255).astype('uint8'))
    shd=np.asarray(ImageChops.offset(hi_,6,26).filter(ImageFilter.GaussianBlur(26))).astype(float)[...,None]/255
    base=eyes(M[...,:3])**1.08;base=base*(1-shd*np.array([.50,.62,.70])*.75)
    base=base*lerp(1,np.array([.80,.66,.58]),np.clip((yy-760)/330.,0,1)[...,None]**1.1)
    rgb=base*(1-hair[...,None])+ins*hair[...,None];al=M[...,3:4]
    bg=np.ones((H,W,3))*np.array(bgc)/255
    r=np.hypot((xx-960)/1250.,(yy-420)/900.);bg=bg*(1.04-.22*np.clip(r,0,1)**2)[...,None]
    o=np.clip(bg*(1-al)+rgb*al,0,1);im=Image.fromarray((o*255).astype('uint8'));im.save(out);return im
if __name__=='__main__':
    w=world();C={'a':(238,182,56),'b':(224,76,38)}
    ims={k:compose(w,c,f'v3{k}.png') for k,c in C.items()}
    s=Image.new('RGB',(1600,1900),(24,24,26));s.paste(ims['b'].resize((1600,900),Image.LANCZOS),(0,0));s.paste(ims['b'].crop((560,560,1500,1080)).resize((1600,885),Image.LANCZOS),(0,910));s.save('s.jpg',quality=92)
