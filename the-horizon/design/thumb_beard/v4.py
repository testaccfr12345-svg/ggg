import v3
from v3 import *
_z=np.asarray(Image.open('zb/a.png').convert('RGB')).astype(float)/255
def cutz(x0,x1):
    hh,ww=_z.shape[:2];c=_z[int(.32*hh):int(.70*hh),int(x0*ww):int(x1*ww)]
    r=c[...,1]/(np.maximum(c[...,0],c[...,2])+.03);al=1-np.clip((r-1.75)/.9,0,1);c=c.copy();c[...,1]=np.minimum(c[...,1],np.maximum(c[...,0],c[...,2])*1.22)
    im=toim(np.dstack([c,al]));a=im.getchannel('A').filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(.8));im.putalpha(a);return im.crop(a.point(lambda v:255 if v>60 else 0).getbbox())
ZB=[cutz(.015,.23),cutz(.275,.485),cutz(.515,.725),cutz(.79,.998)]
def back(bgc,items,mul=(.92,.80,.66),fog=.0):
    yy,xx=np.mgrid[0:H,0:W];bg=np.ones((H,W,3))*np.array(bgc)/255;r=np.hypot((xx-960)/1250.,(yy-420)/900.);bg=bg*(1.04-.22*np.clip(r,0,1)**2)[...,None];b0=bg.copy()
    for k,x,top,h,fl,m,fg in items:
        im=ZB[k].resize((int(ZB[k].width*h/ZB[k].height),h),Image.LANCZOS)
        def f(c):
            y=np.linspace(0,1,c.shape[0])[:,None,None];l=c.mean(2,keepdims=True);c=c*np.array(mul)*m*(1.12-.75*np.clip((y-.18)/.5,0,1));return c*(1-fg)+np.array(bgc)/255*.55*fg
        paste(bg,im,x,top+h,h,fl,f=f)
    return bg
def comp(w,bg,out,shade=.5):
    c=v3.compose(w,(0,0,0),'/tmp/claude-0/s/616169558719/scratchpad/th2/_k.png',shade);k=np.asarray(c).astype(float)/255;al=M[...,3:4]
    sh=np.asarray(Image.fromarray((al[...,0]*255).astype('uint8')).filter(ImageFilter.GaussianBlur(34))).astype(float)[...,None]/255
    o=np.clip(bg*(1-sh*.45)*(1-al)+k,0,1);im=Image.fromarray((o*255).astype('uint8'));im.save(out);return im
def show(ims,out='s.jpg'):
    s=Image.new('RGB',(1600,900+20+300),(24,24,26));s.paste(ims[0].resize((1600,900),Image.LANCZOS),(0,0))
    x=0
    for i in ims[1:]: s.paste(i.resize((526,296),Image.LANCZOS),(x,912));x+=537
    s.paste(ims[0].resize((256,144),Image.LANCZOS),(x,912));s.save(out,quality=92)
if __name__=='__main__':
    w=v3.world();O=(224,76,38);Y=(238,182,56)
    A=[(1,175,150,1080,False,1.0,.0),(2,1745,130,1080,False,1.0,.0)]
    a=comp(w,back(O,A),'v4a.png');b=comp(w,back(Y,A),'v4b.png')
    c=comp(w,back(O,[(0,190,150,1080,False,.8,.35),(3,1735,130,1080,False,.8,.35)]),'v4c.png')
    show([a,b,c])
