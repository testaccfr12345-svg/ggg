import numpy as np
from scipy.io import wavfile
from scipy.signal import butter,sosfilt,iirpeak,lfilter
SR=48000
rng=np.random.default_rng(21)
def T(d): return np.arange(int(SR*d))/SR
def burst(d,att,dec,lo,hi,amp):
    n=sosfilt(butter(4,[lo,hi],btype='band',fs=SR,output='sos'),rng.standard_normal(int(SR*d)))
    x=T(d); return amp*n*np.minimum(1,x/att)*np.exp(-x/dec)
def click(amp,dec,freqs,lo,hi):
    n=int(SR*0.04); exc=np.zeros(n); k=int(SR*0.0008); exc[:k]=rng.standard_normal(k)*np.hanning(k)
    y=np.zeros(n)
    for f in freqs:
        b,a=iirpeak(f,5,fs=SR); y+=lfilter(b,a,exc)
    y=y/np.abs(y).max()+0.5*burst(0.04,0.0002,dec*0.7,lo,hi,1)
    return amp*y*np.exp(-T(0.04)/dec)
def place(buf,s,at): i=int(at*SR); buf[i:i+len(s)]+=s[:len(buf)-i]
def make(name,lo,hi,scale):
    b=np.zeros(int(SR*0.26))
    place(b,burst(0.012,0.002,0.004,lo,hi,0.09),0.002)
    place(b,click(0.22,0.003,[4200,6500],lo,hi),0.02)
    place(b,click(0.7,0.004,[3800,5600,8200],lo,hi),0.054)
    place(b,click(0.31,0.004,[4500,7000],lo,hi),0.072)
    place(b,burst(0.07,0.001,0.014,lo,hi,0.29),0.122)
    place(b,burst(0.1,0.01,0.03,lo,hi,0.04),0.13)
    b=b/np.abs(b).max()*scale
    f=int(SR*0.015); b[-f:]*=np.linspace(1,0,f)
    wavfile.write(name+'.wav',SR,(b*32767).astype(np.int16))
make('16_camera',2500,11000,0.8)
make('17_camera_soft',2000,8000,0.45)
