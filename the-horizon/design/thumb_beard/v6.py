import v3,v4,v5
from v5 import *
def cutq(x0,x1,p='zb/q.png'):
    z=np.asarray(Image.open(p).convert('RGB')).astype(float)/255;hh,ww=z.shape[:2];c=z[int(.24*hh):int(.93*hh),int(x0*ww):int(x1*ww)]
    r=c[...,1]/(np.maximum(c[...,0],c[...,2])+.03);al=1-np.clip((r-1.75)/.9,0,1);c=c.copy();c[...,1]=np.minimum(c[...,1],np.maximum(c[...,0],c[...,2])*1.22)
    im=toim(np.dstack([c,al]));a=im.getchannel('A').filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(.9));im.putalpha(a);return im.crop(a.point(lambda v:255 if v>60 else 0).getbbox())
ORD=[(30,5,14),(84,14,18),(150,36,24),(214,78,40),(255,150,86)]
def scene():
    return v3.world()
def make(out,dark=1.0,cs=ORD,bgc=OR,hl=1290,xs=(196,1712),tops=(70,55)):
    v4.ZB[:]=[cutq(.03,.455),cutq(.03,.455),cutq(.54,.965),cutq(.54,.965)]
    return comp(scene(),back2(bgc,cs,[(1,xs[0],tops[0],hl,False,0,0),(2,xs[1],tops[1],hl,False,0,0)]),out)
if __name__=='__main__':
    a=make('v6a.png');c=make('v6b.png',cs=[(26,5,14),(66,10,18),(118,26,22),(176,54,32),(236,120,66)]);show([a,c]);a.crop((0,0,960,820)).save('crop.jpg',quality=92)
