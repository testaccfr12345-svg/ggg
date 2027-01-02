-- THE HIT: a person as a living body (ReplicatedStorage.PeopleLife). Only maths, no parts: PeopleAnim asks it every frame, the lab (anim/lab) runs the same file.
--	local life = Life.new(who)			who = the model of a person (attributes Who, Woman, Old, Seed) or { name, woman, old, seed }
--	local J = life:step(dt, q)			every frame. J = C0 of the joints: root neck rs ls rh lh, J.grip = place of the thing in his hand, J.foot = "l" or "r" in the frame a foot lands
--	life:push(dir, power)				a hit or a shove (space of the root part), he lives
--	life:arrives()					somebody else drew him for a while
-- What he shall do stands in q, everything may be nil:
--	at = CFrame of the root part (its middle 3 studs over the ground), ride = CFrame of the car he sits in: what he stands on moves with it
--	pose = base pose (Life.POSES), act = name (Life.ACTS), actT = seconds since it began, actLen = seconds, gait = calm tired fast wounded_free sneaking run run_scared
--	hold = none knife phone box bag pistol rifle shotgun uzi light lightpistol laptop book key cup paper photo radio coin hat broom umbrella sack shovel, look = Vector3 in the world, mood = calm tired afraid angry cold sad
--	talk = { id, t = seconds since the line began, len = seconds, loud = 0..1, beats = { seconds of the loud words } }, hear = Vector3 of somebody who speaks
--	newer = true: this pose was ordered after the act, it wins as soon as the act is over (else an act like sit_down keeps its own end pose)
--	seat = CFrame of the middle of the seat (its height is where he sits), sit = pose on it, wheel = CFrame of the steering wheel
--	table = height of what lies in front of him (world), door = studs from him to the wall or door in front, back = studs to the wall behind him, touch = { r = Vector3, l = Vector3 } exact places for his hands
--	aim = 0..1, aimAt = Vector3, kick = 0..1, reload = 0..1 (share of the reload), ground = function(x, z, y) -> height of the floor there
-- What comes out: J.root neck rs ls rh lh = C0 of the joints. J.thing = name of what he holds or nil, J.grip = its C0 on the arm J.gripArm ("r" "l"), J.seen = false: not in his hand yet, J.prop = how he holds it
--	J.foot = "l" "r": lands in this frame, J.blink = he blinks now, J.contact = number of the moment of the act that makes a noise, J.newMag = magazine in his left hand (chest space), J.oldTilt
-- HOW IT WORKS: every frame a wish is worked out: belt, chest, head, both hands, both feet. When the wish jumps (another pose, an act begins or is cut off) what he showed a moment ago runs out along the
-- curve of a real reach (inertia, function `jump`): so nothing can ever pop, whatever the others order. Feet stand nailed to the ground and only move by steps.
-- WHERE IT COMES FROM: walks, gestures, sitting down, looks are recorded people (Motion Capture Database of Carnegie Mellon University, free, also in a game that is sold), cut and calmed down in arena/ch1/anim.
-- ONE RULE ABOVE ALL: chest and legs always face the same way. The head turns, the arms work, the whole man steps around.
-- Spaces: stage = the root part on the ground: x right, y up, -z forward, studs. chest = middle of the torso block. Angles in radians, + = up / back, to his left, right side up.
local RS = game:GetService("ReplicatedStorage")
local Clips = require(RS:WaitForChild("PeopleClips"))

local CF, V3, ZERO = CFrame.new, Vector3.new, Vector3.zero
local sin, cos, sqrt, abs, exp, min, max, clamp, atan2, rad, floor, asin, acos, tanh = math.sin, math.cos, math.sqrt, math.abs, math.exp, math.min, math.max, math.clamp, math.atan2, math.rad, math.floor, math.asin, math.acos, math.tanh
local PI, TAU, RAD = math.pi, 2 * math.pi, math.pi / 180

local Life = {}
Life.__index = Life

local SHOULDER, ARM, NEAR = V3(1.5, 0.55, 0), 1.67, 0.40 -- shoulder point in the chest, from there to the end of the hand, so far the arm block may pass it: then no gap can open
local STRAIGHT, PIVOT = 0.04, 0.10 -- the most the chest and a standing foot may be turned away from the way he faces (2.3 and 6 degrees)
local FACE, NOD = rad(68), rad(38) -- how far a head turns, how far it goes up and down
local THING -- what somebody can hold, further down
local NONE = {}

local function wrap(a)
	return (a + PI) % TAU - PI
end
local function mixn(a, b, k)
	return a + (b - a) * k
end
local function smooth(x)
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function ori(v)
	return CFrame.fromOrientation(v.X, v.Y, v.Z)
end

-- ===== springs: the exact solution, so any frame rate gives the same. All people of one frame share its dt: the expensive part is worked out once
local kinds, ready = {}, -1
local function kind(hz, z) -- swings a second, damping (1 = no overshoot)
	local k = { w = hz * TAU, z = z }
	table.insert(kinds, k)
	return k
end
local function prepare(dt)
	ready = dt
	for _, k in ipairs(kinds) do
		local w, z = k.w, k.z
		local e = exp(-z * w * dt)
		if z < 0.999 then
			local wd = w * sqrt(1 - z * z)
			local c, n = cos(wd * dt), sin(wd * dt) / wd
			k.a, k.b, k.c, k.d = (c + z * w * n) * e, n * e, (c - z * w * n) * e, -w * w * n * e
		else
			k.a, k.b, k.c, k.d = (1 + w * dt) * e, dt * e, (1 - w * dt) * e, -w * w * dt * e
		end
	end
end
local function go(s, goal, k) -- s = { p, v }, numbers or Vector3
	local x, v = s.p - goal, s.v
	local p = goal + x * k.a + v * k.b
	s.p, s.v = p, v * k.c + x * k.d
	return p
end
local function num(p)
	return { p = p or 0, v = 0 }
end
local function vec(p)
	return { p = p or ZERO, v = ZERO }
end
local K = {
	amp = kind(1.9, 1), stop = kind(1.5, 1), lean = kind(1.6, 1), body = kind(2.4, 1), turn = kind(1.9, 1), drag = kind(1.7, 0.8), load = kind(0.75, 1), over = kind(2.3, 0.95), thud = kind(2.7, 0.55), floor = kind(1.7, 1),
	eye = kind(5.5, 1), gaze = kind(2.1, 1), follow = kind(1.5, 1), arms = kind(1.15, 0.42), shrug = kind(1.4, 1), push = kind(2.1, 0.75), talk = kind(1.7, 1), nod = kind(2.3, 0.7), kick = kind(5, 0.6), aim = kind(1.9, 1), point = kind(2.6, 1),
}

-- ===== what he showed runs out when the wish jumps
local function channel()
	return { p = ZERO, v = ZERO, o = ZERO, w = ZERO, t = 0, T = nil }
end
local function jump(c, goal, T, wait, shape, speed) -- from now on he goes to `goal`, he is there in T seconds. shape = function(u) -> Vector3: how much of the way is still to go on each axis (1 .. 0). speed = how fast the goal itself moves
	if wait and (wait <= 0 or c.v.Magnitude > 1.5) then -- who moves already does not wait
		wait = nil
	end
	local o, w = c.p - goal, wait and ZERO or c.v
	if speed then
		o, w = o + speed * ready, w - speed
	end
	local toward = o:Dot(w)
	if toward < 0 then -- on his way there already: then he needs less time, or he would shoot past it
		T = min(T, max(-5 * o:Dot(o) / toward, 0.12))
	end
	c.o, c.w, c.t, c.T, c.shape, c.g = o, w, -(wait or 0), T, shape, not (speed or wait) and goal or nil
end
local function flow(c, goal, dt)
	local T = c.T
	if T then
		local g = c.g
		if g and c.t > 0 then -- one picture later: now it shows how fast the goal itself goes
			c.o += goal - g
			c.w -= (goal - g) / dt
			c.g = nil
		end
		c.t += dt
		local u = c.t / T
		if u >= 1 then
			c.T, c.shape = nil, nil
		elseif u <= 0 then
			goal += c.o
		elseif c.shape then
			goal += c.o * c.shape(u)
		else
			local u3 = u * u * u
			goal += c.o * (1 + u3 * (-10 + u * (15 - 6 * u))) + c.w * (T * (u + u3 * (-6 + u * (8 - 3 * u))))
		end
	end
	c.v, c.p = (goal - c.p) / dt, goal
	return goal
end
-- the way of an elbow: a direction. It turns over the ball, never through its middle; from below to above it goes round behind the hand (the arm swings up in front of him)
local function swerve(c, goal, dt, T, wait, back)
	goal = goal.Magnitude > 0.01 and goal.Unit or Vector3.yAxis
	local was = c.p
	if T then
		c.from, c.t, c.T = c.p, -(wait or 0), T
		c.w = c.v
		c.over = c.p:Dot(goal) < -0.2 and back or nil
	end
	T = c.T
	if T then
		c.t += dt
		local u = c.t / T
		if u >= 1 then
			c.T, c.from = nil, nil
		else
			u = clamp(u, 0, 1)
			local u3 = u * u * u
			local on = c.w * (T * (u + u3 * (-6 + u * (8 - 3 * u)))) -- it was moving: that runs out too
			u = u3 * (10 + u * (6 * u - 15))
			local a, b = c.from, goal
			if c.over then
				local m = c.over
				a, b = a:Lerp(m, u), m:Lerp(b, u)
			end
			local n = a:Dot(b)
			if n < 0.995 and n > -0.995 then
				local w = acos(clamp(n / (a.Magnitude * b.Magnitude), -1, 1))
				a = a.Unit * (sin((1 - u) * w) / sin(w)) + b.Unit * (sin(u * w) / sin(w))
			else
				a = a:Lerp(b, u)
			end
			a += on
			goal = a.Magnitude > 0.05 and a.Unit or goal
		end
	end
	c.v = (goal - was) / dt
	if c.v.Magnitude > 9 then
		c.v = c.v.Unit * 9
	end
	c.p = goal
	return goal
end

-- ===== keyed curves: { seconds, value, "rest" }: passes through every key with the speed of its neighbours, "rest" = stands still there
local Curve = {}
Curve.__index = Curve
local function curve(keys)
	local n, none = #keys, keys[1][2] * 0
	local m = {}
	for i = 1, n do
		local k, a, b = keys[i], keys[i - 1], keys[i + 1]
		if not a or not b or k[3] then
			m[i] = none
		else
			local da, db = k[1] - a[1], b[1] - k[1]
			m[i] = ((k[2] - a[2]) / da * db + (b[2] - k[2]) / db * da) / (da + db)
		end
	end
	return setmetatable({ k = keys, m = m, n = n, i = 1 }, Curve)
end
function Curve:at(t)
	local k, n, i = self.k, self.n, self.i
	if t <= k[1][1] then
		return k[1][2]
	elseif t >= k[n][1] then
		return k[n][2]
	end
	if i >= n or t < k[i][1] then
		i = 1
	end
	while t > k[i + 1][1] do
		i += 1
	end
	self.i = i
	local a, b = k[i], k[i + 1]
	local d = b[1] - a[1]
	local u = (t - a[1]) / d
	local u2, u3 = u * u, u * u * u
	return a[2] * (2 * u3 - 3 * u2 + 1) + self.m[i] * ((u3 - 2 * u2 + u) * d) + b[2] * (3 * u2 - 2 * u3) + self.m[i + 1] * ((u3 - u2) * d)
end
Life.curve = curve

-- ===== from the numbers of a pose to the blocks =====
-- An arm: its end at the hand, it lies along his forearm (e = way from the hand to the elbow), but always runs over the shoulder. So bent arms look bent and no shoulder ever stands open
local function armDir(hand, sh, e, near) -- near: a spot may let its arm pass the shoulder further (hand at the ear)
	near = near or NEAR
	local d = sh - hand
	local n = d.Magnitude
	if n < 0.05 then
		return e.Unit
	end
	d /= n
	e = e.Magnitude > 0.05 and e.Unit or d
	if n <= near then
		return e
	end
	local c = clamp(e:Dot(d), -1, 1)
	local side = e - d * c
	local m = side.Magnitude
	if m < 1e-4 then
		return d
	end
	local most = asin(near / n * smooth((c + 0.55) / 0.75)) -- the widest angle: none at all when the elbow points away from the shoulder
	if most < 1e-3 then
		return d
	end
	local a = most * tanh(acos(c) / most) -- comes to it softly
	return d * cos(a) + side * (sin(a) / m)
end
local function lay(hand, u, right)
	local x = right - u * right:Dot(u)
	if x.Magnitude < 0.2 then
		x = Vector3.zAxis - u * u.Z
	end
	return CFrame.fromMatrix(hand + u, x.Unit, u)
end
-- how high the hip can be over a foot that stands dx, dz away: a straight leg that rolls over the edge of its sole
local function reach(dx, dz)
	local d2 = min(dx * dx + dz * dz, 3.4)
	local d = 1 - 0.5 * (1 - sqrt(1 - d2 * 0.25)) / max(sqrt(d2), 0.1)
	return sqrt(4 - d2 * d * d) + 0.25 * d * (abs(dx) + abs(dz))
end
-- A leg: it runs through the hip and stands on the lowest edge of its sole (heel, flat, toes), like a real foot rolls. A bent knee = the block slides up into him. lie = 0..1: the shin lies on the ground behind him
local function leg(hx, hy, hz, fx, fy, fz, yaw)
	local s, c = sin(yaw), cos(yaw)
	local ex, ez, h = hx - fx, hz - fz, max(hy - fy, 0.05)
	local d = sqrt(ex * ex + ez * ez)
	if d > 1e-4 then
		ex, ez = ex / d, ez / d
	else
		ex, ez = 0, -1
	end
	local rd, kd = c * ex - s * ez, s * ex + c * ez
	local w = 0.5 * (abs(rd) + abs(kd))
	local far = d - w
	local n = sqrt(h * h + far * far)
	local tip = min(atan2(far, h) + asin(min(1, w / n)), 1.46)
	local ts, tc = sin(tip), cos(tip)
	local along, high = w - w * tc + ts, w * ts + tc
	return CF(fx + ex * along, fy + high, fz + ez * along, rd * ex * tc + kd * ez, ex * ts, kd * ex * tc - rd * ez, -rd * ts, tc, -kd * ts, rd * ez * tc - kd * ex, ez * ts, kd * ez * tc + rd * ex)
end

-- ===== moods: how much of everything
-- air = breaths a second, deep = studs, chin = he carries his head so (up), stoop = chest (back), look = how long he looks at one thing, stir = how often he shifts his weight, talk = gestures: how often, how big
local MOOD = {
	calm = { air = 0.23, deep = 0.012, chin = -0.03, stoop = -0.01, look = 1, stir = 1.35, often = 0.60, big = 0.65 },
	tired = { air = 0.21, deep = 0.017, chin = -0.17, stoop = -0.09, look = 1.5, stir = 1.62, often = 0.33, big = 0.47 },
	afraid = { air = 0.42, deep = 0.016, chin = -0.02, stoop = -0.05, look = 0.45, stir = 0.81, often = 0.54, big = 0.43 },
	angry = { air = 0.33, deep = 0.016, chin = -0.07, stoop = -0.07, look = 1.2, stir = 0.94, often = 0.96, big = 0.79 },
	cold = { air = 0.19, deep = 0.009, chin = 0.02, stoop = 0.01, look = 2.2, stir = 3.24, often = 0.24, big = 0.50 },
	sad = { air = 0.19, deep = 0.018, chin = -0.24, stoop = -0.10, look = 1.6, stir = 2.03, often = 0.27, big = 0.40 },
}

-- ===== a new person =====
function Life:dice(a, b) -- his own luck, so that no two move alike
	self.luck = self.luck * 48271 % 2147483647
	return a + (b - a) * (self.luck / 2147483647)
end
local function boot(side)
	-- x y z yaw = where it stands (stage). air = it flies: from (sx sy sz syaw) to (gx gy gz gyaw), s = how far on the way, left = seconds until it lands. p = its place in his stride: 0 = the heel lands, above duty = in the air
	return { side = side, x = 0.5 * side, y = 0, z = 0, yaw = 0, air = false, s = 0, left = 0, up = 0, lift = 0.1, p = 0, sx = 0, sy = 0, sz = 0, syaw = 0, gx = 0, gy = 0, gz = 0, gyaw = 0, walks = false, spot = false, fresh = false, ox = 0, oz = 0, oyaw = 0, toe = 0 }
