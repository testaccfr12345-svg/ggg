--!native
--!optimize 2
-- THE HIT: the body of a man who fights with bare hands (ReplicatedStorage.FightBody, only on the client). Recorded boxers (FightClip) with layers on top: guard, steps, mood, blow, look, hits, breath, feet that stay where they stand.
-- Only maths and writing his six joints and his root. Who hits whom is decided in Duel.
--	local b = Body.new(model)			starts from the blocks as they are, whoever moved him before (0.25 s). nil = he has no six joints yet
--	b:step(dt, eye)						every frame. eye = what he looks at. b.w = his six blocks in the world (torso head ra la rl ll), b.pos b.yaw b.y = where he stands
--	b:go(point | nil, speed)  b:face(point)  b:style(name)  b:hands("open" | "high" | "low")
--	b:strike(name, stretch)				one of Rules.ATTACK, wind-up stretched. b:aim(eye, belly, gap, miss) every frame while it runs. b.landed = number of the blow that lands in this frame, else nil
--	b:cancel()  b:take(kind, dir, scale)  b:push(dir, way, tau)  b:blocked(left)  b:thrown(left)  b:stagger(seconds)  b:slam()  b:shut(seconds) (eyes)
--	b:fall(part, point, dir, power, vel)  b:rise()  b:rest() (he stays as he is now: sits against a wall)  b.mode = "fight" | "falls" | "lies" | "rises" | "held" (somebody gives the numbers himself: b:put(base, nums))
--	Body.rays = what stops him (Duel fills the list), Body.solid(from, way) -> hit
local RS = game:GetService("ReplicatedStorage")
local Clip = require(RS:WaitForChild("FightClip"))
local Keys = require(RS:WaitForChild("FistKeys"))
local Rules = require(RS:WaitForChild("FightRules"))
local Motion = require(RS:WaitForChild("GunMotion"))
local Fall = require(RS:WaitForChild("SoldierFall"))
local Fit = require(RS:WaitForChild("BodyFit"))
local Steps = require(RS:WaitForChild("Steps"))

local V3, CF, ZERO, FLAT = Vector3.new, CFrame.new, Vector3.zero, Vector3.new(1, 0, 1)
local sin, cos, exp, sqrt, min, max, rad, pi, clamp = math.sin, math.cos, math.exp, math.sqrt, math.min, math.max, math.rad, math.pi, math.clamp
local at, smooth = Motion.at, Motion.smooth
local WIDE = 29
local FR, FL, BR, BL, SR, SL = 10, 13, 16, 19, 22, 25 -- places in the 29 numbers (FightClip)
local BLOCKS = { torso = "Torso", head = "Head", ra = "Right Arm", la = "Left Arm", rl = "Right Leg", ll = "Left Leg" }
local JOINTS = { head = "Neck", ra = "Right Shoulder", la = "Left Shoulder", rl = "Right Hip", ll = "Left Hip" }

local Body = {}
Body.__index = Body

-- ===== the world around him =====
local rays = RaycastParams.new()
rays.FilterType, rays.IgnoreWater, rays.RespectCanCollide = Enum.RaycastFilterType.Exclude, true, true
pcall(function()
	rays.CollisionGroup = "Held" -- a wall that is only there for the player does not stop him
end)
Body.rays = rays
local BOX = V3(1.5, 3.4, 1.5)
local function wall(from, to) -- for SoldierFall
	local hit = workspace:Raycast(from, to - from, rays)
	if hit then
		return hit.Position, hit.Normal
	end
	return nil, nil
end
local function ground(x, y, z, deep)
	return workspace:Raycast(V3(x, y + 2.2, z), V3(0, -(2.2 + (deep or 2.4)), 0), rays)
end
function Body.solid(from, way) -- a body goes this way: what does it meet? from = his place on the ground
	return workspace:Blockcast(CF(from.X, from.Y + 2.6, from.Z), BOX, way, rays)
end

-- ===== how a blow runs through him =====
-- about 70 % is there in the first picture, the top after 45 ms, gone after half a second
local function kicker(fast, slow)
	local top = math.log(slow / fast) * fast * slow / (slow - fast)
	local whole = 1 / (exp(-top / slow) - exp(-top / fast))
	return function(t)
		return t > 0 and (exp(-t / slow) - exp(-t / fast)) * whole or 0
	end
end
local function set(k)
	return { head = kicker(0.018, 0.17 * k), chest = kicker(0.034, 0.24 * k), low = kicker(0.05, 0.28 * k), drop = kicker(0.05, 0.30 * k), open = kicker(0.05, 0.26 * k) }
end
local LIGHT, HEAVY = set(1), set(1.25)
local SLAM = { chest = kicker(0.02, 0.22), back = kicker(0.02, 0.10), nod = kicker(0.04, 0.30), low = kicker(0.05, 0.55), open = kicker(0.03, 0.30), drop = kicker(0.05, 0.50) }
local ARM, THROW = kicker(0.02, 0.13), kicker(0.03, 0.34)

-- his guard: one calm moment of a real boxer, and around it a small part of everything he does in five seconds. So the rhythm is a real one, but he does not dance
local KEEP = { 0, 0.35, 0, 0.22, 0.12, 0.2, 0, 0, 0, 0.3, 0.3, 0.3, 0.3, 0.3, 0.3 } -- hips, chest, head (he looks where he wants), fists
local calm, middle
local function guard(t, n)
	local I = Rules.IDLE
	local p = Clip.get(I.piece)
	if not calm then
		calm, middle = Clip.sample(p, I.calm, table.create(WIDE, 0)), table.create(WIDE, 0)
		for i = 0, 39 do
			Clip.sample(p, I.from + (I.to - I.from) * i / 39, n)
			for k = 1, WIDE do
				middle[k] += n[k] / 40
			end
		end
		calm[7], calm[8], calm[9] = 0, 0, 0
		for i, v in ipairs({ I.right, I.left }) do -- never two hands at the same height: the left one leads, the right one waits at the chin
			local h = i == 1 and FR or FL
			calm[h], calm[h + 1], calm[h + 2] = v.X, v.Y, v.Z
		end
	end
	local long = I.to - I.from
	local g = t % (2 * long)
	Clip.sample(p, I.from + (g < long and g or 2 * long - g), n)
	for k = 1, 15 do
		n[k] = calm[k] + (n[k] - middle[k]) * KEEP[k]
	end
	for k = 16, 21 do
		n[k] = calm[k]
	end
	n[1], n[3] = 0, 0
