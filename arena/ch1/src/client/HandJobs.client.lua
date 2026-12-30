--!optimize 2
-- THE HIT: my hands do things (StarterPlayerScripts). Take, open, press, pull, unlock, lift, cut, plant, knock, search: a short real way of the hand to the thing, it touches it in one exact picture, and only then it happens.
-- Nobody has to call this. The first time a word of Use is seen (Use.changed) it gets its hands (Use.hook) by its verb. A use with the attribute Hands = false, a verb without a line in VERB, or an id that somebody else hooks later stays alone.
-- For scenes and other scripts: RS.HandJob (BindableFunction, client): HandJob:Invoke("TAKE", { at = Vector3 | part, seconds, done = function }) -> true when the hands go now
-- Player attribute Carry = "bag" (server) : a heavy bag hangs on my left shoulder, I walk slower and can not run. One hand stays free for the gun
-- The hands start and end exactly at Arms.rest, a tool is put away first (Control does it), he may walk meanwhile. Everything can be let go early: back in a quarter of a second
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Motion = require(RS:WaitForChild("GunMotion"))
local Control = require(RS:WaitForChild("Control"))
local Arms = require(RS:WaitForChild("Arms"))
local Use = require(RS:WaitForChild("Use"))
local Places = require(RS:WaitForChild("Places"))
local Duel = require(RS:WaitForChild("Duel"))
local KnifeJobs = require(RS:WaitForChild("KnifeJobs"))
local KnifeModel = require(RS:WaitForChild("KnifeModel"))
local Foley = require(RS:WaitForChild("Foley"))

local player = Players.LocalPlayer
local V3, CF, ZERO, FLAT = Vector3.new, CFrame.new, Vector3.zero, Vector3.new(1, 0, 1)
local at, smooth = Motion.at, Motion.smooth
local min, max, clamp, sin, rad = math.min, math.max, math.clamp, math.sin, math.rad
local HALF = Arms.SIZE.Y / 2
local ARM = 2.35 -- so far from the eye the end of a stretched arm is. What lies farther away is touched by a hand that is drawn so much farther and bigger: on the screen it is the same
local STEP, NEAR = 1.7, 2.9 -- he steps at most so far toward it, until he is so near
local ELBOW = { R = V3(1.75, -1.55, 0.35), L = V3(-1.75, -1.55, 0.35) } -- wide apart: the arms come from the lower corners, not like a tent out of the middle (user, 2026-12-30)

-- ===== the ways of the hands =====
-- on = 0 at rest, 1 at the thing. off = studs beside that (as my eyes see it: right, up, back). turn = the hand turns (degrees). look = my view goes along (degrees, only a little)
-- touch = here the hand has it (done). A held one waits at `hold` until the time is over, work(q, t) moves both hands meanwhile (q = 0 to 1), and goes on from there
local function N(...)
	return { ... }
