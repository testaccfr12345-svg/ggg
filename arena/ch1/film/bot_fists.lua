T.untilTrue(function() return workspace:GetAttribute("Phase") == "play" end, 60, "play")
task.wait(2)
T.script([[
local RS=game:GetService("ReplicatedStorage")
local Places,Duel=require(RS.Places),require(RS.Duel)
local P=game:GetService("Players").LocalPlayer
local man=Places.man("NUEVO")
P.Character:PivotTo(CFrame.new((man:GetPivot()*CFrame.new(0,0,-6)).Position, man:GetPivot().Position))
local t0=os.clock()
Duel.on(function(what,F,...) print("DUEL",string.format("%.1f",os.clock()-t0),what,tostring(F)) end)
]])

local P=T.plr() local W="fists"
task.wait(1)
if W=="knife" then T.equip("Knife") end
local e,last,n,got,snap=os.clock()+58,nil,0,nil,{}
local function once(k,d) if not snap[k] then snap[k]=true task.delay(d or 0,function() T.snap(k) end) end end
while os.clock()<e do
 T.script([[local RS=game.ReplicatedStorage local C=require(RS.Control) local m=require(RS.Places).man("NUEVO") local F=m and require(RS.Duel).of(m)
 local w=require(RS.Disarm).word() workspace:SetAttribute("Wd",w) local s="word="..tostring(w).." owner="..tostring(C.owner("arms")).." body="..tostring(F and F.body.mode).." hp="..tostring(m and m.Humanoid.Health).." beat="..tostring(workspace:GetAttribute("Beat")).." main="..tostring(P and P:GetAttribute("MainWord")) if s~=_G.LS then _G.LS=s print("ST",s) end]])
 local m=workspace.Enemies:FindFirstChild("NUEVO") local w=workspace:GetAttribute("Wd")
 local armed=T.char():FindFirstChild("USP Compact")
 if m and not m:GetAttribute("Killed") then
  local h=m:FindFirstChild("Head") T.look(h.Position-Vector3.new(0,armed and 1.2 or 0.4,0))
  if w=="GRAB" then once("grab") elseif w then once("tap1",0.35) once("tap2",0.8) end
  if armed and not got then got=os.clock() print("GOTGUN") once("gun1",0.15) once("gun2",0.9) once("gun3",1.8) once("gun4",2.6) once("gun5",3.4) end
  if got and os.clock()-got<4.2 then else T.fire(0.05) end
 elseif not got or true then once("dead",0.8) end
 task.wait(W=="slow" and w~="GRAB" and w~="HIT" and w and 0.6 or 0.13)
end
print("END",workspace:GetAttribute("Beat"),P:GetAttribute("GunName"))
