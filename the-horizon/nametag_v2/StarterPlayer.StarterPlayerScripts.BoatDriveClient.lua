-- BoatDriveClient (StarterPlayerScripts, LocalScript) - sailing the big raft runs on your own screen
-- (2026-12-06, user: "make every thing client sided and server sided so nothing depends on ms and ping and wifi").
-- At the helm your screen already runs the raft's physics (BoatServer gives it to you); this runs its driving too -
-- ReplicatedStorage.BoatDrive, the same steps the server uses - so W / A / S / D answer the very frame they're pressed,
-- whatever the ping, instead of going to the server and back: the speed, the turn, the float on the swell, the lean into
-- the turn, the tiller and rudder swinging over, the sail (BoatSpeed / BoatSteer). The server still checks for shallows
-- ahead (BlockFwd / BlockBack - it brakes for them here), moors it, carries the builds, swings the tiller for everyone
-- else, and takes the raft back for a few seconds if it's ever faster or turning harder than it can.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Drive = require(ReplicatedStorage:WaitForChild("BoatDrive"))
local player = Players.LocalPlayer

local me -- (the raft being sailed from here, and its driving state)

local function flatYaw(root)
	local f = root.CFrame:VectorToWorldSpace(Vector3.zAxis)
	local flat = Vector3.new(f.X, 0, f.Z)
	if flat.Magnitude < 0.1 then
		return nil
	end
	local v = root.AssemblyLinearVelocity
	return math.atan2(flat.X, flat.Z), Vector3.new(v.X, 0, v.Z):Dot(flat.Unit)
end

-- (before physics: its constraints are set for this very step)
RunService.PreSimulation:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	local model = seat and seat.Name == "Helm" and seat:IsA("VehicleSeat") and seat.Parent
	local root = model and model:FindFirstChild("RootPart")
	local move = root and root:FindFirstChild("BoatMove")
	local float = root and root:FindFirstChild("BoatFloat")
	local align = root and root:FindFirstChild("BoatTurn")
	local water = model and model:GetAttribute("RaftWaterY")
	local bottom = model and model:GetAttribute("RaftBottom")
	-- (not at a helm, dead, moored, or out of the water - the server's then)
	if not (move and float and align and hum.Health > 0 and move.Enabled and float.Enabled and float.Attachment0
		and model:GetAttribute("Moored") ~= true and model:GetAttribute("Afloat") ~= false
		and typeof(water) == "number" and typeof(bottom) == "number") then
		me = nil
		return
	end
	local yawNow, speedNow = flatYaw(root)
	if not yawNow then
		me = nil
		return
	end
	if not me or me.model ~= model then
		-- (just took the helm: carries on from the raft as it is - heading and way)
		me = {
			model = model, root = root, yaw = yawNow, speed = speedNow,
			steer = tonumber(model:GetAttribute("BoatSteer")) or 0,
		}
	end
	-- (the raft somewhere else than this screen has it - the server took it back a moment, or it hit something: carries on
	-- from where it really is)
	local off = (yawNow - me.yaw + math.pi) % (2 * math.pi) - math.pi
	if math.abs(off) > math.rad(20) then
		me.yaw = yawNow
	end
	if math.abs(speedNow - me.speed) > 8 then
		me.speed = speedNow
	end
	me.water, me.bottom = water, bottom
	me.phase = tonumber(model:GetAttribute("SwellPhase")) or 0
	local k = model:GetAttribute("SwellScale")
	me.swellK = typeof(k) == "Vector2" and k or nil
	me.blockedFwd = model:GetAttribute("BlockFwd") == true
	me.blockedBack = model:GetAttribute("BlockBack") == true
	local throttle, steer = seat.ThrottleFloat, seat.SteerFloat
	throttle = throttle == throttle and math.clamp(throttle, -1, 1) or 0
	steer = steer == steer and math.clamp(steer, -1, 1) or 0
	Drive.step(me, dt, throttle, steer)
	local plane, rootY, turnCf = Drive.targets(me, workspace:GetServerTimeNow())
	move.PlaneVelocity = plane
	-- (it holds the centre of mass's height: the root's level + its height above the root, as on the server)
	local att = float.Attachment0
	local at = att.WorldPosition
	float.Position = Vector3.new(at.X, rootY + att.Position.Y, at.Z)
	align.CFrame = turnCf
end)

