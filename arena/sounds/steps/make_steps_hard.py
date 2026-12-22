"""make_steps_hard.py : builds the hard grounds (concrete, tile, wood, metal, gravel, water) from the CC0 recordings in sfx/lib/steps.
python3 make_steps_hard.py            all six        python3 make_steps_hard.py wood metal     only these
One take = one real step (main). Where that recording lacks something, a second real step lies under it at the same moment (under): gravel and water.
"loud" is measured on the samples as they are in the file (sfxkit.load shows a mono file 3 dB lower)."""
import sys,os,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from sfxkit import *; from scipy.ndimage import minimum_filter1d
HOME=os.path.dirname(os.path.abspath(__file__))+'/'; OUT=os.environ.get('STEPS_OUT',HOME+'out/steps/'); LIB={e['id']:e for e in json.load(open(HOME+'lib/index_steps.json'))}
RATE=44100; GRID=.8; HEEL=.020; N=int(.5*SR); H=int(HEEL*SR); TOP=-3.     # one take lives in 0.5 s, the heel lands at 20 ms, no peak over TOP dBFS
hp4=lambda x,f:hp(hp(x,f),f)
# at = seconds of the steps in the recording, stop = when the piece is gone (s after the heel), out = how long it dies away before that,
# ball = when the ball of the foot lands (s after the heel, default .060), wait = seconds by which it is moved back when it comes too early (cut in the quiet moment before it),
# late = other filter from the ball on, swell = dB more (or less) from the ball on: with ball given only the real second hit gets louder, not the heel dying away before it,
# thud = when everything under 250 Hz is gone (the rumble of the hall under the ring of the grate), gain = how loud the heel of the layer is in its own band against the whole heel of the main step,
# tips = dB that are taken off the highest points of the layer before it is mixed,
# even = what the lows (80 to 200 Hz) and the highs (1.5 to 9 kHz) should have against the middle, dB
KIND={
 'concrete':dict(loud=-21,even=(-9,-8.5),calm=14,
   main=dict(id='455056',clean=lambda x:hp(x,65),stop=.38,out=.16,at=[1.473,5.391,12.579,22.779,23.853,26.007,27.626,34.036]),under=[]),
 'tile':dict(loud=-19.3,even=(-4,-3),calm=11,
   main=dict(id='235712',clean=lambda x:hp4(x,60),late=lambda x:low(hp4(x,60),180,-5),swell=[12,5,11,10,10,7,1,7],stop=[.19,.34,.34,.34,.34,.27,.24,.22],out=[.12,.24,.24,.24,.24,.17,.15,.13],
     at=[39.23,16.56,17.21,26.00,28.52,29.10,33.86,40.49],ball=[.0603,.0644,.1005,.0621,.0650,.0803,.0625,.0627],wait=[.007,.010,0,0,0,0,0,.014],ramp=.006),under=[]),
 'wood':dict(loud=-19.3,even=(-6,-16),calm=14,
   main=dict(id='533044',clean=lambda x:bell(high(hp4(x,65),900,5),450,2,.8),late=lambda x:bell(high(hp4(x,65),900,2),450,2,.8),swell=[-6,1,-1,1,-10,-1,-14,-14],stop=[.30,.32,.34,.36,.36,.34,.36,.36],out=.2,at=[.011,1.011,3.248,4.511,6.837,7.738,8.626,10.55]),under=[]),
 'metal':dict(loud=-19,even=(-8,-9),calm=12,
   main=dict(id='398937',clean=lambda x:low(hp4(x,105),200,3),swell=[-3,-4,-1,-3,0,-4,-3,-5],thud=.21,stop=[.40,.42,.28,.40,.40,.42,.30,.40],out=.2,at=[11.19,13.63,17.89,23.81,27.33,40.97,11.82,58.83]),under=[]),
 'gravel':dict(loud=-19,calm=12,
   main=dict(id='455055',clean=lambda x:hp(x,60),swell=[-6,-6,-5,-2,-4,-5,-4,-7],stop=.36,out=.2,at=[2.50,7.18,10.08,14.79,25.92,31.20,32.31,32.92]),
   under=[dict(id='530589',what='the boot: thud with a few stones',clean=lambda x:hp(x,60),swell=[-2,-10,-4,-2,-10,-2,-2,-2],stop=.40,out=.2,band=(80,500),gain=-4,at=[3.329,0.013,7.36,10.391,8.398,4.249,2.146,6.353])]),
 'water':dict(loud=-19,calm=11,
   main=dict(id='265582',clean=lambda x:lp(high(hp4(x,220),5000,-7),13000),tips=4,stop=[.46,.46,.46,.46,.46,.46,.31,.46],out=.2,at=[1.06,33.38,34.84,36.28,37.02,42.96,45.16,46.47]),
   under=[dict(id='455056',what='the boot under the water, its second hit 8 dB softer',clean=lambda x:lp(hp(x,65),700),swell=-8,stop=.24,out=.12,band=(80,700),gain=-1,at=[31.36,11.492,10.944,14.21,38.30,24.93,9.84,35.111])]),
}
_c={}
def raw(i):
    if i not in _c: _c[i]=load(HOME+LIB[i]['file'].replace('sfx/','',1))
    return _c[i]
