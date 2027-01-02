local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

for _, name in ipairs({ "HorizonRaftUI", "HorizonRaftButtons" }) do
	local old = playerGui:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end

local SHOW_TEST_BUTTONS = true

local CONFIG = {
	MaxSpeed = 48,
	Cream = Color3.fromRGB(237, 232, 220),
	Dark = Color3.fromRGB(16, 21, 19),
	Font = Enum.Font.PatrickHand,
	Icons = {
		Speed = "rbxassetid://86912827406005",
		Forward = "rbxassetid://100314853617327",
		Back = "rbxassetid://100314853617327",
		Left = "rbxassetid://71235282484275",
		Right = "rbxassetid://135037784123181",
		HopOff = "rbxassetid://129709589433795",
	},
	BarWidth = 140,
	BarHeight = 4,
	BarGap = 8,
	TestAccel = 16,
	TestBrake = 28,
	TestDrift = 6,
}

local RaftHooks = {}

local drive = { seat = nil, throttle = 0, steer = 0 }

function RaftHooks.EnterRaft(raftId) end

function RaftHooks.SetInput(throttle, steer)
	drive.throttle, drive.steer = throttle, steer
end

function RaftHooks.HopOff()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.SeatPart then
		humanoid.Sit = false
		humanoid.Jump = true
	end
end

local state = { On = false, Id = nil, Speed = 0, Throttle = 0, Steer = 0, Held = {}, Test = false, Preview = false }

local function new(className, props, parent)
	local object = Instance.new(className)
	for key, value in pairs(props) do
		object[key] = value
	end
	if parent then
		object.Parent = parent
	end
	return object
end

local function tween(object, time, props, style, direction)
	local t = TweenService:Create(object, TweenInfo.new(time, style or Enum.EasingStyle.Sine, direction or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function isTouch()
	local ok, pref = pcall(function()
		return UserInputService.PreferredInput
	end)
	if ok and pref then
		return pref == Enum.PreferredInput.Touch
	end
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function layoutOf(name)
	local mobile = playerGui:FindFirstChild("HorizonMobileButtons")
	if not (mobile and isTouch()) then
		return 0, 0, 1
	end
	return tonumber(mobile:GetAttribute(name .. "X")) or 0, tonumber(mobile:GetAttribute(name .. "Y")) or 0, (tonumber(mobile:GetAttribute(name .. "Size")) or 100) / 100
end

local gui = new("ScreenGui", {
	Name = "HorizonRaftUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 9,
}, playerGui)

local speedBox = new("Frame", {
	Name = "Speed",
	AnchorPoint = Vector2.new(0.5, 1),
	Size = UDim2.fromOffset(CONFIG.BarWidth, 26 + CONFIG.BarHeight),
	BackgroundTransparency = 1,
	Visible = false,
}, gui)
local speedScale = new("UIScale", {}, speedBox)
local speedLine = new("Frame", {
	Name = "Line",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.fromOffset(0, 22),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundTransparency = 1,
}, speedBox)
new("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 5),
}, speedLine)
local speedIcon = new("ImageLabel", {
	Name = "Icon",
	LayoutOrder = 1,
	Size = UDim2.fromOffset(17, 17),
	BackgroundTransparency = 1,
	Image = CONFIG.Icons.Speed,
	ImageColor3 = CONFIG.Cream,
	ImageTransparency = 1,
	ScaleType = Enum.ScaleType.Fit,
}, speedLine)
local speedClip = new("Frame", {
	Name = "ValueClip",
	LayoutOrder = 2,
	Size = UDim2.fromOffset(0, 30),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundTransparency = 1,
	ClipsDescendants = true,
}, speedLine)
local speedText = new("TextLabel", {
	Name = "Value",
	LayoutOrder = 2,
	Position = UDim2.fromOffset(0, 4),
	Size = UDim2.fromOffset(0, 22),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundTransparency = 1,
	Font = CONFIG.Font,
	Text = "0",
	TextSize = math.floor(20 * 1.354 + 0.5),
	TextColor3 = CONFIG.Cream,
	TextStrokeColor3 = Color3.new(0, 0, 0),
	TextTransparency = 1,
	TextStrokeTransparency = 1,
}, speedClip)
local speedRoll = speedText:Clone()
speedRoll.Name = "Roll"
speedRoll.Visible = false
speedRoll.Parent = speedClip
local barTrack = new("Frame", {
	Name = "Track",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromScale(0.5, 1),
	Size = UDim2.fromOffset(CONFIG.BarWidth, CONFIG.BarHeight),
	BackgroundColor3 = CONFIG.Dark,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
}, speedBox)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, barTrack)
local barFill = new("Frame", {
	Name = "Fill",
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = CONFIG.Cream,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
}, barTrack)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, barFill)

