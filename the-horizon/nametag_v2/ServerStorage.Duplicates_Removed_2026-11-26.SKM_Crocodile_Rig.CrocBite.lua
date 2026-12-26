local Players = game:GetService("Players")

local model = script.Parent
local body = model:WaitForChild("Croc")

local LUNGE_DAMAGE = 50
local SNAP_DAMAGE = 35
local BITE_COOLDOWN = 1.2
local ATTACK_TIME = 45
local DEFAULT_TERRITORY = 120
local RANGE_SLACK = 80
local TEST_RANGE = 50

local home = body.Position

local hit = model:FindFirstChild("Hit")
if not hit then
	hit = Instance.new("BindableEvent")
	hit.Name = "Hit"
	hit.Parent = model
end

local bite = model:FindFirstChild("Bite")
if not bite then
	bite = Instance.new("RemoteEvent")
	bite.Name = "Bite"
	bite.Parent = model
end

local lastBite = {}

local function hitRange()
	local value = model:GetAttribute("Territory")
	return (typeof(value) == "number" and value > 0 and value or DEFAULT_TERRITORY) + RANGE_SLACK
end

local function provoke(player)
	if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
		return
	end
	model:SetAttribute("AttackTarget", player.UserId)
	model:SetAttribute("AttackUntil", workspace:GetServerTimeNow() + ATTACK_TIME)
end

hit.Event:Connect(provoke)

bite.OnServerEvent:Connect(function(player, kind)
	if (model:GetAttribute("Health") or 1) <= 0 or model:GetAttribute("Dying") then return end -- (dead: hurts nobody - its last bite can arrive just after the kill)
	local now = os.clock()
	if lastBite[player] and now - lastBite[player] < BITE_COOLDOWN then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	local flat = Vector3.new(root.Position.X - home.X, 0, root.Position.Z - home.Z)
	if flat.Magnitude > hitRange() then
		return
	end
	lastBite[player] = now
	humanoid:TakeDamage(kind == "lunge" and LUNGE_DAMAGE or SNAP_DAMAGE)
end)

Players.PlayerRemoving:Connect(function(player)
	lastBite[player] = nil
	if model:GetAttribute("AttackTarget") == player.UserId then
		model:SetAttribute("AttackTarget", nil)
		model:SetAttribute("AttackUntil", nil)
	end
end)

if model:GetAttribute("TestAggro") == nil then
	model:SetAttribute("TestAggro", false)
end

while model.Parent do
	local untilTime = model:GetAttribute("AttackUntil")
	local active = model:GetAttribute("AttackTarget") ~= nil and typeof(untilTime) == "number" and workspace:GetServerTimeNow() < untilTime
	if model:GetAttribute("AttackTarget") ~= nil and not active then
		model:SetAttribute("AttackTarget", nil)
		model:SetAttribute("AttackUntil", nil)
	end
	if model:GetAttribute("TestAggro") and not active then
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
			provoke(best)
		end
	end
	task.wait(0.5)
end
