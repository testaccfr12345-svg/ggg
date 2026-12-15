import numpy as np
from scipy.io import wavfile
from scipy.signal import butter,sosfilt
SR=48000
def T(d): return np.arange(int(SR*d))/SR
def sweep(f0,f1,d,dec,att=0.001):
    x=T(d); f=f1+(f0-f1)*np.exp(-x/(d/4)); ph=2*np.pi*np.cumsum(f)/SR
    return np.sin(ph)*np.minimum(1,x/att)*np.exp(-x/dec)
def tone(f,d,dec,att=0.0015):
    x=T(d); return np.sin(2*np.pi*f*x)*np.minimum(1,x/att)*np.exp(-x/dec)
def out(x,name):
    x=np.concatenate([np.zeros(int(SR*0.003)),x,np.zeros(int(SR*0.05))])
    x=sosfilt(butter(2,8000,btype='low',fs=SR,output='sos'),x)
    x=x/np.max(np.abs(x))*0.85
    f=int(SR*0.01); x[-f:]*=np.linspace(1,0,f)
    wavfile.write(name+'.wav',SR,(x*32767).astype(np.int16))
out(sweep(1100,650,0.12,0.018)*0.8+tone(220,0.12,0.03)*0.5,'4_tock')
out(sweep(450,1150,0.1,0.02,0.002),'5_pop')
out(tone(2400,0.1,0.012,0.001)*0.7+tone(3600,0.1,0.008,0.001)*0.3+tone(300,0.1,0.02)*0.25,'6_tick')
