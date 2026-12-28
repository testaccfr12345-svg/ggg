-- THE HIT: shared first-person gun motion. Every gun client uses this module, so all guns move like held by the same person.
-- Units: studs, radians, seconds, Hz. Camera space: +X right, +Y up, -Z forward. Rotations are Vector3(pitch, yaw, roll), pitch > 0 = muzzle up.
-- Rule of the module: nothing is ever set directly. Things are pushed (springs), carried (paths) or handed over (Blend), so no frame can jump.
-- GunMotion.eye(camera) = where the eye is without the steps of the walk · GunMotion.sink(cfg) = the gun goes down by itself · GunMotion.shake = 0..1, setting "camera shake"
local GunMotion = { shake = 1 }

local V3, ZERO = Vector3.new, Vector3.zero
local exp, sin, cos, sqrt, clamp, noise = math.exp, math.sin, math.cos, math.sqrt, math.clamp, math.noise
local TAU = 2 * math.pi

-- ===== springs =====
-- Exact step of a damped spring: same result at 30, 60 or 144 fps and it can not blow up. s = { p, v } with numbers or Vector3.
-- hz = how fast it wants to swing, z = damping: 1 settles without overshoot, 0.6 gives about 9% overshoot, 0.7 about 5%.
local function spring(s, goal, hz, z, dt)
	local w = hz * TAU
	local x, v = s.p - goal, s.v
	local e = exp(-z * w * dt)
	if z < 0.999 then
		local wd = w * sqrt(1 - z * z)
		local c, n = cos(wd * dt), sin(wd * dt) / wd
		s.p = goal + (x * (c + z * w * n) + v * n) * e
		s.v = (v * (c - z * w * n) - x * (w * w * n)) * e
	else
		s.p = goal + (x * (1 + w * dt) + v * dt) * e
		s.v = (v * (1 - w * dt) - x * (w * w * dt)) * e
	end
	return s.p
end
GunMotion.spring = spring

function GunMotion.vec()
	return { p = ZERO, v = ZERO }
end
function GunMotion.num(p)
	return { p = p or 0, v = 0 }
end
-- speed to give a resting spring so its first swing peaks at `peak`
function GunMotion.push(peak, hz, z)
	local w = hz * TAU
	if z >= 0.999 then
		return peak * w * 2.718281828
	end
	local r = sqrt(1 - z * z)
	return peak * w * exp(z / r * math.atan2(r, z))
end

-- ===== rotations =====
local function euler(r)
	return CFrame.fromOrientation(r.X, r.Y, r.Z)
end
GunMotion.euler = euler
function GunMotion.deg(x, y, z)
	return V3(math.rad(x), math.rad(y), math.rad(z))
end
-- turn `r` around the point `pivot`, then move by `p`
function GunMotion.around(pivot, p, r)
	return CFrame.new(pivot + p) * euler(r) * CFrame.new(-pivot)
end
local function rotVec(cf)
	local axis, angle = cf:ToAxisAngle()
	if angle ~= angle or axis.X ~= axis.X then
		return ZERO
	end
	return axis * angle
end
local function fromRotVec(r)
	local a = r.Magnitude
	return a > 1e-6 and CFrame.fromAxisAngle(r / a, a) or CFrame.identity
end

-- ===== curves =====
-- how a human hand moves from rest to rest (minimum jerk): bell shaped speed, no constant speed, no hard start
function GunMotion.reach(u)
	u = clamp(u, 0, 1)
	return u * u * u * (10 + u * (6 * u - 15))
end
function GunMotion.smooth(u)
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- Keyed path. key = { time, value (number or Vector3), kind }
--   kind nil   = pass through without stopping
--   kind "rest" = the hand really stops here (eases in and out)
--   kind "hit"  = arrives fast and is stopped by contact (mag against the gun, hand on the grip)
local function slopes(keys, i, none)
	local k, a, b = keys[i], keys[i - 1], keys[i + 1]
	local sa = a and (k[2] - a[2]) / math.max(1e-4, k[1] - a[1])
	if k[3] == "hit" then
		return (sa or none) * 0.9, none
	end
	if k[3] == "rest" or not a or not b then
		return none, none
	end
	local sb = (b[2] - k[2]) / math.max(1e-4, b[1] - k[1])
	local da, db = k[1] - a[1], b[1] - k[1]
	if math.max(da, db) > 8 * math.min(da, db) then
		da, db = db, da -- two keys almost on top of each other must not bend the long way next to them
	end
	local m = (sa * db + sb * da) / (da + db)
	return m, m
