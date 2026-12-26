import fxview as F,suite
from concurrent.futures import ThreadPoolExecutor
P='local g = game:GetService("SoundService"):FindFirstChild("Guns") local r, e, n = nil, nil, 0 for _, x in game:GetService("SoundService"):GetChildren() do if x.ClassName == "Sound" then n += 1 end end for _, x in g:GetChildren() do if x.ClassName == "ReverbSoundEffect" then r = x else e = x end end return { r.Enabled and 1 or 0, r.WetLevel, r.DecayTime or 0, e.HighGain, n }'
def one(a):
    n,room=a; d=F.run('AKM',[[0.3,'equip','AKM'],[2.6,'fire_down'],[4.0,'fire_up']],4.6,'room'+n.replace(' ',''),room=room,probe=P); f=[x for x in d['frames'] if x.get('probe')]; g=lambda t:[round(v,2) for v in min(f,key=lambda x:abs(x['t']-t))['probe']]; return '%-14s after 1 s %s | after 4.5 s %s | errors %d'%(n,g(1.3),g(4.5),sum(l[1]=='error' for l in d['logs']))
with ThreadPoolExecutor(3) as ex:
    for o in ex.map(one,(('outside',None),('small room',[8,9,0]),('hall',[34,24,0]),('alley',[12,0,4]),('under a roof',[12,9,5]))): print(o)
