local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Pose = require(ReplicatedStorage:WaitForChild("BucketPose"))
local remote = ReplicatedStorage:WaitForChild("BucketEvent")
local player = Players.LocalPlayer

local REACH = 10
local SPEED = 28
local GRAVITY = 60
local MINE = { action = nil, since = 0, kind = nil }
shared.Bucket = MINE

local acts = {}
local states = {}

local NS, NK = NumberSequence.new, NumberSequenceKeypoint.new
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local fxPart = Instance.new("Part")
fxPart.Name = "BucketFx"
fxPart.Anchored = true
fxPart.CanCollide = false
fxPart.CanQuery = false
fxPart.CanTouch = false
fxPart.Transparency = 1
fxPart.Size = Vector3.one * 0.2
fxPart.Parent = workspace

local function emitter(name, props)
	local att = Instance.new("Attachment")
	att.Name = name
	att.Parent = fxPart
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Texture = SMOKE
	e.EmissionDirection = Enum.NormalId.Front
	for k, v in pairs(props) do
		e[k] = v
	end
	e.Parent = att
	return e
end

local function lace(props)
	props.Texture = "rbxassetid://126067312778918"
	props.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
	props.FlipbookMode = Enum.ParticleFlipbookMode.Loop
	props.FlipbookFramerate = NumberRange.new(0)
	props.FlipbookStartRandom = true
	return props
end

local WATER = Color3.fromRGB(236, 245, 252)
local WATER_CORE = Color3.fromRGB(222, 236, 247)
local SAND = Color3.fromRGB(222, 199, 150)
local SAND_DARK = Color3.fromRGB(196, 170, 118)
local SAND_DUST = Color3.fromRGB(214, 192, 148)

local function flat(props)
	props.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	props.EmissionDirection = Enum.NormalId.Top
	props.Speed = NumberRange.new(0.01)
	props.SpreadAngle = Vector2.new(0, 0)
	props.Rotation = NumberRange.new(0, 360)
	return props
end

