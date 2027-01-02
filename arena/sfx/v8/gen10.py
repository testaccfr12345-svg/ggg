import numpy as np
from scipy.signal import butter,sosfilt,iirpeak,lfilter
from scipy.io import wavfile
SR=44100
rng=np.random.default_rng(11)
def micro(n,t0,amp,res,tau=0.0012,rtau=0.004):
    t=np.arange(n)/SR;d=t-t0;on=d>=0
    x=sosfilt(butter(2,[2500,9000],'band',fs=SR,output='sos'),rng.standard_normal(n))*np.where(on,np.exp(-np.clip(d,0,None)/tau),0)
    exc=np.zeros(n);exc[int(t0*SR)]=1
    for f,g in res:
        b,a=iirpeak(f,10,fs=SR);r=lfilter(b,a,exc);x+=r/np.abs(r).max()*g*np.where(on,np.exp(-np.clip(d,0,None)/rtau),0)
    return x*amp
def make(name,L,gap,res,cut,a2=0.55):
    n=int(L*SR);y=micro(n,0.001,1,res)+micro(n,0.001+gap,a2,res)
    y=sosfilt(butter(2,cut,'low',fs=SR,output='sos'),y)
    t=np.arange(n)/SR;y*=np.clip((L-t)/0.008,0,1)
    y=y/np.abs(y).max()*0.8;wavfile.write(name+'.wav',SR,(y*32767).astype(np.int16))
make('c1',0.04,0.014,[(4300,0.5),(6800,0.3)],8000)
make('c2',0.035,0.010,[(3600,0.5),(5600,0.3)],6500)
make('c3',0.03,0.0,[(4800,0.45),(7400,0.3)],7500,a2=0)
make('c3_soft',0.03,0.0,[(4200,0.35),(6400,0.2)],5000,a2=0)
