"""bloodphoto.py OUT seconds [shots] [part] [lies] [dist] : the new blood in the running game on a copy of the soldier (client only), frozen some time after the shot"""
import sys,subprocess,threading,time
from rlay import lua
o,after=sys.argv[1],float(sys.argv[2]); shots=int(sys.argv[3]) if len(sys.argv)>3 else 1; part=sys.argv[4] if len(sys.argv)>4 else 'Torso'; lies=sys.argv[5] if len(sys.argv)>5 else 'false'; dist=float(sys.argv[6]) if len(sys.argv)>6 else 14
src=open('../next/GunFx.lua').read()
a='RunService:BindToRenderStep("GunFx", Enum.RenderPriority.Camera.Value + 3, step)'; assert src.count(a)==1
src=src.replace(a,'local HOLD=false RunService:BindToRenderStep("GunFxTest", Enum.RenderPriority.Camera.Value + 3, function(dt) if not HOLD then step(dt) end end)\nGunFx.hold=function() HOLD=true for _,e in ipairs(puffs) do e.TimeScale=0 end end GunFx.stop=function() RunService:UnbindFromRenderStep("GunFxTest") host:Destroy() for _,l in ipairs({drops,spots,wounds}) do for _,x in ipairs(l) do x.part:Destroy() end end end')
i=src.index('task.spawn(function() -- load the pictures'); j=src.index('return GunFx',i); src=src[:i]+src[j:]
s=open('skinlab.py').read(); fix=s.split("FIXCODE='''")[1].split("'''")[0]
fix=fix[:fix.index('	local head=m.Head')]+'end'
T='''
local FIX=%s
local old=workspace:FindFirstChild("SkinLab") if old then old:Destroy() end
local lab=Instance.new("Folder") lab.Name="SkinLab" lab.Parent=workspace
local src=workspace.Enemies:GetChildren()[1] src.Archivable=true
local m=src:Clone() m.Name="Copy" for _,d in ipairs(m:GetDescendants()) do if d:IsA("LuaSourceContainer") or d:IsA("Motor6D") or d:IsA("BillboardGui") then d:Destroy() end end
local ak=m:FindFirstChild("AKM") if ak then ak:Destroy() end
m.Humanoid:Destroy() m.HumanoidRootPart:Destroy()
for _,d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.LocalTransparencyModifier=0 d.CanCollide=false d.CanQuery=not (d:IsA("MeshPart")) end end
m.Parent=lab
local CF,A,r=CFrame.new,CFrame.Angles,math.rad
local LIES=%s
local base=LIES and CF(40,.55,20)*A(0,r(70),0)*A(r(88),0,0) or CF(40,3,20)*A(0,r(180),0)
local pose={Torso=CF(),Head=CF(0,1.5,0),["Left Leg"]=CF(-.5,-1,0)*A(r(6),0,r(-6))*CF(0,-1,0),["Right Leg"]=CF(.5,-1,0)*A(r(-8),0,r(5))*CF(0,-1,0),["Left Arm"]=CF(-1.5,.8,0)*A(r(18),0,r(-9))*CF(0,-.8,0),["Right Arm"]=CF(1.5,.8,0)*A(r(-12),0,r(8))*CF(0,-.8,0)}
for n,c in pairs(pose) do local p=m[n] p.Anchored=true p.CFrame=base*c end
FIX(m)
local wall=Instance.new("Part") wall.Anchored=true wall.Size=Vector3.new(14,9,1) wall.CFrame=CF(40,4.5,12.5) wall.Material=Enum.Material.Concrete wall.Color=Color3.fromRGB(150,150,146) wall.Parent=lab
local Fx=(function() %s end)()
local c=workspace.CurrentCamera local RS=game:GetService("RunService") local f=c.FieldOfView
local eye=Vector3.new(40+%f*0.42,4.5,20+%f*0.9)
local look=LIES and Vector3.new(40,.6,20) or Vector3.new(40,2.9,19)
local cf=CFrame.lookAt(eye,look) RS:BindToRenderStep("PhotoCam",3000,function() c.CFrame=cf c.FieldOfView=42 end)
task.wait(.25)
local from=Vector3.new(40.5,4.4,42)
local ok,err=pcall(function() for i=1,%d do
	local t=m["%s"].Position+Vector3.new((math.random()-.5)*.5,(math.random()-.5)*.5,0)
	local p=RaycastParams.new() p.FilterType=Enum.RaycastFilterType.Include p.FilterDescendantsInstances={m}
	local h=workspace:Raycast(from,(t-from).Unit*60,p)
	if h then Fx.blood(h,(t-from).Unit,LIES) end
	if i<%d then task.wait(.11) end
end end)
%s
task.wait(%f) Fx.hold()
task.wait(5) RS:UnbindFromRenderStep("PhotoCam") c.FieldOfView=f Fx.stop() lab:Destroy() return ok and "ok" or tostring(err)
'''
stain='local q=RaycastParams.new() q.FilterType=Enum.RaycastFilterType.Exclude q.FilterDescendantsInstances={m} local g=workspace:Raycast(m.Torso.Position+Vector3.new(0.75,1,0.85),Vector3.new(0,-4,0),q) if g and LIES then Fx.stain(g.Position,g.Normal) end' if lies=='true' else ''
code=T%(fix,lies,src,dist,dist,shots,part,shots,stain,after)
def hold(): print(lua(code,"client",20))
t=threading.Thread(target=hold); t.start(); time.sleep(2.6+after+.11*(shots-1)); print(subprocess.run(['bash','snap.sh',o],capture_output=True,text=True).stdout.strip()[:40]); t.join()
