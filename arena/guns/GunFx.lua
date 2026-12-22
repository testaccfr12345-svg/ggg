-- THE HIT: muzzle flash, light, gun smoke, shells and bullet impacts of every gun (client only, ReplicatedStorage).
-- One place for all guns. Everything is made once and reused, nothing is created or destroyed while shooting.
-- The gun scripts only say where the muzzle and the port are (place), that a shot was fired (shot) and what it hit (GunFx.hit).
local GunFx = {}

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local camera = workspace.CurrentCamera

local V3, ZERO, UP = Vector3.new, Vector3.zero, Vector3.yAxis
local random, clamp, exp, min = math.random, math.clamp, math.exp, math.min

GunFx.TEX = {
	Flash = "rbxassetid://0", -- 4x4: 16 different flashes
	Puff = "rbxassetid://0", -- 8x8: one cloud, 64 moments
	Wisp = "rbxassetid://0", -- 8x8: thin smoke rising from the barrel
	Jet = { "rbxassetid://105351628561684", "rbxassetid://73008001060642", "rbxassetid://71064639702569", "rbxassetid://131209131786921" },
	Glow = "rbxassetid://78615440676567",
	Spark = "rbxassetid://115254309039535",
	ChipStone = "rbxassetid://0", -- 2x2 each
	ChipWood = "rbxassetid://0",
	ChipGlass = "rbxassetid://0",
	HoleStone = "rbxassetid://106772930517072",
	HoleMetal = "rbxassetid://0",
	HoleWood = "rbxassetid://0",
	HoleGlass = "rbxassetid://0",
}
local TEX = GunFx.TEX

-- studs and seconds. flash = size range, weak = how often it is only a torn rest, shift = where the brake throws it (right, up),
-- jet = length, width of the forward flame, light = range, strength. puff = end size, life, strength, push, only every n-th shot.
-- wisp = shots until the barrel smokes, wait after the last shot, size, strength, life. port = size, strength of the smoke at the port.
-- shell = model, wait, right / up / forward speed in gun axes, spin, scale of the model (the guns are not all built at the same scale)
GunFx.GUNS = {
	AKM = { flash = { 0.72, 1.20 }, weak = 0.35, shift = { 0.05, 0.06 }, sparks = { 0, 3 }, light = { 14, 3.2 }, puff = { 1.05, 0.90, 0.52, 1.9, 1 }, wisp = { 4, 0.30, 0.80, 0.42, 2.0 }, port = { 0.18, 0.16 },
		shell = { "Casing762", 0.025, { 3.6, 5.0 }, { 5.6, 7.2 }, { 0.6, 2.2 }, 26, 0.68 } },
	USP = { flash = { 0.34, 0.70 }, weak = 0.50, shift = { 0, 0.01 }, sparks = { 0, 1 }, light = { 9, 1.8 }, puff = { 0.62, 0.70, 0.40, 1.4, 1 }, wisp = { 4, 0.35, 0.48, 0.28, 1.5 }, port = { 0.11, 0.12 },
		shell = { "Casing45", 0.025, { 5.6, 7.4 }, { 5.6, 7.4 }, { -1.6, -0.2 }, 30, 1.24 } },
	USPSD = { flash = { 0.08, 0.18 }, weak = 0.80, chance = 0.18, shift = { 0, 0 }, sparks = { 0, 0 }, light = { 5, 0.25 }, puff = { 0.85, 1.10, 0.55, 0.8, 1 }, wisp = { 3, 0.25, 0.50, 0.34, 1.7 }, port = { 0.13, 0.16 },
		shell = { "Casing45", 0.025, { 5.6, 7.4 }, { 5.6, 7.4 }, { -1.6, -0.2 }, 30, 1.24 } },
	DEAGLE = { flash = { 1.05, 1.70 }, weak = 0.10, shift = { 0, 0.03 }, jet = { 0.85, 0.34 }, sparks = { 2, 5 }, light = { 16, 4.0 }, puff = { 1.45, 1.10, 0.64, 2.0, 1 }, wisp = { 2, 0.28, 0.72, 0.40, 1.9 }, port = { 0.20, 0.20 },
		shell = { "Casing357", 0.032, { 5.4, 7.0 }, { 6.4, 8.2 }, { -2.0, -0.4 }, 24, 1.0 } },
	R870 = { flash = { 1.40, 2.20 }, weak = 0.05, shift = { 0, 0.02 }, jet = { 1.15, 0.44 }, sparks = { 7, 12 }, light = { 20, 5.6 }, puff = { 1.85, 1.35, 0.66, 2.6, 1 }, wisp = { 1, 0.36, 0.92, 0.42, 2.2 }, port = { 0.24, 0.22 },
		shell = { "Shell12", nil, { 4.2, 5.4 }, { 4.8, 6.2 }, { -1.4, 0.2 }, 15, 0.68 } },
	UZI = { flash = { 0.42, 0.86 }, weak = 0.55, shift = { 0, 0.01 }, sparks = { 0, 1 }, light = { 10, 1.8 }, puff = { 0.55, 0.60, 0.26, 1.6, 2 }, wisp = { 9, 0.40, 0.50, 0.22, 1.4 },
		shell = { "Casing9mm", 0.016, { 4.4, 6.0 }, { 4.6, 6.2 }, { -0.8, 0.6 }, 34, 0.66 } },
}

