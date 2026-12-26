"""switchcheck.py : is the left hand on the gun at the first possible shot after a switch, and does the view stay calm when a gun is put away while firing?"""
import json,os,subprocess,sys,numpy as np, suite
from concurrent.futures import ThreadPoolExecutor
from metrics import *
def run(k,ev,dur,tag,fps=60,dir_=None):
    g=suite.GUNS[k]; p=lambda n,sub: os.path.join(dir_,n) if dir_ and os.path.exists(os.path.join(dir_,n)) else os.path.join(suite.REPO,sub,n)
    sc=[p('PlayerController.client.lua','player'),p('AKM_Fists.client.lua','player')]+[p(s,'guns') for s in sorted({'PistolClient.client.lua','AKClient.client.lua',g['script']})]
    mods={'GunConfig':p('GunConfig.lua','guns'),'R870_AnimData':p('R870_AnimData.lua','guns')}
    if not dir_: mods['GunMotion']=suite.REPO+'/guns/GunMotion.lua'
    if not dir_: mods['GunFx']=suite.REPO+'/guns/GunFx.lua'
    s=dict(name=tag,gun=k,fps=fps,dur=dur,events=ev,scripts=sc,modules=mods); b='runs/sw_%s_%s%s'%(k,tag,'_o' if dir_ else ''); open(b+'.sc','w').write(json.dumps(s))
    r=subprocess.run(['../lune/lune','run','sim.luau',b+'.sc',b+'.json'],capture_output=True,text=True,env=dict(os.environ,GUNSIM=os.getcwd()),timeout=50); os.remove(b+'.sc'); d=json.load(open(b+'.json')); os.remove(b+'.json'); return d
def one(a):
    k,dir_=a; g=suite.GUNS[k]; o='USP' if k!='USP' else 'AKM'
    d=run(k,[[0.3,'equip',suite.GUNS[o]['tool']],[1.3,'equip',g['tool']],[1.35,'fire_down'],[3.4,'fire_up'],[3.0,'unequip'],[3.6,'equip',g['tool']]] if k in('AKM','UZI') else [[0.3,'equip',suite.GUNS[o]['tool']],[1.3,'equip',g['tool']]]+[[1.35+i*0.03,'tap'] for i in range(30)]+[[2.9,'tap'],[2.98,'unequip'],[3.6,'equip',g['tool']]],6.0,'sw',dir_=dir_)
    shot=[l[0] for l in d['logs'] if l[1]=='remote' and l[2]=='shot' and l[0]>1.32]; F=FRAME[k]; T,P,R,V=series(d,F); h=handend(d,'LeftArm',k); Th,H,_,_=series(d,'LeftArm',h)
    rest=np.argmin(np.abs(T-5.8)); ih=np.argmin(np.abs(Th-5.8)); loc=lambda i,j:R[i].T@(H[j]-P[i]); L0=loc(rest,ih); res=[]
    for s in shot[:2]:
        i,j=np.argmin(np.abs(T-s)),np.argmin(np.abs(Th-s)); res.append('%.2f s: hand off by %.2f'%(s-1.3,np.linalg.norm(loc(i,j)-L0)))
    c=np.array([f['cam'] for f in d['frames']]); tc=np.array([f['t'] for f in d['frames']]); pit=np.degrees(np.arcsin(np.clip(-c[:,3:].reshape(-1,3,3)[:,1,2],-1,1))); u=3.0 if k in('AKM','UZI') else 2.98; w=(tc[1:]>u-0.002)&(tc[1:]<u+0.3); st=np.diff(pit)[w]
    return '%-6s %s first shots %s | view after putting it away: biggest step %.2f deg'%(k,'old' if dir_ else 'new',', '.join(res) if k!='UZI' else '(one hand) %.2f s'%(shot[0]-1.3),st[np.abs(st).argmax()])
if __name__=='__main__':
    with ThreadPoolExecutor(5) as ex:
        for l in ex.map(one,[(k,x) for k in('AKM','USP','DEAGLE','R870','UZI') for x in('old',None)]): print(l)