end
function Life.new(who)
	local isModel = typeof(who) == "Instance"
	local name = isModel and (who:GetAttribute("Who") or who.Name) or who and who.name or "?"
	local get = function(key, short)
		if isModel then
			return who:GetAttribute(key)
		end
		return who and who[short]
	end
	local seed = get("Seed", "seed")
	if not seed then
		seed = 7
		for i = 1, #name do
			seed = (seed * 31 + string.byte(name, i)) % 1000003
		end
		if isModel and who.Parent then
			seed += floor((who:GetPivot().Position.X * 7 + who:GetPivot().Position.Z * 13) % 1000)
		end
	end
	local self = setmetatable({ luck = floor(abs(seed) * 7919) % 2147483645 + 1, name = name }, Life)
	for _ = 1, 4 do
		self:dice(0, 1)
	end
	self.way = Life.PEOPLE[name] or {} -- how this person carries himself
	self.woman = get("Woman", "woman") == true or self.way.woman or string.sub(name, 1, 5) == "CIV_F"
	self.old = get("Old", "old") == true or self.way.old or false
	self.fresh, self.t, self.at = true, self:dice(0, 60), nil
	self.pace, self.lung = self:dice(0.96, 1.05), self:dice(0.92, 1.1)
	self.alive = 1
	self.chin, self.tilt, self.hang = self:dice(-0.03, 0.02) + (self.way.chin or 0), self:dice(-0.03, 0.03), self:dice(-0.03, 0.05)
	-- where he is and how he goes
	self.r, self.l = boot(1), boot(-1)
	self.ux, self.uz, self.wx, self.wz, self.lx, self.lz, self.turn = 0, 0, 0, 0, 0, 0, 0
	self.go, self.ph, self.amp, self.rest, self.hurry, self.wait, self.back = false, 0, num(), 9, 1, 0, false
	self.sx, self.sz, self.stay, self.lead, self.aside = 0, 0, 0, 1, 0 -- he came to a stop beside the root part
	self.face, self.off = num(), 0 -- where chest and legs point (stage), off = how far he turned away from the root part by himself
	self.gaits, self.mixN = {}, {} -- [name] = how much of this walk
	self.wave = table.create(#Clips.WAVES, 0)
	self.num = { low = 0, wide = 0, back = 0, beat = 0, most = 0, duty = 0, long = 0, lift = 0, lean = 0, look = 0, toe = 0, off = 0, dutyl = 0, v = 0 }
	self.flightWay, self.flightHigh = table.create(13, 0), table.create(13, 0)
	self.bx, self.bz, self.overX, self.overZ, self.thud, self.duck, self.floor = num(), num(), num(), num(), num(), 0, num()
	self.load, self.leg, self.legAt = num(), self:dice(0, 1) < 0.5 and -0.9 or 0.9, self:dice(4, 9)
	self.air, self.airRate, self.deep, self.puff = self:dice(0, 6), 0.23, 0.012, 0
	self.swing = vec() -- hanging arms stay behind when he starts and come past when he stops
	self.shove, self.loose = vec(), 0 -- a push
	self.aimUp, self.aimY, self.aimP, self.gunHead = num(), num(), num(), vec()
	-- the seven things that are blended
	self.hip, self.tor, self.head, self.hr, self.er, self.hl, self.el = channel(), channel(), channel(), channel(), channel(), channel(), channel()
	self.aHip, self.aTor, self.aHead, self.actWas = channel(), channel(), channel(), 0
	self.reachHip, self.reachTor = channel(), channel()
	self.srcR, self.srcL, self.rollR, self.rollL = nil, nil, { off = 0 }, { off = 0 }
	-- eyes
	self.eye = { y = 0, p = 0, y0 = 0, p0 = 0, y1 = 0, p1 = 0, t = 1, T = 1, dip = 0, wait = 0 }
	self.lookAt, self.glanceY, self.glanceP, self.saw = self:dice(1, 3), 0, 0, nil
	-- acting
	self.poseName, self.pose, self.poseT = nil, nil, 9
	self.said, self.v0, self.say = nil, table.create(6, 0), { right = {}, left = {} }
	self.nod, self.sayH, self.sayC, self.sayI = vec(), vec(), vec(), vec()
	self.b, self.J = {}, { root = CFrame.identity, neck = CFrame.identity, rs = CFrame.identity, ls = CFrame.identity, rh = CFrame.identity, lh = CFrame.identity }
	return self
end

-- a hit or a shove, he lives: dir in the space of the root part
function Life:push(dir, power)
	local d = V3(dir.X, 0, dir.Z)
	if d.Magnitude > 0.05 then
		self.shove.v += d.Unit * (2.6 * clamp(power or 1, 0.3, 2))
		self.thud.v -= 1.2
	end
end
function Life:arrives() -- somebody else drew him for a while: he finds his feet again, the caller blends
	self.fresh = true
end

-- ===== every frame =====
function Life:step(dt, q)
	dt = clamp(dt, 0.001, 0.2)
	if dt ~= ready then
		prepare(dt)
	end
	local b = self.b
	b.q = q
	self:arrive(dt, q, b)
	self:choose(dt, q, b)
	self:gait(dt, q, b)
	self:walk(dt, q, b)
	self:speak(dt, q, b)
	self:gaze(dt, q, b)
	self:body(dt, q, b)
	self:hands(dt, q, b)
	self:legs(dt, q, b)
	self.fresh = false
	local J, act, t = self.J, b.act, b.at
	J.seen = not act or not (act.shows and t < act.shows or act.hides and t > act.hides)
	J.prop = b.pose.prop
	J.contact = nil
	if act then
		for _, k in ipairs(act.prop or NONE) do
			if t >= k[1] then
				J.prop = k[2]
			end
		end
		for i, c in ipairs(act.contact or NONE) do -- the moment that makes a noise
			if t >= c and (self.struck or 0) < i and t < c + 0.25 then
				J.contact, self.struck = i, i
			end
		end
		J.act = act.name
	else
		J.act = nil
	end
	return J
end

-- ----- the ground moves under him: what stands on it stays where it is -----
local function carry(c, dx, dy, dz, ca, sa)
	local p = c.p
	local px, pz = p.X - dx, p.Z - dz
	c.p = V3(px * ca + pz * sa, p.Y - dy, pz * ca - px * sa)
end
function Life:arrive(dt, q, b)
	self.t += dt
	local at = q.at
	if q.ride then
		at = q.ride:ToObjectSpace(at)
	end
	local was, dx, dy, dz, a = self.at, 0, 0, 0, 0
	self.at = at
	if was and not self.fresh then
		local rel = was:ToObjectSpace(at)
		local look = rel.LookVector
		dx, dy, dz, a = rel.X, rel.Y, rel.Z, -atan2(-look.X, -look.Z)
		if dx * dx + dz * dz > 16 or abs(dy) > 5 then -- somebody put him somewhere else
			self.fresh, dx, dy, dz, a = true, 0, 0, 0, 0
		end
	end
	local ca, sa = cos(a), sin(a)
	b.ca, b.sa, b.dx, b.dz, b.da, b.dy = ca, sa, dx, dz, a, dy
	for i = 1, 2 do
		local f = i == 1 and self.r or self.l
		local x, z = f.x - dx, f.z - dz
		f.x, f.z, f.y, f.yaw = x * ca + z * sa, z * ca - x * sa, f.y - dy, f.yaw + a
		x, z = f.sx - dx, f.sz - dz
		f.sx, f.sz, f.sy, f.syaw = x * ca + z * sa, z * ca - x * sa, f.sy - dy, f.syaw + a
		x, z = f.gx - dx, f.gz - dz
		f.gx, f.gz, f.gy, f.gyaw = x * ca + z * sa, z * ca - x * sa, f.gy - dy, f.gyaw + a
	end
	if not b.flies then
		self.floor.p -= dy
	end
	self.face.p += a
	local x, z = self.sx - dx, self.sz - dz
	if self.go then -- walking he goes with the root part, standing he stands where he stands
		x, z = self.sx, self.sz
	end
	self.sx, self.sz = x * ca + z * sa, z * ca - x * sa
	if not self.go then
		carry(self.hip, dx, dy, dz, ca, sa)
		carry(self.hr, dx, dy, dz, ca, sa)
		carry(self.hl, dx, dy, dz, ca, sa)
		self.tor.p += V3(0, a, 0)
		self.head.p += V3(0, a, 0)
	end
	-- how fast he goes: out of the way of the root part, smoothed (a shaky network must not shake him)
	local vx, vz = dx / dt, dz / dt
	vx, vz = vx * ca + vz * sa, vz * ca - vx * sa
	self.ux, self.uz = self.ux * ca + self.uz * sa, self.uz * ca - self.ux * sa
	self.wx, self.wz = self.wx * ca + self.wz * sa, self.wz * ca - self.wx * sa
	self.lx, self.lz = self.lx * ca + self.lz * sa, self.lz * ca - self.lx * sa
	if self.fresh and q.vel then
		self.ux, self.uz, self.wx, self.wz = q.vel.X, q.vel.Z, q.vel.X, q.vel.Z
		vx, vz = q.vel.X, q.vel.Z
	end
	local k = 1 - exp(-16 * dt)
	self.ux, self.uz = mixn(self.ux, vx, k), mixn(self.uz, vz, k)
	k = 1 - exp(-4.5 * dt)
	self.wx, self.wz = mixn(self.wx, vx, k), mixn(self.wz, vz, k)
	self.turn += (-a / dt - self.turn) * (1 - exp(-12 * dt))
	b.vx, b.vz = vx, vz
	b.speed = sqrt(self.ux * self.ux + self.uz * self.uz)
	b.now = b.speed -- the raw one trembles
end

-- ----- what he shall do: base pose, act, mood -----
local HOLDS = { box = "carry_box", bag = "carry_bag", rifle = "rifle_low", shotgun = "shotgun_low", uzi = "uzi_low", light = "light_low", book = "read", paper = "read", photo = "read", sack = "carry_sack", shovel = "shovel", cup = "carry_things", radio = "carry_things", hat = "carry_things", umbrella = "umbrella", broom = "sweep" }
function Life:choose(dt, q, b)
	local mood = MOOD[q.mood] or MOOD.calm
	b.mood, b.moodName = mood, MOOD[q.mood] and q.mood or "calm"
	-- the act
	local act, name = q.act and Life.ACTS[q.act], q.pose
	local hold = q.hold ~= "none" and q.hold or nil
	if not act and q.act and Life.POSES[q.act] then
		name = q.act
	end
	local t, len = q.actT or 0, nil
	if act then
		len = q.actLen or act.len
		if act.lasts then -- stays until somebody ends it
			len = q.actLen or 1e9
		end
		if t >= len and not act.pose then
			act = nil
		end
	end
	if act and act.pose then -- an act that ends in another base pose. A pose that was ordered after it wins as soon as it is over
		if t >= (act.at or 0) and not (q.newer and t >= len) then
			name = type(act.pose) == "function" and act.pose(q, name) or act.pose
		end
		if t >= len then
			act = nil
		end
	end
	if act then -- time in the act: stretched, or held in the middle, so that it is as long as they want it
		local own = act.len
		if act.hold and len > own then
			local h1, h2 = act.hold[1], act.hold[2]
			local over = len - own
			if t > h1 then
				t = t < h1 + over and h1 or max(h1, t - over)
				if t > h1 and h2 then
					t = max(t, h1)
				end
			end
		elseif len ~= own and len < 1e8 then
			t *= own / len
		end
	end
	if act ~= self.act or act and t < (self.actT or 0) - 0.05 then
		self.act, self.actId, self.stepsDone, self.struck = act, (self.actId or 0) + 1, 0, 0
		if act and act.shifts then
			self.legAt = 0
		end
		self.actSide, self.actOther = self:dice(0, 1) < 0.5 and -1 or 1, false
		if act and not act.gives and (act.swap or act.r and not act.l and hold and not act.thing and not act.shows and not act.hides) then -- the hand that is free
			local T = THING[hold]
			b.busyR = T ~= nil and T.arm == "r"
			self.actSide = (b.busyR and not act.aimed) and -1 or 1
			if act.aimed and q.look then -- with the arm on that side
				local d = self.at:PointToObjectSpace(q.ride and q.ride:PointToObjectSpace(q.look) or q.look)
				self.actSide = d.X > 0.35 * abs(d.Z) and 1 or d.X < -0.25 * abs(d.Z) and -1 or b.busyR and -1 or 1
			end
			self.actOther = self.actSide < 0
		elseif act and act.gives and hold and THING[hold] then -- the hand that has it
			self.actOther = THING[hold].arm == "l"
		end
	end
	self.actT, b.act, b.at = act and t or nil, act, t
	b.thing = act and act.thing or hold
	if act and act.stamps then -- he stamps
		local st = act.stamps[self.stepsDone + 1]
		if st and t >= st[2] then
			self.stepsDone += 1
			local f = st[1] > 0 and self.r or self.l
			if not f.air and not self.go then
				self:lift(f, 0.24, 0.34, false, true)
			end
		end
	end
	if act and act.step then
		local st = act.step[self.stepsDone + 1]
		if st and t >= st[1] then
			self.stepsDone += 1
			local c, n, m = cos(self.face.p), sin(self.face.p), act.mirror and self.actSide or 1
			self.sx, self.sz, self.stay = self.sx + st[2] * m * c + st[3] * n, self.sz + st[3] * c - st[2] * m * n, 1e4
			self.off, self.offRoot, self.lost = wrap(self.off + st[4] * RAD * m), 0, 0
		end
	end
	-- the base pose
	if not name and q.seat then
		name = "sit_chair"
	end
	if hold and (not name or name == "stand") then -- he stands with it like one stands with it
		name = HOLDS[hold]
	end
	if (not name or name == "stand") and self.way.stand and not b.walks then
		name = self.way.stand
	elseif name == "sit_chair" and self.way.sit then
		name = self.way.sit
	end
	local pose = Life.POSES[name or "stand"] or Life.POSES.stand
	b.thing = b.thing or pose.thing
	if q.seat and pose.upper then
		pose = Life.sitWith(pose, Life.POSES[q.sit or "sit_chair"])
	end
	b.changed = pose ~= self.pose
	if b.changed then
		self.before, self.pose, self.poseT = self.pose, pose, 0
	else
		self.poseT += dt
	end
	b.pose = pose
	b.flies = act and act.flies or pose.hangs or false
	-- what his hands do when they have nothing to do: now this, now that
	self.armsAt = (self.armsAt or self:dice(1, 5)) - dt
	if self.said and self.arms and (self.arms.name == "cross" or self.arms.name == "back" or self.arms.name == "front") then -- he talks with his hands: they come out
		self.arms, self.armsAt = nil, self:dice(4, 9)
	elseif self.armsAt <= 0 then
		local list = self.way.arms or self.woman and Life.LIKES.woman or Life.LIKES[b.moodName] or Life.LIKES.calm
		local n = list[floor(self:dice(1, #list + 0.999))]
		self.arms = n ~= "hang" and Life.ARMS[n] or nil
		self.armsAt = self:dice(9, 24) * mood.stir
	end
	-- where it is: a seat, a place on the ground, or his own feet
	local low = pose.kind ~= "stand"
	local seat = low and q.seat
	b.fixed, b.seated = low, seat and true or false
	if seat then
		if q.ride then
			seat = q.ride:ToObjectSpace(seat)
		end
		local s = self.at:ToObjectSpace(seat)
		local look = s.LookVector
		b.fx, b.fz, b.fyaw, b.fy = s.X, s.Z, atan2(-look.X, -look.Z), s.Y + 3
	else
		b.fx, b.fz, b.fyaw, b.fy = self.sx, self.sz, self.off, pose.kind == "seat" and not pose.floor and 1.6 or 0
	end
	-- breath: deep and quick after running, slow when he is calm
	local ease = 1 - exp(-2 * dt)
	local work = b.speed > 8 and 1 or b.speed > 4.5 and 0.35 or 0
	self.puff += (work - self.puff) * (1 - exp(-dt * (work > self.puff and 0.3 or 0.10)))
	self.airRate += (mood.air + 0.5 * self.puff - self.airRate) * ease
	self.deep += (mood.deep * (1 + 2 * self.puff) - self.deep) * ease
	self.air += dt * self.airRate * self.lung
	local w = self.air * TAU
	self.alive += ((pose.still and 0 or 1) - self.alive) * (1 - exp(-1.6 * dt)) -- he does not move any more
	b.breath = (sin(w) + 0.22 * sin(2 * w + 0.6)) * self.alive -- in is quicker than out
end

-- ----- which walk, and what his body does with every stride -----
local WAVES = Clips.WAVES
local NW = #WAVES
local AT = {}
for i, n in ipairs(WAVES) do
	AT[n] = i
end
function Life:gaitName(q, b)
	local v, w = b.speed, self.woman
	local name = q.gait
	if not name then
		local mood = b.moodName
		if v > 7.2 then
			name = mood == "afraid" and "run_scared" or "run"
		elseif v > 4.1 then
			name = "fast"
		elseif mood == "tired" or mood == "sad" then
			name = "tired"
		else
			name = "calm"
		end
	elseif v > 8.5 and name ~= "run" and name ~= "run_scared" then
		name = "run"
	elseif v < 6 and (name == "run" or name == "run_scared") then
		name = "fast"
	end
	if self.old and (name == "calm" or name == "tired" or name == "fast" and v < 3.6) then
		name = "old"
	end
	if w and Clips.GAITS[name .. "_w"] then
		name = name .. "_w"
	end
	return Clips.GAITS[name] and name or "calm"
end
function Life:gait(dt, q, b)
	local G, mix = Clips.GAITS, self.gaits
	local name = self:gaitName(q, b)
	if self.only == name and not self.go and self.amp.p < 0.002 and b.speed < 0.5 and not self.fresh then -- he stands: nothing of a walk is seen
		b.g, b.run = self.num, 0
		return
	end
	local k = self.fresh and 1 or 1 - exp(-(b.speed > 0.4 and 4.5 or 2) * dt)
	local tot, only = 0, name
	mix[name] = mix[name] or 0
	for n, w in pairs(mix) do
		w += ((n == name and 1 or 0) - w) * k
		if w < 0.004 and n ~= name then
			mix[n] = nil
		else
			mix[n] = w
			tot += w
			only = n == name and only or nil
		end
	end
	self.only = only
	local N, W, way, high = self.num, self.wave, self.flightWay, self.flightHigh
	for key in pairs(N) do
		N[key] = 0
	end
	for i = 1, NW do
		W[i] = 0
	end
	for i = 1, 13 do
		way[i], high[i] = 0, 0
	end
	local ph = TAU * self.ph
	local c1, s1 = cos(ph), sin(ph)
	local c2, s2 = c1 * c1 - s1 * s1, 2 * s1 * c1
	local c3, s3, c4, s4 = c2 * c1 - s2 * s1, s2 * c1 + c2 * s1, c2 * c2 - s2 * s2, 2 * s2 * c2
	for n, w in pairs(mix) do
		w /= tot
		local g = G[n]
		for key in pairs(N) do
			N[key] += w * (g[key] or key == "dutyl" and g.duty or key == "off" and 0.5 or 0)
		end
		for i = 1, 13 do
			way[i] += w * g.way[i]
			high[i] += w * g.high[i]
		end
		for i = 1, NW do
			local h = g.h[i]
			W[i] += w * (h[1] + h[2] * c1 + h[3] * s1 + h[4] * c2 + h[5] * s2 + h[6] * c3 + h[7] * s3 + h[8] * c4 + h[9] * s4)
		end
	end
	b.g = N
	b.run = smooth((b.speed - 6) / 4)
end

-- ----- steps -----
local function along(t, s) -- 13 keys from 0 to 1, a smooth line through them
	local x = clamp(s, 0, 1) * 12
	local i = min(floor(x), 11)
	local u = x - i
	local p1, p2 = t[i + 1], t[i + 2]
	local p0, p3 = t[i] or 2 * p1 - p2, t[i + 3] or 2 * p2 - p1
	return p1 + 0.5 * u * (p2 - p0 + u * (2 * p0 - 5 * p1 + 4 * p2 - p3 + u * (3 * (p1 - p2) + p3 - p0)))
end
local SPOT = { 0, 0.02, 0.07, 0.15, 0.26, 0.385, 0.51, 0.635, 0.75, 0.855, 0.935, 0.985, 1 } -- one step on the spot
local SPOT_HIGH = { 0, 0.30, 0.62, 0.86, 0.98, 1, 0.94, 0.80, 0.62, 0.42, 0.24, 0.09, 0 }
function Life:lift(f, left, lift, walks, spot) -- takes a foot off the ground
	f.air, f.s, f.left, f.lift, f.walks, f.spot, f.fresh, f.turn, f.falls = true, 0, left, lift, walks, spot, true, nil, false
	f.sx, f.sy, f.sz, f.syaw = f.x, f.y, f.z, f.yaw
end
function Life:home(f, b) -- where this foot belongs when he stands (or sits), seen from his place: right, back, turn
	local feet, side = b.pose.feet, f.side
	local e = feet and (side > 0 and feet.r or feet.l)
	if e then
		if b.pose.kind == "seat" then -- in front of the seat, as far as his legs reach
			local h = b.fy + b.pose.hip.Y - b.floorNow
			return e[1], b.pose.hip.Z - sqrt(max(0.10, 3.88 - h * h)) + e[2], e[3]
		end
		return e[1], e[2], e[3] or -side * 0.08
	end
	local front = side * self.lead < 0
	return side * ((self.woman and 0.44 or 0.52) + (front and 0 or 0.03)) + f.ox, (front and -0.13 or 0.13) + f.oz, -side * (front and 0.07 or 0.15) + f.oyaw
end
function Life:walk(dt, q, b)
	local r, l, g, J = self.r, self.l, b.g, self.J
	local ux, uz, speed, run = self.ux, self.uz, b.speed, b.run
	local wspeed = sqrt(self.wx * self.wx + self.wz * self.wz)
	J.foot = nil
	b.floorNow = self.floor.p
	local walks, stop = self.go, false
	local beat = max(speed, 0.85 * wspeed, 1)
	local rate = min(0.5 * g.beat * sqrt(beat) * self.pace, 0.5 * g.most) -- strides (two steps) a second
	-- sideways he makes quick short steps
	local ch, sh = cos(self.face.p), sin(self.face.p)
	local asideNow = speed > 0.8 and abs(ux * ch - uz * sh) / speed or 0
	self.aside += (smooth((asideNow - 0.45) / 0.4) - self.aside) * (1 - exp(-10 * dt))
	rate = min(rate * (1 + 0.45 * self.aside * (1 - run)), 0.5 * g.most + 0.3)
	local dutyR = min(g.duty, g.long * (1 - 0.35 * self.aside) * rate / beat)
	local dutyL = min(g.dutyl, dutyR)
	if b.flies then -- no ground under him: the feet go with him, one in front, one behind
		self.flown = (self.flew and self.flown or 0) + dt
		local w = smooth(self.flown / 0.14) -- he pushes off, then they leave the ground
		local k = (1 - exp(-13 * dt)) * w
		self.fallV = (self.fallV or 0) + (b.dy / dt - (self.fallV or 0)) * (1 - exp(-20 * dt))
		for i = 1, 2 do
			local f, side = i == 1 and r or l, i == 1 and 1 or -1
			local tx, ty, tz = side * 0.42, side > 0 and 0.50 or 0.58, side > 0 and -1.02 or 1.18
			if b.pose.hangs or b.act and b.act.dangles then -- they dangle
				tx, ty, tz = side * 0.46, 0.05, 0.16 + 0.24 * side * sin(self.t * 2.3 + side) + 0.12 * sin(self.t * 1.1)
			end
			tx, tz = tx * ch + tz * sh, tz * ch - tx * sh
			local x, y, z = f.x + (b.dx * b.ca + b.dz * b.sa) * w, f.y + f.up + b.dy * w, f.z + (b.dz * b.ca - b.dx * b.sa) * w -- the ground is not under them any more
			f.up = y + (ty - y) * k
			f.x, f.z, f.y, f.yaw, f.air = x + (tx - x) * k, z + (tz - z) * k, 0, self.face.p + wrap(f.yaw - self.face.p) * (1 - k), true
		end
		self.flew, self.go, self.sx, self.sz = true, true, 0, 0
		b.goal, b.face, b.walks, b.rate, b.duty = 0, go(self.face, 0, K.body), true, rate, dutyR
		b.gait, b.floor = clamp(go(self.amp, 0.25, K.amp), 0, 1), go(self.floor, 0, K.body)
		return
	elseif self.flew then -- down again: his knees take it
		self.flew = nil
		local v = clamp((self.fallV or 0) * 0.8, -11, 0)
		self.floor.p, self.floor.v = self.floor.p - v * dt, self.floor.v + v
		for i = 1, 2 do
			local f = i == 1 and r or l
			f.y, f.up = f.up, 0
			self:lift(f, i == 1 and 0.07 or 0.30, 0.02, true, false)
			f.falls = true
		end
		self.ph = 0.97
	end
	-- does he walk?
	if self.fresh then
		walks = speed > 1 and not b.fixed
		if walks then
			self.ph = self:dice(0, 1)
		end
	elseif b.fixed then
		stop, walks = walks, false
	elseif walks and speed < 0.55 and wspeed < 1.9 then
		walks, stop = false, true
	elseif not walks and speed > 0.75 and wspeed > 0.10 then
		walks = true
		local fx, fz = ux / speed, uz / speed
		if r.air then
			self.ph = dutyR + r.s * (1 - dutyR)
		elseif l.air then
			self.ph = dutyL + l.s * (1 - dutyL) + g.off
		else -- which foot goes first: the one behind, else the one that carries nothing, sideways the one on that side
			local out = fx * ch - fz * sh
			local late = (l.x - r.x) * fx + (l.z - r.z) * fz -- above 0 = the right one is behind
			local first = late > 0.16 and r or late < -0.16 and l or self.load.p > 0 and l or r
			if abs(out) > 0.75 then
				first = out > 0 and r or l
			end
			self.ph = first == r and dutyR or dutyL + g.off
			self.hurry = 1.25
		end
	end
	if stop then -- he stops over the foot that lands, the other one closes up: he stands a bit further than the root part
		local dx, dz = self.wx / max(wspeed, 0.1), self.wz / max(wspeed, 0.1)
		local ax, az, bx, bz = r.x, r.z, l.x, l.z
		if r.air then
			ax, az, r.left = r.gx, r.gz, clamp((1 - r.p) / rate, 0.12, 0.45)
		elseif l.air then
			bx, bz, l.left = l.gx, l.gz, clamp((1 - l.p) / rate, 0.12, 0.45)
		end
		local first, px, pz = r, ax, az
		if bx * dx + bz * dz > ax * dx + az * dz then
			first, px, pz = l, bx, bz
		end
		self.lead = first.side < 0 and 1 or -1 -- that one is in front now
		local hx, hz = self:home(first, b)
		local over = b.fixed and 0 or clamp((px - hx * ch - hz * sh) * dx + (pz - hz * ch + hx * sh) * dz, 0, b.pose.exact and 0.1 or 0.45)
		self.sx, self.sz, self.stay, self.wait = dx * over, dz * over, b.pose.exact and 0.4 or 1e4, 0
		self.leg, self.legAt = -first.side * self:dice(0.7, 1), self:dice(5, 10)
	end
	self.go = walks
	self.rest = walks and 0 or self.fresh and 9 or self.rest + dt
	self.hurry = 1 + (self.hurry - 1) * exp(-2.5 * dt)

	-- he turns: where he wants to face. Walking the root part leads, standing maybe something beside him
	local goal = b.fixed and b.fyaw or self.off
	if walks then
		self.off = 0
		goal = 0
		local d = wrap(atan2(-ux, -uz)) -- his way, seen from the root part
		self.back = speed > 0.6 and abs(d) > (self.back and 1.6 or 1.95) -- he walks backwards
	end
	b.goal = goal
	local wide, aft = b.pose.wide or mixn(g.wide, max(g.wide, 0.5), self.aside), g.back * (self.back and -0.6 or 1)
	local turns = smooth((abs(wrap(goal - self.face.p)) + 0.12 * abs(self.turn) - 0.15) / 0.35)
	if walks then
		self.ph = (self.ph + rate * self.hurry * dt) % 1
	end
	local cg, sg = cos(goal), sin(goal)
	local ox, oz = b.fixed and b.fx or self.sx, b.fixed and b.fz or self.sz
	local order = b.pose.order
	if b.changed then
		self.orderAt = order and not self.fresh and 1 or nil
	end
	local step = self.orderAt and order and order[self.orderAt]
	for i = 1, 2 do
		local f, o = i == 1 and r or l, i == 1 and l or r
		local side, duty = f.side, i == 1 and dutyR or dutyL
		local hx, hz, hyaw = self:home(f, b)
		local homeX, homeZ, homeYaw = hx * cg + hz * sg + ox, hz * cg - hx * sg + oz, goal + hyaw
		if self.fresh then
			f.x, f.z, f.yaw, f.air, f.up = homeX, homeZ, homeYaw, false, 0
			f.y = b.pose.kind == "floor" and b.fy or self:ground(q, homeX, homeZ, 0)
		end
		if walks then
			homeX, homeZ, homeYaw = side * wide * ch + aft * sh, aft * ch - side * wide * sh, self.face.p - side * g.toe
			hyaw = -side * g.toe
			local p = (self.ph - (i == 1 and 0 or g.off)) % 1
			f.p = p
			local far = -(f.x * ux + f.z * uz) / max(speed, 0.1)
			if f.air then
				if not f.walks then -- a step on the spot becomes a step on his way
					f.walks, f.spot = true, false
				end
				f.left = p < duty and 0 or (1 - p) / (rate * self.hurry)
			elseif p >= duty and p < duty + 0.6 * (1 - duty) and (run > 0.3 or not o.air) then
				self:lift(f, (1 - p) / (rate * self.hurry), g.lift, true, false)
			elseif far > 1.7 and p > 0.15 and not o.air then -- he can not reach it any more
				self.hurry = max(self.hurry, 1.6)
			end
		elseif step then -- down to the ground every foot has its own time
			if step[1] == side and self.poseT >= step[2] and not f.air then
				self:lift(f, step[3], step[4], false, false)
				f.knee = true
				self.orderAt += 1
				if not order[self.orderAt] then
					self.orderAt = nil
				end
			end
		elseif not f.air and not o.air and self.wait <= 0 then
			-- standing: a small step when the foot is not where it belongs, the one that is more wrong first
			local ex, ez = homeX - f.x, homeZ - f.z
			local err = sqrt(ex * ex + ez * ez) + 0.42 * abs(wrap(homeYaw - f.yaw))
			local limit = b.fixed and 0.16 or mixn(self.rest < 0.7 and 0.26 or 0.15, 0.13, turns)
			if err > limit then
				local kx, kz, kyaw = self:home(o, b)
				ex, ez = kx * cg + kz * sg + ox - o.x, kz * cg - kx * sg + oz - o.z
				if err >= sqrt(ex * ex + ez * ez) + 0.42 * abs(wrap(goal + kyaw - o.yaw)) - 0.02 then
					self:lift(f, mixn(0.34 + 0.16 * min(1, err), 0.24 + 0.08 * min(1, err), turns), 0.05 + 0.06 * min(1, err), false, true)
					if self.load.p * side > 0.15 then -- the weight goes over to the other one first
						self.leg, self.legAt = -side * abs(self.leg), max(self.legAt, 3)
					end
				end
			end
		end
		f.toe = hyaw
		if f.air then
			self:fly(dt, q, b, f, homeX, homeZ, homeYaw, walks and duty / rate * 0.5 or 0)
		end
	end
	self.wait = max(0, self.wait - dt)
	self.stay -= dt
	if walks or self.stay <= 0 then
		local gone = exp(-2.4 * dt)
		self.sx, self.sz = self.sx * gone, self.sz * gone
	end

	-- chest and legs turn as one. Standing he can only go as far as his feet have come
	local face = self.face
	local turnGoal = goal
	if self.fresh then
		face.p, face.v = goal, 0
	end
	if not walks and not b.fixed then
		local ax, az = self:home(r, b)
		local bx, bz = self:home(l, b)
		local late = wrap(atan2(r.x - l.x, r.z - l.z) - atan2(ax - bx, az - bz) - goal)
		local all = wrap(goal - face.p)
		turnGoal = face.p + clamp(all + late - clamp(late, -0.24, 0.24), min(all, 0), max(all, 0))
	end
	local was = face.p
	go(face, was + wrap(turnGoal - was), walks and K.body or abs(self.turn) > 1.2 and K.body or K.turn)
	local most = (walks and 6 or 2.6) * dt
	if abs(face.p - was) > most then
		face.p = was + clamp(face.p - was, -most, most)
		face.v = clamp(face.v, -most / dt, most / dt)
	end
	b.face = face.p
	for i = 1, 2 do -- a leg is never turned away from the chest: it pivots on its sole
		local f = i == 1 and r or l
		local mid = face.p + f.toe
		f.yaw = mid + clamp(wrap(f.yaw - mid), -PIVOT, PIVOT)
	end
	b.walks, b.rate, b.duty = walks, rate, dutyR
	b.gait = clamp(go(self.amp, walks and clamp(speed / max(g.v * 0.62, 0.5), 0.35, 1.05) or 0, walks and K.amp or K.stop), 0, 1.1)
	if self.fresh then
		self.amp.p = walks and 1 or 0
		b.gait = self.amp.p
	end
	-- the floor under him: between his feet, he does not hop up a step with his whole body
	local fy = 0.5 * ((r.air and r.gy or r.y) + (l.air and l.gy or l.y))
	if self.fresh then
		self.floor.p, self.floor.v = fy, 0
	end
	b.floor = go(self.floor, fy, K.floor)
end
function Life:ground(q, x, z, y) -- height of the floor at a place of the stage
	if not q.ground then
		return 0
	end
	local at = q.at
	local p = at * V3(x, y - 3, z)
	local h = q.ground(p.X, p.Z, p.Y)
	h = h and h - at.Y + 3 or 0
	return abs(h) < 0.7 + 0.8 * sqrt(x * x + z * z) and h or 0 -- a stair or a kerb, not the crate beside it
end
function Life:fly(dt, q, b, f, homeX, homeZ, homeYaw, half) -- a foot in the air
	local left, g = f.left, b.g
	local gx, gz, gyaw = homeX, homeZ, homeYaw
	if b.walks then -- it comes down in front of him by half of what he walks while it stands
		local ahead = half + left
		local a = clamp(self.turn * ahead * 0.5, -0.6, 0.6)
		local c, s = cos(a), sin(a)
		gx += (self.ux * c + self.uz * s) * ahead
		gz += (self.uz * c - self.ux * s) * ahead
		gyaw += clamp(self.turn * ahead, -0.8, 0.8)
	end
	gyaw = f.syaw + clamp(wrap(gyaw - f.syaw), -1.3, 1.3)
	if f.fresh then
		f.gx, f.gz, f.gyaw, f.fresh = gx, gz, gyaw, false
		f.gy = b.pose.kind == "floor" and b.fy or self:ground(q, gx, gz, 0)
		f.px, f.pz = gx, gz
	elseif f.s < 0.86 then
		local e = 1 - exp(-18 * dt)
		f.gx, f.gz = f.gx + (gx - f.gx) * e, f.gz + (gz - f.gz) * e
		f.gyaw += wrap(gyaw - f.gyaw) * e
		if q.ground and b.pose.kind ~= "floor" and (f.gx - f.px) ^ 2 + (f.gz - f.pz) ^ 2 > 0.02 then -- the step before it or the next one?
			f.gy, f.px, f.pz = self:ground(q, f.gx, f.gz, 0), f.gx, f.gz
		end
	end
	local s = left <= dt and 1 or f.s + (1 - f.s) * min(1, dt / (left + dt))
	s = min(s, f.s + dt / 0.15)
	f.s = s
	if not b.walks then
		f.left = left - dt
	end
	if f.walks and s > 0.7 then -- it does not fly into the ground, it slows down onto it
		local u = (s - 0.7) / 0.3
		s = 0.7 + 0.3 * (u + u * u - u * u * u)
	end
	local e = f.walks and along(self.flightWay, s) or along(SPOT, s)
	local x, z = f.sx + (f.gx - f.sx) * e, f.sz + (f.gz - f.sz) * e
	if f.spot then -- around himself, not through himself
		local a0, r0, r1 = atan2(f.sx, f.sz), sqrt(f.sx * f.sx + f.sz * f.sz), sqrt(f.gx * f.gx + f.gz * f.gz)
		local da = wrap(atan2(f.gx, f.gz) - a0)
		if f.turn then
			da = f.turn + wrap(da - f.turn)
		end
		f.turn = da
		local round = smooth((abs(da) - 0.5) / 0.6) * smooth((min(r0, r1) - 0.2) / 0.3)
		if round > 0 then
			local rr, ra = r0 + (r1 - r0) * e, a0 + da * e
			x, z = mixn(x, rr * sin(ra), round), mixn(z, rr * cos(ra), round)
		end
	end
	local out = 0.05 * sin(PI * s) * f.side * (1 - b.run) -- around the other leg
	f.x, f.z = x + out * cos(self.face.p), z - out * sin(self.face.p)
	f.yaw = f.syaw + wrap(f.gyaw - f.syaw) * e
	local dy = f.gy - f.sy
	local climb = f.falls and smooth(s) or dy > 0.05 and smooth(s * 1.4) or dy < -0.05 and max(0, s * 1.25 - 0.25) ^ 1.35 or s -- up the step early, down late
	f.y = f.sy + dy * climb
	f.up = (f.lift * (dy < -0.05 and 0.5 or 1) + max(dy, 0) * 0.12) * (f.walks and along(self.flightHigh, s) or along(SPOT_HIGH, s))
	if f.s >= 1 then
		f.air, f.up, f.s, f.y, f.x, f.z = false, 0, 0, f.gy, f.gx, f.gz
		self.J.foot = f.side > 0 and "r" or "l"
		self.wait = abs(self.turn) > 0.5 and 0 or b.walks and 0 or 0.10
		self.thud.v -= (b.walks and 0.012 or 0.008) * 24 * (1 + b.run) -- his weight comes down on it
	end
end

-- ----- he talks: gestures of real people, their strongest moment on the loud words; or he listens -----
local TALK, SIGNS = Clips.TALK, #Clips.SIGNS
local LETTER, N90 = {}, 0
for c = 35, 126 do
	if c ~= 92 and c ~= 93 then
		LETTER[c] = N90
		N90 += 1
	end
end
local HALF = N90 * N90 // 2
local NAMES = {}
for n in pairs(TALK) do
	table.insert(NAMES, n)
end
table.sort(NAMES)
local REST_R, REST_L = V3(0.05, -0.96, -0.01), V3(-0.05, -0.96, -0.01)
local function unpackPiece(p)
	local d, v = p.d, table.create(p.n * SIGNS)
	for i = 1, p.n * SIGNS do
		v[i] = (LETTER[string.byte(d, 2 * i - 1)] * N90 + LETTER[string.byte(d, 2 * i)] - HALF) / 1000
	end
	p.v, p.d, p.reach = v, nil, 0.1
	for i = 0, (p.n - 1) * SIGNS, SIGNS do -- how far the hands go from where they hang
		p.reach = max(p.reach, (V3(v[i + 1], v[i + 2], v[i + 3]) - REST_R).Magnitude, (V3(v[i + 7], v[i + 8], v[i + 9]) - REST_L).Magnitude)
	end
end
local sample = table.create(SIGNS, 0)
local function read(p, t) -- Catmull-Rom between the samples
	if not p.v then
		unpackPiece(p)
	end
	local x = clamp(t * p.fps, 0, p.n - 1)
	local i = min(floor(x), p.n - 2)
	local u = x - i
	local a, b, c, d = max(i - 1, 0) * SIGNS, i * SIGNS, (i + 1) * SIGNS, min(i + 2, p.n - 1) * SIGNS
	local u2, u3, v = u * u, u * u * u, p.v
	local wa, wb, wc, wd = 0.5 * (2 * u2 - u - u3), 0.5 * (2 - 5 * u2 + 3 * u3), 0.5 * (u + 4 * u2 - 3 * u3), 0.5 * (u3 - u2)
	for k = 1, SIGNS do
		sample[k] = v[a + k] * wa + v[b + k] * wb + v[c + k] * wc + v[d + k] * wd
	end
	return sample
end
local WIDEST = { calm = 0.98, tired = 0.8, afraid = 0.9, angry = 1.12, cold = 0.8, sad = 0.8 } -- no hand goes further than that (arms): these are no showmen
local MOVES = { calm = 0.75, tired = 0.45, afraid = 0.75, angry = 0.95, cold = 0.35, sad = 0.40 } -- in so many lines of this mood he uses his hands at all

function Life:beats(len) -- no voice file: the loud words are guessed
	local out, t = {}, self:dice(0.18, 0.40)
	while t < len - 0.15 do
		table.insert(out, t)
		t += self:dice(0.42, 0.95)
	end
	return out
end
function Life:plan(talk, b) -- the whole line at once: which gesture on which word, where he looks meanwhile
	local mood, name, way = b.mood, b.moodName, self.way
	local len = talk.len or 2
	local beats = talk.beats and #talk.beats > 0 and talk.beats or self:beats(len)
	local sp = { beats = beats, len = len, items = {}, n = 0, beat = 1, away = {}, loud = 0 }
	local free = b.pose.say ~= false and not (b.pose.carries and b.pose.r and b.pose.l)
	local often = mood.often * (way.often or 1)
	if free and self:dice(0, 1) < min(1, MOVES[name] * (way.often or 1) + (len > 3 and 0.2 or 0)) then
		local t = self:dice(0.10, 0.45)
		local used = self.used or {}
		self.used = used
		while t < len - 0.45 do
			local best, piece, n = nil, nil, nil
			for _ = 1, 14 do -- one that fits his mood and was not there a moment ago
				n = NAMES[floor(self:dice(1, #NAMES + 0.999))]
				local p = TALK[n]
				if p.moods[name] and not table.find(used, n) and (p.hands ~= "b" or not (b.busyR or b.busyL)) then
					piece = p
					break
				end
			end
			if not piece then
				break
			end
			for _, w in ipairs(beats) do -- the next loud word that he can still reach
				if w >= t + piece.peak + 0.22 then
					best = w
					break
				end
			end
			if not best or best > len + 0.1 then
				break
			end
			table.insert(used, n)
			if #used > 6 then
				table.remove(used, 1)
			end
			local side = piece.hands == "l" and -1 or 1
			if piece.hands ~= "b" then
				side *= b.busyR and -1 or b.busyL and 1 or (self:dice(0, 1) < (way.left and 0.75 or 0.25) and -1 or 1)
			else
				side = self:dice(0, 1) < 0.5 and -1 or 1
			end
			local from = max(best - piece.peak, 0)
			if not piece.v then
				unpackPiece(piece)
			end
			local item = { at = from, till = from + piece.len + self:dice(0, 0.35), piece = piece, flip = side < 0, big = min(mood.big * (way.big or 1) * self:dice(0.85, 1.12), WIDEST[name] / piece.reach), id = (self.itemId or 0) + 1 }
			self.itemId = item.id
			table.insert(sp.items, item)
			t = item.till + self:dice(0.15, 1.7) / often
		end
	end
	-- the eyes: he looks away while he searches for words, comes back for the end. Who is cold or angry does not look away
	if name ~= "cold" and name ~= "angry" and len > 1.1 then
		local down = (name == "sad" or name == "tired" or name == "afraid") and 1 or 0
		local side = self:dice(0, 1) < 0.5 and -1 or 1
		if self:dice(0, 1) < 0.55 + 0.35 * down then
			table.insert(sp.away, { self:dice(0, 0.25), min(self:dice(0.6, 1.3) + 0.5 * down, len - 0.5), side * self:dice(0.18, 0.42), self:dice(-0.20, -0.04) - 0.14 * down })
		end
		local t = self:dice(2.4, 4.0)
		while t < len - 1.2 do
			side = -side
			table.insert(sp.away, { t, t + self:dice(0.5, 1.2) + 0.6 * down, side * self:dice(0.18, 0.48), self:dice(-0.18, 0.02) - 0.16 * down })
			t += self:dice(2.6, 5.0)
		end
	end
	return sp
end
function Life:speak(dt, q, b)
	local talk, act = q.talk, b.act
	if act and act.talks and not talk then -- people of a crowd: no voice, only the hands
		self.crowd = self.crowd or {}
		talk = self.crowd
		talk.t, talk.len, talk.id = b.at, q.actLen or act.len, "act" .. self.actId
		talk.loud = 0.45 + 0.35 * sin(self.t * 13) * sin(self.t * 3.1)
	end
	b.say, b.sayHip, b.sayTor, b.sayHead, b.awayY, b.awayP, b.sayShrug = nil, nil, nil, nil, 0, 0, 0
	local T = b.thing and THING[b.thing]
	b.busyR, b.busyL = b.pose.r and b.pose.carries or b.pose.gun or T and T.arm == "r" or false, b.pose.l and b.pose.carries or b.pose.gun and not (T and T.gun == "pistol") or T and (T.arm == "l" or T.long) or false
	local sp = self.speech
	if talk and (not sp or sp.id ~= talk.id or talk.t < sp.t - 0.2) then
		sp = self:plan(talk, b)
		sp.id, sp.t = talk.id, talk.t
		while sp.beats[sp.beat] and sp.beats[sp.beat] < talk.t - 0.1 do
			sp.beat += 1
		end
		self.speech = sp
	elseif not talk and sp then
		sp, self.speech = nil, nil
	end
	local head, chest, hip = ZERO, ZERO, ZERO
	local nod = self.nod
	if sp then
		local t, mood = talk.t, b.mood
		sp.t = t
		-- a loud word goes through the whole man: head first
		local w = sp.beats[sp.beat]
		if w and t >= w - 0.05 then
			sp.beat += 1
			local hard = (b.moodName == "angry" and 1.5 or b.moodName == "cold" and 0.5 or 0.95) * (0.55 + 0.6 * (talk.loud or 0.6)) * self:dice(0.5, 1.2)
			nod.v += V3(-0.85, self:dice(-0.35, 0.35), self:dice(-0.30, 0.30)) * hard
			self.sayAt = (self.sayAt or 0) + 1
			if self.sayAt % 3 == 0 then -- with a new thought the head lies differently
				self.lie = V3(self:dice(-0.05, 0.03), self:dice(-0.10, 0.10), self:dice(-0.07, 0.07))
			end
		end
		head = self.lie or ZERO
		for _, item in ipairs(sp.items) do
			if t >= item.at and t < item.till and not (act and (act.r or act.l) and not act.talks) then
				local p = item.piece
				local v = read(p, t - item.at)
				local big, f = item.big, item.flip
				local v0 = self.v0
				v0[1], v0[2], v0[3], v0[4], v0[5], v0[6] = v[1], v[2], v[3], v[7], v[8], v[9]
				local headV, chestV, hipV = V3(v[13], v[14], v[15]), V3(v[16], 0, v[17]), V3(v[18], v[19], v[20]) -- read() uses one table for all
				local g = f and -1 or 1
				local vr, fr = V3(v[1], v[2], v[3]), V3(v[4], v[5], v[6])
				local vl, fl = V3(v[7], v[8], v[9]), V3(v[10], v[11], v[12])
				if f then
					vr, vl = V3(-vl.X, vl.Y, vl.Z), V3(-vr.X, vr.Y, vr.Z)
					fr, fl = V3(-fl.X, fl.Y, fl.Z), V3(-fr.X, fr.Y, fr.Z)
				end
				local hands = p.hands
				if f and hands ~= "b" then
					hands = hands == "r" and "l" or "r"
				end
				local say = self.say -- one table for all gestures of his life
				say.r, say.l = nil, nil
				local sr, sl
				if say.id ~= item.id then -- how fast it goes in this moment: the hands join it without a jerk
					say.id = item.id
					local w = read(p, t - item.at + 0.03)
					sr, sl = (V3(w[1], w[2], w[3]) - V3(v0[1], v0[2], v0[3])) * (ARM * big / 0.03), (V3(w[7], w[8], w[9]) - V3(v0[4], v0[5], v0[6])) * (ARM * big / 0.03)
					if f then
						sr, sl = V3(-sl.X, sl.Y, sl.Z), V3(-sr.X, sr.Y, sr.Z)
					end
				end
				if hands ~= "l" and not b.busyR then
					say.r = say.right
					say.r.v, say.r.f, say.r.speed = REST_R + (vr - REST_R) * big, fr, sr
				end
				if hands ~= "r" and not b.busyL then
					say.l = say.left
					say.l.v, say.l.f, say.l.speed = REST_L + (vl - REST_L) * big, fl, sl
				end
				b.say = say
				head += V3(headV.X * 0.6, headV.Y * 0.5 * g, headV.Z * 0.7 * g) * big
				chest += V3(chestV.X, 0, chestV.Z * g) * big
				hip += V3(hipV.X * g, hipV.Y * 0.5, hipV.Z) * big
				break
			end
		end
		for _, a in ipairs(sp.away) do
			if t >= a[1] and t < a[2] then
				b.awayY, b.awayP = a[3], a[4]
			end
		end
		if b.moodName == "angry" then
			chest += V3(-0.045, 0, 0)
		end
	elseif q.hear or act and act.listens then -- listening: small nods when the other one stops for breath, the head a little aside
		local name = b.moodName
		self.earAt = (self.earAt or self:dice(0.8, 2)) - dt
		if self.earAt <= 0 then
			self.earAt = self:dice(1.6, 4.6)
			local d = self:dice(0, 1)
			if name == "calm" or name == "tired" or name == "sad" then
				if d < 0.5 then
					nod.v += V3(-self:dice(0.7, 1.3), 0, 0) -- yes
				elseif d < 0.75 then
					self.lie = V3(self:dice(-0.05, 0.02), self:dice(-0.06, 0.06), self:dice(-0.09, 0.09))
				end
			elseif name == "afraid" then
				self.lie = V3(self:dice(-0.10, 0.03), self:dice(-0.16, 0.16), self:dice(-0.06, 0.06))
				if d < 0.35 then
					nod.v += V3(0, self:dice(-0.9, 0.9), 0)
				end
			else -- he only looks
				self.lie = V3(name == "angry" and -0.07 or 0.01, 0, self:dice(-0.03, 0.03))
			end
		end
		head = self.lie or ZERO
	else
		self.lie = nil
	end
	self.said = b.say ~= nil
	-- never at once: it comes and goes
	local sh, sc, si = self.sayH, self.sayC, self.sayI
	b.sayHead = go(sh, head, K.talk) + go(nod, ZERO, K.nod)
	b.sayTor = go(sc, chest, K.talk) + V3(nod.p.X * 0.22, 0, nod.p.Z * 0.15)
	b.sayHip = go(si, hip, K.talk)
	b.sayShrug = (talk and sp and (talk.loud or 0) or 0) * 0.012
end

-- ----- where he looks -----
local ASLANT = { rifle = 0.36, shotgun = 0.36, uzi = 0.30, pistol = 0.10, lightpistol = 0.10 }
local TURN = { 0, 0.02, 0.08, 0.20, 0.38, 0.57, 0.73, 0.845, 0.915, 0.96, 0.985, 0.997, 1 } -- a real head: quick at first, then it creeps the last bit
function Life:turnHead(y, p, hurry)
	local e = self.eye
	local d = sqrt((y - e.y) ^ 2 + (p - e.p) ^ 2)
	e.y0, e.p0, e.y1, e.p1, e.t, e.T = e.y, e.p, y, p, 0, clamp(0.30 + 0.48 * sqrt(d), 0.35, 1.5) * hurry
	e.dip = min(d, 1.2) * 0.07
	if d > 0.45 then
		self.J.blink = true -- everybody blinks when he turns his head
	end
end
local HURRY = { calm = 1.1, tired = 1.35, afraid = 0.72, angry = 0.95, cold = 1.4, sad = 1.5 }
function Life:gaze(dt, q, b)
	local e, mood, name, face, pose = self.eye, b.mood, b.moodName, b.face, b.pose
	self.J.blink = false
	local hurry = HURRY[name]
	local act = b.act
	local look = q.look
	if act and act.look == false then
		look = nil
	end
	local listens = not look and q.hear
	if listens then
		look = q.hear
	end
	if pose.still then
		look = nil
	end
	local y, p
	if look then
		local d = self.at:PointToObjectSpace(q.ride and q.ride:PointToObjectSpace(look) or look) + V3(0, 3, 0) - (self.eyeAt or V3(0, 4.4, 0))
		local flat = sqrt(d.X * d.X + d.Z * d.Z)
		if flat > 0.4 then
			y, p = wrap(atan2(-d.X, -d.Z) - face), clamp(atan2(d.Y, flat), -NOD, NOD)
			if abs(y) > 2.5 and self.side and self.side * y < 0 then -- right behind him: he stays with the side he took
				y -= (y > 0 and 1 or -1) * TAU
			end
			self.side = y > 0 and 1 or -1
			-- too far for a neck: the whole man steps around, that far that he looks a little over his shoulder
			local free = not b.walks and not b.fixed and pose.turns ~= false and not (act and act.stays)
			local aims = pose.gun == "aim" or (q.aim or 0) > 0.5
			local beside = aims and ASLANT[b.thing] or 0 -- aiming he stands a little sideways to it, so his left arm reaches the gun
			self.farT = free and abs(y - beside) > (aims and 0.16 or 0.86) and (self.farT or 0) + dt or 0
			if self.farT > (aims and 0.10 or 0.30) then
				self.off, self.offRoot, self.farT = wrap(face + y - (aims and beside or self.side * 0.22)), 0, 0
			end
		end
	end
	self.lost = y and 0 or (self.lost or 0) + dt
	self.offRoot = (self.offRoot or 0) + b.da
	if self.off ~= 0 then
		self.off = wrap(self.off + b.da)
		if abs(self.offRoot) > 0.12 or self.lost > 5 then -- the root part turns by itself, or there is nothing to look at any more
			self.off = 0
		end
	end
	if y then
		-- nobody stares all the time: talking he looks away while he thinks, and back at the end
		local away = b.awayY
		if away and away ~= 0 or b.awayP and b.awayP ~= 0 then
			y, p = y + (away or 0), p + b.awayP
		end
		y = clamp(y, -FACE, FACE)
		self.lookAt = self:dice(0.6, 1.6) -- when it is over
	elseif pose.still then
		self.lookAt, e.wy, e.wp = 1, 0, 0
		y, p = 0, 0
	else
		self.lookAt -= dt
		if self.lookAt <= 0 then
			local d = self:dice(0, 1)
			local side = e.y1 > 0.12 and -1 or e.y1 < -0.12 and 1 or self:dice(0, 1) < 0.5 and -1 or 1
			if b.walks or pose.eyes == "ahead" then -- on his way: ahead, at the ground, now and then to the side
				if d < 0.55 then
					e.wy, e.wp = self:dice(-0.10, 0.10), self:dice(-0.12, 0)
				else
					e.wy, e.wp = side * self:dice(0.25, 0.65), self:dice(-0.12, 0.03)
				end
				self.lookAt = self:dice(1.4, 3.6) * mood.look
			elseif pose.eyes == "work" then -- at what his hands do, now and then up
				if d < 0.7 then
					e.wy, e.wp = self:dice(-0.18, 0.18), (pose.eyesP or -0.42) + self:dice(-0.06, 0.06)
					self.lookAt = self:dice(2, 5)
				else
					e.wy, e.wp = side * self:dice(0.1, 0.6), self:dice(-0.12, 0)
					self.lookAt = self:dice(0.8, 1.8)
				end
			elseif name == "tired" or name == "sad" then
				e.wy, e.wp = side * self:dice(0, 0.45), self:dice(-0.30, -0.08)
				self.lookAt = self:dice(3, 7)
			elseif name == "afraid" then
				e.wy, e.wp = side * self:dice(0.2, 1.0), self:dice(-0.12, 0.06)
				self.lookAt = self:dice(0.4, 1.5)
			else
				if d < 0.4 then
					e.wy, e.wp = self:dice(-0.14, 0.14), self:dice(-0.12, 0)
				else
					e.wy, e.wp = side * self:dice(0.35, 1.0), self:dice(-0.12, 0.03)
				end
				self.lookAt = self:dice(2.0, 4.6) * mood.look
			end
		end
		y, p = e.wy or 0, e.wp or -0.04
	end
	if self.fresh then
		e.y, e.p, e.y1, e.p1, e.t, e.T = y, p, y, p, 1, 1
		self.glanceY, self.glanceP = num(y), num(p)
	elseif abs(y - e.y1) + abs(p - e.p1) > 0.17 and e.t > 0.45 * e.T then
		self:turnHead(y, p, hurry)
	else -- it moves a little: he goes along
		local k = 1 - exp(-5 * dt)
		e.y1, e.p1 = e.y1 + (y - e.y1) * k, e.p1 + (p - e.p1) * k
	end
	e.t += dt
	if e.t < e.T then
		local u = e.t / e.T
		local w = along(TURN, u)
		e.y, e.p = e.y0 + (e.y1 - e.y0) * w, e.p0 + (e.p1 - e.p0) * w - e.dip * sin(PI * u)
	else
		e.y, e.p = e.y1, e.p1
	end
	b.ly, b.lp = go(self.glanceY, e.y, K.eye), go(self.glanceP, e.p, K.eye)
end

-- ----- belt, chest and head -----
function Life:body(dt, q, b)
	local pose, mood, W, g, t, act = b.pose, b.mood, self.wave, b.g, self.t, b.act
	local gait, face, r, l = b.gait, b.face, self.r, self.l
	local still = 1 - min(gait, 1)
	local cf, sf = cos(face), sin(face)
	b.placeYaw = b.fixed and b.fyaw or b.goal
	b.placeX, b.placeZ, b.R = b.fixed and b.fx or self.sx, b.fixed and b.fz or self.sz, b.R or CFrame.identity
	-- the weight rests on one leg and stays there for a while
	self.legAt -= dt * self.alive
	if self.legAt <= 0 then
		local other = self.leg > 0 and -1 or 1
		self.leg, self.legAt, self.shifts = other * self:dice(0.75, 1.1), self:dice(5, 12) * mood.stir * (self.way.still or 1), not self.shifts
		if not b.walks and not b.fixed and not pose.feet and self.shifts and self.rest > 3 and not act then -- every second time the foot that is free now finds a new place
			local f = other > 0 and l or r
			f.ox, f.oz, f.oyaw, self.wait = self:dice(-0.02, 0.05) * f.side, (f.oz > 0 and -1 or 1) * self:dice(0.02, 0.07), self:dice(-0.10, 0.10), 0.6
		end
	end
	local load = go(self.load, pose.load or self.leg * (b.fixed and 0.35 or 1), K.load)
	-- a foot in the air: the weight goes over to the other one
	local ox, oz = 0, 0
	if r.air ~= l.air and still > 0 then
		local s = r.air and l or r
		ox, oz = (s.x - 0.5 * (r.x + l.x)) * 0.42, (s.z - 0.5 * (r.z + l.z)) * 0.42
	end
	ox, oz = go(self.overX, ox, K.over), go(self.overZ, oz, K.over)
	-- starting and braking: the body stays behind, comes past and settles
	local dvx, dvz = self.ux - self.lx, self.uz - self.lz
	self.lx, self.lz = self.ux, self.uz
	if b.fixed or self.fresh then
		dvx, dvz = 0, 0
	end
	local take = 0.62 / (1 + sqrt(dvx * dvx + dvz * dvz) * 0.12)
	self.bx.v -= dvx * take
	self.bz.v -= dvz * take
	self.swing.v -= V3(dvx, 0, dvz) * 0.10
	local bx, bz = go(self.bx, 0, K.drag), go(self.bz, 0, K.drag)
	local soft = 1 / (1 + sqrt(bx * bx + bz * bz) / 0.7)
	bx, bz = bx * soft, bz * soft
	local shove = go(self.shove, ZERO, K.push)
	local thud = go(self.thud, 0, K.thud)
	local breath = b.breath * self.deep * (act and act.still and 0.2 or 1)
	local t1, t2 = (sin(t * 0.83) + 0.6 * sin(t * 1.37 + 1.7)) * self.alive, (sin(t * 0.71 + 0.9) + 0.6 * sin(t * 1.21 + 4.1)) * self.alive
	b.t1, b.t2 = t1, t2
	-- what the act and his talking do with it
	local hipA, torA, headA = ZERO, ZERO, ZERO
	if act then
		local m = act.mirror and self.actSide or 1
		if act.hip then
			local v = act.hip:at(b.at)
			hipA = V3(v.X * m, v.Y, v.Z)
		end
		if act.chest then
			local v = act.chest:at(b.at)
			torA = V3(v.X, v.Y * m, v.Z * m) * RAD
		end
		if act.head then
			local v = act.head:at(b.at)
			headA = V3(v.X, v.Y * m, v.Z * m) * RAD
		end
	end
	local aH, aT, aN = self.aHip, self.aTor, self.aHead -- an act that is cut off, or ends in the middle, runs out softly
	local actNow = act and self.actId or 0
	if self.fresh then
		aH.p, aT.p, aN.p, aH.T, aT.T, aN.T = hipA, torA, headA, nil, nil, nil
	elseif actNow ~= self.actWas then
		local T = act and 0.22 or 0.5
		jump(aH, hipA, T)
		jump(aT, torA, T)
		jump(aN, headA, T)
	end
	local actWas = self.actWas
	self.actWas = actNow
	hipA, torA, headA = flow(aH, hipA, dt), flow(aT, torA, dt), flow(aN, headA, dt)
	local bendH, bendT = ZERO, ZERO
	if act and act.reach then -- he bends as far as his hand needs it: from the hips first, for things on the ground from the knees too
		local spot = act.r[1][2]
		local w = smooth(b.at / act.reach[1]) * (1 - smooth((b.at - act.reach[2]) / 0.55))
		if w > 0 and type(spot) == "table" then
			local to = self:where(spot, b, 1)
			local py, pz = to.Y - b.floor, (to.X - b.placeX) * sf + (to.Z - b.placeZ) * cf
			local drop, far = clamp((2.70 - py) / 2.3, 0, 1), clamp(-pz - 1.62, 0, 0.9)
			if b.fixed then
				drop *= 0.6
			else
				bendH = V3(0, -0.92 * drop ^ 1.25, 0.34 * drop - 0.18 * far) * w
			end
			bendT = V3(-(38 * drop + 17 * far) * RAD * w, 0, 0)
		end
	end
	local rH, rT = self.reachHip, self.reachTor
	if self.fresh then
		rH.p, rT.p, rH.T, rT.T = bendH, bendT, nil, nil
	elseif actNow ~= actWas then -- the act is over or another one begins while he is still down there: he comes up from where he is, not in one picture
		jump(rH, bendH, 0.55)
		jump(rT, bendT, 0.55)
	end
	hipA, torA = hipA + flow(rH, bendH, dt), torA + flow(rT, bendT, dt)
	if b.sayHip then
		hipA += b.sayHip
		torA += b.sayTor
		headA += b.sayHead
	end
	-- the belt
	if pose.wall and q.back then
		hipA += V3(0, 0, clamp(q.back - 1.05 - (b.placeX * sf + b.placeZ * cf), -0.35, 0.55))
	end
	local hx, hy, hz = pose.hip.X + hipA.X + t1 * 0.012 * (b.fixed and 0.3 or 1), pose.hip.Y + hipA.Y, pose.hip.Z + hipA.Z + t2 * 0.014 * (b.fixed and 0.3 or 1)
	local x, y, z
	if b.fixed then
		local c, s = cos(b.fyaw), sin(b.fyaw)
		hx += 0.04 * load
		x, y, z = b.fx + hx * c + hz * s, b.fy + (b.seated and 0 or b.floor) + hy, b.fz + hz * c - hx * s
	else
		local on = 0.5 + 0.12 * load
		local sx, sz = l.x + (r.x - l.x) * on + ox, l.z + (r.z - l.z) * on + oz
		sx, sz = sx + hx * cf + hz * sf, sz + hz * cf - hx * sf
		local wx, wz = W[1] * gait, W[3] * gait -- the waves of his walk
		x = bx + wx * cf + wz * sf + sx * still
		z = bz + wz * cf - wx * sf + sz * still
		y = b.floor + mixn(hy - 0.018 * abs(load), 2 - g.low, min(gait, 1)) + W[2] * gait
	end
	y += breath * 0.5 + thud * (b.fixed and 0.2 or 1)
	-- how he leans: into his steps, against the brakes, over the leg that carries him
	local ax, az = (self.ux - self.wx) * 0.014, (self.uz - self.wz) * 0.014 -- speeding up he leans that way
	local fore, aside = -(ax * sf + az * cf), ax * cf - az * sf
	local stoop = (mood.stoop + (self.way.stoop or 0)) * (pose.upright or 1)
	local pitch = mixn(pose.tor.X + stoop, g.lean + mood.stoop * 0.5, min(gait, 1)) + W[4] * gait - clamp(fore, -0.12, 0.22) + breath * 0.55 + t2 * 0.003
	local roll = mixn(pose.tor.Z - load * (b.fixed and 0.012 or 0.036), 0, min(gait, 1)) + W[5] * gait - clamp(aside, -0.1, 0.1) - clamp(self.turn * b.speed * 0.006, -0.10, 0.10) + t1 * 0.002
	local yaw = clamp(b.ly * 0.06 + torA.Y, -STRAIGHT, STRAIGHT)
	pitch, roll = pitch + torA.X + shove.Z * cf + shove.X * sf, roll + torA.Z + shove.X * cf - shove.Z * sf
	local hipGoal, torGoal = V3(x + shove.X * 0.35, y, z + shove.Z * 0.35), V3(pitch, face + yaw, roll)
	-- the wish jumps with the base pose
	if self.fresh then
		self.hip.p, self.tor.p, self.hip.T, self.tor.T = hipGoal, torGoal, nil, nil
		self.hip.v, self.tor.v = ZERO, ZERO
	elseif b.changed then
		local way = Life.WAYS[(self.before and self.before.kind or "stand") .. ">" .. pose.kind] or Life.WAYS.any
		local T = way.T
		if q.actLen and act and act.pose then
			T = q.actLen
		end
		self.bridge, self.bridgeT = way, T
		jump(self.hip, hipGoal, T, 0, way.hip)
		jump(self.tor, torGoal, T * (way.torT or 1), 0)
	end
	local add = ZERO
	if self.bridge then -- on the way down or up: he leans forward, looks where he sits
		local u = self.poseT / self.bridgeT
		if u >= 1 then
			self.bridge = nil
		else
			if self.bridge.lean then
				add = V3(self.bridge.lean:at(u) * RAD, 0, 0)
			end
			if self.bridge.head then
				headA += V3(self.bridge.head:at(u) * RAD, 0, 0)
			end
		end
	end
	local hip, tor = flow(self.hip, hipGoal, dt), flow(self.tor, torGoal, dt) + add
	-- never higher than his legs reach
	local R = ori(tor)
	local rx = R.RightVector * 0.5
	if not b.fixed or pose.reach then
		local short = 0
		for i = 1, 2 do
			local f, s = i == 1 and r or l, i == 1 and 1 or -1
			local weight = f.air and clamp((f.s - 0.7) / 0.3, 0, 1) or 1
			if weight > 0 then
				short = max(short, hip.Y + rx.Y * s - reach(hip.X + rx.X * s - f.x, hip.Z + rx.Z * s - f.z) - f.y - f.up + 0.015 - (1 - weight) * 0.4)
			end
		end
		self.duck += (short - self.duck) * (1 - exp((short > self.duck and -45 or -9) * dt))
		hip -= V3(0, self.duck, 0)
	end
	local chest = CF(hip) * R * CF(0, 1, 0)
	b.hip, b.tor, b.R, b.chest = hip, tor, R, chest

	-- the head: level, it does not care much what the body does
	local up = b.lp + self.chin + mood.chin * (q.look and 0.35 or 1) + (g.look + W[6] * gait) * min(gait, 1) * (q.look and 0.3 or 1) + headA.X + b.breath * 0.004 + thud * 0.15
	local turn = clamp(b.ly + headA.Y + pose.head.Y + W[7] * gait * 0.3, -FACE - 0.15, FACE + 0.15)
	local lean = self.tilt - b.ly * 0.10 + headA.Z + pose.head.Z + W[8] * gait * 0.5 + t1 * 0.004
	if b.gunHead or self.gunHead.v ~= ZERO then -- eyes on his hands while he reloads
		local h = go(self.gunHead, b.gunHead or ZERO, K.over) * RAD
		up, turn, lean = up + h.X, turn + h.Y, lean + h.Z
	end
	local headGoal = V3(clamp(up + pose.head.X, -0.95, 0.7), face + turn, lean)
	if self.fresh then
		self.head.p, self.head.T, self.head.v = headGoal, nil, ZERO
	elseif b.changed then
		jump(self.head, headGoal, 0.55)
	end
	local h = flow(self.head, headGoal, dt)
	local H = ori(h)
	local inv = R:Inverse()
	local bow = clamp(h.X, -0.9, 0.4) -- a neck: looking down the head comes forward and sinks
	self.J.neck = CF(0, 1 + min(bow, 0) * 0.05, bow * 0.11) * inv * H * CF(0, 0.5, 0)
	self.eyeAt = (chest * self.J.neck).Position
	b.headAt, b.H = CF(self.eyeAt) * H, H
	self.J.root = CF(0, -3, 0) * chest
end

-- ----- arms: from the shoulder to where the hand belongs -----
-- a place for a hand: space, x y z (end of the hand), x y z (way to the elbow, chest). Spaces: c = chest, h = head, s = the seat, b = the ground he stands on, w = the steering wheel,
-- t = like b, but on a thing in front of him that is TABLE high (or what q.table says): at y = LIES the hand lies on it. d = like b, on a wall or door that is DOOR in front of him (or what q.door says): at z = -DOOR it touches it
local TABLE, DOOR, LIES = 2.85, 1.92, 3.20
local function at(space, x, y, z, ex, ey, ez)
	return { sp = space, p = V3(x, y, z), e = V3(ex, ey, ez) }
end
Life.at = at
function Life:where(h, b, side) -- stage place and elbow of such a spot
	local sp, p, e, q = h.sp, h.p, b.R * h.e, b.q
	if sp == "c" then
		return b.chest * p, e
	elseif sp == "h" then
		return b.headAt * p, e
	elseif sp == "w" then
		local w = q.wheel and self.at:ToObjectSpace(q.ride and q.ride:ToObjectSpace(q.wheel) or q.wheel) + V3(0, 3, 0) or CF(b.placeX, b.fy + 1.42, b.placeZ) * CFrame.Angles(0, b.placeYaw, 0) * CF(0, 0, -1.72) * CFrame.Angles(rad(-28), 0, 0)
		return w * p, e
	end
	local c, s = cos(b.placeYaw), sin(b.placeYaw)
	local x, y, z = p.X, p.Y, p.Z
	if sp == "s" then
		y += b.fy
	else
		y += b.floor
		if sp == "t" or sp == "d" then
			local thing = q.touch and (side > 0 and q.touch.r or side < 0 and q.touch.l)
			if thing then
				return self.at:PointToObjectSpace(q.ride and q.ride:PointToObjectSpace(thing) or thing) + V3(0, 3, 0), e
			elseif sp == "t" and q.table then
				y = q.table - self.at.Y + 3 + p.Y - TABLE
			elseif sp == "d" and q.door then
				z += DOOR - q.door - (b.placeX * s + b.placeZ * c)
			end
		end
	end
	return V3(b.placeX + x * c + z * s, y, b.placeZ + z * c - x * s), e
end
function Life:touches(h, b, hand, elbow, sh) -- the block of an arm lies on its lowest corner, and knocks with its foremost one
	local a = lay(hand, armDir(hand, sh, elbow), b.R.RightVector)
	local x, z = a.RightVector, a.LookVector
	if h.sp == "t" then
		return hand + V3(0, 0.5 * (abs(x.Y) + abs(z.Y)) - (LIES - TABLE) - 0.03, 0)
	end
	local fx, fz = -sin(b.placeYaw), -cos(b.placeYaw)
	local far = 0.5 * (abs(x.X * fx + x.Z * fz) + abs(z.X * fx + z.Z * fz)) - 0.03
	return hand - V3(fx * far, 0, fz * far)
end

-- ----- what he holds -----
local function frame(p, up, look) -- looks along `look`, its top along `up`
	look = look.Unit
	local right = look:Cross(up)
	right = right.Magnitude > 0.05 and right.Unit or Vector3.xAxis
	return CFrame.fromMatrix(p, right, right:Cross(look), -look)
end
local DOWN, UP, FRONT, RIGHT = V3(0, -1, 0), V3(0, 1, 0), V3(0, 0, -1), V3(1, 0, 0)
-- arm = the arm it belongs to, fist = how it lies in a hand that hangs (space of the arm block, the hand is its end at y = -1), how = its usual place, gun = kit of SoldierLife, long = needs both hands
THING = {
	phone = { arm = "r", fist = frame(V3(-0.10, -0.97, -0.50), FRONT, DOWN) },
	light = { arm = "l", how = "beam" },
	pistol = { arm = "r", gun = "pistol" }, lightpistol = { arm = "r", gun = "pistol" },
	rifle = { arm = "r", gun = "rifle", long = true }, shotgun = { arm = "r", gun = "shotgun", long = true }, uzi = { arm = "r", gun = "uzi", long = true },
	box = { arm = "r", how = "box" }, bag = { arm = "r", how = "bag" },
	knife = { arm = "r", fist = frame(V3(-0.10, -1.02, -0.34), V3(0, -0.55, -0.83), V3(-1, 0, 0)) },
	laptop = { arm = "r", how = "under" }, book = { arm = "l", how = "open" }, paper = { arm = "l", how = "open" }, photo = { arm = "l", how = "open", tall = 0.27 }, sack = { arm = "r", how = "shoulder" }, shovel = { arm = "r", how = "spade" }, cup = { arm = "r", how = "up" }, key = { arm = "r", how = "up" }, radio = { arm = "r", how = "up", fist = frame(V3(-0.10, -1.06, -0.36), V3(0, -1, 0), V3(0, 0, -1)) }, coin = { arm = "r", how = "up" }, shell = { arm = "r", how = "up" }, hat = { arm = "r", how = "brim" },
	broom = { arm = "r", how = "pole" }, umbrella = { arm = "r", how = "roof" }, handset = { arm = "r", fist = frame(V3(-0.10, -0.97, -0.50), FRONT, DOWN) },
}
Life.THINGS = THING
local PLACE = { -- where it is (chest space). arm = the block, h = end of the hand, d = where the forearm points
	read = function(self, b, h, d) -- in front of his eyes, the fingers hold its lower end
		local eye = self.J.neck * V3(0, 0.15, -0.45) - h
		local top = (d + V3(0, 0.55, 0)).Unit
		return frame(h + d * 0.04 + top * 0.36 + (eye - top * eye:Dot(top)).Unit * 0.12, eye - top * eye:Dot(top), top)
	end,
	ear = function(self)
		return self.J.neck * frame(V3(0.655, 0.06, -0.20), V3(-1, 0, 0.1), V3(0, 0.94, 0.34))
	end,
	box = function(self, b, h) -- on his forearms, against his belly
		local l = self.J.ls * DOWN
		return CF((h + l) * 0.5 + V3(0, 0.50, 0.02))
	end,
	table = function(self, b, h) -- the same box while it still stands on something: his hands take it lower
		local l = self.J.ls * DOWN
		return CF((h + l) * 0.5 + V3(0, 0.27, -0.18)) * CFrame.Angles(-b.tor.X, 0, -b.tor.Z)
	end,
	bag = function(self, b, h) -- it hangs straight down, whatever he does
		return CF(h) * b.R:Inverse() * CFrame.Angles(clamp(self.swing.p.Z * 0.8, -0.3, 0.3), b.face, clamp(-self.swing.p.X * 0.8, -0.3, 0.3))
	end,
	beam = function(self, b, h, d) -- a torch shines out of its back (+z)
		local dir = (d + self.J.neck.LookVector * (b.pose.beam or 0.8)).Unit
		return frame(h + d * 0.05 + dir * 0.10, UP, -dir)
	end,
	open = function(self, b, h, d) -- a book or a paper: he could read it
		local eye = (self.J.neck * V3(0, 0.15, -0.45) - h).Unit
		local top = (d * V3(0.4, 0, 1) + V3(0, 0.25, 0)).Unit
		return frame(h + d * 0.12 + V3(0.16, THING[b.thing].tall or 0.50, 0), eye - top * eye:Dot(top), top)
	end,
	mouth = function(self) -- a radio in front of his mouth
		return self.J.neck * frame(V3(0.16, -0.40, -0.86), V3(0.12, 1, 0.1), V3(0, -0.1, 1))
	end,
	shoulder = function(self, b, h) -- a sack across his right shoulder
		return frame(V3(1.18, 1.22, 0.18), UP, V3(0.10, 0.10, -1))
	end,
	up = function(self, b, h, d)
		return CF(h + d * 0.16 + V3(0, 0.42, 0)) * b.R:Inverse() * CFrame.Angles(0, b.face, 0)
	end,
	brim = function(self, b, h) -- a hat at its edge in front of his belly, the inside to him
		return frame(h + V3(-0.52, -0.06, -0.10), V3(0, 0.30, -1), RIGHT)
	end,
	under = function(self, b, h) -- between arm and ribs
		return frame(V3(1.02, -0.42, -0.12), V3(-1, 0, 0), V3(0, 0.1, -1))
	end,
	pole = function(self, b, h) -- both hands on it
		local l = self.J.ls * DOWN
		local dir = (h - l).Magnitude > 0.3 and (h - l).Unit * (h.Y > l.Y and 1 or -1) or UP
		return frame(l:Lerp(h, 0.5), dir, dir:Cross(RIGHT))
	end,
	spade = function(self, b, h) -- the blade is always behind the left hand
		local l = self.J.ls * DOWN
		local dir = (h - l).Magnitude > 0.3 and (h - l).Unit or UP
		return frame(l:Lerp(h, 0.5), dir, dir:Cross(RIGHT + V3(0, 0, 0.6)))
	end,
	roof = function(self, b, h)
		return CF(h + V3(0, 0.1, -0.1)) * b.R:Inverse() * CFrame.Angles(rad(-4), b.face, 0)
	end,
}
local NEARER = { pistol = ZERO, uzi = ZERO, rifle = ZERO, shotgun = ZERO }
local Guns -- the holds of the men with guns, loaded with the first gun somebody holds
local function guns()
	if not Guns then
		local Moves = require(RS:WaitForChild("SoldierMoves"))
		Guns = { KITS = require(RS:WaitForChild("SoldierLife")).KITS, RELOADS = Moves.RELOADS, turn = Moves.turn, FIST = {} }
		for name, kit in pairs(Guns.KITS) do -- in one hand the barrel goes on where the forearm ends
			local a = kit.AIM
			local hand = a.gun * a.hr
			Guns.FIST[name] = lay(hand, armDir(hand, SHOULDER, a.er - hand), RIGHT):Inverse() * a.gun
		end
	end
	return Guns
end
local function hold2(a, b, k)
	if k <= 0.001 then
		return a.gun, a.hr, a.hl, a.er, a.el
	elseif k >= 0.999 then
		return b.gun, b.hr, b.hl, b.er, b.el
	end
	local gun = a.gun:Lerp(b.gun, k)
	if a.one and b.one then -- one arm goes round, it does not get shorter on the way
		local off = gun * a.hr - a.er
		gun += off * (1.55 / max(off.Magnitude, 0.4) - 1)
	end
	return gun, a.hr:Lerp(b.hr, k), a.hl:Lerp(b.hl, k), a.er:Lerp(b.er, k), a.el:Lerp(b.el, k)
end
-- a gun in both hands: where it is in front of his chest, then where the hands are on it
function Life:gun(dt, q, b, T)
	local G = guns()
	local kit, act, pose = G.KITS[T.gun], b.act, b.pose
	local up = go(self.aimUp, pose.gun == "aim" and 1 or clamp(q.aim or 0, 0, 1), K.aim)
	local share = q.reload or act and act.name == "reload" and b.at / act.len or nil
	local rt, long, work = nil, nil, 0
	local M = G.RELOADS[T.gun]
	if share and share < 1 then
		long = M.shells and (q.reloadLen or 3) or M.length
		rt = share * long
		work = M.work(rt, long)
	elseif act and act.bolt and T.gun == "rifle" then -- the bolt: his right hand goes over the top, pulls, it sticks half way, and he lets go of it
		long = M.length
		local over = act.len - b.at
		rt = b.at < over and mixn(1.58, 1.95, clamp((b.at - 0.42) / 0.5, 0, 1)) or mixn(1.95, 2.36, clamp((0.95 - over) / 0.5, 0, 1))
		work = smooth(b.at / 0.42) * smooth(over / 0.45)
	end
	local gun, hr, hl, er, el = hold2(kit.LOW, kit.AIM, clamp(up, 0, 1))
	gun += NEARER[T.gun] * (1 - clamp(up, 0, 1)) -- both hands have to reach it with a straight chest
	if work > 0 then
		local g2, r2, l2, er2, el2 = hold2(kit.WORK, kit.WORK, 0)
		gun, hr, hl, er, el = gun:Lerp(g2, work), hr:Lerp(r2, work), hl:Lerp(l2, work), er:Lerp(er2, work), el:Lerp(el2, work)
	end
	local y, p = 0, 0
	local target = q.aimAt or q.look
	if target and up > 0.02 then
		local d = b.chest:PointToObjectSpace(self.at:PointToObjectSpace(q.ride and q.ride:PointToObjectSpace(target) or target) + V3(0, 3, 0)) - (kit.one and V3(1.4, 0.55, 0) or V3(0, 0.55, 0))
		local flat = sqrt(d.X * d.X + d.Z * d.Z)
		if flat > 0.6 then
			y, p = clamp(atan2(-d.X, -d.Z), -kit.right, kit.left), clamp(atan2(d.Y, flat), -0.7, 0.7)
		end
	end
	y, p = go(self.aimY, y, K.point), go(self.aimP, p, K.point)
	local k = q.kick or 0
	local joint = kit.one and V3(1.5, 0.52, 0) or V3(0, 0.55, 0) -- one arm turns around its own shoulder
	local lift = CF(joint) * CFrame.Angles(0, y * up * (1 - work), 0) * CFrame.Angles(p * up * (1 - 0.75 * work) + k * kit.jump + b.breath * mixn(0.014, 0.006, up), 0, 0) * CF(-joint) * CF(0, 0, k * kit.back + max(0, p) * 0.34 * up)
	gun = lift * gun
	if rt then
		gun = CF(M.gunP(rt, long)) * gun * G.turn(M.gunR(rt, long))
	end
	hr, hl = gun * hr, gun * hl
	b.newMag, b.oldTilt = nil, nil
	if rt then
		local left, back = hl, el
		hr, hl, er, el, b.newMag, b.oldTilt = M.hands(rt, gun, hr, hl, er, el, long)
		if not share then
			hl, el = left, back
		end
		b.gunHead = M.head(rt, long)
	else
		b.gunHead = nil
	end
	b.gunOne = kit.one and rt == nil
	b.gunAt, b.gunR, b.gunL, b.gunER, b.gunEL, b.gunWork = gun, hr, hl, er - hr, el - hl, rt ~= nil
	b.gunIn = lay(hr, armDir(hr, SHOULDER, er - hr), RIGHT):Inverse() * gun -- so it lies in the right hand
end
function Life:thing(dt, b, first) -- J.grip: the thing on its arm. first = only the right arm is known yet
	local J, name = self.J, b.thing
	local T = name and THING[name]
	if not T then
		J.thing, J.grip, self.heldName = nil, nil, nil
		return
	end
	local how = J.prop or T.how
	if how == "spade" and b.pose.works == "sweep" and not (b.act and b.act.thing) then
		how = "pole"
	end
	if first and not b.two then
		return
	end
	local left = T.arm == "l"
	local arm = left and J.ls or J.rs
	local want
	if T.gun then
		want = b.two and b.gunIn or guns().FIST[T.gun]
		how = b.two and "two" or "one"
	else
		local place = PLACE[how]
		want = place and arm:Inverse() * place(self, b, arm * DOWN, -arm.UpVector) or T.fist
	end
	if self.heldName ~= name or self.fresh then
		self.heldName, self.heldHow, self.held, self.heldT = name, how, want, 0
	elseif self.heldHow ~= how then
		self.heldHow, self.heldT = how, 0.4
	end
	if self.heldT > 0 then
		self.heldT -= dt
		self.held = self.held:Lerp(want, 1 - exp(-15 * dt))
	else
		self.held = want
	end
	J.thing, J.grip, J.gripArm = name, self.held, T.arm
end
local SPIN = rad(560)
function Life:hands(dt, q, b)
	local J, W, act, pose, gait = self.J, self.wave, b.act, b.pose, min(b.gait, 1)
	local chest, R = b.chest, b.R
	local shrug = b.breath * self.deep * 1.5 + (pose.shrug or 0) + (act and act.shrug and act.shrug:at(b.at) or 0) + (b.sayShrug or 0)
	local sway = go(self.swing, ZERO, K.arms)
	b.shrug = shrug
	-- hanging arms hang down, also when the chest leans
	local flat = CFrame.Angles(0, b.face, 0)
	local loose
	local T = b.thing and THING[b.thing]
	b.two = T and T.gun and (pose.gun or T.long) and not (act and act.oneHand) or false
	if b.two then
		self:gun(dt, q, b, T)
	else
		b.newMag, b.oldTilt, b.gunHead = nil, nil, nil
	end
	for i = 1, 2 do
		local side = i == 1 and 1 or -1
		local base = i == 1 and AT.vrx or AT.vlx
		local sh = chest * V3(SHOULDER.X * side, SHOULDER.Y + shrug, SHOULDER.Z)
		local src, hand, elbow, T, wait, speed, turnT, ear
		-- 1. the act  2. his gestures  3. the pose  4. they hang
		local other = act and self.actOther
		local track = act and (((side > 0) ~= (other or false)) and act.r or ((side > 0) == (other or false)) and act.l) or nil
		if track and b.two and side > 0 and not act.thing then -- the right hand stays at the gun
			track = nil
		end
		if track and act.both and q.hold ~= act.both and side < 0 then -- one hand is enough for small things
			track = nil
		end
		if track then
			local n = 0
			for k = 1, #track do
				if b.at >= track[k][1] then
					n = k
				end
			end
			local key = track[n]
			if key and key[2] then
				local spot = key[2]
				if type(spot) == "function" then
					hand, elbow = spot(self, b, side, b.at)
				else
					if other then
						spot = Life.flip(spot)
					end
					hand, elbow = self:where(spot, b, side)
					if (spot.sp == "t" or spot.sp == "d") and not q.touch then
						hand = self:touches(spot, b, hand, elbow, sh)
					end
				end
				if act.rub then -- one hand rubs
					hand += flat * V3(0.05 * sin(self.t * 5.2), 0.02 * sin(self.t * 5.2 + 1), 0.07 * sin(self.t * 5.2 + 0.5)) * (side > 0 and 1 or -0.35) * smooth((b.at - 0.4) * 3)
				end
				src, T, wait = self.actId * 100 + n, key[3], 0
				ear = type(spot) == "table" and spot.near or nil
			elseif key then
				T = key[3]
			end
		end
		local say = nil
		if not hand and b.say then
			say = b.say[side > 0 and "r" or "l"]
		end
		if not hand and b.two and not (i == 2 and b.gunOne) then -- a pistol lies in one hand: the other arm is free
			hand, elbow, src, T = chest * (i == 1 and b.gunR or b.gunL), R * (i == 1 and b.gunER or b.gunEL), "gun", T or 0.42
			if i == 2 and not b.gunWork then -- the other hand is where the gun really is
				hand = chest * (J.rs * J.grip * (b.gunAt:Inverse() * b.gunL))
			end
		elseif say then
			hand, elbow, src, T, wait, speed = sh + R * (say.v * ARM), R * say.f, b.say.id + 0.5, 0.36, 0, say.speed and R * say.speed
		end
		if not hand then
			local spot = side > 0 and pose.r or side < 0 and pose.l
			local arms = self.arms
			if not spot and arms and not b.walks and (not pose.r and not pose.l and not b.busyR and not b.busyL or side < 0 and not arms.r and not b.busyL) then
				spot = side > 0 and arms.r or side < 0 and arms.l
			end
			if spot and (not b.walks or pose.carries or spot.keep) then
				if type(spot) == "function" then
					hand, elbow = spot(self, b, side)
				else
					hand, elbow = self:where(spot, b, side)
					if (spot.sp == "t" or spot.sp == "d") and not q.touch then
						hand = self:touches(spot, b, hand, elbow, sh)
					end
				end
				local work = pose.works and Life.WORKS[pose.works]
				if work then
					hand += flat * work(self, side, self.t) * min(1, self.poseT / 0.8)
				end
				src = spot
				T = T or pose.T
			end
		end
		if not hand then
			local m = side * (self.hang * 0.5 + 0.015) -- close to the body, the hands a little in front
			local v = V3(m, -0.960, -0.075)
			local e = V3(-m, 0.99, 0.08)
			if gait > 0.003 then
				v = v:Lerp(V3(W[base], W[base + 1], W[base + 2]), gait)
				e = e:Lerp(V3(W[base + 3], W[base + 4], W[base + 5]), gait)
			end
			loose = loose or flat:Lerp(R, 0.45 + 0.55 * (gait > 0 and b.run or 0))
			local M = loose
			hand = sh + M * (v * ARM) + sway * (0.5 * (1 - 0.5 * gait)) + V3(0, 0, b.t2 * 0.006)
			elbow = M * e
			src = "hang"
		end
		local hc, ec = i == 1 and self.hr or self.hl, i == 1 and self.er or self.el
		local key = i == 1 and "srcR" or "srcL"
		if self.fresh then
			hc.p, ec.p, hc.T, ec.T, hc.v, ec.v, hc.arc = hand, elbow.Unit, nil, nil, ZERO, ZERO, nil
		elseif self[key] ~= src then
			T = T or 0.55
			if b.changed then
				T = max(T, 0.5 * (self.bridgeT or T))
			end
			wait = wait or (i == 1) == (self.luck % 2 == 0) and 0.07 or 0 -- never both hands in the same moment
			local way = hand - hc.p
			local long = way.Magnitude
			local hurry = act and act.quick and 0.85 or 1
			T = max(T, 0.20 * hurry * acos(clamp(ec.p:Dot(elbow) / max(elbow.Magnitude, 0.01), -1, 1)))
			if long > 0.25 then
				way /= long
				local k = clamp((sh - hc.p):Dot(way), 0, long)
				local near = hc.p + way * k - sh
				local gap = near.Magnitude
				local out = R * V3(0.32 * side, -0.05, -0.90) + (gap > 0.1 and near / gap * 0.8 or ZERO)
				out -= way * out:Dot(way)
				local high = 0.07 * long + max(0, 1.12 - gap) * smooth(min(k, long - k) / 0.7 + 0.15)
				hc.arc = out.Magnitude > 0.05 and flat:Inverse() * (out.Unit * high) or nil
				T = max(T, 0.19 * hurry * sqrt(long + 2.4 * high)) -- no arm is quicker than that
			else
				hc.arc = nil
			end
			jump(hc, hand, T, wait, nil, speed)
			turnT = T * 0.95
		end
		self[key] = src
		local before = hc.p
		hand, elbow = flow(hc, hand, dt), swerve(ec, elbow, dt, turnT, wait, R * V3(0.45 * side, 0, 0.9))
		if hc.arc then
			if hc.T and hc.t > 0 then
				local u = hc.t / hc.T
				local bow = 16 * u * u * (1 - u) * (1 - u)
				hand += flat * hc.arc * bow
				hc.p, hc.v = hand, (hand - before) / dt
			elseif not hc.T then
				hc.arc = nil
			end
		end
		-- no arm is longer than that: rather the hand does not get there than the shoulder opens. Only a gun is never let go
		local d = hand - sh
		local n = d.Magnitude
		local long = src == "gun" and n or max(2, (hc.long or 2) - 2.5 * dt)
		hc.long = long
		if n > long then
			hand = sh + d * ((long + 0.10 * (1 - exp((long - n) / 0.10))) / n)
		end
		local nk = i == 1 and "nearR" or "nearL"
		local near = self[nk] or NEAR
		near += ((ear or type(src) == "table" and src.near or NEAR) - near) * (self.fresh and 1 or 1 - exp(-6 * dt))
		self[nk] = near
		local arm = chest:Inverse() * lay(hand, armDir(hand, sh, elbow, near), R.RightVector)
		-- an arm that reaches behind his neck would spin about itself like a drill: it turns after, never quicker than a wrist does
		local was, u, x = i == 1 and self.rollR or self.rollL, arm.UpVector, arm.RightVector
		if was.x and not self.fresh then
			local off = was.off
			if not (src == "gun" and b.two) then
				local old = was.x - (was.u + u) * (u:Dot(was.x) / (1 + max(was.u:Dot(u), -0.9)))
				off = atan2(x:Cross(old):Dot(u), x:Dot(old))
			end
			local most = abs(off)
			if most > 2e-3 then
				off *= 1 - min(1, dt * SPIN * (1 - exp(-40 * most / SPIN)) / most)
				arm *= CFrame.Angles(0, off, 0)
				x = arm.RightVector
			else
				off = 0
			end
			was.off = off
		end
		was.u, was.x = u, x
		J[i == 1 and "rs" or "ls"] = arm
		if i == 1 then
			self:thing(dt, b, true)
		end
	end
	if not b.two then
		self:thing(dt, b)
	end
	J.newMag, J.oldTilt = b.newMag, b.oldTilt
end
function Life.flip(spot) -- the same for the other hand
	local m = spot.flipped
	if not m then
		m = { sp = spot.sp, p = V3(-spot.p.X, spot.p.Y, spot.p.Z), e = V3(-spot.e.X, spot.e.Y, spot.e.Z) }
		spot.flipped = m
	end
	return m
end

-- ----- hands that go on working in a base pose: how far they are from their place in this moment (side, up, back) -----
local WORKS = {
	type = function(self, side, t) -- fingers: in bursts
		local on = smooth(sin(t * 0.9 + self.air) * 2 + 1.2)
		return V3(0.03 * sin(t * 2.3 + side), 0.045 * max(0, sin(t * (side > 0 and 23 or 19) + side)) * on, 0.02 * sin(t * 1.7 + 2 * side))
	end,
	write = function(self, side, t)
		if side < 0 then
			return V3(0, 0, 0.03 * sin(t * 0.4))
		end
		local line = t * 0.22 % 1 -- one line, then back to the left
		local on = line < 0.86 and 1 or 0
		local x = line < 0.86 and line / 0.86 or 1 - smooth((line - 0.86) / 0.14)
		return V3(-0.16 + 0.34 * x + 0.018 * sin(t * 17) * on, line >= 0.86 and 0.05 * sin(PI * (line - 0.86) / 0.14) or 0.014 * abs(sin(t * 11)) * on, 0.018 * sin(t * 14 + 1) * on)
	end,
	note = function(self, side, t)
		if side < 0 then
			return ZERO
		end
		local on = smooth(sin(t * 0.7) * 3 + 1.6) -- he writes, he looks
		local line = t * 0.4 % 1
		return V3(-0.06 + 0.12 * (line < 0.8 and line / 0.8 or 1 - smooth((line - 0.8) / 0.2)) + 0.012 * sin(t * 17) * on, 0.012 * abs(sin(t * 11)) * on, 0.012 * sin(t * 14 + 1) * on)
	end,
	wipe = function(self, side, t)
		local a = t * 3.1
		return side > 0 and V3(0.34 * sin(a) + 0.18 * sin(t * 0.7), 0, 0.16 * cos(a)) or ZERO
	end,
	count = function(self, side, t) -- from the pile in the left hand to the one on the right
		local u = t * 1.9 % 1
		if side < 0 then
			return V3(0.05 * smooth(1 - abs(u - 0.1) * 5), 0.02 * sin(TAU * u), 0)
		end
		return V3(-0.30 + 0.62 * smooth(u < 0.5 and u * 2 or 2 - 2 * u), 0.10 * abs(sin(TAU * u)), -0.04 * sin(TAU * u))
	end,
	sweep = function(self, side, t) -- a stroke, a small lift on the way back
		local u = t * 0.62 % 1
		local x = u < 0.55 and smooth(u / 0.55) or 1 - smooth((u - 0.55) / 0.45)
		return V3((side > 0 and 0.62 or 0.20) * (x - 0.5), u > 0.55 and 0.10 * sin(PI * (u - 0.55) / 0.45) or 0, -0.10 * x * (side > 0 and 1 or 0.3))
	end,
	fix = function(self, side, t)
		local on = smooth(sin(t * 0.8 + side) * 2 + 1)
		return V3(0.05 * sin(t * 3.1 + side) * on, 0.05 * sin(t * 2.3 + 2 * side), 0.06 * sin(t * 3.7) * on * (side > 0 and 1 or 0.3))
	end,
	rope = function(self, side, t)
		local u = t * 0.36 % 1 -- down with his weight, up with the bell
		local y = u < 0.42 and smooth(u / 0.42) or 1 - smooth((u - 0.42) / 0.58)
		return V3(0, 0.75 - 1.35 * y, -0.05 * y)
	end,
	balance = function(self, side, t)
		return V3(0, 0.16 * side * (sin(t * 1.9) + 0.5 * sin(t * 3.1 + 1)), 0.05 * sin(t * 1.3))
	end,
	hang = function(self, side, t)
		return side > 0 and ZERO or V3(0.10 * sin(t * 2.1), 0.10 * sin(t * 1.6 + 1), 0.08 * sin(t * 2.6))
	end,
}
Life.WORKS = WORKS

-- ----- legs: from the hips to the soles -----
-- A bent knee: the block is longer than the way from the sole to the hip. Its upper end goes up inside the jacket, along the spine: never out of his back, only a little out of his belly (that is the knee)
function Life:legs(dt, q, b)
	local J, hip, R, chest = self.J, b.hip, b.R, b.chest
	local inv = chest:Inverse()
	local right, up = R.RightVector, R.UpVector
	local bx, bz = sin(b.face), cos(b.face) -- backwards
	local slope = clamp((up.X * bx + up.Z * bz) / max(up.Y, 0.35), -1.2, 1.2) -- how the spine runs
	local loose = b.pose.loose or 0 -- on the ground his legs slide out in front of him: there the end may come out a little
	self.loose = self.fresh and loose or self.loose + clamp(loose - self.loose, -0.6 * dt, 2 * dt)
	local behind = 0.07 + 0.38 * min(b.gait, 1) + self.loose
	for i = 1, 2 do
		local f, s = i == 1 and self.r or self.l, i == 1 and 1 or -1
		local h = hip + right * (0.5 * s)
		local fy = f.y + f.up
		if b.seated then
			fy = max(fy, hip.Y - 1.97) -- a high stool: his feet hang
		end
		local c = leg(h.X, h.Y, h.Z, f.x, fy, f.z, f.yaw)
		local upright = smooth((up.Y - 0.25) / 0.3)
		if upright > 0 then
			local far, limit, x0, f0, x = 0.5 * sqrt((h.X - f.x) ^ 2 + (h.Y - fy) ^ 2 + (h.Z - f.z) ^ 2), nil, 0, 0, 0
			for k = 1, 5 do -- its upper end: how far behind the spine. The hip the leg points at is moved until it fits
				local top = c.Position + c.UpVector
				local out = (top.X - h.X) * bx + (top.Z - h.Z) * bz - (top.Y - h.Y) * slope
				if k == 1 then
					if out < behind and out > -0.62 then
						break
					end
					limit = mixn(out, out > behind and behind or -0.62, upright)
				end
				local f1 = out - limit
				if abs(f1) < 0.008 then
					break
				end
				local new = k == 1 and x - f1 * far or abs(f1 - f0) > 1e-3 and x - f1 * clamp((x - x0) / (f1 - f0), 0.1 * far, 4 * far) or x - f1 * far
				x0, f0, x = x, f1, clamp(new, -3, 3)
				c = leg(h.X + bx * x, h.Y, h.Z + bz * x, f.x, fy, f.z, f.yaw)
			end
		end
		-- on the knee this leg lies on the ground behind him like a shin
		if b.changed or self.fresh then
			f.knee = self.fresh or not b.pose.order
		end
		local lies = f.knee and b.pose.shin and (b.pose.shin == 2 or i == 1) and 1 or 0
		f.lie = self.fresh and lies or (f.lie or 0) + clamp(lies - (f.lie or 0), -dt / 0.30, dt / 0.34)
		if f.lie > 0.001 then
			local w = smooth(f.lie)
			local flat = CF(f.x, fy + 0.5, f.z) * CFrame.Angles(0, f.yaw, 0) * CFrame.Angles(rad(-90), 0, 0) * CF(0, 1, 0)
			local sole = (c * V3(0, -1, 0)):Lerp(flat * V3(0, -1, 0), w)
			local m = c:Lerp(flat, w)
			c = m + (sole - m * V3(0, -1, 0))
			local under = fy - (c.Y - abs(c.UpVector.Y) - 0.5 * (abs(c.RightVector.Y) + abs(c.LookVector.Y)))
			if under > 0 then
				c += V3(0, under, 0)
			end
		end
		J[i == 1 and "rh" or "lh"] = inv * c
	end
end

-- ===== base poses =====
-- kind = stand seat floor kneel. hip = belt: beside, height, behind the middle between his feet (seat: from the middle of the seat, height over it). tor = chest: back, -, right side up. head = added to where he looks (degrees)
-- r l = where the hands are (nil = they hang, or what he likes to do with them), feet = where the feet stand (nil = at ease; seat: z = more or less than his legs reach). load = weight on the right leg (+1) or the left one
-- order = { side, seconds, T, lift }: which foot goes when on the way down. upper = only what arms and head do: on a seat it goes on top of sitting. carries = the arms keep it while he walks. eyes = "ahead" or "work" when there is nothing to look at. exact = he stands on his place, not a bit further
local P = {}
local function pose(name, kind, t)
	t.kind, t.name = kind, name
	t.hip = t.hip and V3(t.hip[1], t.hip[2], t.hip[3]) or V3(0, 1.955, 0)
	t.tor = t.tor and V3(t.tor[1], t.tor[2], t.tor[3]) * RAD or V3(-1.5, 0, 0) * RAD
	t.head = t.head and V3(t.head[1], t.head[2], t.head[3]) * RAD or ZERO
	if kind == "seat" then
		t.seat, t.turns = true, false
	end
	P[name] = t
	return t
end
local EAR = at("h", 0.86, -0.20, -0.14, 0.17, -0.89, -0.43) -- the phone at his ear: the elbow down and a little in front, not out to the side
EAR.near = 1.3 -- so the block lies exactly along the elbow way (below it the shoulder rule turns it out like a wing)
local function both(space, x, y, z, ex, ey, ez) -- the same for both hands
	return at(space, x, y, z, ex, ey, ez), at(space, -x, y, z, -ex, ey, ez)
end
-- what his hands do when they have nothing to do
local ARMS = {}
local function arms(name, r, l)
	ARMS[name] = { name = name, r = r, l = l }
end
arms("hang")
arms("front", at("c", 1.06, -0.90, -0.80, 0.10, 0.92, 0.40), at("c", -1.02, -0.88, -0.86, -0.10, 0.92, 0.40)) -- hands low in front of the belt. All of these: straight block arms, so the hands stay on the side of their shoulder and nothing goes into the chest
arms("back", at("c", 1.28, -0.94, 0.56, 0.20, 0.95, -0.34), at("c", -1.26, -0.92, 0.60, -0.20, 0.95, -0.34))
arms("belt", at("c", 1.34, -0.90, -0.56, 0.20, 0.90, 0.36), at("c", -1.34, -0.90, -0.56, -0.20, 0.90, 0.36)) -- thumbs in the belt
arms("belt_r", at("c", 1.34, -0.90, -0.56, 0.20, 0.90, 0.36))
arms("belt_l", nil, at("c", -1.34, -0.90, -0.56, -0.20, 0.90, 0.36))
arms("pocket", at("c", 1.46, -0.98, -0.26, 0.08, 0.97, 0.18), at("c", -1.46, -0.98, -0.26, -0.08, 0.97, 0.18))
arms("pocket_l", nil, at("c", -1.46, -0.98, -0.26, -0.08, 0.97, 0.18))
arms("cross", at("c", 0.98, -0.78, -0.96, 0.18, 0.88, 0.46), at("c", -1.10, -0.92, -0.74, -0.14, 0.92, 0.36)) -- crossed arms are not possible with blocks (they stood out like a doll or went through each other): hands together in front of him
arms("hold_arm", at("c", 1.00, -0.80, -0.92, 0.18, 0.88, 0.44), at("c", -1.46, -1.02, -0.16, -0.06, 0.97, 0.12)) -- one hand in front of her, the other arm hangs
Life.ARMS = ARMS
Life.LIKES = { -- what they do with them, by mood (more often in the list = more often done)
	calm = { "hang", "hang", "hang", "pocket", "belt_r", "front", "pocket_l" }, -- "cross" read as a doll with its arms out on a man who does nothing
	tired = { "hang", "hang", "pocket", "pocket_l" },
	afraid = { "front", "hold_arm", "hang" },
	angry = { "hang", "hang", "belt" },
	cold = { "front", "back", "hang", "pocket" },
	sad = { "hang", "hold_arm", "front", "pocket" },
	woman = { "hang", "hold_arm", "cross", "front", "pocket", "hang" },
}

-- ----- on his feet
pose("stand", "stand", {})
pose("stand_wide", "stand", { hip = { 0, 1.90, 0.02 }, tor = { 0, 0, 0 }, feet = { r = { 0.74, 0.02, -0.20 }, l = { -0.72, -0.10, 0.12 } }, load = 0.15, r = at("c", 1.62, -1.00, -0.16, 0.05, 1, 0.12), l = at("c", -1.62, -1.00, -0.12, -0.05, 1, 0.10) })
pose("guard", "stand", { hip = { 0, 1.91, 0.02 }, tor = { 0.5, 0, 0 }, feet = { r = { 0.70, 0.02, -0.18 }, l = { -0.68, -0.08, 0.12 } }, load = -0.2, r = ARMS.front.r, l = ARMS.front.l })
pose("arms_crossed", "stand", { upper = true, tor = { 1.5, 0, 0 }, r = ARMS.cross.r, l = ARMS.cross.l })
pose("hands_back", "stand", { upper = true, tor = { 0.5, 0, 0 }, r = ARMS.back.r, l = ARMS.back.l })
pose("hands_front", "stand", { upper = true, r = ARMS.front.r, l = ARMS.front.l })
pose("hands_pocket", "stand", { upper = true, r = ARMS.pocket.r, l = ARMS.pocket.l, carries = true })
pose("hands_belt", "stand", { upper = true, r = ARMS.belt.r, l = ARMS.belt.l })
pose("lean_wall", "stand", { wall = true, turns = false, exact = true, hip = { 0.05, 1.87, 0.10 }, tor = { 9, 0, -2 }, head = { -5, 0, 0 }, feet = { r = { 0.44, -0.62, -0.10 }, l = { -0.50, -0.30, 0.12 } }, load = -0.8, r = ARMS.cross.r, l = ARMS.cross.l })
pose("hold_wall", "stand", { turns = false, exact = true, hip = { 0.06, 1.88, -0.02 }, tor = { -11, 0, -3 }, head = { -12, 0, 0 }, feet = { r = { 0.50, 0.30, -0.10 }, l = { -0.52, -0.42, 0.10 } }, load = -0.6, r = at("d", 0.92, 3.95, -1.92, 0.35, -0.45, 0.8) })
pose("lean_rail", "stand", { turns = false, exact = true, hip = { 0, 1.86, 0.16 }, tor = { -17, 0, 1 }, head = { 4, 0, 0 }, feet = { r = { 0.54, 0.34, -0.12 }, l = { -0.52, 0.02, 0.10 } }, load = 0.6, r = at("t", 0.66, 3.20, -1.62, 0.55, 0.30, 0.9), l = at("t", -0.60, 3.20, -1.66, -0.55, 0.30, 0.9) })
pose("work_bench", "stand", { turns = false, exact = true, eyes = "work", eyesP = -0.48, hip = { 0, 1.90, 0.02 }, tor = { -13, 0, 0 }, feet = { r = { 0.55, 0.12, -0.14 }, l = { -0.52, -0.22, 0.08 } }, r = at("t", 0.60, 3.20, -1.70, 0.45, 0.55, 0.8), l = at("t", -0.72, 3.20, -1.62, -0.45, 0.55, 0.8) })
pose("hands_table", "stand", { upper = true, turns = false, exact = true, hip = { 0, 1.89, 0.10 }, tor = { -20, 0, 0 }, head = { 7, 0, 0 }, feet = { r = { 0.56, 0.26, -0.12 }, l = { -0.54, 0.06, 0.10 } }, r = at("t", 0.74, 3.20, -1.58, 0.42, 0.78, 0.45), l = at("t", -0.72, 3.20, -1.62, -0.42, 0.78, 0.45), sit = { tor = { -9, 0, 0 }, r = at("t", 0.52, 3.20, -1.32, 0.6, 0.02, 0.9), l = at("t", -0.50, 3.20, -1.40, -0.6, 0.02, 0.9) } })
pose("type", "stand", { upper = true, turns = false, exact = true, eyes = "work", eyesP = -0.34, hip = { 0, 1.92, 0.02 }, tor = { -8, 0, 0 }, feet = { r = { 0.54, 0.10, -0.12 }, l = { -0.52, -0.10, 0.10 } }, r = at("t", 0.52, 3.27, -1.62, 0.55, 0.20, 0.9), l = at("t", -0.52, 3.27, -1.62, -0.55, 0.20, 0.9), sit = { tor = { -6, 0, 0 } }, works = "type" })
pose("warm", "stand", { upper = true, exact = true, eyes = "work", eyesP = -0.35, hip = { 0, 1.91, 0.03 }, tor = { -9, 0, 0 }, r = at("c", 0.54, 0.10, -1.55, 0.45, -0.35, 0.9), l = at("c", -0.52, 0.12, -1.50, -0.45, -0.35, 0.9), T = 0.8 })
pose("atback", "stand", { upper = true, tor = { -1, 0, -1.5 }, r = at("c", 1.10, -0.92, 0.66, 0.55, 0.95, -0.15), l = at("c", -1.56, -0.98, -0.28, -0.05, 1, 0.25), T = 0.45 })
pose("feed", "stand", { upper = true, eyes = "work", eyesP = -0.5, tor = { -5, 0, 0 }, l = at("c", -0.66, -0.36, -1.02, -0.5, 0.25, 0.9) })
pose("fists", "stand", { upper = true, carries = true, hip = { 0, 1.90, 0 }, tor = { -5, 0, 0 }, head = { -4, 0, 0 }, shrug = 0.05, feet = { r = { 0.58, 0.40, -0.22 }, l = { -0.52, -0.40, 0.04 } }, r = at("c", 0.56, 0.42, -1.08, 0.62, -0.62, 0.48), l = at("c", -0.42, 0.52, -1.34, -0.55, -0.62, 0.56), T = 0.3 })
pose("hands_up", "stand", { upper = true, carries = true, tor = { 2, 0, 0 }, shrug = 0.05, r = at("c", 1.72, 1.92, -0.42, -0.02, -1, 0.22), l = at("c", -1.68, 1.86, -0.46, 0.02, -1, 0.22), T = 0.5 })
pose("hands_head", "stand", { upper = true, carries = true, tor = { 1, 0, 0 }, r = at("h", 0.78, 0.10, 0.36, 0.85, -0.80, -0.35), l = at("h", -0.78, 0.10, 0.36, -0.85, -0.80, -0.35), T = 0.6 })

-- ----- with something in the hand
pose("on_phone", "stand", { upper = true, carries = true, head = { -4, 4, -11 }, tor = { -1.5, 0, 1.5 }, r = EAR, T = 0.55, prop = "ear", thing = "phone" })
pose("read_phone", "stand", { upper = true, carries = true, eyes = "work", eyesP = -0.55, head = { 0, 0, 0 }, tor = { -4, 0, 0 }, r = at("c", 0.62, -0.10, -1.18, 0.55, -0.25, 0.9), T = 0.5, prop = "read", thing = "phone" })
pose("carry_box", "stand", { thing = "box", upper = true, carries = true, tor = { 5, 0, 0 }, r = at("c", 1.14, -0.62, -1.18, 0.20, 0.72, 0.66), l = at("c", -1.14, -0.62, -1.18, -0.20, 0.72, 0.66), T = 0.4 })
pose("carry_bag", "stand", { thing = "bag", upper = true, carries = true, tor = { 0, 0, 3.5 }, load = -0.4, r = at("c", 1.62, -1.08, -0.06, 0.02, 1, 0.05) }) -- heavy: he leans away from it
pose("carry_things", "stand", { upper = true, carries = true, r = at("c", 0.70, -0.42, -1.00, 0.62, 0.45, 0.8) }) -- a cup, keys: in front of the belly
pose("read", "stand", { upper = true, carries = true, eyes = "work", eyesP = -0.50, tor = { -3, 0, 0 }, l = at("c", -0.52, -0.32, -1.12, -0.60, 0.25, 0.85), thing = "book" }) -- a book, a paper: in the left hand, the right one is free
pose("note", "stand", { upper = true, carries = true, eyes = "work", eyesP = -0.52, tor = { -4, 0, 0 }, l = at("c", -0.48, -0.34, -1.14, -0.60, 0.25, 0.85), r = at("c", 0.34, 0.02, -1.24, 0.75, 0.10, 0.7), thing = "book", works = "note" }) -- writes into a book while he stands
pose("on_radio", "stand", { upper = true, carries = true, head = { -2, 4, 0 }, r = at("h", 0.42, -0.62, -1.06, 0.72, -0.62, 0.20), thing = "radio", prop = "mouth" })
pose("carry_sack", "stand", { upper = true, carries = true, tor = { -3, 0, 4 }, head = { 0, 6, 5 }, r = at("c", 1.28, 0.95, -0.82, 0.30, -0.80, 0.45), thing = "sack" })
pose("shovel", "stand", { eyes = "work", eyesP = -0.5, hip = { 0, 1.86, 0.06 }, tor = { -14, 0, 0 }, feet = { r = { 0.66, 0.22, -0.20 }, l = { -0.60, -0.26, 0.10 } }, r = at("c", 0.74, -0.10, -0.86, 0.62, 0.42, 0.55), l = at("c", -0.34, -0.86, -1.26, -0.55, 0.70, 0.6), thing = "shovel" })
pose("light_low", "stand", { thing = "light", upper = true, carries = true, l = at("c", -1.10, -0.72, -1.05, -0.30, 0.75, 0.75) })
pose("light_up", "stand", { thing = "light", beam = 1.6, upper = true, carries = true, l = at("c", -1.02, 0.56, -1.40, -0.55, -0.25, 0.9) })

-- ----- sitting (hip over the seat, feet as far in front as his legs reach)
local KNEE_R, KNEE_L = both("s", 0.80, 0.46, -1.22, 0.42, 0.55, 0.72)
pose("sit_chair", "seat", { hip = { 0, 0.20, -0.34 }, tor = { -2, 0, 0 }, feet = { r = { 0.60, 0.05, -0.12 }, l = { -0.56, -0.06, 0.10 } }, r = KNEE_R, l = KNEE_L })
pose("sit_stool", "seat", { hip = { 0, 0.18, -0.10 }, tor = { -9, 0, 0 }, head = { 3, 0, 0 }, feet = { r = { 0.66, 0.08, -0.16 }, l = { -0.62, -0.10, 0.14 } }, r = at("s", 0.70, 0.42, -1.20, 0.45, 0.6, 0.7), l = at("s", -0.76, 0.40, -1.10, -0.45, 0.6, 0.7) })
pose("sit_back", "seat", { hip = { 0, 0.20, -0.46 }, tor = { 13, 0, -2 }, head = { -8, 0, 0 }, feet = { r = { 0.64, -0.10, -0.14 }, l = { -0.58, 0.06, 0.10 } }, r = at("s", 1.32, 0.86, -0.90, 0.10, 0.55, 0.9), l = at("s", -1.32, 0.86, -0.90, -0.10, 0.55, 0.9) }) -- like a man who owns the chair: arms on the rests
pose("sit_lean", "seat", { hip = { 0, 0.20, -0.30 }, tor = { -25, 0, 0 }, head = { 13, 0, 0 }, feet = { r = { 0.70, 0.12, -0.16 }, l = { -0.66, -0.02, 0.14 } }, r = at("s", 0.50, 0.66, -1.62, 0.62, 0.45, 0.8), l = at("s", -0.46, 0.60, -1.70, -0.62, 0.45, 0.8) }) -- elbows on the knees
pose("sit_table", "seat", { hip = { 0, 0.20, -0.36 }, tor = { -8, 0, 0 }, head = { 2, 0, 0 }, feet = { r = { 0.56, 0.10, -0.10 }, l = { -0.54, 0.0, 0.10 } }, r = at("t", 0.50, 3.20, -1.34, 0.62, 0.04, 0.9), l = at("t", -0.46, 3.20, -1.44, -0.62, 0.04, 0.9) })
pose("sit_car", "seat", { car = true, hip = { 0, 0.18, -0.10 }, tor = { 10, 0, 0 }, head = { -5, 0, 0 }, eyes = "ahead", feet = { r = { 0.44, 0, -0.04 }, l = { -0.44, -0.05, 0.04 } }, r = KNEE_R, l = KNEE_L })
pose("drive", "seat", { car = true, hip = { 0.6, 0.18, -0.10 }, tor = { 8, 0, 0 }, head = { -4, 0, 0 }, eyes = "ahead", feet = { r = { 1.0, -0.05, -0.04 }, l = { 0.14, 0.05, 0.06 } }, wheel = true, r = at("w", 0.36, -1.15, 0.55, 0.10, 0.3, 1), l = at("w", -0.30, -0.25, 0.10, -0.05, -0.20, 1) }) -- hands low on the wheel: his arm is not in the picture of the one beside him. 0.6 to the middle: his left arm stood outside the door of the van (R6 is wider than the seat)
pose("sit_still", "seat", { still = true, hip = { 0, 0.20, -0.46 }, tor = { 11, 0, -3 }, head = { -24, 5, 4 }, feet = { r = { 0.64, -0.10, -0.14 }, l = { -0.58, 0.06, 0.10 } }, r = at("s", 1.32, 0.84, -0.90, 0.10, 0.55, 0.9), l = at("s", -0.42, 0.56, -1.12, -0.62, 0.45, 0.75), T = 1.2 }) -- he sits, and nothing of him moves any more: one hand slid into his lap
pose("sit_floor", "seat", { floor = true, loose = 0.4, order = { { 1, 0.10, 0.42, 0.10 }, { -1, 0.55, 0.45, 0.10 } }, hip = { 0, 0.44, 0.10 }, tor = { 11, 0, -3 }, head = { -12, 0, 0 }, feet = { r = { 0.62, -0.50, -0.22 }, l = { -0.52, -0.42, 0.12 } }, r = at("s", 1.36, 0.10, -0.42, 0.10, 1, 0.35), l = at("s", -1.02, 0.86, -1.02, -0.30, 0.55, 0.8) }) -- on the ground against a wall

-- ----- low
pose("kneel", "kneel", { turns = false, order = { { -1, 0, 0.24, 0.14 }, { 1, 0.16, 0.34, 0.10 } }, hip = { 0.02, 0.86, 0.10 }, tor = { -9, 0, 0 }, head = { 2, 0, 0 }, feet = { r = { 0.60, 1.66, -0.04 }, l = { -0.52, -0.66, 0.04 } }, shin = 1, r = at("c", 1.30, -0.72, -0.62, 0.30, 0.85, 0.45), l = at("c", -0.94, -0.62, -1.00, -0.40, 0.65, 0.75) })
pose("kneel_both", "kneel", { turns = false, order = { { 1, 0.05, 0.40, 0.10 }, { -1, 0.42, 0.40, 0.08 } }, hip = { 0, 0.80, 0.34 }, tor = { -4, 0, 0 }, feet = { r = { 0.56, 1.78, -0.06 }, l = { -0.54, 1.74, 0.06 } }, shin = 2, r = ARMS.pocket.r, l = ARMS.pocket.l })
pose("crouch", "kneel", { turns = false, order = { { 1, 0, 0.26, 0.08 } }, hip = { 0, 1.10, 0.36 }, tor = { -24, 0, 0 }, head = { 8, 0, 0 }, feet = { r = { 0.58, 0.62, -0.12 }, l = { -0.54, -0.30, 0.10 } }, r = at("c", 0.92, -0.62, -1.10, 0.45, 0.55, 0.8), l = at("c", -0.92, -0.62, -1.10, -0.45, 0.55, 0.8) })
pose("lie", "floor", { lies = true, loose = 0.5, order = { { 1, 0.35, 0.5, 0.12 }, { -1, 0.75, 0.5, 0.12 } }, turns = false, hip = { 0, 0.50, 0.95 }, tor = { 88, 0, 0 }, head = { 0, 0, 0 }, feet = { r = { 0.56, -1.02, -0.16 }, l = { -0.56, -1.00, 0.16 } }, r = at("c", 0.62, -0.38, -0.98, 0.65, 0.35, 0.55), l = at("c", -1.56, -1.00, -0.02, -0.02, 1, 0) })

-- ----- with a gun: arms and gun are the ones of the armed men (SoldierLife.KITS), low = both hands, muzzle at the ground, aim = at q.aimAt
for _, n in ipairs({ "pistol", "rifle", "shotgun", "uzi" }) do
	pose(n .. "_low", "stand", { upper = true, carries = true, gun = "low", thing = n, hip = { 0, 1.93, 0.02 }, tor = { -2.5, 0, 0 }, feet = { r = { 0.60, 0.16, -0.18 }, l = { -0.54, -0.16, 0.08 } } })
	pose(n .. "_aim", "stand", { upper = true, carries = true, gun = "aim", thing = n, hip = { 0, 1.89, 0.02 }, tor = { -5, 0, 0 }, head = { -3, 0, n == "pistol" and -2 or -6 }, feet = { r = { 0.60, 0.26, -0.20 }, l = { -0.52, -0.26, 0.06 } } })
end

-- ----- more things people of this story do. moves = { hand, x y z how far, beats a second, start }: the hands go on working (function `works`)
pose("write", "stand", { upper = true, turns = false, exact = true, eyes = "work", eyesP = -0.52, hip = { 0, 1.90, 0.04 }, tor = { -14, 0, 0 }, head = { 2, 0, 3 }, r = at("t", 0.50, 3.20, -1.52, 0.70, 0.10, 0.8), l = at("t", -0.62, 3.20, -1.34, -0.75, 0.02, 0.8), sit = { tor = { -15, 0, 0 } }, works = "write" })
pose("count", "stand", { upper = true, turns = false, exact = true, eyes = "work", eyesP = -0.50, hip = { 0, 1.90, 0.04 }, tor = { -11, 0, 0 }, head = { 1, 0, 0 }, r = at("t", 0.40, 3.24, -1.50, 0.70, 0.15, 0.8), l = at("t", -0.40, 3.24, -1.46, -0.72, 0.10, 0.8), sit = { tor = { -12, 0, 0 } }, works = "count" })
pose("sweep", "stand", { upper = true, eyes = "work", eyesP = -0.55, hip = { 0, 1.90, 0.02 }, tor = { -10, 0, 0 }, feet = { r = { 0.58, 0.18, -0.16 }, l = { -0.52, -0.18, 0.08 } }, r = at("c", 0.62, -0.62, -1.02, 0.55, 0.65, 0.7), l = at("c", -0.30, 0.10, -1.12, -0.85, 0.05, 0.65), thing = "broom", works = "sweep" })
pose("umbrella", "stand", { upper = true, carries = true, r = at("c", 0.92, -0.10, -0.98, 0.42, 0.35, 0.85), thing = "umbrella" })
pose("fix", "stand", { turns = false, exact = true, eyes = "work", eyesP = 0.32, hip = { 0, 1.93, 0.0 }, tor = { 3, 0, 0 }, feet = { r = { 0.54, 0.05, -0.12 }, l = { -0.52, -0.12, 0.08 } }, r = at("c", 0.44, 1.42, -1.22, 0.50, -0.70, 0.60), l = at("c", -0.42, 1.30, -1.28, -0.50, -0.70, 0.60), works = "fix" }) -- a lamp or a fuse box
pose("rope", "stand", { turns = false, exact = true, eyes = "work", eyesP = 0.25, hip = { 0, 1.88, 0.04 }, tor = { -3, 0, 0 }, feet = { r = { 0.62, 0.20, -0.16 }, l = { -0.58, -0.10, 0.10 } }, r = at("c", 0.20, 0.55, -1.12, 0.75, -0.35, 0.6), l = at("c", -0.16, 0.10, -1.14, -0.80, 0.0, 0.6), works = "rope" }) -- pulls the rope of a bell
pose("balance", "stand", { carries = true, wide = 0.20, hip = { 0, 1.91, 0 }, tor = { -3, 0, 0 }, feet = { r = { 0.30, 0.50, -0.05 }, l = { -0.26, -0.48, 0.03 } }, eyes = "work", eyesP = -0.40, r = at("c", 2.92, 0.30, -0.42, -0.95, 0.12, 0.26), l = at("c", -2.90, 0.42, -0.36, 0.95, 0.05, 0.24), works = "balance" }) -- over a plank
pose("hang", "stand", { hangs = true, carries = true, turns = false, hip = { 0.10, 1.95, 0.05 }, tor = { 4, 0, -7 }, head = { 14, 0, 4 }, shrug = 0.12, r = at("c", 1.12, 2.36, -0.42, 0.12, -1, 0.14), l = at("c", -1.55, -0.72, -0.72, -0.05, 0.85, 0.5), works = "hang" }) -- by one hand over an edge
pose("hand_up", "stand", { upper = true, r = at("c", 1.62, 1.30, -0.86, 0.04, -0.90, 0.42) }) -- "he waved": one hand, held still
pose("hold_edges", "stand", { upper = true, r = at("c", 0.62, 0.02, -0.92, 0.72, 0.42, 0.55), l = at("c", -0.62, 0.04, -0.94, -0.72, 0.42, 0.55) }) -- both hands at the edges of his cardigan
pose("hands_pits", "stand", { upper = true, shrug = 0.08, tor = { -3, 0, 0 }, r = ARMS.cross.r, l = ARMS.front.l }) -- cold: small, hands together
pose("hands_lap", "stand", { upper = true, r = at("c", 0.36, -0.90, -0.98, 0.70, 0.70, 0.5), l = at("c", -0.30, -0.86, -1.04, -0.70, 0.70, 0.5), sit = { tor = { -6, 0, 0 }, r = at("s", 0.32, 0.50, -1.10, 0.62, 0.45, 0.75), l = at("s", -0.26, 0.56, -1.16, -0.62, 0.45, 0.75) } })
pose("arms_out", "stand", { upper = true, r = at("c", 0.86, 0.12, -1.62, 0.25, 0.10, 0.95), l = at("c", -0.86, 0.12, -1.62, -0.25, 0.10, 0.95) }) -- give it to me
pose("wipe", "stand", { upper = true, turns = false, exact = true, eyes = "work", eyesP = -0.48, hip = { 0, 1.90, 0.04 }, tor = { -12, 0, 0 }, feet = { r = { 0.56, 0.12, -0.12 }, l = { -0.54, -0.18, 0.10 } }, r = at("t", 0.62, 3.20, -1.66, 0.50, 0.30, 0.85), works = "wipe" }) -- a counter
pose("hold_arm", "stand", { upper = true, r = ARMS.hold_arm.r, l = ARMS.hold_arm.l })
Life.POSES = P

-- upper poses on a seat: legs and belt of sitting, arms and head of the other one. Made once
local seated = {}
local function sitWith(up, seat)
	local key = up.name .. "/" .. seat.name
	local m = seated[key]
	if not m then
		m = table.clone(seat)
		local s = up.sit or {}
		m.name, m.upperName = key, up.name
		m.r, m.l, m.head, m.T, m.prop, m.works, m.eyes, m.eyesP, m.shrug = s.r or up.r or m.r, s.l or up.l or m.l, up.head, up.T, up.prop, up.works, up.eyes, up.eyesP, up.shrug
		m.tor = s.tor and V3(s.tor[1], s.tor[2], s.tor[3]) * RAD or up.sit and m.tor or m.tor + V3(up.tor.X * 0.4, 0, up.tor.Z)
		m.gun = up.gun
		m.thing, m.beam = up.thing, up.beam
		seated[key] = m
		P[key] = m
	end
	return m
end
Life.sitWith = sitWith

-- ===== from one kind of pose to another (measured on real people, anim/tools/bridge.py): T = seconds, hip = how much of the way is still to go (beside, height, behind), lean, head = degrees on the way =====
local function share(y, z)
	return function(u)
		return V3(1 - smooth(u), 1 - along(y, u), 1 - along(z, u))
	end
end
local function even(t)
	local k = {}
	for i, v in ipairs(t) do
		k[i] = { (i - 1) / (#t - 1), v }
	end
	return curve(k)
end
Life.WAYS = {
	any = { T = 0.8 },
	["stand>seat"] = { T = 1.4, hip = share({ 0, 0, 0.008, 0.07, 0.156, 0.30, 0.447, 0.592, 0.736, 0.87, 0.96, 0.992, 1 }, { 0, 0.08, 0.20, 0.375, 0.545, 0.665, 0.745, 0.812, 0.868, 0.912, 0.952, 0.983, 1 }), -- 16 people
		lean = even({ 0, -3, -9, -16, -22, -27, -30, -30, -27, -21, -13, -5, 0 }), head = even({ 0, -5, -9, -12, -17, -21, -22, -20, -17, -13, -8, -3, 0 }) },
	["seat>stand"] = { T = 1.3, hip = share({ 0, 0.003, 0.021, 0.076, 0.176, 0.338, 0.534, 0.703, 0.831, 0.922, 0.973, 0.996, 1 }, { 0, 0.008, 0.029, 0.081, 0.157, 0.24, 0.345, 0.475, 0.605, 0.725, 0.838, 0.930, 1 }), -- 23 people
		lean = even({ 0, -7, -14, -21, -25, -26, -25, -21, -16, -11, -6, -2, 0 }), head = even({ 0, -3, -7, -10, -9, -6, -3, -1, 0, 1, 1, 0, 0 }) },
	["stand>kneel"] = { T = 0.8, lean = even({ 0, -5, -12, -17, -17, -10, 0 }) },
	["kneel>stand"] = { T = 0.85, lean = even({ 0, -6, -14, -16, -10, -3, 0 }) },
	["stand>floor"] = { T = 1.8, lean = even({ 0, -14, -20, -10, 0 }) },
	["floor>stand"] = { T = 2.2, lean = even({ 0, 0, -14, -26, -20, -8, 0 }) },
}

-- ===== acts: what he does once, on top of any base pose =====
-- len = seconds. head, chest = keys { seconds, up, to his left, right side up } in degrees, hip = { seconds, beside, up, back } in studs, on top of what he does anyway.
-- r l = hands: { seconds, place, T }: from this moment the hand is on its way to that place and needs T seconds (place nil = back to what the pose wants). hold = { from, to }: this part is held when the act has to last longer.
-- pose = base pose afterwards (at = from which second). reach = { seconds when he is there, seconds when he lets go }: he bends so far that his hand gets to the thing. step = { { seconds, beside, back, turn }, .. }: his place moves, his feet follow.
-- shows / hides = from / until this second one sees the thing in his hand. contact = the moments that make a noise. mirror = to any side, swap = with any hand, lasts = until somebody ends it, look = false: his eyes are free
local A = {}
local function keys(t)
	local k = {}
	for i, v in ipairs(t) do
		k[i] = { v[1], V3(v[2] or 0, v[3] or 0, v[4] or 0), v[5] }
	end
	return curve(k)
end
local function act(name, len, t)
	t.name, t.len = name, len
	for _, n in ipairs({ "head", "chest", "hip" }) do
		if t[n] then
			t[n] = keys(t[n])
		end
	end
	if t.shrug then
		t.shrug = curve(t.shrug)
	end
	A[name] = t
end
-- ----- head
act("nod", 1.0, { head = { { 0 }, { 0.17, -9 }, { 0.36, 1 }, { 0.54, -5 }, { 0.78, 0, 0, 0, "rest" } }, chest = { { 0 }, { 0.20, -1.2 }, { 0.6, 0 } } })
act("nod_slow", 1.4, { head = { { 0 }, { 0.42, -12, 0, 0, "rest" }, { 0.62, -12, 0, 0, "rest" }, { 1.25, 0, 0, 0, "rest" } }, chest = { { 0 }, { 0.45, -1.5 }, { 1.25, 0 } } })
act("shake_head", 1.35, { head = { { 0 }, { 0.20, -3, 10 }, { 0.50, -3, -11 }, { 0.80, -3, 8 }, { 1.05, -1, -3 }, { 1.30, 0, 0, 0, "rest" } } })
act("head_down", 3, { lasts = true, look = false, head = { { 0 }, { 0.8, -30, 2, 2, "rest" } }, chest = { { 0 }, { 0.9, -5, 0, 0, "rest" } } })
act("look_around", 4.8, { look = false, mirror = true, head = { { 0 }, { 0.16, -3, 5 }, { 0.72, 0, 52, -3 }, { 1.0, 0, 56, -4, "rest" }, { 2.1, 0, 54, -4, "rest" }, { 2.55, -7, 8, 0 }, { 3.0, 0, -44, 3 }, { 3.2, 0, -48, 4, "rest" }, { 4.05, 0, -46, 4, "rest" }, { 4.7, 0, 0, 0, "rest" } },
	chest = { { 0 }, { 1.0, 0, 2, 1.5, "rest" }, { 2.2, 0, 2, 1.5, "rest" }, { 3.2, 0, -2, -1.5, "rest" }, { 4.1, 0, -2, -1.5, "rest" }, { 4.7, 0, 0, 0, "rest" } }, hip = { { 0 }, { 1.2, -0.05 }, { 2.4, -0.05 }, { 3.4, 0.06 }, { 4.7, 0, 0, 0, "rest" } } })
act("look_back", 2.7, { look = false, mirror = true, step = { { 0.18, 0, 0, 46 }, { 1.75, 0, 0, -46 } }, head = { { 0 }, { 0.16, -2, 12 }, { 0.62, -4, 60, -4 }, { 0.95, 0, 66, -6, "rest" }, { 1.65, 0, 64, -6, "rest" }, { 2.15, -5, 22 }, { 2.65, 0, 0, 0, "rest" } } })
-- ----- talking without words
act("talk", 3, { talks = true, lasts = true })
act("listen", 3, { listens = true, lasts = true })
act("shrug", 1.5, { shrug = { { 0, 0 }, { 0.24, 0.17 }, { 0.62, 0.15 }, { 1.0, 0 } }, head = { { 0 }, { 0.26, 3, 0, 7 }, { 0.70, 2, 0, 6 }, { 1.2, 0, 0, 0, "rest" } }, r = { { 0, at("c", 1.42, -0.60, -0.86, 0.10, 0.75, 0.8), 0.30 }, { 0.78, nil, 0.55 } }, l = { { 0.03, at("c", -1.42, -0.60, -0.86, -0.10, 0.75, 0.8), 0.30 }, { 0.74, nil, 0.55 } } })
act("wave_off", 1.1, { swap = true, head = { { 0 }, { 0.3, 0, 6, 0 }, { 0.8, 0 } }, r = { { 0, at("c", 0.92, -0.18, -1.12, 0.55, 0.30, 0.9), 0.28 }, { 0.32, at("c", 1.66, -0.42, -0.96, 0.05, 0.75, 0.7), 0.20 }, { 0.60, nil, 0.45 } } }) -- forget it: from the belly outwards, low
local function toTarget(self, b, side) -- from the shoulder straight at what he looks at
	local sh = b.chest * V3(SHOULDER.X * side, SHOULDER.Y, 0)
	local q = b.q
	local dir = CFrame.Angles(0, b.face, 0) * V3(side * 0.12, -0.10, -1)
	if q.look then
		local d = self.at:PointToObjectSpace(q.ride and q.ride:PointToObjectSpace(q.look) or q.look) + V3(0, 2.6, 0) - sh
		if d.Magnitude > 1 then
			dir = d.Unit
		end
	end
	return sh + dir * 1.60, -dir
end
act("point", 1.8, { swap = true, aimed = true, hold = { 0.75, 1.25 }, r = { { 0, toTarget, 0.34 }, { 1.25, nil, 0.5 } }, chest = { { 0 }, { 0.32, -3 }, { 1.2, -2 }, { 1.7, 0, 0, 0, "rest" } }, hip = { { 0 }, { 0.35, 0, 0, -0.05 }, { 1.2, 0, 0, -0.04 }, { 1.7, 0, 0, 0, "rest" } } })
act("hand_chest", 1.8, { swap = true, hold = { 0.7, 1.2 }, r = { { 0, at("c", 0.42, 0.30, -0.86, 0.95, -0.35, 0.5), 0.36 }, { 1.2, nil, 0.5 } }, head = { { 0 }, { 0.4, -4, 0, 3 }, { 1.2, -3, 0, 3 }, { 1.7, 0, 0, 0, "rest" } } }) -- me
act("stop", 1.6, { hold = { 0.6, 1.1 }, r = { { 0, at("c", 1.02, 0.42, -1.52, 0.30, -0.55, 0.85), 0.26 }, { 1.1, nil, 0.45 } }, chest = { { 0 }, { 0.3, 2 }, { 1.5, 0 } } }) -- a flat hand: not one step
act("sigh", 3.2, { shrug = { { 0, 0 }, { 0.9, 0.10 }, { 1.2, 0.09 }, { 2.0, -0.06 }, { 3.1, 0 } }, head = { { 0 }, { 0.9, 5 }, { 1.9, -13, 2, 0 }, { 2.4, -13, 2, 0, "rest" }, { 3.1, 0, 0, 0, "rest" } }, chest = { { 0 }, { 0.95, 3.5 }, { 2.0, -5 }, { 3.1, 0, 0, 0, "rest" } }, look = false })
act("rub_neck", 2.6, { swap = true, look = false, hold = { 0.8, 1.7 }, r = { { 0, at("h", 0.62, -0.42, 0.50, 0.95, -0.35, -0.45), 0.62 }, { 0.85, at("h", 0.42, -0.50, 0.60, 0.95, -0.35, -0.45), 0.4 }, { 1.3, at("h", 0.66, -0.38, 0.50, 0.95, -0.35, -0.45), 0.4 }, { 1.8, nil, 0.6 } }, head = { { 0 }, { 0.55, -16, -8, 7 }, { 1.7, -14, -6, 8 }, { 2.5, 0, 0, 0, "rest" } }, chest = { { 0 }, { 0.6, -3 }, { 1.7, -3 }, { 2.5, 0 } } })
act("rub_face", 2.4, { look = false, r = { { 0, at("h", 0.34, -0.10, -0.98, 0.75, -0.60, -0.10), 0.45 }, { 0.75, at("h", 0.30, -0.42, -0.98, 0.75, -0.55, -0.05), 0.5 }, { 1.45, nil, 0.6 } }, head = { { 0 }, { 0.45, -14 }, { 1.3, -10 }, { 2.2, 0, 0, 0, "rest" } } })
act("check_watch", 1.9, { look = false, hold = { 0.6, 1.2 }, l = { { 0, at("c", -0.52, -0.12, -1.22, -0.72, -0.10, 0.85), 0.34 }, { 1.2, nil, 0.5 } }, head = { { 0 }, { 0.38, -25, 8, 0, "rest" }, { 1.2, -25, 8, 0, "rest" }, { 1.7, 0, 0, 0, "rest" } } })
act("wipe_hands", 2.2, { eyes = "work", look = false, r = { { 0, at("c", 0.62, -0.42, -1.05, 0.7, 0.45, 0.7), 0.35 }, { 0.5, at("c", 0.52, -0.62, -1.02, 0.7, 0.45, 0.7), 0.25 }, { 0.8, at("c", 0.62, -0.36, -1.05, 0.7, 0.45, 0.7), 0.25 }, { 1.1, at("c", 0.52, -0.62, -1.02, 0.7, 0.45, 0.7), 0.25 }, { 1.45, nil, 0.5 } }, l = { { 0.04, at("c", -0.44, -0.52, -1.05, -0.7, 0.45, 0.7), 0.35 }, { 0.55, at("c", -0.46, -0.40, -1.05, -0.7, 0.45, 0.7), 0.25 }, { 0.85, at("c", -0.44, -0.58, -1.05, -0.7, 0.45, 0.7), 0.25 }, { 1.4, nil, 0.5 } }, head = { { 0 }, { 0.4, -24 }, { 1.3, -22 }, { 1.9, 0, 0, 0, "rest" } } })
act("button", 1.8, { look = false, r = { { 0, at("c", 0.46, 0.62, -0.88, 0.9, -0.5, 0.4), 0.5 }, { 1.25, nil, 0.5 } }, l = { { 0.05, at("c", -0.42, 0.58, -0.90, -0.9, -0.5, 0.4), 0.5 }, { 1.2, nil, 0.55 } }, head = { { 0 }, { 0.4, 7 }, { 1.2, 6 }, { 1.7, 0, 0, 0, "rest" } }, chest = { { 0 }, { 0.5, 3 }, { 1.7, 1.5 } } }) -- closes his top button
act("tap", 1.2, { r = { { 0, at("t", 0.80, 3.20, -1.36, 0.45, 0.25, 0.9), 0.22 }, { 0.28, at("t", 0.80, 3.30, -1.36, 0.45, 0.25, 0.9), 0.09 }, { 0.37, at("t", 0.80, 3.20, -1.36, 0.45, 0.25, 0.9), 0.06 }, { 0.56, at("t", 0.80, 3.30, -1.36, 0.45, 0.25, 0.9), 0.09 }, { 0.65, at("t", 0.80, 3.20, -1.36, 0.45, 0.25, 0.9), 0.06 }, { 0.84, at("t", 0.80, 3.30, -1.36, 0.45, 0.25, 0.9), 0.09 }, { 0.93, at("t", 0.80, 3.20, -1.36, 0.45, 0.25, 0.9), 0.06 } }, contact = { 0.43, 0.71, 0.99 } }) -- a ring on wood, three times
act("flinch", 0.9, { quick = true, look = false, shrug = { { 0, 0 }, { 0.08, 0.16 }, { 0.35, 0.08 }, { 0.8, 0 } }, head = { { 0 }, { 0.08, -12, 4, 4 }, { 0.35, -6, 2, 2 }, { 0.85, 0, 0, 0, "rest" } }, chest = { { 0 }, { 0.09, -7 }, { 0.35, -4 }, { 0.85, 0, 0, 0, "rest" } }, hip = { { 0 }, { 0.10, 0, -0.12, 0.05 }, { 0.4, 0, -0.06, 0.03 }, { 0.85, 0, 0, 0, "rest" } }, r = { { 0.02, at("c", 1.12, 0.02, -0.98, 0.45, 0.2, 0.8), 0.14 }, { 0.42, nil, 0.4 } }, l = { { 0, at("c", -1.06, 0.06, -1.00, -0.45, 0.2, 0.8), 0.13 }, { 0.38, nil, 0.42 } } })
act("duck", 0.9, { quick = true, look = false, lasts = true, shrug = { { 0, 0 }, { 0.12, 0.18, true } }, head = { { 0 }, { 0.12, -20, 0, 0 }, { 0.3, -16, 0, 0, "rest" } }, chest = { { 0 }, { 0.16, -24 }, { 0.35, -22, 0, 0, "rest" } }, hip = { { 0 }, { 0.17, 0, -0.52, 0.12 }, { 0.38, 0, -0.46, 0.10, "rest" } }, r = { { 0, at("h", 0.80, 0.16, 0.02, 0.75, -0.8, -0.1), 0.18 } }, l = { { 0.02, at("h", -0.78, 0.14, 0.02, -0.75, -0.8, -0.1), 0.19 } } }) -- a shot: head down, hands over it
-- ----- things
act("take", 0.8, { prop = { { 0, "table" }, { 0.42, "box" } }, reach = { 0.35, 0.62 }, both = "box", r = { { 0, at("t", 0.72, 3.20, -1.66, 0.40, 0.55, 0.8), 0.35 }, { 0.40, nil, 0.42 } }, l = { { 0, at("t", -0.80, 3.20, -1.66, -0.40, 0.55, 0.8), 0.35 }, { 0.40, nil, 0.42 } }, shows = 0.36, contact = { 0.35 } })
act("put", 0.8, { prop = { { 0.08, "table" } }, reach = { 0.35, 0.60 }, both = "box", r = { { 0, at("t", 0.72, 3.20, -1.66, 0.40, 0.55, 0.8), 0.35 }, { 0.42, nil, 0.42 } }, l = { { 0, at("t", -0.80, 3.20, -1.66, -0.40, 0.55, 0.8), 0.35 }, { 0.42, nil, 0.42 } }, hides = 0.38, contact = { 0.35 } })
act("pick_up", 1.5, { floor = true, reach = { 0.62, 0.95 }, r = { { 0, at("b", 0.75, 0.42, -0.95, 0.30, 0.95, 0.25), 0.62 }, { 0.72, nil, 0.6 } }, shows = 0.64, contact = { 0.62 }, look = false, head = { { 0 }, { 0.5, -30 }, { 0.8, -28 }, { 1.4, 0, 0, 0, "rest" } } })
act("hand_over", 1.8, { gives = true, hold = { 0.75, 1.2 }, reach = { 0.45, 1.25 }, r = { { 0, at("b", 0.78, 3.05, -1.95, 0.25, 0.10, 1), 0.45 }, { 1.25, nil, 0.5 } }, chest = { { 0 }, { 0.45, -4 }, { 1.2, -4 }, { 1.7, 0, 0, 0, "rest" } }, contact = { 0.9 } })
act("open_door", 1.5, { reach = { 0.36, 1.0 }, r = { { 0, at("d", 0.92, 2.92, -1.72, 0.30, 0.40, 0.9), 0.36 }, { 0.42, at("d", 0.92, 2.80, -1.74, 0.30, 0.45, 0.9), 0.14 }, { 0.58, at("d", 0.70, 2.86, -2.02, 0.35, 0.40, 0.9), 0.40 }, { 1.0, nil, 0.45 } }, chest = { { 0 }, { 0.5, -3 }, { 0.8, -8 }, { 1.4, 0, 0, 0, "rest" } }, hip = { { 0 }, { 0.5 }, { 0.85, 0, -0.03, -0.14 }, { 1.4, 0, 0, 0, "rest" } }, contact = { 0.36, 0.56 } })
act("bang", 1.2, { quick = true, reach = { 0.35, 0.9 }, r = { { 0, at("d", 0.95, 4.10, -1.42, 0.35, -0.75, 0.55), 0.24 }, { 0.24, at("d", 0.95, 4.02, -1.92, 0.35, -0.65, 0.7), 0.10 }, { 0.38, at("d", 0.95, 4.12, -1.50, 0.35, -0.75, 0.55), 0.18 }, { 0.57, at("d", 0.95, 4.02, -1.92, 0.35, -0.65, 0.7), 0.10 } }, chest = { { 0 }, { 0.22, 3 }, { 0.36, -5 }, { 0.52, 1 }, { 0.68, -6, 0, 0, "rest" }, { 1.2, -6, 0, 0, "rest" } }, contact = { 0.35, 0.68 }, lasts = true }) -- fist on a door, the hand stays there
act("knock", 1.3, { r = { { 0, at("d", 0.92, 3.88, -1.76, 0.35, -0.65, 0.7), 0.30 }, { 0.32, at("d", 0.92, 3.86, -1.92, 0.35, -0.65, 0.7), 0.07 }, { 0.42, at("d", 0.92, 3.88, -1.76, 0.35, -0.65, 0.7), 0.11 }, { 0.54, at("d", 0.92, 3.86, -1.92, 0.35, -0.65, 0.7), 0.07 }, { 0.66, nil, 0.5 } }, contact = { 0.39, 0.61 } })
act("push_table", 1.3, { r = { { 0, at("t", 0.86, 3.20, -1.52, 0.30, 0.55, 0.75), 0.22 }, { 0.30, at("t", 0.86, 3.20, -2.10, 0.20, 0.35, 0.95), 0.26 }, { 0.72, nil, 0.5 } }, l = { { 0.02, at("t", -0.86, 3.20, -1.52, -0.30, 0.55, 0.75), 0.21 }, { 0.30, at("t", -0.86, 3.20, -2.10, -0.20, 0.35, 0.95), 0.27 }, { 0.70, nil, 0.5 } }, chest = { { 0 }, { 0.24, -7 }, { 0.52, -19 }, { 0.8, -10 }, { 1.25, 0, 0, 0, "rest" } }, hip = { { 0 }, { 0.26, 0, -0.06, 0.05 }, { 0.54, 0, -0.08, -0.22 }, { 1.25, 0, 0, 0, "rest" } }, contact = { 0.22, 0.32 } })
act("prices", 2.6, { look = false, r = { { 0, at("t", 1.05, 3.20, -1.62, 0.25, 0.45, 0.85), 0.38 }, { 0.45, at("c", 0.50, 0.12, -1.30, 0.55, 0.05, 0.9), 0.45 }, { 1.05, at("c", 0.46, 0.18, -1.26, 0.70, -0.15, 0.8), 0.40 }, { 1.75, at("t", 0.72, 3.20, -1.72, 0.40, 0.45, 0.85), 0.42 }, { 2.25, nil, 0.45 } }, l = { { 0.55, at("c", -0.42, 0.06, -1.34, -0.55, 0.05, 0.9), 0.45 }, { 1.70, at("t", -0.70, 3.20, -1.62, -0.45, 0.45, 0.85), 0.40 } }, head = { { 0 }, { 0.35, -20, -14 }, { 0.8, -24, -3 }, { 1.6, -25, -2, 3 }, { 2.0, -22, -8 }, { 2.6, -20 } }, contact = { 0.38, 2.17 }, eyes = "work" })
act("stab", 0.65, { thing = "knife", quick = true, r = { { 0, at("s", 1.42, 2.05, -0.35, 0.10, 0.65, 0.75), 0.30 }, { 0.40, at("s", 1.42, 1.62, -0.42, 0.10, 0.85, 0.55), 0.10 } }, contact = { 0.5 }, lasts = true }) -- the knife into the lid beside him
act("ring", 1.7, { r = { { 0, at("c", 0.72, 0.02, -0.72, 0.95, 0.25, 0.35), 0.35 }, { 0.40, at("c", 0.60, -0.06, -1.18, 0.55, -0.25, 0.9), 0.30 }, { 1.22, at("h", 0.86, -0.16, -0.16, 0.50, -0.92, -0.42), 0.48 } }, head = { { 0 }, { 0.35, -12, -4 }, { 0.75, -26, -5, 0, "rest" }, { 1.20, -25, -5, 0, "rest" }, { 1.7, -3, 3, -5, "rest" } }, shows = 0.36, look = false, prop = { { 0, "read" }, { 1.35, "ear" } } })
act("hang_up", 0.6, { r = { { 0, at("c", 0.60, -0.06, -1.18, 0.55, -0.25, 0.9), 0.26 }, { 0.30, at("c", 1.12, -0.78, -0.42, 0.45, 0.85, 0.30), 0.30 } }, head = { { 0 }, { 0.25, -22, -5 }, { 0.6, -4 } }, hides = 0.52, prop = { { 0, "read" } }, look = false })
act("drink", 2.4, { gives = true, thing = "cup", look = false, r = { { 0, at("h", 0.52, -0.42, -1.06, 0.70, -0.62, 0.15), 0.65 }, { 1.35, nil, 0.7 } }, head = { { 0 }, { 0.65, 4 }, { 0.95, 13 }, { 1.3, 8 }, { 1.9, 0, 0, 0, "rest" } } }) -- a cup of coffee
-- ----- where he stands and sits
act("step_back", 1.1, { step = { { 0.06, 0, 0.85, 0 } }, chest = { { 0 }, { 0.22, 5 }, { 0.6, 2 }, { 1.1, 0, 0, 0, "rest" } }, r = { { 0, at("c", 1.22, -0.42, -0.98, 0.30, 0.55, 0.8), 0.26 }, { 0.75, nil, 0.5 } }, l = { { 0.05, at("c", -1.18, -0.46, -0.94, -0.30, 0.55, 0.8), 0.27 }, { 0.70, nil, 0.5 } } })
act("step_up", 1.0, { step = { { 0.05, 0, -0.75, 0 } }, chest = { { 0 }, { 0.3, -5 }, { 1.0, -2 } } }) -- half a step closer
act("turn_away", 1.6, { lasts = true, look = false, mirror = true, stays = true, step = { { 0.10, 0, 0, 118 } }, head = { { 0 }, { 0.35, -4, 34 }, { 1.0, -9, 10 }, { 1.6, -10, 0, 0, "rest" } } })
act("sit_down", 1.4, { pose = function(q, now) -- what his arms do goes on (on the phone, a book)
	local p = now and P[now]
	return p and (p.kind == "seat" or p.upper and q.seat) and now or q.sit or "sit_chair"
end })
act("stand_up", 1.3, { pose = function(_, now)
	local p = now and P[now]
	return p and p.kind == "stand" and now or "stand"
end })
act("fall_sit", 1.7, { pose = "sit_floor", r = { { 0, at("c", 1.52, -0.72, 0.52, 0.10, 0.9, -0.35), 0.35 }, { 1.1, nil, 0.6 } } })
act("kneel_down", 0.9, { pose = "kneel" })
act("get_up", 1.6, { pose = "stand" })
act("hands_up", 0.5, { pose = "hands_up" })
-- ----- on the run
act("stumble", 1.0, { quick = true, look = false, chest = { { 0 }, { 0.16, -20, 0, 6 }, { 0.38, -26, 0, -5 }, { 0.70, -9 }, { 1.0, 0, 0, 0, "rest" } }, hip = { { 0 }, { 0.20, 0.06, -0.24, 0.05 }, { 0.45, -0.05, -0.30, 0 }, { 0.95, 0, 0, 0, "rest" } }, head = { { 0 }, { 0.2, -12 }, { 0.5, 6 }, { 1.0, 0 } }, r = { { 0, at("c", 1.72, -0.12, -1.02, -0.20, 0.45, 0.8), 0.18 }, { 0.34, at("c", 1.80, -0.42, -0.50, -0.25, 0.85, 0.4), 0.22 }, { 0.62, nil, 0.4 } }, l = { { 0.05, at("c", -1.60, -0.05, -1.25, 0.15, 0.25, 0.9), 0.17 }, { 0.40, at("c", -1.75, -0.40, -0.70, 0.20, 0.8, 0.5), 0.22 }, { 0.66, nil, 0.4 } } })
act("slip", 1.2, { quick = true, look = false, chest = { { 0 }, { 0.14, 13, 0, 8 }, { 0.40, -24, 0, -6 }, { 0.80, -12 }, { 1.2, 0, 0, 0, "rest" } }, hip = { { 0 }, { 0.16, 0.10, -0.30, 0.16 }, { 0.42, 0, -0.52, 0 }, { 1.15, 0, 0, 0, "rest" } }, r = { { 0, at("c", 1.95, 0.42, -0.36, -0.55, -0.35, 0.3), 0.15 }, { 0.32, at("c", 1.35, -0.92, -0.90, 0.1, 0.95, 0.35), 0.24 }, { 0.72, nil, 0.45 } }, l = { { 0.03, at("c", -1.90, 0.62, -0.42, 0.55, -0.45, 0.3), 0.15 }, { 0.36, at("c", -1.62, -0.10, -0.95, 0.05, 0.45, 0.8), 0.25 }, { 0.70, nil, 0.45 } } })
act("jump", 0.7, { flies = true, lasts = true, look = false, chest = { { 0 }, { 0.12, -14 }, { 0.4, -9 }, { 0.7, -13, 0, 0, "rest" } }, r = { { 0, at("c", 1.66, 0.55, -0.92, -0.25, -0.40, 0.75), 0.22 } }, l = { { 0, at("c", -1.70, 0.10, 0.40, 0.25, 0.55, -0.5), 0.22 } } })
act("land", 0.35, { look = false, chest = { { 0, -13 }, { 0.12, -27 }, { 0.35, -14 } }, hip = { { 0 }, { 0.12, 0, -0.50, 0.05 }, { 0.35, 0, -0.10, 0 } }, r = { { 0, at("c", 1.52, -0.62, -0.92, 0, 0.75, 0.6), 0.14 } }, l = { { 0, at("c", -1.52, -0.55, -0.90, 0, 0.75, 0.6), 0.14 } } })
act("vault", 0.8, { flies = true, look = false, chest = { { 0 }, { 0.20, -30 }, { 0.5, -24, 0, -8 }, { 0.8, -8 } }, r = { { 0, at("t", 0.90, 2.95, -1.45, 0.15, 0.95, 0.2), 0.30 }, { 0.5, nil, 0.3 } }, l = { { 0, at("c", -1.75, 0.25, -0.55, 0.2, -0.1, 0.8), 0.25 } } })
-- ----- guns
local BEHIND = at("c", 1.22, -0.88, 0.50, 0.42, 0.90, -0.10) -- the back of his belt
local function forward(self, b, side) -- one arm straight out, like boys do it
	local sh = b.chest * V3(SHOULDER.X * side, SHOULDER.Y, 0)
	local target, dir = b.q.aimAt or b.q.look, CFrame.Angles(0, b.face, 0) * V3(-0.10 * side, 0.02, -1)
	if target then
		local d = self.at:PointToObjectSpace(target) + V3(0, 3, 0) - sh
		if d.Magnitude > 2 and d.Unit:Dot(dir) > 0.7 then
			dir = d.Unit
		end
	end
	return sh + dir * 1.64, -dir
end
local function lowOf(q)
	return THING[q.hold] and THING[q.hold].gun and THING[q.hold].gun .. "_low" or "pistol_low"
end
act("draw_pistol", 1.0, { thing = "pistol", oneHand = true, pose = "pistol_low", at = 0.40, shows = 0.32, r = { { 0, BEHIND, 0.32 }, { 0.40, nil, 0.45 } }, chest = { { 0 }, { 0.3, 1.5, 0, -2 }, { 0.8, 0 } }, contact = { 0.32 } })
act("lower_gun", 0.9, { pose = lowOf })
act("raise_gun", 0.7, { pose = function(q) return (string.gsub(lowOf(q), "_low", "_aim")) end })
act("put_away", 1.0, { thing = "pistol", oneHand = true, pose = "stand", hides = 0.52, r = { { 0, BEHIND, 0.48 }, { 0.60, nil, 0.42 } }, contact = { 0.50 } })
act("reload", 2.4, {})
act("draw", 3.4, { thing = "pistol", oneHand = true, look = false, shows = 0.66, hides = 3.02, contact = { 0.70, 2.98 }, r = { { 0.22, BEHIND, 0.42 }, { 0.70, forward, 0.32 }, { 2.05, at("c", 1.40, -0.72, -0.86, 0.12, 0.90, 0.45), 0.42 }, { 2.52, BEHIND, 0.45 }, { 3.04, nil, 0.45 } }, l = { { 0.18, at("c", -0.62, -0.62, -0.98, -0.62, 0.55, 0.7), 0.40 }, { 0.78, at("c", -1.72, -0.80, -0.36, 0.10, 0.92, 0.3), 0.35 }, { 2.3, nil, 0.6 } },
	chest = { { 0 }, { 0.6, 2, 0, -2 }, { 0.95, -4 }, { 2.0, -4 }, { 2.7, 1, 0, -2 }, { 3.3, 0, 0, 0, "rest" } }, head = { { 0 }, { 0.5, -10, -6 }, { 0.95, 2, 0, -4 }, { 2.0, 2, 0, -4 }, { 2.6, -14, -8 }, { 3.3, 0, 0, 0, "rest" } }, step = { { 0.55, 0, 0.18, 0 } } }) -- he practises
-- ----- small things of this story
act("push_straight", 1.6, { look = false, r = { { 0, at("t", 0.82, 3.20, -1.52, 0.55, 0.05, 0.85), 0.42 }, { 0.62, at("t", 0.60, 3.20, -1.58, 0.60, 0.05, 0.85), 0.40 }, { 1.12, nil, 0.5 } }, head = { { 0 }, { 0.4, -20, -8 }, { 1.0, -20, -7 }, { 1.5, 0, 0, 0, "rest" } } }) -- her hand pushes a thing straight
act("tap2", 0.9, { r = { { 0, at("t", 0.80, 3.20, -1.36, 0.45, 0.25, 0.9), 0.22 }, { 0.28, at("t", 0.80, 3.30, -1.36, 0.45, 0.25, 0.9), 0.09 }, { 0.37, at("t", 0.80, 3.20, -1.36, 0.45, 0.25, 0.9), 0.06 }, { 0.56, at("t", 0.80, 3.30, -1.36, 0.45, 0.25, 0.9), 0.09 }, { 0.65, at("t", 0.80, 3.20, -1.36, 0.45, 0.25, 0.9), 0.06 } }, contact = { 0.43, 0.71 }, lasts = true }) -- and no third
act("answer", 1.2, { shows = 0.42, thing = "handset", prop = { { 0, "ear" } }, r = { { 0, at("t", 1.12, 3.20, -1.52, 0.35, 0.25, 0.9), 0.40 }, { 0.48, EAR, 0.50 } }, contact = { 0.40 }, lasts = true }) -- the phone on the desk
act("put_down", 1.0, { hides = 0.55, thing = "handset", prop = { { 0, "ear" } }, r = { { 0, at("t", 1.12, 3.20, -1.52, 0.35, 0.25, 0.9), 0.52 }, { 0.62, nil, 0.45 } }, contact = { 0.54 } })
act("wipe_face", 1.8, { look = false, swap = true, r = { { 0, at("h", 0.22, -0.06, -1.02, 0.80, -0.55, -0.10), 0.42 }, { 0.55, at("h", 0.52, -0.10, -0.92, 0.80, -0.55, -0.05), 0.36 }, { 1.05, nil, 0.55 } }, head = { { 0 }, { 0.4, -12, 5 }, { 0.95, -10, -4 }, { 1.6, 0, 0, 0, "rest" } } })
act("wipe_side", 1.4, { r = { { 0, at("c", 1.12, -0.42, -0.60, 0.42, 0.75, 0.5), 0.26 }, { 0.30, at("c", 1.12, -0.86, -0.52, 0.42, 0.80, 0.4), 0.24 }, { 0.58, at("c", 1.12, -0.40, -0.60, 0.42, 0.75, 0.5), 0.24 }, { 0.84, at("c", 1.14, -0.88, -0.50, 0.42, 0.80, 0.4), 0.24 }, { 1.05, nil, 0.4 } }, head = { { 0 }, { 0.3, -8 }, { 1.2, 0, 0, 0, "rest" } } }) -- dries his hand on his clothes
act("open_case", 1.6, { look = false, r = { { 0, at("t", 0.62, 3.16, -1.62, 0.45, 0.45, 0.8), 0.40 }, { 0.62, at("t", 0.62, 3.78, -1.84, 0.35, -0.10, 0.9), 0.50 }, { 1.20, nil, 0.5 } }, l = { { 0.04, at("t", -0.62, 3.16, -1.62, -0.45, 0.45, 0.8), 0.40 }, { 0.62, at("t", -0.62, 3.78, -1.84, -0.35, -0.10, 0.9), 0.50 }, { 1.16, nil, 0.5 } }, head = { { 0 }, { 0.4, -22 }, { 1.2, -22 }, { 1.6, -12 } }, chest = { { 0 }, { 0.4, -7 }, { 1.0, -5 }, { 1.6, 0, 0, 0, "rest" } }, contact = { 0.42, 1.10 } })
act("hat_off", 1.9, { thing = "hat", shows = 0.60, look = false, r = { { 0, at("h", 0.52, 0.62, -0.62, 0.70, -0.75, -0.05), 0.55 }, { 0.68, at("c", 0.92, -0.30, -1.10, 0.45, 0.45, 0.8), 0.60 }, { 1.40, nil, 0.5 } }, head = { { 0 }, { 0.5, -10 }, { 0.9, -14 }, { 1.8, 0, 0, 0, "rest" } }, contact = { 0.62 } })
act("hat_on", 1.8, { thing = "hat", hides = 0.86, look = false, r = { { 0, at("c", 0.92, -0.30, -1.10, 0.45, 0.45, 0.8), 0.40 }, { 0.36, at("h", 0.52, 0.62, -0.62, 0.70, -0.75, -0.05), 0.48 }, { 1.12, nil, 0.55 } }, head = { { 0 }, { 0.6, -12 }, { 1.0, -8 }, { 1.7, 0, 0, 0, "rest" } }, contact = { 0.86 } })
act("clip", 1.7, { look = false, r = { { 0, at("b", 0.42, 4.22, -1.64, 0.40, -0.30, 0.9), 0.42 }, { 1.12, nil, 0.5 } }, l = { { 0.05, at("b", -0.30, 4.14, -1.68, -0.40, -0.30, 0.9), 0.42 }, { 1.10, nil, 0.5 } }, chest = { { 0 }, { 0.4, -5 }, { 1.1, -5 }, { 1.6, 0, 0, 0, "rest" } }, contact = { 0.80 } }) -- fastens something to somebody's jacket
act("grab_wrist", 1.2, { r = { { 0, at("b", 0.60, 3.20, -1.90, 0.40, 0.25, 0.9), 0.24 }, { 0.80, nil, 0.45 } }, chest = { { 0 }, { 0.25, -6 }, { 0.8, -4 }, { 1.2, 0, 0, 0, "rest" } }, contact = { 0.24 } })
act("cover", 1.6, { reach = { 0.6, 1.0 }, hides = 0.72, r = { { 0, at("b", 0.52, 1.10, -1.42, 0.35, 0.80, 0.5), 0.60 }, { 0.80, nil, 0.6 } }, look = false, head = { { 0 }, { 0.5, -26 }, { 1.0, -26 }, { 1.6, 0, 0, 0, "rest" } } }) -- lays something over somebody
act("turn_thing", 1.2, { look = false, r = { { 0, at("t", 0.55, 3.20, -1.60, 0.55, 0.10, 0.85), 0.36 }, { 0.42, at("t", 0.36, 3.20, -1.66, 0.65, 0.10, 0.8), 0.36 }, { 0.82, nil, 0.45 } }, head = { { 0 }, { 0.35, -20 }, { 0.8, -20 }, { 1.2, 0, 0, 0, "rest" } } }) -- turns a paper round for somebody
act("pull_cord", 1.1, { r = { { 0, at("c", 0.62, 1.72, -0.86, 0.30, -0.90, 0.30), 0.36 }, { 0.44, at("c", 0.62, 1.38, -0.92, 0.32, -0.85, 0.35), 0.10 }, { 0.62, nil, 0.45 } }, head = { { 0 }, { 0.32, 20 }, { 0.6, 16 }, { 1.1, 0, 0, 0, "rest" } }, look = false, contact = { 0.52 } })
act("shift", 1.6, { shifts = true }) -- the weight goes onto the other leg
act("engine_off", 1.2, { r = { { 0, at("w", 0.62, -0.44, -0.02, 0.45, 0.35, 0.9), 0.38 }, { 0.78, nil, 0.42 } }, head = { { 0 }, { 0.3, -9, -7 }, { 0.75, -7, -5 }, { 1.2, 0, 0, 0, "rest" } }, contact = { 0.50 } }) -- the key beside the wheel
act("key_touch", 1.2, { r = { { 0, at("w", 0.62, -0.40, 0.03, 0.45, 0.35, 0.9), 0.42 }, { 0.66, nil, 0.48 } }, head = { { 0 }, { 0.4, -7, -6 }, { 0.7, -5, -4 }, { 1.2, 0, 0, 0, "rest" } } }) -- touches it only
act("press", 1.0, { r = { { 0, at("d", 0.86, 3.30, -1.74, 0.35, 0.15, 0.9), 0.30 }, { 0.32, at("d", 0.86, 3.30, -1.92, 0.35, 0.15, 0.9), 0.10 }, { 0.50, nil, 0.45 } }, contact = { 0.42 } }) -- a switch on a wall

-- ----- what the scripts of this chapter ask for. `hold`: the middle stays as long as ActLen says
local function held(name, len, a, b, t)
	t.hold = { a, b }
	act(name, len, t)
end
held("look_up", 1.8, 0.7, 1.2, { look = false, head = { { 0 }, { 0.5, 24, 3, 0, "rest" }, { 1.2, 24, 3, 0, "rest" }, { 1.8, 0, 0, 0, "rest" } }, chest = { { 0 }, { 0.6, 3 }, { 1.2, 3 }, { 1.8, 0 } } })
held("look_past", 1.4, 0.6, 0.9, { mirror = true, head = { { 0 }, { 0.42, 4, 20, 0, "rest" }, { 0.9, 4, 20, 0, "rest" }, { 1.4, 0, 0, 0, "rest" } } })
held("look_hands", 1.8, 0.7, 1.2, { look = false, r = { { 0, at("c", 0.62, -0.36, -1.10, 0.60, 0.40, 0.8), 0.42 }, { 1.2, nil, 0.5 } }, head = { { 0 }, { 0.45, -30, -5, 0, "rest" }, { 1.2, -30, -5, 0, "rest" }, { 1.8, 0, 0, 0, "rest" } } })
held("hark", 2.0, 0.7, 1.4, { mirror = true, look = false, still = true, head = { { 0 }, { 0.25, 7, 2 }, { 0.7, 5, 22, -5, "rest" }, { 1.4, 5, 24, -5, "rest" }, { 2.0, 0, 0, 0, "rest" } }, chest = { { 0 }, { 0.3, 2 }, { 1.4, 2 }, { 2.0, 0 } } }) -- stands still and listens
held("tip_head", 1.1, 0.42, 0.6, { mirror = true, head = { { 0 }, { 0.18, -3, -4 }, { 0.40, 9, 24, 6, "rest" }, { 0.6, 8, 24, 6, "rest" }, { 1.1, 0, 0, 0, "rest" } } }) -- over there
held("chin", 1.0, 0.36, 0.55, { head = { { 0 }, { 0.14, -4 }, { 0.34, 13, 0, 0, "rest" }, { 0.55, 12, 0, 0, "rest" }, { 1.0, 0, 0, 0, "rest" } } }) -- points with the chin at what he looks at
held("lift_phone", 1.8, 0.7, 1.2, { thing = "phone", prop = { { 0, "read" } }, r = { { 0, at("c", 0.62, 0.72, -1.36, 0.45, -0.72, 0.55), 0.55 }, { 1.2, nil, 0.55 } } }) -- takes a picture of you
held("turn_page", 1.2, 0.62, 0.7, { thing = "book", look = false, r = { { 0, at("c", 0.18, -0.02, -1.26, 0.80, 0.10, 0.6), 0.32 }, { 0.40, at("c", -0.26, 0.08, -1.24, 0.85, 0.00, 0.5), 0.28 }, { 0.75, nil, 0.42 } }, head = { { 0 }, { 0.3, -24, 4 }, { 0.8, -24, 4 }, { 1.2, 0, 0, 0, "rest" } } })
act("shut_book", 0.8, { thing = "book", r = { { 0, at("c", -0.18, 0.16, -1.28, 0.85, -0.05, 0.5), 0.24 }, { 0.26, at("c", -0.24, -0.02, -1.24, 0.85, 0.05, 0.5), 0.10 }, { 0.42, nil, 0.38 } }, contact = { 0.36 } })
held("touch_head", 1.4, 0.5, 0.9, { swap = true, r = { { 0, at("h", 0.42, 0.66, -0.12, 0.85, -0.55, -0.05), 0.42 }, { 0.9, nil, 0.5 } }, head = { { 0 }, { 0.4, -5 }, { 0.9, -4 }, { 1.4, 0, 0, 0, "rest" } } }) -- only hair there
held("hold_cup", 2.0, 0.6, 1.4, { look = false, r = { { 0, at("c", 0.44, -0.30, -1.18, 0.70, 0.35, 0.75), 0.45 }, { 1.4, nil, 0.55 } }, l = { { 0.05, at("c", -0.40, -0.32, -1.18, -0.70, 0.35, 0.75), 0.45 }, { 1.4, nil, 0.55 } }, head = { { 0 }, { 0.5, -18 }, { 1.4, -18 }, { 2.0, 0, 0, 0, "rest" } } }) -- his fingers round a cup that is not there
held("let_cup_go", 1.6, 0.7, 1.0, { look = false, r = { { 0, at("c", 0.44, -0.30, -1.18, 0.70, 0.35, 0.75), 0.30 }, { 0.32, at("c", 0.74, -0.40, -1.16, 0.55, 0.40, 0.8), 0.32 }, { 1.0, nil, 0.6 } }, l = { { 0, at("c", -0.40, -0.32, -1.18, -0.70, 0.35, 0.75), 0.30 }, { 0.34, at("c", -0.70, -0.42, -1.16, -0.55, 0.40, 0.8), 0.32 }, { 1.0, nil, 0.6 } }, head = { { 0 }, { 0.4, -20 }, { 1.0, -18 }, { 1.6, 0, 0, 0, "rest" } } })
held("show_hands", 1.5, 0.5, 0.9, { r = { { 0, at("c", 0.92, -0.30, -1.30, 0.35, 0.45, 0.85), 0.36 }, { 0.9, nil, 0.5 } }, l = { { 0.05, at("c", -0.90, -0.32, -1.28, -0.35, 0.45, 0.85), 0.36 }, { 0.9, nil, 0.5 } }, chest = { { 0 }, { 0.4, 1.5 }, { 1.4, 0 } } }) -- empty
held("touch_pocket", 1.5, 0.5, 0.95, { r = { { 0, at("c", 1.02, -0.52, -0.62, 0.55, 0.70, 0.45), 0.36 }, { 0.95, nil, 0.5 } }, head = { { 0 }, { 0.35, -10, -4 }, { 0.8, -4, -2 }, { 1.5, 0, 0, 0, "rest" } } })
held("shade_eyes", 1.8, 0.6, 1.2, { swap = true, r = { { 0, at("h", 0.36, 0.34, -0.96, 0.88, -0.45, 0.05), 0.46 }, { 1.2, nil, 0.55 } }, head = { { 0 }, { 0.5, 3 }, { 1.2, 3 }, { 1.8, 0, 0, 0, "rest" } } })
held("shield_eyes", 1.4, 0.34, 0.9, { swap = true, quick = true, look = false, r = { { 0, at("h", 0.02, 0.18, -1.06, 0.95, -0.25, 0.15), 0.22 }, { 0.9, nil, 0.45 } }, head = { { 0 }, { 0.2, -12, 14 }, { 0.9, -10, 12 }, { 1.4, 0, 0, 0, "rest" } }, chest = { { 0 }, { 0.2, 3 }, { 0.9, 3 }, { 1.4, 0 } } }) -- a light in his face
held("lift_hand", 1.8, 0.6, 1.2, { swap = true, r = { { 0, at("c", 1.66, 1.62, -0.72, 0.02, -0.95, 0.30), 0.50 }, { 1.2, nil, 0.6 } } }) -- high and open: he waves
held("arm_up", 1.6, 0.5, 1.0, { swap = true, r = { { 0, at("c", 2.12, 1.52, -0.52, -0.42, -0.85, 0.22), 0.34 }, { 1.0, nil, 0.5 } }, chest = { { 0 }, { 0.3, 3 }, { 1.0, 2 }, { 1.6, 0 } }, head = { { 0 }, { 0.3, 6 }, { 1.0, 4 }, { 1.6, 0 } } }) -- shouts to the others
held("pull_collar", 1.5, 0.5, 0.95, { swap = true, r = { { 0, at("c", 0.46, 0.72, -0.86, 0.90, -0.45, 0.35), 0.40 }, { 0.46, at("c", 0.62, 0.66, -0.96, 0.85, -0.45, 0.40), 0.22 }, { 0.95, nil, 0.5 } }, head = { { 0 }, { 0.42, 6, 0, 6 }, { 0.9, 5, 0, 6 }, { 1.5, 0, 0, 0, "rest" } } })
held("press_radio", 1.8, 0.45, 1.3, { swap = true, r = { { 0, at("c", -0.42, 0.52, -0.92, 1.0, -0.30, 0.45), 0.38 }, { 1.3, nil, 0.5 } }, head = { { 0 }, { 0.38, -6, 14, 3, "rest" }, { 1.3, -6, 14, 3, "rest" }, { 1.8, 0, 0, 0, "rest" } } }) -- the radio on his shoulder
held("hand_ear", 1.8, 0.55, 1.3, { swap = true, r = { { 0, EAR, 0.50 }, { 1.3, nil, 0.55 } }, head = { { 0 }, { 0.5, -5, 0, -4 }, { 1.3, -5, 0, -4 }, { 1.8, 0, 0, 0, "rest" } } }) -- as if the phone was still there; the free hand: a finger in the other ear
held("rub_fingers", 2.2, 0.5, 1.6, { look = false, rub = true, r = { { 0, at("c", 0.44, -0.62, -1.02, 0.75, 0.55, 0.6), 0.42 }, { 1.6, nil, 0.55 } }, l = { { 0.05, at("c", -0.34, -0.60, -1.04, -0.75, 0.55, 0.6), 0.42 }, { 1.6, nil, 0.55 } }, head = { { 0 }, { 0.5, -20 }, { 1.6, -18 }, { 2.2, 0, 0, 0, "rest" } } })
held("rub_knee", 2.0, 0.5, 1.4, { rub = true, r = { { 0, at("s", 0.84, 0.60, -1.36, 0.35, 0.60, 0.7), 0.42 }, { 1.4, nil, 0.5 } }, head = { { 0 }, { 0.4, -14, -6 }, { 1.4, -10, -4 }, { 2.0, 0, 0, 0, "rest" } } })
held("hand_shoulder", 1.6, 0.5, 1.0, { r = { { 0, at("b", 0.72, 4.22, -1.60, 0.35, -0.10, 0.95), 0.42 }, { 1.0, nil, 0.5 } }, chest = { { 0 }, { 0.4, -3 }, { 1.0, -3 }, { 1.6, 0 } }, contact = { 0.40 } })
held("push_down", 1.2, 0.5, 0.7, { r = { { 0, at("b", 0.62, 3.72, -1.62, 0.35, 0.10, 0.95), 0.26 }, { 0.28, at("b", 0.62, 2.92, -1.52, 0.35, 0.50, 0.85), 0.22 }, { 0.7, nil, 0.45 } } }) -- somebody else's gun
act("shrug_jacket", 1.6, { shrug = { { 0, 0 }, { 0.35, 0.05 }, { 0.62, 0.20 }, { 0.90, 0.02 }, { 1.4, 0 } }, r = { { 0, at("c", 0.66, 0.18, -0.94, 0.62, 0.62, 0.42), 0.34 }, { 0.40, at("c", 0.62, 0.32, -1.06, 0.60, 0.58, 0.5), 0.25 }, { 0.95, nil, 0.5 } }, l = { { 0.03, at("c", -0.66, 0.18, -0.94, -0.62, 0.62, 0.42), 0.34 }, { 0.42, at("c", -0.62, 0.32, -1.06, -0.60, 0.58, 0.5), 0.25 }, { 0.97, nil, 0.5 } } }) -- a jacket that is too big
held("pull_vest", 1.8, 0.6, 1.2, { shrug = { { 0, 0 }, { 0.5, 0.06 }, { 1.2, 0.06 }, { 1.8, 0 } }, r = { { 0, at("c", 0.30, 0.02, -0.92, 0.90, 0.25, 0.5), 0.42 }, { 1.2, nil, 0.5 } }, l = { { 0.04, at("c", -0.24, 0.12, -1.02, -0.90, 0.20, 0.5), 0.42 }, { 1.2, nil, 0.5 } }, chest = { { 0 }, { 0.5, -3 }, { 1.2, -3 }, { 1.8, 0 } } }) -- it is cold
act("weigh", 2.4, { look = false, r = { { 0, at("c", 0.62, -0.62, -1.16, 0.50, 0.60, 0.75), 0.42 }, { 0.55, at("c", 0.62, -0.38, -1.20, 0.50, 0.45, 0.8), 0.32 }, { 0.95, at("c", 0.62, -0.62, -1.16, 0.50, 0.60, 0.75), 0.32 }, { 1.30, at("c", 0.62, -0.40, -1.20, 0.50, 0.45, 0.8), 0.32 }, { 1.75, nil, 0.55 } }, l = { { 0.04, at("c", -0.60, -0.64, -1.16, -0.50, 0.60, 0.75), 0.42 }, { 0.57, at("c", -0.60, -0.40, -1.20, -0.50, 0.45, 0.8), 0.32 }, { 0.97, at("c", -0.60, -0.64, -1.16, -0.50, 0.60, 0.75), 0.32 }, { 1.32, at("c", -0.60, -0.42, -1.20, -0.50, 0.45, 0.8), 0.32 }, { 1.72, nil, 0.55 } }, head = { { 0 }, { 0.4, -24 }, { 1.7, -22 }, { 2.4, 0, 0, 0, "rest" } } })
held("hold_up", 1.8, 0.6, 1.2, { gives = true, look = false, r = { { 0, at("c", 0.56, 1.16, -1.22, 0.45, -0.80, 0.45), 0.52 }, { 1.2, nil, 0.55 } }, head = { { 0 }, { 0.5, 14, -6, 0, "rest" }, { 1.2, 14, -6, 0, "rest" }, { 1.8, 0, 0, 0, "rest" } } }) -- up to the light
act("sweep_table", 1.6, { look = false, r = { { 0, at("t", 1.22, 3.20, -1.42, 0.20, 0.10, 0.95), 0.40 }, { 0.46, at("t", 0.22, 3.20, -1.60, 0.62, 0.05, 0.8), 0.50 }, { 1.06, nil, 0.5 } }, head = { { 0 }, { 0.4, -20, -14 }, { 0.95, -22, 0 }, { 1.6, 0, 0, 0, "rest" } }, chest = { { 0 }, { 0.5, -6 }, { 1.0, -6 }, { 1.6, 0 } }, contact = { 0.44 } }) -- pushes it all together
held("hand_table", 1.6, 0.5, 1.0, { r = { { 0, at("t", 0.62, 3.20, -1.72, 0.40, 0.35, 0.85), 0.40 }, { 1.0, nil, 0.5 } }, contact = { 0.40 } }) -- lays his hand on it
act("finger_down", 2.4, { look = false, r = { { 0, at("t", 0.40, 3.20, -1.92, 0.55, 0.25, 0.8), 0.42 }, { 0.55, at("t", 0.40, 3.20, -1.72, 0.55, 0.25, 0.8), 0.24 }, { 1.00, at("t", 0.40, 3.20, -1.52, 0.55, 0.25, 0.8), 0.24 }, { 1.42, at("t", 0.40, 3.20, -1.34, 0.55, 0.20, 0.8), 0.24 }, { 1.9, nil, 0.45 } }, head = { { 0 }, { 0.4, -22, -2 }, { 1.8, -27, -2 }, { 2.4, 0, 0, 0, "rest" } } }) -- line by line
act("push_over", 1.3, { r = { { 0, at("t", 0.56, 3.20, -1.36, 0.55, 0.15, 0.85), 0.34 }, { 0.40, at("t", 0.52, 3.20, -2.02, 0.35, 0.15, 0.95), 0.36 }, { 0.82, nil, 0.45 } }, chest = { { 0 }, { 0.35, -4 }, { 0.75, -9 }, { 1.3, 0, 0, 0, "rest" } }, contact = { 0.34 } }) -- slides it to you
act("throw_switch", 1.4, { r = { { 0, at("d", 0.80, 4.52, -1.70, 0.28, -0.88, 0.45), 0.40 }, { 0.50, at("d", 0.80, 3.02, -1.66, 0.35, 0.45, 0.85), 0.20 }, { 0.86, nil, 0.45 } }, chest = { { 0 }, { 0.45, 3 }, { 0.70, -7 }, { 1.3, 0, 0, 0, "rest" } }, look = false, head = { { 0 }, { 0.35, 12 }, { 0.7, -6 }, { 1.3, 0, 0, 0, "rest" } }, contact = { 0.66 } }) -- the big one, down
act("pull_glove", 1.4, { r = { { 0, at("c", -0.34, -0.42, -1.06, 0.95, 0.40, 0.55), 0.34 }, { 0.42, at("c", -0.08, -0.36, -1.02, 0.95, 0.40, 0.55), 0.22 }, { 0.82, nil, 0.45 } }, l = { { 0.02, at("c", -0.62, -0.48, -1.12, -0.55, 0.55, 0.75), 0.34 }, { 0.80, nil, 0.45 } }, head = { { 0 }, { 0.3, -14, 5 }, { 0.9, -10, 3 }, { 1.4, 0, 0, 0, "rest" } } })
held("hold_out", 1.8, 0.6, 1.2, { r = { { 0, at("b", 0.52, 3.36, -1.72, 0.40, 0.15, 0.95), 0.44 }, { 1.2, nil, 0.5 } }, l = { { 0.04, at("b", -0.46, 3.34, -1.72, -0.40, 0.15, 0.95), 0.44 }, { 1.2, nil, 0.5 } }, chest = { { 0 }, { 0.5, -4 }, { 1.2, -4 }, { 1.8, 0 } } }) -- with both hands: here
act("catch", 1.2, { r = { { 0, at("c", 0.82, 0.10, -1.60, 0.25, 0.10, 0.95), 0.26 }, { 0.34, at("c", 0.42, -0.12, -1.02, 0.80, 0.20, 0.55), 0.20 }, { 0.85, nil, 0.4 } }, l = { { 0, at("c", -0.82, 0.10, -1.60, -0.25, 0.10, 0.95), 0.26 }, { 0.34, at("c", -0.42, -0.22, -1.06, -0.80, 0.20, 0.55), 0.20 }, { 0.85, nil, 0.4 } }, chest = { { 0 }, { 0.3, -3 }, { 0.5, 6 }, { 1.0, 0 } }, hip = { { 0 }, { 0.3 }, { 0.55, 0, -0.10, 0.10 }, { 1.1, 0, 0, 0, "rest" } }, contact = { 0.36 } }) -- against his chest
held("lift_nut", 2.0, 1.0, 1.5, { r = { { 0, at("b", 0.42, 3.80, -1.60, 0.45, 0.10, 0.9), 0.50 }, { 0.58, at("b", 0.42, 3.96, -1.60, 0.45, 0.05, 0.9), 0.26 }, { 0.90, at("b", 0.42, 3.86, -1.52, 0.45, 0.10, 0.9), 0.14 }, { 1.5, nil, 0.55 } }, contact = { 0.94 } }) -- one finger under the nut on his chain, lets it fall
held("bend_down", 1.8, 0.6, 1.2, { chest = { { 0 }, { 0.6, -30, 0, 0, "rest" }, { 1.2, -30, 0, 0, "rest" }, { 1.8, 0, 0, 0, "rest" } }, hip = { { 0 }, { 0.6, 0, -0.16, 0.24, "rest" }, { 1.2, 0, -0.16, 0.24, "rest" }, { 1.8, 0, 0, 0, "rest" } }, head = { { 0 }, { 0.6, 14, 0, 0, "rest" }, { 1.2, 14, 0, 0, "rest" }, { 1.8, 0, 0, 0, "rest" } }, r = { { 0.1, at("c", 0.92, -0.92, -0.86, 0.30, 0.90, 0.35), 0.5 }, { 1.2, nil, 0.5 } } }) -- to a window
held("thumb_back", 1.2, 0.4, 0.7, { swap = true, r = { { 0, at("c", 1.58, 1.22, -0.52, 0.06, -0.97, 0.16), 0.40 }, { 0.7, nil, 0.45 } }, head = { { 0 }, { 0.3, 2, -8 }, { 0.7, 2, -6 }, { 1.2, 0, 0, 0, "rest" } } }) -- the one behind me
act("from_under", 1.8, { look = false, r = { { 0, at("t", 0.52, 2.10, -1.22, 0.40, 0.80, 0.4), 0.46 }, { 0.62, at("t", 0.52, 3.30, -1.66, 0.45, 0.35, 0.85), 0.46 }, { 1.25, nil, 0.5 } }, l = { { 0.05, at("t", -0.50, 2.10, -1.22, -0.40, 0.80, 0.4), 0.46 }, { 0.62, at("t", -0.50, 3.30, -1.66, -0.45, 0.35, 0.85), 0.46 }, { 1.25, nil, 0.5 } }, chest = { { 0 }, { 0.5, -20 }, { 1.0, -6 }, { 1.7, 0, 0, 0, "rest" } }, head = { { 0 }, { 0.4, -24 }, { 1.0, -18 }, { 1.8, 0, 0, 0, "rest" } }, contact = { 1.06 } }) -- takes something from under the counter
act("stamp", 1.7, { look = false, stamps = { { 1, 0.10 }, { 1, 0.52 }, { -1, 0.98 }, { -1, 1.38 } }, contact = { 0.32, 0.74, 1.20, 1.60 }, head = { { 0 }, { 0.2, -22, -4 }, { 1.3, -22, 4 }, { 1.7, 0, 0, 0, "rest" } } }) -- salt off his boots
act("pull_bolt", 2.6, { bolt = true, look = false }) -- his rifle: half way, then it sticks
act("scoop", 2.2, { look = false, thing = "shovel", r = { { 0, at("c", 0.72, -0.24, -0.88, 0.60, 0.50, 0.5), 0.40 }, { 0.50, at("c", 0.46, -0.36, -1.14, 0.60, 0.50, 0.65), 0.35 }, { 0.92, at("c", 0.74, -0.16, -0.94, 0.62, 0.45, 0.55), 0.40 }, { 1.36, at("c", 0.34, 0.12, -1.14, 0.80, 0.25, 0.55), 0.26 }, { 1.72, nil, 0.45 } }, l = { { 0, at("c", -0.48, -0.94, -1.26, -0.50, 0.72, 0.55), 0.40 }, { 0.50, at("c", -0.56, -0.92, -1.56, -0.35, 0.65, 0.75), 0.35 }, { 0.92, at("c", -0.62, -0.40, -1.46, -0.50, 0.50, 0.8), 0.40 }, { 1.36, at("c", -1.42, -0.16, -1.26, -0.05, 0.45, 0.88), 0.26 }, { 1.72, nil, 0.45 } },
	chest = { { 0 }, { 0.45, -16 }, { 0.80, -20 }, { 1.30, -2 }, { 1.60, -4 }, { 2.2, 0, 0, 0, "rest" } }, hip = { { 0 }, { 0.45, 0, -0.22, 0.05 }, { 0.85, 0, -0.26, -0.10 }, { 1.35, 0, 0, 0 }, { 2.2, 0, 0, 0, "rest" } }, contact = { 0.62, 1.50 } }) -- under the salt, up, away to his left
act("slide", 1.0, { flies = true, dangles = true, lasts = true, look = false, r = { { 0, at("c", 0.62, 2.16, -0.22, 0.20, -0.97, 0.12), 0.28 } }, l = { { 0, at("c", -0.62, 2.16, -0.30, -0.20, -0.97, 0.12), 0.28 } }, chest = { { 0 }, { 0.3, 9, 0, 0, "rest" }, { 1.0, 7, 0, 0, "rest" } }, head = { { 0 }, { 0.3, 6 }, { 1.0, 4 } } }) -- along a cable, by both hands
Life.ACTS = A
for other, name in pairs({ look_watch = "check_watch", nod_aside = "tip_head", wave = "lift_hand", hand_up = "lift_hand", listen_up = "hark", palms = "show_hands", photo = "lift_phone", give = "hand_over", wipe_rain = "rub_face", finger_ear = "hand_ear", stay = "stop", shake = "shake_head", bow_head = "head_down", hand_on_shoulder = "hand_shoulder", point_chin = "chin", radio = "press_radio", hand_light = "shield_eyes" }) do
	A[other] = A[other] or A[name]
end

-- ===== who they are: how each one of this story carries himself =====
-- arms = what he likes to do with his hands (list out of ARMS), often big = how often, how big he talks with them, left = left-handed, chin stoop = degrees / 57 as in MOOD, still = how long he stands on one leg, stand = his own way to stand, sit = to sit, woman, old = walks like one (also the attributes Woman, Old)
Life.PEOPLE = {
	VARGO = { arms = { "front", "hang", "back" }, often = 0.35, big = 0.65, chin = 0.02, still = 2.2, sit = "sit_back" }, -- never in a hurry, never finishes a gesture
	MARCO = { arms = { "hang", "belt_l", "hang" }, often = 0.8, big = 0.85, stoop = -0.03 },
	YOU = { arms = { "hang", "pocket", "hang" }, often = 0.25, big = 0.6, chin = -0.04 },
	ELENA = { woman = true, arms = { "hold_arm", "front", "hold_arm", "hang" }, often = 0.4, big = 0.55, still = 1.6 }, -- as if out of practice
	ROSA = { woman = true, arms = { "belt_l", "pocket", "hang", "cross" }, often = 0.6, big = 0.8, still = 0.8, chin = 0.02 },
	SAL = { old = true, arms = { "front", "hang", "front" }, often = 1.1, big = 0.7, chin = -0.12, stoop = -0.07 }, -- talks to his hands
	CONTA = { old = true, arms = { "front" }, often = 0.7, big = 0.5, chin = -0.06, stoop = -0.08, still = 0.7 },
	NEPHEW = { arms = { "pocket", "pocket", "hang" }, often = 0.4, big = 0.7, chin = -0.05, stoop = -0.05 },
	GOYO = { arms = { "hang", "belt", "pocket_l" }, often = 1.1, big = 1.0 },
	SPY = { arms = { "pocket", "hang" }, often = 0.45, big = 0.6, stoop = -0.03 },
	UZI = { arms = { "hang" }, often = 0.2, big = 0.8, chin = -0.05 },
	BIGMAN = { arms = { "hang" }, often = 0.15, big = 0.8, chin = -0.06, still = 2.5, stand = "stand_wide" },
	HEAVY = { arms = { "hang" }, often = 0.15, big = 0.8, chin = -0.05, still = 2.2, stand = "stand_wide" },
	BODYGUARD = { arms = { "front" }, often = 0, big = 0.5, still = 3, stand = "guard" },
	FRIDAY = { arms = { "hang" }, often = 0.3, big = 0.5, still = 4 },
	COUNTER_M = { old = true, arms = { "front", "hang" }, often = 0.4, big = 0.5, chin = -0.14, stoop = -0.08 },
	COUNTER_F = { woman = true, arms = { "front", "hold_arm" }, often = 0.4, big = 0.5, chin = -0.12, stoop = -0.05 },
	BETO = { arms = { "pocket_l", "hang", "belt" }, often = 1.0, big = 0.95 },
	LOADER = { arms = { "hang", "belt" }, often = 0.7, big = 1.0, stoop = -0.03 },
	NUEVO = { arms = { "pocket", "hold_arm", "hang", "front" }, often = 1.2, big = 0.75, still = 0.45 }, -- too young, never stands still
	TITO = { arms = { "belt", "hang", "pocket_l" }, often = 1.1, big = 1.05, chin = 0.03 },
	FLACO = { arms = { "hang", "pocket" }, often = 0.9, big = 0.9, stoop = -0.06 },
	RAFA = { arms = { "cross", "hang", "belt" }, often = 0.7, big = 0.95 },
	MEMO = { arms = { "pocket", "front", "hang" }, often = 1.0, big = 0.8, chin = -0.05, still = 0.6 },
}

return Life
