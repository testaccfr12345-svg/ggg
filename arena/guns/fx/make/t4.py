import numpy as np,sys
from fluid3 import Gas
from PIL import Image
from scipy.ndimage import gaussian_filter
def puff(seed,N=128,frames=64):
    g=Gas(N,N,88,seed); c=N/2; x,y,z=g.X-c,g.Y-c,g.Z-22; r=np.sqrt(x*x+y*y)+1e-3; th=np.arctan2(y,x); lob=(1+0.5*sum(g.r.uniform(.3,1)*np.cos(k*th+g.r.uniform(0,6.28)) for k in(1,2,3,5))).clip(0.15,None)
    n=0.6*g.noise(1.6)+0.6*g.noise(3.2); core=np.exp(-(r/7.0)**2-(z/8.0)**2); g.d=(core*(0.75+0.9*n)).clip(0,None)*20; g.t=core*1.0; sp=np.exp(-(r/11.0)**2-(z/12.0)**2); g.w+=sp*(12+5*g.noise(3)); g.u+=x/r*sp*15*lob+g.noise(2.2)*sp*8; g.v+=y/r*sp*15*lob+g.noise(2.2)*sp*8; out=[]
    for i in range(frames):
        for _ in range(2 if i<12 else 1): g.step(0.6 if i<12 else 1.0,buoy=0.06,curl=0.42,drag=0.045 if i<10 else 0.010,fade=0.006,cool=0.010,expand=(core*3.4*np.exp(-i/1.8)).astype(np.float32) if i<6 else None)
        l,a=g.smoke(0.020,0.022); q=i/(frames-1); out.append((l,a*np.clip(1.25-1.25*q,0,1)**0.9))
    return out
def wisp(seed,frames=64):
    nx,ny,nz=88,160,44; g=Gas(nx,ny,nz,seed); wob=[g.r.uniform(0,6.28) for _ in range(8)]; out=[]
    for i in range(frames):
        for j in range(2):
            T=i+j/2; sx=nx/2+0.8*np.sin(T*0.5+wob[0])+0.5*np.sin(T*1.1+wob[1]); sz=nz/2+0.7*np.sin(T*0.43+wob[2]); s=np.exp(-((g.X-sx)/1.15)**2-((g.Y-(ny-9))/2.4)**2-((g.Z-sz)/1.15)**2); on=float(np.clip(1.25-i/40,0,1)); g.d=np.maximum(g.d,s*on*16).astype(np.float32); g.t=np.maximum(g.t,s*on).astype(np.float32); g.v=np.where(s*on>0.25,np.minimum(g.v,-2.6),g.v).astype(np.float32)
            h=np.clip((ny-16-g.Y)/50,0,1); g.u+=(h*(0.030*np.sin(T*0.10+wob[3]+g.Y*0.055)+0.030*np.sin(T*0.23+wob[4]-g.Y*0.10))).astype(np.float32); g.w+=(h*0.03*np.sin(T*0.2+wob[5]+g.Y*0.07)).astype(np.float32); g.v-=(np.clip(g.t,0,1)*0.10).astype(np.float32)
            g.step(1.15,buoy=0.16,curl=0.26,drag=0.004,fade=0.006,cool=0.004)
        l,a=g.smoke(0.075,0.010); q=i/(frames-1); out.append((l,a*np.clip(1.5-1.5*q,0,1)))
    m=(ny-nx)//2; return [(np.pad(l,((0,0),(m,m)),constant_values=1),np.pad(a,((0,0),(m,m)))) for l,a in out]
if __name__=='__main__':
    w,s=sys.argv[1],int(sys.argv[2]); fr={'puff':puff,'wisp':wisp}[w](s); np.savez_compressed('%s3_%d.npz'%(w,s),l=np.array([f[0] for f in fr],np.float16),a=np.array([f[1] for f in fr],np.float16))
    P=[1,4,9,16,24,34,44,54]; o=Image.new('RGB',(8*200,200),(26,29,36))
    for i,k in enumerate(P):
        l,a=fr[k]; v=(np.clip(l,0,1)*225).astype(np.uint8); im=Image.fromarray(np.dstack([v,v,v,(np.clip(a,0,1)*255).astype(np.uint8)]),'RGBA').resize((200,200),Image.LANCZOS); o.paste(im,(i*200,0),im)
    o.save('look3_%s.png'%w)