end
-- value of a key list at time t. The keys may change while the game runs (the tuner does that)
local function at(keys, t)
	local n = #keys
	if t <= keys[1][1] then
		return keys[1][2]
	end
	for i = 1, n - 1 do
		local a, b = keys[i], keys[i + 1]
		if t <= b[1] then
			local none = a[2] * 0
			local _, m0 = slopes(keys, i, none)
			local m1 = slopes(keys, i + 1, none)
			local d = b[1] - a[1]
			local u = d > 0 and (t - a[1]) / d or 1
			local u2 = u * u
			local u3 = u2 * u
			return a[2] * (2 * u3 - 3 * u2 + 1) + m0 * (d * (u3 - 2 * u2 + u)) + b[2] * (3 * u2 - 2 * u3) + m1 * (d * (u3 - u2))
		end
	end
	return keys[n][2]
end
GunMotion.at = at
local Path = {}
Path.__index = Path
function GunMotion.path(keys)
	return setmetatable({ keys = keys }, Path)
end
function Path:at(t)
	return at(self.keys, t)
end

-- ===== handover =====
-- Blend hides every sudden change of a pose (reload cancelled, gun holstered in the middle of something):
-- call cut() when the source jumps, the difference melts away while the old speed is carried on.
local Blend = {}
Blend.__index = Blend
function GunMotion.blend(hz)
	return setmetatable({ hz = hz or 3.2, p = GunMotion.vec(), r = GunMotion.vec(), last = nil, vp = ZERO, vr = ZERO, pending = false, live = false }, Blend)
end
function Blend:cut()
	self.pending = true
end
function Blend:reset()
	self.last, self.pending, self.live = nil, false, false
	self.vp, self.vr = ZERO, ZERO
end
function Blend:step(cf, dt)
	local out = cf
	if self.last then
		if self.pending then
			local off = cf:Inverse() * self.last
			self.p.p, self.r.p = off.Position, rotVec(off.Rotation)
			self.p.v, self.r.v = cf:VectorToObjectSpace(self.vp), self.vr
			self.live = true
		end
		if self.live then
			spring(self.p, ZERO, self.hz, 1, dt)
			spring(self.r, ZERO, self.hz, 1, dt)
			out = cf * CFrame.new(self.p.p) * fromRotVec(self.r.p)
			if self.p.p.Magnitude < 1e-4 and self.r.p.Magnitude < 1e-4 then
				self.live = false
			end
		end
		if dt > 1e-4 then
			self.vp = (out.Position - self.last.Position) / dt
			self.vr = rotVec(self.last.Rotation:Inverse() * out.Rotation) / dt
		end
	end
	self.pending = false
	self.last = out
	return out
end

-- ===== arms =====
-- The shoulder stays with the body, the hand stays on the gun, so the forearm bends a little with every move instead of
-- being glued to the gun. rest = arm part CFrame at the approved hold, half = signed half length toward the hand, shoulder = its place at
-- the hold, shift = how far the shoulder moved since, hand = where the hand is now, twist = extra roll around the forearm.
-- With no shift and the hand at its place the result is exactly `rest`.
function GunMotion.arm(rest, half, shoulder, shift, hand, twist)
	local restHand = rest:PointToWorldSpace(V3(0, half, 0))
	local a, b = restHand - shoulder, hand - shoulder - shift
	if a.Magnitude < 1e-3 or b.Magnitude < 1e-3 then
		return rest + (hand - restHand)
	end
	a, b = a.Unit, b.Unit
	local axis = a:Cross(b)
	local s = axis.Magnitude
	local turn = s > 1e-6 and CFrame.fromAxisAngle(axis / s, math.atan2(s, a:Dot(b))) or CFrame.identity
	local rot = turn * rest.Rotation
	if twist and math.abs(twist) > 1e-5 then
		rot = rot * CFrame.Angles(0, twist, 0)
	end
	return CFrame.new(hand - rot:VectorToWorldSpace(V3(0, half, 0))) * rot
