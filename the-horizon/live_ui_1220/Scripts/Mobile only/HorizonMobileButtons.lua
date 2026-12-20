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
	Spear = "rbxassetid://78381161174736",
	Lower = "rbxassetid://115150083987663",
}
local SPEAR_ICONS = { Thrust = "rbxassetid://78381161174736", Throw = "rbxassetid://98292175959468", Swap = "rbxassetid://94838953985791" }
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
local spear = makeButton("Spear", 48, 16, 15, 11, 1)
local lower = makeButton("Lower", 48, 16, 15, 11, 1)
lower.button.Visible = false
spear.icon.Parent.Label.Text = "Thrust"
spear.button.Visible = false
local spearBadge = Instance.new("Frame")
spearBadge.Name = "Swap"
spearBadge.AnchorPoint = Vector2.new(0.5, 0.5)
spearBadge.Position = UDim2.fromScale(0.86, 0.14)
spearBadge.Size = UDim2.fromScale(0.345, 0.345)
spearBadge.BackgroundColor3 = DARK
spearBadge.BackgroundTransparency = 0.5
spearBadge.BorderSizePixel = 0
spearBadge.Parent = spear.button
local sbc = Instance.new("UICorner")
sbc.CornerRadius = UDim.new(0.5, 0)
sbc.Parent = spearBadge
local sbs = Instance.new("UIStroke")
sbs.Color = CREAM
sbs.Thickness = 1
sbs.Transparency = 0.75
sbs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
pcall(function()
	sbs.BorderStrokePosition = Enum.BorderStrokePosition.Inner
end)
sbs.Parent = spearBadge
local sbi = Instance.new("ImageLabel")
sbi.Name = "Icon"
sbi.AnchorPoint = Vector2.new(0.5, 0.5)
sbi.Position = UDim2.fromScale(0.5, 0.5)
sbi.Size = UDim2.fromScale(0.55, 0.55)
sbi.BackgroundTransparency = 1
sbi.Image = SPEAR_ICONS.Swap
sbi.ImageColor3 = Color3.new(1, 1, 1)
sbi.ScaleType = Enum.ScaleType.Fit
sbi.Parent = spearBadge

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
	Spear = { left = 48, bottom = 245, d = 58 },
	Lower = { left = 48, bottom = 245, d = 58 },
}
local function place()
	local vp = gui.AbsoluteSize
	local function put(t)
		local name = t.button.Name
		local spot = LAYOUT[name]
		name = name == "Lower" and "Spear" or name
		local dx = tonumber(gui:GetAttribute(name .. "X")) or 0
		local dy = tonumber(gui:GetAttribute(name .. "Y")) or 0
		local sz = tonumber(gui:GetAttribute(name .. "Size")) or 100
		t.button.Position = UDim2.fromOffset((spot.left or vp.X - spot.right) + dx, vp.Y - spot.bottom + dy)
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
	put(spear)
	put(lower)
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
local SPEAR_FADE = TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local spearShown = false
local function setSpearMode(mode)
	player:SetAttribute("SpearMode", mode)
	spear.icon.Image = SPEAR_ICONS[mode]
	spear.icon.Parent.Label.Text = mode
end
local function spearLook(on)
	local t = on and 0 or 1
	TweenService:Create(spear.button, SPEAR_FADE, { BackgroundTransparency = on and 0.5 or 1 }):Play()
	TweenService:Create(spear.stroke, SPEAR_FADE, { Transparency = on and 0.75 or 1 }):Play()
	TweenService:Create(spear.icon, SPEAR_FADE, { ImageTransparency = t }):Play()
	TweenService:Create(spear.icon.Parent.Label, SPEAR_FADE, { TextTransparency = t }):Play()
	TweenService:Create(spearBadge, SPEAR_FADE, { BackgroundTransparency = on and 0.5 or 1 }):Play()
	TweenService:Create(sbs, SPEAR_FADE, { Transparency = on and 0.75 or 1 }):Play()
	TweenService:Create(sbi, SPEAR_FADE, { ImageTransparency = t }):Play()
