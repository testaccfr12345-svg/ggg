local MS = game:GetService("MaterialService")
local M = Enum.Material
local SET = {
	{ "HitRoad", M.Asphalt, 83804955896067, 73749128299857, 10 },
	{ "HitBrickA", M.Brick, 106617329474457, 119476182900821, 6 },
	{ "HitBrickB", M.Brick, 89827622150393, 76935767591794, 6 },
	{ "HitBrickC", M.Brick, 82516733483794, 76868760802200, 6 },
	{ "HitWood", M.Wood, 78795806344169, 86921311166244, 4 },
	{ "HitRust", M.CorrodedMetal, 102520481863630, 82511507676881, 5 },
	{ "HitCrate", M.WoodPlanks, 114898639216952, 85422503521461, 4 },
	{ "HitCardboard", M.Cardboard, 113889535779414, 100229103973692, 4 },
	{ "HitConcrete", M.Concrete, 95910736516911, 131492988788530, 14 },
	{ "HitMetal", M.Metal, 76272467071569, 117520726530131, 6 },
	{ "HitPlastic", M.Plastic, 94471903406178, 84401522394172, 4 },
	{ "HitFabric", M.Fabric, 76959300105306, 83804132850460, 2 },
}
for _, s in ipairs(SET) do
	local v = MS:FindFirstChild(s[1]) or Instance.new("MaterialVariant")
	v.Name = s[1]
	v.BaseMaterial = s[2]
	v.ColorMap = "rbxassetid://" .. s[3]
	v.NormalMap = "rbxassetid://" .. s[4]
	v.StudsPerTile = s[5]
	v.Parent = MS
end
for _, n in ipairs({ "HitBrick", "HitPlanks" }) do
	local old = MS:FindFirstChild(n)
	if old then old:Destroy() end
end
for _, m in ipairs({ M.Asphalt, M.Brick, M.Wood, M.WoodPlanks, M.Cardboard }) do
	MS:SetBaseMaterialOverride(m, "")
end
return #MS:GetChildren()
