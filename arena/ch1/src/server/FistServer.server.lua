-- THE HIT: fist fights, server side (ServerScriptService). The client fights (Duel), this script keeps the books: who is held, what it costs the player, who is out, the pistol out of the struggle.
-- A brain gives a man away with the attribute Duel = true (Man = brawler | bull | helper | guard | rookie). It ends with Duel = nil (he lives, his brain goes on) or Hub.gone(model, how).
-- FistRemote from the client: "hurt" man, amount, from · "floor" · "strike" man, damage, from behind · "over" man, how, place · "lost" man, place · "gun" man, tool, rounds · "shot" man, hit · "tell" man, word (the mission hears fist:<WHO>:<word>)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local PhysicsService = game:GetService("PhysicsService")
local Hub = require(SSS:WaitForChild("EnemyHub"))
local Vitals = require(SSS:WaitForChild("Vitals"))
local Loadout = require(SSS:WaitForChild("Loadout"))
local Rules = require(RS:WaitForChild("FightRules"))

local function remote(class, name)
	local r = RS:FindFirstChild(name) or Instance.new(class)
	r.Name, r.Parent = name, RS
	return r
end
local fists, places = remote("RemoteEvent", "FistRemote"), remote("UnreliableRemoteEvent", "FistPlace")
for _, g in ipairs({ "Held", "Players" }) do
	pcall(function()
		PhysicsService:RegisterCollisionGroup(g)
	end)
end
PhysicsService:CollisionGroupSetCollidable("Held", "Players", false) -- he may stand right in front of me: the distance is a matter of the fight, not of the physics