local look = { alpha = 0, hidden = false }
local function paintSpeedAlpha(time)
	local a = ((state.On and not look.hidden) or state.Preview) and 1 or 0
	if look.alpha == a and time > 0 then
		return
	end
	look.alpha = a
	if a == 1 then
		speedBox.Visible = true
	end
	local parts = {
		{ speedIcon, { ImageTransparency = 1 - a } },
		{ speedText, { TextTransparency = 1 - a, TextStrokeTransparency = 1 - 0.25 * a } },
		{ barTrack, { BackgroundTransparency = 1 - 0.45 * a } },
		{ barFill, { BackgroundTransparency = 1 - a } },
	}
	if time <= 0 then
		for _, part in ipairs(parts) do
			for key, value in pairs(part[2]) do
				part[1][key] = value
			end
		end
		speedBox.Visible = a == 1
		return
	end
	local tweens = {}
	for _, part in ipairs(parts) do
		table.insert(tweens, TweenService:Create(part[1], TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), part[2]))
	end
	tweens[#tweens].Completed:Connect(function(playback)
		if playback == Enum.PlaybackState.Completed and look.alpha == 0 then
			speedBox.Visible = false
		end
	end)
	for _, t in ipairs(tweens) do
		t:Play()
	end
end

local shownSpeed = -1
local roll = { value = 0, target = 0, tweens = {} }
local function settleRoll()
	for _, t in ipairs(roll.tweens) do
		t:Cancel()
	end
	table.clear(roll.tweens)
	if speedRoll.Visible then
		speedText.Text = speedRoll.Text
	end
	speedText.Position = UDim2.fromOffset(0, 4)
	speedRoll.Visible = false
end
local function showWhole(whole, dir)
	settleRoll()
	if not dir then
		speedText.Text = tostring(whole)
		return
	end
	speedRoll.Text = tostring(whole)
	speedRoll.Position = UDim2.fromOffset(0, 4 + 30 * dir)
	speedRoll.Visible = true
	local info = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local out = TweenService:Create(speedText, info, { Position = UDim2.fromOffset(0, 4 - 30 * dir) })
	local into = TweenService:Create(speedRoll, info, { Position = UDim2.fromOffset(0, 4) })
	roll.tweens = { out, into }
	into.Completed:Connect(function(playback)
		if playback == Enum.PlaybackState.Completed then
			settleRoll()
		end
	end)
	out:Play()
	into:Play()
end
local function paintSpeed()
	roll.target = math.clamp(state.Speed, 0, CONFIG.MaxSpeed)
	if shownSpeed < 0 then
		roll.value = roll.target
		shownSpeed = math.floor(roll.value + 0.5)
		showWhole(shownSpeed)
		barFill.Size = UDim2.fromScale(roll.value / CONFIG.MaxSpeed, 1)
	end
end
RunService.RenderStepped:Connect(function(dt)
	if shownSpeed < 0 or not speedBox.Visible then
		return
	end
	roll.value += (roll.target - roll.value) * (1 - math.exp(-dt * 4))
	barFill.Size = UDim2.fromScale(roll.value / CONFIG.MaxSpeed, 1)
	local whole = math.floor(roll.value + 0.5)
	if whole ~= shownSpeed then
		local dir = whole > shownSpeed and 1 or -1
		shownSpeed = whole
		showWhole(whole, dir)
	end
	speedRoll.TextTransparency = speedText.TextTransparency
	speedRoll.TextStrokeTransparency = speedText.TextStrokeTransparency
end)

