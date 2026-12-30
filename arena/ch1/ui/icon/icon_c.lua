task.wait(2.2) local L=game.Lighting local V,CF,A=Vector3.new,CFrame.new,CFrame.Angles local rad=math.rad
local src=workspace:WaitForChild("VARGO") local held=src:FindFirstChild("Held") local G=held:Clone() src:Destroy()
local m=game.ReplicatedStorage.People.VARGO:Clone() m.Name="ICON"
local LIM={"Torso","Head","Right Arm","Left Arm","Right Leg","Left Leg"} local own={} local up={}
for _,w in m:GetDescendants() do if w:IsA("JointInstance") and w.Part0 and w.Part1 then up[w.Part1]=w.Part0 end end
for _,p in m:GetDescendants() do if p:IsA("BasePart") then p.Anchored=true local q=p local n=0 while q and not table.find(LIM,q.Name) and n<9 do q=up[q] n+=1 end if q then table.insert(own,{p=p,l=q.Name,o=q.CFrame:ToObjectSpace(p.CFrame)}) end end end
for _,w in m:GetDescendants() do if w:IsA("JointInstance") then w:Destroy() end end m.Humanoid:Destroy() m.Parent=workspace
local gp=G:FindFirstChild("Body") or G:FindFirstChildWhichIsA("BasePart") local grip=gp:FindFirstChild("Grip") or G:FindFirstChild("Grip",true) local gc1=grip.C1 local g0=grip.Part1 or gp local gs={}
for _,p in G:GetDescendants() do if p:IsA("BasePart") then p.Anchored=true local o=(g0.CFrame*gc1):ToObjectSpace(p.CFrame) p.Size*=1.3 table.insert(gs,{p=p,o=CF(o.Position*1.3)*o.Rotation}) end end
for _,w in G:GetDescendants() do if w:IsA("JointInstance") or w:IsA("WeldConstraint") then w:Destroy() end end G.Parent=workspace
for _,x in L:GetChildren() do if x:IsA("PostEffect") or x:IsA("Atmosphere") then x:Destroy() end end
L.Ambient=Color3.fromRGB(70,70,74) L.OutdoorAmbient=Color3.fromRGB(80,80,86) L.Brightness=0 L.ExposureCompensation=0 L.FogEnd=1e5
local bg=Instance.new("Part") bg.Anchored=true bg.Size=V(200,200,1) bg.CFrame=CF(0,3,40) bg.Material="Neon" bg.Color=Color3.fromRGB(0,120,0) bg.CastShadow=false bg.Parent=workspace
local function lamp(p,b,c,s) local q=Instance.new("Part") q.Anchored=true q.Transparency=1 q.CanCollide=false q.Size=V(.2,.2,.2) q.CFrame=CFrame.lookAt(p,V(0,4,0)) q.Parent=workspace local l=Instance.new("SpotLight") l.Face="Front" l.Angle=70 l.Range=40 l.Brightness=b l.Color=c l.Shadows=s l.Parent=q end
lamp(V(-6,9,-8),3.4,Color3.fromRGB(255,240,220),true) lamp(V(7,4,-6),1.3,Color3.fromRGB(200,215,255),false)
local function arm(sh,hand) local d=(sh-hand).Unit local x=V(1,0,0) x=(x-d*d.X).Unit return CFrame.fromMatrix(hand+d,x,d) end
local P={
 {-20,{4,19,-4},V(1.575,1.699,-0.899),V(1.570,1.619,-0.939),V(0.050,0.799,-0.599),V(0.600,3.500,-7.500),V(0.420,4.500,-0.300),32,1},
 {-20,{6,19,-7},V(1.500,1.784,-0.776),V(1.500,1.698,-0.824),V(0.000,0.856,-0.517),V(0.600,3.100,-7.500),V(0.420,4.480,-0.300),32,1},
}
local function show(p) local R=CF(0,3,0)*A(0,rad(p[1]),0)
 local W={Torso=R,Head=R*CF(0,1.5,0)*CFrame.fromOrientation(rad(p[2][1]),rad(p[2][2]),rad(p[2][3])),["Right Arm"]=R*CF(.03,0,0)*arm(V(1.5,.5,0),p[3]),["Left Arm"]=R*CF(-.03,0,0)*arm(V(-1.5,.5,0),V(-1.62,-1.1,.1)),["Right Leg"]=R*CF(.5,-2,0),["Left Leg"]=R*CF(-.5,-2,0)}
 for _,e in own do e.p.CFrame=W[e.l]*e.o end
 local z=-p[5].Unit local y=(V(1,0,0)*(p[9] or 1)-z*z.X*(p[9] or 1)).Unit local g=R*CFrame.fromMatrix(p[4],y:Cross(z),y,z) for _,e in gs do e.p.CFrame=g*e.o end
 T.cam(p[6],p[7],p[8]) end
for i,p in P do for k=1,2 do T.clean() show(p) for _,e in own do e.p.LocalTransparencyModifier=k==2 and 1 or 0 end task.wait(.35) T.snap("i"..i..(k==2 and "g" or "")) task.wait(.2) end end
