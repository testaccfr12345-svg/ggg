local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HorizonSettings = require(ReplicatedStorage:WaitForChild("HorizonSettings"))

local CREAM = Color3.fromRGB(237, 232, 220)
local DARK = Color3.fromRGB(16, 21, 19)
local FONT = Enum.Font.PatrickHand
local ICONS = {
	Jump = "rbxassetid://90498940473124",
	Sprint = "rbxassetid://116064107344508",
	Crouch = "rbxassetid://116577259921226",
}
local TOGGLE = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild("HorizonMobileButtons")
if old then
	old:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "HorizonMobileButtons"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)
gui.Parent = playerGui

local function makeButton(name, size, iconSize, textSize, labelHeight, gap)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.AutoButtonColor = false
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Size = UDim2.fromOffset(size, size)
	b.BackgroundColor3 = DARK
	b.BackgroundTransparency = 0.5
	b.BorderSizePixel = 0
	b.Parent = gui
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = b
	local st = Instance.new("UIStroke")
	st.Color = CREAM
	st.Thickness = 1
	st.Transparency = 0.75
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	pcall(function()
		st.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	end)
	st.Parent = b
	local sc = Instance.new("UIScale")
	sc.Parent = b
	local inner = Instance.new("Frame")
	inner.Name = "Content"
	inner.AnchorPoint = Vector2.new(0.5, 0.5)
	inner.Position = UDim2.fromScale(0.5, 0.5)
	inner.Size = UDim2.fromOffset(size, size)
	inner.BackgroundTransparency = 1
	inner.Parent = b
	local fit = Instance.new("UIScale")
	fit.Parent = inner
	local top = (size - (iconSize + gap + labelHeight)) / 2
	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.Position = UDim2.new(0.5, 0, 0, top)
	icon.Size = UDim2.fromOffset(iconSize, iconSize)
	icon.BackgroundTransparency = 1
	icon.Image = ICONS[name]
	icon.ImageColor3 = Color3.new(1, 1, 1)
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Parent = inner
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 0, top + iconSize + gap)
	label.Size = UDim2.new(1, 0, 0, labelHeight)
	label.BackgroundTransparency = 1
	label.Font = FONT
	label.Text = name
	label.TextSize = textSize
	label.TextColor3 = CREAM
	label.Parent = inner
	return { button = b, stroke = st, scale = sc, fit = fit, base = size, icon = icon, iconTop = top }
end

local jump = makeButton("Jump", 70, 25, 20, 15, 2)
local sprint = makeButton("Sprint", 48, 16, 15, 11, 1)
local crouch = makeButton("Crouch", 48, 16, 15, 11, 1)

local touchGui, nativeJump
local watch = {}
local TUNE = nil
local editing = false

local function disconnectAll()
	for _, c in ipairs(watch) do
		c:Disconnect()
	end
	for i = #watch, 1, -1 do
		watch[i] = nil
	end
end

local function place()
	local size, cx, cy
	if nativeJump and touchGui and nativeJump.AbsoluteSize.X > 0 then
		local p = nativeJump.AbsolutePosition - gui.AbsolutePosition
		local s = nativeJump.AbsoluteSize
		size = s.X
		cx, cy = p.X + s.X / 2, p.Y + s.Y / 2
	else
		local vp = gui.AbsoluteSize
		local small = math.min(vp.X, vp.Y) <= 500
		size = small and 70 or 120
		local x, y = small and -95 or -170, small and -90 or -210
		cx, cy = vp.X + x + size / 2, vp.Y + y + size / 2
	end
	jump.button.Size = UDim2.fromOffset(size, size)
	jump.fitBase = size / 70
	jump.fit.Scale = jump.fitBase * (jump.pressed and 0.95 or 1)
	local function put(t, x, y)
		local name = t.button.Name
		local dx = tonumber(gui:GetAttribute(name .. "X")) or 0
		local dy = tonumber(gui:GetAttribute(name .. "Y")) or 0
		local sz = tonumber(gui:GetAttribute(name .. "Size")) or 100
		t.button.Position = UDim2.fromOffset(x + dx, y + dy)
		t.scale.Scale = sz / 100
	end
	put(jump, cx, cy)
	put(sprint, cx - 71.5, cy - 57)
	put(crouch, cx - 87.5, cy + 17)
	if TUNE then
		local vp = gui.AbsoluteSize
		for name, t in pairs({ Jump = jump, Sprint = sprint, Crouch = crouch }) do
			local v = TUNE[name]
			t.button.Position = UDim2.fromOffset(vp.X - v.right, vp.Y - v.bottom)
			t.button.Size = UDim2.fromOffset(v.d, v.d)
			t.scale.Scale = 1
			if name == "Jump" then
				jump.fitBase = v.d / 70
				jump.fit.Scale = jump.fitBase * (jump.pressed and 0.95 or 1)
			else
				t.fit.Scale = v.d / t.base
			end
		end
	end