local function between(r)
	return r[1] + (r[2] - r[1]) * random()
end
local function seq(...) -- seq(time, value, time, value, ...)
	local a, k = { ... }, {}
	for i = 1, #a, 2 do
		k[#k + 1] = NumberSequenceKeypoint.new(a[i], a[i + 1])
	end
	return NumberSequence.new(k)
end

-- ===== one invisible part carries every emitter; the emitters hang on points that are moved around =====
local host = Instance.new("Part")
host.Name = "GunFx"
host.Size = V3(0.1, 0.1, 0.1)
host.Transparency = 1
host.Anchored = true
host.CanCollide, host.CanQuery, host.CanTouch, host.CastShadow = false, false, false, false
local function point(name)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Parent = host
	return a
end
local function emitter(parent, texture, set)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.Texture = texture
	e.Speed = NumberRange.new(0)
	for k, v in pairs(set) do
		e[k] = v
	end
	e.Parent = parent
	return e
end
local function flipbook(grid, moving)
	return { FlipbookLayout = Enum.ParticleFlipbookLayout[grid], FlipbookMode = moving and Enum.ParticleFlipbookMode.OneShot or Enum.ParticleFlipbookMode.Loop, FlipbookStartRandom = not moving, FlipbookFramerate = NumberRange.new(0) }
end
local function with(a, b)
	for k, v in pairs(b) do
		a[k] = v
	end
	return a
end

local muz = point("Muzzle")
local jetEnd = point("JetEnd")
local flash = emitter(muz, TEX.Flash, with(flipbook("Grid4x4", false), { Lifetime = NumberRange.new(0.032), LightEmission = 1, LightInfluence = 0, Brightness = 3, LockedToPart = true, Rotation = NumberRange.new(0, 360), Transparency = seq(0, 0, 0.5, 0.3, 1, 1), ZOffset = 0.05 }))
local glow = emitter(muz, TEX.Glow, { Lifetime = NumberRange.new(0.032), LightEmission = 1, LightInfluence = 0, LockedToPart = true, Transparency = seq(0, 0.80, 1, 1) })
local sparks = emitter(muz, TEX.Spark, { Lifetime = NumberRange.new(0.05, 0.16), Speed = NumberRange.new(16, 38), SpreadAngle = Vector2.new(20, 20), Drag = 7, Acceleration = V3(0, -30, 0), LightEmission = 1, LightInfluence = 0, EmissionDirection = Enum.NormalId.Front, Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(Color3.fromRGB(255, 214, 140), Color3.fromRGB(255, 120, 44)), Size = seq(0, 0.05, 1, 0.012), Squash = NumberSequence.new(1.6) })
local jet = Instance.new("Beam")
jet.Attachment0, jet.Attachment1 = muz, jetEnd
jet.FaceCamera, jet.Segments, jet.TextureMode = true, 1, Enum.TextureMode.Stretch
jet.LightEmission, jet.LightInfluence, jet.Transparency = 1, 0, NumberSequence.new(0.1)
jet.Enabled = false
jet.Parent = host
local light = Instance.new("PointLight")
light.Color, light.Shadows, light.Brightness = Color3.fromRGB(255, 186, 110), false, 0
light.Parent = muz

local SMOKE = ColorSequence.new(Color3.fromRGB(206, 203, 196))
local puffs, wisps = {}, {}
for i = 1, 8 do -- clouds: each hangs on its own point, so it stays in the air while the gun moves on
	local a = point("Puff" .. i)
	puffs[i] = { at = a, pos = ZERO, vel = ZERO, e = emitter(a, TEX.Puff, with(flipbook("Grid8x8", true), { LightEmission = 0, LightInfluence = 0.8, LockedToPart = true, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-24, 24), Color = SMOKE })) }
