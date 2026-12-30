-- THE HIT: corrections of the film LIGHT made by hand (ReplicatedStorage.ShotFix, Film puts them over Shots and the acting, which are made by film/lab). Owner, 29 Dec 2026: "check it frame by frame and fix every bug".
--   cams[shot] = keys like in Shots · pose[shot][who] = function(second, six blocks, how he stands at the end) -> is he there · arms[shot] = { who } both his arms hang, he does not reach through his own head
local V = Vector3.new
local CF, A = CFrame.new, CFrame.Angles
local rad, sin = math.rad, math.sin
local Core = require(script.Parent:WaitForChild("CutCore"))
local function soft(t, a, b)
	local q = math.clamp((t - a) / (b - a), 0, 1)
	return q * q * (3 - 2 * q)
end
-- ===== small pieces for a pose (six blocks: chest, head, right arm, left arm, right leg, left leg)
local function top(pose, turn) -- everything over the belt turns around the belt
	local hip = pose[1] * CF(0, -1, 0)
	local r = hip * turn * hip:Inverse()
	for i = 1, 4 do
		pose[i] = r * pose[i]
	end
end
local function look(pose, yaw, nod) -- his head, degrees
	local rel = pose[1]:ToObjectSpace(pose[2])
	pose[2] = pose[1] * CF(0, 1, 0) * A(rad(nod or 0), rad(yaw), 0) * CF(0, -1, 0) * rel
end
local function aim(pose, i, target, k) -- an arm turns around its shoulder until the hand points there, k = how much of it
	local sh = pose[1] * V(i == 3 and 1.5 or -1.5, 0.5, 0)
	local now, want = (pose[i] * V(0, -1, 0) - sh).Unit, (target - sh).Unit
	local axis = now:Cross(want)
	if axis.Magnitude > 1e-4 then
		pose[i] = CF(sh) * CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(now:Dot(want), -1, 1)) * (k or 1)) * CF(-sh) * pose[i]
	end
end
local function alive(pose, t, seed, much) -- nobody is a statue: he breathes, his weight goes from one leg to the other, his head is never quite still
	local s = seed * 2.3
	much = much or 1
	top(pose, A(rad(0.9 * much * sin(t * 1.9 + s)), rad(1.2 * much * sin(t * 0.7 + s * 2)), rad(1.3 * much * sin(t * 0.95 + s * 1.4))))
	look(pose, 2.5 * much * sin(t * 0.6 + s * 3), 1.2 * much * sin(t * 1.1 + s))
end
local function shift(pose, by)
	for i = 1, 6 do
		pose[i] += by
	end
end
local function walk(pose, far, k, beat) -- steps: far = way he has made, k = 0 stands .. 1 walks
	local flat = CFrame.lookAt(Vector3.zero, (pose[1].LookVector * V(1, 0, 1)).Unit)
	shift(pose, flat.LookVector * far + V(0, -0.05 * k * (1 - math.cos(far * 3.7 + beat * 2)) / 2, 0))
	local swing = sin(far * 1.85 + beat) * 0.42 * k
	for i, side in { [5] = 1, [6] = -1 } do
		local hip = pose[i] * V(0, 1, 0)
		pose[i] = CF(hip) * CFrame.fromAxisAngle(flat.RightVector, swing * side) * CF(-hip) * pose[i]
	end
	for i, side in { [3] = 1, [4] = -1 } do
		local sh = pose[1] * V(1.5 * side, 0.5, 0)
		pose[i] = CF(sh) * CFrame.fromAxisAngle(flat.RightVector, -swing * side * 0.6) * CF(-sh) * pose[i]
	end
