-- the Soldier (cartel man with the AKM): R6 blocks, 3D clothes, hair, scarred face. ServerStorage.Enemies.Soldier. SoldierAI makes a clone of him for every spawn part
local SS, RS = game:GetService("ServerStorage"), game:GetService("ReplicatedStorage")
local CF, V, C = CFrame.new, Vector3.new, Color3.fromRGB
local SKIN, SHIRT, JEANS = C(160, 112, 78), C(18, 19, 26), C(18, 26, 52) -- the blocks under shirt and jeans are dark: that is what you see when the clothes open
local m = K.r6("Soldier", { head = SKIN, arms = SKIN, torso = SHIRT, legs = JEANS, face = K.url("Face_Ninja") })

local CLOTHES = { -- block, model, mesh, offset from the middle of the block
	{ "Torso", "Soldier_Torso", V(-0.0023, 0.04, -0.0329) },
	{ "Left Arm", "Soldier_LeftArm", V(0.0019, 0.5432, 0.0019) },
	{ "Right Arm", "Soldier_RightArm", V(0.0019, 0.5432, 0.0019) },
	{ "Left Leg", "Soldier_LeftLeg", V(-0.0014, -0.0234, -0.0043) },
	{ "Right Leg", "Soldier_RightLeg", V(-0.0014, -0.0234, -0.0043) },
}
for _, c in CLOTHES do
	local mesh = K.ids[c[2]].meshes[1]
	local p = K.wear(m, c[1], K.mesh(c[2] .. "/" .. mesh), CF(c[3]))
	p.Name = "Clothes_" .. string.gsub(c[1], " ", "")
	p.TextureID = K.url("Soldier_Clothes")
	p.CastShadow = true
end
local hair = K.wear(m, "Head", K.mesh("Hair_Short/Handle"), CF(0, 0.1, 0.1))
hair.Name, hair.Size, hair.CastShadow = "Hair", hair.Size * 2.55, true
K.skin(hair, "Hair_Short")
hair.TextureID = K.url("Hair_Short_T")

local function plate(block, name, size, color, at) -- plain pieces that close a hole
	local p = K.off(K.new("Part", nil, { Name = name, Size = size, Color = color, Material = Enum.Material.SmoothPlastic, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }))
	return K.wear(m, block, p, CF(at))
end
for _, side in { "Left", "Right" } do
	plate(side .. " Arm", "Lining_" .. side, V(1.04, 0.9, 1.04), C(20, 20, 22), V(0, 0.57, 0)) -- dark inside of the sleeve
	plate(side .. " Leg", "Knee1_" .. side, V(1.07, 0.05, 1.07), C(41, 55, 85), V(0, 1.005, 0)) -- on one knee you look at the upper end of his leg
	plate(side .. " Leg", "Knee2_" .. side, V(0.80, 0.03, 0.74), C(37, 50, 77), V(0, 1.035, 0))
end

-- his rifle: the one of RS.Guns with its new look, smaller, one piece on the handle. Where it hangs: SoldierMoves (the brain sets it again for every man)
local Moves = K.require("SoldierMoves.lua")
local ak = RS.Guns.AKM:Clone()
for _, d in ak:GetDescendants() do
	if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("JointInstance") or d:IsA("WeldConstraint") then
		d:Destroy()
	end
end
ak:ScaleTo(Moves.GUN_SCALE)
local handle = ak.PrimaryPart
local hold = Moves.pose({ aim = 0, twist = 0, pitch = 0, breath = 0 }).gun
ak:PivotTo(m["Right Arm"].CFrame * hold * handle.CFrame:ToObjectSpace(ak:GetPivot()))
for _, p in ak:GetDescendants() do
	if p:IsA("BasePart") then
		K.off(p)
		p.Anchored, p.Massless = false, true
		if p ~= handle then
			K.new("WeldConstraint", p, { Part0 = handle, Part1 = p })
		end
	end
end
K.new("Weld", handle, { Part0 = m["Right Arm"], Part1 = handle, C0 = hold })
ak.Name, ak.Parent = "AKM", m

local store = K.folder(SS, "Enemies")
local old = store:FindFirstChild("Soldier")
if old then
	old:Destroy()
end
m.Parent = store