end

local COVER = { { V3(0.62, 2.08, -1.10), V3(-0.55, 2.16, -1.22) }, { V3(0.62, 1.02, -1.15), V3(-0.55, 0.92, -1.28) } } -- right, left, from his hips
-- ===== a new man =====
local HOME = { { 0.60, 0.45, -0.45 }, { -0.60, -0.45, 0.05 } } -- where his feet belong under him: right (behind), left (in front), how they are turned
function Body.new(model)
	local hrp, torso = model:FindFirstChild("HumanoidRootPart"), model:FindFirstChild("Torso")
	local parts, joints = { torso = torso }, { torso = hrp and hrp:FindFirstChild("RootJoint") }
	for k, n in pairs(BLOCKS) do
		parts[k] = model:FindFirstChild(n)
	end
	for k, n in pairs(JOINTS) do
		joints[k] = torso and torso:FindFirstChild(n)
	end
	for k in pairs(BLOCKS) do
		if not (parts[k] and joints[k]) then
			return nil
		end
	end
	local look = hrp.CFrame.LookVector
	local p = hrp.Position
	local size = model:GetScale() -- a big man: all numbers of the record are for size 1, only his places in the world are bigger
	local self = setmetatable({
		model = model, hrp = hrp, parts = parts, j = joints, size = size, mode = "fight", t = math.random() * 9,
		pos = V3(p.X, 0, p.Z), y = p.Y - 3 * size, yaw = math.atan2(-look.X, -look.Z), vel = ZERO, lead = ZERO, goal = nil, speed = 0, turn = 7, at = nil,
		n = table.create(WIDE, 0), a = table.create(WIDE, 0), out = {}, w = {}, c1 = {},
		guardT = math.random() * 3, pace = 1, stance = 1, sway = math.random() * 9,
		st = table.clone(Keys.STYLE.cold), goalStyle = Keys.STYLE.cold, handY = 0, handGoal = 0, coverK = 0,
		hits = {}, pushes = {}, foot = {}, dip = 0, sink = 0, room = ZERO, breath = 0, tired = 0, running = 0, stride = 0, lookK = 1, lookYaw = 0, lookPitch = 0,
	}, Body)
	local hit = ground(p.X, self.y, p.Z, 3)
	self.y = hit and hit.Position.Y or self.y
	self.back = { t = 0 }
	local base = self:base():Inverse()
	for k, part in pairs(parts) do
		self.w[k], self.back[k] = part.CFrame, base * part.CFrame
		self.c1[k] = joints[k].C1
	end
	for i, k in ipairs({ "rl", "ll" }) do -- his boots are where they are
		local sole = parts[k].CFrame * V3(0, -size, 0)
		self.foot[i] = { x = sole.X, z = sole.Z, y = 0, yaw = self.yaw + HOME[i][3], t = 1, T = 0.15, air = false }
	end
	return self
end
function Body:base()
	return CF(self.pos.X, self.y, self.pos.Z) * CFrame.Angles(0, self.yaw, 0)
end
function Body:ahead() -- the way he looks
	return V3(-sin(self.yaw), 0, -cos(self.yaw))
end

-- ===== orders =====
function Body:go(point, speed)
	self.goal, self.speed = point, speed or self.speed
end
function Body:face(point) -- his whole body turns to it, nil = to his eye point
	self.at = point
end
function Body:style(name)
	self.goalStyle = Keys.STYLE[name] or Keys.STYLE.cold
end
function Body:hands(where)
	self.handGoal = Rules.GUARD.hands[where] or 0
end
function Body:push(dir, way, tau)
	local d = dir * FLAT
	if d.Magnitude > 0.01 and way > 0 then
		table.insert(self.pushes, { dir = d.Unit, way = way, tau = tau or 0.13, t = 0 })
	end
end
-- kind = a line of FistKeys.TAKE, dir = the way of the blow in the world, scale = 1 clean, 0.25 into his guard
function Body:take(kind, dir, scale)
	local k = Keys.TAKE[kind]
	scale = scale or 1
	local front = clamp(-(dir * FLAT):Dot(self:ahead()) * 1.4, -1, 1) -- from behind his head and chest go the other way
	local v = 0.88 + 0.24 * math.random() -- never quite the same twice
	table.insert(self.hits, {
		t = 0, set = (kind == "heavy") and HEAVY or LIGHT, low = k.low * scale, drop = k.drop * scale, open = k.open * scale,
		head = V3(k.head.X * front, k.head.Y, k.head.Z) * (scale * v) + V3(0, 0, (math.random() - 0.5) * 6 * scale), chest = V3(k.chest.X * front, k.chest.Y, k.chest.Z) * (scale * v),
	})
end
function Body:blocked(left) -- my fist meets his guard: that forearm gives way
	self.arm = { t = 0, left = left, way = V3(0, -0.04, 0.24), set = ARM }
end
function Body:cover(head, seconds) -- he catches it: both fists in front of his face, or down before his belly
	self.covers, self.coverHead = seconds, head
end
function Body:thrown(left) -- parried: his arm flies aside and he stands open
	self.arm = { t = 0, left = left, way = V3(left and 0.95 or -0.95, -0.42, 0.25), set = THROW }
end
function Body:stagger(seconds)
	self.reel = { t = 0, len = seconds, side = math.random() < 0.5 and 1 or -1 }
end
function Body:slam()
	self.slammed = 0
end
function Body:shut(seconds)
	self.eyes = max(self.eyes or 0, seconds)
end