end
for i = 1, 2 do -- barrel smoke: two that take turns
	local a = point("Wisp" .. i)
	wisps[i] = { at = a, pos = ZERO, e = emitter(a, TEX.Wisp, with(flipbook("Grid8x8", true), { LightEmission = 0, LightInfluence = 0.8, LockedToPart = true, Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, Color = SMOKE })) }
end

local now, puffAt, wispAt = 0, 0, 0
-- own = its speed through the air, the player's own speed is added while it floats
local function puffSmoke(at, own, size, life, strength)
	puffAt = puffAt % #puffs + 1
	local p = puffs[puffAt]
	p.e:Clear()
	p.pos, p.vel, p.off = at, own, now + life
	p.at.WorldPosition = at
	p.e.Lifetime = NumberRange.new(life)
	p.e.Size = seq(0, size * 0.16, 0.06, size * 0.46, 0.22, size * 0.74, 1, size) -- shoots out, then only drifts apart
	p.e.Transparency = seq(0, 1 - strength * 0.75, 0.07, 1 - strength, 0.45, 1 - strength * 0.62, 1, 1)
	p.e:Emit(1)
end

-- ===== the gun in the hand =====
local Gun = {}
Gun.__index = Gun
local held -- the gun that was placed last
function GunFx.new(name)
	return setmetatable({ c = GunFx.GUNS[name], muzzle = nil, port = nil, vel = ZERO, heat = 0, last = -10, wispAt = -10, count = 0, due = {} }, Gun)
end
-- every frame after the gun was moved: where is the muzzle, where the port (right = out of the port), how fast does the player move
function Gun:place(muzzle, port, vel)
	self.muzzle, self.port, self.vel = muzzle, port, vel
	self.seen = os.clock()
	held = self
