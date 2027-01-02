local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local SHOW_TEST_BUTTONS = false

local WAIT_TIME = 600

local CONFIG = {
	Cream = Color3.fromRGB(237, 232, 220),
	Yellow = Color3.fromRGB(233, 185, 73),
	Red = Color3.fromRGB(224, 122, 110),
	Teal = Color3.fromRGB(78, 140, 134),
	Dark = Color3.fromRGB(16, 21, 19),
	FontEnum = Enum.Font.PatrickHand,
	FontScale = 1.354,
	DesignWidth = 896,
	DesignHeight = 414,
	CX = 448,
	CY = 207,
	RingRadius = 46,
	RingThickness = 8.5,
	RingTransparency = 0.22,
	DiscRadius = 34,
	DiscTransparency = 0.55,
	StartSpeed = 150,
	SpeedStep = 42,
	StartZone = 50,
	ZoneStep = 6,
	MinZone = 24,
	ZoneSegment = 1.5,
	StartProgress = 0.25,
	Drain = 0.07,
	HitGain = 0.25,
	PerfectGain = 0.4,
	PerfectChance = 0.1,
	PerfectWidth = 7,
	PerfectLeeway = 1,
	PerfectMaxHits = 3,
	MissLoss = 0.25,
	BarWidth = 240,
	BarHeight = 8,
	BarTop = 65,
	RippleEvery = 1.4,
	RippleTime = 4,
	RippleRadius = 54,
	HoldTime = 2,
	TestName = "Raw Fish",
	TestIcon = "rbxassetid://0",
}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local FONT = Font.fromEnum(CONFIG.FontEnum)

local oldTest = playerGui:FindFirstChild("HorizonFishingTest")
if oldTest then
	oldTest:Destroy()
end
local testButton = nil
if SHOW_TEST_BUTTONS then
	local testGui = Instance.new("ScreenGui")
	testGui.Name = "HorizonFishingTest"
	testGui.ResetOnSpawn = false
	testGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	testGui.DisplayOrder = 60
	testGui.Parent = playerGui
	testButton = Instance.new("TextButton")
	testButton.Name = "Cast"
	testButton.AnchorPoint = Vector2.new(0, 0.5)
	testButton.Position = UDim2.new(0, 16, 0.5, 0)
	testButton.Size = UDim2.fromOffset(90, 36)
	testButton.BackgroundColor3 = CONFIG.Dark
	testButton.BackgroundTransparency = 0.4
	testButton.AutoButtonColor = false
	testButton.FontFace = FONT
	testButton.TextSize = 22
	testButton.TextColor3 = CONFIG.Cream
	testButton.Text = "Cast"
	testButton.Parent = testGui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = testButton
end

local FishingUI = {}