end
local GONE = N({ 0, 0 }, { 9, 0 })
local JOB = {
	take = { -- out in an arc, closes, back past the lower edge of the picture
		touch = 0.28, length = 0.86, sound = { "cloth_grab", 0.35 },
		R = { on = N({ 0, 0 }, { 0.28, 1 }, { 0.36, 1 }, { 0.62, 0 }), off = N({ 0, ZERO }, { 0.14, V3(0.10, 0.12, 0.06) }, { 0.28, ZERO }, { 0.36, V3(0, -0.02, 0.03) }, { 0.60, V3(-0.12, -0.95, 0.30) }, { 0.86, ZERO, "rest" }), turn = N({ 0, 0 }, { 0.28, -12 }, { 0.36, 8 }, { 0.62, 14 }, { 0.84, 0 }) },
		L = { off = N({ 0, ZERO }, { 0.28, V3(-0.07, -0.10, 0.05) }, { 0.86, ZERO, "rest" }) },
		look = N({ 0, ZERO }, { 0.28, V3(-1.5, 0, 0.2) }, { 0.80, ZERO, "rest" }),
	},
	press = { -- a switch, a button: he aims, the finger goes in, stays a moment, away
		touch = 0.30, length = 0.82, sound = { "hand_metal", 0.12 },
		R = { on = N({ 0, 0 }, { 0.24, 0.96 }, { 0.44, 1 }, { 0.80, 0, "rest" }), off = N({ 0, ZERO }, { 0.12, V3(0.10, 0.02, 0.06) }, { 0.22, V3(0.02, 0.01, 0.13) }, { 0.30, V3(0, 0, -0.03), "hit" }, { 0.40, V3(0, -0.02, -0.01) }, { 0.52, V3(0.04, -0.04, 0.14) }, { 0.82, ZERO, "rest" }), turn = N({ 0, 0 }, { 0.22, -16 }, { 0.30, -8, "hit" }, { 0.44, -10 }, { 0.80, 0 }) },
		look = N({ 0, ZERO }, { 0.24, V3(-0.4, -0.3, 0) }, { 0.32, V3(-0.8, -0.3, 0.1) }, { 0.78, ZERO }),
	},
	pull = { -- a lever or a cord: up to it, closes round it, his weight pulls it down, it snaps, he lets go
		touch = 0.56, length = 1.10, sound = { "hand_metal", 0.10 },
		R = { on = N({ 0, 0 }, { 0.26, 1 }, { 0.70, 1 }, { 1.06, 0, "rest" }), off = N({ 0, ZERO }, { 0.14, V3(0.12, 0.10, 0.10) }, { 0.26, V3(0, 0.01, 0.02), "rest" }, { 0.36, ZERO, "rest" }, { 0.56, V3(0.02, -0.62, 0.16), "hit" }, { 0.62, V3(0.02, -0.57, 0.15) }, { 0.70, V3(0.03, -0.60, 0.17) }, { 1.10, ZERO, "rest" }), turn = N({ 0, 0 }, { 0.26, -18 }, { 0.36, -6 }, { 0.56, 14, "hit" }, { 1.06, 0 }) },
		L = { off = N({ 0, ZERO }, { 0.36, V3(-0.04, 0.05, 0) }, { 0.56, V3(-0.06, -0.12, 0.05) }, { 1.10, ZERO, "rest" }) },
		look = N({ 0, ZERO }, { 0.28, V3(1.2, -0.2, 0) }, { 0.36, V3(1.4, -0.2, 0) }, { 0.57, V3(-1.8, 0.2, 0.7), "hit" }, { 0.70, V3(-1.3, 0.1, 0.4) }, { 1.05, ZERO }),
	},
	open = { -- the hand on the handle, the handle goes down, then his weight goes with the door and the hand slides off it
		touch = 0.42, length = 1.24, sound = { "hand_metal", 0.30 },
		R = { on = N({ 0, 0 }, { 0.30, 1 }, { 0.84, 1 }, { 1.22, 0, "rest" }), off = N({ 0, ZERO }, { 0.15, V3(0.14, 0.12, 0.10) }, { 0.30, V3(0, 0.03, 0) }, { 0.35, V3(0, 0.03, -0.01) }, { 0.43, V3(-0.01, -0.13, 0.01), "hit" }, { 0.50, V3(-0.01, -0.12, 0) }, { 0.84, V3(-0.16, -0.10, -0.85) }, { 0.98, V3(-0.04, -0.34, -0.45) }, { 1.24, ZERO, "rest" }), turn = N({ 0, 0 }, { 0.30, -20 }, { 0.43, 16, "hit" }, { 0.84, 4 }, { 1.20, 0 }) },
		L = { off = N({ 0, ZERO }, { 0.45, V3(-0.05, 0.02, 0.02) }, { 0.84, V3(-0.08, -0.10, 0.06) }, { 1.24, ZERO, "rest" }) },
		look = N({ 0, ZERO }, { 0.30, V3(-1.0, 0.5, 0) }, { 0.44, V3(-1.5, 0.5, 0.2) }, { 0.80, V3(-0.2, 0.7, 0.7) }, { 1.20, ZERO }),
	},
	slide = { -- the hand in the grip, a short tug until it gives, then it runs and he goes with it
		touch = 0.40, length = 1.30, sound = { "hand_metal", 0.30 },
		R = { on = N({ 0, 0 }, { 0.28, 1 }, { 0.92, 1 }, { 1.28, 0, "rest" }), off = N({ 0, ZERO }, { 0.14, V3(0.14, 0.08, 0.10) }, { 0.28, ZERO }, { 0.36, V3(0.03, 0, 0.02) }, { 0.44, V3(-0.10, -0.01, 0.02) }, { 0.90, V3(-0.98, -0.04, 0.06) }, { 0.98, V3(-1.0, -0.05, 0.10) }, { 1.30, ZERO, "rest" }), turn = N({ 0, 0 }, { 0.28, -24 }, { 0.90, -8 }, { 1.24, 0 }) },
		look = N({ 0, ZERO }, { 0.28, V3(-0.6, 0.3, 0) }, { 0.40, V3(-0.7, -0.3, -0.3) }, { 0.88, V3(-0.4, 1.4, 0.8) }, { 1.26, ZERO }),
	},
	put = { -- it comes up from below in his hand, stands, he lets go
		touch = 0.34, length = 0.84, sound = { "prop_box", 0.25 }, brings = 0.36,
		R = { on = N({ 0, 0 }, { 0.10, 0 }, { 0.34, 1, "hit" }, { 0.44, 1 }, { 0.80, 0, "rest" }), off = N({ 0, ZERO }, { 0.10, V3(-0.08, -0.80, 0.20) }, { 0.24, V3(0, 0.05, 0.12) }, { 0.34, ZERO, "hit" }, { 0.44, V3(0, 0.02, 0.02) }, { 0.58, V3(0.04, 0.06, 0.12) }, { 0.84, ZERO, "rest" }), turn = N({ 0, 0 }, { 0.34, 8 }, { 0.84, 0 }) },
		look = N({ 0, ZERO }, { 0.34, V3(-1.4, 0, 0.2) }, { 0.8, ZERO }),
	},
	knock = { -- twice, with the knuckles
		touch = 0.36, length = 0.86, sound = { "knock_door", 0.8 }, also = 0.17,
		R = { on = N({ 0, 0 }, { 0.17, 1, "hit" }, { 0.26, 0.86 }, { 0.36, 1, "hit" }, { 0.44, 0.9 }, { 0.84, 0, "rest" }), off = N({ 0, ZERO }, { 0.17, ZERO, "hit" }, { 0.26, V3(0.03, 0.05, 0.14) }, { 0.36, ZERO, "hit" }, { 0.46, V3(0.03, 0, 0.12) }, { 0.86, ZERO, "rest" }), turn = N({ 0, 0 }, { 0.17, 26 }, { 0.36, 26 }, { 0.86, 0 }) },
		look = N({ 0, ZERO }, { 0.17, V3(-0.3, 0, 0.2) }, { 0.26, ZERO }, { 0.36, V3(-0.4, 0, 0.2) }, { 0.8, ZERO }),
	},
	search = { -- both hands go through it
		touch = 0.98, length = 1.36, sound = { "cloth_struggle", 0.5 }, sounds = 0.20,
		R = { on = N({ 0, 0 }, { 0.20, 1 }, { 0.98, 1 }, { 1.34, 0, "rest" }), off = N({ 0, ZERO }, { 0.20, V3(0.18, 0.02, 0.02) }, { 0.38, V3(0.08, -0.10, -0.10) }, { 0.56, V3(0.30, 0.02, 0.02) }, { 0.76, V3(0.12, -0.12, -0.08) }, { 0.98, V3(0.04, 0.02, 0.05), "hit" }, { 1.12, V3(-0.05, -0.55, 0.2) }, { 1.36, ZERO, "rest" }), turn = N({ 0, 0 }, { 0.38, -14 }, { 0.7, 12 }, { 1.36, 0 }) },
		L = { on = N({ 0.05, 0 }, { 0.27, 1 }, { 0.90, 1 }, { 1.24, 0, "rest" }), off = N({ 0, ZERO }, { 0.27, V3(-0.22, 0.03, 0.04) }, { 0.47, V3(-0.10, -0.08, -0.06) }, { 0.66, V3(-0.32, 0.05, 0.05) }, { 0.88, V3(-0.18, -0.02, 0.02) }, { 1.3, ZERO, "rest" }), turn = N({ 0, 0 }, { 0.47, 12 }, { 0.8, -8 }, { 1.3, 0 }) },
		look = N({ 0, ZERO }, { 0.25, V3(-1.6, 0, 0) }, { 0.6, V3(-1.9, -0.6, 0.3) }, { 0.95, V3(-1.5, 0.3, 0) }, { 1.3, ZERO }),
	},
	bag = { -- both hands on the grips, up and over the left shoulder
		touch = 0.24, length = 0.98, sound = { "cloth_grab", 0.9 },
		R = { on = N({ 0, 0 }, { 0.24, 1, "hit" }, { 0.40, 0.72 }, { 0.80, 0, "rest" }), off = N({ 0, ZERO }, { 0.24, V3(0.16, 0.05, 0), "hit" }, { 0.42, V3(-0.15, 0.25, 0.1) }, { 0.60, V3(-0.62, 0.42, 0.35) }, { 0.98, ZERO, "rest" }), turn = N({ 0, 0 }, { 0.24, -10 }, { 0.6, 24 }, { 0.98, 0 }) },
		L = { on = N({ 0, 0 }, { 0.26, 1, "hit" }, { 0.40, 0.72 }, { 0.80, 0, "rest" }), off = N({ 0, ZERO }, { 0.26, V3(-0.16, 0.05, 0), "hit" }, { 0.42, V3(-0.28, 0.15, 0.1) }, { 0.62, V3(-0.35, 0.15, 0.4) }, { 0.98, ZERO, "rest" }), turn = N({ 0, 0 }, { 0.98, 0 }) },
		look = N({ 0, ZERO }, { 0.24, V3(-2.2, 0, 0) }, { 0.44, V3(0.6, 0.5, 0.8) }, { 0.66, V3(-0.4, 0.2, -0.5) }, { 0.95, ZERO }),
	},
	-- ===== held ones: the finger stays down, the hands work, at the end it gives =====
	unlock = { -- the left hand lifts the lock from below, the right one brings the key: in, a try back, round, it springs
		held = true, hold = 0.34, after = 0.50, thing = "key", sound = { "hand_metal", 0.35 }, noises = { { 0.04, "lock_key", 0.9 }, { 0.9, "lock_springs", 0.8 } },
		R = { on = N({ 0, 0 }, { 0.34, 1 }), off = N({ 0, ZERO }, { 0.16, V3(0.30, -0.10, 0.22) }, { 0.34, V3(0.17, -0.02, 0.20) }), turn = N({ 0, 0 }, { 0.34, -10 }) },
		L = { on = N({ 0, 0 }, { 0.27, 1 }), off = N({ 0, ZERO }, { 0.14, V3(-0.30, -0.24, 0.10) }, { 0.27, V3(-0.24, -0.22, 0.03) }) },
		work = function(q, _, r, l)
			local into = smooth(q / 0.28)
			local turn = q < 0.32 and -10 or q < 0.52 and -10 + 50 * smooth((q - 0.32) / 0.20) or q < 0.66 and 40 - 55 * smooth((q - 0.52) / 0.14) or -15 + 100 * smooth((q - 0.66) / 0.26)
			local give = smooth((q - 0.90) / 0.10)
			r.off, r.turn = V3(0.17 - 0.11 * into, -0.02 - 0.02 * give, 0.20 - 0.18 * into + 0.05 * give), turn
			l.off = V3(-0.24 - 0.01 * sin(q * 11), -0.22 + 0.03 * into - 0.10 * give, 0.03)
			return V3(-1.0 - 0.3 * give, 0.3 * into, 0.5 * into - 0.4 * give)
		end,
		look = N({ 0, ZERO }, { 0.34, V3(-1.0, 0, 0) }),
	},
	lift = { -- both hands under it, the legs push, the last bit with a jerk
		held = true, hold = 0.24, after = 0.46, sound = { "hand_metal", 0.9 }, rises = 2.4,
		R = { on = N({ 0, 0 }, { 0.24, 1, "hit" }), off = N({ 0, ZERO }, { 0.24, V3(0.46, 0, 0), "hit" }) },
		L = { on = N({ 0, 0 }, { 0.22, 1, "hit" }), off = N({ 0, ZERO }, { 0.22, V3(-0.46, 0, 0), "hit" }) },
		work = function(q, t, r, l)
			local shake = 0.012 * sin(t * 47) * (1 - q)
			r.off, l.off = V3(0.46, shake, 0), V3(-0.46, shake * 0.7, 0)
			return V3(-3 + 7 * smooth(q), 0, 0.5 * sin(t * 9) * (1 - q))
		end,
		look = N({ 0, ZERO }, { 0.24, V3(-3, 0, 0) }),
	},
	crate = { -- a lid: both hands on its edge, it does not want to, then it does
		held = true, hold = 0.32, after = 0.50, sound = { "hand_metal", 0.5 }, rises = 0.45,
		R = { on = N({ 0, 0 }, { 0.32, 1 }), off = N({ 0, ZERO }, { 0.16, V3(0.50, 0.14, 0.10) }, { 0.32, V3(0.42, 0, 0) }) },
		L = { on = N({ 0, 0 }, { 0.27, 1 }), off = N({ 0, ZERO }, { 0.13, V3(-0.50, 0.14, 0.10) }, { 0.27, V3(-0.42, 0, 0) }) },
		work = function(q, t, r, l)
			local tight = min(1, q * 5) * (1 - smooth((q - 0.8) / 0.2)) -- he strains, then it gives
			local shake = 0.010 * sin(t * 31) * tight
			r.off, l.off = V3(0.42, shake - 0.03 * tight, 0.04 * tight), V3(-0.42, -shake - 0.03 * tight, 0.04 * tight)
			return V3(-1.6 - 0.8 * tight + 1.4 * smooth((q - 0.7) / 0.3), 0, 0.35 * sin(t * 5) * tight)
		end,
		look = N({ 0, ZERO }, { 0.32, V3(-1.6, 0, 0) }),
	},
	hold = { -- a big lever or a valve: right hand over, left hand under, it sticks, then all his weight takes it down
		held = true, hold = 0.34, after = 0.50, sound = { "hand_metal", 0.5 }, noises = { { 0.30, "lever_heavy", 0.7 } },
		R = { on = N({ 0, 0 }, { 0.30, 1 }), off = N({ 0, ZERO }, { 0.15, V3(0.24, 0.20, 0.10) }, { 0.30, V3(0.15, 0.09, 0) }), turn = N({ 0, 0 }, { 0.30, -14 }) },
		L = { on = N({ 0, 0 }, { 0.34, 1 }), off = N({ 0, ZERO }, { 0.18, V3(-0.26, 0.02, 0.10) }, { 0.34, V3(-0.17, -0.09, 0) }) },
		work = function(q, t, r, l)
			local go = smooth((q - 0.22) / 0.70)
			local tight = min(1, q * 6) * (1 - go)
			local shake = 0.010 * sin(t * 29) * tight
			r.off, r.turn = V3(0.15, 0.09 - 0.66 * go + shake, 0.14 * go), -14 + 26 * go
			l.off = V3(-0.17, -0.09 - 0.66 * go - shake, 0.14 * go)
			return V3(0.5 * tight - 2.4 * go, 0, 1.0 * go + 0.25 * sin(t * 5) * tight)
		end,
	},
	plant = { -- the charge: the right hand brings it up and presses it on, the left one keeps it there, then the dial, a last push
		held = true, hold = 0.44, after = 0.50, thing = "charge", brings = 0.44, stays = true, sound = { "charge_set", 0.9 }, noises = { { 0.38, "charge_dial", 0.9 }, { 0.95, "charge_armed", 0.8 } },
		R = { on = N({ 0, 0 }, { 0.12, 0 }, { 0.44, 1 }), off = N({ 0, ZERO }, { 0.12, V3(0.10, -0.80, 0.20) }, { 0.32, V3(0.26, -0.02, 0.22) }, { 0.44, V3(0.28, -0.04, 0.02) }) },
		L = { on = N({ 0, 0 }, { 0.22, 0 }, { 0.50, 1 }), off = N({ 0, ZERO }, { 0.22, V3(-0.08, -0.4, 0.1) }, { 0.50, V3(-0.40, -0.10, 0.05) }) },
		work = function(q, _, r, l) -- pressed on, then three clicks of the dial, then the left one lets go
			local press = smooth(q / 0.16) * (1 - smooth((q - 0.20) / 0.12)) + 0.8 * smooth((q - 0.88) / 0.08)
			local n = clamp((q - 0.40) / 0.44, 0, 1) * 3
			local dial = (n - n % 1 + smooth((n % 1) / 0.45)) / 3 -- click, rest, click, rest
			local go = smooth((q - 0.26) / 0.14)
			r.off, r.turn = V3(0.28 - 0.17 * go, -0.04 - 0.09 * go, 0.02 - 0.05 * press + 0.12 * go), -20 * go + 75 * dial
			l.off = V3(-0.40, -0.10, 0.05 - 0.05 * press)
			return V3(-0.7 - 0.6 * press, 0, 0.5 * dial)
		end,
	},
	wipe = {
		held = true, hold = 0.20, after = 0.34, sound = { "cloth_struggle", 0.5 },
		R = { on = N({ 0, 0 }, { 0.20, 1, "hit" }), off = N({ 0, ZERO }, { 0.20, ZERO, "hit" }) },
		work = function(q, _, r)
			r.off, r.turn = V3(0.42 * sin(q * 26), 0.10 * sin(q * 13), 0), 10 * sin(q * 26)
			return V3(-0.8, 0.8 * sin(q * 26 - 0.6), 0)
		end,
	},
	work = { -- anything else that takes a while: the hand stays on it
		held = true, hold = 0.20, after = 0.36, sound = { "hand_metal", 0.3 },
		R = { on = N({ 0, 0 }, { 0.20, 1, "hit" }), off = N({ 0, ZERO }, { 0.20, ZERO, "hit" }) },
		work = function(_, t, r)
			r.off, r.turn = V3(0.01 * sin(t * 23), 0.02 * sin(t * 9), 0), 6 * sin(t * 7)
			return V3(-0.7, 0, 0)
		end,
	},
}
-- the word on the screen -> { tapped, held }
local VERB = {
	TAKE = { "take", "take" }, ["PICK UP"] = { "take", "take" }, READ = { "take" }, OPEN = { "open", "crate" }, CLOSE = { "open", "crate" }, SHUT = { "open", "crate" }, PUSH = { "open", "hold" }, SLIDE = { "slide", "hold" },
	PRESS = { "press", "work" }, STOP = { "press", "work" }, TOUCH = { "press", "work" }, START = { "press", "work" }, ANSWER = { "take" }, LIGHT = { "pull", "work" }, PULL = { "pull", "hold" }, ["LIGHTS OFF"] = { "press", "hold" }, TURN = { "press", "unlock" },
	UNLOCK = { "press", "unlock" }, LIFT = { "crate", "lift" }, HOLD = { "press", "hold" }, CUT = { nil, "cut" }, PLANT = { "put", "plant" }, ["CLIP ON"] = { "put", "plant" }, ["PUT DOWN"] = { "put", "work" }, PUT = { "put", "work" }, LOAD = { "put", "work" }, COIN = { "put" },
	KNOCK = { "knock" }, SEARCH = { "search", "work" }, WIPE = { "wipe", "wipe" },
}

