local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local remote = ReplicatedStorage:WaitForChild("GunRemote")
local DAMAGE, HEAD = 30, 90
local last = {}
remote.OnServerEvent:Connect(function(player, kind, model, head, from, to)
	if kind ~= "hit" or typeof(model) ~= "Instance" or not model:IsA("Model") then return end
	local now = os.clock()
	if last[player] and now - last[player] < 0.085 then return end
	last[player] = now
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 or model == char then return end
	if typeof(from) ~= "Vector3" or (from - root.Position).Magnitude > 8 then return end
	local tr = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso")
	if not tr or (tr.Position - root.Position).Magnitude > 1000 then return end
	hum:TakeDamage(head == true and HEAD or DAMAGE)
end)
Players.PlayerRemoving:Connect(function(p) last[p] = nil end)
