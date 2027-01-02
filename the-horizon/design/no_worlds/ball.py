import w,numpy as np,sys
from scipy import ndimage as nd
from PIL import Image,ImageDraw
def land(v,N,R,soft):
    X,Y,Z,r,la,lo=w.sphere(*v,N,R);d=r*R
    m=nd.map_coordinates(w.M,[(90-la)/180*w.H-.5,(lo+180)/360*w.W-.5],order=1,mode='nearest')*(la>-60)*(la<72)*~((lo>-90)&(lo<-8)&(la>62.5))
    g=nd.gaussian_filter(m,soft*N);ins=r<1
    for t,s0 in((True,.0035),(False,.0022)):
        L,n=nd.label((g>.5)==t);s=np.bincount(L.ravel(),weights=ins.ravel().astype(float));bad=s<s0*N*N;bad[0]=False;g=np.where(nd.binary_dilation(bad[L],iterations=4),0. if t else 1.,g)
    g=nd.gaussian_filter((g>.5).astype(np.float32),soft*N*.55);gy,gx=np.gradient(g);return X,Y,Z,r,d,np.clip((g-.5)/np.maximum(np.hypot(gx,gy),2e-3)+.5,0,1)
def make(style,v,N=1024,soft=.0062):
    m=.0365*N;wr=.026*N
    if style=='flat':
        R=N/2-m-wr/2;X,Y,Z,r,d,c=land(v,N,R,soft);return np.maximum(c*w.aa(R-d),w.aa(wr/2-np.abs(d-R)))
    if style=='ball':
        R=N/2-m;X,Y,Z,r,d,c=land(v,N,R,soft);l=X*-.46+Y*.50+Z*.73;s=np.clip((l+.30)/1.15,0,1);s=s*s*(3-2*s)
        o=.10+.17*s+.20*(1-Z)**3*s;return (c*(.42+.58*s)+(1-c)*o)*w.aa(R-d)
    if style=='ring':
        R=N/2-m-wr/2;X,Y,Z,r,d,c=land(v,N,R,soft);l=X*-.46+Y*.50+Z*.73;s=np.clip((l+.25)/1.2,0,1);s=s*s*(3-2*s)
        return np.maximum((c*(.60+.40*s)+(1-c)*(.04+.16*s))*w.aa(R-d),w.aa(wr/2-np.abs(d-R)))
if __name__=='__main__':
    O='/home/user/ggg/the-horizon/design/no_worlds/'
    for n,s in enumerate(('ball','ring','flat'),1):
        g=w.img(make(s,(-43,9,6),2048),512);o=Image.new('RGBA',(512,512),(255,255,255,0));o.putalpha(g);o.save(O+'Earth_%d.png'%n);print(n,g.getbbox())