local FX = {
	waterCore = emitter("WaterCore", {
		Color = ColorSequence.new(WATER_CORE),
		LightEmission = 0.1,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NS(-2.5),
		Size = NS({ NK(0, 0.55), NK(0.5, 0.45), NK(1, 0.2) }),
		Transparency = NS({ NK(0, 0.1), NK(0.7, 0.25), NK(1, 1) }),
		Lifetime = NumberRange.new(0.6, 0.85),
		Speed = NumberRange.new(SPEED - 2, SPEED + 2),
		SpreadAngle = Vector2.new(5, 5),
		Acceleration = Vector3.new(0, -GRAVITY, 0),
		Drag = 0.15,
		ZOffset = 0.3,
	}),
	waterJet = emitter("WaterJet", {
		Color = ColorSequence.new(WATER),
		LightEmission = 0.15,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NS(-2),
		Size = NS({ NK(0, 0.32), NK(1, 0.12) }),
		Transparency = NS({ NK(0, 0.05), NK(0.8, 0.2), NK(1, 1) }),
		Lifetime = NumberRange.new(0.55, 0.8),
		Speed = NumberRange.new(SPEED - 5, SPEED + 3),
		SpreadAngle = Vector2.new(10, 10),
		Acceleration = Vector3.new(0, -GRAVITY, 0),
		Drag = 0.2,
		ZOffset = 0.25,
	}),
	waterDrop = emitter("WaterDrop", {
		Color = ColorSequence.new(Color3.new(1, 1, 1)),
		LightEmission = 0.15,
		Size = NS({ NK(0, 0.18, 0.05), NK(1, 0.08) }),
		Transparency = NS({ NK(0, 0), NK(0.8, 0.2), NK(1, 1) }),
		Lifetime = NumberRange.new(0.6, 0.9),
		Speed = NumberRange.new(SPEED - 11, SPEED),
		SpreadAngle = Vector2.new(18, 18),
		Acceleration = Vector3.new(0, -GRAVITY, 0),
		Drag = 0.3,
		ZOffset = 0.2,
	}),
	splashJet = emitter("SplashJet", {
		Color = ColorSequence.new(WATER),
		LightEmission = 0.15,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NS(-2),
		Size = NS({ NK(0, 0.3), NK(1, 0.12) }),
		Transparency = NS({ NK(0, 0), NK(0.7, 0.15), NK(1, 1) }),
		Lifetime = NumberRange.new(0.3, 0.55),
		Speed = NumberRange.new(7, 14),
		SpreadAngle = Vector2.new(50, 50),
		Acceleration = Vector3.new(0, -60, 0),
		Drag = 0.3,
		ZOffset = 0.25,
	}),
	splashDrop = emitter("SplashDrop", {
		Color = ColorSequence.new(Color3.new(1, 1, 1)),
		LightEmission = 0.15,
		Size = NS({ NK(0, 0.15, 0.04), NK(1, 0.08) }),
		Transparency = NS({ NK(0, 0), NK(0.8, 0.2), NK(1, 1) }),
		Lifetime = NumberRange.new(0.4, 0.75),
		Speed = NumberRange.new(5, 11),
		SpreadAngle = Vector2.new(70, 70),
		Acceleration = Vector3.new(0, -50, 0),
		Drag = 0.4,
		ZOffset = 0.2,
	}),
	foam = emitter("Foam", lace(flat({
		Color = ColorSequence.new(Color3.fromRGB(245, 250, 252)),
		LightEmission = 0.1,
		Size = NS({ NK(0, 0.8, 0.2), NK(1, 2.6, 0.5) }),
		Transparency = NS({ NK(0, 0.1), NK(0.5, 0.4), NK(1, 1) }),
		Lifetime = NumberRange.new(1.2, 1.7),
		ZOffset = 0.35,
	}))),
	boil = emitter("Boil", lace(flat({
		Color = ColorSequence.new(Color3.fromRGB(248, 252, 255)),
		LightEmission = 0.05,
		Size = NS({ NK(0, 0.6, 0.15), NK(1, 1.4, 0.3) }),
		Transparency = NS({ NK(0, 0.3), NK(0.25, 0.4), NK(0.7, 0.78), NK(1, 1) }),
		Lifetime = NumberRange.new(0.6, 1),
		ZOffset = 0.35,
	}))),
	seaJet = emitter("SeaJet", {
		Color = ColorSequence.new(Color3.fromRGB(240, 247, 252)),
		LightEmission = 0.15,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NS(-2),
		Size = NS({ NK(0, 0.17), NK(1, 0.07) }),
		Transparency = NS({ NK(0, 0), NK(0.7, 0.15), NK(1, 1) }),
		Lifetime = NumberRange.new(0.3, 0.5),
		Speed = NumberRange.new(5, 9),
		SpreadAngle = Vector2.new(35, 35),
		Acceleration = Vector3.new(0, -60, 0),
		Drag = 0.3,
		ZOffset = 0.25,
	}),
	seaDrop = emitter("SeaDrop", {
		Color = ColorSequence.new(Color3.new(1, 1, 1)),
		LightEmission = 0.15,
		Size = NS({ NK(0, 0.1, 0.03), NK(1, 0.06) }),
		Transparency = NS({ NK(0, 0), NK(0.8, 0.2), NK(1, 1) }),
		Lifetime = NumberRange.new(0.4, 0.7),
		Speed = NumberRange.new(4, 8),
		SpreadAngle = Vector2.new(55, 55),
		Acceleration = Vector3.new(0, -50, 0),
		Drag = 0.4,
		ZOffset = 0.2,
	}),
	silt = emitter("Silt", lace(flat({
		Color = ColorSequence.new(Color3.fromRGB(218, 196, 146)),
		LightEmission = 0,
		Size = NS({ NK(0, 0.8, 0.2), NK(0.3, 1.8, 0.3), NK(1, 2.8, 0.4) }),
		Transparency = NS({ NK(0, 0.05), NK(0.4, 0.3), NK(1, 1) }),
		Lifetime = NumberRange.new(2, 2.8),
		ZOffset = 0.3,
	}))),
	sandClump = emitter("SandClump", {
		Color = ColorSequence.new(SAND_DARK),
		LightEmission = 0,
		Size = NS({ NK(0, 0.22, 0.06), NK(1, 0.17, 0.05) }),
		Transparency = NS({ NK(0, 0), NK(0.85, 0), NK(1, 1) }),
		Lifetime = NumberRange.new(0.6, 0.85),
		Speed = NumberRange.new(SPEED - 3, SPEED + 1),
		SpreadAngle = Vector2.new(5, 5),
		Acceleration = Vector3.new(0, -GRAVITY, 0),
		Drag = 0.1,
		Rotation = NumberRange.new(0, 360),
	}),
	sandGrain = emitter("SandGrain", {
		Color = ColorSequence.new(SAND),
		LightEmission = 0,
		Size = NS({ NK(0, 0.13, 0.04), NK(1, 0.1, 0.03) }),
		Transparency = NS({ NK(0, 0), NK(0.85, 0), NK(1, 1) }),
		Lifetime = NumberRange.new(0.55, 0.85),
		Speed = NumberRange.new(SPEED - 8, SPEED + 2),
		SpreadAngle = Vector2.new(12, 12),
		Acceleration = Vector3.new(0, -GRAVITY, 0),
		Drag = 0.2,
	}),
	sandDust = emitter("SandDust", {
		Color = ColorSequence.new(SAND_DUST),
		LightEmission = 0,
		Size = NS({ NK(0, 0.5), NK(1, 2.4) }),
		Transparency = NS({ NK(0, 0.7), NK(0.4, 0.8), NK(1, 1) }),
		Lifetime = NumberRange.new(0.9, 1.4),
		Speed = NumberRange.new(SPEED * 0.4, SPEED * 0.6),
		SpreadAngle = Vector2.new(12, 12),
		Acceleration = Vector3.new(0, -6, 0),
		Drag = 3,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-25, 25),
	}),
	sandLand = emitter("SandLand", {
		Color = ColorSequence.new(SAND_DUST),
		LightEmission = 0,
		Size = NS({ NK(0, 0.7), NK(1, 2.8) }),
		Transparency = NS({ NK(0, 0.5), NK(0.4, 0.68), NK(1, 1) }),
		Lifetime = NumberRange.new(0.8, 1.2),
		Speed = NumberRange.new(4, 7),
		SpreadAngle = Vector2.new(75, 75),
		Acceleration = Vector3.new(0, -2, 0),
		Drag = 4,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-30, 30),
	}),
	tub = emitter("Tub", lace(flat({
		Color = ColorSequence.new(Color3.fromRGB(245, 250, 252)),
		LightEmission = 0.1,
		Size = NS({ NK(0, 0.3, 0.08), NK(1, 0.75, 0.1) }),
		Transparency = NS({ NK(0, 0.15), NK(0.5, 0.45), NK(1, 1) }),
		Lifetime = NumberRange.new(0.8, 1.1),
		ZOffset = 0.2,
	}))),
	tubDrop = emitter("TubDrop", {
		Color = ColorSequence.new(Color3.new(1, 1, 1)),
		LightEmission = 0.15,
		Size = NS({ NK(0, 0.07, 0.02), NK(1, 0.04) }),
		Transparency = NS({ NK(0, 0), NK(0.8, 0.2), NK(1, 1) }),
		Lifetime = NumberRange.new(0.25, 0.4),
		Speed = NumberRange.new(2, 4),
		SpreadAngle = Vector2.new(30, 30),
		Acceleration = Vector3.new(0, -40, 0),
		Drag = 0.4,
		ZOffset = 0.2,
	}),
	sandBounce = emitter("SandBounce", {
		Color = ColorSequence.new(SAND),
		LightEmission = 0,
		Size = NS({ NK(0, 0.13, 0.04), NK(1, 0.1) }),
		Transparency = NS({ NK(0, 0), NK(0.8, 0), NK(1, 1) }),
		Lifetime = NumberRange.new(0.3, 0.5),
		Speed = NumberRange.new(4, 9),
		SpreadAngle = Vector2.new(65, 65),
		Acceleration = Vector3.new(0, -60, 0),
		Drag = 0.3,
	}),
}
for _, e in pairs(FX) do
	e:SetAttribute("Speed", e.Speed)
