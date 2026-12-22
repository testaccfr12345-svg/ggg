"""battle.py SEED GUN : a whole fight against three soldiers, everything real: errors, how long they live, how long the player lives"""
import wishlab as L,sys,random
seed=int(sys.argv[1]); g=sys.argv[2] if len(sys.argv)>2 else 'AKM'; import suite; tool=suite.GUNS[g]['tool']; R=random.Random(seed)
P='''local o = { s = {}, d = 0 } for _, m in workspace.Enemies:GetChildren() do local t = m:FindFirstChild("Torso") if t then local c = t.CFrame
 table.insert(o.s, { id = m._id, hp = m.Humanoid.Health, dead = m:GetAttribute("Dead") == true, st = m:GetAttribute("State"), y = c.Position.Y, up = c.UpVector.Y, cr = m:GetAttribute("Crouch") == true }) end end
 o.hp = game:GetService("Players").LocalPlayer.Character.Humanoid.Health return o'''
B=[[4,-30,5,3.2,2],[-12,-31,5,8,1.5],[16,-32,5,3.2,2],[-2,-44,6,8,1.5],[6,-12,5,3.2,2]]
ev=[[.1,'equip',tool],[.1,'lua','player.Character.Humanoid.MaxHealth = 1e6 player.Character.Humanoid.Health = 1e6']]
t=2.5
while t<26:
    ev.append([t,'snipe',R.choice(['Torso','Torso','Torso','Head','Left Leg','Right Arm'])]); t+=R.uniform(.12,.9)
    if R.random()<.12: ev.append([t,'move',R.uniform(-1,1),R.uniform(-.4,1),12]); ev.append([t+R.uniform(.4,1.2),'move',0,0,0])
    if R.random()<.06: ev.append([t,'reload'])
    if R.random()<.08: ev.append([t,'attr','Crouch',R.random()<.5])
ev.sort(key=lambda e:e[0])
d=L.run('battle_%s_%d'%(g,seed),ev,30,[L.SO(-8,-36,0,0),L.SO(2,-40,0,0),L.SO(12,-36,0,0)],P,gun=g,boxes=B,seed=seed,fps=60)
def S(p): s=p['s']; return s if isinstance(s,list) else list(s.values())
E=sorted({x[:300] for x in d['err']+d['warn']}); life={}; low=9
for f in d['frames']:
    for s in S(f['probe']):
        L_=life.setdefault(s['id'],[f['t'],None]);
        if s['dead'] and L_[1] is None: L_[1]=f['t']
        if s['dead']: low=min(low,s['y'])
print('seed %d %s: %s | soldiers %d, died after %s s | player lost %d health | lowest dead chest y %.2f (ground -3)'%(seed,g,E[:3] or 'no errors',len(life),[round(b-a,1) if b else 'alive' for a,b in life.values()],1e6-d['frames'][-1]['probe']['hp'],low))
