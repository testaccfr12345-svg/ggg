-- runs inside offline.py for preview.py: the map stands with its light, everything a small ray tracer needs goes out as one line of JSON
local Lighting = game:GetService("Lighting")
local G, Kit = require(RSs:WaitForChild("Graphics")), require(RSs.LookKit)
local function num(x)
	return string.format("%.4g", x ~= x and 0 or math.clamp(x, -1e6, 1e6))
end
local function v3(v)
	return "[" .. num(v.X) .. "," .. num(v.Y) .. "," .. num(v.Z) .. "]"
end
local function col(c)
	return "[" .. num(c.R) .. "," .. num(c.G) .. "," .. num(c.B) .. "]"
end
local function rot(cf)
	return "[" .. string.sub(v3(cf.RightVector), 2, -2) .. "," .. string.sub(v3(cf.UpVector), 2, -2) .. "," .. string.sub(v3(-cf.LookVector), 2, -2) .. "]"
end
G.set(LEVEL)
local map = SS.Maps:FindFirstChild(NAME):Clone()
for f in string.gmatch(FLAGS, "[^,]+") do
	local k, v = string.match(f, "^(.-)=(.+)$")
	map:SetAttribute("F_" .. (k or f), v or true)
end
if SET then
	local list = RSs.Look:FindFirstChild(NAME)
	local t = require(list)
	t.set, t.look = SET, nil
end
map.Parent = workspace
workspace:SetAttribute("MapReady", NAME)
task.wait(0.7)
local boxes = {}
local WEDGE = { WedgePart = true }
for _, p in map:GetDescendants() do
	local mesh = p:IsA("MeshPart")
	if p:IsA("BasePart") and (p.Transparency < 0.75 or p:GetAttribute("Surface")) then
		local s = p.Size
		local big = math.max(s.X, s.Y, s.Z)
		if not (mesh and (big > 16 or s.X * s.Y * s.Z > 300)) and big > 0.35 and p.Name ~= "Dark" then
			table.insert(boxes, string.format('{"p":%s,"r":%s,"s":%s,"a":%s,"n":%s,"v":"%s"}', v3(p.CFrame.Position), rot(p.CFrame), v3(s), col(p.Color), tostring(p.Material.Name == "Neon"), tostring(p.MaterialVariant or "")))
		end
	end
end
local air, grade = Lighting:FindFirstChild("Look_air"), Lighting:FindFirstChild("Look_grade")
local look = {}
for _, k in { "Brightness", "EnvironmentDiffuseScale", "ExposureCompensation" } do
	look[k] = num(Lighting[k])
end
local text = string.format('"Brightness":%s,"EnvDiffuse":%s,"Exposure":%s,"Ambient":%s,"OutdoorAmbient":%s,"ColorShift_Top":%s,"GlobalShadows":%s,"sun":%s,"day":%s,"AtmoDensity":%s,"AtmoHaze":%s,"AtmoColor":%s,"CCContrast":%s,"CCBrightness":%s,"CCSaturation":%s,"CCTint":%s',
	look.Brightness, look.EnvironmentDiffuseScale, look.ExposureCompensation, col(Lighting.Ambient), col(Lighting.OutdoorAmbient), col(Lighting.ColorShift_Top), tostring(Lighting.GlobalShadows), v3(Lighting:GetSunDirection()),
	tostring(not G.dark(Vector3.new(0, -900, 0))), num(air.Density), num(air.Haze), col(air.Color), num(grade.Contrast), num(grade.Brightness), num(grade.Saturation), col(grade.TintColor))
local cams = {}
for name, cf in Kit.Data.cams do
	if (#WANT == 0 and #AT == 0) or table.find(WANT, name) then
		table.insert(cams, { name, cf })
	end
end
for i, c in AT do
	table.insert(cams, { "at" .. i, CFrame.lookAt(Vector3.new(c[1], c[2], c[3]), Vector3.new(c[4], c[5], c[6])) })
end
table.sort(cams, function(a, b)
	return a[1] < b[1]
end)
local at
game:GetService("RunService"):BindToRenderStep("LookTest", 204, function()
	if at then
		workspace.CurrentCamera.CFrame = at
	end
end)
local out = {}
for _, c in cams do
	at = c[2]
	task.wait(1.2)
	local lamps = {}
	for _, l in Kit.lamps do
		if l.light.Enabled and l.wrote > 0 then
			table.insert(lamps, string.format('{"id":"%s","p":%s,"d":%s,"c":%s,"b":%s,"range":%s,"cone":%s,"shadow":%s}', l.id, v3(l.at.WorldPosition), v3(l.at.WorldCFrame.LookVector), col(l.light.Color), num(l.wrote), num(l.light.Range),
				l.light:IsA("SpotLight") and num(math.cos(math.rad(l.light.Angle / 2))) or "null", tostring(l.light.Shadows)))
		end
	end
	table.insert(out, string.format('{"name":"%s","p":%s,"r":%s,"lamps":[%s]}', c[1], v3(at.Position), rot(at), table.concat(lamps, ",")))
end
print("@@SCENE {\"look\":{" .. text .. "},\"cams\":[" .. table.concat(out, ",") .. "],\"boxes\":[" .. table.concat(boxes, ",") .. "]}")
_G.DONE = true