-- ===== what he holds meanwhile =====
local function block(size, color, material)
	local p = Instance.new("Part")
	p.Size, p.Color, p.Material = size, color, material
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	return p
end
local THINGS = { -- list of { part, place in the hand }, seen from the end of the hand (-Y ahead)
	key = function()
		return { { block(V3(0.05, 0.26, 0.03), Color3.fromRGB(150, 146, 134), Enum.Material.Metal), CF(0, -0.10, 0) }, { block(V3(0.13, 0.11, 0.035), Color3.fromRGB(150, 146, 134), Enum.Material.Metal), CF(0, 0.05, 0) } }
	end,
	charge = function()
		return { { block(V3(0.42, 0.15, 0.30), Color3.fromRGB(52, 54, 50), Enum.Material.Fabric), CF(0, -0.02, 0) }, { block(V3(0.16, 0.06, 0.16), Color3.fromRGB(24, 25, 26), Enum.Material.SmoothPlastic), CF(0, 0.07, 0) }, { block(V3(0.44, 0.04, 0.05), Color3.fromRGB(110, 98, 70), Enum.Material.Fabric), CF(0, 0.06, 0.10) } }
	end,
}
local shelf = {} -- made once, shown again
local function show(name, cf, scale)
	local t = shelf[name]
	if not t then
		t = THINGS[name]()
		for _, x in ipairs(t) do
			x[3] = x[1].Size
		end
		shelf[name] = t
	end
	for _, x in ipairs(t) do
		x[1].Size = x[3] * scale
		x[1].CFrame = cf * CF(x[2].Position * scale) * x[2].Rotation
		x[1].Parent = workspace.CurrentCamera
	end
