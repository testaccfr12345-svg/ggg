-- the concrete of the garage (Map_M4): pictures made by maps/Map_M4/make/textures.py. tile = studs one picture covers
local MS = game:GetService("MaterialService")
for _, d in { { "M4_Floor", 18 }, { "M4_Ramp", 12 }, { "M4_Wall", 12 }, { "M4_Ceil", 12 }, { "M4_Band", 9 } } do
	K.fresh(MS, "MaterialVariant", d[1], { BaseMaterial = Enum.Material.Concrete, StudsPerTile = d[2], ColorMap = K.url(d[1] .. "_C"), NormalMap = K.url(d[1] .. "_N"), RoughnessMap = K.url(d[1] .. "_R") })
end
