import numpy as np
from scipy.io import wavfile
from scipy.signal import butter,sosfilt,iirpeak,lfilter
SR=48000
rng=np.random.default_rng(11)
def T(d): return np.arange(int(SR*d))/SR
def chh(d,lo,hi,att,dec,amp=1):
    n=rng.standard_normal(int(SR*d))
    n=sosfilt(butter(4,[lo,hi],btype='band',fs=SR,output='sos'),n)
    x=T(d); e=np.minimum(1,x/att)**2*np.exp(-x/dec)
    return amp*n*e
def tick(f,dec,amp):
    n=int(SR*0.05); exc=np.zeros(n); exc[:40]=rng.standard_normal(40)*np.hanning(40)
    b,a=iirpeak(f,6,fs=SR); y=lfilter(b,a,exc); return amp*y*np.exp(-T(0.05)/dec)
def thump(f,dec,amp):
    x=T(0.08); return amp*np.sin(2*np.pi*f*x)*np.minimum(1,x/0.002)*np.exp(-x/dec)
def place(buf,s,at): i=int(at*SR); buf[i:i+len(s)]+=s[:len(buf)-i]
def out(x,name):
    x=x/np.abs(x).max()*0.8
    f=int(SR*0.015); x[-f:]*=np.linspace(1,0,f)
    wavfile.write(name+'.wav',SR,(x*32767).astype(np.int16))
a=np.zeros(int(SR*0.25)); place(a,chh(0.2,1500,6000,0.004,0.045),0.003); place(a,thump(140,0.02,0.25),0.003); out(a,'13_chhh')
b=np.zeros(int(SR*0.15)); place(b,chh(0.12,2000,7000,0.002,0.022),0.003); place(b,thump(160,0.015,0.2),0.003); out(b,'14_chh')
c=np.zeros(int(SR*0.28)); place(c,tick(2200,0.006,0.6),0.003); place(c,chh(0.22,1200,5500,0.006,0.055,0.9),0.012); place(c,thump(120,0.025,0.25),0.003); out(c,'15_tchhh')
