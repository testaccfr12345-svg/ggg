"""solidcheck.py : the reload of every gun with loose things counting as solid must look the same as without (2026-12-22: the thrown magazine pushed the gun into his face)"""
import json,os,subprocess,suite,numpy as np
from concurrent.futures import ThreadPoolExecutor
def run(k,solid):
    g=suite.GUNS[k]; G=suite.REPO+'/guns'; b='runs/sl_%s%d'%(k,solid); ev=[[.1,'equip',g['tool']],[1.3,'fire_down'],[1.33,'fire_up'],[2.2,'reload'],[5.6,'fire_down'],[5.63,'fire_up'],[6.2,'reload']]
    sc=dict(name='sl',gun=k,fps=60,dur=9,solid=bool(solid),ground=True,floorY=-3,events=ev,scripts=[suite.REPO+'/player/PlayerController.client.lua',suite.REPO+'/player/AKM_Fists.client.lua',G+'/'+g['script']],modules={x:G+'/%s.lua'%x for x in('GunConfig','GunMotion','R870_AnimData','GunFx')})
    open(b+'.sc','w').write(json.dumps(sc)); subprocess.run(['../lune/lune','run','sim.luau',b+'.sc',b+'.json'],capture_output=True,env=dict(os.environ,GUNSIM=os.getcwd()),timeout=50); return json.load(open(b+'.json'))
def go(k):
    A,B=run(k,0),run(k,1); o=[]; er=[l[2][:150] for l in B['logs'] if l[1]=='error']
    for a,b in zip(A['frames'],B['frames']):
        pa,pb=dict((i,c) for i,c in a['parts']),dict((i,c) for i,c in b['parts']); q=[np.linalg.norm(np.array(pa[i][:3])-np.array(pb[i][:3])) for i in pa if i in pb and np.linalg.norm(np.array(pa[i][:3])-np.array(a['cam'][:3]))<4]
        if q: o.append((a['t'],max(q)))
    m=max(o,key=lambda x:x[1]); return '%-7s errors %s | no part of gun and arms moves more than %.3f studs away from its path (%.2f s, %d frames)'%(k,er[:1] or 0,m[1],m[0],len(o))
if __name__=='__main__':
    0 and print({k:(type(v).__name__,(list(v)[:3] if hasattr(v,'__iter__') and not isinstance(v,str) else v)) for k,v in run('AKM',1)['frames'][200].items()})
    with ThreadPoolExecutor(3) as ex: print('\n'.join(ex.map(go,suite.GUNS)))
