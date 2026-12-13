local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local remote = ReplicatedStorage:WaitForChild("GunRemote")
local DAMAGE, HEAD = 30, 90
local last = {}
remote.OnServerEvent:Connect(function(player, kind, model, head, from, to, part, normal)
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
	model:SetAttribute("HitFrom", root.Position)
	hum:TakeDamage(head == true and HEAD or DAMAGE)
	if typeof(part) == "Instance" and part:IsA("BasePart") and part:IsDescendantOf(model) and typeof(normal) == "Vector3" and typeof(to) == "Vector3" and (to - part.Position).Magnitude < 6 then
		local n = normal.Magnitude > 0 and normal.Unit or Vector3.yAxis
		remote:FireAllClients("blood", player, part, to, n, (to - from).Unit)
	end
end)
Players.PlayerRemoving:Connect(function(p) last[p] = nil end)
