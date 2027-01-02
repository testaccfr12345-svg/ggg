"""16 different muzzle flashes: hot gas burst seen from behind the gun, snapshot of a 3D simulation, coloured by temperature"""
import numpy as np,sys
from fluid3 import Gas
from PIL import Image
from scipy.ndimage import gaussian_filter
N=112
RAMP=np.array([[0,0,0,0],[0.10,0.20,0.045,0.012],[0.28,0.62,0.20,0.055],[0.50,0.96,0.47,0.17],[0.75,1.0,0.76,0.45],[1.0,1.0,0.94,0.80]])
def one(seed,kind):
    g=Gas(N,N,72,seed); r0=g.r; c=N/2; x,y,z=g.X-c,g.Y-c,g.Z-16; r=np.sqrt(x*x+y*y)+1e-3; th=np.arctan2(y,x); n=int(r0.integers(2,5)); base=r0.uniform(0,6.28); lob=0.10*np.ones_like(th)
    for i in range(n):
        a0=base+6.28*i/n+r0.uniform(-.55,.55); d=np.angle(np.exp(1j*(th-a0))); lob+=r0.uniform(.45,1.25)*np.exp(-(d/r0.uniform(.20,.48))**2)
    core=np.exp(-(r/5.0)**2-(z/6.0)**2); no=0.7*g.noise(1.4)+0.6*g.noise(2.8); g.d=(core*(0.8+0.8*no)).clip(0,None)*(22 if kind=='full' else 11); g.t=(core*(1.0+0.35*no)).clip(0,None); sp=np.exp(-(r/8.5)**2-(z/10.0)**2)
    k=1.0 if kind=='full' else 0.65; g.w+=sp*(15+6*g.noise(2.5))*k; g.u+=x/r*sp*30*lob*k+g.noise(1.8)*sp*9; g.v+=y/r*sp*30*lob*k+g.noise(1.8)*sp*9
    for i in range(8 if kind=='full' else 10): g.step(0.55,curl=0.5,drag=0.06,fade=0.03,cool=0.085 if kind=='full' else 0.15,expand=(core*5.0*np.exp(-i/1.6)).astype(np.float32) if i<5 else None)
    e=(g.d*np.clip(g.t,0,1.4)**1.5).sum(0); e=e/(np.percentile(e[e>0.02],99.3) if (e>0.02).any() else 1)*(1.0 if kind=='full' else 0.5); e=np.clip(e,0,1)**0.72
    return e
def colour(e): return np.stack([np.interp(e,RAMP[:,0],RAMP[:,1+i]) for i in range(3)],-1)
if __name__=='__main__':
    i0,i1=int(sys.argv[1]),int(sys.argv[2]); np.savez_compressed('flash_%d.npz'%i0,e=np.array([one(100+i,'full' if i%4!=3 else 'weak') for i in range(i0,i1)],np.float16))
