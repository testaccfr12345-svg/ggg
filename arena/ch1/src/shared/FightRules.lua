-- THE HIT: every number of the fist fights (ReplicatedStorage.FightRules). Data only: the client, the server and the bots of the lab read the same table.
-- Studs, seconds, degrees. "gap" = flat distance between the two HumanoidRootParts. The numbers were played 1000s of times by bots (m1/fists/duel.py), change them there first.
local Rules = {}

-- ===== switches =====
Rules.SWITCH = {
	KNOCKDOWN = true, -- false = he only stumbles, nobody falls before the end (milder)
	HEAVY_OPENS = true, -- a heavy goes half through a guard
	LOCK = true, -- the view follows him softly
	GUN_KILLS = true, -- the one shot in the struggle ends him (FistKeys.DISARM). false = it passes your ear, you kick him down and he lives (FistKeys.DISARM_LIFE). GameRules.GUN_KILLS decides
	STRUGGLE = true, -- Nuevo goes for his pistol and one can take it out of his hand. false = he is simply beaten and it falls beside him
	SECOND = true, -- the first time a fist would finish you, you go down and get up again
	CAM_MOVE = 0.6, CAM_TURN = 0.45, -- share of the head movement in FistKeys (the user wants little)
}

-- ===== the player's punches =====
-- damage, poise = how much balance it costs him, cost = stamina, best = the gap you end up at, step = how far you walk in for it at most, reach = the longest gap at the contact that still hits,
-- lowers = a blow into the belly pulls his hands down for so long: now his head is open
Rules.PUNCH = {
	jab = { damage = 5, poise = 10, cost = 5, best = 3.6, step = 0.9, reach = 4.3, stun = 0.16, zone = "Head" },
	cross = { damage = 9, poise = 20, cost = 8, best = 3.6, step = 1.2, reach = 4.4, stun = 0.26, zone = "Head", power = true },
	hookL = { damage = 11, poise = 26, cost = 10, best = 3.3, step = 0.8, reach = 3.9, stun = 0.34, zone = "Head", power = true },
	hookR = { damage = 11, poise = 26, cost = 10, best = 3.3, step = 0.8, reach = 3.9, stun = 0.34, zone = "Head", power = true },
	bodyL = { damage = 7, poise = 16, cost = 8, best = 3.55, step = 1.0, reach = 4.1, stun = 0.28, zone = "Torso", lowers = 0.9 },
	bodyR = { damage = 8, poise = 18, cost = 9, best = 3.55, step = 1.0, reach = 4.1, stun = 0.30, zone = "Torso", lowers = 0.9 },
	heavy = { damage = 20, poise = 55, cost = 20, best = 3.5, step = 1.6, reach = 4.5, stun = 0.60, zone = "Head", power = true },
	shove = { damage = 2, poise = 25, cost = 12, best = 3.05, step = 1.2, reach = 3.9, stun = 0.50, zone = "Torso" },
}
Rules.STOP = { jab = 0.018, cross = 0.036, hookL = 0.055, hookR = 0.055, bodyL = 0.045, bodyR = 0.045, heavy = 0.095, shove = 0.045 } -- so much time a clean one costs both of you: it breaks off and runs on again softly
Rules.FACTOR = { talk = 1.5, behind = 2, counter = 1.5, sloppy = 0.9, sloppyStun = 0.8, gassed = 0.8, guard = 0.4, guardHeavy = 0.8, guardPoise = 0.5, armed = 3 } -- armed = your fists on a man with a gun (SoldierAI): three or four clean ones and he is out
-- the finger goes down: the fist draws back (first 0.055 to 0.08 s of the keys). It lets go before `hold`: the punch flies. Still down at `load`: the right hand loads up, from `hold` on it is a heavy one
Rules.CHAIN = { bounce = 0.18, buffer = 0.30, reset = 0.75, breath = 0.38, load = 0.12, hold = 0.20, loadMax = 0.80, mashTime = 0.90, mash = 4, sloppyCost = 1.3 }
Rules.AIM = { angle = 28, hookAngle = 35, x = 1.0, down = 0.9, up = 1.1, side = 0.60, back = 0.50 } -- side / back = how far the stick has to lean for a hook / a jab in retreat
Rules.STAMINA = { full = 100, back = 22, wait = 0.55, guard = 5, gassed = 1.7, gassedSlow = 1.35, slip = 9, parry = -10, blocked = 1.1 } -- blocked = per point of damage he would have done

