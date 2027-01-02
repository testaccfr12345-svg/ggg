"""flash, light, beam and smoke of the repo scripts against the approved round 1 scripts: same settings, same amounts, same timing"""
import os,json,subprocess,numpy as np,suite
from concurrent.futures import ThreadPoolExecutor
BW=os.path.abspath('../fx/before_wire'); G=suite.REPO+'/guns'
P='local r, l = 0, 0 for _, x in workspace.CurrentCamera:GetDescendants() do if x.ClassName == "ParticleEmitter" then r += x.Rate or 0 elseif x.ClassName == "PointLight" then l += x.Brightness or 0 elseif x.ClassName == "Beam" and x.Enabled then l += 1000 end end return { r, l }'
def run(k,d,tag):
    g=suite.GUNS[k]; ev=[[0.1,'equip',g['tool']]]
    if k in('AKM','UZI'): ev+=[[1.8,'fire_down'],[3.0,'fire_up'],[5.2,'fire_down'],[5.25,'fire_up']]
    else:
        gap=1.1 if k=='R870' else .3
        for i in range(4): ev+=[[1.8+i*gap,'fire_down'],[1.85+i*gap,'fire_up']]
    m={n:d+'/%s.lua'%n for n in('GunConfig','GunMotion','R870_AnimData')}
    if d==G: m['GunFx']=G+'/GunFx.lua'
    b='runs/of_%s_%s'%(k,tag); sc=dict(name=tag,gun=k,fps=60,dur=7.6,fx=True,probe=P,events=ev,scripts=[suite.REPO+'/player/PlayerController.client.lua',suite.REPO+'/player/AKM_Fists.client.lua',d+'/'+g['script']],modules=m); open(b+'.sc','w').write(json.dumps(sc)); subprocess.run(['../lune/lune','run','sim.luau',b+'.sc',b+'.json'],capture_output=True,text=True,env=dict(os.environ,GUNSIM=os.getcwd()),timeout=55); d=json.load(open(b+'.json')); os.remove(b+'.json'); return d
def summ(d):
    S={}; shots=sum(l[1]=='remote' and l[2]=='shot' for l in d['logs'])
    for e in d['fx']:
        if e.get('clear'): continue
        fam='FLASH' if e['tex'][-15:] in('129601674159879','100601335369827','106897958959119','121086473214481') or e['tex'].endswith('78303964923788') else e['tex'][-15:]
        key=(fam,tuple(np.round(e['life'],3)),tuple(np.round(e['speed'],2)),e['spread'],e['drag'],e['le'],round(e['li'],2),e['lock'],e['dir'] if e['speed'][1] else '',tuple(np.round(e['acc'],1)),e['orient'],str(np.round(e.get('color') or 0,2).tolist())); S.setdefault(key,[]).append(e['n'])
    f=d['frames']; r=[x['probe'][0] for x in f if x.get('probe')]; l=[x['probe'][1] for x in f if x.get('probe')]
    return shots,S,np.array(r),np.array(l),[x[2] for x in d['logs'] if x[1]=='error']
def job(k):
    a,b=summ(run(k,BW,'o')),summ(run(k,G,'n')); out=['%s shots %d / %d %s'%(k,a[0],b[0],b[4][:1] or '')]
    for key in sorted(set(a[1])|set(b[1]),key=str): x,y=a[1].get(key),b[1].get(key); out.append('   %-16s %s old %s new %s'%(key[0],'same settings' if x and y else 'DIFFERENT '+str(key[1:]),x and '%d emits, %.1f each'%(len(x),np.mean(x)),y and '%d emits, %.1f each'%(len(y),np.mean(y))))
    n=min(len(a[2]),len(b[2])); out.append('   barrel smoke: old total %.0f new %.0f, on in %d / %d frames | light frames %d / %d, flame frames %d / %d'%(a[2].sum(),b[2].sum(),(a[2]>0).sum(),(b[2]>0).sum(),(a[3]%1000>.01).sum(),(b[3]%1000>.01).sum(),(a[3]>=1000).sum(),(b[3]>=1000).sum())); return '\n'.join(out)
with ThreadPoolExecutor(4) as ex: print('\n'.join(ex.map(job,('AKM','USP','USPSD','DEAGLE','R870','UZI'))))
