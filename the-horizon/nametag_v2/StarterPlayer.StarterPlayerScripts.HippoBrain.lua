-- HippoBrain: ONE client script that runs every hippo in the game (CollectionService tag "Hippo").
-- Put it in StarterPlayer > StarterPlayerScripts as a LocalScript. Each hippo model (SKM_Hippo_Animations) needs its
-- HippoClips folder (baked clips); the server side is HippoServer (damage, ragdoll, the Hit event for weapons).
--
-- How the hippos behave (from hippo research and videos):
--  * the day in the water: they lie in the shallows by the bank with just the eyes, ears and nostrils (and a bit of
--    the back) out, side by side when there are more of them. Now and then one sinks under and walks slowly along the
--    bottom (they can't swim - they walk / bounce along the bottom), comes up again to breathe after a minute or so
--    (head up, a blow, the ears flick the water off), and now and then one "yawns" - rises up, head high, mouth wide
--    open, tusks showing (the threat display). At the cooler times of day (morning, late afternoon) some haul out
--    and lie flat on their bellies on the bank right by the water; once in a while one grazes the grass by the bank.
--  * dusk (18:30): they walk out of the water and spend the night grazing - head down, the muzzle on the grass,
--    cropping, a slow step every few seconds - further from the water, now and then dozing on their feet with the
--    head sagging to the ground. Dawn (5:30): back into the water.
--  * people: very dangerous. In the water it guards its spot: someone coming near (on the bank by its spot or in the
--    water) gets the yawn display, then it surges at them through the water and bites. On land, someone near makes
--    it hurry back to the water - but anyone between it and the water, or too close, gets charged (fast, head low,
--    mouth shut, then the mouth opens wide and it bites at the end), then it carries on to the water.
--  * hit it (weapons fire model.Hit on the server): it charges and bites (a few times), then goes back to the water.
--  * crouching (WalkSpeed 9 or less) makes a person much harder to notice; a sleeping / dozing hippo notices less.
-- (keeps its drawn body on the ground once it keeps still: asleep, lying, sitting, standing - AnimalGroundContact)
local GroundContact = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalGroundContact"))
-- (keeps out of every other animal's body, of any kind - AnimalSpace, 2026-11-29)
local Space = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalSpace"))
-- (shot from far away: it runs off and settles somewhere new; a leg shot: it limps - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
local RunService = game:GetService("RunService")
-- (UPDATE 140, 2026-12-06: one screen runs each species, the others show it - ReplicatedStorage.AnimalSync. What this
-- script makes on an animal is tagged (`Instance`), so a restart can clear it)
local AnimalSync = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalSync"))
local Instance = AnimalSync.instances
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local PathfindingService = game:GetService("PathfindingService")

-- speeds (studs/s): a hippo walks slowly (~4 km/h), charges at ~30 km/h for a short way; in the water it wades and
-- walks the bottom slowly, and surges at the surface when it goes for someone
local WALK_SPEED = 4
local GRAZE_STEP_SPEED = 1
local TROT_SPEED = 9
local CHARGE_SPEED = 28
local WADE_SPEED = 3
local BOTTOM_SPEED = 2.2
local SURGE_SPEED = 20
-- swimming (floating along in deep water, paddling)
local SWIM_SPEED = 4
-- resting out at sea: this far off the land
local SEA_OUT = 8
-- diving in deep water: at most this long under before it must come up for air
local MAX_UNDER = 50
-- ground covered per second by each clip at its normal rate (so the feet don't slide)
local WALK_GROUND = 4.5
local RUN_GROUND = 10.5
-- the clips' fastest rates
local WALK_MAX = 1.7
local RUN_MAX = 2.6
-- turning (radians per second): a heavy animal, but it can spin round fast when it means it
local TURN_WALK = 1.1
local TURN_RUN = 2.4
-- water it can use: it stands / walks on the bottom; deeper than MAX_DEPTH it won't go (it can't swim)
local MAX_DEPTH = 8.5
-- the soaking spot: water this deep, close to the bank
local SOAK_MIN = 4.2
local SOAK_MAX = 7.5
-- how far it looks for water from where it was put
local WATER_SEARCH = 90
-- at night it grazes up to this far from its water
local GRAZE_RANGE = 70
-- the pod: hippos within POD_RANGE are one pod; they soak side by side this far apart (centre to centre)
local POD_RANGE = 60
local SPACING = 7
-- people: noticed this far off (crouching x0.45, dozing / lying x0.6); in the water it guards WARN_RANGE around itself
-- (the yawn display, then the surge at them); on land someone closer than CHARGE_ZONE, or between it and the water
-- closer than CUT_OFF, gets charged
local NOTICE = 38
local WARN_RANGE = 24
-- after the yawn: this long to back off before it comes at them; closer than SNAP_ZONE it doesn't wait
local WARN_GRACE = 2.5
local SNAP_ZONE = 9
local SURGE_ZONE = 15
local CHARGE_ZONE = 13
local CUT_OFF = 26
local CROUCH_SPEED = 9
-- a charge gives up after CHARGE_TIME seconds or CHARGE_DIST studs; the bite lands when the mouth is this close
local CHARGE_TIME = 6
local CHARGE_DIST = 55
local BITE_REACH = 3.2
-- after a bite (or a charge that missed) it leaves that person alone for this long unless they come right up again
local CHARGE_COOL = 9
-- bites before it's had enough: guarding its spot 1, after being hit 2 (it stands over them while they're down and
-- gives them UP_GRACE seconds once they're up before it comes on again)
local BITE_BUDGET_HIT = 2
local UP_GRACE = 1.5
-- the body: its mouth and rump this far from its middle; the chest this high (walls)
local NOSE = 7.3
local RUMP = 7.2
local CHEST = 2.8

-- poses (measured on the rig): grazing (neck pitched down), dozing (head sagging), the yawn (head up, jaw wide), lying
-- flat on the belly (body down, front legs forward, hind legs back, chin on the ground), floating (head up, body
-- nose-up a little - eyes, ears and nostrils at the surface)
local GRAZE_PITCH = -0.56
local DOZE_PITCH = -0.5
local GAPE_PITCH = 0.75
local GAPE_JAW = -1.15
local LIE_DROP = 2.05
local LIE_FRONT = { 0.2, 1.0, 0 }
local LIE_HIND = { -0.4, -0.6, 0 }
local LIE_HEAD = 0.25
local FLOAT_NECK = 0.35
local FLOAT_BODY = 0.12

local rng = Random.new()
local localPlayer = Players.LocalPlayer
local NpcThreats = require(game:GetService("ReplicatedStorage"):WaitForChild("NpcThreats")) -- zombies / cavemen (2026-12-03)

local function damp(current, goal, sharpness, dt)
	return current + (goal - current) * (1 - math.exp(-sharpness * dt))
end

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function flatOf(v)
	local flat = Vector3.new(v.X, 0, v.Z)
	return flat.Magnitude > 0.001 and flat.Unit or Vector3.new(0, 0, -1)
end

local function flatDist(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function signedAngle(from, to)
	return math.atan2(from:Cross(to).Y, from:Dot(to))
end

local function turnToward(current, desired, maxAngle)
	local angle = signedAngle(current, desired)
	return CFrame.Angles(0, math.clamp(angle, -maxAngle, maxAngle), 0):VectorToWorldSpace(current)
end

local function rotateFlat(v, angle)
	return CFrame.Angles(0, angle, 0):VectorToWorldSpace(v)
end

-- hippos are out on land at night: they leave the water at dusk (18:30) and are back in by dawn (5:30)
local function landTime()
	local h = Lighting.ClockTime
	return h >= 18.5 or h < 5.5
end

-- ============================================================================================
-- shared between all hippos
-- ============================================================================================
local clipCache = {}
-- every running hippo: { model, pos, facing, state, soak, ... }
local pod = {}

-- ============================================================================================
-- SOUNDS (2026-11-20, made with ElevenLabs - files in "Sounds/Hippo"; ids are the uploaded Roblox audio,
-- "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the sound (measured),
-- vol = loudness (Roblox caps a Sound at 10: vol * 0.5 is used)
-- ============================================================================================
local HIPPO_SOUNDS = {
	honk = { { id = "rbxassetid://134521057751755", start = 0.5, stop = 3.15, vol = 2.6 }, { id = "rbxassetid://138683091767856", start = 2.95, stop = 8.8, vol = 1.3 } },
	blow = { { id = "rbxassetid://137627514606846", start = 0.19, stop = 1.06, vol = 1.1 }, { id = "rbxassetid://99927753248715", start = 0.23, stop = 0.86, vol = 0.9 } },
	bellow = { { id = "rbxassetid://88313653812297", start = 0.24, stop = 1.4, vol = 1.8 }, { id = "rbxassetid://92120972703240", start = 0.38, stop = 0.97, vol = 1.1 } },
	charge = { { id = "rbxassetid://106868270612616", start = 0.06, stop = 1.23, vol = 1.3 }, { id = "rbxassetid://136956178215361", start = 0.09, stop = 1.1, vol = 1.2 } },
	grunt = { { id = "rbxassetid://105216803051571", start = 0.41, stop = 1.47, vol = 12 }, { id = "rbxassetid://72631229754084", start = 0.24, stop = 1.56, vol = 12 } },
	hurt = { { id = "rbxassetid://87544201911098", start = 0.07, stop = 0.74, vol = 1.6 }, { id = "rbxassetid://106548366262553", start = 0, stop = 0.65, vol = 9 } },
	splash = { { id = "rbxassetid://102009772526882", start = 0, stop = 1.08, vol = 1.3 }, { id = "rbxassetid://124782024947411", start = 0, stop = 1.15, vol = 1.9 } },
	bite = { { id = "rbxassetid://135874922960212", start = 0, stop = 0.45, vol = 1.1 }, { id = "rbxassetid://116327758593657", start = 0.21, stop = 0.65, vol = 1.3 } },
	step = { { id = "rbxassetid://132190392870196", start = 0.07, stop = 0.55, vol = 1.0 }, { id = "rbxassetid://115300557324098", start = 0.24, stop = 0.68, vol = 2.4 } },
	graze = { { id = "rbxassetid://92165726869361", start = 0.33, stop = 2.73, vol = 12 }, { id = "rbxassetid://131653664765980", start = 0.19, stop = 2.89, vol = 14 } },
}
-- how far each carries (studs): the honking carries a long way over the water
local HIPPO_SOUND_RANGE = { honk = 350, blow = 70, bellow = 120, charge = 120, grunt = 30, hurt = 120, splash = 90, bite = 50, step = 40, graze = 18 }
local HIPPO_POOL = { step = 4, splash = 2, bite = 2 }
-- the voice: one call at a time (hurt > charge > bellow > honk > grunt)
local HIPPO_VOICE = { hurt = 5, charge = 4, bellow = 3, honk = 2, grunt = 1 }
-- how often (s): the honking by day in the water (half as often at night), a grunt resting, grazing sounds
local HONK_EVERY = { 60, 160 }
local GRUNT_EVERY = { 25, 60 }
local GRAZE_EVERY = { 2.6, 4 }

-- ============================================================================================
-- WATER EFFECTS (2026-11-20): one set of particle emitters for every hippo (moved to where each puff is wanted and
-- emitted there): spray droplets, mist / foam, flat ripple rings on the surface, drips off a wet hide. Only within
-- HFX_RANGE of the camera.
-- ============================================================================================
local HFX_RANGE = 180
local HFX = {}
do
	local function make(name, props)
		local att = Instance.new("Attachment")
		att.Name = "HippoFx_" .. name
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
local now = 0
-- camera shake when a bite lands on this player (one for all hippos)
local shakeTrauma = 0
if localPlayer and RunService.BindToRenderStep then
	RunService:BindToRenderStep("HippoHitShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
		if shakeTrauma <= 0 then
			return
		end
		local shake = shakeTrauma * shakeTrauma
		local t = os.clock() * 25
		local camera = workspace.CurrentCamera
		camera.CFrame *= CFrame.Angles(math.noise(t, 0) * shake * math.rad(3), math.noise(0, t) * shake * math.rad(3), math.noise(t, t) * shake * math.rad(1.5))
		shakeTrauma = math.max(0, shakeTrauma - dt * 2.2)
	end)
end

-- the ragdoll from a bite (the server breaks the joints; this client, which owns the character, does the physics)
local ragdollConn = nil
local function setLimbCollide(character, on)
	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") then
			if part.Name:find("Arm") or part.Name:find("Leg") or part.Name:find("Hand") or part.Name:find("Foot") then
				part.CanCollide = on
			end
		end
	end
end
local function getUp()
	if ragdollConn then
		ragdollConn:Disconnect()
		ragdollConn = nil
	end
	local character = localPlayer and localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character then
		setLimbCollide(character, false)
	end
	if humanoid and humanoid.Health > 0 then
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
end
local function onStrikeClient(kind, velocity, duration)
	local character = localPlayer and localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return
	end
	if kind == "ragdoll" and typeof(velocity) == "Vector3" then
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
		for _, part in ipairs(character:GetDescendants()) do
			if part:IsA("BasePart") then
				part.AssemblyLinearVelocity = velocity
			end
		end
		local flat = Vector3.new(velocity.X, 0, velocity.Z)
		if flat.Magnitude > 0.01 then
			root.AssemblyAngularVelocity = flat.Unit:Cross(Vector3.yAxis) * -6
		end
		if ragdollConn then
			ragdollConn:Disconnect()
		end
		local endAt = os.clock() + (typeof(duration) == "number" and duration or 2.5) + 3
		ragdollConn = RunService.Stepped:Connect(function()
			if not character.Parent or os.clock() > endAt then
				getUp()
				return
			end
			setLimbCollide(character, true)
			if humanoid:GetState() ~= Enum.HumanoidStateType.Physics and humanoid:GetState() ~= Enum.HumanoidStateType.Dead then
				humanoid:ChangeState(Enum.HumanoidStateType.Physics)
			end
		end)
	elseif kind == "getup" then
		getUp()
	end
end

-- the hippos' models and the players' characters, for rays (refreshed every second)
local rayIgnore = {}
local rayIgnoreAge = math.huge
local function refreshIgnore(dt)
	rayIgnoreAge += dt
	if rayIgnoreAge < 1 then
		return
	end
	rayIgnoreAge = 0
	table.clear(rayIgnore)
	for _, c in ipairs(pod) do
		table.insert(rayIgnore, c.model)
	end
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(rayIgnore, player.Character)
		end
	end
end
local dryParams = RaycastParams.new()
dryParams.FilterType = Enum.RaycastFilterType.Exclude
dryParams.IgnoreWater = true
dryParams.RespectCanCollide = true
local wetParams = RaycastParams.new()
wetParams.FilterType = Enum.RaycastFilterType.Exclude
wetParams.IgnoreWater = false
wetParams.RespectCanCollide = true

-- the ground (or the bottom, under water) near a height
local function groundAt(x, z, fromY)
	dryParams.FilterDescendantsInstances = rayIgnore
	local hit = workspace:Raycast(Vector3.new(x, fromY + 4, z), Vector3.new(0, -16, 0), dryParams)
	if hit then
		return hit.Position.Y, hit
	end
	return nil, nil
end

-- the water surface over a spot (the ray starts well above it: a ray started under the surface misses the water)
local function surfaceAt(x, z, fromY)
	wetParams.FilterDescendantsInstances = rayIgnore
	-- (from well up: a hippo down on the bottom of deep water is 20 studs under the surface)
	local hit = workspace:Raycast(Vector3.new(x, fromY + 30, z), Vector3.new(0, -56, 0), wetParams)
	if hit and hit.Material == Enum.Material.Water then
		return hit.Position.Y
	end
	return nil
end

-- the players near a spot: their root, how fast they're coming at the spot, running / crouching / in the water
local function playersNear(pos, range)
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 then
			local d = flatDist(root.Position, pos)
			if d < range then
				local v = root.AssemblyLinearVelocity
				local flatV = Vector3.new(v.X, 0, v.Z)
				local toward = d > 0.1 and flatV:Dot(flatOf(pos - root.Position)) or 0
				table.insert(list, {
					player = player,
					character = character,
					root = root,
					dist = d,
					approach = toward,
					speed = flatV.Magnitude,
					crouch = humanoid.WalkSpeed <= CROUCH_SPEED and flatV.Magnitude < 10,
					swimming = humanoid:GetState() == Enum.HumanoidStateType.Swimming,
					ragdolled = character:GetAttribute("Ragdolled") == true,
				})
			end
		end
	end
	-- (zombies / cavemen - NpcThreats, 2026-12-03: like a person walking / running at its own speed, never crouching)
	for _, e in ipairs(NpcThreats.near(pos, range)) do
		local v = e.root.AssemblyLinearVelocity
		local flatV = Vector3.new(v.X, 0, v.Z)
		table.insert(list, {
			player = e.model, -- (only as who they are - never a Player, never localPlayer)
			npc = true,
			character = e.character,
			root = e.root,
			dist = e.dist,
			approach = e.dist > 0.1 and flatV:Dot(flatOf(pos - e.root.Position)) or 0,
			speed = flatV.Magnitude,
			crouch = false,
			ragdolled = false,
		})
	end
	table.sort(list, function(a, b)
		return a.dist < b.dist
	end)
	return list
end

local function closestPartDistance(worldPos, character)
	local best = math.huge
	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") then
			local rel = part.CFrame:PointToObjectSpace(worldPos)
			local half = part.Size / 2
			local c = Vector3.new(math.clamp(rel.X, -half.X, half.X), math.clamp(rel.Y, -half.Y, half.Y), math.clamp(rel.Z, -half.Z, half.Z))
			best = math.min(best, (rel - c).Magnitude)
		end
	end
	return best
end

-- the jaw (and tongue) on their own
local JAW_ONLY = { Jaw_M = 1, Tongue_M = 1, Tongue_1_M = 1, Tongue_2_M = 1 }

-- the legs (stepping round on the spot uses the walk on these only)
local LEGS = {}
for _, side in ipairs({ "L", "R" }) do
	for _, b in ipairs({ "Hip_", "Knee_", "Ankle_", "Toes1_", "Toes2_", "Scapula_", "Shoulder_", "Elbow_", "Wrist_", "Fingers1_", "Fingers2_" }) do
		LEGS[b .. side] = 1
	end
end

-- ============================================================================================
-- one hippo: everything below runs once per hippo model; it returns the hippo's per-frame update
-- ============================================================================================
local function startHippo(model)
	local root = model:WaitForChild("Hippo", 10)
	if not root then
		return nil
	end
	-- the mesh's middle is this far above its feet
	local BODY_UP = root.Size.Y / 2
	local folder = model:WaitForChild("HippoClips", 10)
	if not folder then
		return nil
	end

	-- every part of the model moves with the body; the body mesh is what players bump into (not while lying / biting)
	local parts, offsets = {}, {}
	local solid = root
	local groundFrame = CFrame.new(root.Position - Vector3.new(0, BODY_UP, 0)) * root.CFrame.Rotation
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			table.insert(parts, p)
			table.insert(offsets, groundFrame:ToObjectSpace(p.CFrame))
			p.Anchored = true
			if p ~= root then
				p.CanCollide = false
				p.CanTouch = false
				p.CanQuery = false
			end
		end
	end

	local allBones = {}
	for _, bone in ipairs(root:GetDescendants()) do
		if bone:IsA("Bone") then
			bone.Transform = CFrame.new()
			allBones[bone.Name] = bone
		end
	end
	-- each bone's axes (side = the hippo's right, up, fwd = toward its tail) in that bone's own space
	local rig = {}
	for name, bone in pairs(allBones) do
		local rest = root.CFrame:ToObjectSpace(bone.WorldCFrame)
		rig[name] = {
			side = rest:VectorToObjectSpace(Vector3.xAxis),
			up = rest:VectorToObjectSpace(Vector3.yAxis),
			fwd = rest:VectorToObjectSpace(Vector3.zAxis),
		}
	end
	-- the eyes in the floating pose: this high above the ground point (so it floats with them at the surface)
	local EYE_UP = BODY_UP + 2.2
	do
		local eye = allBones.Eye_L
		if eye then
			local rel = root.CFrame:PointToObjectSpace(eye.WorldCFrame.Position)
			-- (the idle holds the head ~0.4 higher than the rest pose, the float lifts it ~0.7 more and tips the body
			-- nose-up)
			EYE_UP = BODY_UP + rel.Y + 1.06 + math.sin(FLOAT_BODY) * -rel.Z
		end
	end

	-- clips (shared between hippos)
	local clips = {}
	for _, ms in ipairs(folder:GetChildren()) do
		if ms:IsA("ModuleScript") then
			local ok, clip = pcall(require, ms)
			local key = ok and clip and (ms.Name .. "|" .. tostring(clip.length) .. "|" .. tostring(clip.frames))
			if key and clipCache[key] then
				clips[ms.Name] = clipCache[key]
			elseif ok and clip then
				local frames = {}
				for boneName, nums in pairs(clip.data) do
					local list = {}
					for i = 1, #nums, 7 do
						table.insert(list, CFrame.new(nums[i], nums[i + 1], nums[i + 2], nums[i + 3], nums[i + 4], nums[i + 5], nums[i + 6]))
					end
					frames[boneName] = list
				end
				clips[ms.Name] = { length = clip.length, loop = clip.loop, count = clip.frames, frames = frames }
				clipCache[key] = clips[ms.Name]
				task.wait() -- (one clip a frame: every brain doing all its clips at once made the first seconds after joining stutter - 2026-11-29)
			end
		end
	end
	if not (clips.Idle and clips.Idle2 and clips.Walk and clips.Run and clips.Attack) then
		warn("HippoBrain: " .. model:GetFullName() .. " is missing clips in HippoClips")
		return nil
	end

	local function sampleClip(clip, t, out, weight, only)
		local length = clip.length
		if clip.loop then
			t = t % length
		else
			t = math.clamp(t, 0, length)
		end
		local f = (t / length) * (clip.count - 1)
		local i0 = math.floor(f)
		local k = f - i0
		for boneName, list in pairs(clip.frames) do
			local w = weight * (only and (only[boneName] or 0) or 1)
			if w > 0 then
				local cf
				if #list == 1 then
					cf = list[1]
				else
					cf = list[math.clamp(i0 + 1, 1, #list)]:Lerp(list[math.clamp(i0 + 2, 1, #list)], k)
				end
				if w >= 1 or not out[boneName] then
					out[boneName] = cf
				else
					out[boneName] = out[boneName]:Lerp(cf, w)
				end
			end
		end
	end

	-- the playing clip (with a crossfade from the last one)
	local anim = { name = "Idle", t = 0, speed = 1, prevName = nil, prevT = 0, prevSpeed = 1, fade = 1, fadeTime = 0.3 }
	local legLayer = { t = 0, w = 0, k = 0, lastFacing = nil }
	local function playClip(name, spd, fadeTime, startT)
		if anim.name == name and not startT then
			anim.speed = spd
			return
		end
		-- walk <-> run: the new gait starts in step with the old one
		if not startT and (name == "Walk" or name == "Run") then
			if (anim.name == "Walk" or anim.name == "Run") and anim.name ~= name then
				startT = (anim.t / clips[anim.name].length % 1) * clips[name].length
			elseif name == "Walk" and legLayer.w > 0.05 then
				startT = legLayer.t % clips.Walk.length
			end
		end
		if anim.fade < 1 and anim.lastBase then
			anim.frozen = table.clone(anim.lastBase)
		else
			anim.frozen = nil
		end
		-- (out of the bite lunge - a big whole-body move - it eases out slowly)
		if anim.name == "Attack" then
			fadeTime = math.max(fadeTime, 0.5)
		end
		anim.prevName, anim.prevT, anim.prevSpeed = anim.name, anim.t, anim.speed
		anim.name, anim.t, anim.speed = name, startT or 0, spd
		anim.fade, anim.fadeTime = 0, math.max(fadeTime, 0.01)
	end

	-- ============================================================================================
	-- where it starts: on the ground (or the bottom) under it (with streaming, the terrain can come in late)
	-- ============================================================================================
	local start = root.Position - Vector3.new(0, BODY_UP, 0)
	if localPlayer then
		task.spawn(function()
			pcall(function()
				local near = localPlayer.Character and localPlayer.Character.PrimaryPart -- (only one near the player: every animal asking at join was a stall - 2026-11-29)
				if near and (near.Position - start).Magnitude < 300 then
					localPlayer:RequestStreamAroundAsync(start, 10)
				end
			end)
		end)
	end
	do
		local probe = RaycastParams.new()
		probe.FilterType = Enum.RaycastFilterType.Exclude
		probe.FilterDescendantsInstances = { model }
		probe.IgnoreWater = true
		local deadline = os.clock() + 20
		while os.clock() < deadline do
			local hit = workspace:Raycast(start + Vector3.new(0, 5, 0), Vector3.new(0, -40, 0), probe)
			if hit and hit.Position.Y > start.Y - 8 then
				start = Vector3.new(start.X, hit.Position.Y, start.Z)
				break
			end
			task.wait(0.3)
		end
	end
	local home = AnimalSync.home(model, start) -- (UPDATE 140: its home from its first start, on any screen)
	local position = start
	local facing = flatOf(root.CFrame.LookVector)
	local speed = 0
	local groundUp = Vector3.yAxis

	local me = { model = model, pos = position, facing = facing, state = "soak", root = root }
	table.insert(pod, me)

	-- ============================================================================================
	-- water
	-- ============================================================================================
	-- depth of the water over a spot (0 = dry), the bottom height and the surface
	local function depthAt(x, z, fromY)
		-- (a long ray: the bottom can be well below the bank it's looking from)
		dryParams.FilterDescendantsInstances = rayIgnore
		local hit = workspace:Raycast(Vector3.new(x, fromY + 12, z), Vector3.new(0, -32, 0), dryParams)
		local g = hit and hit.Position.Y
		if not g then
			return nil
		end
		local s = surfaceAt(x, z, math.max(fromY, g))
		if s and s > g then
			return s - g, g, s
		end
		return 0, g, nil
	end

	-- its soaking spot: water SOAK_MIN-SOAK_MAX deep near the bank, as near "near" as it can (and next to the others of
	-- its pod if they have spots); nil if there's no water about
	local function findSoak(near, radius)
		local best, bestScore, bestAlong = nil, -math.huge, nil
		for ring = 4, radius, 4 do
			local count = math.max(8, math.floor(ring * 0.8))
			for k = 0, count - 1 do
				local a = k / count * math.pi * 2
				local x, z = near.X + math.cos(a) * ring, near.Z + math.sin(a) * ring
				local d, g, s = depthAt(x, z, near.Y)
				if d and s and d >= SOAK_MIN and d <= SOAK_MAX then
					-- (room for its body: lying along the shallows it needs water it can stand in in front of it and
					-- behind it - along the bank - even where the bottom drops away beside it)
					local okRoom, lieAlong, both = false, nil, false
					for k2 = 0, 3 do
						local dir = rotateFlat(Vector3.xAxis, k2 * math.pi / 4)
						local d1 = depthAt(x + dir.X * 5, z + dir.Z * 5, g)
						local d2 = depthAt(x - dir.X * 5, z - dir.Z * 5, g)
						local ok1 = d1 and d1 <= MAX_DEPTH and d1 > 1
						local ok2 = d2 and d2 <= MAX_DEPTH and d2 > 1
						if ok1 and ok2 then
							okRoom, lieAlong, both = true, dir, true
							break
						elseif (ok1 or ok2) and not okRoom then
							okRoom, lieAlong = true, dir
						end
					end
					if okRoom then
						local p = Vector3.new(x, g, z)
						-- (near first - water it can walk straight into; then deep enough to lie with just the eyes, ears and
						-- nostrils out: ~6)
						local score = -ring * 1.2 - math.abs(d - 6.2) * 3.5 + (both and 3 or 0)
						for _, o in ipairs(pod) do
							if o ~= me and o.soak and flatDist(o.soak, p) < POD_RANGE then
								local dd = flatDist(o.soak, p)
								score += (dd < SPACING - 1) and -40 or (-math.abs(dd - SPACING) * 1.5)
							end
						end
						if score > bestScore then
							best, bestScore, bestAlong = p, score, lieAlong
						end
					end
				end
			end
			if best and ring > 12 then
				break
			end
		end
		-- (returns the spot and the way to lie there: along the shallows)
		return best, bestAlong
	end

	-- ============================================================================================
	-- getting about: steps over the ground and into water it can stand in; not up walls, off drops, or into water
	-- deeper than MAX_DEPTH
	-- ============================================================================================
	local function tryStep(dir, dist)
		-- in the water it heaves itself up and out over the bank (it half floats): the lip of the bank at the waterline
		-- isn't a wall to it, and it can take a much steeper step; a real cliff above the water still is a wall
		local dHere = depthAt(position.X, position.Z, position.Y) or 0
		local wetStep = dHere > 0.8
		dryParams.FilterDescendantsInstances = rayIgnore
		local wall = workspace:Raycast(position + Vector3.new(0, CHEST, 0), dir * (dist + NOSE + 0.1), dryParams)
		if wall and wall.Normal.Y < 0.45 then
			local surf = wetStep and surfaceAt(position.X, position.Z, position.Y)
			-- (only the lip at the waterline: an underwater cliff it's down beside is a wall - it swims up over it)
			if not (surf and wall.Position.Y < surf + 3 and wall.Position.Y > surf - 5) then
				return false, wall.Normal
			end
		end
		local reachY = position.Y + (wetStep and 4 or 0)
		local nextP = position + dir * dist
		local g = groundAt(nextP.X, nextP.Z, reachY)
		-- deep water (deeper than it can stand in): it swims - at whatever depth it's at (floating at the surface, or down
		-- after something / on a dive: the height is set by the swim each frame), never above the surface, and over the
		-- bottom only where it rises a little; a bank under the water that rises more, it must swim up over first (from
		-- the water only: it doesn't throw itself off a bank into deep water)
		local surfN = wetStep and surfaceAt(nextP.X, nextP.Z, position.Y + 6)
		if surfN and (not g or surfN - g > MAX_DEPTH) then
			local swimY = surfN + 0.12 - EYE_UP
			local ny = math.min(position.Y, swimY)
			if g and ny < g then
				if g - ny > 1.5 then
					return false
				end
				ny = g
			end
			position = Vector3.new(nextP.X, ny, nextP.Z)
			return true
		end
		if not g then
			return false
		end
		-- (where its feet go: it must be able to stand there; the head may hang out over deeper water - the shallows here
		-- are a narrow shelf with a drop right beside them, and checking further ahead kept it from ever stepping onto
		-- its spot) - no bottom found at all: far too deep, or nothing there
		local dNext = depthAt(nextP.X, nextP.Z, g) or math.huge
		if dNext > MAX_DEPTH then
			return false
		end
		-- how steep the way ahead is over a stride (a heavy, short-legged animal: up to ~45 degrees; in the water the
		-- bottom can be steeper - it half floats); not down off the land it lives on unless there's water there
		-- (scrambling - it's been stuck a moment: a steeper step up, and it will step down off a ledge)
		local scramble = now < (me.scrambleUntil or 0)
		local limit = (wetStep and 3.2 or (dNext > 1 and 2.2 or 1.5))
		local upLimit = scramble and math.max(limit, 2.8) or limit
		local downLimit = scramble and math.max(limit, 4.5) or limit
		-- (in the water a drop doesn't matter: it just floats down off the edge of the shelf)
		if wetStep then
			downLimit = math.max(downLimit, 7)
		end
		local stride = position + dir * math.max(dist, 1.5)
		local gs = groundAt(stride.X, stride.Z, reachY) or g
		local rise = math.max(gs - position.Y, g - position.Y)
		local drop = math.max(position.Y - gs, position.Y - g)
		if rise > upLimit or drop > downLimit then
			return false
		end
		if g < home.Y - 8 and dNext < 0.5 then
			return false
		end
		-- (2026-12-03, user: "no animals interfering") its body clear of anything built (BuildCover)
		do
			local blocked, wallN = require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).step(model, position, dir, nextP, facing)
			if blocked then
				return false, wallN
			end
		end
		position = Vector3.new(nextP.X, math.max(g, position.Y - 0.8), nextP.Z)
		return true
	end

	local function moveFlat(dir, dist)
		if dist <= 1e-4 then
			return true
		end
		local ok, normal = tryStep(dir, dist)
		if ok then
			return true
		end
		if normal then
			local n = Vector3.new(normal.X, 0, normal.Z)
			if n.Magnitude > 0.01 then
				n = n.Unit
				local along = dir - n * dir:Dot(n)
				if along.Magnitude > 0.3 and tryStep(along.Unit, dist * 0.7) then
					return true
				end
			end
		end
		return false
	end

	local function pathClear(from, dir, dist)
		local saved = position
		position = from
		local ok = true
		local walked = 0
		while walked < dist do
			local step = math.min(2.5, dist - walked)
			if not tryStep(dir, step) then
				ok = false
				break
			end
			walked += step
		end
		local reached = position
		position = saved
		return ok, walked, reached
	end

	-- walking toward a point (turns in an arc like a heavy animal). Returns arrived, blocked
	local blockedFor = 0
	local detour, detourLeft = nil, 0
	local function moveToward(target, spd, dt, turnRate, keepPace)
		spd *= Relocate.limpFactor(model) -- (a leg shot: it limps - slower)
		local to = Vector3.new(target.X - position.X, 0, target.Z - position.Z)
		if to.Magnitude < 0.8 then
			if not keepPace then
				speed = damp(speed, 0, 5, dt)
			end
			return true, false
		end
		local want = to.Unit
		if detour and detourLeft > 0 then
			detourLeft -= dt
			want = detour
		end
		facing = turnToward(facing, want, (turnRate or TURN_WALK) * dt)
		local off = math.abs(signedAngle(facing, want))
		local goal
		if keepPace then
			goal = spd * (off > 1.4 and 0.5 or (off > 0.8 and 0.8 or 1))
			-- (it gets up to speed fast - a charging hippo explodes forward)
			speed = damp(speed, goal, 5.5, dt)
		else
			goal = spd * (off > 1.2 and 0.2 or (off > 0.6 and 0.55 or 1))
			goal = math.min(goal, math.max(0.8, to.Magnitude * 1.2))
			speed = damp(speed, goal, spd > 8 and 3.5 or 2.5, dt)
		end
		-- another hippo right in front: slows / waits (a charging hippo doesn't)
		if not keepPace then
			for _, o in ipairs(pod) do
				if o ~= me and o.model.Parent then
					local rel = Vector3.new(o.pos.X - position.X, 0, o.pos.Z - position.Z)
					if rel.Magnitude < 10 and rel.Magnitude > 0.1 and rel.Unit:Dot(facing) > 0.75 then
						speed = math.min(speed, damp(speed, 0.4, 4, dt))
					end
				end
			end
		end
		local stepLen = math.min(speed * dt, to.Magnitude)
		if moveFlat(facing, stepLen) then
			blockedFor = math.max(0, blockedFor - dt)
			me.stuckFor = math.max(0, (me.stuckFor or 0) - dt * 0.5)
			return false, false
		end
		blockedFor += dt
		-- (stuck a while - trapped on a mound, wedged against a bank: it scrambles, taking steeper steps for a bit)
		me.stuckFor = (me.stuckFor or 0) + dt
		if me.stuckFor > 1.5 then
			me.stuckFor = 0
			me.scrambleUntil = now + 3
		end
		speed = damp(speed, 0, 8, dt)
		if blockedFor > 0.6 and not (detour and detourLeft > 0) then
			local best = nil
			for _, a in ipairs({ 0.7, -0.7, 1.3, -1.3, 2, -2 }) do
				local d = rotateFlat(want, a)
				if pathClear(position, d, 9) then
					best = d
					break
				end
			end
			if best then
				detour, detourLeft = best, 1.8
			end
			blockedFor = 0
		end
		return false, true
	end

	-- a spot about "dist" away, as close as it can to "dir", that it can walk to (or nil)
	local function findGoal(dir, dist, minDist)
		local best, bestScore = nil, -math.huge
		for k = 0, 15 do
			local d = rotateFlat(Vector3.xAxis, k * math.pi / 8)
			local _, walked, reached = pathClear(position, d, dist)
			if walked >= (minDist or dist * 0.6) then
				local score = d:Dot(dir) * 2 + walked / dist
				if score > bestScore then
					best, bestScore = reached, score
				end
			end
		end
		return best
	end

	-- longer trips (to its water, out to a grazing patch): a route worked out with Roblox pathfinding in the background;
	-- meanwhile (or if there's none) it heads straight there
	local route = { path = nil, i = 1, busy = false, goal = nil, ask = 0 }
	local pathAgent = PathfindingService:CreatePath({ AgentRadius = 3, AgentHeight = 6, AgentCanJump = false, AgentCanClimb = false, WaypointSpacing = 5 })
	local function planRoute(goal)
		route.goal = goal
		route.path = nil
		route.ask += 1
		if route.busy then
			return
		end
		route.busy = true
		task.spawn(function()
			local ask = route.ask
			local found = nil
			local ok = pcall(function()
				pathAgent:ComputeAsync(position + Vector3.new(0, 1, 0), goal + Vector3.new(0, 1, 0))
			end)
			if ok and pathAgent.Status == Enum.PathStatus.Success then
				local wps = pathAgent:GetWaypoints()
				if #wps >= 2 then
					found = {}
					for i, w in ipairs(wps) do
						found[i] = w.Position
					end
				end
			end
			route.busy = false
			if route.ask ~= ask then
				if route.goal then
					planRoute(route.goal)
				end
				return
			end
			if found then
				-- joins it at the point nearest where it is now (it has moved on meanwhile)
				local best, bestD = 1, math.huge
				for i, w in ipairs(found) do
					local d = flatDist(w, position)
					if d < bestD then
						best, bestD = i, d
					end
				end
				if bestD < 12 and best < #found then
					route.path, route.i = found, best + 1
				end
			end
		end)
	end
	-- one step along the route to "goal" (or straight at it). Returns arrived, blocked
	local function follow(goal, spd, dt, turnRate, keepPace)
		local aim = goal
		if route.path and route.goal and flatDist(route.goal, goal) < 3 then
			local wp = route.path[route.i]
			while wp and flatDist(wp, position) < 4 do
				route.i += 1
				wp = route.path[route.i]
			end
			if wp then
				aim = wp
			else
				route.path = nil
			end
		end
		local arrived, blocked = moveToward(aim, spd, dt, turnRate, keepPace or aim ~= goal)
		if aim ~= goal then
			return false, blocked
		end
		return arrived and flatDist(goal, position) < 1.5, blocked
	end

	-- ============================================================================================
	-- state
	-- ============================================================================================
	local state = "soak"
	local stateTime = 0
	local action = "rest"
	local actionLeft = rng:NextNumber(3, 8)
	local boutLeft = rng:NextNumber(60, 160)
	local clock = rng:NextNumber(0, 100)
	local target = nil
	local walkPurpose = nil
	local walkSpeed = WALK_SPEED
	local threat = nil
	local foe = nil
	local lastProvoke = model:GetAttribute("AttackUntil")
	local hitSent = false
	local chargeStart = nil
	local bites = 0
	local biteBudget = 1
	local coolUntil = {}
	-- the look: where the head turns (yaw/pitch) and how much
	local lookYaw, lookPitch, lookW = 0, 0, 0
	local lookYawGoal, lookPitchGoal, lookWGoal = 0, 0, 0
	local headDown, headDownGoal = 0, 0
	local floatK, floatGoal = 0, 0
	local lieK, lieGoal = 0, 0
	-- the yawn: its own clock, always played out to the end (nothing cuts it off); the mouth and the head-up are smoothed
	-- signals that only ever move at a limited speed, so a bite or a charge starting mid-yawn blends, never snaps
	local gapeT = 99
	local gapeHold = 1.4
	local mouthW, yawnHeadW = 0, 0
	me.nextYawn = now + rng:NextNumber(150, 320)
	local chew = 0
	local tailSwish = 0
	local tailNext = rng:NextNumber(3, 8)
	local earFlick = { L = 0, R = 0 }
	local earBurst = 0
	local blowT = 9
	local renderPos = position
	local renderLift = 0
	local renderRot = root.CFrame.Rotation
	local lastFootPos = position
	local gaitVel = 0
	local strikeRemote = model:WaitForChild("Strike", 10)
	if strikeRemote and strikeRemote:IsA("RemoteEvent") and localPlayer then
		strikeRemote.OnClientEvent:Connect(onStrikeClient)
	end

	local function setState(s, a)
		state = s
		action = a or ""
		stateTime = 0
	end

	-- ---- sounds: a few ready Sound objects on the hippo (loaded at the start, reused - they play on the exact frame)
	local snd = { pool = {}, voice = { untilT = 0 }, queue = {}, hitSeen = model:GetAttribute("AttackUntil"), feet = {}, prevBlow = blowT, prevGape = gapeT, wasWet = nil, stepAt = 0, nextHonk = now + rng:NextNumber(20, 90), nextGrunt = now + rng:NextNumber(15, 45), nextGraze = 0, heardHonk = 0 }
	do
		local preload = {}
		for kind, takes in pairs(HIPPO_SOUNDS) do
			snd.pool[kind] = {}
			local range = HIPPO_SOUND_RANGE[kind] or 60
			for _, e in ipairs(takes) do
				if e.id and e.id ~= "rbxassetid://0" then
					for _ = 1, HIPPO_POOL[kind] or 1 do
						local att = Instance.new("Attachment")
						att.Name = "Sound_" .. kind
						att.Parent = root
						local so = Instance.new("Sound")
						so.SoundId = e.id
						so.RollOffMode = Enum.RollOffMode.LinearSquare
						so.RollOffMinDistance = math.min(30, range * 0.15)
						so.RollOffMaxDistance = range
						so.Parent = att
						table.insert(snd.pool[kind], { snd = so, att = att, e = e, busyUntil = 0 })
						table.insert(preload, so)
					end
				end
			end
		end
		task.spawn(function()
			pcall(function()
				game:GetService("ContentProvider"):PreloadAsync(preload)
			end)
		end)
		for _, n in ipairs({ "Fingers1_L", "Fingers1_R", "Toes1_L", "Toes1_R" }) do
			if allBones[n] then
				table.insert(snd.feet, { bone = allBones[n], prevY = nil, desc = 0 })
			end
		end
	end
	function snd.mouth()
		local head = allBones.Head_M
		return head and head.TransformedWorldCFrame.Position or root.Position
	end
	function snd.play(kind, volMul, at)
		local list = snd.pool[kind]
		if not list or #list == 0 then
			return
		end
		local where = at or snd.mouth()
		local cam = workspace.CurrentCamera
		if cam and (cam.CFrame.Position - where).Magnitude > (HIPPO_SOUND_RANGE[kind] or 60) then
			return
		end
		local prio = HIPPO_VOICE[kind]
		local v = snd.voice
		if prio and now < v.untilT + 0.3 then
			if v.snd and prio > (HIPPO_VOICE[v.kind] or 0) then
				-- (the call it cuts in over fades out quickly under it - never a hard stop)
				game:GetService("TweenService"):Create(v.snd, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Volume = 0 }):Play()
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
		so.PlaybackSpeed = rng:NextNumber(0.95, 1.05)
		local length = ((e.stop or 3) - (e.start or 0)) / so.PlaybackSpeed
		p.busyUntil = now + length
		p.token = (p.token or 0) + 1
		local token = p.token
		so.TimePosition = e.start or 0
		so:Play()
		if prio then
			v.snd, v.kind, v.untilT = so, kind, now + length
		end
		-- (a short fade at the end of the sound - no hard cut)
		local fadeT = math.min(0.35, length * 0.3)
		task.delay(length - fadeT, function()
			if p.token == token then
				game:GetService("TweenService"):Create(so, TweenInfo.new(fadeT, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = 0 }):Play()
			end
		end)
		task.delay(length, function()
			if p.token == token then
				so:Stop()
			end
		end)
	end
	function snd.later(delay, kind, volMul)
		table.insert(snd.queue, { t = now + delay, kind = kind, vol = volMul })
	end
	-- ---- water effects: the splash going in (bigger the faster), white water and spray charging through the water, a
	-- gentle wake swimming at the surface, a ripple now and then floating still, spray blown up as it surfaces, a ring
	-- going under, a splash biting in the water, and water running off its hide for a few seconds after it climbs out
	snd.fxQ = {}
	snd.fxDripUntil = 0
	snd.fxNextBow, snd.fxNextRing = 0, now + rng:NextNumber(2, 4)
	function snd.splashAt(at, k)
		HFX.emit("foam", Vector3.new(at.X, at.Y + 0.08, at.Z), 2 + 2 * k, 0.6 + 0.4 * k)
		HFX.emit("ring", Vector3.new(at.X, at.Y + 0.06, at.Z), 1, 0.9 + 0.6 * k)
		HFX.emit("sheet", at + Vector3.new(0, 0.3, 0), 10 + 24 * k, 0.6 + 0.4 * k, 8 + 5 * k, 12 + 10 * k)
		HFX.emit("jet", at + Vector3.new(0, 0.4, 0), 25 + 85 * k, 0.8 + 0.2 * k, 12 + 6 * k, 20 + 14 * k)
		HFX.emit("drop", at + Vector3.new(0, 0.4, 0), 20 + 70 * k, 1, 6 + 2 * k, 14 + 12 * k)
		HFX.emit("mist", at + Vector3.new(0, 1, 0), 2 + 4 * k, 0.7 + 0.3 * k, 2, 5)
		table.insert(snd.fxQ, { t = now + 0.3, at = at, ring = 0.6 + 0.4 * k })
	end
	function snd.fx(dt, wet, surfaceY)
		for i = #snd.fxQ, 1, -1 do
			local q = snd.fxQ[i]
			if now >= q.t then
				table.remove(snd.fxQ, i)
				HFX.emit("ring", Vector3.new(q.at.X, q.at.Y + 0.06, q.at.Z), 1, q.ring)
			end
		end
		local mouth = snd.mouth()
		local surf = surfaceY ~= nil and surfaceY > position.Y + 0.5
		local headUnder = surf and mouth.Y < surfaceY - 0.6
		local atSurface = surf and not headUnder
		local bow = position + facing * (NOSE * 0.8)
		if surf then
			bow = Vector3.new(bow.X, surfaceY, bow.Z)
		end
		-- (into the water)
		if snd.fxWasWet == false and wet and surf and speed > 1 then
			snd.splashAt(bow, math.clamp(speed / 10, 0.35, 1.4))
		end
		-- (out of the water: wet for a while)
		if snd.fxWasWet and not wet then
			snd.fxDripUntil = now + 4
		end
		snd.fxWasWet = wet
		if not wet and now < snd.fxDripUntil then
			local left = (snd.fxDripUntil - now) / 4
			if rng:NextNumber() < 0.9 * left then
				local half = root.Size * 0.5
				local p = root.CFrame:PointToWorldSpace(Vector3.new(rng:NextNumber(-half.X, half.X) * 0.85, rng:NextNumber(-half.Y * 0.6, 0), rng:NextNumber(-half.Z, half.Z) * 0.85))
				HFX.emit("drip", p, 1)
			end
		end
		-- (going under / coming up)
		if headUnder and snd.fxWasUnder == false then
			HFX.emit("ring", Vector3.new(mouth.X, surfaceY + 0.06, mouth.Z), 1, 1)
			HFX.emit("drop", Vector3.new(mouth.X, surfaceY + 0.3, mouth.Z), 6, 0.7, 4, 7)
		end
		snd.fxWasUnder = headUnder
		if blowT < (snd.fxPrevBlow or 9) and surf then
			local n = mouth + Vector3.new(0, 0.5, 0) + facing * 1.2
			HFX.emit("drop", n, 10, 0.7, 8, 12)
			HFX.emit("mist", n + Vector3.new(0, 0.6, 0), 3, 0.6, 3, 6)
			HFX.emit("ring", Vector3.new(mouth.X, surfaceY + 0.06, mouth.Z), 1, 0.7)
		end
		snd.fxPrevBlow = blowT
		-- (biting in the water: the jaws come down in a splash)
		if snd.fxBite and now >= snd.fxBite then
			snd.fxBite = nil
			if surf and mouth.Y < surfaceY + 3 then
				snd.splashAt(Vector3.new(mouth.X, surfaceY, mouth.Z), 0.7)
			end
		end
		if snd.fxSurge then
			snd.fxSurge = nil
			if surf then
				snd.splashAt(bow, 1.2)
			end
		end
		if atSurface then
			local side = facing:Cross(Vector3.yAxis)
			if speed > 6 then
				-- charging through: spray off the bow, white water to both sides, rings left behind
				if now >= snd.fxNextBow then
					snd.fxNextBow = now + 0.1
					local k = math.clamp(speed / 20, 0.4, 1.2)
					HFX.emit("drop", bow + Vector3.new(0, 0.3, 0), 4 + 4 * k, 0.9, 8, 14, (facing * 0.7 + Vector3.yAxis).Unit)
					HFX.emit("jet", bow + Vector3.new(0, 0.3, 0), 3 + 4 * k, 0.7, 10, 16, (facing * 0.6 + Vector3.yAxis).Unit)
					HFX.emit("sheet", bow + side * 1.6, 1, 0.6 + 0.3 * k, 5, 9, (side * 0.9 + Vector3.yAxis).Unit)
					HFX.emit("sheet", bow - side * 1.6, 1, 0.6 + 0.3 * k, 5, 9, (-side * 0.9 + Vector3.yAxis).Unit)
				end
				if now >= snd.fxNextRing then
					snd.fxNextRing = now + 0.35
					HFX.emit("ring", bow + Vector3.new(0, 0.06, 0), 1, 0.7)
				end
			elseif speed > 1 then
				-- swimming / wading along: a small bow wave and rings spreading behind
				if now >= snd.fxNextBow then
					snd.fxNextBow = now + 0.45
					HFX.emit("mist", bow + Vector3.new(0, 0.3, 0), 1, 0.45, 1, 2)
					HFX.emit("drop", bow + Vector3.new(0, 0.2, 0), 2, 0.5, 2, 4)
				end
				if now >= snd.fxNextRing then
					snd.fxNextRing = now + math.max(0.5, 1.2 - speed * 0.12)
					HFX.emit("ring", bow + Vector3.new(0, 0.06, 0), 1, 0.55)
				end
			elseif now >= snd.fxNextRing then
				-- floating still: a ripple now and then round its head
				snd.fxNextRing = now + rng:NextNumber(2.5, 4.5)
				HFX.emit("ring", Vector3.new(mouth.X, surfaceY + 0.06, mouth.Z), 1, 0.45)
			end
		end
	end
	-- once a frame: what's due; the blow coming up for air; the yawn (a bellow when it's a warning); a cry when hit;
	-- the splash going into the water; footfalls on land; cropping grass; honking in the water, grunts resting
	function snd.update(dt, wet, chewing, surfaceY)
		for i = #snd.queue, 1, -1 do
			local q = snd.queue[i]
			if now >= q.t then
				table.remove(snd.queue, i)
				snd.play(q.kind, q.vol)
			end
		end
		local mouth = snd.mouth()
		local under = surfaceY ~= nil and mouth.Y < surfaceY - 0.4
		if blowT < snd.prevBlow then
			snd.play("blow", 1, mouth + Vector3.new(0, 0.6, 0))
		end
		snd.prevBlow = blowT
		if gapeT < snd.prevGape then
			if me.gapeWarn then
				snd.later(0.35, "bellow")
			elseif rng:NextNumber() < 0.5 then
				snd.later(0.5, "grunt", 0.8)
			end
		end
		snd.prevGape = gapeT
		local hb = model:GetAttribute("AttackUntil")
		-- (only a new hit - not the anger running out / the attacker leaving: 2026-11-29)
		if typeof(hb) == "number" and (typeof(snd.hitSeen) ~= "number" or hb > snd.hitSeen) then
			snd.play("hurt")
		end
		snd.hitSeen = hb
		-- (into the water: a splash - a big one at a run)
		if snd.wasWet == false and wet and speed > 1.5 then
			snd.play("splash", math.clamp(0.35 + speed * 0.045, 0.4, 1.3), root.Position + facing * 5)
		end
		snd.wasWet = wet
		-- footfalls on land: each foot as it comes down (measured from the animation itself)
		if not wet and speed > 0.5 and (anim.name == "Walk" or anim.name == "Run") then
			-- (each foot against the ground: it comes down a good way and stops - that's it landing)
			for _, ft in ipairs(snd.feet) do
				local wp = ft.bone.TransformedWorldCFrame.Position
				local rel = wp.Y - position.Y
				if ft.prevY and dt > 0 then
					local vy = (rel - ft.prevY) / dt
					if vy > 0.4 then
						ft.desc = 0
					elseif vy < -0.6 then
						ft.desc = (ft.desc or 0) + (ft.prevY - rel)
					elseif (ft.desc or 0) > 0.28 then
						ft.desc = 0
						if now - snd.stepAt > 0.07 then
							snd.stepAt = now
							snd.play("step", math.clamp(0.45 + speed * 0.05, 0.5, 1.6), wp)
						end
					end
				end
				ft.prevY = rel
			end
		else
			for _, ft in ipairs(snd.feet) do
				ft.prevY, ft.desc = nil, 0
			end
		end
		-- grazing: the rip of the grass, now and then
		if chewing and state == "graze" and now >= snd.nextGraze then
			snd.nextGraze = now + rng:NextNumber(GRAZE_EVERY[1], GRAZE_EVERY[2])
			snd.play("graze", 1, mouth)
		end
		local calm = state ~= "charge" and state ~= "bite" and state ~= "alert" and state ~= "dive" and state ~= "surface" and me.activity ~= "angry" and not under
		-- honking: in the water (by day mostly); the pod answers
		local lh = pod.lastHonk
		if calm and lh and lh.by ~= me and lh.t > snd.heardHonk and (lh.pos - position).Magnitude < 250 then
			snd.heardHonk = lh.t
			if wet and rng:NextNumber() < 0.5 then
				snd.nextHonk = math.min(snd.nextHonk, now + rng:NextNumber(1.5, 3.5))
			end
		end
		if calm and now >= snd.nextHonk then
			local night = Lighting.ClockTime >= 18.5 or Lighting.ClockTime < 5.5
			snd.nextHonk = now + rng:NextNumber(HONK_EVERY[1], HONK_EVERY[2]) * (night and 2 or 1)
			if wet or rng:NextNumber() < 0.3 then
				snd.play("honk")
				pod.lastHonk = { by = me, t = now, pos = position }
			end
		end
		-- a low grunt resting
		if calm and now >= snd.nextGrunt then
			snd.nextGrunt = now + rng:NextNumber(GRUNT_EVERY[1], GRUNT_EVERY[2])
			if speed < 1.5 then
				snd.play("grunt")
			end
		end
	end

	-- its water: found once (and again if it ends up far from it)
	me.soak, me.soakAlong = findSoak(home, WATER_SEARCH)
	local hasWater = me.soak ~= nil

	local function waterHere()
		local d, g, s = depthAt(position.X, position.Z, position.Y)
		return d or 0, g, s
	end
	local function inWater()
		return (waterHere()) > 1.6
	end

	-- the bank by its soaking spot: the nearest dry, fairly flat spot (to bask on)
	local function findBank()
		if not me.soak then
			return nil
		end
		local best, bestD = nil, math.huge
		for ring = 6, 22, 4 do
			for k = 0, 11 do
				local a = k / 12 * math.pi * 2
				local x, z = me.soak.X + math.cos(a) * ring, me.soak.Z + math.sin(a) * ring
				local d, g = depthAt(x, z, me.soak.Y + 4)
				if d and d < 0.3 and g and g < me.soak.Y + 12 then
					local _, hit = groundAt(x, z, g)
					if hit and hit.Normal.Y > 0.85 then
						local dist = flatDist(Vector3.new(x, 0, z), me.soak)
						if dist < bestD then
							best, bestD = Vector3.new(x, g, z), dist
						end
					end
				end
			end
			if best then
				break
			end
		end
		return best
	end

	-- a patch of grass to graze, within GRAZE_RANGE of its water (near the water by day)
	local function findPatch(range)
		local base = me.soak or home
		for _ = 1, 10 do
			local a = rng:NextNumber(0, math.pi * 2)
			local r = rng:NextNumber(range * 0.35, range)
			local x, z = base.X + math.cos(a) * r, base.Z + math.sin(a) * r
			local d, g = depthAt(x, z, base.Y + 6)
			if d and d < 0.2 and g and math.abs(g - home.Y) < 14 then
				local _, hit = groundAt(x, z, g)
				if hit and hit.Normal.Y > 0.75 and (hit.Material == Enum.Material.Grass or hit.Material == Enum.Material.LeafyGrass or hit.Material == Enum.Material.Ground or hit.Material == Enum.Material.Mud or hit.Instance:IsA("BasePart")) then
					return Vector3.new(x, g, z)
				end
			end
		end
		return nil
	end

	-- resting places out at sea: deep water SEA_OUT studs off the land (it floats there). Found in the background (it
	-- takes a few hundred rays), once, from its soaking spot; a few of them, so it doesn't always go to the same one
	local function findSeaSpots(base)
		local found = {}
		for k = 0, 23 do
			local dir = rotateFlat(Vector3.xAxis, k * math.pi / 12)
			-- out from its spot: water all the way, until it can't stand any more (the drop-off)
			local deepAt = nil
			for r = 2, 40, 2 do
				local x, z = base.X + dir.X * r, base.Z + dir.Z * r
				if not surfaceAt(x, z, base.Y + 6) then
					break
				end
				local d = depthAt(x, z, base.Y)
				if not d or d > MAX_DEPTH then
					deepAt = r
					break
				end
			end
			if deepAt then
				for _, extra in ipairs({ 2, 4, 6, 8 }) do
					local p = base + dir * (deepAt + extra)
					local s = surfaceAt(p.X, p.Z, base.Y + 6)
					if s then
						-- how far the nearest land is (8 directions, out to 14)
						local landDist = math.huge
						for j = 0, 7 do
							local d2 = rotateFlat(Vector3.xAxis, j * math.pi / 4)
							for r2 = 2, 14, 2 do
								local q = p + d2 * r2
								local dq = depthAt(q.X, q.Z, base.Y)
								if dq and dq < 0.3 then
									landDist = math.min(landDist, r2)
									break
								end
							end
						end
						if landDist >= 6 and landDist <= 11 then
							table.insert(found, { pos = Vector3.new(p.X, s, p.Z), score = math.abs(landDist - SEA_OUT) + flatDist(p, base) * 0.05 })
						end
					end
				end
			end
			if k % 3 == 2 then
				task.wait()
			end
		end
		table.sort(found, function(a, b)
			return a.score < b.score
		end)
		local list = {}
		for i = 1, math.min(5, #found) do
			list[i] = found[i].pos
		end
		return list
	end
	local function refreshSea()
		if me.seaBusy or not me.soak then
			return
		end
		if me.seaBase and flatDist(me.seaBase, me.soak) < 25 then
			return
		end
		me.seaBusy = true
		local base = me.soak
		task.spawn(function()
			local ok, list = pcall(findSeaSpots, base)
			me.seaSpots = ok and list or {}
			me.seaBase = base
			me.seaBusy = false
		end)
	end

	-- ----- the things it does -----
	local function startFloat()
		-- resting out at sea: floating, eyes, ears and nostrils out, treading water slowly
		setState("float", "rest")
		me.activity = "sea"
		actionLeft = rng:NextNumber(6, 12)
		boutLeft = rng:NextNumber(90, 240)
		me.floatHeading = facing
		playClip("Idle", 1, 0.6)
	end
	local function startSoak()
		setState("soak", "rest")
		me.activity = "soak"
		actionLeft = rng:NextNumber(4, 10)
		boutLeft = rng:NextNumber(70, 180)
		-- (lies at the surface a good while before it goes under again)
		me.breathLeft = rng:NextNumber(45, 120)
		playClip("Idle", 1, 0.6)
	end
	local function startWalk(goal, spd, purpose)
		target = goal
		walkPurpose = purpose
		walkSpeed = spd
		setState("walk", purpose or "go")
		blockedFor = 0
		me.walkBlocked = 0
		if flatDist(goal, position) > 18 then
			planRoute(goal)
		else
			route.path, route.goal = nil, nil
		end
	end
	local function startGraze()
		setState("graze", "crop")
		me.activity = "graze"
		actionLeft = rng:NextNumber(3, 7)
		boutLeft = rng:NextNumber(50, 130)
		playClip("Idle", 1, 0.5)
	end
	local function startDoze()
		setState("doze", "sleep")
		me.activity = "doze"
		boutLeft = rng:NextNumber(25, 70)
		playClip("Idle", 0.6, 0.8)
	end
	local function startLie()
		setState("lie", "down")
		me.activity = "bask"
		boutLeft = rng:NextNumber(70, 200)
		playClip("Idle", 0.6, 0.8)
	end
	-- is a yawn still playing (rise, hold, close)?
	local function yawning()
		return gapeT < 1.6 + gapeHold
	end
	-- a yawn: never over another one, never while it's charging / biting / on the move, and (unless it's a warning)
	-- seldom - a few minutes apart; even a warning isn't repeated within 15 s
	local function startGape(hold, warning)
		if yawning() or state == "charge" or state == "bite" or speed > 2 then
			return false
		end
		if now - (me.lastYawn or -99) < (warning and 15 or 45) then
			return false
		end
		me.lastYawn = now
		me.nextYawn = now + rng:NextNumber(150, 320)
		me.gapeWarn = warning
		gapeT = 0
		gapeHold = hold or rng:NextNumber(1.2, 1.6)
		return true
	end
	local function startDive()
		-- sinks under and walks slowly along the bottom to another spot close by in its patch of water
		local best
		for _ = 1, 8 do
			local a = rng:NextNumber(0, math.pi * 2)
			local r = rng:NextNumber(5, 14)
			local base = me.soak or position
			local x, z = base.X + math.cos(a) * r, base.Z + math.sin(a) * r
			local d, g = depthAt(x, z, position.Y)
			if d and d >= SOAK_MIN and d <= MAX_DEPTH and pathClear(position, flatOf(Vector3.new(x, 0, z) - position), math.max(1, flatDist(Vector3.new(x, 0, z), position) - 1)) then
				best = Vector3.new(x, g, z)
				break
			end
		end
		setState("dive", "sink")
		me.activity = "soak"
		target = best
		me.breathLeft = rng:NextNumber(25, 60)
		playClip("Idle", 0.7, 0.6)
	end

	-- where it should be now, and what to do there (the daily round)
	-- what to do next: a goal for the next few minutes, picked by the time of day (and not the same thing over and over):
	--  * day: rest out at sea (floats SEA_OUT studs off the land), soak in the shallows, rest on the land (lies flat on
	--    the bank - more at the cooler times), graze by the water, or move along the shore to another spot
	--  * night: graze (out to GRAZE_RANGE from the water), move to fresh grass, doze, lie down, or a spell out at sea
	--  * no water about: a land animal (graze, lie, doze)
	local function nextActivity()
		local hour = Lighting.ClockTime
		local inW = inWater()
		if not hasWater then
			local r = rng:NextNumber()
			if r < 0.55 then
				startGraze()
			elseif r < 0.75 then
				local patch = findPatch(40)
				if patch then
					startWalk(patch, WALK_SPEED, "graze")
				else
					startGraze()
				end
			elseif r < 0.88 and hour > 9 and hour < 17 then
				startLie()
			else
				startDoze()
			end
			return
		end
		refreshSea()
		local w
		if landTime() then
			w = { graze = 0.5, patch = 0.2, doze = 0.12, landRest = 0.1, sea = 0.08 }
		else
			local cool = (hour >= 6 and hour < 10) or (hour >= 15.5 and hour < 18.5)
			w = { sea = 0.3, soak = 0.27, landRest = cool and 0.24 or 0.14, graze = 0.1, shore = 0.07 }
		end
		-- (the same again is less likely: it gets on with something else)
		if me.lastGoal and w[me.lastGoal] then
			w[me.lastGoal] *= 0.4
		end
		if not (me.seaSpots and #me.seaSpots > 0) then
			w.sea = nil
		end
		local total = 0
		for _, v in pairs(w) do
			total += v
		end
		local r = rng:NextNumber() * total
		local goal = "soak"
		for _, k in ipairs({ "sea", "soak", "landRest", "graze", "patch", "doze", "shore" }) do
			if w[k] then
				r -= w[k]
				if r <= 0 then
					goal = k
					break
				end
			end
		end
		me.lastGoal = goal
		if goal == "sea" then
			local spot = me.seaSpots[rng:NextInteger(1, #me.seaSpots)]
			return startWalk(spot, SWIM_SPEED, "sea")
		elseif goal == "landRest" then
			local bank = findBank()
			if bank then
				if flatDist(bank, position) < 3 then
					return startLie()
				end
				return startWalk(bank, WALK_SPEED, "bask")
			end
		elseif goal == "graze" or goal == "patch" then
			if not inW and landTime() and goal == "graze" then
				return startGraze()
			end
			local patch = findPatch(landTime() and GRAZE_RANGE or 22)
			if patch then
				return startWalk(patch, WALK_SPEED, "graze")
			end
		elseif goal == "doze" then
			if not inW then
				return startDoze()
			end
			local patch = findPatch(GRAZE_RANGE * 0.5)
			if patch then
				return startWalk(patch, WALK_SPEED, "graze")
			end
		elseif goal == "shore" and me.soakAlong then
			-- along the shore to another spot in the shallows, 20-40 studs off
			local dir = me.soakAlong * (rng:NextNumber() < 0.5 and -1 or 1)
			local s, along = findSoak(me.soak + dir * rng:NextNumber(20, 40), 14)
			if s then
				me.soak, me.soakAlong = s, along or me.soakAlong
				return startWalk(s, WALK_SPEED, "soak")
			end
		end
		-- (soak - or what's left when nothing else worked out)
		if landTime() and not inW then
			return startGraze()
		end
		if not inW or flatDist(me.soak, position) > 6 then
			return startWalk(me.soak, WALK_SPEED, "soak")
		end
		startSoak()
	end

	local function readProvoked()
		local untilNow = model:GetAttribute("AttackUntil")
		if untilNow == lastProvoke then
			return nil
		end
		lastProvoke = untilNow
		local id = model:GetAttribute("AttackTarget")
		local attacker = typeof(id) == "number" and Players:GetPlayerByUserId(id) or nil
		local character = attacker and attacker.Character
		local aroot = character and character:FindFirstChild("HumanoidRootPart")
		if aroot and typeof(untilNow) == "number" and workspace:GetServerTimeNow() < untilNow then
			return { player = attacker, character = character, root = aroot }
		end
		return nil
	end

	-- goes for them: a charge on land, a surge through the water
	local function startCharge(p, budget)
		foe = p
		bites = 0
		me.attempts = 0
		biteBudget = budget or 1
		chargeStart = position
		hitSent = false
		me.chargeBest, me.chargeBlocked, me.chargeRoute = nil, 0, false
		lieGoal = 0
		setState("charge", inWater() and "surge" or "run")
		me.activity = "angry"
		snd.play("charge")
		if action == "surge" then
			snd.play("splash", 1.1, root.Position + facing * 5)
			snd.fxSurge = true
		end
		playClip("Run", 1, 0.25)
	end
	local function startBite()
		hitSent = false
		setState("bite", "lunge")
		playClip("Attack", 1, 0.22, 0.15)
		if rng:NextNumber() < 0.5 then
			snd.play("charge", 0.9)
		end
		snd.later(0.42, "bite")
		snd.fxBite = now + 0.42
	end
	-- back to its water (or, with none, just away from them), at a hurried walk / trot
	local function startRetreat(from, spd)
		threat = from
		if hasWater and me.soak then
			startWalk(me.soak, spd or TROT_SPEED, "retreat")
		else
			local away = flatOf(position - (from or position))
			local g = findGoal(away, 30, 12)
			if g then
				startWalk(g, spd or TROT_SPEED, "retreat")
			else
				setState("alert", "stare")
				actionLeft = rng:NextNumber(3, 5)
			end
		end
		me.activity = "retreat"
	end

	-- how far the mouth is from them: the jaws reach up / down a good way (it rears up out of the water at someone on
	-- the bank, ducks its head at someone swimming low), so a few studs of height don't count
	-- (in deep water - where it can swim right up to them - only a little height is let off)
	local function mouthReach(mouth, p, tol)
		tol = tol or 4.5
		local ry = p.root and p.root.Position.Y or mouth.Y
		local m = Vector3.new(mouth.X, math.clamp(ry, mouth.Y - tol, mouth.Y + tol), mouth.Z)
		return closestPartDistance(m, p.character)
	end

	-- the bite lands (only the player who was bitten reports it)
	local function sendBite(p)
		if hitSent then
			return
		end
		hitSent = true
		if p.player == localPlayer then
			shakeTrauma = math.min(1, shakeTrauma + 0.9)
			if strikeRemote and strikeRemote:IsA("RemoteEvent") then
				-- (not through a wall / gate someone built - BuildCover, 2026-12-01)
				if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
					strikeRemote:FireServer("bite", facing)
				end
			end
		elseif p.player and p.player:IsA("Player") then
			-- (UPDATE 140: another player's - their own screen sends it, AnimalSync)
			if strikeRemote and strikeRemote:IsA("RemoteEvent") and require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
				AnimalSync.strike(p.player, strikeRemote, "bite", facing)
			end
		elseif p.npc and require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
			-- (a zombie / caveman: NpcThreats reports it - HippoServer BITE_DAMAGE 90, capped 40)
			NpcThreats.hit(model, p.character, 40, position, 2.5)
		end
	end

	-- ============================================================================================
	-- the per-frame update
	-- ============================================================================================
	local thinkLeft = 0
	local function update(dt)
		dt = math.min(dt, 0.35)
		clock += dt
		stateTime += dt
		local animDt = dt
		lookWGoal, headDownGoal = 0, 0
		local chewing = false
		local near = playersNear(position, 70)
		local p = near[1]
		if p and p.ragdolled and not (state == "charge" or state == "bite") then
			p = near[2]
		end
		local depth, bottomY, surfaceY = waterHere()
		local wet = depth > 1.6
		me.wet = wet
		-- ----- swimming in deep water: up and down -----
		-- it floats at the surface unless something takes it down: going after someone under the water, or a dive while it
		-- rests at sea (the states ask for a height - last frame's ask is used here). Down at 4 studs/s, up at 5, eased in
		-- and out; never below the bottom; and it must come up for air after MAX_UNDER seconds under
		local deepHere = surfaceY ~= nil and (bottomY == nil or surfaceY - bottomY > MAX_DEPTH)
		me.deep = deepHere
		local swimTop = surfaceY and (surfaceY + 0.12 - EYE_UP) or position.Y
		local diveGoalY = me.diveWant
		me.diveWant = nil
		if deepHere then
			if position.Y < swimTop - 2 then
				me.underFor = (me.underFor or 0) + dt
			else
				me.underFor = math.max(0, (me.underFor or 0) - dt * 4)
			end
			if (me.underFor or 0) > MAX_UNDER then
				me.needAir = true
			end
			local goalY = diveGoalY or swimTop
			if me.needAir then
				goalY = swimTop
				if position.Y > swimTop - 0.5 then
					me.needAirT = (me.needAirT or 0) + dt
					if me.needAirT > 3 then
						-- (a breath: a blow, the ears flick the water off)
						me.needAir, me.needAirT, me.underFor = false, 0, 0
						blowT = 0
						earBurst = 0.6
					end
				end
			end
			goalY = math.clamp(goalY, bottomY or -math.huge, swimTop)
			local dy = goalY - position.Y
			me.vy = damp(me.vy or 0, math.clamp(dy * 2, -4, 5), 4, dt)
			local ny = position.Y + me.vy * dt
			if (dy > 0 and ny > goalY) or (dy < 0 and ny < goalY) then
				ny = goalY
			end
			-- (surfacing after a long dive: a blow as the head breaks the water)
			if position.Y < swimTop - 2 and ny >= swimTop - 2 and (me.underFor or 0) > 8 then
				blowT = 0
				earBurst = 0.6
			end
			position = Vector3.new(position.X, ny, position.Z)
		else
			me.vy = damp(me.vy or 0, 0, 6, dt)
		end
		-- afloat: its feet off the bottom (out in deep water, or floating up in its soaking spot) - the legs paddle
		local afloat = surfaceY ~= nil and bottomY ~= nil and (position.Y + renderLift) > bottomY + 0.7
		me.afloat = afloat
		local land = landTime() or not hasWater
		local asleep = state == "doze" or (state == "lie" and lieK > 0.6)
		-- (only lying keeps it down: anything else, it gets up first)
		if state ~= "lie" then
			lieGoal = 0
		end

		-- ----- hit by a player's weapon: it goes for them -----
		local provoker = readProvoked()
		-- (an arrow landed near it: it heads back to its water at a trot - it doesn't go for anyone)
		local spookSpot, _, spookFrom = Relocate.claim(model, position)
		if spookSpot and not provoker and state ~= "charge" and state ~= "bite" then
			if state == "lie" then
				lieGoal = 0
			end
			startRetreat(spookFrom, TROT_SPEED)
		end
		if provoker then
			if state == "lie" then
				lieGoal = 0
			end
			startCharge(provoker, BITE_BUDGET_HIT)
		end

		-- ----- people -----
		thinkLeft -= dt
		if p and thinkLeft <= 0 and state ~= "charge" and state ~= "bite" then
			thinkLeft = 0.15
			local notice = NOTICE * (p.crouch and 0.45 or 1) * (asleep and 0.6 or 1)
			if p.speed > 18 or p.approach > 6 then
				notice += 8
			end
			-- (right up against it they get it again - but not straight after a bite: it backs off first)
			local cooled = now >= (coolUntil[p.player] or 0) or (p.dist < 7 and now > (me.lastBiteT or -99) + 6)
			-- between it and the water?
			local cutOff = false
			if not wet and hasWater and me.soak then
				local toWater = flatOf(me.soak - position)
				local toThem = p.root.Position - position
				local along = toThem:Dot(toWater)
				local across = (toThem - toWater * along).Magnitude
				cutOff = along > 0 and along < flatDist(me.soak, position) + 6 and across < 9
			end
			if wet then
				-- guarding its water: ONE yawn is the warning. Back off and it lets you be; stay put (or come closer) and
				-- WARN_GRACE seconds later it comes at you - fast; right on top of it, it doesn't wait
				local warn = WARN_RANGE * (p.crouch and 0.55 or 1)
				if p.dist < warn then
					threat = p.root.Position
					if not me.warnAt then
						me.warnAt, me.warnDist = now, p.dist
						me.warned = 1
						lieGoal = 0
						if state ~= "alert" then
							setState("alert", "face")
							actionLeft = rng:NextNumber(2.5, 4)
							playClip("Idle", 1, 0.4)
						end
						-- (the warning yawn - if it yawned only just now, the hard stare is the warning)
						startGape(nil, true)
						me.lastWarn = now
					else
						-- (backing off counts: the further they go, the more room they get)
						me.warnDist = math.max(me.warnDist or 0, p.dist - 3)
						local backingOff = p.dist > (me.warnDist or 0) + 0.5 or p.approach < -3
						local waited = now - me.warnAt
						local readyAgain = now >= (coolUntil[p.player] or 0)
						-- (it lets the yawn finish first - then, if they're still there, it goes; right on top of it, at once)
						if readyAgain and ((waited > WARN_GRACE and not yawning() and not backingOff) or (p.dist < SNAP_ZONE and waited > 0.5)) then
							startCharge(p, 1)
						elseif state ~= "alert" and state ~= "charge" and state ~= "bite" then
							setState("alert", "face")
							actionLeft = rng:NextNumber(2.5, 4)
							playClip("Idle", 1, 0.4)
						end
						-- (another yawn only if they hang about out of reach a good while)
						if state == "alert" and now - (me.lastWarn or -99) > 20 then
							me.lastWarn = now
							startGape(nil, true)
						end
					end
				elseif p.dist < notice and state == "soak" then
					-- noticed: turns to keep an eye on them
					threat = p.root.Position
					me.watchUntil = now + 3
				end
			elseif p.dist < notice or cutOff then
				lieGoal = 0
				threat = p.root.Position
				if cooled and (p.dist < CHARGE_ZONE * (p.crouch and 0.55 or 1) or (cutOff and p.dist < CUT_OFF)) then
					startCharge(p, 1)
				elseif state == "walk" and walkPurpose == "retreat" then
					-- (hurrying back: a trot once they're getting close)
					if p.dist < 30 then
						walkSpeed = TROT_SPEED
					end
				else
					if hasWater then
						startRetreat(p.root.Position, p.dist < 22 and TROT_SPEED or WALK_SPEED * 1.4)
					elseif state ~= "alert" then
						setState("alert", "stare")
						actionLeft = rng:NextNumber(4, 7)
						playClip("Idle", 1, 0.4)
						if p.dist < 22 then
							startGape(nil, true)
						end
					end
				end
			end
			if not p or p.dist > WARN_RANGE + 8 then
				me.warned = 0
				me.warnAt = nil
			end
		elseif not p then
			me.warned = 0
			me.warnAt = nil
		end

		-- ============================================================================================
		-- the states
		-- ============================================================================================
		if state == "soak" then
			-- lying in the water: eyes, ears and nostrils out; now and then a yawn, an ear flick; it goes under for a while
			-- and comes up to breathe; it keeps its place in the pod
			floatGoal = 1
			speed = damp(speed, 0, 3, dt)
			if anim.name ~= "Idle" and anim.name ~= "Idle2" then
				playClip("Idle", 1, 0.6)
			end
			-- (drifts back to its spot if it was pushed off it - if it can't, where it is now is its spot)
			if me.soak and flatDist(me.soak, position) > 3 and stateTime > 1 then
				local _, b = moveToward(me.soak, 1.2, dt, 0.8)
				me.driftBlocked = b and (me.driftBlocked or 0) + dt or 0
				if me.driftBlocked > 1 and depth >= SOAK_MIN - 0.7 and depth <= MAX_DEPTH then
					me.soak = position
					me.driftBlocked = 0
				end
			end
			if threat and now < (me.watchUntil or 0) then
				local rel = root.CFrame:PointToObjectSpace(threat)
				lookYawGoal, lookPitchGoal, lookWGoal = math.clamp(math.atan2(-rel.X, -rel.Z), -0.8, 0.8), 0, 1
				if math.abs(signedAngle(facing, flatOf(threat - position))) > 0.9 then
					facing = turnToward(facing, flatOf(threat - position), 0.6 * dt)
				end
			elseif me.soakAlong and stateTime > 1.5 then
				-- lies along the shallows (head one way or the other, whichever is nearer)
				local along = me.soakAlong:Dot(facing) >= 0 and me.soakAlong or -me.soakAlong
				facing = turnToward(facing, along, 0.35 * dt)
			end
			actionLeft -= dt
			if actionLeft <= 0 then
				actionLeft = rng:NextNumber(5, 12)
				local r = rng:NextNumber()
				if r < 0.3 then
					earBurst = 0.6
				elseif r < 0.4 then
					-- shifts its head about a while (the longer idle)
					playClip(anim.name == "Idle2" and "Idle" or "Idle2", 1, 0.8)
				end
			end
			-- (a yawn of its own now and then - a few minutes apart)
			if now > (me.nextYawn or 0) and stateTime > 5 then
				if not startGape() then
					me.nextYawn = now + 30
				end
			end
			me.breathLeft = (me.breathLeft or 40) - dt
			boutLeft -= dt
			if (land and hasWater and rng:NextNumber() < dt * 0.1) or boutLeft <= 0 then
				nextActivity()
			elseif me.breathLeft <= 0 and depth >= SOAK_MIN and depth <= MAX_DEPTH then
				startDive()
			end
		elseif state == "float" then
			-- resting out at sea: floating with the eyes, ears and nostrils out, the legs treading slowly; it keeps to its
			-- spot, turns lazily now and then; sometimes it sinks lower - just the nostrils and eyes out - for a while, and
			-- comes back up with a blow and an ear flick
			floatGoal = 1
			if anim.name ~= "Idle" and anim.name ~= "Idle2" then
				playClip("Idle", 1, 0.6)
			end
			if me.seaSpot and flatDist(me.seaSpot, position) > 3 then
				moveToward(me.seaSpot, 1.5, dt, 0.6)
			else
				speed = damp(speed, 0, 2, dt)
				facing = turnToward(facing, me.floatHeading or facing, 0.2 * dt)
			end
			if threat and now < (me.watchUntil or 0) then
				local rel = root.CFrame:PointToObjectSpace(threat)
				lookYawGoal, lookPitchGoal, lookWGoal = math.clamp(math.atan2(-rel.X, -rel.Z), -0.8, 0.8), 0, 1
			end
			actionLeft -= dt
			if action == "rest" and actionLeft <= 0 then
				local r = rng:NextNumber()
				if r < 0.2 and deepHere then
					-- a dive: down under, a few body-depths, for a while (it swims about a little down there)
					action = "dive"
					actionLeft = rng:NextNumber(15, 35)
					me.diveDepth = rng:NextNumber(5, 12)
				elseif r < 0.4 then
					action = "sink"
					actionLeft = rng:NextNumber(10, 25)
				elseif r < 0.6 then
					earBurst = 0.5
					actionLeft = rng:NextNumber(6, 14)
				elseif r < 0.75 then
					me.floatHeading = rotateFlat(facing, rng:NextNumber(-1.2, 1.2))
					actionLeft = rng:NextNumber(8, 16)
				else
					playClip(anim.name == "Idle2" and "Idle" or "Idle2", 1, 0.8)
					actionLeft = rng:NextNumber(8, 16)
				end
			elseif action == "sink" and actionLeft <= 0 then
				-- back up: a blow, the ears flick the water off
				action = "rest"
				blowT = 0
				earBurst = 0.8
				actionLeft = rng:NextNumber(8, 16)
			elseif action == "dive" then
				if actionLeft > 0 and deepHere then
					me.diveWant = swimTop - (me.diveDepth or 6)
				else
					-- (coming up: the swim takes it up, and blows as it breaks the surface)
					action = "rest"
					actionLeft = rng:NextNumber(10, 18)
				end
			end
			if now > (me.nextYawn or 0) and stateTime > 5 and action == "rest" then
				if not startGape() then
					me.nextYawn = now + 30
				end
			end
			boutLeft -= dt
			if boutLeft <= 0 or not wet then
				nextActivity()
			end
		elseif state == "dive" then
			-- under: walks slowly along the bottom (a slow-motion, bouncing walk), then comes up to breathe
			floatGoal = 0
			me.breathLeft -= dt
			if action == "sink" and stateTime > 1.4 then
				action = target and "walk" or "hold"
			end
			if action == "walk" and target then
				local arrived, blocked = moveToward(target, BOTTOM_SPEED, dt, 0.9)
				if speed > 0.4 then
					playClip("Walk", math.clamp(speed / WALK_GROUND, 0.35, 0.8), 0.5)
				end
				if arrived or (blocked and stateTime > 3) then
					action = "hold"
					playClip("Idle", 0.6, 0.6)
				end
			else
				speed = damp(speed, 0, 3, dt)
				if anim.name ~= "Idle" then
					playClip("Idle", 0.6, 0.6)
				end
			end
			if me.breathLeft <= 0 or land then
				setState("surface", "rise")
				me.soak = (me.soak and flatDist(me.soak, position) < 16) and Vector3.new(position.X, position.Y, position.Z) or me.soak
				playClip("Idle", 1, 0.5)
			end
		elseif state == "surface" then
			-- up for air: rises, head up, a blow, the ears flick the water off
			floatGoal = 1
			speed = damp(speed, 0, 3, dt)
			if stateTime > 1.2 and action == "rise" then
				action = "blow"
				blowT = 0
				earBurst = 0.8
			end
			if stateTime > 4 then
				startSoak()
				boutLeft = rng:NextNumber(40, 120)
			end
		elseif state == "walk" then
			-- going somewhere: to its water, out to grass, onto the bank; in the water it wades
			floatGoal = 0
			local spd = walkSpeed
			if afloat then
				spd = math.min(spd, SWIM_SPEED + (walkPurpose == "retreat" and 2 or 0))
			elseif wet and walkPurpose ~= "retreat" then
				spd = math.min(spd, WADE_SPEED)
			elseif wet then
				spd = math.min(spd, WADE_SPEED + 2)
			end
			local arrived, blocked = false, false
			if lieK < 0.3 then
				arrived, blocked = follow(target, spd, dt, spd > 6 and TURN_RUN or TURN_WALK, false)
			else
				-- (getting up off its belly first)
				speed = 0
			end
			if blocked then
				me.walkBlocked = (me.walkBlocked or 0) + dt
			else
				me.walkBlocked = math.max(0, (me.walkBlocked or 0) - dt * 0.5)
			end
			-- (making for its water and already standing in water deep enough: it settles right here rather than
			-- fighting its way along the bank to the exact spot)
			if (walkPurpose == "soak" or walkPurpose == "retreat") and depth >= SOAK_MIN - 0.7 and depth <= MAX_DEPTH and not afloat and ((me.walkBlocked or 0) > 0.8 or (flatDist(target, position) < 4 and depth >= SOAK_MIN)) then
				me.soak = position
				arrived = true
			end
			if afloat then
				-- (swimming: the body floats level, the legs paddle - the swim layer below - no walking in the water)
				if anim.name ~= "Idle" then
					playClip("Idle", 1, 0.5)
				end
			elseif speed > 6.5 then
				playClip("Run", math.clamp(speed / RUN_GROUND, 0.6, RUN_MAX), 0.3)
			elseif speed > 0.3 then
				playClip("Walk", math.clamp(speed / WALK_GROUND, 0.45, WALK_MAX), 0.35)
			elseif anim.name ~= "Idle" then
				playClip("Idle", 1, 0.4)
			end
			if walkPurpose == "retreat" and threat then
				-- (backing off from someone down under the water near it: it keeps its depth, no bobbing up and down)
				if deepHere and threat.Y < swimTop + BODY_UP - 2 and flatDist(threat, position) < 16 then
					me.diveWant = position.Y
				end
				-- an eye on them as it goes
				local rel = root.CFrame:PointToObjectSpace(threat)
				lookYawGoal, lookPitchGoal, lookWGoal = math.clamp(math.atan2(-rel.X, -rel.Z), -0.6, 0.6), 0, 0.6
			elseif target then
				-- (going somewhere: the head leads, toward where it's making for)
				local rel = root.CFrame:PointToObjectSpace(target)
				lookYawGoal, lookPitchGoal, lookWGoal = math.clamp(math.atan2(-rel.X, -rel.Z), -0.45, 0.45), 0, 0.35
			end
			local giveUp = (me.walkBlocked or 0) > 3 or stateTime > 90
			local redirected = false
			if giveUp and (walkPurpose == "soak" or walkPurpose == "retreat") then
				-- couldn't get to that spot: its water is wherever it can stand nearest
				local s, along = findSoak(position, 40)
				if s and flatDist(s, me.soak or s) > 2 then
					me.soak, me.soakAlong = s, along
					startWalk(s, walkSpeed, walkPurpose)
					redirected = true
				end
			end
			if (arrived or giveUp) and not redirected then
				if walkPurpose == "graze" then
					startGraze()
				elseif walkPurpose == "bask" then
					startLie()
				elseif walkPurpose == "sea" then
					-- out at its resting place at sea (or as far as it got, if it's afloat)
					if afloat then
						me.seaSpot = arrived and target or position
						startFloat()
					else
						nextActivity()
					end
				elseif walkPurpose == "soak" or walkPurpose == "retreat" then
					if wet then
						startSoak()
						if walkPurpose == "retreat" then
							-- in its water, facing them
							me.watchUntil = now + 8
						end
					else
						nextActivity()
					end
				else
					nextActivity()
				end
			end
		elseif state == "graze" then
			-- head down on the grass, cropping (the jaw going), a slow step now and then, a turn to fresh grass
			floatGoal = 0
			headDownGoal = 1
			chewing = true
			actionLeft -= dt
			if action == "crop" then
				-- (stops, then stands: a long fade with the body still going slid its feet - 2026-11-29)
				speed = damp(speed, 0, 6, dt)
				if anim.name ~= "Idle" then
					playClip("Idle", 1, 0.4)
				end
				if actionLeft <= 0 then
					action = "step"
					actionLeft = rng:NextNumber(1, 2.2)
					local turn = rng:NextNumber(-0.5, 0.5)
					me.stepDir = rotateFlat(facing, turn)
				end
			elseif action == "step" then
				local dir = me.stepDir or facing
				facing = turnToward(facing, dir, 0.7 * dt)
				speed = damp(speed, GRAZE_STEP_SPEED, 3, dt)
				if not moveFlat(facing, speed * dt) then
					me.stepDir = rotateFlat(facing, rng:NextNumber(1.5, 3) * (rng:NextNumber() < 0.5 and -1 or 1))
				end
				playClip("Walk", math.clamp(speed / WALK_GROUND, 0.3, 0.5), 0.35)
				if actionLeft <= 0 then
					action = "crop"
					actionLeft = rng:NextNumber(3, 7)
				end
			end
			boutLeft -= dt
			-- (by day it grazes by the water only; it goes back in when the day comes on)
			if boutLeft <= 0 or (not land and hasWater and stateTime > 60) then
				nextActivity()
			elseif hasWater and me.soak and flatDist(me.soak, position) > GRAZE_RANGE + 15 then
				startWalk(findPatch(GRAZE_RANGE * 0.6) or me.soak, WALK_SPEED, "graze")
			end
		elseif state == "doze" then
			-- asleep on its feet: the head sags slowly until the muzzle rests on the ground
			floatGoal = 0
			speed = damp(speed, 0, 3, dt)
			headDownGoal = math.min(1, stateTime / 6) * (DOZE_PITCH / GRAZE_PITCH)
			boutLeft -= dt
			if boutLeft <= 0 then
				nextActivity()
			end
		elseif state == "lie" then
			-- flat on its belly on the bank (or the grass), chin on the ground, now and then a look round
			floatGoal = 0
			speed = damp(speed, 0, 3, dt)
			if action == "down" then
				lieGoal = 1
				if lieK > 0.98 then
					action = "rest"
					actionLeft = rng:NextNumber(6, 15)
				end
			elseif action == "rest" then
				lieGoal = 1
				actionLeft -= dt
				if actionLeft <= 0 then
					actionLeft = rng:NextNumber(8, 20)
					if rng:NextNumber() < 0.35 then
						earBurst = 0.4
					end
				end
				boutLeft -= dt
				if boutLeft <= 0 then
					-- (often it just lies on a while longer)
					if not land and rng:NextNumber() < 0.4 then
						boutLeft = rng:NextNumber(40, 100)
					else
						action = "up"
					end
				end
			elseif action == "up" then
				lieGoal = 0
				if lieK < 0.02 then
					nextActivity()
				end
			end
		elseif state == "alert" then
			-- facing them, head up, ears forward (the yawn comes on top)
			floatGoal = wet and 1 or 0
			local advancing = false
			local gaping = yawning()
			-- (the yawn it owes after pulling up from a bluff charge: once it has come to a stop)
			if me.wantYawn and speed < 1.5 then
				me.wantYawn = false
				startGape(nil, true)
				gaping = yawning()
			end
			if threat and wet and flatDist(threat, position) > 9 and not gaping then
				-- (in the water it comes on at them slowly - through the shallows, or paddling out into the deep; never while
				-- it's yawning: it holds still for that)
				local ahead = position + facing * 4
				local dA = depthAt(ahead.X, ahead.Z, position.Y)
				if (dA == nil or dA > 2.5) and surfaceAt(ahead.X, ahead.Z, position.Y + 6) then
					advancing = true
					moveToward(threat, 2.5, dt, 1.2)
					floatGoal = 0.8
					if not afloat and speed > 0.3 then
						playClip("Walk", math.clamp(speed / WALK_GROUND, 0.4, 0.8), 0.4)
					end
				end
			end
			if not advancing then
				speed = damp(speed, 0, 4, dt)
				if anim.name == "Walk" then
					playClip("Idle", 1, 0.4)
				end
			end
			-- (someone down under the water near it: it stays down level with them, watching - no bobbing up and down)
			if deepHere and p and p.dist < WARN_RANGE + 6 and p.root.Position.Y < swimTop + BODY_UP - 2 then
				me.diveWant = p.root.Position.Y - BODY_UP + 0.4
			end
			if threat then
				local want = flatOf(threat - position)
				-- (someone close round its side / behind: it swings round fast - no slow circling after them)
				local closeBy = flatDist(threat, position) < 14
				facing = turnToward(facing, want, (closeBy and 3 or (wet and 1.2 or 1.6)) * dt)
				local rel = root.CFrame:PointToObjectSpace(threat)
				lookYawGoal, lookPitchGoal, lookWGoal = math.clamp(math.atan2(-rel.X, -rel.Z), -0.6, 0.6), 0.1, 1
			end
			actionLeft -= dt
			if actionLeft <= 0 and (not p or p.dist > (wet and WARN_RANGE * 0.9 or NOTICE * 0.8)) then
				if wet then
					-- (back to what it was doing in the water: resting out at sea, or soaking)
					if afloat and me.activity == "sea" then
						me.seaSpot = position
						startFloat()
					else
						startSoak()
					end
					me.watchUntil = now + 6
				else
					nextActivity()
				end
			end
		elseif state == "charge" then
			-- at them: on land fast, head low, mouth shut; in the water a surge along the surface; the bite at the end
			floatGoal = action == "surge" and 0.55 or 0
			local tp = foe and foe.root
			local down = foe and foe.character and foe.character:GetAttribute("Ragdolled") == true
			-- (after being hit it isn't done with them: it stands over them while they're down and comes on again)
			local holdOver = down and biteBudget > 1 and bites < biteBudget and tp and tp.Parent and flatDist(tp.Position, position) < 25
			if holdOver then
				me.upAt = now + UP_GRACE
			elseif biteBudget > 1 and now < (me.upAt or 0) and tp and tp.Parent then
				-- (they're getting up: a moment's grace to run)
				holdOver = true
			end
			local gone = not tp or not tp.Parent or (down and stateTime > 0.5 and not holdOver)
			if holdOver then
				speed = damp(speed, 0, 4, dt)
				facing = turnToward(facing, flatOf(tp.Position - position), 1.5 * dt)
				stateTime = 0
				chargeStart = position
				me.chargeBest = nil
				playClip("Idle", 1.2, 0.3)
			elseif gone or stateTime > CHARGE_TIME * ((me.chargeRoute or me.diving) and 2.5 or 1) or (chargeStart and flatDist(chargeStart, position) > CHARGE_DIST * (me.chargeRoute and 2 or 1)) then
				if foe and foe.player then
					coolUntil[foe.player] = now + CHARGE_COOL * 0.6
				end
				startRetreat(tp and tp.Position or position, WALK_SPEED * 1.4)
			else
				local spd = (wet or action == "surge") and SURGE_SPEED or CHARGE_SPEED
				-- (wades out of the water at the surge pace, then runs)
				if action == "surge" and not wet then
					action = "run"
				end
				local blockedNow = false
				local toP = flatOf(tp.Position - position)
				local off = math.abs(signedAngle(facing, toP))
				local dP = flatDist(tp.Position, position)
				-- (in deep water it goes down - or up - to them: its body level with theirs)
				local mouthNow = root.CFrame:PointToWorldSpace(Vector3.new(0, -0.5, -NOSE + 0.8))
				local vGap = math.abs(tp.Position.Y - mouthNow.Y)
				me.diving = false
				if deepHere or afloat then
					me.diveWant = tp.Position.Y - BODY_UP + 0.4
					-- (a long way down to them: it gets the time it needs)
					me.diving = math.abs(me.diveWant - position.Y) > 3
				end
				if lieK < 0.3 then
					-- (close to them and not lined up: it pulls up and swings round at them - no running rings round them;
					-- right over / under them it holds still and goes straight down / up to them)
					local close = dP < 14
					local cSpd = (close and off > 0.6) and spd * 0.25 or spd
					if dP < 4 and vGap > 3 then
						cSpd = 0
					end
					if me.chargeRoute and route.goal then
						-- (going round to them by the way it can go: out of the water where the bank allows, ...)
						if flatDist(route.goal, tp.Position) > 6 and now > (me.routeAskT or 0) + 1.5 then
							me.routeAskT = now
							planRoute(tp.Position)
						end
						local _, b = follow(route.goal, close and cSpd or spd * 0.8, dt, close and 4.5 or TURN_RUN, true)
						blockedNow = b and not route.path
						if close and not route.path then
							me.chargeRoute = false
						end
					else
						-- (swimming at them: it lines its mouth up with them, not its middle - the body stops a head's length short)
						local aim = tp.Position
						if (deepHere or afloat) and dP < NOSE + 4 then
							aim = tp.Position - toP * (NOSE - 1.5)
							if flatDist(aim, position) < 1 then
								cSpd = 0
							end
						end
						local _, b = moveToward(aim, cSpd, dt, close and 4.5 or TURN_RUN, true)
						blockedNow = b
					end
				else
					-- (up off its belly first)
					speed = 0
					chargeStart = position
				end
				-- (not getting any closer - a bank in the way, sliding along it - counts as blocked too; closer counts up and
				-- down too: diving down to them is getting closer)
				local d3 = (tp.Position - mouthNow).Magnitude
				if not me.chargeBest or d3 < me.chargeBest - 0.5 then
					me.chargeBest, me.chargeBestT = d3, stateTime
				elseif stateTime - (me.chargeBestT or 0) > 1.2 and lieK < 0.3 then
					blockedNow = true
				end
				me.chargeBlocked = blockedNow and (me.chargeBlocked or 0) + dt or 0
				if afloat then
					-- (surging through deep water: a powerful paddle, not a gallop)
					if anim.name ~= "Idle" then
						playClip("Idle", 1.3, 0.3)
					end
				else
					playClip("Run", math.clamp(speed / RUN_GROUND, 0.7, RUN_MAX), 0.2)
				end
				lookYawGoal, lookPitchGoal, lookWGoal = 0, -0.1, 0.6
				-- (the mouth where it really is - floating in the water it's well above its feet)
				local mouth = root.CFrame:PointToWorldSpace(Vector3.new(0, -0.5, -NOSE + 0.8))
				local reach = foe.character and mouthReach(mouth, foe, deepHere and 1.5 or 4.5) or math.huge
				-- (the bite: in reach of the mouth, or close in front / to the side - it swings its head round and snaps)
				if reach < BITE_REACH + speed * 0.12 or (vGap < (deepHere and 2.5 or 4) and ((dP < NOSE + 1.5 and off < 0.3) or (dP < NOSE + 2 and off < 0.8))) then
					startBite()
				elseif me.chargeBlocked > 0.8 then
					-- can't get any closer (a steep bank, ...): snaps at them from here if they're nearly in reach; after
					-- being hit it goes round by a way it can go; guarding its water it pulls up with the display - a bluff
					-- charge
					me.chargeBlocked = 0
					if reach < BITE_REACH + 2 then
						startBite()
					elseif not me.chargeRoute then
						me.chargeRoute = true
						me.routeAskT = now
						planRoute(tp.Position)
						chargeStart = position
						me.chargeBest = nil
						stateTime = math.min(stateTime, 1)
					else
						if foe.player then
							coolUntil[foe.player] = now + CHARGE_COOL * 1.4
						end
						setState("alert", "face")
						actionLeft = rng:NextNumber(3, 5)
						playClip("Idle", 1, 0.3)
						-- (the yawn once it has pulled up - alert does it when it's stopped)
						me.wantYawn = true
						me.lastWarn = now
					end
				end
			end
		elseif state == "bite" then
			-- the mouth goes wide and it lunges / snaps (Attack: the head comes up, then forward and down)
			floatGoal = wet and 0.55 or 0
			speed = damp(speed, 0, 3, dt)
			local tp = foe and foe.root
			-- (biting someone under the water: it stays down at their depth)
			if tp and tp.Parent and (deepHere or afloat) then
				me.diveWant = tp.Position.Y - BODY_UP + 0.4
			end
			if tp and tp.Parent then
				local want = flatOf(tp.Position - position)
				-- (a quick swing of the head and body round at them as it snaps, then it follows them more slowly)
				facing = turnToward(facing, want, (stateTime < 0.45 and 5 or 2) * dt)
				if not hitSent and anim.t > 0.55 and anim.t < 0.95 then
					-- (the mouth, with the lunge: the clip throws the head ~1.5 studs forward)
					local mouth = root.CFrame:PointToWorldSpace(Vector3.new(0, -0.5, -NOSE - 1.2))
					if foe.character and mouthReach(mouth, foe, deepHere and 2 or 4.5) < BITE_REACH then
						sendBite(foe)
						bites += 1
						me.lastBiteT = now
					end
				end
			end
			if anim.t >= clips.Attack.length - 0.05 then
				-- (a snap that missed counts too: it backs off before it goes again)
				me.lastBiteT = now
				if foe and foe.player then
					-- (guarding its spot, one bite makes its point: more warning before it goes for them again)
					-- (guarding its water: if they're still there once they're up, it comes again)
					coolUntil[foe.player] = now + (biteBudget > 1 and CHARGE_COOL or 3.5)
				end
				me.attempts = (me.attempts or 0) + 1
				if tp and tp.Parent and ((hitSent and bites < biteBudget) or (biteBudget > 1 and bites < biteBudget and me.attempts < biteBudget + 2)) then
					-- (after being hit it keeps on at them - a missed snap too)
					setState("charge", wet and "surge" or "run")
					chargeStart = position
					playClip("Run", 1, 0.25)
					hitSent = false
				else
					startRetreat(tp and tp.Position or position, WALK_SPEED * 1.4)
				end
			end
		end

		-- ============================================================================================
		-- the body
		-- ============================================================================================
		-- how high it sits: on the ground / the bottom; floating (soaking, surfacing) with the eyes at the surface
		-- (swimming: head up, body a little nose-up, like floating)
		if afloat then
			floatGoal = math.max(floatGoal, 0.8)
		end
		-- (down under the water - diving - the head comes down level with the body: no reaching up for air)
		if deepHere and position.Y < swimTop - 1.5 then
			floatGoal = math.min(floatGoal, 0.2)
		end
		local lift = 0
		floatK = damp(floatK, floatGoal, 1.6, dt)
		if surfaceY and bottomY then
			local floatY = surfaceY + 0.12 - EYE_UP
			-- (standing in water it can stand in, it floats up to the surface; in deep water the swim sets its height)
			if not deepHere then
				lift = math.max(0, floatY - position.Y) * floatK
			end
			-- a gentle bob at the surface (faded in - no step; not down under the water)
			local nearTop = smooth(1 - (floatY - (position.Y + lift)) / 1.5)
			lift += math.sin(clock * 1.1) * 0.07 * smooth((floatK - 0.3) / 0.5) * nearTop
		end
		-- resting at sea it sometimes sinks lower for a while (just the nostrils and eyes out)
		me.sinkK = damp(me.sinkK or 0, (state == "float" and action == "sink") and 1 or 0, 0.8, dt)
		lift -= me.sinkK * 1.1
		lieK = damp(lieK, lieGoal, lieGoal > lieK and 0.9 or 1.3, dt)
		-- the ground under it (tilt with the slope, not in the water)
		do
			local fwd = flatOf(facing)
			local side = fwd:Cross(Vector3.yAxis)
			local gf = groundAt(position.X + fwd.X * 4, position.Z + fwd.Z * 4, position.Y)
			local gb = groundAt(position.X - fwd.X * 4, position.Z - fwd.Z * 4, position.Y)
			local gl = groundAt(position.X + side.X * 2, position.Z + side.Z * 2, position.Y)
			local gr = groundAt(position.X - side.X * 2, position.Z - side.Z * 2, position.Y)
			local up = Vector3.yAxis
			if gf and gb and gl and gr then
				local a = Vector3.new(fwd.X * 8, gf - gb, fwd.Z * 8)
				local b = Vector3.new(side.X * 4, gl - gr, side.Z * 4)
				local n = b:Cross(a)
				if n.Y < 0 then
					n = -n
				end
				if n.Magnitude > 0.01 then
					up = n.Unit
				end
			end
			-- (a steep bank: it leans with it, but no more than ~20 degrees - a heavy body on short legs)
			if up.Y < math.cos(0.35) then
				local h = Vector3.new(up.X, 0, up.Z)
				if h.Magnitude > 1e-3 then
					up = h.Unit * math.sin(0.35) + Vector3.yAxis * math.cos(0.35)
				end
			end
			-- (floating: level, and nose-up a little)
			up = up:Lerp(Vector3.yAxis, floatK)
			if up.Magnitude > 0.01 then
				groundUp = groundUp:Lerp(up.Unit, 1 - math.exp(-5 * dt))
			end
		end
		local up = groundUp.Unit
		local fwd = (facing - up * facing:Dot(up)).Unit
		-- (nose-down as it dives, nose-up as it comes up - eased)
		me.divePitch = damp(me.divePitch or 0, math.clamp((me.vy or 0) * 0.1, -0.45, 0.4), 3, dt)
		position += Space.step(model, position, facing, dt) -- (not inside another animal - 2026-11-29: they walked into each other)
		-- (2026-12-03) never in anything built: a turn / push into a wall undone, head or horns in one - backs off (BuildCover)
		position, facing = require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).keep(model, position, facing, dt)
		fwd = (facing - up * facing:Dot(up)).Unit
		local frame = CFrame.fromMatrix(position, fwd:Cross(up), up, -fwd) * CFrame.Angles(FLOAT_BODY * floatK + me.divePitch, 0, 0)
		renderPos = renderPos:Lerp(position, 1 - math.exp(-16 * dt))
		renderLift = damp(renderLift, lift, 6, dt)
		renderRot = renderRot:Lerp(frame.Rotation, 1 - math.exp(-8 * dt))
		local rootCF = (CFrame.new(renderPos + Vector3.new(0, renderLift, 0)) * renderRot) + Vector3.yAxis * GroundContact.offset(model)
		local cfs = table.create(#parts)
		for i, part in ipairs(parts) do
			cfs[i] = rootCF * offsets[i]
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		local solidNow = lieK < 0.3 and state ~= "bite"
		if solid and solid.CanCollide ~= solidNow then
			solid.CanCollide = solidNow
		end
		me.pos = position
		me.facing = facing
		me.state = state

		-- ============================================================================================
		-- the pose: the clip, then the procedural layers
		-- ============================================================================================
		anim.t += animDt * anim.speed
		anim.prevT += animDt * anim.prevSpeed
		anim.fade = math.min(1, anim.fade + animDt / anim.fadeTime)
		local pose = {}
		if anim.fade < 1 and anim.frozen then
			for k, v in pairs(anim.frozen) do
				pose[k] = v
			end
			sampleClip(clips[anim.name], anim.t, pose, smooth(anim.fade))
		elseif anim.fade < 1 and anim.prevName and clips[anim.prevName] then
			sampleClip(clips[anim.prevName], anim.prevT, pose, 1)
			sampleClip(clips[anim.name], anim.t, pose, smooth(anim.fade))
		else
			sampleClip(clips[anim.name], anim.t, pose, 1)
		end
		-- (the bite clip has its own sharp jaw flick: the jaw comes from the idle instead and the smooth mouth layer below
		-- opens it - one movement, no stutter)
		local jawOverride = anim.name == "Attack" and smooth(anim.fade) or (anim.prevName == "Attack" and 1 - smooth(anim.fade) or 0)
		if jawOverride > 0.001 then
			sampleClip(clips.Idle, clock, pose, jawOverride, JAW_ONLY)
		end
		anim.lastBase = table.clone(pose)
		-- stepping round on the spot: the walk on the legs, as fast as it's turning
		do
			local shown = flatOf(renderRot.LookVector)
			local turn = legLayer.lastFacing and math.abs(signedAngle(legLayer.lastFacing, shown)) / math.max(dt, 1e-3) or 0
			legLayer.lastFacing = shown
			local standing = not (anim.name == "Walk" or anim.name == "Run" or anim.name == "Attack" or lieK > 0.05)
			local stepping = standing and turn > 0.15
			legLayer.k = math.clamp(legLayer.k + (stepping and 5 or -2.5) * dt, 0, 1)
			legLayer.w = smooth(legLayer.k)
			if legLayer.w > 0.01 then
				-- (the stepping eases up to its pace - no sudden flurry of the legs when it swings round)
				legLayer.rate = damp(legLayer.rate or 0.4, math.clamp(turn * 1.6, 0.4, 1.1), 3, dt)
				legLayer.t += animDt * legLayer.rate
				sampleClip(clips.Walk, legLayer.t, pose, legLayer.w, LEGS)
			end
		end
		local function add(name, cf)
			if allBones[name] then
				pose[name] = (pose[name] or CFrame.new()) * cf
			end
		end
		local function rot(name, axis, angle)
			local r = rig[name]
			if r and math.abs(angle) > 1e-4 then
				add(name, CFrame.fromAxisAngle(r[axis], angle))
			end
		end
		-- lying flat: the body comes down, front legs forward, hind legs back (the front goes down first, the hind end
		-- follows; getting up the other way round), chin on the ground
		local lie = smooth(lieK)
		if lie > 0.001 then
			local front = smooth(lieK * 1.25)
			local hind = smooth(lieK * 1.25 - 0.25)
			if rig.Root_M then
				add("Root_M", CFrame.new(rig.Root_M.up * -LIE_DROP * lie))
				rot("Root_M", "side", (front - hind) * -0.08)
			end
			for _, s in ipairs({ "L", "R" }) do
				rot("Shoulder_" .. s, "side", LIE_FRONT[1] * front)
				rot("Elbow_" .. s, "side", LIE_FRONT[2] * front)
				rot("Wrist_" .. s, "side", LIE_FRONT[3] * front)
				rot("Hip_" .. s, "side", LIE_HIND[1] * hind)
				rot("Knee_" .. s, "side", LIE_HIND[2] * hind)
				rot("Ankle_" .. s, "side", LIE_HIND[3] * hind)
			end
		end
		-- swimming / afloat: the legs paddle - a slow stroke, diagonal pairs (front right with hind left): each leg reaches
		-- forward bent, then sweeps back straighter; faster and bigger the faster it goes, a gentle treading when it's
		-- just floating. (Measured on the rig: front leg shoulder/elbow from 0.3/0.3 forward to -0.3/-0.3 back, hind leg
		-- hip/knee from 0.5/-0.5 forward to -1.1/0.3 back.)
		me.swimK = damp(me.swimK or 0, me.afloat and 1 or 0, 3, dt)
		local swim = smooth(me.swimK)
		if swim > 0.01 then
			local pace = math.clamp(speed / 8, 0, 1)
			-- (the stroke's rate and size ease toward the pace - no sudden change of rhythm)
			me.swimRate = damp(me.swimRate or 0.35, 0.35 + pace * 0.75, 2, dt)
			me.swimAmp = damp(me.swimAmp or 0.45, 0.45 + pace * 0.55, 2, dt)
			me.swimPhase = ((me.swimPhase or 0) + dt * me.swimRate) % 1
			local amp = me.swimAmp
			-- (the body rises a little with each stroke and rolls gently with the diagonal pairs)
			if rig.Root_M then
				add("Root_M", CFrame.new(rig.Root_M.up * math.sin(me.swimPhase * math.pi * 4) * 0.07 * swim * amp))
				rot("Root_M", "fwd", math.sin(me.swimPhase * math.pi * 2) * 0.035 * swim * amp)
			end
			-- (the legs come off the walking clip and onto the stroke)
			sampleClip(clips.Idle, clock, pose, swim, LEGS)
			for _, leg in ipairs({ { "R", 0, 0.5 }, { "L", 0.5, 0 } }) do
				local side, frontOff, hindOff = leg[1], leg[2], leg[3]
				local kf = 0.5 + 0.5 * math.sin((me.swimPhase + frontOff) * math.pi * 2) * amp
				local kh = 0.5 + 0.5 * math.sin((me.swimPhase + hindOff) * math.pi * 2) * amp
				rot("Shoulder_" .. side, "side", (-0.3 + 0.6 * kf) * swim)
				rot("Elbow_" .. side, "side", (-0.3 + 0.6 * kf) * swim)
				rot("Hip_" .. side, "side", (-1.1 + 1.6 * kh) * swim)
				rot("Knee_" .. side, "side", (0.3 - 0.8 * kh) * swim)
			end
		end
		-- the yawn / the open mouth: rises to it, holds it wide, closes slowly
		gapeT += dt
		local yawnCurve = 0
		if gapeT < 0.7 then
			yawnCurve = smooth(gapeT / 0.7)
		elseif gapeT < 0.7 + gapeHold then
			yawnCurve = 1
		elseif gapeT < 1.6 + gapeHold then
			yawnCurve = 1 - smooth((gapeT - 0.7 - gapeHold) / 0.9)
		end
		-- the mouth: open for the yawn, for the bite (as the head lunges), parting as a charge closes in; it opens at
		-- most this fast and closes at most that fast - whatever comes next, it never jumps
		local biteOpen = 0
		if state == "bite" and anim.name == "Attack" then
			biteOpen = (anim.t > 0.2 and anim.t < 1.05) and 1 or 0
		elseif state == "charge" and foe and foe.root and flatDist(foe.root.Position, position) < NOSE + 6 then
			biteOpen = 0.5
		end
		local mouthGoal = math.max(yawnCurve, biteOpen)
		-- (a spring: it eases into a move and out of it - no instant start or stop - and never faster than a set speed)
		local function spring(x, v, goal, stiff, maxV)
			local sub = math.max(1, math.ceil(dt / (1 / 60)))
			local h = dt / sub
			for _ = 1, sub do
				v += (stiff * (goal - x) - 2 * math.sqrt(stiff) * v) * h
				v = math.clamp(v, -maxV, maxV)
				x += v * h
			end
			return x, v
		end
		mouthW, me.mouthV = spring(mouthW, me.mouthV or 0, mouthGoal, 45, mouthGoal > mouthW and 2.6 or 1.5)
		-- the yawn's head-up: only for the yawn itself; a charge or bite takes the head down again - smoothly
		local headGoal = (state == "bite" or state == "charge") and 0 or yawnCurve
		yawnHeadW, me.headV = spring(yawnHeadW, me.headV or 0, headGoal, 30, 1.8)
		local gape = math.clamp(yawnHeadW, 0, 1)
		-- the head: looking, grazing / dozing down, floating up, the yawn, the blow when it comes up for air
		lookW += math.clamp(lookWGoal - lookW, -1.5 * dt, 1.5 * dt)
		lookYaw += math.clamp(damp(lookYaw, lookYawGoal, 3, dt) - lookYaw, -1.5 * dt, 1.5 * dt)
		lookPitch += math.clamp(damp(lookPitch, lookPitchGoal, 3, dt) - lookPitch, -1.2 * dt, 1.2 * dt)
		headDown = damp(headDown, headDownGoal, state == "doze" and 0.8 or 2.5, dt)
		blowT += dt
		local blow = blowT < 1 and math.sin(blowT * math.pi) or 0
		local yaw, pitch = lookYaw * lookW, lookPitch * lookW
		pitch += headDown * GRAZE_PITCH * (1 - lie)
		pitch += floatK * FLOAT_NECK * (1 - gape)
		pitch += gape * GAPE_PITCH
		pitch += blow * 0.15
		pitch += lie * LIE_HEAD
		rot("Neck_M", "side", pitch * 0.3)
		rot("Neck1_M", "side", pitch * 0.35)
		rot("Neck2_M", "side", pitch * 0.35)
		rot("Head_M", "side", -floatK * FLOAT_NECK * 0.6 * (1 - gape) + gape * 0.25 - headDown * 0.08)
		rot("Neck_M", "up", yaw * 0.4)
		rot("Neck1_M", "up", yaw * 0.35)
		rot("Head_M", "up", yaw * 0.25)
		-- the jaw: wide for the yawn / bite, cropping grass when it grazes
		if chewing then
			chew = (chew + dt * 1.3) % 1
		end
		local jaw = math.clamp(mouthW, 0, 1) * GAPE_JAW + (chewing and -math.max(0, math.sin(chew * math.pi * 2)) * 0.12 or 0)
		rot("Jaw_M", "side", jaw)
		-- the short tail flicks now and then; the ears flick (fast, in bursts, when it comes up out of the water)
		tailNext -= dt
		if tailNext <= 0 then
			tailNext = rng:NextNumber(3, 9)
			tailSwish = 1
		end
		tailSwish = math.max(0, tailSwish - dt * 1.1)
		local swish = math.sin(clock * 9) * math.sin(math.pi * (1 - tailSwish)) * 0.5
		rot("Tail1_M", "up", swish * 0.6)
		rot("Tail2_M", "up", swish)
		earBurst = math.max(0, earBurst - dt)
		me.earVal = me.earVal or { L = 0, R = 0 }
		for side, sign in pairs({ L = -1, R = 1 }) do
			if earBurst > 0 then
				earFlick[side] = 0.5 + 0.5 * math.sin(clock * 22 + (side == "L" and 0 or 1.3))
			else
				if earFlick[side] <= 0 and rng:NextNumber() < dt * 0.2 then
					earFlick[side] = 1
				end
				earFlick[side] = math.max(0, earFlick[side] - dt * 3)
			end
			-- (eased: a flick starts and stops without a pop)
			me.earVal[side] = damp(me.earVal[side], math.sin(earFlick[side] * math.pi) * 0.35, 20, dt)
			rot("Ear_" .. side, "fwd", me.earVal[side] * sign)
		end
		for name, bone in pairs(allBones) do
			bone.Transform = pose[name] or CFrame.new()
		end

		snd.update(dt, wet, chewing, surfaceY)
		snd.fx(dt, wet, surfaceY)
		local doing = state .. ":" .. action
		if me.doing ~= doing then
			me.doing = doing
			model:SetAttribute("Doing", doing)
		end
	end

	-- the start: in its water if it's near it, else on land (its resting places at sea are worked out meanwhile)
	refreshSea()
	if hasWater and flatDist(me.soak, position) < 6 and inWater() then
		startSoak()
	else
		nextActivity()
	end
	return update, root, function()
		local i = table.find(pod, me)
		if i then
			table.remove(pod, i)
		end
	end
end

-- ============================================================================================
-- every hippo from one loop: every frame within LOD_NEAR studs of the camera, every 2nd frame within LOD_MID, every
-- 4th within LOD_FAR; further away it waits where it is
-- ============================================================================================
local LOD_NEAR, LOD_MID, LOD_FAR = 120, 260, 450
local running = {}

local function tryStart(m)
	if running[m] or not m:IsA("Model") then
		return
	end
	-- (its own start: put back while still starting, the newer start owns it - two ran for one animal, 2026-11-29)
	local token = { starting = true }
	running[m] = token
	task.spawn(function()
		local ok, update, root, stop = pcall(startHippo, m)
		if not ok then
			warn("HippoBrain: " .. m:GetFullName() .. ": " .. tostring(update))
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

local function stopHippo(m)
	local c = running[m]
	running[m] = nil
	if c and c.stop then
		c.stop()
	end
end

for _, m in ipairs(CollectionService:GetTagged("Hippo")) do
	tryStart(m)
end
CollectionService:GetInstanceAddedSignal("Hippo"):Connect(tryStart)
CollectionService:GetInstanceRemovedSignal("Hippo"):Connect(stopHippo)
-- (UPDATE 140: this screen takes the hippos over - each starts again from where it is now, AnimalSync)
AnimalSync.onGain("Hippo", function()
	for m in pairs(running) do
		stopHippo(m)
		AnimalSync.cleanLocal(m)
	end
	for _, m in ipairs(CollectionService:GetTagged("Hippo")) do
		tryStart(m)
	end
end)

local frame = 0
-- (one stopped by an error, or whose body came in late: started again - 2026-11-29, it stood frozen for good)
local rescanAt = 2
RunService.PreRender:Connect(function(dt)
	rescanAt -= dt
	if rescanAt <= 0 then
		rescanAt = 2
		for _, m in ipairs(CollectionService:GetTagged("Hippo")) do
			if not running[m] and m.Parent and m:FindFirstChildWhichIsA("MeshPart") then
				tryStart(m)
			end
		end
	end
	frame += 1
	now += math.min(dt, 0.35)
	refreshIgnore(dt)
	local camera = workspace.CurrentCamera
	local camPos = camera and camera.CFrame.Position or Vector3.zero
	-- (UPDATE 140: only on the screen that runs this species - AnimalSync; the LOD by the nearest player too, not just
	-- this camera: it runs them for everyone)
	local syncOwned = AnimalSync.owns("Hippo")
	for m, c in pairs(running) do
		if c.update then
			if not m.Parent or not c.root.Parent then
				stopHippo(m)
			elseif syncOwned then
				local d = AnimalSync.near(c.root.Position, camPos)
				local every = d < LOD_NEAR and 1 or (d < LOD_MID and 2 or (d < LOD_FAR and 4 or 0))
				c.acc += dt
				if every == 0 then
					c.acc = 0
				elseif (frame + c.stagger) % every == 0 then
					local ok, err = pcall(c.update, c.acc)
					c.acc = 0
					if not ok then
						warn("HippoBrain: " .. m:GetFullName() .. ": " .. tostring(err))
						stopHippo(m)
					end
				end
			end
		end
	end
end)
