-- test bot (client) for pictures, 1 s each: "CamX", "CamX+flag" sets a flag, or "x,y,z>x,y,z". The air of the map comes from its attributes while Graphics knows only Map_M1
local map = workspace:WaitForChild("Map_Church", 20)
local L = game:GetService("Lighting")
local function a(n) return map:GetAttribute(n) end
local own = L:FindFirstChild("Look_air") ~= nil
local function light()
	if own then return end
	L.ClockTime, L.GeographicLatitude, L.Brightness, L.Ambient, L.OutdoorAmbient, L.ColorShift_Top = a("ClockTime"), a("Latitude"), a("Brightness"), a("Ambient"), a("OutdoorAmbient"), a("ShiftTop")
	L.EnvironmentDiffuseScale, L.EnvironmentSpecularScale, L.ExposureCompensation = a("EnvDiffuse"), a("EnvSpecular"), a("Exposure")
end
if not own then
	for _, i in L:GetChildren() do if not i:IsA("PostEffect") then i:Destroy() end end
	map:FindFirstChildOfClass("Sky"):Clone().Parent = L
	local at = Instance.new("Atmosphere")
	at.Density, at.Haze, at.Color, at.Decay, at.Parent = a("AtmoDensity"), a("AtmoHaze"), a("AtmoColor"), a("AtmoDecay"), L
	local b = Instance.new("BloomEffect")
	b.Intensity, b.Size, b.Threshold, b.Parent = a("BloomIntensity"), a("BloomSize"), a("BloomThreshold"), L
end
light()
print("BOT sun", tostring(L:GetSunDirection()))
T.clean()
pcall(function() -- the living flames (in the game MapLife does this once it takes this map)
	require(game.ReplicatedStorage.Flames).map(map)
end)
local function man(name, sits, coat, hair) -- blocks for the scale: 5 high, seat 1.5
	local m = map.Marks[name]
	local at = m.CFrame * CFrame.new(0, (sits and -0.5 or 0) - 0.2, 0)
	local who = game.ReplicatedStorage:FindFirstChild("People") and game.ReplicatedStorage.People:FindFirstChild(name == "SideDoor" and "ROSA" or "ELENA")
	if who then -- the real one, set down by hand
		local p = who:Clone()
		local k = p:GetAttribute("Size") or 1
		for _, j in p:GetDescendants() do
			if j:IsA("Motor6D") then
				local side = string.sub(j.Name, 1, 5) == "Right" and 1 or -1
				if sits and string.find(j.Name, "Hip") then j.C0 = CFrame.new(side * 0.5 * k, -0.62 * k, -0.9 * k) * CFrame.Angles(math.rad(88), 0, 0) end
				if sits and string.find(j.Name, "Shoulder") then j.C0 = CFrame.new(side * 1.42 * k, -0.08 * k, -0.42 * k) * CFrame.Angles(math.rad(34), 0, -side * 0.12) end
				if j.Name == "Neck" then j.C0 *= CFrame.Angles(math.rad(TILT or 0), math.rad(TURN or 0), 0) end
			end
		end
		local root = p:FindFirstChild("HumanoidRootPart")
		root.Anchored = true
		p:PivotTo(p:GetPivot())
		root.CFrame = m.CFrame * CFrame.new(0, sits and 1.32 + k or 3 * k - 0.2, 0)
		p.Parent = workspace
		return
	end
	for _, b in { { 2, 2, 1, 0, 3, 0, coat }, { 1.25, 1.25, 1.25, 0, 4.6, 0, { 224, 178, 140 } }, { 1.4, 0.5, 1.4, 0, 5.1, 0.05, hair }, { 1, 2, 1, -1.5, 3, 0, coat }, { 1, 2, 1, 1.5, 3, 0, coat }, { 2, sits and 1 or 2, sits and 2 or 1, 0, sits and 2.5 or 1, sits and -1.5 or 0, { 40, 42, 50 } } } do
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.Material, p.Size, p.Color = true, false, Enum.Material.SmoothPlastic, Vector3.new(b[1], b[2], b[3]), Color3.fromRGB(b[7][1], b[7][2], b[7][3])
		p.CFrame, p.Parent = at * CFrame.new(b[4], b[5], b[6]), workspace
	end
end
for _, w in string.split(MEN or "", ",") do
	if w ~= "" then man(w, string.sub(w, 1, 4) == "Row3", w == "SideDoor" and { 92, 60, 44 } or { 58, 60, 66 }, { 36, 28, 26 }) end
end
for _, n in string.split(CAMS, ";") do
	local name, flags = string.match(n, "^([^+]+)%+?(.*)$")
	for _, f in string.split(flags, "/") do
		if f ~= "" then
			local off = string.sub(f, 1, 1) == "-"
			map:SetAttribute("F_" .. (off and string.sub(f, 2) or f), if off then nil else true)
		end
	end
	local from, to
	if string.find(name, ">") then
		local q = {}
		for v in string.gmatch(name, "[%-%.%d]+") do table.insert(q, tonumber(v)) end
		from, to = Vector3.new(q[1], q[2], q[3]), Vector3.new(q[4], q[5], q[6])
	else
		from, to = map.Marks[name].Position - Vector3.new(0, 0.2, 0), map.Marks[name .. "To"].Position - Vector3.new(0, 0.2, 0)
	end
	T.cam(from, to)
	light()
	task.wait(1)
	print("CAM", n, T.now())
end
