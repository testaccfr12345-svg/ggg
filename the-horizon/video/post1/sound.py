import numpy as np,soundfile as sf,subprocess,json
S='/tmp/claude-0/s/616169558719/scratchpad/promo/';SR=48000;V='am_fenrir'
def load(p):
    r=subprocess.run(['ffmpeg','-v','error','-i',p,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout;return np.frombuffer(r,'f4').copy()
GAP=[.38,.05,.22,.08,.22,.2,.26,0];T=[];t=.16
L=[load(S+f'voice/{V}_{i}.wav') for i in range(8)]
for a,g in zip(L,GAP):T.append(round(t,3));t+=len(a)/SR+g
END=round(t+1.5,2)
def fit(a,s):n=int(s*SR);return a[:n] if len(a)>=n else np.pad(a,(0,n-len(a)))
def boom():
    n=int(2.4*SR);x=np.arange(n)/SR;f=46+60*np.exp(-x*22);b=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-x*2.4);b=np.tanh(b*2.6)
    r=np.random.default_rng(3);h=np.convolve(r.standard_normal(n),np.ones(60)/60,'same')*np.exp(-x*5)*1.2;ir=r.standard_normal(int(.9*SR))*np.exp(-np.arange(int(.9*SR))/SR*6)
    from scipy.signal import fftconvolve as c
    w=c(b+h,ir)[:n];w=np.convolve(w,np.ones(90)/90,'same');y=b*.8+h+w/abs(w).max()*.35;return y/abs(y).max()
if __name__=='__main__':
    K='/tmp/claude-0/s/616169558719/scratchpad/kenney/x1/Audio/';W=json.load(open(S+'voice/words.json'))
    m=np.zeros(int(END*SR));put=lambda a,t,g:m.__setitem__(slice(int(t*SR),int(t*SR)+len(a[:len(m)-int(t*SR)])),m[int(t*SR):int(t*SR)+len(a[:len(m)-int(t*SR)])]+a[:len(m)-int(t*SR)]*g)
    v=np.zeros_like(m)
    for a,t in zip(L,T):v[int(t*SR):int(t*SR)+len(a)]+=a/np.sqrt((a[abs(a)>.01]**2).mean())*.13
    bed=load(S+'fs/531015.mp3')[int(6*SR):];bed=fit(bed/np.sqrt((bed**2).mean()),END)*.018;fd=int(.4*SR);bed[:fd]*=np.linspace(0,1,fd);bed[-fd*2:]*=np.linspace(1,0,fd*2)
    wh=load(S+'fs/169867.mp3');wh/=abs(wh).max();pk=np.argmax(np.convolve(abs(wh),np.ones(1200),'same'))/SR
    pop=load(K+'drop_002.ogg');pop/=abs(pop).max();bm=boom()
    put(wh,0,.20)
    for k in(1,2,4):put(pop,T[0]+W[0][k][1]-.02,.30)
    C=json.load(open(S+'out/cuts.json'))
    for c in C['whoosh']:put(wh[max(0,int((pk-.22)*SR)):int((pk+.35)*SR)],c-.22,.13)
    put(bm,C['boom'],.42);put(pop,C['card'],.34)
    m+=v+bed;m=np.tanh(m*1.05);sf.write(S+'out/mix.wav',m.astype('f4'),SR);print('length',END,'peak',abs(m).max().round(2))
