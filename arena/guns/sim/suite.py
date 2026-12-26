"""Run the standard scenarios on the gun scripts.
python3 suite.py TAG [--guns AKM,USP,..] [--sc idle,walk,..] [--dir /path/with/scripts] [--fps 60] [--jitter 0]
Scripts are taken from --dir when the file exists there, otherwise from the repo. Output: runs/TAG/<gun>_<scenario>.json
"""
import json,os,sys,subprocess,argparse
from concurrent.futures import ThreadPoolExecutor
D=os.path.dirname(os.path.abspath(__file__)); REPO='/home/user/ggg/arena'
GUNS={
 'AKM':dict(tool='AKM',script='AKClient.client.lua',frame='Gun',auto=True,mag=30,tac=2.6,empty=3.6),
 'USP':dict(tool='USP Compact',script='PistolClient.client.lua',frame='Frame',auto=False,mag=12,gap=0.17,tac=1.5,empty=1.5),
 'USPSD':dict(tool='USP Compact SD',script='PistolClient.client.lua',frame='Frame',auto=False,mag=12,gap=0.17,tac=1.5,empty=1.5),
 'DEAGLE':dict(tool='Desert Eagle',script='DeagleClient.client.lua',frame='Frame',auto=False,mag=9,gap=0.33,tac=1.5,empty=1.5),
 'GOLD':dict(tool='Gold Desert Eagle',script='DeagleClient.client.lua',frame='Frame',auto=False,mag=9,gap=0.33,tac=1.5,empty=1.5),
 'R870':dict(tool='Remington 870',script='ShotgunClient.client.lua',frame='Gun',auto=False,mag=6,gap=1.1,tac=2.4,empty=6.2),
 'UZI':dict(tool='Mini Uzi',script='UziClient.client.lua',frame='Gun',auto=True,mag=32,tac=2.8,empty=2.8),
}
def shots(g,t,n):
    if g['auto']: return [[t,'fire_down'],[t+n*(0.1 if g['tool']=='AKM' else 0.064)-0.02,'fire_up']]
    return [[t+i*g['gap'],'tap'] for i in range(n)]
def scenarios(k):
    g=GUNS[k]; T=g['tool']; E=[[0.3,'equip',T]]
    S={}
    S['draw']=(2.2,E+[[1.6,'unequip']])
    S['idle']=(6.0,E)
    S['walk']=(8.0,E+[[1.5,'move',0,1],[3.5,'move',0,0],[4.3,'move',1,0],[5.3,'move',-1,0],[6.3,'move',0,0]])
    S['sprint']=(7.0,E+[[1.5,'move',0,1],[2.2,'sprint',True],[4.2,'sprint',False],[4.9,'move',0,0]])
    S['crouch']=(4.0,E+[[1.3,'crouch',True],[2.4,'crouch',False]])
    S['jump']=(3.6,E+[[1.3,'jump'],[2.4,'jump']])
    S['look']=(6.0,E+[[1.3,'look',-60,0,0.18],[2.3,'look',60,0,0.18],[3.3,'look',0,20,0.15],[4.2,'look',0,-20,0.15],[4.9,'look',25,8,0.5]])
    S['fire1']=(3.6,E+sum([shots(g,1.3+i*0.9,1) for i in range(2)],[]))
    S['burst']=(1.3+(g['mag']*(0.1 if g['auto'] else g['gap'])*0.7)+1.6,E+shots(g,1.3,int(g['mag']*0.7)))
    S['reload']=(1.9+g['tac']+0.8,E+shots(g,1.2,3 if k!='R870' else 2)+[[2.1 if k!='R870' else 3.4,'reload']])
    if k=='R870': S['reload']=(7.6,S['reload'][1])
    n=g['mag']; per=(0.12 if k=='AKM' else 0.066) if g['auto'] else g['gap']
    if g['auto']: S['empty']=(1.2+n*per+0.5+g['empty']+0.9,E+[[1.2,'fire_down'],[1.2+n*per+0.45,'fire_up']]) # holds the trigger: the script starts the reload itself
    else: S['empty']=(1.2+n*per+g['empty']+1.2,E+shots(g,1.2,n)+([[1.2+n*per+0.35,'reload']]))
    r0=2.1 if k!='R870' else 3.4
    S['cancel']=(r0+2.6,E+shots(g,1.2,3 if k!='R870' else 2)+[[r0,'reload'],[r0+0.75,'unequip'],[r0+1.3,'equip',T]])
    S['switch']=(3.6,E+[[1.5,'unequip'],[1.5,'equip','AKM' if k!='AKM' else 'USP Compact'],[2.5,'unequip'],[2.55,'equip',T]])
    S['spam']=(3.0,E+[[0.55,'unequip'],[0.65,'equip',T],[0.9,'unequip'],[1.2,'equip',T]])
    S['movefire']=(4.5,E+[[1.2,'move',0,1],[1.4,'sprint',True]]+shots(g,2.0,6 if g['auto'] else 2)+[[2.8,'jump'],[3.4,'sprint',False],[3.6,'move',0,0]])
    S['moverl']=(1.9+g['tac']+(5.0 if k=='R870' else 1.4),E+shots(g,1.2,2)+[[1.3,'move',0,1],[2.1 if k!='R870' else 3.6,'reload'],[3.0,'look',40,0,0.3],[4.2,'move',0,0]])
    return S
