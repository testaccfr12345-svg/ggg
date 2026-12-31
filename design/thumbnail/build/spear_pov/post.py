import numpy as np,sys
from PIL import Image,ImageDraw,ImageFont
from scipy.ndimage import gaussian_filter as gf,map_coordinates as mc
D='/tmp/claude-0/s/349205597810/scratchpad/fin/';a=np.asarray(Image.open(D+sys.argv[1]).convert('RGB')).astype('f4')/255;H,W=a.shape[:2];k=W/1920;BL=float(__import__('os').environ.get('BL','1'))
def grade(a):
    l=a@np.array([.3,.59,.11],'f4');br=a*np.clip((l-.62)/.3,0,1)[...,None];b=np.stack([gf(br[...,i],10*k)*.22*BL+gf(br[...,i],42*k)*.30*BL for i in range(3)],-1);a=1-(1-a)*(1-b)
    a=np.clip(a,0,1);a=a+.16*(a*a*(3-2*a)-a)*1.6;l=(a@np.array([.3,.59,.11],'f4'))[...,None];o_=np.clip((a[...,0:1]-a[...,2:3])*1.6-.55,0,1);a=l+(a-l)*(1.10-.22*o_)
    y,x=np.mgrid[0:H,0:W];r=np.hypot((x-W*.5)/(W*.62),(y-H*.5)/(H*.72));a=a*(1-.34*np.clip(r-.45,0,1)**1.5)[...,None];s=np.stack([gf(a[...,i],1.1*k) for i in range(3)],-1);return np.clip(a+(a-s)*.35,0,1)
g=grade(a);Image.fromarray((g*255+.5).astype('u1')).save(D+sys.argv[2])
if len(sys.argv)>3:
    rs=np.random.default_rng(6);Q=2;m=Image.new('L',(W*Q,H*Q),0);d=ImageDraw.Draw(m)
    def line(t,x0,x1,y,ex=0):
        f=ImageFont.truetype(D+'Oswald.ttf',100);f.set_variation_by_axes([700]);w=f.getbbox(t);s=(x1-x0)*k*Q/(w[2]-w[0])*100;f=ImageFont.truetype(D+'Oswald.ttf',int(s));f.set_variation_by_axes([700]);w=f.getbbox(t);d.text((x0*k*Q-w[0],y*k*Q-w[1]),t,font=f,fill=255);return y+(w[3]-w[1])/k/Q
    line('BEHIND YOU!',768,1428,int(__import__('os').environ.get('TY','868')));m=np.asarray(m.resize((W,H),Image.LANCZOS)).astype('f4')/255
    n=lambda s:(lambda q:q/q.std())(gf(rs.standard_normal((H,W)).astype('f4'),s*k));yy,xx=np.mgrid[0:H,0:W].astype('f4');t=mc(m,[yy+n(9)*2.6*k+n(2.2)*1.1*k,xx+n(9)*2.6*k+n(2.2)*1.1*k],order=1);t=np.clip((gf(t,.8*k)-.42)/.2,0,1);wear=np.clip(1-.7*np.clip(n(2.5)*.6+n(24)*.6-1.75,0,1),0,1);t=t*wear
    sh=np.clip(gf(np.roll(t,(int(6*k),int(4*k)),(0,1)),6*k)*.75+gf(m,26*k)*.75,0,.88);o=g*(1-sh[...,None]);c=np.array([.955,.90,.79],'f4')*(1-.10*np.clip(n(6)*.5,0,1))[...,None];o=o*(1-t[...,None])+c*t[...,None];Image.fromarray((np.clip(o,0,1)*255+.5).astype('u1')).save(D+sys.argv[3])
