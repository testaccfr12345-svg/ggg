import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
from scipy.io import wavfile
SR=48000
rng=np.random.default_rng(11)
def T(s): return np.arange(int(s*SR))/SR
def bp(x,lo,hi,o=2): return sosfilt(butter(o,[lo,hi],'band',fs=SR,output='sos'),x)
def lp(x,f,o=2): return sosfilt(butter(o,f,'low',fs=SR,output='sos'),x)
def hp(x,f,o=2): return sosfilt(butter(o,f,'high',fs=SR,output='sos'),x)
def place(total,items):
    out=np.zeros(int(total*SR))
    for at,x in items:
        i=int(at*SR); j=min(len(out),i+len(x)); out[i:j]+=x[:j-i]
    return out
def room(x,dur=0.35,decay=0.06,mix=0.18,lpf=6000):
    ir=rng.standard_normal(int(dur*SR))*np.exp(-T(dur)/decay); ir=lp(ir,lpf); ir/=np.sqrt(np.sum(ir**2))
    y=fftconvolve(x,ir)[:len(x)]
    return x+mix*y
def limit(x,drive=1.0,peak=0.95):
    x=np.tanh(x*drive); return x/np.max(np.abs(x))*peak
def save(n,x):
    wavfile.write(n+'.wav',SR,(limit(x,1.0)*32767).astype(np.int16))
def modal(n_modes,fmin,fmax,dmin,dmax,dur,bright=1.0):
    tt=T(dur); s=np.zeros_like(tt)
    for i in range(n_modes):
        f=np.exp(rng.uniform(np.log(fmin),np.log(fmax)))
        d=rng.uniform(dmin,dmax)*(1200/f)**0.35
        a=rng.uniform(0.3,1.0)*(f/1000)**(-0.3*bright)
        s+=a*np.sin(2*np.pi*f*tt+rng.uniform(0,6.28))*np.exp(-tt/d)
    return s
def hit(dur,fmin,fmax,dmin,dmax,n=18,click=0.6,body=0.0):
    tt=T(dur)
    exc=hp(rng.standard_normal(len(tt)),1500)*np.exp(-tt/0.0012)*click
    s=modal(n,fmin,fmax,dmin,dmax,dur)*0.25
    s*=np.exp(-tt/0.0005)*0+1
    s=s*(1-np.exp(-tt/0.0003))
    th=lp(rng.standard_normal(len(tt)),400)*np.exp(-tt/0.012)*body
    return exc+s+th
def slide(dur,lo,hi,amp=0.25,rough=40):
    n=int(dur*SR); tt=np.arange(n)/SR
    e=np.sin(np.linspace(0,np.pi,n))**1.2
    grain=1+0.6*np.sign(np.sin(2*np.pi*rough*tt+np.cumsum(rng.uniform(-0.3,0.3,n))/SR*50))
    return bp(rng.standard_normal(n),lo,hi)*e*amp*(0.6+0.4*grain)
N=int(0.5*SR); tt=T(0.5)
crack=hp(rng.standard_normal(N),3000,4)*np.exp(-tt/0.0018)*2.2
crack[:int(0.0004*SR)]*=np.linspace(0,1,int(0.0004*SR))
blastH=bp(rng.standard_normal(N),1800,9000)*np.exp(-tt/0.018)*1.3
blastM=bp(rng.standard_normal(N),250,1800)*np.exp(-tt/0.045)*1.6
f=48+70*np.exp(-tt/0.02)
boom=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-tt/0.08)*1.0
boom+=lp(rng.standard_normal(N),140)*np.exp(-tt/0.09)*1.2
mech=place(0.5,[(0.035,hit(0.08,1800,7000,0.004,0.012,14,0.3)*0.5),(0.06,hit(0.06,900,4000,0.003,0.01,10,0.25)*0.35)])
shot=crack+blastH+blastM+boom+mech
for d,a in [(0.006,0.35),(0.013,0.25),(0.021,0.15)]:
    shot+=np.roll(lp(shot,3000),int(d*SR))*a
shot=room(shot,0.5,0.08,0.25,5000)
shot=np.tanh(shot*2.2)
shot*=np.minimum(1,np.exp(-(tt-0.18)/0.09)*(tt>0.18)+(tt<=0.18))
save('ak_shot2',shot)
D=2.6; N2=int(D*SR); t2=T(D)
tail=np.zeros(N2)
for d,a,fc,dec in [(0.0,0.5,1400,0.25),(0.09,0.45,900,0.3),(0.21,0.32,700,0.35),(0.38,0.22,500,0.4),(0.62,0.14,400,0.45),(0.95,0.08,300,0.5)]:
    seg=lp(rng.standard_normal(N2),fc)*np.exp(-t2/dec)*a
    tail+=np.roll(seg,int(d*SR))
tail+=lp(rng.standard_normal(N2),120)*np.exp(-t2/0.9)*0.9
tail=room(tail,2.0,0.7,0.7,1500)
tail*=np.minimum(t2/0.015,1)
save('ak_tail2',tail)
grab=place(0.25,[(0.0,lp(rng.standard_normal(int(0.05*SR)),900)*np.exp(-T(0.05)/0.01)*0.5),(0.02,slide(0.12,600,3000,0.12,25))])
magrelease=hit(0.25,2500,9000,0.01,0.04,16,0.8)
magout=place(0.7,[(0.0,grab),(0.08,magrelease*0.9),(0.1,slide(0.28,900,5000,0.35,55)),(0.36,hit(0.2,1500,6000,0.008,0.03,12,0.5)*0.4)])
save('ak_magout2',room(magout))
magin=place(0.7,[(0.0,slide(0.18,1200,6000,0.35,60)),(0.17,hit(0.3,700,5000,0.012,0.05,20,1.0,0.8)*1.1),(0.2,hit(0.12,3000,9000,0.006,0.02,10,0.6)*0.6),(0.32,hit(0.2,1600,7000,0.01,0.03,14,0.9,0.3)*1.0)])
save('ak_magin2',room(magin))
slap=place(0.3,[(0.0,lp(rng.standard_normal(int(0.08*SR)),700)*np.exp(-T(0.08)/0.012)*1.2),(0.0,hit(0.2,900,4500,0.01,0.03,12,0.4,0.6)*0.7)])
save('ak_slap2',room(slap))
pull=place(0.5,[(0.0,hit(0.12,2000,8000,0.005,0.015,10,0.5)*0.5),(0.02,slide(0.16,1500,7000,0.45,80)),(0.17,hit(0.25,1500,7500,0.008,0.03,16,0.9,0.4)*1.0)])
save('ak_boltpull2',room(pull))
rel=place(0.6,[(0.0,slide(0.04,2500,8000,0.3,90)),(0.035,hit(0.45,500,6000,0.015,0.07,24,1.4,1.2)*1.4),(0.04,hit(0.15,3500,10000,0.006,0.02,10,0.8)*0.6)])
save('ak_boltrelease2',room(rel,0.45,0.08,0.22))
print('ok')