local hotbarWatch = {}
local function placeSpeed()
	local inventory = playerGui:FindFirstChild("HorizonInventoryUI")
	local group = inventory and inventory:FindFirstChild("HotbarGroup")
	local viewport = gui.AbsoluteSize
	local scale = 1
	local bottom = viewport.Y - 80
	if group and group.AbsoluteSize.Y > 0 then
		scale = group.AbsoluteSize.Y / 62
		bottom = group.AbsolutePosition.Y - gui.AbsolutePosition.Y - CONFIG.BarGap * scale
	end
	local dx, dy, k = layoutOf("RaftSpeed")
	speedScale.Scale = scale * k
	speedBox.Position = UDim2.new(0.5, dx, 0, bottom + dy)
	if state.Place and (state.On or state.Preview) then
		state.Place()
	end
end
local function watchHotbar()
	for _, connection in ipairs(hotbarWatch) do
		connection:Disconnect()
	end
	table.clear(hotbarWatch)
	local inventory = playerGui:FindFirstChild("HorizonInventoryUI")
	local group = inventory and inventory:FindFirstChild("HotbarGroup")
	if group then
		table.insert(hotbarWatch, group:GetPropertyChangedSignal("AbsolutePosition"):Connect(placeSpeed))
		table.insert(hotbarWatch, group:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeSpeed))
	end
	local held = inventory and inventory:FindFirstChild("HeldItemName")
	if held then
		table.insert(hotbarWatch, held:GetPropertyChangedSignal("TextTransparency"):Connect(function()
			local hide = held.TextTransparency < 0.95 and held.Text ~= ""
			if hide ~= look.hidden then
				look.hidden = hide
				paintSpeedAlpha(0.12)
			end
		end))
	end
	placeSpeed()
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeSpeed)
playerGui.ChildAdded:Connect(function(child)
	if child.Name == "HorizonInventoryUI" then
		task.defer(watchHotbar)
	end
end)

local buttonGui = new("ScreenGui", {
	Name = "HorizonRaftButtons",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 6,
	Enabled = false,
}, playerGui)
pcall(function()
	buttonGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)

local function makeButton(name, caption, size, iconSize, textSize, labelHeight, gap)
	local b = new("TextButton", {
		Name = name,
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = CONFIG.Dark,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, buttonGui)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, b)
	local stroke = new("UIStroke", { Color = CONFIG.Cream, Thickness = 1, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	pcall(function()
		stroke.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	end)
	local inner = new("Frame", {
		Name = "Content",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
	}, b)
	local fit = new("UIScale", {}, inner)
	local scale = new("UIScale", {}, b)
	local top = (size - (iconSize + gap + labelHeight)) / 2
	local icon = new("ImageLabel", {
		Name = "Icon",
		ImageTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, top),
		Size = UDim2.fromOffset(iconSize, iconSize),
		BackgroundTransparency = 1,
		Image = CONFIG.Icons[name],
		ImageColor3 = CONFIG.Cream,
		Rotation = name == "Back" and 180 or 0,
		ScaleType = Enum.ScaleType.Fit,
	}, inner)
	local label = new("TextLabel", {
		Name = "Label",
		TextTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, top + iconSize + gap),
		Size = UDim2.new(1, 0, 0, labelHeight),
		BackgroundTransparency = 1,
		Font = CONFIG.Font,
		Text = caption,
		TextSize = textSize,
		TextColor3 = CONFIG.Cream,
	}, inner)
	return { Button = b, Fit = fit, Scale = scale, Base = size, Pressed = false, Stroke = stroke, Icon = icon, Label = label }
end

