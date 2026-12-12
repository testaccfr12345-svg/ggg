import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
from scipy.io import wavfile
SR=44100
rng=np.random.default_rng(7)
def t(sec): return np.arange(int(sec*SR))/SR
def bp(x,lo,hi,o=4): return sosfilt(butter(o,[lo,hi],'band',fs=SR,output='sos'),x)
def lp(x,f,o=4): return sosfilt(butter(o,f,'low',fs=SR,output='sos'),x)
def hp(x,f,o=4): return sosfilt(butter(o,f,'high',fs=SR,output='sos'),x)
def env(n,a,d):
    tt=np.arange(n)/SR; e=np.minimum(tt/max(a,1e-4),1.0)*np.exp(-np.maximum(tt-a,0)/d); return e
def pad(x,n):
    y=np.zeros(n); y[:min(n,len(x))]=x[:n]; return y
def ring(freqs,dur,decay,amp=1.0):
    tt=t(dur); s=np.zeros_like(tt)
    for f,a in freqs: s+=a*np.sin(2*np.pi*f*tt+rng.uniform(0,6))*np.exp(-tt/(decay*rng.uniform(.8,1.2)))
    return s*amp
def norm(x,peak=0.95): return x/np.max(np.abs(x))*peak
def reverb(x,dur=1.6,decay=0.45,mix=0.35,lpf=3500):
    ir=rng.standard_normal(int(dur*SR))*np.exp(-t(dur)/decay); ir=lp(ir,lpf); ir/=np.sqrt(np.sum(ir**2))
    return x+mix*fftconvolve(x,ir)[:len(x)+len(ir)-1][:len(x)]
def save(name,x):
    x=norm(x); wavfile.write(name+'.wav',SR,(x*32767).astype(np.int16))
N=int(0.45*SR)
crack=hp(rng.standard_normal(N),2500)*env(N,0.0002,0.004)*1.4
blast=lp(rng.standard_normal(N),6500)*env(N,0.0006,0.045)*1.6
body=lp(rng.standard_normal(N),1200)*env(N,0.002,0.07)*0.9
tt=t(0.45); f=55+90*np.exp(-tt/0.03)
thump=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-tt/0.045)*0.45
mech=pad(bp(rng.standard_normal(int(0.05*SR)),2500,6000)*env(int(0.05*SR),0.0005,0.008),N)
mech=np.roll(mech,int(0.045*SR))*0.35
shot=np.tanh((crack+blast+body+thump+mech)*1.8)
shot=reverb(shot,1.0,0.12,0.18,4000)
save('ak_shot',shot)
T2=2.4;N2=int(T2*SR);tt=t(T2)
tail=lp(rng.standard_normal(N2),900)*np.exp(-tt/0.55)*0.6
for d,a in [(0.11,0.55),(0.24,0.35),(0.41,0.22),(0.65,0.12)]:
    tail+=np.roll(lp(rng.standard_normal(N2),700)*np.exp(-tt/0.18),int(d*SR))*a
rumble=lp(rng.standard_normal(N2),180)*np.exp(-tt/0.8)*1.4
tail=reverb(tail+rumble,2.2,0.6,0.6,1800)
tail*=np.minimum(tt/0.02,1)
save('ak_tail',tail)
def click(lo=2500,hi=7000,dec=0.004,dur=0.05):
    n=int(dur*SR); return bp(rng.standard_normal(n),lo,hi)*env(n,0.0003,dec)
def scrape(dur,lo,hi,amp=0.3):
    n=int(dur*SR); e=np.sin(np.linspace(0,np.pi,n))**1.5; return bp(rng.standard_normal(n),lo,hi)*e*amp
def place(total,items):
    out=np.zeros(int(total*SR))
    for at,x in items:
        i=int(at*SR); j=min(len(out),i+len(x)); out[i:j]+=x[:j-i]
    return out
mo=place(0.6,[(0.0,click(2000,6000,0.006)*1.0),(0.0,ring([(2350,.6),(3900,.35),(5600,.2)],0.25,0.04)*0.5),(0.03,scrape(0.22,1500,5000,0.35)),(0.27,click(800,3000,0.01)*0.6)])
save('ak_magout',reverb(mo,0.6,0.08,0.15))
mi=place(0.55,[(0.0,scrape(0.16,1200,4500,0.35)),(0.15,click(1200,5000,0.008)*1.3),(0.15,ring([(1650,.7),(2900,.4),(4700,.25)],0.3,0.05)*0.7),(0.16,lp(rng.standard_normal(int(0.04*SR)),600)*env(int(0.04*SR),0.001,0.012)*1.0)])
save('ak_magin',reverb(mi,0.6,0.08,0.15))
bp_=place(0.45,[(0.0,click(2500,7000,0.004)*0.6),(0.02,scrape(0.2,2000,7000,0.45)),(0.21,click(1500,6000,0.006)*1.1),(0.21,ring([(3100,.6),(4800,.4)],0.2,0.03)*0.6)])
save('ak_boltpull',reverb(bp_,0.5,0.07,0.12))
br=place(0.5,[(0.0,scrape(0.05,2500,8000,0.3)),(0.045,click(900,5000,0.009)*1.5),(0.045,ring([(2200,.7),(3600,.5),(6100,.25)],0.35,0.06)*0.8),(0.05,lp(rng.standard_normal(int(0.05*SR)),500)*env(int(0.05*SR),0.001,0.015)*1.1)])
save('ak_boltrelease',reverb(br,0.6,0.08,0.15))
print('ok')
