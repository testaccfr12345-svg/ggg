"""soldiersim.py : runs the real SoldierAnim with a stand-in soldier. run(events, dur, ...) -> frames with the place of every block (world), logs"""
import json,os,subprocess,suite,numpy as np
P='''local m = workspace.Enemies:FindFirstChild("Soldier") local o = {} local function L(p) return { p.CFrame:GetComponents() } end
if m then for k, n in { torso = "Torso", head = "Head", ra = "Right Arm", la = "Left Arm", rl = "Right Leg", ll = "Left Leg" } do o[k] = L(m[n]) end
 o.gun = L(m.AKM.Handle) o.gunHid = m.AKM.P4.LocalTransparencyModifier o.magHid = m.AKM.P6.LocalTransparencyModifier o.fade = m.Torso.LocalTransparencyModifier end
local mags, drops = {}, {} for _, x in workspace:GetChildren() do if x.Name == "Mag" then table.insert(mags, L(x)) elseif x.Name == "DroppedAKM" then o.drop = L(x.PrimaryPart) end end
for _, x in workspace.CurrentCamera:GetChildren() do if x.Name == "Mag" then o.newMag = L(x) elseif x.Name == "GunFx" then for _, r in x:GetChildren() do if r.Name == "Red" then table.insert(drops, { r.Position.X, r.Position.Y, r.Position.Z, r.Size.X, r.Size.Y, r.Size.Z }) end end end end
o.mags = mags o.red = drops return o'''
def run(ev,dur,tag='s',guns=('AKClient.client.lua',),wall=None,fps=60,fx=False,ground=True,gun='AKM',solid=False):
    A=suite.REPO; G=A+'/guns'; b='runs/so_'+tag
    sc=dict(name=tag,gun=gun,solid=solid,fps=fps,dur=dur,fx=fx,ground=ground,floorY=-3,probe=P,events=ev,scripts=[os.path.abspath('mksoldier.luau'),A+'/player/PlayerController.client.lua',A+'/player/AKM_Fists.client.lua']+[G+'/'+g for g in guns]+[A+'/enemies/SoldierAnim.client.lua'],modules={**{x:G+'/%s.lua'%x for x in('GunConfig','GunMotion','R870_AnimData','GunFx')},'SoldierMoves':A+'/enemies/SoldierMoves.lua'})
    if wall: sc['wall']=wall
    open(b+'.sc','w').write(json.dumps(sc)); r=subprocess.run(['../lune/lune','run','sim.luau',b+'.sc',b+'.json'],capture_output=True,text=True,env=dict(os.environ,GUNSIM=os.getcwd()),timeout=55)
    if not os.path.exists(b+'.json'): raise SystemExit(r.stdout[-800:]+r.stderr[-1500:])
    d=json.load(open(b+'.json')); d['out']=r.stdout[-300:]; d['err']=[l[2] for l in d['logs'] if l[1]=='error']; return d
S='local m = workspace.Enemies.Soldier '
if __name__=='__main__':
    ev=[[1.0,'lua',S+'m:SetAttribute("AimAt", Vector3.new(0, 1.5, 0)) m:SetAttribute("Aim", true)'],[2.0,'lua','game:GetService("ReplicatedStorage").EnemyRemote.OnClientEvent:Fire("shot", workspace.Enemies.Soldier, Vector3.new(0,1.5,-12), Vector3.new(0,0,0), nil, nil)'],
     [2.5,'lua',S+'m:SetAttribute("ReloadLen", 2.6) m:SetAttribute("ReloadAt", workspace:GetServerTimeNow())'],[5.6,'lua',S+'m:SetAttribute("HitFrom", Vector3.new(0,0,0)) require(game:GetService("ReplicatedStorage").GunFx).blood(Vector3.new(0,0.5,-11.5), Vector3.new(0,0,-1), false, m) m:SetAttribute("Dead", true)']]
    d=run(ev,8.5); print('errors',d['err'][:4] or 'none',d['out'][-160:]); F=d['frames']; print(len(F),'frames; probe ok:',sum('probe' in f for f in F))
    print([ (round(l[0],2),l[2][-15:]) for l in d['logs'] if l[1] in('sound','play')][:12])