end

-- ===== life: what a held gun does when nobody touches a button =====
-- breathing, small drift, lag behind the view, body inertia (start, stop, strafe, jump, land, crouch), sag when only one hand holds it
local LIFE = {
	seed = 1,
	-- breathing (air in is a bit faster than air out)
	breathHz = 0.26,
	breathY = 0.0055,
	breathRot = V3(0.0045, 0.0008, 0.0022),
	-- slow drift of the hands
	drift = V3(0.0035, 0.0030, 0.0030),
	driftRot = V3(0.0050, 0.0060, 0.0055),
	-- lag behind the camera
	lag = 0.15,
	lagMax = 0.028,
	lagHz = 2.0,
	lagZ = 0.72,
	lagPos = 0.45,
	lagRoll = 0.45,
	-- body speed changes, all axes: offset per stud/s of speed change
	inertia = 0.0026,
	inertiaHz = 2.1,
	inertiaZ = 0.62,
	inertiaPitch = 0.55,
	inertiaMax = 0.052,
	strafeRoll = 0.012,
	-- on the move the gun is carried a little lower and looser: it sinks with the first steps and comes back up after the last one
	carry = V3(0.002, -0.017, 0.006),
	carryRot = V3(-0.009, 0.002, 0.015),
	carryHz = 1.65,
	carryZ = 0.62,
	-- one hand only: the muzzle sinks a little and everything wanders more
	sag = V3(0, -0.012, 0.004),
	sagRot = V3(-0.020, -0.006, 0.016),
	sagHz = 1.9,
	sagZ = 0.66,
	alone = 1.9,
}
local Life = {}
Life.__index = Life
function GunMotion.life(cfg)
	local c = table.clone(LIFE)
	for k, v in pairs(cfg or {}) do
		c[k] = v
	end
	return setmetatable({
		c = c, t = 0, ph = 0, tired = 0, still = 1, w = 1,
		look = GunMotion.vec(), body = GunMotion.vec(), tilt = GunMotion.num(), hold = GunMotion.num(1), move = GunMotion.num(),
		vel = ZERO, camY = nil, last = nil, p = ZERO, r = ZERO,
	}, Life)
end
function Life:reset()
	self.last, self.camY = nil, nil
	self.look, self.body, self.tilt, self.move = GunMotion.vec(), GunMotion.vec(), GunMotion.num(), GunMotion.num()
	self.vel = ZERO
