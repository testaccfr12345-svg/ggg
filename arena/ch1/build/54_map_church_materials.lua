-- surfaces of Map_Church. MaterialService is not kept between builds, so this step always runs. Pictures made by maps/Map_Church/make/surfaces.py
local MS = game:GetService("MaterialService")
for _, d in { -- name, base material (steps, bullets and dust ask for it), studs one picture covers
	{ "Lime", "Concrete", 15 },
	{ "Dado", "Concrete", 11 },
	{ "Floor", "Slate", 9 },
	{ "Cobble", "Cobblestone", 11 },
	{ "Oak", "Wood", 7 },
	{ "Boards", "WoodPlanks", 9 },
	{ "Tiles", "Slate", 9 },
	{ "Stone", "Concrete", 9 },
	{ "Outside", "Concrete", 17 },
} do
	local n = "Church_" .. d[1]
	K.fresh(MS, "MaterialVariant", n, { BaseMaterial = Enum.Material[d[2]], StudsPerTile = d[3], ColorMap = K.url(n .. "_C"), NormalMap = K.url(n .. "_N"), RoughnessMap = K.url(n .. "_R") })
end
