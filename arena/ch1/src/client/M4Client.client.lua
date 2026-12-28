-- THE HIT: M4A1 in my hand (StarterPlayerScripts). A light rifle with a red dot: small quick kicks, 800 a minute. The body behind it: GunRifle
-- Reload: he drops the old magazine by the button with a flick of the wrist, the left hand is already on its way to the next one. Empty: the palm hits the bolt catch.
-- First time in the hand: the charging handle. The little door over the port springs open with the first shot and stays open.
local RS = game:GetService("ReplicatedStorage")
local Motion = require(RS:WaitForChild("GunMotion"))
local Rifle = require(RS:WaitForChild("GunRifle"))
local Sounds = require(RS:WaitForChild("GunSounds"))
local Kit = require(RS:WaitForChild("GunKit"))

local V3, ZERO, deg, path, wob = Vector3.new, Vector3.zero, Motion.deg, Motion.path, Rifle.wob
local camera = workspace.CurrentCamera
local PACE = 60 / 800
local L_HAND = V3(-0.015, 0.040, -0.875) -- around the upright grip

local R = Rifle.new({
	gun = "M4A1", view = "M4A1_Viewmodel", fx = "M4A1", pace = PACE,
	spread = 0.45, spreadMove = 0.7, spreadAir = 3, calm = 6,
	hold = CFrame.new(0.345, -0.655, -0.545, 0.9949, 0.0865, 0.0519, -0.0851, 0.9960, -0.0265, -0.0540, 0.0219, 0.9983),
	pivot = V3(0.45, -0.80, -0.70), kickAt = V3(-0.018, -0.110, -0.174), port = CFrame.new(0.056, 0.273, -0.333),
	left = { hand = L_HAND, shoulder = V3(-0.90, -1.70, -0.32) }, right = { hand = V3(-0.026, 0.060, -0.030), shoulder = V3(0.66, -2.50, 0.16) }, low = V3(-0.24, -1.45, -0.95),
	life = { seed = 7, lagMax = 0.026, inertia = 0.0024 },
	kick = { posHz = 6.4, posZ = 0.72, rotHz = 6.8, rotZ = 0.32, armHz = 3.2, armZ = 0.68 },
	draw = { pos = V3(0.1, -0.72, 0.22), rot = deg(-44, 10, -20) }, drawTime = 0.5, downTime = 0.24,
	wall = { pivot = V3(0.45, -0.80, -0.70), front = V3(0.26, -0.36, -2.16), pos = V3(0.12, -0.46, 0.70), rot = deg(56, 14, -22), level = V3(0.02, -0.12, 1.00), workPos = V3(0.08, -0.08, 0.38), workRot = deg(21, 44, -10) },
	sink = { pivot = V3(0.45, -0.80, -0.70), pos = V3(-0.02, -0.20, 0.06), rot = deg(-27, 13, 9) },
	parts = {
		BoltCarrier = function(v) return CFrame.new(0, 0, 0.13 * v) end, -- as far as the stock hides its end
		ChargingHandle = function(v) return CFrame.new(0, 0, 0.2296 * v) end,
		DustCover = function(v) return CFrame.new(0.0015, -0.0280, -0.0014) * CFrame.Angles(0, 0, -math.rad(168) * v) * CFrame.new(-0.0015, 0.0280, 0.0014) end,
		Trigger = function(v) return CFrame.new(0, 0.0612, 0.0090) * CFrame.Angles(-math.rad(12) * v, 0, 0) * CFrame.new(0, -0.0612, -0.0090) end,
		BoltCatch = function(v) return CFrame.new(0.0040, -0.0029, -0.0022) * CFrame.Angles(0, 0, math.rad(8) * v) * CFrame.new(-0.0040, 0.0029, 0.0022) end,
		MagButton = function(v) return CFrame.new(-0.0086 * v, 0, 0) end,
	},
})
local S, G, knock, head = R.S, R.G, R.knock, R.head
S.burst, S.lastBurst, S.drift, S.vary = 0, 0, 0, ZERO

