local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local old = workspace:FindFirstChild("AbandonedWarehouse") if old then old:Destroy() end
local rng = Random.new(7)
local M = Instance.new("Model")
M.Name = "AbandonedWarehouse"
M.Parent = workspace

local function part(size, cf, color, mat, parent, shape)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Parent = parent or M
	return p
end

local CONC = Color3.fromRGB(78, 76, 72)
local CONC2 = Color3.fromRGB(62, 61, 58)
local RUST = Color3.fromRGB(92, 58, 38)
local W, D, H = 120, 84, 26
local base = Vector3.new(0, 0, -30)

part(Vector3.new(W, 1, D), CFrame.new(base + Vector3.new(0, 0.5, 0)), Color3.fromRGB(58, 57, 54), Enum.Material.Concrete)
for i = 1, 14 do
	local s = rng:NextNumber(4, 12)
	local p = part(Vector3.new(s, 0.05, s * rng:NextNumber(0.5, 1.2)), CFrame.new(base + Vector3.new(rng:NextNumber(-55, 55), 1.03, rng:NextNumber(-38, 38))) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), Color3.fromRGB(40, 40, 38), Enum.Material.Slate)
	p.CanCollide = false
	p.Transparency = 0.3
end

local function wall(len, axis, offset, gaps)
	local x0 = -len / 2
	local segs = {}
	local cur = x0
	for _, g in ipairs(gaps) do
		table.insert(segs, { cur, g[1] })
		cur = g[2]
	end
	table.insert(segs, { cur, len / 2 })
	for _, sgm in ipairs(segs) do
		local a, b = sgm[1], sgm[2]
		if b - a > 0.1 then
			local mid = (a + b) / 2
			local pos = axis == "x" and Vector3.new(mid, H / 2 + 1, offset) or Vector3.new(offset, H / 2 + 1, mid)
			local size = axis == "x" and Vector3.new(b - a, H, 2) or Vector3.new(2, H, b - a)
			part(size, CFrame.new(base + pos), CONC, Enum.Material.Concrete)
		end
	end
	for _, g in ipairs(gaps) do
		local mid = (g[1] + g[2]) / 2
		local w = g[2] - g[1]
		local hh = g[3] or 0
		if hh > 0 then
			local pos = axis == "x" and Vector3.new(mid, hh / 2 + 1, offset) or Vector3.new(offset, hh / 2 + 1, mid)
			local size = axis == "x" and Vector3.new(w, hh, 2) or Vector3.new(2, hh, w)
			part(size, CFrame.new(base + pos), CONC2, Enum.Material.Concrete)
		end
		local top = H - (g[4] or 0)
		local lintel = axis == "x" and Vector3.new(mid, top - 2 + 1, offset) or Vector3.new(offset, top - 2 + 1, mid)
		local lsize = axis == "x" and Vector3.new(w, 4, 2) or Vector3.new(2, 4, w)
		if g[4] then part(lsize, CFrame.new(base + lintel), CONC2, Enum.Material.Concrete) end
	end
end
wall(W, "x", -D / 2, { { -40, -28, 5, 10 }, { -6, 6, 0, 8 }, { 24, 38, 7, 9 } })
wall(W, "x", D / 2, { { -34, -20, 6, 9 }, { 10, 22, 0, 10 } })
wall(D, "z", -W / 2, { { -20, -8, 6, 9 }, { 14, 26, 5, 10 } })
wall(D, "z", W / 2, { { -30, -18, 0, 10 }, { 8, 22, 6, 9 } })

for x = -40, 40, 20 do
	for z = -20, 20, 20 do
		local h = H
		if rng:NextNumber() < 0.15 then h = rng:NextNumber(6, 14) end
		part(Vector3.new(2.4, h, 2.4), CFrame.new(base + Vector3.new(x, h / 2 + 1, z)), CONC2, Enum.Material.Concrete)
		if h < H then
			for i = 1, 4 do
				local c = part(Vector3.new(rng:NextNumber(0.6, 1.6), rng:NextNumber(0.5, 1.2), rng:NextNumber(0.6, 1.6)), CFrame.new(base + Vector3.new(x + rng:NextNumber(-3, 3), 1.4, z + rng:NextNumber(-3, 3))) * CFrame.Angles(rng:NextNumber(0, 1), rng:NextNumber(0, 6), rng:NextNumber(0, 1)), CONC2, Enum.Material.Concrete)
				c.CanCollide = false
			end
		end
	end
end