end
-- cam = camera CFrame before shake, root = HumanoidRootPart, hum = Humanoid, support = 1 both hands on the gun .. 0 only one
function Life:step(dt, cam, root, hum, support, quiet)
	local c = self.c
	dt = math.min(dt, 0.1)
	self.t += dt
	self.w += ((quiet and 0 or 1) - self.w) * (1 - exp(-dt * 10))
	local t, s = self.t, c.seed * 17.3
	local vel = root and root.AssemblyLinearVelocity or ZERO

	-- breath: faster and deeper for a while after running
	local flat = V3(vel.X, 0, vel.Z).Magnitude
	self.tired += ((flat > 15 and 1 or 0) - self.tired) * (1 - exp(-dt * (flat > 15 and 0.35 or 0.16)))
	self.ph += dt * TAU * c.breathHz * (1 + 0.75 * self.tired) * (1 + 0.35 * noise(t * 0.21, s))
	local br = sin(self.ph) + 0.18 * sin(2 * self.ph + 0.7)
	local br2 = sin(self.ph - 0.55) + 0.18 * sin(2 * self.ph + 0.15) -- rotation follows the chest a moment later
	self.still += ((flat > 1 and 0 or 1) - self.still) * (1 - exp(-dt * 2.5))
	local deep = 1 + 0.9 * self.tired * self.still -- the deep breaths come when you stop, running does not shake the gun more than walking
	local hold = spring(self.hold, support or 1, c.sagHz, c.sagZ, dt)
	local free = 1 - hold
	local more = 1 + (c.alone - 1) * clamp(free, 0, 1)
	local pos = V3(0, br * c.breathY * deep, br2 * c.breathY * 0.25 * deep)
	local rot = c.breathRot * (br2 * deep)

	-- drift: noise with different speeds per axis, so no loop can be seen
	pos += V3(noise(t * 0.31, s + 1) + 0.35 * noise(t * 0.93, s + 2), noise(t * 0.27, s + 3) + 0.35 * noise(t * 0.81, s + 4), noise(t * 0.23, s + 5)) * c.drift * (2 * more)
	rot += V3(noise(t * 0.36, s + 6) + 0.35 * noise(t * 1.13, s + 7), noise(t * 0.29, s + 8) + 0.35 * noise(t * 0.97, s + 9), noise(t * 0.33, s + 10) + 0.3 * noise(t * 0.88, s + 11)) * c.driftRot * (2 * more)

	-- the gun is heavy: it stays behind when the view turns, catches up and settles
	local look = self.look
	if self.last then
		local d = self.last:ToObjectSpace(cam)
		local rx, ry = d:ToEulerAnglesYXZ()
		if math.abs(rx) < 0.6 and math.abs(ry) < 0.6 then
			local add = V3(-rx, -ry, 0) * c.lag
			if add:Dot(look.p) > 0 then
				local m = look.p.Magnitude / c.lagMax
				add *= math.max(0, 1 - m * m) -- soft limit, no hard stop
			end
			look.p += add
			local far = look.p.Magnitude
			if far > c.lagMax then
				look.p *= c.lagMax / far -- one long frame must not throw it past the limit
			end
		end
	end
	self.last = cam
	spring(look, ZERO, c.lagHz, c.lagZ, dt)
	local lp = look.p
	pos += V3(-lp.Y, lp.X, 0) * c.lagPos
	rot += V3(lp.X, lp.Y, lp.Y * c.lagRoll)

	-- body inertia: the arms are not a steel rod
	local yaw = math.atan2(-cam.LookVector.X, -cam.LookVector.Z)
	local lv = CFrame.Angles(0, -yaw, 0):VectorToWorldSpace(vel)
	local camY = hum and hum.CameraOffset.Y or 0
	if self.camY and dt > 1e-4 then
		lv += V3(0, clamp((camY - self.camY) / dt, -30, 30), 0) -- crouching moves the body too
	end
	self.camY = camY
	local before = self.vel
	self.vel = before:Lerp(lv, 1 - exp(-dt * 13)) -- feet and hips smooth the start a little
	local dv = self.vel - before
	local body = self.body
	local push = dv * -c.inertia * (c.inertiaHz * TAU)
	if push:Dot(body.p) > 0 then
		local m = body.p.Magnitude / c.inertiaMax
		push *= math.max(0, 1 - m * m)
	end
	body.v += push
	spring(body, ZERO, c.inertiaHz, c.inertiaZ, dt)
	local bp = body.p
	pos += bp
	rot += V3((bp.Y - bp.Z * 0.5) * c.inertiaPitch, -bp.X * c.inertiaPitch * 0.6, 0)
	spring(self.tilt, -clamp(self.vel.X / 12, -1.2, 1.2) * c.strafeRoll, 1.7, 0.8, dt)
	rot += V3(0, 0, self.tilt.p)
	local on = spring(self.move, clamp((flat - 1) / 8, 0, 1), c.carryHz, c.carryZ, dt)
	pos += c.carry * on
	rot += c.carryRot * on

	-- one hand
	pos += c.sag * free
	rot += c.sagRot * free

	self.p, self.r = pos * self.w, rot * self.w
	return self.p, self.r
end

-- ===== kicks: recoil and every knock the gun takes =====
-- Underdamped springs: out fast, back slower, a little past the rest line, then still.
-- Recoil can have two layers, like slow motion footage of real shots: the wrists snap first, the arms rise later and slower. Together the
-- gun goes up, drops half way, is held there for a moment while the arms still move, then sinks back with a tiny dip.
local Kick = {}
Kick.__index = Kick
-- posHz, posZ, rotHz, rotZ = first layer; armHz, armZ = second layer (only needed when hit() gets the arm values)
function GunMotion.kick(cfg)
	return setmetatable({ c = cfg, pos = GunMotion.vec(), rot = GunMotion.vec(), apos = GunMotion.vec(), arot = GunMotion.vec(), p = ZERO, r = ZERO }, Kick)
