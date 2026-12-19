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
local BY_TOOL = { ["USP Compact"] = Guns.USP_Compact, AKM = Guns.AKM }
local last = {}
remote.OnServerEvent:Connect(function(player, kind, model, head, from, to)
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
	if last[player] and now - last[player] < G.FireGap * 0.8 then
		return
	end
	last[player] = now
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
	hum:TakeDamage(head == true and G.HeadDamage or G.Damage)
end)
Players.PlayerRemoving:Connect(function(p)
	last[p] = nil
end)
