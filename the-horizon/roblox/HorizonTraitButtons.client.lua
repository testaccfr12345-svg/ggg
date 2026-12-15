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
local LAYOUT = { right = 34, top = 96, gap = 54, d = 46 }
local SHOW_TEST = true
local TEST_TRAITS = { "primal_cry", "deep_breath" }

local TraitHooks = {}
function TraitHooks.GetTraits()
	return SHOW_TEST and TEST_TRAITS or {}
end
function TraitHooks.UseTrait(key) end

local player = Players.LocalPlayer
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
	st.Thickness = 2
	st.Transparency = 0
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	pcall(function()
		st.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	end)
	st.Parent = b
	local sc = Instance.new("UIScale")
	sc.Parent = b
	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromOffset(26, 26)
	icon.BackgroundTransparency = 1
	icon.Image = t.icon
	icon.ImageColor3 = col
	icon.ScaleType = Enum.ScaleType.Fit
	icon.ZIndex = 2
	icon.Parent = b
	local shade = Instance.new("Frame")
	shade.Name = "Cooldown"
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.new(0, 0, 0)
	shade.BackgroundTransparency = 0.45
	shade.BorderSizePixel = 0
	shade.ZIndex = 3
	shade.Visible = false
	shade.Parent = b
	local sc2 = Instance.new("UICorner")
	sc2.CornerRadius = UDim.new(0.5, 0)
	sc2.Parent = shade
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 1),
		NumberSequenceKeypoint.new(0.501, 0),
		NumberSequenceKeypoint.new(1, 0),
	})
	grad.Parent = shade
	local secs = Instance.new("TextLabel")
	secs.Name = "Seconds"
	secs.BackgroundTransparency = 1
	secs.Size = UDim2.fromScale(1, 1)
	secs.Font = FONT
	secs.TextSize = 22
	secs.TextColor3 = CREAM
	secs.Text = ""
	secs.ZIndex = 4
	secs.Parent = b
	local name = Instance.new("TextLabel")
	name.Name = "TraitName"
	name.BackgroundTransparency = 1
	name.AnchorPoint = Vector2.new(1, 0.5)
	name.Position = UDim2.new(0, -8, 0.5, 0)
	name.Size = UDim2.fromOffset(160, 24)
	name.Font = FONT
	name.TextSize = 19
	name.TextColor3 = CREAM
	name.TextXAlignment = Enum.TextXAlignment.Right
	name.Text = t.name
	name.Parent = b
	pcall(function()
		local sh = Instance.new("UIShadow")
		sh.Parent = name
	end)
	local B = { key = key, t = t, col = col, button = b, stroke = st, scale = sc, icon = icon, shade = shade, grad = grad, secs = secs, readyAt = 0, token = 0 }
	buttons[key] = B
	return B
end

local function setReady(B, ready)
	TweenService:Create(B.stroke, FADE, { Color = ready and B.col or CREAM, Transparency = ready and 0 or 0.75, Thickness = ready and 2 or 1 }):Play()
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
	B.grad.Offset = Vector2.new(0, 0.5 - left / total)
	local tw = TweenService:Create(B.grad, TweenInfo.new(left, Enum.EasingStyle.Linear), { Offset = Vector2.new(0, 0.5) })
	tw:Play()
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
	TweenService:Create(B.scale, PRESS, { Scale = 0.92 }):Play()
	task.delay(0.1, function()
		TweenService:Create(B.scale, PRESS, { Scale = 1 }):Play()
	end)
	TraitHooks.UseTrait(B.key)
	startCooldown(B, B.t.cooldown)
end

local list = TraitHooks.GetTraits()
for i, key in ipairs(list) do
	local B = makeButton(key, i)
	if B then
		B.button.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				use(B)
			end
		end)
		setReady(B, true)
	end
end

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

if SHOW_TEST and buttons.deep_breath then
	startCooldown(buttons.deep_breath, 30, 12)
end