end
local function showSpear(on)
	if spearShown == on then
		return
	end
	spearShown = on
	if on then
		spear.button.BackgroundTransparency = 1
		spear.stroke.Transparency = 1
		spear.icon.ImageTransparency = 1
		spear.icon.Parent.Label.TextTransparency = 1
		spearBadge.BackgroundTransparency = 1
		sbs.Transparency = 1
		sbi.ImageTransparency = 1
		spear.button.Visible = true
		spearLook(true)
	else
		spearLook(false)
		task.delay(0.16, function()
			if not spearShown then
				spear.button.Visible = false
			end
		end)
	end
end
local spearInput
local spearSwapToken = 0
local spearSwitchAt = -1
spear.iconSize = spear.icon.Size.X.Offset
spear.icon.AnchorPoint = Vector2.new(0.5, 0.5)
spear.icon.Position = UDim2.new(0.5, 0, 0, spear.iconTop + spear.iconSize / 2)
spear.button.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
		return
	end
	spearInput = input
	TweenService:Create(spear.fit, PRESS, { Scale = (LAYOUT.Spear.d / spear.base) * 0.95 }):Play()
	TweenService:Create(spear.button, PRESS, { BackgroundTransparency = 0.46 }):Play()
	if os.clock() - spearSwitchAt < 0.5 then
		return
	end
	spearSwitchAt = os.clock()
	sbi.Rotation = sbi.Rotation % 360
	TweenService:Create(sbi, TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Rotation = sbi.Rotation + 180 }):Play()
	local next = player:GetAttribute("SpearMode") == "Throw" and "Thrust" or "Throw"
	spearSwapToken += 1
	local token = spearSwapToken
	local base = spear.iconSize
	local out = TweenService:Create(spear.icon, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = UDim2.fromOffset(base * 0.6, base * 0.6), ImageTransparency = 0.6 })
	out.Completed:Connect(function()
		if spearSwapToken ~= token then
			return
		end
		setSpearMode(next)
		TweenService:Create(spear.icon, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(base, base), ImageTransparency = 0 }):Play()
	end)
	out:Play()
end)
UserInputService.InputEnded:Connect(function(input)
	if input == spearInput then
		spearInput = nil
		TweenService:Create(spear.fit, PRESS, { Scale = LAYOUT.Spear.d / spear.base }):Play()
		TweenService:Create(spear.button, PRESS, { BackgroundTransparency = 0.5 }):Play()
	end
end)
local function spearHeld()
	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	local vm = tool and tool:GetAttribute("ViewModel")
	return type(vm) == "string" and vm:find("Spear") ~= nil or gui:GetAttribute("Preview") == true
end
local spearWatch = {}
local function watchSpear(char)
	for _, c in ipairs(spearWatch) do
		c:Disconnect()
	end
	table.clear(spearWatch)
	if char then
		table.insert(spearWatch, char.ChildAdded:Connect(function()
			showSpear(spearHeld())
		end))
		table.insert(spearWatch, char.ChildRemoved:Connect(function()
			task.defer(function()
				showSpear(spearHeld())
			end)
		end))
	end
	showSpear(spearHeld())
end
player.CharacterAdded:Connect(watchSpear)
watchSpear(player.Character)
gui:GetAttributeChangedSignal("Preview"):Connect(function()
	showSpear(spearHeld())
end)
setSpearMode(player:GetAttribute("SpearMode") == "Throw" and "Throw" or "Thrust")
player:GetAttributeChangedSignal("SpearMode"):Connect(function()
	local mode = player:GetAttribute("SpearMode") == "Throw" and "Throw" or "Thrust"
	spear.icon.Image = SPEAR_ICONS[mode]
	spear.icon.Parent.Label.Text = mode
end)

local lowerShown = false
local lowerInput
local function lowerLook(on)
	local t = on and 0 or 1
	TweenService:Create(lower.button, SPEAR_FADE, { BackgroundTransparency = on and 0.5 or 1 }):Play()
	TweenService:Create(lower.stroke, SPEAR_FADE, { Transparency = on and 0.75 or 1 }):Play()
	TweenService:Create(lower.icon, SPEAR_FADE, { ImageTransparency = t }):Play()
	TweenService:Create(lower.icon.Parent.Label, SPEAR_FADE, { TextTransparency = t }):Play()
end
local function lowerPress(on)
	TweenService:Create(lower.fit, PRESS, { Scale = (LAYOUT.Lower.d / lower.base) * (on and 0.95 or 1) }):Play()
	TweenService:Create(lower.button, PRESS, { BackgroundTransparency = on and 0.46 or 0.5 }):Play()
