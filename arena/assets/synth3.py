import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
from scipy.io import wavfile
SR=48000
rng=np.random.default_rng(23)
def T(s): return np.arange(int(s*SR))/SR
def bp(x,lo,hi,o=2): return sosfilt(butter(o,[lo,hi],'band',fs=SR,output='sos'),x)
def lp(x,f,o=2): return sosfilt(butter(o,f,'low',fs=SR,output='sos'),x)
def hp(x,f,o=2): return sosfilt(butter(o,f,'high',fs=SR,output='sos'),x)
def place(total,items):
    out=np.zeros(int(total*SR))
    for at,x in items:
        i=int(at*SR); j=min(len(out),i+len(x)); out[i:j]+=x[:j-i]
    return out
def env(n,att,dec):
    t=np.arange(n)/SR; return (1-np.exp(-t/att))*np.exp(-t/dec)
def burst(dur,lo,hi,att,dec,amp=1.0):
    n=int(dur*SR); return bp(rng.standard_normal(n),lo,hi)*env(n,att,dec)*amp
def thud(dur,f,dec,amp=1.0):
    n=int(dur*SR); t=np.arange(n)/SR
    ff=f*(1+0.6*np.exp(-t/0.006))
    return np.sin(2*np.pi*np.cumsum(ff)/SR)*np.exp(-t/dec)*amp
def friction(dur,lo,hi,amp=0.3,grain=70):
    n=int(dur*SR); t=np.arange(n)/SR
    e=np.sin(np.linspace(0,np.pi,n))**0.8
    g=np.abs(np.sin(2*np.pi*grain*t+rng.uniform(0,6)))**3
    return bp(rng.standard_normal(n),lo,hi)*e*amp*(0.5+0.8*g)
def clack(amp=1.0,low=600,high=3500,dec=0.012):
    return place(0.08,[(0,burst(0.08,low,high,0.0003,dec,1.2*amp)),(0,burst(0.05,high,9000,0.0002,0.004,0.5*amp)),(0,thud(0.08,low*0.35,0.02,0.5*amp))])
def room(x,mix=0.12):
    ir=rng.standard_normal(int(0.25*SR))*np.exp(-T(0.25)/0.04); ir=lp(ir,4000); ir/=np.sqrt(np.sum(ir**2))
    return x+mix*fftconvolve(x,ir)[:len(x)]
def save(n,x):
    x=np.tanh(x*1.2); x=x/np.max(np.abs(x))*0.95
    wavfile.write(n+'.wav',SR,(x*32767).astype(np.int16))
magout=place(0.6,[(0.0,burst(0.04,1500,6000,0.0002,0.003,0.6)),(0.004,clack(0.8,900,4000,0.01)),(0.03,friction(0.2,700,3500,0.35,45)),(0.23,burst(0.06,400,1800,0.001,0.015,0.5))])
save('ak_magout3',room(magout))
magin=place(0.6,[(0.0,friction(0.14,800,3800,0.35,55)),(0.14,clack(1.2,500,3000,0.014)),(0.14,thud(0.12,140,0.03,0.8)),(0.24,burst(0.05,1800,7000,0.0002,0.004,0.7)),(0.245,clack(0.7,900,4500,0.008))])
save('ak_magin3',room(magin))
slap=place(0.35,[(0.0,burst(0.1,150,1200,0.0008,0.02,1.2)),(0.0,thud(0.1,95,0.035,1.0)),(0.003,burst(0.05,1200,4000,0.0005,0.006,0.3))])
save('ak_slap3',room(slap))
pull=place(0.5,[(0.0,burst(0.03,1500,6000,0.0002,0.003,0.4)),(0.01,friction(0.17,1200,6000,0.4,90)),(0.17,clack(1.0,800,4200,0.012)),(0.17,burst(0.04,2500,8000,0.0002,0.005,0.4))])
save('ak_boltpull3',room(pull))
rel=place(0.55,[(0.0,friction(0.035,1500,6000,0.3,120)),(0.035,clack(1.6,450,3200,0.018)),(0.035,thud(0.15,120,0.04,1.0)),(0.04,burst(0.05,3000,9000,0.0002,0.006,0.5))])
save('ak_boltrelease3',room(rel,0.16))
print('ok')