end
-- peaks = how far the first swing of each layer goes (studs / radians)
function Kick:hit(pos, rot, armPos, armRot)
	local c = self.c
	if pos then
		self.pos.v += pos * GunMotion.push(1, c.posHz, c.posZ)
	end
	if rot then
		self.rot.v += rot * GunMotion.push(1, c.rotHz, c.rotZ)
	end
	if armPos then
		local k = GunMotion.push(1, c.armHz, c.armZ)
		self.apos.v += armPos * k
		self.arot.v += (armRot or ZERO) * k
	end
end
function Kick:step(dt)
	local c = self.c
	self.p = spring(self.pos, ZERO, c.posHz, c.posZ, dt)
	self.r = spring(self.rot, ZERO, c.rotHz, c.rotZ, dt)
	if c.armHz then
		self.p += spring(self.apos, ZERO, c.armHz, c.armZ, dt)
		self.r += spring(self.arot, ZERO, c.armHz, c.armZ, dt)
	end
	return self.p, self.r
end
function Kick:reset()
	self.pos, self.rot, self.apos, self.arot = GunMotion.vec(), GunMotion.vec(), GunMotion.vec(), GunMotion.vec()
end

-- ===== the eye =====
-- PlayerMove (202) puts the up and down of the walk on the camera before the guns come (203). He approved AKM, Uzi and the pistols in the other order: the gun hangs on
-- the quiet eye and the picture moves over it. So these guns take the walk off again for themselves. The way of the walk = what the camera left the line of sight by
function GunMotion.eye(camera)
	local cf = camera.CFrame
	local look = cf.LookVector
	local off = cf.Position - camera.Focus.Position
	off -= look * off:Dot(look)
	if off.Magnitude > 0.35 or math.abs(look.Y) > 0.999 then
		return cf -- somebody else moved it: a film, a ride
	end
	return CFrame.lookAt(cf.Position - off, cf.Position - off + look)
end

-- ===== head =====
-- The camera while the hands work: it leans a little with the gun and takes a small part of every knock (measured on real shooters:
-- the view is never parked during a reload). Rotation only, and it always comes back to exactly zero, so the aim is never touched.
local Head = {}
Head.__index = Head
function GunMotion.head()
	return setmetatable({ lean = GunMotion.vec(), jolt = GunMotion.vec(), buzz = GunMotion.vec(), r = ZERO }, Head)
end
function Head:hit(pitch, yaw, roll) -- degrees at the first peak
	self.jolt.v += GunMotion.deg(pitch, yaw, roll) * GunMotion.push(1, 4.8, 0.4)
end
-- a shot: two or three very small, very fast beats (degrees)
function Head:shot(pitch, yaw, roll)
	self.buzz.v += GunMotion.deg(pitch, yaw, roll) * GunMotion.push(1, 11, 0.16)
end
-- goal = where the head leans right now (degrees); off = the gun is going away, be level before it is gone
function Head:step(goal, dt, off)
	spring(self.lean, off and ZERO or goal * math.rad(1), off and 4.5 or 3.2, off and 1 or 0.55, dt)
	spring(self.jolt, ZERO, 4.8, off and 1 or 0.4, dt)
	spring(self.buzz, ZERO, 11, off and 1 or 0.16, dt)
	self.r = (self.lean.p + self.jolt.p + self.buzz.p) * GunMotion.shake
	return self.r
end
function Head:reset()
	self.lean, self.jolt, self.buzz, self.r = GunMotion.vec(), GunMotion.vec(), GunMotion.vec(), ZERO
end

-- ===== glide =====
-- a value that travels from where it is to the goal like a hand does; it can change its mind on the way without a jump
local Glide = {}
Glide.__index = Glide
function GunMotion.glide(p)
	return setmetatable({ p = p or 0, v = 0, goal = p or 0, left = 0 }, Glide)
end
function Glide:set(p)
	self.p, self.v, self.goal, self.left = p, 0, p, 0
end
function Glide:to(goal, time, wait)
	self.goal, self.left, self.wait, self.fresh = goal, time, wait or 0, true
