-- floor and wall materials (MaterialVariant), pictures out of the table. tile = studs one picture covers
local MS = game:GetService("MaterialService")
local LIST = { -- name, base, tile, colour _C, normal _N, roughness _R
	{ "M1_AsphaltWet", "Asphalt", 14, "M1_AsphaltWet", "M1_AsphaltWet", "M1_AsphaltWet" },
	{ "M1_SlabWet", "Concrete", 6, "M1_SlabWet", "M1_SlabWet", "M1_SlabWet" },
	{ "M1_ConcreteWet", "Concrete", 10, "M1_ConcreteWet", "M1_ConcreteWet", "M1_ConcreteWet" },
	{ "M1_ConcreteDry", "Concrete", 10, "M1_ConcreteDry", "M1_ConcreteWet", "M1_ConcreteDry" },
	{ "M1_BrickSoot", "Brick", 10, "M1_BrickSoot", "M1_BrickSoot", "M1_BrickSoot" },
	{ "M1_BrickGrey", "Brick", 10, "M1_BrickGrey", "M1_BrickSoot", "M1_BrickSoot" },
	{ "M1_Plaster", "Concrete", 10, "M1_Plaster", "M1_Plaster", "M1_Plaster" },
	{ "HitRoad", "Asphalt", 10, "HitRoad", "HitRoad" },
	{ "HitBrickA", "Brick", 6, "HitBrickA", "HitBrickA" },
	{ "HitBrickB", "Brick", 6, "HitBrickB", "HitBrickB" },
	{ "HitBrickC", "Brick", 6, "HitBrickC", "HitBrickC" },
	{ "HitWood", "Wood", 4, "HitWood", "HitWood" },
	{ "HitRust", "CorrodedMetal", 5, "HitRust", "HitRust" },
	{ "HitCrate", "WoodPlanks", 4, "HitCrate", "HitCrate" },
	{ "HitCardboard", "Cardboard", 4, "HitCardboard", "HitCardboard" },
	{ "HitConcrete", "Concrete", 14, "HitConcrete", "HitConcrete" },
	{ "HitMetal", "Metal", 6, "HitMetal", "HitMetal" },
	{ "HitPlastic", "Plastic", 4, "HitPlastic", "HitPlastic" },
	{ "HitFabric", "Fabric", 2, "HitFabric", "HitFabric" },
}
for _, d in LIST do
	K.fresh(MS, "MaterialVariant", d[1], {
		BaseMaterial = Enum.Material[d[2]], StudsPerTile = d[3],
		ColorMap = K.url(d[4] .. "_C"), NormalMap = K.url(d[5] .. "_N"), RoughnessMap = if d[6] then K.url(d[6] .. "_R") else "",
	})
end