local buttons = {
	HopOff = makeButton("HopOff", "Hop off", 70, 25, 20, 15, 2),
	Forward = makeButton("Forward", "Forward", 70, 25, 18, 15, 2),
	Back = makeButton("Back", "Back", 70, 25, 20, 15, 2),
	Left = makeButton("Left", "Left", 70, 25, 20, 15, 2),
	Right = makeButton("Right", "Right", 70, 25, 20, 15, 2),
}

local jumpSpot = { ax = nil, ay = nil, size = nil }
local function readJump()
	local mobile = playerGui:FindFirstChild("HorizonMobileButtons")
	local jump = mobile and mobile:FindFirstChild("Jump")
	if not (jump and jump.AbsoluteSize.X > 0) then
		local touchGui = playerGui:FindFirstChild("TouchGui")
		local frame = touchGui and touchGui:FindFirstChild("TouchControlFrame")
		jump = frame and frame:FindFirstChild("JumpButton")
	end
	if jump and jump.AbsoluteSize.X > 0 then
		local p = jump.AbsolutePosition
		local s = jump.AbsoluteSize
		jumpSpot.size = s.X
		jumpSpot.ax, jumpSpot.ay = p.X + s.X / 2, p.Y + s.Y / 2
	end
end
local function placeButtons()
	local size = jumpSpot.size
	local cx, cy
	if size then
		cx = jumpSpot.ax - buttonGui.AbsolutePosition.X
		cy = jumpSpot.ay - buttonGui.AbsolutePosition.Y
	else
		local vp = buttonGui.AbsoluteSize
		local small = math.min(vp.X, vp.Y) <= 500
		size = small and 70 or 120
		local x, y = small and -95 or -170, small and -90 or -210
		cx, cy = vp.X + x + size / 2, vp.Y + y + size / 2
	end
	local k = size / 70
	for _, entry in pairs(buttons) do
		entry.Button.Size = UDim2.fromOffset(entry.Base * k, entry.Base * k)
		entry.Fit.Scale = k * (entry.Pressed and 0.95 or 1)
	end
	buttons.HopOff.Button.Position = UDim2.fromOffset(cx, cy)
	local r = 35 * k
	local hotTop, hotLeft, hotRight = nil, nil, nil
	local inventory = playerGui:FindFirstChild("HorizonInventoryUI")
	local group = inventory and inventory:FindFirstChild("HotbarGroup")
	if group and group.AbsoluteSize.X > 0 then
		local origin = buttonGui.AbsolutePosition
		hotTop = group.AbsolutePosition.Y - origin.Y
		hotLeft = group.AbsolutePosition.X - origin.X
		hotRight = hotLeft + group.AbsoluteSize.X
		local bag = group:FindFirstChild("OpenInventory")
		if bag and bag.AbsoluteSize.X > 0 then
			hotRight = math.max(hotRight, bag.AbsolutePosition.X - origin.X + bag.AbsoluteSize.X)
		end
	end
	local function rowY(left, right)
		if hotTop and right > hotLeft - 6 * k and left < hotRight + 6 * k then
			return math.min(cy, hotTop - 10 * k - r)
		end
		return cy
	end
	local columnX = cx - size / 2 - 10 * k - r
	local backY = rowY(columnX - r, columnX + r)
	buttons.Back.Button.Position = UDim2.fromOffset(columnX, backY)
	buttons.Forward.Button.Position = UDim2.fromOffset(columnX, backY - 2 * r - 10 * k)
	local leftX = 24 * k + r
	local rightX = leftX + 2 * r + 10 * k
	local sideY = rowY(leftX - r, rightX + r)
	local hud = playerGui:FindFirstChild("HorizonSurvivalHUD")
	local stats = hud and hud:FindFirstChild("SurvivalStats")
	if stats and stats.AbsoluteSize.Y > 0 then
		local hudTop = stats.AbsolutePosition.Y - buttonGui.AbsolutePosition.Y
		sideY = math.min(sideY, hudTop - 12 * k - r)
	end
	buttons.Left.Button.Position = UDim2.fromOffset(leftX, sideY)
	buttons.Right.Button.Position = UDim2.fromOffset(rightX, sideY)
	for layoutName, entry in pairs({ RaftHop = buttons.HopOff, RaftLeft = buttons.Left, RaftRight = buttons.Right, RaftForward = buttons.Forward, RaftBack = buttons.Back }) do
		local dx, dy, scale = layoutOf(layoutName)
		entry.Button.Position = entry.Button.Position + UDim2.fromOffset(dx, dy)
		entry.Scale.Scale = scale
	end
