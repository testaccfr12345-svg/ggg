"""cost.py : script time and garbage per frame, old scripts vs new (interpreted Lune, same machine; only the ratio matters)"""
import json,os,subprocess,sys
import suite
def run(k,dir_,sc):
    g=suite.GUNS[k]; p=lambda n,sub: os.path.join(dir_,n) if dir_ and os.path.exists(os.path.join(dir_,n)) else os.path.join(suite.REPO,sub,n)
    ev=[[0.3,'equip',g['tool']]]+([[1.2,'move',0,1]] if sc=='walk' else [])+(sum([[[1.5+i*3.4,'fire_down'],[1.55+i*3.4,'fire_up'],[2.0+i*3.4,'reload']] for i in range(8)],[]) if sc=='reload' else [])
    mods={'GunConfig':p('GunConfig.lua','guns'),'R870_AnimData':p('R870_AnimData.lua','guns')}
    if not dir_: mods['GunMotion']=suite.REPO+'/guns/GunMotion.lua'
    if not dir_: mods['GunFx']=suite.REPO+'/guns/GunFx.lua'
    s=dict(name=sc,gun=k,fps=60,dur=28,events=ev,scripts=[p('PlayerController.client.lua','player'),p('AKM_Fists.client.lua','player'),p(g['script'],'guns')],modules=mods,profile=True)
    b='runs/cost_%s_%s_%s'%(k,'old' if dir_ else 'new',sc); open(b+'.sc','w').write(json.dumps(s)); r=subprocess.run(['../lune/lune','run','sim.luau',b+'.sc',b+'.json'],capture_output=True,text=True,env=dict(os.environ,GUNSIM=os.getcwd()),timeout=50); os.remove(b+'.sc')
    o={}
    for l in r.stdout.split('\n'):
        if l.startswith('PROF'): q=l.split(); o[q[1]]=(float(q[2]),float(q[4]))
    return o
N={'AKM':'GunViewModel','USP':'PistolView','DEAGLE':'DeagleView','R870':'ShotgunViewModel','UZI':'GunViewModel'}
for k in ('AKM','USP','R870','UZI'):
    for sc in ('walk','reload'):
        a,b=run(k,'old',sc),run(k,'',sc); x,y=a[N[k]],b[N[k]]
        print('%-6s %-7s gun loop %.0f > %.0f us, garbage %.2f > %.2f KB per frame | fists %.0f > %.0f us'%(k,sc,x[0],y[0],x[1],y[1],a['AKM_Fists'][0],b['AKM_Fists'][0]))
