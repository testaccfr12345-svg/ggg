import numpy as np,sys
from PIL import Image
from scipy.ndimage import zoom,gaussian_filter as gf
def lay(T,fu,z,st,c0=.17,c1=1.05,half=None):
    nz=T.shape[2];h=np.arange(nz)/nz;th=(c0+c1*h**1.25)[None,None,:];k=136/3.2
    if half is not None:m=np.linspace(0,1,T.shape[1])[None,:,None];T=T*((m<.5) if half==0 else (m>=.5))
    x=np.clip((T-th)/.42,0,1.4);E=(x**1.7).sum(1)/k;w=np.clip(fu*5-.3*h[None,None,:],0,1);H=(np.clip((T-th-.22)/.5,0,1)**1.5*w).sum(1)/k
    E=zoom(E,(z,z*st),order=3);H=zoom(H,(z,z*st),order=3);return gf(np.clip(E,0,None),z*.42),gf(np.clip(H,0,None),z*.5)
def col(E,H,g):
    x=np.clip(E*g,0,6);y=np.clip(H*g,0,6);r=2.6*x**1.15+2.0*y;gg=1.15*x**1.5+1.9*y;b=.03*x**2.2+.30*y**1.6;return np.stack([r,gg,b],-1).transpose(1,0,2)[::-1]
if __name__=='__main__':
    o=[]
    for n in sys.argv[2:]:
        T,fu=np.load(f'fire/{sys.argv[1]}_{n}.npy').astype('f4');E,H=lay(T,fu,3,1.35);c=col(E,H,2.1);o.append((1-np.exp(-c*1.1))**(1/2.2))
    Image.fromarray((np.clip(np.hstack(o),0,1)*255).astype('u1')).resize((sum(x.shape[1] for x in o)//2,o[0].shape[0]//2)).save('fire/sheet.png')
