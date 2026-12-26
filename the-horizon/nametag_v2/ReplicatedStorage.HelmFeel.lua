-- HelmFeel (ModuleScript, ReplicatedStorage) - 2026-12-05
-- (user: "is there any way we can make this driving animation in first person better" -> "do these") first person at a
-- raft's helm:
--   pose(vm, dt, character, camera, rootCam) - called by ToolViewModelClient for the fists, just before they're drawn:
--     the view model's hand on the tiller's side (BoatClient's grip: the character attribute HelmHand) grips the
--     tiller's end and goes with it as it swings - a little ahead of it, so the hand leads and the tiller follows; the
--     other hand rests on the knee. Eased in / out; let go for a punch (vm.busy).
--   paddlePose(vm, dt, character, camera, rootCam) - the same for the log raft's paddle (seat "PaddleSeat"): both hands
--     on the shaft where your arms hold it, going with every stroke (see M.paddleGrip)
--   the camera (its own render step, after Roblox's camera, before the arms): sways with the raft's tilt on the swell
--   (half of it), leans a little into a turn, a tiny dip / lift with the swell, and the view widens a little at speed.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local M = {}
local player = Players.LocalPlayer

M.TILT = 0.5 -- (how much of the raft's tilt the camera takes, 0..1)
M.LEAN = math.rad(2.5) -- (the most the camera leans into a turn)
M.BOUNCE = 0.06 -- (studs: the most the swell dips / lifts the eye)
-- (2026-12-05, user: "it doesnt feel like im on high speed instead of smooth 1-2-3-4-5-6 js add a effect") high speed is
-- a moment, not a slow slide: past FAST of top speed the view kicks wide (a spring, it overshoots and settles), the
-- head is pushed back a touch, a fine rumble runs while you hold it, and the wind rushes louder the faster you go
M.FOV_FAST = 14 -- (degrees wider while at high speed)
-- (2026-12-05, user video 18_24_33: "make it zoom after like 20+ studs per second and ... if i let go of w the zoom goes
-- and make sure it doesnt glitch") on at FAST studs/s while forward (W) is held; let go of W (or under FAST_OFF) and it
-- eases back with no bounce; a quick re-press of W doesn't kick it again until it has mostly gone back
M.FAST = 20 -- (studs/s)
M.FAST_OFF = 17 -- (studs/s: drops out under this, so it can't flicker at 20)
M.KICK = 90 -- (degrees/s: the jolt into the wide view)
-- (2026-12-05, user video 18_22_36: "remove the sound and lower the shaking so much") no wind; shake ~1/5 of before
M.PUSH = math.rad(0.7) -- (the head pushed back as it kicks in)
M.RUMBLE = math.rad(0.06) -- (the fine shake at high speed)
M.MAX_SPEED = 48 -- (BoatServer's MAX_SPEED)
M.LEAD = 0.25 -- (studs: how far the hand goes ahead of the tiller as it swings)
M.GRIP_IN = 0.35 -- (studs from the tiller's end to the hand)
-- (the resting hand when the knee isn't in front of the eye)
M.REST = Vector3.new(0.95, -1.9, -1.1)
-- (2026-12-05, user video 17_59_39: "it gets in my face") the hands drawn as far off as the fists are (3.6), the arm down
-- from the hand toward the bottom of the view - never across it
-- (user: "THE ARM IS JUST TOOO LOOONG ... MAEK IT NORMAL", "when its far i lean with camera make sure i cant see through
-- it or see the arm end") the fists' arms are 4.4 studs long - they only look right as the fists hold them, most of the
-- arm off the bottom of the view. So the arm isn't re-aimed: it keeps the fist's own pose, size and distance, only turned
-- about the eye until its hand is over the grip - as if you looked a little toward it with the arm fixed to the eye
-- (user video 18_10_15: turned far - the tiller off to a side / up the view - its thick middle came into view, huge)
-- turned sideways up to YAW, down up to DOWN, up only UP; past that the hand goes down out of the view instead
M.YAW = math.rad(35)
M.DOWN = math.rad(30)
M.UP = math.rad(12)
M.OUT = math.rad(10) -- (over the limits by this much: fully out of view)
M.DROP = 0 -- (how far down it goes to be out of view - 2026-12-06, user video 17_24_42: "when i look down while driving
-- hands dissapear" -> chose "hands stay, near grip": 0 = past the limits the hand stays at the limit, turned toward the
-- grip / knee, never out of view; was math.rad(50))
M.SAFE = 0.9
M.FLOOR = math.rad(-85)
M.RELEASE = math.rad(4)
M.BACK_FROM, M.BACK_OUT, M.BACK_DROP = math.rad(75), math.rad(30), math.rad(70)

-- the helm you're sitting at -> seat, raft, tiller, post
function M.helmOf(character)
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	local raft = seat and seat.Name == "Helm" and seat.Parent
	local tiller = raft and raft:FindFirstChild("Tiller")
	local post = raft and raft:FindFirstChild("TillerPost")
	if tiller and post then
		return seat, raft, tiller, post
	end
end

-- an arm (camera space, full size) with its palm on T, reaching up toward A; halfLen = half its length
function M.armAt(T, A, halfLen)
	local u = A - T
	u = u.Magnitude > 1e-3 and u.Unit or Vector3.yAxis
	-- (its front toward where the eye looks)
	local f = Vector3.new(0, 0, -1)
	local back = -(f - u * f:Dot(u))
	if back.Magnitude < 0.3 then
		-- (pointing nearly at the eye: its front up instead)
		f = Vector3.yAxis
		back = -(f - u * f:Dot(u))
	end
	back = back.Magnitude > 1e-3 and back.Unit or Vector3.zAxis
	local right = u:Cross(back)
	return CFrame.fromMatrix(T + u * (halfLen - 0.15), right, u, back)
end

local function ease(x)
	return x * x * (3 - 2 * x)
end

-- one of the fists' arms (joint) turned about the eye until its hand is over P (camera space) - see YAW .. DROP; push =
-- the shoulder pushed along a little, k = how much (0 .. 1)
local function turnArm(vm, joint, holder, P, push, k, back)
	local halfLen = joint.Part1.Size.Y / (vm.rig and vm.rig.scale or 1) / 2
	local now = holder * joint.C0 * joint.Transform * joint.C1:Inverse()
	if P.Z > -0.2 then
		P = Vector3.new(P.X, P.Y, -0.2)
	end
	local handNow = now:PointToWorldSpace(Vector3.new(0, -(halfLen - 0.15), 0))
	local function angles(v)
		return math.atan2(v.X, -v.Z), math.atan2(v.Y, math.sqrt(v.X * v.X + v.Z * v.Z))
	end
	local yawF, pitchF = angles(handNow)
	local yawT, pitchT = angles(P)
	local dYaw, dPitch = yawT - yawF, pitchT - pitchF
	local over = math.max(math.abs(dYaw) - M.YAW, dPitch - M.UP, -dPitch - M.DOWN, 0)
	local gone = math.clamp(over / M.OUT, 0, 1)
	dYaw = math.clamp(dYaw, -M.YAW, M.YAW)
	dPitch = math.clamp(dPitch, -M.DOWN, M.UP) - gone * M.DROP - (back or 0) * M.BACK_DROP
	-- (turned about the eye: sideways about the view's up, then up / down about its side)
	local turn = CFrame.Angles(0, -dYaw, 0) * CFrame.fromAxisAngle(
		Vector3.new(math.cos(yawF), 0, math.sin(yawF)), dPitch)
	local moved = turn * now
	local goal = now:Lerp(moved + push * 0.5, k)
	joint.Transform = (holder * joint.C0):Inverse() * goal * joint.C1
	return pitchF, yawF
end

local function gripOf(tiller, post)
	local half = tiller.CFrame.LookVector * (tiller.Size.Z / 2)
	local a, b = tiller.Position + half, tiller.Position - half
	local tip, back = a, b
	if (b - post.Position).Magnitude > (a - post.Position).Magnitude then
		tip, back = b, a
	end
	return tip + (back - tip).Unit * M.GRIP_IN
end

function M.pose(vm, dt, character, camera, rootCam)
	local st = vm.helm
	if not st then
		st = { w = 0 }
		vm.helm = st
	end
	local seat, _, tiller, post = M.helmOf(character)
	local hand = seat and character:GetAttribute("HelmHand")
	local want = (hand and not vm.busy) and 1 or 0
	st.w += (want - st.w) * math.min(1, dt * (want > 0 and 6 or 9))
	if want == 0 and st.w < 0.01 then
		st.w, st.tip, st.lead = 0, nil, nil
		return
	end
	local J = vm.joints
	local hm = J and J["HumanoidRootPart>MainHolder"]
	if not (hm and seat) then
		return
	end
	local holder = rootCam * hm.C0 * hm.Transform * hm.C1:Inverse()
	local cam = camera.CFrame
	-- the tiller's end (the end away from the post), the grip a little in from it
	local grip = gripOf(tiller, post)
	-- (the hand leads: a little ahead of where the tiller is going)
	local vel = st.tip and dt > 0 and (grip - st.tip) / dt or Vector3.zero
	st.tip = grip
	local lead = vel * 0.12
	if lead.Magnitude > M.LEAD then
		lead = lead.Unit * M.LEAD
	end
	st.lead = (st.lead or lead):Lerp(lead, math.min(1, dt * 10))
	local k = ease(math.clamp(st.w, 0, 1))
	local g = cam:PointToObjectSpace(grip)
	local back = g.Magnitude > 1e-3 and math.clamp((math.acos(math.clamp(-g.Unit.Z, -1, 1)) - M.BACK_FROM) / M.BACK_OUT, 0, 1) or 0
	st.back = (st.back or back) + (back - (st.back or back)) * math.min(1, dt * 10)
	for _, name in ipairs({ "Left Arm", "Right Arm" }) do
		local joint = J["MainHolder>" .. name]
		local part = joint and joint.Part1
		if part then
			local side = name == "Left Arm" and -1 or 1
			-- (2026-12-05, user: "the arm is too long", "it gets in my face") the hand on the line from the eye to the grip,
			-- as far off as the fists (drawn in front, it shows on the tiller at any distance), the arm down from it
			local P
			local push = Vector3.zero
			if name == hand then
				P = cam:PointToObjectSpace(grip + st.lead)
				-- (the shoulder follows the push a little)
				push = cam:VectorToObjectSpace(st.lead) * 0.6
			else
				-- (the other hand on the knee on its side - when that's in front of the eye; else resting low)
				local leg = character:FindFirstChild(side < 0 and "Left Leg" or "Right Leg")
				local knee = leg and cam:PointToObjectSpace(leg.CFrame:PointToWorldSpace(Vector3.new(0, 0.15, -0.5)))
				P = (knee and knee.Z < -0.6 and knee.Magnitude < 3.2) and knee or Vector3.new(M.REST.X * side, M.REST.Y, M.REST.Z)
			end
			local pitchF, yawF = turnArm(vm, joint, holder, P, push, k, ease(st.back))
			if name == hand and st.w > 0.5 then
				M.reach = { pitch = pitchF, yaw = yawF, t = os.clock() }
			end
		end
	end
end

-- (2026-12-06, user video 16_30_27: "make an animation for the view model as well without breaking it") first person on
-- the log raft's paddle: the world paddle went through its strokes with the fists hanging still under it. Now both
-- hands are on its shaft, each where that arm holds it (top hand / lower hand - they swap when it changes sides), and go
-- with every stroke: the same turn about the eye as the helm's hand, so they never come across the view. Eased in /
-- out; let go for a punch (vm.busy)
M.paddleGrip = nil -- (PaddleRaftClient, each frame you paddle: { char, joint = the PaddleGrip Motor6D, L / R = the two
-- hands' spots in the paddle's space (the part's CFrame * the joint's C1), t = os.clock() })
function M.paddlePose(vm, dt, character, camera, rootCam)
	local st = vm.paddleFeel
	if not st then
		st = { w = 0 }
		vm.paddleFeel = st
	end
	local g = M.paddleGrip
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	local on = g ~= nil and g.char == character and seat ~= nil and seat.Name == "PaddleSeat" and g.joint.Parent ~= nil
		and g.joint.Part1 ~= nil and os.clock() - g.t < 0.3
	local want = (on and not vm.busy) and 1 or 0
	st.w += (want - st.w) * math.min(1, dt * (want > 0 and 6 or 9))
	if want == 0 and st.w < 0.01 then
		st.w, st.L, st.R = 0, nil, nil
		return
	end
	local J = vm.joints
	local hm = J and J["HumanoidRootPart>MainHolder"]
	if not hm then
		return
	end
	local cam = camera.CFrame
	if on then
		local pcf = g.joint.Part1.CFrame * g.joint.C1
		st.L, st.R = cam:PointToObjectSpace(pcf * g.L), cam:PointToObjectSpace(pcf * g.R)
		st.wL, st.wR = pcf * g.L, pcf * g.R
	end
	if not st.L then
		return
	end
	local holder = rootCam * hm.C0 * hm.Transform * hm.C1:Inverse()
	local k = ease(math.clamp(st.w, 0, 1))
	local list = {}
	for _, name in ipairs({ "Left Arm", "Right Arm" }) do
		local joint = J["MainHolder>" .. name]
		if joint and joint.Part1 then
			local pitchF, yawF = turnArm(vm, joint, holder, name == "Left Arm" and st.L or st.R, Vector3.zero, k)
			if on and st.w > 0.5 then
				table.insert(list, { name == "Left Arm" and st.wL or st.wR, { pitch = pitchF, yaw = yawF } })
			end
		end
	end
	if #list > 0 then
		M.paddleReach = { char = character, list = list, t = os.clock() }
	end
end

-- the camera at the helm (first person only)
local cs = { w = 0 }
local ps = { w = 0 }
-- (2026-12-05, user: "camera moves on itself") Roblox's camera turns on from where its look was last frame - the tilt put
-- on it was carried on and added up. Taken back off before Roblox's camera runs each frame.
RunService:BindToRenderStep("HelmFeelCameraUndo", Enum.RenderPriority.Camera.Value - 1, function()
	local camera = workspace.CurrentCamera
	if cs.applied and camera then
		camera.CFrame = camera.CFrame * cs.applied:Inverse()
	end
	cs.applied = nil
end)
local function shortest(from, to)
	local axis = from:Cross(to)
	if axis.Magnitude < 1e-5 then
		return CFrame.identity
	end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(from:Dot(to), -1, 1)))
end
local function reachable(cf, list)
	for _, e in ipairs(list) do
		local v = cf:PointToObjectSpace(e[1])
		if v.Z > -0.2 then
			return false
		end
		local yaw = math.atan2(v.X, -v.Z)
		local pitch = math.atan2(v.Y, math.sqrt(v.X * v.X + v.Z * v.Z))
		if math.abs(yaw - e[2].yaw) > M.YAW * M.SAFE or pitch - e[2].pitch > M.UP * M.SAFE then
			return false
		end
	end
	return true
end
local function limitDown(camera, list, dt, st, w)
	local cf = camera.CFrame
	local look = cf.LookVector
	local p0 = math.asin(math.clamp(look.Y, -1, 1))
	local yaw = math.atan2(-look.X, -look.Z)
	local function at(p)
		return CFrame.new(cf.Position) * CFrame.fromOrientation(p, yaw, 0)
	end
	local lo, hi
	if reachable(at(p0), list) then
		lo, hi = M.FLOOR, p0
	elseif p0 < 0 then
		local step = -p0 / 8
		for i = 1, 8 do
			local p = p0 + step * i
			if reachable(at(p), list) then
				lo, hi = p - step, p
				break
			end
		end
	end
	local lim
	if lo and lo < hi and not reachable(at(lo), list) then
		for _ = 1, 12 do
			local mid = (lo + hi) / 2
			if reachable(at(mid), list) then
				hi = mid
			else
				lo = mid
			end
		end
		lim = hi
	end
	if lim then
		st.lim = st.lim and math.max(lim, st.lim - M.RELEASE * dt) or lim
	elseif st.lim then
		st.lim -= M.RELEASE * dt
	end
	if st.lim and p0 < st.lim then
		camera.CFrame = cf * CFrame.Angles((st.lim - p0) * w, 0, 0)
	end
end
function M.cameraStep(dt)
	local camera = workspace.CurrentCamera
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local seat, raft, tiller, post = M.helmOf(character)
	local pr = M.paddleReach
	local paddling = not seat and camera and head and pr and pr.char == character and os.clock() - pr.t < 0.25
		and (camera.CFrame.Position - camera.Focus.Position).Magnitude < 2
	ps.w += ((paddling and 1 or 0) - ps.w) * math.min(1, dt * 6)
	if paddling then
		limitDown(camera, pr.list, dt, ps, ease(math.clamp(ps.w, 0, 1)))
	else
		ps.lim = nil
	end
	-- (2026-12-05, user video 18_13_13: "keeps changing camera back and forth while im at the same speed") first person
	-- is read from Roblox's own zoom (camera to its focus, both set the same frame) - the head lagged the camera ~1 stud
	-- at full speed, so it kept switching the whole effect off and on; with a margin once on
	local fp = camera and head and (camera.CFrame.Position - camera.Focus.Position).Magnitude < (cs.fp and 4 or 2)
	cs.fp = fp
	local want = (seat and fp) and 1 or 0
	if cs.w == 0 and want == 0 then
		return
	end
	if cs.w == 0 then
		cs.baseFov = camera.FieldOfView
		cs.look, cs.y, cs.vy = nil, nil, 0
		cs.yaw, cs.dip = 0, 0
		cs.fo, cs.fv, cs.rum, cs.jolt, cs.fast = 0, 0, 0, 0, false
	end
	cs.w += (want - cs.w) * math.min(1, dt * 3)
	if want == 0 and cs.w < 0.01 then
		cs.w = 0
		if cs.baseFov then
			camera.FieldOfView = cs.baseFov
		end
		return
	end
	local reach = M.reach
	local hold = seat and fp and tiller and reach and os.clock() - reach.t < 0.25
	cs.lw = (cs.lw or 0) + ((hold and 1 or 0) - (cs.lw or 0)) * math.min(1, dt * 6)
	if hold then
		limitDown(camera, { { gripOf(tiller, post), reach } }, dt, cs, ease(math.clamp(cs.lw, 0, 1)))
	else
		cs.lim = nil
	end
	local k = ease(math.clamp(cs.w, 0, 1))
	local cam = camera.CFrame
	local rot = CFrame.identity
	if seat then
		-- (the raft's tilt: part of the turn from level to the deck's up)
		local up = seat.CFrame.UpVector
		local r = shortest(cam:VectorToObjectSpace(Vector3.yAxis), cam:VectorToObjectSpace(up))
		local axis, angle = r:ToAxisAngle()
		rot = CFrame.fromAxisAngle(axis, angle * M.TILT * k)
		-- (into a turn: the raft's heading turning, smoothed)
		local look = seat.CFrame.LookVector * Vector3.new(1, 0, 1)
		if cs.look and look.Magnitude > 1e-3 and dt > 0 then
			local yawRate = math.atan2(cs.look:Cross(look.Unit).Y, cs.look:Dot(look.Unit)) / dt
			cs.yaw += (yawRate - cs.yaw) * math.min(1, dt * 3)
		end
		cs.look = look.Magnitude > 1e-3 and look.Unit or cs.look
		rot = rot * CFrame.Angles(0, 0, math.clamp(cs.yaw * 0.35, -M.LEAN, M.LEAN) * k)
		-- (the swell: a tiny dip as the deck comes up under you, a lift as it drops)
		local y = seat.Position.Y
		if cs.y and dt > 0 then
			local vy = (y - cs.y) / dt
			local acc = (vy - cs.vy) / dt
			cs.vy = vy
			cs.dip += (math.clamp(-acc * 0.004, -M.BOUNCE, M.BOUNCE) - cs.dip) * math.min(1, dt * 6)
		end
		cs.y = y
		-- (high speed: see FAST)
		local speed = math.abs(raft:GetAttribute("BoatSpeed") or 0)
		local forward = (seat:IsA("VehicleSeat") and seat.Throttle > 0)
			or UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up)
		local fast = forward and speed > (cs.fast and M.FAST_OFF or M.FAST)
		if fast and not cs.fast and cs.fo < 3 then
			cs.fv += M.KICK
			cs.jolt = 1
		end
		cs.fast = fast
		cs.rot = rot
	else
		-- (got up: what was left of the tilt and lean eased away, not dropped at once)
		rot = (cs.rot or CFrame.identity):Lerp(CFrame.identity, math.min(1, dt * 4))
		cs.rot = rot
		cs.fast = false
	end
	-- (the kick: a spring on the extra view width, so it overshoots a little and settles)
	local h = math.min(dt, 1 / 30)
	-- (going back: damped right through, no dip past normal)
	cs.fv += (((cs.fast and M.FOV_FAST or 0) - cs.fo) * 60 - cs.fv * (cs.fast and 9 or 16)) * h
	cs.fo += cs.fv * h
	camera.FieldOfView = cs.baseFov + cs.fo * k
	cs.rum += ((cs.fast and 1 or 0) - cs.rum) * math.min(1, dt * (cs.fast and 4 or 2))
	cs.jolt -= cs.jolt * math.min(1, dt * 5)
	local t = os.clock() * 20
	local a = M.RUMBLE * cs.rum * k * 2
	local shake = CFrame.Angles(math.noise(t, 1.3) * a + M.PUSH * cs.jolt * k, math.noise(2.1, t) * a, math.noise(t, t + 5) * a * 0.7)
	cs.applied = CFrame.new(0, cs.dip * k, 0) * rot * shake
	camera.CFrame = cam * cs.applied
end
-- (after Roblox's camera and FirstPersonBody's lean, before ToolViewModel puts the arms on the eye at + 3)
RunService:BindToRenderStep("HelmFeelCamera", Enum.RenderPriority.Camera.Value + 2, M.cameraStep)

return M
