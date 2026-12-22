-- Edit-time (run once in Studio, not a game script, like SoldierInside): the upper ends of his legs get a thin plate in the blue of the jeans.
-- On one knee the end of the right leg is his knee and looks straight at the player. There the clothes picture is black and lies exactly in the leg block: a dark tile with patches, lit up by every shot.
-- Standing the plates are inside the jacket. No picture, no upload.
local m = game:GetService("ServerStorage").Enemies.Soldier
for _, side in ipairs({ "Left", "Right" }) do
	local leg = m[side .. " Leg"]
	for i, one in ipairs({
		{ 1.005, Vector3.new(1.07, 0.05, 1.07), Color3.fromRGB(41, 55, 85) }, -- the jeans
		{ 1.035, Vector3.new(0.80, 0.03, 0.74), Color3.fromRGB(37, 50, 77) }, -- worn cloth on the knee
	}) do
		local name = "Knee" .. i .. "_" .. side
		local old = m:FindFirstChild(name)
		if old then
			old:Destroy()
		end
		local p, w = Instance.new("Part"), Instance.new("Weld")
		p.Name, p.Size, p.Color, p.Material = name, one[2], one[3], Enum.Material.SmoothPlastic
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		w.Part0, w.Part1, w.C0 = leg, p, CFrame.new(0, one[1], 0)
		p.CFrame = leg.CFrame * w.C0
		w.Parent = p
		p.Parent = m
	end
end
return "ok"
