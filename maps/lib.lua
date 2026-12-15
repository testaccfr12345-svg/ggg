local IS = game:GetService("InsertService")
local Lighting = game:GetService("Lighting")
local SS = game:GetService("ServerStorage")

local IDS = {
	ACUnit = 94159025548696, Barrel = 135462029130064, Car = 90534561171535, Cardboard = 90312821804888,
	Chair = 98041054199994, Crate = 125620499849398, Door = 134552680876922, Dumpster = 73705223735997,
	FELadder = 89020267134946, Fence = 75880026325167, FireEscape = 122318308396862, MeterBox = 79870770851546,
	Pallet = 74720402301850, Pipe = 117084093839838, Shutter = 82606316275253, StreetLamp = 140095800115673,
	TrashBag = 93438564721186, TrashPile = 87896995824912, WallLamp = 107682612108893, Window = 127326537990152,
	AmmoCrate = 132472878097064, Boombox = 89940204422962, Bottles = 80008320851612, Catwalk = 125151452127716, Container = 70957425937203,
	Cooler = 75825479006435, Desk = 74400995191053, FilingCabinet = 82727513733305, Forklift = 116871246488473, Generator = 108810990172002,
	GunCrate = 92394375268762, GunRack = 89152254166007, HangingLamp = 95374826477568, Locker = 88178050491797, OfficeChair = 116832646956223,
	PalletRack = 108012147486711, Stairs = 87165930620719, Tarp = 82688145241103, TireStack = 84763243585763, Van = 106378746060871,
	Workbench = 136407484279974,
}