-- (UPDATE 287, bad ping) E at the helm, the paddle or the raft's back seat sits you down on this screen at once; the
-- server still sits you for real (its own prompt, same checks) and decides the rest - unmooring, who runs the raft
local SEAT_TEXT = { Steer = true, Paddle = true, Sit = true }
local SEAT_WAIT = 4
-- (a client Seat:Sit only asks the server, so the sitting is shown here: the sit pose, and every frame the character
-- put where Roblox's own seat weld will hold it - not welded, which would hand this screen the raft's physics - until
-- the server's seat weld is here, or for 4 s if it never comes)
local seatPred
local function endSeatPred()
	local p = seatPred
	seatPred = nil
	if p and p.track then
		p.track:Stop(0.15)
	end
	shared.SeatPredict = nil
end
local function holdSeat()
	local p = seatPred
	if p and p.root.Parent and p.seat.Parent then
		p.root.CFrame = p.seat.CFrame * CFrame.new(0, p.seat.Size.Y / 2 + 1.5, 0)
		p.root.AssemblyLinearVelocity = Vector3.zero
		p.root.AssemblyAngularVelocity = Vector3.zero
	end
end
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt, who)
	local seat = prompt.Parent
	if who ~= player or not SEAT_TEXT[prompt.ActionText] or not (seat and (seat:IsA("Seat") or seat:IsA("VehicleSeat"))) then
		return
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if seatPred or not (hum and root) or hum.Health <= 0 or hum.Sit or seat.Occupant or player:GetAttribute("Sleeping") then
		return
	end
	local track
	local folder = char:FindFirstChild("Animate")
	local anim = folder and folder:FindFirstChild("sit")
	anim = anim and anim:FindFirstChildOfClass("Animation")
	local animator = hum:FindFirstChildOfClass("Animator")
	if anim and animator then
		track = animator:LoadAnimation(anim)
		track.Priority = Enum.AnimationPriority.Movement
		track:Play(0.1)
	end
	seatPred = { seat = seat, hum = hum, root = root, track = track, at = os.clock() }
	shared.SeatPredict = seat -- (BoatClient: seated - doesn't hold you where you stood on the raft)
	holdSeat()
end)
RunService.Stepped:Connect(holdSeat)
RunService.Heartbeat:Connect(function()
	local p = seatPred
	if p then
		if p.seat.Occupant or os.clock() - p.at > SEAT_WAIT or p.hum.Health <= 0 or not p.root.Parent or not p.seat.Parent then
			endSeatPred() -- (the server's own seat weld is here - or someone else's - or it never sat you)
		else
			holdSeat()
		end
	end
end)

-- (before drawing - after anything the server sent this frame: the tiller / rudder and the sail as this screen steers)
RunService.PreRender:Connect(function()
	if not me or not me.model.Parent then
		return
	end
	local model = me.model
	local post = model:GetAttribute("PostLocal")
	if typeof(post) == "Vector3" then
		-- the tiller / rudder: over to the side it's steering, turned about the post (as BoatServer does)
		-- (UPDATE 146, user's profiler dump while sailing a big build: every joint write makes the engine redo the whole
		-- raft - ~0.5 ms each with ~840 parts - and the steer eases on by a hair every frame, so it wrote 2-3 a frame, 1.5 ms,
		-- even going straight. Now the angle in 0.25 degree steps: written only when it reaches the next step - still
		-- every frame while the helm swings, none once it's settled; it settles on exactly 0 / full over)
		local step = math.rad(0.25)
		local a = math.floor(me.steer * math.rad(28) / step + 0.5) * step
		local about = CFrame.new(post) * CFrame.Angles(0, a, 0) * CFrame.new(-post)
		for _, name in ipairs(a == me.swungA and {} or { "Tiller", "Rudder" }) do
			local part = model:FindFirstChild(name)
			local joint = part and part:FindFirstChildOfClass("Motor6D")
			local rest = joint and joint:GetAttribute("RestC0")
			if typeof(rest) == "CFrame" then
				local c0 = about * rest
				if joint.C0 ~= c0 then
					joint.C0 = c0
				end
			end
		end
		me.swungA = a
	end
	local speed = math.floor(me.speed * 10 + 0.5) / 10
	if model:GetAttribute("BoatSpeed") ~= speed then
		model:SetAttribute("BoatSpeed", speed)
	end
	local steer = math.floor(me.steer * 20 + 0.5) / 20
	if model:GetAttribute("BoatSteer") ~= steer then
		model:SetAttribute("BoatSteer", steer)
	end
end)
