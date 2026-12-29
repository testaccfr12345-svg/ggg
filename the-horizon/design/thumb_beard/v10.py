# everything is laid out in 1920x1080 "design" units, drawn at K times that, then cropped
import numpy as np,comp,sys
from PIL import Image,ImageFilter,ImageDraw,ImageChops
import os
K=float(os.environ.get('K','1.45'))
comp.W,comp.H=W,H=int(1920*K),int(1080*K)
man=Image.open('man.png').resize((W,H),Image.LANCZOS);hair=np.asarray(Image.open('hair.png').resize((W,H),Image.LANCZOS)).astype(np.float32)/255
M=np.asarray(man).astype(np.float32)/255
import world as WW
WW.W,WW.H=W,H
from world import lerp,cutgreen,key,toim,zs
_h=np.asarray(WW.hut).astype(float);n=_h.shape[0];_y=np.arange(n)[:,None]/n;_x=np.arange(_h.shape[1])[None,:]/_h.shape[1]
_l=_h[...,:3].mean(2);k=((_y>.90)&(_x>.24)&(_l>62)&(_h[...,0]-_h[...,2]<60))|((_y>.965)&(_x>.20))|((_y>.90)&(_x>.20)&((_h[...,2]>_h[...,0]+6)|(_y>.975)))
k=k|((_y>.90)&(_x<=.24)&(_h[...,2]>_h[...,0]-3)&(_l<150));a=_h[...,3].copy();a[k]=0;_h[...,3]=a;HUT=Image.fromarray(_h.astype('uint8'),'RGBA');HUT.putalpha(HUT.getchannel('A').filter(ImageFilter.MedianFilter(5)))
_z=np.asarray(Image.open('zb/a.png').convert('RGB')).astype(float)/255
def cutz(x0,x1):
    hh,ww=_z.shape[:2];c=_z[int(.32*hh):int(.70*hh),int(x0*ww):int(x1*ww)];r=c[...,1]/(np.maximum(c[...,0],c[...,2])+.03);al=1-np.clip((r-1.75)/.9,0,1);c=c.copy();c[...,1]=np.minimum(c[...,1],np.maximum(c[...,0],c[...,2])*1.2)
    im=toim(np.dstack([c,al]));a=im.getchannel('A').filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(.8));im.putalpha(a);return im.crop(a.point(lambda v:255 if v>60 else 0).getbbox())
_f=np.asarray(Image.open('zb/f.png').convert('RGB')).astype(float)/255
def cutf(x0,x1):
    hh,ww=_f.shape[:2];c=_f[int(.29*hh):int(.85*hh),int(x0*ww):int(x1*ww)];r=c[...,1]/(np.maximum(c[...,0],c[...,2])+.03);al=1-np.clip((r-1.75)/.9,0,1);c=c.copy();c[...,1]=np.minimum(c[...,1],np.maximum(c[...,0],c[...,2])*1.15)
    im=toim(np.dstack([c,al]));a=im.getchannel('A').filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(.8));im.putalpha(a);return im.crop(a.point(lambda v:255 if v>60 else 0).getbbox())
FIGHT=[cutf(.05,.33),cutf(.37,.90)]
def lit(warm,cool,s,lo=.30):
    def f(c):
        w=np.linspace(0,1,c.shape[1])[None,:,None];w=(w if s>0 else 1-w)**1.1;y=np.linspace(0,1,c.shape[0])[:,None,None]
        return np.clip(c*(np.array([.55,.80,1.0])*cool*(1-w)+np.array([1.55,1.02,.56])*warm*(lo+(1-lo)*w))*(1.10-.35*y),0,1)
    return f
FZ=[cutz(.015,.23),cutz(.275,.485),cutz(.515,.725),cutz(.79,.998)]
yy,xx=np.mgrid[0:H,0:W];yy=(yy/K).astype(np.float32);xx=(xx/K).astype(np.float32);X=np.arange(W)/K
def put(s,im,x,y,h,fl=False,f=None): WW.paste(s,im,x*K,y*K,int(h*K),fl,f)
def ns(seed,sc,amp):
    r=np.random.default_rng(seed);v=r.uniform(-1,1,int(1920/sc)+4);t=X/sc;i=t.astype(int);u=t-i;return amp*lerp(v[i],v[i+1],u)
def ridge(s,e,c0,c1,span=260):
    a=np.clip((yy-e[None,:])*K/1.2,0,1)[...,None];return s*(1-a)+lerp(np.array(c0),np.array(c1),np.clip((yy-e[None,:])/span,0,1)[...,None])*a
