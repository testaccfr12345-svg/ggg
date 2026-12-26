"""soundtimes.py GUN [tac|empty|draw] : when does what touch? Prints, in real seconds after the start, every sound the script starts now and every moment a moving part (magazine, slide, bolt, pump, shell, left hand) suddenly stops, starts or turns around against the gun"""
import sys,json,os,subprocess,numpy as np,suite
def M(c): m=np.eye(4); m[:3,3]=c[:3]; m[:3,:3]=np.array(c[3:]).reshape(3,3); return m
def run(k,mode,fps=120):
    g=suite.GUNS[k]; A=suite.REPO; n=g['mag']; per=.1 if k=='AKM' else .064
    ev=[[.1,'equip',g['tool']]]; T0=.1; dur=2.6
    if mode=='tac': ev+=[[2.6,'fire_down'],[2.63,'fire_up'],[3.4,'reload']]; T0=3.4; dur=3.4+g['tac']+1.2
    if mode=='empty':
        if g['auto']: e=2.6+n*per*1.25+1.2; ev+=[[2.6,'fire_down'],[e,'fire_up']]; T0=None; dur=e+g['empty']+2.5
        else:
            gap=g.get('gap',.3)+.06; ev+=[x for i in range(n+1) for x in ([2.6+i*gap,'fire_down'],[2.63+i*gap,'fire_up'])]; T0=None; dur=2.6+(n+1)*gap+g['empty']+2.5
    b='runs/st_%s_%s'%(k,mode); sc=dict(name='st',gun=k,fps=fps,dur=dur,ground=True,floorY=-3,events=ev,scripts=[A+'/player/PlayerController.client.lua',A+'/player/AKM_Fists.client.lua',A+'/guns/'+g['script']],modules={x:A+'/guns/%s.lua'%x for x in('GunConfig','GunMotion','R870_AnimData','GunFx')})
    json.dump(sc,open(b+'.sc','w')); subprocess.run(['../lune/lune','run','sim.luau',b+'.sc',b+'.json'],capture_output=True,env=dict(os.environ,GUNSIM=os.getcwd()),timeout=58); r=json.load(open(b+'.json')); return r,T0
def main(k,mode):
    r,T0=run(k,mode); st=r['statics']; er=[l[2][:120] for l in r['logs'] if l[1]=='error']; snd=[(l[0],l[2]) for l in r['logs'] if l[1]=='sound']
    if T0 is None: # the reload starts by itself: first sound that is no shot, tail or click
        shots=[l[0] for l in r['logs'] if l[1]=='remote' or l[1]=='emit']; last=max(x for x,_ in snd if any(abs(x-y)<.02 for y in shots)) if shots else 0; T0=last
        print('(time 0 = the last shot)')
    print(k,mode,'errors',er[:1] or 0); print('sounds now:',' '.join('%.3f:%s'%(t-T0,s.split('/')[-1][-15:]) for t,s in snd if t>=T0-.02))
    F=[f for f in r['frames'] if f['t']>=T0-.05]; gun=suite.GUNS[k]['frame']; gi=[i+1 for i,s in enumerate(st) if s['name']==gun]
    P={}
    for f in F:
        d=dict((i,c) for i,c in f['parts']+f['hid']); g=next((d[i] for i in gi if i in d),None)
        if g is None: continue
        G=np.linalg.inv(M(g)); vis=set(i for i,_ in f['parts'])
        for i,c in d.items():
            n=st[i-1]['name']
            if n in(gun,) or st[i-1].get('group')=='AKM_Fists' or n in('Hole',): continue
            P.setdefault((i,n),[]).append((f['t']-T0,(G@M(c))[:3,3],i in vis))
    for (i,n),L in sorted(P.items(),key=lambda x:x[0][1]):
        t=np.array([x[0] for x in L]); p=np.array([x[1] for x in L])
        if len(t)<5 or np.ptp(p,axis=0).max()<.02: continue
        v=np.diff(p,axis=0)/np.diff(t)[:,None]; a=np.linalg.norm(np.diff(v,axis=0),axis=1); o=[]
        for j in range(1,len(a)-1):
            if a[j]>=a[j-1] and a[j]>a[j+1] and a[j]>1.0: o.append((t[j+1],np.linalg.norm(v[j]),np.linalg.norm(v[j+1])))
        o=[x for x in o if not any(abs(x[0]-y[0])<.02 and abs(y[1]-y[2])>abs(x[1]-x[2]) for y in o if y is not x)]
        if o: print('  %-12s'%n,' '.join('%.3f(%.1f>%.1f)'%x for x in o[:16]))
if __name__=='__main__': main(sys.argv[1],sys.argv[2] if len(sys.argv)>2 else 'tac')