local function main()
	FishingUI.OnResult = nil

	local catchName = CONFIG.TestName
	local catchIcon = CONFIG.TestIcon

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

	local function ts(size)
		return math.floor(size * CONFIG.FontScale + 0.5)
	end

	local function P(x, y)
		return UDim2.fromScale(x / CONFIG.DesignWidth, y / CONFIG.DesignHeight)
	end

	local function ringSize(radius, thickness)
		local d = math.max(0, radius * 2 - thickness)
		return P(d, d)
	end

	local function point(angle, radius)
		local a = math.rad(angle)
		return CONFIG.CX + radius * math.sin(a), CONFIG.CY - radius * math.cos(a)
	end

	local LINEAR = Enum.EasingStyle.Linear
	local QUAD = Enum.EasingStyle.Quad
	local CUBIC = Enum.EasingStyle.Cubic
	local SINE = Enum.EasingStyle.Sine
	local OUT = Enum.EasingDirection.Out
	local INOUT = Enum.EasingDirection.InOut

	local GuiService = game:GetService("GuiService")
	local TweenService = game:GetService("TweenService")

	local NOTIFY_HOLD = 3.4

	local notifyGui = playerGui:FindFirstChild("HorizonFishingNotification")
	if notifyGui then
		notifyGui:Destroy()
	end
	notifyGui = new("ScreenGui", {
		Name = "HorizonFishingNotification",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 50,
	}, playerGui)
	pcall(function()
		notifyGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end)
	pcall(function()
		notifyGui.ClipToDeviceSafeArea = false
	end)

	local notifyCanvas = new("Frame", {
		Name = "Canvas",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(1280, 720),
		BackgroundTransparency = 1,
	}, notifyGui)
	local notifyScale = new("UIScale", {}, notifyCanvas)

	local function notifyLayout()
		local vp = notifyGui.AbsoluteSize
		if vp.X < 10 or vp.Y < 10 then
			local cam = workspace.CurrentCamera
			vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		end
		local sc = math.max(math.min(vp.Y / 720, vp.X / 1280), 0.2)
		local top = math.max(0, math.min(GuiService:GetGuiInset().Y + 6 - 84 * sc, vp.Y - 690 * sc))
		notifyCanvas.Position = UDim2.fromOffset(vp.X / 2, top + 360 * sc)
		notifyCanvas.Size = UDim2.fromOffset(vp.X / sc, 720)
		notifyScale.Scale = sc
	end
	notifyGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(notifyLayout)
	notifyLayout()

	local notifyLabel = new("TextLabel", {
		Name = "Notification",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 18),
		Size = UDim2.fromOffset(0, 37.4),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = Enum.Font.PatrickHand,
		TextSize = 45,
		TextColor3 = Color3.new(1, 1, 1),
		TextTransparency = 1,
		Text = "",
		Visible = false,
		ZIndex = 20,
	}, notifyCanvas)
	local notifyStroke = new("UIStroke", {
		Color = Color3.new(0, 0, 0),
		Thickness = 1.5,
		Transparency = 1,
	}, notifyLabel)

	local notifyAlpha = new("NumberValue", {})
	notifyAlpha.Changed:Connect(function(a)
		notifyLabel.TextTransparency = 1 - a
		notifyStroke.Transparency = 1 - 0.6 * a
	end)

	local NOTIFY_REST = UDim2.new(0.5, 0, 0, 18)
	local function notifyAt(dy)
		return UDim2.new(0.5, 0, 0, 18 + dy)
	end

	local notifyCurrent, notifyUntil, notifySeq = nil, 0, 0
	local notifyTweens = {}
	local function stopNotifyTweens()
		for _, tw in ipairs(notifyTweens) do
			tw:Cancel()
		end
		notifyTweens = {}
	end
	local function notifyPlay(obj, info, goal)
		local tw = TweenService:Create(obj, info, goal)
		table.insert(notifyTweens, tw)
		tw:Play()
		return tw
	end

	local function hideNotification()
		notifySeq += 1
		stopNotifyTweens()
		notifyCurrent = nil
		notifyAlpha.Value = 0
		notifyLabel.Visible = false
	end

	local function notify(text)
		text = tostring(text)
		local deathGui = playerGui:FindFirstChild("HorizonDeath")
		local shared = deathGui and deathGui:FindFirstChild("Notify")
		if shared and shared:IsA("BindableEvent") then
			shared:Fire(text, "x")
			return
		end
		if notifyCurrent == text and os.clock() < notifyUntil then
			return
		end
		notifySeq += 1
		local my = notifySeq
		notifyCurrent, notifyUntil = text, os.clock() + NOTIFY_HOLD + 0.2
		stopNotifyTweens()
		notifyLabel.Text = text
		notifyLabel.Visible = true
		notifyLabel.Position = notifyAt(-28)
		notifyAlpha.Value = 0
		local inInfo = TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		notifyPlay(notifyAlpha, inInfo, { Value = 1 })
		notifyPlay(notifyLabel, inInfo, { Position = NOTIFY_REST })
		task.delay(NOTIFY_HOLD, function()
			if my ~= notifySeq then
				return
			end
			local outInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			notifyPlay(notifyAlpha, outInfo, { Value = 0 })
			notifyPlay(notifyLabel, outInfo, { Position = notifyAt(-14) }).Completed:Connect(function(state)
				if state == Enum.PlaybackState.Completed and my == notifySeq then
					notifyLabel.Visible = false
				end
			end)
		end)
	end

	local old = playerGui:FindFirstChild("HorizonFishing")
	if old then
		old:Destroy()
	end
	local oldToast = playerGui:FindFirstChild("HorizonFishingToast")
	if oldToast then
		oldToast:Destroy()
	end

	local gui = new("ScreenGui", {
		Name = "HorizonFishing",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 13,
		Enabled = false,
	}, playerGui)
	local root = new("Frame", {
		Name = "Root",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(CONFIG.DesignWidth, CONFIG.DesignHeight),
		BackgroundTransparency = 1,
	}, gui)
	local rootScale = new("UIScale", {}, root)

	local function updateScale()
		local size = gui.AbsoluteSize
		if size.X < 1 or size.Y < 1 then
			return
		end
		rootScale.Scale = math.min(size.X / CONFIG.DesignWidth, size.Y / CONFIG.DesignHeight)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)
	updateScale()

	local function circle(radius, thickness, color, transparency, zIndex)
		local frame = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = P(CONFIG.CX, CONFIG.CY),
			Size = ringSize(radius, thickness),
			BackgroundTransparency = 1,
			ZIndex = zIndex,
		}, root)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, frame)
		local stroke = new("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Thickness = thickness,
			Color = color,
			Transparency = transparency,
		}, frame)
		return frame, stroke
	end

	local function shadowFor(label)
		return new("UIShadow", {
			Mode = Enum.ApplyShadowMode.Text,
			Color = Color3.new(0, 0, 0),
			Offset = UDim2.fromOffset(0, 1),
			BlurRadius = UDim.new(0, 3),
			Transparency = 1,
		}, label)
	end

	local function label(text, size, color, x, y, zIndex)
		local l = new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = P(x, y),
			Size = UDim2.fromOffset(300, ts(size)),
			BackgroundTransparency = 1,
			FontFace = FONT,
			TextSize = ts(size),
			TextColor3 = color,
			TextTransparency = 1,
			Text = text,
			ZIndex = zIndex,
		}, root)
		return l, new("UIScale", {}, l), shadowFor(l)
	end

	local disc = new("Frame", {
		Name = "Disc",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = P(CONFIG.CX, CONFIG.CY),
		Size = P(CONFIG.DiscRadius * 2, CONFIG.DiscRadius * 2),
		BackgroundColor3 = CONFIG.Dark,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, root)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, disc)
	local _, ringStroke = circle(CONFIG.RingRadius, CONFIG.RingThickness, CONFIG.Dark, 1, 2)
	local _, redStroke = circle(CONFIG.RingRadius, CONFIG.RingThickness, CONFIG.Red, 1, 3)

	local spinner = new("Frame", {
		Name = "Spinner",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = P(CONFIG.CX, CONFIG.CY),
		Size = P(106, 106),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, root)
	local needle = new("Frame", {
		Name = "Needle",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5 - 43 / 106, 0),
		Size = UDim2.fromScale(3 / 106, 20 / 106),
		BackgroundColor3 = CONFIG.Cream,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, spinner)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, needle)

	local qLabel, qScale, qShadow = label("?", 34, CONFIG.Cream, CONFIG.CX, CONFIG.CY, 7)
	local bangLabel, bangScale, bangShadow = label("!", 42, CONFIG.Yellow, CONFIG.CX, CONFIG.CY - 1, 9)
	local NAME_Y = CONFIG.CY + CONFIG.BarTop + 3.5
	local nameLabel, _, nameShadow = label("", 20, CONFIG.Yellow, CONFIG.CX, NAME_Y, 7)

	local icon = new("ImageLabel", {
		Name = "Catch",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = P(CONFIG.CX, CONFIG.CY + 0.5),
		Size = P(40, 23),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		ImageTransparency = 1,
		ZIndex = 7,
	}, root)
	local iconScale = new("UIScale", {}, icon)

	local BAR_X = CONFIG.CX - CONFIG.BarWidth / 2
	local BAR_Y = CONFIG.CY + CONFIG.BarTop
	local bar = new("Frame", {
		Name = "Bar",
		Position = P(BAR_X, BAR_Y),
		Size = P(CONFIG.BarWidth, CONFIG.BarHeight),
		BackgroundColor3 = CONFIG.Dark,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 7,
	}, root)
	local FILL_MAX = (CONFIG.BarWidth - 2) / CONFIG.BarWidth
	local barFill = new("Frame", {
		Name = "Fill",
		Position = UDim2.fromScale(1 / CONFIG.BarWidth, 1 / CONFIG.BarHeight),
		Size = UDim2.fromScale(0, (CONFIG.BarHeight - 2) / CONFIG.BarHeight),
		BackgroundColor3 = CONFIG.Teal,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 8,
	}, bar)

	local function fillSize(progress)
		return UDim2.fromScale(FILL_MAX * math.clamp(progress, 0, 1), (CONFIG.BarHeight - 2) / CONFIG.BarHeight)
	end

	local session = 0
	local phase = "idle"
	local tweens = {}
	local transient = {}
	local waitRings = {}
	local zoneSegs = {}
	local zoneTweens = {}
	local spinTween = nil
	local fillTweens = {}
	local S = {}

	local function later(delay, fn)
		local token = session
		task.delay(delay, function()
			if token == session then
				fn()
			end
		end)
	end

	local function tween(object, duration, props, style, direction, delay, repeatCount)
		local info = TweenInfo.new(duration, style or LINEAR, direction or OUT, repeatCount or 0)
		if delay and delay > 0 then
			local handle = { Live = nil, Dead = false }
			function handle:Cancel()
				self.Dead = true
				if self.Live then
					self.Live:Cancel()
				end
			end
			table.insert(tweens, handle)
			later(delay, function()
				if not handle.Dead then
					handle.Live = TweenService:Create(object, info, props)
					handle.Live:Play()
				end
			end)
			return handle
		end
		local t = TweenService:Create(object, info, props)
		table.insert(tweens, t)
		t:Play()
		return t
	end

	local function addTransient(object, life)
		table.insert(transient, object)
		local token = session
		task.delay(life, function()
			if token == session then
				object:Destroy()
			end
		end)
	end

	local function ripple(color, r0, r1, duration, width, opacity, isWait)
		local frame, stroke = circle(r0, width, color, 1, 10)
		tween(frame, duration, { Size = ringSize(r1, width * 0.4) }, QUAD, OUT)
		tween(stroke, duration, { Thickness = width * 0.4 })
		local peak = 1 - opacity * 0.85
		local fadeIn = tween(stroke, duration * 0.15, { Transparency = peak })
		local fadeOut = tween(stroke, duration * 0.85, { Transparency = 1 }, LINEAR, OUT, duration * 0.15)
		if isWait then
			table.insert(waitRings, { Stroke = stroke, Tweens = { fadeIn, fadeOut } })
		end
		addTransient(frame, duration + 0.05)
	end

	local function shock(color, r1, duration, w0)
		local frame, stroke = circle(CONFIG.RingRadius, w0 + 0.5, color, 0.1, 10)
		tween(frame, duration, { Size = ringSize(r1, 0.5) }, CUBIC, OUT)
		tween(stroke, duration, { Thickness = 0.5 }, CUBIC, OUT)
		tween(stroke, duration, { Transparency = 1 })
		addTransient(frame, duration + 0.05)
	end

	local perfectSegs = {}

	local function clearZone()
		for _, t in ipairs(zoneTweens) do
			t:Cancel()
		end
		table.clear(zoneTweens)
		for _, pool in ipairs({ zoneSegs, perfectSegs }) do
			for _, seg in ipairs(pool) do
				seg.BackgroundTransparency = 1
				seg.Visible = false
			end
		end
		S.PerfectActive = false
	end

	local function drawSegments(pool, color, zIndex, a0, size, zoneCenter, zoneHalf, delay)
		local count = math.max(1, math.ceil(size / CONFIG.ZoneSegment))
		local step = size / count
		local width = (CONFIG.RingRadius + CONFIG.RingThickness / 2) * math.rad(step) + 0.6
		for i = 1, count do
			local seg = pool[i]
			if not seg then
				seg = new("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundColor3 = color,
					BorderSizePixel = 0,
					ZIndex = zIndex,
				}, root)
				pool[i] = seg
			end
			local angle = a0 + (i - 0.5) * step
			local x, y = point(angle, CONFIG.RingRadius)
			seg.Position = P(x, y)
			seg.Size = P(width, CONFIG.RingThickness)
			seg.Rotation = angle
			seg.BackgroundTransparency = 1
			seg.Visible = true
			local f = math.clamp(math.abs(angle - zoneCenter) / zoneHalf, 0, 1)
			local reveal = 0.24 * (1 - (1 - f) ^ (1 / 3))
			local t = TweenService:Create(seg, TweenInfo.new(0.04, LINEAR, OUT, 0, false, delay + reveal), { BackgroundTransparency = 0 })
			table.insert(zoneTweens, t)
			t:Play()
		end
		for i = count + 1, #pool do
			pool[i].Visible = false
		end
	end

	local function currentAngle()
		return spinner.Rotation % 360
	end

	local function newZone(delay)
		clearZone()
		local size = S.ZoneSize
		local start = (currentAngle() + 130 + math.random() * 150) % 360
		S.ZoneStart = start
		local half = size / 2
		drawSegments(zoneSegs, CONFIG.Yellow, 4, start, size, start + half, half, delay)
		if not S.PerfectUsed and S.Hits < CONFIG.PerfectMaxHits and math.random() < CONFIG.PerfectChance then
			S.PerfectUsed = true
			S.PerfectActive = true
			local pw = CONFIG.PerfectWidth
			drawSegments(perfectSegs, Color3.new(1, 1, 1), 5, start + half - pw / 2, pw, start + half, half, delay)
		end
	end

	local function startSpin()
		if spinTween then
			spinTween:Cancel()
		end
		local from = currentAngle()
		spinner.Rotation = from
		spinTween = TweenService:Create(spinner, TweenInfo.new(360 / S.Speed, LINEAR, OUT, -1), { Rotation = from + 360 })
		spinTween:Play()
	end

	local function stopSpin()
		if spinTween then
			spinTween:Cancel()
			spinTween = nil
		end
	end

	local function progressNow()
		if S.Draining then
			return math.max(0, S.P0 - CONFIG.Drain * (os.clock() - S.T0))
		end
		return S.P0
	end

	local function stopFill()
		for _, t in ipairs(fillTweens) do
			t:Cancel()
		end
		table.clear(fillTweens)
	end

	local lose

	local function scheduleDrain()
		S.DrainToken += 1
		local token = S.DrainToken
		local left = S.P0 / CONFIG.Drain
		later(left + 0.02, function()
			if token == S.DrainToken and phase == "play" and S.On and not S.Busy and progressNow() <= 0 then
				lose()
			end
		end)
	end

	local function drainFrom(progress, delay)
		table.insert(fillTweens, tween(barFill, math.max(0.01, progress / CONFIG.Drain), { Size = fillSize(0) }, LINEAR, OUT, delay or 0))
	end

	local function setProgress(value)
		S.P0 = math.clamp(value, 0, 1)
		S.T0 = os.clock()
		stopFill()
		if S.P0 >= 1 or S.P0 <= 0 or not S.Draining then
			local t = TweenService:Create(barFill, TweenInfo.new(0.2, CUBIC, OUT), { Size = fillSize(S.P0) })
			table.insert(fillTweens, t)
			t:Play()
			return
		end
		local target = math.max(0, S.P0 - CONFIG.Drain * 0.2)
		local t = TweenService:Create(barFill, TweenInfo.new(0.2, CUBIC, OUT), { Size = fillSize(target) })
		table.insert(fillTweens, t)
		t:Play()
		drainFrom(target, 0.2)
		scheduleDrain()
	end

	local function fireResult(caught)
		local callback = FishingUI.OnResult
		if type(callback) == "function" then
			task.spawn(callback, caught)
		end
	end

	local function resetVisuals()
		for _, t in ipairs(tweens) do
			t:Cancel()
		end
		table.clear(tweens)
		stopSpin()
		stopFill()
		clearZone()
		for _, object in ipairs(transient) do
			object:Destroy()
		end
		table.clear(transient)
		table.clear(waitRings)
		ringStroke.Transparency = 1
		redStroke.Transparency = 1
		disc.BackgroundTransparency = 1
		needle.BackgroundTransparency = 1
		spinner.Rotation = math.random() * 360
		for _, l in ipairs({ qLabel, bangLabel, nameLabel }) do
			l.TextTransparency = 1
		end
		for _, sh in ipairs({ qShadow, bangShadow, nameShadow }) do
			sh.Transparency = 1
		end
		qScale.Scale = 1
		bangScale.Scale = 1
		icon.ImageTransparency = 1
		iconScale.Scale = 0.85
		nameLabel.Position = P(CONFIG.CX, NAME_Y - 6)
		bar.BackgroundTransparency = 1
		bar.Position = P(BAR_X, BAR_Y + 6)
		barFill.BackgroundTransparency = 1
		barFill.Size = fillSize(CONFIG.StartProgress)
	end

	local function resetState()
		S.On = false
		S.Busy = false
		S.Draining = false
		S.Speed = CONFIG.StartSpeed
		S.ZoneSize = CONFIG.StartZone
		S.ZoneStart = 0
		S.Hits = 0
		S.PerfectUsed = false
		S.PerfectActive = false
		S.P0 = CONFIG.StartProgress
		S.T0 = os.clock()
		S.DrainToken = S.DrainToken or 0
	end
	resetState()

	local function finishSession()
		session += 1
		phase = "idle"
		resetVisuals()
		resetState()
		gui.Enabled = false
	end

	local function fadeAllOut(afterFn)
		local fade = 0.35
		for _, t in ipairs(zoneTweens) do
			t:Cancel()
		end
		for _, pool in ipairs({ zoneSegs, perfectSegs }) do
			for _, seg in ipairs(pool) do
				if seg.Visible then
					tween(seg, fade, { BackgroundTransparency = 1 })
				end
			end
		end
		tween(ringStroke, fade, { Transparency = 1 })
		tween(redStroke, fade, { Transparency = 1 })
		tween(disc, fade, { BackgroundTransparency = 1 })
		tween(needle, fade, { BackgroundTransparency = 1 })
		for _, l in ipairs({ qLabel, bangLabel, nameLabel }) do
			tween(l, fade, { TextTransparency = 1 })
		end
		for _, sh in ipairs({ qShadow, bangShadow, nameShadow }) do
			tween(sh, fade, { Transparency = 1 })
		end
		tween(icon, fade, { ImageTransparency = 1 })
		tween(bar, fade, { BackgroundTransparency = 1 })
		stopFill()
		tween(barFill, fade, { BackgroundTransparency = 1 })
		later(fade, function()
			finishSession()
			if afterFn then
				afterFn()
			end
		end)
	end

	local function win()
		phase = "result"
		S.On = false
		S.Busy = true
		S.Draining = false
		S.DrainToken += 1
		shock(CONFIG.Yellow, 110, 0.52, 8)
		clearZone()
		stopSpin()
		tween(qLabel, 0.15, { TextTransparency = 1 })
		tween(qShadow, 0.15, { Transparency = 1 })
		tween(needle, 0.15, { BackgroundTransparency = 1 })
		icon.Image = catchIcon
		nameLabel.Text = catchName
		tween(icon, 0.24, { ImageTransparency = 0 }, CUBIC, OUT, 0.12)
		tween(iconScale, 0.24, { Scale = 1 }, CUBIC, OUT, 0.12)
		tween(bar, 0.24, { BackgroundTransparency = 1 }, LINEAR, OUT, 0.12)
		stopFill()
		tween(barFill, 0.24, { BackgroundTransparency = 1 }, LINEAR, OUT, 0.12)
		tween(nameLabel, 0.24, { TextTransparency = 0, Position = P(CONFIG.CX, NAME_Y) }, CUBIC, OUT, 0.12)
		tween(nameShadow, 0.24, { Transparency = 0.2 }, CUBIC, OUT, 0.12)
		fireResult(true)
		later(0.36 + CONFIG.HoldTime, function()
			fadeAllOut()
		end)
	end

	lose = function()
		if phase ~= "play" then
			return
		end
		phase = "result"
		S.On = false
		S.Busy = true
		S.Draining = false
		S.DrainToken += 1
		stopSpin()
		fireResult(false)
		fadeAllOut(function()
			notify("The fish got away")
		end)
	end

	local function hit(perfect)
		shock(CONFIG.Yellow, 74, 0.38, 6)
		if perfect then
			shock(Color3.new(1, 1, 1), 84, 0.46, 4)
		end
		clearZone()
		S.Hits += 1
		setProgress(progressNow() + (perfect and CONFIG.PerfectGain or CONFIG.HitGain))
		if S.P0 >= 1 then
			S.Busy = true
			S.On = false
			S.Draining = false
			S.DrainToken += 1
			stopSpin()
			later(0.22, win)
			return
		end
		S.Speed += CONFIG.SpeedStep
		startSpin()
		S.ZoneSize = math.max(CONFIG.MinZone, S.ZoneSize - CONFIG.ZoneStep)
		newZone(0.09)
	end

	local function miss()
		redStroke.Transparency = 0.3
		tween(redStroke, 0.32, { Transparency = 1 })
		setProgress(progressNow() - CONFIG.MissLoss)
		if S.P0 <= 0 then
			S.Busy = true
			S.On = false
			S.Draining = false
			S.DrainToken += 1
			later(0.3, lose)
			return
		end
		newZone(0.06)
	end

	local function press(angle)
		if phase ~= "play" or not S.On or S.Busy then
			return
		end
		local offset = ((angle or currentAngle()) - S.ZoneStart + 360) % 360
		if offset <= S.ZoneSize then
			local perfect = S.PerfectActive and math.abs(offset - S.ZoneSize / 2) <= CONFIG.PerfectWidth / 2 + CONFIG.PerfectLeeway
			hit(perfect)
		else
			miss()
		end
	end

	local function waitLoop()
		if phase ~= "waiting" then
			return
		end
		ripple(CONFIG.Cream, 4, CONFIG.RippleRadius, CONFIG.RippleTime, 1.6, 0.75, true)
		later(CONFIG.RippleEvery, waitLoop)
	end

	local function beginBite()
		phase = "bite"
		for _, r in ipairs(waitRings) do
			for _, t in ipairs(r.Tweens) do
				t:Cancel()
			end
			tween(r.Stroke, 0.14, { Transparency = 1 })
		end
		table.clear(waitRings)

		local burst, burstStroke = circle(8, 3.5, CONFIG.Yellow, 0, 11)
		tween(burst, 0.26, { Size = ringSize(70, 2) }, CUBIC, OUT)
		tween(burstStroke, 0.26, { Thickness = 2 }, CUBIC, OUT)
		tween(burst, 0.24, { Size = ringSize(CONFIG.RingRadius, CONFIG.RingThickness) }, SINE, INOUT, 0.26)
		tween(burstStroke, 0.24, { Thickness = CONFIG.RingThickness, Color = CONFIG.Dark, Transparency = CONFIG.RingTransparency }, SINE, INOUT, 0.26)
		addTransient(burst, 0.56)

		ripple(CONFIG.Yellow, 6, 90, 0.6, 1.5, 0.6, false)

		bangScale.Scale = 0.6
		tween(bangLabel, 0.15, { TextTransparency = 0 }, CUBIC, OUT)
		tween(bangShadow, 0.15, { Transparency = 0.2 }, CUBIC, OUT)
		tween(bangScale, 0.15, { Scale = 1 }, CUBIC, OUT)

		tween(ringStroke, 0.12, { Transparency = CONFIG.RingTransparency }, LINEAR, OUT, 0.44)
		tween(disc, 0.12, { BackgroundTransparency = CONFIG.DiscTransparency }, LINEAR, OUT, 0.44)

		tween(bangLabel, 0.11, { TextTransparency = 1 }, CUBIC, OUT, 0.6)
		tween(bangShadow, 0.11, { Transparency = 1 }, CUBIC, OUT, 0.6)
		tween(bangScale, 0.11, { Scale = 0.6 }, CUBIC, OUT, 0.6)

		qScale.Scale = 0.6
		tween(qLabel, 0.13, { TextTransparency = 0 }, CUBIC, OUT, 0.71)
		tween(qShadow, 0.13, { Transparency = 0 }, CUBIC, OUT, 0.71)
		tween(qScale, 0.13, { Scale = 1 }, CUBIC, OUT, 0.71)

		tween(bar, 0.2, { BackgroundTransparency = 0.2 }, LINEAR, OUT, 0.64)
		tween(barFill, 0.2, { BackgroundTransparency = 0 }, LINEAR, OUT, 0.64)
		tween(bar, 0.2, { Position = P(BAR_X, BAR_Y) }, CUBIC, OUT, 0.64)

		later(0.72, function()
			if phase ~= "bite" then
				return
			end
			startSpin()
			tween(needle, 0.11, { BackgroundTransparency = 0 })
			newZone(0)
		end)
		later(0.94, function()
			if phase ~= "bite" then
				return
			end
			phase = "play"
			S.On = true
			S.Draining = true
			S.P0 = CONFIG.StartProgress
			S.T0 = os.clock()
			stopFill()
			drainFrom(S.P0, 0)
			scheduleDrain()
		end)
	end

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if phase ~= "play" then
			return
		end
		if gameProcessed then
			if input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			local pg = Players.LocalPlayer:FindFirstChild("PlayerGui")
			if not pg then
				return
			end
			for _, g in ipairs(pg:GetGuiObjectsAtPosition(input.Position.X, input.Position.Y)) do
				local sg = g:FindFirstAncestorOfClass("ScreenGui")
				if g.Visible and g.Active and not (sg and sg.Name == "TouchCatcher") then
					return
				end
			end
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			press()
		elseif input.UserInputType == Enum.UserInputType.Touch then
			S.Taps = S.Taps or {}
			S.Taps[input] = { At = os.clock(), Pos = input.Position, Angle = currentAngle(), Zone = S.ZoneStart }
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local tap = S.Taps and S.Taps[input]
		if not tap then
			return
		end
		S.Taps[input] = nil
		if phase ~= "play" or os.clock() - tap.At > 0.4 or (input.Position - tap.Pos).Magnitude > 14 then
			return
		end
		press(tap.Zone == S.ZoneStart and tap.Angle or nil)
	end)

	local function startFresh()
		session += 1
		resetVisuals()
		resetState()
		gui.Enabled = true
		updateScale()
	end

	function FishingUI.SetCatch(name, iconId)
		catchName = tostring(name or CONFIG.TestName)
		catchIcon = tostring(iconId or "")
	end

	function FishingUI.StartWaiting()
		if phase ~= "idle" then
			return false
		end
		startFresh()
		phase = "waiting"
		waitLoop()
		later(WAIT_TIME, function()
			if phase == "waiting" then
				beginBite()
			end
		end)
		return true
	end

	function FishingUI.Bite()
		if phase == "idle" then
			startFresh()
		elseif phase ~= "waiting" then
			return false
		end
		beginBite()
		return true
	end

	function FishingUI.Cancel()
		finishSession()
		hideNotification()
	end

	function FishingUI.IsActive()
		return phase ~= "idle"
	end

	local resultEvent = new("BindableEvent", { Name = "FishingResult" }, gui)
	FishingUI.OnResult = function(caught)
		resultEvent:Fire(caught)
	end
	new("BindableEvent", { Name = "StartWaiting" }, gui).Event:Connect(FishingUI.StartWaiting)
	new("BindableEvent", { Name = "Bite" }, gui).Event:Connect(FishingUI.Bite)
	new("BindableEvent", { Name = "Cancel" }, gui).Event:Connect(FishingUI.Cancel)
	new("BindableEvent", { Name = "SetCatch" }, gui).Event:Connect(FishingUI.SetCatch)
end

main()

if testButton then
	testButton.Activated:Connect(function()
		if FishingUI.IsActive() then
			FishingUI.Cancel()
			return
		end
		FishingUI.SetCatch("Raw Fish", "rbxassetid://0")
		FishingUI.StartWaiting()
	end)
end
