-- THE HIT: the soldier as a living man (ReplicatedStorage). Where every block of his body is, from how fast he goes, what he feels and where he looks.
-- Only maths, no parts: SoldierAnim asks it every frame, the lab runs the same file. The reload and the aim hold come from SoldierMoves.
--	local life = Life.new(seed, kit)	another seed = another man: his own rhythm, breath and habits. kit = what he holds: "rifle" (nil), "shotgun", "uzi", "pistol" (Moves.GUNS[name].kit)
--	local J = life:step(dt, { vel, turn, state, aim, twist, pitch, crouch, reload, long, kick, at, mark, ready, pump, strike })	J = C0 of the joints like Moves.pose, J.foot = "l" or "r" in the frame a boot lands
--	life:flinch(part, dir, power)		he is hit and lives
--	life:arrive()						somebody else drew him for a while: he finds his feet again
-- reload = seconds of Moves.RELOADS[kit], long = how long a shotgun is loaded in all, ready = calm, but the gun is half up (flashlight, after an alarm), pump = seconds since his last shot (870), strike = seconds of Moves.STRIKE (a blow)
-- at = CFrame of the root part: with it the boots are nailed to the ground. Without it they go by vel and turn, and when those are smoothed they skate around corners.
-- mark = the target in the space of the root part, if the caller has it: then the barrel points exactly at it. Without it he takes it as 20 studs away.
-- crouch = 1 and he stands: down on the right knee, hidden (aim 0) or shooting over the edge (aim 1). crouch = 1 and he walks: bent low, the gun stays down whatever aim says. To shoot he stops, then he is on the knee at once.
-- His jacket has to be a little thicker than his legs (Moves.JACKET, SoldierAnim does it once): with both equally thick the legs come through it.
-- Speeds he was made for (studs/s): calm 3.1, gun up 4.5, sideways 2.8, slanting 3.6, back 4.0, bent low 2.7, run 12.5. Calm and standing the brain turns him 130 degrees a second. Low cover: 3.1 to 3.25 high, he stops 2.5 in front of it. Behind it his eyes are 3.2 high, aiming 3.6, the muzzle 3.35.
-- WHO HE IS: a tired professional. Both hands on the rifle, always. He does nothing without a reason and nothing twice; what makes him dangerous is how still he is and how fast that ends.
-- How he walks, runs, kneels and looks around was measured on real people (tables below). On top of it: the boots stand on the ground and stay there, the belt is carried over the
-- standing boot, the head looks on its own, the rifle is heavy and comes last. Nothing is set, everything is pushed (springs) or carried (glides).
-- ONE RULE ABOVE ALL: chest and legs always face the same way. Only head, arms and gun turn to the target; the rest is done by the whole man, with steps (and by the server, which turns him).
-- Spaces: feet = the root part, x right, -z forward, here y = height above the ground. chest = middle of the torso block. Angles in radians, + = up, to his left, right side up.
local RS = game:GetService("ReplicatedStorage")
local Motion = require(RS:WaitForChild("GunMotion"))
local Moves = require(RS:WaitForChild("SoldierMoves"))

local CF, V3, ZERO = CFrame.new, Vector3.new, Vector3.zero
local sin, cos, sqrt, abs, exp, min, max, clamp, atan2, rad, floor = math.sin, math.cos, math.sqrt, math.abs, math.exp, math.min, math.max, math.clamp, math.atan2, math.rad, math.floor
local smooth, push, glide, path = Motion.smooth, Motion.push, Motion.glide, Moves.path
local PI, TAU, RAD = math.pi, 2 * math.pi, math.pi / 180

local Life = {}
Life.__index = Life
local RATE, SOFT = 25, 30 -- how fast (1/s) a leg may slide in the jacket, how fast it turns over on the way to the knee
local LEFT, RIGHT, FACE = Moves.LEFT, Moves.RIGHT, Moves.HEAD -- how far the arms take the gun, how far the head turns
-- With the gun in the shoulder all of him, chest and legs, stands this far to the right of the target. More would lay the left arm better on its shoulder, but then his body looks past the player.
local ASLANT, ONWARD, ASIDE = rad(20), rad(15), rad(20) -- standing, walking at it or away, walking sideways
local KNEE_L, KNEE_R, KNEE_UP, KNEE_TURN = rad(35), rad(15), rad(70), rad(120) -- on the knee only head, arms and gun follow this far left and right. Then he sets the boot over, further than KNEE_UP he gets up for it. KNEE_TURN = that fast he turns down there (a second)
local STRAIGHT, PIVOT, STEPS = 0.06, 0.09, 0.19 -- the most the chest (steps, breath, recoil) and a standing boot may be turned away from the way he faces: 3 and 5 degrees. STEPS = a boot while a calm man steps around, for a moment 11: else it would twist on the ground
local UNHURRIED = rad(135) -- a calm man turns at most that fast (a second). The brain has to turn the root part about as slowly (130), or it runs away under him

local function wrap(a)
	return (a + PI) % TAU - PI
end
local function mixn(a, b, k)
	return a + (b - a) * k
end
local function num(p)
	return { p = p or 0, v = 0 }
end
local function three()
	return { x = 0, y = 0, z = 0, vx = 0, vy = 0, vz = 0 }
end

-- ===== springs =====
-- The exact springs of GunMotion. All soldiers of one frame share its dt, so the expensive part (exp, sin, cos) is worked out once a frame and not again for every man
local kinds, ready = {}, -1
local function kind(hz, z) -- how fast it wants to swing, damping (1 = no overshoot). hit = speed that makes it swing out by 1
	local k = { w = hz * TAU, z = z, hit = push(1, hz, z) }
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
local function go(s, goal, k)
	local x, v = s.p - goal, s.v
	local p = goal + x * k.a + v * k.b
	s.p, s.v = p, v * k.c + x * k.d
	return p
end
local function home(s, k) -- x, y, z in one, back to 0
	local a, b, c, d = k.a, k.b, k.c, k.d
	local x, y, z, vx, vy, vz = s.x, s.y, s.z, s.vx, s.vy, s.vz
	s.x, s.y, s.z = x * a + vx * b, y * a + vy * b, z * a + vz * b
	s.vx, s.vy, s.vz = vx * c + x * d, vy * c + y * d, vz * c + z * d
end
local K = {
	-- how much of what: gun up, running hold, fighting stance, walks backwards
	port = kind(2.2, 1), stance = kind(3.4, 1), back = kind(3, 1),
	-- where he looks: slowly when nothing is wrong, at once when something is
	calm = kind(1.25, 1), around = kind(2.1, 1), sharp = kind(6, 1), ear = kind(4.5, 1), eye = kind(7, 1), glance = kind(3.2, 1), bodySlow = kind(1.7, 1), bodyTurn = kind(2.7, 1), bodyFast = kind(3.4, 1), ahead = kind(5, 1),
	-- body
	swingIn = kind(2.0, 1), swingOut = kind(1.5, 1), drag = kind(1.9, 0.78), lean = kind(3.6, 0.9), rush = kind(7, 1), thud = kind(2.8, 0.5), over = kind(2.4, 0.95), load = kind(0.85, 0.9), shift = kind(0.9, 0.9), shy = kind(1.8, 0.7),
	-- the rifle: 4 kilos in tired arms
	sway = kind(1.5, 0.55), firm = kind(3.4, 0.6), dip = kind(2.2, 0.5), roll = kind(1.7, 0.6), punch = kind(5.5, 0.55), climb = kind(2.4, 0.9), nod = kind(5.5, 0.55),
	-- hits: he takes it at once. A part of it goes back in 0.3 s, the rest (ache) stays in him and leaves until 0.8 s
	hurtHips = kind(2.2, 0.95), hurtChest = kind(2.2, 0.9), hurtHead = kind(2.5, 0.75), hurtKnee = kind(1.9, 0.9), hurtGun = kind(2.1, 0.75), letGo = kind(1.8, 0.85), ache = kind(2.6, 1),
}

-- ===== how he holds the rifle (chest space) =====
-- er, el = backs of the arms, hr, hl = places of the hands on the gun, lean = how far forward the chest leans when the barrel lies as it should. The target is straight ahead, the gun turns to it around his neck
local function hold(hand, rot, hr, hl, er, el, lean)
	return { gun = CF(hand) * rot * CF(-hr), hr = hr, hl = hl, er = er, el = el, lean = rad(lean) }
end
local function deg(x, y, z)
	return CFrame.fromOrientation(rad(x), rad(y), rad(z))
end
local function old(s) -- the approved holds
	return { gun = s.gun, hr = s.hr, hl = s.hl, er = s.er, el = s.el, lean = 0 }
end
local WORK = old(Moves.WORK)
local GR, GL = Moves.AIM.hr, V3(-0.145, -0.300, -0.92) -- gun up: the left hand holds it at the magazine, close to him
local JR, JL = V3(1.5, 0.52, 0.02), V3(-1.5, 0.50, 0.02) -- his shoulders
local AIM = hold(V3(0.84, 0.55, -0.92), CFrame.identity, GR, GL, JR, JL, 0) -- stock in the shoulder beside the cheek
-- Gun down: his arms are thick blocks, a rifle in the middle of the hand went straight through the right one. So it lies in FRONT of that arm: the hand has it at the front inner edge, the stock runs over the front of the sleeve,
-- the wood sits in the left hand, and both arms come down from their shoulders with the elbows at the ribs. (Worked out for the real rifle: at most 0.02 of it in an arm.)
local HR, HL = V3(-0.643, -0.251, -0.098), V3(-0.336, 0.039, -1.445)
-- Gun down = the same grip as aiming, both arms and the gun turned down around the shoulders ("low ready", as real guards do it). Across the chest, as it was, block arms went into the chest or came off the shoulders
local function down(h, pitch, lean, by, left)
	local gun = CF(JR) * CFrame.Angles(rad(-pitch), 0, 0) * CF(-JR) * h.gun + (by or ZERO)
	local arm = gun * h.hr - h.er -- the fist goes a bit past the grip, else the other end of the block stands out over the shoulder
	return { gun = gun, hr = h.hr + gun:VectorToObjectSpace(arm.Unit * clamp(1.62 - arm.Magnitude, 0, 0.42)), hl = h.hl + (left or ZERO), er = h.er, el = h.el, lean = rad(lean) }
end
local LOW = down(AIM, 47, 3, V3(0.20, -0.18, -0.17), V3(-0.12, 0, 0.34)) -- the arms hang a little longer, the left hand at the magazine
local PORT = down(AIM, 34, 24, V3(0, 0, 0.06)) -- running: muzzle at the ground in front of him
local CARRY = down(AIM, 26, 26) -- walking bent low
local KNEEL = hold(V3(0.84, 0.65, -0.92), CFrame.identity, GR, GL, JR, JL, 0) -- aiming from the knee, a little higher: over the edge
local HIDE = down(AIM, -52, 10, V3(0.04, -0.20, 0.16)) -- behind cover: muzzle up, close to him
local WORKLOW = { gun = CF(0.804, -0.013, -1.266) * deg(18, 86, 0), hr = V3(-0.362, -0.537, 0.249), hl = WORK.hl, er = WORK.er, el = WORK.el, lean = 0 } -- reloading behind cover: the barrel lower, under the edge
local HALF -- stock in the shoulder, muzzle at the ground in front of him, eyes over the sights
do
	local butt = AIM.gun * V3(0, 0.1, 1.25)
	HALF = { gun = CF(butt + V3(0, -0.17, -0.20)) * CFrame.Angles(rad(-20), 0, 0) * CF(-butt) * AIM.gun, hr = GR, hl = GL, er = JR, el = JL, lean = 0 }
	for _, h in ipairs({ AIM, KNEEL, HALF, LOW, PORT, CARRY, HIDE }) do
		h.hr += V3(0, -0.08, 0) -- the arm lies under the stock, not in it. The rifle stays where it is
	end
end
-- hit in the chest the barrel drops at once and he brings it back: never a still picture (seconds since the hit, how much of it)
local HANG = path({ { 0, 0 }, { 0.035, 0.42 }, { 0.10, 1, "rest" }, { 0.20, 0.76 }, { 0.30, 0.47 }, { 0.40, 0.27 }, { 0.50, 0.13 }, { 0.65, 0.04 }, { 0.85, 0, "rest" } })
local NECK, HEAD, BREAST, BREAST_ = CF(0, 1, 0), CF(0, 0.5, 0), CF(0, 0.55, 0), CF(0, -0.55, 0)
local SHOULDER, SHOULDER_ = CF(1.5, 0.52, 0), CF(-1.5, -0.52, 0)
local SINK, LETGO, MUZZLE = V3(0.05, -0.30, 0.10), V3(-0.42, -0.50, 0.32), V3(-0.021, 0.232, -2.845)
local function mix(a, b, k)
	if k <= 0.001 then
		return a
	elseif k >= 0.999 then
		return b
	end
	return { gun = a.gun:Lerp(b.gun, k), hr = a.hr:Lerp(b.hr, k), hl = a.hl:Lerp(b.hl, k), er = a.er:Lerp(b.er, k), el = a.el:Lerp(b.el, k), lean = mixn(a.lean, b.lean, k) }
end
local arm = Moves.arm
-- Other guns, the same man. In every hold the gun lies in both hands, nobody carries it in one.
-- left, right = how far the arms take it, aslant onward aside = how far he stands beside the line to the target, cheek = how much the head lies on the gun, jump and back = what a shot does to it, tip = end of the barrel, stock = what must not go through his arm
local function low(pitch, yaw, roll, hand, hl, lean) -- a short gun, held low in front of him
	return hold(hand, deg(pitch, yaw, roll), V3(0.10, -0.25, 0.16), hl, JR, JL, lean)
end
-- Pistol: ONE hand, like his own (user, 2026-12-30). The arm goes straight out from the shoulder, the grip stands in the end of the fist, the slide lies free on top of it, the barrel goes on where the arm ends.
local PG = V3(0, -0.36, -0.27) -- end of the right hand, seen from the middle of the grip
local PL = V3(-0.30, -0.46, 0.06) -- the left hand only comes for a new magazine
local function one(x, y, z, lean, up) -- up = barrel higher than the arm, degrees
	local hand = V3(x, y, z)
	return hold(hand, CFrame.lookAt(ZERO, hand - JR) * CFrame.Angles(rad(up or 0), 0, 0), PG, PL, JR, JL, lean or 0)
end
local UG, UL = V3(0.10, -0.34, 0.20), V3(-0.12, -0.38, -0.46) -- Uzi: at the grip, under the front of the body. The thick hands stay low, or nobody sees the gun from the front
local UZI = hold(V3(0.66, 0.50, -0.92), CFrame.identity, UG, UL, JR, JL, 0)
local KITS = {
	rifle = { LOW = LOW, HALF = HALF, PORT = PORT, AIM = AIM, CARRY = CARRY, KNEEL = KNEEL, HIDE = HIDE, WORK = WORK, WORKLOW = WORKLOW, tip = MUZZLE, left = LEFT, right = RIGHT, aslant = ASLANT, onward = ONWARD, aside = ASIDE, cheek = 1, jump = 0.055, back = 0.10,
		stock = { { 0.38, -0.55 }, { 0.38, -0.20 }, { 0.38, 0.10 }, { 0.26, 0.45 }, { 0.26, 0.75 }, { 0.26, 1.05 }, { 0.26, 1.24 } } }, -- middle line (y, z)
	pistol = {
		one = true,
		LOW = one(1.56, -0.96, -0.50, 2), -- hangs at his side, a little in front, muzzle at the ground
		HALF = one(1.47, -0.36, -1.30),
		PORT = one(1.56, -0.62, -1.02, 24),
		AIM = hold(V3(1.42, 0.60, -1.55), CFrame.identity, PG, PL, JR, JL, 0),
		CARRY = one(1.56, -0.60, -1.06, 26),
		KNEEL = hold(V3(1.42, 0.72, -1.53), CFrame.identity, PG, PL, JR, JL, 0),
		HIDE = one(1.40, 0.10, -1.34, 10, 48), -- behind cover: muzzle up
		WORK = hold(V3(0.52, 0.16, -1.06), deg(24, 24, 14), PG, PL, JR, JL, 0),
		WORKLOW = hold(V3(0.52, 0.04, -1.04), deg(20, 24, 14), PG, PL, JR, JL, 0),
		STRIKE = hold(V3(1.18, 1.22, -0.72), deg(52, 6, 0), PG, PL, JR, JL, 0), -- up beside his ear
		tip = Moves.GUNS.USP.tip, left = rad(50), right = rad(62), aslant = rad(-10), onward = rad(-6), aside = rad(-6), cheek = 0, jump = 0.16, back = 0.12, scenes = { "breath", "listen", "shoulder", "sights", "under" },
	},
	uzi = {
		LOW = down(UZI, 42, 3, V3(0.38, -0.24, -0.22), V3(-0.26, 0, 0.26)),
		HALF = hold(V3(0.66, 0.20, -0.86), deg(-20, 2, 0), UG, UL, JR, JL, 0),
		PORT = down(UZI, 30, 24, V3(0.26, -0.14, -0.16), V3(-0.18, 0, 0.18)),
		AIM = UZI,
		CARRY = down(UZI, 24, 26, V3(0.26, -0.12, -0.16), V3(-0.18, 0, 0.18)),
		KNEEL = hold(V3(0.66, 0.62, -0.92), CFrame.identity, UG, UL, JR, JL, 0),
		HIDE = down(UZI, -48, 10),
		WORK = hold(V3(0.64, 0.02, -0.98), deg(22, 34, 12), UG, UL, JR, JL, 0),
		WORKLOW = hold(V3(0.64, -0.06, -0.98), deg(18, 34, 12), UG, UL, JR, JL, 0),
		STRIKE = hold(V3(1.18, 1.18, -0.70), deg(52, 6, 0), UG, UL, JR, JL, 0),
		tip = Moves.GUNS.UZI.tip, left = rad(50), right = rad(28), aslant = rad(14), onward = rad(10), aside = rad(15), cheek = 0.45, jump = 0.05, back = 0.07, scenes = { "breath", "listen", "shoulder", "sights", "under" },
	},
}
KITS.shotgun = table.clone(KITS.rifle) -- as long as the rifle, and his left hand finds the fore-end where it finds the wood of the AK
KITS.shotgun.tip, KITS.shotgun.jump, KITS.shotgun.back, KITS.shotgun.pump, KITS.shotgun.scenes = Moves.GUNS.R870.tip, 0.16, 0.22, true, { "breath", "listen", "regrip", "shoulder", "sights", "under" }
KITS.shotgun.WORK = { gun = CF(0.80, -0.12, -1.20) * deg(20, 80, 0), hr = WORK.hr, hl = WORK.hl, er = WORK.er, el = WORK.el, lean = 0 } -- across the belly, the port under it
KITS.shotgun.WORKLOW = { gun = CF(0.80, -0.06, -1.24) * deg(12, 82, 0), hr = WORKLOW.hr, hl = WORKLOW.hl, er = WORKLOW.er, el = WORKLOW.el, lean = 0 }
for _, n in { "LOW", "HALF", "PORT", "AIM", "CARRY", "KNEEL", "HIDE" } do
	KITS.pistol[n].one = true
