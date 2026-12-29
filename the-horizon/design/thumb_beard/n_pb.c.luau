
D.noarms=true D.human=0 D.nohud=true local A,R=CFrame.Angles,math.rad
local function gp(x,z,y) return Vector3.new(O.X+x,D.ground(O.X+x,O.Z+z)+(y or 0),O.Z+z) end
local zc=gp(0,70) zc=Vector3.new(zc.X,zc.Y+2.9,zc.Z)
local CM={{zc+Vector3.new(0,.3,-30),zc,26},{zc+Vector3.new(0,.3,-30),zc,26},{zc+Vector3.new(0,.3,-30),zc,26},{zc+Vector3.new(0,.3,-30),zc,26}}
local function idx(t) return math.clamp(math.floor((t-ST)*1+1.02),1,4) end
D.cam=function(t) local c=CM[idx(t)] return c[1],c[2],c[3],0 end
local AR={{84,62},{66,96},{60,88},{100,70}} local HP={{14,-12},{-12,14},{12,-14},{-14,12}}
task.spawn(function() task.wait(2.5) local seen={} while true do for _,m in ipairs(workspace:GetChildren()) do local k=m:GetAttribute("Vid") if k and not seen[k] then seen[k]=true local an=m:FindFirstChildWhichIsA("Animator",true)
 local J={} for _,j in ipairs(m:GetDescendants()) do if j:IsA("Motor6D") or j:IsA("AnimationConstraint") then J[j.Name]=j end end
 task.wait(.6) local function s(n,cf) if J[n] then J[n].C0=J[n].C0*cf end end
 s("Right Shoulder",A(0,0,R(AR[k][1]))) s("Left Shoulder",A(0,0,R(-AR[k][2]))) s("Right Hip",A(0,0,R(HP[k][1]))) s("Left Hip",A(0,0,R(-HP[k][2]))) s("Neck",A(R(({-6,4,-4,6})[k]),0,R(({-14,12,14,-10})[k]))) s("RootJoint",A(R(({4,2,4,3})[k]),0,0)) local jn={} for q in pairs(J) do jn[#jn+1]=q end print("CL posed",k,table.concat(jn,",")) end end task.wait(.3) end end)
local done
RunS.PreRender:Connect(function() local i=idx(D.T()) if i==done then return end done=i
 local N=Enum.Material.Neon
 if i==3 then local bp=Instance.new("Part") bp.Name="BP" bp.Anchored=true bp.CanCollide=false bp.CanQuery=false bp.Material=N bp.Color=Color3.new(0,.42,0) bp.CastShadow=false bp.Size=Vector3.new(300,300,1)
  if i==2 then local c=CM[1] local d=(c[2]-c[1]).Unit bp.CFrame=CFrame.lookAt(c[1]+d*75,c[1]) else bp.CFrame=CFrame.lookAt(zc+Vector3.new(0,0,14),zc) local fl=bp:Clone() fl.Size=Vector3.new(120,.2,60) local lo=-99 for x=-14,14,2 do for z=66,74,2 do lo=math.max(lo,gp(x,z).Y) end end fl.CFrame=CFrame.new(zc.X,lo+.1,zc.Z) fl.Parent=workspace print("CL floor",lo,zc.Y) for _,m in ipairs(workspace:GetChildren()) do if m:GetAttribute("Vid") then print("CL zp",m:GetAttribute("Vid"),m:GetPivot().Position-zc) end end end bp.Parent=workspace end
 if i==4 then for _,m in ipairs(workspace:GetChildren()) do if m:GetAttribute("Vid") then for _,q in ipairs(m:GetDescendants()) do if q:IsA("SurfaceAppearance") or q:IsA("Decal") or q:IsA("Shirt") or q:IsA("Pants") then q:Destroy() elseif q:IsA("BasePart") then q.Material=N q.Color=Color3.new(0,0,.42) if q:IsA("MeshPart") then q.TextureID="" end elseif q:IsA("SpecialMesh") then q.TextureId="" end end end end end end)

local lp=Instance.new("Part") lp.Anchored=true lp.CanCollide=false lp.Transparency=1 lp.Size=Vector3.new(.1,.1,.1) lp.Position=zc+Vector3.new(0,1,-14) lp.Parent=workspace local ll=Instance.new("PointLight") ll.Range=60 ll.Brightness=2.2 ll.Color=Color3.fromRGB(255,214,170) ll.Parent=lp

local l2=lp:Clone() l2.Position=zc+Vector3.new(0,9,9) l2.PointLight.Brightness=2.5 l2.PointLight.Color=Color3.fromRGB(150,190,255) l2.PointLight.Range=40 l2.Parent=workspace
