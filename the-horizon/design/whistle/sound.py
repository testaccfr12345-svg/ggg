# test whistle sound for the preview video (made here, nothing sampled): python sound.py <out.wav>
import sys,wave,numpy as np,motion as MO
SR=48000;n=int((MO.T_END+.02)*SR);t=np.arange(n)/SR;out=np.zeros(n);rg=np.random.default_rng(4)
def band(x,a,b):f=np.fft.rfft(x);q=np.fft.rfftfreq(len(x),1/SR);f*=np.exp(-((np.log(np.maximum(q,1))-np.log((a*b)**.5))/np.log(b/a)*1.7)**2);return np.fft.irfft(f,len(x))
air=band(rg.normal(size=n),1500,5200);air/=np.abs(air).max()
for a,b,g in MO.BLASTS:
    a+=MO.T_BLOW+.015;b+=MO.T_BLOW+.03;u=np.clip((t-a)/.022,0,1);v=np.clip((b+.06-t)/.07,0,1);e=(u*u*(3-2*u))*(v*v*(3-2*v));tr=.5+.5*np.sin(2*np.pi*31*(t-a)+.5*np.sin(2*np.pi*3.1*t));f=2180*(1-.10*np.exp(-np.maximum(t-a,0)/.018))*(1+.022*(tr-.5))*(1-.05*np.clip((t-b)/.06,0,1));p=2*np.pi*np.cumsum(f)/SR
    out+=g*e*((.60+.40*tr)*(np.sin(p)+.16*np.sin(2*p+.4)+.07*np.sin(3*p))+.35*np.sin(p*1.082)*tr+.30*air)
for d,g in((.043,.16),(.071,.11),(.117,.07),(.190,.04)):k=int(d*SR);out[k:]+=g*band(out,900,3000)[:-k]
out=out/np.abs(out).max()*.42;w=wave.open(sys.argv[1],'wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((out*32767).astype('<i2').tobytes());w.close()
F=np.abs(np.fft.rfft(out));q=np.fft.rfftfreq(n,1/SR);print('loudest',round(q[F.argmax()]),'Hz, peak',round(np.abs(out).max(),2))
