-- THE HIT: no part of a person goes through another one (ReplicatedStorage.BodyFit, client). The last thing before the joints are set, for everybody: PeopleAnim, SoldierAnim, Film.
--   BodyFit.fit(neck, rs, ls, s, mem, dt, two) -> neck, rs, ls      places of head and arms seen from the chest, s = size of the man (1). mem, dt = the pushes come and go softly. two = both hands are at one gun: they move together
--   BodyFit.world(pose, mem, dt)                               the same for six blocks in the world { torso, head, right arm, left arm, right leg, left leg }
-- How: every pair (arm and chest, arm and head, arm and arm) is two boxes. The shortest way out of each other is looked for (separating axes) and the arm goes that way: it turns around its shoulder,
-- and where that is not enough the shoulder gives way a little, as it does on a man. An arm lies a hair beside the chest: two faces in one plane flicker ("the armpit is glitched").
local BodyFit = {}
local V3 = Vector3.new
local abs, min, max = math.abs, math.min, math.max
local GAP = 0.004 -- arm to chest. The clothes end at the same planes as the blocks since 30 Dec 2026 (people/kit/round.py), so no wide slit is needed any more
local ARM, CHEST, SKULL = V3(0.5, 1, 0.5), V3(1.0, 1.0, 0.53), V3(0.53, 0.50, 0.53) -- half sizes, the clothes with it

local function way(ap, ax, ay, az, ah, bp, bx, by, bz, bh) -- shortest way for box a out of box b: direction, depth (nil = they do not touch)
	local d = ap - bp
	if d.Magnitude > 2.4 then
		return nil
	end
	local best, dir = 9, nil
	local function try(v, worth)
		local m = v.Magnitude
		if m < 0.08 then
			return true
		end
		v /= m
		local on = d:Dot(v)
		local deep = abs(ax:Dot(v)) * ah.X + abs(ay:Dot(v)) * ah.Y + abs(az:Dot(v)) * ah.Z + abs(bx:Dot(v)) * bh.X + abs(by:Dot(v)) * bh.Y + abs(bz:Dot(v)) * bh.Z - abs(on)
		if deep <= 0 then
			return false
		end
		if deep * worth < best then
			best, dir = deep * worth, (on < 0 and -v or v) * deep
		end
		return true
	end
	if not (try(bx, 1) and try(bz, 1) and try(by, 1.6) and try(ax, 1.05) and try(ay, 1.05) and try(az, 1.05)) then
		return nil
	end
	for _, a in { ax, ay, az } do
		if not (try(a:Cross(bx), 1.1) and try(a:Cross(by), 1.1) and try(a:Cross(bz), 1.1)) then
			return nil
		end
	end
	return dir
end
local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis

-- The head never leaves the neck (user, 2026-12-30: "remove how the head goes up, its just horrible"). It turns as far as it wants and nods only a little: so its chin needs no room
local NOD, BACK, TIP = -0.27, 0.24, 0.20
local function head(cf, s)
	local nod, turn, tip = cf:ToEulerAnglesYXZ()
	local r = CFrame.fromEulerAnglesYXZ(math.clamp(nod, NOD, BACK), math.clamp(turn, -1.4, 1.4), math.clamp(tip, -TIP, TIP))
	return r + (V3(0, 1, 0) + r.UpVector * 0.5) * s
end
BodyFit.head = head
local function push(cf, side, by) -- an arm (size 1) goes that way: around its shoulder as far as it can
	local r, p = cf.Rotation, cf.Position
	local from = V3(1.5 * side, 0.5, 0)
	-- where on the arm it is pressed: the end or edge that lies deepest
	local n = -by.Unit
	local ax, ay, az = r.RightVector, r.UpVector, -r.LookVector
	local at = p + ax * (ax:Dot(n) > 0 and 0.4 or -0.4) + ay * math.clamp(ay:Dot(n) * 6, -1, 1) * 0.9 + az * (az:Dot(n) > 0 and 0.4 or -0.4)
	local lever = at - from
	local long = lever.Magnitude
	local turn = lever:Cross(by)
	local share = math.clamp((long - 0.4) / 0.9, 0, 1) * 0.75
	if share > 0 and turn.Magnitude > 1e-4 then
		local spin = CFrame.fromAxisAngle(turn.Unit, min(turn.Magnitude / (long * long) * share, 0.35))
		p = from + spin * (p - from)
		r = spin * r
	end
	return r + p + by * (1 - share)
end
local function near(cf, home) -- the shoulder does not come off
	local off = cf.Position - home.Position
	local m = off.Magnitude
	return m > 1.1 and cf - off * (1 - 1.1 / m) or cf