-- ===== the magazine =====
local MC = R.MC0.Position
local WELL = V3(0, -0.3444, -0.0402) -- way out of the gun
local GRAB = V3(0.030, -0.205, -0.115) -- left hand on the magazine, from the front and below, so the magazine is never covered
local HELD = MC + GRAB
local function turned(v) -- degrees around the axis v
	local a = v.Magnitude
	return a > 1e-3 and CFrame.fromAxisAngle(v / a, math.rad(a)) or CFrame.identity
end
local PRESS, FREE, NEW, TOUCH, IN = 0.285, 0.390, 0.500, 0.800, 1.000 -- button, old one out of the well, new one in the hand, at the well, click
local outP = path({ { PRESS, 0 }, { 0.330, 0.16 }, { FREE, 1.02 } }) -- it falls: slow, then fast
local newP = path({
	{ NEW, V3(-0.300, -1.050, 0.050) }, { 0.620, V3(-0.215, -0.735, 0.015) }, { 0.720, V3(-0.085, -0.475, -0.030) }, { 0.775, V3(-0.022, -0.392, -0.052) },
	{ TOUCH, WELL + V3(-0.010, -0.014, -0.008), "hit" }, { 0.860, WELL + V3(0.003, -0.012, 0.004) }, { 0.915, WELL + V3(0, 0.010, 0.002) }, { 0.955, WELL * 0.72 }, { 0.980, WELL * 0.34 }, { IN, ZERO, "hit" },
})
local newR = path({
	{ NEW, V3(26, 38, -34) }, { 0.620, V3(21, 28, -26) }, { 0.720, V3(13, 12, -14) }, { 0.775, V3(8, 5, -7) }, { TOUCH, V3(6.5, 3, -4), "rest" }, { 0.860, V3(2.2, 1, -1) }, { 0.915, V3(0.4, 0, 0) }, { 0.955, ZERO }, { IN, ZERO, "rest" },
})
local function newMag(t)
	return CFrame.new(MC + newP:at(t)) * turned(newR:at(t))
end
local function magAt(t)
	if t < PRESS or t >= IN then
		return nil
	elseif t < FREE then
		return CFrame.new(MC + WELL * outP:at(t)), 1
	end
	return newMag(math.max(t, NEW))
end

