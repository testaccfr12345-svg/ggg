-- THE HIT: no part of a person goes through another one (ReplicatedStorage.BodyFit, client). The last thing before the joints are set, for everybody: PeopleAnim, SoldierAnim, Film.
--   BodyFit.fit(neck, rs, ls, s) -> neck, rs, ls      places of head and arms seen from the chest, s = size of the man (1)
--   BodyFit.world(pose)                               the same for six blocks in the world { torso, head, right arm, left arm, right leg, left leg }
-- An arm lies a hair beside the chest: two faces in one plane flicker ("the armpit is glitched"). A head that looks down slides forward and up on the edge of the chest,
-- as a chin does. A hand in front of the belly stays in front of it.
local BodyFit = {}
local GAP = 0.035 -- arm to chest
local SIDE, HIGH, DEEP = 1.03, 1.04, 0.6 -- half of the chest with its clothes
local HEAD = 0.56
local MOST = 0.55 -- so far an arm gives way
local ALONG = { -0.62, -0.3, 0, 0.3, 0.62 }
local DOWN = { 0.45, 0.05, -0.35, -0.75, -1.02 }

local function head(cf, s)
	local r, p = cf.Rotation, cf.Position / s
	local deep = 0
	for _, z in ALONG do
		for x = -1, 1, 2 do
			local q = p + r * Vector3.new(x * HEAD, -HEAD, z * HEAD)
			if math.abs(q.Z) < DEEP and math.abs(q.X) < SIDE and q.Y < 1 then
				deep = math.max(deep, 1 - q.Y)
			end
		end
	end
	if deep < 0.01 then
		return cf
	end
	local down = math.max(0, -r.LookVector.Y)
	local up = math.min(deep * 0.86, 0.3)
	return r + (p + Vector3.new(0, up, -down * 0.16)) * s
end
local function arm(cf, s, side) -- side 1 = right
	local r, p = cf.Rotation, cf.Position / s + Vector3.new(side * GAP, 0, 0)
	local out, front = 0, 0 -- how far to the side, how far to the front (or back) it has to go until nothing is inside
	local hand = p + r * Vector3.new(0, -0.9, 0)
	local way = (hand.Z < 0.12 or r.UpVector.Z > 0) and -1 or 1
	for _, y in DOWN do
		for x = -1, 1 do
			for z = -1, 1 do
				local q = p + r * Vector3.new(x * 0.5, y, z * 0.5)
				if math.abs(q.X) < SIDE and math.abs(q.Y) < HIGH and math.abs(q.Z) < DEEP then
					out = math.max(out, SIDE - q.X * side)
					front = math.max(front, DEEP - q.Z * way)
				end
			end
		end
	end
	if out > 0.005 then
		if out <= front or way > 0 and front > MOST then
			p += Vector3.new(side * math.min(out, MOST), 0, 0)
		else
			p += Vector3.new(0, 0, way * math.min(front, MOST))
		end
	end
	return r + p * s
end
function BodyFit.fit(neck, rs, ls, s)
	s = s or 1
	return head(neck, s), arm(rs, s, 1), arm(ls, s, -1)
end
function BodyFit.world(pose)
	local t = pose[1]
	local inv = t:Inverse()
	local n, r, l = BodyFit.fit(inv * pose[2], inv * pose[3], inv * pose[4], 1)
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
	local turn = math.min(math.abs(angle) * k, fast * dt)
	local cf = angle ~= 0 and was.Rotation * CFrame.fromAxisAngle(axis, angle < 0 and -turn or turn) or was.Rotation
	local step = goal.Position - was.Position
	local far = math.min(step.Magnitude * k, fast * 0.6 * dt)
	local now = cf + was.Position + (step.Magnitude > 1e-5 and step.Unit * far or Vector3.zero)
	memory[name] = now
	return now
end
return BodyFit
