-- loads the finished models and puts every mesh on its measured place
local IS, SS = game:GetService("InsertService"), game:GetService("ServerStorage")
local map = SS.Maps.Map_M1
local folder = map:FindFirstChild(KIND == "houses" and "Houses" or "Things") or Instance.new("Folder")
folder.Name = KIND == "houses" and "Houses" or "Things"
folder.Parent = map
local store = SS:FindFirstChild("M1Models") or Instance.new("Folder")
store.Name = "M1Models"
store.Parent = SS
local bad, count = {}, 0
local function skin(p, s)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.CollisionFidelity = Enum.CollisionFidelity.Box
	pcall(function() p.RenderFidelity = Enum.RenderFidelity.Automatic end)
	p.Color = Color3.new(1, 1, 1)
	if s.col and not s.C then -- glass, wires, glowing parts
		p.Color, p.Transparency = Color3.fromRGB(unpack(s.col)), s.tr or 0
		pcall(function() p.Material = Enum.Material[s.mat or "SmoothPlastic"] end)
		return
	end
	if s.neon then
		p.Material, p.Color = Enum.Material.Neon, Color3.fromRGB(unpack(s.neon))
		p:SetAttribute("LitOrder", s.order or 0)
		return
	end
	pcall(function() p.Material = Enum.Material[s.mat or "Concrete"] end)
	if s.C then
		p.TextureID = "rbxassetid://" .. s.C
		local a = Instance.new("SurfaceAppearance")
		local ok, e = pcall(function()
			a.ColorMap = "rbxassetid://" .. s.C
			if s.alpha then a.AlphaMode = Enum.AlphaMode.Transparency end
			if s.N then a.NormalMap = "rbxassetid://" .. s.N end
			if s.R then a.RoughnessMap = "rbxassetid://" .. s.R end
			if p.Name:find("Brick") then pcall(function() a.Color = Color3.fromRGB(186, 196, 206) end) end -- old wet brick, not orange
			a.Parent = p
		end)
		if s.alpha then p.Transparency = s.tr or 0.02 end
		if not ok then bad[#bad + 1] = "skin " .. tostring(e):sub(1, 60) end
	end
end
for _, d in ipairs(LIST) do
	for _, c in ipairs(folder:GetChildren()) do
		if c.Name == d.name or c.Name == "Dark_" .. d.name then c:Destroy() end
	end
	local m = store:FindFirstChild(d.name .. "_" .. d.id)
	if not m then
		local ok, got = pcall(function() return IS:LoadAsset(d.id) end)
		if ok then
			m = got:GetChildren()[1]
			m.Name = d.name .. "_" .. d.id
			if m:IsA("Model") then m:ScaleTo(0.01) end
			m.Parent = store
			got:Destroy()
		else
			bad[#bad + 1] = d.name .. " " .. tostring(got):sub(1, 60)
		end
	end
	if m and m:IsA("Model") then -- the upload shrinks what is bigger than 2048 before the scale: back to the measured size
		local big, want
		for _, p in ipairs(m:GetDescendants()) do
			local k = p:IsA("BasePart") and d.meshes[p.Name]
			if k and (not big or k.size.Magnitude > want) then big, want = p, k.size.Magnitude end
		end
		if big and math.abs(want / big.Size.Magnitude - 1) > 0.004 then m:ScaleTo(m:GetScale() * want / big.Size.Magnitude) end
	end
	if m then
		local places = d.inst or { d.cf or CFrame.new() }
		for i, at in ipairs(places) do
			local id, scale = nil, 1
			if typeof(at) == "table" then at, id, scale = at[1], at[2], at[3] end
			local lampModel = id and map.Lights:FindFirstChild("Lamp_" .. (d.name == "DinerSign" and "N1" or id))
			if lampModel and lampModel:FindFirstChild(d.name) then lampModel[d.name]:Destroy() end
			local c = m:Clone()
			c.Name = d.name
			for k, v in pairs(d.attr or {}) do c:SetAttribute(k, v) end
			if id then c:SetAttribute("Place", id) end
			if lampModel then c:SetAttribute("Finished", true) end
			for _, b in ipairs(d.collide or {}) do -- what you bump into and hit
				local w = Instance.new("Part")
				w.Name, w.Anchored, w.Transparency, w.CanTouch, w.CastShadow = "Solid", true, 1, false, false
				w.Size, w.CFrame, w.Material, w.Color = b.size * scale, at * CFrame.new(b.at * scale) * CFrame.Angles(0, math.rad(b.yaw), 0), Enum.Material.Metal, Color3.fromRGB(70, 72, 74)
				w:SetAttribute("Surface", true)
				w:SetAttribute("Solid", true)
				w.Parent = c
			end
			for _, p in ipairs(c:GetDescendants()) do
				if p:IsA("BasePart") and not p:GetAttribute("Solid") then
					local s = d.meshes[p.Name]
					if not s then
						if p.Name ~= "Cube" and i == 1 then bad[#bad + 1] = d.name .. " unknown mesh " .. p.Name end
						p:Destroy()
					else
						if i == 1 and (p.Size - s.size).Magnitude > 0.1 and (p.Size - Vector3.new(s.size.Z, s.size.Y, s.size.X)).Magnitude > 0.1 then bad[#bad + 1] = string.format("%s.%s size %.2f %.2f %.2f wanted %.2f %.2f %.2f", d.name, p.Name, p.Size.X, p.Size.Y, p.Size.Z, s.size.X, s.size.Y, s.size.Z) end
						if not p:GetAttribute("Skinned") then skin(p, s) p:SetAttribute("Skinned", true) end
						if KIND == "things" then
							p.Size = s.size * scale
							p.CastShadow = d.shadow == true
							if p.Name == "RedN" or p.Name == "RedFaceN" then p:SetAttribute("Letter", "N") end
						end
						p.CFrame = d.inst and at * CFrame.new((s.off or Vector3.zero) * scale) or s.cf or at
						count += 1
					end
				end
			end
			c.Parent = lampModel or folder
		end
		if d.dark then
			local b = Instance.new("Part")
			b.Name, b.Anchored, b.CanCollide, b.CanQuery, b.Size, b.CFrame, b.Color, b.Material, b.Parent = "Dark_" .. d.name, true, false, false, d.dark.size, d.dark.cf, Color3.fromRGB(unpack(d.dark.col)), Enum.Material.SmoothPlastic, folder
		end
	end
end
if KIND == "houses" then -- the flat walls carry bullets and feet from now on, nobody sees them
	for _, p in ipairs(map.Buildings:GetChildren()) do
		if p:IsA("BasePart") and p:GetAttribute("Surface") and p:GetAttribute("House") then p.Transparency = 1 p.CastShadow = false end
	end
end
local report = count .. " meshes placed. problems " .. #bad .. ": " .. table.concat(bad, " | "):sub(1, 1200)
map:SetAttribute("ImportReport", report)
return report
