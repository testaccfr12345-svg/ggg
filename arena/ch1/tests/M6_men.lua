-- server half of the bots of Mission 6, beside bot_men.lua: what only this mission needs (facts of earlier parts, blows, words of the brains)
local s = Instance.new("Script")
s.Name = "M6Men"
s.Source = [==[
local SSS, RS, Players = game:GetService("ServerScriptService"), game:GetService("ReplicatedStorage"), game:GetService("Players")
local Hub, Saves, Vitals = require(SSS:WaitForChild("EnemyHub")), require(SSS:WaitForChild("Saves")), require(SSS:WaitForChild("Vitals"))
local Places = require(RS:WaitForChild("Places"))
local ask = Instance.new("RemoteFunction")
ask.Name = "M6Ask"
local DO = {}
function DO.facts(plr, t) for k, v in t do Saves.data(plr).facts[k] = v end end
function DO.tell(_, word) Hub.tell(word) end
function DO.hit(plr, who, n) -- one bullet that counts
	local m = Hub.first(who)
	local h = m and m:FindFirstChildOfClass("Humanoid")
	if not h then return nil end
	local r = plr.Character.HumanoidRootPart.Position
	plr:SetAttribute("ShotPos", r) plr:SetAttribute("ShotDir", (m:GetPivot().Position - r).Unit) plr:SetAttribute("ShotQuiet", Hub.covered()) plr:SetAttribute("ShotAt", Hub.now())
	m:SetAttribute("HitFrom", r)
	h:TakeDamage(n or 34)
	return h.Health
end
function DO.shot(plr) local r = plr.Character.HumanoidRootPart.Position plr:SetAttribute("ShotPos", r) plr:SetAttribute("ShotDir", Vector3.new(0, 1, 0)) plr:SetAttribute("ShotQuiet", Hub.covered()) plr:SetAttribute("ShotAt", Hub.now()) return Hub.covered() end
function DO.state(_, who) local m = Hub.first(who) return m and m:GetAttribute("State"), m and m:GetPivot().Position, m and m:GetAttribute("Life"), m and m:GetAttribute("Phase") end
function DO.flag(_, name, v) require(SSS.Stealth).flag(name, v) end
function DO.point(plr, name) -- as if he had stopped at this checkpoint yesterday: CONTINUE goes there (M6.points)
	local m, d = require(RS.Missions.M6), Saves.data(plr)
	local p = table.clone(m.points[name])
	p.id, p.v, p.at, p.cp = "M6", m.version, os.time(), p.cp or name
	d.part, d.point = "M6", p
end
function DO.stop() game:GetService("StudioTestService"):EndTest("done") end
function DO.group(_, g) return Hub.alive(g) end
ask.OnServerInvoke = function(plr, what, ...) return DO[what](plr, ...) end
ask.Parent = RS
]==]
s.Parent = game:GetService("ServerScriptService")