end
function BodyFit.fit(neck, rs, ls, s, mem, dt, two)
	s = s or 1
	neck = head(neck, s)
	local hn = neck.Rotation + neck.Position / s
	local hx, hy, hz = hn.RightVector, hn.UpVector, -hn.LookVector
	local R = rs.Rotation + rs.Position / s + V3(GAP, 0, 0)
	local L = ls.Rotation + ls.Position / s - V3(GAP, 0, 0)
	local R0, L0 = R, L
	if mem and dt and mem.pushR and mem.pushL then -- he starts from the way out he already has: with two ways equally long the arm hopped between them in every picture (Beto's phone, 31 Dec 2026)
		local k = 1 - math.exp(-8 * dt)
		R, L = R0 * mem.pushR:Lerp(CFrame.identity, k), L0 * mem.pushL:Lerp(CFrame.identity, k)
	end
	local function out(cf, side)
		local v = way(cf.Position, cf.RightVector, cf.UpVector, -cf.LookVector, ARM, Vector3.zero, X, Y, Z, CHEST)
		if v then
			cf = push(cf, side, v)
		end
		v = way(cf.Position, cf.RightVector, cf.UpVector, -cf.LookVector, ARM, hn.Position, hx, hy, hz, SKULL)
		if v then
			cf = push(cf, side, v)
		end
		return cf, v
	end
	for _ = 1, two and 6 or 4 do
		local r, l
		if two then -- one gun: both go the way of the one that has to go further
			local a = way(R.Position, R.RightVector, R.UpVector, -R.LookVector, ARM, Vector3.zero, X, Y, Z, CHEST) or Vector3.zero
			local b = way(L.Position, L.RightVector, L.UpVector, -L.LookVector, ARM, Vector3.zero, X, Y, Z, CHEST) or Vector3.zero
			local most = max(a.Magnitude, b.Magnitude)
			if most < 0.01 then
				break
			end
			R += V3(max(a.X, 0) * 0.35, 0, 0) -- the shoulders a little apart, the rest: the whole gun further away from the chest
			L += V3(min(b.X, 0) * 0.35, 0, 0)
			local by = V3(0, 0, -max(-a.Z, -b.Z, most * 0.4))
			R, L = R + by, L + by
		else
			r, l = out(R, 1), out(L, -1)
			local still = r == R and l == L
			R, L = r, l
			local v = way(R.Position, R.RightVector, R.UpVector, -R.LookVector, ARM, L.Position, L.RightVector, L.UpVector, -L.LookVector, ARM)
			if v then
				R, L = push(R, 1, v * 0.5), push(L, -1, v * -0.5)
			elseif still then
				break
			end
		end
	end
	R, L = near(R, R0), near(L, L0)
	if mem and dt then -- a push grows and fades within a tenth of a second: nothing jumps
		local k = 1 - math.exp(-22 * dt)
		local a, b = R0:ToObjectSpace(R), L0:ToObjectSpace(L)
		a, b = mem.pushR and mem.pushR:Lerp(a, k) or a, mem.pushL and mem.pushL:Lerp(b, k) or b
		mem.pushR, mem.pushL = a, b
		R, L = R0 * a, L0 * b
	end
	return neck, R.Rotation + R.Position * s, L.Rotation + L.Position * s
end
function BodyFit.world(pose, mem, dt) -- without memory an arm that touches the chest hops between two ways out (the shaking of the opening film, 30 Dec 2026): whoever plays, gives one
	local t = pose[1]
	local inv = t:Inverse()
	local n, r, l = BodyFit.fit(inv * pose[2], inv * pose[3], inv * pose[4], 1, mem, dt)
	pose[2], pose[3], pose[4] = t * n, t * r, t * l
end
-- BodyFit.calm(memory, name, goal, dt, fast) -> CFrame: a joint of a living man has weight. It starts and stops softly and never jumps from one pose into the next in one picture.
--   fast = radians a second it can do at most (an arm in a hurry 11, a calm one 7)
function BodyFit.calm(memory, name, goal, dt, fast)
	local was = memory[name]
	if not was or dt <= 0 or dt > 0.25 then
		memory[name] = goal
		return goal
	end
	local axis, angle = was:ToObjectSpace(goal):ToAxisAngle()
	local k = 1 - math.exp(-20 * dt)
	local turn = min(abs(angle) * k, fast * dt)
	local cf = angle ~= 0 and was.Rotation * CFrame.fromAxisAngle(axis, angle < 0 and -turn or turn) or was.Rotation
	local step = goal.Position - was.Position
	local far = min(step.Magnitude * k, fast * 0.6 * dt)
	local now = cf + was.Position + (step.Magnitude > 1e-5 and step.Unit * far or Vector3.zero)
	memory[name] = now
	return now
end
return BodyFit
