-- THE HIT: the player's body on the server: healing, hard falls, what his feet do (crouch, run). Health itself belongs to Vitals.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local Hub = require(SSS:WaitForChild("EnemyHub"))
local Vitals = require(SSS:WaitForChild("Vitals"))

local stance = RS:FindFirstChild("PlayerStance") or Instance.new("RemoteEvent")
stance.Name = "PlayerStance"
stance.Parent = RS

local REGEN_DELAY, REGEN_RATE = 5, 10 -- the fists set their own: player attributes RegenWait, RegenRate
local SAFE_FALL, FALL_DMG = 16, 5

local function respawn() -- in a mission nobody dies: a new body comes only when he fell out of the world, then at once
	Players.RespawnTime = workspace:GetAttribute("Mission") and 0.3 or 3
end
respawn()
workspace:GetAttributeChangedSignal("Mission"):Connect(respawn)

local tracked = {}

local function setup(p, c)
	local hum = c:WaitForChild("Humanoid")
	local root = c:WaitForChild("HumanoidRootPart")
	Vitals.body(c)
	hum.MaxHealth = 100
	hum.Health = 100
	local T = { player = p, hum = hum, root = root, hurtAt = -99, last = hum.Health, top = nil }
	tracked[c] = T
	hum.HealthChanged:Connect(function(h)
		if h < T.last then
			T.hurtAt = Hub.now()
		end
		T.last = h
	end)
	hum.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Freefall then
			T.top = root.Position.Y
		elseif T.top and (new == Enum.HumanoidStateType.Landed or new == Enum.HumanoidStateType.Running or new == Enum.HumanoidStateType.RunningNoPhysics) then
			local drop = T.top - root.Position.Y
			T.top = nil
			if drop > SAFE_FALL and hum.Health > 0 then
				Vitals.hurt(p, (drop - SAFE_FALL) * FALL_DMG, nil, "fall")
			end
		end
	end)
	-- moved by the mission (checkpoint, place, car): that was no fall
	root:GetPropertyChangedSignal("Anchored"):Connect(function()
		T.top = nil
	end)
	hum.Died:Connect(function()
		tracked[c] = nil
	end)
	c.AncestryChanged:Connect(function(_, parent)
		if not parent then
			tracked[c] = nil
		end
	end)
end

local function hook(p)
	p.CharacterAdded:Connect(function(c)
		setup(p, c)
	end)
	if p.Character then
		task.spawn(setup, p, p.Character)
	end
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do
	hook(p)
end

stance.OnServerEvent:Connect(function(p, crouch, sprint)
	if typeof(crouch) ~= "boolean" or typeof(sprint) ~= "boolean" then return end
	local c = p.Character
	if not c then return end
	c:SetAttribute("Crouching", crouch)
	c:SetAttribute("Sprinting", sprint)
end)

RunService.Heartbeat:Connect(function(dt)
	if Hub.paused then
		return
	end
	local now = Hub.now()
	for _, T in pairs(tracked) do
		local hum, p = T.hum, T.player
		if T.top then
			local y = T.root.Position.Y
			if y > T.top + 30 or y < -190 then -- carried somewhere else
				T.top = nil
			else
				T.top = math.max(T.top, y)
			end
		end
		if hum.Health > 0 and hum.Health < hum.MaxHealth and not p:GetAttribute("Down") and now - T.hurtAt > (p:GetAttribute("RegenWait") or REGEN_DELAY) then
			hum.Health = math.min(hum.MaxHealth, hum.Health + (p:GetAttribute("RegenRate") or REGEN_RATE) * dt)
			T.last = hum.Health
		end
	end
end)