end
gui.AttributeChanged:Connect(function()
	place()
end)

local function hideNative()
	if nativeJump and nativeJump.Visible then
		nativeJump.Visible = false
	end
end

local function bindTouchGui()
	disconnectAll()
	touchGui = playerGui:FindFirstChild("TouchGui")
	if touchGui and touchGui:IsA("ScreenGui") then
		gui.IgnoreGuiInset = touchGui.IgnoreGuiInset
	end
	local frame = touchGui and touchGui:FindFirstChild("TouchControlFrame")
	nativeJump = frame and frame:FindFirstChild("JumpButton")
	if frame then
		table.insert(watch, frame.ChildAdded:Connect(function(c)
			if c.Name == "JumpButton" then
				task.defer(bindTouchGui)
			end
		end))
	end
	if nativeJump then
		hideNative()
		table.insert(watch, nativeJump:GetPropertyChangedSignal("Visible"):Connect(hideNative))
		table.insert(watch, nativeJump:GetPropertyChangedSignal("AbsolutePosition"):Connect(place))
		table.insert(watch, nativeJump:GetPropertyChangedSignal("AbsoluteSize"):Connect(place))
	elseif touchGui then
		table.insert(watch, touchGui.DescendantAdded:Connect(function(d)
			if d.Name == "JumpButton" or d.Name == "TouchControlFrame" then
				task.defer(bindTouchGui)
			end
		end))
	end
	place()
end

playerGui.ChildAdded:Connect(function(c)
	if c.Name == "TouchGui" then
		task.defer(bindTouchGui)
	end
end)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
gui:GetPropertyChangedSignal("AbsolutePosition"):Connect(place)

local function isTouch()
	local ok, pref = pcall(function()
		return UserInputService.PreferredInput
	end)
	if ok and pref then
		return pref == Enum.PreferredInput.Touch
	end
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end
local function updateEnabled()
	gui.Enabled = isTouch()
end
pcall(function()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateEnabled)
end)
updateEnabled()

local function humanoid()
	local char = player.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local held = false
local holdInput
local PRESS = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function setJump(on)
	if held == on then
		return
	end
	held = on
	jump.pressed = on
	TweenService:Create(jump.fit, PRESS, { Scale = (jump.fitBase or 1) * (on and 0.95 or 1) }):Play()
	TweenService:Create(jump.button, PRESS, { BackgroundTransparency = on and 0.46 or 0.5 }):Play()
	local h = humanoid()
	if h then
		h.Jump = on
	end
end
jump.button.InputBegan:Connect(function(input)
	if editing then
		return
	end
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		holdInput = input
		setJump(true)
	end
end)
jump.button.InputEnded:Connect(function(input)
	if input == holdInput then
		holdInput = nil
		setJump(false)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input == holdInput then
		holdInput = nil
		setJump(false)
	end
end)
RunService:BindToRenderStep("HorizonJumpButton", Enum.RenderPriority.Input.Value + 1, function()
	if held then
		local h = humanoid()
		if h then
			h.Jump = true
		end
	end
end)

local states = { Sprint = false, Crouch = false }
local toggles = { Sprint = sprint, Crouch = crouch }
local ATTR = { Sprint = "Sprinting", Crouch = "Crouching" }
local function setState(name, on)
	states[name] = on
	local t = toggles[name]
	TweenService:Create(t.stroke, TOGGLE, { Thickness = 1, Transparency = on and 0 or 0.75 }):Play()
	player:SetAttribute(ATTR[name], on)
end
local holding = {}
local function press(name, on)
	if on then
		for other in pairs(toggles) do
			if other ~= name then
				setState(other, false)
			end
		end
	end
	setState(name, on)
