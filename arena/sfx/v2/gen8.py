import numpy as np
from scipy.signal import butter,sosfilt
from scipy.io import wavfile
SR=44100
rng=np.random.default_rng(7)
def bp(x,lo,hi,o=2):return sosfilt(butter(o,[lo,hi],'band',fs=SR,output='sos'),x)
def lp(x,f):return sosfilt(butter(2,f,'low',fs=SR,output='sos'),x)
def burst(n,t0,dur,tau,lo,hi,amp):
    t=np.arange(n)/SR;e=np.where(t>=t0,np.exp(-(t-t0)/tau),0)*(t<t0+dur)
    a=np.clip((t-t0)/0.0006,0,1)
    return bp(rng.standard_normal(n),lo,hi)*e*a*amp
def body(n,t0,f,tau,amp):
    t=np.arange(n)/SR;tt=np.clip(t-t0,0,None)
    return np.sin(2*np.pi*f*tt)*np.exp(-tt/tau)*(t>=t0)*amp
def make(name,L,parts,cut):
    n=int(L*SR);x=np.zeros(n)
    for p in parts:x+=p(n)
    x=lp(x,cut)
    t=np.arange(n)/SR;x*=np.clip((L-t)/0.012,0,1)
    x/=np.abs(x).max();x*=0.9
    wavfile.write(name+'.wav',SR,(x*32767).astype(np.int16))
make('a_tight',0.12,[lambda n:burst(n,0.002,0.03,0.006,1800,6500,1),lambda n:body(n,0.002,190,0.012,0.35),
 lambda n:burst(n,0.045,0.03,0.007,1500,5500,0.7),lambda n:body(n,0.045,160,0.012,0.25)],9000)
make('b_deep',0.15,[lambda n:burst(n,0.002,0.04,0.008,1200,5000,1),lambda n:body(n,0.002,140,0.02,0.5),
 lambda n:burst(n,0.06,0.04,0.010,1000,4500,0.75),lambda n:body(n,0.06,120,0.02,0.4)],7000)
make('c_soft',0.11,[lambda n:burst(n,0.002,0.05,0.010,900,4000,1),lambda n:body(n,0.002,170,0.016,0.45),
 lambda n:burst(n,0.035,0.04,0.008,900,3500,0.5)],5000)