end
function Glide:step(dt)
	if self.fresh then
		self.fresh, dt = false, math.min(dt, 1 / 60) -- the button press can sit in the middle of a long frame
	end
	if self.wait and self.wait > 0 then
		self.wait -= dt
		self.p += self.v * dt
		self.v *= exp(-dt * 14)
		return self.p
	end
	if self.left <= dt then
		self.p, self.v, self.a, self.left = self.goal, 0, 0, 0
		return self.p
	end
	-- quintic from the present state (place, speed, push) to a stop at the goal
	local T, x0, v0, a0 = self.left, self.p, self.v, self.a or 0
	local d = self.goal - x0
	local c3 = (20 * d - 12 * v0 * T - 3 * a0 * T * T) / (2 * T ^ 3)
	local c4 = (-30 * d + 16 * v0 * T + 3 * a0 * T * T) / (2 * T ^ 4)
	local c5 = (12 * d - 6 * v0 * T - a0 * T * T) / (2 * T ^ 5)
	local t = dt
	self.p = x0 + v0 * t + a0 * t * t / 2 + c3 * t ^ 3 + c4 * t ^ 4 + c5 * t ^ 5
	self.v = v0 + a0 * t + 3 * c3 * t * t + 4 * c4 * t ^ 3 + 5 * c5 * t ^ 4
	self.a = a0 + 6 * c3 * t + 12 * c4 * t * t + 20 * c5 * t ^ 3
	self.left = T - dt
	return self.p
end

-- ===== draw / holster =====
-- Every axis has its own start time and its own weight: the hands lift first, the muzzle follows, the roll settles last.
-- 1 = out of the picture, 0 = at the hold. It can turn around at any moment (draw, holster, draw) without a jump.
local DRAW = {
	--        start  Hz    damping
	y = { 0.00, 1.90, 0.76 },
	x = { 0.02, 1.80, 0.85 },
	z = { 0.03, 1.80, 0.80 },
	pitch = { 0.05, 2.00, 0.62 },
	yaw = { 0.05, 1.80, 0.74 },
	roll = { 0.09, 1.75, 0.64 },
	rise = 4.2, -- it comes into the picture already moving (the slow start happens where nobody can see it)
	-- holster: who leaves first (seconds)
	down = { y = 0.03, x = 0.03, z = 0.0, pitch = 0.0, yaw = 0.02, roll = 0.0 },
}
local AXES = { "x", "y", "z", "pitch", "yaw", "roll" }
local Draw = {}
Draw.__index = Draw
function GunMotion.draw(pos, rot, cfg)
	local c = table.clone(DRAW)
	for k, v in pairs(cfg or {}) do
		c[k] = v
	end
	local a = {}
	for _, n in ipairs(AXES) do
		a[n] = { p = 1, v = 0 }
	end
	return setmetatable({ c = c, pos = pos, rot = rot, a = a, at = nil, off = nil, T = 0.24, from = nil }, Draw)
end
function Draw:up(at)
	self.turn = self.off ~= nil -- it was on its way down: every axis turns around at once, no staggered start
	self.at, self.off, self.from = at, nil, nil
end
-- deep = how far out it has to go: 1 = normal, more when the gun is held higher than usual (in the middle of a reload)
function Draw:down(at, T, deep)
	self.off, self.T, self.from, self.deep = at, math.max(0.08, T - 0.03), {}, deep or 1 -- out of the picture two frames before it is hidden
end
-- fully out again (character reset)
function Draw:hide(p)
	self.at, self.off, self.from = nil, nil, nil
	for _, n in ipairs(AXES) do
		self.a[n].p, self.a[n].v = p or 1, 0
	end
end
function Draw:there() -- at the hold already, nothing to draw
	self:hide(0)
end
function Draw:step(now, dt)
	local a, c = self.a, self.c
	for _, n in ipairs(AXES) do
		local s, k = a[n], c[n]
		if self.off then
			local h = clamp(now - self.off - c.down[n], 0, dt) -- the part of this frame that belongs to the drop
			if h < dt then
				spring(s, 0, k[2], k[3], dt - h)
			end
			if h > 0 then
				-- drop: keeps the speed it has and gathers more until it is out of the picture
				local acc = self.from[n]
				if not acc then
					local T = math.max(h, self.off + self.T - now + h) -- the time that is really left, also after a long frame
					acc = 2 * (self.deep - s.p - s.v * T) / (T * T)
					self.from[n] = acc
				end
				s.p += s.v * h + 0.5 * acc * h * h
				s.v += acc * h
			end
		elseif self.at and self.turn then
			spring(s, 0, k[2], k[3], dt)
		elseif self.at and now >= self.at + k[1] then
			if s.p > 0.98 and s.v == 0 and (n == "x" or n == "y" or n == "z") then
				s.v = -c.rise
			end
			spring(s, 0, k[2], k[3], math.min(dt, now - self.at - k[1]))
		end
	end
	return V3(a.x.p, a.y.p, a.z.p) * self.pos, V3(a.pitch.p, a.yaw.p, a.roll.p) * self.rot
