-- PlayerWaterFx: ONE client script (LocalScript in StarterPlayer > StarterPlayerScripts) - water effects for every
-- player's character (2026-11-22). Same "fresh splash" look as the walrus / whale (thin white jets, fine drops, a white
-- core, foam on the water, mist, ripple rings, drips - built-in textures, no images), sized for a person.
--
--   jumping / falling into water  - a splash where the body hits the surface, bigger the faster it comes down
--   wading into deep water         - a ring and a little foam where it goes in
--   walking in shallow water       - a splash at each foot as it comes down into the water, white bits round the legs
--   swimming                       - as a real swimmer (2026-11-29 - no line behind): water parting white at the
--                                    sides of the head as it pushes through, a splash where each hand goes into the
--                                    water at the front of its stroke, water thrown off it as it comes out at the hip,
--                                    and the kick churning the water behind the feet into white bubbly boil that
--                                    spreads and breaks up, with a little spray now and then
--   floating still                 - slow rings spreading round the body
--   jumping out / climbing out     - spray thrown up as it leaves, then water dripping off it for a moment
--
-- Every effect sits on the water surface itself (found with a ray at that spot each time), never in mid-air or on land.
-- Only within FX_RANGE of the camera. Nothing is cut by the water or the waves (2026-11-29): the effects at the surface
-- are drawn a little toward the camera (ZOffset), the splash column is gone by the time it's back down at the water, and
-- the mist floats up off it.

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local FX_RANGE = 160
local rng = Random.new()
local now = 0