def source(l,how='clean'):
    k=(l['id'],l[how])
    if k not in _c: _c[k]=l[how](raw(l['id']))
    return _c[k]
def level(x,ms): n=max(1,int(ms*SR/1000)); c=np.cumsum(np.concatenate([[0],x*x])); i=np.arange(len(x)); return db(np.sqrt((c[np.minimum(i+n-n//2,len(x))]-c[np.maximum(i-n//2,0)])/n+1e-18))
def heel(x,t):
    """the moment the heel hits near t (sample): first point where the 1 ms level comes within 8 dB of the strongest level of the next 50 ms"""
    a=max(0,int((t-.03)*SR)); e=level(x[a:int((t+.05)*SR)],1.); return a+int(np.nonzero(e>e.max()-8)[0][0])
def per(v,n): return v[n] if isinstance(v,(list,tuple)) else v
def piece(l,n):
    """step n of a layer: heel at sample H, faded in over the 12 ms before it, dying away from stop-out to stop; right before the ball of the foot (or from 45 to 60 ms after the heel) it goes over to `late` and `swell`"""
    i=heel(raw(l['id']),l['at'][n]); d=int(per(l.get('wait',0),n)*SR); e,r=(int(q*SR) for q in(per(l.get('ball',.06),n),l.get('ramp',.015))); cut_=lambda y,d=0:np.pad(y,(H+d,N))[i:i+N]; go=lambda e:np.interp(np.arange(N),[H+e-r,H+e],[0,1]); x=cut_(source(l)); t=go(e)
    if d: x=x*(1-go(e-d))+cut_(source(l),d)*go(e-d)
    if 'late' in l: x=x*(1-t)+cut_(source(l,'late'),d)*t
    w=np.zeros(N); a=int(.012*SR); e=H+int(per(l['stop'],n)*SR); o=int(per(l['out'],n)*SR); w[H-a:H]=np.sin(np.linspace(0,np.pi/2,a))**2; w[H:e]=1; w[e-o:e]*=np.cos(np.linspace(0,np.pi/2,o))**2
    x=x*w[:N]*lin(t*per(l.get('swell',0),n))
    if 'thud' in l: x=x-S.sosfiltfilt(S.butter(2,250,'low',fs=SR,output='sos'),x)*np.interp(np.arange(N),[H+int((l['thud']-.08)*SR),H+int(l['thud']*SR)],[0,1])
    return shave(x,np.full(N,db(np.abs(x).max())-l['tips'])) if 'tips' in l else x
def band(x,lo,hi): return S.sosfiltfilt(S.butter(3,[lo,hi],'band',fs=SR,output='sos'),x)
def power(x,lo,hi): z=band(x,lo,hi)[H-int(.003*SR):H+int(.04*SR)]; return 10*np.log10((z*z).mean()+1e-15)
def fit(a,b,lo=80,hi=500,ms=1.):
    """b moved by at most 1 ms (and turned over) so that its lows add up with a instead of eating them"""
    A=band(a,lo,hi)[H-200:H+2000]; B=band(b,lo,hi); n=int(ms*SR/1000); c={k:float((A*np.roll(B,k)[H-200:H+2000]).sum()) for k in range(-n,n+1)}; k=max(c,key=lambda q:abs(c[q])); return np.roll(b,k)*np.sign(c[k])
def shave(x,ceil,rate=SR):
    """takes only the tips off: the gain falls and comes back within 1.5 ms. ceil = one number per sample"""
    n=int(.0015*rate); g=minimum_filter1d(np.minimum(1,lin(ceil)/np.maximum(np.abs(x),1e-9)),2*n+1); w=np.hanning(2*n+3)[1:-1]; return x*np.convolve(np.pad(g,n,mode='edge'),w/w.sum(),'valid')
def calm(x,over):
    """nothing ticks: over 1.3 kHz no single stone, drop or toe tap stands more than `over` dB over the 20 ms around it (the first 10 ms of the heel stay as they are)"""
    lo=S.sosfiltfilt(S.butter(2,1300,'low',fs=SR,output='sos'),x); hi=x-lo; c=level(hi,20.)+over; c[:H+int(.010*SR)]+=60; return lo+shave(hi,c)
def balance(x): F=np.abs(np.fft.rfft(x,2**15))**2; f=np.fft.rfftfreq(2**15,1/SR); b=[10*np.log10(F[(f>=a)&(f<c)].sum()+1e-12) for a,c in((80,200),(200,1500),(1500,9000))]; return np.array([b[0]-b[1],b[2]-b[1]])
def even(x,want):
    """the same shoe in every take: lows and highs go most of the way to what the ground should have (at most 4 dB each)"""
    g=np.zeros(2)
    for _ in range(4): g=np.clip(g+.6*(np.array(want)-balance(high(low(x,200,g[0]),1700,g[1]))),-4.5,4.5)
    return high(low(x,200,.85*g[0]),1700,.85*g[1])
def mixed(kind,n):
    k=KIND[kind]; m=piece(k['main'],n); x=m.copy()
    for u in k['under']: b=piece(u,n); x+=fit(m,b)*lin(power(m,80,5000)+per(u['gain'],n)-power(b,*u['band']))
    x=calm(x,k['calm']) if 'calm' in k else x; return even(x,k['even']) if k.get('even') else x
def loud(y): return lufs(S.resample_poly(y,160,147))
def take(kind,n):
    """the finished step at 44.1 kHz: heel on 20 ms (half way between its first strong moment and its peak), loudness of the kind, the heel stays the loudest moment"""
    x=mixed(kind,n); e=level(x[H-200:],1.); r=H-200+int(np.nonzero(e>e.max()-8)[0][0]); p=r-48+int(np.argmax(np.abs(x[r-48:r+int(.005*SR)]))); y=S.resample_poly(np.roll(x,H-(r+p)//2),147,160); h,w=int(HEEL*RATE),int(.0028*RATE)
    for _ in range(12):
        y=y*lin(KIND[kind]['loud']-loud(y)); c=np.full(len(y),min(TOP,float(db(np.abs(y[h-w:h+w]).max())))); c[h+w:]-=.9; y=shave(y,c,RATE)
        if abs(KIND[kind]['loud']-loud(y))<.05: break
    return fade(y,.002,.02)
def write(p,x):
    """44.1 kHz, mono: wav 24 bit or ogg"""
    q=['-c:a','pcm_s24le'] if p.endswith('wav') else ['-c:a','libvorbis','-q:a','8']; subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(RATE),'-ac','1','-i','-']+q+['-map_metadata','-1',p],input=np.asarray(x,np.float32).tobytes(),check=True)
def build(kind):
    k=KIND[kind]; T=[take(kind,n) for n in range(8)]; g=int(round(GRID*RATE)); o=np.zeros(8*g); w=np.zeros(int((8*.53+8*.33+.5)*RATE))
    for n,y in enumerate(T): o[n*g:n*g+len(y)]=y
    for e in('wav','ogg'): write(OUT+kind+'.'+e,o)
    for n in range(16): i=int(round((.53*n if n<8 else .53*8+.33*(n-8))*RATE)); w[i:i+len(T[0])]+=T[n%8]*lin(-2.5 if n<8 else .5)     # eight steps of a walk, then a run 3 dB louder
    write(OUT+'walk_%s.wav'%kind,w); names=['%s take %d'%(kind,n+1) for n in range(8)]; spec([(m,S.resample_poly(y,160,147)) for m,y in zip(names,T)],OUT+'sheet_%s.png'%kind,{m:[(HEEL,'heel')] for m in names},.5)
    src=[(k['main'],'the step itself')]+[(u,u['what']) for u in k['under']]; inf=lambda l:{q:LIB[l['id']][q] for q in('id','author','title','page')}
    return dict(name=kind,takes=8,grid=GRID,contact=HEEL,loud=[loud(y) for y in T],length=[round(float(np.nonzero(np.abs(y)>1e-6)[0][-1]+1)/RATE,3) for y in T],sources=[dict(inf(l),licence=LIB[l['id']]['licence'].split(' (')[0],part='%s: the steps at %s s'%(what,', '.join('%.2f'%t for t in l['at']))) for l,what in src])
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True); f=OUT+'events_hard.json'; E={e['name']:e for e in json.load(open(f))} if os.path.exists(f) else {}
    for kind in sys.argv[1:] or KIND: E[kind]=build(kind); print(kind,'loud',E[kind]['loud'],'length',E[kind]['length'],flush=True)
    json.dump([E[k] for k in KIND if k in E],open(f,'w'),indent=1,ensure_ascii=False)
