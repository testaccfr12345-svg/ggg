"""skinlab.py OUT [recolour] : four copies of the soldier (client only, gone afterwards) in poses that show where the body block looks out of the clothes"""
import sys,subprocess,threading,time
from rlay import lua
o=sys.argv[1]; fix=sys.argv[2] if len(sys.argv)>2 else 'false'; view=sys.argv[3] if len(sys.argv)>3 else '0'
CODE='''
local FIX,VIEW=%s,%s
local old=workspace:FindFirstChild("SkinLab") if old then old:Destroy() end
local lab=Instance.new("Folder") lab.Name="SkinLab" lab.Parent=workspace
local src=workspace.Enemies:GetChildren()[1] src.Archivable=true
local function copy(base,pose)
	local m=src:Clone() m.Name="Copy" for _,d in ipairs(m:GetDescendants()) do if d:IsA("LuaSourceContainer") or d:IsA("Motor6D") or d:IsA("BillboardGui") then d:Destroy() end end
	local ak=m:FindFirstChild("AKM") if ak then ak:Destroy() end
	m.Humanoid:Destroy()
	for _,d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.LocalTransparencyModifier=0 d.CanCollide=false d.CanQuery=false end end
	m.HumanoidRootPart:Destroy()
	m.Parent=lab
	for n,c in pairs(pose) do local p=m[n] p.Anchored=true p.CFrame=base*c end
	if FIX then FIX(m) end
	return m
end
local CF,A=CFrame.new,CFrame.Angles
local r=math.rad
local function legs(l,rr,ls,rs) return CF(-.5,-1,0)*A(r(l),0,r(-ls))*CF(0,-1,0), CF(.5,-1,0)*A(r(rr),0,r(rs))*CF(0,-1,0) end
local function arms(l,rr,ls,rs) return CF(-1.5,.8,0)*A(r(l),0,r(-ls))*CF(0,-.8,0), CF(1.5,.8,0)*A(r(rr),0,r(rs))*CF(0,-.8,0) end
local function P(l,rr,ls,rs,al,ar,as,at,h) local a,b=legs(l,rr,ls,rs) local c,d=arms(al,ar,as,at) return {Torso=CF(),Head=CF(0,1.5,0)*(h or CF()),["Left Leg"]=a,["Right Leg"]=b,["Left Arm"]=c,["Right Arm"]=d} end
local at=Vector3.new(40,3,20)
copy(CF(at)*A(0,r(180),0),P(45,-35,0,0,20,-20,8,8))
copy(CF(at+Vector3.new(-6,0,0))*A(0,r(180),0),P(0,0,35,35,160,150,30,30))
copy(CF(at+Vector3.new(6,-2.4,0))*A(0,r(180),0)*A(r(80),0,0),P(10,-10,30,38,30,10,60,70))
copy(CF(at+Vector3.new(12,-2.4,0))*A(r(80),0,0),P(35,10,30,30,30,10,60,70,A(r(40),0,0)))
return "ok"
'''
FIXCODE='''function(m)
	local b=m:FindFirstChildOfClass("BodyColors") if b then b:Destroy() end
	m.Torso.Color=Color3.fromRGB(18,19,26) m["Left Leg"].Color=Color3.fromRGB(18,26,52) m["Right Leg"].Color=Color3.fromRGB(18,26,52)
	for _,side in ipairs({"Left","Right"}) do
		local arm,cloth=m[side.." Arm"],m["Clothes_"..side.."Arm"]
		local rel=arm.CFrame:ToObjectSpace(cloth.CFrame)
		local p=Instance.new("Part") p.Name="Lining" p.Size=Vector3.new(1.04,0.9,1.04) p.Color=Color3.fromRGB(20,20,22) p.Material=Enum.Material.SmoothPlastic p.CanCollide=false p.CanQuery=false p.CastShadow=false p.Anchored=true p.TopSurface=Enum.SurfaceType.Smooth p.BottomSurface=Enum.SurfaceType.Smooth
		p.CFrame=arm.CFrame*CFrame.new(0,1.02-0.45,0) p.Parent=m
		if side=="Left" then _G.SKINREL=tostring(rel.Position) end
	end
	local head=m.Head local d=head:FindFirstChildOfClass("Decal") if d then d.Transparency=1 end
	local mesh=head:FindFirstChildOfClass("SpecialMesh") _G.HEADSCALE=mesh and tostring(mesh.Scale) or "?"
	for _,f in ipairs({{-0.20,0.10,45,0.27,.05},{-0.20,0.10,-45,0.27,.05},{0.20,0.10,45,0.27,.05},{0.20,0.10,-45,0.27,.05},{-0.045,-0.245,-6,0.13,.045},{0.055,-0.250,10,0.12,.045}}) do
		local p=Instance.new("Part") p.Size=Vector3.new(f[4],f[5],0.02) p.Color=Color3.fromRGB(16,12,12) p.Material=Enum.Material.SmoothPlastic p.Anchored=true p.CanCollide=false p.CanQuery=false p.CastShadow=false
		local yaw=math.asin(f[1]/0.63) p.CFrame=head.CFrame*CFrame.Angles(0,-yaw,0)*CFrame.new(0,f[2],-0.632)*CFrame.Angles(0,0,math.rad(f[3])) p.Parent=m
	end
end'''
print(lua(CODE%(FIXCODE if fix=='true' else 'false',view),'client',12))
V={'0':((40,4.5,34),(43,2.4,20),45),'1':((40,1.2,33),(40,3.4,20),36),'2':((49,4.2,31),(49,1.0,20),34),'3':((37,9,27),(37,3,20),50),'4':((49,1.4,28),(48,1.0,20),40),'5':((40,4.6,24.5),(40,4.45,20),36)}[view]
def hold(): print(lua('''local c=workspace.CurrentCamera local RS=game:GetService("RunService") local f=c.FieldOfView local cf=CFrame.lookAt(Vector3.new(%f,%f,%f),Vector3.new(%f,%f,%f)) RS:BindToRenderStep("PhotoCam",3000,function() c.CFrame=cf c.FieldOfView=%f end) task.wait(4.2) RS:UnbindFromRenderStep("PhotoCam") c.FieldOfView=f workspace.SkinLab:Destroy() return "back"'''%(*V[0],*V[1],V[2]),'client',12))
t=threading.Thread(target=hold); t.start(); time.sleep(1.4); print(subprocess.run(['bash','snap.sh',o],capture_output=True,text=True).stdout.strip()[:40]); t.join()
