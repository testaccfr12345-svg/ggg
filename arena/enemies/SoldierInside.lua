-- Edit-time (run once in Studio, not a game script): what you see when the soldier's legs or arms open is dark cloth, not skin.
-- His clothes are hollow meshes over the body blocks: the blocks under the shirt and the jeans get the dark colour of the inside, the sleeves get a lining.
local m = game:GetService("ServerStorage").Enemies.Soldier
local SHIRT, JEANS = Color3.fromRGB(18, 19, 26), Color3.fromRGB(18, 26, 52)
local bc = m:FindFirstChildOfClass("BodyColors")
if bc then
	bc.TorsoColor3, bc.LeftLegColor3, bc.RightLegColor3 = SHIRT, JEANS, JEANS
end
m.Torso.Color, m["Left Leg"].Color, m["Right Leg"].Color = SHIRT, JEANS, JEANS
for _, side in ipairs({ "Left", "Right" }) do
	local arm = m[side .. " Arm"]
	local old = m:FindFirstChild("Lining_" .. side)
	if old then
		old:Destroy()
	end
	local p, w = Instance.new("Part"), Instance.new("Weld")
	p.Name = "Lining_" .. side
	p.Size, p.Color, p.Material = Vector3.new(1.04, 0.9, 1.04), Color3.fromRGB(20, 20, 22), Enum.Material.SmoothPlastic
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	w.Part0, w.Part1, w.C0 = arm, p, CFrame.new(0, 0.57, 0)
	p.CFrame = arm.CFrame * w.C0
	w.Parent = p
	p.Parent = m
end
return "ok"
