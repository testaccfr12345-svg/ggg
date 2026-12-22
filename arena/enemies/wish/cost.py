"""cost.py : rays per frame of every script in a fight with three soldiers"""
import wishlab as L,collections,sys
import numpy as np
P='''return { r = _G.RAYTAKE and _G.RAYTAKE() or {} }'''
B=[[4,-30,5,3.2,2],[-12,-31,5,8,1.5],[16,-32,5,3.2,2],[-2,-44,6,8,1.5]]
d=L.run('cost',[[.05,'raycount'],[.1,'lua','player.Character.Humanoid.MaxHealth = 1e9 player.Character.Humanoid.Health = 1e9'],[.2,'equip','AKM'],[3,'fire_down'],[5,'fire_up']],16,[L.SO(-8,-36,0,0),L.SO(2,-40,0,0),L.SO(12,-36,0,0)],P,boxes=B,fps=60)
print('errors',d['err'][:2]); C=collections.defaultdict(list)
for f in d['frames']:
    r=f['probe']['r']; r=r if isinstance(r,dict) else {}
    for k in r: C[k]
    for k in C: C[k].append(r.get(k,0))
for k,v in C.items(): print('%-28s mean %.1f per frame, 99%% %d, worst %d'%(k,np.mean(v),np.percentile(v,99),max(v)))
