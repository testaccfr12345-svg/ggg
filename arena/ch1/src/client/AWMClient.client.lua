-- THE HIT: AWM in my hand (StarterPlayerScripts). A heavy rifle for the roofs: one shot, then the right hand works the bolt: up, back (the shell flies), forward, down. The body behind it: GunRifle
-- Aim (right mouse button, L2, button AIM): the rifle comes up in front of the eye, then Scope shows the picture. For the bolt he takes the eye off it and goes back by himself.
-- After the last round the bolt stays open: magazine first, then the bolt forward and down. Put away in the middle of the bolt: he finishes it when the rifle comes back
local RS = game:GetService("ReplicatedStorage")
local Motion = require(RS:WaitForChild("GunMotion"))
local Rifle = require(RS:WaitForChild("GunRifle"))
local Sounds = require(RS:WaitForChild("GunSounds"))
local Kit = require(RS:WaitForChild("GunKit"))
local Scope = require(RS:WaitForChild("Scope"))

local V3, ZERO, deg, path, wob, clock = Vector3.new, Vector3.zero, Motion.deg, Motion.path, Rifle.wob, Kit.now
local camera = workspace.CurrentCamera
local player = game:GetService("Players").LocalPlayer
local L_HAND, R_HAND = V3(-0.020, 0.055, -0.930), V3(-0.026, 0.060, -0.020) -- under the fore-end, around the neck of the stock
local BORE = V3(0, 0.255, 0)
local LIFT, SLIDE = math.rad(60), 0.307 -- the way of the bolt
local HOLD = CFrame.new(0.355, -0.670, -0.620, 0.9949, 0.0865, 0.0519, -0.0851, 0.9960, -0.0265, -0.0540, 0.0219, 0.9983)
local EYE = CFrame.new(0, -0.409, -0.700) -- the scope right in front of the eye, not nearer than in the hold

local function round(v, x, y) -- turned around the bore and drawn back: v = V3(up 0..1, back 0..1), x y = where the bore is in the part
	return CFrame.new(x, y, SLIDE * v.Y) * CFrame.Angles(0, 0, LIFT * v.X) * CFrame.new(-x, -y, 0)
end
local PIVOT = V3(0.45, -0.82, -0.78)
local KICK, CLIMB = { posHz = 2.5, posZ = 0.66, rotHz = 2.7, rotZ = 0.46, armHz = 1.25, armZ = 0.78 }, { 1.20, 0.58 } -- slow: it lands after four pictures and needs half a second to sink back
local up -- how far the rifle is in front of the eye
local R = Rifle.new({
	gun = "AWM", view = "AWM_Viewmodel", fx = "AWM", pace = 0.6,
	spread = 3.4, spreadMove = 2.0, spreadAir = 5, calm = 4,
	hold = HOLD, pivot = PIVOT, kickAt = V3(-0.018, -0.130, 0.250), port = CFrame.new(0.052, 0.268, -0.440),
	left = { hand = L_HAND, shoulder = V3(-0.90, -1.75, -0.34) }, right = { hand = R_HAND, shoulder = V3(0.67, -2.53, 0.12) }, low = V3(-0.24, -1.50, -0.95),
	life = { seed = 11, lag = 0.18, lagMax = 0.036, lagHz = 1.65, inertia = 0.0031, inertiaHz = 1.8, inertiaMax = 0.060, carryHz = 1.45, sag = V3(0, -0.022, 0.004), sagRot = V3(-0.034, -0.008, 0.020), sagHz = 1.6 },
	kick = KICK, climb = CLIMB,
	draw = { pos = V3(0.12, -0.86, 0.24), rot = deg(-38, 13, -22), cfg = { y = { 0.00, 1.65, 0.78 }, x = { 0.02, 1.60, 0.86 }, z = { 0.03, 1.60, 0.82 }, pitch = { 0.06, 1.70, 0.62 }, yaw = { 0.06, 1.55, 0.74 }, roll = { 0.10, 1.50, 0.64 } } }, drawTime = 0.62, downTime = 0.28,
	wall = { pivot = PIVOT, front = V3(0.20, -0.20, -3.26), pos = V3(0.10, -0.62, 1.25), rot = deg(60, 16, -22), level = V3(0.02, -0.14, 1.70), workPos = V3(0.08, -0.12, 0.70), workRot = deg(26, 46, -10) },
	sink = { pivot = PIVOT, pos = V3(-0.02, -0.18, 0.06), rot = deg(-21, 11, 8) },
	far = function() return up and up.p > 0.9 and 700 or nil end,
	parts = {
		Bolt = function(v) return round(v, -0.0775, 0.0409) end,
		Shroud = function(v) return CFrame.new(0, 0, SLIDE * v.Y) end,
		Trigger = function(v) return CFrame.new(0, 0.040, 0.006) * CFrame.Angles(-math.rad(9) * v, 0, 0) * CFrame.new(0, -0.040, -0.006) end,
	},
})
local S, G, knock, head = R.S, R.G, R.knock, R.head
up = Motion.num()
S.vary, S.live, S.spent, S.open = ZERO, false, false, false -- a round is in the chamber, an empty shell is in it, the bolt stands open
local SHUT, OPEN = ZERO, V3(1, 1, 0)
R.set("Bolt", SHUT)
R.set("Shroud", SHUT)