-- ===== the left hand =====
local L_START = newMag(NEW) * GRAB
local reach = path({ { 0, L_HAND }, { 0.035, L_HAND + V3(-0.050, -0.012, 0.030) }, { 0.095, V3(-0.270, -0.260, -0.690) }, { 0.165, V3(-0.420, -0.780, -0.460) }, { 0.270, V3(-0.440, -1.180, -0.360) }, { NEW, L_START, "rest" } })
local function leaves(list) -- after the click: the palm stays on the magazine and checks it with a small pull, then the hand goes where the list says
	local k = { { IN, HELD }, { 1.040, HELD + V3(0, 0.012, 0.004) }, { 1.105, HELD + V3(0, -0.004, 0) }, { 1.150, HELD + V3(0, -0.012, -0.002) } }
	for _, x in ipairs(list) do
		k[#k + 1] = x
	end
	return path(k)
end
local HOME, CATCH, HOME2 = 1.500, 1.405, 1.770
local backL = leaves({ { 1.215, HELD, "rest" }, { 1.275, V3(-0.070, -0.170, -0.590) }, { 1.350, V3(-0.200, -0.070, -0.690) }, { 1.430, V3(-0.150, 0.020, -0.820) }, { HOME, L_HAND, "hit" } })
local PALM = V3(-0.120, 0.120, -0.225) -- the palm at the bolt catch
local catchL = leaves({
	{ 1.180, HELD + V3(0, -0.004, 0) }, { 1.240, V3(-0.110, -0.130, -0.420) }, { 1.310, V3(-0.225, 0.080, -0.260) }, { 1.365, PALM + V3(-0.095, 0.006, 0.010), "rest" }, { CATCH, PALM, "hit" }, { 1.460, PALM + V3(-0.004, -0.004, 0), "rest" },
	{ 1.530, V3(-0.215, 0.090, -0.330) }, { 1.620, V3(-0.240, 0.020, -0.600) }, { 1.700, V3(-0.150, 0.030, -0.800) }, { HOME2, L_HAND, "hit" },
})
local function hand(after)
	return function(t)
		if t < NEW then
			return reach:at(t)
		elseif t < IN then
			return newMag(t) * GRAB
		end
		return after:at(t)
	end
end

-- ===== the gun answers =====
local SAME = { -- the same up to the click, then two ways
	pos = {
		{ 0, ZERO }, { 0.050, V3(0.001, -0.007, 0.008) }, { 0.120, V3(-0.022, 0.055, 0.010) }, { 0.200, V3(-0.040, 0.125, 0.022) }, { 0.270, V3(-0.045, 0.152, 0.024) }, { PRESS, V3(-0.045, 0.153, 0.024) }, { 0.345, V3(-0.036, 0.136, 0.018) }, { 0.425, V3(-0.051, 0.160, 0.027) },
		{ 0.560, V3(-0.047, 0.150, 0.022) }, { 0.700, V3(-0.045, 0.142, 0.020) }, { TOUCH, V3(-0.043, 0.147, 0.017) }, { 0.900, V3(-0.045, 0.138, 0.016) }, { IN, V3(-0.042, 0.152, 0.018) }, { 1.075, V3(-0.043, 0.163, 0.020) },
	},
	rot = {
		{ 0, ZERO }, { 0.050, V3(-1.3, -0.3, -1.4) }, { 0.120, V3(4.5, -1.2, -8.0) }, { 0.200, V3(10.5, -3.0, -17.0) }, { 0.270, V3(13.2, -4.2, -21.5) }, { PRESS, V3(13.4, -4.4, -22.0) }, { 0.345, V3(8.6, -1.2, -32.0) }, { 0.425, V3(14.8, -5.6, -18.5) },
		{ 0.560, V3(13.0, -4.0, -22.5) }, { 0.700, V3(14.4, -3.2, -25.0) }, { TOUCH, V3(15.2, -3.7, -23.0) }, { 0.900, V3(13.8, -3.0, -22.0) }, { IN, V3(15.6, -3.6, -20.5) }, { 1.075, V3(16.6, -4.2, -19.0) },
	},
	head = {
		{ 0, ZERO }, { 0.070, V3(-0.40, 0, -1.00) }, { 0.190, V3(-0.40, 0, -0.90) }, { PRESS, V3(-0.80, 0, -1.15) }, { 0.420, V3(-0.35, 0, -0.55) }, { 0.600, V3(-0.55, 0, -0.50) }, { TOUCH, V3(-0.65, 0, -0.95) }, { 0.930, V3(-1.05, 0, -1.05) }, { 1.030, V3(-0.45, 0, -0.85) },
	},
}
local function going(name, list)
	local k = table.clone(SAME[name])
	for _, x in ipairs(list) do
		k[#k + 1] = x
	end
	return path(k)
end
local function heard(list, name, at)
	list[#list + 1] = { Sounds.before(name, at), function() Sounds.play(name) end }
end
local function sorted(list)
	table.sort(list, function(a, b) return a[1] < b[1] end)
	return list
end
local function gripped() -- the palm lands on the front grip
	knock:hit(V3(0.002, 0.006, 0.002), deg(0.6, 0, 0.6))
	head:hit(0.12, 0, 0.08)
end
local function common()
	local e = {
		{ PRESS, function() -- the catch gives, the wrist throws the magazine out
			knock:hit(V3(0.002, 0.007, 0.008), deg(1.3, wob(0.3), -1.5 + wob(0.4)))
			head:hit(0.20, 0, -0.18)
		end },
		{ FREE, function()
			R.loose(V3(-1.30 - math.random() * 0.5, -4.20, -0.55 + math.random() * 0.5), V3(-2.5 - math.random() * 2, math.random() * 2 - 1, 3.5 + math.random() * 2.5), 60)
			R.full(true)
		end },
		{ TOUCH, function() -- it finds the well
			knock:hit(V3(0.002, 0.004, -0.004), deg(-0.8, 0.6 + wob(0.2), 0.7))
			head:hit(0.12, 0, 0.09)
		end },
		{ IN, function()
			knock:hit(V3(-0.004, 0.014, 0.008), deg(2.2 + wob(0.4), 0.5, 1.6 + wob(0.4)))
			head:hit(0.46, 0, -0.30)
			head:shot(0.08, 0, 0.18)
		end },
		{ IN + 0.015, function()
			Kit.fill(S, G.MagSize)
			R.show()
		end },
		{ 1.150, function() -- the small pull that shows it holds
			knock:hit(V3(0.001, -0.006, 0.001), deg(-0.8, 0, 0.4))
		end },
	}
	heard(e, "ak_reach", 0)
	heard(e, "m4_mag_out", PRESS + 0.01)
	heard(e, "m4_mag_touch", TOUCH)
	heard(e, "m4_mag_in", IN)
	return e
end
local button = path({ { 0.230, 0 }, { PRESS - 0.01, 1, "hit" }, { 0.360, 1, "rest" }, { 0.450, 0, "rest" } })
local EVENTS = common()
EVENTS[#EVENTS + 1] = { HOME, gripped }
heard(EVENTS, "m4_grab", HOME)
local RELOAD = {
	to = 1.95, busy = true, mag = magAt, L = hand(backL), events = sorted(EVENTS), parts = { MagButton = button },
	pos = going("pos", { { 1.170, V3(-0.043, 0.141, 0.018) }, { 1.250, V3(-0.042, 0.147, 0.019) }, { 1.350, V3(-0.026, 0.092, -0.004) }, { 1.450, V3(-0.010, 0.028, -0.052) }, { 1.525, V3(-0.006, 0.006, -0.066) }, { 1.630, V3(0.003, -0.017, -0.012) }, { 1.760, V3(0.001, -0.005, 0.011) }, { 1.950, ZERO } }),
	rot = going("rot", { { 1.170, V3(13.4, -3.4, -20.6) }, { 1.250, V3(13.9, -3.2, -16.8) }, { 1.350, V3(8.0, -1.6, -9.0) }, { 1.450, V3(2.4, 0, -3.2) }, { 1.525, V3(0.3, 0.5, -0.8) }, { 1.630, V3(-1.2, -0.7, 2.0) }, { 1.760, V3(-0.3, 0, 0.3) }, { 1.950, ZERO } }),
	head = going("head", { { 1.215, V3(-0.50, 0, -0.70) }, { 1.440, V3(-0.20, 0, -0.10) }, { 1.610, V3(0.16, 0, 0.28) }, { 1.950, ZERO } }),
	touchL = path({ { 0, 1 }, { 0.040, 0.8 }, { 0.110, 0, "rest" }, { 0.700, 0, "rest" }, { 0.770, 0.6 }, { TOUCH, 1, "rest" }, { 1.215, 1, "rest" }, { 1.340, 0.5 }, { HOME, 1, "rest" } }),
	help = path({ { 0, 1 }, { 0.070, 0.1 }, { 0.140, 0, "rest" }, { 0.780, 0, "rest" }, { 0.860, 0.30 }, { 0.960, 0.45 }, { 1.060, 0.90 }, { 1.215, 0.5 }, { 1.350, 0.2 }, { HOME, 1, "rest" } }),
	eL = path({ { 0.060, ZERO }, { 0.260, V3(0.35, -0.05, 0.30), "rest" }, { NEW, V3(0.35, -0.05, 0.30), "rest" }, { 0.700, V3(-0.06, 0.12, 0.05) }, { TOUCH, V3(-0.24, 0.30, 0) }, { IN, V3(-0.26, 0.34, 0) }, { 1.215, V3(-0.16, 0.18, 0) }, { HOME, ZERO, "rest" } }),
}
local EMPTY_EV = common()
for _, e in ipairs({
	{ CATCH, function() -- the palm hits the catch from the side
		knock:hit(V3(0.010, 0.001, 0.001), deg(0.2, -1.5 + wob(0.2), -1.2))
		head:hit(0.10, -0.16, 0.10)
	end },
	{ CATCH + 0.045, function() -- the carrier shuts and throws the gun a little forward
		knock:hit(V3(0.002, -0.004, -0.018), deg(-1.4, wob(0.3), -0.9 + wob(0.4)))
		head:hit(-0.28, 0, 0.18)
		head:shot(-0.12, 0, 0.36)
	end },
	{ HOME2, gripped },
}) do
	EMPTY_EV[#EMPTY_EV + 1] = e
end
heard(EMPTY_EV, "m4_catch", CATCH + 0.04)
heard(EMPTY_EV, "m4_grab", HOME2)
local RELOAD_EMPTY = {
	to = 2.22, busy = true, mag = magAt, L = hand(catchL), events = sorted(EMPTY_EV),
	parts = { MagButton = button, BoltCatch = path({ { CATCH - 0.015, 0 }, { CATCH + 0.010, 1, "hit" }, { 1.465, 1, "rest" }, { 1.530, 0, "rest" } }), BoltCarrier = path({ { 0, 1 }, { CATCH + 0.005, 1 }, { CATCH + 0.045, 0, "hit" } }) },
	pos = going("pos", {
		{ 1.180, V3(-0.044, 0.146, 0.017) }, { 1.290, V3(-0.048, 0.134, 0.013) }, { 1.385, V3(-0.049, 0.139, 0.012) }, { 1.455, V3(-0.037, 0.130, 0.003) }, { 1.560, V3(-0.038, 0.112, 0.004) }, { 1.680, V3(-0.014, 0.036, -0.044) },
		{ 1.790, V3(-0.006, 0.005, -0.065) }, { 1.900, V3(0.003, -0.017, -0.012) }, { 2.030, V3(0.001, -0.005, 0.011) }, { 2.220, ZERO },
	}),
	rot = going("rot", {
		{ 1.180, V3(13.6, -2.0, -17.0) }, { 1.290, V3(11.6, 3.4, -11.0) }, { 1.385, V3(11.3, 5.2, -9.0) }, { 1.455, V3(10.2, 2.6, -12.5) }, { 1.560, V3(8.6, 3.0, -8.4) }, { 1.680, V3(3.0, 0.7, -3.0) },
		{ 1.790, V3(0.3, 0.5, -0.8) }, { 1.900, V3(-1.2, -0.7, 2.0) }, { 2.030, V3(-0.3, 0, 0.3) }, { 2.220, ZERO },
	}),
	head = going("head", { { 1.200, V3(-0.55, 0.10, -0.60) }, { 1.370, V3(-0.75, 0.30, -0.90) }, { 1.480, V3(-0.40, 0.15, -0.65) }, { 1.720, V3(-0.20, 0, -0.10) }, { 1.880, V3(0.16, 0, 0.28) }, { 2.220, ZERO } }),
	touchL = path({ { 0, 1 }, { 0.040, 0.8 }, { 0.110, 0, "rest" }, { 0.700, 0, "rest" }, { 0.770, 0.6 }, { TOUCH, 1, "rest" }, { 1.180, 1, "rest" }, { 1.270, 0.5 }, { 1.360, 0.8 }, { CATCH, 1, "rest" }, { 1.460, 1, "rest" }, { 1.600, 0.4 }, { HOME2, 1, "rest" } }),
	help = path({ { 0, 1 }, { 0.070, 0.1 }, { 0.140, 0, "rest" }, { 0.780, 0, "rest" }, { 0.860, 0.30 }, { 0.960, 0.45 }, { 1.060, 0.90 }, { 1.180, 0.4 }, { 1.270, 0, "rest" }, { CATCH, 0.2 }, { 1.560, 0, "rest" }, { HOME2, 1, "rest" } }),
	eL = path({ { 0.060, ZERO }, { 0.260, V3(0.35, -0.05, 0.30), "rest" }, { NEW, V3(0.35, -0.05, 0.30), "rest" }, { 0.700, V3(-0.06, 0.12, 0.05) }, { TOUCH, V3(-0.24, 0.30, 0) }, { IN, V3(-0.26, 0.34, 0) }, { 1.200, V3(-0.22, 0.24, 0.06) }, { 1.370, V3(-0.30, 0.16, 0.16), "rest" }, { 1.470, V3(-0.30, 0.16, 0.16), "rest" }, { HOME2, ZERO, "rest" } }),
}
-- the first time: he comes from below straight to the charging handle, pulls it all the way and lets it fly
local HOOK, BACK, LET, HOME1 = 0.330, 0.500, 0.555, 1.010
local PULL = V3(-0.160, 0.232, 0.060) -- left hand at the handle, from the left, so the handle is seen
local pulled = path({ { HOOK + 0.03, 0 }, { BACK, 1, "hit" }, { LET, 1, "rest" }, { LET + 0.045, 0, "hit" } })
local FIRST_EV = {
	{ HOOK, function() knock:hit(V3(0.001, -0.002, 0.004), deg(0.5, 0.5, -0.5)) end },
	{ BACK, function()
		knock:hit(V3(0, 0.003, 0.012), deg(1.6, wob(0.3), -0.8))
		head:hit(0.22, 0, -0.22)
	end },
	{ LET + 0.045, function()
		knock:hit(V3(0.002, -0.004, -0.021), deg(-1.5, wob(0.4), -1.0 + wob(0.4)))
		head:hit(-0.34, 0, 0.22)
		head:shot(-0.14, 0, 0.42)
	end },
	{ HOME1, gripped },
}
heard(FIRST_EV, "m4_charge_back", BACK - 0.01)
heard(FIRST_EV, "m4_charge_fwd", LET + 0.045)
heard(FIRST_EV, "m4_grab", HOME1)
local FIRST = {
	to = 1.32, free = true, events = sorted(FIRST_EV), parts = { ChargingHandle = pulled, BoltCarrier = pulled },
	L = path({
		{ 0, V3(-0.480, -0.950, -0.420) }, { 0.110, V3(-0.390, -0.330, -0.150) }, { 0.215, V3(-0.250, 0.150, 0.050) }, { 0.280, PULL + V3(-0.016, 0.024, 0.012) }, { HOOK, PULL, "rest" }, { HOOK + 0.03, PULL, "rest" }, { BACK, PULL + V3(0, -0.012, 0.2296), "hit" },
		{ LET, PULL + V3(-0.004, -0.014, 0.234), "rest" }, { 0.620, PULL + V3(-0.070, -0.030, 0.150) }, { 0.720, V3(-0.295, 0.100, -0.120) }, { 0.830, V3(-0.305, 0.030, -0.480) }, { 0.930, V3(-0.180, 0.030, -0.770) }, { HOME1, L_HAND, "hit" },
	}),
	touchL = path({ { 0, 0 }, { 0.220, 0.5 }, { HOOK, 1, "rest" }, { LET, 1, "rest" }, { 0.720, 0.4 }, { HOME1, 1, "rest" } }),
	help = path({ { 0, 0 }, { HOOK, 0.1 }, { BACK, 0.3 }, { LET + 0.05, 0, "rest" }, { 0.900, 0.1 }, { HOME1, 1, "rest" } }),
	eL = path({ { 0, V3(-0.10, 0.10, 0) }, { HOOK, V3(-0.26, 0.34, 0.24), "rest" }, { BACK, V3(-0.30, 0.34, 0.40) }, { LET, V3(-0.30, 0.34, 0.40) }, { 0.800, V3(-0.10, 0.12, 0.10) }, { HOME1, ZERO, "rest" } }),
	pos = path({ { 0, V3(-0.020, 0.050, -0.030) }, { 0.220, V3(-0.056, 0.150, -0.105) }, { HOOK, V3(-0.061, 0.166, -0.125) }, { BACK, V3(-0.053, 0.150, -0.072) }, { LET, V3(-0.054, 0.152, -0.075) }, { 0.625, V3(-0.058, 0.158, -0.140) }, { 0.760, V3(-0.044, 0.112, -0.105) }, { 0.930, V3(-0.012, 0.022, -0.085) }, { 1.030, V3(-0.003, -0.002, -0.062) }, { 1.130, V3(0.003, -0.017, -0.006) }, { 1.320, ZERO } }),
	rot = path({ { 0, V3(4.0, 3.0, -8.0) }, { 0.220, V3(9.2, 8.0, -14.0) }, { HOOK, V3(9.8, 8.8, -15.0) }, { BACK, V3(12.8, 7.2, -17.5) }, { LET, V3(12.6, 7.4, -17.0) }, { 0.625, V3(8.0, 8.2, -13.0) }, { 0.760, V3(5.6, 4.6, -7.6) }, { 0.930, V3(1.2, 0.8, -2.2) }, { 1.030, V3(0.2, 0.3, -0.4) }, { 1.130, V3(-1.2, -0.6, 2.0) }, { 1.320, ZERO } }),
	head = path({ { 0, V3(-0.20, 0, -0.40) }, { HOOK, V3(-0.65, 0.20, -1.30) }, { BACK, V3(-0.15, 0.35, -1.20) }, { 0.640, V3(-0.70, 0.15, -0.95) }, { 0.900, V3(-0.20, 0, -0.10) }, { 1.120, V3(0.16, 0, 0.30) }, { 1.320, ZERO } }),
}

-- ===== shooting =====
local function reload()
	if not Kit.may() or not S.equipped or R.drawing() or R.act and R.act.busy or S.ammo >= G.MagSize or S.reserve <= 0 then
		return
	end
	S.vary = V3(wob(1.3), wob(1.1), wob(2.0)) -- nobody holds it the same way twice
	S.firing = false
	R.full(S.ammo > 1) -- what falls out of the gun is what was in it
	R.play(S.ammo > 0 and RELOAD or RELOAD_EMPTY)
	R.show()
end
local function shoot(now)
	R.cut(true)
	S.burst = now - S.lastBurst < 0.14 and math.min(S.burst + 1, 14) or 0
	S.lastBurst = now
	R.fire(camera.CFrame * S.shake, R.spread())
	Sounds.m4()
	S.bloom = math.min(S.bloom + 0.25, 2.8)
	if not S.open then
		S.open = now -- the cover over the port
		Sounds.play("m4_cover")
	end
	if S.ammo <= 0 then
		R.set("BoltCarrier", 1) -- the last one: it stays open
	end
	S.drift = math.clamp(S.drift + (math.random() - 0.45) * 0.5, -1, 1)
	local size = (S.burst == 0 and 1.2 or 1) * (0.84 + 0.32 * math.random())
	local side = math.clamp(S.drift * 0.5 + (math.random() - 0.42) * 1.1, -1, 1)
	R.kick:hit(V3(wob(0.0015), 0.003, 0.066 * size), V3(0.030 * size, -0.014 * side, 0), V3(-0.006 * side, 0.007, 0.028 * size), V3(0.029 * size, -0.016 * side, -0.030 * side))
	head:shot(0.20 * size, 0.07 * side, -0.23 * side)
	S.cam.v += V3(math.rad(15.5 * (S.burst == 0 and 1.11 or 1)), math.rad(wob(4.6)), 0)
	S.vk.v += V3(11.5 * (S.burst == 0 and 1.25 or 1), S.drift * 4.4 + (math.random() - 0.5) * 3.6, 0)
	camera.CFrame *= CFrame.Angles(math.rad(0.165 + S.burst * 0.009), math.rad(S.drift * 0.10 + (math.random() - 0.5) * 0.09), 0)
end

R.go({
	reload = reload,
	think = function(now, dt, may)
		local since = now - S.lastShot
		if may and (S.firing or S.tapAt and now - S.tapAt < 0.1) and not R.busy() and S.ammo > 0 and now + dt / 2 - S.lastShot >= PACE and now - S.lastBurst > PACE * 0.7 then -- the picture nearest to the beat
			S.tapAt = nil
			shoot(now)
			since = now - S.lastShot
		elseif may and S.firing and S.ammo <= 0 and not R.busy() and since > 0.2 then
			if S.tapAt then
				R.dry()
			end
			S.tapAt = nil
			reload()
		end
		if S.ammo > 0 or since < 0.03 then -- the carrier flies back and forward with every shot
			R.set("BoltCarrier", since < 0.022 and since / 0.022 or since < 0.062 and S.ammo > 0 and 1 - (since - 0.022) / 0.040 or S.ammo > 0 and 0 or 1)
		end
		R.set("DustCover", S.open and Motion.smooth((now - S.open) / 0.07) or 0)
		R.set("Trigger", S.firing and math.min(1, (R.at.Trigger or 0) + dt * 22) or math.max(0, (R.at.Trigger or 0) - dt * 14))
	end,
	up = function(new)
		if new and S.ammo > 0 then
			R.play(FIRST, S.drawAt + 0.14)
		end
	end,
	count = function() -- rounds came or went without a reload
		R.set("BoltCarrier", S.ammo > 0 and 0 or 1)
	end,
	loaded = function()
		R.full(true)
	end,
})
