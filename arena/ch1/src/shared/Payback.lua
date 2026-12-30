-- THE HIT: the opening PAYBACK (ReplicatedStorage.Payback): his own story of 30 Dec 2026. The boss comes for his money, a gold gun, black, the necklace, the car, the shop, 3 HOURS LATER you find him, 3 WEEKS LATER a phone.
-- Film plays this list instead of the old one. Shots with an id of the old film (S04 ..) use its camera, acting and things; new ones (GUN1 ..) have their acting in CutData2 (film/lab/payback.py, real motion capture).
--   a shot: id, len, place, keys (own camera, time of this shot), from = second of the old shot it begins with, hide = { who }, borrow = { who = { old shot, from } }, things = function(kit, set, t, men, cam), T = film second for the old lamps and swings
--   say = { { second, line, who, "head" | "caption" } }, face = { { second, who, eyes, mouth } }, hit = { { second, sound, loud, place } }, dark = { fade out before the end, seconds of black after it, fade in }
local V, CF, A, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local sin = math.sin
local P = {}

-- ===== the gold gun in a hand that points: the arm is one block, the gun goes on where it ends
local function gun(kit, set, man)
	if not man then
		return
	end
	local arm = man[3]
	local d = -arm.UpVector
	local side = d:Cross(Vector3.yAxis)
	side = side.Magnitude > 0.05 and side.Unit or arm.RightVector
	local flat = 1 - kit.E(math.abs(d.Y), 0.75, 0.97) -- hanging down it follows the arm, pointing it stands upright
	local high = side:Cross(d)
	local back = arm * V(0, 0, -1) - arm.Position
	local up = (high * flat + back * (1 - flat)).Unit
	local at = arm * V(0, -1, 0) + d * 0.18 + up * 0.38 -- the grip is inside of the fist, the slide lies over it
	set:put("Gold", CFrame.fromMatrix(at, d:Cross(up).Unit, up))
end
local function room(kit, set, T, lampT) -- the shop while they are in it
	kit.door(set, kit.OPEN)
	kit.lamp(set, lampT or T)
	kit.onCart(set, -4.15)
	kit.stands(set)
end
local function chainAt(kit, set, fist, t, len) -- the necklace out of a fist, it swings out
	local s = 0.32 * sin(t * 4.6) * math.exp(-0.55 * math.max(0, t))
	local low = fist + V(s, -(len or 0.85), 0.06 * sin(t * 3.1))
	kit.strand(set, "Strand", low, fist + V(0.05, 0, -0.02))
	kit.strand(set, "Strand2", low, fist + V(-0.05, 0, 0.02))
	kit.nut(set, low - V(0, 0.12, 0), A(0, 0.9 * sin(t * 1.9), 0))
end
local function fist(man, side)
	return man[side == "l" and 4 or 3] * V(0, -0.72, 0) -- inside the closed hand: the chain comes out of it, it does not hang before it (owner, 30 Dec 2026)
end
local FLOOR = 0.07
local SHELL = V(0.55, FLOOR, -2.55)
local function lying(kit, set) -- the shell where it stayed
	set:put("Shell", CF(SHELL) * A(0, rad(24), 0))
end
local function night(kit, set, t)
	kit.door(set, kit.OPEN)
	kit.lamp(set, 46.8 + 9 + t)
	kit.onCart(set, -4.15)
end

