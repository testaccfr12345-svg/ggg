-- ZombieClient: ONE client script (LocalScript in StarterPlayer > StarterPlayerScripts) - how every zombie looks and
-- sounds on this player's computer (2026-11-22). ZombieAI (server) moves them and sets ZState / ZAlert / ZAttack.
--   look  - the classic R6 zombie: standing about it sways, head lolling, arms hanging; shambling about, a slow
--           dragging walk, arms swinging in time with the legs; after someone, both arms straight out in front,
--           leaning in, a faster lurch; a runner (ZRunner) chasing runs with the players' own run animation; attacks: hooks, an
--           overhead smash, a lunging grab, the runner's pounce - drawn by turning its joints each frame
--           (Motor6D.Transform), everything above the legs on springs
--   sound - one zombie voice (made with ElevenLabs, "Sounds/Zombie", matched to one voice by pitch / tone): groans now
--           and then standing about, a snarl when it spots someone, growls while chasing, a pained grunt when hurt, a
--           death groan (no sound on the attacks). One voice at a time per zombie: a more important sound cuts in
--           (the old one gone in 0.06 s).

local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local RANGE = 400
-- the runner (model attribute ZRunner) chasing runs like the players do: their own run animation (the one the movement
-- LocalScript plays sprinting), at their sprint speed (24 = the animation at normal speed; slower, it's slowed to match)
local RUN_ANIM = "rbxassetid://121782670580932"
local RUN_SPEED = 24
local rng = Random.new()

-- ============================================================================================
-- SOUNDS: start / stop = the part of the file that is the sound, vol = loudness (vol * 0.5 is used), rate = played
-- faster / slower (lines them up into one voice), range = how far it carries (studs)
-- ============================================================================================
local ZOMBIE_SOUNDS = {
	idle = { range = 55, prio = 0,
		{ id = "rbxassetid://138046268314593", start = 0.1, stop = 4.74, vol = 5.7 }, -- Idle2
		{ id = "rbxassetid://100397049168392", start = 0.09, stop = 3.66, vol = 3.3 }, -- Idle4
	},
	chase = { range = 75, prio = 1,
		{ id = "rbxassetid://76404390325172", start = 0.22, stop = 6.92, vol = 11.3 }, -- Chase4
		{ id = "rbxassetid://86094617468049", start = 0.21, stop = 6.29, vol = 15.3, rate = 1.15 }, -- Chase3
	},
	alert = { range = 90, prio = 2,
		{ id = "rbxassetid://128928156899399", start = 0.12, stop = 4.4, vol = 2.2 }, -- Alert1
		{ id = "rbxassetid://101430103062835", start = 0.15, stop = 3.5, vol = 3.3, rate = 0.85 }, -- Alert4
	},
	-- (no attack sound - user 2026-11-22: "remove the hit sounds"; Attack1 72977320274670 / Attack2 136920825187186 unused)
	hurt = { range = 70, prio = 4,
		{ id = "rbxassetid://87992806741746", start = 0.06, stop = 2.85, vol = 2.5 }, -- Hurt6
		{ id = "rbxassetid://126242930664392", start = 0.18, stop = 2.96, vol = 1.8, rate = 1.1 }, -- Hurt4
	},
	death = { range = 80, prio = 5,
		{ id = "rbxassetid://110413673410949", start = 0.12, stop = 3.42, vol = 2.6, rate = 0.85 }, -- Death5
		{ id = "rbxassetid://124008837437696", start = 0.22, stop = 7.07, vol = 11.4, rate = 0.85 }, -- Death4
	},
}
local CAVE_SOUNDS = {
	idle = { range = 55, prio = 0,
		{ id = "rbxassetid://81758033829243", start = 0.55, stop = 3.4, vol = 15.6 },
		{ id = "rbxassetid://117306855435849", start = 0, stop = 0.33, vol = 5.6, rate = 0.9 },
	},
	chase = { range = 75, prio = 1,
		{ id = "rbxassetid://130566752608779", start = 0, stop = 0.89, vol = 3.3 },
		{ id = "rbxassetid://90391484214282", start = 0.7, stop = 2.25, vol = 2 },
		{ id = "rbxassetid://122304283083135", start = 0.05, stop = 1.04, vol = 1.6 },
	},
	alert = { range = 90, prio = 2,
		{ id = "rbxassetid://117227943228354", start = 0.1, stop = 0.77, vol = 3.1 },
		{ id = "rbxassetid://135039199621163", start = 0.4, stop = 1.7, vol = 10 },
	},
	attack = { range = 70, prio = 3,
		{ id = "rbxassetid://140050903938664", start = 0, stop = 0.46, vol = 3 },
		{ id = "rbxassetid://102714515495382", start = 0.05, stop = 0.45, vol = 2.7 },
	},
	hurt = { range = 70, prio = 4,
		{ id = "rbxassetid://111132726353728", start = 0.4, stop = 0.9, vol = 2.4 },
		{ id = "rbxassetid://112130538180009", start = 0.75, stop = 1.6, vol = 2.3 },
	},
	death = { range = 80, prio = 5,
		{ id = "rbxassetid://113726311897412", start = 0.45, stop = 1.55, vol = 2.2, rate = 0.82 },
		{ id = "rbxassetid://100667555183420", start = 0.2, stop = 1.5, vol = 2.9, rate = 0.85 },
	},
}
local CAVEW_SOUNDS = {
	idle = { range = 55, prio = 0,
		{ id = "rbxassetid://88359648351905", start = 0, stop = 1.88, vol = 2.3 },
		{ id = "rbxassetid://135358194822402", start = 0, stop = 1.89, vol = 2.3 },
	},
	chase = { range = 75, prio = 1,
		{ id = "rbxassetid://111274413079720", start = 0, stop = 1.47, vol = 4.6 },
		{ id = "rbxassetid://71244244379603", start = 0, stop = 1.56, vol = 4.6 },
	},
	alert = { range = 90, prio = 2,
		{ id = "rbxassetid://77689693954492", start = 0, stop = 0.72, vol = 4 },
		{ id = "rbxassetid://98257656657613", start = 0, stop = 0.66, vol = 4 },
	},
	attack = { range = 70, prio = 3,
		{ id = "rbxassetid://93166996606432", start = 0, stop = 0.44, vol = 3 },
		{ id = "rbxassetid://86095190987859", start = 0, stop = 0.4, vol = 3 },
	},
	hurt = { range = 70, prio = 4,
		{ id = "rbxassetid://84002723586482", start = 0, stop = 0.46, vol = 5 },
		{ id = "rbxassetid://127573131063859", start = 0, stop = 0.42, vol = 5 },
	},
	death = { range = 80, prio = 5,
		{ id = "rbxassetid://91892549025868", start = 0, stop = 2.03, vol = 3.4 },
		{ id = "rbxassetid://82496735238357", start = 0, stop = 2.3, vol = 3.4 },
	},
}
local function soundsFor(model)
	if model:GetAttribute("Caveman") ~= true then
		return ZOMBIE_SOUNDS
	end
	return model:GetAttribute("Cavewoman") == true and CAVEW_SOUNDS or CAVE_SOUNDS
end

-- ============================================================================================
-- POSES: joint turns (radians) - shoulders / hips turn about their joint's Z (forward is + for the right side, - for
-- the left), the root joint leans the body forward (+), the neck nods the head forward (+) / tilts it (roll)
-- ============================================================================================
local POSE = {
	-- arms: raised forward, armOut: + in towards the middle / - out to the side (shoulder X), legs: the swing of a
	-- step (hip Z), swing: how much the arms swing against the legs walking, sway: standing sway
	idle = { arms = 0.22, armOut = -0.08, swing = 0, sway = 0.1, lean = 0.14, nod = 0.28, roll = 0.22, legs = 0.35 },
	wander = { arms = 0.3, armOut = -0.1, swing = 0.22, sway = 0.04, lean = 0.18, nod = 0.22, roll = 0.16, legs = 0.42 },
	chase = { arms = 1.45, armOut = 0.18, swing = 0.1, sway = 0, lean = 0.3, nod = -0.08, roll = 0.05, legs = 0.7 },
	attack = { arms = 1.4, armOut = 0.18, swing = 0.05, sway = 0, lean = 0.32, nod = -0.12, roll = 0.03, legs = 0.5 },
	-- a runner (model attribute ZRunner) chasing: a real sprint - bent right over, long strides, both arms pumping hard
	-- forward and back against the legs
	run = { arms = 0.35, armOut = 0.12, swing = 1.05, sway = 0, lean = 0.55, nod = 0.08, roll = 0.05, legs = 0.95 },
}
-- the cavemen (model attribute Caveman - ZombieAI's CAVE, 2026-12-03): a big dumb brute, not a corpse - hunched,
-- chin out, heavy arms hanging a little out from the body; lumbering about with big slow arm swings; after someone a
-- stooping charge, arms swinging wide. No zombie voice (no caveman sounds yet).
local CAVE_POSE = {
	idle = { arms = 0.12, armOut = -0.2, swing = 0, sway = 0.07, lean = 0.22, nod = -0.18, roll = 0.04, legs = 0.35 },
	wander = { arms = 0.1, armOut = -0.2, swing = 0.5, sway = 0.03, lean = 0.24, nod = -0.15, roll = 0.03, legs = 0.45 },
	chase = { arms = 0.3, armOut = -0.24, swing = 0.85, sway = 0, lean = 0.36, nod = -0.25, roll = 0.02, legs = 0.75 },
	attack = { arms = 0.5, armOut = -0.2, swing = 0.2, sway = 0, lean = 0.3, nod = -0.2, roll = 0.02, legs = 0.5 },
	-- running from zombies (ZombieAI "flee"): bent forward, long strides, arms flailing big
	flee = { arms = 0.25, armOut = -0.3, swing = 1.1, sway = 0, lean = 0.42, nod = -0.1, roll = 0.04, legs = 0.85 },
	-- warning a player off (ZombieAI "warn"): puffed up, leaning back, chin high, the arms hanging as they do standing
	-- (user: not raised) (the huffs and the head snapping are added in pose())
	warn = { arms = 0.12, armOut = -0.2, swing = 0, sway = 0.04, lean = -0.04, nod = -0.38, roll = 0, legs = 0.35 },
}
-- (2026-12-03, user: the one-arm hits "glitched and not smooth" - the haymaker now stays in the arm's natural range:
-- raised high and out to the side (rOut -1.0..-1.35 / ra 1.9-2.5), round to in front (rOut 0.95 / ra 1.4), follow-through
-- across (rOut 1.3 / ra 1.15); the body's twist does the rest)
-- a caveman's swings: the zombies' key times (ATTACK.TIMES / EASE) played at CAVE_SLOW speed, for ZombieAI's slow
-- 0.6 s wind-up (the blow lands 0.57-0.67 s in). A wild haymaker with either arm - swung right back out to the side,
-- then round so hard it over-turns - or a two-fisted hammer blow from high over its head (never twice running).
-- (arm keys checked on the R6 rig: wind-up rOut -1.8 / ra -0.5 = the hand out to the side and back, rOut 0.9 / ra 1.45 =
-- out in front, rOut 2.0 / ra 1.0 = across the body; rOut -0.25 / ra 2.9 = over the head, rOut 1.3 / ra 1.3 = low in front)
local CAVE_SLOW = 0.63
local CAVE_ATTACK = {
	haymakerR = {
		{ ra = 1.9, rOut = -1.0, yaw = 0.4, lean = 0.12, nod = -0.08 },
		{ ra = 2.5, rOut = -1.35, la = 0.9, lOut = 0.25, yaw = 0.75, lean = 0, turn = 0.25, nod = -0.12 },
		{ ra = 1.4, rOut = 0.95, la = 0.6, lOut = 0.2, yaw = -0.65, lean = 0.5, step = 0.45, turn = -0.35, nod = 0.1 },
		{ ra = 1.36, rOut = 1.02, la = 0.6, lOut = 0.2, yaw = -0.7, lean = 0.52, step = 0.45, turn = -0.38, nod = 0.12 },
		{ ra = 1.15, rOut = 1.3, la = 0.7, lOut = 0.2, yaw = -0.85, lean = 0.5, step = 0.45, turn = -0.45, nod = 0.06 },
	},
	haymakerL = {
		{ la = 1.9, lOut = -1.0, yaw = -0.4, lean = 0.12, nod = -0.08 },
		{ la = 2.5, lOut = -1.35, ra = 0.9, rOut = 0.25, yaw = -0.75, lean = 0, turn = -0.25, nod = -0.12 },
		{ la = 1.4, lOut = 0.95, ra = 0.6, rOut = 0.2, yaw = 0.65, lean = 0.5, step = -0.45, turn = 0.35, nod = 0.1 },
		{ la = 1.36, lOut = 1.02, ra = 0.6, rOut = 0.2, yaw = 0.7, lean = 0.52, step = -0.45, turn = 0.38, nod = 0.12 },
		{ la = 1.15, lOut = 1.3, ra = 0.7, rOut = 0.2, yaw = 0.85, lean = 0.5, step = -0.45, turn = 0.45, nod = 0.06 },
	},
	hammer = {
		{ ra = 2.2, la = 2.2, rOut = -0.2, lOut = -0.2, lean = 0, nod = -0.2 },
		{ ra = 3.0, la = 3.0, rOut = -0.3, lOut = -0.3, lean = -0.3, nod = -0.4 },
		{ ra = 1.3, la = 1.3, rOut = 1.3, lOut = 1.3, lean = 0.75, nod = 0.35, step = 0.4 },
		{ ra = 1.25, la = 1.25, rOut = 1.32, lOut = 1.32, lean = 0.78, nod = 0.38, step = 0.4 },
		{ ra = 1.0, la = 1.0, rOut = 1.2, lOut = 1.2, lean = 0.85, nod = 0.45, step = 0.4 },
	},
}
local BLEND = 6
-- (an R6 leg is 2 long: a leg swung `a` either way sweeps its foot 4 * sin(a) - the body must move exactly that far
-- per half step, or the feet slide over the ground)
local LEG = 2
-- springs smoothing everything above the legs (how fast they follow, how much they overshoot and settle): no pose
-- ever jumps, a blow snaps in and settles with a little give
local SPRING = { arms = { 22, 0.62 }, body = { 15, 0.7 }, hitArms = { 38, 0.55 }, hitBody = { 28, 0.6 } }
-- the attacks: key poses at times (s from the swing starting; the strike lands at 0.36-0.42 - when the server's hit
-- lands), each reached with its own easing. ra / la: right / left arm raised, rOut / lOut: arm in across the body (+) /
-- out (-), yaw: upper body turned (+ = to its left), lean, step: the right leg forward, nod: head down (+), turn: head
-- turned (+ = left). Keys not given hold the stance's value. The blow holds a moment on impact (with a jolt), follows
-- through past it, then eases back.
local ATTACK = {
	TIMES = { 0.1, 0.26, 0.36, 0.42, 0.54, 0.98 },
	EASE = { "out", "inout", "in", "hold", "out", "smooth" },
	hookR = {
		{ ra = 1.7, rOut = -0.7, yaw = 0.25, lean = 0.2 },
		{ ra = 2.2, rOut = -1.2, la = 1.0, lOut = 0.3, yaw = 0.55, lean = 0.06, turn = 0.2 },
		{ ra = 1.35, rOut = 0.95, la = 0.6, lOut = 0.2, yaw = -0.55, lean = 0.48, step = 0.4, turn = -0.35, nod = 0.1 },
		{ ra = 1.3, rOut = 1.0, la = 0.6, lOut = 0.2, yaw = -0.6, lean = 0.5, step = 0.4, turn = -0.38, nod = 0.12 },
		{ ra = 1.1, rOut = 1.25, la = 0.7, lOut = 0.2, yaw = -0.72, lean = 0.44, step = 0.4, turn = -0.45, nod = 0.05 },
	},
	hookL = {
		{ la = 1.7, lOut = -0.7, yaw = -0.25, lean = 0.2 },
		{ la = 2.2, lOut = -1.2, ra = 1.0, rOut = 0.3, yaw = -0.55, lean = 0.06, turn = -0.2 },
		{ la = 1.35, lOut = 0.95, ra = 0.6, rOut = 0.2, yaw = 0.55, lean = 0.48, step = -0.4, turn = 0.35, nod = 0.1 },
		{ la = 1.3, lOut = 1.0, ra = 0.6, rOut = 0.2, yaw = 0.6, lean = 0.5, step = -0.4, turn = 0.38, nod = 0.12 },
		{ la = 1.1, lOut = 1.25, ra = 0.7, rOut = 0.2, yaw = 0.72, lean = 0.44, step = -0.4, turn = 0.45, nod = 0.05 },
	},
	smash = {
		{ ra = 2.0, la = 2.0, lean = 0.05, nod = -0.1 },
		{ ra = 3.0, la = 3.0, rOut = -0.2, lOut = -0.2, lean = -0.25, nod = -0.35 },
		{ ra = 0.35, la = 0.35, rOut = 0.35, lOut = 0.35, lean = 0.7, nod = 0.35, step = 0.35 },
		{ ra = 0.3, la = 0.3, rOut = 0.36, lOut = 0.36, lean = 0.72, nod = 0.38, step = 0.35 },
		{ ra = 0.15, la = 0.15, rOut = 0.3, lOut = 0.3, lean = 0.78, nod = 0.42, step = 0.35 },
	},
	-- the runner's pounce: drops low, arms swept back, then springs forward with both arms thrust out at them
	pounce = {
		{ ra = 0.9, la = 0.9, lean = 0.62, step = -0.2 },
		{ ra = 0.45, la = 0.45, rOut = -0.3, lOut = -0.3, lean = 0.78, step = -0.3, nod = -0.1 },
		{ ra = 1.85, la = 1.85, rOut = 0.35, lOut = 0.35, lean = 0.35, step = 0.55, nod = 0.2 },
		{ ra = 1.82, la = 1.82, rOut = 0.38, lOut = 0.38, lean = 0.36, step = 0.55, nod = 0.22 },
		{ ra = 1.6, la = 1.6, rOut = 0.5, lOut = 0.5, lean = 0.5, step = 0.5, nod = 0.3 },
	},
	grab = {
		{ ra = 1.2, la = 1.2, lean = 0.1, nod = -0.1 },
		{ ra = 1.9, la = 1.9, rOut = -0.4, lOut = -0.4, lean = 0.2, nod = -0.2 },
		{ ra = 1.5, la = 1.5, rOut = 0.55, lOut = 0.55, lean = 0.65, nod = 0.25, step = 0.45 },
		{ ra = 1.48, la = 1.48, rOut = 0.6, lOut = 0.6, lean = 0.66, nod = 0.3, step = 0.45 },
		{ ra = 1.35, la = 1.35, rOut = 0.72, lOut = 0.72, lean = 0.56, nod = 0.42, step = 0.45 },
	},
	-- the lunge (ZombieAI ZLunge - 2026-11-30): coils down, springs at them both arms thrust out, grabs, gathers itself
	-- (the legs' split stride and the lift are done in pose() - lungeW)
	lunge = {
		{ ra = 0.8, la = 0.8, rOut = -0.2, lOut = -0.2, lean = 0.62, nod = -0.18 },
		{ ra = 1.8, la = 1.8, rOut = 0.3, lOut = 0.3, lean = 0.5, nod = 0.12 },
		{ ra = 1.6, la = 1.6, rOut = 0.6, lOut = 0.6, lean = 0.72, nod = 0.32 },
		{ ra = 1.58, la = 1.58, rOut = 0.62, lOut = 0.62, lean = 0.74, nod = 0.35 },
		{ ra = 1.45, la = 1.45, rOut = 0.55, lOut = 0.55, lean = 0.58, nod = 0.28 },
	},
}

local tracked = {}
local starting = {}

local function newVoice(model, sounds)
	local head = model:FindFirstChild("Head")
	if not head then
		return nil
	end
	local v = { head = head, sounds = sounds, pool = {}, untilT = 0, prio = -1, nextIdle = os.clock() + rng:NextNumber(2, 10), nextChase = 0 }
	for kind, list in pairs(sounds) do
		v.pool[kind] = {}
		for i, e in ipairs(list) do
			local so = Instance.new("Sound")
			so.Name = "Zombie_" .. kind .. i
			so.SoundId = e.id
			so.RollOffMode = Enum.RollOffMode.LinearSquare
			so.RollOffMinDistance = 8
			so.RollOffMaxDistance = list.range
			so.Parent = head
			table.insert(v.pool[kind], { snd = so, e = e })
		end
	end
	return v
end

local function say(me, kind)
	local v = me.voice
	if not v or not v.head.Parent then
		return
	end
	local cam = workspace.CurrentCamera
	local list = v.sounds[kind]
	if not list then
		return
	end
	if cam and (cam.CFrame.Position - v.head.Position).Magnitude > list.range then
		return
	end
	local now = os.clock()
	local wait = 0
	if now < v.untilT then
		if list.prio <= v.prio then
			return
		end
		-- (a more important sound cuts in: the old one gone in 0.06 s)
		local old = v.current
		if old then
			old.token = (old.token or 0) + 1
			TweenService:Create(old.snd, TweenInfo.new(0.06), { Volume = 0 }):Play()
			local snd = old.snd
			task.delay(0.06, function()
				snd:Stop()
			end)
		end
		wait = 0.06
	end
	local free = {}
	for _, p in ipairs(v.pool[kind]) do
		if p.snd.IsLoaded and p ~= v.lastOf then
			table.insert(free, p)
		end
	end
	if #free == 0 then
		for _, p in ipairs(v.pool[kind]) do
			if p.snd.IsLoaded then
				table.insert(free, p)
			end
		end
	end
	local p = free[rng:NextInteger(1, math.max(1, #free))]
	if not p then
		return
	end
	v.lastOf = p
	local e, so = p.e, p.snd
	so.PlaybackSpeed = (e.rate or 1) * rng:NextNumber(0.96, 1.04)
	local volume = math.min(10, e.vol * 0.5)
	local length = (e.stop - e.start) / so.PlaybackSpeed
	p.token = (p.token or 0) + 1
	local token = p.token
	v.current, v.prio, v.untilT = p, list.prio, now + wait + length
	task.delay(wait, function()
		if p.token ~= token then
			return
		end
		so.Volume = volume
		so.TimePosition = e.start
		so:Play()
		-- (a short fade at the end - no hard cut)
		local fade = math.min(0.3, length * 0.2)
		task.delay(length - fade, function()
			if p.token == token then
				TweenService:Create(so, TweenInfo.new(fade), { Volume = 0 }):Play()
			end
		end)
		task.delay(length, function()
			if p.token == token then
				so:Stop()
			end
		end)
	end)
end

-- ============================================================================================
-- the death fall, here at once (2026-11-30, user: "when I cut their head it waits a moment, then it goes to dying").
-- The server runs the ragdoll (ZombieRagdoll), and a body the server moves is shown on a screen ~0.25 s late (Roblox
-- holds it back to keep it smooth - measured: head off 10-20 ms after the cut on the server, ~250 ms here). The blade,
-- the blood and the sound came at once, the body a beat later. So this screen drops its own copy of the body straight
-- away, from the pose it shows, with the server's push and the head off; the server's body is hidden here meanwhile.
-- Once that lies still (ZombieRagdoll anchors it) the copy slides onto it in FALL.MERGE s and is taken away - the
-- body ends where everyone else has it.
-- ============================================================================================
local FALL = {
	RANGE = 160, -- studs from the camera (farther off: the server's fall only)
	MERGE = 0.35, -- s: the copy sliding onto the server's body once that is at rest
	MAX = 8, -- s: merged by then even if the server's body is still moving
	-- (as ZombieRagdoll: the joints' range, the R6 joints, the body's parts, clothes -> the limb they cover)
	LIMITS = { Neck = { 40, 45 }, ["Left Shoulder"] = { 95, 60 }, ["Right Shoulder"] = { 95, 60 }, ["Left Hip"] = { 70, 20 }, ["Right Hip"] = { 70, 20 } },
	JOINTS = {
		Neck = { "Head", Vector3.new(0, 1, 0) },
		["Right Shoulder"] = { "Right Arm", Vector3.new(1, 0.5, 0) },
		["Left Shoulder"] = { "Left Arm", Vector3.new(-1, 0.5, 0) },
		["Right Hip"] = { "Right Leg", Vector3.new(0.5, -1, 0) },
		["Left Hip"] = { "Left Leg", Vector3.new(-0.5, -1, 0) },
	},
	CORE = { Head = true, Torso = true, ["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true },
	CLOTHES = { Body = "Torso", Hat = "Head", R_Arm = "Right Arm", L_Arm = "Left Arm", R_Leg = "Right Leg", L_Leg = "Left Leg", t = "Head" },
	BODY = PhysicalProperties.new(0.9, 0.9, 0, 1, 100),
	KEEP = { Decal = true, Texture = true, SpecialMesh = true }, -- (what a copied part keeps - the face, the head's shape)
	list = {},
}
FALL.folder = Instance.new("Folder")
FALL.folder.Name = "ZombieFallFx"
FALL.folder.Parent = workspace

local function fallCopy(p)
	local c = p:Clone()
	for _, ch in ipairs(c:GetChildren()) do
		if not FALL.KEEP[ch.ClassName] then
			ch:Destroy()
		end
	end
	c.CFrame = p.CFrame
	c.Anchored = false
	c.CanQuery, c.CanTouch = false, false
	-- (the zombies' limbs are old parts with studs on top and inlets underneath - not drawn on a character, drawn on a
	-- copy that isn't one: "the arms turn into studs", user 2026-11-30; all smooth)
	for _, s in ipairs({ "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }) do
		c[s] = Enum.SurfaceType.Smooth
	end
	return c
end
local function fallHide(f, on)
	for _, p in ipairs(f.real) do
		if p.Parent then
			p.LocalTransparencyModifier = on and 1 or 0
			for _, d in ipairs(p:GetChildren()) do
				if d:IsA("Decal") then
					d.LocalTransparencyModifier = on and 1 or 0
				end
			end
		end
	end
end
-- the head off (the sword's finisher): its joint gone, it flies up and along the cut, spinning (as ZombieRagdoll)
function FALL.behead(f)
	if f.headOff or not f.head then
		return
	end
	f.headOff = true
	if f.neck then
		f.neck:Destroy()
		f.neck = nil
	end
	local dir = f.model:GetAttribute("HitDir")
	local flat = typeof(dir) == "Vector3" and Vector3.new(dir.X, 0, dir.Z) or Vector3.zero
	flat = flat.Magnitude > 0.05 and flat.Unit or Vector3.zero
	local mass = f.head:GetMass()
	f.head:ApplyImpulse((flat * 0.55 + Vector3.yAxis * 0.85).Unit * mass * 24)
	f.head:ApplyAngularImpulse(Vector3.new(rng:NextNumber() - 0.5, rng:NextNumber() - 0.5, rng:NextNumber() - 0.5) * mass * 6)
end
function FALL.start(me)
	local model = me.model
	local torso = model:FindFirstChild("Torso")
	local cam = workspace.CurrentCamera
	if me.fall or not torso or not cam or (cam.CFrame.Position - torso.Position).Magnitude > FALL.RANGE then
		return
	end
	-- (only on the screen of the player nearest it - who struck it; the others see the server's fall)
	local Players = game:GetService("Players")
	local mine = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if not mine then
		return
	end
	local myDist = (mine.Position - torso.Position).Magnitude
	for _, pl in ipairs(Players:GetPlayers()) do
		local r = pl ~= Players.LocalPlayer and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
		if r and (r.Position - torso.Position).Magnitude < myDist - 0.5 then
			return
		end
	end
	-- (the copy, posed as this screen shows it now - before the server's ragdoll arrives)
	local copy = Instance.new("Model")
	copy.Name = model.Name .. " (falling)"
	local f = { model = model, copy = copy, real = {}, copyOf = {}, at = os.clock() }
	me.fall = f
	-- (copied: the body's own parts only - plain parts, drawn at once. NOT copied: its clothes / hat (MeshParts with a
	-- SurfaceAppearance - one made or moved on this screen showed blank for a moment: "studs", user 2026-11-30) and
	-- arrows in it: the real ones stay as they are and follow the copied limb they're on - their welds let go and them
	-- held, on this screen only, until the hand-over)
	f.follow = {}
	local function limbOf(p)
		local limb = model:FindFirstChild(FALL.CLOTHES[p.Name] or "")
		if not (limb and limb:IsA("BasePart") and FALL.CORE[limb.Name]) then
			limb = nil
			for name in pairs(FALL.CORE) do
				local l = model:FindFirstChild(name)
				if l and (not limb or (l.Position - p.Position).Magnitude < (limb.Position - p.Position).Magnitude) then
					limb = l
				end
			end
		end
		return limb
	end
	local function follow(p, limb, arrow)
		if not limb or f.follow[p] then
			return
		end
		local fo = { limb = limb, off = limb.CFrame:ToObjectSpace(p.CFrame), arrow = arrow, welds = {} }
		for _, w in ipairs(p:GetChildren()) do
			if (w:IsA("WeldConstraint") or w:IsA("Weld")) and w.Enabled then
				w.Enabled = false
				table.insert(fo.welds, w)
			end
		end
		p.Anchored = true
		f.follow[p] = fo
	end
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") and FALL.CORE[p.Name] then
			local c = fallCopy(p)
			c.Parent = copy
			f.copyOf[p] = c
			table.insert(f.real, p)
		end
	end
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and not f.copyOf[p] then
			follow(p, limbOf(p))
		end
	end
	local stuck = workspace:FindFirstChild("StuckArrows")
	if stuck then
		for _, a in ipairs(stuck:GetChildren()) do
			local w = a:IsA("BasePart") and a:FindFirstChildWhichIsA("WeldConstraint")
			local host = w and ((w.Part0 and w.Part0 ~= a and w.Part0:IsDescendantOf(model) and w.Part0)
				or (w.Part1 and w.Part1 ~= a and w.Part1:IsDescendantOf(model) and w.Part1))
			if host then
				follow(a, f.copyOf[host] and host or (f.follow[host] and f.follow[host].limb) or limbOf(host), true)
			end
		end
	end
	local ct = f.copyOf[torso]
	-- (the body's parts solid and heavy)
	local total = 0
	for _, c in ipairs(copy:GetChildren()) do
		if FALL.CORE[c.Name] then
			c.CanCollide, c.Massless = true, false
			c.CustomPhysicalProperties = FALL.BODY
			total += c:GetMass()
		end
	end
	-- (the joints: ball sockets where they are now, the same range as the server's)
	for name, jd in pairs(FALL.JOINTS) do
		local limb = copy:FindFirstChild(jd[1])
		if limb and ct then
			local m6 = torso:FindFirstChild(name)
			local at = ct.CFrame * ((m6 and m6:IsA("Motor6D")) and m6.C0.Position or jd[2])
			local sign = name == "Neck" and 1 or -1
			local a0 = Instance.new("Attachment")
			a0.CFrame = ct.CFrame:ToObjectSpace(CFrame.fromMatrix(at, ct.CFrame.UpVector * sign, ct.CFrame.RightVector))
			a0.Parent = ct
			local a1 = Instance.new("Attachment")
			a1.CFrame = limb.CFrame:ToObjectSpace(CFrame.fromMatrix(at, limb.CFrame.UpVector * sign, limb.CFrame.RightVector))
			a1.Parent = limb
			local lim = FALL.LIMITS[name]
			local b = Instance.new("BallSocketConstraint")
			b.Attachment0, b.Attachment1 = a0, a1
			b.LimitsEnabled = true
			b.UpperAngle = lim[1]
			b.TwistLimitsEnabled = true
			b.TwistLowerAngle, b.TwistUpperAngle = -lim[2], lim[2]
			b.Restitution = 0
			b.Parent = limb
			local friction = 0.12 * limb:GetMass() * workspace.Gravity
			task.delay(0.7, function()
				if b.Parent then
					b.MaxFrictionTorque = friction
				end
			end)
			local nc = Instance.new("NoCollisionConstraint")
			nc.Part0, nc.Part1 = ct, limb
			nc.Parent = limb
			if name == "Neck" then
				f.neck, f.head = b, limb
			end
		end
	end
	local ll, rl = copy:FindFirstChild("Left Leg"), copy:FindFirstChild("Right Leg")
	if ll and rl then
		local nc = Instance.new("NoCollisionConstraint")
		nc.Part0, nc.Part1 = ll, rl
		nc.Parent = ll
	end
	f.head = f.head or copy:FindFirstChild("Head")
	copy.Parent = FALL.folder
	fallHide(f, true)
	-- (the push from the hit, as the server gives it: along the blow, the body a little, the part hit more)
	if ct then
		local dir = model:GetAttribute("HitDir")
		local hitAt = model:GetAttribute("HitAt")
		local power = model:GetAttribute("HitPower") or 6
		local fresh = (model:GetAttribute("HitTime") or 0) > workspace:GetServerTimeNow() - 2
		if typeof(dir) ~= "Vector3" or dir.Magnitude < 0.1 or not fresh then
			dir, hitAt = -ct.CFrame.LookVector, nil
		end
		dir = Vector3.new(dir.X, math.max(dir.Y, -0.2), dir.Z).Unit
		ct:ApplyImpulse(dir * total * power * 0.35)
		local hp = copy:FindFirstChild(model:GetAttribute("HitPart") or "")
		if not (hp and FALL.CORE[hp.Name]) then
			hp = ct
		end
		if typeof(hitAt) == "Vector3" and (hitAt - hp.Position).Magnitude < 4 then
			hp:ApplyImpulseAtPosition(dir * hp:GetMass() * power * 1.6, hitAt)
		else
			hp:ApplyImpulse(dir * hp:GetMass() * power * 1.6)
		end
		local tip = Vector3.yAxis:Cross(dir)
		tip = tip.Magnitude > 0.05 and tip.Unit or ct.CFrame.RightVector
		ct:ApplyAngularImpulse(tip * total * 0.6 + Vector3.yAxis * total * (rng:NextNumber() - 0.5) * 0.6)
	end
	-- (the head off - now, or when the server says so a moment later)
	if model:GetAttribute("Beheaded") then
		FALL.behead(f)
	else
		f.headConn = model:GetAttributeChangedSignal("Beheaded"):Connect(function()
			FALL.behead(f)
		end)
	end
	FALL.list[f] = me
end
-- each frame: a copy at rest is frozen and where it lies is sent to the server (ZombieRagdoll lays the body there);
-- once the body is there the copy is swapped for it - nothing moves. Refused / no answer: the copy slides onto the
-- server's body at rest instead.
RunService.Heartbeat:Connect(function(dt)
	for f, me in pairs(FALL.list) do
		local torso = f.model:FindFirstChild("Torso")
		local gone = not f.model.Parent or not torso
		local now = os.clock()
		if not f.reported and not gone then
			local moving = false
			for _, c in pairs(f.copyOf) do
				if FALL.CORE[c.Name] and (c.AssemblyLinearVelocity.Magnitude > 0.5 or c.AssemblyAngularVelocity.Magnitude > 0.8) then
					moving = true
					break
				end
			end
			f.still = moving and 0 or (f.still or 0) + dt
			if (f.still > 0.4 and now - f.at > 0.8) or now - f.at > 5 then
				f.reported = now
				local poses = {}
				for real, c in pairs(f.copyOf) do
					c.Anchored = true
					if real.Parent == f.model then
						poses[real.Name] = c.CFrame
					end
				end
				for p, fo in pairs(f.follow) do
					if p.Parent == f.model and f.copyOf[fo.limb] then
						poses[p.Name] = f.copyOf[fo.limb].CFrame * fo.off
					end
				end
				local remote = game:GetService("ReplicatedStorage"):FindFirstChild("ZombieFallPose")
				if remote then
					remote:FireServer(f.model, poses)
				end
			end
		end
		if not f.mergeAt then
			local posed = not gone and f.model:GetAttribute("FallPosed")
			if gone or (posed == 2 and f.reported) then
				f.mergeAt, f.instant = now, true
			elseif (torso.Anchored and f.reported and now - f.reported > 1.5 and posed ~= true) or now - f.at > FALL.MAX then
				f.mergeAt = now
			end
			if f.mergeAt then
				f.from = {}
				for real, c in pairs(f.copyOf) do
					c.Anchored = true
					f.from[real] = c.CFrame
				end
			end
		end
		if f.mergeAt then
			local k = (gone or f.instant) and 1 or math.min(1, (now - f.mergeAt) / FALL.MERGE)
			k = k * k * (3 - 2 * k)
			for real, c in pairs(f.copyOf) do
				if real.Parent then
					c.CFrame = f.from[real]:Lerp(real.CFrame, k)
				end
			end
			if k >= 1 then
				FALL.list[f] = nil
				if f.headConn then
					f.headConn:Disconnect()
				end
				-- (the clothes / arrows back on the real body: where they sit on it, welded again)
				for p, fo in pairs(f.follow) do
					if p.Parent and fo.limb.Parent then
						p.CFrame = fo.limb.CFrame * fo.off
						for _, w in ipairs(fo.welds) do
							if w.Parent then
								w.Enabled = true
							end
						end
						p.Anchored = not fo.arrow and fo.limb.Anchored
					end
				end
				fallHide(f, false)
				f.copy:Destroy()
			end
		end
		-- (the clothes / arrows on the copy's limbs)
		if FALL.list[f] then
			for p, fo in pairs(f.follow) do
				local c = f.copyOf[fo.limb]
				if c and p.Parent then
					p.CFrame = c.CFrame * fo.off
				end
			end
		end
	end
end)

-- (a zombie tracked again - streamed out and back in: its old listeners go first; each old set made its own fall copy
-- when it died, 2026-11-30)
local zConns = setmetatable({}, { __mode = "k" })
local function track(model)
	if tracked[model] or starting[model] then
		return
	end
	-- (one set-up per zombie, even when it turns up twice while its parts are still arriving)
	starting[model] = true
	local torso = model:WaitForChild("Torso", 10)
	local root = model:WaitForChild("HumanoidRootPart", 10)
	local hum = model:FindFirstChildOfClass("Humanoid")
	starting[model] = nil
	if not torso or not root or not hum then
		return
	end
	local me = {
		model = model, hum = hum, root = root,
		joints = {
			rs = torso:FindFirstChild("Right Shoulder"), ls = torso:FindFirstChild("Left Shoulder"),
			rh = torso:FindFirstChild("Right Hip"), lh = torso:FindFirstChild("Left Hip"),
			neck = torso:FindFirstChild("Neck"), rootJ = root:FindFirstChild("RootJoint"),
		},
		cur = {}, phase = rng:NextNumber(0, 10), t = rng:NextNumber(0, 10),
		lastHealth = hum.Health, flinch = 0, seenAlert = model:GetAttribute("ZAlert"), seenAttack = model:GetAttribute("ZAttack"),
	}
	for k, v in pairs(POSE.idle) do
		me.cur[k] = v
	end
	-- (a caveman - attribute Caveman: its own stance and swings, no zombie voice)
	me.cave = model:GetAttribute("Caveman") == true
	me.voice = newVoice(model, soundsFor(model))
	local oldConns = zConns[model]
	if oldConns then
		for _, c in ipairs(oldConns) do
			c:Disconnect()
		end
	end
	local conns = {}
	zConns[model] = conns
	local function hook(sig, fn)
		table.insert(conns, sig:Connect(fn))
	end
	tracked[model] = me
	hook(hum.HealthChanged, function(h)
		if h < me.lastHealth - 0.5 then
			if h <= 0 then
				say(me, "death")
				FALL.start(me) -- (the fall drawn here at once - not a beat late)
			elseif me.shownAt and os.clock() - me.shownAt < 1.5 then
				me.shownAt = nil -- (already flinched here when the hit landed - below)
			else
				me.flinch = 1
				me.flinchDir = rng:NextNumber() < 0.5 and -1 or 1
				say(me, "hurt")
			end
		end
		me.lastHealth = h
	end)
	-- (2026-12-06, user: "make the fighting not ping based") your own hit on it: it flinches and grunts here the moment the
	-- blow lands (ToolViewModelClient's MeleeLocalHit) - not when the server's damage comes back a round trip later
	local RS = game:GetService("ReplicatedStorage")
	local localHit = RS:FindFirstChild("MeleeLocalHit")
	if not localHit then
		localHit = Instance.new("BindableEvent")
		localHit.Name = "MeleeLocalHit"
		localHit.Parent = RS
	end
	hook(localHit.Event, function(m)
		if m == model and hum.Health > 0 and model:GetAttribute("Ragdolled") ~= true then
			me.flinch = 1
			me.flinchDir = rng:NextNumber() < 0.5 and -1 or 1
			say(me, "hurt")
			me.shownAt = os.clock()
		end
	end)
	hook(model:GetAttributeChangedSignal("ZAlert"), function()
		say(me, "alert")
		if me.voice then
			me.voice.nextChase = os.clock() + 3
		end
	end)
	hook(model:GetAttributeChangedSignal("ZAttack"), function()
		me.swingAt = me.t
		if me.cave then
			-- (a caveman: a haymaker with the arm the server says, now and then the overhead hammer)
			local pick = (model:GetAttribute("ZAttackSide") or 1) == 1 and CAVE_ATTACK.haymakerR or CAVE_ATTACK.haymakerL
			if rng:NextNumber() < 0.3 and me.lastSwing ~= CAVE_ATTACK.hammer then
				pick = CAVE_ATTACK.hammer
			end
			me.swing, me.lastSwing = pick, pick
			say(me, "attack")
			return
		end
		-- (a hook with the arm the server says, now and then a two-handed overhead smash or a lunging grab - never the same
		-- big one twice running)
		-- (a lunge - ZombieAI sets ZLunge with its swipe: the lunge's own pose)
		local lungeAt, atkAt = model:GetAttribute("ZLunge"), model:GetAttribute("ZAttack")
		if typeof(lungeAt) == "number" and typeof(atkAt) == "number" and math.abs(atkAt - lungeAt) < 0.05 then
			me.swing, me.lastSwing = ATTACK.lunge, ATTACK.lunge
			me.lungeAt = me.t
			return
		end
		local roll = rng:NextNumber()
		local pick
		if model:GetAttribute("ZRunner") and roll < 0.45 and me.lastSwing ~= ATTACK.pounce then
			-- (a runner: often the pounce)
			pick = ATTACK.pounce
		elseif roll < 0.22 and me.lastSwing ~= ATTACK.smash then
			pick = ATTACK.smash
		elseif roll < 0.4 and me.lastSwing ~= ATTACK.grab then
			pick = ATTACK.grab
		else
			pick = (model:GetAttribute("ZAttackSide") or 1) == 1 and ATTACK.hookR or ATTACK.hookL
		end
		me.swing, me.lastSwing = pick, pick
		-- (2026-11-22, user: no sound on the hits)
	end)
	-- (a caveman dazed - ZombieAI's daze: what and for how long)
	hook(model:GetAttributeChangedSignal("CaveDaze"), function()
		me.dazeAt, me.dazeKind, me.dazeFor = me.t, model:GetAttribute("CaveDazeKind"), model:GetAttribute("CaveDazeFor") or 1
	end)
	hook(model.AncestryChanged, function(_, parent)
		if not parent and tracked[model] == me then
			tracked[model] = nil
		end
	end)
end

for _, m in ipairs(CollectionService:GetTagged("Zombie")) do
	task.spawn(track, m)
end
CollectionService:GetInstanceAddedSignal("Zombie"):Connect(function(m)
	task.spawn(track, m)
end)

-- ============================================================================================
-- each frame: the pose (after the Animator, before physics)
-- ============================================================================================
local function lerp(a, b, k)
	return a + (b - a) * k
end

local EASE = {
	out = function(x) return 1 - (1 - x) * (1 - x) end,
	inout = function(x) return x < 0.5 and 2 * x * x or 1 - (-2 * x + 2) ^ 2 / 2 end,
	["in"] = function(x) return x * x * x end,
	hold = function() return 0 end,
	smooth = function(x) return x * x * (3 - 2 * x) end,
}
-- a value on a spring toward its target (critically-ish damped: follows fast, a touch of overshoot)
local function spring(me, key, target, dt, cfg)
	local s = me.springs[key]
	if not s then
		s = { x = target, v = 0 }
		me.springs[key] = s
	end
	local w, z = cfg[1], cfg[2]
	local steps = math.max(1, math.ceil(dt / (1 / 120)))
	local h = dt / steps
	for _ = 1, steps do
		local a = w * w * (target - s.x) - 2 * z * w * s.v
		s.v += a * h
		s.x += s.v * h
	end
	return s.x
end

-- the run animation on this zombie (loaded once)
local function runTrackFor(me)
	if me.runTrack == nil then
		me.runTrack = false
		local animator = me.hum:FindFirstChildOfClass("Animator")
		if animator then
			local anim = Instance.new("Animation")
			anim.AnimationId = RUN_ANIM
			local ok, track = pcall(function()
				return animator:LoadAnimation(anim)
			end)
			if ok and track then
				track.Looped = true
				track.Priority = Enum.AnimationPriority.Movement
				me.runTrack = track
			end
		end
	end
	return me.runTrack or nil
end

local function pose(me, dt)
	local j = me.joints
	local state = me.model:GetAttribute("ZState") or "idle"
	if state == "dead" or me.hum.Health <= 0 then
		-- (a runner killed mid-run: its run clip stops - it went on playing on the body for good, 2026-11-30)
		if me.runTrack and me.runTrack.IsPlaying then
			me.runTrack:Stop(0.2)
		end
		return
	end
	-- (knocked down by an animal - ZombieRagdoll's ZombieKnock, 2026-12-03: the body is loose, nothing posed till it's up)
	if me.model:GetAttribute("Ragdolled") == true then
		if me.runTrack and me.runTrack.IsPlaying then
			me.runTrack:Stop(0.2)
		end
		return
	end
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - me.root.Position).Magnitude > RANGE then
		return
	end
	me.t += dt
	me.springs = me.springs or {}
	local vel = me.root.AssemblyLinearVelocity
	local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local wantName = state
	if state == "chase" and me.model:GetAttribute("ZRunner") then
		wantName = "run"
	end
	local P = me.cave and CAVE_POSE or POSE
	local want = P[wantName] or P.idle
	local k = math.min(1, dt * BLEND)
	for key, v in pairs(want) do
		me.cur[key] = lerp(me.cur[key] or v, v, k)
	end
	local c = me.cur
	local moving = math.clamp(speed / 2, 0, 1)

	-- turning: how fast it's swinging round (radians a second, + = to its left) - it leans into the turn, the head
	-- leading the way
	local look = me.root.CFrame.LookVector
	local heading = math.atan2(-look.X, -look.Z)
	local yawRate = 0
	if me.heading then
		local d = heading - me.heading
		d = (d + math.pi) % (2 * math.pi) - math.pi
		yawRate = d / math.max(dt, 1e-3)
	end
	me.heading = heading
	me.yawRate = lerp(me.yawRate or 0, yawRate, math.min(1, dt * 10))
	local bank = math.clamp(me.yawRate * 0.06, -0.22, 0.22)
	local lead = math.clamp(me.yawRate * 0.14, -0.55, 0.55)

	-- legs: the step's swing goes exactly as far as the ground moves under it (no sliding feet): half a step = the
	-- foot sweeping 4 * sin(swing) studs
	-- (a lunge: the legs stop stepping - one long split stride, a little off the ground)
	local lungeW, lift = 0, 0
	if me.lungeAt then
		local s = me.t - me.lungeAt
		if s > 0.6 then
			me.lungeAt = nil
		else
			lungeW = s < 0.08 and s / 0.08 or (s < 0.42 and 1 or 1 - (s - 0.42) / 0.18)
			lift = math.sin(math.pi * math.clamp((s - 0.08) / 0.3, 0, 1)) * 0.35
		end
	end
	-- (stepping the way it really moves - sideways / back up close the legs swing that way, not sliding: the swing
	-- plane turned toward its motion; going backward the steps run backward)
	local lv = me.root.CFrame:VectorToObjectSpace(vel)
	local moveYaw, stepDir = 0, 1
	if speed > 1 then
		moveYaw = math.atan2(-lv.X, -lv.Z)
		if moveYaw > math.pi / 2 then
			moveYaw -= math.pi
			stepDir = -1
		elseif moveYaw < -math.pi / 2 then
			moveYaw += math.pi
			stepDir = -1
		end
	end
	me.moveYaw = lerp(me.moveYaw or 0, moveYaw * (1 - lungeW), math.min(1, dt * 8))
	local halfStep = 2 * LEG * math.sin(math.max(c.legs, 0.15))
	-- (a caveman turning on the spot steps round with its feet instead of pivoting like a statue - user 2026-12-03:
	-- "they turn around very poorly"; ~1.6 studs of stepping a second per radian a second of turn)
	local turnStep = me.cave and math.min(math.abs(me.yawRate) * 1.6, 7) or 0
	me.phase += stepDir * (speed + turnStep) * dt / halfStep * math.pi * (1 - 0.85 * lungeW)
	-- (stopping: the legs settle back together instead of freezing mid-step)
	me.legAmp = lerp(me.legAmp or 0, c.legs * math.max(moving, math.clamp(turnStep / 3, 0, 0.6)) * (1 - lungeW), math.min(1, dt * 8))
	-- the foot moves back under the body at a steady speed - the ground's speed - and swings forward, the two ends
	-- of the step softly rounded (a plain swing back and forth would make the planted foot slip)
	local s1 = math.asin(0.985 * math.sin(me.phase)) / math.asin(0.985)
	local reach = LEG * math.sin(me.legAmp)
	local leg = math.asin(math.clamp(reach * s1 / LEG, -1, 1))

	-- the body: up at each step's middle, down as the foot lands (a heavy lurch - bigger the longer the stride), the
	-- shoulders turning against the legs, a list to one side (a limp: more on the right leg), a slow sway standing
	local stride = math.clamp(c.legs / 0.7, 0.6, 1.4)
	local bob = ((1 - math.abs(s1)) * 0.14 - 0.07) * moving * stride + lift
	-- (the shoulders' turn: most at a chasing stride, less shuffling about and less at a full run)
	local yaw = -s1 * 0.12 * moving * (stride <= 1 and stride or 1 / stride)
	local list = (math.cos(me.phase) * 0.05 + math.max(0, s1) * 0.05) * moving + math.sin(me.t * 1.1) * c.sway + bank
	local lean = c.lean + math.abs(s1) * 0.04 * moving

	-- arms: out in front chasing, hanging and swinging against the legs shambling about, pumping hard running
	-- (the stance's arms - their swing with the steps is added after the springs, so it stays exactly in time with
	-- the legs: right arm forward as the left leg goes forward; the slow sway only standing still)
	local ra = c.arms + math.sin(me.t * 1.6) * 0.06 * (1 - moving)
	local la = c.arms + math.sin(me.t * 1.6 + 1.3) * 0.06 * (1 - moving)
	local rOut, lOut = c.armOut, c.armOut
	local nod = c.nod + math.sin(me.phase * 2) * 0.05 * moving * stride + math.sin(me.t * 0.9) * 0.04
	local roll = c.roll + math.sin(me.t * 0.7) * 0.05
	local turn = lead
	local step = 0

	-- (standing about: the head twitches now and then - a sharp jerk that settles)
	if (state == "idle" or state == "wander") and not me.cave then
		me.nextTwitch = me.nextTwitch or me.t + rng:NextNumber(2, 6)
		if me.t >= me.nextTwitch then
			me.nextTwitch = me.t + rng:NextNumber(3, 8)
			me.twitch = rng:NextNumber(-0.5, 0.5)
			me.twitchAt = me.t
		end
	end
	if me.twitchAt then
		local s = me.t - me.twitchAt
		if s > 0.8 then
			me.twitchAt = nil
		else
			local w = math.exp(-s * 6) * math.cos(s * 18)
			turn += me.twitch * w
			roll += me.twitch * 0.5 * w
		end
	end

	-- (a caveman warning you off - ZombieAI "warn", user 2026-12-03: "keep the lean, no hand sway, make it hilarious"):
	-- puffed up and leaning back, chin high, arms out (CAVE_POSE.warn); every 2.5-4.5 s it swells up and back even
	-- further for a moment (a big huff), and its head snaps from one tilt to the other now and then like a puzzled bird
	local side = 0
	if me.cave and state == "warn" then
		me.nextPuff = me.nextPuff or me.t + 0.6
		if me.t >= me.nextPuff then
			me.puffAt = me.t
			me.nextPuff = me.t + rng:NextNumber(2.5, 4.5)
		end
		if me.puffAt then
			local s = me.t - me.puffAt
			if s > 1.3 then
				me.puffAt = nil
			else
				local p = math.sin(math.pi * s / 1.3) ^ 2
				lean -= 0.1 * p -- (user: leaned back so far he looked about to fall - now ~8 deg at most)
				nod -= 0.25 * p
			end
		end
		me.nextCock = me.nextCock or me.t + 1
		if me.t >= me.nextCock then
			me.cock = -(me.cock or 1)
			me.nextCock = me.t + rng:NextNumber(0.9, 2.2)
		end
		roll += 0.32 * (me.cock or 1)
	elseif me.puffAt or me.nextPuff or me.nextCock then
		me.puffAt, me.nextPuff, me.nextCock = nil, nil, nil
	end

	-- (a caveman standing about: slowly looking this way and that - no twitches)
	if me.cave and (state == "idle" or state == "wander") then
		turn += (math.sin(me.t * 0.37) * 0.45 + math.sin(me.t * 0.83) * 0.15) * (1 - moving * 0.7)
	end

	-- an attack: the key poses in turn, each eased its own way
	if me.swingAt and me.swing then
		local A, s = ATTACK, (me.t - me.swingAt) * (me.cave and CAVE_SLOW or 1)
		local base = { ra = ra, la = la, rOut = rOut, lOut = lOut, yaw = yaw, lean = lean, step = 0, nod = nod, turn = turn }
		local n = #A.TIMES
		if s >= A.TIMES[n] then
			me.swingAt = nil
		else
			local i, t0 = 1, 0
			while s >= A.TIMES[i] do
				t0 = A.TIMES[i]
				i += 1
			end
			local from = i == 1 and base or me.swing[i - 1]
			local to = i == n and base or me.swing[i]
			local u = EASE[A.EASE[i]]((s - t0) / (A.TIMES[i] - t0))
			if A.EASE[i] == "hold" then
				to = me.swing[i]
				u = 1
			end
			local function at(key)
				local a = from[key] or base[key]
				local b = to[key] or base[key]
				return lerp(a, b, u)
			end
			ra, la, rOut, lOut = at("ra"), at("la"), at("rOut"), at("lOut")
			yaw, lean, step, nod, turn = at("yaw"), at("lean"), at("step"), at("nod"), at("turn")
			-- (the jolt of the blow landing)
			if A.EASE[i] == "hold" then
				local jolt = math.sin((s - t0) * 70) * 0.05
				lean += jolt
				yaw += jolt * 0.6
			end
		end
	end

	-- a caveman dazed (ZombieAI's CaveDaze): "stare" - stops dead, chin out, head slowly tipping to one side, arms
	-- hanging slack (a blank "huh?"); "miss" - thrown forward by its own swing, then stands scratching its head;
	-- "chest" - head back, beating its chest with both fists
	if me.dazeAt then
		local s = me.t - me.dazeAt
		local len = me.dazeFor or 1
		if s > len + 0.35 then
			me.dazeAt = nil
		else
			local w = math.clamp(s / 0.25, 0, 1) * math.clamp((len + 0.35 - s) / 0.35, 0, 1)
			if me.dazeKind == "stare" then
				ra, la = lerp(ra, 0.05, w), lerp(la, 0.05, w)
				rOut, lOut = lerp(rOut, -0.15, w), lerp(lOut, -0.15, w)
				nod = lerp(nod, -0.3, w)
				roll += 0.32 * w * math.clamp(s / 0.8, 0, 1)
				lean = lerp(lean, 0.3, w)
			elseif me.dazeKind == "miss" then
				local trip = math.exp(-s * 5) * math.clamp(s / 0.08, 0, 1)
				lean += 0.35 * trip
				step += 0.3 * trip
				-- (the hand on top of its head - ra 2.95 / rOut -0.55 on the R6 rig - scratching)
				local sw = w * math.clamp((s - 0.45) / 0.3, 0, 1)
				ra = lerp(ra, 2.95, sw)
				rOut = lerp(rOut, -0.55 + math.sin(s * 15) * 0.1, sw)
				roll += 0.25 * sw
				nod = lerp(nod, 0.1, sw)
			elseif me.dazeKind == "chest" then
				-- (the fists in front of its chest - ra 1.1 / rOut 1.75 - pounding in turn)
				local b = math.sin(s * 13)
				ra, la = lerp(ra, 1.1 + 0.22 * b, w), lerp(la, 1.1 - 0.22 * b, w)
				rOut, lOut = lerp(rOut, 1.75, w), lerp(lOut, 1.75, w)
				lean = lerp(lean, -0.12, w)
				nod = lerp(nod, -0.4, w)
			end
		end
	end

	-- hurt: thrown back, head snapping, arms jerking up, twisted to one side - settling fast
	me.flinch = math.max(0, me.flinch - dt * 4)
	if me.flinch > 0 then
		local f = me.flinch * me.flinch
		lean -= 0.4 * f
		nod -= 0.5 * f
		ra += 0.35 * f
		la += 0.35 * f
		yaw += 0.25 * f * (me.flinchDir or 1)
	end

	-- swimming (ZombieAI's ZSwim - the humanoid swims by itself in water; 2026-12-03, user: "a swimming phase, not
	-- the player's swim animations, just something good enough"): a clumsy dog paddle - the body tipped forward near
	-- flat, chin up out of the water, the arms clawing round in front of the head in turn (ra 1.7-2.9 on the tipped
	-- body = from under it to just above level ahead), the legs trailing behind kicking; in / out over 0.3 s. A swing
	-- still gets its arms.
	local swimming = me.model:GetAttribute("ZSwim") == true
	me.swimW = math.clamp((me.swimW or 0) + (swimming and dt or -dt) / 0.3, 0, 1)
	local sw = me.swimW * me.swimW * (3 - 2 * me.swimW)
	if sw > 0 then
		me.swimPh = (me.swimPh or 0) + dt * math.pi * 2 * (me.cave and 1.1 or 1.4) * (0.6 + 0.4 * moving)
		local p = me.swimPh
		local aw = me.swingAt and 0 or sw
		ra = lerp(ra, 2.3 + 0.6 * math.sin(p), aw)
		la = lerp(la, 2.3 + 0.6 * math.sin(p + math.pi), aw)
		rOut = lerp(rOut, 0.15 + 0.25 * math.cos(p), aw)
		lOut = lerp(lOut, 0.15 + 0.25 * math.cos(p + math.pi), aw)
		lean = lerp(lean, 1.15 + 0.05 * math.sin(p * 2), sw)
		nod = lerp(nod, -0.95, sw)
		yaw = lerp(yaw, 0.08 * math.sin(p), sw)
		list = lerp(list, 0.06 * math.sin(p), sw)
		step = lerp(step, 0, sw)
		bob = lerp(bob, 0, sw)
	end

	-- everything above the legs through its spring (stiffer while striking: the blow snaps in, then settles)
	local SA, SB = me.swingAt and SPRING.hitArms or SPRING.arms, me.swingAt and SPRING.hitBody or SPRING.body
	ra = spring(me, "ra", ra, dt, SA)
	la = spring(me, "la", la, dt, SA)
	rOut = spring(me, "rOut", rOut, dt, SA)
	lOut = spring(me, "lOut", lOut, dt, SA)
	side = spring(me, "side", side, dt, SA) -- (the warning hand's sweep)
	yaw = spring(me, "yaw", yaw, dt, SB)
	lean = spring(me, "lean", lean, dt, SB)
	list = spring(me, "list", list, dt, SPRING.body)
	nod = spring(me, "nod", nod, dt, SPRING.body)
	roll = spring(me, "roll", roll, dt, SPRING.body)
	turn = spring(me, "turn", turn, dt, SPRING.body)
	step = spring(me, "step", step, dt, SPRING.body)

	-- the arms' swing with the steps, locked to the legs (held back while it's striking)
	-- the runner chasing: the players' run animation, blended in / out over 0.25 s (it takes over the joints - each
	-- joint's Transform at this point is the animation's pose, the Animator having set it before this runs)
	local wantRun = state == "chase" and me.model:GetAttribute("ZRunner") and not me.swingAt and not swimming
	me.runW = math.clamp((me.runW or 0) + (wantRun and dt or -dt) / 0.25, 0, 1)
	local track = (me.runW > 0 or wantRun) and runTrackFor(me) or me.runTrack
	if me.runW > 0 and track then
		if not track.IsPlaying then
			track:Play(0.15)
		end
		track:AdjustSpeed(math.clamp(speed / RUN_SPEED, 0.3, 1.2))
	elseif track and track.IsPlaying then
		track:Stop(0)
	end
	local blendRun = me.runW > 0 and track and track.IsPlaying
	local function put(joint, cf)
		if joint then
			joint.Transform = blendRun and cf:Lerp(joint.Transform, me.runW) or cf
		end
	end

	me.swingW = spring(me, "swingW", me.swingAt and 0.15 or 1, dt, SPRING.body)
	local armSwing = s1 * c.swing * moving * me.swingW * (1 - sw)
	ra -= armSwing
	la += armSwing
	put(j.rs, CFrame.Angles(rOut, side, ra))
	put(j.ls, CFrame.Angles(lOut, 0, -la))
	-- (root joint: X leans the body forward, Y lists it to the side, Z turns it, moving along Z lifts it; neck: X nods
	-- the head forward, Y tilts it, Z turns it)
	local rootT = CFrame.new(0, 0, bob) * CFrame.Angles(lean, list, yaw)
	put(j.rootJ, rootT)
	-- the legs keep their own angle to the ground whatever the body does above them (the hips undo the body's lean,
	-- list and turn) - else the planted foot is dragged about by every sway
	local undo = CFrame.identity
	if j.rootJ then
		undo = (j.rootJ.C0.Rotation * rootT.Rotation * j.rootJ.C1.Rotation:Inverse()):Inverse() * (j.rootJ.C0.Rotation * j.rootJ.C1.Rotation:Inverse())
	end
	-- (the swing plane turned toward its motion - moveYaw; the lunge's split: right leg out front, left back)
	local swingPlane = CFrame.Angles(0, me.moveYaw, 0)
	-- (swimming: the legs trail out behind the tipped body - not kept upright - kicking in turn, no strides)
	if sw > 0 then
		undo = undo:Lerp(CFrame.identity, sw)
		leg = lerp(leg, 0.35 * math.sin((me.swimPh or 0) * 2), sw)
	end
	if j.rh then put(j.rh, (j.rh.C0.Rotation:Inverse() * undo * j.rh.C0.Rotation) * swingPlane * CFrame.Angles(0, 0, leg + step + 0.6 * lungeW)) end
	if j.lh then put(j.lh, (j.lh.C0.Rotation:Inverse() * undo * j.lh.C0.Rotation) * swingPlane * CFrame.Angles(0, 0, leg + step * 0.3 + 0.5 * lungeW)) end
	put(j.neck, CFrame.Angles(nod, roll, turn))

	-- sounds over time: groans standing about, growls while chasing
	local v = me.voice
	if v then
		local now = os.clock()
		if (state == "idle" or state == "wander") and now >= v.nextIdle then
			v.nextIdle = now + rng:NextNumber(7, 16)
			say(me, "idle")
		elseif (state == "chase" or state == "attack") and now >= v.nextChase then
			v.nextChase = now + rng:NextNumber(1.5, 3.5)
			if now >= v.untilT then
				say(me, "chase")
			end
		end
	end
end

-- (a zombie whose parts streamed out and back in has new parts: the old set-up is let go and it's set up again on the
-- new ones - 2026-11-29 bug hunt: it stood frozen and silent after you'd been away)
local rescanAt = 2
RunService.PreSimulation:Connect(function(dt)
	rescanAt -= dt
	if rescanAt <= 0 then
		rescanAt = 2
		for _, m in ipairs(CollectionService:GetTagged("Zombie")) do
			if not tracked[m] and m.Parent and m:FindFirstChild("Torso") and m:FindFirstChild("HumanoidRootPart") then
				task.spawn(track, m)
			end
		end
	end
	for model, me in pairs(tracked) do
		local j = me.joints
		if not me.root.Parent or (j.rs and not j.rs.Parent) or (j.rootJ and not j.rootJ.Parent) then
			tracked[model] = nil
		else
			if not (me.voice and me.voice.head.Parent) and model:FindFirstChild("Head") then
				me.voice = newVoice(model, soundsFor(model))
			end
			local ok, err = pcall(pose, me, dt)
			if not ok then
				warn("ZombieClient: " .. tostring(err))
			end
		end
	end
end)
