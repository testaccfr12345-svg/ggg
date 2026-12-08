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

local function disconnectAll()
	for _, c in ipairs(watch) do
		c:Disconnect()
	end
	for i = #watch, 1, -1 do
		watch[i] = nil
	end
end

local LAYOUT = {
	Jump = { right = 48, bottom = 46, d = 70 },
	Sprint = { right = 67, bottom = 133, d = 58 },
	Crouch = { right = 124, bottom = 28, d = 54 },
}
local function place()
	local vp = gui.AbsoluteSize
	local function put(t)
		local name = t.button.Name
		local spot = LAYOUT[name]
		local dx = tonumber(gui:GetAttribute(name .. "X")) or 0
		local dy = tonumber(gui:GetAttribute(name .. "Y")) or 0
		local sz = tonumber(gui:GetAttribute(name .. "Size")) or 100
		t.button.Position = UDim2.fromOffset(vp.X - spot.right + dx, vp.Y - spot.bottom + dy)
		t.button.Size = UDim2.fromOffset(spot.d, spot.d)
		t.scale.Scale = sz / 100
		if t == jump then
			jump.fitBase = spot.d / 70
			jump.fit.Scale = jump.fitBase * (jump.pressed and 0.95 or 1)
		else
			t.fit.Scale = spot.d / t.base
		end
	end
	put(jump)
	put(sprint)
	put(crouch)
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
	if not isOwner() then
		return
	end
	local hudGui = playerGui:WaitForChild("HorizonSurvivalHUD", 30)
	local invGui = playerGui:WaitForChild("HorizonInventoryUI", 30)
	local stats = hudGui and hudGui:WaitForChild("SurvivalStats", 10)
	local hotbar = invGui and invGui:WaitForChild("HotbarGroup", 10)
	local heldName = invGui and invGui:FindFirstChild("HeldItemName")
	if not stats or not hotbar then
		return
	end
	task.wait(1)
	local statsScale = stats:FindFirstChildOfClass("UIScale")
	local barScale = hotbar:FindFirstChildOfClass("UIScale")
	local nameScale = heldName and heldName:FindFirstChildOfClass("UIScale")
	local items = {
		Health = { x = stats.Position.X.Offset, bottom = -stats.Position.Y.Offset, size = math.floor((statsScale and statsScale.Scale or 1) * 100 + 0.5) },
		Hotbar = { x = hotbar.Position.X.Offset, bottom = -hotbar.Position.Y.Offset, size = math.floor((barScale and barScale.Scale or 1) * 100 + 0.5) },
	}
	local order = { "Health", "Hotbar" }
	local function applyAll()
		local h = items.Health
		stats.Position = UDim2.new(0, h.x, 1, -h.bottom)
		if statsScale then
			statsScale.Scale = h.size / 100
		end
		local b = items.Hotbar
		hotbar.Position = UDim2.new(0.5, b.x, 1, -b.bottom)
		if barScale then
			barScale.Scale = b.size / 100
		end
		if heldName then
			heldName.Position = UDim2.new(0.5, b.x, 1, -(b.bottom + 70 * b.size / 100))
			if nameScale then
				nameScale.Scale = b.size / 100
			end
		end
	end
	RunService.Heartbeat:Connect(applyAll)

	local tunerGui = Instance.new("ScreenGui")
	tunerGui.Name = "HudTuner"
	tunerGui.ResetOnSpawn = false
	tunerGui.IgnoreGuiInset = true
	tunerGui.ScreenInsets = Enum.ScreenInsets.None
	tunerGui.DisplayOrder = 60
	tunerGui.Parent = playerGui
	local GOLD = Color3.fromRGB(233, 185, 73)
	local BROWN = Color3.fromRGB(60, 50, 40)
	local panel = Instance.new("Frame")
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
		l.TextXAlignment = Enum.TextXAlignment.Left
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
	label("HUD tuner", 10, 4, 216, 22, 15)
	local selected = "Health"
	local tabs = {}
	local sizeValue = label("", 116, 62, 50, 26)
	sizeValue.TextXAlignment = Enum.TextXAlignment.Center
	local copyBox = Instance.new("TextBox")
	local function refresh()
		local h, b = items.Health, items.Hotbar
		copyBox.Text = string.format("Health X%d B%d S%d | Hotbar X%d B%d S%d", h.x, h.bottom, h.size, b.x, b.bottom, b.size)
		sizeValue.Text = tostring(items[selected].size)
		for name, tab in pairs(tabs) do
			tab.BackgroundColor3 = name == selected and GOLD or BROWN
			tab.TextColor3 = name == selected and DARK or CREAM
		end
	end
	local function change(field, d)
		local it = items[selected]
		it[field] = math.floor(it[field] + d + 0.5)
		it.size = math.clamp(it.size, 40, 250)
		applyAll()
		refresh()
	end
	for i, name in ipairs(order) do
		tabs[name] = button(panel, name, 10 + (i - 1) * 110, 30, 104, 26, function()
			selected = name
			refresh()
		end)
	end
	label("Size", 10, 62, 50, 26)
	button(panel, "-", 62, 62, 50, 26, function()
		change("size", -5)
	end)
	button(panel, "+", 170, 62, 56, 26, function()
		change("size", 5)
	end)
	label("Move", 10, 94, 50, 26)
	button(panel, "<", 62, 94, 38, 26, function()
		change("x", -2)
	end)
	button(panel, ">", 104, 94, 38, 26, function()
		change("x", 2)
	end)
	button(panel, "up", 146, 94, 38, 26, function()
		change("bottom", 2)
	end)
	button(panel, "dn", 188, 94, 38, 26, function()
		change("bottom", -2)
	end)
	local dragging = false
	local dragToggle
	dragToggle = button(panel, "Drag: OFF", 10, 126, 216, 28, function()
		dragging = not dragging
		dragToggle.Text = dragging and "Drag: ON (drag anywhere)" or "Drag: OFF"
		dragToggle.BackgroundColor3 = dragging and GOLD or BROWN
		dragToggle.TextColor3 = dragging and DARK or CREAM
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

	local pad = Instance.new("TextButton")
	pad.Name = "DragPad"
	pad.BackgroundTransparency = 1
	pad.Text = ""
	pad.Size = UDim2.fromScale(1, 1)
	pad.Visible = false
	pad.ZIndex = 0
	pad.Parent = tunerGui
	local drag = nil
	pad.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			local it = items[selected]
			drag = { input = input, start = input.Position, x = it.x, bottom = it.bottom }
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not drag then
			return
		end
		local mouseDrag = drag.input.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement
		if input == drag.input or mouseDrag then
			local it = items[selected]
			it.x = math.floor(drag.x + (input.Position.X - drag.start.X) + 0.5)
			it.bottom = math.floor(drag.bottom - (input.Position.Y - drag.start.Y) + 0.5)
			applyAll()
			refresh()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if drag and input == drag.input then
			drag = nil
		end
	end)
	RunService.RenderStepped:Connect(function()
		pad.Visible = dragging and panel.Visible
	end)
	local hide
	hide = button(tunerGui, "Hide", 412, 70, 50, 30, function()
		panel.Visible = not panel.Visible
		hide.Text = panel.Visible and "Hide" or "HUD"
	end)
	applyAll()
	refresh()
end)