local C = Color3.fromRGB
local M = Enum.Material
local STYLE = {
	Dumpster = { Body = { C(38, 70, 48), M.Metal }, Lid = { C(20, 20, 22), M.Plastic }, Wheel = { C(15, 15, 15), M.Plastic } },
	FireEscape = { Rail = { C(34, 34, 36), M.Metal }, Grate = { C(30, 30, 32), M.DiamondPlate } },
	FELadder = { Rail = { C(34, 34, 36), M.Metal } },
	ACUnit = { Body = { C(150, 148, 140), M.Metal }, Grille = { C(40, 40, 40), M.Metal } },
	TrashBag = { Bag = { C(14, 14, 16), M.Plastic } },
	TrashPile = { Bag = { C(14, 14, 16), M.Plastic } },
	Pallet = { Wood = { C(120, 90, 60), M.Wood } },
	Barrel = { Body = { C(235, 232, 228), M.CorrodedMetal }, Rim = { C(20, 18, 16), M.Metal } },
	StreetLamp = { Pole = { C(28, 28, 30), M.Metal }, Head = { C(24, 24, 26), M.Metal }, Bulb = { C(255, 190, 120), M.Neon } },
	WallLamp = { Pole = { C(28, 28, 30), M.Metal }, Head = { C(24, 24, 26), M.Metal }, Bulb = { C(255, 200, 140), M.Neon } },
	Pipe = { Pipe = { C(70, 74, 74), M.Metal } },
	Door = { Frame = { C(32, 32, 34), M.Metal }, Door = { C(52, 62, 66), M.Metal }, Handle = { C(150, 150, 150), M.Metal } },
	Window = { Frame = { C(96, 92, 86), M.Concrete }, Glass = { C(14, 17, 22), M.Glass } },
	Car = { Body = { C(30, 34, 42), M.SmoothPlastic }, Glass = { C(10, 12, 15), M.Glass }, Wheel = { C(14, 14, 14), M.Plastic }, Light = { C(255, 245, 220), M.Neon }, Tail = { C(120, 15, 15), M.SmoothPlastic }, Chrome = { C(110, 110, 112), M.Metal } },
	Fence = { Post = { C(105, 105, 108), M.Metal }, Wire = { C(120, 120, 124), M.Metal } },
	Crate = { Wood = { C(130, 100, 66), M.WoodPlanks } },
	Cardboard = { Card = { C(140, 104, 66), M.Cardboard }, Tape = { C(176, 150, 104), M.SmoothPlastic } },
	Chair = { Plastic = { C(150, 150, 145), M.Plastic } },
	Shutter = { Shutter = { C(86, 88, 92), M.Metal }, Housing = { C(56, 56, 58), M.Metal } },
	MeterBox = { Box = { C(62, 66, 64), M.Metal } },
	Van = { Body = { C(200, 200, 196), M.SmoothPlastic }, Glass = { C(10, 12, 15), M.Glass }, Wheel = { C(14, 14, 14), M.Plastic }, Light = { C(255, 245, 220), M.Neon }, Tail = { C(120, 15, 15), M.SmoothPlastic }, Chrome = { C(70, 70, 72), M.Metal } },
	TireStack = { Tire = { C(18, 18, 18), M.Rubber } },
	Cooler = { Body = { C(50, 90, 150), M.Plastic }, Lid = { C(215, 215, 210), M.Plastic } },
	Boombox = { Body = { C(36, 36, 40), M.Plastic }, Speaker = { C(10, 10, 10), M.Fabric } },
	Bottles = { Glass = { C(50, 85, 40), M.Glass } },
	PalletRack = { Frame = { C(30, 60, 120), M.Metal }, Beam = { C(220, 110, 20), M.Metal }, Deck = { C(70, 70, 72), M.DiamondPlate } },
	Forklift = { Body = { C(220, 160, 20), M.SmoothPlastic }, Guard = { C(20, 20, 22), M.Metal }, Fork = { C(28, 28, 30), M.Metal }, Seat = { C(14, 14, 14), M.Fabric }, Wheel = { C(12, 12, 12), M.Rubber } },
	Container = { Body = { C(130, 45, 32), M.CorrodedMetal }, Frame = { C(90, 30, 22), M.Metal } },
	Catwalk = { Grate = { C(52, 52, 55), M.DiamondPlate }, Rail = { C(34, 34, 36), M.Metal } },
	Stairs = { Grate = { C(52, 52, 55), M.DiamondPlate }, Rail = { C(34, 34, 36), M.Metal } },
	HangingLamp = { Pole = { C(20, 20, 20), M.Metal }, Head = { C(60, 75, 62), M.Metal }, Bulb = { C(255, 225, 170), M.Neon } },
	Desk = { Wood = { C(100, 72, 48), M.Wood }, Metal = { C(78, 82, 84), M.Metal } },
	OfficeChair = { Plastic = { C(16, 16, 18), M.Fabric } },
	FilingCabinet = { Metal = { C(88, 92, 90), M.Metal } },
	Workbench = { Wood = { C(115, 86, 56), M.Wood }, Metal = { C(40, 64, 100), M.Metal } },
	GunCrate = { Body = { C(46, 60, 34), M.Wood }, Metal = { C(50, 50, 50), M.Metal } },
	AmmoCrate = { Body = { C(46, 60, 34), M.Metal }, Metal = { C(50, 50, 50), M.Metal } },
	Generator = { Frame = { C(20, 20, 22), M.Metal }, Body = { C(215, 160, 20), M.Metal } },
	Locker = { Metal = { C(60, 80, 100), M.Metal } },
	Tarp = { Tarp = { C(36, 60, 100), M.Fabric } },
	GunRack = { Board = { C(90, 64, 40), M.Wood }, Gun = { C(18, 18, 18), M.Metal } },
}
local SOLID = { Dumpster = true, Car = true, Fence = true, Crate = true, Barrel = true, Door = true, Shutter = true, Pallet = true, Van = true, PalletRack = true, Forklift = true, Container = true, Catwalk = true, Stairs = true, Desk = true, FilingCabinet = true, Workbench = true, GunCrate = true, AmmoCrate = true, Generator = true, Locker = true, TireStack = true, Cooler = true }

local store = SS:FindFirstChild("PropTemplates") or Instance.new("Folder")
store.Name = "PropTemplates"
store.Parent = SS

local function tpl(name)
	local t = store:FindFirstChild(name)
	if t then return t end
	local m = IS:LoadAsset(IDS[name])
	local mm = m:GetChildren()[1]
	local cube = mm:FindFirstChild("Cube")
	if cube then cube:Destroy() end
	mm:ScaleTo(0.01)
	mm.Name = name
	for _, p in ipairs(mm:GetDescendants()) do
		if p:IsA("BasePart") then
			local st = STYLE[name] and STYLE[name][p.Name]
			if st then p.Color = st[1]; p.Material = st[2] end
			p.Anchored = true
			p.CastShadow = false
			p.CanTouch = false
			p.CanCollide = SOLID[name] == true
			p.CanQuery = SOLID[name] == true
			p.CollisionFidelity = Enum.CollisionFidelity.Box
			p.RenderFidelity = Enum.RenderFidelity.Automatic
		end
	end
	mm.Parent = store
	m:Destroy()
	return mm