end
Life.KITS = KITS
-- Gun down the rifle lies in front of the right arm, in the shoulder it lies on top of it. Straight from one to the other the stock went through the arm. So on the way the elbow swings out and back, like on a real man who shoulders a rifle
local ROUND, ELBOW = V3(0.34, -0.68, 0.09), V3(0.79, -0.31, 1.16) -- half way: hand (gun space), back of the arm (chest space)

-- ===== what he feels =====
-- half = gun in the shoulder, muzzle down, sharp = 1: eyes and chest are on the target, fight = how much his boots stand like in a fight, air = breaths a second, deep = how deep
local MOOD = {
	calm = { half = 0, sharp = 0, fight = 0, air = 0.27, deep = 1.9 },
	suspicious = { half = 1, sharp = 0, fight = 0.6, air = 0.17, deep = 0.3 },
	search = { half = 1, sharp = 0, fight = 0.5, air = 0.27, deep = 0.7 },
	alert = { half = 0, sharp = 1, fight = 1, air = 0.36, deep = 0.6 },
	combat = { half = 0, sharp = 1, fight = 1, air = 0.44, deep = 0.8 },
}

-- ===== real people =====
-- Recorded walkers, runners and men who stand guard (motion capture database of Carnegie Mellon University, free to use, also in a game that is sold). In the game are only these small curves.
-- One stride = two steps, 0 = the right heel lands. Belt up, back, chest leans back: they swing twice a stride (cos, sin, and once more twice as fast). Belt right, chest turns left, right side up: once (and three times as fast).
-- Thousandths of studs and radians, already cut to what is left of it in a man with a rifle in both hands
local GAIT = {
	calm1 = { -23, -33, 6, -4, 16, -20, 6, 1, -4, -2, -2, 2, -11, 14, -9, -4, 27, 25, 13, -7, -2, -31, 3, -5 }, -- 39_xx, 34 strides, 3.4 studs/s
	calm2 = { -23, -10, 3, -5, 27, -13, 4, 3, -20, 3, -3, 0, -24, 27, -7, -3, 37, 37, 3, -2, -17, 11, -2, -2 }, -- 35_xx, 58 strides, 2.6
	calm3 = { -31, -6, 3, -7, 25, -12, 3, 3, -21, 3, -2, 0, -28, 28, -5, -3, 38, 43, 2, -2, -21, 14, -1, -2 }, -- 16_xx, 18 strides, 2.6
	stalk = { 2, -17, 5, -1, 29, -11, 2, 4, -6, -1, 0, -1, -28, 20, 1, -2, -4, 36, 4, 0, -11, -4, 1, 0 }, -- 132_15, knees bent, 22 strides, 1.9
	retreat = { -5, -16, 1, -2, -21, 15, -3, 0, 10, -6, 1, 0, 0, 30, -2, 4, 1, 3, 1, 0, 3, -6, 0, 0 }, -- 143_39 141_31, backwards, 21 strides, 2.1
	sneak = { -7, -5, 6, -6, 16, 2, 0, 1, 5, -1, 0, 1, -26, 18, -2, 0, 21, 60, 0, 2, -4, -7, 0, -1 }, -- 136_09 136_10, 16 strides, 1.9
	sneakBack = { 5, -1, -4, -7, -14, 11, -3, -2, 0, 1, 1, 2, -6, 23, -3, 0, -1, 3, 0, -1, 6, -2, -1, 0 }, -- 136_11 136_12, 15 strides, 1.6
	run1 = { 34, -8, -5, -2, -27, -9, 6, 4, 16, -4, -2, -2, -19, 3, -7, -13, -40, -26, 1, 6, -6, 5, -3, -7 }, -- 127_06 to 08, bent low, 4 strides, 9.0
	run2 = { 47, -28, -1, 2, -22, -8, 7, 2, 15, 2, -5, -1, -2, 5, -6, -10, -52, -14, 4, 2, 7, -2, -3, -4 }, -- 35_17 to 26, 9 strides, 7.2
}
-- What the numbers do not say, by the way he goes: low = belt lower than on straight legs (studs), lean = chest forward, wide = boots beside the middle, back = the middle of the time a boot stands lies that far behind the belt,
-- lift = how high it is taken, beat = steps a second at 1 stud/s (grows with the root of the speed), long = so far he goes at most while a boot stands
local WAY = { -- low, lean, wide, back, lift, beat, long
	calm = { 0.14, rad(4), 0.42, 0.06, 0.12, 1.06, 1.75 },
	stalk = { 0.26, rad(8), 0.48, 0.02, 0.09, 1.34, 1.80 },
	retreat = { 0.26, rad(9), 0.52, -0.05, 0.10, 1.42, 1.80 },
	sneak = { 0.70, rad(26), 0.46, -0.12, 0.10, 1.34, 1.65 },
	sneakBack = { 0.70, rad(24), 0.46, -0.12, 0.10, 1.34, 1.55 },
	run = { 0.32, rad(24), 0.38, 0.27, 0.20, 0.93, 2.0 },
}
local SIDE = { 1.72, 1.10 } -- sideways: beat and long
local MOST = 1.7 -- strides a second with the gun up or bent low: quicker the boots patter like those of a toy. Faster than that he takes longer steps
local ORDER = { WAY.calm, WAY.stalk, WAY.retreat, WAY.run, WAY.sneak, WAY.sneakBack }
local function cast(a, b, k, big) -- one man out of two, big = his waves a little bigger or smaller
	local o = {}
	for i = 1, 24 do
		o[i] = mixn(a[i], b[i], k) * big
	end
	return o
end
local function wave(o, g, w, a) -- adds w times the curves of g at the angle a of the stride
	local c, s = cos(a), sin(a)
	local c2, s2 = c * c - s * s, 2 * s * c
	local c3, s3, c4, s4 = c2 * c - s2 * s, s2 * c + c2 * s, c2 * c2 - s2 * s2, 2 * s2 * c2
	w /= 1000
	for i = 0, 2 do
		local n, m = i * 4, i * 4 + 12
		o[i + 1] += w * (g[n + 1] * c2 + g[n + 2] * s2 + g[n + 3] * c4 + g[n + 4] * s4)
		o[i + 4] += w * (g[m + 1] * c + g[m + 2] * s + g[m + 3] * c3 + g[m + 4] * s3)
	end