end
for name, t in pairs(toggles) do
	local mode = name == "Sprint" and "sprint" or "crouch"
	t.button.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		if editing then
			return
		end
		if HorizonSettings.get(mode) == "Hold" then
			holding[name] = input
			press(name, true)
		else
			press(name, not states[name])
		end
	end)
	player:GetAttributeChangedSignal(ATTR[name]):Connect(function()
		local on = player:GetAttribute(ATTR[name]) == true
		if states[name] ~= on then
			states[name] = on
			TweenService:Create(t.stroke, TOGGLE, { Thickness = 1, Transparency = on and 0 or 0.75 }):Play()
		end
	end)
end
UserInputService.InputEnded:Connect(function(input)
	for name, held in pairs(holding) do
		if held == input then
			holding[name] = nil
			setState(name, false)
		end
	end
end)
local function resetToggles()
	setState("Sprint", false)
	setState("Crouch", false)
	holdInput = nil
	setJump(false)
end
player.CharacterAdded:Connect(resetToggles)
resetToggles()

bindTouchGui()

local function isOwner()
	if RunService:IsStudio() then
		return true
	end
	if game.CreatorType == Enum.CreatorType.Group then
		local ok, rank = pcall(player.GetRankInGroup, player, game.CreatorId)
		return ok and rank >= 254
	end
	return player.UserId == game.CreatorId