end

local function emit(e, cf, n, scale)
	if n < 1 then
		return
	end
	local base = e:GetAttribute("Speed")
	e.Speed = scale and NumberRange.new(base.Min * scale, base.Max * scale) or base
	e.Parent.WorldCFrame = cf
	e:Emit(n)
end

local SFX = {
	scoop_water = { 132465816704865, 0.7 },
	scoop_sand = { 117135137373761, 0.7 },
	throw_water = { 73822018753555, 0.6 },
	throw_sand = { 137617754242692, 0.6 },
	splat = { 137110969464925, 0.7 },
	sand_land = { 93859799930290, 0.7 },
	sea = { 124473643016026, 0.8 },
	barrel = { 70502069531604, 0.7 },
}
local function sfx(name, at)
	local def = SFX[name]
	if not (def and at) then
		return
	end
	local holder = Instance.new("Attachment")
	holder.WorldPosition = at
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. def[1]
	sound.Volume = def[2]
	sound.RollOffMinDistance = 6
	sound.RollOffMaxDistance = 60
	sound.Parent = holder
	holder.Parent = workspace.Terrain
	sound:Play()
	task.delay(3, holder.Destroy, holder)
end

local castParams = RaycastParams.new()
castParams.FilterType = Enum.RaycastFilterType.Exclude
castParams.IgnoreWater = false
local function castFilter()
	local list = { fxPart, workspace.CurrentCamera }
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	castParams.FilterDescendantsInstances = list
end

