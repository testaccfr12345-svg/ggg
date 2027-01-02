local Players = game:GetService("Players")

local model = script.Parent
local body = model:FindFirstChildWhichIsA("MeshPart")

local DAMAGE = { kick = 15, bite = 8 }
local STRIKE_COOLDOWN = 1.2
local DEFAULT_TERRITORY = 60
local RANGE_SLACK = 25
local ATTACK_TIME = 25
local TEST_RANGE = 40

local home = body and body.Position or model:GetPivot().Position

local strike = model:FindFirstChild("Strike")
if not strike then
	strike = Instance.new("RemoteEvent")
	strike.Name = "Strike"
	strike.Parent = model
end

local hit = model:FindFirstChild("Hit")
if not hit then
	hit = Instance.new("BindableEvent")
	hit.Name = "Hit"
	hit.Parent = model
end

local lastStrike = {}

local function range()
	local value = model:GetAttribute("Territory")
	return (typeof(value) == "number" and value > 0 and value or DEFAULT_TERRITORY) + RANGE_SLACK
end

-- weapons call model.Hit:Fire(player) when a player hits the camel
hit.Event:Connect(function(player)
	if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
		return
	end
	model:SetAttribute("AttackTarget", player.UserId)
	model:SetAttribute("AttackUntil", workspace:GetServerTimeNow() + ATTACK_TIME)
end)

-- a player's own client reports that the camel's kick or bite connected with them
strike.OnServerEvent:Connect(function(player, kind)
	if (model:GetAttribute("Health") or 1) <= 0 or model:GetAttribute("Dying") then return end -- (dead: hurts nobody - its last bite can arrive just after the kill)
	local damage = typeof(kind) == "string" and DAMAGE[kind]
	if not damage then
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
	if flat.Magnitude > range() then
		return
	end
	lastStrike[player] = now
	humanoid:TakeDamage(damage)
end)

Players.PlayerRemoving:Connect(function(player)
	lastStrike[player] = nil
	if model:GetAttribute("AttackTarget") == player.UserId then
		model:SetAttribute("AttackTarget", nil)
		model:SetAttribute("AttackUntil", nil)
	end
end)

if model:GetAttribute("TestAggro") == nil then
	model:SetAttribute("TestAggro", false)
end

local function scare(player)
	model:SetAttribute("AttackTarget", player.UserId)
	model:SetAttribute("AttackUntil", workspace:GetServerTimeNow() + ATTACK_TIME)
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
		local center = body and body.Position or home
		for _, player in ipairs(Players:GetPlayers()) do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				local d = (root.Position - center).Magnitude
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
