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
local BY_TOOL = { ["USP Compact"] = Guns.USP_Compact, ["USP Compact SD"] = Guns.USP_Compact, AKM = Guns.AKM, ["Mini Uzi"] = Guns.MiniUzi, ["Remington 870"] = Guns.R870, ["Desert Eagle"] = Guns.DesertEagle, ["Gold Desert Eagle"] = Guns.DesertEagle }
local last = {}
remote.OnServerEvent:Connect(function(player, kind, model, head, from, to, _inst, _normal, count, heads)
	if kind == "shot" then
		local c = player.Character
		local tl = c and c:FindFirstChildOfClass("Tool")
		if tl and BY_TOOL[tl.Name] and c:FindFirstChild("HumanoidRootPart") then
			player:SetAttribute("ShotAt", os.clock())
			player:SetAttribute("ShotPos", c.HumanoidRootPart.Position)
			player:SetAttribute("ShotQuiet", tl.Name:find(" SD") ~= nil)
		end
		return
	end
	if kind ~= "hit" or typeof(model) ~= "Instance" or not model:IsA("Model") then
		return
	end
	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	local G = tool and BY_TOOL[tool.Name]
	if not G then
		return
	end
	local now = os.clock()
	local seen = last[player]
	if not seen then
		seen = setmetatable({}, { __mode = "k" })
		last[player] = seen
	end
	local key = G.Pellets and model or "shot"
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
	if G.Pellets then
		local n = typeof(count) == "number" and count == count and math.clamp(math.floor(count), 1, G.Pellets) or 1
		local h = typeof(heads) == "number" and heads == heads and math.clamp(math.floor(heads), 0, n) or 0
		local dist = (tr.Position - root.Position).Magnitude
		local f = G.Falloff
		local k = dist <= f.Full and 1 or math.max(f.Floor, 1 - (dist - f.Full) / (f.Zero - f.Full))
		model:SetAttribute("HitHead", h * 2 >= n)
		hum:TakeDamage(((n - h) * G.Damage + h * G.HeadDamage) * k)
	else
		model:SetAttribute("HitHead", head == true)
		hum:TakeDamage(head == true and G.HeadDamage or G.Damage)
	end
end)
Players.PlayerRemoving:Connect(function(p)
	last[p] = nil
end)