local LIMBS = { "Head", "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local fights = {} -- model -> { groups, number }
local function fighting(m)
	return typeof(m) == "Instance" and fights[m] ~= nil and m.Parent ~= nil and m:GetAttribute("Duel") == true
end
local function books() -- while somebody fights him he heals slower, and everybody can ask
	local any = next(fights) ~= nil
	for _, p in ipairs(Players:GetPlayers()) do
		p:SetAttribute("Duel", any or nil)
		p:SetAttribute("RegenWait", any and Rules.YOU.regenWait or nil)
		p:SetAttribute("RegenRate", any and Rules.YOU.regen or nil)
	end
end
local function begin(m)
	local root = m:FindFirstChild("HumanoidRootPart")
	if fights[m] or not root then
		return
	end
	local f = { groups = {}, number = 0 }
	fights[m] = f
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = true
	for _, n in ipairs(LIMBS) do
		local p = m:FindFirstChild(n)
		if p then
			f.groups[n] = p.CollisionGroup ~= "Held" and p.CollisionGroup or "Default"
			p.CollisionGroup = "Held"
		end
	end
	books()
end
local function finish(m, lies) -- lies = he stays down: anchored, nobody bumps into him
	local f = fights[m]
	if not f then
		return
	end
	fights[m] = nil
	if m.Parent and not lies then
		for n, g in pairs(f.groups) do
			local p = m:FindFirstChild(n)
			if p then
				p.CollisionGroup = g
			end
		end
		if not Hub.held(m) then -- his brain has him again. If a takedown took him he stays as he is
			local root = m:FindFirstChild("HumanoidRootPart")
			if root then
				root.Anchored = false
			end
		end
	end
	books()
end
local function watch(m)
	if not m:IsA("Model") then
		return
	end
	local function changed()
		if m:GetAttribute("Duel") == true then
			begin(m)
		else
			finish(m, m:GetAttribute("Killed") ~= nil)
		end
	end
	m:GetAttributeChangedSignal("Duel"):Connect(changed)
	m.Destroying:Once(function()
		finish(m, true)
	end)
	changed()
end
task.spawn(function()
	local folder = workspace:WaitForChild("Enemies", 1e6)
	if folder then
		folder.ChildAdded:Connect(watch)
		for _, m in ipairs(folder:GetChildren()) do
			watch(m)
		end
	end
end)
Players.PlayerAdded:Connect(books)

local function good(cf, m)
	local root = m:FindFirstChild("HumanoidRootPart")
	return typeof(cf) == "CFrame" and cf == cf and root and (cf.Position - root.Position).Magnitude < 60 and root or nil
end
places.OnServerEvent:Connect(function(_, m, number, cf) -- late and in the wrong order: only a newer one counts
	if fighting(m) and type(number) == "number" and number > fights[m].number then
		local root = good(cf, m)
		if root then
			fights[m].number = number
			root.CFrame = cf
		end
	end
end)
local function who(m)
	return m:GetAttribute("Who") or m.Name
end
local ON = {}
function ON.hurt(player, m, amount, from)
	if type(amount) == "number" and amount == amount then
		Vitals.hurt(player, math.clamp(amount, 0, 60), typeof(from) == "Vector3" and from or nil, "fist")
	end
end
function ON.floor(player) -- the first time in a fight a fist finishes him: he comes up again
	Vitals.safe(player, "duel", true)
	task.delay(Rules.YOU.windTime, function()
		local hum = Vitals.hum(player)
		if hum and hum.Health > 0 then
			hum.Health = math.max(hum.Health, Rules.YOU.wind)
		end
		task.wait(0.6)
		Vitals.safe(player, "duel", false)
	end)
end
function ON.strike(player, m, damage, behind) -- a fist meets somebody who was not in a fight
	if typeof(m) ~= "Instance" or not m:IsA("Model") or m.Parent ~= workspace:FindFirstChild("Enemies") or m:GetAttribute("Spare") or Hub.held(m) then
		return
	end
	local c = player.Character
	local root, his, hum = c and c:FindFirstChild("HumanoidRootPart"), m:FindFirstChild("HumanoidRootPart"), m:FindFirstChildOfClass("Humanoid")
	if not (root and his and hum) or hum.Health <= 0 or (root.Position - his.Position).Magnitude > 12 then
		return
	end
	m:SetAttribute("HitFrom", root.Position)
	Hub.noise(his.Position, 14)
	if m:GetAttribute("Man") then -- one who fights with his hands: from now on he does
		m:SetAttribute("State", "combat")
		Hub.state(m, "combat")
		m:SetAttribute("Duel", true)
	elseif type(damage) == "number" and damage == damage then
		m:SetAttribute("Stun", Hub.now() + 0.5)
		if hum.Health - damage <= 0 then
			m:SetAttribute("Killed", "fists")
		end
		hum:TakeDamage(math.clamp(damage, 0, 60))
	end
end
function ON.over(_, m, how, cf)
	if not fighting(m) then
		return
	end
	how = ({ fists = "fists", shot = "shot", knife = "knife", beaten = "beaten" })[how] or "fists"
	local root = good(cf, m)
	if root then
		root.CFrame = cf
		m:SetAttribute("Lies", cf.Position - Vector3.new(0, 2.5, 0))
	end
	m:SetAttribute("Killed", how)
	m:SetAttribute("State", how == "shot" and "gone" or "beaten")
	Hub.gone(m, how) -- first: his brain is over and does not begin to look for me
	m:SetAttribute("Duel", nil)
	Hub.noise(m:GetAttribute("Lies") or m:GetPivot().Position, 10)
end
function ON.lost(_, m, cf) -- the player ran away: his brain looks for him
	if fighting(m) then
		local root = good(cf, m)
		if root then
			root.CFrame = cf
		end
		m:SetAttribute("Duel", nil)
	end
end
local GUNS = { ["USP Compact"] = true, ["Gold Desert Eagle"] = true, ["Desert Eagle"] = true }
function ON.gun(player, m, tool, rounds) -- out of his hand into mine
	if typeof(m) == "Instance" and GUNS[tool] and not m:GetAttribute("GunTaken") then
		m:SetAttribute("GunTaken", true)
		Loadout.give(player, tool, math.clamp(tonumber(rounds) or 5, 1, 12), tool == "USP Compact" and 24 or 14)
	end
end
function ON.shot(player, m, hit) -- his pistol goes off in the fight
	if not fighting(m) then
		return
	end
	local root = m:FindFirstChild("HumanoidRootPart")
	Hub.noise(root.Position, 200)
	Hub.tell("shot")
	if type(hit) == "number" and hit > 0 then
		local hum = Vitals.hum(player)
		local left = hum and hum.Health - Rules.PISTOL.least or 0
		Vitals.hurt(player, math.min(hit, 60, math.max(left, 0)), root.Position, "bullet")
	end
end
function ON.tell(_, m, word)
	if typeof(m) == "Instance" and type(word) == "string" and #word < 12 then
		if word == "empty" then
			m:SetAttribute("NoGun", true)
		end
		Hub.tell("fist:" .. who(m) .. ":" .. word)
	end
end
fists.OnServerEvent:Connect(function(player, what, ...)
	local fn = type(what) == "string" and ON[what]
	if fn then
		fn(player, ...)
	end
end)
