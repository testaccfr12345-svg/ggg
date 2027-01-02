-- day surfaces of Map_M3 and the tools for them (K.m3). Names, tiles and use: maps/Map_M3/SURFACES.md. Pictures made by maps/Map_M3/make/*.py
-- MaterialService is not kept between builds, so this step always runs. Steps that use K.m3 write after=52_map_m3_materials.lua into their manifest line
local MS, Tags = game:GetService("MaterialService"), game:GetService("CollectionService")
local V, CF = Vector3.new, CFrame.new

local LIST = { -- name, base material (steps, bullets and dust ask for it), studs one picture covers
	{ "PlasterLime", "Concrete", 13 },
	{ "PlasterBlue", "Concrete", 13 },
	{ "PlasterClay", "Concrete", 13 },
	{ "PlasterBroken", "Concrete", 12 },
	{ "RoofTile", "Slate", 9 },
	{ "RoofTar", "Asphalt", 14 },
	{ "Plaza", "Concrete", 14 },
	{ "ConcreteRaw", "Concrete", 12 },
	{ "Tin", "Metal", 9 },
	{ "BrickHollow", "Brick", 9 },
	{ "YardDust", "Ground", 15 },
	{ "Cotton", "Fabric", 5 },
	{ "Wood", "Wood", 7 },
}
for _, d in LIST do
	local n = "M3_" .. d[1]
	K.fresh(MS, "MaterialVariant", n, { BaseMaterial = Enum.Material[d[2]], StudsPerTile = d[3], ColorMap = K.url(n .. "_C"), NormalMap = K.url(n .. "_N"), RoughnessMap = K.url(n .. "_R") })
end

local m3 = {}
K.m3 = m3

-- { Material, MaterialVariant, colour } for M:box. The colour is multiplied with the picture: white = as painted, other = another house of the same paint
m3.LOOK = {}
for _, d in LIST do
	m3.LOOK[d[1]] = { d[2], "M3_" .. d[1], { 255, 255, 255 } }
end
local function also(name, from, r, g, b)
	m3.LOOK[name] = { m3.LOOK[from][1], m3.LOOK[from][2], { r, g, b } }
end
also("LimeOld", "PlasterLime", 226, 222, 214)
also("LimeCool", "PlasterLime", 222, 230, 236)
also("BluePale", "PlasterBlue", 255, 250, 242)
also("BlueDeep", "PlasterBlue", 214, 222, 230)
also("ClayPale", "PlasterClay", 255, 252, 246)
also("ClayGrey", "PlasterClay", 222, 226, 226)
also("Trim", "ConcreteRaw", 255, 252, 246)
also("ConcreteDark", "ConcreteRaw", 206, 206, 208)
also("Street", "RoofTar", 236, 232, 226)
for name, from in { LimeWhite = "PlasterLime", LimeBlue = "PlasterBlue", LimePink = "PlasterClay", RoofClay = "RoofTile", RoofTin = "Tin", Slab = "Plaza", Dirt = "YardDust", Brick = "BrickHollow", BlockRaw = "BrickHollow", Concrete = "ConcreteRaw", Sheet = "Cotton" } do -- the names of maps/Map_M3/layout.py
	m3.LOOK[name] = m3.LOOK[from]
end

local function dress(p, set, color)
	p.Material, p.DoubleSided = Enum.Material.SmoothPlastic, false
	K.skin(p, set, color and { color = Color3.fromRGB(table.unpack(color)) } or nil)
	return p
end

-- window, shutter, door, trim out of the sheet M3_Front. at = CFrame: lower edge, middle, on the wall, its LookVector (-z) goes INTO the wall. o = { color = tint {r,g,b}, scale = 1 or V(x, y, 1) }
function m3.front(name, at, parent, o)
	o = o or {}
	local e = K.ids["M3_Front/" .. name] or error("M3_Front has no '" .. tostring(name) .. "'", 2)
	local p = dress(K.mesh("M3_Front/" .. name), "M3_Front", o.color)
	local s = if typeof(o.scale) == "Vector3" then o.scale else V(1, 1, 1) * (o.scale or 1)
	p.Size *= s
	p.CFrame = at * CF(e.at[1] * s.X, e.at[2] * s.Y, e.at[3] * s.Z)
	p.Name, p.CastShadow = name, true
	p.Parent = parent
	return p
end

-- washing. name = SheetA SheetB SheetWide Towel Case, at = CFrame: middle of the upper edge on the line, x runs along the line. The wind of the look moves it
function m3.sheet(name, at, parent, color)
	local p = dress(K.mesh("M3_Cloth/" .. name), "M3_Cotton", color)
	p.DoubleSided = true
	p.CFrame = at * CF(0, -p.Size.Y / 2, p.Size.Z / 2)
	p.Name, p.CastShadow = "Sheet", true
	p:SetAttribute("Gust", "sheet")
	p.Parent = parent
	return p
end

-- a finished house front of mission 1 in day colours: same meshes, other pictures. m = the Model that M:put gave back, wall = "Lime" "Blue" "Clay"
local WALL = { Lime = { 255, 255, 255 }, Blue = { 184, 204, 222 }, Clay = { 214, 196, 188 } }
function m3.day(m, wall)
	for _, p in m:GetDescendants() do
		if p:IsA("MeshPart") then
			local set = string.match(p.Name, "_(%a+)$")
			if string.find(p.Name, "^Lit") then
				p.Material, p.Color = Enum.Material.Glass, Color3.fromRGB(58, 68, 78) -- nobody burns a light at noon
			elseif set == "GlassDark" then
				p.Color = Color3.new(1, 1, 1)
			elseif set and K.has("M3_House" .. set .. "_C") then
				local a = p:FindFirstChildOfClass("SurfaceAppearance")
				if a then
					a.ColorMap = K.url("M3_House" .. set .. "_C")
					p.TextureID = a.ColorMap
					a.Color = Color3.fromRGB(table.unpack(if set == "Plaster" or set == "PlasterTrim" then WALL[wall or "Lime"] else { 255, 255, 255 }))
				end
			end
		elseif p:IsA("BasePart") and p.Name == "Dark" then
			p.Color = Color3.fromRGB(52, 56, 62)
		end
	end
	return m
end

-- dust that runs over the floor and paper that tumbles with it. at = CFrame in the middle of a flat place, w, d = its size. kind "dust" | "paper". LOW shows less of it (tag Fx)
function m3.blow(kind, at, w, d, parent)
	local p = K.off(K.new("Part", parent, { Name = "Blow_" .. kind, Anchored = true, Transparency = 1, Size = V(w, 0.4, d), CFrame = at }))
	local paper = kind == "paper"
	local rate = math.min(w * d * (if paper then 0.0007 else 0.004), if paper then 1.2 else 7)
	local e = K.new("ParticleEmitter", p, {
		Name = kind, Texture = K.url(if paper then "M3_Scrap" else "M3_Dust"), Rate = rate, Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, EmissionDirection = Enum.NormalId.Top,
		WindAffectsDrag = true, Drag = if paper then 1.1 else 1.6, LightInfluence = 1, LightEmission = 0,
	})
	if paper then
		e.FlipbookLayout, e.FlipbookMode, e.FlipbookFramerate, e.FlipbookStartRandom = Enum.ParticleFlipbookLayout.Grid2x2, Enum.ParticleFlipbookMode.Loop, NumberRange.new(5, 9), true
		e.Size, e.Lifetime, e.Speed, e.SpreadAngle = NumberSequence.new(0.55), NumberRange.new(3, 5), NumberRange.new(2, 5), Vector2.new(40, 40)
		e.Acceleration, e.Rotation, e.RotSpeed = V(0, -1.6, 0), NumberRange.new(0, 360), NumberRange.new(-160, 160)
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.08, 0), NumberSequenceKeypoint.new(0.88, 0), NumberSequenceKeypoint.new(1, 1) })
	else
		e.Size, e.Lifetime, e.Speed, e.SpreadAngle = NumberSequence.new(3, 8), NumberRange.new(1.8, 3), NumberRange.new(0.3, 1), Vector2.new(20, 20)
		e.Color, e.Rotation, e.RotSpeed = ColorSequence.new(Color3.fromRGB(196, 188, 174)), NumberRange.new(-12, 12), NumberRange.new(-8, 8)
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.72), NumberSequenceKeypoint.new(1, 1) })
	end
	e:SetAttribute("Rate", rate)
	Tags:AddTag(e, "Fx")
	return p
end

-- sky and light of the map: call it instead of M:sky and M:look
function m3.light(M)
	local data = K.require("Map_M3.lua")
	M:look(data.look)
	local s = K.new("Sky", M.map, { CelestialBodiesShown = false, StarCount = 0 })
	for _, f in { "Bk", "Dn", "Ft", "Lf", "Rt", "Up" } do
		s["Skybox" .. f] = K.url("M3_Sky" .. f)
	end
	return data
end
