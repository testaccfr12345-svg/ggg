import os,sys
os.environ.setdefault('K','1')
from v10 import *
def cutg(path,box,cap=1.15):
    g=np.asarray(Image.open(path).convert('RGB')).astype(float)/255;hh,ww=g.shape[:2];c=g[int(box[1]*hh):int(box[3]*hh),int(box[0]*ww):int(box[2]*ww)]
    r=c[...,1]/(np.maximum(c[...,0],c[...,2])+.03);al=1-np.clip((r-1.75)/.9,0,1);c=c.copy();c[...,1]=np.minimum(c[...,1],np.maximum(c[...,0],c[...,2])*cap)
    im=toim(np.dstack([c,al]));a=im.getchannel('A').filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(.9));im.putalpha(a);return im.crop(a.point(lambda v:255 if v>60 else 0).getbbox())
ZB=cutg('zb/g1.png',(.28,.22,.74,.985));MB=cutg('zb/g2.png',(.02,.20,.80,.92))
def light(s,warm,cool,rim,lo=.12,pw=1.3):
    def f(c):
        h,w=c.shape[:2];x=np.linspace(0,1,w)[None,:,None];x=(x if s>0 else 1-x)**pw;y=np.linspace(0,1,h)[:,None,None]
        return np.clip(c*(np.array([.50,.80,1.15])*cool*(1-x)+np.array([1.30,1.0,.74])*warm*(lo+(1-lo)*x))*(1.12-.45*y)+rim*(1-x)*np.array([.02,.05,.09]),0,1)
    return f
def scene(p,out):
    q=dict(P0);q.update(p);q['zom']=[];s=world(q)
    for kind,i,x,yb,h,fl,v in p.get('zom',[]): put(s,zs[i],x,yb,h,fl,side(v,1 if fl else -1))
    fx=q['hut'][0]-q['hut'][2]*.42;gy=q['hut'][1];g=np.clip((yy-gy+4)/6,0,1)[...,None]
    pool=np.exp(-(((xx-fx)/620.)**2+((yy-gy-20)/150.)**2))[...,None]
    r=np.random.default_rng(8);n=Image.fromarray((r.random((60,480))*255).astype('uint8')).resize((W,H),Image.BICUBIC);n=np.asarray(n).astype(float)[...,None]/255-.5
    s=s+g*(np.array([.020,.040,.062])+pool*np.array([.34,.135,.035])*(1+n*.5)+n*np.array([.010,.018,.024]))
    zx,zy,zh=p['Z'];mx,my,mh=p['M']
    for x,y,h in ((zx,zy,zh),(mx+mh*.33,my,mh)):
        g=np.exp(-(((xx-x)/(h*.36))**2+((yy-y+4)/(h*.05))**2));s*=1-g[...,None]*.75
    put(s,ZB,zx,zy,zh,f=light(1,1.10,.55,1,.16,1.6));put(s,MB,mx,my,mh,f=light(-1,1.12,.45,1,.42,1.0))
    r=np.hypot((xx-960)/1300,(yy-560)/900);s=s*(1.03-.35*np.clip(r,0,1)**2.5)[...,None]
    im=Image.fromarray((np.clip(s,0,1)*255).astype('uint8')).resize((1920,1080),Image.LANCZOS);im.save(out+'.png')
    t=Image.new('RGB',(1600,1210),(24,24,26));t.paste(im.resize((1600,900),Image.LANCZOS),(0,0));t.paste(im.resize((526,296),Image.LANCZOS),(0,908));t.paste(im.resize((256,144),Image.LANCZOS),(540,908));t.save(out+'.jpg',quality=92)
V={'e':dict(moon=(925,215,118),far=600,mid=730,hut=(1015,872,285),ridge=[(1,1200,125,1),(3,600,105,0)],Z=(345,1150,1080),M=(1240,1085,775))}
if __name__=='__main__': scene(V[sys.argv[1]],'v13'+sys.argv[1])
