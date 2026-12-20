local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local player = Players.LocalPlayer
local SHOW_DIST = 150
local SHOW_IN = 148
local PPS = 100
local TAG_H = 0.9
local TEXT_SIZE = 77
local PAD = 38
local LIFT = 3.35
local BOX_T = 0.5
local FADE = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local FLIP = CFrame.Angles(0, math.pi, 0)
local folder = Instance.new("Folder")
folder.Name = "HorizonNameTags"
folder.Parent = workspace.CurrentCamera
local tags = {}
local function drop(model)
	local t = tags[model]
	if t then
		tags[model] = nil
		t.card:Destroy()
	end
end
local function setShown(t, on)
	t.shown = on
	if on then t.gui.Enabled = true end
	t.token += 1
	local token = t.token
	TweenService:Create(t.box, FADE, { BackgroundTransparency = on and BOX_T or 1 }):Play()
	local tw = TweenService:Create(t.label, FADE, { TextTransparency = on and 0 or 1 })
	if not on then
		tw.Completed:Connect(function()
			if t.token == token and tags[t.model] == t then t.gui.Enabled = false end
		end)
	end
	tw:Play()
end
local function make(model, name)
	drop(model)
	local root = model:WaitForChild("HumanoidRootPart", 10)
	if not root or not model.Parent then return end
	local wpx = math.ceil(TextService:GetTextSize(name, TEXT_SIZE, Enum.Font.PatrickHand, Vector2.new(100000, 1000)).X * 1.06) + PAD * 2
	local card = Instance.new("Part")
	card.Name = "NameCard"
	card.Size = Vector3.new(wpx / PPS, TAG_H, 0.05)
	card.Transparency = 1
	card.Anchored = true
	card.CanCollide = false
	card.CanQuery = false
	card.CanTouch = false
	card.CastShadow = false
	card.Locked = true
	card.CFrame = root.CFrame + Vector3.new(0, LIFT, 0)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "HorizonNameTag"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PPS
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.ClipsDescendants = false
	gui.Enabled = false
	gui.Adornee = card
	gui.Parent = card
	local box = Instance.new("Frame")
	box.Size = UDim2.fromScale(1, 1)
	box.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	box.BackgroundTransparency = 1
	box.BorderSizePixel = 0
	box.Parent = gui
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.37)
	label.Size = UDim2.new(1, -PAD, 0.86, 0)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.PatrickHand
	label.TextSize = TEXT_SIZE
	label.TextColor3 = Color3.fromRGB(248, 248, 246)
	label.TextTransparency = 1
	label.Text = name
	label.Parent = box
	card.Parent = folder
	tags[model] = { model = model, card = card, gui = gui, box = box, label = label, root = root, shown = false, token = 0 }
end
local function myPos()
	local c = player.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if r then return r.Position end
	local cam = workspace.CurrentCamera
	return cam and cam.Focus.Position
end
RunService:BindToRenderStep("HorizonNameTags", Enum.RenderPriority.Camera.Value + 1, function()
	local cam = workspace.CurrentCamera
	if not cam then return end
	if folder.Parent ~= cam then folder.Parent = cam end
	local rot = cam.CFrame.Rotation * FLIP
	for _, t in pairs(tags) do
		if t.gui.Enabled and t.root.Parent then
			t.card.CFrame = CFrame.new(t.root.Position + Vector3.new(0, LIFT, 0)) * rot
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