end
local function showLower(on)
	if lowerShown == on then
		return
	end
	lowerShown = on
	if on then
		lower.button.BackgroundTransparency = 1
		lower.stroke.Transparency = 1
		lower.icon.ImageTransparency = 1
		lower.icon.Parent.Label.TextTransparency = 1
		lower.button.Visible = true
		lowerLook(true)
	else
		if lowerInput then
			lowerInput = nil
			lowerPress(false)
		end
		player:SetAttribute("GrappleLower", nil)
		lowerLook(false)
		task.delay(0.16, function()
			if not lowerShown then
				lower.button.Visible = false
			end
		end)
	end
end
lower.button.InputBegan:Connect(function(input)
	if not lowerShown or (input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1) then
		return
	end
	lowerInput = input
	lowerPress(true)
	player:SetAttribute("GrappleLower", true)
end)
UserInputService.InputEnded:Connect(function(input)
	if input == lowerInput then
		lowerInput = nil
		lowerPress(false)
		player:SetAttribute("GrappleLower", nil)
	end
end)
player:GetAttributeChangedSignal("Grappling"):Connect(function()
	showLower(player:GetAttribute("Grappling") == true)
end)
showLower(player:GetAttribute("Grappling") == true)

local function resetToggles()
	setState("Sprint", false)
	setState("Crouch", false)
	holdInput = nil
	setJump(false)
end
player.CharacterAdded:Connect(resetToggles)
resetToggles()

bindTouchGui()