end
local function hide(name)
	for _, x in ipairs(shelf[name] or {}) do
		x[1].Parent = nil
	end
end

-- ===== one job =====
local J -- the one that runs
local knife
local function sound(name, loud, where)
	Duel.sound(name, where, loud)
end
local function over()
	local j = J
	J = nil
	if not j then
		return
	end
	if j.K.thing or j.K.brings then
		hide(j.K.thing or "charge")
	end
	if knife then
		knife:hide()
	end
	Control.lean("Hands", nil)
	if j.token and j.token.alive then
		j.token:free()
	end
end
local function place(j) -- where the thing is now
	local w = j.where
	if typeof(w) == "Instance" and w.Parent then
		local p = w:IsA("Model") and w:GetPivot().Position or w:IsA("Attachment") and w.WorldPosition or w.Position
		return typeof(j.last) == "Vector3" and (p - j.last).Magnitude > 2.5 and j.last or p -- an open lock is put away under the map: my hand does not follow it there (31 Dec 2026)
	end
	return typeof(w) == "Vector3" and w or j.last
end
local function begin(name, where, o)
	local K = JOB[name]
	if not K and name ~= "cut" and name ~= "knife" then
		return nil
	elseif J then
		if not J.leaving and J.K.held and not J.released then
			return nil
		end
		over() -- (the last one was only on its way back)
	end
	local token = Control.take("pickup", { "arms" }, { tag = "hand", longest = (o.seconds or 1) + 4, pace = K and K.held and 7 or 10, lost = function()
		if J and J.token and not J.token.alive then
			J.token = nil
			over()
		end
	end })
	if not token then
		return nil
	end
	J = { name = name, K = K or {}, where = where, t = 0, token = token, done = o.done, seconds = o.seconds, wait = 0, step = nil, empty = not Control.armsReady(), r = { off = ZERO, turn = 0 }, l = { off = ZERO, turn = 0 }, looked = ZERO, last = where }
	return J
