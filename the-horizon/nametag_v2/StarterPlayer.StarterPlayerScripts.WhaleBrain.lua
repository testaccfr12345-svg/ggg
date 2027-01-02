-- WhaleBrain: ONE client script that runs every whale in the game (CollectionService tag "Whale").
-- Put it in StarterPlayer > StarterPlayerScripts as a LocalScript. Each whale model (SKM_Whale_Animations) needs its
-- WhaleClips folder (the baked Slow, Fast, Eat). The server side is WhaleServer (the tail slap's damage, the anger, the
-- Hit event for weapons, the Y test key).
--
-- How blue whales live (sources + footage, 2026-11-20 - Antarctic blue whales at the surface):
--  * mostly alone or in twos, travelling and feeding; slow and steady: cruising ~1.5-2 m/s, a slow tail beat (several
--    seconds a stroke), bursts to ~5 m/s when lunging or disturbed. Huge: turns are wide and slow, the body tips up /
--    down only a little (they dive at shallow angles), everything eases in and out.
--  * breathing: a series of short surfacings ~15-20 s apart - the blowhole comes up first with a tall blow, then the
--    long back rolls over the surface for many seconds and the small dorsal fin shows last, then it slips under leaving
--    a smooth "footprint" - then a long dive (minutes) without lifting its flukes.
--  * feeding: at depth, lunges - a burst of speed, mouth opening wide, a slow coast while it filters, 2-3 per dive.
--  * night: more time near the surface, slow, resting.
--  * people / boats: mostly ignore them, change course or dive to keep away from noisy boats.
--  * attacked (orcas, here a player): they swim off fast, and whales slap / slash with the tail at an attacker - the
--    flukes swung sideways or brought down on them.
-- In this game: calm and indifferent until someone attacks it (a weapon hit - or the Y test key): then it slaps that
-- player with its tail (a few times while they stay near), between slaps swims off fast and dives.

local RunService = game:GetService("RunService")
-- (UPDATE 140, 2026-12-06: one screen runs each species, the others show it - ReplicatedStorage.AnimalSync. What this
-- script makes on an animal is tagged (`Instance`), so a restart can clear it)
local AnimalSync = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalSync"))
local Instance = AnimalSync.instances
-- (keeps out of every other animal's body, of any kind - AnimalSpace, 2026-11-29)
local Space = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalSpace"))
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local localPlayer = Players.LocalPlayer

-- ============================================================================================
-- tunables
-- ============================================================================================
-- TEST: press Y to turn the whales' anger at yourself on / off (WhaleServer must allow it too). Set false (here and in
-- WhaleServer) once weapons hit whales for real.
local TEST_KEY = Enum.KeyCode.Y
local TEST_ANGER_KEY = false -- (off 2026-11-29: weapons hit whales now)
-- the body (the 68-stud model): positions here are the mesh's middle. Snout and flukes HALF_LEN ahead / behind; the
-- back BACK_UP above the middle, the belly BELLY below
local HALF_LEN = 32
local BACK_UP, BELLY = 8, 8.5
-- points of the body kept clear of the bottom / the walls: {studs ahead of the middle (+ = snout), studs to the side,
-- how far its underside is below the middle there}
local BODY_PROBES = {
	{ 31, 0, 3 }, { 18, 0, 7.5 }, { 0, 0, 8.5 }, { -16, 0, 6.5 }, { -27, 0, 3 },
	{ -31, 8, 1 }, { -31, -8, 1 }, { 2, 13, 7 }, { 2, -13, 7 }, { 0, 8, 6 }, { 0, -8, 6 },
}
-- the water map: CELL-stud cells, each with its distance (in cells) from the edge; goals only in open water (OPEN_CLEAR
-- cells in); MAP_RANGE studs round it
local CELL = 8
local MAP_RANGE = 280
local OPEN_CLEAR = 7
-- people: its body never comes nearer than PLAYER_GAP to them (it steers off from PLAYER_SPACE) unless it's slapping them
local PLAYER_GAP, PLAYER_SPACE = 8, 18
-- other big animals (other whales, orcas, sharks): their bodies kept OTHER_GAP off
local OTHER_GAP = 10
-- speeds (studs/s)
local CRUISE_MIN, CRUISE_MAX = 6, 8
local DIVE_SPEED = 7
local LUNGE_SPEED = 16
local COAST_SPEED = 2
local REST_SPEED = 1.5
local PASS_SPEED = 14
local FLEE_SPEED = 18
-- turning (radians/s): calm / angry; the turn builds up and eases off (YAW_ACCEL); tipping and rolling never faster than
-- these (radians/s); banking into turns (roll per rad/s of turn) and the most it banks; the most it tips nose up / down
local TURN_CALM, TURN_FAST = 0.13, 0.3
local YAW_ACCEL, YAW_ACCEL_FAST = 0.7, 1.6
local PITCH_RATE, PITCH_RATE_FAST = 0.07, 0.16
local ROLL_RATE, ROLL_RATE_FAST = 0.22, 0.6
local BANK, BANK_MAX = 0.9, 0.16
local PITCH_MAX = 0.2
-- depth (the middle this far under the surface): blowing / the back rolling out, just under between breaths; the bottom
-- kept this far below the middle
local SURFACE_Y = 6.5
local SHALLOW_Y = 14
local BOTTOM_CLEAR = 11
-- breathing: a series of BREATHS breaths BREATH_GAP s apart (each roll at the surface BREATH_TIME s), then a dive
-- (DIVE_TIME s, LUNGES lunges); at night, logging at the surface, a breath every NIGHT_BREATH s
local BREATHS = { 3, 5 }
local BREATH_GAP = { 12, 20 }
local BREATH_TIME = 9
local DIVE_TIME = { 50, 100 }
local LUNGES = { 0, 2 }
local NIGHT_BREATH = { 25, 40 }
-- travelling: a new place to go every this many s (or on getting there)
local GOAL_TIME = { 40, 80 }
-- angry: it goes after someone within DEFEND_RANGE, passes beside them PASS_OFF studs off and swings its tail as they
-- come level with its back half; flukes within TAIL_REACH of them = a hit. SLAPS slaps, then (and between them) it swims
-- off fast FLEE_TIME s; KEEP_AWAY studs is how far it then keeps from them
local DEFEND_RANGE = 300
local PASS_OFF = 11
local TAIL_REACH = 9
local SLAPS = 3
local FLEE_TIME = { 7, 11 }
local KEEP_AWAY = 110
-- the tail beat: the Slow clip's pace (1 = one beat in 4.2 s) and its size by speed; above FAST_FROM studs/s the Fast
-- clip blends in. Near the surface the strokes stay small (the flukes stay in)
local SLOW_RATE_BASE, SLOW_RATE_PER_SPEED, SLOW_RATE_MAX = 0.1, 0.085, 1.3
local STROKE_MIN, STROKE_FULL_SPEED, STROKE_SURFACE = 0.35, 10, 0.5
local FAST_FROM, FAST_FULL = 11, 16
local FAST_RATE_MIN, FAST_RATE_MAX = 0.25, 0.55
-- the body bending into a turn
local BEND = 2
-- updates by camera distance
local LOD_NEAR, LOD_MID, LOD_FAR = 300, 600, 1000

local rng = Random.new()

