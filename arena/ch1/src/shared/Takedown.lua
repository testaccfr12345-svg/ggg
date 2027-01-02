--!native
--!optimize 2
-- THE HIT: takedowns from behind (ReplicatedStorage.Takedown). Only maths, no parts: the client asks it every frame, the lab runs the same file.
-- Hold space: ground under him = y 0, he looks to -z, I come from +z. Studs, seconds. The hands always sit ON him (his chest space), my shoulders on my eye: nothing can slide.
local RS = game:GetService("ReplicatedStorage")
local Motion = require(RS:WaitForChild("GunMotion"))
local Keys = require(RS:WaitForChild("TakedownKeys"))

local Take = {}
Take.__index = Take
local CF, V3, ZERO = CFrame.new, Vector3.new, Vector3.zero
local rad, smooth, noise = math.rad, Motion.smooth, math.noise
local ARM = V3(0.348, 2.157, 0.361) -- today's arm, S = 1
local BIG = 1.8 -- how much bigger (and farther from the eye) my arms are while they touch him: he is a big block man
local GRIP = 0.13 -- middle of the handle, from the end of the hand
local IDLE = { -- hand end, back end (eye space)
	fists = { R = { V3(0.6, -0.62, -1.5), V3(1.182, -1.936, 0.093) }, L = { V3(-0.56, -0.56, -1.62), V3(-1.183, -1.876, -0.097) } },
	knife = { R = { V3(0.64, -0.70, -1.46), V3(1.29, -2.04, 0.10) }, L = { V3(-0.60, -0.76, -1.50), V3(-1.30, -2.05, 0.12) } },
	down = { R = { V3(0.65, -1.67, -1.34), V3(1.23, -2.98, 0.25) }, L = { V3(-0.61, -1.61, -1.46), V3(-1.23, -2.93, 0.06) } },
}
-- rush = the lunge in the table (it is stretched to the real way), in seconds
Take.KINDS = {
	-- fore: my forearm / palm behind his head: from, to, length. last = he can not be saved any more. free = my arms are home again: everything goes back to the player. down = when he goes to the ground: from, to
	choke = { rush = 0.27, length = 3.8, free = 3.65, fore = { 0.25, 2.98, 2.4 }, last = 2.36, down = { 2.36, 3.25 } },
	knife = { rush = 0.25, length = 2.15, free = 2.04, fore = { 0.24, 1.38, 1.7 }, last = 0.555, down = { 0.86, 1.68 } },
}

local TAKE_OVER = 0.22 -- his living pose blends into the table in this time
local KNEEL = { up = 0.35, down = 0.95, look = 9 } -- stairs: how much of the way to the height of my own step my eye really goes (all of it, and he would be out of the picture), and degrees it looks down more
local STRAIN = { from = 0.62, last = 2.36, hand = 0.012, breath = 0.02 } -- nobody holds a man perfectly still: my hands shake, my eye breathes

local MID, HOLD = 0.80, 1.25 -- the choke stands still from 0.80 to 2.05, only the surges move him: this part can be any length

local function deg(v)
	return CFrame.fromOrientation(rad(v.X), rad(v.Y), rad(v.Z))
end
-- turns are mirrored in y and z, places in x
local TURNS = { chestR = true, head = true, eyeR = true }
local SWAP = { s_ra = "s_la", h_ra = "h_la", f_rl = "f_ll", onR = "onL", outR = "outL", handR = "handL", shR = "shL" }
for a, b in pairs(table.clone(SWAP)) do
	SWAP[b] = a
end
local function paths(t, side)
	local o = {}
	for name, keys in pairs(t) do
		local list = {}
		for i, k in ipairs(keys) do
			local v, kind = k[2], k[3]
			if type(k[4]) == "number" then
				v, kind = V3(k[2], k[3], k[4]), k[5]
				if side < 0 then
					v = TURNS[name] and V3(v.X, -v.Y, -v.Z) or V3(-v.X, v.Y, v.Z)
				end
			end
			list[i] = { k[1], v, kind }
		end
		o[side < 0 and SWAP[name] or name] = Motion.path(list)
	end
	return o
end
-- knife: tip and edge as directions, no angles to get wrong
local function hold(tip, edge)
	local y = tip.Unit
	local z = -(edge - y * edge:Dot(y)).Unit
	return CFrame.fromMatrix(ZERO, y:Cross(z), y, z)
end
local function turns(keys)
	local at, cf = {}, {}
	for i, k in ipairs(keys) do
		at[i], cf[i] = { k[1], i, k[8] }, hold(V3(k[2], k[3], k[4]), V3(k[5], k[6], k[7]))
	end
	return { at = Motion.path(at), cf = cf }
