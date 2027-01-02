-- PaddleRaftServer (ServerScriptService, Script) - the small log raft with the paddle (Workspace.Folder "raft", the one
-- out in the sea) made a real little boat, 2026-12-06. User: "theres a paddle add it and make it like useful and needed to
-- drive the raft make good animation and use the crouch for it as sitting" / "do the one i put on sea".
--   * E on it ("Paddle") sits you on the logs - crouched (PaddleRaftClient), the paddle off the logs and into your hands
--   * nothing moves it but the paddle: W = 3 strokes a side, then the other (straight on), S = back strokes, A / D = strokes
--     on one side only (it turns; with W held too it goes on and turns). A stroke only pushes while the blade pulls
--     through the water; stop paddling and it glides on and slows to a stop. Space gets up - the paddle goes back on the logs
--   * it floats with its logs half under, bobs a little, and stops short of land / shallows
--   * a second player can ride in the back (E "Sit" there: crouched on the logs, no paddle)
-- A raft that isn't in the water (the copy on land at the base) stays a prop. The big sail raft (BoatServer) is not touched.
-- Attributes on the model, for PaddleRaftClient: StrokeT (server time the stroke began), StrokeSide (+1 right / -1 left),
-- StrokeDir (+1 forward / -1 back), WaterY, PaddleSpeed, BobPhase, RaftHalf.
-- (2026-12-06, user: "make every thing client sided and server sided so nothing depends on ms and ping and wifi") the
-- driving itself is ReplicatedStorage.PaddleRaftDrive: while someone paddles, their own screen runs it
-- (PaddleRaftDriveClient - no wait for the server on W / A / S / D) and reports each stroke it begins (PaddleRaftStroke);
-- this script then only follows where the raft is, checks it never goes faster than paddling can make it, and shows
-- the strokes to everyone. With nobody paddling (or the paddler's screen not running it) it runs the same steps here.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Drive = require(game:GetService("ReplicatedStorage"):WaitForChild("PaddleRaftDrive"))
local SWING, LIFT = Drive.SWING, Drive.LIFT -- (the rest of the driving's numbers are in PaddleRaftDrive)
-- the paddle mesh: its handle end and blade tip (in its own space; it lies diagonally in its box), the blade flat in X-Z
local P_HANDLE, P_TIP = Vector3.new(2.5, 0, -2.3), Vector3.new(-2.4, 0, 2.2)

local waterAt = Drive.waterAt -- (the water's level at a spot - nil: no water there)

-- the paddle placed so the point `along` studs down its shaft from the handle end is at `at`, its shaft along `axis`
-- (handle -> blade) and its blade's face toward `face`
local P_AXIS = (P_TIP - P_HANDLE).Unit
local P_BASIS = CFrame.fromMatrix(Vector3.zero, P_AXIS, Vector3.yAxis, P_AXIS:Cross(Vector3.yAxis))
local function paddleAt(at, along, axis, face)
	local n = face - axis * face:Dot(axis)
	n = n.Magnitude > 1e-3 and n.Unit or (math.abs(axis.Y) < 0.9 and Vector3.yAxis or Vector3.xAxis)
	local r = CFrame.fromMatrix(Vector3.zero, axis, n, axis:Cross(n)) * P_BASIS:Inverse()
	return CFrame.new(at) * r * CFrame.new(-(P_HANDLE + P_AXIS * along))
end
-- held at rest (nobody paddling yet): across the knees, blade out to the right (torso space)
local HOLD = paddleAt(Vector3.new(-1.9, -1.1, -1.2), 0.4, Vector3.xAxis, Vector3.yAxis)

local rafts = {}

local function holdPaddle(me, hum)
	local torso = hum.Parent and hum.Parent:FindFirstChild("Torso")
	if not torso or me.grip then
		return
	end
	me.rest.Enabled = false
	me.paddle.CanCollide = false
	local m = Instance.new("Motor6D")
	m.Name = "PaddleGrip"
	m.Part0, m.Part1 = torso, me.paddle
	m.C0, m.C1 = HOLD, CFrame.identity
	m.Parent = torso
	me.grip = m
end
local function restPaddle(me)
	if me.grip then
		me.grip:Destroy()
		me.grip = nil
	end
	me.paddle.CFrame = me.root.CFrame * me.paddleRel
	me.paddle.AssemblyLinearVelocity = me.root.AssemblyLinearVelocity
	me.paddle.CanCollide = true
	me.rest.Enabled = true
end

local function setUp(model)
	local paddle = model:FindFirstChild("paddle")
	paddle = paddle and (paddle:IsA("BasePart") and paddle or paddle:FindFirstChildWhichIsA("BasePart"))
	if rafts[model] or not paddle or model:FindFirstChild("RaftRoot") then
		return
	end
	local bb = model:GetBoundingBox()
	local water = waterAt(bb.Position)
	if not water or math.abs(bb.Position.Y - water) > 4 then
		return -- (not in the water: a prop)
	end
	local parts, logs = {}, {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			table.insert(parts, d)
			if d.Name:match("^log") then
				table.insert(logs, d)
			end
		end
	end
	if #logs == 0 then
		return
	end
	-- the root: in the middle of the logs, facing along them
	local logY = 0
	for _, p in ipairs(logs) do
		logY += p.Position.Y
	end
	logY /= #logs
	local lv = logs[1].CFrame.LookVector
	lv = Vector3.new(lv.X, 0, lv.Z).Unit
	local centre = Vector3.new(bb.Position.X, logY, bb.Position.Z)
	local root = Instance.new("Part")
	root.Name = "RaftRoot"
	root.Size = Vector3.new(1, 1, 1)
	root.Transparency = 1
	root.CanCollide, root.CanQuery, root.CanTouch = false, false, false
	root.Anchored = true
	root.CFrame = CFrame.lookAt(centre, centre + lv)
	root.Parent = model
	model.PrimaryPart = root
	-- its measures in the root's space (forward = -Z, the way it faces)
	local halfX, halfZ, top = 0, 0, 0
	for _, p in ipairs(logs) do
		local lc, sz = root.CFrame:ToObjectSpace(p.CFrame), p.Size
		local hx = (math.abs(lc.RightVector.X) * sz.X + math.abs(lc.UpVector.X) * sz.Y + math.abs(lc.LookVector.X) * sz.Z) / 2
		local hy = (math.abs(lc.RightVector.Y) * sz.X + math.abs(lc.UpVector.Y) * sz.Y + math.abs(lc.LookVector.Y) * sz.Z) / 2
		local hz = (math.abs(lc.RightVector.Z) * sz.X + math.abs(lc.UpVector.Z) * sz.Y + math.abs(lc.LookVector.Z) * sz.Z) / 2
		halfX = math.max(halfX, math.abs(lc.X) + hx)
		halfZ = math.max(halfZ, math.abs(lc.Z) + hz)
		top = math.max(top, lc.Y + hy)
	end
	-- one body: everything welded to the root, then let go
	local rest
	for _, p in ipairs(parts) do
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = root, p
		w.Parent = p
		if p == paddle then
			w.Name = "PaddleRest"
			rest = w
		end
	end
	paddle.Massless = true
	paddle.CanQuery = false
	local me = {
		model = model, root = root, paddle = paddle, rest = rest, water = water,
		paddleRel = root.CFrame:ToObjectSpace(paddle.CFrame),
		halfX = halfX, halfZ = halfZ, speed = 0, yawRate = 0, t = 0, phase = math.random() * 100,
		strokeEnd = 0, alt = 1, run = 0, lastSide = 1, check = 0, ownT = 0, -- (lastSide 1: it rests blade out right)
	}
	local look = root.CFrame.LookVector
	me.yaw = math.atan2(-look.X, -look.Z)
	for _, p in ipairs(parts) do
		p.Anchored = false
	end
	root.Anchored = false
	root.RootPriority = 127
	-- (2026-12-06, user video 16_30_27: "add the same gravity ... so when I jump I stay on it") tagged, so BoatClient keeps
	-- whoever stands on it / jumps on it in its space like on the big raft, and RaftRiderClient draws them on it everywhere
	game:GetService("CollectionService"):AddTag(model, "PaddleRaft")
	local att = Instance.new("Attachment")
	att.Name = "RaftDrive"
	att.Parent = root
	local lv2 = Instance.new("LinearVelocity")
	lv2.Name = "RaftMove"
	lv2.Attachment0 = att
	lv2.RelativeTo = Enum.ActuatorRelativeTo.World
	lv2.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane -- (across the water only; the height is BoatFloat's)
	lv2.PrimaryTangentAxis = Vector3.xAxis
	lv2.SecondaryTangentAxis = Vector3.zAxis
	lv2.MaxForce = 1e7
	lv2.PlaneVelocity = Vector2.zero
	lv2.Parent = root
	local float = Instance.new("AlignPosition")
	float.Name = "RaftFloat"
	float.Mode = Enum.PositionAlignmentMode.OneAttachment
	float.Attachment0 = att
	float.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	float.ForceRelativeTo = Enum.ActuatorRelativeTo.World
	float.MaxAxesForce = Vector3.new(0, 1e7, 0)
	float.MaxVelocity = 8
	float.Responsiveness = 12
	float.Position = Vector3.new(centre.X, water + LIFT, centre.Z)
	float.Parent = root
	local ao = Instance.new("AlignOrientation")
	ao.Name = "RaftTurn"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = att
	ao.MaxTorque = 1e8
	ao.MaxAngularVelocity = 4
	ao.Responsiveness = 20
	ao.CFrame = CFrame.Angles(0, me.yaw, 0)
	ao.Parent = root
	me.move, me.float, me.align = lv2, float, ao

	-- the place to sit: on the logs in front of the middle, facing ahead; sat in with E (2026-12-06: moved up from 1.2
	-- back to make room for a second player in the back - user: "make it 2 seats, one drives in front and the other one
	-- just crouches in the back")
	local seat = Instance.new("VehicleSeat")
	seat.Name = "PaddleSeat"
	seat.Size = Vector3.new(2, 0.4, 2)
	seat.Transparency = 1
	seat.CanCollide, seat.CanTouch = false, false
	seat.HeadsUpDisplay = false
	seat.MaxSpeed, seat.Torque = 0, 0 -- (it drives nothing itself: the strokes here read Throttle / Steer)
	seat.Massless = true
	seat.CFrame = root.CFrame * CFrame.new(0, top + 0.2, -1.4)
	seat.Parent = model
	local sw = Instance.new("WeldConstraint")
	sw.Part0, sw.Part1 = root, seat
	sw.Parent = seat
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Paddle"
	prompt.ObjectText = "Raft"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = seat
	prompt.Triggered:Connect(function(player)
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 and not seat.Occupant and not hum.Sit then
			seat:Sit(hum)
		end
	end)
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occ = seat.Occupant
		prompt.Enabled = occ == nil
		local player = occ and Players:GetPlayerFromCharacter(occ.Parent)
		me.driver = player
		me.clientDriven, me.ownT = false, 0 -- (who runs it: settled again next frame)
		pcall(function()
			root:SetNetworkOwner(player) -- (the paddler's own screen runs it: smooth for them)
		end)
		if occ then
			holdPaddle(me, occ)
			occ.Died:Once(function()
				if seat.Occupant == occ then
					local w = seat:FindFirstChild("SeatWeld")
					if w then
						w:Destroy()
					end
				end
			end)
		else
			restPaddle(me)
			me.stroke = nil
			me.alt, me.run, me.lastSide = 1, 0, 1
		end
	end)
	me.seat = seat
	-- the second place: in the back, just riding (crouched on the logs by PaddleRaftClient, no paddle); E "Sit" - the
	-- nearer of the two prompts shows (one per key)
	local back = Instance.new("Seat")
	back.Name = "RaftPassengerSeat"
	back.Size = Vector3.new(2, 0.4, 2)
	back.Transparency = 1
	back.CanCollide, back.CanTouch = false, false -- (no sitting by walking into it)
	back.Massless = true
	back.CFrame = root.CFrame * CFrame.new(0, top + 0.2, 2.9)
	back.Parent = model
	local bw = Instance.new("WeldConstraint")
	bw.Part0, bw.Part1 = root, back
	bw.Parent = back
	local bp = Instance.new("ProximityPrompt")
	bp.ActionText = "Sit"
	bp.ObjectText = "Raft"
	bp.KeyboardKeyCode = Enum.KeyCode.E
	bp.MaxActivationDistance = 8
	bp.RequiresLineOfSight = false
	bp.Parent = back
	bp.Triggered:Connect(function(player)
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 and not back.Occupant and not hum.Sit then
			back:Sit(hum)
		end
	end)
	back:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occ = back.Occupant
		bp.Enabled = occ == nil
		if occ then
			occ.Died:Once(function()
				if back.Occupant == occ then
					local w = back:FindFirstChild("SeatWeld")
					if w then
						w:Destroy()
					end
				end
			end)
		end
	end)
	me.back = back
	model:SetAttribute("WaterY", water)
	model:SetAttribute("StrokeT", 0)
	model:SetAttribute("StrokeSwing", SWING)
	model:SetAttribute("StrokeSide", 1)
	model:SetAttribute("StrokeDir", 1)
	model:SetAttribute("PaddleSpeed", 0)
	model:SetAttribute("BobPhase", me.phase) -- (the paddler's screen bobs it on the same swell)
	model:SetAttribute("RaftHalf", Vector2.new(halfX, halfZ)) -- (its size, for that screen's look ahead for land)
	rafts[model] = me
end

local blocked = Drive.blocked -- (land / shallows / no sea ahead (dir 1) or behind (dir -1))

RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local now = workspace:GetServerTimeNow()
	for model, me in pairs(rafts) do
		if not model.Parent or not me.root.Parent then
			rafts[model] = nil
			continue
		end
		me.t += dt
		local root = me.root
		local occ = me.seat.Occupant
		local throttle, steer = 0, 0
		if occ and occ.Health > 0 then
			throttle, steer = me.seat.ThrottleFloat, me.seat.SteerFloat
			-- (the paddler's screen sets these: a NaN / huge one is ignored)
			throttle = throttle == throttle and math.clamp(throttle, -1, 1) or 0
			steer = steer == steer and math.clamp(steer, -1, 1) or 0
		end
		-- the water under it, and what's ahead / behind (7 times a second)
		me.check -= dt
		if me.check <= 0 then
			me.check = 0.15
			local w = waterAt(root.Position)
			if w then
				me.water = w
			end
			if (w == nil) ~= (me.dry or false) then
				me.dry = w == nil
				me.move.Enabled, me.float.Enabled, me.align.Enabled = not me.dry, not me.dry, not me.dry
				if not me.dry then
					local look = root.CFrame.LookVector
					me.yaw = math.atan2(-look.X, -look.Z)
				end
				me.speed, me.yawRate = 0, 0
			end
			me.blockF = not me.dry and blocked(me, 1)
			me.blockB = not me.dry and blocked(me, -1)
			model:SetAttribute("WaterY", math.floor(me.water * 100 + 0.5) / 100)
		end
		-- who runs its physics: the paddler, else the server (put back at once if something else took it). The paddler's
		-- screen then runs the driving too (clientDriven) - except for a few seconds after it went faster than it can
		me.ownT -= dt
		if me.ownT <= 0 then
			me.ownT = 0.3
			local want = me.driver
			if me.serverUntil and now < me.serverUntil then
				want = nil
			end
			pcall(function()
				if root:GetNetworkOwner() ~= want then
					root:SetNetworkOwner(want)
				end
				me.clientDriven = want ~= nil and root:GetNetworkOwner() == want
			end)
		end
		if me.dry then
			continue -- (out of the water: nothing holds it - it lies where it falls)
		end
		local at = root.Position
		if me.clientDriven then
			-- the paddler's screen runs it: here it's only followed - its heading, speed and turn as they are (so the server
			-- carries on from there, no jump, when the paddler gets up) - and checked: never faster than paddling makes it
			local look = root.CFrame.LookVector
			local flatLook = Vector3.new(look.X, 0, look.Z)
			local v = root.AssemblyLinearVelocity
			local flatV = Vector3.new(v.X, 0, v.Z)
			if flatLook.Magnitude > 0.1 then
				me.yaw = math.atan2(-look.X, -look.Z)
				me.speed = flatV:Dot(flatLook.Unit)
			end
			me.yawRate = root.AssemblyAngularVelocity.Y
			me.stroke = nil
			if flatV.Magnitude > Drive.MAX_SPEED * 1.25 + 3 or math.abs(me.yawRate) > Drive.TURN_RATE * 2 + 0.5 then
				me.overFor = (me.overFor or 0) + dt
			else
				me.overFor = 0
			end
			if me.overFor > 0.5 then
				-- (too fast for half a second: the server runs it for 3 s, at a speed paddling can make)
				me.overFor, me.serverUntil, me.clientDriven, me.ownT = 0, now + 3, false, 0
				me.speed = math.clamp(me.speed, -Drive.MAX_SPEED * 0.5, Drive.MAX_SPEED)
				me.yawRate = math.clamp(me.yawRate, -Drive.TURN_RATE, Drive.TURN_RATE)
				pcall(function()
					root:SetNetworkOwner(nil)
				end)
			end
		else
			local began = Drive.step(me, dt, now, throttle, steer, occ ~= nil)
			if began then
				model:SetAttribute("StrokeSwing", began.swing)
				model:SetAttribute("StrokeSide", began.side)
				model:SetAttribute("StrokeDir", began.dir)
				model:SetAttribute("StrokeT", began.t)
			end
			local plane, floatY, turnCf = Drive.targets(me, now)
			me.move.PlaneVelocity = plane
			me.float.Position = Vector3.new(at.X, floatY, at.Z)
			me.align.CFrame = turnCf
		end
		-- (knocked far off the water somehow: put back on it)
		if math.abs(at.Y - (me.water + LIFT)) > 10 then
			pcall(function()
				root:SetNetworkOwner(nil)
			end)
			root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
			root.CFrame = CFrame.new(at.X, me.water + LIFT, at.Z) * CFrame.Angles(0, me.yaw, 0)
		end
		local shown = math.floor(me.speed * 10 + 0.5) / 10
		if model:GetAttribute("PaddleSpeed") ~= shown then
			model:SetAttribute("PaddleSpeed", shown)
		end
	end
end)

-- (2026-12-06) the strokes the paddler's screen begins, shown to everyone: only from that raft's paddler (not while the
-- server has taken it back), a real side / direction / swing, at the server's time give or take 2 s, and not more often than a
-- stroke can change sides
local strokeRemote = Instance.new("RemoteEvent")
strokeRemote.Name = "PaddleRaftStroke"
strokeRemote.Parent = game:GetService("ReplicatedStorage")
strokeRemote.OnServerEvent:Connect(function(player, model, t, side, dir, swing)
	local me = typeof(model) == "Instance" and rafts[model]
	if not me or me.driver ~= player or (me.serverUntil and workspace:GetServerTimeNow() < me.serverUntil) then
		return
	end
	if typeof(t) ~= "number" or typeof(swing) ~= "number" or (side ~= 1 and side ~= -1) or (dir ~= 1 and dir ~= -1) then
		return
	end
	if math.abs(swing - Drive.SWING) > 1e-6 and math.abs(swing - Drive.SWING_SIDES) > 1e-6 then
		return
	end
	local now = workspace:GetServerTimeNow()
	if not (math.abs(t - now) <= 2) or t < (me.lastStrokeT or -math.huge) + 0.15 then
		return
	end
	me.lastStrokeT = t
	model:SetAttribute("StrokeSwing", swing)
	model:SetAttribute("StrokeSide", side)
	model:SetAttribute("StrokeDir", dir)
	model:SetAttribute("StrokeT", t)
end)

-- every log raft with a paddle in the map (Workspace.Folder "raft"); only the ones in the water become boats
for _, d in ipairs(workspace:GetDescendants()) do
	if d:IsA("Model") and d.Name == "raft" and d:FindFirstChild("paddle") then
		task.spawn(setUp, d)
	end
end
