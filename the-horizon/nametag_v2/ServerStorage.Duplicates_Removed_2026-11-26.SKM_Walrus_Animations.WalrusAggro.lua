local Players = game:GetService("Players")

local model = script.Parent
local body = model:WaitForChild("Walrus")

local ATTACK_TIME = 40
local TUSK_DAMAGE = 18
local STRIKE_COOLDOWN = 1.2
local DEFAULT_TERRITORY = 120
local RANGE_SLACK = 40
local TEST_RANGE = 60

local home = body.Position

local hit = model:FindFirstChild("Hit")
if not hit then
	hit = Instance.new("BindableEvent")
	hit.Name = "Hit"
	hit.Parent = model
end

local strike = model:FindFirstChild("Strike")
if not strike then
	strike = Instance.new("RemoteEvent")
	strike.Name = "Strike"
	strike.Parent = model
end

local lastStrike = {}

local function hitRange()
	local value = model:GetAttribute("Territory")
	return (typeof(value) == "number" and value > 0 and value or DEFAULT_TERRITORY) + RANGE_SLACK
end

local function clearTarget()
	model:SetAttribute("AttackTarget", nil)
	model:SetAttribute("AttackUntil", nil)
end

local function active()
	local untilTime = model:GetAttribute("AttackUntil")
	return model:GetAttribute("AttackTarget") ~= nil and typeof(untilTime) == "number" and workspace:GetServerTimeNow() < untilTime
end

local function provoke(player)
	if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
		return
	end
	model:SetAttribute("AttackTarget", player.UserId)
	model:SetAttribute("AttackUntil", workspace:GetServerTimeNow() + ATTACK_TIME)
end

hit.Event:Connect(provoke)

strike.OnServerEvent:Connect(function(player)
	if (model:GetAttribute("Health") or 1) <= 0 or model:GetAttribute("Dying") then return end -- (dead: hurts nobody - its last bite can arrive just after the kill)
	if not active() or model:GetAttribute("AttackTarget") ~= player.UserId then
		return
	end
	local now = os.clock()
	if lastStrike[player] and now - lastStrike[player] < STRIKE_COOLDOWN then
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
	lastStrike[player] = now
	humanoid:TakeDamage(TUSK_DAMAGE)
	if humanoid.Health <= 0 then
		clearTarget()
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastStrike[player] = nil
	if model:GetAttribute("AttackTarget") == player.UserId then
		clearTarget()
	end
end)

if model:GetAttribute("TestAggro") == nil then
	model:SetAttribute("TestAggro", false)
end

while model.Parent do
	if model:GetAttribute("AttackTarget") ~= nil and not active() then
		clearTarget()
	end
	if model:GetAttribute("TestAggro") and not active() then
		local best, bestDist = nil, TEST_RANGE
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if humanoid and root and humanoid.Health > 0 then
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
