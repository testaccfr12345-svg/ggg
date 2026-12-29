T.script([[
local RS,Run=game:GetService("ReplicatedStorage"),game:GetService("RunService")
local cam=workspace.CurrentCamera
local last,n,parts,found={},0,0,{}
local t0=os.clock()
local function name(o) local s=o.Name local p=o.Parent for _=1,2 do if p and p~=workspace and p~=cam then s=p.Name.."."..s p=p.Parent end end return s end
local function see(o,cf,key,lim,gt)
 local L=last[o]
 if L and L.f==n-1 then
  local v=cf.Position-L.p
  local s=v.Magnitude
  -- a jump: this step is long, the step before was short
  if s>lim and s>5*(L.s+0.02) then table.insert(found,{gt,key,o,s}) end
  L.p,L.s,L.f=cf.Position,s,n
 else last[o]={p=cf.Position,s=L and 99 or 99,f=n} end
end
Run:BindToRenderStep("BlackBox",Enum.RenderPriority.Last.Value,function(dt)
 n+=1 local gt=os.clock()-t0
 local eye=cam.CFrame
 see(cam,eye,"camera",1.2,gt)
 for _,o in cam:GetDescendants() do if o:IsA("BasePart") and o.Transparency<1 then parts+=1 see(o,eye:ToObjectSpace(o.CFrame),"in my hands",0.5,gt) end end
 for _,m in workspace.Enemies:GetChildren() do for _,o in m:GetChildren() do if o:IsA("BasePart") and o.Transparency<1 then parts+=1 see(o,o.CFrame,"man",0.9,gt) end end end
end)
task.spawn(function() while true do task.wait(5) print("BOX",n,"frames",parts,"places",#found,"jumps") end end)
task.delay(40,function() local s={} for _,e in found do local k=e[2].." "..name(e[3]) s[k]=s[k] or {0,{} } s[k][1]+=1 if #s[k][2]<4 then table.insert(s[k][2],string.format("%.2fs/%.1f",e[1],e[4])) end end
 for k,v in s do print("JUMP",v[1],k,table.concat(v[2]," ")) end print("BOXEND",n) end)
]])
