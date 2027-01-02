-- the walls and the floor of the room in the film (MaterialVariant), pictures of models/house. Own step: the sets of step 40 are kept between builds, MaterialService is not
local MS = game:GetService("MaterialService")
for _, d in { { "Film_Peeled", "Concrete", 9, "Hs_T_Peeled" }, { "Film_Boards", "WoodPlanks", 7, "Hs_T_FloorWood" } } do -- name, base, studs one picture covers, pictures
	if K.has(d[4] .. "_C") then
		K.fresh(MS, "MaterialVariant", d[1], {
			BaseMaterial = Enum.Material[d[2]], StudsPerTile = d[3],
			ColorMap = K.url(d[4] .. "_C"), NormalMap = K.url(d[4] .. "_N"), RoughnessMap = K.url(d[4] .. "_R"),
		})
	end
end
