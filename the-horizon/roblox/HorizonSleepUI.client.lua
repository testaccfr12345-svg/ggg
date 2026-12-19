local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")
local TextService = game:GetService("TextService")
local Lighting = game:GetService("Lighting")

local SHOW_TEST_BUTTONS = true

local CONFIG = {
	Cream = Color3.fromRGB(237, 232, 220),
	Dark = Color3.fromRGB(16, 21, 19),
	Key = Color3.fromRGB(37, 30, 24),
	Font = Enum.Font.PatrickHand,
	FontScale = 1.354,
	DoubleTap = 0.35,
	CloseTime = 2.2,
	BlackHold = 0.4,
	TextIn = 0.9,
	TextStagger = 0.18,
	WaitOut = 0.3,
	TextOut = 0.6,
	WakeSound = 107350614991623,
	WakeVolume = 0.7,
	TestNight = 2 + 40 / 60,
	TestMorning = 6,
	TestWait = 4,
	TestSkip = 5,
}

local SleepHooks = {}
function SleepHooks.GetUp() end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild("HorizonSleepUI")
if old then
	old:Destroy()
end

local function new(class, props, parent)
	local o = Instance.new(class)
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
	end
	for k, v in pairs(props) do
		o[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local BLACK = Color3.new(0, 0, 0)
local V2 = Vector2.new
local SINE, QUAD, OUT, INOUT = Enum.EasingStyle.Sine, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, Enum.EasingDirection.InOut

local gui = new("ScreenGui", { Name = "HorizonSleepUI", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 200, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false })
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.None
end)
gui.Parent = playerGui

local startEvent = new("BindableEvent", { Name = "StartSleep" }, gui)
local sleepersEvent = new("BindableEvent", { Name = "SetSleepers" }, gui)
local morningEvent = new("BindableEvent", { Name = "Morning" }, gui)

local wakeSound = new("Sound", { Name = "HorizonSleep_wake", SoundId = "rbxassetid://" .. CONFIG.WakeSound, Volume = CONFIG.WakeVolume }, SoundService)

local lids = new("Frame", { Name = "Eyelids", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 1 }, gui)
local lidTop = new("Frame", { Name = "Top", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BackgroundTransparency = 1, ZIndex = 3 }, lids)
local lidBottom = new("Frame", { Name = "Bottom", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BackgroundTransparency = 1, ZIndex = 3 }, lids)
local LID_SOFT = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.16, 0.03),
	NumberSequenceKeypoint.new(0.38, 0.28),
	NumberSequenceKeypoint.new(0.62, 0.7),
	NumberSequenceKeypoint.new(0.84, 0.95),
	NumberSequenceKeypoint.new(1, 1),
})
local function lidSegment(parent, isTop)
	local seg = new("Frame", { AnchorPoint = V2(0.5, 0.5), BackgroundColor3 = BLACK, BackgroundTransparency = 0, ZIndex = 3 }, parent)
	local edge = new("Frame", { Name = "SoftEdge", AnchorPoint = V2(0, isTop and 0 or 1), Position = UDim2.new(0, 0, isTop and 1 or 0, isTop and -1 or 1), BackgroundColor3 = BLACK, BackgroundTransparency = 0, ZIndex = 3 }, seg)
	new("UIGradient", { Rotation = isTop and 90 or 270, Transparency = LID_SOFT }, edge)
	return seg, edge
end
local lidSegs = {}
for i = 1, 17 do
	local ang = math.rad(-80 + (i - 1) * 160 / 16)
	local top, topEdge = lidSegment(lidTop, true)
	local bottom, bottomEdge = lidSegment(lidBottom, false)
	lidSegs[i] = { cx = math.sin(ang), cy = math.cos(ang), top = top, bottom = bottom, topEdge = topEdge, bottomEdge = bottomEdge }
end

