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
local LAYOUT = { right = 40, top = 100, gap = 66, d = 57.5 }
local SHOW_TEST = true
local TEST_TRAITS = { "primal_cry", "deep_breath" }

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
	for _, a in ipairs({ "Trait1", "Trait2" }) do
		local k = findTrait(player:GetAttribute(a))
		if k then
			table.insert(out, k)
		end
	end
	if #out == 0 and SHOW_TEST then
		return TEST_TRAITS
	end
	return out
end
function TraitHooks.UseTrait(key) end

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
	b.Name = key
	b.Text = ""
	b.AutoButtonColor = false
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.new(1, -LAYOUT.right, 0, LAYOUT.top + (index - 1) * LAYOUT.gap)
	b.Size = UDim2.fromOffset(d, d)
	b.BackgroundColor3 = DARK
	b.BackgroundTransparency = 0.5
	b.BorderSizePixel = 0
	b.Parent = stage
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
	local B = { key = key, t = t, col = col, button = b, stroke = st, scale = sc, icon = icon, shade = shade, secs = secs, readyAt = 0, token = 0 }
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
	TraitHooks.UseTrait(B.key)
	startCooldown(B, B.t.cooldown)
end

local function pressLook(B, on)
	TweenService:Create(B.scale, PRESS, { Scale = on and 0.95 or 1 }):Play()
	TweenService:Create(B.button, PRESS, { BackgroundTransparency = on and 0.46 or 0.5 }):Play()
end

local list = {}
local function build()
	for k, B in pairs(buttons) do
		B.token += 1
		B.button:Destroy()
		buttons[k] = nil
	end
	list = TraitHooks.GetTraits()
	for i, key in ipairs(list) do
		local B = makeButton(key, i)
		if B then
			B.button.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
					B.holdInput = input
					pressLook(B, true)
					use(B)
				end
			end)
			setReady(B, true)
		end
	end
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

local KEYS = { Enum.KeyCode.G, Enum.KeyCode.V }
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or UserInputService:GetFocusedTextBox() then
		return
	end
	for i, k in ipairs(KEYS) do
		if input.KeyCode == k and list[i] and buttons[list[i]] then
			use(buttons[list[i]])
		end
	end
end)

if SHOW_TEST and buttons.deep_breath and #TraitHooks.GetTraits() > 0 and player:GetAttribute("Trait1") == nil then
	startCooldown(buttons.deep_breath, 30, 12)
end
