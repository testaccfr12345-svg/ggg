import os,json,subprocess,numpy as np,suite,holdlab as H,view as V
from concurrent.futures import ThreadPoolExecutor
exec(open('h_final.py').read()); BW=os.path.abspath('../fx/before_wire'); HT=os.path.abspath('../fx/holdtest')
def run(k,script,cfg,ev,dur,tag):
    g=suite.GUNS[k]; b='runs/ht_%s_%s'%(k,tag); sc=dict(name=tag,gun=k,fps=60,dur=dur,events=ev,scripts=[suite.REPO+'/player/PlayerController.client.lua',suite.REPO+'/player/AKM_Fists.client.lua',script],modules={'GunConfig':cfg,'GunMotion':BW+'/GunMotion.lua','R870_AnimData':BW+'/R870_AnimData.lua'}); open(b+'.sc','w').write(json.dumps(sc)); q=subprocess.run(['../lune/lune','run','sim.luau',b+'.sc',b+'.json'],capture_output=True,text=True,env=dict(os.environ,GUNSIM=os.getcwd()),timeout=50); d=json.load(open(b+'.json')); os.remove(b+'.json'); return d,[l for l in d['logs'] if l[1]=='error']
def pose(d,t):
    fr=min(d['frames'],key=lambda f:abs(f['t']-t)); o={}
    for pid,c in fr['parts']+list(fr.get('hid') or []):
        n=d['statics'][pid-1]['name']
        if n in('Gun','Slide','LeftArm','RightArm','Frame') and n not in o: o[n]=np.array(c)
    return o
def job(k):
    H.G=BW+'/'; g=suite.GUNS[k]; out=[]
    for n in('A','B','NOW'):
        s,cfg=H.patch(k,PICK[k].get(n,{})); D='runs/ht_%s'%k; os.makedirs(D,exist_ok=True); p1,p2=os.path.abspath(D+'/s_%s.lua'%n),os.path.abspath(D+'/c_%s.lua'%n); open(p1,'w').write(s); open(p2,'w').write(cfg)
        want,_=run(k,p1,p2,[[0.1,'equip',g['tool']]],3.1,'w'+n); got,e=run(k,HT+'/'+g['script'],BW+'/GunConfig.lua',[[0.1,'equip',g['tool']],[0.6,'lua','G.HoldPick = "%s"'%('B' if n!='B' else 'A')],[1.2,'lua','G.HoldPick = "%s"'%n]],3.1,'g'+n); a,b=pose(want,3.0),pose(got,3.0); out.append('%s %-3s worst difference %.4f %s'%(k,n,max(np.abs(a[x]-b[x]).max() for x in a if x in b),e[:1]))
    # shoot, reload, put away and draw again in hold A
    ev=[[0.05,'lua','G.HoldPick = "A"'],[0.1,'equip',g['tool']]]+[[1.0+i*.4,x] for i in range(3) for x in('fire_down',)]+[[1.05+i*.4,'fire_up'] for i in range(3)]+[[2.9,'reload'],[5.2,'unequip'],[5.3,'equip',g['tool']],[6.0,'lua','G.HoldPick = "B"'],[6.3,'fire_down'],[6.35,'fire_up']]
    d,e=run(k,HT+'/'+g['script'],BW+'/GunConfig.lua',sorted(ev,key=lambda x:x[0]),7.4,'play'); out.append('%s play in A and B: %d shots, errors %s'%(k,sum(l[1]=='remote' and l[2]=='shot' for l in d['logs']),e[:1] or 'none')); return out
with ThreadPoolExecutor(4) as ex:
    for o in ex.map(job,('AKM','USP','DEAGLE','R870','UZI')): print('\n'.join(o))
