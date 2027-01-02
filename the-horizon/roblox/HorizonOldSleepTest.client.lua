local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local CONFIG = {
	Accent = Color3.fromRGB(233, 185, 73),
	Text = Color3.fromRGB(237, 232, 220),
	DarkText = Color3.fromRGB(27, 26, 20),
	Dark = Color3.fromRGB(16, 21, 19),
	FontEnum = Enum.Font.PatrickHand,
	FontScale = 1.354,
	Blur = 24,
	Lift = 0.8,
	Wake = 1.6,
	ShortWake = 0.4,
	Skip = 5,
	Up = 2.5,
	TestNight = 2 + 40 / 60,
	TestMorning = 6,
	TestWait = 4,
	TextOut = 0.6,
	EyeWait = 1.2,
}
local FONT = Font.fromEnum(CONFIG.FontEnum)

local existing = playerGui:FindFirstChild("OldSleepUI")
if existing then
	existing:Destroy()
end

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

local function label(parent, props)
	local l = new("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = FONT,
		TextColor3 = CONFIG.Text,
		TextTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Text = "",
	}, parent)
	for key, value in pairs(props) do
		l[key] = value
	end
	l.TextSize = math.floor((props.TextSize or 18) * CONFIG.FontScale + 0.5)
	return l
end

local gui = new("ScreenGui", { Name = "OldSleepUI", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 60, Enabled = false })
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.None
end)
pcall(function()
	gui.ClipToDeviceSafeArea = false
end)
gui.Parent = playerGui
local eyelids = new("Frame", { Name = "Eyelids", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 2 }, gui)
local LID_SOFT = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.16, 0.03),
	NumberSequenceKeypoint.new(0.38, 0.28),
	NumberSequenceKeypoint.new(0.62, 0.7),
	NumberSequenceKeypoint.new(0.84, 0.95),
	NumberSequenceKeypoint.new(1, 1),
})
local lidSegs = {}
for i = 1, 17 do
	local ang = math.rad(-80 + (i - 1) * 160 / 16)
	local pair = { cx = math.sin(ang), cy = math.cos(ang) }
	for _, top in ipairs({ true, false }) do
		local seg = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 2 }, eyelids)
		local edge = new("Frame", {
			Name = "SoftEdge",
			AnchorPoint = Vector2.new(0, top and 0 or 1),
			Position = UDim2.new(0, 0, top and 1 or 0, top and -1 or 1),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
			ZIndex = 2,
		}, seg)
		new("UIGradient", { Rotation = top and 90 or 270, Transparency = LID_SOFT }, edge)
		pair[top and "top" or "bottom"] = seg
		pair[top and "topEdge" or "bottomEdge"] = edge
	end
	lidSegs[i] = pair