local function landing(origin, dir, speed)
	local pos, vel = origin, dir * (speed or SPEED)
	local step = 1 / 30
	for i = 1, 60 do
		local nextVel = vel + Vector3.new(0, -GRAVITY, 0) * step
		local move = (vel + nextVel) / 2 * step
		local hit = workspace:Raycast(pos, move, castParams)
		if hit then
			return hit, (i - 1) * step + step * (hit.Position - pos).Magnitude / math.max(move.Magnitude, 1e-3)
		end
		pos, vel = pos + move, nextVel
	end
	return nil
end

local function vmShown()
	local part = shared.BucketVMPart
	return part ~= nil and part:IsDescendantOf(workspace)
end

local function firstPerson(character)
	local cam = workspace.CurrentCamera
	local head = character:FindFirstChild("Head")
	return cam ~= nil and head ~= nil and ((cam.CFrame.Position - cam.Focus.Position).Magnitude < 1
		or (cam.CFrame.Position - head.Position).Magnitude < 1)
end

local function mouthOf(character)
	if character == player.Character and vmShown() then
		local cam = workspace.CurrentCamera
		return cam.CFrame:PointToWorldSpace(Vector3.new(0.15, -0.55, -3.2))
	end
	local tool = character:FindFirstChildOfClass("Tool")
	local handle = tool and tool:FindFirstChild("Handle")
	if not handle then
		local head = character:FindFirstChild("Head")
		return head and head.Position + Vector3.new(0, -0.5, 0)
	end
	local rel = tool:GetAttribute("BucketRel") or CFrame.new(0, 0.852, 0)
	return (handle.CFrame * rel:Inverse() * CFrame.new(0, 1.5, 0)).Position
end

local LIFT = workspace.Terrain.WaterWaveSize * 0.7 + 0.04

local function seaFx(at, kind, n)
	local level = CFrame.new(at + Vector3.new(0, LIFT, 0))
	local low = CFrame.lookAt(at + Vector3.new(0, 0.1, 0), at + Vector3.new(0, 1.1, 0))
	if kind == "water" then
		emit(FX.foam, level, 1)
		emit(FX.boil, level, 1)
		emit(FX.seaJet, low, math.floor(6 * n))
		emit(FX.seaDrop, low, math.floor(9 * n))
	else
		emit(FX.silt, level, 2)
		emit(FX.boil, level, 1)
		emit(FX.seaDrop, low, math.floor(5 * n))
		emit(FX.seaJet, low, math.floor(2 * n))
	end
end

local function throwFx(character, kind, dir)
	if not mouthOf(character) then
		return
	end
	castFilter()
	sfx(kind == "water" and "throw_water" or "throw_sand", mouthOf(character))
	local heard = false
	local function land(hit, n)
		local ground = CFrame.lookAt(hit.Position, hit.Position + hit.Normal)
		if not heard then
			heard = true
			sfx(hit.Material == Enum.Material.Water and "sea" or kind == "water" and "splat" or "sand_land", hit.Position)
		end
		if hit.Material == Enum.Material.Water then
			seaFx(hit.Position, kind, n)
		elseif kind == "water" then
			emit(FX.splashJet, ground, math.floor(6 * n))
			emit(FX.splashDrop, ground, math.floor(8 * n))
		else
			emit(FX.sandLand, ground, math.floor(3 * n))
			emit(FX.sandBounce, ground, math.floor(8 * n))
		end
	end
	task.spawn(function()
		for k = 0, 4 do
			local origin = character.Parent and mouthOf(character)
			if not origin then
				return
			end
			local s = 1 - 0.1 * k
			local cf = CFrame.lookAt(origin, origin + dir)
			if kind == "water" then
				emit(FX.waterCore, cf, 3, s)
				emit(FX.waterJet, cf, 5, s)
				emit(FX.waterDrop, cf, 4, s)
			else
				emit(FX.sandClump, cf, 6, s)
				emit(FX.sandGrain, cf, 9, s)
				if k % 2 == 0 then
					emit(FX.sandDust, cf, 1, s)
				end
			end
			if k % 2 == 0 then
				local hit, t = landing(origin, dir, SPEED * s)
				if hit then
					task.delay(t, land, hit, k == 2 and 1 or 0.8)
				end
			end
			task.wait(1 / 30)
		end
	end)