end
local function arrive(j) -- the hand has it: now it happens
	if j.done then
		local fn = j.done
		j.done = nil
		fn()
	end
end
local function near(q) -- a point as my eyes see it -> at arm's length, and how much farther away it really is
	local far = q.Magnitude
	local k = max(1, far / ARM)
	return q / k, k
end
local function arm(j, side, cam, target, k, on, off, turn, gone)
	local rest = Arms.rest[side]
	local home = rest[1] + (j.empty and V3(0, -1.2 * gone, 0.1 * gone) or ZERO) -- with a tool he comes from below and goes there again
	local p = home:Lerp(target, on) + off
	local back = rest[2] + (j.empty and V3(0, -1.2 * gone, 0) or ZERO)
	local dir = (back - home).Unit:Lerp((ELBOW[side] - p).Unit, clamp(on, 0, 1))
	dir = dir.Magnitude > 0.05 and dir.Unit or V3(0, -1, 0)
	local right = Vector3.xAxis - dir * dir.X
	right = right.Magnitude > 0.05 and right.Unit or Vector3.zAxis
	local s = 1 + (k - 1) * clamp(on, 0, 1)
	local cf = CFrame.fromMatrix((p + dir * HALF) * s, right, dir) * CFrame.Angles(0, rad(rest[3] + turn), 0)
	return cam * cf, s
