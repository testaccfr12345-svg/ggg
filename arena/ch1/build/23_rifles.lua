-- the two rifles of the later parts: AWM (roofs of Mission 3) and M4A1. Viewmodels like the AKM's (HumanoidRootPart > Gun > parts), their shells, their tools.
-- Shapes and pictures: arena/ch1/guns (README there). gun.json says what moves and what hangs on what
local RS, SS, SP = game:GetService("ReplicatedStorage"), game:GetService("ServerStorage"), game:GetService("StarterPack")
local old = RS.AKM_Viewmodel

local function v3(t)
	return Vector3.new(t[1], t[2], t[3])
end
local function block(parent, name, size)
	return K.off(K.new("Part", parent, { Name = name, Size = Vector3.one * size, CFrame = CFrame.new(), Transparency = 1, Massless = true }))
end
local function joint(class, name, a, b, c0)
	b.CFrame = a.CFrame * c0
	return K.new(class, a, { Name = name, Part0 = a, Part1 = b, C0 = c0, C1 = CFrame.new() })
end

for _, file in { "awm/gun.json", "m4a1/gun.json" } do
	local d = K.data(file)
	local grip = v3(d.grip)
	local vm = K.fresh(RS, "Model", d.view, {})
	local root = block(vm, "HumanoidRootPart", 0.2)
	root.Anchored = true
	local gun = block(vm, "Gun", 0.11)
	joint("Motor6D", "Gun", root, gun, CFrame.new())
	vm.PrimaryPart = root
	K.new("Attachment", gun, { Name = "Muzzle", CFrame = CFrame.new(v3(d.muzzle) - grip) })
	K.new("Attachment", gun, { Name = "MuzzleTip", CFrame = CFrame.new(v3(d.muzzle) - grip - Vector3.zAxis * 0.55) })
	for _, side in { "RightArm", "LeftArm" } do -- the same two bare arms
		local from = old.Gun[side]
		local arm = from.Part1:Clone()
		for _, x in arm:GetChildren() do
			if x:IsA("JointInstance") then
				x:Destroy()
			end
		end
		arm.Name, arm.Parent = side, vm
		joint("Motor6D", side, gun, arm, from.C0)
	end
	local parts, place = {}, {}
	for _, p in K.model(d.model, "Precise"):GetChildren() do
		parts[p.Name], place[p.Name] = p, p.CFrame.Position
		p.Anchored, p.Massless = false, true
		p.Parent = vm
		if table.find(d.glass or {}, p.Name) then
			p.Color, p.Transparency, p.Reflectance = Color3.fromRGB(150, 74, 30), 0.45, 0.12
		elseif p.Name == d.dot then -- the red point: far too small to be seen in its real size, and it glows
			p:Destroy()
			p = K.off(K.new("Part", vm, { Name = d.dot, Shape = Enum.PartType.Ball, Size = Vector3.one * 0.0105, Color = Color3.fromRGB(255, 26, 14), Material = Enum.Material.Neon, Massless = true }))
			parts[d.dot], place[d.dot] = p, v3(d.dotAt)
		else
			K.skin(p, d.skins[p.Name] or d.skins["*"])
		end
	end
	for name, p in parts do
		if table.find(d.joints, name) then
			joint("Motor6D", name, gun, p, CFrame.new(place[name] - grip))
		elseif not d.on[name] then
			joint("Weld", "Weld", gun, p, CFrame.new(place[name] - grip))
		end
	end
	for name, base in d.on do -- the rounds lie in the magazine and move with it
		local w = joint("Weld", "Weld", parts[base], parts[name], CFrame.new(place[name] - place[base]))
		w.Parent = parts[name]
	end
	-- the shell that flies out of it
	local c = K.mesh("GunCases/" .. d.case.model, { Name = d.case.name, Color = Color3.fromRGB(204, 163, 78), Material = Enum.Material.Metal, Reflectance = 0.06, Anchored = false })
	local box = RS.GunFX
	if box:FindFirstChild(c.Name) then
		box[c.Name]:Destroy()
	end
	c.Parent = box
	-- its tool, like in 22_tools
	local t = K.fresh(SS.Tools, "Tool", d.gun, { RequiresHandle = false, CanBeDropped = false })
	if _G.BUILD_FLAGS.dev or _G.BUILD_FLAGS.map == "none" then
		if SP:FindFirstChild(t.Name) then
			SP[t.Name]:Destroy()
		end
		t:Clone().Parent = SP
	end
end
-- on the test grounds every gun has more rounds than anybody can shoot (GunConfig asks for it)
RS:SetAttribute("DevRounds", if _G.BUILD_FLAGS.dev then 500 else nil)
