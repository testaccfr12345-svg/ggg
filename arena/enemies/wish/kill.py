"""kill.py : he is shot dead by the player: when does the fall start, is the lying body hit again with blood, what lands on the ground behind it"""
import wishlab as L,sys
P='''local o = { s = {}, red = 0 } for _, m in workspace.Enemies:GetChildren() do local r = m:FindFirstChild("HumanoidRootPart") local t = m:FindFirstChild("Torso")
 table.insert(o.s, { id = m._id, hp = m.Humanoid.Health, dead = m:GetAttribute("Dead") == true, y = t.CFrame.Position.Y, up = t.CFrame.UpVector.Y, q = t.CanQuery == true, st = m:GetAttribute("State") }) end
 local n = 0 for _, d in workspace.CurrentCamera:GetDescendants() do if d.Name == "Red" then n += 1 end end o.red = n o.j = _G.JOLTS or 0 o.f = _G.FLINCHES or 0 return o'''
def S(p): s=p['s']; return s if isinstance(s,list) else list(s.values())
g=sys.argv[1] if len(sys.argv)>1 else 'AKM'; part=sys.argv[2] if len(sys.argv)>2 else 'Torso'

import suite; tool=suite.GUNS[g]['tool']
AIM='for _, m in workspace.Enemies:GetChildren() do if m.Humanoid.Health > 0 then local c = workspace.CurrentCamera c.CFrame = CFrame.lookAt(c.CFrame.Position, m["%s"].CFrame.Position) break end end'%part
ev=[[.1,'equip',tool]]+[[1.4+(.45 if g!='R870' else 1.2)*i,'lua',AIM] for i in range(5)]+[[1.5+(.45 if g!='R870' else 1.2)*i,'snipe',part] for i in range(5)]+[[6.5+1.3*i,'shootat',q] for i,q in enumerate(('Torso','Left Leg','Head'))]
d=L.run('kill_%s_%s'%(g,part),ev,11,[L.SO(0,-22,0,-60)],P,gun=g)
print(g,part,'errors',d['err'][:3],'warnings',d['warn'][:2]); last=None
for f in d['frames']:
    p=f['probe']
    for s in S(p):
        k=(round(s['hp']),s['dead'],s['up']<.98,s['up']<.1,p['red']//4,p['j'],p['f'],s['q'])
        if k!=last: last=k; print('%.3f s hp %3d %s up %.2f y %.2f  red %d jolts %d flinches %d canquery %s'%(f['t'],s['hp'],'DEAD' if s['dead'] else '    ',s['up'],s['y'],p['red'],p['j'],p['f'],s['q']))
print([ (l[0],l[2]) for l in d['logs'] if l[1]=='remote'][:14])
