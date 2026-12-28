-- test bot (client) for pictures: goes through the cameras of Map_M4, 1 s each. The light of the map comes from its attributes as long as Graphics knows only Map_M1
local map = workspace:WaitForChild("Map_M4", 20)
local L = game:GetService("Lighting")
local function a(n) return map:GetAttribute(n) end
local function light()
	L.ClockTime, L.GeographicLatitude, L.Brightness, L.Ambient, L.OutdoorAmbient = a("ClockTime"), a("Latitude"), a("Brightness"), a("Ambient"), a("OutdoorAmbient")
	L.EnvironmentDiffuseScale, L.EnvironmentSpecularScale, L.ExposureCompensation = a("EnvDiffuse"), a("EnvSpecular"), a("Exposure")
end
light()
local s = map:FindFirstChildOfClass("Sky") if s then s:Clone().Parent = L end
T.clean()
for _, p in T.char():GetDescendants() do if p:IsA('BasePart') or p:IsA('Decal') then p.LocalTransparencyModifier = 1 if p:IsA('BasePart') then p.Transparency = 1 end end end
local t0, i = T.now(), 0
for _, n in string.split(workspace:GetAttribute("Cams") or "CamStreet,CamBooth,CamRamp,CamDeck,CamCap,CamHat,CamLaneD,CamStair,CamCross,CamService", ",") do
	local flash = string.match(n, "%+(.+)$")
	n = string.gsub(n, "%+.*$", "")
	if n == "free" then T.cam() break end -- the player's own eye again
	local m = map.Marks[n]
	if flash then for _, f in string.split(flash, "/") do map:SetAttribute("F_" .. f, true) end end
	local at = m.Position - Vector3.new(0, 0.2, 0)
	local look = at + m.CFrame.LookVector
	-- the height he looks at stands in LookY, the distance is lost with a flat mark: 30 studs
	T.cam(at, Vector3.new(look.X, at.Y, look.Z) + m.CFrame.LookVector * 29 + Vector3.new(0, (m:GetAttribute("LookY") - at.Y) * 30 / (m:GetAttribute("Far") or 60), 0))
	light()
	task.wait(1)
	i += 1
	print("CAM", n, T.now())
end
