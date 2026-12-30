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
-- He gets out of the car (S04). The recording was a statue that slid down in front of the door (owner, 30 Dec 2026: "catch every slightest bug"). Head first out of the dark, one boot on the street, the other, then he stands up and turns
local OUT = { -- second, middle of the chest, how far he bends forward, how far he has turned to the shop
	{ 1.72, V(1.75, 2.30, 10.1), 38, 0 },
	{ 1.98, V(1.75, 2.28, 9.35), 44, 0 },
	{ 2.28, V(1.78, 2.42, 8.25), 48, 6 },
	{ 2.60, V(1.82, 2.74, 7.45), 32, 26 },
	{ 2.92, V(1.83, 3.08, 7.16), 6, 52 },
	{ 3.12, V(1.83, 3.04, 7.16), 0, 60 },
}
local function getsOut(t, pose, last) -- last = how he stands at the end
	if t < OUT[1][1] then
		return false
	end
	local i = 1
	while i < #OUT - 1 and t > OUT[i + 1][1] do
		i += 1
	end
	local a, b, n = OUT[i], OUT[i + 1], OUT[math.min(i + 2, #OUT)]
	local m = OUT[math.max(i - 1, 1)]
	local q = math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1)
	local function through(k) -- one curve through all of them, no stop in between
		local p0, p1, p2, p3 = m[k], a[k], b[k], n[k]
		return (p1 * 2 + (p2 - p0) * q + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * (q * q) + (p1 * 3 - p0 - p2 * 3 + p3) * (q * q * q)) * 0.5
	end
	local chest = CFrame.new(through(2)) * CFrame.Angles(0, rad(through(4)), 0) * CFrame.Angles(-rad(through(3)), 0, 0)
	local whole = soft(t, 2.75, 3.15)
	local torso = chest:Lerp(last[1], whole)
	local bend = rad(through(3))
	local free = 1 - soft(t, 2.45, 3.05)
	local function limb(k, side, turn)
		return (torso * CFrame.new(1.5 * side, 0.5, 0) * CFrame.Angles(turn, 0, rad(6 * side) * free) * CFrame.new(0, -0.5, 0)):Lerp(torso * last[1]:ToObjectSpace(last[k]), whole)
	end
	local head = torso * CFrame.new(0, 1, 0) * CFrame.Angles(math.min(bend * 0.5, 0.24), 0, 0) * CFrame.new(0, 0.5, 0)
	local r, l = limb(3, 1, bend + 0.5 * free), limb(4, -1, bend + 0.15 * free) -- they hang, the right one reaches for the frame
	local function leg(k, side, from, till) -- a boot goes over the sill to its place on the street and stays there. The leg ends in the hip
		local down = soft(t, from, till)
		local foot = last[k] * V(0, -1, 0)
		local inside = V(1.75 + 0.5 * side, 1.0, 8.6)
		local at = inside:Lerp(foot, down) + V(0, 0.55 * math.sin(down * math.pi), 0)
		local hip = torso * V(0.5 * side, -1, 0)
		local up = hip - at
		up = up.Magnitude > 0.3 and up.Unit or Vector3.yAxis
		local look = torso.LookVector
		local right = look:Cross(up)
		right = right.Magnitude > 0.05 and right.Unit or torso.RightVector
		return CFrame.fromMatrix(at + up, right, up):Lerp(last[k], whole)
	end
	pose[5], pose[6] = leg(5, 1, 1.85, 2.2), leg(6, -1, 2.15, 2.5)
	pose[1], pose[2], pose[3], pose[4] = torso, head:Lerp(last[2], whole), r, l
	return true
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
local GONE = CF(0, -400, 0)
local function seat(pose, car, x, z, low) -- he sits in the car: through the dark glass one sees head and shoulders. Arms and legs of a block man do not fit through a car door, they are put away
	local c = car * CF(x, 1.95 - low, z) * A(rad(7), 0, 0)
	pose[1], pose[2] = c, c * CF(0, 1.5, 0) * A(rad(-7), 0, 0)
	for i = 3, 6 do
		pose[i] = GONE
	end
end

-- ===== the car: where it is at which second. Cars and the men inside read the same numbers
local NOSE = A(0, rad(90), 0) -- it looks to -x
local function stop4(t) -- S04: it rolls up and stops
	return 11 - 11.5 * (1 - (1 - math.clamp((t + 0.4) / 1.5, 0, 1)) ^ 2.2)
end
local function drive(t) -- DRIVE: away from the door, down from the pavement and along the street -> place, way it has made
	local function at(s)
		local z = 10.2 + 9.4 * soft(s, 0.5, 17)
		return V(-0.5 - s, -0.6 * soft(z, 13.4, 17.2), z)
	end
	local s = 2.0 * math.max(0, t - 0.25) ^ 2
	local p = at(s)
	local d = at(s + 1.5) - at(s - 1.5)
	return CFrame.lookAt(p, p + V(d.X, d.Y * 0.8, d.Z)), s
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
local END = {}
local function gotOut(acting) -- how he stands when he is out of the car: the end of S04
	if not END[1] then
		local track = acting.S04.vargo
		Core.pose(track, (track.first + #track.frames - 1) / 30, END)
	end
	return END
end
local function getsIn(t, pose, _, acting) -- S15: he walks to the open door, turns around, ducks and lets himself down into the car, backwards as one gets into a car
	local out = gotOut(acting)
	if t < 1.95 then
		Core.pose(acting.S15.vargo, math.min(t, 1.45), pose)
		local k = soft(t, 1.25, 1.95)
		for i = 1, 6 do
			pose[i] = pose[i]:Lerp(out[i], k)
		end
		return true
	end
	local back = 3.12 - (t - 1.95) * 1.2
	if back > OUT[1][1] then
		return getsOut(back, pose, out)
	end
	seat(pose, CF(-0.5, 0, 10.2) * NOSE, 1.0, 2.2, 0.35)
	return true
end

return {
	stop4 = stop4, drive = drive, HOLD = 78, -- HOLD = how far the car door is open
	pose = {
		S04 = {
			vargo = function(t, pose, last)
				local u = 1.72 + (t - 1.55) / 1.12
				if u >= OUT[1][1] then
					return getsOut(math.min(u, 3.2), pose, last)
				end
				seat(pose, CF(stop4(t), 0, 10.2) * NOSE, 1.0, 2.2, 0.35)
				return true
			end,
			driver = function(t, pose)
				seat(pose, CF(stop4(t), 0, 10.2) * NOSE, -1.05, -0.75, 0.15)
				return true
			end,
		},
		S15 = { vargo = getsIn },
		DRIVE = {
			vargo = function(t, pose)
				seat(pose, drive(t), 1.0, 2.2, 0.35)
				return true
			end,
			driver = function(t, pose)
				seat(pose, drive(t), -1.05, -0.75, 0.15)
				return true
			end,
		},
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
			driver = function(t, pose) -- holds the car door, shuts it behind him
				put(pose, V(-1.45, 0, 6.0), -90)
				alive(pose, t, 4)
				local a = rad(78 * (1 - soft(t, 3.2, 3.5)))
				aim(pose, 4, V(0.16 + 2.2 * math.cos(a), 3.3, 7.7 - 2.2 * sin(a)), 1 - soft(t, 3.45, 3.8))
				look(pose, -20)
			end,
		},
	},
	cams = {
		S03 = { -- from higher up: his arm no longer hides his face
			{ 0, V(-0.9, 5.95, -11.3), V(1.0, 3.95, -8.3), 37 },
			{ 2.7, V(-0.85, 5.9, -11.2), V(1.03, 3.98, -8.3), 36 },
			{ 4.4, V(-0.8, 5.6, -11.1), V(1.02, 4.2, -8.1), 35 },
		},
		S04 = { -- first the wheels, then his boots, then up to his face (he came out through roof, door and wheel in one second)
			{ 0, V(-0.75, 0.9, -7.378), V(-0.528, 1.5, 4), 19 },
			{ 1.2, V(-0.75, 0.9, -7.3), V(-0.45, 1.5, 4), 19 }, -- then down to the sill of the door: a boot comes out, the other, he stands up
			{ 1.7, V(-0.75, 1.0, -7.2), V(0.95, 0.95, 4), 8.5 },
			{ 2.65, V(-0.75, 1.1, -7.2), V(1.0, 1.05, 4), 8.5 },
			{ 3.45, V(-0.75, 1.9, -7.2), V(0.85, 3.3, 4), 19 },
			{ 4.6, V(-0.75, 1.9, -7.2), V(0.85, 3.35, 4), 19 },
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
			{ 0, V(-0.3, 4.9, -7.6), V(0.7, 2.9, 8), 33 },
			{ 4.4, V(-0.2, 4.8, -7.0), V(0.9, 2.7, 8), 30 },
		},
		S14 = {
			{ 0, V(-4.4, 4.7, -18.5), V(-4.6, 4.45, -3.2), 18 },
			{ 1.5, V(-4.4, 4.7, -18.5), V(-4.6, 4.5, -3.2), 18 },
			{ 5.5, V(-4.4, 4.7, -18.3), V(-4.8, 4.6, -3.2), 14 },
		},
	},
	arms = { S06 = { "heavy" }, S12 = { "heavy" }, S15 = { "heavy" } },
}
