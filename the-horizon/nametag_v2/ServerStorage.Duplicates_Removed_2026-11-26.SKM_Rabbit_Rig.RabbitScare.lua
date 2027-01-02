local Players = game:GetService("Players")

local model = script.Parent
local body = model:WaitForChild("actor:Rabbit")

local SCARE_TIME = 25
local TEST_RANGE = 40

local home = body.Position

local hit = model:FindFirstChild("Hit")
if not hit then
	hit = Instance.new("BindableEvent")
	hit.Name = "Hit"
	hit.Parent = model
end

local function scare(player)
	if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
		return
	end
	model:SetAttribute("AttackTarget", player.UserId)
	model:SetAttribute("AttackUntil", workspace:GetServerTimeNow() + SCARE_TIME)
end

hit.Event:Connect(scare)

local function active()
	local untilTime = model:GetAttribute("AttackUntil")
	return model:GetAttribute("AttackTarget") ~= nil and typeof(untilTime) == "number" and workspace:GetServerTimeNow() < untilTime
end

Players.PlayerRemoving:Connect(function(player)
	if model:GetAttribute("AttackTarget") == player.UserId then
		model:SetAttribute("AttackTarget", nil)
		model:SetAttribute("AttackUntil", nil)
	end
end)

if model:GetAttribute("TestAggro") == nil then
	model:SetAttribute("TestAggro", false)
end

while model.Parent do
	if model:GetAttribute("AttackTarget") ~= nil and not active() then
		model:SetAttribute("AttackTarget", nil)
		model:SetAttribute("AttackUntil", nil)
	end
	if model:GetAttribute("TestAggro") and not active() then
		local best, bestDist = nil, TEST_RANGE
		for _, player in ipairs(Players:GetPlayers()) do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				local d = (root.Position - home).Magnitude
				if d < bestDist then
					best, bestDist = player, d
				end
			end
		end
		if best then
			scare(best)
		end
	end
	task.wait(0.5)
end