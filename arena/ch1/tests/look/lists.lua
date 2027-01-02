-- every light list of RS.Look on a stand-in map that is made of nothing but its lamps: it can be read, somebody burns at every camera, every flag works, and what it costs per level
local RS, Lighting, RunService = game:GetService("ReplicatedStorage"), game:GetService("Lighting"), game:GetService("RunService")
local G, Kit = require(RS.Graphics), require(RS.LookKit)
local bad = 0
local function ok(what, yes, more)
	if not yes then
		bad += 1
		print("WRONG", what, more or "")
	end
end
local function v3(p)
	return typeof(p) == "Vector3" and p or Vector3.new(p[1], p[2], p[3])
end
local function stand(name, list) -- the same tree as MapKit's M:lamp
	local map = Instance.new("Model")
	map.Name = name
	for _, l in list.lamps or {} do
		local h = Instance.new("Model")
		h.Name = "Lamp_" .. l.id
		h:SetAttribute("Id", l.id)
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.Transparency, p.CanCollide, p.CanQuery, p.Size, p.Position = "Source", true, 1, false, false, Vector3.one * 0.2, v3(l.pos)
		p.Parent = h
		local glass = p:Clone()
		glass.Name, glass.Transparency, glass.Material, glass.Color, glass.Parent = "Glass", 0, Enum.Material.Neon, Kit.rgb(l.color), h
		local a = Instance.new("Attachment")
		a.Name = "Light"
		if l.aim then
			local d = v3(l.aim).Unit
			a.CFrame = CFrame.lookAt(Vector3.zero, d, math.abs(d.Y) > 0.99 and Vector3.zAxis or Vector3.yAxis)
		end
		a.Parent = p
		local light = Instance.new(l.angle > 0 and "SpotLight" or "PointLight")
		light.Brightness, light.Range, light.Color = l.brightness, math.min(l.range, 60), Kit.rgb(l.color)
		if l.angle > 0 then
			light.Angle, light.Face = l.angle, Enum.NormalId.Front
		end
		for k, v in { Id = l.id, B0 = l.brightness, Zone = l.zone or "", Flicker = l.flicker or "no", Shadow = l.shadow or 0, Flag = l.flag } do
			light:SetAttribute(k, v)
		end
		light.Parent = a
		h.Parent = map
	end
	return map
end
local camera = workspace.CurrentCamera
local at = CFrame.new()
RunService:BindToRenderStep("LookTest", 204, function()
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = at
end)
local t0, sum, frames, most = 0, 0, 0, 0
RunService:BindToRenderStep("LookTest1", 204, function()
	t0 = os.clock()
end)
RunService:BindToRenderStep("LookTest2", 206, function()
	local d = (os.clock() - t0) * 1000
	sum += d
	frames += 1
	most = math.max(most, d)
end)
local function burning()
	local names = {}
	for _, l in Kit.lamps do
		if l.light.Enabled then
			table.insert(names, l.id)
		end
	end
	return names
end
if OPT.PICS then -- your hands in the dark street of mission 1: without their small light (picture at 4 s), with it (5.5 s), the pistol (7.5 s)
	RunService:UnbindFromRenderStep("LookTest")
	local far = {} -- only the lamps across the street, he stands in the dark like at the start of the mission
	for _, l in require(RS.Look.Map_M1).lamps do
		if string.find("S1 S2 S3 H1", l.id, 1, true) then
			table.insert(far, l)
		end
	end
	local map = stand("Map_M1", { lamps = far })
	for i, b in { { Vector3.new(200, 0.4, 200), Vector3.new(0, -0.17, 0), "M1_AsphaltWet", "Asphalt" }, { Vector3.new(60, 24, 2), Vector3.new(-14, 12, -34), "M1_BrickSoot", "Brick" }, { Vector3.new(2, 24, 40), Vector3.new(-10, 12, -14), "M1_BrickGrey", "Brick" } } do
		local p = Instance.new("Part")
		p.Anchored, p.Size, p.Position, p.Material, p.MaterialVariant, p.Color = true, b[1], b[2], Enum.Material[b[4]], b[3], Color3.new(1, 1, 1)
		p.Parent = map
	end
	map.Parent = workspace
	workspace:SetAttribute("MapReady", "Map_M1")
	local function till(t)
		task.wait(math.max(0, t - T.now()))
	end
	T.equip("AKM")
	till(2.5)
	T.look(Vector3.new(6, 2, -40))
	G.hands = 0
	till(4.2)
	G.hands = 1
	till(5.7)
	T.equip("USP Compact")
	till(6.8)
	T.look(Vector3.new(6, 2, -40))
	till(7.8)
	print("HANDS: light on them", workspace.LookFx.Anchor.Hands.PointLight.Brightness)
	T.equip(nil)
	workspace:SetAttribute("MapReady", nil)
	map:Destroy()
	task.wait(0.2)
	camera.CameraType = Enum.CameraType.Scriptable
	RunService:BindToRenderStep("LookTest", 204, function()
		camera.CFrame = at
	end)