end
local function even(t, k) -- keys at equal distances from 0 to 1
	local o = {}
	for i, v in ipairs(t) do
		o[i] = { (i - 1) / (#t - 1), k and v * k or v }
	end
	return path(o)
end
-- How a boot flies: its way over the ground and its height. Walking it is lifted flat and set down flat. Running it follows the thigh of the real man, not his ankle: he has no knee, and a leg that points back to the ankle looks torn out of the hip
local FLY, HIGH = even({ 0, 0.05, 0.12, 0.205, 0.30, 0.405, 0.515, 0.625, 0.73, 0.83, 0.92, 0.98, 1 }), even({ 0, 0.333, 0.633, 0.9, 0.967, 0.967, 0.9, 0.753, 0.593, 0.42, 0.26, 0.12, 0 })
local FLY_RUN, HIGH_RUN = even({ 0, 0.064, 0.167, 0.263, 0.352, 0.448, 0.549, 0.645, 0.744, 0.846, 0.946, 0.985, 1 }), even({ 0, 0.3, 0.583, 0.85, 0.95, 0.96, 0.88, 0.707, 0.527, 0.34, 0.193, 0.08, 0 })
local FLY_STAND = even({ 0, 0.02, 0.07, 0.15, 0.26, 0.385, 0.51, 0.635, 0.75, 0.855, 0.935, 0.985, 1 }) -- one step on the spot
-- How a real head turns to something: quick at first, then it creeps the last bit. The eyes dip on the way, the chest comes a little later and not all the way. time = seconds, turn = degrees he really turned
local LOOKS = {
	slow = {
		{ time = 1.40, turn = 101, head = {0, 0, 8, 30, 52, 67, 77, 83, 89, 96, 99, 100, 100}, chest = {0, 0, 0, 3, 6, 9, 12, 13, 15, 16, 17, 17, 18}, dip = {0, -2, -6, -8, -7, -6, -4, -3, -1, 1, 1, 0, 0} }, -- guard_scan
		{ time = 1.50, turn = 67, head = {0, 1, 2, 6, 20, 45, 69, 79, 88, 93, 98, 100, 100}, chest = {0, -1, 1, 2, 4, 5, 8, 10, 11, 13, 12, 14, 15}, dip = {0, 0, 0, -1, -1, -2, -5, -6, -5, -3, -2, -1, 0} }, -- guard_scan
		{ time = 1.30, turn = 48, head = {0, 6, 21, 38, 48, 55, 62, 69, 77, 85, 92, 98, 100}, chest = {0, 1, 4, 6, 8, 9, 9, 9, 8, 8, 8, 7, 7}, dip = {0, 0, -1, -2, -2, -2, -1, -1, 0, 0, 0, 0, 0} }, -- guard_heavy
		{ time = 2.40, turn = 58, head = {0, 2, 9, 18, 31, 43, 56, 67, 76, 86, 94, 100, 100}, chest = {0, 2, 8, 18, 30, 42, 55, 66, 75, 85, 93, 98, 99}, dip = {0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0} }, -- guard_heavy
		{ time = 1.15, turn = 39, head = {0, 4, 11, 23, 36, 50, 63, 76, 88, 95, 98, 99, 100}, chest = {0, 2, 4, 6, 9, 12, 15, 19, 22, 23, 23, 22, 20}, dip = {0, 1, 1, 1, -1, -2, -2, -2, -1, -1, 0, 0, 0} }, -- guard_ready
	},
	quick = {
		{ time = 0.75, turn = 122, head = {0, 2, 7, 18, 34, 54, 72, 85, 93, 97, 98, 99, 100}, chest = {0, 1, 2, 2, 4, 6, 7, 9, 11, 12, 13, 14, 14}, dip = {0, 0, -2, -4, -5, -6, -5, -2, 0, 1, 1, 0, 0} }, -- look_both
		{ time = 0.75, turn = 125, head = {0, 1, 4, 16, 35, 56, 74, 87, 94, 97, 98, 99, 100}, chest = {0, 1, 2, 3, 4, 6, 8, 10, 12, 14, 15, 16, 17}, dip = {0, 0, -1, -3, -7, -8, -7, -4, -1, -1, 0, 0, 0} }, -- look_both2
		{ time = 0.80, turn = 74, head = {0, 5, 12, 24, 46, 71, 89, 96, 99, 100, 100, 100, 100}, chest = {0, 1, 3, 6, 10, 14, 18, 20, 22, 24, 25, 25, 24}, dip = {0, 0, 0, 0, -1, -1, -1, -1, -1, -1, 0, 0, 0} }, -- look_around
	},
}
for _, list in pairs(LOOKS) do
	for _, l in ipairs(list) do
		local k, share = {}, l.chest[13] / 100
		for i = 1, 13 do
			k[i] = V3(l.head[i] / 100, l.chest[i] / 100 / share, l.dip[i] * RAD)
		end
		l.way, l.share, l.turn = even(k), share, l.turn * RAD
	end
end
-- How real people start and stop: chest (degrees, + = back) and belt (studs). A game is faster than a body: the first part is squeezed.
-- start: he leans into it, then the boot goes. sprint: he throws himself forward, low on the first push. stop: hardly anything. halt: chest back, sits into his legs, is carried over them and comes up again
local LEAP = {
	start = { len = 1.2, lean = path({ { 0, 0 }, { 0.07, -2.2 }, { 0.16, -4.8 }, { 0.28, -5.2 }, { 0.50, -3.2 }, { 0.80, -1.6 }, { 1.2, 0 } }), belt = path({ { 0, 0 }, { 0.12, -0.03 }, { 0.26, -0.05 }, { 0.50, -0.02 }, { 0.90, 0 } }) },
	sprint = { len = 1.2, lean = path({ { 0, 0 }, { 0.06, -5 }, { 0.13, -11 }, { 0.22, -14 }, { 0.36, -13 }, { 0.58, -8.5 }, { 0.85, -3.5 }, { 1.2, 0 } }), belt = path({ { 0, 0 }, { 0.08, -0.07 }, { 0.20, -0.21 }, { 0.34, -0.24 }, { 0.55, -0.14 }, { 0.80, -0.05 }, { 1.15, 0 } }) },
	stop = { len = 1.2, lean = path({ { 0, 0 }, { 0.12, 1.4 }, { 0.28, 3.0 }, { 0.48, 2.2 }, { 0.75, -0.8 }, { 1.2, 0 } }), belt = path({ { 0, 0 }, { 0.15, -0.03 }, { 0.32, -0.05 }, { 0.65, 0.01 }, { 1.0, 0 } }) },
	halt = { len = 1.3, lean = path({ { 0, 0 }, { 0.07, 6 }, { 0.15, 14 }, { 0.25, 15 }, { 0.40, 6 }, { 0.58, -7 }, { 0.76, -8 }, { 1.0, -2 }, { 1.3, 0 } }), belt = path({ { 0, 0 }, { 0.08, -0.10 }, { 0.20, -0.28 }, { 0.36, -0.34 }, { 0.60, -0.22 }, { 0.90, -0.06 }, { 1.3, 0 } }) },
}
-- a noise: he does not move at all, then an ear goes to it, then the other one (seconds since he heard it; degrees: up, left, right side up)
local LISTEN = {
	head = path({ { 0, ZERO }, { 0.9, ZERO, "rest" }, { 1.5, V3(-3, 9, 9) }, { 2.6, V3(-3, 10, 10), "rest" }, { 3.3, V3(-1, -9, -4) }, { 4.6, V3(-2, -11, -5), "rest" }, { 5.4, ZERO, "rest" } }),
	chest = path({ { 0, ZERO }, { 0.5, V3(-2, 0, 0) }, { 1.3, V3(-6, 3, 1) }, { 2.6, V3(-7, 4, 1), "rest" }, { 3.4, V3(-6, -2, 0) }, { 4.6, V3(-6, -3, 0), "rest" }, { 5.6, V3(-3, 0, 0), "rest" } }),
}

-- ===== small things a man with a rifle does while he waits =====
-- keys = seconds, value. head and chest = degrees (up, left, right side up), hips = studs (sideways, up, back), gunP / gunR = the gun moves (studs) and turns (degrees) in the hands,
-- work = gun lifted across the chest to look at it, up = gun in the shoulder, left / right = places of the hands on the gun, pull = right elbow goes back, shrug = shoulders up, mirror = to any side,
-- walk = also while he walks, eyes = he goes on watching the street meanwhile, still = he holds his breath
local KNOB, PULL, HW = Moves.BOLT, Moves.PULL, WORK.hr
local MAGH = Moves.MAG + V3(-0.02, -0.42, -0.07)
local SCENE = {
	-- thumb on the safety: tilts the gun, looks, click, looks up again
	safety = { len = 3.0, walk = true,
		head = { { 0, ZERO }, { 0.35, V3(-11, 9, 0) }, { 0.80, V3(-27, 16, 4), "rest" }, { 1.75, V3(-28, 16, 4), "rest" }, { 2.30, V3(-1, 0, 0) }, { 3.0, ZERO, "rest" } },
		chest = { { 0, ZERO }, { 0.80, V3(-4, 0, -2), "rest" }, { 1.75, V3(-4, 0, -2), "rest" }, { 2.7, ZERO, "rest" } },
		gunR = { { 0, ZERO }, { 0.45, V3(8, 2, 20) }, { 0.90, V3(14, 5, 30), "rest" }, { 1.24, V3(14, 5, 30), "rest" }, { 1.29, V3(8, 3, 23), "hit" }, { 1.46, V3(14, 5, 30) }, { 1.75, V3(14, 5, 29), "rest" }, { 2.35, V3(-3, 0, -2) }, { 2.75, ZERO, "rest" } },
		gunP = { { 0, ZERO }, { 0.90, V3(0.06, 0.27, 0.02), "rest" }, { 1.75, V3(0.06, 0.27, 0.02), "rest" }, { 2.35, V3(0, -0.05, 0) }, { 2.75, ZERO, "rest" } },
		right = { { 0, HR }, { 0.90, HR, "rest" }, { 1.14, HR + V3(0.06, 0.07, -0.12) }, { 1.29, HR + V3(0.04, -0.01, -0.07), "hit" }, { 1.65, HR, "rest" } } },
	-- the wood gets slippery: the left hand opens and takes it new. He does not look at it
	regrip = { len = 2.4, walk = true, eyes = true,
		left = { { 0, HL }, { 0.30, HL, "rest" }, { 0.55, HL + V3(-0.24, -0.20, 0.20) }, { 0.90, HL + V3(-0.01, 0, -0.16), "hit" }, { 1.35, HL + V3(0, 0, -0.15), "rest" }, { 2.3, HL, "rest" } },
		gunR = { { 0, ZERO }, { 0.25, V3(-3, 0, 0) }, { 0.62, V3(9, 0, 5) }, { 0.90, V3(7, 0, 4) }, { 1.12, V3(-5, 0, -3), "hit" }, { 1.35, V3(2, 0, 1) }, { 1.65, ZERO, "rest" } },
		gunP = { { 0, ZERO }, { 0.22, V3(0, -0.05, 0) }, { 0.66, V3(0, 0.26, -0.04) }, { 0.88, V3(0, 0.23, -0.04) }, { 1.14, V3(0, -0.09, 0), "hit" }, { 1.36, V3(0, 0.03, 0) }, { 1.65, ZERO, "rest" } },
		shrug = { { 0, 0 }, { 0.66, 0.10 }, { 1.14, -0.06, "hit" }, { 1.8, 0, "rest" } } },
	-- was there something behind him? Slowly over the shoulder, stays there, slowly back
	shoulder = { len = 5.4, mirror = true, -- the whole man goes with it, two small steps
		body = { { 0, 0 }, { 0.55, 0 }, { 1.25, 40, "rest" }, { 3.1, 40, "rest" }, { 3.9, 0, "rest" } },
		head = { { 0, ZERO }, { 0.16, V3(-2, 5, 0) }, { 0.72, V3(-7, 62, -4) }, { 1.35, V3(-2, 98, -6) }, { 1.75, V3(-1, 104, -7), "rest" }, { 2.95, V3(-1, 101, -6), "rest" }, { 3.5, V3(-7, 50, -2) }, { 4.3, V3(-1, 5, 0) }, { 5.0, ZERO, "rest" } } },
	-- a sound far away: nothing moves any more, only an ear goes to it
	listen = { len = 4.6, mirror = true, still = true,
		head = { { 0, ZERO }, { 0.42, V3(-3, 26, 12), "rest" }, { 0.95, V3(-4, 30, 15), "rest" }, { 2.75, V3(-4, 31, 15), "rest" }, { 3.45, V3(-2, -13, -8), "rest" }, { 4.0, V3(-2, -13, -8), "rest" }, { 4.6, ZERO, "rest" } },
		gunR = { { 0, ZERO }, { 0.30, ZERO }, { 0.85, V3(16, 0, 0), "rest" }, { 2.9, V3(15, 0, 0), "rest" }, { 4.3, ZERO, "rest" } },
		gunP = { { 0, ZERO }, { 0.30, ZERO }, { 0.85, V3(0, 0.10, -0.02), "rest" }, { 2.9, V3(0, 0.10, -0.02), "rest" }, { 4.3, ZERO, "rest" } },
		chest = { { 0, ZERO }, { 0.9, V3(-6, 0, 3), "rest" }, { 2.8, V3(-6, 0, 3), "rest" }, { 4.4, ZERO, "rest" } } },
	-- is the magazine really in? One push from below
	magazine = { len = 2.8,
		work = { { 0, 0 }, { 0.60, 1, "rest" }, { 1.45, 1, "rest" }, { 2.4, 0, "rest" } },
		head = { { 0, ZERO }, { 0.35, V3(-12, 8, 0) }, { 0.75, V3(-20, 13, 3), "rest" }, { 1.25, V3(-19, 12, 2) }, { 1.70, V3(1, -2, 0) }, { 2.5, ZERO, "rest" } },
		left = { { 0, HL }, { 0.28, HL, "rest" }, { 0.66, MAGH + V3(-0.05, -0.36, 0.03) }, { 0.82, MAGH, "hit" }, { 1.12, MAGH, "rest" }, { 1.32, MAGH + V3(-0.18, -0.16, -0.20) }, { 1.75, HL, "hit" } },
		gunP = { { 0, ZERO }, { 0.80, ZERO }, { 0.87, V3(0, 0.13, 0.03), "hit" }, { 1.10, V3(0, -0.02, 0) }, { 1.3, ZERO }, { 2.5, ZERO } },
		gunR = { { 0, ZERO }, { 0.80, ZERO }, { 0.87, V3(9, 0, 2), "hit" }, { 1.0, V3(-2, 0, 0) }, { 1.2, ZERO }, { 2.5, ZERO } } },
	-- pulls the bolt back a finger wide and looks if there is a round in the chamber
	chamber = { len = 3.7,
		work = { { 0, 0 }, { 0.60, 1, "rest" }, { 2.60, 1, "rest" }, { 3.45, 0, "rest" } },
		head = { { 0, ZERO }, { 0.38, V3(-12, 6, 0) }, { 0.80, V3(-23, 13, 4), "rest" }, { 1.35, V3(-27, 12, 6) }, { 1.95, V3(-26, 13, 6) }, { 2.45, V3(-12, 7, 0) }, { 2.80, V3(1, -2, 0) }, { 3.5, ZERO, "rest" } },
		chest = { { 0, ZERO }, { 0.6, V3(-3, 0, 0) }, { 1.1, V3(-3, 0, 0) }, { 1.35, V3(-2, -5, 0) }, { 1.95, V3(-3, -4, 0) }, { 2.1, V3(-1, 1, 0) }, { 2.5, ZERO }, { 3.5, ZERO } },
		gunR = { { 0, ZERO }, { 1.06, ZERO }, { 1.16, V3(-2, 0, 2) }, { 1.36, V3(-4, 2, 6) }, { 1.95, V3(-4, 2, 5) }, { 2.03, V3(4, -1, -2), "hit" }, { 2.2, V3(-1, 0, 0) }, { 2.4, ZERO }, { 3.5, ZERO } },
		right = { { 0, HR }, { 0.60, HW, "rest" }, { 0.72, HW, "rest" }, { 0.90, Moves.OVER }, { 1.06, KNOB, "hit" }, { 1.16, KNOB, "rest" }, { 1.36, KNOB + V3(0, 0.02, 0.24), "hit" }, { 1.95, KNOB + V3(0, 0.02, 0.22), "rest" }, { 2.02, KNOB + V3(-0.06, 0.03, 0.04) }, { 2.16, Moves.BACK }, { 2.40, HW, "rest" }, { 2.60, HW, "rest" }, { 3.45, HR, "rest" } },
		pull = { { 0, 0 }, { 0.72, 0 }, { 1.06, 1, "rest" }, { 1.98, 1, "rest" }, { 2.40, 0, "rest" } } },
	-- it is a long night: breathes in, lets it all out, the head sinks, then the eyes are back
	breath = { len = 4.2, walk = true,
		shrug = { { 0, 0 }, { 1.15, 0.17, "rest" }, { 1.45, 0.16 }, { 2.40, -0.09 }, { 3.9, 0, "rest" } },
		chest = { { 0, ZERO }, { 1.15, V3(5, 0, 0), "rest" }, { 2.45, V3(-7, 0, 0) }, { 3.9, ZERO, "rest" } },
		head = { { 0, ZERO }, { 1.2, V3(9, 0, 0) }, { 2.35, V3(-21, 2, 0) }, { 2.95, V3(-23, 2, 0), "rest" }, { 4.1, ZERO, "rest" } },
		gunP = { { 0, ZERO }, { 1.2, V3(0, 0.12, 0) }, { 2.5, V3(0, -0.11, 0) }, { 3.9, ZERO, "rest" } } },
	-- looks at the ground in front of him, then up again from under the brow, very slowly
	under = { len = 5.2,
		head = { { 0, ZERO }, { 0.95, V3(-30, 9, 3), "rest" }, { 2.20, V3(-32, 10, 3), "rest" }, { 3.70, V3(-10, 1, 0) }, { 5.1, ZERO, "rest" } },
		gunP = { { 0, ZERO }, { 1.2, V3(0, -0.10, 0) }, { 2.4, V3(0, -0.10, 0) }, { 4.4, ZERO, "rest" } },
		chest = { { 0, ZERO }, { 1.1, V3(-7, 0, 2) }, { 2.3, V3(-7, 0, 2) }, { 4.6, ZERO, "rest" } } },
	-- lifts the rifle and looks over it into a dark corner, then into another one
	sights = { len = 4.7, mirror = true,
		up = { { 0, 0 }, { 0.62, 0.94, "rest" }, { 2.95, 0.94, "rest" }, { 4.0, 0, "rest" } },
		aim = { { 0, 0 }, { 0.30, 3 }, { 0.75, 18 }, { 1.55, 20, "rest" }, { 2.40, -14 }, { 3.0, -15, "rest" }, { 3.9, 0, "rest" } },
		head = { { 0, ZERO }, { 0.30, V3(-3, 14, 0) }, { 0.60, V3(-1, 21, -4) }, { 1.45, V3(-1, 21, -5), "rest" }, { 2.15, V3(-1, -14, -5) }, { 2.9, V3(-1, -16, -5), "rest" }, { 3.6, V3(-3, -2, 0) }, { 4.5, ZERO, "rest" } },
		chest = { { 0, ZERO }, { 0.5, V3(-4, 0, 0), "rest" }, { 3.0, V3(-4, 0, 0), "rest" }, { 4.2, ZERO, "rest" } },
		hips = { { 0, ZERO }, { 0.6, V3(0, -0.07, 0), "rest" }, { 3.0, V3(0, -0.07, 0), "rest" }, { 4.2, ZERO, "rest" } } },
}
local NAMES = {}
for name, sc in pairs(SCENE) do
	table.insert(NAMES, name)
	for k, v in pairs(sc) do
		if type(v) == "table" then
			sc[k] = path(v)
		end
	end
end
table.sort(NAMES) -- pairs has no fixed order, the same seed must give the same man
Life.SCENES = NAMES

-- ===== a new man =====
function Life:dice(a, b) -- his own luck, so that no two move alike
	self.luck = self.luck * 48271 % 2147483647
	return a + (b - a) * (self.luck / 2147483647)
end
local function boot(side)
	-- x, z, yaw = where it stands. air = it swings: from (sx, sz, syaw) to (gx, gz, gyaw), s = how far on the way 0..1, left = seconds until it lands. p = its place in his cycle: 0 = heel lands, above duty = in the air.
	-- up = height of the sole, lift = how high it is taken, spot = he stands, it may go around him. ox, oz, oyaw = nobody stands twice the same
	return { side = side, x = 0, z = 0, yaw = 0, air = false, s = 0, left = 0, up = 0, lift = 0.12, p = 0, sx = 0, sz = 0, syaw = 0, gx = 0, gz = 0, gyaw = 0, fresh = false, walks = false, spot = false, turn = nil, first = false, ox = 0, oz = 0, oyaw = 0, toe = 0 }
end
function Life.new(seed, kit)
	local self = setmetatable({ kit = KITS[kit] or KITS.rifle, R = Moves.RELOADS[kit] or Moves.RELOADS.rifle, luck = floor(abs(tonumber(seed) or 1) * 7919) % 2147483645 + 1 }, Life)
	for _ = 1, 4 do
		self:dice(0, 1)
	end
	self.fresh, self.t = true, self:dice(0, 60)
	-- what makes him himself: rhythm, how far he turns his toes out, how he breathes, how he holds his head, how he leans and carries the gun
	self.pace, self.toe, self.lung = self:dice(0.96, 1.05), self:dice(0.05, 0.09), self:dice(0.9, 1.12)
	self.chin, self.tiltHead, self.stoop, self.carry = self:dice(-0.10, -0.05), self:dice(-0.045, 0.03), self:dice(-0.012, 0.022), self:dice(-0.05, 0.05)
	local men = { GAIT.calm1, GAIT.calm2, GAIT.calm3 }
	local i = floor(self:dice(1, 3.999))
	local stride, dash = cast(men[i], men[i % 3 + 1], self:dice(0, 0.4), self:dice(0.9, 1.08)), cast(GAIT.run1, GAIT.run2, self:dice(0, 0.35), 1)
	self.gaits = { stride, GAIT.stalk, GAIT.retreat, dash, GAIT.sneak, GAIT.sneakBack } -- as in ORDER
	self.b = { k = table.create(6, 0), W = table.create(7, 0), w = table.create(6, 0) } -- everything the parts of one step tell each other
	-- mood
	self.state, self.since, self.puff, self.hot = "calm", 9, 0, 0 -- puff = out of breath, hot = in the middle of a long burst
	self.air, self.airRate, self.deep, self.hold = self:dice(0, 6), 0.21, 1, 0
	self.half, self.raise, self.port, self.stance, self.sharp, self.backK = glide(0), glide(0), num(), num(), num(), num()
	self.twist, self.tilt, self.blade = num(), num(), 0 -- blade = where he faces with the gun up
	self.rt, self.rw = nil, 0 -- reload: seconds, how much of it
	-- low = 1 down, knee = 1 on the knee, 0 walking bent, hide = 1 under the edge, 0 shooting over it, edge = looks over it for a moment
	self.down, self.low, self.knee, self.hide, self.edge, self.edgeAt, self.crouchWas, self.aimWas = false, glide(0), glide(1), glide(1), glide(0), 2, nil, nil
	-- speed: u = smoothed for planning steps, w = far behind (the difference is how hard he speeds up or brakes), lv = a frame ago
	self.ux, self.uz, self.wx, self.wz, self.lvx, self.lvz = 0, 0, 0, 0, 0, 0
	-- steps: ph = place in the cycle, amp = how much of the walk is in the body, rest = seconds since he stopped, plan = the steps down to the knee or up again
	self.r, self.l = boot(1), boot(-1)
	self.at, self.ran = nil, 9 -- where the root part was, seconds since he ran
	self.beatNow, self.aside, self.asideTo = 1, 0, 0 -- aside = 1: he goes sideways
	self.go, self.ph, self.amp, self.rest, self.hurry, self.wait, self.duck, self.back, self.plan, self.planT, self.kneels = false, 0, num(), 9, 1, 0, 0, false, nil, 0, false
	self.press, self.lift, self.kneeT, self.offT, self.shuffle, self.spin = num(), num(), 9, 0, false, nil -- turning on the knee: seconds since it began, how long the target is out of reach already. spin = he got up for it
	self.around_, self.ahead = num(), num() -- a calm turn on the spot: how much of it, how far the head is ahead
	self.lead, self.stay, self.sx, self.sz = 1, 0, 0, 0 -- lead = 1: the left boot is in front, -1: the right one. stay = so long he stands beside the root part (sx, sz), where he came to a stop
	-- body: on which leg he rests (1 = the right one)
	self.hip = num()
	self.bx, self.bz, self.lx, self.lz, self.overX, self.overZ = num(), num(), num(), num(), num(), num() -- behind or ahead of the root part, lean, weight on the leg that stays
	self.load, self.leg, self.legAt = num(), 0.8, self:dice(5, 14)
	self.leap, self.shL, self.shB, self.shX, self.shZ, self.fast, self.top = nil, num(), num(), 0, 0, false, 0 -- starting and stopping. fast = he runs, top = how fast he was a moment ago
	self.thud, self.shy, self.yWas, self.vy, self.cyWas = num(), num(), nil, 0, nil
	self.mx, self.mz, self.gxm, self.gzm, self.mAt = num(), num(), 0, 0, 0 -- small moves in a fight
	-- eyes: y p = where they are, c = what the chest does with it, look = the real look that plays
	self.ear, self.eye, self.eyeY, self.eyeP, self.eyeC, self.lookAt, self.heard = num(), { y = 0, p = 0, c = 0, y0 = 0, p0 = 0, c0 = 0, y1 = 0, p1 = 0, c1 = 0, t = 0, T = 1, look = nil }, num(), num(), num(), self:dice(1, 4), 9
	-- gun: it hangs behind (yaw, pitch, roll), recoil in shoulder and head
	self.glance, self.glances, self.glanceAt = num(), false, self:dice(0.3, 1)
	self.around = 0 -- a big look: so far all of him goes with it
	self.inY, self.inP, self.muz, self.steadyX, self.steadyY, self.steadyZ = num(), num(), nil, 0, 0, 0
	self.gy, self.gp, self.gr, self.kickWas, self.punch, self.climb, self.side_, self.rh = num(), num(), num(), 0, three(), num(), num(), num()
	self.shots, self.shotAgo, self.jolt, self.rise, self.stray = 0, 9, 1, 0, 0 -- of this burst: how many, since when, how hard the last one, where the barrel climbs to
	-- hits
	self.hips_, self.chest_, self.head_, self.gun_, self.give, self.drop, self.letGo, self.sore = three(), three(), three(), three(), num(), num(), num(), 0
	-- what stays of a hit. goal = how much, by place (g = as springs): hips x z, chest x y z, head x y z, low = hips down, gun = barrel hangs, ra la = that arm hangs
	self.ache, self.pain, self.catch, self.hung, self.lateAt, self.lateX, self.lateZ = { y = 0, ra = 0, la = 0, gun = 0, roll = 0 }, nil, false, 0, nil, 0, 0
	-- the scene that plays, the ones he has not done yet, seconds until the next
	self.play, self.bag, self.playAt, self.names = nil, {}, self:dice(3, 9), self.kit.scenes or NAMES
	return self
end
function Life:arrive()
	self.fresh, self.at, self.play, self.plan, self.spin, self.leap = true, nil, nil, nil, nil, nil
	self.go = false
end

-- ===== boots =====
-- how high the hip can be over a boot that stands dx, dz away: a straight leg of 2 studs that rolls over the edge of its sole
local function reach(dx, dz)
	local d2 = min(dx * dx + dz * dz, 3.4)
	local d = 1 - 0.5 * (1 - sqrt(1 - d2 * 0.25)) / max(sqrt(d2), 0.1)
	return sqrt(4 - d2 * d * d) + 0.25 * d * (abs(dx) + abs(dz))
end
-- One leg as a block: it runs through the hip and stands with the lowest edge of its sole on the ground: heel, flat, toes, like a real foot rolls. Seen from the side: the edge that is nearer to the hip stays where it is, the block tips over it.
-- tuck = so much of it is hidden in the body at least (only in the air). Out: middle of the block, its right, up and back axis
local function leg(hx, hy, hz, fx, fz, yaw, up, tuck)
	local s, c = sin(yaw), cos(yaw)
	local ex, ez, h = hx - fx, hz - fz, hy - up
	local d = sqrt(ex * ex + ez * ez)
	if d > 1e-4 then
		ex, ez = ex / d, ez / d
	else
		ex, ez = 0, -1
	end
	local rd, kd = c * ex - s * ez, s * ex + c * ez -- how much of its right and its back points to the hip
	local w = 0.5 * (abs(rd) + abs(kd)) -- from the middle of the sole to that edge
	local far = d - w
	local n = sqrt(h * h + far * far)
	local tip = min(atan2(far, h) + math.asin(min(1, w / n)), 1.46) -- never quite flat
	local ts, tc = sin(tip), cos(tip)
	local over = 1 + max(0, tuck - 2 + far * ts + h * tc) -- never torn off the body: rather the boot leaves the ground a little
	local along, high = w - w * tc + ts * over, w * ts + tc * over
	return fx + ex * along, up + high, fz + ez * along,
		rd * ex * tc + kd * ez, -rd * ts, rd * ez * tc - kd * ex,
		ex * ts, tc, ez * ts,
		kd * ex * tc - rd * ez, -kd * ts, kd * ez * tc + rd * ex
end
local function swing(f, left, lift, walks, spot) -- takes the boot off the ground. walks = a step on his way, spot = he stands, it may go around him
	f.air, f.s, f.left, f.lift, f.fresh, f.walks, f.spot, f.turn, f.first = true, 0, left, lift, true, walks, spot, nil, false
	f.sx, f.sz, f.syaw = f.x, f.z, f.yaw
end

-- ===== every frame =====
function Life:step(dt, q)
	dt = clamp(dt, 0.0005, 0.2)
	if dt ~= ready then
		prepare(dt)
	end
	local b = self.b
	self:sense(dt, q, b)
	self:ground(dt, b)
	self:way(dt, b)
	self:walk(dt, b)
	self:scene(dt, b)
	self:gaze(dt, b)
	self:sway(dt, b)
	local J = { foot = b.foot }
	self:body(dt, b, J)
	self:head(dt, b, J)
	self:hands(dt, b, J)
	self.fresh = false
	return J
end

-- ----- what comes in, and what it does to him -----
local function wants(now, was) -- a number that is on its way to 0 or 1: where does it go? He starts to move in the first frame, not when it is half way
	if was and now > was + 0.002 then
		return true
	elseif was and now < was - 0.002 then
		return false
	end
	return now > 0.5
end
function Life:sense(dt, q, b)
	self.t += dt
	self.since += dt
	local v, state, fresh = q.vel, MOOD[q.state] and q.state or "calm", self.fresh
	b.vx, b.vz, b.turn, b.kick, b.at, b.aim, b.look0, b.twist0 = v and v.X or 0, v and v.Z or 0, q.turn or 0, q.kick or 0, q.at, clamp(q.aim or 0, 0, 1), q.pitch or 0, q.twist or 0
	b.mark = q.mark -- the target in the space of his feet. Nobody told: then it is 20 studs away
	if not b.mark and b.aim > 0.01 then
		local cp = cos(b.look0) * 20
		b.mark = V3(-sin(b.twist0) * cp, 1.4 - 1.25 * clamp(q.crouch or 0, 0, 1) + sin(b.look0) * 20, -cos(b.twist0) * cp)
	end
	if state ~= self.state then
		self:feel(state)
	end
	local m = MOOD[state]
	b.state, b.mood = state, m
	-- reload: when it is cut short the hands go back to where they belong, they do not jump
	local live, rt, R = q.reload, self.rt, self.work or self.R
	if q.strike or live then -- a blow is the same clockwork
		live, R = q.strike or live, q.strike and Moves.STRIKE or self.R
		if R ~= self.work then
			self.work, rt, self.rt = R, nil, nil
		end
	end
	b.R = R
	b.long = R.shells and q.long or R.length
	if rt and (not live or live < rt - 0.05) then
		self.rw = rt > (R.shells and b.long or R.length) - 0.15 and 0 or self.rw - dt / 0.22
		live = nil
		if self.rw <= 0 then
			rt = nil
		end
	elseif live then
		self.rw = rt and min(1, self.rw + dt / 0.18) or live < 0.15 and 1 or 0
		rt = live
	end
	self.rt = rt
	b.live, b.rt, b.rw = live, rt, rt and smooth(self.rw) or 0
	b.work = rt and R.work(rt, b.long) * b.rw or 0
	b.busy = R.strike and 0 or b.work -- his eyes go to his hands
	b.pump = self.kit.pump and Moves.pump(q.pump or 9) or 0

	-- down and up. The knee is fast: he drops and catches himself
	local crouch = clamp(q.crouch or 0, 0, 1)
	local down, aims = wants(crouch, self.crouchWas), wants(b.aim, self.aimWas)
	self.crouchWas, self.aimWas, b.aims = crouch, b.aim, aims
	if self.spin then -- he got up to turn around: down again when he faces it
		self.spin += dt
		if self.spin > 0.45 and abs(wrap(self.blade - self.hip.p)) < 0.22 and not self.r.air and not self.l.air or self.spin > 2 or not down then
			self.spin = nil
		else
			down = false
		end
	end
	local low, knee, hide = self.low, self.knee, self.hide
	if fresh then
		low:set(down and 1 or 0)
		self.down = down
	elseif down ~= self.down then
		self.down = down
		low:to(down and 1 or 0, (down and 0.40 or 0.54) * sqrt(max(abs((down and 1 or 0) - low.p), 0.15)))
	end
	local was = low.p
	b.low = clamp(low:step(dt), 0, 1)
	local goal = self.go and 0 or 1
	if b.low < 0.03 then
		knee:set(goal)
	elseif knee.goal ~= goal then
		knee:to(goal, goal == 1 and 0.34 or 0.44)
	end
	b.knee = clamp(knee:step(dt), 0, 1)
	if was < 0.90 and b.low >= 0.90 and b.knee > 0.5 then -- the knee is on the ground: he sinks into it and comes back
		self.thud.v -= 0.07 * K.thud.hit
	end
	goal = (aims and not rt) and 0 or 1
	if b.low < 0.03 then
		hide:set(goal)
	elseif hide.goal ~= goal then
		hide:to(goal, goal == 1 and 0.42 or 0.28)
	end
	b.hide = clamp(hide:step(dt), 0, 1)
	b.kneel = b.low * b.knee
	b.lie = smooth(down and (b.low - 0.45) / 0.5 or (b.low - 0.80) / 0.19) * smooth(b.knee * 1.5 - 0.5) -- the shin lies down with him, but getting up the knee leaves the ground first

	b.ready = q.ready == true and m.sharp == 0
	local half = max(m.half, b.ready and 1 or 0)
	if fresh then -- he is first seen in the middle of something: he does not warm up
		self.half:set(half)
		self.load.p = self.leg
		self.sharp.p, self.twist.p, self.tilt.p, self.stance.p = m.sharp, b.twist0, b.look0, max(m.fight, aims and 1 or 0)
	end
	if self.half.goal ~= half then
		self.half:to(half, state == "suspicious" and 0.5 or 0.45, state == "suspicious" and 0.22 or 0) -- a noise: he freezes, only the head moves. Then the gun comes up, without hurry
	end
	b.sharp = clamp(go(self.sharp, m.sharp, K.port), 0, 1) -- all of him is on the target
	b.look = clamp(go(self.tilt, b.look0, m.sharp > 0 and K.sharp or K.calm), -1.2, 1.2) * (1 - 0.75 * b.work)
	self.hot += ((b.kick > 0.05 and 1 or 0) - self.hot) * (1 - exp(-3 * dt))
	local ease = 1 - exp(-2.5 * dt)
	self.airRate += (m.air - self.airRate) * ease
	self.deep += (m.deep - self.deep) * ease
end
function Life:feel(state)
	local was = self.state
	self.state, self.since, self.stay = state, 0, min(self.stay, 0.2) -- his next steps bring him back over the root part
	self.around = 0
	local slow = state == "suspicious"
	if state == "calm" then -- it is over: a breath, the shoulders sink
		self.playAt, self.lookAt = self:dice(4, 9), self:dice(1, 2)
		self.shy.v -= 0.3 * K.shy.hit
		return
	end
	-- whatever he looked at: eyes on what is going on
	self:turnTo(0, 0, LOOKS.quick, 0.6)
	self.lookAt = slow and 2.4 or state == "search" and 0.5 or 9
	self.wait = slow and 0.45 or 0
	if (state == "alert" or state == "combat") and was ~= "combat" and was ~= "alert" then -- no fright: his weight drops, that is all
		self.thud.v -= 0.09 * K.thud.hit
		self.shy.v += 0.5 * K.shy.hit
	end
end

-- ----- the ground moves under him: what stands on it stays where it is -----
function Life:ground(dt, b)
	-- how far the root part went and turned since the last frame. When the caller tells where it is (at), the boots stand exactly, even if the speed he tells is smoothed or late
	local vx, vz, dx, dz, a, at, was = b.vx, b.vz, b.vx * dt, b.vz * dt, -b.turn * dt, b.at, self.at
	self.at = at
	if at and was then
		local rel = was:ToObjectSpace(at)
		local look = rel.LookVector
		dx, dz, a = rel.X, rel.Z, -atan2(-look.X, -look.Z)
		if dx * dx + dz * dz > 9 then
			dx, dz, a = 0, 0, 0 -- he was put somewhere else, or nobody looked at him for a while: he takes his boots along
		end
	end
	local ca, sa = cos(a), sin(a)
	for i = 1, 2 do
		local f = i == 1 and self.r or self.l
		local x, z
		if f.air then
			x, z = f.sx - dx, f.sz - dz
			f.sx, f.sz, f.syaw = x * ca + z * sa, z * ca - x * sa, f.syaw + a
			x, z = f.gx - dx, f.gz - dz
			f.gx, f.gz, f.gyaw = x * ca + z * sa, z * ca - x * sa, f.gyaw + a
		else
			x, z = f.x - dx, f.z - dz
			f.x, f.z, f.yaw = x * ca + z * sa, z * ca - x * sa, f.yaw + a
		end
	end
	self.hip.p += a
	self.twist.p += a
	self.blade += a
	local ux, uz, wx, wz, lx, lz = self.ux, self.uz, self.wx, self.wz, self.lvx, self.lvz
	ux, uz = ux * ca + uz * sa, uz * ca - ux * sa
	wx, wz = wx * ca + wz * sa, wz * ca - wx * sa
	self.lvx, self.lvz = lx * ca + lz * sa, lz * ca - lx * sa
	self.sx, self.sz = self.sx * ca + self.sz * sa, self.sz * ca - self.sx * sa
	local k = 1 - exp(-18 * dt)
	ux, uz = ux + (vx - ux) * k, uz + (vz - uz) * k
	k = 1 - exp(-4.5 * dt)
	wx, wz = wx + (vx - wx) * k, wz + (vz - wz) * k
	self.ux, self.uz, self.wx, self.wz = ux, uz, wx, wz
	local speed = sqrt(ux * ux + uz * uz)
	b.speed, b.run, b.moving = speed, smooth((speed - 9) / 3.2), smooth((speed - 0.4) / 1.8)
	local state, m, sharp = b.state, b.mood, b.sharp
	local kit = self.kit
	-- the gun: 0 = across the body, half = in the shoulder and muzzle down, 1 = on the target. Nobody runs with it up, whatever the brain says
	self.ran = b.run > 0.6 and 0 or self.ran + dt
	local port = clamp(go(self.port, self.ran < 0.4 and speed > 3.5 and 1 or b.run, K.port), 0, 1) -- around a corner he is slow for a moment: the rifle stays where it is
	b.half = clamp(self.half:step(dt), 0, 1) * (1 - port)
	local raise, want = self.raise, b.aims and b.run < 0.5 and not (self.down and self.go) and not self.spin and 1 or 0 -- bent low and on his way it stays down: for a shot he stops. Also while he gets up to turn around
	if self.fresh then
		raise:set(want)
	elseif raise.goal ~= want then
		raise:to(want, want == 1 and 0.26 or 0.32)
	end
	b.up = clamp(raise:step(dt), 0, 1)
	b.calm = (1 - b.up) * (1 - 0.8 * b.half)
	-- out of breath: comes with running and fighting, goes slowly
	local work = b.run > 0.5 and 1 or state == "combat" and 0.6 or 0
	self.puff += (work - self.puff) * (1 - exp(-dt * (work > self.puff and 0.25 or 0.12)))
	local twist = go(self.twist, b.twist0 * (state == "calm" and 1 - 0.8 * b.moving or 1), (m.sharp > 0 or state == "suspicious") and K.sharp or abs(b.turn) > 0.6 and K.ear or K.calm)
	b.twist = twist
	-- where all of him faces, chest and legs as one: on guard and running the way he goes or the root part does, with the gun up sideways to the target. Standing he lets it go some degrees before he steps around
	local goal, gunned, hip0 = 0, max(b.up, b.half, sharp) * (1 - b.run), self.hip.p
	self.kneeT += dt
	if gunned > 0.02 then
		local slant = kit.aslant
		if b.moving > 0 then
			local d = abs(sin(atan2(-ux, -uz) - twist)) -- 1 = straight to the side of the target
			slant = mixn(kit.aslant, mixn(kit.onward, kit.aside, smooth((d - 0.35) / 0.5)), b.moving)
		end
		local want = clamp(twist - slant, -1.0, 0.7)
		if self.kneels and not self.fresh and gunned > 0.5 then
			-- on the knee nobody spins like a plate: the arms and the head go with the target as far as they can. Then he lifts his weight, sets the boot over and drags the knee after it
			want = twist - slant
			local off, turns = wrap(twist - self.blade), self.kneeT < 0.30
			self.offT = (off > KNEE_L or off < -KNEE_R) and self.offT + dt or 0
			if self.offT > 0.10 and self.kneeT > 0.62 and not self.plan then
				self.kneeT, self.shuffle, turns = 0, true, true
			end
			if turns then
				if abs(wrap(want - hip0)) > KNEE_UP then -- too far for that: he gets up, turns with his steps and goes down again
					self.spin, self.kneeT, self.offT = 0, 9, 0
				end
				self.blade = want
			end
		elseif self.fresh or b.moving > 0.2 or gunned < 0.1 or abs(want - self.blade) > 0.17 then
			self.blade = self.spin and twist - slant or want
		end
	end
	if b.moving > 0 then
		local d = atan2(-ux, -uz)
		goal = clamp(self.back and wrap(d - PI) or d, -1.2 * b.run, 1.2 * b.run) * b.moving
	end
	goal = mixn(goal, self.blade, smooth(gunned))
	b.goal, b.face = goal + ((b.sBody or 0) + (state == "calm" and self.around or 0)) * (1 - b.moving) * (1 - gunned), self.hip.p
	-- running he looks where he goes, now and then quickly at what he runs from
	self.glanceAt -= dt
	if self.glanceAt <= 0 then
		self.glances = not self.glances
		self.glanceAt = self.glances and self:dice(0.3, 0.55) or self:dice(0.6, 1.7)
	end
	b.eyesOn = 1 - port * (1 - go(self.glance, self.glances and 0.95 or 0.15, K.glance))
	-- which hold: standing, walking, running, and the same bent low or on the knee
	local low, kneel, up = b.low, b.kneel, b.up
	local st = low < 0.999 and mix(mix(mix(kit.LOW, kit.HALF, b.half), kit.PORT, port), kit.AIM, up) or nil
	if low > 0.001 then
		local down = kneel > 0.001 and mix(kit.HIDE, kit.KNEEL, up) or nil
		local sneak = kneel < low - 0.001 and mix(kit.CARRY, kit.AIM, up) or nil
		down = down and sneak and mix(sneak, down, b.knee) or down or sneak
		st = st and mix(st, down, low) or down
	end
	local k = up + (1 - up) * b.half * (1 - low) -- so much of the stock is in the shoulder
	b.st, b.butt = st, k
end

-- ----- how he carries himself now: a mixture of all the ways he can go -----
function Life:way(dt, b)
	local up, run, low = b.up, b.run, b.low
	local back = clamp(go(self.backK, self.back and 1 or 0, K.back), 0, 1)
	local sneak = low * (1 - 0.55 * run)
	local gun = max(up, b.half * 0.7)
	local W, w, upright = b.W, b.w, (1 - run) * (1 - sneak)
	w[1], w[2], w[3], w[4], w[5], w[6] = upright * (1 - gun), upright * gun * (1 - back), upright * gun * back, run * (1 - sneak), sneak * (1 - back), sneak * back -- as in ORDER
	for n = 1, 7 do
		W[n] = 0
	end
	for i = 1, 6 do
		local much, o = w[i], ORDER[i]
		if much > 0.004 then
			for n = 1, 7 do
				W[n] += o[n] * much
			end
		end
	end
	b.back = back
end

-- ----- steps -----
-- where a boot belongs when he stands, seen from the way he faces (right, back, turn): on guard, ready to fight (left boot in front, right one behind and turned out), on the knee (left boot in front, right leg behind him on the ground)
function Life:place(f, stance, knee)
	local side = f.side
	if knee then
		return side > 0 and 0.56 or -0.44, side > 0 and 1.50 or -0.13, side > 0 and -0.05 or 0
	end
	local front = side * self.lead < 0
	local x, z, yaw = side * (front and 0.515 or 0.54), front and -0.12 or 0.11, -side * (front and 0.05 or 0.12) -- on guard close together: a leg that leans shows its edge, he looks like a film that was stopped
	return mixn(x + f.ox, side * (front and 0.56 or 0.62), stance), mixn(z + f.oz, front and -0.46 or 0.44, stance), mixn(yaw + f.oyaw * 0.4, -side * (front and 0.03 or 0.14), stance)
end
function Life:walk(dt, b)
	local r, l, ux, uz, speed, run, W = self.r, self.l, self.ux, self.uz, b.speed, b.run, b.W
	b.foot = nil
	-- braking he keeps the rhythm he had: a few quick short steps, not one long one
	local beat = max(speed, 0.8 * sqrt(self.wx * self.wx + self.wz * self.wz), 1.7)
	-- a side step: the boot on that side goes out, the other one closes up and never passes it. Quick short steps
	local vl = abs(ux * cos(self.hip.p) - uz * sin(self.hip.p)) -- how fast he goes sideways, seen from him
	if speed > 1 or self.fresh then -- he turns round from left to right: for a moment he has no way at all, but it is still a side step
		self.asideTo = smooth((vl / max(speed, 0.5) - 0.42) / 0.45)
	end
	self.aside = self.fresh and self.asideTo or self.aside + (self.asideTo - self.aside) * (1 - exp(-16 * dt))
	local aslant = self.aside * (1 - run)
	b.aslant = aslant
	local gunned = max(b.up, b.half)
	local rate = min(0.5 * mixn(W[6], SIDE[1], aslant) * sqrt(beat) * self.pace, MOST + 0.6 * run) -- strides (two steps) a second
	local duty = clamp(mixn(W[7], SIDE[2], aslant) * rate / beat, 0.27, 0.66) -- the part of a stride a boot is on the ground
	local stand = duty / rate -- seconds it stays there
	local half = stand * 0.5 -- it lands this long before the belt is over it
	b.brake = sqrt(self.wx * self.wx + self.wz * self.wz) * 0.96 - 0.5 * (speed + sqrt(b.vx * b.vx + b.vz * b.vz)) -- how hard he brakes
	local walks, now, stop, sharp = self.go, sqrt(b.vx * b.vx + b.vz * b.vz), false, b.sharp
	if walks and (now < 0.5 and speed < 1.7 or self.down and b.brake > 0.5 and now < 1.8 and speed < 3) then -- not for one frame in which the network slept. Bent low he is on the knee before he stands
		walks, self.wait = false, 0
	elseif not walks and now > 1.1 and speed > 0.3 and now > self.top * 0.85 then -- he is not braking any more
		walks = true
		if r.air or l.air then -- one is in the air already: go on from there
			local f, o = r, l
			if l.air then
				f, o = l, r
			end
			f.p = duty + f.s * (1 - duty)
			o.p = min((f.p + 0.5) % 1, duty - 0.01)
		else
			-- which boot goes first: sideways the one on that side, else the one that is behind, else the one that carries nothing
			local fx, fz = ux / speed, uz / speed
			local aside = fx * cos(self.hip.p) - fz * sin(self.hip.p)
			local late = (l.x - r.x) * fx + (l.z - r.z) * fz -- above 0 = the right one is behind
			local first = r
			if abs(aside) > 0.8 and aside < 0 or abs(aside) <= 0.8 and (late < -0.2 or abs(late) <= 0.2 and self.load.p > 0) then
				first = l
			end
			local second = first == r and l or r
			first.p, second.p, self.hurry = duty, max(0, duty - 0.5), 1.35
		end
	end
	-- a run that ends: he brakes at once, not when he stands already. A walk that becomes a run: he throws himself forward
	self.top = max(now, self.top - 25 * dt)
	if now > 10 and not self.fast then
		self.fast = true
		if walks and self.go and not self.fresh then
			self.leap, self.shX, self.shZ = { t = 0.04, go = true, run = clamp((now - speed) / 7, 0.3, 0.9), much = 0 }, ux / speed, uz / speed
		end
	elseif now < 5 and self.fast then
		self.fast = false
		local w = sqrt(self.wx * self.wx + self.wz * self.wz) + 0.01
		self.leap, self.shX, self.shZ = { t = 0, go = false, run = clamp((self.top - 4) / 8, 0, 1), much = 1 }, self.wx / w, self.wz / w
	end
	if walks ~= self.go then
		local from = walks and speed or sqrt(self.wx * self.wx + self.wz * self.wz) + 0.01
		local before = self.leap
		self.leap = not walks and before ~= nil and not before.go and before.run > 0.3 and before or { t = 0, go = walks, run = walks and 0 or smooth((from - 6) / 7), much = walks and 1 or clamp(from / 4, 0.4, 1) }
		self.shX, self.shZ = (walks and ux or self.wx) / from, (walks and uz or self.wz) / from -- along his way
		self.stay = 0
		stop = not walks
	end
	self.go = walks
	self.rest = walks and 0 or self.fresh and 9 or self.rest + dt
	b.go = walks

	local m = b.mood
	local stance = clamp(go(self.stance, max(m.fight, b.aims and 1 or 0), K.stance), 0, 1)
	b.stance = stance
	-- down on the knee: left boot forward, then the right leg goes back. Up: the right one first
	local kneels = self.down and not walks
	if kneels ~= self.kneels then
		self.kneels, self.planT = kneels, 0
		local plan = not walks and not self.fresh and (kneels and { { l, 0.02, 0.19, 0.14 }, { r, 0.13, 0.26, 0.09 } } or { { r, 0.15, 0.29, 0.20 }, { l, 0.38, 0.24, 0.13 } }) or nil
		self.plan = plan
		if plan and kneels then -- he drops out of a step
			if l.air then
				l.left, plan[1].done = min(l.left, 0.16), true
			elseif r.air and r.s < 0.5 then
				r.left, plan[2].done = 0.22, true
			elseif r.air then -- it is in front already: that boot has to land first
				r.left, r.first, plan[2][2] = min(r.left, 0.10), true, 0
			end
		end
	end
	if self.shuffle then -- turning on the knee
		self.shuffle = false
		if kneels and not self.plan then
			self.planT, self.plan = 0, { { l, 0.03, 0.27, 0.13 }, { r, 0.06, 0.36, 0.05 }, around = true }
		end
	end
	local dragged = self.plan and self.plan.around and r.air
	if dragged then -- the knee comes down when the hips are there
		r.left = max(r.left, abs(wrap(b.goal - self.hip.p)) / KNEE_TURN)
	end
	b.around = go(self.lift, dragged and r.s < 0.6 and 1 or 0, K.stance)
	-- hips: they face where he walks, as far as the chest allows it, slowly sideways hardly. Else he walks backwards
	if walks then
		self.back = abs(wrap(atan2(-ux, -uz) - self.hip.p)) > (self.back and 1.7 or 2.0)
	end
	local hipGoal = b.goal
	local wide, aft = max(W[3], mixn(W[3], min(1, 0.06 + 0.33 * aslant + 0.21 * vl / rate), aslant)), W[4]
	local ch, sh, cs, ss = cos(hipGoal), sin(hipGoal), cos(hipGoal), sin(hipGoal)
	local beatNow = rate * min(2.0, self.hurry * (1 + 1.2 * (1 - 0.7 * run) * smooth((abs(wrap(hipGoal - self.hip.p)) + 0.20 * abs(b.turn) - 0.15) / 0.8))) -- around corners and while he turns quick short steps
	self.beatNow = beatNow
	if stop then -- people stop over the boot that lands, and the other one closes up. So he stands a bit further than the root part
		local rx, rz, lx, lz = r.x, r.z, l.x, l.z
		if r.air and r.s > 0.45 then
			rx, rz = r.gx, r.gz -- already on its way past the other one
		elseif l.air and l.s > 0.45 then
			lx, lz = l.gx, l.gz
		end
		local apart = (rx - lx) * ss + (rz - lz) * cs -- above 0 = the left one is in front
		self.lead = b.state == "calm" and not kneels and apart < -0.25 and -1 or 1
		local dx, dz = self.shX, self.shZ
		local first, side = r, 1
		if lx * dx + lz * dz > rx * dx + rz * dz then
			first, side, rx, rz = l, -1, lx, lz
		end
		local hx, hz = self:place(first, stance, kneels)
		local over = clamp((rx - hx * cs - hz * ss) * dx + (rz - hz * cs + hx * ss) * dz, 0, kneels and 0.4 or 0.62)
		self.sx, self.sz, self.stay, self.wait = dx * over, dz * over, b.state == "calm" and 1e4 or 1.2, 0
		self.leg, self.legAt = -side * self:dice(0.7, 1), self:dice(7, 16) -- the weight stays on the leg behind
	end
	if walks then
		local e = wrap((l.p - r.p - 0.5) * TAU) / TAU -- they keep half a cycle apart
		r.p += beatNow * dt * (r.air and clamp(1 + 1.4 * e, 1, 1.25) or 1 + 1.4 * e) -- a boot in the air is never slowed down
		l.p += beatNow * dt * (l.air and clamp(1 - 1.4 * e, 1, 1.25) or 1 - 1.4 * e)
	end
	local plan = self.plan
	if plan then
		self.planT += dt
	end
	local moving = walks and b.moving or 0
	local turns = smooth((abs(wrap(hipGoal - self.hip.p)) + 0.12 * abs(b.turn) - 0.12) / 0.3) -- turning around on the spot: quick small steps
	for i = 1, 2 do
		local f = i == 1 and r or l
		local o = i == 1 and l or r
		local side = f.side
		local hx, hz, hyaw = self:place(f, stance, kneels and not f.first)
		local homeX, homeZ, homeYaw = hx * cs + hz * ss + self.sx + self.gxm * 0.8, hz * cs - hx * ss + self.sz + self.gzm * 0.8, hipGoal + hyaw
		if moving > 0 then -- walking: beside each other, seen from the hips
			local aft = aft + side * 0.24 * aslant * gunned -- sideways the left boot stays in front, so they never meet
			local wx, wz = side * wide * ch + aft * sh, aft * ch - side * wide * sh
			homeX, homeZ, homeYaw = mixn(homeX, wx, moving), mixn(homeZ, wz, moving), homeYaw + wrap(hipGoal - side * self.toe * (1 - 0.5 * run) - homeYaw) * moving
		end
		f.toe = wrap(homeYaw - hipGoal)
		if self.fresh then
			f.x, f.z, f.yaw = homeX, homeZ, homeYaw
		end
		if walks then
			if f.air then
				f.left = max(0, (1 - f.p) / beatNow)
			else
				-- its time is over, or it is too far behind the hip to stay down
				local far = -(f.x * ux + f.z * uz) / max(speed, 0.1)
				if o.air and duty > 0.52 and far < 1.5 then
					f.p = min(f.p, duty - 0.001) -- walking, one boot waits until the other one is down
				elseif f.p >= duty or f.p > 0.05 and (far > 1.62 or not o.air and far > max(0.8, 1.2 * speed * (stand - half))) then
					f.p = max(f.p, duty)
					swing(f, (1 - f.p) / beatNow, W[5], true, false)
				end
			end
		elseif plan then -- the steps to the knee and up again have their own time
			local one = plan[1][1] == f and plan[1] or plan[2]
			if not f.air and not one.done and self.planT >= one[2] then
				one.done = true
				local ex, ez = homeX - f.x, homeZ - f.z
				if ex * ex + ez * ez > (plan.around and 0.003 or 0.02) then
					swing(f, one[3], one[4], false, false)
				end
			end
		elseif not f.air and not o.air and self.wait <= 0 then
			-- standing: a small step when the boot is not where it belongs. Right after a stop any stance will do, then he makes himself comfortable
			local ex, ez = homeX - f.x, homeZ - f.z
			local err = sqrt(ex * ex + ez * ez) + 0.42 * abs(wrap(homeYaw - f.yaw))
			if self.catch or err > mixn(mixn(self.rest < 2.5 and 0.07 or 0.12, self.rest < 0.6 and 0.34 or 0.22, stance), 0.17, turns) then
				hx, hz, hyaw = self:place(o, stance, kneels)
				ex, ez = hx * cs + hz * ss + self.sx + self.gxm * 0.8 - o.x, hz * cs - hx * ss + self.sz + self.gzm * 0.8 - o.z
				if err >= sqrt(ex * ex + ez * ez) + 0.42 * abs(wrap(hipGoal + hyaw - o.yaw)) - 0.02 then -- the one that is more wrong
					local calm = (1 - max(b.aims and 1 or 0, m.sharp)) * (1 - b.low)
					swing(f, self.catch and 0.19 or mixn(mixn(0.27, 0.46, calm) * (0.8 + 0.35 * min(1, err)) * (self.rest < 0.7 and 0.85 or 1), mixn(0.17, 0.22, calm), turns), 0.06 + 0.07 * min(1, err), false, true)
					self.catch = false
					if self.rest > 2.5 or b.state ~= "calm" then -- every new step brings him back over the root part. Right after a stop he makes one step and stands
						self.sx, self.sz = self.sx * 0.6, self.sz * 0.6
					end
					if self.load.p * side > 0.2 then -- he still stands on it: the weight goes over to the other one
						self.leg, self.legAt = -side * abs(self.leg), max(self.legAt, 3)
					end
				end
			end
		end
		if f.air then
			self:swing(dt, b, f, homeX, homeZ, homeYaw, walks and half or 0, ch, sh)
		elseif f.p >= 1 then
			f.p -= 1
		end
	end
	if plan and plan[1].done and plan[2].done and not r.air and not l.air then
		self.plan = nil
	end
	self.wait = max(0, self.wait - dt)
	self.stay -= dt
	if walks or self.stay <= 0 and not kneels then
		local gone = exp(-2.6 * dt)
		self.sx, self.sz = self.sx * gone, self.sz * gone
	end

	-- step cycle as one number for the body: 0 = right heel lands, 0.5 = left heel lands
	local ph, air = self.ph, r.air or l.air
	if walks then
		ph += beatNow * dt
		local goal = r.p + 0.5 * wrap((l.p + 0.5 - r.p) * TAU) / TAU
		ph += wrap((goal - ph) * TAU) / TAU * (1 - exp(-12 * dt))
	elseif air then
		ph += wrap(((r.air and 0.6 + r.s * 0.4 or 0.1 + l.s * 0.4) - ph) * TAU) / TAU * (1 - exp(-16 * dt))
	end
	ph %= 1
	self.ph = ph
	b.amp = go(self.amp, walks and clamp(speed / 2.4, 0.4, 1) or air and not plan and 0.2 or 0, walks and K.swingIn or K.swingOut)
	-- he turns: chest and legs as one. Standing he can only go as far as his boots have come
	local hip, turnGoal = self.hip, hipGoal
	if self.fresh then
		hip.p = hipGoal
	end
	if not walks then
		local ax, az, _ = self:place(r, stance, kneels and not r.first)
		local bx, bz, _ = self:place(l, stance, kneels and not l.first)
		local late = wrap(atan2(r.x - l.x, r.z - l.z) - atan2(ax - bx, az - bz) - hipGoal) -- how the line between his boots is turned
		local slack = kneels and b.low > 0.8 and 1.3 or 0.26
		local all = wrap(hipGoal - hip.p)
		turnGoal = hip.p + clamp(all + late - clamp(late, -slack, slack), min(all, 0), max(all, 0)) -- they can hold him back, but never turn him away: out of a run they stand far apart, that is no turn
	end
	local was, fast = hip.p, max(sharp, run)
	-- a calm man who has to turn: the head goes first, 0.15 s later the chest, in small steps
	local around = go(self.around_, (not walks and b.state == "calm" and not kneels) and max(smooth(abs(b.turn) / 1.2), smooth((abs(wrap(turnGoal - was)) - 0.08) / 0.15)) or 0, K.ahead)
	b.steps = clamp(around, 0, 1)
	go(hip, was + wrap(turnGoal - was), (walks or fast > 0.5) and K.bodyFast or abs(b.turn) > 0.5 and K.bodyTurn or K.bodySlow)
	local most = mixn(walks and 5.5 or UNHURRIED, 8, fast) * dt
	if b.low > 0.6 and not walks then
		most = KNEE_TURN * dt
	elseif self.spin then
		most = min(most, 4.6 * dt)
	end
	if abs(hip.p - was) > most then
		hip.p = was + clamp(hip.p - was, -most, most)
		hip.v = clamp(hip.v, -most / dt, most / dt)
	end
	b.face = hip.p
	for i = 1, 2 do -- the boots go with him: a leg is never turned away from the chest, it pivots on its sole
		local f = i == 1 and r or l
		local mid = hip.p + f.toe
		local free = mixn(PIVOT, STEPS, b.steps)
		f.yaw = mid + clamp(wrap(f.yaw - mid), -free, free)
	end
end
function Life:swing(dt, b, f, homeX, homeZ, homeYaw, half, ch, sh) -- a boot in the air
	local left, walks = f.left, b.go
	-- where it will come down: in front of him by half of what he walks while it stands
	local ahead = walks and half + left or 0
	local gx, gz = homeX + self.ux * ahead, homeZ + self.uz * ahead
	local gyaw = f.syaw + clamp(wrap(homeYaw + clamp(b.turn * (left + half), -0.6, 0.6) - f.syaw), -1.25, 1.25)
	if f.fresh then
		f.gx, f.gz, f.gyaw, f.fresh = gx, gz, gyaw, false
	elseif f.s < (b.brake > 0.35 and 0.97 or 0.88) then
		local e = 1 - exp((b.brake > 0.35 and -120 * (1 - f.s) or -20) * dt)
		if b.brake > 0.35 and f.s > 0.4 and f.walks then -- he brakes: this boot comes down short, but it does not fly backwards
			local n = sqrt(self.wx * self.wx + self.wz * self.wz)
			local dx, dz = self.wx / n, self.wz / n
			local late = (f.x - gx) * dx + (f.z - gz) * dz
			if late > 0 then
				gx, gz = gx + dx * late, gz + dz * late
			end
		end
		local ex, ez = (gx - f.gx) * e, (gz - f.gz) * e
		local far = sqrt(ex * ex + ez * ez)
		local most = (14 + b.speed) * dt -- he turns round in the middle of a step: the boot swings over, it does not jump
		if far > most then
			ex, ez = ex * most / far, ez * most / far
		end
		f.gx, f.gz = f.gx + ex, f.gz + ez
		f.gyaw += clamp(wrap(gyaw - f.gyaw) * e, -12 * dt, 12 * dt) -- nor does it spin round in one frame
	end
	local s = min(left <= dt and 1 or f.s + (1 - f.s) * min(1, dt / (left + dt)), f.s + dt / 0.16) -- no boot flies faster than 0.16 s, whatever hurries him
	f.s = s
	if not walks then
		f.left = left - dt
	end
	local run = b.run
	local e = f.walks and (run > 0.01 and mixn(FLY:at(s), FLY_RUN:at(s), run) or FLY:at(s)) or FLY_STAND:at(s)
	local x, z = f.sx + (f.gx - f.sx) * e, f.sz + (f.gz - f.sz) * e
	if f.spot then -- turning on the spot: around himself, not through himself
		local a0 = atan2(f.sx, f.sz)
		local da = wrap(atan2(f.gx, f.gz) - a0)
		if f.turn then
			da = f.turn + wrap(da - f.turn) -- once left around, always left around
		end
		f.turn = da
		local r0, r1 = sqrt(f.sx * f.sx + f.sz * f.sz), sqrt(f.gx * f.gx + f.gz * f.gz)
		local round = smooth((abs(da) - 0.5) / 0.6) * smooth((min(r0, r1) - 0.2) / 0.3)
		if round > 0 then
			local rr, ra = r0 + (r1 - r0) * e, a0 + da * e
			x, z = mixn(x, rr * sin(ra), round), mixn(z, rr * cos(ra), round)
		end
	end
	local out = 0.05 * sin(PI * s) * f.side * (1 - run) -- around the other leg
	f.x, f.z, f.yaw = x + out * ch, z - out * sh, f.syaw + wrap(f.gyaw - f.syaw) * e
	f.up = f.lift * (run > 0.01 and mixn(HIGH:at(s), HIGH_RUN:at(s), run) or HIGH:at(s))
	if s >= 1 then
		f.air, f.first, f.up, f.s, f.p = false, false, 0, 0, max(0, f.p - 1)
		b.foot = f.side > 0 and "r" or "l"
		self.wait = abs(b.turn) + 3 * abs(wrap(b.goal - self.hip.p)) > 0.6 and 0 or mixn(self.rest < 1.2 and b.state == "calm" and 0.28 or 0.14, 0.03, b.up) -- after his last step he stands for a moment, then the boot in front comes back under him
		self.hurry = 1 + (self.hurry - 1) * 0.35
		self.thud.v -= (walks and mixn(mixn(0.021, 0.012, b.up), 0.010, run) or 0.014) * K.thud.hit -- the weight comes down on it
	end
end

-- ----- where he looks when nobody disturbs him -----
function Life:turnTo(y, p, list, hurry) -- the look of a real man, as far and as fast as this one needs it
	local e = self.eye
	local d = abs(y - e.y)
	local look = d < 0.25 and LOOKS.slow[5] or list[floor(self:dice(1, #list + 0.999))]
	e.y0, e.p0, e.c0, e.y1, e.p1, e.c1, e.t, e.look = e.y, e.p, e.c, y, p, y * look.share, 0, look
	e.T = look.time * clamp(sqrt(d / look.turn), 0.5, 1.25) * hurry
	return e.T
end
function Life:gaze(dt, b)
	local e = self.eye
	if e.look then
		e.t += dt
		local u = e.t / e.T
		if u >= 1 then
			e.y, e.p, e.c, e.look = e.y1, e.p1, e.c1, nil
		else
			local h, c, dip = e.look.way:xyz(u)
			local d = e.y1 - e.y0
			e.y, e.p, e.c = e.y0 + d * h, e.p0 + (e.p1 - e.p0) * h + dip * min(1.2, abs(d) / e.look.turn), e.c0 + (e.c1 - e.c0) * c
		end
	end
	local free = 1 - b.sharp
	b.eyeY, b.eyeP, b.eyeC = go(self.eyeY, e.y, K.eye) * free, go(self.eyeP, e.p, K.eye) * free, go(self.eyeC, e.c, K.eye) * free
	self.lookAt -= dt
	if self.lookAt > 0 then
		return
	end
	local state = b.state
	local d, y, p, wait, list, hurry = self:dice(0, 1), 0, 0, 2, LOOKS.slow, 1
	local side = e.y1 > 0.12 and -1 or e.y1 < -0.12 and 1 or self:dice(0, 1) < 0.5 and -1 or 1
	if state == "calm" and b.go then -- walking: ahead most of the time, now and then a dark corner
		if d < 0.45 then
			y, p, wait = self:dice(-0.10, 0.10), self:dice(-0.07, 0.01), self:dice(2.0, 4.5)
		else
			y, p, wait = side * self:dice(0.30, 0.75), self:dice(-0.10, 0.04), self:dice(1.0, 2.6)
		end
	elseif state == "calm" then -- standing: he takes his time, and then nothing moves
		if d < 0.35 then
			y, p, wait = self:dice(-0.14, 0.14), self:dice(-0.10, 0.0), self:dice(2.0, 4.0)
		else
			y, p, wait = side * self:dice(0.45, 1.10), self:dice(-0.10, 0.03), self:dice(1.8, 3.6)
		end
	elseif state == "search" then -- one corner, the other corner
		y, p, wait, list, hurry = side * self:dice(0.45, 0.95), self:dice(-0.12, 0.05), self:dice(0.7, 1.6), LOOKS.quick, 1.25
	elseif state == "suspicious" then -- there it was, or a bit beside it?
		y, p, wait = self:dice(-0.22, 0.22), self:dice(-0.05, 0.03), self:dice(1.2, 2.4)
	else
		wait = 1
	end
	if state == "calm" and not b.go then
		self.around = abs(y) > 0.75 and y * 0.5 or abs(y) < 0.3 and 0 or self.around
	end
	self.lookAt = self:turnTo(y, p, list, hurry) + wait
end

local function throw(s, k, x, y, z, limit) -- a second hit in the same moment does not throw him twice as far
	local much = k.hit * max(0.25, 1 - (s.x * s.x + s.y * s.y + s.z * s.z) / (limit * limit))
	s.vx, s.vy, s.vz = s.vx + x * much, s.vy + y * much, s.vz + z * much
end

-- ----- what a real body does with his steps, and then his own weight, breath and brakes -----
function Life:sway(dt, b)
	local state, m, t, W = b.state, b.mood, self.t, b.W
	local amp, up, run, low, kneel, speed, stance = b.amp, b.up, b.run, b.low, b.kneel, b.speed, b.stance
	-- the stride of all the ways he goes now
	local k = b.k
	for i = 1, 6 do
		k[i] = 0
	end
	if amp > 0.003 then
		for i = 1, 6 do
			local much = b.w[i]
			if much > 0.004 then
				wave(k, self.gaits[i], much * amp, TAU * (self.ph + 0.02))
			end
		end
	end
	local heavy = 1 + 0.35 * b.w[1] -- the calm walk: a little more weight from leg to leg, not more bounce
	k[4], k[6] = k[4] * heavy, k[6] * heavy
	local gait = clamp(amp * 1.15, 0, 1)
	local still = 1 - gait
	b.still = still

	-- standing the weight rests on one leg, and stays there. On guard long, in a fight he changes more often and less
	self.legAt -= dt
	if self.legAt <= 0 then
		local other = self.leg > 0 and -1 or 1
		if state == "calm" then
			self.leg, self.legAt, self.shifts = other * self:dice(0.85, 1.1), self:dice(5.5, 8.5), not self.shifts
			if not b.go and low < 0.05 and self.shifts and self.rest > 3 then -- every second time the boot that is free now finds a new place, half a step away
				local f = other > 0 and self.l or self.r
				f.ox, f.oz, f.oyaw, self.wait = self:dice(-0.02, 0.04) * f.side, (f.oz > 0 and -1 or 1) * self:dice(0.02, 0.05), self:dice(-0.10, 0.10), 0.7
			end
		else
			self.leg, self.legAt = self:dice(-0.5, 0.25), self:dice(1.5, 4)
		end
	end
	local load = go(self.load, self.leg * (1 - low), stance > 0.5 and K.shift or K.load) * still
	b.load = load
	local r, l, cs, ss = self.r, self.l, cos(b.face), sin(b.face)
	b.cf, b.sf = cs, ss
	-- a boot in the air: the weight goes over to the other one
	local ox, oz = 0, 0
	if r.air ~= l.air and not self.plan then
		local s = r.air and l or r
		local much = mixn(0.55, 0.30, still * (1 - stance) * (1 - b.steps)) -- a small step on guard moves him only a little
		ox, oz = (s.x - 0.5 * (r.x + l.x)) * much, (s.z - 0.5 * (r.z + l.z)) * much
	end
	if self.sore > 1.0 then -- catching himself he does not sway from boot to boot
		ox, oz = ox * 0.15, oz * 0.15
	end
	ox, oz = go(self.overX, ox, K.over), go(self.overZ, oz, K.over)
	-- in a fight he is never quite still
	self.mAt -= dt
	if self.mAt <= 0 then
		self.mAt = self:dice(0.9, 2.4)
		local big = m.sharp * (1 - low) * (self.hot > 0.3 and 0.3 or 1)
		self.gxm, self.gzm = (self.gxm > 0 and -1 or 1) * self:dice(0.02, 0.12) * big, self:dice(-0.10, 0.07) * big
		if big > 0.5 and self:dice(0, 1) < 0.16 then
			self.gxm, self.gzm = self.gxm * 3, self.gzm * 3 -- now and then he sets his boots new
		end
		if self.rest > 1 and stance > 0.5 then
			self.lead = 1 -- now he finds his stance: left boot in front
		end
	end
	local mx, mz = go(self.mx, self.gxm, K.shift) * still, go(self.mz, self.gzm, K.shift) * still

	-- breath: deep and quick after running and fighting. Listening he holds it
	local quiet = (state == "suspicious" and self.since < 3 or self.play and self.play.sc.still) and 1 or 0
	self.hold += (quiet - self.hold) * (1 - exp(-3 * dt))
	self.air += dt * self.airRate * self.lung * (1 + 0.4 * b.moving + 0.6 * self.puff) * (1 - 0.85 * self.hold)
	local breath = (sin(self.air * TAU) + 0.18 * sin(2 * self.air * TAU + 0.7)) * self.deep * (1 + 0.9 * self.puff) * (1 - 0.6 * self.hold)
	b.breath = breath
	-- a standing man always sways a little
	local t1, t2 = sin(t * 0.83) + 0.6 * sin(t * 1.37 + 1.7), sin(t * 0.71 + 0.9) + 0.6 * sin(t * 1.21 + 4.1)
	b.t1, b.t2 = t1, t2

	-- speeding up and braking: the body stays behind, comes past and settles
	local vx, vz = self.ux, self.uz -- the smooth one: a shaky network must not shake him
	local dvx, dvz = vx - self.lvx, vz - self.lvz
	self.lvx, self.lvz = vx, vz
	local take = 0.8 / (1 + sqrt(dvx * dvx + dvz * dvz) * 0.12)
	self.bx.v -= dvx * take
	self.bz.v -= dvz * take
	local bx, bz = go(self.bx, 0, K.drag), go(self.bz, 0, K.drag)
	local soft = 1 / (1 + sqrt(bx * bx + bz * bz) / 0.8)
	bx, bz = bx * soft, bz * soft
	-- the chest leans like that of a real man who starts or stops
	local leap, sl, sb = self.leap, 0, 0
	if leap then
		leap.t += dt
		local at, slow, fast = leap.t, leap.go and LEAP.start or LEAP.stop, leap.go and LEAP.sprint or LEAP.halt
		if leap.go then
			leap.run = max(leap.run, run) -- only now it shows how fast he wants to go
		end
		local q = leap.run
		sl, sb = mixn(slow.lean:at(at) * leap.much, fast.lean:at(at), q) * RAD, mixn(slow.belt:at(at) * leap.much, fast.belt:at(at), q)
		if at > 1.4 then
			self.leap = nil
		end
	end
	sl, sb = go(self.shL, sl * (1 - 0.25 * up) * (1 - 0.6 * low), K.rush), go(self.shB, sb * (1 - 0.8 * low), K.rush)
	-- how he leans, along the way he faces: on guard hardly, with the gun up into it, more in a long burst, bent when he sneaks. Down and up the chest tips forward on the way
	local gun = max(up, b.half * 0.7)
	local stood = mixn(rad(3), rad(9), gun) + self.stoop
	local lean = mixn(stood, W[2] + self.stoop, gait) + self.hot * 0.07 * up
	lean = mixn(lean, W[2], low * still)
	b.bump = low * low * (1 - low) * 6.75 * b.knee
	-- off the knee into the bent walk: the chest tips forward first, then the hips come up under it. So the head does not pop up
	local first, last = low * smooth(b.knee * 1.8 - 0.8), low * smooth(b.knee * 1.35)
	lean = mixn(lean, mixn(rad(3) + self.hot * 0.04 * up, rad(10 - 4 * b.edgeUp - 5 * b.work), b.hide), first) + b.bump * rad(12)
	if b.back > 0 and gait > 0 then
		lean -= rad(2) * b.back * gait * (1 - low)
	end
	-- along his way when he speeds up or brakes
	local ax, az = (vx - self.wx) * 0.012 - self.shX * sl, (vz - self.wz) * 0.012 - self.shZ * sl
	soft = 1 / (1 + sqrt(ax * ax + az * az) / 0.9)
	-- running and sneaking he leans to where his hips point, else to where he looks
	local lx, lz = -ss, -cs
	if gait > 0 and (run > 0 or low > 0) then
		local w = gait * max(run, low * (1 - b.knee)) * (1 - up)
		local hx, hz = -sin(self.hip.p), -cos(self.hip.p)
		lx, lz = mixn(lx, hx, w), mixn(lz, hz, w)
	end
	if b.aslant * amp > 0.02 then -- a side step: he leans a little the way he goes
		local w = rad(3.5) * b.aslant * amp / max(speed, 1)
		ax, az = ax + vx * w, az + vz * w
	end
	b.tx, b.tz = go(self.lx, ax * soft + lx * lean, K.lean), go(self.lz, az * soft + lz * lean, K.lean)

	-- hits
	local shy = go(self.shy, 0, K.shy)
	b.shy, b.hy, b.nx, b.nz, b.ny, b.drop, b.letGo = shy, 0, 0, 0, 0, 0, 0
	local give, hx, hz = 0, 0, 0
	local ache = self.ache
	self.sore -= dt
	if self.sore > 0 then -- else nobody hit him for a while: nothing to work out
		local h, c, n, pain = self.hips_, self.chest_, self.head_, self.pain
		if self.lateAt then -- the head comes one or two frames after the shoulder
			self.lateAt -= dt
			if self.lateAt <= 0 then
				self.lateAt = nil
				throw(n, K.hurtHead, self.lateX, 0, self.lateZ, 1)
			end
		end
		home(h, K.hurtHips)
		home(c, K.hurtChest)
		home(n, K.hurtHead)
		home(self.gun_, K.hurtGun)
		-- the slow part: all of it until 0.28 s, gone at 0.85. The gun stays down until 0.45, a chest or a leg remembers it for a second
		pain.t += dt
		local a, g, l = 1 - smooth((pain.t - 0.28) / 0.57), 1 - smooth((pain.t - 0.45) / 0.45), 1 - smooth((pain.t - 0.60) / 0.55)
		local v = pain.v
		for i = 1, 13 do
			local q = pain.s[i]
			if v[i] ~= 0 or abs(q.p) + abs(q.v) > 1e-4 then
				go(q, v[i] * (i <= 7 and a or i <= 9 and g or l), K.ache)
			end
		end
		local q = pain.s
		hx, hz = h.x + q[1].p, h.z + q[2].p
		b.tx, b.tz, b.hy = b.tx + c.x + q[3].p - q[10].p * ss, b.tz + c.z + q[4].p - q[10].p * cs, c.y
		b.nx, b.nz, b.ny = n.x + q[5].p, n.z + q[6].p, n.y + q[7].p
		ache.gun, ache.ra, ache.y, ache.la, ache.roll = self.hung * exp(-12 * pain.t) + v[8] * HANG:at(pain.t), q[9].p, q[11].p, q[12].p, q[13].p
		give, b.drop, b.letGo = max(0, go(self.give, 0, K.hurtKnee)), go(self.drop, 0, K.hurtGun), clamp(go(self.letGo, 0, K.letGo) + ache.la, 0, 1)
	else
		ache.gun, ache.ra, ache.y, ache.la, ache.roll = 0, 0, 0, 0, 0
	end

	-- recoil: gun, then shoulder, chest and head. In a burst it adds up, he leans against it
	local punch = self.punch
	self.shotAgo += dt
	if b.kick > self.kickWas + 0.2 then -- the first one finds him loose, and none is like the one before. The barrel climbs for four shots, then he holds it
		self.shots = self.shotAgo > 0.3 and 1 or self.shots + 1
		self.shotAgo = 0
		local hard = min(1.5, min(1, b.kick - self.kickWas) * self:dice(0.7, 1.3) * (self.shots == 1 and 1.4 or 1))
		self.jolt = hard
		punch.vx += 1.5 * RAD * hard * K.punch.hit
		punch.vy -= 4.8 * RAD * hard * K.punch.hit
		punch.vz += 0.045 * hard * K.punch.hit
		self.rise, self.stray = (min(self.shots, 4) * 0.65 + self:dice(-0.4, 0.4)) * RAD, self:dice(-1.2, 1.2) * RAD
	elseif self.shotAgo > 0.15 then -- it is over: he pulls it down again, a hair too far
		self.rise, self.stray = self.shotAgo < 0.40 and -0.7 * RAD or 0, 0
	end
	self.kickWas = b.kick
	home(punch, K.punch)
	b.climb, b.aside, b.rh = go(self.climb, self.rise, K.climb), go(self.side_, self.stray, K.climb), go(self.rh, punch.x, K.nod)
	b.jolt = punch.z / 0.045 -- 1 = the stock is in his shoulder, all of it

	-- middle of the belt over the ground
	local hc, hs = cos(self.hip.p), sin(self.hip.p)
	b.hc, b.hs = hc, hs
	-- sideways his weight goes over the boot that stands, and comes down with every step
	local side, foot = b.aslant * amp * (1 - low), TAU * (self.ph - 0.30)
	local press = 0.5 + 0.5 * cos(2 * TAU * (self.ph - 0.09)) -- 1 = he comes down on a boot
	b.press, b.lag = press, 0.5 + 0.5 * cos(2 * TAU * (self.ph - 0.09) - 0.075 * self.beatNow * 2 * TAU) -- the rifle and the arms do it a moment later
	local out, aft = k[4] + b.sHipX + 0.032 * side * cos(foot), k[2] + b.sHipZ
	local px, pz = bx + hx + out * hc + aft * hs, bz + hz - out * hs + aft * hc
	-- standing: between his boots, nearer to the one that carries him. On the knee: right over the boot in front, so that this leg goes straight up into the jacket
	local on = 0.5 + mixn(0.085, 0.09, stance) * load
	local sx, sz = l.x + (r.x - l.x) * on + ox, l.z + (r.z - l.z) * on + oz
	local wx, wz = t1 * 0.016 + mx * 0.6, t2 * 0.018 + punch.z + mz * 0.6 -- seen from the way he faces
	local forth = mixn(0.02, 0.10 - 0.22 * stance, gun) -- leaning forward the belt goes back a little: else he falls on his nose
	sx, sz = sx + wx * cs + (wz + forth) * ss, sz + (wz + forth) * cs - wx * ss
	local fore = wz * 0.3 + punch.z * 0.7 - 0.055 - 0.09 * b.hide -- hiding the chest leans forward, and the leg in front with it
	local kx, kz = l.x + 0.44 * cs + fore * ss, l.z - 0.44 * ss + fore * cs
	local plan = self.plan
	local carries = max(kneel, clamp(go(self.press, plan and not self.kneels and (not plan[1].done or r.air) and 1 or 0, K.stance), 0, 1)) -- getting up he stays over the boot in front until the other one stands
	px, pz = px + mixn(sx, kx, carries) * still, pz + mixn(sz, kz, carries) * still
	b.px, b.pz = px, pz
	-- its height
	local thud = go(self.thud, 0, K.thud)
	b.thud = thud
	local deep = mixn(0.05 + 0.03 * abs(load), 0.24, stance * 0.55 + gun * 0.45) + self.hot * 0.03 * up
	deep = mixn(mixn(deep, W[1], max(gait, low * (1 - b.knee))), mixn(0.94, 1.25 - 0.17 * b.work, b.hide) - 0.16 * b.edgeUp - 0.25 * b.around, last)
	b.y = 2 - deep + k[1] * (1 - 0.65 * run) * (1 - 0.35 * b.aslant) - 0.012 * side * press + sb + thud + breath * 0.018 - self.ache.y - min(give * 0.32, 0.5) * (1 - 0.5 * b.moving) * (1 - 0.7 * kneel) - max(0, shy) * 0.08 * (1 - kneel) + b.sHipY
end

-- ----- chest and legs -----
function Life:body(dt, b, J)
	local px, pz, y, hc, hs, kneel, k, still = b.px, b.pz, b.y, b.hc, b.hs, b.kneel, b.k, b.still
	local up_ = b.up
	local small = b.eyeC * 0.1 + k[5] + b.hy + self.punch.y + b.breath * 0.004 + b.sChestY
	local cy = b.face + small / (1 + abs(small) / STRAIGHT) -- never more than a hint
	b.cy = cy
	-- leaning: seen from the hips when he walks, seen from the chest for everything else
	local side, back = self.ache.roll - k[6] - b.load * 0.046 * (1 - kneel) + b.jolt * up_ * 0.055, k[3] * (1 - 0.35 * b.run) - b.thud * 0.25 - rad(0.5) * b.run * b.amp * (b.press - 0.5)
	local up, tip = b.sChestX + b.breath * 0.012 + b.t2 * 0.004 * still + self.punch.x + b.look * 0.10, b.sChestZ
	local cc, cs = cos(cy), sin(cy)
	-- roll and nod go with the way he walks (hips) or faces
	local tx = b.tx + side * hc + back * hs + up * b.sf - tip * cc
	local tz = b.tz - side * hs + back * hc + up * b.cf + tip * cs
	local tl = sqrt(tx * tx + tz * tz)
	local tc, ts, ex, ez = 1, 0, 1, 0
	if tl > 1e-5 then
		ex, ez = tz / tl, -tx / tl
		tl = tl > 0.5 and 0.5 + (tl - 0.5) * 0.35 or tl -- a spine only bends so far
		tc, ts = cos(tl), sin(tl)
	end
	-- chest = tilt * turn, in plain numbers: its right, up and back
	local tk = 1 - tc
	local m11, m13, m21, m23, m33 = tc + ex * ex * tk, ex * ez * tk, ez * ts, -ex * ts, tc + ez * ez * tk
	local Rx, Ry, Rz = m11 * cc - m13 * cs, m21 * cc - m23 * cs, m13 * cc - m33 * cs
	local Ux, Uy, Uz = -ez * ts, tc, ex * ts
	local Bx, By, Bz = m11 * cs + m13 * cc, m21 * cs + m23 * cc, m13 * cs + m33 * cc

	-- the hips over the boots: never higher than the legs reach
	local rel = clamp(wrap(self.hip.p - cy), -1.2, 1.2) * 0.7
	local dx, dz = 0.5 * cos(rel), -0.5 * sin(rel)
	local sx, sy, sz = Rx * dx + Bx * dz, Ry * dx + By * dz, Rz * dx + Bz * dz -- from the middle of the belt to the right hip
	local r, l, short = self.r, self.l, 0
	for i = 1, 2 do
		local f, s = r, 1
		if i == 2 then
			f, s = l, -1
		end
		local weight = f.air and clamp((f.s - 0.7) / 0.3, 0, 1) or 1
		if weight > 0 then
			short = max(short, y + sy * s - reach(px + sx * s - f.x, pz + sz * s - f.z) - f.up + 0.02 - (1 - weight) * 0.4)
		end
	end
	self.duck += (short - self.duck) * (1 - exp((short > self.duck and -45 or -9) * dt))
	y = max(y - self.duck, abs(Ry) + 0.5 * abs(By) + 0.03) -- whatever hits him, no corner of the jacket goes into the ground
	if self.yWas then
		self.vy += ((y - self.yWas) / dt - self.vy) * (1 - exp(-30 * dt))
	end
	self.yWas = y
	-- steady = where his body is without the waves of his steps, wave = how far it is away from there now
	if self.fresh then
		self.steadyX, self.steadyY, self.steadyZ = px, y, pz
	end
	b.waveX, b.waveY, b.waveZ = px - self.steadyX, y - self.steadyY, pz - self.steadyZ
	local slow = 1 - exp(-5 * dt)
	self.steadyX, self.steadyY, self.steadyZ = self.steadyX + b.waveX * slow, self.steadyY + b.waveY * slow, self.steadyZ + b.waveZ * slow

	local Tx, Ty, Tz = px + Ux, y + Uy, pz + Uz -- middle of the chest
	J.root = CF(Tx, Ty - 3, Tz, Rx, Ux, Bx, Ry, Uy, By, Rz, Uz, Bz)
	for i = 1, 2 do
		local f, s = r, 1
		if i == 2 then
			f, s = l, -1
		end
		local hx, hy, hz = px + sx * s, y + sy * s, pz + sz * s
		local tuck = f.air and mixn(0.10, 0.26, b.run) * smooth(min(f.s, 1 - f.s) / 0.35) or 0
		local x, yy, z, rx, ry, rz, uxx, uyy, uzz, kx, ky, kz = leg(hx, hy, hz, f.x, f.z, f.yaw, f.up, tuck)
		-- the lower the belt, the more of the leg is hidden in the body. Straight on over the hip its end would come out of his back (out > 0), far out of his belly or out of his side: then that part follows the chest. So a boot in front of him gives a knee before his belly
		local out = (x + uxx - hx) * Bx + (yy + uyy - hy) * By + (z + uzz - hz) * Bz
		local aside = abs((x + uxx - Tx) * Rx + (yy + uyy - Ty) * Ry + (z + uzz - Tz) * Rz)
		-- bent low only half of it: he folds at the hip, and the thigh in front of him shows. All the way up his back he had half legs, like a dwarf
		local much = max(smooth(max(out / 0.15, (-1.2 - out) / 0.8)) * (1 - (0.5 + 0.4 * b.aslant) * b.low * (1 - b.knee)), smooth((aside - 0.85) / 0.5))
		much = max(much, s < 0 and b.low * b.knee or 0) -- on the knee all of its upper end stays inside the jacket
		f.hid = self.fresh and much or (f.hid or 0) + (much - (f.hid or 0)) * (1 - exp(-RATE * dt)) -- never from one frame to the next, or the leg jumps
		much = f.hid
		if much > 0.002 then
			local lx, ly, lz = hx - f.x, hy - f.up, hz - f.z
			local on, left = lx * Ux + ly * Uy + lz * Uz, 3.8 - lx * lx - ly * ly - lz * lz
			if left > 0 then
				local rest = (sqrt(on * on + left) - on) * much
				local spine = (s < 0 and 0.14 - 0.08 * kneel or 0.14) * min(rest, 1) * s -- a little to the spine as well
				hx, hy, hz = hx + Ux * rest - Rx * spine, hy + Uy * rest - Ry * spine, hz + Uz * rest - Rz * spine
				x, yy, z, rx, ry, rz, uxx, uyy, uzz, kx, ky, kz = leg(hx, hy, hz, f.x, f.z, f.yaw, f.up, tuck)
			end
		end
		-- no corner of its end may show on his back, over the belt: then the hip goes forward, just as far as it takes (one try, then a better one)
		local first, fore = 0, 0
		for try = 1, 2 do
			local ex, ey, ez, along = x + uxx - Tx, yy + uyy - Ty, z + uzz - Tz, uxx * Bx + uyy * By + uzz * Bz
			local stick = ex * Bx + ey * By + ez * Bz + 0.5 * (abs(rx * Bx + ry * By + rz * Bz) + abs(kx * Bx + ky * By + kz * Bz)) - (0.52 - 0.05 * b.run + (s < 0 and 0.05 * kneel or 0))
			if along < 0 then -- the boot is behind him: then it is the part at the belt that counts (not for a leg that lies on the ground)
				stick -= along * max(0, ex * Ux + ey * Uy + ez * Uz + 0.72) / max(uxx * Ux + uyy * Uy + uzz * Uz, 0.4) * clamp((along + 0.75) * 4, 0, 1)
			end
			if try == 1 then
				if stick <= 0 then
					break
				end
				first, fore = stick, stick
			else
				fore = min(fore * first / max(first - stick, 0.01), first * 2)
			end
			x, yy, z, rx, ry, rz, uxx, uyy, uzz, kx, ky, kz = leg(hx - Bx * fore, hy - By * fore, hz - Bz * fore, f.x, f.z, f.yaw, f.up, tuck)
		end
		if s < 0 and b.low > 0.02 and first == 0 then -- getting up from the knee: nor out of his shirt
			local at, half = (x + uxx - Tx) * Bx + (yy + uyy - Ty) * By + (z + uzz - Tz) * Bz, 0.5 * (abs(rx * Bx + ry * By + rz * Bz) + abs(kx * Bx + ky * By + kz * Bz)) - 0.55
			fore = -clamp(half - at, 0, max(0, -at - half)) * smooth(b.low * 3) * b.knee -- as far as there is room behind it
		end
		f.fore = self.fresh and fore or (f.fore or 0) + (fore - (f.fore or 0)) * (1 - exp(-RATE * dt))
		if f.fore ~= 0 then
			x, yy, z, rx, ry, rz, uxx, uyy, uzz, kx, ky, kz = leg(hx - Bx * f.fore, hy - By * f.fore, hz - Bz * f.fore, f.x, f.z, f.yaw, f.up, tuck)
		end
		-- on the knee the right leg lies on the ground behind him like a shin: the knee under his hip, the sole to the back, the toes down
		local lie = s > 0 and b.lie or 0
		if lie > 0.001 then
			local c, n = cos(f.yaw), sin(f.yaw)
			local e = 1 - lie
			local fx, fz = f.x, f.z
			if f.air and b.around > 0.001 and self.plan and self.plan.around then -- turning on the knee it is dragged along under his hip
				local w = smooth(f.s / 0.25) * smooth((1 - f.s) / 0.3)
				fx, fz = mixn(fx, px + sx + 1.70 * n, w), mixn(fz, pz + sz + 1.70 * c, w)
			end
			local ax, ay, az = x - uxx, yy - uyy, z - uzz -- middle of the sole
			ax, ay, az = mixn(ax, fx, lie), mixn(ay, 0.5 + f.up, lie), mixn(az, fz, lie)
			uxx, uyy, uzz = uxx * e - n * lie, uyy * e, uzz * e - c * lie
			local m = 1 / sqrt(uxx * uxx + uyy * uyy + uzz * uzz)
			uxx, uyy, uzz = uxx * m, uyy * m, uzz * m
			rx, ry, rz = rx * e + c * lie, ry * e, rz * e - n * lie
			m = rx * uxx + ry * uyy + rz * uzz
			rx, ry, rz = rx - uxx * m, ry - uyy * m, rz - uzz * m
			m = 1 / sqrt(rx * rx + ry * ry + rz * rz)
			rx, ry, rz = rx * m, ry * m, rz * m
			kx, ky, kz = ry * uzz - rz * uyy, rz * uxx - rx * uzz, rx * uyy - ry * uxx
			x, yy, z = ax + uxx, ay + uyy, az + uzz
			yy = max(yy, abs(uyy) + 0.5 * (abs(ry) + abs(ky)) + f.up)
		end
		x, yy, z = x - Tx, yy - Ty, z - Tz
		local cf = CF(x * Rx + yy * Ry + z * Rz, x * Ux + yy * Uy + z * Uz, x * Bx + yy * By + z * Bz,
			Rx * rx + Ry * ry + Rz * rz, Rx * uxx + Ry * uyy + Rz * uzz, Rx * kx + Ry * ky + Rz * kz,
			Ux * rx + Uy * ry + Uz * rz, Ux * uxx + Uy * uyy + Uz * uzz, Ux * kx + Uy * ky + Uz * kz,
			Bx * rx + By * ry + Bz * rz, Bx * uxx + By * uyy + Bz * uzz, Bx * kx + By * ky + Bz * kz)
		-- down on the knee and up again a stiff block has to turn over fast: it takes some frames for it
		local want = (b.low > 0.02 and (f.air or self.plan and s > 0)) and 1 or 0
		f.soft = self.fresh and 0 or max(want, (f.soft or 0) - dt / (s > 0 and 0.15 or 0.08)) -- the left one stands inside the jacket: it has to go with the chest at once
		if f.soft > 0 and f.cf then
			local goal = cf * V3(0, -1, 0)
			cf = f.cf:Lerp(cf, mixn(1, 1 - exp(-SOFT * dt), f.soft))
			cf = cf + (goal - cf * V3(0, -1, 0)) * (f.air and clamp((f.s - 0.55) / 0.4, 0, 1) or 1) -- only the block turns slower, the sole comes down where it belongs
			local w = J.root * cf -- its lowest corner stays over the ground
			local r1, u1, k1 = w.RightVector.Y, w.UpVector.Y, w.LookVector.Y
			local deep = (f.air and 0.02 or 0) - (w.Y + 3 - abs(u1) - 0.5 * (abs(r1) + abs(k1)))
			if deep > 0 then
				cf = cf + V3(Ry, Uy, By) * deep
			end
		end
		f.cf = cf
		J[s > 0 and "rh" or "lh"] = cf
	end
end

-- ----- head: level, it does not care much what the body does -----
function Life:head(dt, b, J)
	local up, cy, n, kneel, face = b.up, b.cy, self.punch, b.kneel, b.face
	local dash = b.run * b.amp -- running his head goes forward and down with every step
	-- how far the gun is turned away from the chest. It sits right of his eyes and under them: the barrel turns in until it really points at the target, not beside it
	local m, mark, inY, inP = self.muz, b.mark, 0, 0
	if mark and m and not b.rt then
		local dx, dz = mark.X - m.X, mark.Z - m.Z
		inY, inP = clamp(wrap(atan2(-dx, -dz) - b.twist), -0.35, 0.35), clamp(atan2(mark.Y - m.Y, max(sqrt(dx * dx + dz * dz), 2)) - b.look, -0.35, 0.35)
	end
	b.inP = go(self.inP, inP * up, K.glance)
	local kit = self.kit
	b.rel = clamp(wrap(b.twist + go(self.inY, inY * up, K.glance) - face), -kit.right, kit.left) * b.butt * (1 - b.work) -- only in the shoulder it turns to the target
	local ahead = go(self.ahead, b.steps * 0.85 * b.turn / (abs(b.turn) + 0.5), K.ahead) -- he looks where he turns to before he turns
	local yaw = cy + clamp(ahead + wrap(b.twist * b.eyesOn + wrap(face + 0.24 - b.twist * b.eyesOn) * b.busy + b.eyeY + b.ny - n.y * 0.2 + b.t2 * 0.010 + b.sHeadY - cy), mixn(-FACE, b.rel - 0.4, up), mixn(FACE, b.rel + 0.4, up)) -- aiming his cheek stays with the stock
	local pitch = b.look + b.eyeP + mixn(self.chin, 0, max(up, b.half)) + b.rh * 0.6 + b.thud * 0.2 + b.breath * 0.006 + b.t1 * 0.006 - 0.14 * dash * (1 - b.eyesOn * 0.4) + b.sHeadX - (0.12 - 0.12 * b.edgeUp) * b.hide * kneel * (1 - b.work)
	local roll = mixn(self.tiltHead, mixn(-0.13, -0.10, kneel) * kit.cheek, up * (1 - b.work)) - b.eyeY * 0.10 + b.sHeadZ - n.x * 0.3
	-- thrown by a hit: a tilt along the bullet
	local c, s = cos(yaw), sin(yaw)
	pitch += b.nz * c + b.nx * s
	roll += b.nz * s - b.nx * c
	b.inv = J.root.Rotation:Inverse()
	local cheek = up * (1 - b.work) * kit.cheek -- aiming his cheek lies on the stock, he looks along the rifle and not over it
	J.neck = NECK * CF(CFrame.Angles(0, b.rel, 0) * V3(0.09 * cheek, -0.07 * cheek, -0.13 * cheek) + V3(0, (-0.03 - 0.6 * clamp(b.waveY, -0.07, 0.07)) * dash - 0.02 * b.jolt * cheek, 0.02 * b.jolt * cheek - 0.10 * dash)) * b.inv * CFrame.fromOrientation(pitch, yaw, roll) * HEAD
end

-- ----- gun and arms: the gun first, then the arms are laid from the shoulders to it -----
local function under(c, ty, u, v, w) -- how deep the lowest corner of an arm is in the ground
	local x, y, z, ax, ex, cx, ay, ey, cy, az, ez, cz = c:GetComponents()
	return 0.04 - 3 - ty - u * x - v * y - w * z + abs(u * ex + v * ey + w * ez) + 0.5 * (abs(u * ax + v * ay + w * az) + abs(u * cx + v * cy + w * cz))
end
local function inside(c, hand, side) -- no corner of an upper arm may come through his back: then the elbow goes out and forward. side: 1 = right arm, -1 = left
	local x, y, z, ax, ex, cx, _, ey, _, az, ez, cz = c:GetComponents()
	local out = 0
	for i = -0.5, 0.5 do
		for k = -0.5, 0.5 do
			local free = 1 - side * (x + ex + ax * i + cx * k)
			if free > 0 then
				out = max(out, (z + ez + az * i + cz * k - 0.47) * smooth(free / 0.35))
			end
		end
	end
	return out > 0 and arm(V3(x + ex + side * out * 1.2, y + ey, z + ez - out), hand) or c
end
local function behind(back, hand, x) -- a hand that comes close to the elbow must not turn the arm inside out: then the elbow goes back, behind the shoulder
	local k = (1.3 - (hand - back).Magnitude) / 0.7
	return k > 0 and back:Lerp(V3(x, 0, 1.2), smooth(k)) or back
end
local function clear(c, gun, stock) -- how far the right arm has to go back behind the rifle, so that it does not cut it
	local gx, gy, gz, _, xy, xz, _, yy, yz, zx, zy, zz = (c:Inverse() * gun):GetComponents()
	local thick, out = 0.5 + 0.11 * abs(zx) + 0.19 * abs(zy), 0
	for i = 1, 7 do
		local p = stock[i]
		local y, z = p[1], p[2]
		local deep = gz + zy * y + zz * z + thick
		if deep > out then
			out = max(out, min(deep, 2 * (0.6 - abs(gx + xy * y + xz * z)), 2 * (1.05 - abs(gy + yy * y + yz * z))))
		end
	end
	return out
end
function Life:hands(dt, b, J)
	local cy, up, work, look, face, rel, rt, rw = b.cy, b.up, b.work, b.look + b.inP, b.face, b.rel, b.rt, b.rw
	local kit, R, long = self.kit, b.R, b.long
	local pl = self.play
	local sc, pt, pw = pl and pl.sc, b.pt, b.pw
	local st, butt = mix(b.st, R.strike and kit.STRIKE or mix(kit.WORK, kit.WORKLOW, b.low), work), b.butt * (1 - work) -- butt = so much of the stock is in the shoulder
	if sc and sc.up then
		local k = sc.up:at(pt) * pw
		st, butt = mix(st, kit.AIM, k), butt + (1 - butt) * k
	end
	if sc and sc.work then
		local k = sc.work:at(pt) * pw
		st, butt = mix(st, WORK, k), butt * (1 - k)
	end
	local turns = kit.round and 4 * butt * (1 - butt) or 0
	-- it is heavy: it stays behind when the chest turns, sinks when he comes down on a boot
	local heavy, gy, gp, gr = b.calm * (1 - work) * (1 - 0.7 * b.low), self.gy, self.gp, self.gr
	local tight = 1 - 0.8 * clamp(self.port.p, 0, 1) -- running it is pressed against him, both arms are short: it does not swing out in a corner
	gy.p = clamp(gy.p - (wrap(cy - (self.cyWas or cy)) + b.turn * dt) * mixn(0.05, 0.24, heavy) * tight, -0.08, 0.22) -- to his right only a little: that elbow is at his ribs already
	self.cyWas = cy
	go(gy, heavy * clamp(b.eyeY + b.sHeadY * 0.7, -1.1, 1.1) * 0.09 * tight, heavy > 0.5 and K.sway or K.firm) -- the rifle follows the eyes a little, and later
	go(gp, clamp(-self.vy * mixn(0.006, 0.024, heavy), -0.06, 0.06), K.dip)
	go(gr, b.k[6] * mixn(0.1, 0.8, heavy), K.roll)
	local kx, ky, kz = 0, 0, 0
	if self.sore > 0 then -- knocked by a hit
		local v = self.gun_
		kx, ky, kz = v.x - self.ache.gun, v.y, v.z
	end
	if up > 0.05 then -- nobody holds it like a machine: it wanders a little, stays behind when he sets off, sinks when he drops on the knee or gets up
		local ax, az = self.ux - self.wx, self.uz - self.wz
		kx += (b.t1 * 0.003 * (1 - self.hot) - clamp(ax * b.sf + az * b.cf, -8, 8) * -0.004 - b.bump * 0.15) * up
		ky += (b.t2 * 0.004 * (1 - self.hot) + clamp(ax * b.cf - az * b.sf, -8, 8) * 0.005) * up
	end
	if b.low * b.knee > 0.01 then -- behind cover the muzzle comes over the edge first and goes down last, not through the crate
		kx += max(4 * b.low * (1 - b.low) * (1 - up), 6.75 * up * (1 - up) * (1 - up) * b.low) * b.knee * 0.70
	end
	if sc and sc.aim then -- he follows his eyes with the gun
		rel += (clamp(wrap(b.twist - face), 0, kit.left) * sc.up:at(pt) + sc.aim:at(pt) * pl.mir * RAD) * pw
	end
	-- up and down around the shoulders
	local lift = CFrame.Angles(look * (0.30 * (1 - b.hide * b.kneel) + 0.70 * up) * 0.90 + b.kick * self.jolt * kit.jump * up + b.climb * up + b.breath * mixn(0.006, 0.014, heavy) + self.carry * heavy + (gp.p + kx) * (1 - 0.55 * work), gy.p + ky + b.aside * up, gr.p + kz)
	local far = b.kick * self.jolt * kit.back + max(0, look) * 0.34 * up
	if far > 0.001 then
		lift *= CF(0, 0, far)
	end
	-- the barrel keeps its place in the world: on the target all of it, else half of what the chest does goes into it. Then it turns to the target, around his neck
	local firm = mixn(mixn(0.80, 0.95, max(up, b.low)), 0.35, work)
	lift = CFrame.identity:Lerp(b.inv * CFrame.Angles(0, face, 0) * CFrame.Angles(look * 0.10 - st.lean, 0, 0), firm) * CFrame.Angles(0, rel, 0) * lift
	-- every step goes through his arms: the rifle sinks a moment after the hips and comes up again. In a run hard, walking just to be seen
	local jolt = b.amp * (1 - work) * (1 - up) * mixn(0.055 * (1 - b.low), 0.04, b.run) * (0.5 - b.lag)
	local bend = BREAST * lift * CFrame.Angles(0, -rel, 0) * BREAST_ -- for the shoulders: only up and down
	if kit.one then
		lift = SHOULDER * CFrame.Angles(0, 0.07 * up, 0) * lift * SHOULDER_ -- one arm turns around its own shoulder
	else
		lift = BREAST * lift * BREAST_
	end
	local gun = lift * st.gun + V3(0, jolt, jolt * 0.25)
	-- the arms take most of what hips and chest do with every step: the rifle glides along where the body is on average
	local much = -clamp(b.amp, 0, 1) * (1 - work) * mixn(mixn(0.3, 0.7, up), 0.7, b.run)
	if much < -0.01 then
		gun += b.inv * V3(clamp(b.waveX, -0.09, 0.09) * much, clamp(b.waveY, -0.09, 0.09) * much, clamp(b.waveZ, -0.09, 0.09) * much)
	end
	if rt then
		gun = CF(R.gunP(rt, long) * rw) * gun * Moves.turn(R.gunR(rt, long) * rw)
	end
	if abs(b.drop) + self.ache.ra > 0.002 then
		gun += SINK * (b.drop + self.ache.ra)
	end
	if sc then
		if sc.gunR then
			gun *= Moves.turn(sc.gunR:at(pt) * pw)
		end
		if sc.gunP then
			gun += sc.gunP:at(pt) * pw
		end
	end
	local shrug = V3(0, b.breath * 0.036 - b.thud * 0.6 * heavy + abs(b.rh) * 0.5 + b.shy * 0.10 + (sc and sc.shrug and sc.shrug:at(pt) * pw or 0), 0)
	local er, el = st.er:Lerp(bend * st.er, 0.5) + shrug, st.el:Lerp(bend * st.el, 0.7) + shrug -- the shoulders give a part of what the gun does
	if up > 0.05 then
		er += V3(0, -0.09, 0.08) * (b.jolt * up) -- the stock hits this one
	end
	if up < 0.9 then -- the muzzle never scrapes over the floor: he tips it up in time
		local low = 0.50 - (J.root * (gun * kit.tip)).Y - 3
		if low > 0 then
			gun = gun * CF(st.hr) * CFrame.Angles(low * low / (low + 0.35) * 0.42, 0, 0) * CF(-st.hr)
		end
	end
	local close = max(min(up * 4, 1), b.half, clamp(self.sore, 0, 1))
	if close > 0 then -- knocked or turned far to the side the gun never comes into his chest
		local near = (kit.one and 0 or 1.40) - (gun * st.hr - V3(1.45, 0.3, 0.2)).Magnitude
		if near > 0 then
			gun += V3(-0.2, 0, -1.3) * near * close
		end
	end
	if turns > 0.002 then
		er += ELBOW * turns
	end
	local hr, hl, newMag, oldTilt = gun * (turns > 0.002 and st.hr + ROUND * turns or st.hr), gun * (b.pump > 0 and st.hl + V3(0, 0, 0.55 * b.pump) or st.hl), nil, nil
	if kit.one then
		local off = hr - er
		local far = off.Magnitude
		if far < 1.5 and work < 0.99 then -- on the way from down to up the arm goes round, it does not get shorter
			off *= (1.5 / max(far, 0.4) - 1) * (1 - work)
			gun += off
			hr += off
		end
		-- the other arm is free: it hangs and swings with his steps, in a run more. Aiming it stays a little away from him
		local a = 0.10 + 0.10 * up + b.amp * mixn(0.40, 0.85, b.run) * cos(TAU * (self.ph - 0.05)) + 0.35 * b.run * b.amp - st.lean * 0.6
		local side = 0.05 + 0.07 * up + 0.06 * b.low
		hl = (V3(-1.5 - side * 1.55, 0.50, 0.02) + shrug + V3(0, -cos(a) * 1.55, -sin(a) * 1.55)):Lerp(hl, work)
		el = (JL + shrug):Lerp(el, work)
	end
	if sc then
		if sc.left then
			hl = hl:Lerp(gun * sc.left:at(pt), pw)
		end
		if sc.right then
			hr = hr:Lerp(gun * sc.right:at(pt), pw)
		end
		if sc.pull then
			er = er:Lerp(PULL, sc.pull:at(pt) * pw)
		end
	end
	if rt then
		local a, c, d, e
		a, c, d, e, newMag, oldTilt = R.hands(rt, gun, hr, hl, er, el, long)
		hr, hl, er, el = hr:Lerp(a, rw), hl:Lerp(c, rw), er:Lerp(d, rw), el:Lerp(e, rw)
		if not b.live then
			newMag, oldTilt = nil, nil -- cut short: the magazine is in the gun again
		end
	end
	if b.letGo > 0.01 then -- the hit arm loses the gun for a moment
		hl += LETGO * b.letGo
	end
	er, el = behind(er, hr, 1.5), behind(el, hl, -1.5)
	local rs, ls = arm(er, hr), arm(el, hl)
	if b.low > 0.3 then -- down there the ground is close: no corner of an arm goes into it
		local _, ty, _, _, _, _, u, v, w = J.root:GetComponents() -- u, v, w = the way up, seen from the chest
		local deep = under(rs, ty, u, v, w)
		if deep > 0 then -- the right one is the gun: all of it goes up
			local rise = V3(u * deep, v * deep, w * deep)
			rs, gun, hl = rs + rise, gun + rise, hl + rise
			if newMag then
				newMag += rise
			end
			ls = arm(el, hl)
		end
		for _ = 1, 2 do
			deep = under(ls, ty, u, v, w)
			if deep <= 0 then
				break
			end
			local rise, top = V3(u * deep, v * deep, w * deep), ls * V3(0, 1, 0)
			if (top - hl):Dot(V3(u, v, w)) > 0 then -- the hand is the lowest
				hl += rise
				if newMag then
					newMag += rise
				end
			else
				el = top + rise
			end
			ls = arm(el, hl)
		end
	end
	local free = not kit.stock and 0 or rt and 1 - R.right(rt) or sc and sc.pull and 1 - sc.pull:at(pt) * pw or 1 -- not while that hand is at the bolt
	for _ = 1, 2 do
		local away = free > 0.01 and clear(rs, gun, kit.stock) * free or 0
		if away < 0.004 then
			break
		end
		local back = rs:VectorToWorldSpace(V3(0, 0, away))
		er, hr = er + back * 0.7, hr + back
		rs = arm(er, hr)
	end
	rs = inside(rs, hr, 1)
	if (self.sore > 0 or self.port.p > 0.05) and not rt then
		ls = inside(ls, hl, -1)
	end
	J.rs, J.ls, J.gun, J.newMag, J.oldTilt = rs, ls, rs:Inverse() * gun, newMag, oldTilt
	self.muz = J.root * (gun * kit.tip)
end

-- ----- which small scene now, and what it does to head, chest and hips -----
function Life:start(name) -- also for the lab: plays this one at once
	local sc = SCENE[name]
	self.play = { sc = sc, name = name, t = 0, w = 1, speed = self:dice(0.92, 1.08), mir = sc.mirror and self:dice(0, 1) < 0.5 and -1 or 1 }
	if not sc.eyes then
		self:turnTo(0, 0, LOOKS.slow, 0.8)
		self.lookAt = sc.len + self:dice(0, 1.5)
	end
end
function Life:scene(dt, b)
	b.sHeadX, b.sHeadY, b.sHeadZ, b.sChestX, b.sChestY, b.sChestZ, b.sHipX, b.sHipY, b.sHipZ, b.pt, b.pw, b.sBody = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	if b.rt then -- reloading his eyes and his chest go with the hands
		local w = RAD * b.rw
		local h = b.R.head(b.rt, b.long)
		b.sHeadX, b.sHeadY, b.sHeadZ = (h.X - 16 * b.busy) * w, h.Y * w, (h.Z - 3 * b.busy) * w
		h = b.R.body(b.rt, b.long)
		local x, y, z = h.X, h.Y, h.Z
		local calm = 1 - 0.7 * b.kneel -- on the knee the front leg stands inside the jacket: there the chest keeps still
		b.sChestX, b.sChestY, b.sChestZ = x * w * calm, y * w * calm, z * w * calm
		b.sHipZ = -0.06 * b.work * b.kneel
	end
	local pl, state = self.play, b.state
	-- hidden behind something: now and then the eyes come over the edge
	local edge = self.edge
	if b.kneel > 0.9 and b.hide > 0.9 and not b.rt then
		self.edgeAt -= dt
		if self.edgeAt <= 0 then
			local over = edge.goal < 0.5
			edge:to(over and 1 or 0, over and 0.55 or 0.40)
			self.edgeAt = over and self:dice(1.1, 2.0) or self:dice(2.2, 5.0)
		end
	elseif edge.goal > 0 then
		edge:to(0, 0.35)
		self.edgeAt = 1.6
	end
	b.edgeUp = clamp(edge:step(dt), 0, 1)
	-- listening: an ear goes to the noise
	local ear = go(self.ear, state == "suspicious" and 1 or 0, K.ear)
	self.heard = state == "suspicious" and self.since or self.heard + dt
	if ear > 0.004 then
		local w = RAD * ear
		local x, y, z = LISTEN.head:xyz(self.heard)
		b.sHeadX, b.sHeadY, b.sHeadZ = b.sHeadX + x * w, b.sHeadY + y * w, b.sHeadZ + z * w
		x, y, z = LISTEN.chest:xyz(self.heard)
		b.sChestX, b.sChestY, b.sChestZ = b.sChestX + x * w, b.sChestY + y * w, b.sChestZ + z * w
	end
	if pl then
		pl.t += dt * pl.speed
		if state ~= "calm" or b.ready then
			pl.w -= dt / 0.2 -- something is going on: hands back to the gun
		elseif b.go and not pl.sc.walk or b.low > 0.05 then
			pl.w -= dt / 0.4
		end
		if pl.t >= pl.sc.len or pl.w <= 0 then
			self.play, self.playAt = nil, self:dice(5, 13)
			return
		end
	elseif state == "calm" and b.low < 0.05 and not b.ready and (self.rest > 1.5 or b.go) then
		self.playAt -= dt * (b.go and 0.6 or 1)
		if self.playAt > 0 then
			return
		end
		local bag = self.bag -- like cards: none comes again before he has done all the others
		if #bag == 0 then
			for i, n in ipairs(self.names) do
				bag[i] = n
			end
		end
		self.playAt = 1
		local i = floor(self:dice(1, #bag + 0.999))
		if b.go and not SCENE[bag[i]].walk then
			return -- this one needs him standing, maybe another one in a second
		end
		self:start(table.remove(bag, i))
		pl = self.play
	else
		return
	end
	local sc, t, w, mir = pl.sc, max(0, pl.t), smooth(pl.w), pl.mir
	b.pt, b.pw = t, w
	if sc.hips then
		local x, y, z = sc.hips:xyz(t)
		b.sHipX, b.sHipY, b.sHipZ = x * mir * w, y * w, z * w
	end
	w *= RAD
	if sc.body then
		b.sBody = sc.body:at(t) * mir * w
	elseif sc.up then
		b.sBody = -self.kit.aslant * smooth(pl.w) * clamp(sc.up:at(min(t + 0.3, sc.len)) * 1.1, 0, 1) -- the gun comes up: he stands sideways to it
	end
	if sc.head then
		local x, y, z = sc.head:xyz(t)
		b.sHeadX, b.sHeadY, b.sHeadZ = b.sHeadX + x * w, b.sHeadY + y * mir * w, b.sHeadZ + z * mir * w
	end
	if sc.chest then
		local x, y, z = sc.chest:xyz(t)
		b.sChestX, b.sChestY, b.sChestZ = b.sChestX + x * w, b.sChestY + y * mir * w, b.sChestZ + z * mir * w
	end
end

-- ===== he is hit and lives =====
-- part = which block, dir = where the bullet flies (space of his feet), power = 1 rifle, 0.6 pistol, 3 shotgun.
-- The bullet pushes the place it hits: a hit shoulder is thrown back, a leg gives way, the head snaps. 0.3 s later more than half of it is back, the rest stays until 0.8: the arm hangs, the leg is short, the chest is bent, the gun is low.
-- On the knee it moves him less, he folds more. Never twice the same: how hard, a bit where to, which way he turns
function Life:flinch(part, dir, power)
	self.sore = 2.5
	local luck = self:dice(0.76, 1.28)
	if self.lucky and abs(luck - self.lucky) < 0.12 then
		luck = luck > 1.02 and luck - 0.2 or luck + 0.2
	end
	self.lucky = luck
	local k = clamp(power or 1, 0.3, 3) ^ 0.55 * luck -- three times the power does not move him three times as far
	self.other = self.other == nil and self:dice(0, 1) < 0.5 or not self.other -- the shoulder that goes back: once this one, once that one
	local aside = self:dice(0.05, 0.26) * (self.other and 1 or -1)
	local ca, sa = cos(aside), sin(aside)
	local x, z = dir.X * ca - dir.Z * sa, dir.Z * ca + dir.X * sa
	local cy, kneel = self.cyWas or 0, self.b.kneel or 0
	local c, s = cos(cy), sin(cy)
	local arm_, leg_, head = part == "Right Arm" and 1 or part == "Left Arm" and -1 or 0, part == "Right Leg" and 1 or part == "Left Leg" and -1 or 0, part == "Head"
	local lever = arm_ ~= 0 and arm_ * 1.4 or leg_ ~= 0 and 0 or (self.other and 1 or -1) * self:dice(0.45, 0.85) -- how far beside the spine
	local twist = (-lever * s * x - lever * c * z) * (head and 0.05 or 0.34)
	local shove, tilt = (head and 0.12 or leg_ ~= 0 and 0.10 or 0.17) * (1 - 0.8 * kneel), head and 0.10 or leg_ ~= 0 and -0.05 or 0.14
	local side = x * c - z * s -- to the right, seen from the chest
	-- straight back is what the one who shot sees least. So the side that was hit drops and he goes across the way of the bullet, over that side: 9 degrees, a quarter of a stud
	local n = 1 / max(sqrt(x * x + z * z), 0.05)
	local wx, wz, falls = z * n, -x * n, arm_ ~= 0 and arm_ or leg_ ~= 0 and leg_ or self.other and 1 or -1
	if (wx * c - wz * s) * falls < 0 then
		wx, wz = -wx, -wz
	end
	local over, dip = (head and 0.05 or leg_ ~= 0 and 0.08 or arm_ ~= 0 and 0.18 or 0.22) * (1 - 0.35 * kneel), head and 0.03 or leg_ ~= 0 and 0 or arm_ ~= 0 and 0.12 or 0.145
	throw(self.hips_, K.hurtHips, (x * shove * 0.65 + wx * over * 0.8) * k, 0, (z * shove * 0.65 + wz * over * 0.8) * k, 0.8)
	throw(self.chest_, K.hurtChest, (x * tilt * 0.75 + wx * dip * 0.85) * k, twist * k, (z * tilt * 0.75 + wz * dip * 0.85) * k, 0.7)
	-- the head comes after the chest, or takes it all
	local whip = head and 0.62 or 0.14
	throw(self.head_, K.hurtHead, x * whip * k * 0.8, (head and self:dice(-0.3, 0.3) or twist * 0.5) * k, z * whip * k * 0.8, 1)
	if not head and leg_ == 0 then
		self.lateAt, self.lateX, self.lateZ = 0.028, wx * 0.24 * k, wz * 0.24 * k
	end
	self.give.v += (head and 0.45 or leg_ ~= 0 and 1.0 or 0.32) * k * K.hurtKnee.hit
	if leg_ ~= 0 then -- he sinks over the leg that gives in
		local h = self.hip.p
		self.chest_.vx += (leg_ * cos(h) * 0.16 - sin(h) * 0.11) * k * K.hurtChest.hit
		self.chest_.vz += (-leg_ * sin(h) * 0.16 - cos(h) * 0.11) * k * K.hurtChest.hit
	end
	-- the gun is knocked off, the hit hand lets go a little
	throw(self.gun_, K.hurtGun, (arm_ == 1 and -0.08 or 0) * k, (-0.17 * side + self:dice(-0.07, 0.07)) * k, (0.13 * side + self:dice(-0.06, 0.06)) * k, 0.6)
	self.drop.v += (arm_ == 1 and 1 or 0.25) * k * K.hurtGun.hit
	if arm_ == -1 then
		self.letGo.v += min(1, 0.95 * k) * K.letGo.hit
	end
	-- what stays: 1 2 hips, 3 4 chest, 5 6 7 head, 8 barrel hangs, 9 right arm hangs, 10 bent, 11 hips low, 12 left arm hangs, 13 leans over the hit leg
	local pain = self.pain
	if not pain then
		pain = { t = 0, v = table.create(13, 0), s = {} }
		for i = 1, 13 do
			pain.s[i] = num()
		end
		self.pain = pain
	end
	local w, v = min(k, 1.5), pain.v
	pain.t, self.hung = 0, self.ache.gun
	local stays = 0.42 * (1 + 0.8 * kneel)
	v[1], v[2] = (x * shove + wx * over * 0.8) * w * stays, (z * shove + wz * over * 0.8) * w * stays
	v[3], v[4] = (x * tilt + wx * dip) * w * (stays - 0.10), (z * tilt + wz * dip) * w * (stays - 0.10)
	v[5], v[6], v[7] = x * whip * w * 0.28, z * whip * w * 0.28, head and (abs(side) > 0.3 and -side or self.other and 1 or -1) * 0.42 * w or 0
	v[8], v[9] = rad(arm_ == 1 and 17 or 14) * min(w, 1.25), arm_ == 1 and 0.62 * w or 0
	v[10] = rad(arm_ == 0 and leg_ == 0 and not head and 3.5 or 2) * w
	v[11], v[12], v[13] = (leg_ ~= 0 and 0.12 or 0.06) * w * (1 - 0.7 * kneel), arm_ == -1 and 0.36 * w or 0, leg_ * 0.13 * w * (1 - 0.5 * kneel)
	-- always a step to catch himself
	if not self.go and kneel < 0.2 then
		n = 0.24 * k * (leg_ ~= 0 and 0.8 or 1)
		self.sx, self.sz, self.wait, self.stay, self.catch = x * n + wx * over * k, z * n + wz * over * k, 0, 0.25, true
	end
	self.shy.v += 0.35 * k * K.shy.hit
end

return Life