end

local function P(size, cf, color, mat, parent, opts)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = typeof(cf) == "Vector3" and CFrame.new(cf) or cf
	p.Color = color
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanTouch = false
	p.CastShadow = false
	if opts then for k, v in pairs(opts) do p[k] = v end end
	p.Parent = parent
	return p
end

local GROUND = { TrashBag = 0.35, TrashPile = 0.28, TireStack = 0.06, Tarp = 0.12 }
local function put(name, cf, parent, recolor)
	local c = tpl(name):Clone()
	if GROUND[name] then cf = cf * CFrame.new(0, -GROUND[name], 0) end
	c:PivotTo(cf)
	if recolor then for part, col in pairs(recolor) do local x = c:FindFirstChild(part) if x then x.Color = col end end end
	c.Parent = parent
	return c
end

local function onWall(pos, n) return CFrame.lookAt(pos, pos - n) end

local VARIANT = {
	[M.Asphalt] = "HitRoad", [M.Brick] = "HitBrickB", [M.Wood] = "HitWood", [M.CorrodedMetal] = "HitRust", [M.WoodPlanks] = "HitCrate",
	[M.Cardboard] = "HitCardboard", [M.Concrete] = "HitConcrete", [M.Metal] = "HitMetal", [M.Plastic] = "HitPlastic", [M.Fabric] = "HitFabric",
}
local function texMap(map)
	for _, p in ipairs(map:GetDescendants()) do
		if p:IsA("BasePart") and p.MaterialVariant == "" and VARIANT[p.Material] then
			p.MaterialVariant = VARIANT[p.Material]
		end
	end
end

local function applyLook(m)
	local g = function(k) return m:GetAttribute(k) end
	Lighting.ClockTime = g("ClockTime")
	Lighting.Brightness = g("Brightness")
	Lighting.Ambient = g("Ambient")
	Lighting.OutdoorAmbient = g("OutdoorAmbient")
	Lighting.EnvironmentDiffuseScale = g("EnvDiffuse")
	Lighting.EnvironmentSpecularScale = g("EnvSpecular")
	Lighting.ExposureCompensation = g("Exposure")
	Lighting.GlobalShadows = true
	Lighting.FogEnd = 100000
	for _, c in ipairs(Lighting:GetChildren()) do
		if c:IsA("Atmosphere") or c:IsA("PostEffect") or c:IsA("Sky") then c:Destroy() end
	end
	local at = Instance.new("Atmosphere")
	at.Density = g("AtmoDensity")
	at.Offset = g("AtmoOffset")
	at.Color = g("AtmoColor")
	at.Decay = g("AtmoDecay")
	at.Glare = 0
	at.Haze = g("AtmoHaze")
	at.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Contrast = g("CCContrast")
	cc.Saturation = g("CCSaturation")
	cc.TintColor = g("CCTint")
	cc.Parent = Lighting
	local bl = Instance.new("BloomEffect")
	bl.Intensity = g("BloomIntensity")
	bl.Size = g("BloomSize")
	bl.Threshold = g("BloomThreshold")
	bl.Parent = Lighting
end
local function newMap(name)
	local old = workspace:FindFirstChild(name)
	if old then old:Destroy() end
	local map = Instance.new("Model")
	map.Name = name
	local f = {}
	for _, n in ipairs({ "Ground", "Buildings", "Props", "Lights", "Bounds" }) do
		local x = Instance.new("Folder") x.Name = n x.Parent = map f[n] = x
	end
	return map, f
end

local function mapStats(map)
	local parts, meshes = 0, 0
	for _, d in ipairs(map:GetDescendants()) do
		if d:IsA("BasePart") then parts += 1 end
		if d:IsA("MeshPart") then meshes += 1 end
	end
	return parts, meshes
end
