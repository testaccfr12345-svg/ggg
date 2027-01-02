import numpy as np, ctypes, os
from scipy import fft
from scipy.ndimage import gaussian_filter
L=ctypes.CDLL(os.path.dirname(os.path.abspath(__file__))+'/adv3.so'); F=np.ctypeslib.ndpointer(np.float32,flags='C')
L.advect.argtypes=[F,F,F,F,ctypes.c_float,F,F,ctypes.c_int,ctypes.c_long,ctypes.c_long,ctypes.c_long]
class Gas:
    """3D gas. arrays are [z,y,x]; y grows downward like a picture, z grows away from the viewer"""
    def __init__(s,nx,ny,nz,seed):
        s.s=(nz,ny,nx); s.r=np.random.default_rng(seed); z=lambda:np.zeros(s.s,np.float32); s.u,s.v,s.w,s.d,s.t,s.q=z(),z(),z(),z(),z(),z()
        s.Z,s.Y,s.X=np.mgrid[0:nz,0:ny,0:nx].astype(np.float32); kz=fft.fftfreq(nz)*2*np.pi; ky=fft.fftfreq(ny)*2*np.pi; kx=fft.rfftfreq(nx)*2*np.pi; s.KZ,s.KY,s.KX=np.meshgrid(kz.astype(np.float32),ky.astype(np.float32),kx.astype(np.float32),indexing='ij'); s.K2=s.KX**2+s.KY**2+s.KZ**2; s.K2[0,0,0]=1
    def noise(s,sc):
        a=gaussian_filter(s.r.normal(size=s.s).astype(np.float32),sc,mode='wrap'); return a/a.std()
    def adv(s,f,dt,sharp):
        o=np.empty_like(f); L.advect(f,s.u,s.v,s.w,dt,o,s.q,1 if sharp else 0,s.s[2],s.s[1],s.s[0]); return o
    def step(s,dt,buoy=0,curl=0,drag=0,fade=0,cool=0,expand=None):
        if curl:
            wx=np.gradient(s.w,axis=1)-np.gradient(s.v,axis=0); wy=np.gradient(s.u,axis=0)-np.gradient(s.w,axis=2); wz=np.gradient(s.v,axis=2)-np.gradient(s.u,axis=1); m=np.sqrt(wx*wx+wy*wy+wz*wz); gz,gy,gx=np.gradient(m); l=np.sqrt(gx*gx+gy*gy+gz*gz)+1e-4; gx/=l; gy/=l; gz/=l; k=dt*curl
            s.u+=k*(gy*wz-gz*wy); s.v+=k*(gz*wx-gx*wz); s.w+=k*(gx*wy-gy*wx)
        if buoy: s.v-=dt*buoy*s.t
        if drag: e=np.exp(-drag*dt); s.u*=e; s.v*=e; s.w*=e
        U,V,W=(fft.rfftn(a,workers=-1) for a in(s.u,s.v,s.w)); D=1j*(s.KX*U+s.KY*V+s.KZ*W)
        if expand is not None: D=D-fft.rfftn(expand,workers=-1)
        p=-D/s.K2; p[0,0,0]=0; s.u=fft.irfftn(U-1j*s.KX*p,s=s.s,workers=-1).astype(np.float32,order='C'); s.v=fft.irfftn(V-1j*s.KY*p,s=s.s,workers=-1).astype(np.float32,order='C'); s.w=fft.irfftn(W-1j*s.KZ*p,s=s.s,workers=-1).astype(np.float32,order='C')
        u,v,w=(s.adv(a,dt,False) for a in(s.u,s.v,s.w)); s.d=s.adv(s.d,dt,True); s.t=s.adv(s.t,dt,True); s.u,s.v,s.w=u,v,w
        if fade: s.d*=np.exp(-fade*dt)
        if cool: s.t*=np.exp(-cool*dt)
    def smoke(s,k=0.05,shadow=0.035):
        """picture of the smoke: light from above, front to back. returns brightness, opacity"""
        lit=np.exp(-shadow*(np.cumsum(s.d,1)-s.d)); a=1-np.exp(-k*s.d); T=np.cumprod(np.concatenate([np.ones((1,)+s.s[1:],np.float32),1-a[:-1]]),0); A=(T*a).sum(0); C=(T*a*lit).sum(0)/np.maximum(A,1e-4); return 0.50+0.50*C,A
