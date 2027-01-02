import numpy as np
from scipy.io import wavfile
from scipy.signal import iirpeak,lfilter,butter,sosfilt
SR=48000
rng=np.random.default_rng(3)
def clack(freqs,Q,dec,amp=1,length=0.08):
    n=int(SR*length); exc=np.zeros(n); k=int(SR*0.0012)
    exc[:k]=rng.standard_normal(k)*np.hanning(k)
    y=np.zeros(n)
    for f,a in freqs:
        b,aa=iirpeak(f,Q,fs=SR); y+=a*lfilter(b,aa,exc)
    x=np.arange(n)/SR
    return amp*y*np.exp(-x/dec)
def thump(f,dec,amp,length=0.08):
    x=np.arange(int(SR*length))/SR
    return amp*np.sin(2*np.pi*f*x)*np.minimum(1,x/0.001)*np.exp(-x/dec)
def place(buf,s,at):
    i=int(at*SR); buf[i:i+len(s)]+=s[:max(0,len(buf)-i)]
def out(x,name,lp=7000):
    x=sosfilt(butter(2,lp,btype='low',fs=SR,output='sos'),x)
    x=sosfilt(butter(2,90,btype='high',fs=SR,output='sos'),x)
    x=x/np.max(np.abs(x))*0.85
    f=int(SR*0.01); x[-f:]*=np.linspace(1,0,f)
    wavfile.write(name+'.wav',SR,(x*32767).astype(np.int16))
a=np.zeros(int(SR*0.22))
place(a,clack([(2300,1),(3900,.6),(1200,.5)],7,0.008),0.004)
place(a,thump(180,0.012,0.04),0.004)
place(a,clack([(1900,1),(3200,.5),(900,.6)],7,0.010,0.8),0.06)
place(a,thump(150,0.015,0.05),0.06)
out(a,'7_phone',6500)
b=np.zeros(int(SR*0.28))
place(b,clack([(2600,1),(4200,.5)],8,0.006),0.004)
place(b,clack([(700,1),(1500,.7),(2600,.3)],6,0.018,1.1),0.085)
place(b,thump(110,0.025,0.08),0.085)
out(b,'8_camera',6000)
c=np.zeros(int(SR*0.18))
place(c,clack([(1700,1),(2800,.5),(800,.5)],6,0.011),0.004)
place(c,thump(160,0.016,0.06),0.004)
out(c,'9_one',5000)