local holes = { { -30, 10, 12 }, { 18, -14, 10 }, { 34, 22, 8 } }
for x = -W / 2 + 6, W / 2 - 6, 12 do
	for z = -D / 2 + 6, D / 2 - 6, 12 do
		local hole = false
		for _, hl in ipairs(holes) do
			if math.abs(x - hl[1]) < hl[3] / 2 + 2 and math.abs(z - hl[2]) < hl[3] / 2 + 2 then hole = true end
		end
		if not hole then
			part(Vector3.new(12, 1, 12), CFrame.new(base + Vector3.new(x, H + 1.5, z)), Color3.fromRGB(50, 48, 46), Enum.Material.CorrodedMetal)
		end
	end
end
for x = -W / 2 + 10, W / 2 - 10, 20 do
	part(Vector3.new(1, 1.6, D), CFrame.new(base + Vector3.new(x, H - 0.2, 0)), RUST, Enum.Material.CorrodedMetal)
end

local function crate(pos, s, rot)
	local c = part(Vector3.new(s, s, s), CFrame.new(base + pos + Vector3.new(0, s / 2 + 1, 0)) * CFrame.Angles(0, rot, 0), Color3.fromRGB(96, 74, 50), Enum.Material.WoodPlanks)
	return c
end
for _, c in ipairs({ { -22, -6, 4 }, { -18, -6, 4 }, { -20, -6, 4, 4 }, { 26, 8, 5 }, { 30, 12, 4 }, { -44, 26, 4 }, { 8, -28, 5 }, { 12, -27, 3 }, { 44, -24, 4 } }) do
	local p = crate(Vector3.new(c[1], c[4] or 0, c[2]), c[3], rng:NextNumber(-0.4, 0.4))
	p.Name = "Crate"
end
for i = 1, 12 do
	local pos = Vector3.new(rng:NextNumber(-52, 52), 0, rng:NextNumber(-36, 22))
	local tipped = rng:NextNumber() < 0.3
	local cf = CFrame.new(base + pos + Vector3.new(0, tipped and 2.1 or 2.5, 0)) * (tipped and CFrame.Angles(0, rng:NextNumber(0, 6), math.rad(90)) or CFrame.Angles(0, 0, math.rad(90)))
	part(Vector3.new(3, 2.2, 2.2), cf, Color3.fromRGB(rng:NextInteger(60, 90), rng:NextInteger(40, 55), rng:NextInteger(30, 40)), Enum.Material.CorrodedMetal, nil, Enum.PartType.Cylinder)
end
for i = 1, 30 do
	local s = rng:NextNumber(0.4, 1.4)
	local d = part(Vector3.new(s, s * 0.6, s * rng:NextNumber(0.6, 1.4)), CFrame.new(base + Vector3.new(rng:NextNumber(-56, 56), 1 + s * 0.3, rng:NextNumber(-40, 40))) * CFrame.Angles(rng:NextNumber(0, 1), rng:NextNumber(0, 6), rng:NextNumber(0, 1)), CONC2, Enum.Material.Concrete)
	d.CanCollide = false
end

part(Vector3.new(4, 1, 60), CFrame.new(base + Vector3.new(-50, 14, 0)), RUST, Enum.Material.DiamondPlate)
part(Vector3.new(0.3, 3, 60), CFrame.new(base + Vector3.new(-48.2, 16, 0)), RUST, Enum.Material.CorrodedMetal)
for z = -28, 28, 14 do
	part(Vector3.new(0.6, 13, 0.6), CFrame.new(base + Vector3.new(-48.5, 7.5, z)), RUST, Enum.Material.CorrodedMetal)
end

local lights = {}
local function lamp(pos, color, bright, range, flicker)
	local cord = part(Vector3.new(0.1, H - pos.Y + 1, 0.1), CFrame.new(base + Vector3.new(pos.X, (H + 1 + pos.Y) / 2, pos.Z)), Color3.fromRGB(20, 20, 20), Enum.Material.Metal)
	cord.CanCollide = false
	local shade = part(Vector3.new(2.2, 0.8, 2.2), CFrame.new(base + pos + Vector3.new(0, 0.4, 0)), Color3.fromRGB(40, 42, 40), Enum.Material.Metal, nil, Enum.PartType.Cylinder)
	shade.CFrame = CFrame.new(base + pos + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90))
	shade.CanCollide = false
	local bulb = part(Vector3.new(0.6, 0.6, 0.6), CFrame.new(base + pos), color, Enum.Material.Neon, nil, Enum.PartType.Ball)
	bulb.CanCollide = false
	bulb.Name = flicker and "FlickerBulb" or "Bulb"
	local l = Instance.new("SpotLight")
	l.Face = Enum.NormalId.Bottom
	l.Angle = 110
	l.Color = color
	l.Brightness = bright * 1.8
	l.Range = range + 10
	l.Shadows = true
	l.Parent = bulb
	local g = Instance.new("PointLight")
	g.Color = color
	g.Brightness = bright * 0.6
	g.Range = 16
	g.Shadows = false
	g.Parent = bulb
	table.insert(lights, bulb)