local function heard(list, name, at)
	list[#list + 1] = { Sounds.before(name, at), function() Sounds.play(name) end }
end
local function sorted(list)
	table.sort(list, function(a, b) return a[1] < b[1] end)
	return list
end

-- ===== the bolt =====
local KNOB = V3(0.143, 0.190, -0.145) -- where the ball of the handle is
local GRAB = V3(0.090, 0.000, 0.030) -- the hand block takes it from the right, so the bolt is never covered
local function knob(v)
	local a = LIFT * v.X
	local d = KNOB - BORE
	return BORE + V3(d.X * math.cos(a) - d.Y * math.sin(a), d.X * math.sin(a) + d.Y * math.cos(a), d.Z + SLIDE * v.Y) + GRAB
end
local GO, AT = 0.300, 0.500 -- the hand leaves the grip, it is at the handle
local UP0, UP1, OUT0, OUT1, IN0, IN1, DOWN0, DOWN1, OFF = 0.545, 0.640, 0.660, 0.780, 0.875, 0.995, 1.015, 1.105, 1.145
local HOME = 1.365
local function forward(t0) -- the way back in: everything after the hand is on the open bolt, moved to start at t0
	local d = t0 - IN0
	return IN1 + d, DOWN0 + d, DOWN1 + d, OFF + d, HOME + d
end
local BOLT_WAY = path({ { UP0, SHUT }, { UP1, V3(1, 0, 0), "hit" }, { OUT0, V3(1, 0, 0), "rest" }, { OUT1, OPEN, "hit" }, { IN0, OPEN, "rest" }, { IN1, V3(1, 0, 0), "hit" }, { DOWN0, V3(1, 0, 0), "rest" }, { DOWN1, SHUT, "hit" } })
local OPEN_WAY = path({ { UP0, SHUT }, { UP1, V3(1, 0, 0), "hit" }, { OUT0, V3(1, 0, 0), "rest" }, { OUT1, OPEN, "hit" } })
local function onBolt(way, from, to, off) -- the right hand: on its own way, but glued to the handle from `from` to `to`
	return function(t)
		if t >= from and t <= to then
			return knob(way:at(t))
		end
		return off:at(t)
	end
end
local function lifted() -- the handle hits its stop
	knock:hit(V3(0.001, 0.004, 0.002), deg(0.4, 0, 1.7 + wob(0.3)))
	head:hit(0.06, 0, 0.12)
end
local function pulled()
	knock:hit(V3(0.001, 0.004, 0.018), deg(1.9 + wob(0.3), wob(0.3), -0.7))
	head:hit(0.26, 0, -0.18)
end
local function thrown() -- the shell is out of the port just before the stop
	if S.spent then
		S.spent = false
		R.fx:eject()
	end
end
local function pushed()
	S.open = false
	R.set("Bolt", V3(1, 0, 0))
	R.set("Shroud", SHUT)
	knock:hit(V3(0, -0.003, -0.016), deg(-1.4 + wob(0.3), 0, 0.5))
	head:hit(-0.20, 0, 0.10)
end
local function locked()
	S.live = S.ammo > 0
	R.set("Bolt", SHUT)
	knock:hit(V3(0.001, -0.006, 0.001), deg(-0.6, 0, -2.0 + wob(0.4)))
	head:hit(-0.08, 0, -0.16)
end
local function gripped()
	knock:hit(V3(0, 0.004, 0.004), deg(0.5, 0, -0.4))
end
local OFF_GRIP = { { 0, R_HAND }, { GO, R_HAND, "rest" }, { 0.360, R_HAND + V3(0.065, 0.015, 0.050) }, { 0.430, V3(0.205, 0.085, -0.010) }, { AT, knob(SHUT), "rest" } }
local function withKeys(a, b)
	local k = table.clone(a)
	for _, x in ipairs(b) do
		k[#k + 1] = x
	end
	return k
end
local BOLT_EV = { { UP1, lifted }, { OUT1 - 0.018, thrown }, { OUT1, pulled }, { IN1, pushed }, { DOWN1, locked }, { HOME, gripped } }
heard(BOLT_EV, "awm_lift", UP1)
heard(BOLT_EV, "awm_back", OUT1)
heard(BOLT_EV, "awm_fwd", IN1)
heard(BOLT_EV, "awm_down", DOWN1)
local TILT_P = { { 0, ZERO }, { GO, ZERO }, { 0.420, V3(-0.036, 0.055, -0.045) }, { AT, V3(-0.052, 0.082, -0.070) }, { UP0, V3(-0.053, 0.085, -0.071) }, { UP1, V3(-0.055, 0.092, -0.072) }, { OUT1, V3(-0.048, 0.080, -0.006) }, { 0.840, V3(-0.051, 0.086, -0.028) } }
local TILT_R = { { 0, ZERO }, { GO, ZERO }, { 0.420, V3(2.0, -2.2, 9.5) }, { AT, V3(3.4, -3.6, 14.5) }, { UP0, V3(3.6, -3.7, 15.0) }, { UP1, V3(4.2, -3.4, 18.5) }, { OUT0, V3(4.0, -3.5, 17.0) }, { OUT1, V3(6.8, -2.9, 15.0) }, { 0.840, V3(5.0, -3.4, 15.8) } }
local TILT_H = { { 0, ZERO }, { GO, ZERO }, { 0.420, V3(-0.35, 0, 0.65) }, { UP1, V3(-0.50, 0, 0.90) }, { OUT1, V3(0.10, -0.12, 0.70) } }
local BOLT = {
	to = 1.640, busy = true, events = sorted(BOLT_EV), parts = { Bolt = BOLT_WAY, Shroud = BOLT_WAY },
	R = onBolt(BOLT_WAY, AT, OFF, path(withKeys(OFF_GRIP, { { OFF, knob(SHUT), "rest" }, { 1.215, knob(SHUT) + V3(0.055, -0.030, 0.060) }, { 1.295, R_HAND + V3(0.060, 0.030, 0.050) }, { HOME, R_HAND, "hit" } }))),
	pos = path(withKeys(TILT_P, { { IN0, V3(-0.051, 0.085, -0.032) }, { IN1, V3(-0.056, 0.089, -0.092) }, { 1.050, V3(-0.053, 0.084, -0.078) }, { DOWN1, V3(-0.048, 0.071, -0.066) }, { OFF, V3(-0.043, 0.064, -0.056) }, { 1.290, V3(-0.013, 0.018, -0.012) }, { 1.390, V3(-0.002, -0.011, 0.018) }, { 1.500, V3(0.002, -0.007, 0.009) }, { 1.640, ZERO } })),
	rot = path(withKeys(TILT_R, { { IN0, V3(4.8, -3.5, 16.0) }, { IN1, V3(1.8, -4.0, 16.4) }, { 1.050, V3(3.0, -3.6, 15.6) }, { DOWN1, V3(2.6, -3.5, 10.4) }, { OFF, V3(2.5, -3.0, 10.8) }, { 1.290, V3(0.8, -0.8, 3.0) }, { 1.400, V3(-0.7, 0.2, -1.2) }, { 1.640, ZERO } })),
	head = path(withKeys(TILT_H, { { IN0, V3(-0.30, -0.05, 0.80) }, { IN1, V3(-0.75, 0, 0.90) }, { DOWN1, V3(-0.50, 0, 0.45) }, { 1.400, V3(0.12, 0, -0.18) }, { 1.640, ZERO } })),
	touchR = path({ { GO, 1 }, { 0.390, 0.3 }, { AT, 1, "rest" }, { OFF, 1, "rest" }, { 1.250, 0.4 }, { HOME, 1, "rest" } }),
	eR = path({ { GO, ZERO }, { AT, V3(0.12, 0.10, 0.10), "rest" }, { OUT1, V3(0.15, 0.13, 0.26) }, { IN1, V3(0.12, 0.10, 0.10) }, { OFF, V3(0.10, 0.08, 0.08) }, { HOME, ZERO, "rest" } }),
	rollR = path({ { UP0, 0 }, { UP1, -26 }, { DOWN0, -26 }, { DOWN1, 0 }, { HOME, 0 } }),
}
-- after the last round: up, back, the shell flies, and it stays open
local OPEN_EV = { { UP1, lifted }, { OUT1 - 0.018, thrown }, { OUT1, function()
	S.open = true
	R.set("Bolt", OPEN)
	R.set("Shroud", OPEN)
	pulled()
end }, { 1.130, gripped } }
heard(OPEN_EV, "awm_lift", UP1)
heard(OPEN_EV, "awm_back", OUT1)
local OPENING = {
	to = 1.380, busy = true, events = sorted(OPEN_EV), parts = { Bolt = OPEN_WAY, Shroud = OPEN_WAY },
	R = onBolt(OPEN_WAY, AT, 0.860, path(withKeys(OFF_GRIP, { { 0.860, knob(OPEN), "rest" }, { 0.940, knob(OPEN) + V3(0.080, -0.060, 0.030) }, { 1.050, R_HAND + V3(0.080, 0.030, 0.050) }, { 1.130, R_HAND, "hit" } }))),
	pos = path(withKeys(TILT_P, { { 0.900, V3(-0.050, 0.083, -0.034) }, { 1.060, V3(-0.014, 0.020, -0.008) }, { 1.160, V3(-0.002, -0.011, 0.016) }, { 1.270, V3(0.002, -0.006, 0.007) }, { 1.380, ZERO } })),
	rot = path(withKeys(TILT_R, { { 0.900, V3(4.6, -3.2, 15.0) }, { 1.060, V3(1.0, -0.9, 3.6) }, { 1.170, V3(-0.7, 0.2, -1.2) }, { 1.380, ZERO } })),
	head = path(withKeys(TILT_H, { { 0.900, V3(-0.30, -0.05, 0.70) }, { 1.170, V3(0.12, 0, -0.18) }, { 1.380, ZERO } })),
	touchR = path({ { GO, 1 }, { 0.390, 0.3 }, { AT, 1, "rest" }, { 0.860, 1, "rest" }, { 1.000, 0.4 }, { 1.130, 1, "rest" } }),
	eR = path({ { GO, ZERO }, { AT, V3(0.12, 0.10, 0.10), "rest" }, { OUT1, V3(0.15, 0.13, 0.26) }, { 0.860, V3(0.15, 0.13, 0.26) }, { 1.130, ZERO, "rest" } }),
	rollR = path({ { UP0, 0 }, { UP1, -26 }, { 0.860, -26 }, { 1.080, 0 } }),
}

-- ===== the magazine =====
local MC = R.MC0.Position
local WELL = V3(0, -0.255, 0) -- way out of the stock
local HOLDS = V3(0.012, -0.175, -0.060) -- left hand under it
local HM = MC + HOLDS
local TAKE, FREE, SWAP, TOUCH, PUSH, CLICK, PAT = 0.420, 0.560, 0.860, 1.225, 1.360, 1.440, 1.600
local function turned(v)
	local a = v.Magnitude
	return a > 1e-3 and CFrame.fromAxisAngle(v / a, math.rad(a)) or CFrame.identity
end
local magP = path({
	{ TAKE - 0.030, ZERO }, { TAKE, V3(0, -0.010, 0), "rest" }, { 0.480, WELL * 0.55 }, { FREE, WELL + V3(-0.030, -0.085, 0.030) }, { 0.680, V3(-0.200, -0.800, 0.140) }, { 0.780, V3(-0.330, -1.250, 0.200) }, { SWAP, V3(-0.350, -1.330, 0.200), "rest" },
	{ 0.980, V3(-0.300, -1.050, 0.140) }, { 1.100, V3(-0.165, -0.580, 0.070) }, { 1.180, V3(-0.045, -0.325, 0.018) }, { TOUCH, WELL + V3(-0.010, -0.012, -0.010), "hit" }, { 1.290, WELL + V3(0.004, -0.010, 0.006) }, { PUSH, WELL + V3(0, 0.012, 0) }, { 1.405, WELL * 0.42 }, { CLICK, ZERO, "hit" },
})
local magR = path({ { TAKE, ZERO }, { 0.480, ZERO }, { FREE, V3(7, -4, 5) }, { 0.680, V3(24, -22, 26) }, { SWAP, V3(30, -34, 34), "rest" }, { 0.980, V3(24, -26, 27) }, { 1.100, V3(13, -12, 13) }, { 1.180, V3(7, -4, 5) }, { TOUCH, V3(5.5, -2, 3), "rest" }, { 1.290, V3(1.6, 0, 0.5) }, { PUSH, ZERO }, { CLICK, ZERO, "rest" } })
local function magAt(t)
	if t < TAKE - 0.030 or t >= CLICK then
		return nil
	end
	return CFrame.new(MC + magP:at(t)) * turned(magR:at(t))
end
local HOME_L = 1.960
local toMag = path({ { 0, L_HAND }, { 0.045, L_HAND + V3(-0.045, -0.025, 0.035) }, { 0.170, V3(-0.200, -0.130, -0.700) }, { 0.290, HM + V3(-0.035, -0.070, 0.005) }, { 0.340, HM, "hit" }, { TAKE, HM + V3(0, -0.004, 0), "rest" } })
local fromMag = path({
	{ CLICK, HM }, { 1.480, HM + V3(0, 0.010, 0) }, { 1.545, HM + V3(-0.008, -0.062, 0.004), "rest" }, { PAT, HM + V3(0, 0.012, 0), "hit" }, { 1.660, HM, "rest" }, -- a pat with the palm: it sits
	{ 1.740, V3(-0.110, -0.170, -0.560) }, { 1.840, V3(-0.170, -0.050, -0.750) }, { HOME_L, L_HAND, "hit" },
})
local function feeds(t)
	if t < TAKE - 0.030 then
		return toMag:at(t)
	elseif t < CLICK then
		return CFrame.new(MC + magP:at(t)) * turned(magR:at(t)) * HOLDS
	end
	return fromMag:at(t)
end
local function magEvents()
	local e = {
		{ 0.340, function() knock:hit(V3(0.001, 0.004, 0.002), deg(0.5, 0, 0.4)) end }, -- the palm is on it
		{ TAKE + 0.010, function()
			knock:hit(V3(0.001, -0.007, 0.002), deg(-1.1, wob(0.2), -0.9))
			head:hit(-0.14, 0, -0.10)
		end },
		{ SWAP, function() R.full(true) end },
		{ TOUCH, function()
			knock:hit(V3(0.001, 0.005, -0.002), deg(0.6, 0.5 + wob(0.2), 0.6))
			head:hit(0.10, 0, 0.08)
		end },
		{ CLICK, function()
			knock:hit(V3(-0.002, 0.014, 0.004), deg(1.5 + wob(0.3), 0.3, 1.0 + wob(0.3)))
			head:hit(0.38, 0, -0.22)
		end },
		{ CLICK + 0.015, function()
			Kit.fill(S, G.MagSize)
			S.ammo, S.reserve = math.min(S.ammo, G.MagSize), S.reserve + math.max(0, S.ammo - G.MagSize) -- five is the word, also with one in the chamber
			R.show()
		end },
		{ PAT, function()
			knock:hit(V3(0, 0.007, 0.001), deg(0.8, 0, 0.5))
			head:hit(0.14, 0, 0.06)
			Sounds.play("awm_mag_touch", 0.6)
		end },
		{ HOME_L, function()
			knock:hit(V3(0.002, 0.006, 0.002), deg(0.6, 0, 0.6))
			head:hit(0.10, 0, 0.07)
		end },
	}
	heard(e, "ak_reach", 0)
	heard(e, "awm_mag_out", TAKE + 0.010)
	heard(e, "awm_mag_touch", TOUCH)
	heard(e, "awm_mag_in", CLICK)
	heard(e, "awm_grab", HOME_L)
	return e
end
local MAG_P = {
	{ 0, ZERO }, { 0.060, V3(0.001, -0.008, 0.006) }, { 0.160, V3(-0.030, 0.075, 0.010) }, { 0.280, V3(-0.052, 0.150, 0.016) }, { TAKE, V3(-0.054, 0.160, 0.016) }, { 0.480, V3(-0.052, 0.146, 0.016) }, { 0.620, V3(-0.055, 0.160, 0.018) }, { SWAP, V3(-0.052, 0.150, 0.014) },
	{ 1.120, V3(-0.050, 0.146, 0.016) }, { TOUCH, V3(-0.050, 0.152, 0.015) }, { PUSH, V3(-0.052, 0.144, 0.014) }, { CLICK, V3(-0.049, 0.160, 0.016) }, { 1.520, V3(-0.050, 0.164, 0.017) }, { 1.620, V3(-0.050, 0.158, 0.016) },
}
local MAG_R = {
	{ 0, ZERO }, { 0.060, V3(-1.4, -0.2, -1.2) }, { 0.160, V3(3.4, -1.0, -9.0) }, { 0.280, V3(8.4, -2.4, -19.0) }, { TAKE, V3(9.2, -2.8, -20.5) }, { 0.480, V3(7.6, -2.2, -22.5) }, { 0.620, V3(9.4, -3.0, -19.6) }, { SWAP, V3(8.6, -2.4, -21.0) },
	{ 1.120, V3(9.2, -2.2, -22.0) }, { TOUCH, V3(9.8, -2.6, -20.8) }, { PUSH, V3(8.8, -2.2, -20.0) }, { CLICK, V3(10.4, -2.8, -18.8) }, { 1.520, V3(10.0, -2.8, -18.4) }, { 1.620, V3(9.6, -2.6, -18.0) },
}
local MAG_H = { { 0, ZERO }, { 0.120, V3(-0.35, 0, -0.80) }, { TAKE, V3(-0.80, 0, -1.10) }, { 0.640, V3(-0.35, 0, -0.55) }, { SWAP, V3(-0.45, 0, -0.45) }, { TOUCH, V3(-0.70, 0, -0.95) }, { PUSH, V3(-1.00, 0, -1.00) }, { CLICK + 0.03, V3(-0.45, 0, -0.80) } }
local TOUCH_L = { { 0, 1 }, { 0.050, 0.8 }, { 0.160, 0.1 }, { 0.330, 1, "rest" }, { 0.500, 1 }, { 0.620, 0, "rest" }, { 1.120, 0, "rest" }, { TOUCH, 1, "rest" }, { 1.660, 1, "rest" }, { 1.800, 0.4 }, { HOME_L, 1, "rest" } }
local HELP = { { 0, 1 }, { 0.080, 0.1 }, { 0.160, 0, "rest" }, { 0.360, 0.4 }, { 0.460, 0.2 }, { 0.600, 0, "rest" }, { 1.180, 0, "rest" }, { PUSH, 0.4 }, { CLICK + 0.04, 0.9 }, { 1.660, 0.5 }, { 1.800, 0.1 }, { HOME_L, 1, "rest" } }
local ELBOW = { { 0.060, ZERO }, { 0.340, V3(-0.18, 0.20, 0.05), "rest" }, { TAKE, V3(-0.18, 0.20, 0.05), "rest" }, { 0.760, V3(0.35, -0.05, 0.30), "rest" }, { 0.920, V3(0.35, -0.05, 0.30), "rest" }, { 1.120, V3(-0.06, 0.10, 0.05) }, { TOUCH, V3(-0.20, 0.24, 0) }, { 1.640, V3(-0.20, 0.24, 0) }, { HOME_L, ZERO, "rest" } }
local RELOAD = {
	to = 2.340, busy = true, mag = magAt, L = feeds, events = sorted(magEvents()),
	pos = path(withKeys(MAG_P, { { 1.700, V3(-0.044, 0.130, 0.010) }, { 1.830, V3(-0.016, 0.044, -0.028) }, { 1.930, V3(-0.007, 0.008, -0.056) }, { 2.030, V3(0.002, -0.017, -0.012) }, { 2.160, V3(0.001, -0.005, 0.010) }, { 2.340, ZERO } })),
	rot = path(withKeys(MAG_R, { { 1.700, V3(7.8, -2.0, -13.0) }, { 1.830, V3(3.0, -0.6, -4.4) }, { 1.930, V3(0.6, 0.4, -1.0) }, { 2.030, V3(-1.2, -0.6, 1.8) }, { 2.160, V3(-0.3, 0, 0.3) }, { 2.340, ZERO } })),
	head = path(withKeys(MAG_H, { { 1.660, V3(-0.50, 0, -0.70) }, { 1.900, V3(-0.15, 0, -0.10) }, { 2.060, V3(0.14, 0, 0.24) }, { 2.340, ZERO } })),
	touchL = path(TOUCH_L), help = path(HELP), eL = path(ELBOW),
}
-- the bolt stood open: while the left hand goes back to the fore-end the right one pushes it shut
local REACH, SHUTS = 1.500, 1.830 -- the right hand leaves the grip, it pushes
local IN_E, DOWN0_E, DOWN1_E, OFF_E, HOME_E = forward(SHUTS)
local CLOSE_WAY = path({ { SHUTS, OPEN }, { IN_E, V3(1, 0, 0), "hit" }, { DOWN0_E, V3(1, 0, 0), "rest" }, { DOWN1_E, SHUT, "hit" } })
local FULL_EV = magEvents()
for _, e in ipairs({ { IN_E, pushed }, { DOWN1_E, locked }, { HOME_E, gripped } }) do
	FULL_EV[#FULL_EV + 1] = e
end
heard(FULL_EV, "awm_fwd", IN_E)
heard(FULL_EV, "awm_down", DOWN1_E)
local shuts = onBolt(CLOSE_WAY, SHUTS - 0.070, OFF_E, path({ { 0, R_HAND }, { REACH, R_HAND, "rest" }, { REACH + 0.080, R_HAND + V3(0.090, 0.030, 0.060) }, { REACH + 0.180, V3(0.230, 0.180, 0.140) }, { SHUTS - 0.070, knob(OPEN), "rest" }, { OFF_E, knob(SHUT), "rest" }, { OFF_E + 0.070, knob(SHUT) + V3(0.055, -0.030, 0.060) }, { OFF_E + 0.150, R_HAND + V3(0.060, 0.030, 0.050) }, { HOME_E, R_HAND, "hit" } }))
local END_P = { { SHUTS, V3(-0.052, 0.087, -0.032) }, { IN_E, V3(-0.056, 0.089, -0.092) }, { DOWN0_E + 0.035, V3(-0.053, 0.084, -0.078) }, { DOWN1_E, V3(-0.048, 0.071, -0.066) }, { OFF_E, V3(-0.043, 0.064, -0.056) }, { OFF_E + 0.145, V3(-0.013, 0.018, -0.012) }, { OFF_E + 0.245, V3(-0.002, -0.011, 0.018) }, { OFF_E + 0.355, V3(0.002, -0.007, 0.009) }, { HOME_E + 0.290, ZERO } }
local END_R = { { SHUTS, V3(4.8, -3.5, 15.0) }, { IN_E, V3(1.8, -4.0, 16.4) }, { DOWN0_E + 0.035, V3(3.0, -3.6, 15.6) }, { DOWN1_E, V3(2.6, -3.5, 10.4) }, { OFF_E, V3(2.5, -3.0, 10.8) }, { OFF_E + 0.145, V3(0.8, -0.8, 3.0) }, { OFF_E + 0.255, V3(-0.7, 0.2, -1.2) }, { HOME_E + 0.290, ZERO } }
local END_H = { { SHUTS, V3(-0.35, 0, 0.75) }, { IN_E, V3(-0.75, 0, 0.90) }, { DOWN1_E, V3(-0.50, 0, 0.45) }, { OFF_E + 0.255, V3(0.12, 0, -0.18) }, { HOME_E + 0.290, ZERO } }
local END_TOUCH = path({ { REACH, 1 }, { REACH + 0.100, 0.3 }, { SHUTS - 0.070, 1, "rest" }, { OFF_E, 1, "rest" }, { OFF_E + 0.105, 0.4 }, { HOME_E, 1, "rest" } })
local END_ELBOW = path({ { REACH, ZERO }, { SHUTS - 0.070, V3(0.15, 0.13, 0.26), "rest" }, { IN_E, V3(0.12, 0.10, 0.10) }, { OFF_E, V3(0.10, 0.08, 0.08) }, { HOME_E, ZERO, "rest" } })
local END_ROLL = path({ { REACH, 0 }, { SHUTS - 0.070, -26 }, { DOWN0_E, -26 }, { DOWN1_E, 0 }, { HOME_E, 0 } })
local RELOAD_OPEN = {
	to = HOME_E + 0.290, busy = true, mag = magAt, L = feeds, events = sorted(FULL_EV), parts = { Bolt = CLOSE_WAY, Shroud = CLOSE_WAY }, R = shuts,
	pos = path(withKeys(withKeys(MAG_P, { { 1.720, V3(-0.054, 0.110, -0.020) } }), END_P)), rot = path(withKeys(withKeys(MAG_R, { { 1.720, V3(6.8, -3.2, 3.0) } }), END_R)), head = path(withKeys(withKeys(MAG_H, { { 1.620, V3(-0.50, 0, -0.50) } }), END_H)),
	touchL = path(TOUCH_L), help = path(HELP), eL = path(ELBOW), touchR = END_TOUCH, eR = END_ELBOW, rollR = END_ROLL,
}
local SHUT_EV = { { IN_E, pushed }, { DOWN1_E, locked }, { HOME_E, gripped } }
heard(SHUT_EV, "awm_fwd", IN_E)
heard(SHUT_EV, "awm_down", DOWN1_E)
local SHUTTING = { -- only the bolt: he was interrupted after the magazine
	from = REACH, to = HOME_E + 0.290, busy = true, events = sorted(SHUT_EV), parts = { Bolt = CLOSE_WAY, Shroud = CLOSE_WAY }, R = shuts,
	pos = path(withKeys({ { REACH, ZERO } }, END_P)), rot = path(withKeys({ { REACH, ZERO } }, END_R)), head = path(withKeys({ { REACH, ZERO } }, END_H)), touchR = END_TOUCH, eR = END_ELBOW, rollR = END_ROLL,
}

-- ===== the eye goes to the scope =====
local TURN = HOLD:Inverse()
local function lean() -- from the hold to the front of the eye, a little below the straight way
	local p = up.p
	if p < 1e-3 then
		return CFrame.identity
	end
	local e = Motion.smooth(math.min(p, 1))
	return CFrame.new(0, -0.030 * math.sin(math.pi * e), 0) * HOLD:Lerp(EYE, e) * TURN
end
local function scoped()
	return Scope.active() == "awm"
end
local aiming, asked = false, false
local function leave() -- the eye comes off the scope. true = it was there
	local was = asked
	if was then
		asked = false
		Scope.off()
	end
	return was
end
local function tell(on) -- for the button AIM: it is lit as long as he wants to look through the scope
	if aiming ~= on then
		aiming = on
		player:SetAttribute("Aiming", on or nil)
	end
end
local function look(now, dt, may)
	if asked and not scoped() then -- a scene or a fall took the picture away from him: he has it in both hands again
		asked, S.aim = false, false
		up.p, up.v = 1, 0
	end
	local waits = R.act == nil or R.act.free or (R.act == BOLT or R.act == OPENING) and R.t < GO - 0.04 -- he sees where it went before he takes the eye off
	local want = S.aim and may and waits and S.near < 0.35
	tell(S.aim == true)
	Motion.spring(up, want and 1 or 0, want and 2.9 or 2.3, 1, dt)
	if want and up.p > 0.90 and not asked then
		asked = true
		Scope.on("awm", { zoom = { 4, 8 } })
	elseif not want and leave() then
		up.p, up.v = 1, 0
	end
end

-- ===== shooting =====
local function reload()
	S.later = nil
	if not Kit.may() or not S.equipped or R.drawing() or S.ammo >= G.MagSize or S.reserve <= 0 then
		return
	elseif R.busy() then
		S.later = clock() -- both hands are at the bolt: right after it
		return
	end
	S.vary = V3(wob(1.0), wob(0.9), wob(1.6)) -- nobody holds it the same way twice
	R.full(S.ammo > 1)
	R.play(S.open and RELOAD_OPEN or RELOAD)
	R.show()
end
local function shoot(now)
	local eye = camera.CFrame * S.shake
	local glass = scoped()
	if glass then
		eye *= Scope.sway()
	end
	R.fire(eye, glass and 0 or R.spread())
	Sounds.awm()
	S.live, S.spent, S.tapAt = false, true, nil
	S.bloom = 2.5
	S.vary = V3(wob(0.8), wob(0.8), wob(1.4))
	local side = wob(1)
	-- a heavy round out of a heavy rifle: it goes back hard, the muzzle climbs, hangs for a moment and comes down slowly
	R.kick:hit(V3(wob(0.003), 0.004, 0.092), V3(0.064, -0.016 * side, 0), V3(-0.010 * side, 0.016, 0.058), V3(0.088, -0.022 * side, -0.045 * side))
	head:shot(0.62, 0.16 * side, -0.55 * side)
	S.cam.v += V3(math.rad(2.9), math.rad(0.55 * side), 0) * Motion.push(1, CLIMB[1], CLIMB[2])
	S.vk.v += V3(6, 1.6 * side, 0)
	R.play(S.ammo > 0 and BOLT or OPENING, glass and now + 0.12 or now) -- through the scope he looks a moment longer
end

R.go({
	reload = reload,
	aim = function(on)
		if on == nil then
			S.aim = not S.aim
		else
			S.aim = on
		end
	end,
	lean = lean,
	hidden = scoped,
	think = function(now, dt, may)
		look(now, dt, may)
		if S.later and not R.busy() then
			if now - S.later < 1.7 then
				reload()
			end
			S.later = nil
		end
		if may and S.tapAt then
			if S.live and not R.busy() then
				if now - S.tapAt < 0.30 then
					shoot(now)
				end
			elseif S.ammo <= 0 and not R.busy() then
				if S.reserve > 0 then
					reload()
				else
					R.dry()
				end
				S.tapAt = nil
			elseif now - S.tapAt > 0.30 then -- pressed too early: forgotten
				S.tapAt = nil
			end
		end
		if S.equipped and not S.holsterAt and R.act == nil and not S.live and S.ammo > 0 and now > S.drawAt + 0.30 then
			S.vary = ZERO
			if S.open then
				R.play(SHUTTING)
			else
				R.play(BOLT, now - GO) -- nothing in the chamber: the hand goes to the bolt at once
			end
		end
		R.set("Trigger", now - S.lastShot < 0.16 and math.min(1, (R.at.Trigger or 0) + dt * 25) or math.max(0, (R.at.Trigger or 0) - dt * 8))
	end,
	up = function() end,
	down = function() -- in the middle of the bolt: it stays how it is, he goes on from there
		local bolt = R.seen("Bolt")
		S.open = bolt ~= nil and bolt.Y > 0.5
		R.set("Bolt", S.open and OPEN or SHUT)
		R.set("Shroud", S.open and OPEN or SHUT)
		up.v, S.later, S.aim = 0, nil, false
		tell(false)
		leave()
	end,
	off = function()
		up.p, up.v, S.aim = 0, 0, false
		tell(false)
		leave()
	end,
	loaded = function() -- other rounds from outside: the bolt is shut, he works it as soon as the rifle is in the hand
		R.full(true)
		S.live, S.spent, S.open, S.later = false, false, false, nil
		R.set("Bolt", SHUT)
		R.set("Shroud", SHUT)
	end,
})
