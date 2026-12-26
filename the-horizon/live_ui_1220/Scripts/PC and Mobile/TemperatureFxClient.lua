local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local COLD = { from = 8, span = 20, tint = Color3.fromRGB(182, 210, 255), sat = -0.6, bright = 0.04, contrast = 0.09, edge = Color3.fromRGB(150, 200, 255) }
local HOT = { from = 28, span = 12, tint = Color3.fromRGB(255, 210, 165), sat = -0.22, bright = 0.06, contrast = 0.11, edge = Color3.fromRGB(255, 120, 30) }
local WHITE = Color3.new(1, 1, 1)
local EASE = 1.5

local gui = Instance.new("ScreenGui")
gui.Name = "TempFx"
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.ResetOnSpawn = false
gui.DisplayOrder = 0
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local FADE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.45, 0.65),
	NumberSequenceKeypoint.new(1, 1),
})

local function edgeLayer(name, depth)
	local holder = Instance.new("Folder")
	holder.Name = name
	holder.Parent = gui
	local sides = {
		{ UDim2.fromScale(1, depth), UDim2.fromScale(0, 0), 90 },
		{ UDim2.fromScale(1, depth), UDim2.fromScale(0, 1 - depth), 270 },
		{ UDim2.fromScale(depth, 1), UDim2.fromScale(0, 0), 0 },
		{ UDim2.fromScale(depth, 1), UDim2.fromScale(1 - depth, 0), 180 },
	}
	local frames = {}
	for _, side in ipairs(sides) do
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.Size = side[1]
		f.Position = side[2]
		f.BackgroundTransparency = 1
		local g = Instance.new("UIGradient")
		g.Rotation = side[3]
		g.Transparency = FADE
		g.Parent = f
		f.Parent = holder
		table.insert(frames, f)
	end
	return frames
end
local edge = edgeLayer("TempEdge", 0.16)
local deep = edgeLayer("TempEdgeDeep", 0.3)

local function paint(frames, color, alpha)
	for _, f in ipairs(frames) do
		f.BackgroundColor3 = color
		f.BackgroundTransparency = 1 - alpha
	end
end

local grade, blur
local cold, hot, t, haze = 0, 0, 0, 0

local function effects()
	camera = workspace.CurrentCamera
	if not (grade and grade.Parent == camera) then
		if grade then
			grade:Destroy()
		end
		grade = Instance.new("ColorCorrectionEffect")
		grade.Name = "TempFx"
		grade.Parent = camera
	end
	if not (blur and blur.Parent == camera) then
		if blur then
			blur:Destroy()
		end
		blur = Instance.new("BlurEffect")
		blur.Name = "TempBlur"
		blur.Size = 0
		blur.Parent = camera
	end
end

local function goal(name, from, span, sign)
	local temp = tonumber(player:GetAttribute("Temperature")) or 20
	local felt = math.clamp(sign * (temp - from) / span, 0, 1)
	local exposure = tonumber(player:GetAttribute(name)) or 0
	return felt * 0.6 + exposure * 0.4
end

RunService:BindToRenderStep("TempFx", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local alive = humanoid ~= nil and humanoid.Health > 0
	local wantCold = alive and goal("ColdExposure", COLD.from, COLD.span, -1) or 0
	local wantHot = alive and goal("HeatExposure", HOT.from, HOT.span, 1) or 0
	local a = 1 - math.exp(-EASE * dt)
	cold += (wantCold - cold) * a
	hot += (wantHot - hot) * a
	if cold < 0.002 and hot < 0.002 and wantCold == 0 and wantHot == 0 then
		if gui.Enabled then
			gui.Enabled = false
			grade.Enabled = false
			blur.Enabled = false
		end
		return
	end
	effects()
	t += dt
	gui.Enabled = true
	grade.Enabled = true
	grade.TintColor = WHITE:Lerp(COLD.tint, cold):Lerp(HOT.tint, hot)
	grade.Saturation = COLD.sat * cold + HOT.sat * hot
	grade.Brightness = COLD.bright * cold + HOT.bright * hot
	grade.Contrast = COLD.contrast * cold + HOT.contrast * hot
	local coldExp = tonumber(player:GetAttribute("ColdExposure")) or 0
	local heatExp = tonumber(player:GetAttribute("HeatExposure")) or 0
	local isCold = cold >= hot
	local k = isCold and cold or hot
	local exp = isCold and coldExp or heatExp
	local breathe = isCold and (0.5 + 0.5 * math.sin(t * 0.9)) or (0.5 + 0.5 * math.sin(t * 2.6))
	local tint = isCold and COLD.edge or HOT.edge
	paint(edge, tint, math.clamp(k * (0.55 + 0.2 * breathe), 0, 0.75))
	paint(deep, tint, math.clamp(exp * exp * (0.3 + 0.1 * breathe), 0, 0.4))
	local stroke = math.clamp((heatExp - 0.5) * 2, 0, 1)
	local freeze = coldExp >= 1 and 1 or 0
	local size = stroke * (3 + 2 * math.sin(t * 1.8)) + freeze * (1.5 + 0.8 * math.sin(t * 1.2))
	haze += (size - haze) * a
	blur.Enabled = haze > 0.05
	blur.Size = haze
end)