end

local function scoopFx(character, point, kind)
	local origin = character.Parent and mouthOf(character)
	if origin then
		castFilter()
		local hit = workspace:Raycast(origin, Vector3.new(0, -12, 0), castParams)
		if hit and hit.Material == (kind == "water" and Enum.Material.Water or Enum.Material.Sand) then
			point = hit.Position
		end
	end
	local level = CFrame.lookAt(point, point + Vector3.yAxis)
	sfx(kind == "water" and "scoop_water" or "scoop_sand", point)
	if kind == "water" then
		seaFx(point, "water", 0.8)
	else
		emit(FX.sandBounce, level, 10, 0.8)
		emit(FX.sandLand, level, 2, 0.6)
	end
end

-- (water barrel, UPDATE 283: a small pour that ends at the water and a small splash on it, all inside the rim; while the
-- pose leans over it the body doesn't bump the barrel, which pushed the player back)
local function barrelOf(character)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local deployables = workspace:FindFirstChild("Deployables")
	if not (root and deployables) then
		return nil
	end
	local best, bestD = nil, 12
	for _, m in ipairs(deployables:GetChildren()) do
		if m:GetAttribute("Deployable") == "WaterBarrel" and m:FindFirstChild("BarrelWater") then
			local d = (m:GetPivot().Position - root.Position).Magnitude
			if d < bestD then
				best, bestD = m, d
			end
		end
	end
	return best
end

local function passBarrel(character, model, time)
	local made = {}
	for _, a in ipairs(character:GetChildren()) do
		if a:IsA("BasePart") then
			for _, b in ipairs(model:GetDescendants()) do
				if b:IsA("BasePart") and b.CanCollide then
					local c = Instance.new("NoCollisionConstraint")
					c.Part0, c.Part1 = a, b
					c.Parent = a
					table.insert(made, c)
				end
			end
		end
	end
	task.delay(time, function()
		for _, c in ipairs(made) do
			c:Destroy()
		end
	end)
end

local function barrelFx(character, model, action)
	local water = model and model.Parent and model:FindFirstChild("BarrelWater")
	if not water then
		return
	end
	local function splash(n)
		local at = water.Position + Vector3.new(0, 0.04, 0)
		emit(FX.tub, CFrame.new(at), n)
		emit(FX.tubDrop, CFrame.lookAt(at, at + Vector3.yAxis), n * 3)
	end
	if action ~= "throw" then
		sfx("scoop_water", water.Position)
		splash(1)
		return
	end
	sfx("barrel", water.Position)
	local T = 0.28
	task.spawn(function()
		for _ = 1, 3 do
			local origin = character.Parent and mouthOf(character)
			if not origin then
				return
			end
			local v = (water.Position - origin) / T + Vector3.new(0, GRAVITY * T / 2, 0)
			local cf = CFrame.lookAt(origin, origin + v)
			for _, e in ipairs({ FX.waterCore, FX.waterJet }) do
				local life, spread = e.Lifetime, e.SpreadAngle
				e.Lifetime, e.SpreadAngle = NumberRange.new(T), Vector2.new(3, 3)
				emit(e, cf, 2, v.Magnitude / SPEED)
				e.Lifetime, e.SpreadAngle = life, spread
			end
			task.wait(1 / 30)
		end
	end)
	task.delay(T, splash, 2)
end

-- (UPDATE 284: a fill / pour shows in the bucket here the moment it happens - GUESS - until the server's own change
-- of the bucket arrives; one the server didn't make goes back after GUESS_TIME)
local GUESS_TIME = 3
local guess = { tool = nil, kind = nil, untilT = 0 }
local barrelGuessAt = 0
local function kindOf(tool)
	if guess.tool == tool and os.clock() < guess.untilT then
		return guess.kind
	end
	return tool:GetAttribute("Bucket")
end
shared.BucketKind = kindOf
local function setGuess(tool, kind)
	guess.tool, guess.kind, guess.untilT = tool, kind, os.clock() + GUESS_TIME
end

local function heldBucket()
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local kind = tool and kindOf(tool)
	return kind and tool, kind
end

local function busy()
	return MINE.action ~= nil and os.clock() - MINE.since < Pose.duration(MINE.action)
end

local function aimRay()
	local cam = workspace.CurrentCamera
	local at = (vmShown() or (UserInputService.TouchEnabled and not UserInputService.MouseEnabled)) and cam.ViewportSize / 2 or UserInputService:GetMouseLocation()
	return cam:ViewportPointToRay(at.X, at.Y)
end

local function scoopPoint()
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (head and root) then
		return nil
	end
	castFilter()
	local ray = aimRay()
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 400, castParams)
	if hit and (hit.Position - head.Position).Magnitude <= REACH and (hit.Material == Enum.Material.Water or hit.Material == Enum.Material.Sand) then
		return hit.Position, hit.Material == Enum.Material.Water and "water" or "sand"
	end
	local down = workspace:Raycast(root.Position, Vector3.new(0, -6, 0), castParams)
	if down and (down.Material == Enum.Material.Water or down.Material == Enum.Material.Sand) then
		return down.Position, down.Material == Enum.Material.Water and "water" or "sand"
	end
	return nil
end

local function start(action, kind)
	MINE.action, MINE.since, MINE.kind = action, os.clock(), kind
	acts[player] = { action = action, t0 = os.clock(), kind = kind }
end

local function scoop()
	local tool, kind = heldBucket()
	if not tool or kind ~= "empty" or busy() then
		return
	end
	local point, got = scoopPoint()
	if not point then
		return
	end
	start("scoop", got)
	remote:FireServer("scoop", point, got)
	local character = player.Character
	task.delay(Pose.SCOOP_DIP, function()
		if character == player.Character then
			scoopFx(character, point, got)
		end
	end)
	task.delay(Pose.SCOOP_FILL, function()
		if tool.Parent == character and kindOf(tool) == "empty" then
			setGuess(tool, got)
		end
	end)
end

local function throw()
	local tool, kind = heldBucket()
	if not tool or (kind ~= "sand" and kind ~= "water") or busy() then
		return
	end
	local ray = aimRay()
	local dir = ray.Direction.Unit
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude < 0.05 then
		local root = player.Character:FindFirstChild("HumanoidRootPart")
		flat = root and root.CFrame.LookVector or Vector3.new(0, 0, -1)
	end
	local pitch = math.clamp(math.asin(math.clamp(dir.Y, -1, 1)) + math.rad(14), math.rad(-5), math.rad(45))
	dir = flat.Unit * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)
	start("throw", kind)
	remote:FireServer("throw", dir)
	local character = player.Character
	task.delay(Pose.RELEASE, function()
		if character == player.Character then
			throwFx(character, kind, dir)
		end
		if tool.Parent == character and kindOf(tool) == kind then
			setGuess(tool, "empty")
		end
	end)
