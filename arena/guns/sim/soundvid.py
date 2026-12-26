"""soundvid.py : a video of the real gun script with every sound it starts, at the moment, loudness and speed it starts them.
make(out.mp4, gun, events, seconds, files) : files = { asset id (digits) or name : (wav, extra gain dB) }; a magazine that falls gets its floor sound from FLOOR[gun]"""
import sys,os,json,subprocess,numpy as np,suite,view as V
sys.path.insert(0,'/tmp/claude-0/s/616169558719/scratchpad/sfx'); from sfxkit import *
FLOOR={'AKM':'mag_floor_rifle','UZI':'mag_floor_uzi','USP':'mag_floor_pistol','USPSD':'mag_floor_pistol','DEAGLE':'mag_floor_pistol'}
def run(k,ev,dur,tag,scripts=None,mods=None,fps=60):
    g=suite.GUNS[k]; A=suite.REPO; b='runs/sv_'+tag; M={x:A+'/guns/%s.lua'%x for x in('GunConfig','GunMotion','R870_AnimData','GunFx','GunSounds') if os.path.exists(A+'/guns/%s.lua'%x)}; M.update(mods or {})
    sc=dict(name=tag,gun=k,fps=fps,dur=dur,fx=True,ground=True,floorY=-3,events=ev,scripts=scripts or [A+'/player/PlayerController.client.lua',A+'/player/AKM_Fists.client.lua',A+'/guns/'+g['script']],modules=M)
    json.dump(sc,open(b+'.sc','w')); r=subprocess.run(['../lune/lune','run','sim.luau',b+'.sc',b+'.json'],capture_output=True,text=True,env=dict(os.environ,GUNSIM=os.getcwd()),timeout=58)
    if not os.path.exists(b+'.json'): raise SystemExit(r.stderr[-600:])
    return json.load(open(b+'.json'))
def sound(r,k,files,dur,floor=True):
    n=int((dur+1.5)*SR); o=np.zeros(n); used=[]; miss=set()
    for l in r['logs']:
        if l[1]!='sound': continue
        key=str(l[2]).split('/')[-1]; vol=l[3] if len(l)>3 and l[3] is not None else .5; sp=l[4] if len(l)>4 and l[4] else 1
        if key not in files: miss.add(key); continue
        w,g=files[key]; x=load(w)*lin(g)*vol; x=S.resample(x,int(len(x)/sp)) if abs(sp-1)>1e-3 else x; a=int(l[0]*SR); m=min(len(x),n-a); o[a:a+m]+=x[:m]; used.append((round(l[0],3),key,round(vol,2)))
    if floor and k in FLOOR and FLOOR[k] in files: # a thrown magazine reaches the ground
        st=r['statics']; seen={}
        for f in r['frames']:
            for i,c in f['parts']:
                if 'Mag' in st[i-1]['name'] and not st[i-1].get('group')=='AKM_Fists' and c[1]-(f['cam'][1])<-4.2 and i not in seen: seen[i]=f['t']
        for i,t in seen.items(): w,g=files[FLOOR[k]]; x=load(w)*lin(g-7)*.7; a=int(t*SR); m=min(len(x),n-a); o[a:a+m]+=x[:m]; used.append((round(t,3),'floor',.7))
    return o[:int(dur*SR)],sorted(used),miss
def make(out,k,ev,dur,files,tag='v',W=896,H=414,t0=0.,title=None,r=None,shot_peak=-1.):
    r=r or run(k,ev,dur,tag); err=[l[2][:160] for l in r['logs'] if l[1]=='error']; a,used,miss=sound(r,k,files,dur); a=a[int(t0*SR):]; a=limit(a*lin(-3),shot_peak); save(out[:-4]+'.wav',a)
    F=[f for f in r['frames'] if f['t']>=t0]; p=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(W,H),'-r','60','-i','-','-i',out[:-4]+'.wav','-c:v','libx264','-pix_fmt','yuv420p','-crf','20','-preset','fast','-c:a','aac','-b:a','256k','-shortest','-movflags','+faststart',out],stdin=subprocess.PIPE)
    for f in F: p.stdin.write(V.render(r,f,W,H,ss=1).convert('RGB').tobytes())
    p.stdin.close(); p.wait(); return dict(errors=err,used=used,missing=sorted(miss),frames=len(F),size=os.path.getsize(out))
if __name__=='__main__':
    import time; s=time.time(); L='/tmp/claude-0/s/616169558719/scratchpad/sfx/'
    print(make('/tmp/claude-0/s/616169558719/scratchpad/sfx/tmp/test.mp4','AKM',[[.1,'equip','AKM'],[2.2,'fire_down'],[2.5,'fire_up'],[3.0,'reload']],6.,{'79353004725229':(L+'old/raw/674742.mp3',0),'89348317732309':(L+'old/raw/855601.mp3',0),'92548218332516':(L+'old/raw/855843.mp3',0)}),round(time.time()-s,1),'s')
