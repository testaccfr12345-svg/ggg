import numpy as np
from scipy.signal import butter,sosfilt
from scipy.io import wavfile
SR=48000
rng=np.random.default_rng(7)
def t(d): return np.arange(int(SR*d))/SR
def env(d,a,dec): x=t(d); return np.minimum(1,x/a)*np.exp(-x/dec)
def bp(x,lo,hi): return sosfilt(butter(4,[lo,hi],btype='band',fs=SR,output='sos'),x)
def hp(x,f): return sosfilt(butter(2,f,btype='high',fs=SR,output='sos'),x)
def lp(x,f): return sosfilt(butter(2,f,btype='low',fs=SR,output='sos'),x)
def place(buf,s,at):
    i=int(at*SR); buf[i:i+len(s)]+=s[:len(buf)-i]
def click(d,lo,hi,dec,amp=1):
    n=rng.standard_normal(int(SR*d))
    return amp*bp(n,lo,hi)*env(d,0.0004,dec)
def tone(f,d,dec,amp):
    x=t(d); return amp*np.sin(2*np.pi*f*x)*env(d,0.0005,dec)
def fin(x,name):
    x=hp(x,60)
    x=x/np.max(np.abs(x))*0.89
    fade=int(SR*0.01); x[-fade:]*=np.linspace(1,0,fade)
    wavfile.write(name+'.wav',SR,(x*32767).astype(np.int16))
L=0.25
a=np.zeros(int(SR*L))
place(a,click(0.06,2500,9000,0.006,1.0),0.005)
place(a,click(0.08,900,4000,0.012,0.55),0.007)
place(a,tone(1800,0.03,0.004,0.25),0.005)
fin(a,'1_snap')
b=np.zeros(int(SR*L))
place(b,click(0.05,3000,10000,0.004,1.0),0.005)
place(b,click(0.06,1200,5000,0.008,0.5),0.006)
place(b,click(0.05,2000,7000,0.005,0.7),0.048)
place(b,click(0.07,700,3000,0.012,0.45),0.049)
fin(b,'2_shutter')
c=np.zeros(int(SR*0.4))
place(c,tone(160,0.08,0.018,0.6),0.004)
place(c,click(0.04,4000,12000,0.003,0.9),0.004)
air=rng.standard_normal(int(SR*0.3)); air=bp(air,3000,12000)*np.exp(-t(0.3)/0.07)*np.minimum(1,t(0.3)/0.01)*0.12
place(c,air,0.006)
fin(c,'3_soft')
