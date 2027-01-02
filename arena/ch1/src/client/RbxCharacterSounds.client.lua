-- THE HIT: the player's own feet (StarterPlayerScripts). It has this name on purpose: a script called like that replaces Roblox's own running sounds.
-- It also wakes up the sound of the place (City), so that a map sounds without anybody calling it.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Mix = require(RS:WaitForChild("Mix"))
local Steps = require(RS:WaitForChild("Steps"))
local City = require(RS:WaitForChild("City"))

local player = Players.LocalPlayer
local function rate(v) -- steps per second, the same rhythm as the camera and the gun (PlayerController)
	return v <= 6 and 1.4 * v / 6 or v <= 12 and 1.4 + (v - 6) / 12 or 1.9 + (v - 12) * 0.1
end
local down = RaycastParams.new()
down.FilterType, down.IgnoreWater = Enum.RaycastFilterType.Exclude, false
local function floor(c, root) -- the part under him: it may say what it is
	down.FilterDescendantsInstances = { c, workspace.CurrentCamera }
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -4.5, 0), down)
	return hit and hit.Instance or nil
end
local phase, fall, air = 0, 0, false
RunService.Heartbeat:Connect(function(dt)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if not (hum and root) or hum.Health <= 0 or hum.Sit or root.Anchored then
		air, fall = false, 0
		return
	end
	local v = root.AssemblyLinearVelocity
	local ground = hum.FloorMaterial
	local quiet = player:GetAttribute("Crouch") == true
	if ground == Enum.Material.Air then
		if not air and v.Y > 20 then -- he pushes himself off
			Mix.at(nil, "jump_off", { loud = 0.8 })
		end
		air, fall = true, math.max(fall, -v.Y)
		return
	end
	if air then -- lands on both feet
		air = false
		if fall > 12 then
			Steps.mine(ground, math.clamp(0.6 + fall / 60, 0.7, 1.7), true, floor(c, root))
			phase = 0.4
			if City.wet > 0.4 then -- both boots into the wet
				Mix.at(nil, "splash", { take = math.random(2), loud = math.clamp(fall / 90, 0.2, 0.6), now = true })
			end
			if fall > 24 and fall <= 52 then
				Mix.at(nil, "land_soft", { loud = 0.8, now = true })
			end
			if fall > 52 then -- from high up: his whole weight comes after it
				Mix.at(nil, "land_hard", { loud = math.clamp((fall - 30) / 50, 0.4, 1), now = true })
			end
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
		Steps.mine(ground, quiet and 0.22 or speed > 15 and 1 or 0.62, false, floor(c, root))
	end
end)
player:GetAttributeChangedSignal("Crouch"):Connect(function() -- he goes down, he gets up: cloth
	Mix.at(nil, "crouch", { loud = player:GetAttribute("Crouch") and 1 or 0.7 })
end)