end
function Gun:shot(noShell)
	self.fired = true
	local s = self.c.shell
	if s[2] and not noShell then
		self.due[#self.due + 1] = os.clock() + s[2]
	end
end

-- ===== shells: thrown out of the port, bounce twice, lie on the floor for a few seconds, then make room =====
local SHELL_MAX, SHELL_STAY, SHELL_PULL = 14, 6, 80 -- how many exist, seconds on the floor, gravity (slower than Roblox: they fly right in front of the eye)
local shells, pool = {}, {}
local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
rays.IgnoreWater = true
local COPPER, RED = Color3.fromRGB(172, 116, 74), Color3.fromRGB(150, 22, 18)
local function still(p)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
end
-- a shell with its base toward -Z, size changed to fit the gun it comes out of. returns the thing and its radius
local function makeShell(kind, scale)
	local folder = ReplicatedStorage:FindFirstChild("GunFX")
	if kind == "Shell12" and folder then
		local m, hull, head = Instance.new("Model"), folder.Shell12Hull:Clone(), folder.Shell12Head:Clone()
		hull.Size, hull.Color = hull.Size * scale, RED
		head.Size = V3(head.Size.X * 1.33, head.Size.Y, head.Size.Z) * scale
		hull.CFrame, head.CFrame = CFrame.identity, CFrame.new(0.1397 * scale, 0, 0)
		still(hull)
		still(head)
		hull.Parent, head.Parent = m, m
		m.WorldPivot = CFrame.lookAt(ZERO, Vector3.xAxis)
		m.Name = "Casing"
		return m, hull.Size.Y / 2
	end
	local t = folder and folder:FindFirstChild(kind)
	local p = t and t:Clone() or Instance.new("Part")
	if not t then
		p.Size, p.Color, p.Material = V3(0.05, 0.05, 0.13), Color3.fromRGB(196, 158, 72), Enum.Material.Metal
	end
	if kind == "Casing762" then
		p.Color = COPPER
	end
	p.Size *= scale
	p.Name = "Casing"
	still(p)
	return p, min(p.Size.X, p.Size.Y, p.Size.Z) / 2
end
local function drop(s) -- back into the box
	s.part.Parent = nil
	pool[s.kind] = pool[s.kind] or {}
	table.insert(pool[s.kind], s)
end
function Gun:eject()
	local c, port = self.c.shell, self.port
	if not port then
		return
	end
	if #shells >= SHELL_MAX then
		drop(table.remove(shells, 1))
	end
	local kind = c[1]
	local s = pool[kind] and table.remove(pool[kind])
	if not s then
		local part, r = makeShell(kind, c[7])
		s = { kind = kind, part = part, r = r }
	end
	s.pos = port.Position
	s.vel = self.vel + port.RightVector * between(c[3]) + port.UpVector * between(c[4]) + port.LookVector * between(c[5])
	s.rot = port.Rotation * CFrame.Angles(0, math.pi, 0) -- base to the back, like it sat in the chamber
	s.axis = (port.UpVector * (0.7 + random()) + port.RightVector * (random() - 0.5) + port.LookVector * (random() - 0.5)).Unit
	s.spin = c[6] * (0.75 + random() * 0.5)
	s.hits, s.rest, s.born = 0, nil, now
	-- where is the floor, is there a wall next to the port? two rays, then the flight is only arithmetic
	rays.FilterDescendantsInstances = { camera, game:GetService("Players").LocalPlayer.Character }
	local flat = V3(s.vel.X, 0, s.vel.Z)
	local wall = flat.Magnitude > 1 and workspace:Raycast(s.pos, flat * 0.5, rays)
	s.wall = wall and { p = wall.Position, n = wall.Normal } or nil
	local reach = wall and (wall.Position - s.pos).Magnitude / flat.Magnitude or 0.42
	local floor = workspace:Raycast(s.pos + flat * (min(reach, 0.42) * 0.9), V3(0, -30, 0), rays)
	s.floor, s.normal = floor and floor.Position.Y, floor and floor.Normal
	s.part.Parent = camera
	s.part:PivotTo(CFrame.new(s.pos) * s.rot)
	table.insert(shells, s)
	local q = self.c.port
	if q then
		puffSmoke(port.Position + port.RightVector * 0.03, port.RightVector * 1.6 + port.UpVector * 0.7, q[1], 0.4, q[2])
	end
end
local function stepShells(dt)
	for i = #shells, 1, -1 do
		local s = shells[i]
		if s.rest then
			if now - s.rest > SHELL_STAY or #shells > SHELL_MAX then
				table.remove(shells, i)
				drop(s)
			end
		elseif not s.floor and now - s.born > 0.8 then
			table.remove(shells, i)
			drop(s)
		else
			s.vel -= V3(0, SHELL_PULL * dt, 0)
			local p = s.pos + s.vel * dt
			if s.wall and (p - s.wall.p):Dot(s.wall.n) < s.r then
				local out = s.vel:Dot(s.wall.n)
				s.vel -= s.wall.n * (out * 1.35)
				p = s.pos + s.vel * dt
				s.wall = nil
			end
			s.rot = CFrame.fromAxisAngle(s.axis, s.spin * dt) * s.rot
			if s.floor and p.Y <= s.floor + s.r and s.vel.Y < 0 then
				s.hits += 1
				p = V3(p.X, s.floor + s.r, p.Z)
				if s.hits >= 3 or s.vel.Y > -3 then
					-- it lies down: long side flat on the floor
					local n = s.normal or UP
					local along = s.rot.LookVector
					along -= n * along:Dot(n)
					along = along.Magnitude > 0.05 and along.Unit or n:Cross(Vector3.xAxis).Unit
					s.rot = CFrame.lookAt(ZERO, along, n)
					s.rest = now
				else
					s.vel = V3(s.vel.X * 0.45 + (random() - 0.5) * 2, -s.vel.Y * 0.30, s.vel.Z * 0.45 + (random() - 0.5) * 2)
					s.spin *= 0.55
				end
			end
			s.pos = p
			s.part:PivotTo(CFrame.new(p) * s.rot)
		end
	end
end

-- ===== what a bullet does to the thing it hits =====
local M = Enum.Material
local KIND = {}
for kind, list in pairs({
	metal = { "Metal", "DiamondPlate", "CorrodedMetal", "Foil" },
	wood = { "Wood", "WoodPlanks" },
	stone = { "Concrete", "Brick", "Cobblestone", "Granite", "Marble", "Slate", "Pavement", "Limestone", "Basalt", "Rock", "Asphalt", "Sandstone", "Plaster", "CeramicTiles", "RoofShingles", "ClayRoofTiles", "Pebble" },
	dirt = { "Ground", "Mud", "Grass", "LeafyGrass", "Sand", "Snow", "Salt" },
	glass = { "Glass", "Ice", "Glacier" },
	soft = { "Fabric", "Carpet", "Cardboard", "Leather", "Rubber" },
}) do
	for _, n in ipairs(list) do
		local ok, m = pcall(function()
			return M[n]
		end)
		if ok then
			KIND[m] = kind
		end
	end
end
-- chips = picture, how many, size, speed, life. dust = size, life, strength. spark = how many. hole = picture, size, how much of the wall colour it takes
local HIT = {
	metal = { spark = { 6, 10 }, dust = { 0.30, 0.45, 0.16 }, hole = { "HoleMetal", { 0.16, 0.24 }, 0.35 } },
	wood = { chips = { "ChipWood", { 5, 8 }, { 0.05, 0.13 }, { 6, 14 }, { 0.35, 0.60 } }, dust = { 0.50, 0.60, 0.26 }, hole = { "HoleWood", { 0.22, 0.34 }, 0.30 } },
	stone = { chips = { "ChipStone", { 4, 7 }, { 0.04, 0.10 }, { 7, 16 }, { 0.30, 0.55 } }, dust = { 0.85, 0.85, 0.42 }, spark = { 0, 2 }, hole = { "HoleStone", { 0.26, 0.36 }, 0.45 } },
	dirt = { chips = { "ChipStone", { 5, 9 }, { 0.04, 0.09 }, { 5, 11 }, { 0.35, 0.60 } }, dust = { 1.00, 0.95, 0.46 } },
	glass = { chips = { "ChipGlass", { 6, 10 }, { 0.04, 0.12 }, { 5, 13 }, { 0.35, 0.60 } }, dust = { 0.30, 0.40, 0.14 }, hole = { "HoleGlass", { 0.42, 0.62 }, 1 } },
	soft = { dust = { 0.42, 0.55, 0.24 }, chips = { "ChipStone", { 1, 3 }, { 0.03, 0.06 }, { 4, 8 }, { 0.25, 0.40 } }, hole = { "HoleStone", { 0.18, 0.26 }, 0.45 } },
}
local burst = { at = point("Hit") }
for _, n in ipairs({ "ChipStone", "ChipWood", "ChipGlass" }) do
	burst[n] = emitter(burst.at, TEX[n], with(flipbook("Grid2x2", false), { SpreadAngle = Vector2.new(48, 48), Drag = 1.5, Acceleration = V3(0, -62, 0), RotSpeed = NumberRange.new(-420, 420), Rotation = NumberRange.new(0, 360), LightEmission = 0, LightInfluence = 1, EmissionDirection = Enum.NormalId.Front, Transparency = seq(0, 0, 0.8, 0, 1, 1) }))
end
burst.dust = emitter(burst.at, TEX.Puff, with(flipbook("Grid8x8", true), { Speed = NumberRange.new(1.2, 2.6), SpreadAngle = Vector2.new(24, 24), Drag = 3, LightEmission = 0, LightInfluence = 1, EmissionDirection = Enum.NormalId.Front, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30) }))
burst.spark = emitter(burst.at, TEX.Spark, { Lifetime = NumberRange.new(0.08, 0.26), Speed = NumberRange.new(14, 34), SpreadAngle = Vector2.new(52, 52), Drag = 4, Acceleration = V3(0, -70, 0), LightEmission = 1, LightInfluence = 0, EmissionDirection = Enum.NormalId.Front, Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(Color3.fromRGB(255, 232, 180), Color3.fromRGB(255, 130, 50)), Size = seq(0, 0.055, 1, 0.012), Squash = NumberSequence.new(2) })

