"""make_steps_soft.py : footsteps on soft ground (grass, dirt, sand, snow, carpet) and the gear rattle, built again from the recordings: python3 make_steps_soft.py [kind ...]
Only real CC0 recordings: cut, cleaned, balanced, layered. 8 different steps per ground on a grid of 0.8 s, the heel lands 0.020 s after each grid line.
Out: out/steps/<kind>.wav (24 bit) + .ogg, walk_<kind>.wav, sheet_<kind>.png, events_soft.json. "loud" is measured on the samples as they are in the file (sfxkit.load shows a mono file 3 dB lower)"""
import sys,os,json,subprocess,functools
B='/tmp/claude-0/s/616169558719/scratchpad/sfx/'; sys.path.insert(0,B); from sfxkit import *
from scipy.ndimage import minimum_filter1d,uniform_filter1d
OUT=os.environ.get('STEPS_OUT',B+'out/steps/'); C,GRID,OSR=.020,.8,44100
INFO={r['id']:r for r in json.load(open(B+'lib/index_steps.json'))}; USED={}; NOW=[None]
# ---------------------------------------------------------------- tools
@functools.lru_cache(None)
def rec(i):
    """whole recording, first channel, at its own level (sfxkit.load makes mono files 3 dB quieter)"""
    return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-threads','1','-i',B+INFO[i]['file'].replace('sfx/','',1),'-af','pan=mono|c0=c0','-f','f32le','-ar',str(SR),'-'],capture_output=True,check=True).stdout,np.float32).astype(float)
