import numpy as np
from scipy.io import wavfile
from scipy.signal import butter,sosfilt,iirpeak,lfilter
SR=48000
rng=np.random.default_rng(5)
sr,ref=wavfile.read('../ref/full.wav'); ref=ref/32768
seg=ref[int(2.88*SR):int(3.16*SR)]
w=int(SR*0.005); env=np.array([np.abs(seg[i:i+w]).max() for i in range(0,len(seg),w)])
envs=np.interp(np.arange(len(seg)),np.arange(len(env))*w+w/2,env)
tt=np.arange(len(seg))/SR
cut=0.165
lvl=envs[int(cut*SR)-int(0.02*SR):int(cut*SR)].mean()
envs=np.where(tt<cut,envs,lvl*np.exp(-(tt-cut)/0.028))
def grain(f,amp):
    n=int(SR*0.012); exc=np.zeros(n); k=int(SR*0.0004); exc[:k]=rng.standard_normal(k)
    b,a=iirpeak(f,4,fs=SR); y=lfilter(b,a,exc); y=y/np.abs(y).max()
    return amp*y*np.exp(-np.arange(n)/SR/0.0025)
def make(name,lo,hi,dens,scale):
    out=np.zeros(len(seg)+int(SR*0.03))
    t=0
    while t<len(seg):
        a=envs[t]
        if a>0.004:
            g=grain(rng.uniform(lo,hi),a*rng.uniform(0.6,1.0))
            out[t:t+len(g)]+=g[:len(out)-t]
        t+=int(SR*rng.uniform(*dens))
    n=sosfilt(butter(2,[lo*0.8,hi*1.3],btype='band',fs=SR,output='sos'),rng.standard_normal(len(out)))
    bed=np.concatenate([envs,np.zeros(len(out)-len(envs))])*0.25*n/np.abs(n).max()
    out=out+bed
    out=sosfilt(butter(2,9000,btype='low',fs=SR,output='sos'),out)
    out=out/np.abs(out).max()*scale
    f=int(SR*0.015); out[-f:]*=np.linspace(1,0,f); out[:48]*=np.linspace(0,1,48)
    wavfile.write(name+'.wav',SR,(out*32767).astype(np.int16))
make('22_chhk',1200,4500,(0.002,0.006),0.7)
make('23_chhk_smooth',1000,3500,(0.004,0.009),0.55)
