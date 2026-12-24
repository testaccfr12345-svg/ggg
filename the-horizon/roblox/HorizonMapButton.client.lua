local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local CONFIG = {
	Icon = "rbxassetid://107416870602833",
	ItemId = "map",
	ToolName = "Map",
	Key = Enum.KeyCode.M,
	Text = Color3.fromRGB(237, 232, 220),
	Panel = Color3.fromRGB(16, 21, 19),
}

local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local holding = false

local function new(className, props, parent)
	local o = Instance.new(className)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local gui = new("ScreenGui", { Name = "HorizonMapButton", ResetOnSpawn = false, DisplayOrder = 13, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = touch }, playerGui)
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)
local openMap = new("BindableEvent", { Name = "OpenMap" }, gui)

local button = new("TextButton", { Name = "Map", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(48, 48), BackgroundColor3 = CONFIG.Panel, BackgroundTransparency = 0.5, BorderSizePixel = 0, Visible = false }, gui)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, button)
local stroke = new("UIStroke", { Color = CONFIG.Text, Transparency = 0.75, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
pcall(function()
	stroke.BorderStrokePosition = Enum.BorderStrokePosition.Inner
end)
new("ImageLabel", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1, Image = CONFIG.Icon, ImageColor3 = Color3.new(1, 1, 1) }, button)
new("TextLabel", { Name = "Label", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 27), Size = UDim2.new(1, 0, 0, 11), BackgroundTransparency = 1, Font = Enum.Font.PatrickHand, Text = "Map", TextSize = 15, TextColor3 = CONFIG.Text }, button)

local function place()
	local cx, cy
	local touchGui = playerGui:FindFirstChild("TouchGui")
	local frame = touchGui and touchGui:FindFirstChild("TouchControlFrame")
	local jump = frame and frame:FindFirstChild("JumpButton")
	if jump and jump.AbsoluteSize.X > 0 then
		local p = jump.AbsolutePosition - gui.AbsolutePosition
		cx, cy = p.X + jump.AbsoluteSize.X / 2, p.Y + jump.AbsoluteSize.Y / 2
	else
		local v = gui.AbsoluteSize
		local small = math.min(v.X, v.Y) <= 500
		local size = small and 70 or 120
		cx, cy = v.X + (small and -95 or -170) + size / 2, v.Y + (small and -90 or -210) + size / 2
	end
	button.Position = UDim2.fromOffset(cx + 26.5, cy - 131)
end

local function heldMap()
	local character = player.Character
	if not character then
		return false
	end
	local tool = character:FindFirstChildOfClass("Tool")
	return character:GetAttribute("HeldItem") == CONFIG.ItemId or (tool ~= nil and tool.Name == CONFIG.ToolName)
end

local function menuOpen()
	local inventory = playerGui:FindFirstChild("HorizonInventoryUI")
	local unlock = inventory and inventory:FindFirstChild("MouseUnlock")
	return unlock ~= nil and unlock.Visible and inventory.Enabled
end

local function refresh()
	holding = heldMap() and not menuOpen()
	local show = touch and holding
	if show and not button.Visible then
		place()
	end
	button.Visible = show
end

local press = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local finger
button.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		finger = input
		TweenService:Create(button, press, { BackgroundTransparency = 0.46 }):Play()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input == finger then
		finger = nil
		TweenService:Create(button, press, { BackgroundTransparency = 0.5 }):Play()
	end
end)
button.Activated:Connect(function()
	openMap:Fire()
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and holding and input.KeyCode == CONFIG.Key and not UserInputService:GetFocusedTextBox() then
		openMap:Fire()
	end
end)

gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
task.defer(place)
local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed >= 0.1 then
		elapsed = 0
		refresh()
	end
end)
