"""hittest.py : every gun shoots at the stand-in soldier (12 studs ahead): is he hit, is there blood, does it go away; and the AK reload with loose magazines counting as solid (the glitch of 2026-12-22)"""
import soldiersim as SS,suite,json,sys
from concurrent.futures import ThreadPoolExecutor
G={'AKM':'AKClient','Pistol':'PistolClient','Deagle':'DeagleClient','R870':'ShotgunClient','Uzi':'UziClient'}
NAMES={k:v['script'] for k,v in suite.GUNS.items()} if hasattr(suite,'GUNS') else {}
def go(k):
    g=suite.GUNS[k]; scr=g['script']; d=SS.run([[.1,'equip',g.get('tool',k)],[1.4,'fire_down'],[2.2,'fire_up']],22 if k=='AKM' else 6,'hit_'+k,guns=(scr,),gun=k,solid=True); n=[len(f['probe'].get('red') or []) for f in d['frames'] if 'probe' in f]; T=[f['t'] for f in d['frames'] if 'probe' in f]; hits=[l for l in d['logs'] if l[1] in('remote','fireserver','server') and 'hit' in json.dumps(l)]
    return '%-8s %s | hit messages %d | most red bits at once %d, first at %.2f s | at the end (%.0f s) %d'%(k,d['err'][:1] or 'no errors',len(hits),max(n),next((t for t,x in zip(T,n) if x),-1),T[-1],n[-1])
if __name__=='__main__':
    ks=list(NAMES) or list(G); print(ks)
    with ThreadPoolExecutor(3) as ex: print('\n'.join(ex.map(go,ks)))
