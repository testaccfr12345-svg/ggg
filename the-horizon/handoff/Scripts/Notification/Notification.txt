local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("HorizonNotification")
if old then
	old:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "HorizonNotification"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 50
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)
pcall(function()
	gui.ClipToDeviceSafeArea = false
end)
gui.Parent = playerGui

local canvas = Instance.new("Frame")
canvas.Name = "Canvas"
canvas.AnchorPoint = Vector2.new(0.5, 0.5)
canvas.Size = UDim2.fromOffset(1280, 720)
canvas.BackgroundTransparency = 1
canvas.Parent = gui
local canvasScale = Instance.new("UIScale")
canvasScale.Parent = canvas

local function layout()
	local vp = gui.AbsoluteSize
	if vp.X < 10 or vp.Y < 10 then
		local cam = workspace.CurrentCamera
		vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	end
	local s = math.max(math.min(vp.Y / 720, vp.X / 1280), 0.2)
	local top = math.max(0, math.min(GuiService:GetGuiInset().Y + 6 - 84 * s, vp.Y - 690 * s))
	canvas.Position = UDim2.fromOffset(vp.X / 2, top + 360 * s)
	canvas.Size = UDim2.fromOffset(vp.X / s, 720)
	canvasScale.Scale = s
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

local label = Instance.new("TextLabel")
label.Name = "Notification"
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 6)
label.Size = UDim2.fromOffset(0, 37.4)
label.AutomaticSize = Enum.AutomaticSize.X
label.BackgroundTransparency = 1
label.Font = Enum.Font.PatrickHand
label.TextSize = 45
label.TextColor3 = Color3.new(1, 1, 1)
label.TextTransparency = 1
label.Text = ""
label.Visible = false
label.ZIndex = 20
label.Parent = canvas
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.new(0, 0, 0)
stroke.Thickness = 1.5
stroke.Transparency = 1
stroke.Parent = label

local alpha = Instance.new("NumberValue")
alpha.Changed:Connect(function(a)
	label.TextTransparency = 1 - a
	stroke.Transparency = 1 - 0.6 * a
end)

local SIDE_GAP = 14
local sideX = 0
local function at(dy)
	return UDim2.new(0.5, sideX, 0, 6 + dy)
end
local SLIDE = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local sideTween
local function updateSide(noTween)
	local look = playerGui:FindFirstChild("HorizonLookInfo")
	local group = look and look:FindFirstChild("LookInfo")
	local box = group and group:FindFirstChild("Box")
	local shown = group and box and group.Visible
	local s = canvasScale.Scale
	if shown and s > 0 then
		local boxLeft = box.AbsolutePosition.X
		local centre = canvas.AbsolutePosition.X + canvas.AbsoluteSize.X / 2
		local width = label.AbsoluteSize.X
		sideX = (boxLeft - SIDE_GAP * s - width / 2 - centre) / s
	else
		sideX = 0
	end
	if sideTween then
		sideTween:Cancel()
		sideTween = nil
	end
	if noTween == true or not label.Visible then
		return
	end
	sideTween = TweenService:Create(label, SLIDE, { Position = UDim2.new(0.5, sideX, label.Position.Y.Scale, label.Position.Y.Offset) })
	sideTween:Play()
end
local watched = {}
local function watchLook()
	for _, c in ipairs(watched) do
		c:Disconnect()
	end
	watched = {}
	local look = playerGui:FindFirstChild("HorizonLookInfo")
	local group = look and look:FindFirstChild("LookInfo")
	local box = group and group:FindFirstChild("Box")
	if group and box then
		table.insert(watched, group:GetPropertyChangedSignal("Visible"):Connect(updateSide))
		table.insert(watched, box:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateSide))
		table.insert(watched, box:GetPropertyChangedSignal("AbsolutePosition"):Connect(updateSide))
	end
	updateSide()
end
playerGui.ChildAdded:Connect(function(c)
	if c.Name == "HorizonLookInfo" then
		task.defer(watchLook)
	end
end)
label:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateSide)
watchLook()

local current, untilT, seq = nil, 0, 0
local tweens = {}
local function stopTweens()
	for _, tw in ipairs(tweens) do
		tw:Cancel()
	end
	tweens = {}
end
local function play(obj, info, goal)
	local tw = TweenService:Create(obj, info, goal)
	table.insert(tweens, tw)
	tw:Play()
	return tw
end

local function notify(text)
	text = tostring(text)
	if current == text and os.clock() < untilT then
		return
	end
	seq += 1
	local my = seq
	current, untilT = text, os.clock() + 2.6
	stopTweens()
	label.Text = text
	label.Visible = true
	updateSide(true)
	label.Position = at(-28)
	alpha.Value = 0
	local inInfo = TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	play(alpha, inInfo, { Value = 1 })
	play(label, inInfo, { Position = at(0) })
	task.delay(2.4, function()
		if my ~= seq then
			return
		end
		local outInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		play(alpha, outInfo, { Value = 0 })
		play(label, outInfo, { Position = at(-14) }).Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed and my == seq then
				label.Visible = false
			end
		end)
	end)
end

return notify