end
local function turn(x, t)
	local u = x.at:at(t)
	local i = math.clamp(math.floor(u), 1, #x.cf - 1)
	return x.cf[i]:Lerp(x.cf[i + 1], u - i)
end

-- a block: its -Y end sits at `to`, it comes from `from`, x = where its side looks
local function block(from, to, x, length)
	local y = (from - to).Unit
	x -= y * x:Dot(y)
	if x.Magnitude < 0.2 then
		x = Vector3.zAxis - y * y.Z
	end
	x = x.Unit
	return CFrame.fromMatrix(to + y * (length / 2), x, y, x:Cross(y))
end
Take.blade, Take.block, Take.turns, Take.turn, Take.IDLE = hold, block, turns, turn, IDLE -- the knife in the hand (KnifeClient) uses the same helpers
-- arm or leg of him: never under the ground. air = height of the sole over it (legs), nil for arms
function Take:limb(top, to, x, air)
	local r = self.room -- walls beside him: the limb stops there and slides up into the joint, like a bent knee
	if r then
		to = V3(math.clamp(to.X, r[1] + 0.55, r[2] - 0.55), to.Y, math.clamp(to.Z, r[3] + 0.55, r[4] - 0.55))
	end
	local floor = self.ground(to.X, to.Z)
	local cf
	for _ = 1, 3 do
		cf = block(top, to, x, 2)
		local low = 0.5 * math.abs(cf.RightVector.Y) + 0.5 * math.abs(cf.LookVector.Y)
		to = V3(to.X, air and floor + air + low or math.max(to.Y, floor + low), to.Z)
	end
	cf = block(top, to, x, 2)
	local low = cf.Y - 0.5 * math.abs(cf.RightVector.Y) - math.abs(cf.UpVector.Y) - 0.5 * math.abs(cf.LookVector.Y) - floor
	return low < 0 and cf + V3(0, -low, 0) or cf
end

-- o: kind "choke" | "knife", style 2 full | 1 mild, side 1 | -1 (choke only), step = how much higher he stands, rush = seconds of the lunge, calm = 1 .. 0.4 less camera,
-- idle = "fists" | "knife" | "down", or a table { R = { hand, back }, L = { hand, back } } that the client keeps up to date (eye space): then the arms leave and come back without a jump,
-- pull = 0..1 room behind me, shift = where he is laid if there is no room beside him, room = { x0, x1, z0, z1 } walls around him, ground(x, z) = height,
-- slope = how much the ground rises per stud (x, 0, z), nil = flat: on stairs he lies along the steps and my eye goes to where I kneel,
-- from = { torso, head, ra, la, rl, ll } his blocks at the press, seed = any number (tremble), all in hold space. struggle = its length in seconds, plan = { { surge, start, amount, side } .. }
function Take.new(o)
	local kind = Take.KINDS[o.kind]
	local side = o.kind == "choke" and o.side or 1
	local t = table.clone(Keys[o.kind])
	local mild = o.style == 1
	if o.kind == "knife" and mild then
		for n, k in pairs(Keys.knock) do
			t[n] = k
		end
	end
	local self = setmetatable({ kind = o.kind, K = kind, p = paths(t, side), surge = {}, plan = o.plan or {}, idle = type(o.idle) == "table" and o.idle or IDLE[o.idle or "fists"], rush = o.rush or kind.rush, calm = o.calm or 1, step = o.step or 0, pull = o.pull or 1, shift = o.shift or ZERO, room = o.room, from = o.from, seed = o.seed or 7, struggle = o.kind == "choke" and (o.struggle or HOLD) or nil, slope = o.slope, ground = o.ground or function()
		return 0
	end }, Take)
	for _, s in ipairs(self.plan) do
		self.surge[s] = paths(Keys.surge[s[1]], side * (s[4] or 1))
	end
	if o.kind == "knife" then
		self.eyeTurn, self.chestTurn = turns(Keys.knifeE), turns(mild and Keys.knockC or Keys.knifeC)
	end
	return self
end
-- 0..1: how hard we both pull right now, more while an effort of his runs
function Take:strain(t)
	if self.kind ~= "choke" then
		return 0
	end
	local a = smooth((t - STRAIN.from) / 0.15) * (1 - smooth((t - STRAIN.last + 0.2) / 0.2))
	for _, s in ipairs(self.plan) do
		local u = self.now - s[2]
		if u > 0 and u < 0.55 then
			a *= 1 + 0.6 * s[3] * math.sin(math.pi * u / 0.55)
		end
	end
	return a
end
local function shake(t, seed)
	return V3(noise(t * 7, seed), noise(t * 7.7, seed + 31), noise(t * 6.3, seed + 57)) * 2
end
function Take:get(name, t)
	local v, now = self.p[name]:at(t), self.now
	for _, s in ipairs(self.plan) do
		local u = self.surge[s][name]
		if u and now > s[2] and now < s[2] + u.keys[#u.keys][1] then
			v += u:at(now - s[2]) * (s[3] * (name:sub(1, 3) == "eye" and self.calm or 1))
		end
	end
	return v
end
-- seconds since the button -> seconds of the table. Second value: the same without the stretched struggle, the surges run on it
function Take:clock(now)
	local a, b = self.K.rush, self.rush
	if now < b then
		return now * a / b, now * a / b
	end
	now += a - b
	local n = self.struggle
	if not n or now < MID then
		return now, now
	end
	return now < MID + n and MID + (now - MID) * HOLD / n or now - n + HOLD, now
end
function Take:lasts(t) -- table time -> seconds since the button, for sounds and events
	local a, b, n = self.K.rush, self.rush, self.struggle
	if t < a then
		return t * b / a
	end
	if n and t > MID then
		t = t < MID + HOLD and MID + (t - MID) * n / HOLD or t + n - HOLD
	end
	return t + b - a
end

-- now = seconds since the button was pressed, start = my eye at that moment (hold space)
function Take:at(now, start)
	local t, real = self:clock(now)
	self.now = real
	local out = {}
	local d = self.K.down
	local lies = smooth((t - d[1]) / (d[2] - d[1])) -- 0 he stands, 1 he lies there
	local aside = self.shift * lies
	-- him
	local pos = self:get("chest", t)
	local back = math.max(pos.Z, 0) * (1 - self.pull)
	local high, fall = pos.Y, smooth((t - 0.30) / 0.32)
	pos += aside - V3(0, 0, back)
	local C = deg(self:get("chestR", t))
	local down = 0 -- 0..1: he looks down the stairs
	if self.slope then -- stairs: he stands on his step until I lay him down, then his back follows them and is never deeper in them than in a flat floor
		local up = V3(-self.slope.X, 1, -self.slope.Z).Unit
		C = CFrame.fromAxisAngle(Vector3.yAxis:Cross(up).Unit, math.acos(up.Y) * lies) * C
		pos += V3(0, (self.ground(pos.X, pos.Z) + high * (1 / up.Y - 1)) * lies, 0)
		down = math.clamp(self.slope.Z * 2, 0, 1) * (1 - lies)
	else
		pos += V3(0, self.step * (1 - fall) + self.ground(pos.X, pos.Z) * fall, 0)
	end
	C += pos
	local X = C.RightVector
	out.torso, out.head = C, C * CF(0, 1, 0) * deg(self:get("head", t)) * CF(0, 0.5, 0)
	for _, n in ipairs({ "ra", "la" }) do
		out[n] = self:limb(C * self:get("s_" .. n, t), C * self:get("h_" .. n, t), X)
	end
	for n, x in pairs({ rl = 0.5, ll = -0.5 }) do
		local f = self:get("f_" .. n, t) * V3(1, 1, 1 - 0.55 * down) + aside -- steps in front of him go down: his feet stay near him, or the legs are too short
		out[n] = self:limb(C * V3(x, -1, 0), f, X, f.Y)
	end
	if self.from and now < TAKE_OVER then
		local k = smooth(now / TAKE_OVER)
		for n, cf in pairs(self.from) do
			out[n] = cf:Lerp(out[n], k)
		end
	end
	-- me
	local strain = self:strain(t)
	local w = self:get("in", t)
	local see = self:get("eye", t) - V3(0, 0, back) + aside * 0.6
	local knee = self.slope and lies > 0 and self.ground(see.X, see.Z) * lies or 0 -- on stairs I kneel higher or lower than he lies
	local eye = CF(see + V3(0, (knee > 0 and KNEEL.down or KNEEL.up) * knee + STRAIN.breath * strain * math.sin(real * 2 * math.pi * 0.45), 0)) * deg(self:get("eyeR", t) * V3(1, 1, self.calm) - V3(math.max(knee, 0) * KNEEL.look, 0, 0))
	eye = w < 1 and start:Lerp(eye, w) or eye
	out.eye = eye
	local S = 1 + (BIG - 1) * self:get("S", t)
	local size, X2 = ARM * S, eye.RightVector
	for _, h in ipairs({ "R", "L" }) do
		local on, idle = self:get("on" .. h, t), self.idle[h]
		local hand = (eye * (idle[1] * S + self:get("out" .. h, t))):Lerp(C * (self:get("hand" .. h, t) + shake(real, h == "R" and self.seed or self.seed + 100) * (STRAIN.hand * strain)), on)
		local from = (eye * (idle[2] * S)):Lerp(eye * self:get("sh" .. h, t), on)
		out["my" .. h] = block(from, hand, X2, size.Y)
	end
	out.size = size
	local f = self.K.fore
	if t >= f[1] and t <= f[2] then
		out.fore, out.foreSize = block(C * self:get("foreA", t), C * (self:get("foreB", t) + shake(real, self.seed) * (STRAIN.hand * strain)), C.LookVector, f[3]), V3(size.X, f[3], size.Z)
	end
	if self.eyeTurn then
		local grip = out.myR * V3(0, -size.Y / 2 + GRIP * S, 0)
		out.knife = (eye.Rotation * turn(self.eyeTurn, t)):Lerp(C.Rotation * turn(self.chestTurn, t), self:get("kn", t)) + grip
		out.knifeScale = S * (1 - 0.225 * (S - 1)) -- in his world a little smaller against the hand, the change is hidden in the lunge
	end
	return out
end

return Take
