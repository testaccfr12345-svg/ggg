-- server half of the bots (tests/run.py): puppets instead of real men, and what a bot may ask the server for. workspace attribute Bot = "puppets" | "real"
-- A puppet keeps a state, does what an order says as simply as possible and tells the hub. The bot decides who wins.
local s = Instance.new("Script")
s.Name = "BotMen"
s.Source = [==[
local SSS, RS = game:GetService("ServerScriptService"), game:GetService("ReplicatedStorage")
local Hub, Vitals, Loadout, Saves = require(SSS:WaitForChild("EnemyHub")), require(SSS:WaitForChild("Vitals")), require(SSS:WaitForChild("Loadout")), require(SSS:WaitForChild("Saves"))
local folder = workspace:FindFirstChild("Enemies") or Instance.new("Folder")
folder.Name, folder.Parent = "Enemies", workspace
local men = {}
local orders = {}
local function make(part)
	local who = part:GetAttribute("Who")
	local m = Instance.new("Model")
	m.Name = who
	local r = Instance.new("Part")
	r.Name, r.Anchored, r.CanCollide, r.CanQuery, r.Size, r.Transparency = "HumanoidRootPart", true, false, false, Vector3.new(2, 2, 1), 1
	r.CFrame = part.CFrame + Vector3.new(0, 2.5, 0)
	r.Parent = m
	local h = r:Clone()
	h.Name, h.Size, h.Transparency, h.Color = "Torso", Vector3.new(2, 5, 1), 0, Color3.fromRGB(150, 90, 70)
	h.Parent = m
	local top = r:Clone()
	top.Name, top.Size, top.CFrame, top.Parent = "Head", Vector3.new(1, 1, 1), r.CFrame + Vector3.new(0, 1.5, 0), m
	m.PrimaryPart = r
	m:SetAttribute("State", "calm")
	m:SetAttribute("Kind", part:GetAttribute("Enemy"))
	if part:GetAttribute("Enemy") == "Gunman" then
		m:SetAttribute("Gun", "USP")
	end
	m.Parent = folder
	local man = { model = m, alive = true }
	function man.to(cf)
		m:PivotTo(cf + Vector3.new(0, 2.5, 0))
	end
	function man.state(x)
		if man.alive and m.Parent and m:GetAttribute("State") ~= x then
			m:SetAttribute("State", x)
			Hub.state(m, x)
		end
	end
	function man.fall(how)
		if man.alive and m.Parent then
			man.alive = false
			m:SetAttribute("Killed", how)
			m:SetAttribute("Dead", true)
			m:SetAttribute("Lies", r.Position - Vector3.new(0, 2.5, 0))
			Hub.gone(m, how)
		end
	end
	local token = 0
	local function later(sec, fn)
		token += 1
		local my = token
		task.spawn(function()
			local t = Hub.now() + sec
			while Hub.now() < t do task.wait() end
			if my == token and man.alive and m.Parent then fn() end
		end)
	end
	Hub.add(m, part, function() end, function(what, where, more)
		local at = typeof(where) == "Instance" and where or nil
		orders[#orders + 1] = who .. " " .. what .. (at and " " .. at.Name or "")
		if what == "phone" then later(2.8, function() if m:GetAttribute("State") == "calm" then man.to(at.CFrame) man.state("phone") end end)
		elseif what == "story" then later(4, function() Hub.reached(m, at.Name) end)
		elseif what == "walk" then later(1, function() if at then man.to(at.CFrame) Hub.reached(m, at.Name) end end)
		elseif what == "loop" or what == "calm" then man.state("calm")
		elseif what == "run" then later(10, function() Hub.reached(m, at.Name) man.state("combat") end)
		elseif what == "attack" then man.state("combat")
		elseif what == "arriveLoud" then later(1.5, function() man.state("combat") end)
		elseif what == "arriveQuiet" then later(8, function() if m:GetAttribute("State") == "calm" then man.state("search") end end)
		end
	end)
	function man.flee() Hub.reached(m, "MemoTurns") later(4, function() Hub.reached(m, "MemoOut") end) end
	men[who] = man
	return m
end
if workspace:GetAttribute("Bot") == "puppets" then
	for _, kind in { "Street", "Gunman", "Actor", "Soldier", "Uzi", "Heavy", "Bodyguard", "Boss" } do
		Hub.register(kind, make)
	end
end
local ask = Instance.new("RemoteFunction")
ask.Name = "BotAsk"
local DO = {}
function DO.fall(_, who, how) -- somebody goes down
	local man = men[who]
	if man then man.fall(how or "shot") return true end
	local m = Hub.first(who)
	local h = m and m:FindFirstChildOfClass("Humanoid")
	if h then m:SetAttribute("Killed", how or "shot") h.Health = 0 return true end
	return false
end
function DO.state(_, who, x) if men[who] then men[who].state(x) end end
function DO.flee(_, who) if men[who] then men[who].flee() end end
function DO.alive(_, who) return Hub.alive(who) end
function DO.hurt(plr, n) return Vitals.hurt(plr, n or 500, nil, "bullet") end
function DO.safe(plr, on) Vitals.safe(plr, "bot", on) end -- with real men (--real) the bot would lie on the ground all the time: only his plan may let him fall
function DO.kill(plr) plr.Character.Humanoid.Health = 0 end -- past Vitals, as an old script would
function DO.health(plr) return plr.Character.Humanoid.Health end
function DO.shot(plr) plr:SetAttribute("ShotAt", Hub.now()) end
function DO.gun(plr, rounds) plr.Character.Humanoid:EquipTool(Loadout.give(plr, "USP Compact", rounds, 24)) end
function DO.flag(_, name, on) require(SSS.Maps).flag(require(SSS.Maps).now(), name, on) end -- only the map shows it, the mission does not know
function DO.point(plr, id, beat, cp, flags, have) -- a checkpoint written by hand: then ("play", id, true) starts right there
	local m = require(RS.Missions[id])
	Saves.data(plr).point = { id = id, v = m.version or 1, at = os.time(), beat = beat, cp = cp, flags = flags, have = have }
end
function DO.from(plr, id, name) -- the same out of the field points of the part: "Back", or "@ride" = this beat with nothing
	local m = require(RS.Missions[id])
	local beat = string.match(name, "^@(.+)$")
	local p = beat and { beat = beat } or m.points[name]
	Saves.data(plr).point = { id = id, v = m.version or 1, at = os.time(), beat = p.beat, cp = p.cp or not beat and name or nil, map = p.map, flags = p.flags, have = p.have, fell = p.fell, alive = p.alive, show = p.show }
end
function DO.done() workspace:SetAttribute("BotDone", true) end -- the run may end now
function DO.have(plr) return Loadout.have(plr) end
function DO.orders() local o = orders orders = {} return o end
function DO.crouch(plr, on) plr.Character:SetAttribute("Crouching", on) end
function DO.put(plr, x, y, z) plr.Character:PivotTo(CFrame.new(x, y + 3, z)) end
function DO.book(plr)
	local d = Saves.data(plr)
	return { done = d.done, part = d.part, point = d.point and d.point.cp, id = d.point and d.point.id, facts = d.facts, secrets = d.secrets, photos = d.photos, guns = d.guns, carry = d.carry, best = d.best }
end
ask.OnServerInvoke = function(plr, what, ...) return DO[what](plr, ...) end
ask.Parent = RS
]==]
s.Parent = game:GetService("ServerScriptService")
