-- test bot (client) for pictures of Map_M4. workspace attribute Views = names of the list below, one second each; "name+flag/flag2" sets flags first, "name-flag" takes one away.
-- The light of the map comes from its attributes as long as Graphics knows only Map_M1
local map = workspace:WaitForChild("Map_M4", 20)
local L = game:GetService("Lighting")
local function a(n) return map:GetAttribute(n) end
local V = { -- eye, look: places a player really stands at (eye 4.5 over the floor)
	street = { -8, 19.5, -104, -15, 20, -84 }, booth = { -5.2, 19.5, -86.4, -12.6, 18.9, -76.6 }, booth2 = { -11.8, 19.5, -78, -4, 18, -86 }, barrier = { -25.4, 19.5, -92, -16, 17.6, -70 }, ramp = { -11, 11.5, -40, -18, 3, 60 }, foot = { -14, 4.5, -3, -9, 4.6, 60 },
	lane = { -18, 4.5, 26, -18, 4.6, 105 }, corner = { -11.4, 4.5, 43.2, 8, 3.6, 58 }, left = { -31, 4.5, 72, -40, 3.8, 22 }, movers = { 20, 4.5, 27, 38, 2.4, 50 }, pillar9 = { 20, 4.5, 28, 6, 3.6, 10 }, car = { -12.6, 4.5, 103, -18, 2.6, 92 }, seat = { -13.2, 4.5, 98.8, -17, 1.9, 96.8 }, hat = { -12.6, 4.5, 98.5, 30, 5.2, 94 },
	stair = { 24, 4.5, 80, 38, 5.5, 96 }, landing = { 38, 11.9, 107, 10, 2, 60 }, cross = { 25, 4.5, 56, -36, 4.2, 50 }, east = { 22, 4.5, 90, 20, 4, 20 }, service = { 48.5, 4.5, 22, 52, 5, 70 }, up = { -14, 4.5, 33, -4, 10.4, 58 }, back = { -20.5, 4.5, 47.5, -19, 4, 0 }, fan = { -30, 4.5, 90, -38, 5.6, 110 }, eastwall = { 26, 4.5, 34, 45, 5, 16 }, tyres = { 26, 4.5, 46, 14, 2.5, 60 }, road = { -8, 19.5, -99, 22, 21, -128 }, road2 = { -20, 19.5, -99, -50, 21, -130 }, gate = { -26, 19.5, -76, -12, 19.6, -86 }, fuse = { 38, 19.5, 80.6, 45, 19.4, 76.5 },
}
V.two = { -18, 4.5, 60, -18, 6, 110 } V.wall = { -30, 4.5, 40, -45, 4.5, 46 }
local CC, B, AT = Instance.new("ColorCorrectionEffect"), Instance.new("BloomEffect"), Instance.new("Atmosphere")
local function light()
	L.ClockTime, L.GeographicLatitude, L.Brightness, L.Ambient, L.OutdoorAmbient = a("ClockTime"), a("Latitude"), a("Brightness"), a("Ambient"), a("OutdoorAmbient")
	L.EnvironmentDiffuseScale, L.EnvironmentSpecularScale, L.ExposureCompensation = a("EnvDiffuse"), a("EnvSpecular"), a("Exposure")
	CC.Contrast, CC.Saturation, CC.Brightness, CC.TintColor = a("CCContrast"), a("CCSaturation"), a("CCBrightness"), a("CCTint")
	B.Intensity, B.Size, B.Threshold = a("BloomIntensity"), a("BloomSize"), a("BloomThreshold")
	AT.Density, AT.Offset, AT.Haze, AT.Color, AT.Decay = a("AtmoDensity"), a("AtmoOffset"), a("AtmoHaze"), a("AtmoColor"), a("AtmoDecay")
	CC.Parent, B.Parent, AT.Parent = L, L, L
end
light()
local s = map:FindFirstChildOfClass("Sky") if s then s:Clone().Parent = L end
T.clean()
for _, p in T.char():GetDescendants() do if p:IsA('BasePart') or p:IsA('Decal') then p.LocalTransparencyModifier = 1 if p:IsA('BasePart') then p.Transparency = 1 end end end
for _, n in string.split(workspace:GetAttribute("Views") or "street,booth,ramp,foot,lane,hat", ",") do
	for sign, f in string.gmatch(n, "([%+%-])([%w_]+)") do map:SetAttribute("F_" .. f, sign == "+" and true or nil) end
	n = string.match(n, "^%w+")
	local v = V[n]
	T.cam(Vector3.new(v[1], v[2], v[3]), Vector3.new(v[4], v[5], v[6]))
	light()
	task.wait(1)
	print("CAM", n, T.now())
end
