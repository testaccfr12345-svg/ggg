local RunService,Players=game:GetService("RunService"),game:GetService("Players") local Enc=game:GetService("EncodingService")
local N={"Torso","Head","Right Arm","Left Arm","Right Leg","Left Leg"} local me=Players.LocalPlayer
local ids,buf,n={}, {}, 0 local last={} local frame=0
local function put(v) n+=1 buf[n]=v end
local function flush() if n==0 then return end local b=buffer.create(n*4) for i=1,n do buffer.writef32(b,(i-1)*4,buf[i]) end local x=buffer.tostring(Enc:Base64Encode(b)) print("REC S",#x) for i=1,#x,3800 do print("REC D",x:sub(i,i+3799),"E") end print("REC F") n=0 end
local count=0
local function rows(m,t) local P={} for i,k in N do local p=m:FindFirstChild(k) if not p or not p:IsA("BasePart") then return end P[i]=p end
	local cam=workspace.CurrentCamera.CFrame.Position local far=(P[1].Position-cam).Magnitude if far>70 then return end
	local id=ids[m] if not id then count+=1 id=count ids[m]=id print("REC N",id,m:GetAttribute("Who") or m.Name,m.Parent.Name,m:GetAttribute("Model") or "-") end
	local s="" for _,k in {"Pose","Act","Gait","Mood","Hold","State","Clip","LookAt","Talk"} do local v=m:GetAttribute(k) if v~=nil then s..=k.."="..tostring(v).." " end end if s~=last[m] then last[m]=s print("REC A",id,string.format("%.3f",t),s) end
	put(id) put(t) put(far) for _,p in P do local c=p.CFrame local ax,an=c:ToAxisAngle() put(c.X) put(c.Y) put(c.Z) put(ax.X*an) put(ax.Y*an) put(ax.Z*an) end end
RunService:BindToRenderStep("Rec",5000,function() local t=time() for _,f in {"Enemies","Crowd","StageCast"} do local d=workspace:FindFirstChild(f) if d then for _,m in d:GetChildren() do if m:IsA("Model") then rows(m,t) end end end end
	local c=workspace.CurrentCamera.CFrame local ax,an=c:ToAxisAngle() put(0) put(t) put(0) for i=1,36 do put(i==1 and c.X or i==2 and c.Y or i==3 and c.Z or i==4 and ax.X*an or i==5 and ax.Y*an or i==6 and ax.Z*an or i==7 and workspace.CurrentCamera.FieldOfView or 0) end
	frame+=1 if frame%90==0 then flush() end end)
local was="" task.spawn(function() while task.wait(0.1) do local b=tostring(workspace:GetAttribute("Beat")) if b~=was then was=b print("REC B",string.format("%.2f",time()),b) end end end)