-- ===== what the head and the hands do =====
-- KNOCK = your own blow lands (degrees pitch, yaw + = left, roll), gone in 0.2 s: a * exp(-8 t) * cos(30 t)
Rules.KNOCK = { jab = { 0.12, 0, 0.08 }, cross = { 0.22, 0.05, 0.18 }, hookL = { 0.15, -0.25, -0.25 }, hookR = { 0.15, 0.25, 0.25 }, bodyL = { 0.20, 0, 0.10 }, bodyR = { 0.20, 0, -0.10 }, heavy = { 0.30, 0.45, 0.45 }, shove = { 0.25, 0, 0 }, slam = { 0.40, 0, 0.20 } }
-- HURT = he hits you: view (degrees, for a blow of his right hand, his left mirrors yaw and roll), head = studs back, hands = studs they are knocked, deaf = seconds everything sounds dull, rocked = seconds you are slow
Rules.HURT = {
	straight = { view = { 3, 3, 2 }, head = 0.10, hands = 0.25, deaf = 0, rocked = 0 },
	wide = { view = { 3, 7, 5 }, head = 0.14, hands = 0.35, deaf = 0.3, rocked = 0 },
	big = { view = { 5, 12, 9 }, head = 0.22, hands = 0.50, deaf = 0.7, rocked = 0.9, guardOff = 0.25 }, -- guardOff = on your guard: it throws the arms apart for so long
	body = { view = { -5, 1, 1 }, head = 0.12, hands = 0.30, deaf = 0, rocked = 0.35, stamina = 8 },
	shove = { view = { -4, 0, 0 }, head = 0, hands = 0.30, deaf = 0, rocked = 0.45 },
	guard = { view = { -1.2, 0.4, 0.4 }, head = 0.10, hands = 0.17, deaf = 0, rocked = 0 },
}

-- ===== how you save yourself =====
Rules.DEFENCE = {
	raise = 0.07, -- the guard counts from here on
	parry = { pc = 0.26, pad = 0.26, touch = 0.36 }, parryAgain = 0.50, open = 0.80, counter = 0.80,
	slip = { side = 1.15, down = 0.36, step = 0.9, out = 0.15, hold = 0.15, back = 0.27, from = 0.04, to = 0.36, view = 0.25, roll = 5.5, together = 0.12, again = 0.15 }, -- step = the body, view = the head on top of it. together = guard and stick this close to each other
	duck = 0.75, -- the eye is this far from the place he aimed at: he hits nothing
}
-- how much of a blow goes through the guard, what a parry, a slip or a duck does to it
Rules.KIND = {
	straight = { through = 0, parry = true, slip = true, duck = true, commit = 0.14 },
	wide = { through = 0.15, parry = true, slip = true, duck = true, commit = 0.30 },
	big = { through = 0.45, parry = true, slip = true, duck = true, commit = 0.30 },
	body = { through = 0.35, parry = true, slip = false, duck = false, commit = 0.14 },
	shove = { through = 1, open = 0.45, parry = false, slip = true, duck = false, commit = 0.14 }, -- no guard helps against it: it throws your arms open for so long
}