end
local out = { scale = { R = 1, L = 1 } }
local function blade(j, dt, cam, target) -- the two jobs of the knife come from KnifeJobs, complete
	local q = j.path
	if not q then
		local idle = { R = Arms.rest.R, L = Arms.rest.L }
		if j.name == "cut" then
			q = KnifeJobs.cut(target)
			j.rate = 0.9 / max(0.5, j.seconds or 0.9)
		else
			q = KnifeJobs.take(CF(target) * (j.lies and (cam:Inverse() * j.lies).Rotation or CFrame.identity), 1, idle)
			j.rate = 1
		end
		j.path = q
	end
	local J_ = j.name == "cut" and KnifeJobs.CUT or KnifeJobs.TAKE
	local touch = j.name == "cut" and KnifeJobs.CUT.gives or KnifeJobs.TAKE.touch
	local last = j.t
	j.t += dt * (j.t < touch and j.rate or 1)
	if j.name == "cut" and j.t >= touch and not j.released then -- (Use counts the time: it comes with `press`)
		j.t = touch
	end
	if last < touch and j.t >= touch and j.name ~= "cut" then
		arrive(j)
	elseif j.name == "cut" and last == 0 then
		if not Foley.cut(j.cuts, j.seconds) then
			sound("rope_cut", 0.9)
		end
	end
	local e = q:at(min(j.t, J_.length))
	knife = knife or KnifeModel.new()
	out.scale.R, out.scale.L = 1, 1
	Arms.pose("pickup", cam * e.R, cam * e.L, out)
	if e.shown ~= false then
		knife:show(cam * e.knife, e.scale or 1, workspace.CurrentCamera)
	else
		knife:hide()
	end
	Control.lean("Hands", e.head)
	return j.t >= J_.length
