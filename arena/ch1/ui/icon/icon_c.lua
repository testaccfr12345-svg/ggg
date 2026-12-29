task.wait(2.2) local L=game.Lighting local V,CF,A=Vector3.new,CFrame.new,CFrame.Angles local rad=math.rad
local src=workspace:WaitForChild("VARGO") local held=src:FindFirstChild("Held") local G=held:Clone() src:Destroy()
local m=game.ReplicatedStorage.People.VARGO:Clone() m.Name="ICON"
local LIM={"Torso","Head","Right Arm","Left Arm","Right Leg","Left Leg"} local own={} local up={}
for _,w in m:GetDescendants() do if w:IsA("JointInstance") and w.Part0 and w.Part1 then up[w.Part1]=w.Part0 end end
for _,p in m:GetDescendants() do if p:IsA("BasePart") then p.Anchored=true local q=p local n=0 while q and not table.find(LIM,q.Name) and n<9 do q=up[q] n+=1 end if q then table.insert(own,{p=p,l=q.Name,o=q.CFrame:ToObjectSpace(p.CFrame)}) end end end
for _,w in m:GetDescendants() do if w:IsA("JointInstance") then w:Destroy() end end m.Humanoid:Destroy() m.Parent=workspace
local gp=G:FindFirstChild("Body") or G:FindFirstChildWhichIsA("BasePart") local grip=gp:FindFirstChild("Grip") or G:FindFirstChild("Grip",true) local gc1=grip.C1 local g0=grip.Part1 or gp local gs={}
for _,p in G:GetDescendants() do if p:IsA("BasePart") then p.Anchored=true table.insert(gs,{p=p,o=(g0.CFrame*gc1):ToObjectSpace(p.CFrame)}) end end
for _,w in G:GetDescendants() do if w:IsA("JointInstance") or w:IsA("WeldConstraint") then w:Destroy() end end G.Parent=workspace
for _,x in L:GetChildren() do if x:IsA("PostEffect") or x:IsA("Atmosphere") then x:Destroy() end end
L.Ambient=Color3.fromRGB(70,70,74) L.OutdoorAmbient=Color3.fromRGB(80,80,86) L.Brightness=0 L.ExposureCompensation=0 L.FogEnd=1e5
local bg=Instance.new("Part") bg.Anchored=true bg.Size=V(200,200,1) bg.CFrame=CF(0,3,40) bg.Material="Neon" bg.Color=Color3.fromRGB(0,120,0) bg.CastShadow=false bg.Parent=workspace
local function lamp(p,b,c,s) local q=Instance.new("Part") q.Anchored=true q.Transparency=1 q.CanCollide=false q.Size=V(.2,.2,.2) q.CFrame=CFrame.lookAt(p,V(0,4,0)) q.Parent=workspace local l=Instance.new("SpotLight") l.Face="Front" l.Angle=70 l.Range=40 l.Brightness=b l.Color=c l.Shadows=s l.Parent=q end
lamp(V(-7,9,-7),7,Color3.fromRGB(255,240,220),true) lamp(V(7,3,-5),1.6,Color3.fromRGB(200,215,255),false)
local function arm(sh,hand) local d=(sh-hand).Unit local x=V(1,0,0) x=(x-d*d.X).Unit return CFrame.fromMatrix(hand+d,x,d) end
local P={
 {-16,{3,12,-4},V(1.12,.55,-1.5),V(1.12,.96,-1.56),V(-.16,1,-.30),V(.9,2.0,-7),V(.52,3.95,-.4),31},
 {-24,{2,20,-5},V(1.02,.70,-1.45),V(1.02,1.10,-1.5),V(-.30,1,-.10),V(.6,1.7,-7),V(.55,4.0,-.4),29},
 {-6,{4,6,-6},V(1.00,.40,-1.5),V(1.00,.80,-1.58),V(-.42,.9,-.35),V(-.6,1.8,-6.8),V(.38,3.95,-.4),31},
}
local function show(p) local R=CF(0,3,0)*A(0,rad(p[1]),0)
 local W={Torso=R,Head=R*CF(0,1.5,0)*CFrame.fromOrientation(rad(p[2][1]),rad(p[2][2]),rad(p[2][3])),["Right Arm"]=R*CF(.03,0,0)*arm(V(1.5,.5,0),p[3]),["Left Arm"]=R*CF(-.03,0,0)*arm(V(-1.5,.5,0),V(-1.62,-1.1,.1)),["Right Leg"]=R*CF(.5,-2,0),["Left Leg"]=R*CF(-.5,-2,0)}
 for _,e in own do e.p.CFrame=W[e.l]*e.o end
 local z=-p[5].Unit local y=(V(1,0,0)*(p[9] or 1)-z*z.X*(p[9] or 1)).Unit local g=R*CFrame.fromMatrix(p[4],y:Cross(z),y,z) for _,e in gs do e.p.CFrame=g*e.o end
 T.cam(p[6],p[7],p[8]) end
for i,p in P do for k=1,2 do T.clean() show(p) for _,e in own do e.p.LocalTransparencyModifier=k==2 and 1 or 0 end task.wait(.35) T.snap("i"..i..(k==2 and "g" or "")) task.wait(.2) end end