end

local touchOnly = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
local hooked = setmetatable({}, { __mode = "k" })
local function watchTool(tool)
	if hooked[tool] or not tool:GetAttribute("Bucket") then
		return
	end
	hooked[tool] = true
	tool.Activated:Connect(function()
		if tool.Parent ~= player.Character then
			return
		end
		local kind = kindOf(tool)
		if kind == "empty" then
			scoop()
		elseif touchOnly then
			throw()
		end
	end)
end

local function watchCharacter(character)
	for _, c in ipairs(character:GetChildren()) do
		if c:IsA("Tool") then
			watchTool(c)
		end
	end
	character.ChildAdded:Connect(function(c)
		if c:IsA("Tool") then
			watchTool(c)
		end
	end)
end
if player.Character then
	watchCharacter(player.Character)
end
player.CharacterAdded:Connect(watchCharacter)

UserInputService.InputBegan:Connect(function(input)
	if UserInputService:GetFocusedTextBox() then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton2 or input.KeyCode == Enum.KeyCode.ButtonL2 then
		throw()
	end
end)

local scoopSpot = Instance.new("Part")
scoopSpot.Name = "BucketScoopSpot"
scoopSpot.Anchored = true
scoopSpot.CanCollide = false
scoopSpot.CanTouch = false
scoopSpot.CanQuery = true
scoopSpot.Transparency = 1
scoopSpot.Size = Vector3.one * 1.5
scoopSpot.Parent = fxPart
local scoopPrompt = Instance.new("ProximityPrompt")
scoopPrompt.Name = "BucketScoopPrompt"
scoopPrompt.ActionText = "Scoop Water"
scoopPrompt.ObjectText = "Water"
scoopPrompt.KeyboardKeyCode = Enum.KeyCode.E
scoopPrompt.HoldDuration = 0
scoopPrompt.MaxActivationDistance = REACH + 2
scoopPrompt.RequiresLineOfSight = false
scoopPrompt.Enabled = false
scoopPrompt.Parent = scoopSpot
scoopPrompt.Triggered:Connect(function()
	scoop()
end)
local scoopCheck = 0
RunService.Heartbeat:Connect(function(dt)
	scoopCheck -= dt
	if scoopCheck > 0 then
		return
	end
	scoopCheck = 0.1
	local tool, kind = heldBucket()
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local show, at, what = false, nil, nil
	if tool and kind == "empty" and head and not busy() and UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		castFilter()
		local ray = aimRay()
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 400, castParams)
		if hit and (hit.Position - head.Position).Magnitude <= REACH and (hit.Material == Enum.Material.Water or hit.Material == Enum.Material.Sand) then
			show, at, what = true, hit.Position, hit.Material == Enum.Material.Water and "Water" or "Sand"
		end
	end
	if show then
		scoopSpot.CFrame = CFrame.new(at)
		if scoopPrompt.ActionText ~= "Scoop " .. what then
			scoopPrompt.ActionText = "Scoop " .. what
			scoopPrompt.ObjectText = what
		end
	end
	if scoopPrompt.Enabled ~= show then
		scoopPrompt.Enabled = show
	end
