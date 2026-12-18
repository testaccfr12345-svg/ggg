local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
