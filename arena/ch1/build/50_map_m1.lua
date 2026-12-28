-- Map_M1: the alley in the rain (Mission 1). Boxes and lamps: data/m1_layout.json, finished fronts and street things: data/m1_places.json
-- x+ is on your LEFT when you walk into the alley (+z). Street y -0.6, sidewalks 0.
local V = Vector3.new
local L = K.data("m1_layout.json")
local M = K.map("Map_M1")
local F = M.F

local LOOK = {
	AsphaltWet = { "Asphalt", "M1_AsphaltWet" }, SlabWet = { "Concrete", "M1_SlabWet" }, ConcreteWet = { "Concrete", "M1_ConcreteWet" }, ConcreteDry = { "Concrete", "M1_ConcreteDry" },
	BrickSoot = { "Brick", "M1_BrickSoot" }, BrickGrey = { "Brick", "M1_BrickGrey" }, Plaster = { "Concrete", "M1_Plaster" }, Trim = { "Concrete", "M1_ConcreteWet", { 200, 204, 208 } },
}
local NO = { CanCollide = false, CanQuery = false }

-- ===== ground, platforms, stairs
for _, b in L.blocks do
	M:box(b.x0, b.x1, b.y0, b.y1, b.z0, b.z1, LOOK[b.look], "Ground", b.name)
end
for _, s in L.stairs do
	M:stairs(s.x0, s.x1, s.zLow, s.zHigh, s.y0, s.y1, s.steps, LOOK.ConcreteWet)
end

-- ===== houses: invisible bodies, the fronts stand on them. Shop and lock-up have walls you see from inside
local WALL = { R1 = "Plaster", FarA = "Plaster", FarC = "Plaster", R2 = "BrickGrey", L2 = "BrickGrey", L2s = "BrickGrey", L2n = "BrickGrey", W = "BrickGrey", East = "BrickGrey" }
local GROUND = { Platform = true, Balcony = true, Parapet = true, Bridge = true } -- they are in the ground already
local SEEN = { LockSideR = true, LockSideL = true, LockTop = true }
for _, c in L.colliders do
	local name, x0, x1, y0, y1, z0, z1, material = table.unpack(c)
	if GROUND[name] then
		continue
	end
	local look = LOOK[if material == "Concrete" then "ConcreteDry" else WALL[name] or (if string.sub(name, 1, 4) == "Lock" then "BrickGrey" else "BrickSoot")]
	if string.sub(name, 1, 4) == "Shop" or SEEN[name] then
		M:box(x0, x1, y0, y1, z0, z1, look, "Buildings", name)
		continue
	end
	M:house(x0, x1, y0, y1, z0, z1, look[1], name)
	if name == "LockFrontR" or name == "LockFrontL" or name == "LockOver" then
		M:box(x0, x1, y0, math.min(y1, 12), z0 + 0.45, z1, look, "Buildings", "In" .. name, NO)
	elseif name == "MarcoWallR" or name == "MarcoWallM" or name == "MarcoOver" then
		M:box(x0, x1, y0, math.min(y1, 12), z0, z1 - 0.9, look, "Buildings", "In" .. name, NO)
	end
end
for _, w in { { "EmbankNear", -84, -67, 0, 19.5, 0, 40 }, { "EmbankFar", -84, -67, 0, 19.5, -100, -60 }, { "LotWall", 63, 130, 0, 12, 175, 177 }, { "LotWallE", 130, 131, 0, 12, 95, 177 }, { "LotWallS", 68, 130, 0, 12, 94, 95 } } do
	M:box(w[2], w[3], w[4], w[5], w[6], w[7], LOOK.BrickGrey, "Buildings", w[1])
end
for _, d in { { V(10, 34, 100), V(-117, 17, -30) }, { V(10, 34, 100), V(117, 17, -30) }, { V(12, 26, 80), V(124, 13, 135) } } do -- far dark blocks, you never get there
	M:part(d[1], d[2], { 40, 44, 50 }, "Concrete", "Buildings")
end

-- ===== small things
for _, x in { 13.5, 26.5 } do -- iron rail on the steps
	M:bar(V(x, 3.2, 62), V(x, 7.2, 70), 0.2, { 34, 36, 38 }, "Metal")
	M:bar(V(x, 0, 62.2), V(x, 3.2, 62.2), 0.2, { 34, 36, 38 }, "Metal")
	M:bar(V(x, 4, 69.8), V(x, 7.2, 69.8), 0.2, { 34, 36, 38 }, "Metal")
end
for _, l in L.laundry do -- cloth on the lines of the gangway
	local a, b = V(table.unpack(l[1])), V(table.unpack(l[2]))
	for i = 1, 3 do
		local q = a:Lerp(b, i / 4) - V(0, 2.1, 0)
		M:part(V(2, 2.6, 0.06), CFrame.lookAt(q, q + (b - a):Cross(Vector3.yAxis)), { 96 - i * 12, 98 - i * 10, 104 - i * 8 }, "Fabric", "Props", NO)
	end
end

-- ===== nobody leaves
for _, w in L.playerwalls do
	M:wall(w[2], w[3], w[4], w[5], w[6], w[7])
end
M:wall(-72, -71, 0, 40, -62, 2)
M:wall(78, 79, 0, 40, -62, 2)
M:wall(62.8, 63.2, 0, 40, 132, 148)

-- ===== lamps, then the finished fronts and things (a lamp body hangs itself into its lamp)
for _, l in L.lamps do
	M:lamp(l.id, l.pos, l.color, l.brightness, l.range, l.angle, if l.aim then V(table.unpack(l.aim)) else nil, l.zone, l.flicker, l.shadow)
end
M:places(K.data("m1_places.json"))

for _, p in F.Buildings:GetChildren() do -- big walls you see throw a shadow
	if p.Transparency == 0 and p.Size.Magnitude > 14 then
		p.CastShadow = true
	end
end

M:start(V(13.5, 0.1, -52), V(-3.5, 0.1, 8))
M:sky("M1_SkySide", "M1_SkyUp", "M1_SkyDown")
local C = Color3.fromRGB
M:look({ -- night, light rain, cold air. ClockTime 10: the "sun" is the moon, a picture sky goes black at night hours
	ClockTime = 10, Latitude = 75, Brightness = 0.3, Ambient = C(66, 75, 93), OutdoorAmbient = C(80, 92, 114), EnvDiffuse = 0.2, EnvSpecular = 1, Exposure = 0.2, ShiftTop = C(200, 215, 255),
	AtmoDensity = 0.3, AtmoOffset = 0, AtmoHaze = 1.4, AtmoColor = C(62, 72, 90), AtmoDecay = C(44, 50, 64),
	CCContrast = 0.03, CCSaturation = -0.06, CCBrightness = 0.01, CCTint = C(250, 252, 255),
	BloomIntensity = 0.55, BloomSize = 20, BloomThreshold = 1.1,
})
M:done()
