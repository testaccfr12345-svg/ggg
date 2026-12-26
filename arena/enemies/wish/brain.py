"""brain.py : how the new brain behaves. python3 brain.py [names]"""
import sys,worldlab as W,numpy as np
from concurrent.futures import ThreadPoolExecutor
AI='../ai/SoldierAI.server.lua'
PROBE='''local o = { s = {} } for _, m in workspace.Enemies:GetChildren() do local r = m:FindFirstChild("HumanoidRootPart") local l = r.CFrame.LookVector local h = m:FindFirstChild("Head") local c = h and h:FindFirstChild("Callout")
 table.insert(o.s, { id = m._id, st = m:GetAttribute("State"), aim = m:GetAttribute("Aim") == true, cr = m:GetAttribute("Crouch") == true, dead = m:GetAttribute("Dead") == true, hp = m.Humanoid.Health, x = r.Position.X, z = r.Position.Z, lx = l.X, lz = l.Z, say = c and c.TextLabel.Text or nil, rl = m:GetAttribute("ReloadAt") }) end
local c = game:GetService("Players").LocalPlayer.Character o.x, o.z, o.hp = c.HumanoidRootPart.Position.X, c.HumanoidRootPart.Position.Z, c.Humanoid.Health return o'''
COUNT='''local me = game:GetService("Players").LocalPlayer.Character game:GetService("ReplicatedStorage").EnemyRemote.OnClientEvent:Connect(function(k, m, o, e, n, inst) if k == "shot" then print("SHOT " .. tostring(m._id) .. " " .. (inst and inst:IsDescendantOf(me) and "HIT" or "miss")) end end) me.Humanoid.MaxHealth = 1e9 me.Humanoid.Health = 1e9'''
def go(tag,ev,dur,spawns,boxes=(),seed=1):
    return W.run(tag,[[.1,'lua',COUNT]]+ev,dur,spawns,PROBE,guns=(),ai=AI,boxes=boxes,seed=seed,fps=30)
def first(d,f): return next((x['t'] for x in d['frames'] if f(x['probe'])),None)
def S(p): s=p['s']; return s if isinstance(s,list) else list(s.values())
def shots(d): L=[l for l in d['logs'] if l[1]=='print' and 'SHOT' in str(l[2])]; return [(l[0],l[2].split()[1],'HIT' in l[2]) for l in L]
SO=lambda x,z,lx,lz,**k:[x,z,lx,lz,{'Enemy':'Soldier',**k}]
def behind(name,ev,dist=34): # soldier looks away (to -z), the player comes from +z
    d=go(name,ev,9,[SO(0,-dist,0,-dist-10)]); a=first(d,lambda p:S(p) and S(p)[0]['st']!='calm'); c=first(d,lambda p:S(p) and S(p)[0]['st']=='combat'); near=min(np.hypot(f['probe']['x']-S(f['probe'])[0]['x'],f['probe']['z']-S(f['probe'])[0]['z']) for f in d['frames'] if S(f['probe'])); at=lambda t:'never' if t is None else '%.1f s at %.1f studs'%(t,next(np.hypot(f['probe']['x']-S(f['probe'])[0]['x'],f['probe']['z']-S(f['probe'])[0]['z']) for f in d['frames'] if f['t']>=t))
    sh=shots(d); return '%-22s noticed %s | fights %s | came as close as %.1f | first shot %s | errors %s'%(name,at(a),at(c),near,'%.1f s'%sh[0][0] if sh else 'none',(d['err']+d['warn'])[:1] or 0)
def front(dist):
    d=go('front%d'%dist,[],7,[SO(0,-dist,0,0)]); a=first(d,lambda p:S(p) and S(p)[0]['st'] in('alert','combat')); sh=shots(d); return 'in front at %3d studs   alert after %s | first shot %s | errors %s'%(dist,a and '%.2f s'%a,'%.2f s'%sh[0][0] if sh else 'none',(d['err']+d['warn'])[:1] or 0)
