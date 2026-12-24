# logo C: flat two-colour block print: the same letters, the I is the spear. flat.py <spear.png> <out.png>
import sys,numpy as np; sys.path.insert(0,'/home/user/ggg/the-horizon/design/discord/logo'); import glyphs as GL
from PIL import Image,ImageDraw; from scipy.ndimage import gaussian_filter as gf, map_coordinates as mc
N=2048; Q=2; L,sx,W=GL.word(); FW=W/.86; X0=-W/2; BASE=.735; BG,INK=np.array((233,185,73.)),np.array((26,24,18.)); rs=np.random.default_rng(8)
ux=lambda x:(x/FW+.5)*N; uy=lambda y:(BASE-y/FW)*N
def draw(items):
    a=Image.new('L',(N*Q,N*Q),0); d=ImageDraw.Draw(a)
    for (n,x,c),k,yk,x0,y0 in items:
        for i,p in enumerate(c): d.polygon([(ux(x0+(x+u)*k)*Q,uy(y0+v*yk)*Q) for u,v in p],fill=0 if i else 255)
    return np.asarray(a.resize((N,N),Image.LANCZOS),float)/255
TL,tw=GL.the(); m=np.maximum(draw([(l,1,GL.YS,X0,0) for l in L]),draw([(l,.30,.46,X0+.02,GL.YS+.20) for l in TL]))
n1,n2=[(lambda q:q/q.std())(gf(rs.standard_normal((N,N)),30)) for _ in 'ab']; f1,f2=[(lambda q:q/q.std())(gf(rs.standard_normal((N,N)),3)) for _ in 'ab']; yy,xx=np.mgrid[0:N,0:N].astype(float); m=np.clip((gf(mc(m,[yy+n1*2.6+f1*.45,xx+n2*2.6+f2*.45],order=1),1.4)-.42)/.16,0,1)
a=Image.open(sys.argv[1]).convert('RGBA').resize((N,N),Image.LANCZOS); a=np.asarray(a,float)/255; dx=int(ux(X0+sx)-N/2); dy=int(.005*N); a=np.roll(np.roll(a,dx,1),dy,0); al=gf(a[...,3],1.5); g=gf(a[...,:3].mean(-1),2.6); out=np.clip((gf(al,9)-.10)/.05,0,1); sil=np.clip((al-.45)/.1,0,1); hi=np.clip((g-float(np.quantile(g[al>.9],.50)))/.035,0,1)*np.clip((gf(al,4)-.80)/.1,0,1)
from scipy.ndimage import label; lb,nn=label(hi>.5); sz=np.bincount(lb.ravel()); hi=hi*gf((sz[lb]>2600).astype(float)*(lb>0),1.2).clip(0,1); hi=np.clip((hi-.25)/.4,0,1)
im=np.broadcast_to(BG,(N,N,3)).copy(); im=im*(1-m[...,None])+INK*m[...,None]; im=im*(1-out[...,None])+BG*out[...,None]; k=sil*(1-hi); im=im*(1-k[...,None])+INK*k[...,None]
Image.fromarray(im.clip(0,255).astype('u1')).resize((1024,1024),Image.LANCZOS).save(sys.argv[2])