local EYE_OPEN = {
	{ 0, 0 }, { 0.03, 0.003 }, { 0.1, 0.008 }, { 0.163, 0.025 }, { 0.23, 0.046 }, { 0.297, 0.077 }, { 0.363, 0.107 },
	{ 0.43, 0.136 }, { 0.497, 0.157 }, { 0.563, 0.175 }, { 0.63, 0.187 }, { 0.697, 0.196 }, { 0.763, 0.202 }, { 0.83, 0.206 },
	{ 0.897, 0.208 }, { 1.03, 0.211 }, { 1.097, 0.221 }, { 1.163, 0.237 }, { 1.23, 0.26 }, { 1.297, 0.284 }, { 1.363, 0.329 },
	{ 1.43, 0.39 }, { 1.497, 0.468 }, { 1.563, 0.56 }, { 1.63, 0.68 }, { 1.7, 0.8 },
}
local LIDS_END, WAKE_END = 1.7, 3.4
local function eyeOpen(t)
	if t <= 0 then
		return 0
	end
	for i = 2, #EYE_OPEN do
		local b = EYE_OPEN[i]
		if t <= b[1] then
			local a = EYE_OPEN[i - 1]
			return a[2] + (b[2] - a[2]) * (t - a[1]) / (b[1] - a[1])
		end
	end
	return EYE_OPEN[#EYE_OPEN][2]
end
local lidW, lidH, lidPanel = -1, -1, 1
local function lidLift(lift)
	local span = 1.8
	local w = math.max(1, lids.AbsoluteSize.X)
	local h = math.max(1, lids.AbsoluteSize.Y)
	if w ~= lidW or h ~= lidH then
		lidW, lidH = w, h
		local diag = math.sqrt(w * w + h * h)
		lidPanel = diag * 2
		local feather = math.max(30, h * 0.12)
		for _, sg in ipairs(lidSegs) do
			sg.top.Size = UDim2.fromOffset(diag * 4, lidPanel)
			sg.bottom.Size = UDim2.fromOffset(diag * 4, lidPanel)
			sg.topEdge.Size = UDim2.new(1, 0, 0, feather + 1)
			sg.bottomEdge.Size = UDim2.new(1, 0, 0, feather + 1)
		end
	end
	local half = lidPanel * 0.5
	local slope = 2 * h / w
	for _, sg in ipairs(lidSegs) do
		local x = sg.cx * span
		local ua = math.atan(lift * sg.cx / (span * sg.cy) * slope)
		local uy = 0.5 - lift * sg.cy
		local ly = 0.5 + lift * sg.cy
		sg.top.Rotation = math.deg(ua)
		sg.top.Position = UDim2.fromOffset((x + 1) * w * 0.5 + math.sin(ua) * half, uy * h - math.cos(ua) * half)
		sg.bottom.Rotation = -math.deg(ua)
		sg.bottom.Position = UDim2.fromOffset((x + 1) * w * 0.5 + math.sin(ua) * half, ly * h + math.cos(ua) * half)
	end
end
local function lidLayout(t)
	lidLift(eyeOpen(t))
end
local lightFx = {}
local function easeOut(x)
	return 1 - (1 - x) * (1 - x)
end
local function wakeLook(t)
	local blur, bright
	if t < WAKE_END / 2 then
		local e = easeOut(t / (WAKE_END / 2))
		blur, bright = 24 - 13 * e, 0.5 + 0.3 * e
	else
		local e = easeOut(math.clamp((t - WAKE_END / 2) / (WAKE_END / 2), 0, 1))
		blur, bright = 11 * (1 - e), 0.8 + 0.2 * e
	end
	lightFx.blur.Size = blur
	lightFx.cc.TintColor = Color3.new(bright, bright, bright)
end
local function clearFx()
	for _, f in pairs(lightFx) do
		f:Destroy()
	end
	table.clear(lightFx)
end

local dark = new("Frame", { Name = "Dark", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BackgroundTransparency = 1, ZIndex = 2 }, gui)
local stage = new("Frame", { Name = "Stage", AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(896, 414), BackgroundTransparency = 1, ZIndex = 3 }, gui)
local stageScale = new("UIScale", {}, stage)
local function fit()
	local s = gui.AbsoluteSize
	if s.X > 0 and s.Y > 0 then
		stageScale.Scale = math.min(s.X / 896, s.Y / 414)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

local function ts(px)
	return math.floor(px * CONFIG.FontScale + 0.5)
end
local function text(name, top, px, value)
	return new("TextLabel", { Name = name, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 0, ts(px)), Font = CONFIG.Font, TextSize = ts(px), TextColor3 = CONFIG.Cream, TextTransparency = 1, Text = value or "", ZIndex = 3 }, stage)
