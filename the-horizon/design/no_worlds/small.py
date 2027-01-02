import ball,w,numpy as np
from PIL import Image
N=2048
def make(wr,soft,v=(-43,9,6)):
    m=.0365*N;wr*=N;R=N/2-m-wr/2;X,Y,Z,r,d,c=ball.land(v,N,R,soft)
    return np.maximum(c*w.aa(R-d),w.aa(wr/2-np.abs(d-R)))
if __name__=='__main__':
    g=w.img(make(.06,.0125),512);o=Image.new('RGBA',(512,512),(255,255,255,0));o.putalpha(g)
    o.save('/home/user/ggg/the-horizon/design/no_worlds/Earth_tab.png');print(g.getbbox())