end)

-- (the water barrel's prompt: the fill / pour starts here at once, as the server will do it - useBarrel)
-- (UPDATE 286) the water barrel's level on this screen moves with the bucket's guess, back to the server's count if it
-- doesn't follow within 3 s (drawn the same way as BucketServer's barrelWater)
local BARREL_FLOOR, BARREL_TOP = 0.3, 3.3
local barrelN = {}
shared.BarrelCount = function(model)
	local g = barrelN[model]
	if g and os.clock() < g.untilT then
		return g.n
	end
	return model:GetAttribute("Buckets") or 0
end
local levelParams = RaycastParams.new()
levelParams.FilterType = Enum.RaycastFilterType.Include
local function drawLevel(model, n)
	local body, water = model:FindFirstChild("barrel"), model:FindFirstChild("BarrelWater")
	if not (body and water) then
		return
	end
	local at = model:GetPivot() * CFrame.new(0, BARREL_FLOOR + (BARREL_TOP - BARREL_FLOOR) * n / (model:GetAttribute("BucketCap") or 10), 0)
	local r = 1.2
	levelParams.FilterDescendantsInstances = { body }
	for i = 0, 7 do
		local a = i * math.pi / 4
		local hit = workspace:Raycast(at.Position, at:VectorToWorldSpace(Vector3.new(math.cos(a), 0, math.sin(a))) * 2, levelParams)
		if hit then
			r = math.min(r, (hit.Position - at.Position).Magnitude)
		end
	end
	water.Size = Vector3.new(0.06, r * 2 - 0.06, r * 2 - 0.06)
	water.CFrame = at * CFrame.Angles(0, 0, math.pi / 2)
	water.Transparency = n > 0 and 0 or 1
end
local function guessLevel(model, n)
	local g = { n = n, untilT = os.clock() + 3 }
	barrelN[model] = g
	drawLevel(model, n)
	task.delay(3, function()
		if barrelN[model] == g then
			barrelN[model] = nil
			local real = model:GetAttribute("Buckets") or 0
			if real ~= n and model.Parent then
				drawLevel(model, real)
			end
		end
	end)
end

game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt)
	local model = prompt.Name == "WaterPrompt" and prompt:FindFirstAncestorOfClass("Model")
	local tool, kind = heldBucket()
	local character = player.Character
	if not (model and tool and character) or busy() then
		return
	end
	local n = shared.BarrelCount(model)
	local sort = n > 0 and (model:GetAttribute("Water") or "sea") or nil
	local action = kind == "water" and sort ~= "clean" and n + 1 <= (model:GetAttribute("BucketCap") or 10) and "throw" or kind == "empty" and sort == "sea" and n >= 1 and "scoop" or nil
	if not action then
		return
	end
	barrelGuessAt = os.clock()
	start(action, "water")
	passBarrel(character, model, Pose.duration(action) + 0.4)
	task.delay(action == "throw" and Pose.RELEASE or Pose.SCOOP_DIP, function()
		if character.Parent then
			barrelFx(character, model, action)
		end
	end)
	task.delay(action == "throw" and Pose.RELEASE or Pose.SCOOP_FILL, function()
		if tool.Parent == character and kindOf(tool) == kind then
			setGuess(tool, action == "throw" and "empty" or "water")
			guessLevel(model, n + (action == "throw" and 1 or -1))
		end
	end)