end

-- ===== a wall right in front of the gun =====
-- Only the gun gives way, never the player: it comes back to the body and turns out of the way, just as far as it has to, so the muzzle
-- always stops a little in front of the wall. While shooting it is level (only pulled back), while reloading it lies across the body.
-- cfg: pivot = point the gun turns around, front = its foremost point (both view space), pos / rot = where it is when there is no room at all,
-- level = the place while shooting, workPos / workRot = the place while reloading
local Wall = {}
Wall.__index = Wall
local AIR, STEPS = 0.14, 24 -- studs between muzzle and wall
function GunMotion.wall(cfg)
	local w = setmetatable({ cfg = cfg, k = { p = 0, v = 0 }, fire = { p = 0, v = 0 }, work = { p = 0, v = 0 }, rays = RaycastParams.new() }, Wall)
	w.rays.FilterType = Enum.RaycastFilterType.Exclude
	w.rays.IgnoreWater = true
	return w
end
function Wall:at(k) -- 0 = at the hold, 1 = as far out of the way as it goes
	local c, f = self.cfg, clamp(self.fire.p, 0, 1)
	local w = clamp(self.work.p, 0, 1) * (1 - f)
	local rest = 1 - f - w
	local turn = k * (0.45 + 0.55 * k) -- first back, then more and more turning
	local p, r = (c.pos * rest + c.level * f + c.workPos * w) * k, (c.rot * (rest + f * 0.15) + c.workRot * w) * turn
	return GunMotion.around(c.pivot, p, r), p, r
end
local function blocks(hit) -- things a gun bumps into. Not people, not invisible borders, not small loose stuff (a thrown magazine flies right past the eye)
	local i = hit.Instance
	if i:IsA("Terrain") then
		return true
	end
	if i.Transparency > 0.9 and not i:GetAttribute("Surface") or i.Size.Magnitude < 3 and not (i.Anchored and i.CanCollide) then -- Surface = the invisible box of a house wall
		return false
	end
	local m = i:FindFirstAncestorOfClass("Model")
	return not (m and m:FindFirstChildOfClass("Humanoid"))
end
local function roomAhead(from, dir, length, rays) -- studs to the next real wall, looks past everything else
	local gone = 0
	for _ = 1, 4 do
		local hit = workspace:Raycast(from + dir * gone, dir * (length - gone), rays)
		if not hit then
			break
		elseif blocks(hit) then
			return gone + hit.Distance
		end
		gone += hit.Distance + 0.02
		if gone >= length then
			break
		end
	end
	return math.huge
end
-- every frame. cam = the view, character = the player's own, firing = shot a moment ago, busy = reloading
-- returns the CFrame to put in front of the gun, how far it gave way (0..1), and the same way as move + turn around the pivot (for the arms)
function Wall:step(dt, cam, character, firing, busy)
	local front = self.cfg.front
	local full = AIR - front.Z
	self.rays.FilterDescendantsInstances = { workspace.CurrentCamera, character }
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local lead = root and math.max(0, root.AssemblyLinearVelocity:Dot(cam.LookVector)) * 0.07 or 0 -- running at a wall: start earlier
	local free = math.huge
	for i = 1, 2 do -- from the eye, and from where the barrel is
		local from = i == 1 and cam.Position or cam * V3(front.X, front.Y * 0.6, 0)
		free = math.min(free, roomAhead(from, cam.LookVector, full + lead, self.rays))
	end
	free -= lead
	spring(self.fire, firing and 1 or 0, firing and 7 or 2.2, 1, dt)
	spring(self.work, busy and 1 or 0, 2.4, 1, dt)
	local goal = 0
	if free < full then -- the smallest step that leaves enough room
		goal = 1
		local last = full
		for i = 1, STEPS do
			local need = AIR - (self:at(i / STEPS) * front).Z
			if need <= free then
				goal = (i - clamp((free - need) / math.max(last - need, 1e-4), 0, 1)) / STEPS
				break
			end
			last = need
		end
	end
	spring(self.k, goal, goal > self.k.p and 5.2 or 3.0, 1, dt) -- out of the way quickly, back without a jump
	local k = clamp(self.k.p, 0, 1)
	local cf, p, r = self:at(k)
	return cf, k, p, r