-- ============================================================================================
-- SOUNDS (2026-11-21, made with ElevenLabs - files in "Sounds/Whale"; a real blue whale's calls are mostly 10-40 Hz -
-- below hearing and below what game speakers play - the only partly audible ones are its "D calls", downsweeps of
-- ~1-4 s from ~90 down to ~40 Hz: its moans here are those, a little higher so they're heard; ids are the uploaded
-- Roblox audio, "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the sound,
-- vol = loudness (vol * 0.5 is used), rate = played faster / slower. The huge blow as the blowhole comes out (with its
-- spray), a deep moan now and then, the rush of water lunging to feed, the boom of the flukes hitting the water on a
-- tail slap and the smash as one lands on someone (the chimp's smash), a pained bellow when hit.
-- One voice at a time: a voice that cuts in stops the old one first (never two of its voices at once).
-- ============================================================================================
local WHALE_SOUNDS = {
	blow = { { id = "rbxassetid://0", start = 0, stop = 1.8, vol = 2.4 }, { id = "rbxassetid://0", start = 0, stop = 1.8, vol = 3 } },
	moan = { { id = "rbxassetid://98194709266539", start = 0.2, stop = 2.4, vol = 8 }, { id = "rbxassetid://96941084448080", start = 0.2, stop = 2, vol = 8 } },
	lunge = { { id = "rbxassetid://93670727619634", start = 0, stop = 1.1, vol = 2.6 }, { id = "rbxassetid://139075549471651", start = 0, stop = 1.4, vol = 4 } },
	slap = { { id = "rbxassetid://0", start = 0, stop = 0.7, vol = 3 }, { id = "rbxassetid://73888255782308", start = 0, stop = 0.7, vol = 1.8 } },
	strike = { { id = "rbxassetid://117625136831256", start = 0, stop = 0.45, vol = 1.8 }, { id = "rbxassetid://120123033627349", start = 0.25, stop = 0.65, vol = 1.2 } },
	-- (the flukes going into / coming out of the water: the dolphin's splashes, slower for the whale's size)
	splash = { { id = "rbxassetid://72413795717647", start = 0.02, stop = 0.62, vol = 6, rate = 0.72 }, { id = "rbxassetid://138482513950785", start = 0.02, stop = 0.62, vol = 4, rate = 0.72 } },
	hurt = { { id = "rbxassetid://110475971618454", start = 0.1, stop = 1.5, vol = 9 }, { id = "rbxassetid://93626847787644", start = 0, stop = 1.3, vol = 3.6 } },
}
-- how far each carries (studs): a blue whale's blow and moan a very long way
local WHALE_SOUND_RANGE = { blow = 260, moan = 320, lunge = 150, slap = 260, strike = 90, hurt = 260, splash = 220 }
-- the voice: one at a time (hurt > moan); the blow, the lunge, the slap and the hit go alongside
local WHALE_VOICE = { hurt = 2, moan = 1 }
local now = 0

-- ============================================================================================
-- shared helpers
-- ============================================================================================
local function flatOf(v)
	local f = Vector3.new(v.X, 0, v.Z)
	return f.Magnitude > 1e-3 and f.Unit or Vector3.new(0, 0, -1)
end
local function flatDist(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
local function damp(a, b, rate, dt)
	return b + (a - b) * math.exp(-rate * dt)
end
-- eased toward the goal, but never faster than maxRate per second
local function ease(a, b, rate, maxRate, dt)
	local nxt = b + (a - b) * math.exp(-rate * dt)
	return a + math.clamp(nxt - a, -maxRate * dt, maxRate * dt)
end
local function smooth(k)
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
local function signedAngle(from, to)
	return math.atan2(from:Cross(to).Y, from:Dot(to))
end
local function rotateFlat(v, a)
	return CFrame.Angles(0, a, 0):VectorToWorldSpace(v)
end
local function between(r)
	return rng:NextNumber(r[1], r[2])
end
local function night()
	local h = Lighting.ClockTime
	return h >= 20 or h < 5.5
end
local function serverNow()
	return workspace:GetServerTimeNow()
end
-- the closest points of two segments (two bodies, snout to flukes)
local function segClosest(p1, q1, p2, q2)
	local d1, d2, r = q1 - p1, q2 - p2, p1 - p2
	local a, e = d1:Dot(d1), d2:Dot(d2)
	local f, c, bb = d2:Dot(r), d1:Dot(r), d1:Dot(d2)
	local denom = a * e - bb * bb
	local sp = denom > 1e-6 and math.clamp((bb * f - c * e) / denom, 0, 1) or 0
	local tp = e > 1e-6 and (bb * sp + f) / e or 0
	if tp < 0 then
		tp = 0
		sp = a > 1e-6 and math.clamp(-c / a, 0, 1) or 0
	elseif tp > 1 then
		tp = 1
		sp = a > 1e-6 and math.clamp((bb - c) / a, 0, 1) or 0
	end
	return p1 + d1 * sp, p2 + d2 * tp
end
-- rays past every whale, orca, shark and character
local dryParams = RaycastParams.new()
dryParams.FilterType = Enum.RaycastFilterType.Exclude
dryParams.IgnoreWater = true
local wetParams = RaycastParams.new()
wetParams.FilterType = Enum.RaycastFilterType.Exclude
wetParams.IgnoreWater = false
local floorParams = RaycastParams.new() -- (the bottom under the surface: as dryParams, the raft seen through)
floorParams.FilterType = Enum.RaycastFilterType.Exclude
floorParams.IgnoreWater = true
local ignoreAt = 0
local bigOthers = {}
local function refreshIgnore()
	if now < ignoreAt then
		return
	end
	ignoreAt = now + 1
	local list = {}
	bigOthers = {}
	for _, tag in ipairs({ "Whale", "Orca", "Shark" }) do
		for _, m in ipairs(CollectionService:GetTagged(tag)) do
			table.insert(list, m)
			local b = m:FindFirstChildWhichIsA("MeshPart")
			if b then
				table.insert(bigOthers, { model = m, body = b })
			end
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	dryParams.FilterDescendantsInstances = list
	-- (2026-12-05, user: "lag when im near raft": the raft and what's built on it are neither the surface nor the bottom -
	-- the surface ray stopped on them (no water here) and the bottom ray on its logs (shallow), so beside the raft every
	-- way looked blocked and the way round it was searched again each frame, dozens of rays. They're seen through for
	-- those two now; walls are still walls)
	local raftsToo = table.clone(list)
	for _, r in ipairs(CollectionService:GetTagged("Raft")) do
		table.insert(raftsToo, r)
	end
	local builds = workspace:FindFirstChild("Buildings")
	if builds then
		table.insert(raftsToo, builds)
	end
	floorParams.FilterDescendantsInstances = raftsToo
	wetParams.FilterDescendantsInstances = raftsToo
end
-- the water over x, z: its surface (nil = no water) and the bottom under it (under a boat / raft it looks below it)
local function waterAt(x, z, nearY)
	local from = Vector3.new(x, nearY + 60, z)
	local top
	for _ = 1, 4 do
		top = workspace:Raycast(from, Vector3.new(0, -160, 0), wetParams)
		if not top then
			return nil
		end
		if top.Material == Enum.Material.Water then
			break
		end
		if top.Instance:IsA("Terrain") then
			return nil
		end
		from = top.Position - Vector3.new(0, 0.05, 0)
		top = nil
	end
	if not top then
		return nil
	end
	local s = top.Position.Y
	local bottom = workspace:Raycast(Vector3.new(x, s - 0.2, z), Vector3.new(0, -200, 0), floorParams)
	return s, bottom and bottom.Position.Y or (s - 200)
end
local function swimming(ch)
	local hum = ch:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum:GetState() == Enum.HumanoidStateType.Swimming
end
local function onBoat(ch, surfaceY)
	local hum = ch:FindFirstChildOfClass("Humanoid")
	local root = ch:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then
		return false
	end
	if hum.SeatPart then
		return true
	end
	local h = root.Position.Y - surfaceY
	return h > 0 and h < 9 and hum.FloorMaterial ~= Enum.Material.Air and hum.FloorMaterial ~= Enum.Material.Water and hum:GetState() ~= Enum.HumanoidStateType.Swimming
end
local function playerRoots(near, within)
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local ch = p.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - near).Magnitude < within then
			table.insert(list, root.Position)
		end
	end
	return list
end
local function angerOf(model, player)
	local v = model:GetAttribute("Angry_" .. player.UserId)
	return (typeof(v) == "number" and v > serverNow()) and v or nil
end

-- the baked clips (shared)
local clipCache = {}
local function loadClip(ms)
	local ok, data = pcall(require, ms)
	if not ok or not data then
		return nil
	end
	local key = ms.Name .. "|" .. tostring(data.length) .. "|" .. tostring(data.frames)
	if clipCache[key] then
		return clipCache[key]
	end
	local frames = {}
	for bn, nums in pairs(data.data) do
		local list = {}
		for i = 1, #nums, 7 do
			table.insert(list, CFrame.new(nums[i], nums[i + 1], nums[i + 2], nums[i + 3], nums[i + 4], nums[i + 5], nums[i + 6]))
		end
		frames[bn] = list
	end
	local clip = { length = data.length, count = data.frames, loop = data.loop, frames = frames }
	clipCache[key] = clip
	return clip
end
local function sample(clip, t, bn)
	local list = clip.frames[bn]
	if not list then
		return CFrame.identity
	end
	if #list == 1 then
		return list[1]
	end
	t = clip.loop and (t % clip.length) or math.clamp(t, 0, clip.length)
	local f = t / clip.length * (clip.count - 1)
	local i0 = math.floor(f)
	return list[math.clamp(i0 + 1, 1, #list)]:Lerp(list[math.clamp(i0 + 2, 1, #list)], f - i0)
end

-- a slap landing on the local player: reported by their own client (the server checks it, does the damage) - and a
-- shake of the camera
local shake = 0
-- (UPDATE 140: player = whom it lands on; another player's goes to their own screen, which sends it - AnimalSync, no
-- shake here)
local function sendStrike(model, kind, player)
	local remote = model:FindFirstChild("Strike")
	local body = model:FindFirstChildWhichIsA("MeshPart")
	local other = player and player ~= game:GetService("Players").LocalPlayer and player or nil
	-- (a shield facing it takes it - ShieldRule: no shake; the server is told which way it came)
	local okRule, rule = pcall(require, game:GetService("ReplicatedStorage"):FindFirstChild("ShieldRule"))
	local shielded, way = false, nil
	if okRule and body then
		shielded, way = rule.check((other or game:GetService("Players").LocalPlayer).Character, body.Position)
	end
	if other then
		if remote and remote:IsA("RemoteEvent") then
			AnimalSync.strike(other, remote, kind, way)
		end
		return
	end
	if not shielded then
		shake = 1.5
	end
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(kind, way)
	end
end
pcall(function()
	RunService:BindToRenderStep("WhaleSlapShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
		if shake <= 0 then
			return
		end
		local cam = workspace.CurrentCamera
		local k = math.min(1, shake) ^ 2
		local t = os.clock() * 25
		cam.CFrame *= CFrame.Angles(math.noise(t, 0) * k * 0.08, math.noise(0, t) * k * 0.08, math.noise(t, t) * k * 0.05)
		shake = math.max(0, shake - dt * 1.8)
	end)
end)

-- TEST: the Y key - anger on / off (the server answers with the new state: a note on screen)
if TEST_ANGER_KEY then
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or input.KeyCode ~= TEST_KEY then
			return
		end
		local remote = ReplicatedStorage:FindFirstChild("WhaleTestAnger")
		if remote and remote:IsA("RemoteEvent") then
			remote:FireServer()
		end
	end)
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild("WhaleTestAnger", 60)
		if remote and remote:IsA("RemoteEvent") then
			remote.OnClientEvent:Connect(function(on)
				pcall(function()
					StarterGui:SetCore("SendNotification", { Title = "Whales", Text = on and "Whale anger ON - it will slap you" or "Whale anger OFF - it calms down", Duration = 3 })
				end)
			end)
		end
	end)
end

-- a puff of mist (the blow) / spray (a slap on the surface): a short burst from a particle emitter
-- ============================================================================================
-- WATER EFFECTS (2026-11-21, the walrus's "fresh splash" look: thin white jets, a white core thrown up, fine drops, foam
-- on the water, mist, ripple rings, drips - built-in textures, no images): one set of particle emitters shared by
-- every whale, moved to where each splash is wanted and emitted there. Only within HFX_RANGE of the camera.
-- ============================================================================================
local HFX_RANGE = 300
local HFX = {}
do
	local function make(name, props)
		local att = Instance.new("Attachment")
		att.Name = "WhaleFx_" .. name
		local e = Instance.new("ParticleEmitter")
		e.Enabled = false
		for k, v in pairs(props) do
			e[k] = v
		end
		e.Parent = att
		att.Parent = workspace.Terrain
		return { att = att, e = e, size = props.Size }
	end
	local NS, NK = NumberSequence.new, NumberSequenceKeypoint.new
	local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
	-- jets: thin white streaks shooting up and out (drawn along their flight)
	HFX.jet = make("Jet", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(240, 247, 252)),
		LightEmission = 0.15,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NS(-2),
		Size = NS({ NK(0, 0.38), NK(1, 0.16) }),
		Transparency = NS({ NK(0, 0), NK(0.7, 0.15), NK(1, 1) }),
		Lifetime = NumberRange.new(0.45, 0.8),
		SpreadAngle = Vector2.new(38, 38),
		Acceleration = Vector3.new(0, -60, 0),
		Drag = 0.3,
	})
	-- fine droplets: small round specks flung out
	HFX.drop = make("Drop", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
		LightEmission = 0.15,
		Size = NS({ NK(0, 0.16), NK(1, 0.1) }),
		Transparency = NS({ NK(0, 0), NK(0.8, 0.2), NK(1, 1) }),
		Lifetime = NumberRange.new(0.6, 1.1),
		SpreadAngle = Vector2.new(60, 60),
		Acceleration = Vector3.new(0, -50, 0),
		Drag = 0.4,
	})
	-- the core: dense white water thrown up in a column that collapses back
	HFX.sheet = make("Sheet", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
		LightEmission = 0.05,
		Size = NS({ NK(0, 1.4), NK(0.4, 2.8), NK(1, 3.6) }),
		Transparency = NS({ NK(0, 0), NK(0.6, 0.1), NK(1, 1) }),
		Lifetime = NumberRange.new(0.75, 1.05),
		SpreadAngle = Vector2.new(18, 18),
		Acceleration = Vector3.new(0, -36, 0),
		Drag = 0.2,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-40, 40),
	})
	-- foam: a white patch lying on the water, spreading and thinning out
	HFX.foam = make("Foam", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(245, 250, 252)),
		LightEmission = 0.1,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Size = NS({ NK(0, 3), NK(1, 10) }),
		Transparency = NS({ NK(0, 0.15), NK(0.5, 0.45), NK(1, 1) }),
		Lifetime = NumberRange.new(1.4, 2),
		Speed = NumberRange.new(0.01),
		SpreadAngle = Vector2.new(0, 0),
		Rotation = NumberRange.new(0, 360),
	})
	-- mist: a soft cloud that hangs a moment
	HFX.mist = make("Mist", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(235, 242, 247)),
		LightEmission = 0,
		Size = NS({ NK(0, 2), NK(1, 5.5) }),
		Transparency = NS({ NK(0, 0.6), NK(0.5, 0.8), NK(1, 1) }),
		Lifetime = NumberRange.new(1, 1.6),
		SpreadAngle = Vector2.new(70, 70),
		Acceleration = Vector3.new(0, -1, 0),
		Drag = 2.5,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-30, 30),
	})
	-- ripple rings: flat on the water, spreading out and fading
	HFX.ring = make("Ring", {
		Texture = "rbxasset://textures/particles/explosion01_shockwave_main.dds",
		-- (the shockwave texture is drawn for glow blending - black is see-through - so it's fully light-emitting, in a
		-- soft blue-grey so it shows as a pale ring on the water, not a glow)
		Color = ColorSequence.new(Color3.fromRGB(125, 145, 160)),
		LightEmission = 1,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Size = NS({ NK(0, 1.2), NK(1, 8) }),
		Transparency = NS({ NK(0, 0.15), NK(0.55, 0.55), NK(1, 1) }),
		Lifetime = NumberRange.new(1.4, 2.0),
		Speed = NumberRange.new(0.01),
		SpreadAngle = Vector2.new(0, 0),
		Rotation = NumberRange.new(0, 360),
	})
	-- drips running off a wet hide
	HFX.drip = make("Drip", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(235, 245, 252)),
		LightEmission = 0.1,
		Size = NS({ NK(0, 0.14), NK(1, 0.09) }),
		Transparency = NS({ NK(0, 0.1), NK(1, 0.9) }),
		Lifetime = NumberRange.new(0.35, 0.6),
		Speed = NumberRange.new(0, 1),
		EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(15, 15),
		Acceleration = Vector3.new(0, -40, 0),
	})
	local function scaled(seq, k)
		local kp = {}
		for _, p in ipairs(seq.Keypoints) do
			table.insert(kp, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k))
		end
		return NumberSequence.new(kp)
	end
	-- emit n particles of a kind at a spot (scale: size; speed: min, max; dir: the way they're thrown, default up)
	function HFX.emit(kind, at, n, scale, smin, smax, dir)
		local f = HFX[kind]
		local cam = workspace.CurrentCamera
		if not f or n <= 0 or (cam and (cam.CFrame.Position - at).Magnitude > HFX_RANGE) then
			return
		end
		f.att.WorldCFrame = dir and CFrame.lookAt(at, at + dir) * CFrame.Angles(-math.pi / 2, 0, 0) or CFrame.new(at)
		f.e.Size = scale and scale ~= 1 and scaled(f.size, scale) or f.size
		if smin then
			f.e.Speed = NumberRange.new(smin, smax or smin)
		end
		f.e:Emit(math.floor(n + 0.5))
	end
end
local function puff(parent, kind)
	local a = Instance.new("Attachment")
	a.Parent = parent
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(235, 242, 248))
	e.LightEmission = 0.15
	e.Enabled = false
	if kind == "blow" then
		e.Lifetime = NumberRange.new(1.6, 2.6)
		e.Speed = NumberRange.new(16, 24)
		e.SpreadAngle = Vector2.new(9, 9)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(0.5, 5), NumberSequenceKeypoint.new(1, 8) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 1) })
		e.Drag = 2.2
		e.Acceleration = Vector3.new(0, -3, 0)
		e.EmissionDirection = Enum.NormalId.Top
	else
		e.Lifetime = NumberRange.new(0.8, 1.5)
		e.Speed = NumberRange.new(14, 30)
		e.SpreadAngle = Vector2.new(50, 50)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 5) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		e.Drag = 1.5
		e.Acceleration = Vector3.new(0, -40, 0)
		e.EmissionDirection = Enum.NormalId.Top
	end
	e.Parent = a
	return a, e