end
state.Place = placeButtons
buttonGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeButtons)
buttonGui:GetPropertyChangedSignal("AbsolutePosition"):Connect(placeButtons)

local hidden = { touch = nil, mobile = nil }
local function setTouchControls(raftOn)
	local mobile = playerGui:FindFirstChild("HorizonMobileButtons")
	if raftOn then
		readJump()
		if hidden.touch == nil then
			hidden.touch = GuiService.TouchControlsEnabled
		end
		GuiService.TouchControlsEnabled = false
		if mobile and hidden.mobile == nil then
			local wanted = mobile:GetAttribute("HudWanted")
			if wanted == nil then
				wanted = mobile.Enabled
			end
			hidden.mobile = wanted
			mobile.Enabled = false
		end
	else
		if hidden.touch ~= nil then
			GuiService.TouchControlsEnabled = hidden.touch
			hidden.touch = nil
		end
		if mobile and hidden.mobile ~= nil then
			mobile.Enabled = hidden.mobile
		end
		hidden.mobile = nil
	end
end

local function sendInput()
	local throttle = (state.Held.Forward and 1 or 0) - (state.Held.Back and 1 or 0)
	local steer = (state.Held.Right and 1 or 0) - (state.Held.Left and 1 or 0)
	if throttle ~= state.Throttle or steer ~= state.Steer then
		state.Throttle, state.Steer = throttle, steer
		RaftHooks.SetInput(throttle, steer)
	end
end

local PRESS = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function setPressed(entry, on)
	if entry.Pressed == on then
		return
	end
	entry.Pressed = on
	local k = entry.Button.AbsoluteSize.X > 0 and entry.Button.Size.X.Offset / entry.Base or 1
	TweenService:Create(entry.Fit, PRESS, { Scale = k * (on and 0.95 or 1) }):Play()
	TweenService:Create(entry.Button, PRESS, { BackgroundTransparency = on and 0.46 or 0.5 }):Play()
end

local holds = {}
local function release(input)
	local name = holds[input]
	if name then
		holds[input] = nil
		local still = false
		for _, other in pairs(holds) do
			if other == name then
				still = true
			end
		end
		if not still then
			state.Held[name] = nil
			setPressed(buttons[name], false)
			sendInput()
		end
	end
end

local exitRaft
for name, entry in pairs(buttons) do
	entry.Button.InputBegan:Connect(function(input)
		if not state.On then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		if name == "HopOff" then
			setPressed(entry, true)
			holds[input] = name
			return
		end
		holds[input] = name
		state.Held[name] = true
		setPressed(entry, true)
		sendInput()
	end)
	entry.Button.InputEnded:Connect(release)
end
buttons.HopOff.Button.Activated:Connect(function()
	if state.On then
		RaftHooks.HopOff()
		exitRaft()
	end
end)
UserInputService.InputEnded:Connect(release)

local KEYS = {
	[Enum.KeyCode.W] = "Forward",
	[Enum.KeyCode.Up] = "Forward",
	[Enum.KeyCode.S] = "Back",
	[Enum.KeyCode.Down] = "Back",
	[Enum.KeyCode.A] = "Left",
	[Enum.KeyCode.Left] = "Left",
	[Enum.KeyCode.D] = "Right",
	[Enum.KeyCode.Right] = "Right",
}
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not state.On then
		return
	end
	local name = KEYS[input.KeyCode]
	if name then
		holds[input] = name
		state.Held[name] = true
		sendInput()
	end