end
lamp(Vector3.new(-20, 16, -4), Color3.fromRGB(255, 196, 130), 2.2, 30)
lamp(Vector3.new(22, 16, 10), Color3.fromRGB(255, 190, 120), 2.0, 28, true)
lamp(Vector3.new(0, 15, -26), Color3.fromRGB(210, 225, 255), 1.6, 26)
lamp(Vector3.new(40, 17, -22), Color3.fromRGB(255, 200, 140), 1.8, 26)
lamp(Vector3.new(-42, 16, 24), Color3.fromRGB(255, 120, 80), 1.4, 22, true)
lamp(Vector3.new(8, 15, 26), Color3.fromRGB(255, 205, 150), 1.6, 24)

local fl = Instance.new("Script")
fl.Name = "Flicker"
fl.Source = [[local bulbs = {}
for _, d in ipairs(script.Parent:GetDescendants()) do
	if d.Name == "FlickerBulb" then table.insert(bulbs, d) end
end
for _, b in ipairs(bulbs) do
	task.spawn(function()
		local lights = { b:FindFirstChildOfClass("SpotLight"), b:FindFirstChildOfClass("PointLight") }
		local base = {}
		for i, l in ipairs(lights) do base[i] = l.Brightness end
		local col = b.Color
		while b.Parent do
			task.wait(math.random() * 3 + 0.6)
			for _ = 1, math.random(1, 4) do
				for _, l in ipairs(lights) do l.Enabled = false end
				b.Color = Color3.fromRGB(30, 26, 22)
				task.wait(math.random() * 0.08 + 0.03)
				for i, l in ipairs(lights) do l.Enabled = true l.Brightness = base[i] * (0.6 + math.random() * 0.5) end
				b.Color = col
				task.wait(math.random() * 0.12 + 0.04)
			end
			for i, l in ipairs(lights) do l.Brightness = base[i] end
		end
	end)
end
]]
fl.Parent = M

Lighting.ClockTime = 14.5
Lighting.Brightness = 3
Lighting.Ambient = Color3.fromRGB(165, 165, 170)
Lighting.OutdoorAmbient = Color3.fromRGB(150, 152, 160)
Lighting.EnvironmentDiffuseScale = 1
Lighting.EnvironmentSpecularScale = 1
Lighting.ExposureCompensation = 0.3
Lighting.GlobalShadows = true
Lighting.FogColor = Color3.fromRGB(190, 198, 210)
Lighting.FogStart = 0
Lighting.FogEnd = 100000
pcall(function() Lighting.Technology = Enum.Technology.Future end)
local atm = Lighting:FindFirstChildOfClass("Atmosphere")
if atm then
	atm.Density = 0.28
	atm.Offset = 0
	atm.Color = Color3.fromRGB(199, 206, 216)
	atm.Decay = Color3.fromRGB(106, 112, 125)
	atm.Glare = 0
	atm.Haze = 1.2
end
local dof = Lighting:FindFirstChildOfClass("DepthOfFieldEffect") if dof then dof.Enabled = false end
local sr = Lighting:FindFirstChildOfClass("SunRaysEffect") if sr then sr.Enabled = false end
local cc = Lighting:FindFirstChild("ArenaGrade") or Instance.new("ColorCorrectionEffect")
cc.Name = "ArenaGrade"
cc.Contrast = 0.05
cc.Saturation = 0
cc.TintColor = Color3.fromRGB(255, 255, 255)
cc.Parent = Lighting
SoundService.AmbientReverb = Enum.ReverbType.Hangar

local bp = workspace:FindFirstChild("Baseplate")
if bp then
	bp.Color = Color3.fromRGB(34, 34, 33)
	bp.Material = Enum.Material.Asphalt
	local tx = bp:FindFirstChildOfClass("Texture") if tx then tx:Destroy() end
end
local sp = workspace:FindFirstChildOfClass("SpawnLocation")
if sp then
	sp.CFrame = CFrame.new(base + Vector3.new(6, 1.05, 34))
	sp.Transparency = 1
	sp.CanCollide = false
	local dc = sp:FindFirstChildOfClass("Decal") if dc then dc:Destroy() end
end
local dummy = workspace:FindFirstChild("Dummy")
if dummy then dummy:PivotTo(CFrame.new(base + Vector3.new(0, 4, -26))) end
return "map", #M:GetDescendants()