end
local dark = new("Frame", { Name = "Dark", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3 }, gui)
local stage = new("Frame", { Name = "Stage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(896, 414), BackgroundTransparency = 1, ZIndex = 4 }, gui)
local stageScale = new("UIScale", {}, stage)
local function fit()
	local s = gui.AbsoluteSize
	if s.X > 0 and s.Y > 0 then
		stageScale.Scale = math.min(s.X / 896, s.Y / 414)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
local isTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local title = label(stage, { Name = "Title", Position = UDim2.fromOffset(448, 196), Size = UDim2.fromOffset(700, 58), TextSize = 42, ZIndex = 4 })
local sub = label(stage, { Name = "Sub", Position = UDim2.fromOffset(448, 230), Size = UDim2.fromOffset(700, 24), TextSize = 17, ZIndex = 4 })
local getUp = new("TextButton", {
	Name = "GetUp",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromOffset(448, isTouch and 374 or 352),
	Size = UDim2.fromOffset(130, 36),
	BackgroundColor3 = CONFIG.Accent,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	AutoButtonColor = true,
	FontFace = FONT,
	TextColor3 = CONFIG.DarkText,
	TextTransparency = 1,
	TextSize = math.floor(22 * CONFIG.FontScale + 0.5),
	Text = "Get up",
	Visible = false,
	ZIndex = 4,
}, stage)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, getUp)
local hint = label(getUp, { Name = "Hint", Position = UDim2.new(0.5, 0, 1, 14), Size = UDim2.fromOffset(130, 20), TextSize = 15, ZIndex = 4, Text = isTouch and "" or "or press E" })

local blur = Lighting:FindFirstChild("OldSleepBlur") or new("BlurEffect", { Name = "OldSleepBlur", Size = 0, Enabled = false }, Lighting)
local tint = Lighting:FindFirstChild("OldSleepTint") or new("ColorCorrectionEffect", { Name = "OldSleepTint", Enabled = false }, Lighting)

local function smooth(u)
	return u * u * (3 - 2 * u)
end

local function formatTime(clockTime)
	local total = math.floor(clockTime * 60) % (24 * 60)
	local hour = math.floor(total / 60)
	local h12 = hour % 12
	if h12 == 0 then
		h12 = 12
	end
	return string.format("%d:%02d %s", h12, total % 60, hour < 12 and "AM" or "PM")
end

local EYE_OPEN = {
	{ 0, 0 }, { 0.03, 0.003 }, { 0.1, 0.008 }, { 0.163, 0.025 }, { 0.23, 0.046 }, { 0.297, 0.077 }, { 0.363, 0.107 },
	{ 0.43, 0.136 }, { 0.497, 0.157 }, { 0.563, 0.175 }, { 0.63, 0.187 }, { 0.697, 0.196 }, { 0.763, 0.202 }, { 0.83, 0.206 },
	{ 0.897, 0.208 }, { 1.03, 0.211 }, { 1.097, 0.221 }, { 1.163, 0.237 }, { 1.23, 0.26 }, { 1.297, 0.284 }, { 1.363, 0.329 },
	{ 1.43, 0.39 }, { 1.497, 0.468 }, { 1.563, 0.56 }, { 1.63, 0.68 }, { 1.7, 0.8 },
}
local OPEN, CLOSE = {}, {}
for i, k in ipairs(EYE_OPEN) do
	OPEN[i] = { k[1], k[2] / CONFIG.Lift }
	CLOSE[#EYE_OPEN + 1 - i] = { 1.7 - k[1], k[2] / CONFIG.Lift }
end
local QUICK = { { 0, 0 }, { 0.4, 1 } }

local me = {}

local function playLids(track, length)
	me.lids = track
	me.lidsAt = os.clock()
	me.lidsScale = length and length / track[#track][1] or 1
end

local function lidValue()
	local track = me.lids
	if not track then
		return me.lidOpen or 1
	end
	local t = (os.clock() - me.lidsAt) / me.lidsScale
	for i = 2, #track do
		if t < track[i][1] or i == #track then
			local a, b = track[i - 1], track[i]
			local u = math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1)
			return a[2] + (b[2] - a[2]) * (#track > 2 and u or smooth(u))
		end
	end
	return track[#track][2]
end

local lidW, lidH, lidPanel = -1, -1, 1
local function lidLayout(lift)
	local span = 1.8
	local w = math.max(1, eyelids.AbsoluteSize.X)
	local h = math.max(1, eyelids.AbsoluteSize.Y)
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

local function setLids(open)
	open = math.clamp(open, 0, 1)
	eyelids.Visible = open < 0.999
	if eyelids.Visible then
		lidLayout(open * CONFIG.Lift)
	end
	dark.BackgroundTransparency = math.clamp(open / 0.12, 0, 1)
	local shut = 1 - open
	blur.Size = CONFIG.Blur * shut
	blur.Enabled = shut > 0.01
	local bright = 1 - 0.5 * shut
	tint.TintColor = Color3.new(bright, bright, bright)
	tint.Enabled = shut > 0.01
end

local function blockInput(on)
	if not on then
		ContextActionService:UnbindAction("OldSleepBlock")
		return
	end
	ContextActionService:BindActionAtPriority("OldSleepBlock", function(_, state, input)
		if state == Enum.UserInputState.Begin and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.E) then
			me.wantLeave = true
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.PlayerActions.CharacterForward, Enum.PlayerActions.CharacterBackward, Enum.PlayerActions.CharacterLeft, Enum.PlayerActions.CharacterRight, Enum.PlayerActions.CharacterJump, Enum.KeyCode.E)
end

local fake = { phase = nil, asleep = 0, need = 1, skipAt = nil, seq = 0 }

local function setPhase(phase)
	fake.phase = phase
end

local function finish()
	blockInput(false)
	gui.Enabled = false
	for _, g in ipairs(me.guis or {}) do
		if g.Parent then
			g.Enabled = true
		end
	end
	me.guis = nil
	me.skipped = nil
	getUp.Visible = false
	blur.Enabled = false
	blur.Size = 0
	tint.Enabled = false
	me.lids = nil
	me.active = nil
	me.phase = nil
	if me.step then
		me.step:Disconnect()
		me.step = nil
	end
end

local function wakeUp(hold)
	if fake.phase ~= "lie" then
		return
	end
	fake.seq += 1
	local my = fake.seq
	fake.hold = hold
	setPhase("wake")
	task.delay(hold, function()
		if my ~= fake.seq then
			return
		end
		setPhase("up")
		task.delay(CONFIG.Up, function()
			if my ~= fake.seq then
				return
			end
			setPhase(nil)
		end)
	end)
end

local function leave()
	if fake.phase == "lie" and not fake.skipAt then
		wakeUp(CONFIG.ShortWake)
	end
end

getUp.Activated:Connect(leave)

local function frame(dt)
	local phase = fake.phase
	if not phase then
		finish()
		return
	end
	if me.wantLeave then
		me.wantLeave = false
		leave()
	end
	if phase ~= me.phase then
		local was = me.phase
		me.phase = phase
		if phase == "lie" then
			playLids(CLOSE, 2.6)
		elseif phase == "wake" then
			local hold = fake.hold or CONFIG.Wake
			playLids(hold >= CONFIG.Wake and OPEN or QUICK, hold)
		elseif phase == "up" and was ~= "wake" then
			playLids({ { 0, lidValue() }, { 0.4, 1 } })
		end
	end
	for _, g in ipairs(playerGui:GetChildren()) do
		if g:IsA("ScreenGui") and g ~= gui and g.Enabled then
			g.Enabled = false
			if not table.find(me.guis, g) then
				table.insert(me.guis, g)
			end
		end
	end
	local open = lidValue()
	setLids(open)
	local skipAt = fake.skipAt
	local closed = open < 0.05
	local need = fake.need
	local asleep = fake.asleep
	if skipAt then
		me.skipped = true
	end
	local showText = closed and phase == "lie" and not fake.hideText
	if me.skipped then
		title.Text = formatTime(Lighting.ClockTime)
		sub.Text = "Sleeping..."
	elseif showText then
		title.Text = "Sleeping " .. asleep .. " / " .. need
		sub.Text = need > 1 and "Everyone has to sleep to skip the night" or "Sweet dreams..."
	end
	local fade = math.min(1, dt * 5)
	title.TextTransparency += ((showText and 0 or 1) - title.TextTransparency) * fade
	sub.TextTransparency += ((showText and 0.3 or 1) - sub.TextTransparency) * fade
	local showButton = showText and not skipAt and need > 1
	getUp.Visible = getUp.BackgroundTransparency < 0.99 or showButton
	getUp.BackgroundTransparency += ((showButton and 0 or 1) - getUp.BackgroundTransparency) * fade
	getUp.TextTransparency = getUp.BackgroundTransparency
	hint.TextTransparency = 0.4 + 0.6 * getUp.BackgroundTransparency
end

local function runTest()
	if me.active then
		return
	end
	me.active = true
	me.guis = {}
	me.lids = nil
	me.phase = nil
	me.skipped = nil
	title.TextTransparency = 1
	sub.TextTransparency = 1
	getUp.BackgroundTransparency = 1
	gui.Enabled = true
	fit()
	blockInput(true)
	fake.seq += 1
	local my = fake.seq
	fake.asleep, fake.need, fake.skipAt, fake.hold, fake.hideText = 1, 2, nil, nil, nil
	setPhase("lie")
	me.step = RunService.RenderStepped:Connect(frame)
	task.delay(2.6, function()
		if my ~= fake.seq then
			return
		end
		Lighting.ClockTime = CONFIG.TestNight
	end)
	task.delay(2.6 + CONFIG.TestWait, function()
		if my ~= fake.seq or fake.phase ~= "lie" then
			return
		end
		fake.asleep = 2
		task.wait(0.5)
		if my ~= fake.seq or fake.phase ~= "lie" then
			return
		end
		fake.skipAt = os.clock()
		local from = Lighting.ClockTime
		local span = (CONFIG.TestMorning - from) % 24
		local started = os.clock()
		while true do
			local k = math.min(1, (os.clock() - started) / CONFIG.Skip)
			Lighting.ClockTime = (from + span * k * k * (3 - 2 * k)) % 24
			if k >= 1 then
				break
			end
			RunService.Heartbeat:Wait()
		end
		if my ~= fake.seq then
			return
		end
		fake.hideText = true
		task.wait(CONFIG.TextOut + CONFIG.EyeWait)
		fake.skipAt = nil
		if my ~= fake.seq then
			return
		end
		wakeUp(CONFIG.Wake)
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
		BorderSizePixel = 0,
		AutoButtonColor = false,
		FontFace = FONT,
		Text = "Sleep",
		TextSize = 22,
		TextColor3 = CONFIG.Text,
	}, list)
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
	b.Activated:Connect(runTest)
end)