end)

remote.OnClientEvent:Connect(function(what, who, action, kind, serverTime, arg, barrel)
	if what ~= "act" or typeof(who) ~= "Instance" or (who == player and (barrel ~= true or os.clock() - barrelGuessAt < 2)) then
		return
	end
	local ago = math.max(0, workspace:GetServerTimeNow() - (tonumber(serverTime) or 0))
	acts[who] = { action = action, t0 = os.clock() - math.min(ago, 0.3), kind = kind }
	if who == player then
		MINE.action, MINE.since, MINE.kind = action, os.clock() - math.min(ago, 0.3), kind
	end
	if barrel == true then
		local character = who.Character
		local model = barrelOf(character)
		if who == player and character and model then
			passBarrel(character, model, Pose.duration(action) + 0.4)
		end
		task.delay(math.max(0, (action == "throw" and Pose.RELEASE or Pose.SCOOP_DIP) - math.min(ago, 0.3)), function()
			if character and character.Parent then
				barrelFx(character, model, action)
			end
		end)
	elseif action == "throw" and typeof(arg) == "Vector3" then
		local character = who.Character
		task.delay(math.max(0, Pose.RELEASE - math.min(ago, 0.3)), function()
			if character and character.Parent then
				throwFx(character, kind, arg)
			end
		end)
	elseif action == "scoop" and typeof(arg) == "Vector3" then
		local character = who.Character
		task.delay(math.max(0, Pose.SCOOP_DIP - math.min(ago, 0.3)), function()
			if character and character.Parent then
				scoopFx(character, arg, kind)
			end
		end)
	end
end)

Players.PlayerRemoving:Connect(function(p)
	acts[p] = nil
end)

RunService.PreSimulation:Connect(function(dt)
	local now = os.clock()
	for _, p in ipairs(Players:GetPlayers()) do
		local character = p.Character
		if character then
			local tool = character:FindFirstChildOfClass("Tool")
			if tool and not tool:GetAttribute("Bucket") then
				tool = nil
			end
			local st = states[character]
			if tool or st then
				if not st then
					st = {}
					states[character] = st
				end
				local act = acts[p]
				if act and now - act.t0 > Pose.duration(act.action) then
					acts[p] = nil
					act = nil
				end
				Pose.apply3P(character, tool, act, now, dt, st)
				if p == player and guess.tool and (guess.tool ~= tool or now >= guess.untilT or guess.tool:GetAttribute("Bucket") == guess.kind) then
					local real = guess.tool:GetAttribute("Bucket")
					for _, d in ipairs(guess.tool:GetDescendants()) do
						if d:IsA("BasePart") and (d.Name == "sand" or d.Name == "water") then
							d.Transparency = d.Name == real and 0 or 1
						end
					end
					guess.tool, guess.untilT = nil, 0
				elseif p == player and guess.tool then
					for _, d in ipairs(guess.tool:GetDescendants()) do
						if d:IsA("BasePart") and (d.Name == "sand" or d.Name == "water") then
							d.Transparency = d.Name == guess.kind and 0 or 1
						end
					end
				end
				if act and act.action == "throw" and tool and now - act.t0 >= Pose.RELEASE then
					for _, d in ipairs(tool:GetDescendants()) do
						if d:IsA("BasePart") and (d.Name == "sand" or d.Name == "water") then
							d.LocalTransparencyModifier = 1
						end
					end
				elseif tool and p == player and (vmShown() or firstPerson(character)) then
					for _, d in ipairs(tool:GetDescendants()) do
						if d:IsA("BasePart") and (d.Name == "sand" or d.Name == "water") and d.LocalTransparencyModifier ~= 1 then
							d.LocalTransparencyModifier = 1
						end
					end
				elseif tool then
					for _, d in ipairs(tool:GetDescendants()) do
						if d:IsA("BasePart") and (d.Name == "sand" or d.Name == "water") and d.LocalTransparencyModifier ~= 0 then
							d.LocalTransparencyModifier = 0
						end
					end
				end
				if not tool and st.w and st.w <= 0 then
					states[character] = nil
				end
			end
		end
	end
	for character in pairs(states) do
		if not character.Parent then
			states[character] = nil
		end
	end
end)