-- ============================================================================================
-- the particle emitters: for each effect and each size a few emitters, each one moved to where a puff is wanted and
-- emitted there. (An emitter moved again within a frame or so of emitting loses where its last puff was - so a puff
-- never reuses an emitter that emitted in the last 0.12 s - and an emitter's size is set once when it's made: changing
-- it would resize the puffs it already put out.)
-- ZOffset: each kind is drawn that many studs toward the camera (the same size on screen) - so a puff at the surface
-- and the flat foam / rings show whole over the water and the wave crests instead of being cut by them.
-- ============================================================================================
local HFX = {}
do
	local function make(name, props)
		return { name = name, props = props, size = props.Size, pools = {} }
	end
	local NS, NK = NumberSequence.new, NumberSequenceKeypoint.new
	local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
	-- foam ("WetScreen textures/lace.js"): four ragged, lacy patches of bubbles in a 2 x 2 flipbook - each particle shows
	-- one of them at random and keeps it (frame rate 0)
	local function lace(props)
		props.Texture = "rbxassetid://126067312778918"
		props.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
		props.FlipbookMode = Enum.ParticleFlipbookMode.Loop
		props.FlipbookFramerate = NumberRange.new(0)
		props.FlipbookStartRandom = true
		return props
	end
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
		ZOffset = 0.25,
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
		ZOffset = 0.2,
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
		Acceleration = Vector3.new(0, -28, 0),
		Drag = 0.2,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-40, 40),
		ZOffset = 1.6,
	})
	-- foam: a white lacy patch lying on the water, spreading and thinning out
	HFX.foam = make("Foam", lace({
		Color = ColorSequence.new(Color3.fromRGB(245, 250, 252)),
		LightEmission = 0.1,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Size = NS({ NK(0, 3), NK(1, 10) }),
		Transparency = NS({ NK(0, 0.15), NK(0.5, 0.45), NK(1, 1) }),
		Lifetime = NumberRange.new(1.4, 2),
		Speed = NumberRange.new(0.01),
		SpreadAngle = Vector2.new(0, 0),
		Rotation = NumberRange.new(0, 360),
		ZOffset = 0.35,
	}))
	-- boil: the kick's churn behind the feet - white bubbly foam, each patch a different size, spreading and breaking
	-- up within a second
	HFX.boil = make("Boil", lace({
		Color = ColorSequence.new(Color3.fromRGB(248, 252, 255)),
		LightEmission = 0.05,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Size = NS({ NK(0, 1.1, 0.35), NK(1, 2.4, 0.6) }),
		Transparency = NS({ NK(0, 0.3), NK(0.25, 0.4), NK(0.7, 0.78), NK(1, 1) }),
		Lifetime = NumberRange.new(0.6, 1),
		Speed = NumberRange.new(0.01),
		SpreadAngle = Vector2.new(0, 0),
		Rotation = NumberRange.new(0, 360),
		ZOffset = 0.35,
	}))
	-- ruffle: small white bits where the water parts round the head / the legs pushing through it
	HFX.ruffle = make("Ruffle", lace({
		Color = ColorSequence.new(Color3.fromRGB(248, 252, 255)),
		LightEmission = 0.05,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Size = NS({ NK(0, 0.45, 0.15), NK(1, 0.95, 0.25) }),
		Transparency = NS({ NK(0, 0.35), NK(0.5, 0.6), NK(1, 1) }),
		Lifetime = NumberRange.new(0.3, 0.5),
		Speed = NumberRange.new(0.01),
		SpreadAngle = Vector2.new(0, 0),
		Rotation = NumberRange.new(0, 360),
		ZOffset = 0.12,
	}))
	-- mist: a soft cloud that hangs a moment, drifting up off the water
	HFX.mist = make("Mist", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(235, 242, 247)),
		LightEmission = 0,
		Size = NS({ NK(0, 2), NK(1, 5.5) }),
		Transparency = NS({ NK(0, 0.6), NK(0.5, 0.8), NK(1, 1) }),
		Lifetime = NumberRange.new(1, 1.6),
		SpreadAngle = Vector2.new(70, 70),
		Acceleration = Vector3.new(0, 1.2, 0),
		Drag = 2.5,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-30, 30),
		ZOffset = 2,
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
		ZOffset = 0.35,
	})
	-- drips running off a wet body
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
	-- a free emitter of this effect at this size (sizes in steps of 0.04; up to 6 emitters per size)
	local function slotFor(f, scale)
		local q = math.max(0.04, math.floor(scale * 25 + 0.5) / 25)
		local pool = f.pools[q]
		if not pool then
			pool = {}
			f.pools[q] = pool
		end
		local clock = os.clock()
		local oldest
		for _, slot in ipairs(pool) do
			if clock - slot.t >= 0.12 then
				return slot
			end
			if not oldest or slot.t < oldest.t then
				oldest = slot
			end
		end
		if #pool >= 6 then
			return oldest
		end
		local att = Instance.new("Attachment")
		att.Name = "PlayerWaterFx_" .. f.name .. "_" .. q
		local e = Instance.new("ParticleEmitter")
		e.Enabled = false
		for k, v in pairs(f.props) do
			e[k] = v
		end
		e.Size = q ~= 1 and scaled(f.size, q) or f.size
		e.Parent = att
		att.Parent = workspace.Terrain
		local slot = { att = att, e = e, t = -1 }
		table.insert(pool, slot)
		return slot
	end
	-- emit n particles of a kind at a spot (scale: size; speed: min, max; dir: the way they're thrown, default up;
	-- life: how long they live, default the kind's own)
	function HFX.emit(kind, at, n, scale, smin, smax, dir, life)
		local f = HFX[kind]
		local cam = workspace.CurrentCamera
		if not f or n <= 0 or (cam and (cam.CFrame.Position - at).Magnitude > FX_RANGE) then
			return
		end
		local slot = slotFor(f, scale or 1)
		slot.t = os.clock()
		slot.att.WorldCFrame = dir and CFrame.lookAt(at, at + dir) * CFrame.Angles(-math.pi / 2, 0, 0) or CFrame.new(at)
		if smin then
			slot.e.Speed = NumberRange.new(smin, smax or smin)
		end
		slot.e.Lifetime = life or f.props.Lifetime
		slot.e:Emit(math.floor(n + 0.5))
	end
end

-- ============================================================================================
-- the water surface at a spot: a ray down onto the terrain's water from above (a ray that starts under the surface
-- doesn't see it). nil = no water there.
-- ============================================================================================
local waterRay = RaycastParams.new()
waterRay.FilterType = Enum.RaycastFilterType.Include
waterRay.FilterDescendantsInstances = { workspace.Terrain }
waterRay.IgnoreWater = false

local function surfaceAt(x, z, fromY)
	local hit = workspace:Raycast(Vector3.new(x, fromY + 12, z), Vector3.new(0, -40, 0), waterRay)
	if hit and hit.Material == Enum.Material.Water then
		return hit.Position.Y
	end
	return nil
end

-- the surface at a spot near something in the water whose own surface is s: nil if there's no water there, or it's
-- other water at another level (a step in the water, the sea below a cliff)
local function surfNear(x, z, s)
	local sp = surfaceAt(x, z, s)
	if sp and math.abs(sp - s) < 1.5 then
		return sp
	end
	return nil
end

-- (just above the water - higher floats visibly from a low camera; the flat effects are drawn a little toward the
-- camera as well (ZOffset), which clears the wave crests without lifting them)
local LIFT = workspace.Terrain.WaterWaveSize * 0.7 + 0.04

-- how long something thrown straight up at v studs/s takes to come back down to where it started (g: its fall, drag:
-- the emitter's Drag; stepped 1/60 s) - a splash lives just that long, so none of it sinks under the water and shows
-- half
local function backDown(v, g, drag)
	local y, t = 0, 0
	repeat
		v -= (g + v * drag * math.log(2)) / 60
		y += v / 60
		t += 1 / 60
	until y <= 0 or t > 2
	return t
end

-- ============================================================================================
-- the effects
-- ============================================================================================
local FX = {}

-- a body hitting the water (k: 0.4 a short drop .. 2 a big one)
function FX.bigSplash(x, s, z, k)
	local at = Vector3.new(x, s, z)
	HFX.emit("ring", at + Vector3.new(0, LIFT, 0), 1, 0.3 + 0.18 * k)
	HFX.emit("ring", at + Vector3.new(0, LIFT + 0.01, 0), 1, 0.18 + 0.1 * k)
	HFX.emit("foam", at + Vector3.new(0, LIFT + 0.02, 0), 2 + 2 * k, 0.18 + 0.12 * k)
	-- (the column: its puffs start whole above the water and are gone as they come back down to it - timed on the middle
	-- speed thrown 18 degrees out; the slower ones end just at the surface, the faster ones fade out above it)
	local sc = 0.3 + 0.15 * k
	local life = backDown((5.5 + 4.5 * k) * 0.95, 28, 0.2)
	HFX.emit("sheet", at + Vector3.new(0, 0.1 + 0.7 * sc, 0), 5 + 8 * k, sc, 4 + 3 * k, 7 + 6 * k, nil, NumberRange.new(life * 0.85, life))
	HFX.emit("jet", at + Vector3.new(0, 0.2, 0), 12 + 22 * k, 0.45 + 0.15 * k, 8 + 4 * k, 13 + 8 * k)
	HFX.emit("drop", at + Vector3.new(0, 0.2, 0), 14 + 24 * k, 0.6 + 0.2 * k, 6 + 3 * k, 11 + 7 * k)
	HFX.emit("mist", at + Vector3.new(0, 0.4 + 1.6 * (0.3 + 0.1 * k), 0), 1 + 2 * k, 0.3 + 0.1 * k, 1, 3)
end

-- a hand going into the water at the front of a stroke (a little splash and foam - no ring: it read as a round
-- donut on the water, 2026-11-29)
function FX.handIn(x, s, z, k)
	local at = Vector3.new(x, s, z)
	HFX.emit("foam", at + Vector3.new(0, LIFT + 0.02, 0), 1, 0.14 + 0.05 * k)
	HFX.emit("jet", at + Vector3.new(0, 0.1, 0), 3 + 3 * k, 0.35, 5, 9)
	HFX.emit("drop", at + Vector3.new(0, 0.1, 0), 6 + 5 * k, 0.55, 3, 7)
end

-- a hand coming out at the hip: water thrown off it
function FX.handOut(hand, x, s, z)
	HFX.emit("drop", Vector3.new(x, s + 0.1, z), 3, 0.4, 2, 4)
	HFX.emit("drip", hand, 3, 0.9)
end

-- a kick at the surface: a little spray
function FX.kick(x, s, z)
	HFX.emit("drop", Vector3.new(x, s + 0.05, z), 4, 0.4, 2, 5)
end

-- the kick's churn: a patch of white bubbly boil on the water
function FX.boil(x, s, z, k)
	HFX.emit("boil", Vector3.new(x, s + LIFT, z), 1, 0.75 + 0.35 * math.min(k, 1))
end

-- water parting white round something pushing through it (the head, the legs)
function FX.ruffle(x, s, z, k)
	HFX.emit("ruffle", Vector3.new(x, s + LIFT, z), 1, 0.8 + 0.4 * math.min(k, 1))
end

-- a foot coming down into shallow water
function FX.footIn(x, s, z, k)
	local at = Vector3.new(x, s, z)
	HFX.emit("ring", at + Vector3.new(0, LIFT, 0), 1, 0.12 + 0.05 * k)
	HFX.emit("drop", at + Vector3.new(0, 0.05, 0), 3 + 4 * k, 0.4, 2 + k, 4 + 2 * k)
	HFX.emit("foam", at + Vector3.new(0, LIFT + 0.02, 0), 1, 0.07 + 0.03 * k)
end

-- the wake: foam lying on the water at a point
function FX.wake(x, s, z, k)
	HFX.emit("foam", Vector3.new(x, s + LIFT + 0.02, z), 2, 0.12 + 0.08 * k)
end

-- a slow ring spreading round something still in the water
function FX.ring(x, s, z, size)
	HFX.emit("ring", Vector3.new(x, s + LIFT, z), 1, size)
end

-- leaving the water upward (jumping out): spray thrown up
function FX.leave(x, s, z, k)
	local at = Vector3.new(x, s, z)
	HFX.emit("ring", at + Vector3.new(0, LIFT, 0), 1, 0.22 + 0.06 * k)
	HFX.emit("foam", at + Vector3.new(0, LIFT + 0.02, 0), 1, 0.12)
	HFX.emit("jet", at + Vector3.new(0, 0.2, 0), 5 + 5 * k, 0.35, 5, 9)
	HFX.emit("drop", at + Vector3.new(0, 0.2, 0), 8 + 8 * k, 0.5, 4, 8)
end

-- ============================================================================================
-- each character
-- ============================================================================================
local tracked = {}

local function track(char)
	if tracked[char] then
		return
	end
	tracked[char] = { char = char, hands = {}, feet = {}, nextWake = 0, nextRing = 0, nextKick = 0, kickSide = 1, nextBoil = 0, nextRuffle = 0, ruffleSide = 1, dripUntil = 0, nextDrip = 0, wetLegsUntil = 0 }
	char.AncestryChanged:Connect(function(_, parent)
		if not parent then
			tracked[char] = nil
		end
	end)
end

local LIMBS = {
	hands = { R = { "RightHand", "Right Arm" }, L = { "LeftHand", "Left Arm" } },
	feet = { R = { "RightFoot", "Right Leg" }, L = { "LeftFoot", "Left Leg" } },
}
-- the end of a limb (a hand / a foot): the bottom of the part along its length
local function limbEnd(char, names)
	local p = char:FindFirstChild(names[1]) or char:FindFirstChild(names[2])
	if not p then
		return nil
	end
	return p.Position - p.CFrame.UpVector * (p.Size.Y * 0.5)
end

local function update(me, dt)
	local char = me.char
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then
		return
	end
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - root.Position).Magnitude > FX_RANGE then
		me.wasSwim, me.lastVY = nil, nil
		return
	end
	local state = hum:GetState()
	local swim = state == Enum.HumanoidStateType.Swimming
	local vel = root.AssemblyLinearVelocity
	local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local k = math.clamp(speed / 16, 0, 1.5)
	local rp = root.Position
	local s = surfaceAt(rp.X, rp.Z, rp.Y)
	local lastVY = me.lastVY or 0

	-- (into the water from the air: a splash; wading in: a ring)
	if swim and me.wasSwim == false and s and math.abs(rp.Y - s) < 3 then
		if lastVY < -6 then
			FX.bigSplash(rp.X, s, rp.Z, math.clamp(-lastVY / 30, 0.4, 2))
		else
			FX.ring(rp.X, s, rp.Z, 0.3)
			FX.wake(rp.X, s, rp.Z, 0.6)
		end
	end
	-- (out of the water: spray if it jumps out, and the body drips for a moment either way)
	if me.wasSwim and not swim then
		if s and vel.Y > 4 then
			FX.leave(rp.X, s, rp.Z, math.clamp(vel.Y / 30, 0.3, 1.5))
		end
		me.dripUntil = now + 1.8
	end

	-- feet: shallow water (not swimming, the water over the feet)
	local feetIn = false
	if not swim and s then
		for side, names in pairs(LIMBS.feet) do
			local foot = limbEnd(char, names)
			local f = me.feet[side] or {}
			me.feet[side] = f
			if foot then
				local fs = surfNear(foot.X, foot.Z, s)
				if fs and foot.Y < fs + 0.1 and fs - foot.Y < 4 then
					feetIn = true
					-- (coming down into it: a splash where the foot goes in - a hard landing is a big one)
					if f.y and f.y > fs + 0.05 and foot.Y <= fs + 0.05 and now >= (f.wait or 0) then
						f.wait = now + 0.25
						if lastVY < -10 and not me.landed then
							me.landed = true
							FX.bigSplash(foot.X, fs, foot.Z, math.clamp(-lastVY / 40, 0.3, 1))
						else
							FX.footIn(foot.X, fs, foot.Z, math.min(1, k + 0.3))
						end
					end
				end
				f.y = foot.Y
			else
				f.y = nil
			end
		end
		if feetIn then
			me.wetLegsUntil = now + 0.9
			-- (walking through it: the water parting white round the legs; standing in it: a slow ring now and then)
			if speed > 2 then
				if now >= me.nextRuffle then
					me.nextRuffle = now + rng:NextNumber(0.06, 0.1)
					local fwd = Vector3.new(vel.X, 0, vel.Z).Unit
					local p = rp + fwd * 0.3 + Vector3.new(-fwd.Z, 0, fwd.X) * rng:NextNumber(-0.7, 0.7)
					local ws = surfNear(p.X, p.Z, s)
					if ws then
						FX.ruffle(p.X, ws, p.Z, k)
					end
				end
			elseif now >= me.nextRing then
				me.nextRing = now + 1.8
				FX.ring(rp.X, s, rp.Z, 0.12)
			end
		end
	end
	if state ~= Enum.HumanoidStateType.Freefall then
		me.landed = false
	end

	-- swimming
	if swim and s and math.abs(rp.Y - s) < 3 then
		if speed > 2 then
			-- the hands: into the water at the front of the stroke (moving down through the body's plane, well ahead
			-- of the hips), out at the hip (moving back up through it)
			for side, names in pairs(LIMBS.hands) do
				local hand = limbEnd(char, names)
				local h = me.hands[side] or {}
				me.hands[side] = h
				if hand then
					local lp = root.CFrame:PointToObjectSpace(hand)
					-- (either sign is enough: the stroke's shape, or the hand itself crossing the surface; one splash
					-- per entry / exit - each hand waits 0.35 s before the next)
					if h.z and math.abs(hand.Y - s) < 2.5 and now >= (h.wait or 0) then
						local down = (h.z > 0 and lp.Z <= 0 and lp.Y > 1.5) or (h.y > s and hand.Y <= s and lp.Y > 1)
						local up = (h.z < 0 and lp.Z >= 0 and lp.Y < 1.2) or (h.y < s and hand.Y >= s and lp.Y < 1.2)
						local hs = (down or up) and surfNear(hand.X, hand.Z, s)
						if down and hs then
							h.wait = now + 0.35
							FX.handIn(hand.X, hs, hand.Z, k)
						elseif up and hs then
							h.wait = now + 0.35
							FX.handOut(hand, hand.X, hs, hand.Z)
						end
					end
					h.z, h.y = lp.Z, hand.Y
				end
			end
			local fwd = Vector3.new(vel.X, 0, vel.Z).Unit
			local across = Vector3.new(-fwd.Z, 0, fwd.X)
			-- (2026-12-05, user: "when i look in water or i go in water i lag": the boil and the bow wave right in front of
			-- a camera a stud or two off filled the screen with see-through puffs, ~30 a second. A camera this close:
			-- half as many, a little smaller)
			local cam = workspace.CurrentCamera
			local camNear = cam and (cam.CFrame.Position - rp).Magnitude < 12
			local spread, kk = camNear and 2 or 1, camNear and k * 0.8 or k
			-- the kick: it churns the water behind the feet into white bubbly boil - patches close together, each
			-- somewhere a little different, turned any way, so it's one broken patch that spreads and dissolves behind
			-- (not a line, not a row); now and then a foot breaks the surface - a little spray
			if now >= me.nextBoil then
				me.nextBoil = now + rng:NextNumber(0.05, 0.09) * spread
				local p = rp - fwd * rng:NextNumber(1.6, 2.6) + across * rng:NextNumber(-0.55, 0.55)
				local bs = surfNear(p.X, p.Z, s)
				if bs then
					FX.boil(p.X, bs, p.Z, kk)
				end
			end
			if now >= me.nextKick then
				me.nextKick = now + rng:NextNumber(0.25, 0.45)
				me.kickSide = -me.kickSide
				local foot = limbEnd(char, me.kickSide > 0 and LIMBS.feet.R or LIMBS.feet.L)
				local ks = foot and surfNear(foot.X, foot.Z, s)
				if ks and math.abs(foot.Y - ks) < 1.6 then
					FX.kick(foot.X, ks, foot.Z)
				end
			end
			-- the head pushing through: the water parting white at its sides (the bow wave), left behind along the body
			local head = char:FindFirstChild("Head")
			if head and now >= me.nextRuffle and math.abs(head.Position.Y - s) < 1.6 then
				me.nextRuffle = now + rng:NextNumber(0.05, 0.08) * spread
				me.ruffleSide = -me.ruffleSide
				local p = head.Position + fwd * 0.15 + across * me.ruffleSide * rng:NextNumber(0.6, 0.9)
				local hs = surfNear(p.X, p.Z, s)
				if hs then
					FX.ruffle(p.X, hs, p.Z, kk)
				end
			end
		else
			me.hands = {}
			-- floating still: slow rings spreading round the body
			if now >= me.nextRing then
				me.nextRing = now + rng:NextNumber(1.3, 1.9)
				local rx, rz = rp.X + rng:NextNumber(-0.3, 0.3), rp.Z + rng:NextNumber(-0.3, 0.3)
				local rs = surfNear(rx, rz, s)
				if rs then
					FX.ring(rx, rs, rz, 0.28)
				end
			end
		end
	else
		me.hands = {}
	end

	-- dripping: the body just out of the water, or the legs just out of shallow water
	if not swim and now >= me.nextDrip and (now < me.dripUntil or now < me.wetLegsUntil and not feetIn) then
		me.nextDrip = now + 0.07
		local whole = now < me.dripUntil
		local fade = whole and math.clamp((me.dripUntil - now) / 1.8, 0, 1) or 0.5
		local parts = whole and { "Torso", "UpperTorso", "Right Arm", "Left Arm", "RightHand", "LeftHand", "Right Leg", "Left Leg", "RightFoot", "LeftFoot" } or { "Right Leg", "Left Leg", "RightFoot", "LeftFoot" }
		local p = char:FindFirstChild(parts[rng:NextInteger(1, #parts)])
		if p and rng:NextNumber() < 0.4 + 0.6 * fade then
			local at = p.Position - p.CFrame.UpVector * (p.Size.Y * 0.5) + Vector3.new(rng:NextNumber(-0.3, 0.3), 0, rng:NextNumber(-0.3, 0.3))
			HFX.emit("drip", at, 1, 0.9)
		end
	end

	me.wasSwim = swim
	me.lastVY = vel.Y
end

local function watchPlayer(player)
	if player.Character then
		track(player.Character)
	end
	player.CharacterAdded:Connect(track)
end
for _, p in ipairs(Players:GetPlayers()) do
	watchPlayer(p)
end
Players.PlayerAdded:Connect(watchPlayer)

RunService.PreRender:Connect(function(dt)
	now += dt
	for _, me in pairs(tracked) do
		local ok, err = pcall(update, me, dt)
		if not ok then
			warn("PlayerWaterFx: " .. tostring(err))
		end
	end
end)
