import sys;sys.path.insert(0,'/home/user/ggg/the-horizon/design/no_worlds')
import ball,w,numpy as np
from PIL import Image,ImageDraw
from scipy import ndimage as nd
S='/tmp/claude-0/s/616169558719/scratchpad/key/';aa=w.aa;N=2048;V=(-43,9,6)
key=np.asarray(Image.open(S+'phkey.png').convert('L')).astype(np.float32)/255
yy,xx=np.mgrid[0:N,0:N].astype(np.float32)
sd=lambda m:nd.distance_transform_edt(m>.5)-nd.distance_transform_edt(m<=.5)
def earth(cx,cy,Rout,wr,soft,view=V):
    n=int(2*Rout)+8;R=Rout-wr/2;X,Y,Z,r,d,c=ball.land(view,n,R,soft);a=np.maximum(c*aa(R-d),aa(wr/2-np.abs(d-R)));o=np.zeros((N,N),np.float32);x0=int(round(cx-n/2));y0=int(round(cy-n/2));o[y0:y0+n,x0:x0+n]=a;return o
def put(m,scale,dx,dy):
    return nd.affine_transform(m,[1/scale,1/scale],offset=[-dy/scale,-dx/scale],order=1)
k=8.0;cx,cy,r=160*k,96*k,80*k
def fin(a,name):
    b=np.argwhere(a>.08);y0,x0=b.min(0);y1,x1=b.max(0)+1;c=a[y0:y1,x0:x1];s=max(c.shape);m=int(s*.036);q=np.zeros((s+2*m,)*2,np.float32);oy=(s+2*m-c.shape[0])//2;ox=(s+2*m-c.shape[1])//2;q[oy:oy+c.shape[0],ox:ox+c.shape[1]]=c
    g=w.img(q,512);o=Image.new('RGBA',(512,512),(255,255,255,0));o.putalpha(g);o.save(name);print(name,g.getbbox())
if __name__=='__main__':
    dk=sd(key);circ=np.hypot(xx-cx,yy-cy);t=46
    fin(np.maximum(key*aa(circ-r+t*.5),earth(cx,cy,r,t,.010)),'Key_1.png')
    E=earth(800,800,760,46,.0068);K=put(key,.60,800,800);dK=sd(K);fin(np.maximum(E*aa(-dK-54),K),'Key_2.png')
    R=640;ccy=1300;E=earth(1024,ccy,R,50,.0075);th=130;w2=330;top=560;dc=np.hypot(xx-1024,yy-top)
    sh=np.where(yy<top,aa(th/2-np.abs(dc-w2)),aa(th/2-np.abs(np.abs(xx-1024)-w2)))*(yy<ccy);fin(np.maximum(sh*aa(np.hypot(xx-1024,yy-ccy)-R+6),E),'Key_3.png')
    fin(key,'Key_4.png')