end
local function frame(dt)
	local j = J
	if j.token and not j.token.alive then
		j.token = nil
		over()
		return
	end
	local cam = workspace.CurrentCamera.CFrame
	j.wait += dt
	if not Control.armsReady() and j.wait < 0.6 then -- the gun goes away first
		return
	end
	local K = j.K
	local spot = place(j)
	if not spot then
		over()
		return
	end
	j.last = spot
	local seen = cam:PointToObjectSpace(spot)
	if seen.Z > -0.6 then -- beside or behind him by now: the hand stays in front
		seen = V3(clamp(seen.X, -1.6, 1.6), clamp(seen.Y, -1.8, 1.2), -0.6)
	end
	local target, k = near(seen)
	if j.name == "cut" or j.name == "knife" then
		if blade(j, dt, cam, seen) then
			over()
		end
		return
	end
	if not j.step then -- he goes a little toward it, evenly, while the hand flies
		local flat = (spot - cam.Position) * FLAT
		j.step, j.way = clamp(flat.Magnitude - NEAR, 0, STEP), flat.Magnitude > 0.1 and flat.Unit or ZERO
		j.goes = K.held and K.hold or K.touch
	end
	local before = j.t
	j.t += dt
	local t = j.t
	if before < j.goes and j.step > 0 then
		Duel.shift(j.way * (j.step * (smooth(min(1, t / j.goes)) - smooth(before / j.goes))))
	end
	local r, l = j.r, j.l
	local onR, onL, look = 0, 0, ZERO
	local gone = 0
	if not K.held then
		if before < K.touch and t >= K.touch then -- the picture of the contact is exactly the contact
			t, j.t = K.touch, K.touch
			sound(j.noise or K.sound[1], j.noise and 0.9 or K.sound[2], spot)
			arrive(j)
			if J ~= j then -- (a paper took over the hands)
				return
			end
		elseif K.also and before < K.also and t >= K.also then
			sound(K.sound[1], K.sound[2] * 0.8, spot)
		end
		onR, r.off, r.turn = at(K.R.on, t), at(K.R.off, t), at(K.R.turn, t)
		if K.L then
			onL, l.off, l.turn = K.L.on and at(K.L.on, t) or 0, at(K.L.off, t), K.L.turn and at(K.L.turn, t) or 0
		else
			onL, l.off, l.turn = 0, ZERO, 0
		end
		look = at(K.look or GONE, t)
		look = typeof(look) == "Vector3" and look or ZERO
		gone = 1 - smooth(t / 0.16) * (1 - smooth((t - K.length + 0.22) / 0.2))
		if t >= K.length then
			over()
			return
		end
	else
		local T = max(j.seconds or 1, K.hold + 0.05)
		if j.leaving then -- back, from where they are
			j.leaving += dt
			local u = 1 - smooth(j.leaving / (j.released and K.after or 0.25))
			onR, onL = j.onR * u, j.onL * u
			r.off, l.off = j.offR * u + (j.released and V3(0, -0.25 * sin(u * math.pi), 0) or ZERO), j.offL * u + (j.released and V3(0, -0.25 * sin(u * math.pi), 0) or ZERO)
			r.turn, l.turn = j.turnR * u, j.turnL * u
			look = j.looked * u
			gone = 1 - u
			if j.leaving >= (j.released and K.after or 0.25) then
				over()
				return
			end
		else
			if before < K.hold and t >= K.hold then
				if j.id then
					Use.reached(j.id)
				end
				sound(K.sound[1], K.sound[2], spot)
			end
			gone = 1 - smooth(t / 0.16)
			onR, r.off, r.turn = at(K.R.on, t), at(K.R.off, t), K.R.turn and at(K.R.turn, t) or 0
			onL, l.off, l.turn = K.L and at(K.L.on, t) or 0, K.L and at(K.L.off, t) or ZERO, 0
			look = K.look and at(K.look, t) or ZERO
			if t >= K.hold then
				local was, q = (before - K.hold) / (T - K.hold), (t - K.hold) / (T - K.hold)
				for _, n in j.own or K.noises or {} do
					if was < n[1] and q >= n[1] then
						sound(n[2], n[3], spot)
					end
				end
				look = K.work(clamp((t - K.hold) / (T - K.hold), 0, 1), t, r, l)
			end
			if K.rises then -- the thing comes up with the hands
				local up = V3(0, K.rises * smooth(clamp((t - K.hold) / (T - K.hold), 0, 1)) * 0.82, 0)
				target, k = near(cam:PointToObjectSpace(spot + up))
			end
			if j.released or j.cancelled then
				j.leaving, j.onR, j.onL, j.offR, j.offL, j.turnR, j.turnL = 0, onR, onL, r.off, l.off, r.turn, l.turn
				j.end_, j.endK = target, k
				if j.released and K.rises then
					sound("cloth_grab", 0.5)
				end
			end
		end
		if j.leaving and j.end_ then
			target, k = j.end_, j.endK or k
		end
	end
	j.looked = look
	local a, ka = arm(j, "R", cam, target, k, onR, r.off, r.turn, gone)
	local b, kb = arm(j, "L", cam, target, k, onL, l.off, l.turn, gone)
	out.scale.R, out.scale.L, out.job = ka, kb, j
	Arms.pose("pickup", a, b, out)
	local thing = K.thing or K.brings and "charge"
	if thing then
		if K.stays and t >= K.brings then -- it is on the wall now, and stays there until the world shows its own
			local flat = (spot - cam.Position) * FLAT
			show(thing, CFrame.lookAt(spot, spot - (flat.Magnitude > 0.1 and flat.Unit or V3(0, 0, -1))) * CFrame.Angles(rad(-90), 0, 0), k)
		elseif K.brings and t >= K.brings then
			hide(thing)
		elseif onR > 0.02 or K.brings then
			show(thing, a * CF(K.stays and -0.28 * ka or 0, -HALF * ka, 0), ka)
		end
	end
	Control.lean("Hands", look.Magnitude > 0.02 and look or nil)
end
RunService:BindToRenderStep("HandJobs", Enum.RenderPriority.Camera.Value + 3, function(dt)
	if J and not Control.still() then
		frame(min(dt, 0.1))
	end
end)

-- ===== who asks: every word that Use shows gets its hands =====
local function spotOf(id)
	if Use.where then
		local w = Use.where(id)
		if w then
			return w
		end
	end
	local u = Places.uses()[id]
	if u then
		return u.part or u.at, u
	end
	-- (something a fallen man left, a thing of another script) what I look at
	local cam = workspace.CurrentCamera.CFrame
	local rays = RaycastParams.new()
	rays.FilterDescendantsInstances = { workspace.CurrentCamera, player.Character }
	local hit = workspace:Raycast(cam.Position, cam.LookVector * 7, rays)
	return hit and hit.Position or cam.Position + cam.LookVector * 3 + V3(0, -0.8, 0)
