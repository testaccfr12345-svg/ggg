-- Mission 4, what he has in his hands: Marco's cap, the car key, Elena's folder with its prints, the shotgun that lies there. Result: ReplicatedStorage.Things.<name>, cloned by missions/M4_Play and Props (loot)
local V = Vector3.new
local box = K.folder(game:GetService("ReplicatedStorage"), "Things")
local function put(name, from, sets, plain)
	local old = box:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local m
	if K.has(from) then
		if K.ids[from].kind == "mesh" then
			m = Instance.new("Model")
			K.mesh(from).Parent = m
		else
			m = K.model(from)
		end
		for _, p in m:GetChildren() do
			local set = sets and (sets[p.Name] or sets[1])
			if set and K.has(set .. "_C") then
				K.skin(p, set)
			elseif plain then
				p.Color, p.Material = Color3.fromRGB(plain[1], plain[2], plain[3]), Enum.Material.SmoothPlastic
			end
		end
	else -- the finished model is not there yet
		m = Instance.new("Model")
		local p = K.new("Part", m, { Name = "Body", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Material = Enum.Material.Fabric })
		plain = plain or { 150, 34, 30 }
		p.Color, p.Size = Color3.fromRGB(plain[1], plain[2], plain[3]), V(1.2, 0.5, 1.2)
	end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		end
	end
	m.Name, m.WorldPivot, m.Parent = name, CFrame.new(), box
end
put("MarcoCap", "MarcoCap", { "M4_Small" }, { 158, 34, 30 })
put("CarFob", "CarFob", { "M4_Small" }, { 34, 36, 40 })
put("ElenaFolder", "It_Folder", nil, { 122, 124, 122 })
for _, n in { "4", "B", "C" } do
	put("PhotoPrint" .. n, "PhotoPrint" .. n, { Picture = "M4_Photo" .. n, Paper = "M4_None" }, { 226, 222, 210 })
end
put("Shotgun", "MenGuns/R870_Body", nil, { 40, 42, 44 })
K.say("M4 things: cap, key, folder, 3 prints, shotgun")
