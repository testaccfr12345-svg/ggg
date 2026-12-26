-- THE HIT: the player's own footsteps (StarterPlayerScripts). It has this name on purpose: a script called like that replaces Roblox's own running sounds.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Steps = require(game:GetService("ReplicatedStorage"):WaitForChild("Steps"))

local player = Players.LocalPlayer
local function rate(v) -- steps per second, the same rhythm as the camera and the gun (PlayerController)
	return v <= 6 and 1.4 * v / 6 or v <= 12 and 1.4 + (v - 6) / 12 or 1.9 + (v - 12) * 0.1
end
local phase, fall, air = 0, 0, false
RunService.Heartbeat:Connect(function(dt)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if not (hum and root) or hum.Health <= 0 then
		return
	end
	local v = root.AssemblyLinearVelocity
	local ground = hum.FloorMaterial
	if ground == Enum.Material.Air then
		air, fall = true, math.max(fall, -v.Y)
		return
	end
	local quiet = player:GetAttribute("Crouch") == true
	if air then -- lands on both feet
		air = false
		if fall > 12 then
			Steps.mine(ground, math.clamp(0.6 + fall / 60, 0.7, 1.7), true)
			phase = 0.4
		end
		fall = 0
	end
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	if speed < 1 or (hum.MoveDirection.Magnitude < 0.05 and speed < 2.5) then -- carried along slowly is not walking
		phase = 0.55 -- the first step comes soon after he starts
		return
	end
	phase += dt * rate(speed)
	if phase >= 1 then
		phase -= 1
		Steps.mine(ground, quiet and 0.22 or speed > 15 and 1 or 0.62)
	end
end)