local HOLES, holes, holeAt = 40, {}, 0
local holeFolder
local function wallColour(hit)
	local i = hit.Instance
	if i:IsA("Terrain") then
		local ok, c = pcall(function()
			return workspace.Terrain:GetMaterialColor(hit.Material)
		end)
		return ok and c or Color3.fromRGB(130, 130, 125)
	end
	return i.Color
end
-- hit = RaycastResult, small = one of many pellets (only the mark, no cloud)
function GunFx.hit(hit, small)
	local inst, n, pos = hit.Instance, hit.Normal, hit.Position
	local kind = KIND[hit.Material] or "soft"
	local h, tint = HIT[kind], wallColour(hit)
	local up = math.abs(n.Y) > 0.95 and Vector3.xAxis or UP -- floors and ceilings need another "up"
	burst.at.WorldCFrame = CFrame.lookAt(pos + n * 0.02, pos + n, up)
	if h.chips then
		local c = h.chips
		local e, z = burst[c[1]], between(c[3])
		e.Size = seq(0, z, 1, z * 0.8)
		e.Speed, e.Lifetime = NumberRange.new(c[4][1], c[4][2]), NumberRange.new(c[5][1], c[5][2])
		e.Color = ColorSequence.new(kind == "glass" and Color3.fromRGB(225, 238, 240) or tint:Lerp(Color3.new(1, 1, 1), 0.18))
		e:Emit(small and 1 or random(c[2][1], c[2][2]))
	end
	if h.spark and not (small and kind ~= "metal") then
		burst.spark:Emit(small and 2 or random(h.spark[1], h.spark[2]))
	end
	if not small then
		local d = h.dust
		burst.dust.Lifetime = NumberRange.new(d[2] * 0.8, d[2])
		burst.dust.Size = seq(0, d[1] * 0.15, 0.10, d[1] * 0.5, 0.35, d[1] * 0.8, 1, d[1])
		burst.dust.Transparency = seq(0, 1 - d[3] * 0.8, 0.12, 1 - d[3], 1, 1)
		burst.dust.Color = ColorSequence.new(tint:Lerp(Color3.fromRGB(205, 200, 190), 0.45))
		burst.dust:Emit(1)
	end
	local q = h.hole
	if not q or TEX[q[1]] == "rbxassetid://0" and TEX.HoleStone == "rbxassetid://0" then
		return
	end
	holeAt = holeAt % HOLES + 1
	local o = holes[holeAt]
	if not o then
		local p = Instance.new("Part")
		p.Name, p.Transparency, p.Massless = "Hole", 1, true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		local d = Instance.new("Decal")
		d.Face = Enum.NormalId.Front
		d.Parent = p
		local w = Instance.new("WeldConstraint")
		w.Enabled = false
		w.Part0 = p
		w.Parent = p
		o = { part = p, decal = d, weld = w }
		holes[holeAt] = o
	end
	if not holeFolder or not holeFolder.Parent then
		holeFolder = workspace:FindFirstChild("BulletHoles") or Instance.new("Folder")
		holeFolder.Name, holeFolder.Parent = "BulletHoles", workspace
	end
	local size = between(q[2])
	o.weld.Enabled, o.weld.Part1 = false, nil
	o.part.Anchored = true
	o.part.Size = V3(size, size, 0.02)
	o.part.CFrame = CFrame.lookAt(pos + n * 0.012, pos + n * 2, up) * CFrame.Angles(0, 0, random() * math.pi * 2)
	o.decal.Texture, o.decal.Transparency = TEX[q[1]] ~= "rbxassetid://0" and TEX[q[1]] or TEX.HoleStone, 0
	o.decal.Color3 = tint:Lerp(Color3.new(1, 1, 1), q[3])
	o.part.Parent = holeFolder
	if inst:IsA("BasePart") and not inst:IsA("Terrain") and not inst.Anchored then
		o.part.Anchored = false
		o.weld.Part1 = inst
		o.weld.Enabled = true
	end
	o.gone = now + 60