def run(tag,k,sc,dir_,fps,jit,extra=None,hitches=None):
    g=GUNS[k]; dur,ev=scenarios(k)[sc]
    def pick(n,sub):
        p=os.path.join(dir_,n) if dir_ else ''
        return p if p and os.path.exists(p) else os.path.join(REPO,sub,n)
    scripts=[pick('PlayerController.client.lua','player'),pick('AKM_Fists.client.lua','player')]
    names=[g['script']]
    if sc=='switch': names+=['AKClient.client.lua' if k!='AKM' else 'PistolClient.client.lua']
    scripts+=[pick(n,'guns') for n in names]
    mods={}
    for n in ('GunConfig.lua','R870_AnimData.lua'): mods[n[:-4]]=pick(n,'guns')
    for d in filter(None,[dir_,REPO+'/guns']):
        for f in os.listdir(d):
            if f.startswith('Gun') and f.endswith('.lua') and '.client' not in f and '.server' not in f and f!='GunConfig.lua' and f[:-4] not in mods: mods[f[:-4]]=os.path.join(d,f)
    q=os.path.join(REPO,'guns/GunFx.lua')
    if os.path.exists(q) and 'GunMotion' in mods: mods['GunFx']=q
    s=dict(name=sc,gun=k,fps=fps,jitter=jit,dur=dur,events=[e for e in ev],scripts=scripts,modules=mods)
    if hitches: s['hitches']=hitches
    o='%s/runs/%s'%(D,tag); os.makedirs(o,exist_ok=True); b='%s/%s_%s'%(o,k,sc)
    open(b+'.sc','w').write(json.dumps(s))
    r=subprocess.run([os.environ.get('LUNE',D+'/../lune/lune'),'run',D+'/sim.luau',b+'.sc',b+'.json'],capture_output=True,text=True,env=dict(os.environ,GUNSIM=D),timeout=60)
    os.remove(b+'.sc')
    out=(r.stdout.strip().split('\n') or [''])[-1]; err=r.stderr.strip()
    e=[l.strip() for l in err.split('\n') if 'ERROR' in l]
    return '%-7s %-9s %s%s'%(k,sc,out,('\n   '+e[0][:200]) if e else '')
if __name__=='__main__':
    a=argparse.ArgumentParser(); a.add_argument('tag'); a.add_argument('--guns',default='AKM,USP,DEAGLE,R870,UZI'); a.add_argument('--sc',default=''); a.add_argument('--dir',default=''); a.add_argument('--fps',type=float,default=60); a.add_argument('--jitter',type=float,default=0); a.add_argument('--quiet',action='store_true')
    a=a.parse_args(); jobs=[]
    for k in a.guns.split(','):
        for sc in (a.sc.split(',') if a.sc else scenarios(k)): jobs.append((k,sc))
    with ThreadPoolExecutor(4) as ex:
        R=list(ex.map(lambda j: run(a.tag,j[0],j[1],a.dir,a.fps,a.jitter),jobs))
    bad=[r for r in R if ' 0 errors' not in r]
    print('\n'.join((bad[:6]+['... %d more'%(len(bad)-6)] if len(bad)>6 else bad) if a.quiet else R)); print(len(R),'runs,',len(bad),'with errors')
