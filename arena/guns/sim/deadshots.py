"""deadshots.py : does a dead player still shoot, and does a gun that comes back throw out old shells? old code (git HEAD) against the files on disk"""
import suite,kickcmp as K,os
from concurrent.futures import ThreadPoolExecutor
def run(a):
    k,tag,d=a; g=suite.GUNS[k]; ev=[[0.1,'equip',g['tool']],[1.8,'fire_down'],[1.83,'fire_up'],[3.0,'die']]+sum([[[3.2+i*.4,'fire_down'],[3.23+i*.4,'fire_up']] for i in range(5)],[])+[[5.6,'respawn'],[6.6,'unequip'],[7.2,'equip',g['tool']]]
    r=K.run(k,d,ev,9.0,'dead'+tag,True); shots=[l[0] for l in r['logs'] if l[1]=='remote' and l[2]=='shot']; late=0; n0=None
    for f in r['frames']:
        c=sum(1 for p in f['parts'] if 'Casing' in p) if isinstance(f['parts'],dict) else 0
        if f['t']>5.55: n0=c if n0 is None else n0; late=max(late,c-n0)
    fx=[x for x in r['fx'] if x['t']>5.55]; return '%-7s %-4s shots while dead %d | effects after coming back without a shot %d | errors %s'%(k,tag,sum(3.0<t<5.6 for t in shots),len(fx),r.get('errors') or 'none')
if __name__=='__main__':
    H=os.path.abspath('../fx/head'); N=suite.REPO+'/guns'
    with ThreadPoolExecutor(4) as ex: print('\n'.join(ex.map(run,[(k,t,d) for k in('USP','DEAGLE','AKM','R870') for t,d in(('old',H),('new',N))])))
