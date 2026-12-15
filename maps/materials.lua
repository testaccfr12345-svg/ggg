local MS = game:GetService("MaterialService")
local M = Enum.Material
local SET = {
	{ "HitRoad", M.Asphalt, 128755826785447, 129349916352116, 24 },
	{ "HitBrick", M.Brick, 126468105584414, 74453003151632, 6 },
	{ "HitPlanks", M.Wood, 120705425298354, 93223060261967, 4 },
	{ "HitCrate", M.WoodPlanks, 114898639216952, 85422503521461, 4 },
	{ "HitCardboard", M.Cardboard, 113889535779414, 100229103973692, 4 },
}
for _, s in ipairs(SET) do
	local v = MS:FindFirstChild(s[1]) or Instance.new("MaterialVariant")
	v.Name = s[1]
	v.BaseMaterial = s[2]
	v.ColorMap = "rbxassetid://" .. s[3]
	v.NormalMap = "rbxassetid://" .. s[4]
	v.StudsPerTile = s[5]
	v.Parent = MS
	MS:SetBaseMaterialOverride(s[2], s[1])
end
return #MS:GetChildren()
