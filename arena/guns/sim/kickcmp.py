"""kickcmp.py [guns] : old kick (scratchpad/fx/before_wire) against the scripts in the repo: one shot and a burst"""
import sys,os,json,subprocess,numpy as np,suite
from metrics import *
from concurrent.futures import ThreadPoolExecutor
OLD=os.path.abspath('../fx/before_wire'); NEW=suite.REPO+'/guns'
def run(k,d,ev,dur,tag,fx=False):
    g=suite.GUNS[k]; b='runs/kc_%s_%s'%(k,tag); m={'GunConfig':d+'/GunConfig.lua','GunMotion':d+'/GunMotion.lua','R870_AnimData':d+'/R870_AnimData.lua'}
    if os.path.exists(d+'/GunFx.lua'): m['GunFx']=d+'/GunFx.lua'
    s=dict(name=tag,gun=k,fps=60,dur=dur,events=ev,fx=fx,scripts=[suite.REPO+'/player/PlayerController.client.lua',suite.REPO+'/player/AKM_Fists.client.lua',d+'/'+g['script']],modules=m); open(b+'.sc','w').write(json.dumps(s)); r=subprocess.run(['../lune/lune','run','sim.luau',b+'.sc',b+'.json'],capture_output=True,text=True,env=dict(os.environ,GUNSIM=os.getcwd()),timeout=55); d=json.load(open(b+'.json')); os.remove(b+'.json'); E=[l for l in d['logs'] if l[1]=='error']
    if E: print('ERR',k,tag,E[0][2][:300])
    return d
def ev(k,burst):
    e=[[0.3,'equip',suite.GUNS[k]['tool']]]
    if not burst: return e+[[1.3,'fire_down'],[1.33,'fire_up']],2.9
    if k in('AKM','UZI'): return e+[[1.3,'fire_down'],[2.3,'fire_up']],3.4
    n,gap={'R870':(3,.9),'DEAGLE':(4,.36)}.get(k,(5,.22))
    for i in range(n): e+=[[1.3+i*gap,'fire_down'],[1.33+i*gap,'fire_up']]
    return e,1.3+n*gap+1.2
def meas(k,d,burst,tag):
    e,dur=ev(k,burst); d=run(k,d,e,dur,tag); T,P,R,V=series(d,FRAME[k]); i=T>1.24; T=T[i]; r=relrot(R[i],R[i][0]); p=P[i]-P[i][0]; r=np.array(r); tc=np.array([f['t'] for f in d['frames']]); c=np.array([f['cam'] for f in d['frames']])[tc>1.24]; cp=np.degrees(np.arcsin(np.clip(-c[:,3:].reshape(-1,3,3)[:,1,2],-1,1))); return T-1.3,p,r,cp-cp[0]
def job(a):
    k,b=a; o=meas(k,OLD,b,'o%d'%b); n=meas(k,NEW,b,'n%d'%b); out=[]
    for nm,(T,p,r,c) in(('old',o),('new',n)):
        i=np.abs(r[:,0]).argmax(); j=p[:,2].argmax(); half=T[i:][np.abs(r[i:,0])<abs(r[i,0])/2]; out.append('%s %-6s %s | up %5.1f deg at %.3f s, half at %.2f | back %.3f at %.3f | side %4.1f roll %4.1f | lift %.3f | view %.1f'%(nm,k,'burst' if b else 'shot ',r[i,0],T[i],half[0] if len(half) else 9,p[j,2],T[j],np.abs(r[:,1]).max(),np.abs(r[:,2]).max(),p[:,1].max(),np.abs(c).max()))
    return out
if __name__=='__main__':
    G=sys.argv[1].split(',') if len(sys.argv)>1 else ['AKM','USP','USPSD','DEAGLE','R870','UZI']
    with ThreadPoolExecutor(4) as ex:
        for o in ex.map(job,[(k,b) for k in G for b in(False,True)]): print('\n'.join(o))