-- ===== his blows =====
local function fill(act, t, a) -- the numbers of the blow at the time t of the game
	local A, first = act.A, act.first
	if act.extra ~= 0 then -- only the wind-up is stretched, the last 0.2 s before it lands always run at real speed
		local cut = first - 0.2
		t = t < cut + act.extra and t * cut / (cut + act.extra) or t - act.extra
	end
	if A.piece then
		local m = A.map
		local i = 1
		while i < #m - 1 and t > m[i + 1][1] do
			i += 1
		end
		local p, q = m[i], m[i + 1]
		Clip.sample(act.piece, p[2] + (q[2] - p[2]) * clamp((t - p[1]) / (q[1] - p[1]), 0, 1), a)
		a[SR] -= a[1] -- soles as seen from under his hips
		a[SR + 2] -= a[3]
		a[SL] -= a[1]
		a[SL + 2] -= a[3]
	else
		local k = act.keys
		local h, c, n, f, b = at(k.hip, t), at(k.tor, t), at(k.head, t), at(k.fr, t), at(k.br, t).Unit
		a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9] = h.X, h.Y, h.Z, rad(c.X), rad(c.Y), rad(c.Z), rad(n.X), rad(n.Y), rad(n.Z)
		a[FR], a[FR + 1], a[FR + 2], a[FL], a[FL + 1], a[FL + 2] = f.X, f.Y, f.Z, -f.X, f.Y + 0.05, f.Z
		a[BR], a[BR + 1], a[BR + 2], a[BL], a[BL + 1], a[BL + 2] = b.X, b.Y, b.Z, -b.X, b.Y, b.Z
		a[SR], a[SR + 1], a[SR + 2], a[SL], a[SL + 1], a[SL + 2], a[28], a[29] = HOME[1][1], 0, HOME[1][2], HOME[2][1], 0, HOME[2][2], HOME[1][3], HOME[2][3]
	end
	return a