end

-- ===== every frame, after the guns were moved =====
local lightAge, shotStrength = 1, 0
local function fire(g)
	local c, m = g.c, g.muzzle
	local first = now - g.last > 0.5
	g.last, g.count = now, g.count + 1
	g.heat += 1
	if not c.chance or random() < c.chance then
		local weak = random() < c.weak and not first
		local z = weak and c.flash[1] * (0.65 + 0.35 * random()) or between(c.flash) * (first and 1.1 or 1)
		flash.Size = NumberSequence.new(z)
		flash:Emit(1)
		if not weak then
			glow.Size = NumberSequence.new(z * 2.4)
			glow:Emit(1)
		end
		if c.jet then
			local len = c.jet[1] * (0.7 + 0.5 * random())
			jet.Texture = TEX.Jet[random(1, #TEX.Jet)]
			jet.Width0, jet.Width1 = c.jet[2] * (0.8 + 0.4 * random()), c.jet[2] * (0.3 + 0.4 * random())
			jetEnd.WorldCFrame = m * CFrame.new(0, 0, -len)
			jet.Enabled = true
		end
		light.Range, shotStrength, lightAge = c.light[1], c.light[2] * (weak and 0.45 or 1) * (0.85 + 0.3 * random()), 0
	end
	local n = random(c.sparks[1], c.sparks[2])
	if n > 0 then
		sparks:Emit(n)
	end
	local p = c.puff
	if (g.count - 1) % p[5] == 0 then
		puffSmoke(m.Position, m.LookVector * (p[4] * (0.8 + 0.4 * random())) + V3(0, 0.12, 0), p[1] * (0.85 + 0.3 * random()), p[2] * (0.85 + 0.3 * random()), p[3])
	end
	for _, w in ipairs(wisps) do
		if w.off and not w.cut then
			w.cut = now -- the next shot blows the old smoke away
		end
	end
end
local function step(dt)
	now = os.clock()
	dt = min(dt, 0.1)
	host.CFrame = camera.CFrame
	if host.Parent ~= camera then
		host.Parent = camera
	end
	local g = held
	local on = g and now - g.seen < 0.05 and g.muzzle ~= nil
	if on then
		local c = g.c
		local m = g.muzzle * CFrame.new(c.shift[1], c.shift[2], 0)
		muz.WorldCFrame = m
		if jet.Enabled and lightAge > 0 then
			jet.Enabled = false
		end
		g.heat *= exp(-dt / 2.2)
		if g.fired then
			g.fired = nil
			fire(g)
		end
		while g.due[1] and now >= g.due[1] do
			table.remove(g.due, 1)
			g:eject()
		end
		-- barrel smoke: only when it is hot and quiet
		local w = c.wisp
		if g.heat >= w[1] * 0.55 and now - g.last > w[2] and now - g.wispAt > w[5] * 0.55 then
			g.wispAt = now
			wispAt = wispAt % #wisps + 1
			local s = wisps[wispAt]
			local speed = V3(g.vel.X, 0, g.vel.Z).Magnitude
			local power = w[4] * clamp(g.heat / (w[1] * 2.2), 0.35, 1) / (1 + speed * 0.14)
			s.e:Clear()
			s.pos, s.size, s.off, s.cut, s.power = g.muzzle.Position, w[3], now + w[5], nil, power
			s.e.Lifetime = NumberRange.new(w[5])
			s.e.Size = NumberSequence.new(w[3])
			s.e.Transparency = seq(0, 1, 0.10, 1 - power, 0.6, 1 - power * 0.8, 1, 1)
			s.at.WorldPosition = s.pos + V3(0, w[3] * 0.44, 0)
			s.e:Emit(1)
		end
	elseif jet.Enabled then
		jet.Enabled = false
	end
	-- the light is a blink: full in the frame of the shot, a third in the next, then gone
	light.Brightness = lightAge == 0 and shotStrength or lightAge == 1 and shotStrength * 0.32 or 0
	if lightAge > 1 or not on then
		light.Brightness = 0
	end
	lightAge += 1
	local vel = on and g.vel or ZERO
	for _, p in ipairs(puffs) do
		if p.off then
			if now > p.off or (p.pos - camera.CFrame.Position).Magnitude < 0.8 then
				p.e:Clear()
				p.off = nil
			else
				p.vel = p.vel * exp(-dt * 4.2) + V3(0, 0.22 * dt, 0) -- it brakes hard, then hangs in the air next to you
				p.pos += (p.vel + vel * 0.95) * dt
				p.at.WorldPosition = p.pos
			end
		end
	end
	for _, s in ipairs(wisps) do
		if s.off then
			if now > s.off or s.cut and now - s.cut > 0.08 or not on then
				s.e:Clear()
				s.off, s.cut = nil, nil
			else
				if s.cut then
					s.e.Transparency = NumberSequence.new(1 - s.power * 0.8 * (1 - (now - s.cut) / 0.08))
				end
				s.pos = s.pos:Lerp(g.muzzle.Position, 1 - exp(-dt * 16))
				s.at.WorldPosition = s.pos + V3(0, s.size * 0.44, 0)
			end
		end
	end
	stepShells(dt)
	for _, o in ipairs(holes) do
		if o.gone and now > o.gone then
			o.decal.Transparency = min(1, o.decal.Transparency + dt)
			if o.decal.Transparency >= 1 then
				o.gone = nil
				o.part.Parent = nil
			end
		end
	end
end
RunService:BindToRenderStep("GunFx", Enum.RenderPriority.Camera.Value + 3, step)

task.spawn(function() -- load the pictures before the first shot
	local list = {}
	for _, t in pairs(TEX) do
		for _, id in ipairs(type(t) == "table" and t or { t }) do
			if id ~= "rbxassetid://0" then
				list[#list + 1] = id
			end
		end
	end
	pcall(function()
		ContentProvider:PreloadAsync(list)
	end)
end)

return GunFx