def rms(x,ms):
    n=max(1,int(ms*SR/1000)); c=np.cumsum(np.concatenate([[0],x*x])); i=np.arange(len(x)); a=np.maximum(i-n//2,0); b=np.minimum(i+n-n//2,len(x)); return np.sqrt(np.maximum((c[b]-c[a])/(b-a),0)+1e-18)
def land(x,a,b,drop=10.):
    """when the heel lands: first moment between a and b (seconds) where the 2 ms level over 100 Hz comes within 10 dB of the loudest there"""
    m=int(max(a-.1,0)*SR); e=db(rms(hp(x[m:int((b+.02)*SR)],100),2.))[int(a*SR)-m:int(b*SR)-m]; return a+int(np.nonzero(e>e.max()-drop)[0][0])/SR
def step(i,t,cut=70,end=.46,order=2,back=.02,fwd=.05,drop=10.):
    """one step out of a recording: the heel (near second t) comes to lie at 0.020 s, nothing under `cut` Hz"""
    x=rec(i); c=land(x,max(t-back,0),t+fwd,drop); USED.setdefault(NOW[0],{}).setdefault(i,[]).append(round(c,3)); a=int(round((c-C)*SR)); m=4800; z=x[max(0,a-m):a+int(end*SR)]
    z=np.pad(z,(max(0,m-a),0)); z=np.pad(z,(0,m+int(end*SR)-len(z))); return hp(z,cut,order)[m:]
def split(x,*edges):
    """parts of the sound that add up to it again (crossings half an octave wide, no delay)"""
    n,p=len(x),2400; X=np.fft.rfft(np.pad(x,p)); f=np.maximum(np.fft.rfftfreq(n+2*p,1/SR),1); L=[0*f]+[.5+.5*np.cos(np.pi*np.clip(np.log2(f/e)/.5+.5,0,1)) for e in edges]+[0*f+1]
    return [np.fft.irfft(X*(b-a),n+2*p)[p:p+n] for a,b in zip(L,L[1:])]
def top(x,a,b,ms=20): return float(db(rms(x,ms)[int(a*SR):int(b*SR)].max()))                    # loudest moment between a and b
def norm(x,loud=-24.): return x*lin(loud-lufs(x))
def balance(x,want,lim=6.,edges=(300,1500)):
    """same shoe, same ground, but no two steps are miked the same: weight / body / detail of the heel come to the same level in every take (at most `lim` dB)"""
    x=norm(x); P=split(x,*edges); return norm(sum(p*lin(np.clip(w-top(p,0,.09),-lim,lim)) for p,w in zip(P,want)))
def second(x,lo=-9.,hi=-4.5,lim=12.):
    """the ball of the foot comes down softer than the heel, on a phone too (it plays nothing under 300 Hz): what follows 55 ms after the heel is moved until its loudest moment lies between lo and hi dB"""
    def d(y): e=db(rms(y,6)); return e[int(.075*SR):int(.24*SR)].max()-e[int(.01*SR):int(.068*SR)].max()
    v=max(d(hp(x,100)),d(hp(x,300,4))); return x*lin(np.interp(np.arange(len(x))/SR,(.052,.074),(0,np.clip(np.clip(v,lo,hi)-v,-lim,lim))))
def tame(x,f=2500,over=8.,since=0.):
    """no single grain sticks out: over f Hz nothing jumps more than `over` dB above its own 30 ms (from second `since` on)"""
    a,b=split(x,f); s=rms(b,30); g=np.minimum(1,np.maximum(s,s.max()*.01)*lin(over)/rms(b,.6)); g[:int(since*SR)]=1; return a+b*uniform_filter1d(minimum_filter1d(g,59),59)
def tail(x,*pts): a,b=zip(*pts); return x*lin(np.interp(np.arange(len(x))/SR,a,b))               # volume by hand: (second, dB)
def cap(x,ceil,ms=3.):
    """no peak over `ceil` dBFS: the volume goes down and comes back smoothly around each peak"""
    n=int(ms*SR/1000)|1; g=np.minimum(1,lin(ceil)/np.maximum(np.abs(x),1e-9)); return x*uniform_filter1d(minimum_filter1d(g,n),n)
def soften(x,over=13.): return cap(x,lufs(x)+over)                                              # soft ground has no spike: the first edge at most `over` dB above the loudness
def even(x,to,ms=3): return x*lin(to-top(x,0,.15,ms))                                           # rattles: the sharpest tick of every piece at the same level
def lay(*parts):
    n=max(len(x) for x,g in parts); o=np.zeros(n)
    for x,g in parts: o[:len(x)]+=x*lin(g)
    return o
def phone(x): return lufs(hp(x,250,4))                                                         # what is left of the loudness on a phone speaker
def heel(y):
    """when does the foot land? the attack passes 11, 9, 7 and 5 dB under its top, and the rule of make_steps_hard.py: half way from the start (8 dB, 1 ms level) to the peak"""
    e=db(rms(hp(y,100),2.))[:3360]; f=db(rms(y,1.))[:3360]; at=lambda e,d:int(np.nonzero(e>e.max()-d)[0][0]); a=at(f,8); p=max(0,a-48)+int(np.argmax(np.abs(y[max(0,a-48):a+480]))); return [at(e,d)/SR for d in(11,9,7,5)]+[(a+min(p,a+240))/2/SR]
def finish(x,loud,end):
    """the heel on 0.020 s, soft ends, one loudness, no peak over -6"""
    n=int(end*SR); x=np.pad(x,(4800,4800+n)); shape=lambda o:tail(fade(x[o:o+n],.008,.12),(.013,-10),(.0185,0)); o0=4800+int((land(x,.104,.17)-.1-C)*SR)          # what rustles before the landing stays in the background
    y=min((shape(o0+d) for d in range(-288,289,12)),key=lambda y:max(abs(t-C) for t in heel(y)))   # the place where all these agree best
    for _ in range(4): y=cap(y*lin(loud-lufs(y)),-6)
    return fade(y,.002,.01)
# ---------------------------------------------------------------- the grounds
def grass(k):
    """mountain boots on short grass; over it, 4 dB lower, the grass blades of another recording for the swish"""
    t,(j,u)=((.023,('571933',5.740)),(1.108,('571933',2.888)),(8.573,('571933',12.537)),(11.532,('571932',15.626)),(14.585,('571933',13.435)),(16.857,('571933',7.695)),(17.794,('571932',16.449)),(18.882,('571933',14.365)))[k]
    x=balance(step('556042',t),(-22,-27,-28),7); s=norm(lp(tame(step(j,u,900)),11000)); return second(tame(lay((x,0),(s,-4)),3000,9),-7,-2.5)
def dirt(k):
    """leather boots on packed earth, one recording family and nothing added: more body around 380 Hz for the phone, stone taps held down. The squeak of a small stone at 5.5 kHz in takes 4 and 5 is cut out"""
    i,t=(('530385',.035),('530385',1.021),('530385',2.191),('530385',3.235),('530385',4.223),('530383',3.645),('530385',8.210),('530385',9.195))[k]; x=step(i,t)
    if k in(3,4): x=bell(x,5500,-9,6)
    x=second(tame(tame(balance(low(bell(x,380,6,.8),150,-3),(-20,-26,-33),3),2500,12),5000,11),-10,-3.5); return tail(x,(.28,0),(.32,-14)) if k==6 else x   # take 7: two stones after the step
def sand(k):
    """mountain boots in sand; a little weight comes from the same boots on grass"""
    t,u=((1.029,.023),(3.415,1.108),(8.818,8.573),(7.777,12.485),(12.033,16.857),(17.465,18.882),(19.688,11.532),(20.762,14.585))[k]
    x=balance(step('564893',t,80),(-30,-23,-26),3); w=norm(split(step('556042',u,60),200)[0]); return second(tame(lay((x,0),(w,-14)),2000,9),-8,-3,4)
def snow(k):
    """heavy winter boots on packed, crusty snow"""
    t=(10.309,20.679,23.631,43.681,38.021,40.777,35.948,19.212)[k]
    x=second(tame(balance(step('451988',t,105,order=3),(-27,-24,-25.5),5),3000,8),-9,-5.5); return tail(x,(.25,0),(.30,-14)) if k in(3,6,7) else x     # takes 4, 7 and 8: a thud after the step
def carpet(k):
    """leather shoe on a thick rug (weight, heel and ball); over it the soft hit of a man walking on carpet with the brush of his toe, one more of his soft hits, duller, for the ball, and 20 dB lower the rustle of leather boots on carpet"""
    a,h,b,c,at=((.174,1.753,3.450,.031,.0885),(3.572,2.320,.530,2.046,.137),(7.088,5.170,6.660,8.062,.128),(10.028,9.600,5.680,10.063,.110),(10.778,16.610,7.800,11.096,.1395),(13.140,8.390,4.000,12.046,.132),(16.083,13.120,10.190,12.731,.127),(17.525,2.900,14.370,16.056,.0855))[k]
    w=norm(lp(bell(low(step('205731',a,85),150,-7),450,6,.6),1700,4)); z=step('419163',h,180,order=3); q=np.interp(np.arange(len(z))/SR,(.11,.15),(0,1)); x=lp(z,2000); x=(x*(1-q)+lp(hp(z,600),4000)*lin(6)*q)*lin(-24-lufs(x))
    y=norm(lp(tail(step('419163',b,180,order=3),(.09,0),(.2,-20)),1200,3)); n=int(at*SR); r=norm(lp(hp(tail(step('523290',c,85),(.16,0),(.3,-20)),900),3500))
    x=balance(tame(lay((w,0),(x,-4),(np.pad(y,(n,0))[:len(y)],-11),(r,-20)),1800,9),(-20,-26,-38),4,(300,1300)); return tail(second(soften(x,14),-10,-6,8),(.24,0),(.36,-14))
def gear(k):
    """no step: packed army webbing jolts, the sling moves, the rifle rattles. Where a small metal part rings on one tone, that tone is cut out"""
    b,s,h=(('264694',14.355,14.801),('264697',14.907,9.262),('264696',22.531,29.961),('264691',16.159,17.361),('264690',18.012,5.726),('264699',19.092,11.012),('264692',29.958,40.575),('264695',25.831,27.084))[k]
    def dull(x,*cuts):
        for f,g in cuts: x=bell(x,f,g,8)
        return x
    ring={1:((1741,-6),(2188,-6)),4:((8900,-16),(5545,-14),(6850,-10))}.get(k,()); ting={4:((5767,-18),(7153,-12),(7312,-10)),5:((5658,-10),(5780,-10)),6:((3893,-10),)}.get(k,())
    x=norm(lp(step(b,.25,300,back=.1,fwd=.06,drop=6),2600)); r=even(lp(tame(dull(step('460850',s,700,back=.004,fwd=.02),*ring),1500,6),6500),-15.5); v=even(lp(tame(dull(step('463671',h,500,back=.006,fwd=.02),*ting),1500,6),7500),-21); late=lambda z,ms:np.pad(z,(int(ms*SR/1000),0))
    return tail(soften(lay((x,-2),(late(r,1),0),(late(v,7),0)),14),(.1,0),(.3,-20))
SET=dict(grass=(grass,-24,.46),dirt=(dirt,-24,.45),sand=(sand,-24,.44),snow=(snow,-21,.42),carpet=(carpet,-27,.38),gear=(gear,-28,.40))    # what, loudness, seconds
ROLE={('grass','556042'):'the step',('grass','571933'):'swish of the blades',('grass','571932'):'swish of the blades',('dirt','530385'):'the step',('dirt','530383'):'the step (take 6, same boots, same author)',('sand','564893'):'the step',('sand','556042'):'weight of the same boots, under 200 Hz',('snow','451988'):'the step',
 ('carpet','205731'):'weight, heel and ball',('carpet','419163'):'soft hit with the brush of the toe, then one for the ball, for each take',('carpet','523290'):'rustle of leather boots on carpet, very soft',('gear','460850'):'rifle rattles',('gear','463671'):'sling and harness'}
# ---------------------------------------------------------------- files
def write(p,y):
    q=['-c:a','pcm_s24le'] if p.endswith('wav') else ['-c:a','libvorbis','-q:a','8']
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(OSR),'-ac','1','-i','-']+q+[p],input=np.clip(y,-1,1).astype(np.float32).tobytes(),check=True)
def to44(x): return S.resample_poly(x,147,160)
def build(kind):
    NOW[0]=kind; USED.pop(kind,None); f,loud,end=SET[kind]; T=[finish(f(k),loud,end) for k in range(8)]; p=[phone(x) for x in T]; T=[x*lin(np.clip((np.mean(p)-q)/2,-1,1)) for x,q in zip(T,p)]   # half way between equal on headphones and equal on a phone
    g=int(GRID*OSR); o=np.zeros(8*g)
    for k,x in enumerate(T): y=to44(x); o[k*g:k*g+len(y)]=y
    write(OUT+kind+'.wav',o); write(OUT+kind+'.ogg',o)
    w=np.zeros(int((8*.53+8*.33+.5)*OSR)); t=0.
    for n in range(16):
        y=to44(T[n%8])*lin(3 if n>7 else 0); s=int(t*OSR); w[s:s+len(y)]+=y; t+=.33 if n>7 else .53
    write(OUT+'walk_%s.wav'%kind,w*min(1,lin(-2)/np.abs(w).max()))
    spec([('%s take %d'%(kind,k+1),x) for k,x in enumerate(T)],OUT+'sheet_%s.png'%kind,{'%s take %d'%(kind,k+1):[(C,'heel')] for k in range(8)},.5)
    return dict(name=kind,takes=8,grid=GRID,contact=C,loud=[lufs(x) for x in T],length=[round(float(np.nonzero(np.abs(x)>1e-6)[0][-1]+1)/SR,3) for x in T],what=f.__doc__,sources=[dict(id=i,author=INFO[i]['author'],title=INFO[i]['title'],page=INFO[i]['page'],part=ROLE.get((kind,i),'one jolt of a packed army bag')+': at '+', '.join('%.2f'%t for t in v)+' s') for i,v in USED[kind].items()])
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True); p=OUT+'events_soft.json'; E={e['name']:e for e in (json.load(open(p)) if os.path.exists(p) else [])}
    for k in sys.argv[1:] or SET: E[k]=build(k); print(k,E[k]['loud'])
    json.dump([E[k] for k in SET if k in E],open(p,'w'),indent=1,ensure_ascii=False)