end

-- the whales sharing a water share its map
local seas = {}
local function gridKey(ix, iz)
	return (ix + 500) * 1000 + (iz + 500)
end

-- ============================================================================================
-- one whale
-- ============================================================================================
local function startWhale(model)
	local body = model:FindFirstChildWhichIsA("MeshPart")
	while not body and model.Parent do
		task.wait(0.5)
		body = model:FindFirstChildWhichIsA("MeshPart")
	end
	if not body then
		return nil
	end
	local folder = model:WaitForChild("WhaleClips", 20)
	local clips = {}
	for _, n in ipairs({ "Slow", "Fast", "Eat" }) do
		clips[n] = folder and folder:FindFirstChild(n) and loadClip(folder[n])
		if not clips[n] then
			warn("WhaleBrain: " .. model:GetFullName() .. " is missing WhaleClips." .. n)
			return nil
		end
	end
	body.Anchored = true
	body.CanCollide = true
	local bones, boneList = {}, {}
	for _, b in ipairs(body:GetDescendants()) do
		if b:IsA("Bone") then
			b.Transform = CFrame.identity
			bones[b.Name] = b
			table.insert(boneList, b)
		end
	end
	-- the back (head to tail), each with its axes (in its own space) for bending sideways and up / down
	local back = {}
	local chain = { "BackA_M", "BackB_M", "BackC_M", "BackD_M", "BackE_M", "BackF_M", "TailFinLower_M" }
	for i, n in ipairs(chain) do
		local b = bones[n]
		if b then
			local rest = body.CFrame:ToObjectSpace(b.WorldCFrame)
			table.insert(back, { bone = b, side = rest:VectorToObjectSpace(Vector3.yAxis), lift = rest:VectorToObjectSpace(Vector3.xAxis), share = i / #chain })
		end
	end
	-- the tail's bones: the size of the tail beat applies to them only (the clips also hold the jaw shut and the flippers
	-- folded - the rest pose has the mouth open)
	local tailSet = {}
	for _, n in ipairs(chain) do
		tailSet[n] = true
	end
	for _, n in ipairs({ "TailFinLowerEnd_M", "BackFin_L", "BackFin1_L", "BackFin2_L", "BackFin_R", "BackFin1_R", "BackFin2_R" }) do
		tailSet[n] = true
	end
	local rootBone = bones.Root_M
	local blowBone = bones.HeadEnd_M or bones.Head_M
	-- the parts of the tail that hit: the flukes and the tail stock
	local tailHit = {}
	for _, n in ipairs({ "BackFin1_L", "BackFin2_L", "BackFin1_R", "BackFin2_R", "TailFinLowerEnd_M", "TailFinLower_M", "BackF_M", "BackE_M" }) do
		if bones[n] then
			table.insert(tailHit, bones[n])
		end
	end
	local flukeTip = bones.TailFinLowerEnd_M or bones.BackF_M

	refreshIgnore()
	-- where it was put: in water deep enough? (one put on dry land - the test baseplate - just lies there, the tail
	-- moving slowly now and then)
	local start = body.Position
	local surfaceY, bottomY = waterAt(start.X, start.Z, start.Y)
	local inWater = surfaceY ~= nil and surfaceY - bottomY >= BOTTOM_CLEAR + SURFACE_Y + 4
	local home = AnimalSync.home(model, start) -- (UPDATE 140: its home from its first start, on any screen)

	-- its water's map (shared by the whales in it), built once, a few hundred cells a frame
	local sea
	for _, p in ipairs(seas) do
		if inWater and math.abs(p.surface - surfaceY) < 3 and flatDist(p.home, start) < MAP_RANGE * 0.6 then
			sea = p
			break
		end
	end
	if not sea and inWater then
		sea = { home = start, surface = surfaceY, cells = {}, open = {}, grid = {} }
		table.insert(seas, sea)
		local count = 0
		for dx = -MAP_RANGE, MAP_RANGE, CELL do
			for dz = -MAP_RANGE, MAP_RANGE, CELL do
				local s, b = waterAt(start.X + dx, start.Z + dz, surfaceY)
				if s and math.abs(s - surfaceY) < 3 and s - b >= BOTTOM_CLEAR + SURFACE_Y + 6 then
					local c = Vector3.new(start.X + dx, s, start.Z + dz)
					table.insert(sea.cells, c)
					sea.grid[gridKey(dx / CELL, dz / CELL)] = { p = c, ix = dx / CELL, iz = dz / CELL, depth = s - b }
				end
				count += 1
				if count % 400 == 0 then
					task.wait()
				end
			end
		end
		local queue = {}
		for _, cell in pairs(sea.grid) do
			for ox = -1, 1 do
				for oz = -1, 1 do
					if not cell.clear and not sea.grid[gridKey(cell.ix + ox, cell.iz + oz)] then
						cell.clear = 1
						table.insert(queue, cell)
					end
				end
			end
		end
		local qi = 1
		while qi <= #queue do
			local cell = queue[qi]
			qi += 1
			for ox = -1, 1 do
				for oz = -1, 1 do
					local n = sea.grid[gridKey(cell.ix + ox, cell.iz + oz)]
					if n and not n.clear then
						n.clear = cell.clear + 1
						table.insert(queue, n)
					end
				end
			end
		end
		local best = 0
		for _, cell in pairs(sea.grid) do
			cell.clear = cell.clear or 99
			best = math.max(best, cell.clear)
		end
		-- (a small water: "open" is as open as it gets there)
		local need = math.min(OPEN_CLEAR, math.max(2, best - 1))
		for _, cell in pairs(sea.grid) do
			if cell.clear >= need then
				table.insert(sea.open, cell.p)
			end
		end
		if #sea.open == 0 then
			sea.open = sea.cells
		end
		table.sort(sea.open, function(a, b2)
			return a.X < b2.X or (a.X == b2.X and a.Z < b2.Z)
		end)
		sea.openClear = need
		sea.ready = true
	elseif sea then
		while not sea.ready and model.Parent do
			task.wait(0.2)
		end
	end
	local open = sea and sea.open or {}
	local openClear = sea and sea.openClear or 2

	local position = inWater and Vector3.new(start.X, math.clamp(start.Y, bottomY + BOTTOM_CLEAR, surfaceY - SURFACE_Y), start.Z) or start
	local heading = flatOf(body.CFrame.LookVector)
	local speed = CRUISE_MIN
	local roll, pitch, turnRate = 0, 0, 0

	local me = {
		model = model, pos = position, heading = heading, speed = speed, look = heading,
		slowT = rng:NextNumber(0, clips.Slow.length), fastT = 0, eatT = nil, eatW = 0, fastW = 0, idleT = 0,
		phase = "breathe", breathsLeft = rng:NextInteger(BREATHS[1], BREATHS[2]), breathAt = now + rng:NextNumber(2, 8),
		breathT = nil, diveUntil = 0, lungeAt = {}, lunge = nil, goal = nil, goalUntil = 0, pace = between({ CRUISE_MIN, CRUISE_MAX }),
		def = nil, slapsLeft = SLAPS, angerSeen = 0, swing = nil, escape = nil, trail = {},
	}

	-- ---- sounds: a few ready Sound objects on the whale (loaded at the start, reused - they play on the exact frame)
	local snd = { pool = {}, voice = { untilT = 0 }, nextMoan = now + rng:NextNumber(15, 60), angerSum = nil, angerAt = 0 }
	do
		local preload = {}
		for kind, list in pairs(WHALE_SOUNDS) do
			snd.pool[kind] = {}
			local range = WHALE_SOUND_RANGE[kind] or 150
			for _, e in ipairs(list) do
				if e.id and e.id ~= "rbxassetid://0" then
					local att = Instance.new("Attachment")
					att.Name = "Sound_" .. kind
					att.Parent = body
					local so = Instance.new("Sound")
					so.SoundId = e.id
					so.RollOffMode = Enum.RollOffMode.LinearSquare
					so.RollOffMinDistance = math.min(50, range * 0.25)
					so.RollOffMaxDistance = range
					so.Parent = att
					table.insert(snd.pool[kind], { snd = so, att = att, e = e, busyUntil = 0 })
					table.insert(preload, so)
				end
			end
		end
		task.spawn(function()
			pcall(function()
				game:GetService("ContentProvider"):PreloadAsync(preload)
			end)
		end)
	end
	function snd.play(kind, volMul, at)
		local list = snd.pool[kind]
		if not list or #list == 0 then
			return
		end
		local where = at or position
		local cam = workspace.CurrentCamera
		if cam and (cam.CFrame.Position - where).Magnitude > (WHALE_SOUND_RANGE[kind] or 150) then
			return
		end
		local prio = WHALE_VOICE[kind]
		local v = snd.voice
		-- (cutting in over its own voice: the old one is gone in 0.06 s and the new one starts right after it)
		local wait = 0
		if prio and now < v.untilT + 0.1 then
			if v.snd and prio > (WHALE_VOICE[v.kind] or 0) then
				local old, oldP = v.snd, v.p
				if oldP then
					oldP.token = (oldP.token or 0) + 1
					oldP.busyUntil = now
				end
				game:GetService("TweenService"):Create(old, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Volume = 0 }):Play()
				task.delay(0.06, function()
					if not oldP or oldP.busyUntil <= now then
						old:Stop()
					end
				end)
				wait = 0.06
			else
				return
			end
		end
		local free = {}
		for _, p in ipairs(list) do
			if now >= p.busyUntil and p.snd.IsLoaded then
				table.insert(free, p)
			end
		end
		local p = free[rng:NextInteger(1, math.max(1, #free))]
		if not p then
			return
		end
		local e, so = p.e, p.snd
		p.att.WorldPosition = where
		so.Volume = math.min(10, (e.vol or 1) * (volMul or 1) * 0.5)
		so.PlaybackSpeed = (e.rate or 1) * rng:NextNumber(0.95, 1.05)
		local length = ((e.stop or 1) - (e.start or 0)) / so.PlaybackSpeed
		p.busyUntil = now + wait + length
		p.token = (p.token or 0) + 1
		local token = p.token
		so.TimePosition = e.start or 0
		if wait > 0 then
			local volume = so.Volume
			so.Volume = 0
			task.delay(wait, function()
				if p.token == token then
					so.Volume = volume
					so.TimePosition = e.start or 0
					so:Play()
				end
			end)
		else
			so:Play()
		end
		if prio then
			v.snd, v.p, v.kind, v.untilT = so, p, kind, now + wait + length
		end
		-- (a short fade at the end of the sound - no hard cut)
		local fadeT = math.min(0.35, length * 0.3)
		task.delay(wait + length - fadeT, function()
			if p.token == token then
				game:GetService("TweenService"):Create(so, TweenInfo.new(fadeT, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = 0 }):Play()
			end
		end)
		task.delay(wait + length, function()
			if p.token == token then
				so:Stop()
			end
		end)
	end
	-- once a frame: the bellow when hit (its anger at someone goes up - looked at twice a second); a deep moan now and
	-- then while calm
	function snd.update()
		if now >= snd.angerAt then
			snd.angerAt = now + 0.5
			local sum = 0
			for k, v in pairs(model:GetAttributes()) do
				if typeof(v) == "number" and k:sub(1, 6) == "Angry_" then
					sum += v
				end
			end
			if snd.angerSum and sum > snd.angerSum + 0.5 then
				snd.play("hurt")
			end
			snd.angerSum = sum
		end
		if not me.def and now >= snd.nextMoan then
			snd.nextMoan = now + rng:NextNumber(35, 90)
			snd.play("moan")
		end
	end

	-- spots in its water
	local function farCell(from, minD, awayFrom)
		local best, bestD = nil, -1
		for _ = 1, 30 do
			local c = open[rng:NextInteger(1, math.max(1, #open))]
			if c then
				local d = flatDist(c, from)
				if awayFrom then
					d = flatDist(c, awayFrom)
				end
				if flatDist(c, from) >= minD or awayFrom then
					if not awayFrom then
						return c
					end
					if d > bestD then
						best, bestD = c, d
					end
				end
			end
		end
		return best or open[rng:NextInteger(1, math.max(1, #open))] or home
	end
	-- a place to travel to: far enough, and (if it can) somewhere ahead or to the side - not right back behind it
	local function aheadCell(from, minD, dir)
		local fallback
		for _ = 1, 40 do
			local c = open[rng:NextInteger(1, math.max(1, #open))]
			if c and flatDist(c, from) >= minD then
				fallback = fallback or c
				if flatOf(c - from):Dot(dir) > 0.15 then
					return c
				end
			end
		end
		return fallback or farCell(from, minD)
	end
	local function cellAt(p)
		if not sea then
			return nil, 0, 0
		end
		local ix = math.floor((p.X - sea.home.X) / CELL + 0.5)
		local iz = math.floor((p.Z - sea.home.Z) / CELL + 0.5)
		return sea.grid[gridKey(ix, iz)], ix, iz
	end
	local function nearestNav(p, minClear)
		local c, ix, iz = cellAt(p)
		if c and c.clear >= minClear then
			return c
		end
		if not sea then
			return nil
		end
		for r = 1, 20 do
			local best, bd = nil, math.huge
			for ox = -r, r do
				for oz = -r, r do
					if math.max(math.abs(ox), math.abs(oz)) == r then
						local n = sea.grid[gridKey(ix + ox, iz + oz)]
						if n and n.clear >= minClear then
							local d = flatDist(n.p, p)
							if d < bd then
								best, bd = n, d
							end
						end
					end
				end
			end
			if best then
				return best
			end
		end
		return nil
	end
	local function roomy(p, minClear)
		local c = nearestNav(p, minClear or 3)
		return c and Vector3.new(c.p.X, p.Y, c.p.Z) or p
	end
	-- a route (A*) round the walls: cells near the edge cost more (its body is wide)
	local function findPath(fromP, toP)
		local a = nearestNav(fromP, 2) or nearestNav(fromP, 1)
		local z = nearestNav(toP, 3) or nearestNav(toP, 1)
		if not a or not z then
			return nil
		end
		local openList, g, came, closed, fs = { a }, { [a] = 0 }, {}, {}, { [a] = flatDist(a.p, z.p) }
		local iter = 0
		while #openList > 0 and iter < 4000 do
			iter += 1
			local bi, bf = 1, fs[openList[1]]
			for i = 2, #openList do
				if fs[openList[i]] < bf then
					bi, bf = i, fs[openList[i]]
				end
			end
			local cur = table.remove(openList, bi)
			if cur == z then
				local path = {}
				while cur do
					table.insert(path, 1, cur.p)
					cur = came[cur]
				end
				return path
			end
			closed[cur] = true
			for ox = -1, 1 do
				for oz = -1, 1 do
					if ox ~= 0 or oz ~= 0 then
						local n = sea.grid[gridKey(cur.ix + ox, cur.iz + oz)]
						if n and not closed[n] then
							local step = ((ox ~= 0 and oz ~= 0) and 1.414 or 1) * CELL
							local cost = step * (n.clear <= 1 and 6 or (n.clear == 2 and 3 or (n.clear == 3 and 1.6 or 1)))
							local ng = g[cur] + cost
							if not g[n] or ng < g[n] then
								if not g[n] then
									table.insert(openList, n)
								end
								g[n], came[n], fs[n] = ng, cur, ng + flatDist(n.p, z.p)
							end
						end
					end
				end
			end
		end
		return nil
	end

	-- someone it's angry at, near its water (in it - a swimmer -, on a boat, or on the shore); the latest anger
	local function angryTarget(s)
		local best, bestD, bestV = nil, DEFEND_RANGE + 100, 0
		for _, p in ipairs(Players:GetPlayers()) do
			local ch = p.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			local v = angerOf(model, p)
			if root and hum and hum.Health > 0 and v then
				local d = flatDist(root.Position, position)
				if d < bestD then
					local ws, wb = waterAt(root.Position.X, root.Position.Z, root.Position.Y)
					local kind = "shore"
					if ws and math.abs(ws - s) < 4 then
						if swimming(ch) then
							kind = "swimmer"
						elseif onBoat(ch, ws) then
							kind = "boat"
						end
						if kind ~= "shore" and ws - wb < BOTTOM_CLEAR + SURFACE_Y + 2 then
							-- (in water too shallow for it)
							kind = "shallows"
						end
					end
					best, bestD, bestV = { player = p, character = ch, root = root, kind = kind }, d, v
				end
			end
		end
		return best, bestV
	end

	-- ---- steering: toward the goal, the turn building up and easing off, never faster than turnMax (slower when slow -
	-- it's huge); it looks far ahead (its body is long) and bends away early from walls / shallows / anything solid, to
	-- the side with more room; it keeps off other big animals and (unless slapping) off people
	local function steer(goal, turnMax, dt, maxLook, slapping)
		local want = flatOf(goal - position)
		-- (far enough ahead that the turn it can make at this speed clears what it sees)
		local look = math.min(HALF_LEN + 20 + speed * 6, math.max(HALF_LEN + 6, maxLook or math.huge))
		local function clear(dir, dist)
			for _, k in ipairs({ 0.35, 0.7, 1 }) do
				local p = position + dir * (dist * k)
				local s, b = waterAt(p.X, p.Z, position.Y)
				if not s or s - b < BOTTOM_CLEAR + SURFACE_Y + 4 then
					return false
				end
				-- (its width too)
				local side = dir:Cross(Vector3.yAxis) * 9
				for _, q in ipairs({ p + side, p - side }) do
					local s2, b2 = waterAt(q.X, q.Z, position.Y)
					if not s2 or s2 - b2 < BOTTOM_CLEAR + SURFACE_Y then
						return false
					end
				end
			end
			return not workspace:Raycast(position, dir * dist, dryParams)
		end
		if not clear(want, look) then
			local best, bestScore = nil, -math.huge
			for _, a in ipairs({ 0.3, -0.3, 0.6, -0.6, 1, -1, 1.5, -1.5, 2.1, -2.1, 2.8, -2.8 }) do
				local d = rotateFlat(want, a)
				if clear(d, look) then
					local score = -math.abs(a) + d:Dot(heading) * 0.8
					if score > bestScore then
						best, bestScore = d, score
					end
				end
			end
			if not best then
				-- (nothing clear that far: the most room close by)
				for _, a in ipairs({ 0.3, -0.3, 0.6, -0.6, 1, -1, 1.5, -1.5, 2.1, -2.1 }) do
					local d = rotateFlat(want, a)
					if clear(d, HALF_LEN + 6) then
						best = d
						break
					end
				end
			end
			want = best or want
		end
		-- (other big animals: away from one whose body is near its own)
		local h1, t1 = position + heading * HALF_LEN, position - heading * HALF_LEN
		for _, o in ipairs(bigOthers) do
			if o.model ~= model and o.body.Parent then
				local half = o.body.Size.Z * 0.45
				local oc = o.body.CFrame
				local p, q = segClosest(h1, t1, oc.Position + oc.LookVector * half, oc.Position - oc.LookVector * half)
				local rel = q - p
				local d = Vector3.new(rel.X, 0, rel.Z).Magnitude
				local reach = OTHER_GAP + 16
				if d < reach and math.abs(rel.Y) < 16 then
					local away = d > 0.1 and flatOf(-rel) or heading:Cross(Vector3.yAxis)
					want = flatOf(want + away * (reach - d) / reach * 1.6)
				end
			end
		end
		if not slapping then
			for _, rp in ipairs(playerRoots(position, HALF_LEN + PLAYER_SPACE + 8)) do
				local ab = t1 - h1
				local k = math.clamp((rp - h1):Dot(ab) / ab:Dot(ab), 0, 1)
				local rel = rp - (h1 + ab * k)
				local d = Vector3.new(rel.X, 0, rel.Z).Magnitude
				if d < PLAYER_SPACE and math.abs(rel.Y) < BACK_UP + PLAYER_GAP then
					want = flatOf(want - flatOf(rel) * (PLAYER_SPACE - d) / PLAYER_SPACE * 2)
				end
			end
		end
		me.want = want
		local angle = signedAngle(heading, want)
		-- (a big turn: round the side with room, and once it's started one way it keeps turning that way)
		if math.abs(angle) > 1 then
			local sgn = angle > 0 and 1 or -1
			if not me.turnSide then
				local near = HALF_LEN + 20 + speed * 3
				me.turnSide = sgn
				if not clear(rotateFlat(heading, sgn * 0.7), near) and clear(rotateFlat(heading, -sgn * 0.7), near) then
					me.turnSide = -sgn
				end
			end
			if me.turnSide ~= sgn then
				angle -= sgn * 2 * math.pi
			end
		elseif math.abs(angle) < 0.7 then
			me.turnSide = nil
		end
		me.brake = not clear(heading, HALF_LEN + 14 + speed * 3)
		if me.brake then
			turnMax = math.max(turnMax, TURN_FAST * 0.8)
		end
		local fast = turnMax > TURN_CALM + 0.01 and not me.brake
		-- (a slow whale turns slower still: the turn comes from swimming)
		local cap = turnMax * math.clamp(0.6 + speed / 12, 0.6, 1)
		local wantRate = math.clamp(angle * (fast and 1.6 or 0.8), -cap, cap)
		me.yawRate = damp(me.yawRate or 0, wantRate, fast and YAW_ACCEL_FAST or YAW_ACCEL, dt)
		turnRate = me.yawRate
		heading = rotateFlat(heading, me.yawRate * dt)
	end
	-- going somewhere: near (or in the clear), straight at it; else along a route round the walls
	local function navSteer(goal, turnMax, dt, maxLook, slapping)
		local d = flatDist(goal, position)
		if d > 40 and sea then
			if not me.pathGoal or flatDist(me.pathGoal, goal) > 24 or now > (me.pathAt or 0) then
				me.path = findPath(position, goal)
				me.pathI, me.pathGoal, me.pathAt = 1, goal, now + 5
			end
			local path = me.path
			if path and #path > 1 then
				-- (the next way point at least a body length ahead: its line stays smooth)
				while me.pathI < #path and flatDist(path[me.pathI], position) < HALF_LEN + 8 do
					me.pathI += 1
				end
				if me.pathI < #path then
					local wp = path[me.pathI]
					steer(Vector3.new(wp.X, position.Y, wp.Z), turnMax, dt, nil, slapping)
					return
				end
			end
		end
		steer(goal, turnMax, dt, maxLook, slapping)
	end
	-- how far the body there (at that heading, tipped by pch) is into the bottom, the walls or anything solid (0 = clear)
	local function bodyScore(p, dir, pch)
		local lk = dir * math.cos(pch) + Vector3.new(0, math.sin(pch), 0)
		local right = dir:Cross(Vector3.yAxis)
		local score = 0
		for _, pr in ipairs(BODY_PROBES) do
			local e = p + lk * pr[1] + right * pr[2]
			local es, eb = waterAt(e.X, e.Z, e.Y)
			if not es then
				score += 3
			else
				score += math.max(0, eb + pr[3] + 0.3 - e.Y)
			end
		end
		local hit = workspace:Raycast(p - lk * HALF_LEN, lk * (2 * HALF_LEN), dryParams)
		if hit then
			score += 2 + (HALF_LEN * 2 - (hit.Position - (p - lk * HALF_LEN)).Magnitude) * 0.2
		end
		return score
	end
	-- one step: where it gets to (kept between the bottom and the surface), or nil: no water, the bottom rising like a
	-- wall, or a step that would put any of the body further into the terrain than it is now
	local function stepTo(p, dt)
		local ns, nb = waterAt(p.X, p.Z, p.Y)
		if not ns then
			return nil
		end
		local maxY = ns - SURFACE_Y + 0.5
		local floor = nb + BOTTOM_CLEAR
		local allow = math.max(0.3, flatDist(p, position) * 0.4)
		if floor > maxY or floor - p.Y > allow then
			return nil
		end
		local q = Vector3.new(p.X, math.clamp(p.Y, floor, math.max(maxY, p.Y - 3 * dt)), p.Z)
		local dir = flatDist(p, position) > 0.01 and flatOf(p - position) or heading
		if bodyScore(q, dir, pitch) > (me.score or 0) + 0.02 then
			return nil
		end
		return q
	end

	-- ---- anger: the slap passes
	local function defend(dt, s, b, t)
		local d = me.def
		local tp = t.root.Position
		local right = heading:Cross(Vector3.yAxis)
		local rel = tp - position
		local along, lat = rel:Dot(heading), rel:Dot(right)
		local dist = flatDist(tp, position)
		d.t += dt
		local tSpeed, depth, rollTo = PASS_SPEED, s - SURFACE_Y - 1, 0
		local reachable = t.kind == "swimmer" or t.kind == "boat"
		if d.phase == "pass" and (not reachable or me.slapsLeft <= 0) then
			d.phase, d.t, d.fleeFor = "away", 0, 0
		end
		if d.phase == "pass" then
			-- (beside them: they go down its side, PASS_OFF studs off - the side they're on already)
			if math.abs(lat) > 4 then
				d.side = lat >= 0 and 1 or -1
			end
			d.side = d.side or 1
			-- (where they'll be when it gets there: they're moving)
			local tv = t.root.AssemblyLinearVelocity
			local lead = math.clamp(dist / PASS_SPEED, 0, 3) * 0.8
			local tpL = tp + Vector3.new(tv.X, 0, tv.Z) * lead
			local passPoint
			if along > -HALF_LEN * 0.1 then
				-- (still ahead of its middle: aim beside them)
				passPoint = tpL - right * d.side * PASS_OFF + heading * 10
			else
				passPoint = position + heading * 40 + right * (lat - d.side * PASS_OFF) * 0.5
			end
			if dist < HALF_LEN + 25 then
				d.near = true
			end
			if dist > HALF_LEN * 2.5 then
				navSteer(roomy(tpL, 2), TURN_FAST, dt, nil, true)
			else
				steer(passPoint, TURN_FAST, dt, dist + 10, true)
			end
			-- (level with them: its middle a little under them - the flukes sweep where they are)
			depth = math.clamp(tp.Y - 2, b + BOTTOM_CLEAR, s - SURFACE_Y)
			tSpeed = dist < HALF_LEN * 1.5 and PASS_SPEED or PASS_SPEED + 3
			rollTo = d.side * 0.25
			-- (the swing: when they come level with its back half - sideways; right behind the flukes - up and down on them)
			if not me.swing and along < -HALF_LEN * 0.15 and along > -HALF_LEN - 12 then
				if math.abs(lat) < 28 and math.abs(lat) > 7 then
					me.swing = { t = 0, kind = "side", side = lat >= 0 and 1 or -1, hit = false }
					d.phase, d.t = "swing", 0
				elseif math.abs(lat) <= 7 and along < -HALF_LEN * 0.7 then
					me.swing = { t = 0, kind = "down", side = 1, hit = false }
					d.phase, d.t = "swing", 0
				end
			end
			-- (gone past, or a pass taking too long: round again)
			if d.t > 30 or (d.near and along < -HALF_LEN - 25 and not me.swing) then
				d.phase, d.t, d.fleeFor = "away", 0, rng:NextNumber(3, 5)
			end
		elseif d.phase == "swing" then
			-- (swinging: it slows a little, holds its line)
			steer(position + heading * 60, TURN_CALM, dt, nil, true)
			tSpeed = PASS_SPEED * 0.7
			depth = math.clamp(tp.Y - 2, b + BOTTOM_CLEAR, s - SURFACE_Y)
			rollTo = me.swing and me.swing.side * 0.3 or 0
			if not me.swing then
				d.phase, d.t, d.fleeFor = "away", 0, between(FLEE_TIME)
				d.awayGoal = nil
			end
		else
			-- "away": off fast, diving, away from them - then (still angry, slaps left, they're near) round again
			if not d.awayGoal or flatDist(d.awayGoal, position) < 40 then
				for _ = 1, 30 do
					local c = open[rng:NextInteger(1, math.max(1, #open))]
					local dd = c and flatDist(c, tp)
					if dd and dd > 90 and dd < 160 and flatOf(c - position):Dot(flatOf(position - tp)) > -0.3 then
						d.awayGoal = c
						break
					end
				end
				d.awayGoal = d.awayGoal or farCell(position, 0, tp)
			end
			navSteer(d.awayGoal, TURN_FAST, dt)
			local fleeing = d.t < (d.fleeFor or 0)
			tSpeed = fleeing and FLEE_SPEED or CRUISE_MAX
			depth = b + BOTTOM_CLEAR + 2
			if not fleeing and reachable and me.slapsLeft > 0 and dist < DEFEND_RANGE then
				d.phase, d.t, d.side, d.near = "pass", 0, nil, false
			end
			if not fleeing and dist > KEEP_AWAY then
				depth = s - SHALLOW_Y
				tSpeed = CRUISE_MIN
			end
		end
		return tSpeed, depth, rollTo
	end

	-- ---- calm life: the breathing series and dives, lunges at depth, travelling round its water; at night logging
	local function live(dt, s, b)
		local tSpeed, depth, rollTo = me.pace, s - SHALLOW_Y, 0
		-- (a new place to go)
		if not me.goal or now > me.goalUntil or flatDist(me.goal, position) < 70 then
			me.goal = aheadCell(position, 110, heading)
			me.goalUntil = now + between(GOAL_TIME)
			me.pace = between({ CRUISE_MIN, CRUISE_MAX })
		end
		local goal = me.goal
		if me.escape then
			goal = me.escape.goal
			if now > me.escape.untilT or flatDist(goal, position) < 20 then
				me.escape = nil
			end
		end
		-- (keeping away from someone it was angry at a little while ago)
		if me.avoid and now < me.avoid.untilT and me.avoid.root.Parent and flatDist(me.avoid.root.Position, position) < KEEP_AWAY then
			if not me.avoid.goal or flatDist(me.avoid.goal, position) < 40 then
				me.avoid.goal = farCell(position, 0, me.avoid.root.Position)
			end
			goal = me.avoid.goal
		end
		navSteer(goal, TURN_CALM, dt)
		if night() then
			-- (logging: at the surface, barely moving, breathing every half a minute or so)
			tSpeed = REST_SPEED
			depth = s - SURFACE_Y - 0.5
			me.phase = "breathe"
			if not me.breathT and now >= me.breathAt then
				me.breathT = 0
				me.breathAt = now + between(NIGHT_BREATH)
			end
			return tSpeed, depth, rollTo
		end
		if me.phase == "breathe" then
			depth = s - SHALLOW_Y
			-- (time to breathe: up to the surface; the breath itself once the blowhole's there)
			if not me.breathT and now >= me.breathAt then
				depth = s - SURFACE_Y
				if position.Y >= s - SURFACE_Y - 1.2 then
					me.breathT = 0
				end
			end
			if me.breathT then
				depth = s - SURFACE_Y
				tSpeed = me.pace * 0.8
			end
			if me.breathsLeft <= 0 and not me.breathT then
				-- (the last breath: down on a long dive, lunging now and then at depth)
				me.phase = "dive"
				me.diveUntil = now + between(DIVE_TIME)
				me.lungeAt = {}
				local n = rng:NextInteger(LUNGES[1], LUNGES[2])
				for i = 1, n do
					table.insert(me.lungeAt, now + 18 + (me.diveUntil - now - 30) * i / (n + 1))
				end
			end
		elseif me.phase == "dive" then
			depth = b + BOTTOM_CLEAR + 3
			tSpeed = DIVE_SPEED
			if me.lungeAt[1] and now >= me.lungeAt[1] and not me.lunge then
				table.remove(me.lungeAt, 1)
				me.lunge = { t = 0 }
				snd.play("lunge")
			end
			if me.lunge then
				-- (a lunge: a burst of speed, rising a little, mouth wide open; then a slow coast while it filters)
				local lg = me.lunge
				lg.t += dt
				if lg.t < 3.5 then
					tSpeed = LUNGE_SPEED
					depth = b + BOTTOM_CLEAR + 9
					if lg.t > 2.2 and not me.eatT then
						me.eatT = 0
					end
				elseif lg.t < 11 then
					tSpeed = COAST_SPEED
					depth = b + BOTTOM_CLEAR + 7
				else
					me.lunge = nil
				end
			end
			if now >= me.diveUntil and not me.lunge then
				me.phase = "breathe"
				me.breathsLeft = rng:NextInteger(BREATHS[1], BREATHS[2])
				me.breathAt = now
			end
		end
		return tSpeed, depth, rollTo
	end

	-- the blow (mist) and the splash, made once
	local blowAtt, blowEmit = puff(body, "blow")
	local splashAtt, splashEmit = puff(body, "splash")

	local function update(dt)
		refreshIgnore()
		if not inWater then
			-- (out of the water: it lies there; now and then a slow sweep of the tail)
			me.idleT += dt * 0.12
			for _, bn in ipairs(boneList) do
				local cf = sample(clips.Slow, me.idleT, bn.Name)
				bn.Transform = tailSet[bn.Name] and CFrame.identity:Lerp(cf, 0.3) or cf
			end
			return
		end
		local s, b = waterAt(position.X, position.Z, position.Y)
		if not s then
			s, b = surfaceY, bottomY
			me.goal = home
		end
		local wasPos, wasHeading, wasPitch = position, heading, pitch
		me.score = bodyScore(position, heading, pitch)
		if me.score <= 0.05 and not me.retrace then
			local last = me.trail[#me.trail]
			if not last or (last.p - position).Magnitude > 0.6 then
				table.insert(me.trail, { p = position, h = heading, pc = pitch })
				if #me.trail > 80 then
					table.remove(me.trail, 1)
				end
			end
		end

		-- angry at someone? (a new hit - the anger renewed - gives it more slaps)
		local t, v = angryTarget(s)
		if t then
			if v > me.angerSeen + 1 then
				if me.angerSeen > 0 then
					me.slapsLeft = math.min(me.slapsLeft + 2, SLAPS + 2)
				end
				me.angerSeen = v
			end
			if not me.def or me.def.player ~= t.player then
				me.def = { player = t.player, phase = "pass", t = 0 }
				me.lunge, me.eatT = nil, nil
			end
		elseif me.def then
			-- (calm again: it keeps away from them a while)
			local p = me.def.player
			local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if root then
				me.avoid = { root = root, untilT = now + 40 }
			end
			me.def, me.swing = nil, nil
			me.slapsLeft, me.angerSeen = SLAPS, 0
			me.phase, me.breathsLeft, me.breathAt = "breathe", rng:NextInteger(BREATHS[1], BREATHS[2]), now + 4
		end

		local tSpeed, depth, rollTo
		if me.def and t then
			tSpeed, depth, rollTo = defend(dt, s, b, t)
		else
			tSpeed, depth, rollTo = live(dt, s, b)
		end
		local angry = me.def ~= nil

		-- ---- moving
		if me.retrace then
			local rt = me.retrace
			local goalPose = me.trail[#me.trail]
			if not goalPose or rt.left <= 0 then
				me.retrace = nil
				me.trail = {}
				me.blockT, me.stuckT = 0, 0
				-- (open water back the way it came - not past the wall it was facing)
				local back = position - heading * 45
				local c = nearestNav(back, openClear) or nearestNav(back, 2) or nearestNav(position, 2)
				if c then
					me.escape = { untilT = now + 12, goal = Vector3.new(c.p.X, position.Y, c.p.Z) }
					me.goal = nil
				end
			else
				local step = 3 * dt
				local to = goalPose.p - position
				if to.Magnitude <= step then
					position = goalPose.p
					rt.left -= to.Magnitude
					table.remove(me.trail)
				else
					position += to.Unit * step
					rt.left -= step
				end
				heading = rotateFlat(heading, math.clamp(signedAngle(heading, goalPose.h), -0.3 * dt, 0.3 * dt))
				pitch = ease(pitch, goalPose.pc, 2, PITCH_RATE, dt)
				roll = ease(roll, 0, 2, ROLL_RATE, dt)
				speed = damp(speed, 1, 2, dt)
				me.yawRate, turnRate = 0, 0
			end
		else
			-- (speeding up / slowing down takes a while - its mass)
			if me.brake then
				-- (a wall close ahead: it brakes with its flippers while it turns)
				tSpeed = math.min(tSpeed, 3.5)
			end
			local accel = tSpeed > speed and ((angry or me.lunge) and 0.9 or 0.35) or (me.brake and 0.9 or 0.4)
			speed = math.max(0.4, damp(speed, tSpeed, accel, dt))
			-- the depth it wants, reached by tipping its nose up / down and swimming there (it goes where it points), plus a
			-- slow drift up / down when it's nearly still
			local y = math.clamp(depth, math.min(b + BOTTOM_CLEAR, s - SURFACE_Y), s - SURFACE_Y)
			local dy = y - position.Y
			local pGoal = math.clamp(math.atan2(dy, 30), -PITCH_MAX, PITCH_MAX)
			if me.breathT then
				-- (the breath: head up a touch as it blows, then the long back rolling over - head going down first)
				local k = me.breathT / BREATH_TIME
				pGoal = k < 0.25 and 0.04 or (k < 0.85 and -0.045 or -0.07)
			end
			-- (head and tail kept off the bottom: the steeper it is, the more room it needs)
			local lim = math.clamp((position.Y - (b + 3)) / HALF_LEN, 0, 1)
			pGoal = math.clamp(pGoal, -math.asin(lim) * 0.8, math.asin(lim) * 0.8)
			pitch = ease(pitch, pGoal, 1.2, angry and PITCH_RATE_FAST or PITCH_RATE, dt)
			local vy = speed * math.sin(pitch) + math.clamp(dy * 0.25, -0.7, 0.7)
			if me.breathT and me.breathT / BREATH_TIME > 0.85 then
				-- (slipping under after the breath)
				vy = math.min(vy, -0.6)
			end
			local rise = Vector3.new(0, vy * dt, 0)
			local moved = stepTo(position + heading * math.cos(pitch) * speed * dt + rise, dt)
			if not moved then
				local side = turnRate >= 0 and 1 or -1
				for _, a in ipairs({ 0.3 * side, -0.3 * side, 0.7 * side, -0.7 * side }) do
					moved = stepTo(position + rotateFlat(heading, a) * speed * dt * 0.5 + rise, dt)
					if moved then
						heading = rotateFlat(heading, math.clamp(a, -0.3 * dt, 0.3 * dt))
						break
					end
				end
				if not moved then
					heading = rotateFlat(heading, 0.25 * dt * side)
					local ws, wb = waterAt(position.X, position.Z, position.Y)
					if ws and wb + BOTTOM_CLEAR > position.Y then
						moved = position + Vector3.new(0, math.min(3 * dt, wb + BOTTOM_CLEAR - position.Y), 0)
					end
				end
			end
			if moved then
				position = moved
			end
			local bankRoll = math.clamp(turnRate * BANK, -BANK_MAX, BANK_MAX)
			roll = ease(roll, rollTo ~= 0 and rollTo or bankRoll, 1.2, angry and ROLL_RATE_FAST or ROLL_RATE, dt)
		end

		-- other big bodies: never inside each other (pushed off, kept in the water)
		local lk = heading * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)
		for _, o in ipairs(bigOthers) do
			if o.model ~= model and o.body.Parent then
				local half = o.body.Size.Z * 0.45
				local oc = o.body.CFrame
				local p, q = segClosest(position + lk * HALF_LEN, position - lk * HALF_LEN, oc.Position + oc.LookVector * half, oc.Position - oc.LookVector * half)
				local dv = p - q
				local dist = dv.Magnitude
				local need = OTHER_GAP + o.body.Size.Y * 0.3
				if dist < need then
					local dir = dist > 0.05 and dv / dist or heading:Cross(Vector3.yAxis)
					local np = position + dir * (need - dist) * math.min(1, dt * 3) * 0.5
					local ws, wb = waterAt(np.X, np.Z, np.Y)
					if ws and np.Y >= wb + BOTTOM_CLEAR - 0.5 and np.Y <= ws - SURFACE_Y + 0.5 then
						position = np
					end
				end
			end
		end
		-- people (2026-11-21, user: "I can push it while it's swimming"): a swimmer can't shove a whale - its body stays on
		-- its course (it still steers off from them, above). Someone it swims into is pushed aside instead: the local
		-- player's own character (each client moves its own), out of the body - thickest in the middle, tapering to the
		-- snout and the tail stock
		do
			local char = localPlayer and localPlayer.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root then
				local h1, t1 = position + lk * HALF_LEN, position - lk * HALF_LEN
				local rp = root.Position
				local ab = t1 - h1
				local k = math.clamp((rp - h1):Dot(ab) / ab:Dot(ab), 0, 1)
				local dv = rp - (h1 + ab * k)
				local dist = dv.Magnitude
				local skin = BELLY * (1 - 0.65 * math.abs(2 * k - 1) ^ 2) + 2.2
				if dist < skin then
					local dir = dist > 0.05 and dv / dist or Vector3.yAxis
					root.CFrame += dir * (skin - dist)
					local v = root.AssemblyLinearVelocity
					local along = v:Dot(dir)
					if along < 6 then
						root.AssemblyLinearVelocity = v + dir * (6 - along)
					end
				end
			end
		end

		-- a turn, a tip or a push that would put part of it into the terrain doesn't happen
		if not me.retrace and bodyScore(position, heading, pitch) > me.score + ((me.blockT or 0) > 2 and 0.15 or 0.02) then
			if bodyScore(position, wasHeading, wasPitch) <= me.score + 0.02 then
				heading, pitch = wasHeading, wasPitch
				me.yawRate, turnRate = 0, 0
			else
				position, heading, pitch = wasPos, wasHeading, wasPitch
				me.yawRate, turnRate = 0, 0
			end
		end
		if not me.retrace then
			-- (touching the terrain: it eases off it whichever way frees it most)
			local now0 = bodyScore(position, heading, pitch)
			if now0 > 0.05 then
				local right = heading:Cross(Vector3.yAxis)
				local best, bestScore = nil, now0 - 0.01
				for _, c in ipairs({
					{ position - heading * 0.4, heading, pitch },
					{ position, heading, pitch * 0.8 },
					{ position + right * 0.3, heading, pitch },
					{ position - right * 0.3, heading, pitch },
					{ position + Vector3.new(0, 0.3, 0), heading, pitch },
					{ position + Vector3.new(0, -0.3, 0), heading, pitch },
					{ position, rotateFlat(heading, 0.03), pitch },
					{ position, rotateFlat(heading, -0.03), pitch },
				}) do
					local sc = bodyScore(c[1], c[2], c[3])
					if sc < bestScore then
						best, bestScore = c, sc
					end
				end
				if best then
					position, heading, pitch = best[1], best[2], best[3]
				end
			end
			-- (wedged: it backs out along where it came, then heads for open water)
			if (position - wasPos).Magnitude < 0.03 and speed > 1.5 then
				me.stuckT = (me.stuckT or 0) + dt
			else
				me.stuckT = 0
			end
			me.blockT = math.max(0, (me.blockT or 0) + (me.stuckT > 0.4 and dt or -dt * 0.4))
			if me.blockT > 1.2 and not me.retrace and #me.trail > 2 then
				me.retrace = { left = 25 }
				me.pathAt = 0
			end
			if me.stuckT > 0.8 and not me.retrace then
				me.pathAt = 0
				local want = me.want or -heading
				local side = signedAngle(heading, want) >= 0 and 1 or -1
				local limit = bodyScore(position, heading, pitch) + 0.02
				for _, c in ipairs({
					{ position - heading * 2 * dt, rotateFlat(heading, side * 0.25 * dt), pitch * 0.9 },
					{ position - heading * 2 * dt, heading, pitch * 0.9 },
					{ position, rotateFlat(heading, side * 0.25 * dt), pitch * 0.9 },
					{ position + Vector3.new(0, -1.5 * dt, 0), heading, pitch * 0.9 },
				}) do
					local ws = waterAt(c[1].X, c[1].Z, c[1].Y)
					if ws and c[1].Y <= math.max(ws - SURFACE_Y + 0.5, position.Y) and bodyScore(c[1], c[2], c[3]) <= limit then
						position, heading, pitch = c[1], c[2], c[3]
						break
					end
				end
			end
		end

		-- the body
		position += Space.step(model, position, heading, dt) -- (not inside another one - 2026-11-29: they swam through each other)
		local look = (heading * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)).Unit
		body.CFrame = CFrame.lookAt(position, position + look) * CFrame.Angles(0, 0, roll)
		me.pos, me.heading, me.speed, me.look = position, heading, speed, look

		-- the breath: the blow as the blowhole comes out
		if me.breathT then
			local was = me.breathT
			me.breathT += dt
			if was < 1.2 and me.breathT >= 1.2 and blowBone then
				local bp = blowBone.TransformedWorldCFrame.Position
				if bp.Y > s - 2.5 then
					blowAtt.WorldCFrame = CFrame.new(blowAtt.WorldPosition)
					blowEmit:Emit(45)
					snd.play("blow", 1, bp)
				end
			end
			if me.breathT >= BREATH_TIME then
				me.breathT = nil
				if me.phase == "breathe" and not night() then
					me.breathsLeft -= 1
					me.breathAt = now + between(BREATH_GAP)
				end
			end
		end

		-- ---- the bones: the slow tail beat (pace and size with the speed), the fast one blended in when it's fast, the
		-- lunge's open mouth, the back bent into a turn, the tail's slap
		local slowRate = math.min(SLOW_RATE_MAX, SLOW_RATE_BASE + speed * SLOW_RATE_PER_SPEED)
		local stroke = math.clamp(STROKE_MIN + (1 - STROKE_MIN) * speed / STROKE_FULL_SPEED, STROKE_MIN, 1)
		if position.Y > s - SURFACE_Y - 3 then
			stroke *= STROKE_SURFACE
		end
		me.stroke = damp(me.stroke or stroke, stroke, 1.5, dt)
		me.slowT += dt * slowRate
		local fastGoal = math.clamp((speed - FAST_FROM) / (FAST_FULL - FAST_FROM), 0, 1)
		me.fastW = damp(me.fastW, fastGoal, 1.5, dt)
		me.fastT += dt * (FAST_RATE_MIN + (FAST_RATE_MAX - FAST_RATE_MIN) * me.fastW)
		if me.eatT then
			me.eatT += dt
			if me.eatT >= clips.Eat.length then
				me.eatT = nil
			end
		end
		me.eatW = damp(me.eatW, me.eatT and 1 or 0, 2, dt)
		local swingW = me.swing and 1 or 0
		me.swingW = damp(me.swingW or 0, swingW, 6, dt)
		for _, bn in ipairs(boneList) do
			local cfB = sample(clips.Slow, me.slowT, bn.Name)
			if tailSet[bn.Name] then
				cfB = CFrame.identity:Lerp(cfB, me.stroke)
			end
			if me.fastW > 0.01 then
				cfB = cfB:Lerp(sample(clips.Fast, me.fastT, bn.Name), me.fastW * 0.8)
			end
			if me.eatW > 0.01 then
				cfB = cfB:Lerp(sample(clips.Eat, me.eatT or clips.Eat.length, bn.Name), me.eatW)
			end
			if me.swingW > 0.01 and tailSet[bn.Name] then
				-- (the tail swing takes over the tail's own beat)
				cfB = cfB:Lerp(CFrame.identity, me.swingW * 0.85)
			end
			if bn == rootBone then
				cfB = cfB.Rotation
			end
			bn.Transform = cfB
		end
		-- the tail swing: wound up away from them, then swept hard across at them (sideways), or lifted and brought down
		-- on them; then back
		local sideA, liftA = 0, 0
		local sw = me.swing
		if sw then
			sw.t += dt
			local k = sw.t
			if sw.kind == "side" then
				if k < 0.55 then
					sideA = -0.35 * smooth(k / 0.55)
				elseif k < 0.95 then
					sideA = -0.35 + 1.35 * smooth((k - 0.55) / 0.4)
				else
					sideA = 1.0 * (1 - smooth((k - 0.95) / 0.9))
				end
				sideA *= sw.side
			else
				if k < 0.7 then
					liftA = 0.75 * smooth(k / 0.7)
				elseif k < 1.0 then
					liftA = 0.75 - 1.2 * smooth((k - 0.7) / 0.3)
				else
					liftA = -0.45 * (1 - smooth((k - 1.0) / 0.9))
				end
			end
		end
		-- (at the surface the tail stock arches down a little: the flukes stay in the water - they don't come up on a breath)
		if not sw then
			liftA -= 0.22 * math.clamp((position.Y - (s - SURFACE_Y - 4)) / 4, 0, 1)
		end
		for _, sb in ipairs(back) do
			local cfB = sb.bone.Transform
			if liftA ~= 0 then
				cfB = CFrame.fromAxisAngle(sb.lift, -liftA * (0.5 + 0.5 * sb.share) * 0.2) * cfB
			end
			-- (the swing spread evenly down the back - one smooth curve, no kink at the tail stock)
			local bend = turnRate * BEND * sb.share * 0.12 + sideA * (0.6 + 0.4 * sb.share) * 0.19
			sb.bone.Transform = CFrame.fromAxisAngle(sb.side, bend) * cfB
		end
		if sw then
			-- (the hit: the flukes or the tail stock reaching them during the sweep)
			local t0 = sw.kind == "side" and 0.6 or 0.75
			local t1 = sw.kind == "side" and 1.15 or 1.15
			if not sw.hit and sw.t >= t0 and sw.t <= t1 and me.def and t then
				local tp = t.root.Position
				for _, bn in ipairs(tailHit) do
					if (bn.TransformedWorldCFrame.Position - tp).Magnitude < TAIL_REACH then
						sw.hit = true
						snd.play("strike", 1.6, tp)
						me.slapsLeft -= 1
						if t.player then -- (UPDATE 140: any player - sendStrike relays another's, AnimalSync)
							sendStrike(model, "slap", t.player)
						end
						break
					end
				end
			end
			-- (the splash where the flukes cut the surface)
			if not sw.splashed and sw.t >= (sw.kind == "side" and 0.8 or 0.95) and flukeTip then
				sw.splashed = true
				local fp = flukeTip.TransformedWorldCFrame.Position
				if math.abs(fp.Y - s) < 6 then
					splashAtt.WorldCFrame = CFrame.new(fp.X, s, fp.Z)
					splashEmit:Emit(40)
					snd.play("slap", 1, Vector3.new(fp.X, s, fp.Z))
				end
			end
			if sw.t >= 1.9 then
				if not sw.hit then
					-- (a miss still costs a slap - it doesn't keep at it forever)
					me.slapsLeft -= 0.5
				end
				me.swing = nil
			end
		end

		snd.update()
		-- the flukes coming up out of the water (spray thrown up, water streaming off them while they're up) and going
		-- back in (a splash - bigger the faster they come down)
		if flukeTip then
			local fp = flukeTip.TransformedWorldCFrame.Position
			local up = fp.Y > s + 0.3
			local under = fp.Y < s - 0.3
			local fv = me.flukeY and (fp.Y - me.flukeY) / math.max(dt, 1e-3) or 0
			me.flukeY = fp.Y
			local at = Vector3.new(fp.X, s, fp.Z)
			if up and me.flukeUnder then
				me.flukeUnder = false
				local k = math.clamp(math.abs(fv) / 10, 0.5, 1.6)
				HFX.emit("jet", at + Vector3.new(0, 0.4, 0), 25 + 40 * k, 1.3, 9 + 5 * k, 16 + 10 * k)
				HFX.emit("drop", at + Vector3.new(0, 0.4, 0), 30 + 40 * k, 1.3, 6 + 3 * k, 12 + 8 * k)
				HFX.emit("sheet", at + Vector3.new(0, 0.3, 0), 8 + 10 * k, 1 + 0.4 * k, 6 + 3 * k, 10 + 6 * k)
				HFX.emit("foam", Vector3.new(at.X, s + 0.08, at.Z), 3, 1.2 + 0.4 * k)
				HFX.emit("ring", Vector3.new(at.X, s + 0.06, at.Z), 1, 2 + 0.6 * k)
				HFX.emit("mist", at + Vector3.new(0, 1, 0), 3, 1.2, 2, 5)
				snd.play("splash", 0.35 + 0.25 * k, at)
			elseif under and me.flukeUnder == false then
				me.flukeUnder = true
				local k = math.clamp(math.abs(fv) / 9, 0.6, 2)
				HFX.emit("foam", Vector3.new(at.X, s + 0.08, at.Z), 3 + 3 * k, 1 + 0.6 * k)
				HFX.emit("ring", Vector3.new(at.X, s + 0.06, at.Z), 1, 1.6 + 0.9 * k)
				HFX.emit("sheet", at + Vector3.new(0, 0.3, 0), 14 + 30 * k, 1 + 0.5 * k, 9 + 6 * k, 14 + 12 * k)
				HFX.emit("jet", at + Vector3.new(0, 0.4, 0), 35 + 90 * k, 1.2 + 0.3 * k, 13 + 7 * k, 22 + 16 * k)
				HFX.emit("drop", at + Vector3.new(0, 0.4, 0), 30 + 70 * k, 1.4, 7 + 3 * k, 16 + 13 * k)
				HFX.emit("mist", at + Vector3.new(0, 1.1, 0), 3 + 5 * k, 1.2 + 0.4 * k, 2, 6)
				snd.play("splash", 0.5 + 0.35 * k, at)
			elseif me.flukeUnder == nil then
				me.flukeUnder = not up
			end
			-- (while they're up: water running off the flukes)
			if up and now >= (me.flukeDrip or 0) then
				me.flukeDrip = now + 0.05
				local tb = flukeTip.TransformedWorldCFrame
				HFX.emit("drip", tb.Position + tb.RightVector * (math.random() - 0.5) * 8, 4, 2.2)
			end
		end
		local doing = (me.def and ("angry:" .. me.def.phase .. (t and (":" .. t.kind) or "")) or (night() and "night:logging" or me.phase)) .. (me.breathT and "/blow" or "") .. (me.lunge and "/lunge" or "") .. (me.swing and ("/slap-" .. me.swing.kind) or "") .. (me.retrace and "/backing-out" or "")
		if me.doing ~= doing then
			me.doing = doing
			model:SetAttribute("Doing", doing)
		end
	end

	local function stop()
		for _, bn in ipairs(boneList) do
			if bn.Parent then
				bn.Transform = CFrame.identity
			end
		end
		if blowAtt then
			blowAtt:Destroy()
		end
		if splashAtt then
			splashAtt:Destroy()
		end
	end
	return update, body, stop
end

-- ============================================================================================
-- every whale from one loop
-- ============================================================================================
local running = {}
local function tryStart(m)
	if running[m] or not m:IsA("Model") then
		return
	end
	-- (its own start: put back while still starting, the newer start owns it - two ran for one animal, 2026-11-29)
	local token = { starting = true }
	running[m] = token
	task.spawn(function()
		local ok, update, root, stop = pcall(startWhale, m)
		if not ok then
			warn("WhaleBrain: " .. m:GetFullName() .. ": " .. tostring(update))
		end
		if ok and update and m.Parent and running[m] == token then
			running[m] = { update = update, root = root, stop = stop, acc = 0, stagger = rng:NextInteger(0, 3) }
		else
			if ok and stop then
				stop()
			end
			if running[m] == token then
				running[m] = nil
			end
		end
	end)
end
local function stopWhale(m)
	local c = running[m]
	running[m] = nil
	if c and c.stop then
		c.stop()
	end
end
for _, m in ipairs(CollectionService:GetTagged("Whale")) do
	tryStart(m)
end
CollectionService:GetInstanceAddedSignal("Whale"):Connect(tryStart)
CollectionService:GetInstanceRemovedSignal("Whale"):Connect(stopWhale)
-- (UPDATE 140: this screen takes the whales over - each starts again from where it is now, AnimalSync)
AnimalSync.onGain("Whale", function()
	for m in pairs(running) do
		stopWhale(m)
		AnimalSync.cleanLocal(m)
	end
	for _, m in ipairs(CollectionService:GetTagged("Whale")) do
		tryStart(m)
	end
end)

-- (a whale whose body streamed out stops; when it streams back in - or comes in late - it starts again)
local rescanAt = 2
local frame = 0
RunService.PreRender:Connect(function(dt)
	frame += 1
	now += math.min(dt, 0.35)
	rescanAt -= dt
	if rescanAt <= 0 then
		rescanAt = 2
		for _, m in ipairs(CollectionService:GetTagged("Whale")) do
			if not running[m] and m:FindFirstChildWhichIsA("MeshPart") then
				tryStart(m)
			end
		end
	end
	local camera = workspace.CurrentCamera
	local camPos = camera and camera.CFrame.Position or Vector3.zero
	-- (UPDATE 140: only on the screen that runs this species - AnimalSync; the LOD by the nearest player too, not just
	-- this camera: it runs them for everyone)
	local syncOwned = AnimalSync.owns("Whale")
	for m, c in pairs(running) do
		if c.update then
			if not m.Parent or not c.root.Parent then
				stopWhale(m)
			elseif syncOwned then
				local d = AnimalSync.near(c.root.Position, camPos)
				local every = d < LOD_NEAR and 1 or (d < LOD_MID and 2 or (d < LOD_FAR and 4 or 0))
				c.acc += dt
				if every == 0 then
					c.acc = 0
				elseif (frame + c.stagger) % every == 0 then
					local ok, err = pcall(c.update, math.min(c.acc, 0.35))
					c.acc = 0
					if not ok then
						warn("WhaleBrain: " .. m:GetFullName() .. ": " .. tostring(err))
						stopWhale(m)
					end
				end
			else
				-- (UPDATE 140: another screen runs it - AnimalSync shows it here. This screen's player is still pushed out of
				-- its body, as shown - the same push as in its update)
				local char = localPlayer and localPlayer.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if root and (root.Position - c.root.Position).Magnitude < HALF_LEN + BELLY + 4 then
					local position, lk = c.root.Position, c.root.CFrame.LookVector
					local h1, t1 = position + lk * HALF_LEN, position - lk * HALF_LEN
					local rp = root.Position
					local ab = t1 - h1
					local k = math.clamp((rp - h1):Dot(ab) / ab:Dot(ab), 0, 1)
					local dv = rp - (h1 + ab * k)
					local dist = dv.Magnitude
					local skin = BELLY * (1 - 0.65 * math.abs(2 * k - 1) ^ 2) + 2.2
					if dist < skin then
						local dir = dist > 0.05 and dv / dist or Vector3.yAxis
						root.CFrame += dir * (skin - dist)
						local v = root.AssemblyLinearVelocity
						local along = v:Dot(dir)
						if along < 6 then
							root.AssemblyLinearVelocity = v + dir * (6 - along)
						end
					end
				end
			end
		end
	end
end)