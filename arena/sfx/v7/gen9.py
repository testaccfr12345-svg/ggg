import numpy as np
from scipy.signal import stft,istft,butter,sosfilt
from scipy.io import wavfile
SR=44100
rng=np.random.default_rng(3)
def swept(L,f0,f1,sweep,att,tau,hp=60):
    n=int(L*SR);x=rng.standard_normal(n)
    f,t,Z=stft(x,SR,nperseg=256,noverlap=192)
    fc=f1+(f0-f1)*np.exp(-t/sweep)
    M=1/(1+(f[:,None]/fc[None,:])**4)*(f[:,None]>hp)
    _,y=istft(Z*M,SR,nperseg=256,noverlap=192);y=y[:n]
    tt=np.arange(n)/SR;env=np.clip(tt/att,0,1)*np.exp(-np.clip(tt-att,0,None)/tau)
    return y*env
def tick(L,lo,hi,tau,amp):
    n=int(L*SR);x=sosfilt(butter(2,[lo,hi],'band',fs=SR,output='sos'),rng.standard_normal(n))
    tt=np.arange(n)/SR;return x*np.exp(-tt/tau)*np.clip(tt/0.0005,0,1)*amp
def save(name,y):
    n=len(y);tt=np.arange(n)/SR;y=y*np.clip((tt[-1]-tt)/0.02,0,1)
    y=y/np.abs(y).max()*0.85;wavfile.write(name+'.wav',SR,(y*32767).astype(np.int16))
L=0.22
save('m1_flash',swept(L,7000,350,0.03,0.003,0.045)+tick(L,1500,5000,0.004,0.6*0))
save('m2_deep',swept(L,2500,180,0.04,0.004,0.06)*1.0+swept(L,6000,1500,0.015,0.002,0.02)*0.35)
save('m3_air',swept(L,10000,2500,0.04,0.004,0.035,hp=1200)+swept(L,900,200,0.05,0.004,0.05)*0.5)