end
function Wall:reset()
	self.k.p, self.k.v, self.fire.p, self.fire.v, self.work.p, self.work.v = 0, 0, 0, 0, 0, 0
end

-- ===== somebody who is not to be shot stands in front of the gun =====
-- He lowers it by himself: the hands sink first, the muzzle follows a moment later and swings to the side, it stays there breathing, and comes back a little quicker.
-- cfg: pivot = point the gun turns around (view space), pos / rot = where it is when it is down
local Sink = {}
Sink.__index = Sink
function GunMotion.sink(cfg)
	return setmetatable({ cfg = cfg, a = { p = 0, v = 0 }, b = { p = 0, v = 0 }, wait = 0 }, Sink)
end
function Sink:step(dt, on) -- returns the CFrame to put in front of the gun and how far down it is (0..1)
	local a, b = self.a, self.b
	spring(a, on and 1 or 0, on and 1.55 or 1.9, on and 0.86 or 0.80, dt)
	self.wait = on == self.was and self.wait + dt or 0
	self.was = on
	if self.wait > 0.045 then
		self.goal = on and 1 or 0
	end
	spring(b, self.goal or 0, on and 1.45 or 1.9, on and 0.78 or 0.74, dt)
	if not on and a.p < 1e-3 and b.p < 1e-3 and math.abs(a.v) < 1e-2 and math.abs(b.v) < 1e-2 then
		return CFrame.identity, 0
	end
	local c = self.cfg
	return GunMotion.around(c.pivot, c.pos * a.p, V3(c.rot.X * a.p * 0.3 + c.rot.X * b.p * 0.7, c.rot.Y * b.p, c.rot.Z * b.p)), clamp(a.p, 0, 1)
end
function Sink:reset()
	self.a.p, self.a.v, self.b.p, self.b.v, self.wait, self.was, self.goal = 0, 0, 0, 0, 0, nil, 0
end

-- ===== loose magazines =====
-- The gun is held close to the eye, there a real fall looks like about 60 studs/s2. Roblox pulls three times harder and a dropped magazine
-- is gone after 3 frames, so most of the pull is held back until it is out of the picture.
function GunMotion.fall(part, velocity, spin, pull)
	part.AssemblyLinearVelocity = velocity
	part.AssemblyAngularVelocity = spin or ZERO
	local a, f = Instance.new("Attachment"), Instance.new("VectorForce")
	a.Parent = part
	f.Attachment0 = a
	f.ApplyAtCenterOfMass = true
	f.RelativeTo = Enum.ActuatorRelativeTo.World
	f.Force = V3(0, part.Mass * (workspace.Gravity - (pull or 75)), 0)
	f.Parent = part
	task.delay(0.35, function()
		f:Destroy()
		a:Destroy()
	end)
end

-- ===== clip =====
-- A played movement besides shooting and reloading: the first draw of a new gun. One at a time, can be dropped any moment.
-- def: from / to = the part of the timeline that is played, pos / rot / hand / part / head = paths, events = { { time, function } }
local Clip = {}
Clip.__index = Clip
function GunMotion.clip()
	return setmetatable({ n = 1 }, Clip)
end
function Clip:play(def, at) -- at = clock time it starts to move (before that it waits in its first pose)
	self.def, self.at, self.n = def, at or os.clock(), 1
end
function Clip:stop()
	self.def = nil
end
function Clip:step(now) -- what plays and where it is, nil when nothing plays
	local d = self.def
	if not d then
		return nil, 0
	end
	local t = (d.from or 0) + math.max(0, now - self.at)
	local e = d.events and d.events[self.n]
	while e and t >= e[1] do
		self.n += 1
		e[2]()
		e = d.events[self.n]
	end
	if t >= d.to then
		self.def = nil
		return nil, 0
	end
	return d, t
end

return GunMotion
