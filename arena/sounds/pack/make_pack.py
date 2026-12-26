"""make_pack.py : puts all finished gun sounds into two files, because the account has few uploads left
handling.ogg = everything the hands do (rifles, pistols, shotgun, foley), shots.ogg = main shots, their takes and the echoes, single/ = every main shot and echo alone
pack.json = name -> file, start, length, contact, loudness. Starts are multiples of 0.05 s = whole samples and whole milliseconds, silence behind every sound"""
import json,os,subprocess,sys,numpy as np
from scipy import signal as S
HERE=os.path.dirname(os.path.abspath(__file__))+'/'; OUT=HERE+'../out/'; SR=44100; GRID=2205 # samples = 0.05 s
SHOTS='ak_shot ak_shot_2 ak_shot_3 usp_shot de_shot sg_shot uzi_shot uzi_shot_2 uzi_shot_3 usp_sd ak_far tail_rifle tail_pistol tail_shotgun tail_room'.split()
Q={'handling':('10',.40),'shots':('10',.50)} # vorbis quality, least silence behind a sound (seconds)
FIR=S.firwin(2*48*160+1,.965/160,window=('kaiser',11.)) # 48000 -> 44100: flat to 20 kHz, nothing folds back
def raw(p,sr,cut=()): return np.frombuffer(subprocess.run(['ffmpeg','-v','error',*cut,'-i',p,'-f','f32le','-ac','1','-ar',str(sr),'-'],capture_output=True,check=True).stdout,np.float32).astype(float)
def to44(x): return S.resample_poly(x,147,160,window=FIR) # no delay: sample 0 stays sample 0
def ogg(p,x,q): subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-map_metadata','-1','-c:a','libvorbis','-q:a',q,p],input=x.astype(np.float32).tobytes(),check=True)
def _shelf(x,f,g,sr):
    A=10**(g/40); w=2*np.pi*f/sr; c,s=np.cos(w),np.sin(w); r=np.sqrt(A)*2*s/(2*.707); b,a=[A*((A+1)+(A-1)*c+r),-2*A*((A-1)+(A+1)*c),A*((A+1)+(A-1)*c-r)],[(A+1)-(A-1)*c+r,2*((A-1)-(A+1)*c),(A+1)-(A-1)*c-r]; return S.lfilter(np.array(b)/a[0],np.array(a)/a[0],x)
def loud(x,sr=SR): # same measure as sfxkit.lufs: how loud the ear hears the loudest 100 ms
    y=_shelf(S.sosfilt(S.butter(2,60,'high',fs=sr,output='sos'),x),1700,4.,sr); n=int(.1*sr); y=np.pad(y,(0,max(0,n-len(y)))); return round(float(-.691+10*np.log10(max(np.convolve(y*y,np.ones(n)/n,'valid').max(),1e-12))),1)
db=lambda v:round(float(20*np.log10(max(v,1e-9))),1)
def main():
    E={}; files={'handling':[],'shots':[]}
    for d in('rifles','pistols','shotgun','foley','shots'):
        for e in json.load(open(OUT+d+'/events.json')):
            E[e['name']]=dict(e,dir=d)
            if d!='shots': files['handling'].append(e['name'])
    files['shots']=SHOTS; P={}; os.makedirs(HERE+'single',exist_ok=True)
    for f,names in files.items():
        q,gap=Q[f]; at=0; parts=[]
        for n in names:
            x=to44(raw(OUT+E[n]['dir']+'/'+n+'.wav',48000)); parts.append((n,at,x)); P[n]=dict(file=f,start=at/SR,length=int(np.ceil(len(x)/SR*1000-1e-6))/1000,contact=E[n]['contact'],wobble=E[n]['pitch_wobble'])
            at=int(np.ceil((at+len(x)+gap*SR)/GRID))*GRID
        y=np.zeros(at)
        for n,a,x in parts: y[a:a+len(x)]=x
        ogg(HERE+f+'.ogg',y,q); z=raw(HERE+f+'.ogg',SR); Z=np.pad(z,400); ends=[a for _,a,_ in parts[1:]]+[at]
        print('%s.ogg  %.2f s  %d sounds  %d kB  samples %d (made %d)  peak %.1f dBFS'%(f,len(z)/SR,len(names),os.path.getsize(HERE+f+'.ogg')//1024,len(z),len(y),db(np.abs(z).max())))
        for (n,a,x),b in zip(parts,ends):
            c=z[a:a+len(x)]; lag=int(np.argmax(S.fftconvolve(Z[a:a+len(x)+800],x[::-1],'valid')))-400
            P[n].update(loud=loud(c),peak=db(np.abs(c).max()),lag_samples=lag,error_dB=db(np.sqrt(np.mean((c-x)**2))/np.sqrt(np.mean(x**2))),silence_after=round((b-a-len(x))/SR,3),silence_peak=db(np.abs(z[a+len(x)+64:b-64]).max()),made_loud=E[n]['loud'])
            if f=='shots': ogg(HERE+'single/'+n+'.ogg',x,q)
    json.dump(P,open(HERE+'pack.json','w'),indent=1)
    bad=[n for n,p in P.items() if p['lag_samples']!=0 or p['silence_after']<.25+.15*(p['file']=='shots') or abs(p['loud']-p['made_loud'])>.4]
    for n,p in P.items(): print('%-9s %-18s start %6.2f  length %.3f  contact %.4f  loud %6.1f (made %5.1f)  peak %5.1f  lag %d  error %6.1f dB  silence %.3f s at %6.1f dBFS'%(p['file'],n,p['start'],p['length'],p['contact'],p['loud'],p['made_loud'],p['peak'],p['lag_samples'],p['error_dB'],p['silence_after'],p['silence_peak']))
    print('not right:',bad or 'none')
if __name__=='__main__': main()