-- ===== his attacks =====
-- piece = FightData, map = { game time, time in the piece } (straight lines in between, so only the wind-up is stretched), hits = { time, damage, kind, hand }, from = the gap he starts from at most,
-- open = how long he is open afterwards { you made him miss, he hit }, tell is hits[1][1]
Rules.ATTACK = {
	jab = { piece = "jab", map = { { 0, 0.095 }, { 0.555, 0.65 } }, hits = { { 0.38, 5, "straight", "l" } }, from = 5.6, open = { 0.30, 0.20 } },
	one_two = { piece = "one_two", map = { { 0, 0.095 }, { 1.25, 1.345 } }, hits = { { 0.38, 5, "straight", "l" }, { 0.64, 8, "straight", "r" } }, from = 5.6, open = { 0.50, 0.30 } },
	three = { piece = "three", map = { { 0, 0 }, { 0.36, 0.345 }, { 1.45, 1.435 } }, hits = { { 0.36, 4, "straight", "r" }, { 0.565, 5, "straight", "l" }, { 0.77, 8, "straight", "r" } }, from = 5.0, open = { 0.65, 0.35 } },
	power = { piece = "power", map = { { 0, 0.035 }, { 1.30, 1.335 } }, hits = { { 0.58, 11, "straight", "r" } }, from = 5.4, open = { 0.60, 0.35 } },
	uppercut = { piece = "uppercut", map = { { 0, 0.13 }, { 1.30, 1.43 } }, hits = { { 0.62, 12, "wide", "r" } }, from = 4.4, open = { 0.70, 0.40 } },
	swing3 = { piece = "swing3", map = { { 0, 0 }, { 0.42, 0.30 }, { 2.10, 1.98 } }, hits = { { 0.60, 8, "wide", "r" }, { 0.94, 9, "wide", "l" }, { 1.32, 11, "wide", "r" } }, from = 5.2, open = { 0.95, 0.50 } },
	haymaker = { piece = "haymaker", map = { { 0, 0.20 }, { 0.68, 1.05 }, { 1.80, 2.17 } }, hits = { { 0.98, 20, "big", "r" } }, from = 5.8, open = { 1.25, 0.60 } },
	lunge = { piece = "lunge", map = { { 0, 0.10 }, { 0.52, 0.77 }, { 1.20, 1.45 } }, hits = { { 0.82, 14, "big", "l" } }, from = 8.0, open = { 1.05, 0.55 } },
	body3 = { piece = "body3", map = { { 0, 0.03 }, { 1.45, 1.48 } }, hits = { { 0.52, 6, "body", "r" }, { 0.69, 5, "body", "l" }, { 0.86, 7, "body", "r" } }, from = 5.0, open = { 0.60, 0.40 } },
	shove = { keys = "SHOVE", length = 0.95, hits = { { 0.46, 2, "shove", "r" } }, from = 4.6, open = { 0.45, 0.25 }, push = 3.0 },
}
-- how far in front of the eye his fist stops (face, guard, belly), how far under the eye he aims (faceDown, bellyDown), how far your eye may be from that point and he still hits (miss, near = flat, for body, shove and grab), how much of the way the hand alone may correct
-- (0.95 and 1.60 were too near: his forearm was a brown wall over half of the picture. architect/fists/hisfist.py counts it.) side = so far beside the line of your eye the fist goes past, on the side of his hand,
-- in over the last 0.12 s: you see his shoulder and his face behind it. home = after the contact the piece runs so much faster for homeFor seconds, never in the last 0.12 s before his next blow
Rules.CONTACT = { side = 0.55, home = 2.2, homeFor = 0.09, face = 2.20, guard = 2.35, belly = 2.10, faceDown = 0.2, bellyDown = 1.5, miss = 0.75, near = 1.1, correct = 2.6 }

