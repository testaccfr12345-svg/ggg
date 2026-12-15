local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local stance = RS:FindFirstChild("PlayerStance") or Instance.new("RemoteEvent")
stance.Name = "PlayerStance"
stance.Parent = RS

local punch = RS:FindFirstChild("Punch") or Instance.new("RemoteEvent")
punch.Name = "Punch"
punch.Parent = RS

Players.RespawnTime = 3

local REGEN_DELAY, REGEN_RATE = 5, 10
local SAFE_FALL, FALL_DMG = 16, 5
local PUNCH_DMG, PUNCH_RANGE, PUNCH_GAP = 10, 6.5, 0.18

local lastPunch = {}

local tracked = {}

local function setup(c)
	local hum = c:WaitForChild("Humanoid")
	local root = c:WaitForChild("HumanoidRootPart")
	hum.MaxHealth = 100
	hum.Health = 100
	local T = { hum = hum, root = root, hurtAt = 0, last = hum.Health, top = nil }
	tracked[c] = T
	hum.HealthChanged:Connect(function(h)
		if h < T.last then T.hurtAt = os.clock() end
		T.last = h
	end)
	hum.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Freefall then
			T.top = root.Position.Y
		elseif T.top and (new == Enum.HumanoidStateType.Landed or new == Enum.HumanoidStateType.Running or new == Enum.HumanoidStateType.RunningNoPhysics) then
			local drop = T.top - root.Position.Y
			T.top = nil
			if drop > SAFE_FALL and hum.Health > 0 then hum:TakeDamage((drop - SAFE_FALL) * FALL_DMG) end
		end
	end)
	hum.Died:Connect(function() tracked[c] = nil end)
	c.AncestryChanged:Connect(function(_, p) if not p then tracked[c] = nil end end)
end

Players.PlayerAdded:Connect(function(p)
	p.CharacterAdded:Connect(setup)
	if p.Character then task.spawn(setup, p.Character) end
end)
for _, p in ipairs(Players:GetPlayers()) do
	p.CharacterAdded:Connect(setup)
	if p.Character then task.spawn(setup, p.Character) end
end

stance.OnServerEvent:Connect(function(p, crouch, sprint)
	if typeof(crouch) ~= "boolean" or typeof(sprint) ~= "boolean" then return end
	local c = p.Character
	if not c then return end
	c:SetAttribute("Crouching", crouch)
	c:SetAttribute("Sprinting", sprint)
end)

punch.OnServerEvent:Connect(function(p, target)
	if typeof(target) ~= "Instance" or not target:IsA("Model") or not target:IsDescendantOf(workspace) then return end
	local now = os.clock()
	if now - (lastPunch[p] or 0) < PUNCH_GAP then return end
	local c = p.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 or target == c or Players:GetPlayerFromCharacter(target) then return end
	local th = target:FindFirstChildOfClass("Humanoid")
	local tr = target:FindFirstChild("HumanoidRootPart") or target.PrimaryPart
	if not th or not tr or th.Health <= 0 then return end
	if (tr.Position - root.Position).Magnitude > PUNCH_RANGE then return end
	lastPunch[p] = now
	th:TakeDamage(target:GetAttribute("Blocking") and PUNCH_DMG * 0.3 or PUNCH_DMG)
	target:SetAttribute("LastHitBy", p.UserId)
end)

Players.PlayerRemoving:Connect(function(p) lastPunch[p] = nil end)

RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	for _, T in pairs(tracked) do
		local hum = T.hum
		if T.top then T.top = math.max(T.top, T.root.Position.Y) end
		if hum.Health > 0 and hum.Health < hum.MaxHealth and now - T.hurtAt > REGEN_DELAY then
			hum.Health = math.min(hum.MaxHealth, hum.Health + REGEN_RATE * dt)
			T.last = hum.Health
		end
	end
end)
