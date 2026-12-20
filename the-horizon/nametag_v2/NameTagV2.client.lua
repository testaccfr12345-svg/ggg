-- Horizon name tag v2 (test build): wide grey see-through box with the name, like the reference video.
-- Sits on the HumanoidRootPart so head/arm animations never move it; shows only within 167 studs, fades in/out fast.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local SHOW_DIST = 167
local TAG_H = 0.9 -- studs
local FADE = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local tags = {} -- model -> {bb, group, root, shown}
local function drop(model)
	local t = tags[model]
	if t then t.bb:Destroy() tags[model] = nil end
end
local function make(model, name)
	drop(model)
	local root = model:WaitForChild("HumanoidRootPart", 10)
	if not root then return end
	local tw = TextService:GetTextSize(name, 100, Enum.Font.PatrickHand, Vector2.new(10000, 1000)).X / 100 * TAG_H * 0.86 * 1.06
	local pad = TAG_H * 0.42
	local w = math.max(TAG_H * 2.2, tw + pad * 2)
	local bb = Instance.new("BillboardGui")
	bb.Name = "HorizonNameTag"
	bb.Adornee = root
	bb.Size = UDim2.fromScale(w, TAG_H)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 3.35, 0)
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	local group = Instance.new("CanvasGroup")
	group.Size = UDim2.fromScale(1, 1)
	group.BackgroundTransparency = 1
	group.GroupTransparency = 1
	group.Parent = bb
	local box = Instance.new("Frame")
	box.Size = UDim2.fromScale(1, 1)
	box.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	box.BackgroundTransparency = 0.5
	box.BorderSizePixel = 0
	box.Parent = group
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Color3.fromRGB(22, 24, 26)
	edge.Thickness = 1.5
	edge.Transparency = 0.25
	edge.Parent = box
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.37)
	label.Size = UDim2.fromScale(math.min(1, (tw + pad) / w), 0.86)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.PatrickHand
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(248, 248, 246)
	label.Text = name
	label.Parent = box
	bb.Parent = playerGui
	tags[model] = { bb = bb, group = group, root = root, shown = false }
end
-- show / hide by distance to me, with a quick fade
RunService.Heartbeat:Connect(function()
	local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	for model, t in pairs(tags) do
		if not model.Parent or not t.root.Parent then
			drop(model)
		else
			local want = me ~= nil and (t.root.Position - me.Position).Magnitude <= SHOW_DIST
			if want ~= t.shown then
				t.shown = want
				TweenService:Create(t.group, FADE, { GroupTransparency = want and 0 or 1 }):Play()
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
-- TEST: rigs in workspace.TagTestRigs get a tag too
local test = workspace:WaitForChild("TagTestRigs", 5)
if test then
	for _, m in ipairs(test:GetChildren()) do task.spawn(make, m, m.Name) end
	test.ChildAdded:Connect(function(m) task.spawn(make, m, m.Name) end)
end