def fight(name,spawns,boxes=(),dur=24,ev=()):
    d=go(name,list(ev),dur,spawns,boxes); sh=shots(d); o=[]; ids={}
    for f in d['frames']:
        for s in S(f['probe']): ids.setdefault(s['id'],[]).append((f['t'],s))
    for i,L in ids.items():
        t0=next((t for t,s in L if s['st']=='combat'),None)
        if t0 is None: o.append('  soldier %d never fights'%i); continue
        F=[(t,s) for t,s in L if t>=t0]; m=[x for x in sh if x[1]==str(i)]; still=np.mean([np.hypot(b['x']-a['x'],b['z']-a['z'])<.02 for (_,a),(_,b) in zip(F,F[1:])]); cr=np.mean([s['cr'] for _,s in F]); low=np.mean([not s['aim'] for _,s in F]); fire=sum(any(abs(x[0]-t)<.06 for x in m) for t,_ in F)/len(F)
        o.append('  soldier %d: %d shots, %.0f%% hit (after the first two), shoots %.0f%% of the time | stands %.0f%%, kneels %.0f%%, gun down %.0f%% | reloads %d | says %s'%(i,len(m),100*np.mean([x[2] for x in m[2:]]) if len(m)>2 else -1,fire*100,still*100,cr*100,low*100,len({s['rl'] for _,s in F if s.get('rl')}),sorted({s['say'] for _,s in F if s.get('say')})[:5]))
    return '%s errors %s\n%s'%(name,(d['err']+d['warn'])[:1] or 0,'\n'.join(o))
J={
 'sneak':lambda:behind('sneaks up crouched',[[.3,'attr','Crouch',True],[.5,'move',0,1,6]]),
 'walk':lambda:behind('walks up',[[.5,'move',0,1,12]]),
 'run':lambda:behind('runs up',[[.5,'sprint',True],[.5,'move',0,1,20]],60),
 'f15':lambda:front(15),'f40':lambda:front(40),'f90':lambda:front(90),'f135':lambda:front(135),
 'open':lambda:fight('open field, 30 studs',[SO(0,-30,0,0)]),
 'low':lambda:fight('low crates around him',[SO(0,-34,0,0)],[[4,-28,5,3.2,2],[-9,-32,5,3.2,2],[12,-38,2,3.4,6]]),
 'tall':lambda:fight('tall walls',[SO(0,-36,0,0)],[[6,-30,6,8,1.5],[-10,-33,6,8,1.5],[2,-46,8,8,1.5]]),
 'three':lambda:fight('three soldiers, crates and walls',[SO(-8,-36,0,0),SO(2,-40,0,0),SO(12,-36,0,0)],[[4,-30,5,3.2,2],[-12,-31,5,8,1.5],[16,-32,5,3.2,2],[-2,-44,6,8,1.5]]),
}
def hide():
    d=go('hide',[[4.0,'move',1,0,12],[5.2,'move',0,0,0]],34,[SO(0,-34,0,0),SO(-14,-40,0,0)],[[14,-6,8,9,2],[-4,-26,5,3.2,2]]); L=[]; last={}
    for f in d['frames']:
        p=f['probe']
        for s in S(p):
            k=(s['st'],s['cr'],s['aim'],s.get('say'))
            if last.get(s['id'])!=k: last[s['id']]=k; L.append('%.1f s: %d %s%s%s%s, %.0f studs from you'%(f['t'],s['id'],s['st'],' kneels' if s['cr'] else '','' if s['aim'] else ' gun down',' says '+s['say'] if s.get('say') else '',np.hypot(p['x']-s['x'],p['z']-s['z'])))
    return 'you walk behind a wall at 4 s, errors %s\n  '%((d['err']+d['warn'])[:1] or 0)+'\n  '.join(L[:46])
J['hide']=hide
if __name__=='__main__':
    k=sys.argv[1:] or list(J)
    with ThreadPoolExecutor(2) as ex: [print(x,flush=True) for x in ex.map(lambda n:J[n](),k)]
