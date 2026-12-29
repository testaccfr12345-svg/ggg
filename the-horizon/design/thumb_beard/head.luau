local Pl=game:GetService("Players").LocalPlayer local RS=game:GetService("RunService") local Li=game:GetService("Lighting")
local Look=require(game.ReplicatedStorage.AvatarLook)
for _,s in ipairs(Pl.PlayerGui:GetChildren()) do if s:IsA("ScreenGui") then s.Enabled=false end end
for _,e in ipairs(Li:GetDescendants()) do if e:IsA("PostEffect") then e.Enabled=false elseif e:IsA("Atmosphere") then e.Density=0 e.Haze=0 end end
for _,e in ipairs(workspace.CurrentCamera:GetDescendants()) do if e:IsA("PostEffect") then e.Enabled=false end end
Li.FogEnd=1e6 Li.Ambient=Color3.fromRGB(95,95,100) Li.OutdoorAmbient=Color3.fromRGB(95,95,100) Li.Brightness=2.4 Li.ExposureCompensation=0 Li.ClockTime=14 Li.ColorShift_Top=Color3.new()
local O=Vector3.new(0,900,0)
local rig=Look.rig() Look.dress(rig,{Body="Man",Skin=3,Hair=5,Beard=10,Eyebrows=5,Eyes=5,Mouth=5,Clothes=5})
rig.HumanoidRootPart.Anchored=true rig.Humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None rig.Humanoid.HealthDisplayType=Enum.HumanoidHealthDisplayType.AlwaysOff
rig:PivotTo(CFrame.new(O)) rig.Parent=workspace
local h=rig.Head local f=h.CFrame.LookVector
local bd=Instance.new("Part") bd.Anchored=true bd.Size=Vector3.new(80,80,1) bd.Material=Enum.Material.Neon bd.Color=Color3.new(0,.42,0) bd.CastShadow=false bd.CFrame=CFrame.lookAt(h.Position-f*12,h.Position) bd.Parent=workspace
local eye=h.Position+f*15+Vector3.new(0,-.1,0) local cam=CFrame.lookAt(eye,h.Position+Vector3.new(0,-.1,0))
workspace.LobbyCamera.CFrame=cam RS.PreRender:Connect(function() workspace.CurrentCamera.CFrame=cam workspace.CurrentCamera.FieldOfView=11.5 end)
RS:BindToRenderStep("HD",Enum.RenderPriority.Last.Value+50,function() local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=cam c.FieldOfView=11.5 end)
local r=h.CFrame.RightVector
local function lamp(p,c,b) local a=Instance.new("Part") a.Anchored=true a.Transparency=1 a.CanCollide=false a.Size=Vector3.new(.1,.1,.1) a.Position=h.Position+p a.Parent=workspace local l=Instance.new("PointLight") l.Color=c l.Brightness=b l.Range=20 l.Shadows=true l.Parent=a end
lamp(f*7-r*6+Vector3.new(0,3,0),Color3.fromRGB(255,226,190),2)
for _,o in ipairs(rig:GetChildren()) do print("HD",o.Name,o.ClassName) if o:IsA("Model") or o:IsA("Folder") then for _,q in ipairs(o:GetChildren()) do print("HD  ",q.Name,q.ClassName,q:IsA("BasePart") and q.Size or "") end end end
task.wait(6)
local w=Color3.new
for _,o in ipairs(rig:GetDescendants()) do if o:IsA("BasePart") then local hair=o:FindFirstAncestor("Hair") or o:FindFirstAncestor("Beard") o.Material=Enum.Material.Neon for _,q in ipairs(o:GetChildren()) do if q:IsA("SurfaceAppearance") or q:IsA("Decal") then q:Destroy() end end if o:IsA("MeshPart") then o.TextureID="" end o.Color=hair and w(.42,0,0) or w(0,0,.42) elseif o:IsA("SpecialMesh") then o.TextureId="" end end
print("HD mask")