def side(lit,s=1):
    def f(c):
        l=(c@np.array([.4,.5,.1]))[...,None];w=np.linspace(0,1,c.shape[1])[None,:,None];w=w if s>0 else 1-w
        return np.array([.01,.025,.05])+l*np.array([.11,.17,.22])+lit*w**1.5*(l*np.array([1.5,.72,.28])+np.array([.10,.035,.005]))
    return f
def face(warm,cool=.35):
    def f(c):
        w=np.linspace(0,1,c.shape[1])[None,:,None]**1.1;y=np.linspace(0,1,c.shape[0])[:,None,None]
        return np.clip(c*(np.array([.55,.80,1.0])*cool*(1-w)+np.array([1.5,1.02,.55])*warm*(.30+.70*w))*(1.08-.35*y),0,1)
    return f
def world(p):
    mx,my,mr=p['moon'];y=np.clip(yy/1080,0,1)[...,None];s=np.where(y<.55,lerp(np.array([.035,.075,.19]),np.array([.11,.28,.47]),y/.55),lerp(np.array([.11,.28,.47]),np.array([.27,.55,.67]),(y-.55)/.45))
    r=np.random.default_rng(4);im=Image.new('L',(W,H));d=ImageDraw.Draw(im)
    for _ in range(420):
        a,b=r.uniform(0,W),r.uniform(0,H*.6);q=r.choice([.7,1.1,1.6,2.3],p=[.45,.3,.18,.07]);d.ellipse((a-q,b-q,a+q,b+q),fill=int(r.integers(130,255)))
    s=s+np.asarray(im).astype(float)[...,None]/255*np.array([.9,.86,.77])
    d=np.hypot(xx-mx,yy-my);a=np.clip((mr-d)*K+.5,0,1)[...,None];s=s+np.exp(-np.maximum(d-mr,0)/70)[...,None]*.35*np.array([.75,.85,1]);s=s*(1-a)+a*np.array([1,.95,.82])
    hx,hy,hh=p['hut'];fx,fy=hx-hh*.42,hy-hh*.14
    s=ridge(s,p['far']+ns(3,150,30)+ns(7,45,10),(.10,.29,.45),(.17,.44,.60));s=s+np.exp(-((yy-p['mid']+5)/70.)**2)[...,None]*np.array([.055,.11,.143])
    md=p['mid']+ns(11,190,14)+ns(5,40,5);s=ridge(s,md,(.035,.12,.22),(.07,.20,.31))
    s=s+np.exp(-(((xx-fx)/(hh*1.05))**2+((yy-fy)/(hh*.72))**2))[...,None]*np.array([1.2,.52,.10])
    for z,x,h,fl in p['ridge']: put(s,zs[z],x,md[int(x*K)]+5,h,fl,side(.05,1 if fl else -1))
    gr=hy-7+ns(21,160,6);s=ridge(s,gr,(.03,.07,.12),(.006,.014,.03),120)
    s=s+(np.exp(-(((xx-fx)/(hh*1.15))**2+((yy-hy-12)/(hh*.22))**2))*np.clip((yy-gr[None,:])/3,0,1))[...,None]*np.array([.75,.34,.09])
    e=np.clip(1.25-np.hypot((xx-fx-2)/(hh*.115),(yy-hy+hh*.028)/(hh*.030)),0,.25)[...,None]*4;s=s*(1-e)+np.array([.075,.035,.03])*e
    put(s,HUT,hx,hy,hh,f=lambda c:np.clip(c*1.8+np.array([.012,.03,.05]),0,1))
    s*=1-(np.exp(-(((xx-hx-30)/(hh*.55))**2+((yy-hy-1)/9)**2))*.75*(yy>hy-6))[...,None]
    s=s+np.exp(-(((xx-fx)/(hh*.23))**2+((yy-fy+25)/(hh*.29))**2))[...,None]*np.array([.32,.18,.06])
    for kind,i,x,yb,h,fl,v in p['zom']:
        t=np.clip((yy-yb)/(h*.3),0,1);sh=np.exp(-((xx-(x-(yy-yb)*1.4))/(h*.22))**2)*((yy>yb-3)&(t<1))*(1-t);s*=1-sh[...,None]*.65
        put(s,FZ[i] if kind=='F' else zs[i],x,yb,h,fl,face(v) if kind=='F' else side(v,1))
    if 'fight' in p:
        (zx,zy,zh),(mx_,my_,mh)=p['fight']
        for x,yb,h in ((zx,zy,zh),(mx_+mh*.45,my_,mh)):
            q=np.exp(-(((xx-x)/(h*.34))**2+((yy-yb+3)/(h*.045))**2));s*=1-q[...,None]*.7
        put(s,FIGHT[0],zx,zy,zh,f=lit(1.0,.38,1));put(s,FIGHT[1],mx_,my_,mh,f=lit(1.0,.34,-1,.42))
    return np.clip(s,0,1)
