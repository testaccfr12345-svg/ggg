-- THE HIT: what the player's bullets, blades and shells do to men (server). The client sorts the hits by zone and shows them at once, here they count.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PhysicsService = game:GetService("PhysicsService")
local Hub = require(game:GetService("ServerScriptService"):WaitForChild("EnemyHub"))
-- groups. The place has them saved; a missing one is made here
--   Players · GunDebris shells and magazines · PlayerWall stops only the player · SeeThrough fences, glass one shoots through · Sight only for rays (eyes, bullets) · Held a man somebody holds
for _, name in ipairs({ "Players", "GunDebris", "PlayerWall", "SeeThrough", "Sight", "Held" }) do
	pcall(PhysicsService.RegisterCollisionGroup, PhysicsService, name) -- throws when it is there already
end
local function apart(a, b)
	pcall(PhysicsService.CollisionGroupSetCollidable, PhysicsService, a, b, false)
end
apart("Players", "GunDebris")
apart("GunDebris", "GunDebris")
apart("Held", "Players")
for _, other in ipairs({ "Default", "GunDebris", "SeeThrough", "Sight", "Held", "PlayerWall" }) do
	apart("PlayerWall", other)
end
for _, other in ipairs({ "SeeThrough", "GunDebris", "PlayerWall" }) do
	apart("Sight", other)
end

local function groupPart(d)
	if d:IsA("BasePart") then
		d.CollisionGroup = "Players"
	end
end
local function groupChar(char)
	for _, d in ipairs(char:GetDescendants()) do
		groupPart(d)
	end
	char.DescendantAdded:Connect(groupPart)
end
local function hookPlayer(p)
	p.CharacterAdded:Connect(groupChar)
	if p.Character then
		groupChar(p.Character)
	end
end
Players.PlayerAdded:Connect(hookPlayer)
for _, p in ipairs(Players:GetPlayers()) do
	hookPlayer(p)
end
local Guns = require(ReplicatedStorage:WaitForChild("GunConfig"))
local remote = ReplicatedStorage:FindFirstChild("GunRemote")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "GunRemote"
	remote.Parent = ReplicatedStorage
end
local function gun(tool)
	return tool and Guns.TOOLS[tool.Name]
end
-- a bullet is never thrown away because two messages arrive close together (the client has already shown him dead): only who shoots faster than his gun over a while is stopped
local BURST = 6
local budget = {} -- player -> { [gun] = { bullets he may still hit with, when } }
local function tooFast(player, name, gap)
	budget[player] = budget[player] or {}
	local now = os.clock()
	local b = budget[player][name] or { BURST, now }
	budget[player][name] = b
	b[1], b[2] = math.min(BURST, b[1] + (now - b[2]) / math.max(0.03, gap * 0.8)), now
	if b[1] < 1 then
		return true
	end
	b[1] -= 1
	return false
end
remote.OnServerEvent:Connect(function(player, kind, model, zones, from, how)
	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	local G = gun(tool)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not G or not root then
		return
	end
	if kind == "shot" then
		if typeof(model) == "Vector3" and model.Magnitude > 0.5 then -- "shot" sends the direction: soldiers hear bullets that pass them
			player:SetAttribute("ShotDir", model.Unit)
		end
		player:SetAttribute("ShotPos", root.Position)
		player:SetAttribute("ShotQuiet", tool.Name:find(" SD") ~= nil or Hub.covered())
		player:SetAttribute("ShotAt", Hub.now()) -- the clock of the brains, and the last of the three: who hears it reads the others
		return
	end
	if kind ~= "hit" or typeof(model) ~= "Instance" or not model:IsA("Model") or type(zones) ~= "table" then
		return
	end
	if tool.Name == "Knife" and how == "KnifeStab" then
		G = Guns.KnifeStab or G
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or model == char or model:GetAttribute("Spare") then -- Spare: normal people, people of the story
		return
	end
	-- pellets of one shell, one slash, one bullet of the long rifle can reach several men: each man counts for himself
	if tooFast(player, (G.Pellets or G.Blade or G.Pierce) and tool.Name .. model:GetFullName() or tool.Name, G.FireGap or 0.1) then
		return
	end
	local reach = player:GetAttribute("Riding") and 60 or 8 -- in a car his body on the server is a moment behind
	if typeof(from) ~= "Vector3" or not ((from - root.Position).Magnitude <= reach) then
		return
	end
	local tr = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso")
	if not tr or (tr.Position - root.Position).Magnitude > G.Range then
		return
	end
	model:SetAttribute("HitFrom", root.Position)
	local dist, left, damage = (tr.Position - root.Position).Magnitude, G.Pellets or 1, 0
	for _, zone in ipairs({ "Head", "Torso", "Limb" }) do
		local n = zones[zone]
		n = typeof(n) == "number" and n == n and math.clamp(math.floor(n), 0, left) or 0
		left -= n
		damage += n * Guns.damage(G, zone, dist)
	end
	if tool.Name == "Knife" and model:GetAttribute("Man") == "rookie" and model:GetAttribute("Duel") and not (model:GetAttribute("GunTaken") or model:GetAttribute("NoGun")) then -- he goes for his pistol first: the blade alone does not end it
		damage = math.clamp(hum.Health - 45, 0, damage)
	end
	hum:TakeDamage(damage)
end)
Players.PlayerRemoving:Connect(function(p)
	budget[p] = nil
end)