end
local tmp = table.create(WIDE, 0)
local SINK, BEND = 0.35, 0.26 -- you are low: per stud that your eye is under his shoulder his hips go down and his chest leans over
-- how far he has to come for it at most, studs per second, when he starts from here now
function Body:strike(name, stretch)
	local A = Rules.ATTACK[name]
	local first = A.hits[1][1]
	local act = { A = A, name = name, t = 0, i = 1, into = max(0.14, first * 0.28), first = first, extra = first * ((stretch or 1) - 1), T = {}, c = {}, go = {}, start = self.pos, from = 0, piece = A.piece and Clip.get(A.piece), keys = A.keys and Keys.HIS[A.keys] }
	for i, h in ipairs(A.hits) do
		act.T[i] = h[1] + act.extra
	end
	for i, h in ipairs(A.hits) do
		fill(act, act.T[i], tmp)
		local o, side = h[4] == "l" and FL or FR, h[4] == "l" and -1 or 1
		local chest = CFrame.fromOrientation(tmp[4], tmp[5], tmp[6]) * CF(0, 1, 0)
		local from = chest * V3(1.5 * side, 0.52, 0) -- his shoulder then, from his hips
		act.c[i] = { x = tmp[1], z = tmp[3], from = from, bend = tmp[4], turn = tmp[5], roll = tmp[6], x15 = 1.5 * side, long = clamp((V3(tmp[o], tmp[o + 1], tmp[o + 2]) - from).Magnitude, h[3] == "wide" and 1.7 or 1.9, 2.0), hip = tmp[2], side = act.keys and 0 or side * Rules.CONTACT.side }
	end
	act.points = {}
	act.over = A.length and A.length + act.extra or A.map[#A.map][1] + act.extra
	fill(act, 0, tmp)
	act.x0, act.z0 = tmp[1], tmp[3]
	if self.act then -- the last one is not over yet: from there
		self:blend(0.14)
	end
	self.act = act
	return act
end
-- where the blow goes. point = my eye, belly = it goes there, gap = how far in front of the eye his fist stops, commit = seconds before the contact from which on he can not change it any more
function Body:aim(point, gap, down, commit, commitHigh)
	local act = self.act
	if not act then
		return
	end
	local left = act.T[act.i] - act.t
	if not act.eye or left > commit then
		act.eye = V3(point.X, left > (commitHigh or commit) and point.Y or act.eye and act.eye.Y or point.Y, point.Z)
	end
	act.gap, act.down = gap, down
end
function Body:cancel()
	if self.act then
		self.act.over = min(self.act.over, self.act.t) -- from here back into the guard
		self.act.off = true
	end
end
function Body:striking() -- the blow that is on its way: name, seconds until it lands, its number
	local act = self.act
	if act and not act.off and act.t < act.T[#act.T] then
		return act.name, act.T[act.i] - act.t, act.i
	end
	return nil
end

-- ===== the way =====
function Body:move(d) -- as far as the world lets him go
	local far = d.Magnitude
	if far < 1e-4 then
		return nil
	end
	local here = CF(self.pos.X, self.y + 2.6, self.pos.Z)
	local dir = d / far
	local hit = workspace:Blockcast(here, BOX, dir * (far + 0.06), rays)
	local room = hit and hit.Distance - 0.06
	if not hit then -- (a cast does not see what he touches already: his middle never comes nearer to a wall than this)
		hit = workspace:Raycast(here.Position, dir * (far + 0.8), rays)
		room = hit and hit.Distance - 0.8
	end
	if hit then
		d = dir * max(0, room)
		local n = hit.Normal * FLAT
		local rest = dir * far - d
		rest -= n * min(0, rest:Dot(n))
		if rest.Magnitude > 1e-3 and not workspace:Blockcast(here + d, BOX, rest + rest.Unit * 0.06, rays) and not workspace:Raycast(here.Position + d, rest + rest.Unit * 0.8, rays) then
			d += rest -- along the wall
		end
		if room < -0.02 then -- too near: out of it, softly
			d += n * min(-room, 0.04)
		end
	end
	local to = self.pos + d
	local floor = ground(to.X, self.y, to.Z)
	if floor then
		self.pos, self.floor = to, floor.Position.Y
	elseif ground(self.pos.X, self.y, self.pos.Z) then -- no ground there: an edge stops him like a wall
		return hit or true
	else
		self.pos = to
	end
	return hit
end
local SIDEWAYS = rad(-14) -- he stands with his left shoulder to you, all of him: chest and legs look the same way
function Body:walk(dt, eye)
	local want = ZERO
	if self.goal then
		local g = (self.goal - self.pos) * FLAT
		local far = g.Magnitude
		want = far > 0.05 and g / far * min(self.speed, far * 5) or ZERO
	end
	self.vel = self.vel:Lerp(want, 1 - exp(-10 * dt))
	self:move(self.vel * dt)
	local to = ((self.at or eye) - self.pos) * FLAT
	if to.Magnitude > 0.3 then
		local turn = (math.atan2(-to.X, -to.Z) + SIDEWAYS * (1 - self.running) - self.yaw + pi) % (2 * pi) - pi
		local step = turn * (1 - exp(-self.turn * dt))
		self.yaw += clamp(step, -7 * dt, 7 * dt)
	end
end
-- a blow that was recorded somewhere else has to arrive right here: he starts where he stands and is on the way of the boxer in time
function Body:approach(dt)
	local act = self.act
	local before = act.t
	local now = before + dt
	local i = act.i
	if not act.off and before < act.T[i] and now >= act.T[i] then -- the picture of the contact is exactly the contact
		now, self.landed = act.T[i], i
	end
	act.t = now
	if act.off then
		return
	end
	local a = fill(act, now, self.a)
	local eye = act.eye or self.pos + self:ahead() * 4
	local c, T = act.c[i], act.T[i]
	-- the line he comes along turns with me, but never faster than a man can turn, also when I run right past him
	local d = act.dir
	local see = (eye - self.pos) * FLAT
	if not d then
		d = see.Magnitude > 0.2 and see.Unit or self:ahead()
	elseif see.Magnitude > 1.2 then
		local off = (math.atan2(-see.X, -see.Z) - math.atan2(-d.X, -d.Z) + pi) % (2 * pi) - pi
		d = CFrame.Angles(0, clamp(off, -3.2 * dt, 3.2 * dt), 0) * d
	end
	act.dir = d
	local turn = (math.atan2(-d.X, -d.Z) - self.yaw + pi) % (2 * pi) - pi
	self.yaw += clamp(turn, -4 * dt, 4 * dt)
	local right, size = V3(-d.Z, 0, d.X), self.size
	local function way(x, z) -- of his hips in the record, from the contact on
		return (right * (x - c.x) - d * (z - c.z)) * size
	end
	-- the point his fist is meant for: in front of my eye, seen from me his right hand comes past on my left
	local p = act.points[i]
	if not p or T - now > 0.14 then
		p = eye - d * (act.gap or Rules.CONTACT.face) + right * c.side - V3(0, act.down or 0.2, 0)
		act.points[i] = p
	end
	-- you are low: he bends down to you
	act.deep = clamp(c.hip + c.from.Y - (p.Y - self.y) / size, 0, 1.6)
	-- his hips then: just so far away that his arm reaches it straight, he never has to stretch
	local from = CFrame.fromOrientation(c.bend - BEND * act.deep, c.turn, c.roll) * V3(c.x15, 1.52, 0) * size
	local dx, dy = c.side - from.X, p.Y - self.y - (c.hip - SINK * act.deep - max(0, self.dip)) * size - from.Y
	local deep = from.Z - sqrt(max(0.3, c.long * c.long * size * size - dx * dx - dy * dy))
	local H = (p - right * c.side) * FLAT + d * deep
	local first = way(act.x0, act.z0)
	local span = max(0.08, T - (i > 1 and 0.08 or 0.14) - act.from)
	local need = H + first - act.start
	local most = (i > 1 and 18 or act.name == "lunge" and 12 or 9) * span
	if need.Magnitude > most then -- too far: he falls short instead of flying
		H -= need - need.Unit * most
	end
	local k = smooth((now - act.from) / span)
	local place = H + way(a[1], a[3]) - (H + first - act.start) * (1 - k)
	self.vel = ZERO
	local step = place - self.pos
	self:move(step.Magnitude > 26 * dt and step.Unit * (26 * dt) or step)
	if now > T + 0.02 and act.T[i + 1] then -- on to the next one, from where he is now
		act.i, act.start, act.from, act.x0, act.z0 = i + 1, self.pos, now, a[1], a[3]
	end
end

-- ===== boots =====
function Body:feet(dt, w)
	local a, n, size = self.a, self.n, self.size
	local s, c = sin(self.yaw), cos(self.yaw)
	local lead = self.lead
	local speed = lead.Magnitude
	local T, need = max(0.10, 0.155 - 0.008 * speed), 0.34 + 0.045 * speed
	local px, pz = self.pos.X, self.pos.Z
	local worst, far = nil, need
	local busy = 0
	for i = 1, 2 do
		local f, h, o = self.foot[i], HOME[i], i == 1 and SR or SL
		local hx, hz, lift, turned = h[1] * self.stance, h[2] * self.stance, 0, h[3]
		if w > 0 then
			hx += (a[o] - hx) * w
			hz += (a[o + 2] - hz) * w
			lift = max(0, a[o + 1] - 0.05) * w
			turned += (a[27 + i] - turned) * w
		end
		local X, Z = px + (c * hx + s * hz) * size, pz + (c * hz - s * hx) * size
		if f.t < 1 then -- a step
			f.t = min(1, f.t + dt / f.T)
			local u, on = smooth(f.t), f.T * (1.6 - f.t)
			f.x, f.z = f.fx + (X + lead.X * on - f.fx) * u, f.fz + (Z + lead.Z * on - f.fz) * u
			f.y, f.yaw = f.high * sin(pi * f.t), f.yaw + (self.yaw + turned - f.yaw) * u
			busy += f.t < 0.6 and 1 or 0
			if f.t >= 1 then
				self.stepped = true
			end
		elseif f.air then -- the boxer has it in the air
			f.k = max(0, f.k - dt / 0.12)
			f.x, f.z, f.y, f.yaw = X + f.ox * f.k, Z + f.oz * f.k, lift, self.yaw + turned
			if lift < 0.02 then
				f.air, f.y, self.stepped = false, 0, true
			end
			busy += 1
		elseif lift > 0.06 then
			f.air, f.k, f.ox, f.oz, f.y = true, 1, f.x - X, f.z - Z, 0.02
			busy += 1
		else
			f.y = 0
			local dx, dz = X + lead.X * 0.05 - f.x, Z + lead.Z * 0.05 - f.z
			local d = sqrt(dx * dx + dz * dz)
			if d > far then
				worst, far = i, d
			end
		end
	end
	if worst and (busy == 0 or speed > 7 and busy == 1) then
		local f = self.foot[worst]
		f.fx, f.fz, f.t, f.T, f.high = f.x, f.z, 0, T, clamp(0.06 + 0.2 * far, 0.08, 0.3)
	end
	-- the hips give way when a leg would get too long
	local dip = 0
	for i = 1, 2 do
		local f, o = self.foot[i], i == 1 and SR or SL
		local x, z = (f.x - px) / size, (f.z - pz) / size
		local lx, lz = x * c - z * s, x * s + z * c
		n[o], n[o + 1], n[o + 2], n[27 + i] = lx, f.y, lz, f.yaw - self.yaw
		local jx = lx - (i == 1 and 0.5 or -0.5) * cos(n[5])
		local flat = min(1.85, sqrt(jx * jx + lz * lz))
		dip = max(dip, n[2] - f.y - sqrt(2.12 * 2.12 - flat * flat))
	end
	self.dip += (min(dip, 0.5) - self.dip) * (1 - exp(-(dip > self.dip and 30 or 9) * dt))
	n[2] -= max(0, self.dip)
end
-- he comes after me: a real run (CMU 127_06 to 08, the one the owner took), boots nailed to the ground while they carry him
local FLY = { 0, 0.064, 0.167, 0.263, 0.352, 0.448, 0.549, 0.645, 0.744, 0.846, 0.946, 0.985, 1 }
local HIGH = { 0, 0.3, 0.583, 0.85, 0.95, 0.96, 0.88, 0.707, 0.527, 0.34, 0.193, 0.08, 0 }
local function curve(t, u)
	u = clamp(u, 0, 1) * 12
	local i = min(11, math.floor(u))
	return t[i + 1] + (t[i + 2] - t[i + 1]) * (u - i)
end
function Body:runs(dt, r)
	local n, size = self.n, self.size
	local v = max(3, (self.vel * FLAT).Magnitude) / size
	local long = 2.02 * sqrt(v)
	self.stride = (self.stride + dt * v / long) % 1
	local p = self.stride * 2 * pi
	local s, c = sin(self.yaw), cos(self.yaw)
	local function mix(i, x)
		n[i] += (x - n[i]) * r
	end
	mix(2, 1.58 + 0.035 * cos(2 * p) - 0.01 * sin(2 * p))
	mix(4, rad(-20) + 0.022 * cos(2 * p))
	mix(5, -0.08 * cos(p) - 0.03 * sin(p))
	mix(6, 0.012 * sin(p))
	mix(7, rad(-4))
	for i = 1, 2 do
		local f, o, x = self.foot[i], i == 1 and SR or SL, i == 1 and 1 or -1
		local q = (self.stride + (i == 1 and 0 or 0.5)) % 1
		local front, behind = 0.11 - 0.17 * long, 0.11 + 0.17 * long
		local z, y = 0, 0
		if q < 0.34 then
			z = front + (behind - front) * q / 0.34
		else
			local u = (q - 0.34) / 0.66
			z, y = behind + (front - behind) * curve(FLY, u), 0.34 * curve(HIGH, u)
		end
		if (f.q or 1) > q then
			self.stepped = true
		end
		f.q = q
		if r > 0.98 then
			f.x, f.z, f.y, f.yaw, f.t, f.air = self.pos.X + (c * 0.38 * x + s * z) * size, self.pos.Z + (c * z - s * 0.38 * x) * size, y, self.yaw, 1, false
			n[o], n[o + 1], n[o + 2], n[27 + i] = 0.38 * x, y, z, 0
		else -- between fighting steps and running
			mix(o, 0.38 * x)
			mix(o + 1, y)
			mix(o + 2, z)
			mix(27 + i, 0)
		end
		local h, b = i == 1 and FR or FL, i == 1 and BR or BL -- the arm swings against the leg on its side, elbows bent
		local a = -cos(p + (i == 1 and 0 or pi)) -- in front when the other boot is
		mix(h, (0.92 - 0.10 * a) * x)
		mix(h + 1, 1.22 + 0.16 * a)
		mix(h + 2, -0.75 - 0.62 * a)
		mix(b, 0.30 * x)
		mix(b + 1, -0.25 - 0.25 * a)
		mix(b + 2, 0.92)
	end
end

-- ===== one picture =====
function Body:write()
	local w, j, c1 = self.w, self.j, self.c1
	local inv = w.torso:Inverse()
	j.torso.C0 = self.hrp.CFrame:Inverse() * w.torso * c1.torso
	j.head.C0, j.ra.C0, j.la.C0, j.rl.C0, j.ll.C0 = inv * w.head * c1.head, inv * w.ra * c1.ra, inv * w.la * c1.la, inv * w.rl * c1.rl, inv * w.ll * c1.ll
end
function Body:put(base, nums, exact) -- shows these 29 numbers from this place on the ground. exact = a hand is at something: nothing gives way
	local o, w, size = Clip.blocks(nums, self.out), self.w, self.size
	for k in pairs(BLOCKS) do
		w[k] = base * (size == 1 and o[k] or CF(o[k].Position * size) * o[k].Rotation)
	end
	if not exact then -- no arm in the chest, no chin in the collar
		local now = os.clock()
		local inv, mem = w.torso:Inverse(), self.fits or {}
		self.fits = mem
		local h, r, l = Fit.fit(inv * w.head, inv * w.ra, inv * w.la, size, mem, min(now - (mem.at or now), 0.1))
		mem.at = now
		w.head, w.ra, w.la = w.torso * h, w.torso * r, w.torso * l
	else
		w.head = w.torso * Fit.head(w.torso:ToObjectSpace(w.head), size)
	end
	local b = self.back
	if b then
		b.t += b.dt or 0
		local u = smooth(b.t / (b.len or 0.25))
		if u >= 1 then
			self.back = nil
		else
			local from = b.world and CFrame.identity or base
			for k in pairs(BLOCKS) do
				w[k] = (from * b[k]):Lerp(w[k], u)
			end
		end
	end
	self.hrp.CFrame = base * CF(nums[1] * size, 3 * size, nums[3] * size)
	self:write()
end
function Body:blend(seconds, world) -- whatever comes next starts from the blocks as they are. world = they stay there meanwhile (he lies)
	local base = world and CFrame.identity or self:base():Inverse()
	self.back = { t = 0, len = seconds, world = world }
	for k in pairs(BLOCKS) do
		self.back[k] = base * self.w[k]
	end
end

function Body:step(dt, eye)
	self.landed, self.stepped = nil, false
	self.t += dt
	if self.back then
		self.back.dt = dt
	end
	if self.eyes then
		self.eyes = self.eyes > dt and self.eyes - dt or nil
	end
	if self.mode == "falls" or self.mode == "lies" then
		return self:down(dt)
	elseif self.mode == "rises" then
		return self:gets(dt)
	elseif self.mode == "held" then
		return
	end
	local n, a, st = self.n, self.a, self.st
	local was = self.pos

	-- pushes: he is thrown first, his feet follow
	for i = #self.pushes, 1, -1 do
		local p = self.pushes[i]
		local far = p.way * (exp(-p.t / p.tau) - exp(-(p.t + dt) / p.tau))
		p.t += dt
		if self:move(p.dir * far) or p.t > p.tau * 6 then
			table.remove(self.pushes, i)
		end
	end
	-- the blow, or his own steps
	local w = 0
	local act = self.act
	if act then
		self:approach(dt)
		local t = act.t
		if act.off then
			act.gone = (act.gone or 0) + dt
			w = act.w * (1 - smooth(act.gone / 0.16))
			if act.gone >= 0.16 then
				self.act, act = nil, nil
			end
			self:walk(dt, eye)
		else
			w = smooth(t / act.into) * (1 - smooth((t - act.over) / 0.25))
			act.w = w
			if t >= act.over + 0.25 then
				self.act, act = nil, nil
			end
		end
	else
		self:walk(dt, eye)
	end
	self.y += ((self.floor or self.y) - self.y) * (1 - exp(-12 * dt))

	-- 1 the guard of a real boxer, only its calm part, there and back
	self.guardT += dt * self.pace
	guard(self.guardT, n)
	-- 2 his mood
	local to = self.goalStyle
	local ease = 1 - exp(-6 * dt)
	for k, v in pairs(st) do
		st[k] = v + (to[k] - v) * ease
	end
	self.handY += (self.handGoal - self.handY) * (1 - exp(-14 * dt))
	n[4] -= rad(st.lean)
	n[2] -= st.low
	n[7] = -rad(st.chin)
	for i = 0, 1 do
		local h, b, x = FR + 3 * i, BR + 3 * i, i == 0 and 0.18 or -0.18
		n[h] *= 1 - st.pull
		n[h + 1] += st.up + self.handY
		n[h + 2] -= st.fwd
		n[b] += (x - n[b]) * st.tuck
		n[b + 1] += (-0.95 - n[b + 1]) * st.tuck
		n[b + 2] += (0.25 - n[b + 2]) * st.tuck
	end
	if self.covers then
		self.covers -= dt
		if self.covers <= 0 then
			self.covers = nil
		end
	end
	local cover = self.coverK + ((self.covers and 1 or 0) - self.coverK) * (1 - exp(-(self.covers and 34 or 9) * dt))
	self.coverK = cover > 0.003 and cover or 0
	if cover > 0.003 then
		for i = 0, 1 do
			local h, c = FR + 3 * i, COVER[self.coverHead and 1 or 2][i + 1]
			n[h] += (c.X - n[h]) * cover
			n[h + 1] += (c.Y - n[h + 1]) * cover
			n[h + 2] += (c.Z - n[h + 2]) * cover
		end
		n[4] -= rad(self.coverHead and 5 or 9) * cover
	end
	-- 3 weight from one leg to the other, breath
	self.sway += dt * (0.9 + 0.5 * self.tired)
	n[1] += 0
	n[6] += 0.022 * sin(self.sway * 1.3)
	self.breath += dt * 2 * pi * (0.38 + 0.37 * self.tired)
	local air = sin(self.breath) * (0.02 + 0.035 * self.tired)
	n[2] += air * 0.5
	n[4] += air * 0.35
	n[FR + 1] += air
	n[FL + 1] += air * 0.9
	-- 4 the blow
	self.sink += ((act and not act.off and act.deep or 0) - self.sink) * (1 - exp(-11 * dt))
	if act and w > 0 then
		for i = 1, 21 do
			n[i] += (a[i] - n[i]) * w
		end
		n[1], n[3] = 0, 0
		n[2] -= SINK * self.sink * w
		n[4] -= BEND * self.sink * w
	elseif w > 0 then
		for i = 1, 21 do
			n[i] += (a[i] - n[i]) * w
		end
		n[1], n[3] = 0, 0
	end
	local r = self.running
	r += ((self.speed > 6 and self.vel.Magnitude > 5 and not act and 1 or 0) - r) * (1 - exp(-7 * dt))
	self.running = r > 0.002 and r or 0

	-- 5 he looks at you. Shortly before and in his own blow the head of the boxer leads
	local lead = 1
	if act and not act.off then
		local q = act.t - act.T[act.i]
		lead = (q > -0.16 and q < 0.05) and 0 or 1
		if act.i > 1 and act.t - act.T[act.i - 1] < 0.05 then
			lead = 0
		end
	end
	self.lookK += (lead - self.lookK) * (1 - exp(-12 * dt))
	local base = self:base()
	local e = base:PointToObjectSpace(eye) / self.size - V3(0, n[2] + 2.5, 0)
	local flat = sqrt(e.X * e.X + e.Z * e.Z)
	if flat > 0.5 then
		local yaw = clamp(math.atan2(-e.X, -e.Z), -1.22, 1.22)
		local pitch = clamp(math.atan2(e.Y, flat), -0.6, 0.6)
		local q = 1 - exp(-12 * dt)
		self.lookYaw += (yaw - self.lookYaw) * q
		self.lookPitch += (pitch - self.lookPitch) * q
	end
	local k = 0.8 * self.lookK
	n[7] += (self.lookPitch - rad(st.chin) * 0.6 - n[7]) * k
	n[8] += (self.lookYaw - n[8]) * k
	n[9] *= 1 - 0.5 * k

	-- 6 what hits him
	local hx, hy, hz, cx, cy, cz, low, drop, open = 0, 0, 0, 0, 0, 0, 0, 0, 0
	for i = #self.hits, 1, -1 do
		local h = self.hits[i]
		local q, s = h.t, h.set
		h.t += dt
		local kh, kc = s.head(q + dt), s.chest(q + dt - 0.017)
		hx += h.head.X * kh
		hy += h.head.Y * kh
		hz += h.head.Z * kh
		cx += h.chest.X * kc
		cy += h.chest.Y * kc
		cz += h.chest.Z * kc
		low += h.low * s.low(q + dt - 0.03)
		drop += h.drop * s.drop(q + dt - 0.02)
		open += h.open * s.open(q + dt - 0.02)
		if h.t > 1.8 then
			table.remove(self.hits, i)
		end
	end
	if self.slammed then -- his back against something hard
		self.slammed += dt
		local q = self.slammed
		cx += 16 * SLAM.chest(q)
		hx += -30 * SLAM.back(q) + 24 * SLAM.nod(q - 0.09)
		low += 0.30 * SLAM.low(q - 0.02)
		open += 0.45 * SLAM.open(q)
		drop += 0.30 * SLAM.drop(q)
		if q > 2 then
			self.slammed = nil
		end
	end
	local reel = self.reel
	if reel then -- he does not know where he is: knees soft, one hand down, the head hangs and comes up late
		reel.t += dt
		local q = reel.t
		local on = smooth(q / 0.18) * (1 - smooth((q - reel.len + 0.35) / 0.35))
		local s = reel.side
		cx += (11 + 5 * sin(q * 5.2)) * on
		cz += 9 * s * sin(q * 4.1 + 0.4) * on
		cy += 10 * s * sin(q * 3.3) * on
		hx += (16 - 10 * smooth((q - reel.len * 0.55) / 0.3)) * on
		hz += 10 * s * sin(q * 4.1 - 0.5) * on
		low += 0.20 * on
		n[s > 0 and FR + 1 or FL + 1] -= 0.75 * on
		n[s > 0 and FL + 1 or FR + 1] -= 0.25 * on
		n[1] += 0.16 * s * sin(q * 4.1) * on
		if q >= reel.len then
			self.reel = nil
		end
	end
	hx, hy = clamp(hx, -58, 58), clamp(hy, -65, 65)
	n[2] -= low
	n[4] -= rad(cx)
	n[5] += rad(cy)
	n[6] += rad(cz)
	n[7] -= rad(hx)
	n[8] += rad(hy + cy * 0.5)
	n[9] += rad(hz)
	n[FR] += open
	n[FL] -= open
	n[FR + 1] -= drop
	n[FL + 1] -= drop
	n[FR + 2] += 0.15 * drop
	n[FL + 2] += 0.15 * drop
	local arm = self.arm
	if arm then
		arm.t += dt
		local q, h = arm.set(arm.t), arm.left and FL or FR
		n[h] += arm.way.X * q
		n[h + 1] += arm.way.Y * q
		n[h + 2] += arm.way.Z * q
		if arm.t > 1.4 then
			self.arm = nil
		end
	end
	-- his head and his chest stay out of the wall: he leans away from it
	local hip = V3(self.pos.X, self.y + 2.6, self.pos.Z)
	local top = self.w.head.Position
	local out = V3(top.X, hip.Y, top.Z) - hip
	local far = out.Magnitude
	local want = ZERO
	if far > 0.12 then
		local side = out / far
		local hit = workspace:Raycast(hip, side * (far + 0.62), rays)
		if hit then
			want = self.room - side * (far + 0.62 - hit.Distance)
			want = want.Magnitude > 0.9 and want.Unit * 0.9 or want
		else
			want = self.room * 0.94
		end
	end
	self.room = self.room:Lerp(want, 1 - exp(-28 * dt))
	if self.room.Magnitude > 0.01 then
		local go = base:VectorToObjectSpace(self.room) / self.size
		n[1] += go.X
		n[3] += go.Z
	end

	-- 7 boots
	local v = (self.pos - was) / max(dt, 1e-3)
	local fast = v.Magnitude
	if dt > 1e-4 then
		self.lead = self.lead:Lerp(fast > 9 and v * (9 / fast) or v, 1 - exp(-25 * dt))
	end
	if self.running > 0.98 then
		self:runs(dt, 1)
	else
		self:feet(dt, act and not act.off and w or 0)
		if self.running > 0 then
			self:runs(dt, self.running)
		end
	end
	if self.stepped and (self.lead.Magnitude > 1.5) then
		Steps.npc(self.hrp, max(3, self.lead.Magnitude))
	end
	-- 8 his fist lands where it was meant to: only the last bit of the way, only the hand that hits
	if act then
		local fade = act.off and 1 - smooth((act.gone or 0) / 0.13) or 1
		for i, point in pairs(act.points) do
			local q = act.t - act.T[i]
			local on = (q < 0 and smooth((q + 0.14) / 0.14) or 1 - smooth(q / 0.18)) * fade
			if on > 0 then
				local left = act.A.hits[i][4] == "l"
				local h, x = left and FL or FR, left and -1 or 1
				local p = base:PointToObjectSpace(point) / self.size
				p = V3(p.X - n[1], p.Y - n[2], p.Z - n[3])
				local chest = CFrame.fromOrientation(n[4], n[5], n[6]) * CF(0, 1, 0)
				local reach = p - chest * V3(1.5 * x, 0.52, 0)
				local short = reach.Magnitude - 2
				if q <= 0 then -- his weight goes along: hips and chest come so much nearer as his arm is too short
					act.go[i] = short > 0 and reach.Unit * min(short, 0.45) or ZERO
				end
				local go = (act.go[i] or ZERO) * on
				n[1] += go.X
				n[2] += go.Y * 0.5
				n[3] += go.Z
				p -= V3(go.X, go.Y * 0.5, go.Z)
				local hand = Clip.arm(chest, x, V3(n[h], n[h + 1], n[h + 2])) * V3(0, -1, 0)
				local miss = p - hand
				local far = miss.Magnitude
				hand += far > Rules.CONTACT.correct and miss * (Rules.CONTACT.correct / far) or miss
				n[h] += (hand.X - n[h]) * on
				n[h + 1] += (hand.Y - n[h + 1]) * on
				n[h + 2] += (hand.Z - n[h + 2]) * on
				if act.keys then -- both hands push
					n[FL], n[FL + 1], n[FL + 2] = -n[FR], n[FR + 1] + 0.05, n[FR + 2]
				end
			end
		end
	end

	self:put(self:base(), n)
end

-- ===== going down, lying, getting up =====
-- SoldierFall only knows men of size 1: for a big one it works in a world that is so much smaller
local function small(cf, size)
	return size == 1 and cf or CF(cf.Position / size) * cf.Rotation
end
local function world(size)
	return size == 1 and wall or function(from, to)
		local p, n = wall(from * size, to * size)
		return p and p / size, n
	end
end
function Body:fall(part, point, dir, power, vel)
	local parts, size = {}, self.size
	for k in pairs(BLOCKS) do
		parts[k] = small(self.w[k], size)
	end
	self.act, self.goal, self.reel, self.slammed, self.arm, self.back = nil, nil, nil, nil, nil, nil
	table.clear(self.pushes)
	table.clear(self.hits)
	local hit = { part = part or "head", point = point and point / size or parts.head.Position, dir = dir, power = power or 0.35 }
	for _ = 1, 10 do -- a man I knock out falls away from me or to the side, never over my feet
		self.falling = Fall.new(parts, vel or ZERO, hit, world(size), math.random(1, 1e6))
		local f = self.falling
		if not f.overX or f.overX * dir.X + f.overZ * dir.Z > 0.1 then
			break
		end
	end
	self.mode, self.since, self.thud = "falls", 0, false
end
function Body:down(dt)
	self.since += dt
	local f, size = self.falling, self.size
	if self.mode == "falls" then
		if f:step(min(dt, 1 / 20)) or self.since > 4 then
			self.mode, self.since, self.chest = "lies", 0, f.parts.torso
		end
	elseif self.breathes then
		f.parts.torso = self.chest + V3(0, 0.02 * sin(self.since * 2 * pi * 0.27), 0)
	end
	local w = self.w
	for k in pairs(BLOCKS) do
		local c = f.parts[k]
		w[k] = size == 1 and c or CF(c.Position * size) * c.Rotation
	end
	self:write()
	return f
end
function Body:rest() -- he sits or lies there now, just as he is
	local parts = {}
	for k in pairs(BLOCKS) do
		parts[k] = small(self.w[k], self.size)
	end
	self.falling, self.mode, self.since, self.chest, self.back = { parts = parts, still = true }, "lies", 0, parts.torso, nil
end
function Body:shot(part, point, dir, power) -- a bullet or a push into the falling or lying man
	local f, size = self.falling, self.size
	if f then
		if f.still then
			self.falling = Fall.new(f.parts, ZERO, { part = part, point = point and point / size, dir = dir, power = power, limp = true }, world(size), math.random(1, 1e6))
		else
			f:hit(part, point and point / size, dir, power)
		end
		self.mode, self.since = "falls", 0
	end
end
local UP = { back = { "up_back", 0.35, 4.05 }, face = { "up_face", 0.25, 3.95 } }
function Body:rise(from) -- from how he lies back on his feet. from = where I stand: he does not get up inside of me
	local t = self.w.torso
	local face = t.LookVector.Y < 0 -- his front is down
	local u = UP[face and "face" or "back"]
	local p = Clip.get(u[1])
	Clip.sample(p, u[2], self.n)
	local o = Clip.blocks(self.n, self.out)
	local mine, his = t.UpVector * FLAT, o.torso.UpVector * FLAT -- where his head lies, in the world and in the record
	self.yaw = math.atan2(mine.X, mine.Z) - math.atan2(his.X, his.Z)
	local size = self.size
	local off = CFrame.Angles(0, self.yaw, 0) * (o.torso.Position * FLAT * size)
	self.pos = (t.Position - off) * FLAT
	local floor = ground(t.Position.X, t.Position.Y - 0.5, t.Position.Z, 3)
	self.y = floor and floor.Position.Y or self.y
	self.floor = self.y
	-- where he will stand at the end: is there room? If not, everything moves over while he gets up
	Clip.sample(p, u[3], self.n)
	local stand = self:base() * V3(self.n[1] * size, 0, self.n[3] * size)
	local lies = t.Position * FLAT
	local shift = ZERO
	local way = (stand - lies) * FLAT
	local line = way.Magnitude > 0.05 and way.Unit or V3(0, 0, 1)
	for _, side in ipairs({ line, V3(-line.Z, 0, line.X), V3(line.Z, 0, -line.X), -line }) do
		local from = V3(lies.X, self.y + 2.6, lies.Z) + shift
		local want = max(0, way:Dot(side)) + 1.1
		local hit = workspace:Raycast(from, side * want, rays)
		if hit then
			shift += side * (hit.Distance - want)
		end
	end
	if from then
		local off = (stand + shift - from) * FLAT
		if off.Magnitude < 3.4 then
			off = off.Magnitude > 0.1 and off.Unit * (3.4 - off.Magnitude) or line * 3.4
			if not Body.solid(lies + shift + V3(0, self.y, 0), off) then
				shift += off
			end
		end
	end
	self.pos += shift
	self.stands = (stand + shift) * FLAT -- there (Duel keeps me away from it)
	self:blend(0.35, true)
	self.mode, self.up, self.since = "rises", { p = p, t = u[2], to = u[3] }, 0
end
function Body:gets(dt)
	local up = self.up
	up.t += dt * Rules.DOWN.upSpeed
	local n = Clip.sample(up.p, min(up.t, up.to), self.n)
	self:put(self:base(), n)
	if up.t >= up.to then -- into the guard, from here
		local base, size = self:base(), self.size
		local hip = base * V3(n[1] * size, 0, n[3] * size)
		for i = 1, 2 do
			local o, f = i == 1 and SR or SL, self.foot[i]
			local s = base * V3(n[o] * size, 0, n[o + 2] * size)
			f.x, f.z, f.y, f.t, f.air, f.yaw = s.X, s.Z, 0, 1, false, self.yaw + n[27 + i]
		end
		self.pos, self.up, self.falling = hip * FLAT, nil, nil
		self:blend(0.3)
		self.mode, self.vel, self.lead, self.dip = "fight", ZERO, ZERO, 0
	end
end
function Body:stop() -- nobody draws him from here on any more
	self.mode = "held"
end

return Body