end
local function put(pose, at, yaw) -- the same pose at another place, yaw = where he looks now (degrees, 0 = to the shop's back wall)
	local flat = CF(pose[1].X, 0, pose[1].Z) * CFrame.lookAt(Vector3.zero, (pose[1].LookVector * V(1, 0, 1)).Unit)
	local r = CF(at) * A(0, rad(yaw), 0) * flat:Inverse()
	for i = 1, 6 do
		pose[i] = r * pose[i]
	end
end
-- ===== men in the car. The car itself is animated in Blender (CutData3: ARR it comes, OUT he gets out, GO it leaves)
local box, zero, man0 = {}, {}, {}
local function rides(shot, clock) -- Vargo on the back seat, exactly as he sits when the door opens
	return function(t, pose, _, acting)
		local track = acting[shot].car
		if not (Core.pose(track, math.clamp(clock and clock(t) or t, 0, (#track.frames - 1) / 30), box) and Core.pose(acting.OUT.car, 0, zero) and Core.pose(acting.OUT.vargo, 0, man0)) then
			return false
		end
		local r = box[1] * zero[1]:Inverse()
		for i = 1, 6 do
			pose[i] = r * man0[i]
		end
		return true
	end
end
local function drives(shot, clock) -- the man at the wheel: both hands on it, his head goes with the bends
	return function(t, pose, _, acting)
		local track = acting[shot].car
		if not Core.pose(track, math.clamp(clock and clock(t) or t, 0, (#track.frames - 1) / 30), box) then
			return false
		end
		local c = box[1] * CF(-0.95, 3.0, -1.35) * A(rad(9), 0, 0)
		pose[1], pose[2] = c, c * CF(0, 1, 0) * A(rad(-8 + 1.5 * sin(t * 1.3)), rad(5 * sin(t * 0.7)), 0) * CF(0, 0.5, 0)
		for i, side in { [3] = 1, [4] = -1 } do
			pose[i] = c * CF(1.45 * side, 0.5, 0) * A(rad(66), 0, rad(-10 * side)) * CF(0, -0.5, 0)
		end
		for i, side in { [5] = 1, [6] = -1 } do
			pose[i] = c * CF(0.5 * side, -0.95, 0) * A(rad(78), 0, 0) * CF(0, -1, 0)
		end
		return true
	end
end
local function rolled(t) -- GO begins when the engine runs already
	return t + 0.3
end
local STOOD = 3.12 -- second of OUT in which he stands beside the open door
local function back(t) -- S15: from when on OUT runs backwards, second of the shot -> second of OUT
	return math.clamp(STOOD - math.max(0, t - 2.05) * 1.18, 0, STOOD)
end
local function driver(where) -- the man with the sunglasses waits beside the car as long as they are in the shop
	return function(t, pose)
		if where then
			put(pose, where, 0)
		end
		alive(pose, t, 4)
		look(pose, 24 * sin(t * 0.55 + 1))
	end
end
local DOORSTEP = V(3.4, 0, 6.2)
local stood, came, went = {}, {}, {}
local function getsIn(t, pose, _, acting) -- S15: he walks to the open door, turns around in three small steps, ducks and goes in backwards as he came out
	if t >= 2.05 then
		return Core.pose(acting.OUT.vargo, back(t), pose) ~= nil
	end
	Core.pose(acting.OUT.vargo, STOOD, stood)
	Core.pose(acting.S15.vargo, math.min(t, 1.42), pose)
	Core.pose(acting.S15.vargo, 1.42, came)
	shift(pose, V(stood[1].X - came[1].X, 0, stood[1].Z - came[1].Z - 0.0))
	local k = soft(t, 1.2, 2.05)
	if k > 0 then
		local a, b = pose[1].LookVector, stood[1].LookVector
		local from, to = math.atan2(-a.X, -a.Z), math.atan2(-b.X, -b.Z)
		local way = (to - from + math.pi) % (2 * math.pi) - math.pi
		local now = CF(pose[1].X, 0, pose[1].Z) * A(0, from, 0)
		local then_ = CF(stood[1].X, 0, stood[1].Z) * A(0, to, 0)
		local at = CF(now.Position:Lerp(then_.Position, k)) * A(0, from + way * k, 0)
		for i = 1, 6 do -- seen from himself he goes over into the other pose while he turns
			went[i] = at * now:ToObjectSpace(pose[i]):Lerp(then_:ToObjectSpace(stood[i]), k)
		end
		for i, side in { [5] = 1, [6] = -1 } do -- feet are lifted, one after the other
			went[i] += V(0, 0.16 * math.max(0, sin((k * 3 + (side == 1 and 0 or 1)) * math.pi)) * (k < 1 and 1 or 0), 0)
		end
		for i = 1, 6 do
			pose[i] = went[i]
		end
	end
	return true
end

return {
	back = back,
	pose = {
		ARR = { vargo = rides("ARR"), driver = drives("ARR") },
		OUT = { driver = drives("OUT") },
		S15 = { vargo = getsIn, driver = drives("OUT", back) },
		GO = { vargo = rides("GO", rolled), driver = drives("GO", rolled) },
	},
	after = { -- small changes of what was recorded: after[shot][who] = function(second, pose)
		S06 = { -- the three stood in each other's arms and did not move at all
			heavy = function(t, pose)
				shift(pose, V(-1.35, 0, 0.7))
				alive(pose, t, 1)
				look(pose, -22 * (soft(t, 0.9, 1.4) - soft(t, 2.0, 2.5)))
				walk(pose, 1.25 * math.max(0, t - 2.35) ^ 1.25, soft(t, 2.3, 2.7), 0.6)
			end,
			vargo = function(t, pose)
				alive(pose, t, 2)
				look(pose, 14 * (soft(t, 1.3, 1.8) - soft(t, 2.2, 2.6)), 5 * soft(t, 0.7, 1.1))
				walk(pose, 1.35 * math.max(0, t - 2.2) ^ 1.25, soft(t, 2.15, 2.5), 0)
			end,
			driver = function(t, pose)
				shift(pose, V(0.8, 0, 0))
				alive(pose, t, 3)
				look(pose, 38 * (soft(t, 0.3, 0.8) - 1.7 * soft(t, 1.5, 2.1)))
			end,
		},
		S12 = { vargo = function(t, pose) alive(pose, t, 2) end, marco = function(t, pose) alive(pose, t, 5) end, heavy = function(t, pose) alive(pose, t, 1) end, driver = driver(DOORSTEP) },
		S09 = { marco = function(t, pose) alive(pose, t, 5, 0.7) end, driver = driver(DOORSTEP) },
		S11 = { vargo = function(t, pose) alive(pose, t, 2, 0.8) end },
		GUN2 = { marco = function(t, pose) alive(pose, t, 5, 0.5) end, driver = driver(DOORSTEP) },
		S10 = { -- his hand holds the wrench and pushes the envelope over
			marco = function(t, pose)
				shift(pose, V(-0.15, 0, 0.6))
				top(pose, A(-0.04 - 0.34 * soft(t, 0.9, 2.1), 0, 0))
				aim(pose, 3, V(-2.9, 3.72, -4.6))
			end,
		},
		TAKE2 = { -- he holds the nut up before his eyes
			vargo = function(t, pose)
				aim(pose, 3, V(3.15, 3.15, -3.4), soft(t, -0.2, 0.7))
			end,
		},
		S15 = {
			heavy = function(_, pose) -- he goes out through the open door and not through the wall beside it
				shift(pose, V(2.7, 0, 0))
			end,
		},
	},
	cams = {
		S03 = { -- from higher up: his arm no longer hides his face
			{ 0, V(-0.9, 5.95, -11.3), V(1.0, 3.95, -8.3), 37 },
			{ 2.7, V(-0.85, 5.9, -11.2), V(1.03, 3.98, -8.3), 36 },
			{ 4.4, V(-0.8, 5.6, -11.1), V(1.02, 4.2, -8.1), 35 },
		},
		S07 = { -- the black door frame filled half of the picture
			{ 0, V(-4.7, 4.7, -19.5), V(-3.2, 4.1, -4), 27 },
			{ 4.6, V(-4.65, 4.7, -19.1), V(-3.2, 4.1, -4), 26 },
		},
		S12 = { -- the big man keeps his head, the lamp is not in his face
			{ 0, V(0.7, 8.1, -11.6), V(-3.0, 4.0, -4.6), 44 },
			{ 3.55, V(0.7, 8.05, -11.4), V(-2.9, 4.0, -4.6), 43 },
		},
		S10 = { -- the hand that holds the wrench is in the picture
			{ 0, V(-3.0, 8.3, -7.0), V(-2.7, 3.2, -4.85), 36 },
			{ 4, V(-3.2, 8.2, -6.9), V(-2.95, 3.2, -4.8), 34 },
		},
		S13 = { -- the nut lies over the talking strip, not behind it
			{ 0, V(-2.45, 3.95, -7.25), V(-0.98, 3.36, -6.22), 33 },
			{ 2.6, V(-2.42, 3.95, -7.22), V(-0.98, 3.4, -6.22), 32 },
		},
		S15 = { -- the cart does not hide the car any more
			{ 0, V(0.6, 4.7, -7.4), V(1.6, 2.7, 14), 30 },
			{ 2.4, V(0.8, 4.5, -5.6), V(1.6, 2.6, 15), 26 },
			{ 5.0, V(0.9, 4.4, -4.8), V(0.6, 2.6, 17), 26 },
		},
		S14 = {
			{ 0, V(-4.4, 4.7, -18.5), V(-4.6, 4.45, -3.2), 18 },
			{ 1.5, V(-4.4, 4.7, -18.5), V(-4.6, 4.5, -3.2), 18 },
			{ 5.5, V(-4.4, 4.7, -18.3), V(-4.8, 4.6, -3.2), 14 },
		},
	},
	arms = { S06 = { "heavy" }, S12 = { "heavy" }, S15 = { "heavy" } },
}