end)

local buttonFade = { token = 0, on = false }
local function fadeButtons(on)
	if buttonFade.on == on then
		return
	end
	buttonFade.on = on
	buttonFade.token += 1
	local mine = buttonFade.token
	if on then
		buttonGui.Enabled = true
	end
	local info = TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	local tweens = {}
	for _, entry in pairs(buttons) do
		table.insert(tweens, TweenService:Create(entry.Button, info, { BackgroundTransparency = on and (entry.Pressed and 0.46 or 0.5) or 1 }))
		table.insert(tweens, TweenService:Create(entry.Stroke, info, { Transparency = on and 0.75 or 1 }))
		table.insert(tweens, TweenService:Create(entry.Icon, info, { ImageTransparency = on and 0 or 1 }))
		table.insert(tweens, TweenService:Create(entry.Label, info, { TextTransparency = on and 0 or 1 }))
	end
	tweens[#tweens].Completed:Connect(function(playback)
		if playback == Enum.PlaybackState.Completed and mine == buttonFade.token and not buttonFade.on then
			buttonGui.Enabled = false
		end
	end)
	for _, t in ipairs(tweens) do
		t:Play()
	end
end

local function applyMode()
	local touch = isTouch()
	local show = (state.On or state.Preview) and touch
	if show then
		buttonGui.Enabled = true
	end
	setTouchControls(show)
	placeButtons()
	task.defer(placeButtons)
	fadeButtons(show)
end
pcall(function()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(applyMode)
end)

local function enterRaft(raftId)
	if state.On then
		return
	end
	state.On = true
	state.Id = raftId
	RaftHooks.EnterRaft(raftId)
	watchHotbar()
	shownSpeed = -1
	paintSpeed()
	barFill.Size = UDim2.fromScale(math.clamp(state.Speed, 0, CONFIG.MaxSpeed) / CONFIG.MaxSpeed, 1)
	paintSpeedAlpha(0.15)
	applyMode()
end

exitRaft = function()
	if not state.On then
		return
	end
	state.On = false
	state.Test = false
	for input in pairs(holds) do
		holds[input] = nil
	end
	for name in pairs(state.Held) do
		state.Held[name] = nil
		setPressed(buttons[name], false)
	end
	setPressed(buttons.HopOff, false)
	sendInput()
	paintSpeedAlpha(0.15)
	applyMode()
end

new("BindableEvent", { Name = "EnterRaft" }, gui).Event:Connect(function(raftId)
	enterRaft(raftId)
end)
new("BindableEvent", { Name = "ExitRaft" }, gui).Event:Connect(function()
	exitRaft()
end)
new("BindableEvent", { Name = "SetRaftSpeed" }, gui).Event:Connect(function(speed)
	if type(speed) == "number" then
		state.Speed = speed
		paintSpeed()
	end
end)

player.CharacterAdded:Connect(function()
	exitRaft()
end)

buttonGui:GetAttributeChangedSignal("Preview"):Connect(function()
	local on = buttonGui:GetAttribute("Preview") == true
	if on == state.Preview then
		return
	end
	state.Preview = on
	if on then
		watchHotbar()
	end
	paintSpeedAlpha(0.15)
	applyMode()
end)
local layoutWatch = { gui = nil, connection = nil }
local function watchLayout()
	local mobile = playerGui:FindFirstChild("HorizonMobileButtons")
	if mobile ~= layoutWatch.gui then
		if layoutWatch.connection then
			layoutWatch.connection:Disconnect()
		end
		layoutWatch.gui = mobile
		layoutWatch.connection = mobile and mobile.AttributeChanged:Connect(function(attr)
			if attr:sub(1, 4) == "Raft" then
				placeSpeed()
				placeButtons()
			end
		end)
	end
	placeSpeed()
end
playerGui.ChildAdded:Connect(function(child)
	if child.Name == "HorizonMobileButtons" then
		task.defer(watchLayout)
	end
end)

