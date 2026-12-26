import numpy as np, os, sys
sys.argv=['x']; exec(open('/tmp/claude-0/s/616169558719/scratchpad/tex/gen3.py').read().split('def brick(')[0].replace('out3','out4'))
r=np.random.default_rng(71)
# road: clean asphalt, sharp aggregate
base=noise(2.3,71)*0.05+noise(1.2,72)*0.03
agg=np.zeros((N,N))
for k in range(26000):
    x,y=r.integers(0,N,2); rad=r.uniform(0.8,2.6); v=r.uniform(-1,1)
    R=int(rad)+1; ys=(y+np.arange(-R,R+1))%N; xs=(x+np.arange(-R,R+1))%N
    yy,xx=np.meshgrid(np.arange(-R,R+1),np.arange(-R,R+1),indexing='ij')
    m=(xx**2+yy**2)<=rad**2; sub=agg[np.ix_(ys,xs)]; sub[m]=v; agg[np.ix_(ys,xs)]=sub
fine=noise(0.3,73)
v=1+base+agg*0.16+fine*0.04
c=np.stack([v,v*0.995,v*0.985],-1)*200
save("Road2",tint_ready(c),agg*0.5+fine*0.1,4)
# wood grain only
y,x=np.mgrid[0:N,0:N]
warp=noise(2.6,74)*14+noise(1.5,75)*2
g=np.sin((y+warp)*0.22)
rings=np.abs(np.sin((y+warp)*0.05))**3
fib=noise(0.8,76)
fibx=blur(noise(0.5,77),20,1)
v=1+0.08*g-0.12*rings+0.04*fib+0.05*fibx
kn=np.zeros((N,N))
for k in range(5):
    kx,ky=r.integers(0,N,2)
    d=np.sqrt((((x-kx+N/2)%N-N/2)/2.2)**2+((y-ky+N/2)%N-N/2)**2)
    kn+=np.exp(-d**2/60)
v*=1-0.4*np.clip(kn,0,1)
c=np.stack([v*1.0,v*0.78,v*0.55],-1)*200
save("Grain",tint_ready(c),g*0.08+fibx*0.15-kn*0.2,3)
# rust: true color, dark red paint with rust patches
p=noise(2.2,78); q=noise(1.3,79); f=noise(0.5,80)
rust=np.clip((p*0.7+q*0.5-0.2)*1.2,0,1)
paint=np.array([92,34,26.])*(1+0.06*q[...,None])
rc=np.array([128,64,30.])*(1+0.18*f[...,None]+0.12*q[...,None])
dark=np.array([52,30,22.])
c=paint*(1-rust[...,None])+rc*rust[...,None]
c=np.where((rust>0.85)[...,None],dark*(1+0.2*f[...,None]),c)
streak=np.clip(blur(noise(1.0,81),50,0),0,3)/3
c*=(1-0.25*streak)[...,None]
save("Rust",c,rust*0.3+f*0.05*rust,3)
