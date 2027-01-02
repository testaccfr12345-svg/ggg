
D.noarms=true D.human=0 D.nohud=true local A,R=CFrame.Angles,math.rad
local function gp(x,z,y) return Vector3.new(O.X+x,D.ground(O.X+x,O.Z+z)+(y or 0),O.Z+z) end
local zc=gp(0,70) zc=Vector3.new(zc.X,zc.Y+2.9,zc.Z)
local CM={{zc+Vector3.new(4.6,-.7,-6.4),zc+Vector3.new(6.1,.45,0),56},{zc+Vector3.new(4.6,-.7,-6.4),zc+Vector3.new(6.1,.45,0),56},{zc+Vector3.new(4.6,-.7,-6.4),zc+Vector3.new(6.1,.45,0),56},{zc+Vector3.new(-1.6,-.5,-8.4),zc+Vector3.new(-3.6,.55,0),50}}
local function idx(t) return math.clamp(math.floor((t-ST)*1+1.02),1,4) end
D.cam=function(t) local c=CM[idx(t)] return c[1],c[2],c[3],0 end
local AR={{104,122},{74,96},{70,92},{100,70}} local HP={{34,-26},{-12,14},{12,-14},{-14,12}}
task.spawn(function() task.wait(2.5) local seen={} while true do for _,m in ipairs(workspace:GetChildren()) do local k=m:GetAttribute("Vid") if k and not seen[k] then seen[k]=true local an=m:FindFirstChildWhichIsA("Animator",true)
 local J={} for _,j in ipairs(m:GetDescendants()) do if j:IsA("Motor6D") or j:IsA("AnimationConstraint") then J[j.Name]=j end end
 task.wait(.6) local function s(n,cf) if J[n] then J[n].C0=J[n].C0*cf end end
 s("Right Shoulder",A(0,0,R(AR[k][1]))) s("Left Shoulder",A(0,0,R(-AR[k][2]))) s("Right Hip",A(0,0,R(HP[k][1]))) s("Left Hip",A(0,0,R(-HP[k][2]))) s("Neck",A(R(({-20,-9,-9,6})[k]),0,R(({-10,3,6,-10})[k]))) s("RootJoint",A(R(({24,2,4,3})[k]),0,0)) local jn={} for q in pairs(J) do jn[#jn+1]=q end print("CL posed",k,table.concat(jn,",")) end end task.wait(.3) end end)
local done
RunS.PreRender:Connect(function() local i=idx(D.T()) if i==done then return end done=i
 local N=Enum.Material.Neon
 if i==3 then local bp=Instance.new("Part") bp.Name="BP" bp.Anchored=true bp.CanCollide=false bp.CanQuery=false bp.Material=N bp.Color=Color3.new(0,.42,0) bp.CastShadow=false bp.Size=Vector3.new(300,300,1)
  if i==2 then local c=CM[1] local d=(c[2]-c[1]).Unit bp.CFrame=CFrame.lookAt(c[1]+d*75,c[1]) else bp.CFrame=CFrame.lookAt(zc+Vector3.new(0,0,14),zc) local fl=bp:Clone() fl.Size=Vector3.new(120,.2,60) local lo=-99 for x=-14,14,2 do for z=66,74,2 do lo=math.max(lo,gp(x,z).Y) end end fl.CFrame=CFrame.new(zc.X,lo+.1,zc.Z) fl.Parent=workspace print("CL floor",lo,zc.Y) for _,m in ipairs(workspace:GetChildren()) do if m:GetAttribute("Vid") then print("CL zp",m:GetAttribute("Vid"),m:GetPivot().Position-zc) end end end bp.Parent=workspace end
 if i==9 then for _,m in ipairs(workspace:GetChildren()) do if m:GetAttribute("Vid") then for _,q in ipairs(m:GetDescendants()) do if q:IsA("SurfaceAppearance") or q:IsA("Decal") or q:IsA("Shirt") or q:IsA("Pants") then q:Destroy() elseif q:IsA("BasePart") then q.Material=N q.Color=Color3.new(0,0,.42) if q:IsA("MeshPart") then q.TextureID="" end elseif q:IsA("SpecialMesh") then q.TextureId="" end end end end end end)

local lp=Instance.new("Part") lp.Anchored=true lp.CanCollide=false lp.Transparency=1 lp.Size=Vector3.new(.1,.1,.1) lp.Position=zc+Vector3.new(0,1,-14) lp.Parent=workspace local ll=Instance.new("PointLight") ll.Range=60 ll.Brightness=2.2 ll.Color=Color3.fromRGB(255,214,170) ll.Parent=lp

local l2=lp:Clone() l2.Position=zc+Vector3.new(0,9,9) l2.PointLight.Brightness=2.5 l2.PointLight.Color=Color3.fromRGB(150,190,255) l2.PointLight.Range=40 l2.Parent=workspace

task.spawn(function() local ok,e=pcall(function()
 task.wait(4) local Look=require(game.ReplicatedStorage:WaitForChild("AvatarLook")) p.Character.Archivable=true local rig=p.Character:Clone() rig.Name="Man" for _,d in ipairs(rig:GetDescendants()) do if d:IsA("BaseScript") or d:IsA("ForceField") or d:IsA("Tool") or d:IsA("BillboardGui") or d:IsA("Sound") then d:Destroy() end end
 for _,j in ipairs(rig:GetDescendants()) do if j:IsA("Motor6D") then j.Transform=CFrame.identity end end
 for _,q in ipairs(rig:GetDescendants()) do if q:IsA("BasePart") then q.LocalTransparencyModifier=0 q.Transparency=q.Name=="HumanoidRootPart" and 1 or 0 end if q:IsA("Decal") then q.Transparency=0 end end
 local kids={} for _,q in ipairs(rig:GetChildren()) do kids[#kids+1]=q.Name end print("CL kids",table.concat(kids,",")) Look.dress(rig,{Body="Man",Skin=3,Hair=5,Beard=10,Eyebrows=5,Eyes=5,Mouth=5,Clothes=5})
 local hrp=rig.HumanoidRootPart hrp.Anchored=true rig.Humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None rig.Humanoid.HealthDisplayType=Enum.HumanoidHealthDisplayType.AlwaysOff
 local at=zc+Vector3.new(-5.4,.35,0) rig:PivotTo(CFrame.lookAt(at,at+Vector3.new(9,0,-7.5))) rig.Parent=workspace
 task.delay(.1,function() for _,q in ipairs(rig:GetDescendants()) do if q:IsA("BasePart") and q.Name~="HumanoidRootPart" then q.LocalTransparencyModifier=0 q.Transparency=0 end end end)
 local J={} for _,j in ipairs(rig:GetDescendants()) do if j:IsA("Motor6D") then J[j.Name]=j end end
 if J.Neck then J.Neck.C0=CFrame.new(0,1,0,-1,0,0,0,0,1,0,1,0) end if J.RootJoint then J.RootJoint.C0=CFrame.new(0,0,0,-1,0,0,0,0,1,0,1,0) end if J["Right Shoulder"] then J["Right Shoulder"].C0=CFrame.new(1,.5,0,0,0,1,0,1,0,-1,0,0) J["Left Shoulder"].C0=CFrame.new(-1,.5,0,0,0,-1,0,1,0,1,0,0) end
 local function s(n,cf) if J[n] then J[n].C0=J[n].C0*cf end end
 s("Right Shoulder",A(0,0,R(84))*A(R(-6),0,0)) s("Left Shoulder",A(0,0,R(-62))*A(R(-24),0,0)) s("Right Hip",A(0,0,R(-26))) s("Left Hip",A(0,0,R(-32))) s("RootJoint",A(R(14),0,R(-8))) s("Neck",A(R(-8),0,R(-14)))
 local tl local names={} for _,b in ipairs({p.Backpack,p.Character}) do for _,t in ipairs(b:GetChildren()) do if t:IsA("Tool") then names[#names+1]=t.Name if t.Name:find("Spear") then tl=t end end end end
 print("CL man",table.concat(names,","),tl and #tl:GetDescendants())
 task.wait(.5) if tl then local g=tl.Grip local k=tl:Clone() local h=k:FindFirstChild("Handle") local ra=rig["Right Arm"] local rel={} for _,q in ipairs(k:GetDescendants()) do if q:IsA("BasePart") then rel[q]=h.CFrame:ToObjectSpace(q.CFrame) end end
  local m=Instance.new("Model") for _,q in ipairs(k:GetDescendants()) do if q:IsA("Script") or q:IsA("LocalScript") or q:IsA("JointInstance") or q:IsA("WeldConstraint") then q:Destroy() end end
  for q in pairs(rel) do q.Anchored=true q.CanCollide=false end for _,q in ipairs(k:GetChildren()) do q.Parent=m end m.Parent=workspace
  local hc=ra.CFrame*CFrame.new(0,-1,0)*A(-math.pi/2,0,0)*g:Inverse() local hp=(ra.CFrame*CFrame.new(0,-.9,0)).Position hc=CFrame.new(hp)*A(0,0,R(-66))*CFrame.new(-hp)*hc for q,o in pairs(rel) do q.CFrame=hc*o q.LocalTransparencyModifier=0 q.CastShadow=true print("CL sp",q.Position-zc,q.Parent and q.Parent:GetFullName(),q.ClassName,ra.Position-zc,g) for _,y in ipairs(q:GetChildren()) do print("CL sp child",y.ClassName) end end end
end) if not ok then print("CL ERR man",e) end end)