task.spawn(function()
	local Players = game:GetService("Players")
	local TweenService = game:GetService("TweenService")
	local UserInputService = game:GetService("UserInputService")

	local CREAM = Color3.fromRGB(237, 232, 220)
	local DARK = Color3.fromRGB(16, 21, 19)
	local FONT = Enum.Font.PatrickHand
	local RARITY = {
		Color3.fromHex("CFC5B4"), Color3.fromHex("9CCB86"), Color3.fromHex("7DB3E0"),
		Color3.fromHex("B79AE6"), Color3.fromHex("E9B949"), Color3.fromHex("F2706A"),
	}
	local TRAITS = {
		deep_breath = { name = "Deep Breath", r = 1, icon = "rbxassetid://134703443523875", cooldown = 30 },
		quick_recovery = { name = "Quick Recovery", r = 2, icon = "rbxassetid://114308483878858", cooldown = 20 },
		power_swim = { name = "Power Swim", r = 3, icon = "rbxassetid://84312041849462", cooldown = 15 },
		night_eye = { name = "Night Eyes", r = 4, icon = "rbxassetid://77761035149012", cooldown = 30 },
		snap_reflex = { name = "Snap Reflex", r = 4, icon = "rbxassetid://98463663692815", cooldown = 10 },
		primal_cry = { name = "Primal Cry", r = 5, icon = "rbxassetid://101734345778856", cooldown = 20 },
		iron_lunge = { name = "Iron Lungs", r = 5, icon = "rbxassetid://128252861673544", cooldown = 30 },
		adrenaline_surge = { name = "Adrenaline Surge", r = 6, icon = "rbxassetid://83510710583566", cooldown = 60 },
	}
	local LAYOUT = { right = 40, top = 108, gap = 71, d = 57.5 }
	local useRemote = game:GetService("ReplicatedStorage"):WaitForChild("Traits"):WaitForChild("Use")

	local TraitHooks = {}
	local player = Players.LocalPlayer
	local function findTrait(v)
		if type(v) ~= "string" or v == "" then
			return nil
		end
		if TRAITS[v] then
			return v
		end
		local lv = v:lower()
		for k, t in pairs(TRAITS) do
			if t.name:lower() == lv or k == lv:gsub(" ", "_") then
				return k
			end
		end
		return nil
	end
	function TraitHooks.GetTraits()
		local out = {}
		for i, a in ipairs({ "Trait1", "Trait2" }) do
			local k = i <= (player:GetAttribute("TraitSlots") or 1) and findTrait(player:GetAttribute(a))
			if k then
				table.insert(out, { key = k, slot = i })
			end
		end
		return out
	end
	function TraitHooks.UseTrait(slot)
		if shared.TraitUse then
			shared.TraitUse(slot)
		else
			useRemote:FireServer(slot)
		end
	end

	local host = gui
	local playerGui = player:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("HorizonTraitButtons")
	if old then
		old:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "HorizonTraitButtons"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end)
	gui.Parent = playerGui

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

	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundTransparency = 1
	stage.AnchorPoint = Vector2.new(1, 0)
	stage.Position = UDim2.fromScale(1, 0)
	stage.Size = UDim2.fromOffset(896, 414)
	stage.Parent = gui
	local stageScale = Instance.new("UIScale")
	stageScale.Parent = stage

	local function fit()
		local s = gui.AbsoluteSize
		if s.X > 0 and s.Y > 0 then
			stageScale.Scale = math.min(s.X / 896, s.Y / 414)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	local PRESS = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local FADE = TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	local buttons = {}

	local function makeButton(key, index)
		local t = TRAITS[key]
		if not t then
			return nil
		end
		local col = RARITY[t.r] or CREAM
		local d = LAYOUT.d
		local b = Instance.new("TextButton")
		b.Name = "Gene" .. index
		b.Text = ""
		b.AutoButtonColor = false
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = UDim2.new(1, -LAYOUT.right, 0, LAYOUT.top + (index - 1) * LAYOUT.gap)
		b.Size = UDim2.fromOffset(d, d)
		b.BackgroundColor3 = DARK
		b.BackgroundTransparency = 0.5
		b.BorderSizePixel = 0
		b.Parent = gui
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = b
		local st = Instance.new("UIStroke")
		st.Color = col
		st.Thickness = 1
		st.Transparency = 0
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		pcall(function()
			st.BorderStrokePosition = Enum.BorderStrokePosition.Inner
		end)
		st.Parent = b
		local content = Instance.new("Frame")
		content.Name = "Content"
		content.AnchorPoint = Vector2.new(0.5, 0.5)
		content.Position = UDim2.fromScale(0.5, 0.5)
		content.Size = UDim2.fromScale(1, 1)
		content.BackgroundTransparency = 1
		content.Parent = b
		local sc = Instance.new("UIScale")
		sc.Parent = content
		local icon = Instance.new("ImageLabel")
		icon.Name = "Icon"
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Size = UDim2.fromOffset(32.5, 32.5)
		icon.BackgroundTransparency = 1
		icon.Image = t.icon
		icon.ImageColor3 = col
		icon.ScaleType = Enum.ScaleType.Fit
		icon.ZIndex = 2
		icon.Parent = content
		local inner = Instance.new("Frame")
		inner.Name = "Inner"
		inner.AnchorPoint = Vector2.new(0.5, 0.5)
		inner.Position = UDim2.fromScale(0.5, 0.5)
		inner.Size = UDim2.fromOffset(d - 2, d - 2)
		inner.BackgroundTransparency = 1
		inner.ZIndex = 3
		inner.Parent = content
		local shade = Instance.new("Frame")
		shade.Name = "Cooldown"
		shade.AnchorPoint = Vector2.new(0, 1)
		shade.Position = UDim2.fromScale(0, 1)
		shade.Size = UDim2.fromScale(1, 1)
		shade.BackgroundTransparency = 1
		shade.ClipsDescendants = true
		shade.ZIndex = 3
		shade.Visible = false
		shade.Parent = inner
		local dark = Instance.new("Frame")
		dark.Name = "Dark"
		dark.AnchorPoint = Vector2.new(0, 1)
		dark.Position = UDim2.fromScale(0, 1)
		dark.Size = UDim2.fromOffset(d - 2, d - 2)
		dark.BackgroundColor3 = Color3.new(0, 0, 0)
		dark.BackgroundTransparency = 0.45
		dark.BorderSizePixel = 0
		dark.ZIndex = 3
		dark.Parent = shade
		local dc = Instance.new("UICorner")
		dc.CornerRadius = UDim.new(0.5, 0)
		dc.Parent = dark
		local secs = Instance.new("TextLabel")
		secs.Name = "Seconds"
		secs.BackgroundTransparency = 1
		secs.Size = UDim2.fromScale(1, 1)
		secs.Font = FONT
		secs.TextSize = 27
		secs.TextColor3 = CREAM
		secs.Text = ""
		secs.ZIndex = 4
		secs.Parent = content
		local fitScale = Instance.new("UIScale")
		fitScale.Name = "Fit"
		fitScale.Parent = b
		local B = { key = key, index = index, t = t, col = col, button = b, stroke = st, scale = sc, fit = fitScale, icon = icon, shade = shade, secs = secs, readyAt = 0, token = 0 }
		buttons[key] = B
		return B
	end

	local function setReady(B, ready)
		TweenService:Create(B.stroke, FADE, { Color = ready and B.col or CREAM, Transparency = ready and 0 or 0.75, Thickness = ready and 1 or 0.5 }):Play()
		TweenService:Create(B.icon, FADE, { ImageTransparency = ready and 0 or 0.65 }):Play()
		if ready then
			B.secs.Text = ""
			B.shade.Visible = false
		end
	end

	local function startCooldown(B, total, left)
		B.token += 1
		local token = B.token
		left = left or total
		B.readyAt = os.clock() + left
		setReady(B, false)
		B.shade.Visible = true
		B.shade.Size = UDim2.fromScale(1, left / total)
		TweenService:Create(B.shade, TweenInfo.new(left, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 0) }):Play()
		local function tick()
			if B.token ~= token then
				return
			end
			local rest = B.readyAt - os.clock()
			if rest <= 0 then
				setReady(B, true)
				return
			end
			B.secs.Text = tostring(math.ceil(rest))
			task.delay(math.min(0.25, rest), tick)
		end
		tick()
	end

	local function use(B)
		if os.clock() < B.readyAt then
			return
		end
		TraitHooks.UseTrait(B.slot)
	end

	local function pressLook(B, on)
		TweenService:Create(B.scale, PRESS, { Scale = on and 0.95 or 1 }):Play()
		TweenService:Create(B.button, PRESS, { BackgroundTransparency = on and 0.46 or 0.5 }):Play()
	end

	local function sync(B)
		local slot = "Trait" .. B.slot
		local left = (tonumber(player:GetAttribute(slot .. "Ready")) or 0) - workspace:GetServerTimeNow()
		if left > 0 then
			startCooldown(B, math.max(tonumber(player:GetAttribute(slot .. "Cooldown")) or left, left), left)
		elseif B.readyAt > os.clock() then
			B.token += 1
			B.readyAt = 0
			setReady(B, true)
		end
	end
	local function placeTraits()
		local k = stageScale.Scale > 0 and stageScale.Scale or 1
		for _, B in pairs(buttons) do
			local name = "Gene" .. B.index
			local dx = tonumber(host:GetAttribute(name .. "X")) or 0
			local dy = tonumber(host:GetAttribute(name .. "Y")) or 0
			local sz = tonumber(host:GetAttribute(name .. "Size")) or 100
			B.button.Position = UDim2.new(1, math.floor(-LAYOUT.right * k + dx + 0.5), 0, math.floor((LAYOUT.top + (B.index - 1) * LAYOUT.gap) * k + dy + 0.5))
			B.fit.Scale = k * sz / 100
		end
	end
	host.AttributeChanged:Connect(placeTraits)
	stageScale:GetPropertyChangedSignal("Scale"):Connect(placeTraits)

	local list = {}
	local function build()
		for k, B in pairs(buttons) do
			B.token += 1
			B.button:Destroy()
			buttons[k] = nil
		end
		list = TraitHooks.GetTraits()
		for i, e in ipairs(list) do
			local B = makeButton(e.key, i)
			if B then
				B.slot = e.slot
				B.button.InputBegan:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
						B.holdInput = input
						pressLook(B, true)
						use(B)
					end
				end)
				setReady(B, true)
				sync(B)
			end
		end
		placeTraits()
	end
	UserInputService.InputEnded:Connect(function(input)
		for _, B in pairs(buttons) do
			if B.holdInput == input then
				B.holdInput = nil
				pressLook(B, false)
			end
		end
	end)
	build()
	player:GetAttributeChangedSignal("Trait1"):Connect(build)
	player:GetAttributeChangedSignal("Trait2"):Connect(build)

	player:GetAttributeChangedSignal("TraitSlots"):Connect(build)
	for i = 1, 2 do
		player:GetAttributeChangedSignal("Trait" .. i .. "Ready"):Connect(function()
			for _, B in pairs(buttons) do
				if B.slot == i then
					sync(B)
				end
			end
		end)
	end
end)