P.shots = {
	{ id = "ARR", place = "day", len = 4.6, hand = 0.18, T = 13.4, borrow = { vargo = { "OUT", 0 }, driver = { "S06", 0 } }, keys = { -- the black car comes down the street, pulls in, brakes, its nose goes down and comes back up
		{ 0, V(-18.6, 1.25, 14.5), V(20, 2.9, 25.5), 30 },
		{ 1.6, V(-18.6, 1.25, 14.5), V(10, 2.4, 22.6), 33 },
		{ 3.0, V(-19.4, 1.3, 14.3), V(-6, 2.0, 20.3), 42 },
		{ 4.6, V(-19.6, 1.3, 14.2), V(-6, 2.0, 20.2), 41 },
	}, things = function(kit, set, t, T)
		kit.door(set, kit.HALF)
		kit.lamp(set, T)
		kit.onCart(set)
		kit.ride(set, "ARR", t, true)
	end, hit = { { 0.05, "car_pass_wet", 0.35, V(20, 1, 24) }, { 2.55, "car_arrive", 0.6, V(-4, 1, 19) } } },
	{ id = "OUT", place = "day", len = 7.0, hand = 0.2, T = 17, borrow = { driver = { "S06", 0 } }, keys = { -- the door, a boot, he comes out sideways with his hat in the hand, stands up, puts it on, comes toward us and lets the door fall shut behind him
		{ 0, V(7.4, 2.2, 6.6), V(0.8, 2.1, 16.8), 38 },
		{ 1.9, V(7.2, 2.2, 6.6), V(1.3, 2.4, 15.9), 36 },
		{ 3.2, V(6.6, 2.2, 6.4), V(2.0, 3.5, 14.7), 38 },
		{ 4.4, V(6.4, 2.1, 5.4), V(2.2, 3.7, 14.2), 38 },
		{ 5.8, V(6.6, 2.0, 2.6), V(2.3, 3.6, 11.4), 44 },
		{ 7.0, V(6.6, 2.0, 2.4), V(2.3, 3.7, 10.4), 43 },
	}, things = function(kit, set, t, T)
		kit.door(set, kit.HALF)
		kit.lamp(set, T)
		kit.onCart(set)
		kit.ride(set, "OUT", t, false)
	end, hit = { { 0.22, "car_door_open", 0.8, V(0, 2, 16) }, { 1.1, "cloth", 0.4, V(1, 3, 16) }, { 1.9, "boot_heavy", 0.6, V(2, 0, 15) }, { 2.56, "boot_heel", 0.5, V(1.2, 0, 15) }, { 3.06, "boot_heel", 0.35, V(3, 0, 14.5) }, { 3.4, "boot_heel", 0.3, V(2, 0, 14.5) }, { 3.6, "cloth", 0.5, V(2.3, 4, 14.5) }, { 4.98, "boot_heel", 0.55, V(3, 0, 13) }, { 5.4, "boot_heel", 0.55, V(2, 0, 11.7) }, { 5.9, "boot_heel", 0.5, V(3, 0, 10.5) }, { 6.04, "car_door_shut", 0.9, V(0, 2, 16) }, { 6.28, "boot_heel", 0.4, V(2, 0, 10.4) } } },
	{ id = "S06", place = "day", len = 3.5, hit = { { 1.12, "rolldoor_bang", 0.5, V(0, 8, -1) }, { 2.75, "boot_heel", 0.4, V(-1, 0, 2.5) }, { 3.0, "boot_heavy", 0.4, V(-5, 0, 2.5) }, { 3.25, "boot_heel", 0.4, V(-1, 0, 2) } } },
	{ id = "S12", place = "day", len = 3.3, from = 0.1, borrow = { vargo = { "S11", 0.2 }, driver = { "S06", 0 } }, say = { { 0.5, "M1_VARGO_01", "vargo" } } },
	{ id = "S09", place = "day", len = 3.1, from = 0.3, borrow = { driver = { "S06", 0 } }, hit = { { 0.1, "rag", 0.3 }, { 1.9, "rag", 0.25 } }, say = { { 0.35, "M1_MARCO_04", "marco" } }, face = { { 2.6, "marco", "worry", "hard" } } },
	{ id = "S11", place = "day", len = 3.6, from = 0.2, say = { { 0.4, "M1_VARGO_04", "vargo" } } },
	{ id = "S10", place = "day", len = 3.4, from = 0.5, say = { { 1.5, "M1_MARCO_05", "marco" } }, hit = { { 0.15, "wrench_rattle", 0.3 }, { 0.45, "steel_slide", 0.5 }, { 1.65, "metal_down", 0.3 } } },
	{ id = "S13", place = "day", len = 2.6, say = { { 0.35, "M1_VARGO_05", "vargo" } }, hit = { { 0.3, "chain_thin", 0.2, V(-1.8, 4, -5.5) }, { 2.25, "tink", 0.3, V(-1.8, 4, -5.5) } } },
	{ id = "GUN1", place = "day", len = 2.5, hand = 0.18, as = "S11", T = 47.2, borrow = { marco = { "S11", 0.4 } }, keys = {
		{ 0, V(0.95, 5.35, -7.2), V(-5.9, 3.95, -4.3), 32 },
		{ 1.0, V(0.95, 5.35, -7.2), V(-5.8, 3.95, -4.1), 32 },
		{ 2.5, V(0.6, 5.25, -6.9), V(-5.2, 4.1, -3.9), 29 },
	}, things = function(kit, set, t, T, men)
		room(kit, set, T)
		if t > 0.75 then
			gun(kit, set, men.vargo)
		end
	end, face = { { 0, "vargo", "narrow", "hard" } }, hit = { { 0.85, "gun:de_grip", 0.9 }, { 1.95, "gun:de_slide_back", 0.5 } } },
	{ id = "GUN2", place = "day", len = 1.3, hand = 0.3, as = "S09", T = 49.8, borrow = { driver = { "S06", 0 } }, keys = {
		{ 0, V(-3.9, 4.35, -6.1), V(-0.4, 4.12, -4.8), 34 },
		{ 1.3, V(-3.75, 4.35, -6.0), V(-0.35, 4.14, -4.8), 32 },
	}, things = function(kit, set, t, T, men)
		room(kit, set, T)
		kit.pendant(set, men.marco, 0.03 * sin(t * 6))
	end, face = { { 0, "marco", "open", "rest" }, { 0.25, "marco", "worry", "o" } }, hit = { { 0.2, "breath_out", 0.2 } } },
	{ id = "GUN3", place = "day", len = 1.5, hand = 0.12, as = "S11", T = 51.2, keys = {
		{ 0, V(-1.55, 4.42, -4.75), V(-6.0, 4.05, -3.9), 32 },
		{ 1.5, V(-1.8, 4.4, -4.65), V(-6.0, 4.1, -3.9), 29 },
	}, things = function(kit, set, _, T, men)
		room(kit, set, T)
		gun(kit, set, men.vargo)
	end, face = { { 0, "vargo", "narrow", "hard" }, { 0.5, "vargo", "narrow", "hard" }, { 0.62, "vargo", "open", "hard" } }, hit = { { 1.5, "gun:eagle", 1 }, { 2.35, "tink", 0.35 }, { 2.62, "tink", 0.22 }, { 2.78, "tink", 0.14 } }, dark = { 0, 1.7, 0 } },
	{ id = "SHELL", place = "day", len = 2.7, hand = 0.06, as = "SHELL", T = 52, borrow = { marco = { "LIES", 0 } }, keys = {
		{ 0, V(-0.35, 0.42, -0.95), V(0.9, 0.16, -3.0), 27 },
		{ 2.7, V(-0.3, 0.42, -1.05), V(1.0, 0.16, -3.0), 25 },
	}, things = function(kit, set, t, T)
		room(kit, set, T)
		local u = 1 - (1 - kit.cl(t / 1.6)) ^ 2.2 -- it rolls in a curve, slows down, rocks once and lies
		local rock = t > 1.6 and 0.5 * sin((t - 1.6) * 11) * math.exp(-(t - 1.6) * 5) or 0
		local at = V(-0.55 + 1.10 * u, FLOOR, -1.75 - 0.80 * u + 0.18 * sin(u * 3))
		set:put("Shell", CF(at) * A(0, rad(80 - 56 * u), 0) * A(-(1 - u) * 16 + rock, 0, 0))
	end, hit = { { 0.02, "tink", 0.2, V(-0.4, 0, -1.8) }, { 0.5, "steel_slide", 0.10, V(0, 0, -2) } } },
	{ id = "TAKE1", place = "day", len = 3.4, hand = 0.22, as = "TAKE", T = 53, keys = {
		{ 0, V(1.2, 3.0, -0.4), V(4.2, 3.3, -6.0), 50 },
		{ 1.6, V(1.3, 2.7, -0.6), V(4.1, 2.5, -5.6), 46 },
		{ 3.4, V(1.45, 2.4, -0.9), V(4.1, 2.5, -5.4), 42 },
	}, things = function(kit, set, t, T, men)
		room(kit, set, T)
		if men.vargo and t > 2.75 then -- it comes with his hand, only as much of it as is free over Marco
			local h = fist(men.vargo)
			chainAt(kit, set, h, t - 2.9, math.min(0.6, h.Y - 1.45))
		end
	end, face = { { 0, "vargo", "open", "rest" }, { 0, "marco", "shut", "rest" } }, hit = { { 0.3, "boot_heel", 0.3, V(4.4, 0, -6.4) }, { 1.0, "rag", 0.16, V(4.4, 1, -6) }, { 2.4, "necklace", 0.8, V(4.1, 1, -5) } } },
	{ id = "TAKE2", place = "day", len = 2.7, hand = 0.2, as = "TAKE", T = 54, keys = {
		{ 0, V(5.9, 1.45, -0.7), V(3.7, 2.3, -4.6), 45 },
		{ 2.7, V(5.75, 1.45, -0.9), V(3.7, 2.35, -4.6), 43 },
	}, things = function(kit, set, t, T, men)
		room(kit, set, T)
		if men.vargo then
			chainAt(kit, set, fist(men.vargo), t + 0.8, 0.95)
		end
	end, say = { { 0.6, "M1_VARGO_06", "vargo" } }, face = { { 0, "vargo", "open", "rest" } }, hit = { { 0.4, "ring_touch", 0.2 }, { 0.1, "necklace_hang", 0.5 }, { 1.6, "necklace_hang", 0.4 } } },
	{ id = "S15", place = "day", len = 5.1, from = 0, as = "S12", T = 54.5, hide = { "marco" }, borrow = { driver = { "S06", 0 } }, hit = { { 0.16, "boot_heel", 0.5, V(2, 0, 12) }, { 0.66, "boot_heel", 0.5, V(2, 0, 13) }, { 0.95, "cloth", 0.35, V(2, 4, 14) }, { 1.14, "boot_heel", 0.5, V(2, 0, 14) }, { 1.62, "boot_heel", 0.45, V(2, 0, 14.7) }, { 2.04, "boot_heel", 0.4, V(1.4, 0, 15) }, { 3.1, "cloth", 0.5, V(1, 2, 17) }, { 4.54, "car_door_shut", 0.9, V(0.5, 2, 16) } } },
	{ id = "GO", place = "day", len = 3.6, hand = 0.25, as = "DRIVE", T = 60, borrow = { driver = { "S06", 0 }, vargo = { "OUT", 0 } }, keys = { -- the wheels turn, its tail goes down, it comes past us and is gone
		{ 0, V(-25, 1.5, 13.8), V(-6, 2.2, 20.4), 36 },
		{ 1.2, V(-25, 1.5, 13.8), V(-9, 2.2, 21), 38 },
		{ 2.1, V(-25, 1.5, 13.8), V(-22, 2.4, 25), 46 },
		{ 2.8, V(-25.2, 1.5, 13.8), V(-38, 2.4, 28.5), 44 },
		{ 3.6, V(-25.4, 1.5, 13.8), V(-58, 2.6, 29.5), 34 },
	}, things = function(kit, set, t, T)
		kit.door(set, kit.OPEN)
		kit.lamp(set, T)
		kit.onCart(set, -4.15)
		kit.ride(set, "GO", t + 0.3, true)
	end, hit = { { 0.02, "car_start", 0.5, V(-3, 2, 20) }, { 0.1, "car_leave", 1, V(-8, 2, 21) } } },
	{ id = "SHOP", place = "dusk", len = 8.5, hand = 0.12, as = "S17", T = 69, keys = {
		{ 0, V(0.6, 4.4, 46), V(0.6, 6.5, 0), 27 },
		{ 8.5, V(0.6, 4.5, 30), V(0.6, 6.1, 0), 27 },
	}, things = night, dark = { 1.1, 3.4, 0.5 }, sayLate = { { 0.25, "P_C1", nil, "caption" } } },
	{ id = "WALK", place = "dusk", len = 3.5, hand = 0.4, as = "S17", T = 70, keys = {
		{ 0, V(4.4, 3.4, 26), V(0.9, 4.0, 8), 37 },
		{ 3.5, V(3.7, 3.4, 21), V(0.6, 4.1, 2), 37 },
	}, things = function(kit, set, t, _, men)
		night(kit, set, t)
		if men.you then
			local h = fist(men.you, "l")
			set:put("Bag", CF(h - V(0, 0.83, 0)) * A(0.10 * sin(t * 5.2), rad(5), 0.05 * sin(t * 2.6)))
		end
	end, say = { { 0.7, "M1_YOU_10", "you" } }, hit = { { 0.2, "steps_wet", 0.35 }, { 0.75, "steps_wet", 0.35 }, { 1.3, "steps_wet", 0.35 }, { 1.85, "steps_wet", 0.35 }, { 2.4, "steps_wet", 0.35 }, { 2.95, "steps_wet", 0.35 } } },
	{ id = "SEES", place = "dusk", len = 3.0, hand = 0.25, as = "NIGHT", T = 70, keys = {
		{ 0, V(6.0, 1.5, -7.6), V(1.2, 3.1, -1.6), 46 },
		{ 1.4, V(6.0, 1.5, -7.6), V(1.2, 3.2, -1.6), 44 },
		{ 3.0, V(5.6, 1.6, -7.2), V(0.9, 3.7, -1.5), 34 },
	}, things = function(kit, set, t, _, men)
		night(kit, set, t)
		lying(kit, set)
		local h = men.you and fist(men.you, "l") or V(-1, 2, -1)
		if t < 1.55 then
			set.bagAt = h - V(0, 0.83, 0)
			set:put("Bag", CF(set.bagAt))
		else
			local f = kit.cl((t - 1.55) / 0.3) ^ 2
			local from = set.bagAt or h
			set:put("Bag", CF(kit.mix(from, V(from.X, 0.35, from.Z), f)) * A(0, rad(20), 0) * A(0, 0, rad(70 * f)))
			if t > 1.85 then
				local q = 1 - (1 - kit.cl((t - 1.85) / 1.1)) ^ 2
				set:put("Can", CF(from.X + 0.3 + 1.9 * q, 0.2, from.Z - 0.4 - 0.9 * q) * A(0, rad(60), 0) * A(-q * 8.5, 0, 0))
			end
		end
	end, say = { { 0.75, "M1_YOU_11", "you" } }, face = { { 0, "you", "open", "rest" }, { 1.35, "you", "worry", "o" }, { 0, "marco", "shut", "rest" } }, hit = { { 0.3, "boot_heel", 0.35 }, { 0.85, "boot_heel", 0.35 }, { 1.83, "bag_drop", 0.6 }, { 1.9, "can_roll", 0.45 } } },
	{ id = "FIND", place = "dusk", len = 3.6, hand = 0.55, as = "NIGHT", T = 70, keys = {
		{ 0, V(2.7, 2.6, -8.1), V(3.4, 2.8, -3.9), 52 },
		{ 1.2, V(2.8, 2.4, -8.1), V(3.4, 2.3, -4.1), 49 },
		{ 3.6, V(2.9, 2.3, -8.0), V(3.4, 2.5, -4.1), 43 },
	}, things = function(kit, set, t)
		night(kit, set, t)
		lying(kit, set)
	end, say = { { 1.2, "M1_YOU_12", "you" } }, face = { { 0, "you", "worry", "o" }, { 0, "marco", "shut", "rest" } }, hit = { { 0.1, "boot_heavy", 0.5 }, { 0.62, "boot_heavy", 0.6 }, { 1.75, "rag", 0.25 }, { 2.3, "rag", 0.22 } } },
	{ id = "WHO", place = "dusk", len = 3.4, hand = 0.35, as = "NIGHT", T = 70, keys = {
		{ 0, V(2.75, 2.45, -8.3), V(3.25, 3.1, -4.3), 36 }, -- it goes with his head, he does not leave the picture any more
		{ 1.7, V(2.75, 2.45, -8.2), V(3.3, 3.2, -4.2), 34 },
		{ 2.5, V(2.75, 2.45, -8.2), V(2.9, 3.3, -3.9), 34 },
		{ 3.4, V(2.75, 2.5, -8.2), V(2.4, 3.4, -4.5), 35 },
	}, things = night, say = { { 1.9, "M1_YOU_13", "you" } }, face = { { 0, "you", "worry", "rest" }, { 0.6, "you", "worry", "hard" }, { 1.8, "you", "worry", "rest" }, { 3.0, "you", "narrow", "hard" } }, hit = { { 0.5, "breath_out", 0.35 }, { 1.6, "breath_out", 0.25 } } },
	{ id = "GOLD", place = "dusk", len = 3.6, hand = 0.15, as = "NIGHT", T = 70, keys = {
		{ 0, V(-0.9, 0.62, -4.0), V(0.5, 0.18, -2.55), 27 },
		{ 1.3, V(-0.95, 0.66, -4.05), V(0.5, 0.3, -2.55), 29 }, -- his hand closes over it. Cut: the shell and his face
		{ 1.301, V(1.0, 2.6, -8.5), V(0.1, 2.7, -2.5), 34 },
		{ 3.6, V(1.0, 2.6, -8.2), V(-0.05, 2.62, -2.5), 32 },
	}, things = function(kit, set, t, _, men)
		night(kit, set, t)
		if men.you and t > 1.0 then -- between two fingers, upright, it turns once in the light
			local h = men.you[3]
			set:put("Shell", CF(h * V(0, -1.08, 0)) * A(0, 1.2 * kit.E(t, 2.0, 3.4), rad(90 * kit.E(t, 0.95, 1.6))))
		else
			lying(kit, set)
		end
	end, say = { { 1.55, "M1_YOU_14", "you" } }, face = { { 0, "you", "narrow", "hard" } }, hit = { { 0.95, "tink", 0.35, SHELL } }, dark = { 0.25, 3.0, 0.5 }, sayLate = { { 0.25, "P_C2", nil, "caption" } } },
	{ id = "S26", place = "room", len = 4.5, hit = { { 3.9, "phone_on_wood", 0.7 }, { 3.95, "cup_rattle", 0.3 } } },
	{ id = "S28", place = "room", len = 7.4, hit = { { 0.4, "buzz_hand", 0.5 }, { 3.9, "buzz_hand", 0.5 } } },
	{ id = "S29", place = "room", len = 3.2, hit = { { 2.0, "hood", 0.3 } } },
	{ id = "S30", place = "tonight", len = 4.8 },
}
-- loops: name, first shot, last shot, loud, fade in, fade out
P.beds = {
	{ "garage", 1, 11, 0.08, 0.1, 0 }, { "garage", 12, 16, 0.06, 0.4, 0.3 }, { "far_engine", 1, 1, 0.4, 0.4, 0.4 }, { "breath", 9, 11, 0.12, 0.6, 0 },
	{ "evening", 18, 23, 0.18, 0.8, 0.3 }, { "rain", 18, 23, 0.16, 3, 0.3 }, { "room", 24, 26, 0.25, 0.3, 0 },
}
P.rain = { from = 18, to = 23, k = 0.35 } -- how hard it rains outside from shot 18 to 23

