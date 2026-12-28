import sys;sys.dont_write_bytecode=True
sys.path[:0]=['/home/user/ggg/the-horizon/design/no_worlds','/home/user/ggg/the-horizon/design/join_key']
import keys as K,numpy as np
from scipy import ndimage as nd
N=K.N;xx,yy,aa=K.xx,K.yy,K.aa
def rr(x0,y0,x1,y1,rt,rb):
    r=np.where(yy<(y0+y1)/2,rt,rb);cx,cy=(x0+x1)/2,(y0+y1)/2;qx=np.abs(xx-cx)-(x1-x0)/2+r;qy=np.abs(yy-cy)-(y1-y0)/2+r
    return np.minimum(np.maximum(qx,qy),0)+np.hypot(np.maximum(qx,0),np.maximum(qy,0))-r
def person(cx,top,s):
    head=np.hypot(xx-cx,yy-(top+190*s))-190*s
    body=rr(cx-345*s,top+430*s,cx+345*s,top+955*s,262*s,95*s)
    return np.minimum(head,body)
def two(ax,ay,a,bx,by,b,gap):
    F=person(ax,ay,a);B=person(bx,by,b);return np.minimum(F,np.maximum(B,-(F-gap)))
def shp(d):return aa(-d)
if __name__=='__main__':
    G=54
    E=K.earth(800,800,760,46,.0068)
    F=person(1290,985,1.0);B=person(1715,1130,.848);P=np.minimum(F,np.maximum(B,-(F-G)));keep=np.minimum(F,B)
    K.fin(np.maximum(E*aa(keep-G),shp(P)),'Friends_1.png')
    K.fin(shp(two(760,420,1.25,1330,600,1.06,62)),'Friends_2.png')
