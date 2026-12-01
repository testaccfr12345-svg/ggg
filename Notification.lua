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
label.Position = UDim2.new(0.5, 0, 0, 18)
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

local REST = UDim2.new(0.5, 0, 0, 18)
local function at(dy)
	return UDim2.new(0.5, 0, 0, 18 + dy)
end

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
	label.Position = at(-28)
	alpha.Value = 0
	local inInfo = TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	play(alpha, inInfo, { Value = 1 })
	play(label, inInfo, { Position = REST })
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