end
local known = {}
local function hooks(id, word)
	local other = Foley.verb(id)
	local pair = VERB[other or word]
	if not pair or known[id] == word then
		return
	end
	local _, u = spotOf(id)
	if u and (u.hands == false or u.part and u.part:GetAttribute("Hands") == false) then
		return
	end
	known[id] = word
	Use.hook(id, {
		begin = function(T) -- the finger is down
			local w = VERB[other or select(2, Use.shown()) or word] or pair
			local job = w[2]
			if job == "cut" or job and JOB[job] and JOB[job].held then
				local K = JOB[job]
				local j = begin(job, (spotOf(id)), { seconds = K and T + K.hold or T })
				if j and K then
					j.id, j.own = id, Foley.work(id)
				else
					if j then
						j.cuts = id
					end
					Use.reached(id)
				end
			end
		end,
		cancel = function()
			if J then
				if J.name == "cut" then
					over()
				else
					J.cancelled = true
				end
			end
		end,
		press = function(done)
			if J and not J.leaving and (J.K.held or J.name == "cut") then -- the time is over: it gives
				J.released = true
				done()
				return
			end
			local job = pair[1] or "take"
			local at_ = spotOf(id)
			if job == "take" then
				local label = string.lower(id .. " " .. tostring(select(3, Use.shown()) or u and u.label or ""))
				if label:find("bag") then
					job = "bag"
				elseif label:find("knife") then
					local things = workspace:GetPartBoundsInRadius(typeof(at_) == "Vector3" and at_ or at_.Position, 2)
					for _, p in ipairs(things) do
						if p.Name == "Knife" and not p:IsDescendantOf(workspace.CurrentCamera) then
							job, at_ = "knife", p
							break
						end
					end
				end
			end
			local j = begin(job, at_, { done = done })
			if j and job == "take" then -- what he takes is what one hears
				local what = string.lower(id .. " " .. tostring(u and u.label or ""))
				for _, n in { { "key", "take_keys" }, { "drop", "take_gun" }, { "pistol", "take_gun" }, { "gun", "take_gun" }, { "rifle", "take_gun" }, { "phone", "phone_up" }, { "envelope", "paper_take" }, { "note", "paper_take" }, { "sheet", "paper_take" } } do
					if string.find(what, n[1], 1, true) then
						j.noise = n[2]
						break
					end
				end
				j.noise = j.noise or (word == "TAKE" or word == "PICK UP") and "take_thing" or nil
			elseif j and job == "bag" then
				j.noise = "take_bag"
			end
			if j then
				j.lies = job == "knife" and at_.CFrame or nil
			else
				done() -- the hands are somewhere else: it happens all the same
			end
		end,
	})
end
if Use.changed then
	Use.changed:Connect(function()
		local id, word = Use.shown()
		if id then
			hooks(id, word)
		end
	end)
end

local call = RS:FindFirstChild("HandJob") or Instance.new("BindableFunction")
call.Name, call.Parent = "HandJob", RS
call.OnInvoke = function(word, o)
	local pair = VERB[word]
	if not pair or not o or not o.at then
		return false
	end
	local job = o.seconds and pair[2] or pair[1] or pair[2]
	local j = begin(job, o.at, { done = o.done, seconds = o.seconds })
	if j and j.K.held then -- nobody holds a finger down here: it ends by itself
		task.delay(o.seconds or 1, function()
			if J == j then
				j.released = true
				arrive(j)
			end
		end)
	end
	return j ~= nil
end

-- ===== the bag on the shoulder =====
local bag, strap
local sway = { x = Motion.num(), y = Motion.num() }
local function carry()
	local on = player:GetAttribute("Carry")
	if on and not bag then
		local cloth, belt = Color3.fromRGB(38, 40, 38), Color3.fromRGB(24, 25, 24)
		bag = { { block(V3(0.95, 0.80, 2.1), cloth, Enum.Material.Fabric), CF(0, 0, 0) }, { block(V3(0.80, 0.14, 1.9), cloth, Enum.Material.Fabric), CF(0, 0.44, 0) }, { block(V3(0.05, 0.03, 1.7), Color3.fromRGB(96, 96, 92), Enum.Material.Metal), CF(0, 0.52, 0) }, { block(V3(1.0, 0.10, 0.16), belt, Enum.Material.Fabric), CF(0, 0.47, -0.55) }, { block(V3(1.0, 0.10, 0.16), belt, Enum.Material.Fabric), CF(0, 0.47, 0.55) } }
		strap = block(V3(0.17, 1.9, 0.05), belt, Enum.Material.Fabric)
	elseif not on and bag then
		for _, x in ipairs(bag) do
			x[1]:Destroy()
		end
		strap:Destroy()
		bag, strap = nil, nil
		Control.pace = nil
	end
	return on
end
player:GetAttributeChangedSignal("Carry"):Connect(carry)
carry()
local clock = 0
RunService:BindToRenderStep("HandBag", Enum.RenderPriority.Camera.Value + 4, function(dt)
	if not bag or not Control.free("camera") then
		if bag and bag[1][1].Parent then
			for _, x in ipairs(bag) do
				x[1].Parent = nil
			end
			strap.Parent = nil
		end
		return
	end
	if not Duel.busy() then
		Control.pace = 10
	end
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local cam = workspace.CurrentCamera
	local v = root and (root.AssemblyLinearVelocity * FLAT).Magnitude or 0
	clock += dt * (4 + v * 0.55)
	local on = min(1, v / 8)
	-- it hangs behind his left elbow: a corner of it and the strap are in the picture, and it swings with every step
	local x = Motion.spring(sway.x, 0.05 * sin(clock) * on, 1.6, 0.45, dt)
	local y = Motion.spring(sway.y, 0.04 * sin(clock * 2) * on, 2.4, 0.5, dt)
	local look = cam.CFrame.LookVector * FLAT
	look = look.Magnitude > 0.05 and look.Unit or V3(0, 0, -1)
	local body = CFrame.lookAt(cam.CFrame.Position, cam.CFrame.Position + look)
	local b = body * CF(-1.52 + x, -1.62 + y, -0.62) * CFrame.Angles(rad(-6 + 40 * y), rad(7), rad(9 + 70 * x))
	for _, q in ipairs(bag) do
		q[1].CFrame = b * q[2]
		q[1].Parent = cam
	end
	strap.CFrame = body * CF(-1.02 + x * 0.4, -0.98 + y * 0.4, -0.72) * CFrame.Angles(rad(24), 0, rad(-28))
	strap.Parent = cam
end)
player.CharacterAdded:Connect(over)
