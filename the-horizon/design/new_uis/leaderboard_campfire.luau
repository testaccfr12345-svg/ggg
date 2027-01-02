local Pl=game:GetService("Players").LocalPlayer local RS=game:GetService("RunService") local PG=Pl.PlayerGui
local Look=require(game.ReplicatedStorage.AvatarLook) local lc=workspace.LobbyCamera local cf=lc.CFrame
local fl=Vector3.new(cf.LookVector.X,0,cf.LookVector.Z).Unit local base=(cf*CFrame.new(.65,-7.7,-14.4)).Position
local at=CFrame.lookAt(base,base+fl)
local function W(r,f,u) return (at*CFrame.new(r,u or 0,-f)).Position end
for _,s in ipairs(PG:GetChildren()) do if s:IsA("ScreenGui") then s.Enabled=false end end
local eye=W(1.9,-15.6,4.3) local cam=CFrame.lookAt(eye,eye+fl*10+Vector3.new(0,-.75,0)) lc.CFrame=cam
RS:BindToRenderStep("LBcam",Enum.RenderPriority.Last.Value,function() workspace.CurrentCamera.CFrame=cam workspace.CurrentCamera.FieldOfView=48 end)
local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={workspace.Terrain}
local top={{"mudfoot",367,2.2,-1.6,{Body="Man",Skin=2,Hair=2,Beard=7,Eyebrows=2,Eyes=1,Mouth=2,Clothes=2},8,-14,6},{"Kova",412,5.85,-2.9,{Body="Man",Skin=3,Hair=5,Beard=10,Eyebrows=5,Eyes=5,Mouth=5,Clothes=5},0,-6,10},{"Nilo",331,9.45,-1.6,{Body="Woman",Skin=5,Hair=3,Eyebrows=3,Eyes=2,Mouth=2,Clothes=3},-12,-5,16}}
local heads={}
for i,t in ipairs(top) do local rig=Look.rig() Look.dress(rig,t[5]) local g=workspace:Raycast(W(t[3],t[4],8),Vector3.new(0,-30,0),rp) local p=g and g.Position or W(t[3],t[4])
 local hrp=rig.HumanoidRootPart for _,d in ipairs(rig:GetDescendants()) do if d:IsA("BasePart") then d.CanCollide=false end end
 rig.Humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None rig.Humanoid.HealthDisplayType=Enum.HumanoidHealthDisplayType.AlwaysOff
 rig:PivotTo(CFrame.lookAt(p+Vector3.new(0,3,0),Vector3.new(eye.X,p.Y+3,eye.Z))*CFrame.Angles(0,math.rad(t[6]),0)) rig.Parent=workspace
 for _,m in ipairs(rig:GetDescendants()) do if m:IsA("Motor6D") and m.Part1 then if m.Part1.Name=="Left Arm" then m.C0=m.C0*CFrame.Angles(0,0,0) elseif m.Part1.Name=="Right Arm" then m.C0=m.C0*CFrame.Angles(0,0,0) end end end
 task.wait() hrp.Anchored=true heads[i]=rig.Head end