def eyes(a):
    x0,y0,x1,y1=[int(v*K) for v in (840,372,1072,474)];im=Image.fromarray((np.clip(a[y0:y1,x0:x1],0,1)*255).astype('uint8'))
    c=np.asarray(im).astype(float)/255;q=int(9*K)|1;skin=np.asarray(im.filter(ImageFilter.MaxFilter(q)).filter(ImageFilter.GaussianBlur(9*K))).astype(float)/255
    k=np.clip((c.mean(2)/skin.mean(2)-.42)/.20,0,1);k=k*k*(3-2*k);a=a.copy();a[y0:y1,x0:x1]=skin*k[...,None]+np.array([.045,.03,.03])*(1-k[...,None]);return a
def compose(p,bgc,crop,out,shade=.5):
    w=world(p);mx,my,mr=p['moon'];L=M[...,:3]@np.array([.3,.59,.11]);lo,hi=np.percentile(L[hair>.5],[2,99.5]);t=np.clip((L-lo)/(hi-lo),0,1)[...,None]
    sh=shade*np.clip((np.hypot(xx-mx,yy-my)-mr)/10,.12,1)[...,None];fade=np.clip((yy-620)/110.,0,1)[...,None];sh=sh*(1-.72*fade)
    ins=np.clip(w*lerp(1,.60+.85*t,sh)+t**2.4*.13*np.array([.6,.8,1])*(1-fade),0,1)
    sd=np.asarray(ImageChops.offset(Image.fromarray((hair*255).astype('uint8')),int(6*K),int(26*K)).filter(ImageFilter.GaussianBlur(26*K))).astype(float)[...,None]/255
    b=eyes(M[...,:3])**1.08;b=b*(1-sd*np.array([.375,.465,.525]))*lerp(1,np.array([.80,.66,.58]),np.clip((yy-760)/330.,0,1)[...,None]**1.1)
    body=np.clip((yy-742)/26.,0,1)*(1-np.exp(-((xx-960)/1.)**2)*0)
    lum=(b@np.array([.3,.59,.11]))[...,None];top=np.exp(-np.clip(yy-783,0,None)/26.)[...,None]
    fxg=np.exp(-(((xx-930)/420.)**2+((yy-930)/210.)**2))[...,None]
    dk=lum**1.5*np.array(p.get('body',(.40,.17,.12)))*(1+1.1*top+1.5*fxg);bw=body[...,None]*p.get('dk',1.);b=b*(1-bw)+dk*bw
    rgb=b*(1-hair[...,None])+ins*hair[...,None];al=M[...,3:4];r=np.hypot((xx-960)/1250.,(yy-420)/900.);bg=np.array(bgc)/255*(1.04-.22*np.clip(r,0,1)**2)[...,None]
    o=(np.clip(bg*(1-al)+rgb*al,0,1)*255).astype('uint8');x0,y0=crop;im=Image.fromarray(o).crop((int(x0*K),int(y0*K),int(x0*K)+1920,int(y0*K)+1080));im.save(out);return im
P0=dict(moon=(560,470,46),hut=(1125,985,365),far=640,mid=770,ridge=[(1,505,120,1),(3,1400,125,0)],zom=[('S',1,680,990,235,True,1.1),('F',1,800,1022,335,False,1.0)])
if __name__=='__main__':
    n=sys.argv[1];c={'1.45':(298,334),'1.25':(192,216),'1.35':(249,280)}[os.environ.get('K','1.25')]
    p=dict(P0);p.update(dk=.93,body=(.47,.185,.12),moon=(610,392,50) if K<1.3 else (585,440,47),zom=[],hut=(1115,942,300),fight=((752,975,300),(1062,975,298)),mid=765)
    a=compose(p,(226,78,38),c,n+'.png')
    s=Image.new('RGB',(1600,1210),(24,24,26));s.paste(a.resize((1600,900),Image.LANCZOS),(0,0));s.paste(a.resize((526,296),Image.LANCZOS),(0,908));s.paste(a.resize((256,144),Image.LANCZOS),(540,908));s.save(n+'.jpg',quality=92)