end
local timeL = text("Time", 120, 24)
local titleL = text("Title", 158, 58, "Sleeping")
local countL = text("Count", 244, 19)
local tapL = text("TapHint", 368, 17, "double tap to get up")

local keyHint = new("Frame", { Name = "KeyHint", Position = UDim2.fromOffset(0, 362), Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, ZIndex = 3 }, stage)
local upW = TextService:GetTextSize("get up", ts(17), CONFIG.Font, Vector2.new(1000, 100)).X
local keyRow = new("Frame", { Name = "Row", AnchorPoint = V2(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(26 + 8 + upW, 26), BackgroundTransparency = 1, ZIndex = 3 }, keyHint)
local keyBox = new("Frame", { Name = "Key", Size = UDim2.fromOffset(26, 26), BackgroundColor3 = CONFIG.Key, BackgroundTransparency = 1, ZIndex = 3 }, keyRow)
new("UICorner", { CornerRadius = UDim.new(0, 6) }, keyBox)
local keyStroke = new("UIStroke", { Color = CONFIG.Cream, Thickness = 1, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, keyBox)
local keyL = new("TextLabel", { Name = "Letter", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = CONFIG.Font, TextSize = ts(17), TextColor3 = CONFIG.Cream, TextTransparency = 1, Text = "E", ZIndex = 3 }, keyBox)
local upL = new("TextLabel", { Name = "GetUp", Position = UDim2.fromOffset(34, 0), Size = UDim2.fromOffset(upW, 26), BackgroundTransparency = 1, Font = CONFIG.Font, TextSize = ts(17), TextColor3 = CONFIG.Cream, TextTransparency = 1, Text = "get up", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, keyRow)

local tapCatch = new("TextButton", { Name = "TapCatch", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Active = true, ZIndex = 4 }, gui)

local G = {
	main = { { timeL, "TextTransparency", 0.45 }, { titleL, "TextTransparency", 0 } },
	wait = { { countL, "TextTransparency", 0.4 } },
	tap = { { tapL, "TextTransparency", 0.6 } },
	key = { { keyBox, "BackgroundTransparency", 0.25 }, { keyStroke, "Transparency", 0.865 }, { keyL, "TextTransparency", 0.25 }, { upL, "TextTransparency", 0.55 } },
}
local function fade(group, on, t, delay)
	for _, it in ipairs(group) do
		TweenService:Create(it[1], TweenInfo.new(t, SINE, on and INOUT or OUT, 0, false, delay or 0), { [it[2]] = on and it[3] or 1 }):Play()
	end
end
local function snap(group)
	for _, it in ipairs(group) do
		it[1][it[2]] = 1
	end
end

local S = { on = false, phase = "none", ready = false, asleep = 1, need = 1, lastTap = 0, seq = 0, hidden = {}, touch = false, hint = G.tap }

local function fmt(clock)
	local total = math.floor(clock * 60) % (24 * 60)
	local hour = math.floor(total / 60)
	local h12 = hour % 12
	if h12 == 0 then
		h12 = 12
	end
	return string.format("%d:%02d %s", h12, total % 60, hour < 12 and "AM" or "PM")
end
local function updateTime()
	local s = fmt(Lighting.ClockTime)
	if timeL.Text ~= s then
		timeL.Text = s
	end
end
Lighting:GetPropertyChangedSignal("ClockTime"):Connect(function()
	if S.on then
		updateTime()
	end
end)

local function hideHud(on)
	if on then
		table.clear(S.hidden)
		for _, g in ipairs(playerGui:GetChildren()) do
			if g:IsA("ScreenGui") and g ~= gui and g.Enabled and g.Name ~= "TouchGui" then
				g.Enabled = false
				table.insert(S.hidden, g)
			end
		end
		S.touchControls = GuiService.TouchControlsEnabled
		GuiService.TouchControlsEnabled = false
	else
		for _, g in ipairs(S.hidden) do
			if g.Parent then
				g.Enabled = true
			end
		end
		table.clear(S.hidden)
		if S.touchControls ~= nil then
			GuiService.TouchControlsEnabled = S.touchControls
			S.touchControls = nil
		end
	end
end

local getUp
local function blockInput(on)
	if not on then
		ContextActionService:UnbindAction("HorizonSleepBlock")
		return
	end
	ContextActionService:BindActionAtPriority("HorizonSleepBlock", function(_, state, input)
		if state == Enum.UserInputState.Begin and input.KeyCode == Enum.KeyCode.E then
			getUp()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.PlayerActions.CharacterForward, Enum.PlayerActions.CharacterBackward, Enum.PlayerActions.CharacterLeft, Enum.PlayerActions.CharacterRight, Enum.PlayerActions.CharacterJump, Enum.KeyCode.E)
end

local function left()
	return math.max(0, (S.need or 1) - (S.asleep or 0))
end

local function refresh()
	if not S.on or not S.ready or S.phase == "wake" then
		return
	end
	local n = left()
	if S.phase == "sleep" and n > 0 then
		countL.Text = n .. " more to sleep"
		if not S.waitShown then
			S.waitShown = true
			local d = S.firstShow and CONFIG.TextStagger * 2 or 0
			fade(G.wait, true, CONFIG.TextIn, d)
			fade(S.hint, true, CONFIG.TextIn, d + CONFIG.TextStagger)
		end
	else
		S.phase = "skip"
		if S.waitShown then
			S.waitShown = false
			fade(G.wait, false, CONFIG.WaitOut)
			fade(S.hint, false, CONFIG.WaitOut)
		end
	end
end

local function finish(my)
	if my ~= S.seq then
		return
	end
	clearFx()
	lids.Visible = false
	gui.Enabled = false
	S.on = false
	S.phase = "none"
	S.ready = false
end

local function wake()
	if not S.on or S.phase == "wake" then
		return
	end
	S.phase = "wake"
	S.seq += 1
	local my = S.seq
	S.waitShown = false
	tapCatch.Visible = false
	fade(G.main, false, CONFIG.TextOut)
	fade(G.wait, false, CONFIG.TextOut)
	fade(S.hint, false, CONFIG.TextOut)
	task.delay(CONFIG.TextOut + 0.1, function()
		if my ~= S.seq then
			return
		end
		blockInput(false)
		hideHud(false)
		clearFx()
		lightFx.blur = new("BlurEffect", { Name = "HorizonSleepBlur" }, Lighting)
		lightFx.cc = new("ColorCorrectionEffect", { Name = "HorizonSleepTint" }, Lighting)
		wakeLook(0)
		lidLayout(0)
		lids.Visible = true
		dark.BackgroundTransparency = 1
		if wakeSound.SoundId ~= "" then
			wakeSound.TimePosition = 0
			wakeSound:Play()
		end
		local t0 = os.clock()
		local step
		step = RunService.RenderStepped:Connect(function()
			local t = os.clock() - t0
			if my ~= S.seq then
				step:Disconnect()
				return
			end
			if t < LIDS_END then
				lidLayout(t)
			elseif lids.Visible then
				lids.Visible = false
			end
			wakeLook(math.min(t, WAKE_END))
			if t >= WAKE_END then
				step:Disconnect()
				finish(my)
			end
		end)
	end)
end

getUp = function()
	if not S.on or not S.ready or S.phase ~= "sleep" or left() <= 0 then
		return
	end
	SleepHooks.GetUp()
	wake()
end

local function startSleep()
	if S.on then
		return
	end
	S.on = true
	S.phase = "sleep"
	S.ready = false
	S.waitShown = false
	S.seq += 1
	local my = S.seq
	S.touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	S.hint = S.touch and G.tap or G.key
	tapL.Visible = S.touch
	keyHint.Visible = not S.touch
	for _, g in pairs(G) do
		snap(g)
	end
	clearFx()
	dark.BackgroundTransparency = 1
	tapCatch.Visible = true
	gui.Enabled = true
	fit()
	updateTime()
	blockInput(true)
	lightFx.blur = new("BlurEffect", { Name = "HorizonSleepBlur", Size = 0 }, Lighting)
	lightFx.cc = new("ColorCorrectionEffect", { Name = "HorizonSleepTint" }, Lighting)
	lidLift(1 / 0.8)
	lids.Visible = true
	local t0 = os.clock()
	local step
	step = RunService.RenderStepped:Connect(function()
		if my ~= S.seq then
			step:Disconnect()
			return
		end
		local u = math.min(1, (os.clock() - t0) / CONFIG.CloseTime)
		lidLift(eyeOpen((1 - u) * LIDS_END) / 0.8)
		local e = u * u * (3 - 2 * u)
		lightFx.blur.Size = 24 * e
		local b = 1 - 0.5 * e
		lightFx.cc.TintColor = Color3.new(b, b, b)
		if u >= 1 then
			step:Disconnect()
			dark.BackgroundTransparency = 0
			lids.Visible = false
			clearFx()
			hideHud(true)
			task.delay(CONFIG.BlackHold, function()
				if my ~= S.seq then
					return
				end
				S.ready = true
				S.firstShow = true
				updateTime()
				fade({ G.main[2] }, true, CONFIG.TextIn)
				fade({ G.main[1] }, true, CONFIG.TextIn, CONFIG.TextStagger)
				refresh()
				S.firstShow = false
			end)
		end
	end)
end

tapCatch.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local now = os.clock()
	if now - S.lastTap <= CONFIG.DoubleTap then
		S.lastTap = 0
		getUp()
	else
		S.lastTap = now
	end
end)

startEvent.Event:Connect(startSleep)
sleepersEvent.Event:Connect(function(asleep, need)
	S.asleep = tonumber(asleep) or 0
	S.need = tonumber(need) or 1
	refresh()
end)
morningEvent.Event:Connect(wake)

if SHOW_TEST_BUTTONS then
	local function runTest()
		if S.on then
			return
		end
		S.asleep, S.need = 1, 2
		startSleep()
		local my = S.seq
		task.delay(CONFIG.CloseTime, function()
			if my ~= S.seq then
				return
			end
			Lighting.ClockTime = CONFIG.TestNight
		end)
		task.delay(CONFIG.CloseTime + CONFIG.BlackHold + CONFIG.TestWait, function()
			if my ~= S.seq or S.phase ~= "sleep" then
				return
			end
			S.asleep = 2
			refresh()
			task.delay(CONFIG.WaitOut + 0.2, function()
				if my ~= S.seq then
					return
				end
				local tw = TweenService:Create(Lighting, TweenInfo.new(CONFIG.TestSkip, SINE, INOUT), { ClockTime = CONFIG.TestMorning })
				tw.Completed:Connect(function()
					if my == S.seq then
						wake()
					end
				end)
				tw:Play()
			end)
		end)
	end
	task.spawn(function()
		local menu = playerGui:WaitForChild("HorizonTestMenu", 10)
		local list = menu and menu:WaitForChild("TestList", 10)
		if not list then
			return
		end
		local b = new("TextButton", {
			Name = "Sleep",
			LayoutOrder = 21,
			Size = UDim2.fromOffset(90, 36),
			BackgroundColor3 = CONFIG.Dark,
			BackgroundTransparency = 0.4,
			AutoButtonColor = false,
			Font = CONFIG.Font,
			Text = "Sleep",
			TextSize = 22,
			TextColor3 = CONFIG.Cream,
		}, list)
		new("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
		b.Activated:Connect(runTest)
	end)
end