local lp=Instance.new("Part") lp.Anchored=true lp.CanCollide=false lp.Transparency=1 lp.Size=Vector3.new(.2,.2,.2) lp.Position=W(3,-9,3.5) lp.Parent=workspace local pl=Instance.new("PointLight") pl.Color=Color3.fromRGB(255,214,176) pl.Range=16 pl.Brightness=.5 pl.Parent=lp
local A,T=Color3.fromRGB(233,185,73),Color3.fromRGB(237,232,220)
local g=Instance.new("ScreenGui") g.IgnoreGuiInset=true g.DisplayOrder=50 g.Parent=PG
local function mk(c,p,par) local o=Instance.new(c) for k,v in pairs(p) do o[k]=v end o.Parent=par return o end
local sh=mk("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(),BorderSizePixel=0,BackgroundTransparency=0},g)
mk("UIGradient",{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.24),NumberSequenceKeypoint.new(.3,.3),NumberSequenceKeypoint.new(.45,.45),NumberSequenceKeypoint.new(.62,.6),NumberSequenceKeypoint.new(.82,.72),NumberSequenceKeypoint.new(1,.76)})},sh)
local st=mk("Frame",{Size=UDim2.fromOffset(1280,720),AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundTransparency=1},g)
local function tx(s,z,x,y,w,al,c,tr) return mk("TextLabel",{Font=Enum.Font.PatrickHand,Text=s,TextSize=z,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,z),BackgroundTransparency=1,TextColor3=c or T,TextTransparency=tr or 0,TextXAlignment=al or Enum.TextXAlignment.Left},st) end
local R,M=Enum.TextXAlignment.Right,Enum.TextXAlignment.Center
local x=60 for i,s in ipairs({"Most played","Most donated","Most days","Zombies killed","Fish caught"}) do local z=36 local l=tx(s,z,x,44,300,nil,i==1 and A or T,i==1 and 0 or .4) x=x+l.TextBounds.X+38 end
tx("New winners every month. 3 days left.",24,60,88,500,nil,T,.4)
local rest={{"Brambleroot",268},{"saltyraft",240},{"Junia",197},{"oldspear",181},{"Tavi",164},{"driftwood",152},{"Marlo",139}}
local ids={1000001,1000002,1000010,1000020,1000030,1000040,1000003}
local function face(id,y) local v=mk("ImageLabel",{Image="rbxthumb://type=AvatarHeadShot&id="..id.."&w=150&h=150",Size=UDim2.fromOffset(42,42),Position=UDim2.fromOffset(112,y-3),BackgroundColor3=Color3.new(),BackgroundTransparency=.6,BorderSizePixel=0},st) mk("UICorner",{CornerRadius=UDim.new(1,0)},v) end
for i,e in ipairs(rest) do local y=150+(i-1)*51 tx(tostring(i+3),36,60,y,50,nil,T,.45) face(ids[i],y) tx(e[1],36,170,y,230) tx(e[2].." hours",32,350,y+2,150,R,A) end
mk("Frame",{Position=UDim2.fromOffset(60,518),Size=UDim2.fromOffset(440,2),BackgroundColor3=T,BackgroundTransparency=.7,BorderSizePixel=0},st)
tx("214",36,60,540,60,nil,T,.45) face(Pl.UserId>0 and Pl.UserId or 1,540) tx("You",36,170,540,200) tx("38 hours",32,350,542,150,R,A)
local b=mk("Frame",{Position=UDim2.fromOffset(56,618),Size=UDim2.fromOffset(224,52),BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.93,BorderSizePixel=0},st) mk("UICorner",{CornerRadius=UDim.new(0,12)},b) mk("UIStroke",{Color=T,Transparency=.86,Thickness=1},b)
mk("ImageLabel",{Image="rbxassetid://111560708284255",Size=UDim2.fromOffset(24,24),Position=UDim2.fromOffset(16,14),BackgroundTransparency=1,ImageColor3=T},b) mk("TextLabel",{Font=Enum.Font.PatrickHand,Text="Back",TextSize=32,TextColor3=T,Position=UDim2.fromOffset(52,0),Size=UDim2.new(1,-52,1,0),BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left},b)
local tags={} for i in ipairs(heads) do local rank=({2,1,3})[i] tags[i]={tx(top[i][1],rank==1 and 50 or 40,0,0,240,M,rank==1 and A or T),tx(top[i][2].." hours",28,0,0,240,M,T,.15),tx(tostring(rank),rank==1 and 66 or 50,0,0,240,M,rank==1 and A or T)} end
RS:BindToRenderStep("LBtags",Enum.RenderPriority.Last.Value+1,function() local c=workspace.CurrentCamera for i,h in ipairs(heads) do local v=c:WorldToViewportPoint(h.Position+Vector3.new(0,1.15,0)) local k=c.ViewportSize.Y/720 local X,Y=v.X/k-(c.ViewportSize.X/k-1280)/2,v.Y/k local t=tags[i] local z=t[1].TextSize
 t[1].Position=UDim2.fromOffset(X-120,Y-z-34) t[2].Position=UDim2.fromOffset(X-120,Y-34) t[3].Position=UDim2.fromOffset(X-120,Y-z-34-(z==50 and 60 or 46)) end end)
print("PR done")
