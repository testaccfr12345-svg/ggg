local va = game.ReplicatedStorage:FindFirstChild("ViewArms")
va:ClearAllChildren()
for _, n in ipairs({ "LeftArm", "RightArm" }) do
	local a = Instance.new("Part")
	a.Name = n
	a.Size = Vector3.new(0.8, 3.84, 0.83)
	a.Color = Color3.fromRGB(234, 196, 160)
	a.Material = Enum.Material.SmoothPlastic
	a.TopSurface = Enum.SurfaceType.Smooth
	a.BottomSurface = Enum.SurfaceType.Smooth
	a.Parent = va
end
return #va:GetChildren()
