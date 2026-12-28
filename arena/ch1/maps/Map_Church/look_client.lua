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
