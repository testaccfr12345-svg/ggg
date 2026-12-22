local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PhysicsService = game:GetService("PhysicsService")
pcall(function()
	PhysicsService:RegisterCollisionGroup("Players")
end)
pcall(function()
	PhysicsService:RegisterCollisionGroup("GunDebris")
end)
PhysicsService:CollisionGroupSetCollidable("Players", "GunDebris", false)
PhysicsService:CollisionGroupSetCollidable("GunDebris", "GunDebris", false)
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
local BY_TOOL = { ["USP Compact"] = Guns.USP_Compact, ["USP Compact SD"] = Guns.USP_Compact, AKM = Guns.AKM, ["Mini Uzi"] = Guns.MiniUzi, ["Remington 870"] = Guns.R870, ["Desert Eagle"] = Guns.DesertEagle, ["Gold Desert Eagle"] = Guns.DesertEagle, Knife = Guns.Knife }
local last = {}
remote.OnServerEvent:Connect(function(player, kind, model, zones, from, how)
	if kind == "shot" then
		local c = player.Character
		local tl = c and c:FindFirstChildOfClass("Tool")
		if tl and BY_TOOL[tl.Name] and c:FindFirstChild("HumanoidRootPart") then
			if typeof(model) == "Vector3" and model.Magnitude > 0.5 then -- "shot" sends the direction: soldiers hear bullets that pass them
				player:SetAttribute("ShotDir", model.Unit)
			end
			player:SetAttribute("ShotAt", os.clock())
			player:SetAttribute("ShotPos", c.HumanoidRootPart.Position)
			player:SetAttribute("ShotQuiet", tl.Name:find(" SD") ~= nil)
		end
		return
	end
	if kind ~= "hit" or typeof(model) ~= "Instance" or not model:IsA("Model") or typeof(zones) ~= "table" then
		return
	end
	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	local G = tool and BY_TOOL[tool.Name]
	if not G then
		return
	end
	if G == Guns.Knife and how == "KnifeStab" then
		G = Guns.KnifeStab
	end
	local now = os.clock()
	local seen = last[player]
	if not seen then
		seen = setmetatable({}, { __mode = "k" })
		last[player] = seen
	end
	local key = (G.Pellets or G.Blade) and model or "shot" -- one slash can reach two men
	if seen[key] and now - seen[key] < G.FireGap * 0.5 then
		return
	end
	seen[key] = now
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 or model == char then
		return
	end
	if typeof(from) ~= "Vector3" or not ((from - root.Position).Magnitude <= 8) then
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
	hum:TakeDamage(damage)
end)
Players.PlayerRemoving:Connect(function(p)
	last[p] = nil
end)