end
task.spawn(function()
	if not isOwner() or not isTouch() then
		return
	end
	local waited = 0
	while (not nativeJump or gui.AbsoluteSize.X <= 0) and waited < 5 do
		waited += task.wait(0.2)
	end
	task.wait(0.5)
	local all = { Jump = jump, Sprint = sprint, Crouch = crouch }
	local order = { "Jump", "Sprint", "Crouch" }
	local vp = gui.AbsoluteSize
	local tune = {}
	for name, t in pairs(all) do
		local pos = t.button.Position
		tune[name] = {
			right = math.floor(vp.X - pos.X.Offset + 0.5),
			bottom = math.floor(vp.Y - pos.Y.Offset + 0.5),
			d = math.floor(t.button.AbsoluteSize.X + 0.5),
		}
	end
	TUNE = tune

	local tunerGui = Instance.new("ScreenGui")
	tunerGui.Name = "ButtonTuner"
	tunerGui.ResetOnSpawn = false
	tunerGui.IgnoreGuiInset = true
	tunerGui.ScreenInsets = Enum.ScreenInsets.None
	tunerGui.DisplayOrder = 60
	tunerGui.Parent = playerGui
	local GOLD = Color3.fromRGB(233, 185, 73)
	local BROWN = Color3.fromRGB(60, 50, 40)
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.Position = UDim2.fromOffset(170, 70)
	panel.Size = UDim2.fromOffset(236, 232)
	panel.BackgroundColor3 = Color3.fromRGB(24, 19, 15)
	panel.BackgroundTransparency = 0.25
	panel.Active = true
	panel.Parent = tunerGui
	local pc = Instance.new("UICorner")
	pc.CornerRadius = UDim.new(0, 10)
	pc.Parent = panel
	local function label(text, x, y, w, h, size)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromOffset(x, y)
		l.Size = UDim2.fromOffset(w, h)
		l.Font = Enum.Font.GothamMedium
		l.TextSize = size or 14
		l.TextColor3 = CREAM
		l.Text = text
		l.Parent = panel
		return l
	end
	local function button(parent, text, x, y, w, h, onClick)
		local b = Instance.new("TextButton")
		b.Position = UDim2.fromOffset(x, y)
		b.Size = UDim2.fromOffset(w, h)
		b.BackgroundColor3 = BROWN
		b.Font = Enum.Font.GothamBold
		b.TextSize = 15
		b.TextColor3 = CREAM
		b.Text = text
		b.Parent = parent
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 6)
		c.Parent = b
		b.Activated:Connect(onClick)
		return b
	end
	label("Button tuner", 10, 4, 216, 22, 15).TextXAlignment = Enum.TextXAlignment.Left

	local selected = "Jump"
	local tabs = {}
	local sizeValue = label("", 112, 62, 52, 26)
	local copyBox = Instance.new("TextBox")
	local function refresh()
		local v = vp
		local parts = {}
		for _, name in ipairs(order) do
			local t = tune[name]
			table.insert(parts, string.format("%s R%d B%d S%d", name, t.right, t.bottom, t.d))
		end
		table.insert(parts, string.format("Screen %dx%d", math.floor(v.X + 0.5), math.floor(v.Y + 0.5)))
		copyBox.Text = table.concat(parts, " | ")
		sizeValue.Text = tostring(tune[selected].d)
		for name, tab in pairs(tabs) do
			tab.BackgroundColor3 = name == selected and GOLD or BROWN
			tab.TextColor3 = name == selected and DARK or CREAM
		end
	end
	local function apply()
		vp = gui.AbsoluteSize
		for _, name in ipairs(order) do
			local t = tune[name]
			t.d = math.clamp(math.floor(t.d + 0.5), 36, 140)
			local half = math.ceil(t.d / 2)
			t.right = math.clamp(math.floor(t.right + 0.5), half, math.max(half, math.floor(vp.X) - half))
			t.bottom = math.clamp(math.floor(t.bottom + 0.5), half, math.max(half, math.floor(vp.Y) - half))
		end
		place()
		refresh()
	end
	local function pick(name)
		selected = name
		refresh()
	end
	for i, name in ipairs(order) do
		tabs[name] = button(panel, name, 10 + (i - 1) * 74, 30, 68, 26, function()
			pick(name)
		end)
	end
	label("Size", 10, 62, 50, 26).TextXAlignment = Enum.TextXAlignment.Left
	button(panel, "-", 62, 62, 46, 26, function()
		tune[selected].d -= 2
		apply()
	end)
	button(panel, "+", 168, 62, 58, 26, function()
		tune[selected].d += 2
		apply()
	end)
	label("Move", 10, 94, 50, 26).TextXAlignment = Enum.TextXAlignment.Left
	button(panel, "<", 62, 94, 38, 26, function()
		tune[selected].right += 1
		apply()
	end)
	button(panel, ">", 104, 94, 38, 26, function()
		tune[selected].right -= 1
		apply()
	end)
	button(panel, "up", 146, 94, 38, 26, function()
		tune[selected].bottom += 1
		apply()
	end)
	button(panel, "dn", 188, 94, 38, 26, function()
		tune[selected].bottom -= 1
		apply()
	end)
	local dragToggle
	dragToggle = button(panel, "Drag buttons: OFF", 10, 126, 216, 28, function()
		editing = not editing
		dragToggle.Text = editing and "Drag buttons: ON" or "Drag buttons: OFF"
		dragToggle.BackgroundColor3 = editing and GOLD or BROWN
		dragToggle.TextColor3 = editing and DARK or CREAM
	end)
	copyBox.Position = UDim2.fromOffset(10, 160)
	copyBox.Size = UDim2.fromOffset(216, 64)
	copyBox.BackgroundColor3 = Color3.fromRGB(12, 10, 8)
	copyBox.Font = Enum.Font.Code
	copyBox.TextSize = 12
	copyBox.TextWrapped = true
	copyBox.TextColor3 = GOLD
	copyBox.ClearTextOnFocus = false
	copyBox.TextEditable = false
	copyBox.Parent = panel
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(0, 6)
	cc.Parent = copyBox

	local drag = nil
	for name, t in pairs(all) do
		t.button.InputBegan:Connect(function(input)
			if not editing then
				return
			end
			if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
				return
			end
			pick(name)
			drag = { input = input, name = name, start = input.Position, right = tune[name].right, bottom = tune[name].bottom }
		end)
	end
	UserInputService.InputChanged:Connect(function(input)
		if not drag then
			return
		end
		local mouseDrag = drag.input.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement
		if input == drag.input or mouseDrag then
			local v = tune[drag.name]
			v.right = drag.right - (input.Position.X - drag.start.X)
			v.bottom = drag.bottom - (input.Position.Y - drag.start.Y)
			apply()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if drag and input == drag.input then
			drag = nil
		end
	end)

	local hide
	hide = button(tunerGui, "Hide", 412, 70, 50, 30, function()
		panel.Visible = not panel.Visible
		hide.Text = panel.Visible and "Hide" or "Tuner"
		if not panel.Visible and editing then
			editing = false
			dragToggle.Text = "Drag buttons: OFF"
			dragToggle.BackgroundColor3 = BROWN
			dragToggle.TextColor3 = CREAM
		end
	end)
	apply()
end)
