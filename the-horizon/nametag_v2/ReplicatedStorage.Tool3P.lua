-- Tool3P (ModuleScript, ReplicatedStorage) - 2026-12-02: the tools as everyone sees them (third person) - the
-- user's own animations from their rigs in Workspace.Folder ("Axe Rig": Axe Idle / Axe Swing).
-- Holding a tool listed below: its idle plays on the character (looped); each swing (ToolViewModelClient calls
-- swing() where the first-person swing starts) plays its swing, sped up so it lands with the first-person hit.
-- Played on the player's own Animator, so every other screen sees it too. start() is called once by
-- ToolViewModelClient.
-- Its children: an Animation per clip (e.g. "AxeIdle", "AxeSwing") - put each published animation's id in its
-- AnimationId. Empty: in Studio only, the KeyframeSequences in the "Studio" folder here are played instead (they can't
-- play in a live game - publish them from the Animation Editor: the rig, its "... 3P" saves).
-- The "3P" copies are the user's clips with the leg keys taken out (they were still poses), so walking keeps its legs
-- under a swing instead of sliding along (moonwalking). The idle's Torso / Head keys are off too (weight 0 - they were
-- still): the walk and the run keep their own body - the run's 36 deg lean, twist and bob.
-- Walking / running with the tool (2026-12-02, user's video: "the legs move fast and it looks weird"): a layer on top,
-- every frame after the animations, for everyone holding a listed tool (each screen does it for every character):
--   the arms sway with the legs - in time with them (read off the hips each frame), so a run's quicker, bigger stride
--   swings them quicker and further; the free arm more than the one with the tool
--   through a swing while moving, the body keeps the walk's / run's forward lean (the swing's Torso keys would stand it
--   up straight over legs that are still running)
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")

local M = {}
-- (the spears - "Spear Rig": Spear Idle / Spear Thrust / Spear Throw, 2026-12-02. Their clips move the spear in the hand:
-- `grip` = the rig's hold - ServerScriptService.ToolGrip3P swaps the tool's RightGrip weld for a joint the clips turn
-- (the tool's own hold kept on top), and the copies' "Stone Spear" key is renamed "Handle". The thrust is furthest out
-- at 0.57 s (first person 0.60); the throw is drawn back at 0.40 s and lets go at 0.47 - throw() times both to the
-- first-person throw)
local SPEAR = { idle = "SpearIdle", swing = "SpearThrust", swingSpeed = 0.57 / 0.60, throw = "SpearThrow",
	throwCock = 0.40, throwRelease = 0.47,
	-- (2026-12-02 - the hold, after the user's notes on the clip's own idle hold + my nudges of it ("too close to the body",
	-- "the hand floats", then "the hand is INSIDE the torso, the other one too far back - make something good"): BUILT
	-- FROM SCRATCH - the classic two-handed ready carry: the rear (right) hand low by the right hip, the front (left) hand
	-- across the chest, the spear diagonal through both, the point forward-left and a little up. Found by a search over
	-- hand places / spear angles that kept every arm block out of the torso, head, legs and each other (only the arm's
	-- top corner may touch at the shoulder joint, as in any R6 rig), the shaft out of the body, and both arms on their
	-- shoulders (shifted 0.15 / 0.3 at most - R6's 2-stud shoulders can't reach one spear otherwise). Torso space; the arm
	-- grips the shaft along its lower half (the fist / forearm). Standing / walking / running; a thrust / throw is the
	-- user's clip (blended in and out). No arm sway - both hands stay on it; it bobs with the steps (`bob`) and leans back
	-- against the walk / run lean (`levelHold`) so the spear stays about level.
	sway = false, bob = { walk = math.rad(1.5), run = math.rad(4) }, levelHold = 0.8,
	-- (user tried a hold matching the first-person view (2026-12-02) and asked to go back to this one)
	hold = { rear = Vector3.new(1.2, -0.2, -1.0), yaw = 65, pitch = 16, spacing = 1.9, butt = 1.6,
		shiftR = Vector3.new(0.15, 0, 0), shiftL = Vector3.new(0, 0, -0.3) },
	-- (the throw - 2026-12-02, user's video: "fix the throw, it looks weird, in no pose to be ready to throw": the user's
	-- Spear Throw clip only times it now (it replicates - everyone's screen reads its time; its Torso / Head keys are off);
	-- the pose is built here, a javelin throw: `ready` (drawn back while Q is held: side-on, the throwing arm up and back,
	-- the spear level over the shoulder aimed ahead, the other arm pointing at the target) -> `release` (the arm high and
	-- forward, the body turned square, the free arm pulled down) -> `follow` (through and down). r / l = where each arm
	-- points, d = the spear's way - in the body's (root) space; twist (deg, + = right shoulder forward) / lean (deg, + =
	-- forward) = the torso on its hips. Every arm block clear of the torso / head (0.07 at the shoulder joint at most).)
	throwPoses = {
		ready = { r = Vector3.new(0.12, 0.95, 0.3), l = Vector3.new(0.15, 0.1, -1), d = Vector3.new(0, 0.2, -1), twist = -22, lean = -6 },
		release = { r = Vector3.new(0.05, 0.6, -0.8), l = Vector3.new(-0.45, -0.88, 0.05), d = Vector3.new(0, 0.05, -1), twist = 18, lean = 12 },
		follow = { r = Vector3.new(0.05, -0.8, -0.6), l = Vector3.new(-0.45, -0.88, 0.05), d = Vector3.new(0, -0.6, -0.8), twist = 25, lean = 18 },
		-- (the thrust - 2026-12-02, user's video: "when I use it it's not smooth at all": the user's Spear Thrust clip
		-- started from its own pose, so each click snapped out of the hold and back. Now the clip only times it too
		-- (Torso / Head keys off) and the thrust flows out of the hold and back into it: `chamber` (a short pull back - the
		-- hand by the hip, the spear level) by thrustTimes.chamber, `strike` (the arm straight out, the spear straight
		-- ahead, the body turned into it) at thrustTimes.strike (the first-person hit, through swingSpeed), back to the
		-- hold by thrustTimes.back. `butt` = how far behind the hand the spear ends.)
		chamber = { r = Vector3.new(0.15, -0.6, 0.78), l = Vector3.new(0.1, -0.25, -0.96), d = Vector3.new(0, 0.06, -1), twist = -20, lean = -4, butt = 1.2 },
		strike = { r = Vector3.new(0, 0.08, -1), l = Vector3.new(-0.55, -0.83, 0.1), d = Vector3.new(0, 0.03, -1), twist = 22, lean = 10, butt = 1.2 },
	},
	-- (the built thrust is OFF - user 2026-12-02: "revert the old spear attack" - the thrust is the user's own Spear Thrust
	-- clip again (Torso / Head keys back on). To bring the built one back: thrustTimes = { chamber = 0.45, strike = 0.57,
	-- back = 1.25 } here and those keys off.)
	grip = CFrame.new(0.0238142014, -1, -0.446242452, 0, 0.707106829, -0.707106709, 1, 0, 0, 0, -0.707106709, -0.707106829) }
-- (the building hammer - "Hammer Rig": Hammer Idle / Hammer Swing, 2026-12-02. The first-person tap
-- (ToolViewModelClient's BuildHammerAnim1) brings the head through the middle at 0.42 clip time at 1.25x = 0.336 s; the
-- user's swing lands at 0.52 (the head down in front, stopping) - so 0.52 / 0.42 x the tap's 1.25 = 1.55x, the whole
-- swing 0.75 s = the tap's cooldown.
-- The hammer isn't keyed; the tool's Grip set to the rig's hold (it was 180 deg off - GripBefore3PFix keeps the old one).
-- BuildingClient plays the swing on an upgrade (right click) too - the left click is the first-person tap's.)
local HAMMER = { idle = "HammerIdle", swing = "HammerSwing", swingSpeed = 0.52 / 0.42 }
-- (the Building Plan - user 2026-12-02: "link the hammer with the building plan so when I build this plays": the plan
-- has no handle (its first-person view model is the hammer's - ViewModel BuildHammerAnim1; found by its name below) - held, the hammer's idle with the rig's hammer in the hand
-- (`prop` - ServerScriptService.ToolGrip3P puts Tool3P.Hammer3P on the right arm at the rig's hold, so everyone sees
-- it); each piece placed is hammered in - BuildingClient plays the swing as it sends the place)
local HAMMER_PLAN = { idle = "HammerIdle", swing = "HammerSwing", swingSpeed = 0.52 / 0.42, prop = "Hammer3P" }
local SWORD = { idle = "SwordIdle", swing = "SwordRight", swings = { "SwordRight", "SwordLeft", "SwordRight" },
	swingSpeeds = { 0.46 / 0.46, 0.47 / 0.36, 0.46 / 0.36 } }
-- (by the tool's ViewModel attribute: its idle and swing - the Animations here - and how fast the swing plays: the
-- user's Axe Swing lands at 0.57 s (the axe head's chop, measured on the clip), the first-person chop at 0.42)
M.TOOLS = {
	AxeChopAnim1 = { idle = "AxeIdle", swing = "AxeSwing", swingSpeed = 0.57 / 0.42 },
	MetalAxeChopAnim1 = { idle = "AxeIdle", swing = "AxeSwing", swingSpeed = 0.57 / 0.42 },
	-- (the pickaxes - "Pickaxe Rig": Pickaxe Idle / Pickaxe Swing, 2026-12-02; the pick stops in at 0.50 s, the first-person
	-- one at 0.44)
	PickaxeSwingAnim1 = { idle = "PickaxeIdle", swing = "PickaxeSwing", swingSpeed = 0.50 / 0.44 },
	MetalPickaxeSwingAnim1 = { idle = "PickaxeIdle", swing = "PickaxeSwing", swingSpeed = 0.50 / 0.44 },
	HoeSwingAnim1 = { idle = "PickaxeIdle", swing = "PickaxeSwing", swingSpeed = 0.50 / 0.47 },
	SpearStabAnim1 = SPEAR,
	IronSpearStabAnim1 = SPEAR,
	-- (the club - "Club Rig": Club Idle / Club Sswing / Club Normal Swing, 2026-12-02. The first-person club is the sword's
	-- 3-hit combo (side, chop, finisher - hits at 0.46 / 0.36 / 0.36): hit 1 = the user's Sswing (its head lands at 0.55),
	-- hits 2 and 3 = the Normal Swing (lands at 0.50) - each sped up to land with its first-person hit. The club isn't keyed
	-- in the hand; the tool's grip is the rig's turned 90 deg about the club's length (round - looks the same).)
	ClubSwingAnim1 = { idle = "ClubIdle", swing = "ClubSwing", swings = { "ClubSSwing", "ClubSwing", "ClubSwing" },
		swingSpeeds = { 0.55 / 0.46, 0.50 / 0.36, 0.50 / 0.36 } },
	-- (the swords - "Sword Rig": Sword Idle / Right Swing / Left Swing, 2026-12-02. The first-person 3-hit combo (forehand,
	-- backhand, finisher - hits at 0.46 / 0.36 / 0.36): Right Swing (the blade crosses the middle at 0.46), Left Swing
	-- (lands 0.47), Right Swing again. The sword isn't keyed; every sword tool's blade points the rig's way in the hand
	-- (the cutlasses curve 18-22 deg off it - their shape).)
	SwordSwingAnim1 = SWORD,
	IronSwordSwingAnim1 = SWORD,
	CutlassSwingAnim1 = SWORD,
	CaptainCutlassSwingAnim1 = SWORD,
	-- (the knife - "Knife Rig": Knife Idle / Knife Slash Right / Knife Slash Left, 2026-12-02. The first-person knife: the
	-- sword's slash and chop in turn at 1.4x (hits 0.46 / 0.36 clip time): Slash Right (the blade crosses the middle at
	-- 0.47) then Slash Left (0.45). The knife isn't keyed; the tool's Grip set to the rig's hold (it was 10 deg off).)
	KnifeSwingAnim1 = { idle = "KnifeIdle", swing = "KnifeRight", swings = { "KnifeRight", "KnifeLeft" },
		swingSpeeds = { 0.47 / 0.46, 0.45 / 0.36 } },
	-- (the bow - "Bow Rig": Bow Idle / Bow Draw / Bow Draw Idle / Bow Shot, 2026-12-02. BowClient calls bow(): "draw" on
	-- pressing (the user's Draw, sped up to finish with the first-person draw - drawTime), then the Draw Idle held while
	-- the button is; "shot" on letting go (the Shot - the arrow leaves within ~0.15 s - then back to the idle, faded);
	-- "cancel" (no arrow). The bow's own key in the clips is a fixed turn: baked into the tool's Grip (the old Grip was
	-- 169 deg off - the bow faced backwards); its "Bow" / "Stone Arrow" keys are left out of the copies (no arrow part on
	-- a player). Both hands on the bow: no arm sway - it bobs with the steps and leans back against the run.)
	BowShotAnim2 = { idle = "BowIdle", swing = "BowShot", draw = "BowDraw", drawIdle = "BowDrawIdle", drawTime = 0.65,
		sway = false, bob = { walk = math.rad(1.5), run = math.rad(4) }, levelHold = 0.8,
		-- (its arrow: ServerScriptService.ToolGrip3P puts the rig's arrow on the character - user: "the arrow is invisible")
		arrow = true },
	BuildHammerAnim1 = HAMMER,
	-- (the bare fists - nothing in hand - 2026-12-03. Idle = the guard made from the first-person idle (fists up by the
	-- chin, arms only). The punches (user: "reach further, not half punches") start and end exactly on that guard: a small
	-- load the other way, the arm driven straight out at chin height with the torso turning in (38-44 deg) and the shoulder
	-- reaching (1.0-1.15) - the fist ~1.6 studs past the guard - a little overshoot, then back into the guard; the other
	-- hand stays up. 0.62 s each, the fist furthest out at 0.27 s. A punch per click in turn, left first, at 1x.)
	-- (swaySmooth: the arms' sway eased through two soft steps (/s) - user: "make the running smoother with the arms")
	-- (levelPunch: a punch on the move goes straight ahead - the arms lifted back by the walk's / run's lean, which the
	-- body keeps through a swing; user: "when running it hits down, not to the front")
	-- (swingSpeeds: each fist fully out when the first-person one is - Lpunch 0.22 s (1x), Rpunch 0.26 s (0.87x); on
	-- other screens lined up like every swing - see SWING_SYNC)
	BareFistAnim1 = { idle = "FistIdle", swing = "FistLeft", swings = { "FistLeft", "FistRight" }, swingSpeeds = { 1, 0.87 }, swaySmooth = 18, levelPunch = 1,
		-- (twist: the body's turn into the punch (keys: time, yaw deg (+ = the punching shoulder forward), lean deg), done
		-- here on top of the walk / run / idle - the punch clips key the arms only, so the body never freezes ("something
		-- gets anchored, choppy"); endFade: each punch eased into the live idle over its last moments)
		twist = { sides = { FistLeft = -1, FistRight = 1 }, endFade = 0.1,
			keys = { { 0, 0, 0 }, { 0.11, -9, 3 }, { 0.22, 38, 9 }, { 0.26, 43, 10 }, { 0.34, 24, 6 }, { 0.46, 0, 0 } } } },
	["Building Plan"] = HAMMER_PLAN,
}
-- (a held tool's entry: by its name first (the Building Plan - it has the hammer's view model but its own entry, with the
-- hammer in the hand), else by its ViewModel attribute)
function M.defOf(tool)
	return M.TOOLS[tool.Name] or M.TOOLS[tool:GetAttribute("ViewModel") or ""]
end
local FADE_IDLE, FADE_IN, FADE_OUT, FADE_END = 0.2, 0.1, 0.25, 0.25
-- (the walk / run / hold layer fades in when the tool comes out and out when it's put away - over this long; it snapped
-- in and out at once - user 2026-12-02: "it's like teleporting when I use and unuse")
local LAYER_FADE = 0.25
-- (the arms' sway: x the legs' swing (the user's Walk swings them +-21 deg, Running +-77) - left = the free arm,
-- right = the arm with the tool; walking 13 / 7 deg, running 32 / 17)
local SWAY_WALK = { left = 0.6, right = 0.35 }
local SWAY_RUN = { left = 0.42, right = 0.22 }
-- (walking 16, sprinting 24 (ServerScriptService.Script): the run's style comes in between)
local RUN_FROM, RUN_TO = 17, 22
-- (the body's lean - the user's Walk / Running Torso key, averaged: walk 6.7 deg, run 35.7 deg + its drop)
local LEAN_WALK = CFrame.Angles(math.rad(6.7), 0, 0)
local LEAN_RUN = CFrame.new(0, -0.567, -0.277) * CFrame.Angles(math.rad(35.7), 0, 0)

local studioIds = {}
local function animationFor(name)
	local a = script:FindFirstChild(name)
	local id = a and a:IsA("Animation") and a.AnimationId or ""
	if id ~= "" and id ~= "rbxassetid://0" then
		return a
	end
	if RunService:IsStudio() then
		local folder = script:FindFirstChild("Studio")
		local kfs = folder and folder:FindFirstChild(name)
		if kfs and kfs:IsA("KeyframeSequence") then
			studioIds[name] = studioIds[name] or KeyframeSequenceProvider:RegisterKeyframeSequence(kfs)
			local temp = Instance.new("Animation")
			temp.AnimationId = studioIds[name]
			return temp
		end
	end
	return nil
end

-- the tracks, loaded once per character
local loaded = setmetatable({}, { __mode = "k" })
local function track(character, name, swing)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator or not name then
		return nil
	end
	local tracks = loaded[animator]
	if not tracks then
		tracks = {}
		loaded[animator] = tracks
	end
	if tracks[name] == nil then
		tracks[name] = false
		local animation = animationFor(name)
		if animation then
			local ok, t = pcall(animator.LoadAnimation, animator, animation)
			if ok and t then
				-- (a swing over the idle)
				t.Priority = swing and Enum.AnimationPriority.Action2 or Enum.AnimationPriority.Action
				t.Looped = not swing
				tracks[name] = t
			end
		end
	end
	return tracks[name] or nil
end

local function stopAll(character, fade)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local tracks = animator and loaded[animator]
	if tracks then
		for _, t in pairs(tracks) do
			if t and t.IsPlaying then
				t:Stop(fade)
			end
		end
	end
end

-- (my own swing / throw / bow draw or shot began now: the others line theirs up on it - SWING_SYNC below)
local function sendSync(character)
	local remote = script:FindFirstChild("SwingSync")
	if remote and RunService:IsClient() and Players.LocalPlayer and character == Players.LocalPlayer.Character then
		remote:FireServer(workspace:GetServerTimeNow())
	end
end

-- (CROUCHED - 2026-12-03, user: "the spear bugs when i crouch and attack", then "check all tools": the swings' clips
-- key the Torso / Head over the crouch (Movement), so mid-swing the body popped up to standing height while the legs
-- stayed down; crouched, a clip's "<name>Low" plays instead (Tool3P.Studio: the same keys with HumanoidRootPart /
-- Torso / Head at Weight 0 = unkeyed), so the crouch keeps the body down. Crouched = the crouch script's walk speed
-- (8) or its crouch idle / walk tracks playing.)
local CROUCH_IDS = { "107065804871620", "95636932582973" }
local function crouched(character)
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if not hum then
		return false
	end
	if hum.WalkSpeed > 0 and hum.WalkSpeed <= 9 then
		return true
	end
	local animator = hum:FindFirstChildOfClass("Animator")
	for _, p in ipairs(animator and animator:GetPlayingAnimationTracks() or {}) do
		local id = p.Animation and p.Animation.AnimationId or ""
		for _, c in ipairs(CROUCH_IDS) do
			if id:find(c, 1, true) then
				return true
			end
		end
	end
	return false
end
-- (SWIMMING - 2026-12-03, user: "when I'm swimming show the original swim instead of the forced idle": in the water
-- no tool idle and no layer (sway / hold / lean) - the swim animation shows; a swing (the spear's thrust) still plays
-- over it. Swimming = the Humanoid's Swimming state, or the crouch script's swim tracks playing (others' characters).)
local SWIM_IDS = { "124967657686211", "88755426558295", "105647010089731" }
-- (2026-12-06, user: "fix all of them ... no lag ... same results") each animation id's answer found once and kept; the
-- step passes in the playing tracks it already has this frame)
local swimOf = {}
local function swimming(character, tracks)
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if not hum then
		return false
	end
	if hum:GetState() == Enum.HumanoidStateType.Swimming then
		return true
	end
	if not tracks then
		local animator = hum:FindFirstChildOfClass("Animator")
		tracks = animator and animator:GetPlayingAnimationTracks() or {}
	end
	for _, p in ipairs(tracks) do
		local id = p.Animation and p.Animation.AnimationId or ""
		local hit = swimOf[id]
		if hit == nil then
			hit = false
			for _, c in ipairs(SWIM_IDS) do
				if id:find(c, 1, true) then
					hit = true
					break
				end
			end
			swimOf[id] = hit
		end
		if hit then
			return true
		end
	end
	return false
end
local hasLow = {}
local function lowOf(name)
	if name and hasLow[name] == nil then
		hasLow[name] = animationFor(name .. "Low") ~= nil
	end
	return name and hasLow[name] and name .. "Low" or nil
end
-- (the clip to play for `name` now, and the other one of the pair - to stop)
local function pick(character, name)
	local low = lowOf(name)
	if low and crouched(character) then
		return low, name
	end
	return name, low
end

-- a swing starts now (speed: the first-person clip's speed)
function M.swing(character, viewModel, speed, combo)
	local def = M.TOOLS[viewModel or ""]
	if not def then
		return
	end
	-- (a combo: its swing for this hit - `combo` = the first-person combo's step)
	local name, rate = def.swing, def.swingSpeed
	if def.swings and combo then
		local i = (combo - 1) % #def.swings + 1
		name = def.swings[i]
		rate = def.swingSpeeds and def.swingSpeeds[i] or rate
		-- (the last hit's swing still going hands over)
		for _, other in ipairs(def.swings) do
			if other ~= name then
				local lo = lowOf(other)
			local ol = lo and track(character, lo, true)
			if ol and ol.IsPlaying then
				ol:Stop(FADE_OUT)
			end
			local o = track(character, other, true)
				if o and o.IsPlaying then
					o:Stop(FADE_OUT)
				end
			end
		end
	end
	-- (crouched: its Low clip - CROUCHED above; the other of the pair stopped)
	local alt
	name, alt = pick(character, name)
	local ot = alt and track(character, alt, true)
	if ot and ot.IsPlaying then
		ot:Stop(FADE_OUT)
	end
	local t = track(character, name, true)
	if t then
		if t.IsPlaying then
			t:Stop(FADE_OUT)
		end
		t:Play(FADE_IN, 1, (speed or 1) * (rate or 1))
		sendSync(character)
	end
end

-- the bow (BowClient): "draw" - the draw, sped up to finish in def.drawTime, then the drawn pose held (looped);
-- "shot" - the shot from the drawn pose, faded back to the idle before its end; "cancel" - back to the idle
local bowToken = setmetatable({}, { __mode = "k" })
function M.bow(character, phase)
	local tool = character and character:FindFirstChildOfClass("Tool")
	local def = tool and M.defOf(tool)
	if not (def and def.draw) then
		return
	end
	-- (crouched: each one's Low clip - CROUCHED above; the other of each pair stopped)
	local nDraw, aDraw = pick(character, def.draw)
	local nHeld, aHeld = pick(character, def.drawIdle)
	local nShot, aShot = pick(character, def.swing)
	local draw, held, shot = track(character, nDraw, true), track(character, nHeld, true), track(character, nShot, true)
	if not (draw and held and shot) then
		return
	end
	held.Looped = true
	for _, a in ipairs({ aDraw or "", aHeld or "", aShot or "" }) do
		local o = a ~= "" and track(character, a, true)
		if o and o.IsPlaying then
			o:Stop(0.15)
		end
	end
	local token = (bowToken[character] or 0) + 1
	bowToken[character] = token
	if phase == "draw" then
		if shot.IsPlaying then
			shot:Stop(0.15)
		end
		draw:Play(0.12, 1, draw.Length > 0 and draw.Length / def.drawTime or 1.8)
		sendSync(character)
		task.delay(def.drawTime - 0.06, function()
			if bowToken[character] == token and draw.IsPlaying then
				held:Play(0.12)
				draw:Stop(0.12)
			end
		end)
	elseif phase == "shot" then
		draw:Stop(0.08)
		held:Stop(0.08)
		shot:Play(0.08)
		sendSync(character)
		-- (its end is a loose pose far from the idle: faded out before it)
		task.delay(0.8, function()
			if bowToken[character] == token and shot.IsPlaying then
				shot:Stop(0.35)
			end
		end)
	else
		draw:Stop(0.25)
		held:Stop(0.25)
	end
end

-- the spear throw (ToolViewModelClient, Q): "draw" - drawn back over `seconds` (the first-person draw), then held
-- there while Q is held; "whip" - lets go in `seconds` (the first-person release), then on through at its own pace
local throwing = {} -- [character] = { track, def, hold, releaseAt }
function M.throw(character, viewModel, phase, seconds)
	local def = M.TOOLS[viewModel or ""]
	if not (def and def.throw) then
		return
	end
	local t = track(character, def.throw, true)
	if not t then
		return
	end
	if phase == "draw" then
		if t.IsPlaying then
			t:Stop(0)
		end
		t:Play(FADE_IN, 1, def.throwCock / math.max(seconds or 0.55, 0.05))
		sendSync(character)
		throwing[character] = { track = t, def = def, hold = true }
	elseif phase == "whip" then
		local th = throwing[character]
		if not th or th.track ~= t then
			return
		end
		th.hold = false
		th.releaseAt = def.throwRelease
		t:AdjustSpeed(math.max(def.throwRelease - t.TimePosition, 0.01) / math.max(seconds or 0.1, 0.03))
	end
end

-- the walk / run layer: [character] = its state, for every character holding a listed tool
local layered = {}
local swingIds = {} -- (the swings' / throws' AnimationIds - Studio's or the published ones: "swing" / "throw")
local swingNames = {} -- (a combo swing's AnimationId -> its clip's name)
local lowIds = {} -- (the crouched Low clips' AnimationIds - no Torso keys: no walk lean put back)
-- (SWING_SYNC - every listed tool's (and the fists') swings, throws and bow draws / shots landing at the same moment on
-- every screen: the swinger tells the server (the SwingSync remote, relayed by ServerScriptService.SwingSync3P) the
-- server time each began (sendSync); on everyone else's screen that swing - which arrives a network trip late - is
-- skipped ahead by how late it is (up to SYNC_MAX, so the hit itself is always seen) and lands when it did on the
-- swinger's first-person view (syncSkip, in step))
local SYNC_MAX = 0.18
local syncAt = setmetatable({}, { __mode = "k" }) -- [character] = the server time its last punch began
local syncDone = setmetatable({}, { __mode = "k" }) -- [track] = the swing (its syncAt) it was skipped ahead for
local function syncSkip(character, t)
	local at = syncAt[character]
	if at and syncDone[t] ~= at and character ~= (Players.LocalPlayer and Players.LocalPlayer.Character) then
		syncDone[t] = at
		local late = workspace:GetServerTimeNow() - at
		if late > 0 and late < 0.45 and t.TimePosition < 0.1 then
			t.TimePosition = math.max(t.TimePosition, math.min(late, SYNC_MAX) * t.Speed)
		end
	end
end
local function isSwing(track)
	local a = track.Animation
	return a ~= nil and swingIds[a.AnimationId] or nil
end

-- (a joint's own pose from the animations, then this frame's turn on top; if nothing re-posed it since our last
-- frame, from the pose it had before - so a turn never adds up frame on frame)
-- (the same pose - read back it isn't bit for bit what was written)
local function same(a, b)
	return (a.Position - b.Position).Magnitude < 1e-3 and (a.LookVector - b.LookVector).Magnitude < 1e-3
		and (a.UpVector - b.UpVector).Magnitude < 1e-3
end
local function turn(st, motor, pre)
	local cur = motor.Transform
	local rec = st.rec[motor]
	local base = (rec and same(cur, rec.out)) and rec.base or cur
	local out = pre * base
	motor.Transform = out
	st.rec[motor] = { base = base, out = out }
end
-- (a joint's pose from the animations this frame - what turn() starts from)
local function baseOf(st, motor)
	local cur = motor.Transform
	local rec = st.rec[motor]
	return (rec and same(cur, rec.out)) and rec.base or cur
end
-- (a tool's long axis in its own space - the spear's from ReplicatedStorage.SpearThrow, else its longest side)
local axisCache = setmetatable({}, { __mode = "k" })
local function shaftAxis(part)
	local a = axisCache[part]
	if not a then
		local mod = game:GetService("ReplicatedStorage"):FindFirstChild("SpearThrow")
		local ok, axis = false, nil
		if mod then
			ok, axis = pcall(function()
				return (require(mod).axis(part))
			end)
		end
		if not ok or typeof(axis) ~= "Vector3" then
			local s = part.Size
			axis = (s.X >= s.Y and s.X >= s.Z) and Vector3.xAxis or (s.Y >= s.Z and Vector3.yAxis or Vector3.zAxis)
		end
		a = axis.Unit
		axisCache[part] = a
	end
	return a
end
-- (the shortest turn taking direction a onto b)
local function arc(a, b)
	a, b = a.Unit, b.Unit
	local c = a:Cross(b)
	local dot = math.clamp(a:Dot(b), -1, 1)
	if c.Magnitude < 1e-6 then
		return dot > 0 and CFrame.identity or CFrame.fromAxisAngle(Vector3.xAxis, math.pi)
	end
	return CFrame.fromAxisAngle(c.Unit, math.acos(dot))
end
-- (an R6 arm (torso space) hinged at `socket`, turned so a point of its middle line - the fist / forearm - is on `hand`)
local function aimArm(socket, c1, hand)
	local D = (hand - socket).Magnitude
	local yh = math.clamp(c1.Y - math.sqrt(math.max(D * D - c1.X * c1.X, 0)), -1, -0.3)
	return CFrame.new(socket) * arc(Vector3.new(0, yh, 0) - c1, hand - socket) * CFrame.new(-c1)
end
-- (a `hold`'s pose: both arms' Transforms, and the tool relative to the right arm)
local poseCache = setmetatable({}, { __mode = "k" })
local function holdPose(hold, rs, ls, handle)
	local key = handle or rs
	local p = poseCache[key]
	if p and p.hold == hold then
		return p
	end
	local d = (CFrame.Angles(0, math.rad(hold.yaw), 0) * CFrame.Angles(math.rad(hold.pitch), 0, 0)).LookVector
	local rear, front = hold.rear, hold.rear + d * hold.spacing
	local hR, hL = rear, front
	if hold.rearHand == "L" then
		hR, hL = front, rear
	end
	local ra = aimArm(rs.C0.Position + hold.shiftR, rs.C1.Position, hR)
	local la = aimArm(ls.C0.Position + hold.shiftL, ls.C1.Position, hL)
	p = { hold = hold, tR = rs.C0:Inverse() * ra * rs.C1, tL = ls.C0:Inverse() * la * ls.C1 }
	if handle then
		local axis = shaftAxis(handle)
		local size = handle.Size
		local half = (math.abs(axis.X) * size.X + math.abs(axis.Y) * size.Y + math.abs(axis.Z) * size.Z) / 2
		p.rel = ra:Inverse() * (CFrame.new(rear + d * (half - hold.butt)) * arc(axis, d))
	end
	poseCache[key] = p
	return p
end
-- (an R6 arm swung about its shoulder to point along t (torso space): never inward - turned toward the body's middle
-- it swings through the head / torso (it hinges at its inner corner) - and pointing back = swung back, not turned round)
local function armAlong(c0, c1, t)
	t = t.Unit
	local side = c0.X >= 0 and 1 or -1
	if t.X * side < 0 then
		t = Vector3.new(0, t.Y, t.Z).Unit
	end
	local p = math.acos(math.clamp(-t.Y, -1, 1))
	local psi
	if t.Z > 0 then
		p, psi = -p, math.atan2(t.X, t.Z)
	else
		psi = math.atan2(-t.X, -t.Z)
	end
	return CFrame.new(c0) * CFrame.Angles(0, psi, 0) * CFrame.Angles(p, 0, 0) * CFrame.new(-c1)
end
-- (a throw key pose: both arms' Transforms, the tool relative to the right arm, the torso's turn on its hips)
local throwCache = setmetatable({}, { __mode = "k" })
local function throwKey(def, name, rs, ls, handle)
	local key = handle or rs
	local c = throwCache[key]
	if not c or c.def ~= def then
		c = { def = def }
		throwCache[key] = c
	end
	if c[name] then
		return c[name]
	end
	local p = def.throwPoses[name]
	local body = CFrame.Angles(0, math.rad(p.twist), 0) * CFrame.Angles(math.rad(-p.lean), 0, 0)
	local function toT(v)
		return body:VectorToObjectSpace(v.Unit)
	end
	local ra = armAlong(rs.C0.Position, rs.C1.Position, toT(p.r))
	local la = armAlong(ls.C0.Position, ls.C1.Position, toT(p.l))
	local k = { tR = rs.C0:Inverse() * ra * rs.C1, tL = ls.C0:Inverse() * la * ls.C1, root = body }
	if handle then
		local axis = shaftAxis(handle)
		local size = handle.Size
		local half = (math.abs(axis.X) * size.X + math.abs(axis.Y) * size.Y + math.abs(axis.Z) * size.Z) / 2
		local d = toT(p.d)
		-- (held a little behind its middle - a javelin's balance)
		k.rel = ra:Inverse() * (CFrame.new(ra * Vector3.new(0, -0.8, 0) + d * (p.butt and (half - p.butt) or half * 0.1)) * arc(axis, d))
	end
	c[name] = k
	return k
end
local function mixKey(a, b, u)
	return { tR = a.tR:Lerp(b.tR, u), tL = a.tL:Lerp(b.tL, u), root = a.root:Lerp(b.root, u),
		rel = (a.rel and b.rel) and a.rel:Lerp(b.rel, u) or (a.rel or b.rel) }
end
local function untouched(st, motor)
	local rec = st.rec[motor]
	if rec then
		if same(motor.Transform, rec.out) then
			motor.Transform = rec.base
		end
		st.rec[motor] = nil
	end
end

-- (a twist's yaw / lean at time t: a smooth curve through its keys - Hermite, the ends flat)
local function twistAt(keys, t)
	local n = #keys
	if t <= keys[1][1] then
		return keys[1][2], keys[1][3]
	end
	if t >= keys[n][1] then
		return keys[n][2], keys[n][3]
	end
	local i = 1
	while keys[i + 1][1] < t do
		i += 1
	end
	local t0, t1 = keys[i][1], keys[i + 1][1]
	local h = t1 - t0
	local u = (t - t0) / h
	local h00, h10, h01, h11 = 2 * u ^ 3 - 3 * u ^ 2 + 1, u ^ 3 - 2 * u ^ 2 + u, -2 * u ^ 3 + 3 * u ^ 2, u ^ 3 - u ^ 2
	local function slope(j, c)
		if j == 1 or j == n then
			return 0
		end
		return (keys[j + 1][c] - keys[j - 1][c]) / (keys[j + 1][1] - keys[j - 1][1])
	end
	local function at(c)
		return h00 * keys[i][c] + h10 * h * slope(i, c) + h01 * keys[i + 1][c] + h11 * h * slope(i + 1, c)
	end
	return at(2), at(3)
end

-- (WALL - 2026-12-04, user screenshots: the bare fists' guard came out through a low wall stood right against;
-- "Pull the fists back when you stand right against a wall?" - "Yes, do that") nothing in hand: an arm whose fist would
-- be in something solid ahead is let down toward hanging at the side - only as far as it takes to clear it (eased in
-- quickly, back up slowly). A punch still goes out: the pull-back gives way to it. Every character, on every screen.
local WALL = {
	HAND = Vector3.new(0, -0.55, 0), -- (the fist's middle, in an R6 arm's own space)
	SIZE = Vector3.new(0.8, 0.8, 0.8), -- (the box swept from the shoulder out to the fist)
	MARGIN = 0.15, -- (kept clear past the fist)
	STEPS = { 0.35, 0.65, 1 }, -- (how far down toward hanging is tried, in turn)
	EASE_IN = 14,
	EASE_OUT = 5,
	params = RaycastParams.new(),
	listAt = -1,
}
WALL.params.FilterType = Enum.RaycastFilterType.Exclude
WALL.params.RespectCanCollide = true
WALL.params.IgnoreWater = true
function WALL.filter() -- (characters and the camera's things (view models, build ghosts) are never a wall)
	local now = os.clock()
	if now - WALL.listAt > 1 then
		WALL.listAt = now
		local list = { workspace.CurrentCamera }
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Character then
				table.insert(list, p.Character)
			end
		end
		WALL.params.FilterDescendantsInstances = list
	end
end
-- (is the fist clear of anything solid with the shoulder's joint at T?)
function WALL.clear(torso, motor, T)
	local socket = torso.CFrame * motor.C0.Position
	local hand = (torso.CFrame * motor.C0 * T * motor.C1:Inverse()) * WALL.HAND
	local dir = hand - socket
	local len = dir.Magnitude
	if len < 0.05 then
		return true
	end
	dir = dir / len
	return workspace:Blockcast(CFrame.new(socket), WALL.SIZE, dir * (len + WALL.MARGIN), WALL.params) == nil
end
function WALL.step(st, dt, torso, motors, give)
	WALL.filter()
	st.wall = st.wall or {}
	for _, motor in ipairs(motors) do
		local T = motor.Transform -- (this frame's arm, as the animations and the layer above have it)
		local want = 0
		if give > 0.01 and not WALL.clear(torso, motor, T) then
			want = 1
			for _, w in ipairs(WALL.STEPS) do
				if w >= 1 or WALL.clear(torso, motor, T:Lerp(CFrame.identity, w)) then
					want = w
					break
				end
			end
		end
		local cur = st.wall[motor] or 0
		cur += (want - cur) * math.min(1, dt * (want > cur and WALL.EASE_IN or WALL.EASE_OUT))
		if cur < 0.002 then
			cur = 0
		end
		st.wall[motor] = cur
		local w = cur * give
		if w > 0.002 then
			local base = baseOf(st, motor)
			local out = T:Lerp(CFrame.identity, w)
			motor.Transform = out
			st.rec[motor] = { base = base, out = out }
		end
	end
end

-- (AIM - 2026-12-06, user: "where ever the player looks the arms look too ... in first person I hit up but in third person
-- I hit straight") through a swing / punch / thrust / throw / bow draw: both arms (and what they hold) turned up / down
-- about the shoulders' line to where the player looks - its own camera on this screen, everyone else's HeadPitch
-- (HeadLook). In the torso's own axes, so it keeps a punch on the run level too (as levelPunch did). Looks only.
local AIM = { UP = math.rad(60), DOWN = math.rad(55), SPEED = 12 }
function AIM.pitch(character, torso)
	local p
	if character == (Players.LocalPlayer and Players.LocalPlayer.Character) then
		local camera = workspace.CurrentCamera
		if camera then
			p = math.asin(math.clamp(torso.CFrame:VectorToObjectSpace(camera.CFrame.LookVector).Y, -1, 1))
		end
	else
		p = character:GetAttribute("HeadPitch")
	end
	return (type(p) == "number" and p == p) and math.clamp(p, -AIM.DOWN, AIM.UP) or 0
end

local function step(character, st, dt)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local root = character:FindFirstChild("HumanoidRootPart")
	local torso = character:FindFirstChild("Torso")
	local rj = root and root:FindFirstChild("RootJoint")
	local rh, lh = torso and torso:FindFirstChild("Right Hip"), torso and torso:FindFirstChild("Left Hip")
	local rs, ls = torso and torso:FindFirstChild("Right Shoulder"), torso and torso:FindFirstChild("Left Shoulder")
	if not (animator and rj and rh and lh and rs and ls) then
		return
	end
	-- (on its feet and moving; how much of a run)
	local state = humanoid:GetState()
	local onFeet = humanoid.Health > 0 and (state == Enum.HumanoidStateType.Running or state == Enum.HumanoidStateType.RunningNoPhysics)
	local v = root.AssemblyLinearVelocity
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	local k = math.min(1, dt * 8)
	st.move += (((onFeet and speed > 1.5) and 1 or 0) - st.move) * k
	st.run += (math.clamp((speed - RUN_FROM) / (RUN_TO - RUN_FROM), 0, 1) - st.run) * math.min(1, dt * 5)
	local swingW, thrustW, throwTrack, thrustTrack = 0, 0, nil, nil
	local bodyW = 0 -- (a swing with its Torso keys - not a crouched Low one)
	-- (the playing tracks: read once this frame - nothing below starts or stops one before the last use - 2026-12-06)
	local playing = animator:GetPlayingAnimationTracks()
	for _, t in ipairs(playing) do
		local kind = isSwing(t)
		if kind then
			syncSkip(character, t)
			swingW = math.max(swingW, t.WeightCurrent)
			if kind == "throw" then
				throwTrack = t
			else
				thrustW = math.max(thrustW, t.WeightCurrent)
				if not lowIds[t.Animation.AnimationId] then
					bodyW = math.max(bodyW, t.WeightCurrent)
				end
				thrustTrack = t
			end
		end
	end
	st.rootTurn = nil
	st.procThrust = false
	-- the arms: in time with the legs (+ = the right leg forward)
	local _, _, zr = rh.Transform:ToEulerAnglesXYZ()
	local _, _, zl = lh.Transform:ToEulerAnglesXYZ()
	local s = (zr + zl) / 2
	-- (the whole layer's own fade: in on equip, out on put away)
	-- (swimming: the layer fades out - SWIMMING)
	local wet = swimming(character, playing)
	-- (bare hands at a raft's helm: no fists guard - the hand is on the tiller (BoatClient), 2026-12-03)
	local seat = humanoid.SeatPart
	local helm = seat and seat.Name == "Helm" and st.def == M.TOOLS.BareFistAnim1
	st.blend = math.clamp((st.blend or 0) + ((st.target or 1) > 0.5 and not wet and not helm and dt or -dt) / LAYER_FADE, 0, 1)
	local bw = st.blend * st.blend * (3 - 2 * st.blend)
	local armW = st.move * (1 - swingW) * bw
	local def = st.def
	-- (a def's levelPunch: through a swing on the move, the arms turned up about the shoulders' line by the lean kept below)
	-- (now done by AIM below, with the look on top - 2026-12-06)
	local lift = (def and def.levelPunch and not AIM) and math.rad(6.7 + 29 * st.run) * def.levelPunch * st.move * thrustW * bw or 0
	-- (a def's twist: the body turned into the punch by each punch's time and weight (on the hips, as a throw's), the head
	-- turned back to keep looking ahead; a punch near its end eased out into the live idle)
	st.neckTurn = nil
	local tw = def and def.twist
	if tw then
		st.endFaded = st.endFaded or {}
		local yaw, lean = 0, 0
		for _, t in ipairs(playing) do
			local side = t.Animation and tw.sides[swingNames[t.Animation.AnimationId] or ""]
			if side then
				local y, l = twistAt(tw.keys, t.TimePosition)
				yaw += y * side * t.WeightCurrent
				lean += l * t.WeightCurrent
				if tw.endFade and t.Length > 0 and t.TimePosition >= t.Length - tw.endFade then
					if not st.endFaded[t] then
						st.endFaded[t] = true
						t:Stop(tw.endFade)
					end
				else
					st.endFaded[t] = nil
				end
			end
		end
		if math.abs(yaw) + math.abs(lean) > 1e-3 then
			local rot = CFrame.Angles(0, math.rad(yaw) * bw, 0) * CFrame.Angles(math.rad(-lean) * bw, 0, 0)
			st.rootTurn = rot
			st.neckTurn = rot:Inverse()
		end
	end
	if def and def.sway == false then
		-- (two hands on it: the `hold` pose - blended out under a thrust / throw - and both arms, the tool riding the
		-- right one, turned as one about the line through both shoulders: the bob (twice a stride: + mid-stride, - at
		-- the stride's ends) and back against the lean)
		st.sAmp = math.max(math.abs(s), (st.sAmp or 0) * (1 - math.min(1, dt * 1.5)))
		local c = st.sAmp > 0.05 and (1 - 2 * (s / st.sAmp) ^ 2) or 0
		local bob = def.bob and (def.bob.walk + (def.bob.run - def.bob.walk) * st.run) * armW * c or 0
		-- (+ about the torso's X = back against the lean: the RootJoint's X is the torso's -X)
		local level = def.levelHold and math.rad(6.7 + 29 * st.run) * def.levelHold * armW or 0
		local whole = CFrame.new(0, 0.5, 0) * CFrame.Angles(bob + level, 0, 0) * CFrame.new(0, -0.5, 0)
		local gm = rs.Part1 and rs.Part1:FindFirstChild("ToolGrip3P")
		local pose = def.hold and holdPose(def.hold, rs, ls, gm and gm.Part1)
		local tR, tL, rel = pose and pose.tR, pose and pose.tL, pose and pose.rel
		-- (a throw: its key poses by the throw clip's time - drawn back by throwCock (held there while Q is held), let go
		-- at throwRelease (speeding up - the whip), then the follow-through; over the hold by the clip's weight)
		local hold = pose and { tR = pose.tR, tL = pose.tL, rel = pose.rel, root = CFrame.identity }
		local poses = def.throwPoses
		local function smooth(u)
			u = math.clamp(u, 0, 1)
			return u * u * (3 - 2 * u)
		end
		-- (a thrust - out of the hold and back into it; its clip only times it)
		if pose and thrustTrack and poses and poses.strike and def.thrustTimes then
			st.procThrust = true
			local h = gm and gm.Part1
			local T = def.thrustTimes
			local tt = thrustTrack.TimePosition
			local key
			if tt <= T.chamber then
				key = mixKey(hold, throwKey(def, "chamber", rs, ls, h), smooth(tt / T.chamber))
			elseif tt <= T.strike then
				key = mixKey(throwKey(def, "chamber", rs, ls, h), throwKey(def, "strike", rs, ls, h), smooth((tt - T.chamber) / (T.strike - T.chamber)))
			else
				key = mixKey(throwKey(def, "strike", rs, ls, h), hold, smooth((tt - T.strike) / (T.back - T.strike)))
			end
			local tw = thrustTrack.WeightCurrent
			tR, tL = tR:Lerp(key.tR, tw), tL:Lerp(key.tL, tw)
			if rel and key.rel then
				rel = rel:Lerp(key.rel, tw)
			end
			st.rootTurn = CFrame.identity:Lerp(key.root, tw)
		end
		if pose and throwTrack and poses then
			local h = gm and gm.Part1
			local ready = throwKey(def, "ready", rs, ls, h)
			local tt = throwTrack.TimePosition
			local key
			if tt <= def.throwCock then
				local u = math.clamp(tt / def.throwCock, 0, 1)
				key = mixKey(hold, ready, u * u * (3 - 2 * u))
			elseif tt <= def.throwRelease then
				local u = (tt - def.throwCock) / (def.throwRelease - def.throwCock)
				key = mixKey(ready, throwKey(def, "release", rs, ls, h), u * u)
			else
				local u = math.clamp((tt - def.throwRelease) / 0.4, 0, 1)
				key = mixKey(throwKey(def, "release", rs, ls, h), throwKey(def, "follow", rs, ls, h), 1 - (1 - u) ^ 2)
			end
			local tw = throwTrack.WeightCurrent
			tR, tL = tR:Lerp(key.tR, tw), tL:Lerp(key.tL, tw)
			if rel and key.rel then
				rel = rel:Lerp(key.rel, tw)
			end
			st.rootTurn = CFrame.identity:Lerp(key.root, tw)
		end
		-- (under a thrust with no built thrust: the user's clip)
		local w = (st.procThrust and 1 or 1 - thrustW) * bw
		if st.rootTurn then
			st.rootTurn = CFrame.identity:Lerp(st.rootTurn, bw)
		end
		local function set(motor, out, base)
			motor.Transform = out
			st.rec[motor] = { base = base, out = out }
		end
		for _, pair in ipairs({ { rs, tR }, { ls, tL } }) do
			local motor, tPose = pair[1], pair[2]
			local base = baseOf(st, motor)
			local t = tPose and base:Lerp(tPose, w) or base
			set(motor, motor.C0:Inverse() * whole * motor.C0 * t, base)
		end
		if rel and gm then
			local base = baseOf(st, gm)
			local r = (gm.C0 * base * gm.C1:Inverse()):Lerp(rel, w)
			set(gm, gm.C0:Inverse() * r * gm.C1, base)
		end
	elseif armW > 0.002 or lift > 0.002 then
		local kl = SWAY_WALK.left + (SWAY_RUN.left - SWAY_WALK.left) * st.run
		local kr = SWAY_WALK.right + (SWAY_RUN.right - SWAY_WALK.right) * st.run
		-- (the right arm back as the right leg goes forward, the left arm forward - the same turn on both: R6's
		-- shoulders are mirrored)
		-- (a def's swaySmooth: the legs' swing followed through two soft steps - no sharp turns, the arms trailing a touch)
		local sw = s
		if def and def.swaySmooth then
			local a = math.min(1, dt * def.swaySmooth)
			st.sw1 = (st.sw1 or s) + (s - (st.sw1 or s)) * a
			st.sw2 = (st.sw2 or s) + (st.sw1 - (st.sw2 or s)) * a
			-- (and back up to the full swing - the two steps take ~19% off a walk's, ~29% off a run's)
			sw = st.sw2 * (1.23 + 0.18 * st.run)
		end
		local up = lift > 0.002 and CFrame.new(0, 0.5, 0) * CFrame.Angles(lift, 0, 0) * CFrame.new(0, -0.5, 0) or nil
		turn(st, rs, (up and rs.C0:Inverse() * up * rs.C0 or CFrame.identity) * CFrame.Angles(0, 0, -kr * sw * armW))
		turn(st, ls, (up and ls.C0:Inverse() * up * ls.C0 or CFrame.identity) * CFrame.Angles(0, 0, -kl * sw * armW))
	else
		untouched(st, rs)
		untouched(st, ls)
	end
	-- through a swing on the move: the walk's / run's lean kept (a clip with Torso keys); a throw's turn of the torso on
	-- its hips (its clip's Torso keys are off)
	-- (a crouched Low swing: no Torso keys - the crouch walk's own lean stays, none added)
	local leanW = st.move * ((st.procThrust or (def and def.twist)) and 0 or bodyW) * bw
	local post = st.rootTurn
	if leanW > 0.002 or post then
		local base = baseOf(st, rj)
		local pre = leanW > 0.002 and CFrame.identity:Lerp(LEAN_WALK:Lerp(LEAN_RUN, st.run), leanW) or CFrame.identity
		local out = pre * base * (post and rj.C1:Inverse() * post * rj.C1 or CFrame.identity)
		rj.Transform = out
		st.rec[rj] = { base = base, out = out }
	else
		untouched(st, rj)
	end
	-- (the head turned back against a twist)
	local neck = torso:FindFirstChild("Neck")
	if neck and st.neckTurn then
		local base = baseOf(st, neck)
		local out = neck.C0:Inverse() * st.neckTurn * neck.C0 * base
		neck.Transform = out
		st.rec[neck] = { base = base, out = out }
	elseif neck then
		untouched(st, neck)
	end
	-- (the arms to where the player looks, through an attack - AIM)
	local look = AIM.pitch(character, torso)
	st.aim = (st.aim or 0) + (look - (st.aim or 0)) * math.min(1, dt * AIM.SPEED)
	local aw = st.aim * swingW * bw
	if math.abs(aw) > 1e-3 then
		local up = CFrame.new(0, 0.5, 0) * CFrame.Angles(aw, 0, 0) * CFrame.new(0, -0.5, 0)
		for _, motor in ipairs({ rs, ls }) do
			local base = baseOf(st, motor)
			local out = motor.C0:Inverse() * up * motor.C0 * motor.Transform
			motor.Transform = out
			st.rec[motor] = { base = base, out = out }
		end
	end
	-- (bare fists stood against a wall: pulled back - WALL)
	if def == M.TOOLS.BareFistAnim1 then
		WALL.step(st, dt, torso, { rs, ls }, bw * (1 - swingW))
	else
		st.wall = nil
	end
end

-- holding a listed tool: its idle; put away: everything stops
local started = false
function M.start()
	if started then
		return
	end
	started = true
	local player = Players.LocalPlayer
	-- (when each other player's swings began - SWING_SYNC)
	local sync = script:FindFirstChild("SwingSync")
	if sync and RunService:IsClient() then
		sync.OnClientEvent:Connect(function(who, at)
			local character = typeof(who) == "Instance" and who:IsA("Player") and who.Character
			if character and type(at) == "number" then
				syncAt[character] = at
			end
		end)
	end
	for _, def in pairs(M.TOOLS) do
		for kind, name in pairs({ swing = def.swing, throw = def.throw }) do
			local a = animationFor(name)
			if a then
				swingIds[a.AnimationId] = kind
			end
		end
		-- (each one's crouched Low clip - CROUCHED: a swing too, a combo's by its swing's name)
		for _, name in ipairs({ def.swing or "", def.draw or "", def.drawIdle or "" }) do
			local low = name ~= "" and lowOf(name)
			local a = low and animationFor(low)
			if a then
				swingIds[a.AnimationId], lowIds[a.AnimationId] = "swing", true
			end
		end
		for _, name in ipairs(def.swings or {}) do
			local low = lowOf(name)
			local a = low and animationFor(low)
			if a then
				swingIds[a.AnimationId], lowIds[a.AnimationId] = "swing", true
				swingNames[a.AnimationId] = name
			end
		end
		for _, name in ipairs(def.swings or {}) do
			local a = animationFor(name)
			if a then
				swingIds[a.AnimationId] = "swing"
				swingNames[a.AnimationId] = name
			end
		end
		for _, name in ipairs({ def.draw, def.drawIdle }) do
			local a = animationFor(name)
			if a then
				swingIds[a.AnimationId] = "swing"
			end
		end
	end
	-- (every character holding a listed tool - each screen sways everyone's arms)
	local function track3p(character)
		local function check()
			local tool = character:FindFirstChildOfClass("Tool")
			-- (nothing in hand: the fists)
			local def = (tool and M.defOf(tool)) or (not tool and M.TOOLS.BareFistAnim1) or nil
			if def and character.Parent then
				layered[character] = layered[character] or { move = 0, run = 0, rec = {}, blend = 0 }
				layered[character].def = def
				layered[character].target = 1
			elseif layered[character] then
				-- (faded out - then dropped: the PreSimulation loop)
				layered[character].target = 0
			end
		end
		character.ChildAdded:Connect(function(child)
			if child:IsA("Tool") then
				task.defer(check)
			end
		end)
		character.ChildRemoved:Connect(function(child)
			if child:IsA("Tool") then
				task.defer(check)
			end
		end)
		character.AncestryChanged:Connect(function()
			if not character.Parent then
				layered[character] = nil
			end
		end)
		task.defer(check)
	end
	local function onPlayer(p)
		p.CharacterAdded:Connect(track3p)
		if p.Character then
			track3p(p.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in ipairs(Players:GetPlayers()) do
		onPlayer(p)
	end
	-- (after the animations have posed everyone this frame)
	RunService.PreSimulation:Connect(function(dt)
		-- (a throw: held drawn back while Q is held; after letting go, on at its own pace)
		for character, th in pairs(throwing) do
			local t = th.track
			if not t.IsPlaying then
				throwing[character] = nil
			elseif th.hold and t.TimePosition >= th.def.throwCock then
				t:AdjustSpeed(0)
				t.TimePosition = th.def.throwCock
			elseif th.releaseAt and t.TimePosition >= th.releaseAt then
				t:AdjustSpeed(1)
				th.releaseAt = nil
			end
		end
		for character, st in pairs(layered) do
			step(character, st, dt)
			-- (put away and faded out: the joints back to the animations' own pose, the layer dropped)
			if st.target == 0 and st.blend <= 0 then
				layered[character] = nil
				for motor, rec in pairs(st.rec) do
					if motor.Parent and same(motor.Transform, rec.out) then
						motor.Transform = rec.base
					end
				end
			end
		end
	end)
	local function watch(character)
		local function update()
			local tool = character:FindFirstChildOfClass("Tool")
			-- (nothing in hand: the fists' guard)
			local def = (tool and M.defOf(tool)) or (not tool and M.TOOLS.BareFistAnim1) or nil
			stopAll(character, FADE_END)
			if def and not swimming(character) then
				local t = track(character, def.idle, false)
				if t then
					t:Play(FADE_IDLE)
				end
			end
		end
		character.ChildAdded:Connect(function(child)
			if child:IsA("Tool") then
				task.defer(update)
			end
		end)
		character.ChildRemoved:Connect(function(child)
			if child:IsA("Tool") then
				task.defer(update)
			end
		end)
		task.defer(update)
		-- (into the water: the idle stops - the swim shows; out of it: back - SWIMMING)
		task.spawn(function()
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid then
			local wasSwim = false
			humanoid.StateChanged:Connect(function(_, new)
				local swim = new == Enum.HumanoidStateType.Swimming
				if swim ~= wasSwim then
					wasSwim = swim
					local tool = character:FindFirstChildOfClass("Tool")
					local def = (tool and M.defOf(tool)) or (not tool and M.TOOLS.BareFistAnim1) or nil
					local t = def and track(character, def.idle, false)
					if t and swim then
						t:Stop(FADE_END)
					elseif t and not t.IsPlaying then
						t:Play(FADE_IDLE)
					end
				end
			end)
		end
		end)
	end
	player.CharacterAdded:Connect(watch)
	if player.Character then
		watch(player.Character)
	end
end

return M
