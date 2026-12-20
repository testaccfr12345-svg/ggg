local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local SHOW_DIST = 150
local SHOW_IN = 148
local MAX_TS = 16
local MIN_TS = 8
local NEAR = 10
local FALL = 0.7
local BOX_T = 0.5
local EDGE_T = 0.25
local FADE = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local tags = {}
local function drop(model)
	local t = tags[model]
	if t then
		tags[model] = nil
		t.bb:Destroy()
	end
end
local function setShown(t, on)
	t.shown = on
	if on then t.bb.Enabled = true end
	t.token += 1
	local token = t.token
	TweenService:Create(t.box, FADE, { BackgroundTransparency = on and BOX_T or 1 }):Play()
	TweenService:Create(t.edge, FADE, { Transparency = on and EDGE_T or 1 }):Play()
	local tw = TweenService:Create(t.label, FADE, { TextTransparency = on and 0 or 1 })
	if not on then
		tw.Completed:Connect(function()
			if t.token == token and tags[t.model] == t then t.bb.Enabled = false end
		end)
	end
	tw:Play()
end
local function make(model, name)
	drop(model)
	local root = model:WaitForChild("HumanoidRootPart", 10)
	if not root or not model.Parent then return end
	local bb = Instance.new("BillboardGui")
	bb.Name = "HorizonNameTag"
	bb.Adornee = root
	bb.StudsOffsetWorldSpace = Vector3.new(0, 2.85, 0)
	bb.SizeOffset = Vector2.new(0, 0.5)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.ClipsDescendants = false
	bb.Enabled = false
	local box = Instance.new("Frame")
	box.Size = UDim2.fromScale(1, 1)
	box.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	box.BackgroundTransparency = 1
	box.BorderSizePixel = 0
	box.Parent = bb
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Color3.fromRGB(22, 24, 26)
	edge.Thickness = 1.5
	edge.Transparency = 1
	edge.Parent = box
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.PatrickHand
	label.TextColor3 = Color3.fromRGB(248, 248, 246)
	label.TextTransparency = 1
	label.Text = name
	label.Parent = box
	bb.Parent = playerGui
	tags[model] = { model = model, bb = bb, box = box, edge = edge, label = label, root = root, shown = false, token = 0, name = name, ts = 0, widths = {} }
end
local function applySize(t, ts)
	t.ts = ts
	local w = t.widths[ts]
	if not w then
		w = math.ceil(TextService:GetTextSize(t.name, ts, Enum.Font.PatrickHand, Vector2.new(10000, 1000)).X)
		t.widths[ts] = w
	end
	local pad = math.floor(ts * 0.55 + 0.5)
	t.bb.Size = UDim2.fromOffset(w + pad * 2, math.floor(ts * 1.35 + 0.5))
	t.label.TextSize = ts
	t.edge.Thickness = ts >= 12 and 1.5 or 1
end
local function wantSize(dist)
	local k = dist <= NEAR and 1 or (NEAR / dist) ^ FALL
	return math.clamp(MAX_TS * k, MIN_TS, MAX_TS)
end
local function myPos()
	local c = player.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if r then return r.Position end
	local cam = workspace.CurrentCamera
	return cam and cam.Focus.Position
end
RunService.RenderStepped:Connect(function()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local cp = cam.CFrame.Position
	for _, t in pairs(tags) do
		if t.root.Parent then
			local want = wantSize((t.root.Position + Vector3.new(0, 2.85, 0) - cp).Magnitude)
			if t.ts == 0 or math.abs(want - t.ts) > 0.6 then
				applySize(t, math.floor(want + 0.5))
			end
		end
	end
end)
RunService.Heartbeat:Connect(function()
	local me = myPos()
	for model, t in pairs(tags) do
		if not model.Parent or not t.root.Parent then
			drop(model)
		else
			local d = me and (t.root.Position - me).Magnitude or math.huge
			if t.shown and d > SHOW_DIST then
				setShown(t, false)
			elseif not t.shown and d <= SHOW_IN then
				setShown(t, true)
			end
		end
	end
end)
local function watchPlayer(other)
	if other == player then return end
	other.CharacterAdded:Connect(function(c) make(c, other.DisplayName) end)
	other.CharacterRemoving:Connect(drop)
	if other.Character then task.spawn(make, other.Character, other.DisplayName) end
end
for _, p in ipairs(Players:GetPlayers()) do watchPlayer(p) end
Players.PlayerAdded:Connect(watchPlayer)
Players.PlayerRemoving:Connect(function(p) if p.Character then drop(p.Character) end end)
local test = workspace:WaitForChild("TagTestRigs", 5)
if test then
	for _, m in ipairs(test:GetChildren()) do task.spawn(make, m, m.Name) end
	test.ChildAdded:Connect(function(m) task.spawn(make, m, m.Name) end)
end