end
local names = {}
for _, m in RS.Look:GetChildren() do
	table.insert(names, m.Name)
end
table.sort(names)
table.insert(names, "Map_Nobody") -- a map without a list
if OPT.ONLY then -- OPT_ONLY=Map_M1,Map_Nobody
	names = string.split(OPT.ONLY, ",")
end
for _, name in names do
	local m = RS.Look:FindFirstChild(name)
	local list = m and require(m) or { lamps = { { id = "X1", kind = "bulb", pos = { 0, 8, 0 }, color = { 255, 220, 180 }, brightness = 2, range = 24, angle = 0 }, { id = "X2", kind = "StreetLamp", pos = { 40, 18, 0 }, color = { 255, 220, 180 }, brightness = 4, range = 46, angle = 100, aim = { 0, -1, 0 } } } }
	G.set(3)
	local map = stand(name, list)
	map.Parent = workspace
	workspace:SetAttribute("MapReady", name)
	task.wait(0.7)
	ok(name .. " runs", Kit.map == map)
	ok(name .. " lamps", #Kit.lamps == #(list.lamps or {}), #Kit.lamps)
	local cams = {}
	for cam in Kit.Data.cams do
		table.insert(cams, cam)
	end
	table.sort(cams)
	local words, dark = {}, 0
	for i, cam in cams do
		if i > 4 then
			break
		end
		at = Kit.Data.cams[cam]
		task.wait(0.5)
		local b = burning()
		table.insert(words, cam .. "=" .. #b)
		if #b == 0 then
			dark += 1
		end
	end
	print(string.format("LIST %-12s lamps %2d, day %s, rain %.1f, sky %s, burning: %s", name, #Kit.lamps, tostring(G.dark(Vector3.new(0, -500, 0)) == false), Kit.Data.rain, tostring(Lighting:FindFirstChildOfClass("Sky") ~= nil), table.concat(words, " ")))
	-- flags
	local zones, free = {}, 0
	for _, l in Kit.lamps do
		if l.zoneA then
			zones[l.zoneA] = true
		end
		if l.flag then
			ok(name .. " " .. l.id .. " waits for its flag", l.never or not l.live)
			map:SetAttribute(l.flag, true)
			ok(name .. " " .. l.id .. " burns with its flag", l.live ~= l.never, tostring(l.live))
			map:SetAttribute(l.flag, nil)
		end
		if l.kind == "moon" or l.kind == "candle" or l.kind == "fire" or l.kind == "head" then
			free += 1
		end
	end
	for flag in zones do
		map:SetAttribute(flag, true)
		for _, l in Kit.lamps do
			if l.zoneA == flag then
				ok(name .. " " .. l.id .. " goes out with " .. flag, not l.live)
			end
		end
		map:SetAttribute(flag, nil)
	end
	map:SetAttribute("F_dark_all", true)
	local n = 0
	for _, l in Kit.lamps do
		n += l.live and 1 or 0
	end
	ok(name .. " dark_all leaves moon, candles, fire", n == free, n .. " of " .. free)
	map:SetAttribute("F_dark_all", nil)
	local l1 = nil
	for _, l in Kit.lamps do
		l1 = l1 or not l.flag and l or nil
	end
	if l1 then
		map:SetAttribute("F_broke_" .. l1.id, true)
		ok(name .. " broke", not l1.live)
		map:SetAttribute("F_broke_" .. l1.id, nil)
		ok(name .. " whole again", l1.live)
	end
	for hour, t in Kit.Data.times do
		map:SetAttribute("F_time", hour)
		ok(name .. " " .. hour, math.abs(Lighting.Brightness - t.Brightness) < 1e-3 and math.abs(Lighting.ClockTime - t.ClockTime) < 0.02, Lighting.Brightness .. " " .. Lighting.ClockTime)
	end
	-- cost
	local cost = {}
	for level = 1, 3 do
		G.set(level)
		task.wait(0.3)
		sum, frames, most = 0, 0, 0
		for i, cam in cams do
			if i <= 2 then
				at = Kit.Data.cams[cam]
				task.wait(0.35)
			end
		end
		if #cams == 0 then
			task.wait(0.6)
		end
		table.insert(cost, string.format("%d: %.3f ms (most %.2f)", level, sum / math.max(1, frames), most))
	end
	print("COST " .. name .. "  " .. table.concat(cost, " · "))
	workspace:SetAttribute("MapReady", nil)
	map:Destroy()
	task.wait(0.1)
	ok(name .. " is gone", Kit.map == nil and workspace:FindFirstChild("LookFx") == nil)
end
print(bad == 0 and "LISTS ALL GOOD" or "LISTS " .. bad .. " WRONG")
T.log("done")
