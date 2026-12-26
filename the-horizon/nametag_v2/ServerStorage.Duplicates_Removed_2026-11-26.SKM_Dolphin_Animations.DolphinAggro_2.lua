local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local model = script.Parent
local body = model:WaitForChild("Dolphin")

local ATTACK_TIME = 25
local FLEE_TIME = 6
local STRIKE_COOLDOWN = 1
local DEFAULT_TERRITORY = 150
local RANGE_SLACK = 25
local TEST_RANGE = 40
local FLEE_CHANCE = 0.25
local POD_RANGE = 80
local POD_JOIN_CHANCE = 0.5
local DOLPHIN_TAG = "Dolphin"

local MOVES = {
	{ name = "Ram", damage = 12, weight = 45 },
	{ name = "Bite", damage = 15, weight = 37 },
	{ name = "Tail", damage = 10, weight = 18 },
}
local MOVE_BY_NAME = {}
local TOTAL_WEIGHT = 0
for _, move in ipairs(MOVES) do
	MOVE_BY_NAME[move.name] = move
	TOTAL_WEIGHT += move.weight
end

local rng = Random.new()
local home = body.Position

CollectionService:AddTag(model, DOLPHIN_TAG)

if typeof(model:GetAttribute("Territory")) ~= "number" then
	model:SetAttribute("Territory", DEFAULT_TERRITORY)
end

local function hitRange()
	local value = model:GetAttribute("Territory")
	return (typeof(value) == "number" and value > 0 and value or DEFAULT_TERRITORY) + RANGE_SLACK
end

local hit = model:FindFirstChild("Hit")
if not hit then
	hit = Instance.new("BindableEvent")
	hit.Name = "Hit"
	hit.Parent = model
end

local strike = model:FindFirstChild("Bite")
if not strike then
	strike = Instance.new("RemoteEvent")
	strike.Name = "Bite"
	strike.Parent = model
end

local lastStrike = {}

local function pickMove()
	local roll = rng:NextNumber(0, TOTAL_WEIGHT)
	for _, move in ipairs(MOVES) do
		roll -= move.weight
		if roll <= 0 then
			return move.name
		end
	end
	return MOVES[1].name
end

local function clearTarget()
	model:SetAttribute("AttackTarget", nil)
	model:SetAttribute("AttackUntil", nil)
	model:SetAttribute("Mood", nil)
	model:SetAttribute("NextMove", nil)
end

local function active()
	local untilTime = model:GetAttribute("AttackUntil")
	return model:GetAttribute("AttackTarget") ~= nil and typeof(untilTime) == "number" and workspace:GetServerTimeNow() < untilTime
end

local function callPod(player)
	for _, other in ipairs(CollectionService:GetTagged(DOLPHIN_TAG)) do
		if other ~= model and other.Parent then
			local otherBody = other:FindFirstChild("Dolphin")
			local otherHit = other:FindFirstChild("Hit")
			if otherBody and otherHit and (otherBody.Position - home).Magnitude <= POD_RANGE and rng:NextNumber() < POD_JOIN_CHANCE then
				otherHit:Fire(player, "pod")
			end
		end
	end
end

local function provoke(player, source)
	if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
		return
	end
	local now = workspace:GetServerTimeNow()
	if active() and model:GetAttribute("AttackTarget") == player.UserId and model:GetAttribute("Mood") == "Attack" then
		model:SetAttribute("AttackUntil", now + ATTACK_TIME)
		return
	end
	model:SetAttribute("AttackTarget", player.UserId)
	if source ~= "pod" and rng:NextNumber() < FLEE_CHANCE then
		model:SetAttribute("Mood", "Flee")
		model:SetAttribute("NextMove", nil)
		model:SetAttribute("AttackUntil", now + FLEE_TIME)
		return
	end
	model:SetAttribute("Mood", "Attack")
	model:SetAttribute("NextMove", pickMove())
	model:SetAttribute("AttackUntil", now + ATTACK_TIME)
	if source ~= "pod" then
		callPod(player)
	end
end

hit.Event:Connect(provoke)

strike.OnServerEvent:Connect(function(player)
	if (model:GetAttribute("Health") or 1) <= 0 or model:GetAttribute("Dying") then return end -- (dead: hurts nobody - its last bite can arrive just after the kill)
	if not active() or model:GetAttribute("Mood") ~= "Attack" or model:GetAttribute("AttackTarget") ~= player.UserId then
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
	local move = MOVE_BY_NAME[model:GetAttribute("NextMove")] or MOVES[1]
	lastStrike[player] = now
	humanoid:TakeDamage(move.damage)
	if humanoid.Health <= 0 then
		clearTarget()
	else
		model:SetAttribute("NextMove", pickMove())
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
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if humanoid and root and humanoid.Health > 0 then
				local flat = Vector3.new(root.Position.X - home.X, 0, root.Position.Z - home.Z)
				if flat.Magnitude <= TEST_RANGE then
					provoke(player)
					break
				end
			end
		end
	end
	task.wait(0.5)
end
