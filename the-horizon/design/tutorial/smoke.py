# smoke column over a plant in the 896x414 view (2x), real alpha: smoke.py <x> <y> <height> <out.png>
import sys,numpy as np; from PIL import Image; from scipy.ndimage import gaussian_filter as gf, map_coordinates as mc
X,Y,H=map(float,sys.argv[1:4]); W2,H2=1792,828; rs=np.random.default_rng(7)
def fbm(n): 
    a=np.zeros((n,n)); 
    for sg,w in((n/6,1),(n/12,.6),(n/26,.35),(n/60,.18)): q=gf(rs.standard_normal((n,n)),sg,mode='wrap'); a+=w*q/q.std()
    return a/a.std()
T=[fbm(160) for _ in range(6)]; D=np.zeros((H2,W2)); N=420
for i in range(N):
    t=((i+rs.random())/N); r=2*(3.2+15*t**.8); cx=2*(X+46*t**1.7+4.5*np.sin(t*9+.6)*t**.6)+rs.normal(0,.30*r); cy=2*(Y-H*t)+rs.normal(0,.2*r); n=int(r*2.6)
    x0,y0=int(cx-n/2),int(cy-n/2); g=(np.arange(n)+.5)/n*2-1; gx,gy=np.meshgrid(g,g); a=rs.random()*6.28; k=T[i%6]; u=(gx*np.cos(a)-gy*np.sin(a))*50+80; v=(gx*np.sin(a)+gy*np.cos(a))*50+80
    p=np.clip(1-(gx**2+gy**2),0,1)**1.4*np.clip(.55+.42*mc(k,[v,u],order=1,mode='wrap'),0,None)*(.125*(1-t)**.9*min(1,t*9+.15))
    a0,a1,b0,b1=max(y0,0),min(y0+n,H2),max(x0,0),min(x0+n,W2)
    if a1>a0 and b1>b0: D[a0:a1,b0:b1]+=p[a0-y0:a1-y0,b0-x0:b1-x0]
A=1-np.exp(-D*1.15); B=gf(D,5); lit=np.clip(.74+(B-np.roll(np.roll(B,5,0),-5,1))*.55,0,1)[...,None]
C=np.array([.50,.52,.56])*(1-lit)+np.array([1.,.975,.93])*lit; o=np.dstack([C,A[...,None]*.93]); Image.fromarray((np.clip(o,0,1)*255).round().astype('u1'),'RGBA').save(sys.argv[4])