-- ===== the men =====   (29 Dec 2026, the owner on his phone: "make it easier with fists, it took me so long": lives halved, softer blows, open guards. About eight clean blows for Beto)
-- the attribute Man of the model says which line. life = what your fists take off him (his Humanoid keeps its own 100 for bullets and blades). hard = damage, tell = length of his tells, poise = balance, circle = studs per second to the side.
-- sloppy = what wild hammering is worth against him (else FACTOR.sloppy). moods = { from this share of life down, mood }. falls = he goes down once at this share. ends = share at which the fists are over: how = "out" (he is out) or "pistol". first = what he starts with, 1.2 s after the fight began
Rules.MAN = {
	brawler = { life = 72, hard = 0.5, tell = 1.15, poise = 80, moods = { { 1, "cold" }, { 0.62, "angry" }, { 0.38, "scared" } }, falls = 0.62, ends = 0.22, how = "out", circle = 2.4, teaches = true, first = { "jab", "haymaker" } }, -- Beto. teaches = the first big blows of the player's life come with a warning (FIRST)
	bull = { life = 55, hard = 0.95, tell = 1.15, poise = 135, moods = { { 1, "cold" }, { 0.55, "angry" } }, ends = 0, how = "out", circle = 1.7, stance = 1.2, first = { "power" } }, -- the loader
	giant = { life = 95, hard = 0.75, tell = 1.35, poise = 140, moods = { { 1, "cold" }, { 0.5, "angry" } }, falls = 0.45, ends = 0, how = "out", circle = 1.5, stance = 1.15, first = { "power", "haymaker" } }, -- BIGMAN: slow, one sees everything coming, and it hurts
	helper = { life = 55, hard = 0.6, tell = 1.15, poise = 85, moods = { { 1, "nervous" }, { 0.6, "angry" } }, ends = 0.1, how = "out", circle = 2.6, first = { "one_two" } }, -- anybody: half a minute at most
	guard = { life = 75, hard = 0.7, tell = 1.05, poise = 120, moods = { { 1, "cold" }, { 0.5, "angry" } }, falls = 0.5, ends = 0.1, how = "out", circle = 2.2, stance = 1.1, first = { "one_two", "power" } }, -- a bodyguard: calm, quick, heavy
	rookie = { life = 135, hard = 0.6, tell = 1.15, poise = 100, moods = { { 1, "nervous" }, { 0.88, "angry" } }, ends = 0.66, plain = 0.48, how = "pistol", getsUp = 0.75, circle = 2.8, first = { "haymaker" } }, -- Nuevo. getsUp = you take his gun and kick him down, then he gets up with so much of his life and comes again (the owner, 29 Dec 2026)
}
-- he does not dance: he takes a few steps (go), stands and looks at you (stand), then the next few, sometimes the other way round (turnBack). lost = seconds without seeing you
Rules.WALK = { start = 1.2, go = { 0.45, 1.0 }, stand = { 0.35, 0.9 }, turnBack = 0.35, chase = 12.5, chaseFrom = 10, lost = 6 }
-- gap = pause between his attacks, ring = where he circles, guard = how often his hands are open / high / low, likes = weights
Rules.IDLE = { piece = "guard_long", from = 0.45, to = 4.65, calm = 3.30, right = Vector3.new(0.98, 1.26, -0.85), left = Vector3.new(-1.02, 1.36, -1.45) } -- his guard: he stands like at `calm`, a small part of the whole clip moves him, there and back. pace = how fast
Rules.MOOD = {
	cold = { style = "cold", pace = 0.8, gap = { 1.0, 1.9 }, ring = 5.2, guard = { 0.70, 0.20, 0.10 }, damage = 1, likes = { jab = 4, one_two = 4, power = 2, swing3 = 1, body3 = 1, haymaker = 1, shove = 1 } },
	nervous = { style = "tight", pace = 1.15, gap = { 1.0, 2.0 }, ring = 5.4, guard = { 0.65, 0.25, 0.10 }, damage = 1, likes = { jab = 4, one_two = 3, three = 3, shove = 2, power = 1, lunge = 1 } },
	angry = { style = "angry", pace = 1.15, gap = { 0.70, 1.4 }, ring = 4.8, guard = { 0.75, 0.15, 0.10 }, damage = 1.15, likes = { jab = 1, one_two = 3, swing3 = 4, haymaker = 4, lunge = 3, power = 2, uppercut = 1, body3 = 1, shove = 1 } },
	scared = { style = "scared", pace = 1.25, gap = { 1.2, 2.2 }, ring = 5.6, guard = { 0.55, 0.30, 0.15 }, damage = 0.9, likes = { three = 5, jab = 3, shove = 3, lunge = 1 } },
}
Rules.READ = { sameSide = 2, more = 3 } -- you slip to the same side so often: wide ones get so much more weight
Rules.TWO = { apart = 40, back = 1.2, wait = 0.5, damage = 0.8, seen = 50, behind = 1.4 } -- nobody strikes from outside of `seen` degrees of my view before he was there so long (behind). A second man: degrees between them (he stays at the edge of the picture), how much farther he stands, how long the first has to be down before he comes
-- you hide behind the guard for longer than this: he answers with one of these
Rules.TURTLE = { after = 0.9, likes = { shove = 6, body3 = 4, haymaker = 2, jab = 1 } }
Rules.LOW = { after = 1.0, likes = { shove = 5, body3 = 4, uppercut = 3 } } -- you stay crouched
-- does his guard catch it? [his hands] = { head, body }
-- decide = he makes up his mind so long after your punch has started, hands = how much higher or lower his hands are (studs)
Rules.GUARD = { decide = 0.06, hands = { open = 0, high = 0.35, low = -0.45 }, open = { 0.35, 0.25 }, high = { 0.90, 0.10 }, low = { 0.20, 0.85 }, winding = 0.1, lastOfChain = 0.4, away = 0.5, change = { 0.5, 1.1 }, answer = 0.55, answerWild = 0.95, answerFast = 0.85, heavySeen = 0.55 }
Rules.WILD = { clean = 5, cover = 1.2, answers = { "power", "uppercut", "one_two", "swing3" } } -- wild hammering (CHAIN.mash): after so many clean ones he covers his head and answers at once
Rules.BREAK = { clean = 6, cleanStunned = 7, within = 2.2, away = { 1.1, 2.1 }, afterOwn = 0.40, afterOwnAway = { 0.6, 1.3 }, gap = 6.8, speed = 5 }
Rules.BALANCE = { back = 16, wait = 1.0, stagger = 1.15, parried = 35 } -- poise per second, how long he stumbles at 0
Rules.DOWN = { rest = { 0.5, 0.9 }, upSpeed = 1.55, blend = 0.35 }

