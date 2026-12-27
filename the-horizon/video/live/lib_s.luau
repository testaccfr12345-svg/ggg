local Players=game:GetService("Players")
local SS,RS,WS=game:GetService("ServerStorage"),game:GetService("ReplicatedStorage"),workspace
local S={t0=os.clock()}
local O=Vector3.new(7990,0,3934)
local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={WS.Terrain} rp.IgnoreWater=true
function S.ground(x,z) local h=WS:Raycast(Vector3.new(x,120,z),Vector3.new(0,-300,0),rp) return h and h.Position.Y or 0 end
function S.w(x,y,z) return Vector3.new(O.X+x,(y or 0)+S.ground(O.X+x,O.Z+z),O.Z+z) end
function S.at(x,z,yaw,up) return CFrame.new(S.w(x,up or 3,z))*CFrame.Angles(0,math.rad(yaw or 0),0) end
local P=Players:GetPlayers()[1]
function S.root() return P.Character and P.Character:FindFirstChild("HumanoidRootPart") end
function S.tp(cf) P.Character:PivotTo(cf) end
function S.give(id,n) return SS.InventoryApi:Invoke("give",P,id,n or 1) end
function S.animal(kind,model,pos,size) return SS.AdminAnimals:Invoke("place",kind,model,pos,"video",size or 1,0) end
function S.T() return os.clock()-S.t0 end
function S.sched(t,fn) task.delay(math.max(0,t-S.T()),function() local ok,e=pcall(fn) if not ok then print("SRV ERR",e) end end) end
function S.friend(cf,name)
 local c=P.Character c.Archivable=true local m=c:Clone() m.Name=name or "Friend"
 for _,d in ipairs(m:GetDescendants()) do if d:IsA("BaseScript") or d:IsA("ForceField") or d:IsA("Tool") then d:Destroy() end end
 local h=m:FindFirstChildOfClass("Humanoid") h.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
 local r=m.HumanoidRootPart r.Anchored=false
 m:PivotTo(cf) m.Parent=WS
 pcall(function() r:SetNetworkOwner(nil) end)
 local an=h:FindFirstChildOfClass("Animator") or Instance.new("Animator",h)
 local F={m=m,h=h,r=r,tr={}}
 function F.play(id,fade,spd,loop) local t=F.tr[id] if not t then local a=Instance.new("Animation") a.AnimationId=id t=an:LoadAnimation(a) F.tr[id]=t end
  if F.cur~=t then if F.cur then F.cur:Stop(fade or 0.15) end F.cur=t if loop~=nil then t.Looped=loop end t:Play(fade or 0.15) end t:AdjustSpeed(spd or 1) return t end
 return F
end

function S.sky(h,w) require(RS.SkyClock).SetHour(h) pcall(function() shared.AdminServer.act.Weather(P,w or "Clear") end) end
function S.empty() SS.InventoryApi:Invoke("clear",P) end
S.Sh=require(RS.Building.Shared)
local Sh=S.Sh
local BL=SS:WaitForChild("WorldSave")
function S.piece(id,cf,rot,legs) local L={} for _,l in ipairs(legs or {}) do L[#L+1]={l.x,l.z,l.top,l.bottom} end
 return BL.Building:Invoke("load",{{id,{cf:GetComponents()},rot or 0,P.UserId,nil,L,WS:GetServerTimeNow()}}) end
function S.pad(x,z,yaw,nx,nz)
 local d=Sh.Pieces.WoodFoundation local top=-1e9 local base=CFrame.new(O.X+x,0,O.Z+z)*CFrame.Angles(0,math.rad(yaw),0)
 for i=0,nx-1 do for j=0,nz-1 do local c=base*CFrame.new((i-(nx-1)/2)*12,0,(j-(nz-1)/2)*12) local f=Sh.fitFree(d,Vector3.new(c.X,S.ground(c.X,c.Z),c.Z),math.rad(yaw)) if f then top=math.max(top,f.Y) end end end
 local G={base=CFrame.new(O.X+x,top,O.Z+z)*CFrame.Angles(0,math.rad(yaw),0),nx=nx,nz=nz}
 function G.cell(i,j,lv) return G.base*CFrame.new((i-(nx+1)/2)*12,(lv or 0)*10,(j-(nz+1)/2)*12) end
 function G.wall(i,j,side,lv) local c=G.cell(i,j,lv) local n=({n=Vector3.new(0,0,-1),s=Vector3.new(0,0,1),e=Vector3.new(1,0,0),w=Vector3.new(-1,0,0)})[side] local w=c:VectorToWorldSpace(n) local p=c.Position+w*(6-0.6) return CFrame.lookAt(p,p+w) end
 function G.roof(i,j,side,lv) local c=G.cell(i,j,lv or 1) local n=({n=Vector3.new(0,0,-1),s=Vector3.new(0,0,1),e=Vector3.new(1,0,0),w=Vector3.new(-1,0,0)})[side] local w=c:VectorToWorldSpace(n) return CFrame.lookAt(c.Position,c.Position+w) end
 function G.found(i,j) local c=G.cell(i,j) local lg=Sh.legs(d,c) S.piece("WoodFoundation",c,0,lg or {}) end
 return G
end
function S.put(kind,cf,attrs) return BL.Deploy:Invoke("load",{{kind,{cf:GetComponents()},attrs or {},WS:GetServerTimeNow()}}) end
