local Lighting = game:GetService("Lighting")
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
return "ok"