-- ===== the alley ===== attribute Slam on a part or a model
Rules.SLAM = {
	wall = { damage = 10, poise = 45, stun = 0.9 },
	metal = { damage = 11, poise = 50, stun = 1.0 },
	shelf = { damage = 9, poise = 45, stun = 0.8 },
	fence = { damage = 4, poise = 20, stun = 0.6, back = 1.4 },
	trip = { damage = 6, falls = true, down = 2.4 },
}
Rules.SLAM_YOU = { wall = 8, metal = 8, shelf = 7, fence = 3, trip = 4, still = 0.5 }

-- ===== the pistol ===== times on the clocks of FistKeys.DRAW and FistKeys.DISARM
Rules.PISTOL = {
	after = 28, far = 14, farFor = 3, knife = 0.80, -- he also goes for it after this time, when you stay this far away for so long, or at this share of life when you hold a knife
	room = { 5.6, 6.6 }, wall = 12, -- he breaks away to here first, toward the nearest wall or barrier within 12 studs, so that he has something at his back
	press = { 0.20, 1.55 }, out = 0.82, gap = 8, look = 0.5, start = 4.95, dash = 0.24, -- GRAB works between these times of DRAW from this far (pressed earlier than `out` it waits until the gun comes round his hip). start = where the paired animation begins, dash = how long you need to get there
	fire = 1.55, every = 0.80, miss = 2, hit = 0.40, damage = 12, drop = 2, dropFor = 0.80, rounds = 12, -- the first two shots miss, after every second one his arm sinks: GRAB again
	mash = { touch = 8, pc = 10, pad = 9, from = 0.30, leak = 0.45, limit = 8, easier = 2 }, -- so many taps on the red button and it is out of his hand, a tap counts from this time on, so many taps are lost per second, after so many seconds he tears himself loose and shoots, then the next try needs so many less (easier)
	closer = 9, shotYou = 35, -- closer = degrees the muzzle comes nearer with every pull you miss
	least = 5, given = 11,
}

-- ===== you go down =====
Rules.YOU = { wind = 35, windTime = 2.6, windStamina = 70, regenWait = 8, regen = 5, help = { tell = 0.12, damage = 0.15, most = 2 } } -- help: per lost fight, the player is never told
Rules.FIRST = { away = 2.2, tell = 1.3, hint = 5, times = 3 } -- the very first haymaker of his life: Beto steps back this long before it, the words stand there meanwhile, and it is announced longer. Missed: the words come again, at most so many times
Rules.SPEED = { walk = 9, side = 8.5, back = 7.5, punching = 0.6, blocking = 0.55, loading = 0.5, rocked = 0.6 }
Rules.LOCK = { gap = 9, angle = 40, touch = 7, pad = 4.5, mouse = 2.2, most = 110, mostMouse = 45, quiet = 0.12, inPunch = 1.6 }
Rules.NEAR = 2.4 -- no head comes closer to the eye than this

local game_ = script and script.Parent and script.Parent:FindFirstChild("GameRules")
if game_ then -- the switches of the whole game win
	Rules.SWITCH.GUN_KILLS = require(game_).GUN_KILLS
end
return Rules
