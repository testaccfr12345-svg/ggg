-- PaddleRaftDriveClient (StarterPlayerScripts, LocalScript) - paddling the small log raft runs on your own screen
-- (2026-12-06, user: "make every thing client sided and server sided so nothing depends on ms and ping and wifi").
-- At the paddle your screen already runs the raft's physics (PaddleRaftServer gives it to you); this runs its driving too -
-- ReplicatedStorage.PaddleRaftDrive, the same steps the server uses - so W / A / S / D answer the very frame they're pressed,
-- whatever the ping, instead of going to the server and back. Each stroke it begins is shown here at once (the raft's
-- Stroke attributes, for PaddleRaftClient's arms and PaddleRaftFx's splashes) and sent to the server, which checks it and
-- shows it to everyone else. The server checks the raft's speed too, and takes it back for a few seconds if it's faster
-- than paddling can make it.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Drive = require(ReplicatedStorage:WaitForChild("PaddleRaftDrive"))
local strokeRemote = ReplicatedStorage:WaitForChild("PaddleRaftStroke")
local player = Players.LocalPlayer

local me -- (the raft being paddled from here, and its driving state)

-- (before physics: its constraints are set for this very step)
RunService.PreSimulation:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	local model = seat and seat.Name == "PaddleSeat" and seat:IsA("VehicleSeat") and seat.Parent
	local root = model and model:FindFirstChild("RaftRoot")
	local move = root and root:FindFirstChild("RaftMove")
	local float = root and root:FindFirstChild("RaftFloat")
	local align = root and root:FindFirstChild("RaftTurn")
	local half = model and model:GetAttribute("RaftHalf")
	local water = model and model:GetAttribute("WaterY")
	-- (not at a paddle, dead, or the raft out of the water - the server's then)
	if not (move and float and align and hum.Health > 0 and move.Enabled and typeof(half) == "Vector2"
		and typeof(water) == "number") then
		me = nil
		return
	end
	if not me or me.model ~= model then
		-- (just sat down: carries on from the raft as it is - heading, way and turn)
		local look = root.CFrame.LookVector
		local flatLook = Vector3.new(look.X, 0, look.Z)
		local v = root.AssemblyLinearVelocity
		me = {
			model = model, root = root, halfX = half.X, halfZ = half.Y, water = water,
			phase = tonumber(model:GetAttribute("BobPhase")) or 0,
			yaw = math.atan2(-look.X, -look.Z),
			speed = flatLook.Magnitude > 0.1 and Vector3.new(v.X, 0, v.Z):Dot(flatLook.Unit) or 0,
			yawRate = root.AssemblyAngularVelocity.Y,
			strokeEnd = 0, alt = 1, run = 0, lastSide = model:GetAttribute("StrokeSide") or 1, check = 0,
		}
	end
	me.water = water
	-- land / shallows ahead or behind (7 times a second, as on the server)
	me.check -= dt
	if me.check <= 0 then
		me.check = 0.15
		me.blockF = Drive.blocked(me, 1)
		me.blockB = Drive.blocked(me, -1)
	end
	local throttle, steer = seat.ThrottleFloat, seat.SteerFloat
	throttle = throttle == throttle and math.clamp(throttle, -1, 1) or 0
	steer = steer == steer and math.clamp(steer, -1, 1) or 0
	local now = workspace:GetServerTimeNow()
	local began = Drive.step(me, dt, now, throttle, steer, true)
	if began then
		-- (shown here at once - the server's copy of the same values comes back later and changes nothing)
		model:SetAttribute("StrokeSwing", began.swing)
		model:SetAttribute("StrokeSide", began.side)
		model:SetAttribute("StrokeDir", began.dir)
		model:SetAttribute("StrokeT", began.t)
		strokeRemote:FireServer(model, began.t, began.side, began.dir, began.swing)
	end
	local plane, floatY, turnCf = Drive.targets(me, now)
	move.PlaneVelocity = plane
	local at = root.Position
	float.Position = Vector3.new(at.X, floatY, at.Z)
	align.CFrame = turnCf
	local shown = math.floor(me.speed * 10 + 0.5) / 10
	if model:GetAttribute("PaddleSpeed") ~= shown then
		model:SetAttribute("PaddleSpeed", shown) -- (the wake and splashes here, at once)
	end
end)