RunService.Heartbeat:Connect(function(dt)
	if not (state.On and state.Test) then
		return
	end
	local speed = state.Speed
	if state.Throttle > 0 then
		speed += CONFIG.TestAccel * dt
	elseif state.Throttle < 0 then
		speed -= CONFIG.TestBrake * dt
	else
		speed -= CONFIG.TestDrift * dt
	end
	state.Speed = math.clamp(speed, 0, CONFIG.MaxSpeed)
	paintSpeed()
end)

if SHOW_TEST_BUTTONS then
	task.spawn(function()
		local menu = playerGui:WaitForChild("HorizonTestMenu", 10)
		local list = menu and menu:WaitForChild("TestList", 10)
		if not list then
			return
		end
		local b = new("TextButton", {
			Name = "Raft",
			LayoutOrder = 12,
			Size = UDim2.fromOffset(90, 36),
			BackgroundColor3 = CONFIG.Dark,
			BackgroundTransparency = 0.4,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Font = CONFIG.Font,
			Text = "Raft",
			TextSize = 22,
			TextColor3 = CONFIG.Cream,
		}, list)
		new("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
		b.Activated:Connect(function()
			if state.On then
				exitRaft()
			else
				state.Speed = 0
				enterRaft("TestRaft")
				state.Test = true
			end
		end)
	end)
end

local RAFTS = {
	Helm = { Speed = "BoatSpeed", Module = "BoatDrive" },
	PaddleSeat = { Speed = "PaddleSpeed", Module = "PaddleRaftDrive" },
	ShipHelm = { Speed = "ShipSpeed", Module = "BoatDrive", Max = 64 },
}
local seatWatch = {}
local function dropSeatWatch()
	for _, connection in ipairs(seatWatch) do
		connection:Disconnect()
	end
	table.clear(seatWatch)
	drive.seat = nil
end
local function checkSeat(humanoid)
	local seat = humanoid.SeatPart
	local kind = seat and seat:IsA("VehicleSeat") and RAFTS[seat.Name]
	local model = kind and seat.Parent
	if model and drive.seat == seat and state.On then
		return
	end
	dropSeatWatch()
	if state.On and not state.Test then
		exitRaft()
	end
	if not model then
		return
	end
	local module = game:GetService("ReplicatedStorage"):FindFirstChild(kind.Module)
	local ok, settings = pcall(require, module)
	CONFIG.MaxSpeed = kind.Max or ok and type(settings) == "table" and tonumber(settings.MAX_SPEED) or CONFIG.MaxSpeed
	if state.On then
		exitRaft()
	end
	drive.seat = seat
	drive.throttle, drive.steer = 0, 0
	local function readSpeed()
		state.Speed = math.abs(tonumber(model:GetAttribute(kind.Speed)) or 0)
		paintSpeed()
	end
	state.Speed = math.abs(tonumber(model:GetAttribute(kind.Speed)) or 0)
	table.insert(seatWatch, model:GetAttributeChangedSignal(kind.Speed):Connect(readSpeed))
	enterRaft(model:GetAttribute("RaftId") or model.Name)
end
local function watchCharacter(character)
	dropSeatWatch()
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or player.Character ~= character then
		return
	end
	humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
		checkSeat(humanoid)
	end)
	checkSeat(humanoid)
end
player.CharacterAdded:Connect(watchCharacter)
if player.Character then
	task.spawn(watchCharacter, player.Character)
end

RunService:BindToRenderStep("HorizonRaftInput", Enum.RenderPriority.Input.Value + 1, function()
	local seat = drive.seat
	if not (seat and state.On and (buttonFade.on or seat.Name == "ShipHelm") and seat.Parent) then
		return
	end
	seat.Throttle = drive.throttle
	seat.Steer = drive.steer
	seat.ThrottleFloat = drive.throttle
	seat.SteerFloat = drive.steer
end)

watchHotbar()
watchLayout()
paintSpeedAlpha(0)
placeButtons()