-- ===== the timetable: seconds of the whole film
local T = 0
P.black, P.lids, P.words, P.faces, P.hits, P.long = { { 0, 0.55, 0, 0.35 } }, {}, {}, { { 0, "you", "open", "rest" }, { 0, "marco", "open", "rest" }, { 0, "vargo", "open", "hard" }, { 0, "heavy", "narrow", "rest" }, { 0, "driver", "open", "rest" } }, {}, {}
local starts, ends = {}, {}
for i, s in P.shots do
	s.at = T
	starts[i], ends[i] = T, T + s.len
	for _, w in s.say or {} do
		table.insert(P.words, { T + w[1], T + w[1] + 4, w[2], w[3], w[4] })
	end
	for _, f in s.face or {} do
		table.insert(P.faces, { T + f[1], f[2], f[3], f[4] })
	end
	for _, h in s.hit or {} do
		table.insert(P.hits, { T + h[1], h[2], h[3], h[4] })
	end
	T += s.len
	local d = s.dark
	if d and d[2] > 0 then
		table.insert(P.black, { T, T + d[2], d[1], d[3] })
		for _, w in s.sayLate or {} do -- a title stands on the black and is gone before anybody talks (user: words never lie on each other)
			table.insert(P.words, { T + w[1], T + d[2] - 0.75, w[2], w[3], w[4] })
		end
		T += d[2]
	end
end
P.length = T
for _, l in { P.words, P.faces, P.hits } do
	table.sort(l, function(a, b)
		return a[1] < b[1]
	end)
end
for _, b in P.beds do
	table.insert(P.long, { name = b[1], from = starts[b[2]], to = ends[b[3]], loud = b[4], fadeIn = b[5], fadeOut = b[6] })
end
P.rainFrom, P.rainTo = starts[P.rain.from], ends[P.rain.to]
P.starts = starts
return P
