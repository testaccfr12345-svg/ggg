local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local SHOW_TEST_BUTTONS = true

local FishingUI = {}
FishingUI.OnResult = nil

local WAIT_TIME = 4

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
	RingAlpha = 0.78,
	DiscRadius = 34,
	DiscAlpha = 0.45,
	StartSpeed = 150,
	SpeedStep = 42,
	StartZone = 50,
	ZoneStep = 6,
	MinZone = 24,
	StartProgress = 0.25,
	Drain = 0.07,
	HitGain = 0.25,
	MissLoss = 0.25,
	BarWidth = 240,
	BarHeight = 8,
	BarTop = 65,
	RippleEvery = 1.4,
	RippleTime = 4,
	RippleRadius = 54,
	HoldTime = 2,
	ArcStep = 1.5,
	TestName = "Raw Fish",
	TestIcon = "rbxassetid://0",
}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local FONT = Font.fromEnum(CONFIG.FontEnum)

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

local function eo(t)
	return 1 - (1 - t) ^ 3
end

local function qo(t)
	return 1 - (1 - t) ^ 2
end

local function smooth(t)
	return t * t * (3 - 2 * t)
end

local function P(x, y)
	return UDim2.fromScale(x / CONFIG.DesignWidth, y / CONFIG.DesignHeight)
end

local function point(angle, radius)
	local a = math.rad(angle)
	return CONFIG.CX + radius * math.sin(a), CONFIG.CY - radius * math.cos(a)
end

local gui, root, rootScale
local ringFrame, ringStroke, redFrame, redStroke, disc, needle
local zoneArc
local qLabel, qScale, qShadow, bangLabel, bangScale, bangShadow
local nameLabel, nameShadow, icon, iconScale
local bar, barFill
local circlePool = {}

local function shadowFor(label, transparency)
	return new("UIShadow", {
		Mode = Enum.ApplyShadowMode.Text,
		Color = Color3.new(0, 0, 0),
		Offset = UDim2.fromOffset(0, 1),
		BlurRadius = UDim.new(0, 3),
		Transparency = transparency,
	}, label)
end

local function makeCircle(parent, zIndex)
	local frame = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(CONFIG.CX, CONFIG.CY),
		BackgroundTransparency = 1,
		ZIndex = zIndex,
	}, parent)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, frame)
	local stroke = new("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
		Transparency = 1,
	}, frame)
	return frame, stroke
end

local function setCircle(frame, stroke, radius, thickness, color, alpha)
	local d = math.max(0, radius * 2 - thickness)
	frame.Size = P(d, d)
	stroke.Thickness = thickness
	stroke.Color = color
	stroke.Transparency = 1 - math.clamp(alpha, 0, 1)
end

local function makeArc(radius, thickness, color, zIndex, overlap)
	return { R = radius, T = thickness, Color = color, Z = zIndex, Overlap = overlap, Segs = {} }
end

local function drawArc(arc, a0, a1, alphaFn)
	local span = a1 - a0
	local count = 0
	if span >= 0.5 then
		count = math.max(1, math.ceil(span / CONFIG.ArcStep))
		local step = span / count
		local width = (arc.R + arc.T / 2) * math.rad(step) + arc.Overlap
		for i = 1, count do
			local seg = arc.Segs[i]
			if not seg then
				seg = new("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundColor3 = arc.Color,
					BorderSizePixel = 0,
					ZIndex = arc.Z,
				}, root)
				arc.Segs[i] = seg
			end
			local angle = a0 + (i - 0.5) * step
			local x, y = point(angle, arc.R)
			seg.Position = P(x, y)
			seg.Size = P(width, arc.T)
			seg.Rotation = angle
			seg.BackgroundTransparency = 1 - math.clamp(alphaFn(i, count), 0, 1)
			seg.Visible = true
		end
	end
	for i = count + 1, #arc.Segs do
		arc.Segs[i].Visible = false
	end
end

local function label(text, size, color, transparencyShadow, zIndex)
	local l = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(300, ts(size)),
		BackgroundTransparency = 1,
		FontFace = FONT,
		TextSize = ts(size),
		TextColor3 = color,
		TextTransparency = 1,
		Text = text,
		ZIndex = zIndex,
	}, root)
	local scale = new("UIScale", {}, l)
	local shadow = shadowFor(l, 1)
	return l, scale, shadow, transparencyShadow
end

local function updateScale()
	if not gui then
		return
	end
	local size = gui.AbsoluteSize
	if size.X < 1 or size.Y < 1 then
		return
	end
	rootScale.Scale = math.min(size.X / CONFIG.DesignWidth, size.Y / CONFIG.DesignHeight)
end

local function build()
	if gui and gui.Parent then
		return
	end
	for _, name in ipairs({ "HorizonFishing", "HorizonFishingToast" }) do
		local old = playerGui:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	table.clear(circlePool)
	gui = new("ScreenGui", {
		Name = "HorizonFishing",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 13,
		Enabled = false,
	}, playerGui)
	root = new("Frame", {
		Name = "Root",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(CONFIG.DesignWidth, CONFIG.DesignHeight),
		BackgroundTransparency = 1,
	}, gui)
	rootScale = new("UIScale", {}, root)

	disc = new("Frame", {
		Name = "Disc",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(CONFIG.CX, CONFIG.CY),
		Size = UDim2.fromOffset(CONFIG.DiscRadius * 2, CONFIG.DiscRadius * 2),
		BackgroundColor3 = CONFIG.Dark,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, root)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, disc)
	ringFrame, ringStroke = makeCircle(root, 2)
	redFrame, redStroke = makeCircle(root, 3)
	zoneArc = makeArc(CONFIG.RingRadius, CONFIG.RingThickness, CONFIG.Yellow, 4, 0.6)
	needle = new("Frame", {
		Name = "Needle",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(3, 20),
		BackgroundColor3 = CONFIG.Cream,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, root)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, needle)

	qLabel, qScale, qShadow = label("?", 34, CONFIG.Cream, 0, 7)
	qLabel.Position = UDim2.fromOffset(CONFIG.CX, CONFIG.CY)
	bangLabel, bangScale, bangShadow = label("!", 42, CONFIG.Yellow, 0.2, 9)
	bangLabel.Position = UDim2.fromOffset(CONFIG.CX, CONFIG.CY - 1)
	local nameParts = { label("", 20, CONFIG.Yellow, 0.2, 7) }
	nameLabel, nameShadow = nameParts[1], nameParts[3]

	icon = new("ImageLabel", {
		Name = "Catch",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = P(CONFIG.CX, CONFIG.CY + 0.5),
		Size = UDim2.fromOffset(40, 23),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		ImageTransparency = 1,
		ZIndex = 7,
	}, root)
	iconScale = new("UIScale", {}, icon)

	bar = new("Frame", {
		Name = "Bar",
		Size = UDim2.fromOffset(CONFIG.BarWidth, CONFIG.BarHeight),
		BackgroundColor3 = CONFIG.Dark,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 7,
	}, root)
	barFill = new("Frame", {
		Name = "Fill",
		Position = UDim2.fromOffset(1, 1),
		Size = UDim2.fromOffset(0, CONFIG.BarHeight - 2),
		BackgroundColor3 = CONFIG.Teal,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 8,
	}, bar)

	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)
	updateScale()
end

local S = {}
local anims = {}
local session = 0
local phase = "idle"
local nextRipple = 0
local biteAt = nil

local function resetState()
	S.UiA = 0
	S.AllA = 1
	S.WaitA = 1
	S.QA, S.QScale = 0, 1
	S.BangA, S.BangScale = 0, 1
	S.NeedleA = 0
	S.Spinning = false
	S.On = false
	S.Busy = false
	S.Angle = 0
	S.Speed = CONFIG.StartSpeed
	S.ZoneStart = 0
	S.ZoneSize = CONFIG.StartZone
	S.ZoneDrawC = 0
	S.ZoneDrawW = 0
	S.RedA = 0
	S.Progress = CONFIG.StartProgress
	S.BarOffset = 0
	S.BarA, S.BarDY = 0, 6
	S.IconA, S.IconScale = 0, 0.85
	S.NameA, S.NameDY = 0, -6
	S.Rings = {}
end
resetState()

local function anim(duration, fn, done, delay)
	local token = session
	table.insert(anims, { T0 = os.clock() + (delay or 0), Dur = duration, Fn = fn, Done = done, Token = token })
end

local function addRing(list, color, r0, r1, duration, w0, alphaFn, ease, widthFn)
	local ring = { Color = color, R = r0, W = w0, A = 0, Wait = list == "wait" }
	table.insert(S.Rings, ring)
	anim(duration, function(t)
		local e = ease(t)
		ring.R = r0 + (r1 - r0) * e
		ring.W = widthFn(t, e)
		ring.A = alphaFn(t)
	end, function()
		ring.Dead = true
	end)
	return ring
end

local function ripple(color, r0, r1, duration, w, opacity, group)
	return addRing(group, color, r0, r1, duration, w, function(t)
		return opacity * (t < 0.15 and t / 0.15 or 1) * (1 - t)
	end, qo, function(t)
		return w * (1 - t * 0.6)
	end)
end

local function shock(color, r0, r1, duration, w0)
	return addRing("fx", color, r0, r1, duration, w0, function(t)
		return (1 - t) * 0.9
	end, eo, function(_, e)
		return w0 * (1 - e) + 0.5
	end)
end

local function newZone(delay)
	local start = (S.Angle + 130 + math.random() * 150) % 360
	S.ZoneStart = start
	local center = start + S.ZoneSize / 2
	S.ZoneDrawC = center
	S.ZoneDrawW = 0
	local size = S.ZoneSize
	S.ZoneToken = (S.ZoneToken or 0) + 1
	local zoneToken = S.ZoneToken
	anim(0.24, function(t)
		if S.ZoneToken ~= zoneToken then
			return
		end
		S.ZoneDrawC = center
		S.ZoneDrawW = size * eo(t)
	end, nil, delay)
end

local function barTo(value)
	local shown = S.Progress + S.BarOffset
	S.Progress = math.clamp(value, 0, 1)
	local from = shown - S.Progress
	S.BarOffset = from
	anim(0.2, function(t)
		S.BarOffset = from * (1 - eo(t))
	end)
end

local function fireResult(caught)
	if caught then
		local feed = playerGui:FindFirstChild("HorizonItemFeed")
		local add = feed and feed:FindFirstChild("ItemFeedAdd")
		if add then
			add:Fire(catchName, 1)
		end
	end
	local callback = FishingUI.OnResult
	if type(callback) == "function" then
		task.spawn(callback, caught)
	end
end

local function finishSession()
	phase = "idle"
	if gui then
		gui.Enabled = false
	end
	table.clear(anims)
	resetState()
end

local function fadeAllOut(afterFn)
	local token = session
	anim(0.35, function(t)
		S.AllA = 1 - t
	end, function()
		if token == session then
			finishSession()
			if afterFn then
				afterFn()
			end
		end
	end)
end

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

local function win()
	phase = "result"
	S.Spinning = false
	shock(CONFIG.Yellow, CONFIG.RingRadius, 110, 0.52, 8)
	S.ZoneToken = (S.ZoneToken or 0) + 1
	S.ZoneDrawW = 0
	anim(0.15, function(t)
		S.QA = 1 - t
		S.NeedleA = 1 - t
	end)
	icon.Image = catchIcon
	nameLabel.Text = catchName
	anim(0.24, function(t)
		local e = eo(t)
		S.IconA = e
		S.IconScale = 0.85 + 0.15 * e
		S.BarA = 1 - t
		S.NameA = e
		S.NameDY = -6 * (1 - e)
	end, nil, 0.12)
	fireResult(true)
	local token = session
	task.delay(0.36 + CONFIG.HoldTime, function()
		if token == session and phase == "result" then
			fadeAllOut()
		end
	end)
end

local function lose()
	phase = "result"
	S.On = false
	S.Busy = true
	S.Spinning = false
	fireResult(false)
	fadeAllOut(function()
		notify("The fish got away")
	end)
end

local function hit()
	shock(CONFIG.Yellow, CONFIG.RingRadius, 74, 0.38, 6)
	S.ZoneToken = (S.ZoneToken or 0) + 1
	S.ZoneDrawW = 0
	barTo(S.Progress + CONFIG.HitGain)
	if S.Progress >= 1 then
		S.Busy = true
		S.On = false
		local token = session
		task.delay(0.22, function()
			if token == session then
				win()
			end
		end)
		return
	end
	S.Speed += CONFIG.SpeedStep
	S.ZoneSize = math.max(CONFIG.MinZone, S.ZoneSize - CONFIG.ZoneStep)
	newZone(0.09)
end

local function miss()
	anim(0.32, function(t)
		S.RedA = 0.7 * (1 - t)
	end)
	barTo(S.Progress - CONFIG.MissLoss)
	if S.Progress <= 0 then
		S.Busy = true
		S.On = false
		local token = session
		task.delay(0.3, function()
			if token == session then
				lose()
			end
		end)
		return
	end
	newZone(0.06)
end

local function press()
	if not S.On or S.Busy then
		return
	end
	if (S.Angle - S.ZoneStart + 360) % 360 <= S.ZoneSize then
		hit()
	else
		miss()
	end
end

local function render()
	local all = S.AllA
	local ui = S.UiA * all
	setCircle(ringFrame, ringStroke, CONFIG.RingRadius, CONFIG.RingThickness, CONFIG.Dark, CONFIG.RingAlpha * ui)
	setCircle(redFrame, redStroke, CONFIG.RingRadius, CONFIG.RingThickness, CONFIG.Red, S.RedA * ui)
	disc.BackgroundTransparency = 1 - CONFIG.DiscAlpha * ui
	local zw = S.ZoneDrawW
	drawArc(zoneArc, S.ZoneDrawC - zw / 2, S.ZoneDrawC + zw / 2, function()
		return ui
	end)
	local x, y = point(S.Angle, 43)
	needle.Position = P(x, y)
	needle.Rotation = S.Angle
	needle.BackgroundTransparency = 1 - S.NeedleA * ui
	qLabel.TextTransparency = 1 - S.QA * ui
	qShadow.Transparency = 1 - S.QA * ui * 1
	qScale.Scale = S.QScale
	bangLabel.TextTransparency = 1 - S.BangA * all
	bangShadow.Transparency = 1 - S.BangA * all * 0.8
	bangScale.Scale = S.BangScale
	icon.ImageTransparency = 1 - S.IconA * ui
	iconScale.Scale = S.IconScale
	nameLabel.Position = P(CONFIG.CX, CONFIG.CY + CONFIG.BarTop + 3.5 + S.NameDY)
	nameLabel.TextTransparency = 1 - S.NameA * ui
	nameShadow.Transparency = 1 - S.NameA * ui * 0.8
	bar.Position = P(CONFIG.CX - CONFIG.BarWidth / 2, CONFIG.CY + CONFIG.BarTop + S.BarDY)
	bar.BackgroundTransparency = 1 - 0.8 * S.BarA * ui
	local shown = math.clamp(S.Progress + S.BarOffset, 0, 1)
	barFill.Size = UDim2.new((CONFIG.BarWidth - 2) * shown / CONFIG.BarWidth, 0, 0, CONFIG.BarHeight - 2)
	barFill.BackgroundTransparency = 1 - S.BarA * ui
	local used = 0
	for _, ring in ipairs(S.Rings) do
		if not ring.Dead then
			used += 1
			local entry = circlePool[used]
			if not entry then
				local frame, stroke = makeCircle(root, 10)
				entry = { Frame = frame, Stroke = stroke }
				circlePool[used] = entry
			end
			local alpha = ring.A * all * (ring.Wait and S.WaitA or 1)
			setCircle(entry.Frame, entry.Stroke, ring.R, ring.W, ring.Color, alpha)
			entry.Frame.Visible = true
		end
	end
	for i = used + 1, #circlePool do
		circlePool[i].Frame.Visible = false
	end
	for i = #S.Rings, 1, -1 do
		if S.Rings[i].Dead then
			table.remove(S.Rings, i)
		end
	end
end

local function beginBite()
	phase = "bite"
	biteAt = nil
	S.Angle = (math.random() * 360) % 360
	S.Speed = CONFIG.StartSpeed
	S.ZoneSize = CONFIG.StartZone
	S.Progress = CONFIG.StartProgress
	S.BarOffset = 0
	anim(0.14, function(t)
		S.WaitA = 1 - t
	end)
	local burst = { Color = CONFIG.Yellow, R = 8, W = 3.5, A = 1 }
	table.insert(S.Rings, burst)
	anim(0.26, function(t)
		local e = eo(t)
		burst.R = 8 + 62 * e
		burst.W = 3.5 - 1.5 * e
	end)
	anim(0.24, function(t)
		local e = smooth(t)
		burst.R = 70 - 24 * e
		burst.Color = CONFIG.Yellow:Lerp(CONFIG.Dark, e)
		burst.W = 2 + 6.5 * e
		burst.A = 1 - 0.22 * e
	end, function()
		burst.Dead = true
	end, 0.26)
	ripple(CONFIG.Yellow, 6, 90, 0.6, 1.5, 0.6, "fx")
	anim(0.15, function(t)
		local e = eo(t)
		S.BangA = e
		S.BangScale = 0.6 + 0.4 * e
	end)
	anim(0.12, function(t)
		S.UiA = t
	end, nil, 0.44)
	anim(0.11, function(t)
		local e = eo(t)
		S.BangScale = 1 - 0.4 * e
		S.BangA = 1 - t
	end, function()
		S.BangA = 0
	end, 0.6)
	anim(0.13, function(t)
		local e = eo(t)
		S.QA = math.min(1, t * 1.5)
		S.QScale = 0.6 + 0.4 * e
	end, nil, 0.71)
	anim(0.2, function(t)
		S.BarA = t
		S.BarDY = 6 * (1 - eo(t))
	end, nil, 0.64)
	anim(0.11, function(t)
		S.Spinning = true
		S.NeedleA = t
	end, nil, 0.72)
	local token = session
	task.delay(0.72, function()
		if token == session and phase == "bite" then
			S.Spinning = true
			newZone(0)
		end
	end)
	task.delay(0.94, function()
		if token == session and phase == "bite" then
			phase = "play"
			S.On = true
		end
	end)
end

RunService.RenderStepped:Connect(function(dt)
	if phase == "idle" or not gui then
		return
	end
	dt = math.min(dt, 0.05)
	local now = os.clock()
	if phase == "waiting" then
		if now >= nextRipple then
			nextRipple = now + CONFIG.RippleEvery
			ripple(CONFIG.Cream, 4, CONFIG.RippleRadius, CONFIG.RippleTime, 1.6, 0.75, "wait")
		end
		if biteAt and now >= biteAt then
			beginBite()
		end
	end
	if S.Spinning then
		S.Angle = (S.Angle + S.Speed * dt) % 360
	end
	if S.On and not S.Busy then
		S.Progress -= CONFIG.Drain * dt
		if S.Progress <= 0 then
			S.Progress = 0
			S.BarOffset = 0
			lose()
		end
	end
	for i = #anims, 1, -1 do
		local a = anims[i]
		if a.Token ~= session then
			table.remove(anims, i)
		elseif now >= a.T0 then
			local p = math.clamp((now - a.T0) / a.Dur, 0, 1)
			a.Fn(p)
			if p >= 1 then
				table.remove(anims, i)
				if a.Done then
					a.Done()
				end
			end
		end
	end
	if phase ~= "idle" then
		render()
	end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or phase ~= "play" then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		press()
	end
end)

function FishingUI.SetCatch(name, iconId)
	catchName = tostring(name or CONFIG.TestName)
	catchIcon = tostring(iconId or "")
end

function FishingUI.StartWaiting()
	if phase ~= "idle" then
		return false
	end
	build()
	session += 1
	table.clear(anims)
	resetState()
	phase = "waiting"
	nextRipple = 0
	biteAt = os.clock() + WAIT_TIME
	gui.Enabled = true
	updateScale()
	return true
end

function FishingUI.Bite()
	if phase ~= "waiting" and phase ~= "idle" then
		return false
	end
	if phase == "idle" then
		build()
		session += 1
		table.clear(anims)
		resetState()
		gui.Enabled = true
		updateScale()
	end
	beginBite()
	return true
end

function FishingUI.Cancel()
	session += 1
	biteAt = nil
	finishSession()
	hideNotification()
	if zoneArc then
		drawArc(zoneArc, 0, 0)
	end
	for _, entry in ipairs(circlePool) do
		entry.Frame.Visible = false
	end
end

function FishingUI.IsActive()
	return phase ~= "idle"
end

build()
local resultEvent = new("BindableEvent", { Name = "FishingResult" }, gui)
FishingUI.OnResult = function(caught)
	resultEvent:Fire(caught)
end
new("BindableEvent", { Name = "StartWaiting" }, gui).Event:Connect(FishingUI.StartWaiting)
new("BindableEvent", { Name = "Bite" }, gui).Event:Connect(FishingUI.Bite)
new("BindableEvent", { Name = "Cancel" }, gui).Event:Connect(FishingUI.Cancel)
new("BindableEvent", { Name = "SetCatch" }, gui).Event:Connect(FishingUI.SetCatch)

if SHOW_TEST_BUTTONS then
	local old = playerGui:FindFirstChild("HorizonFishingTest")
	if old then
		old:Destroy()
	end
	local testGui = new("ScreenGui", {
		Name = "HorizonFishingTest",
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		DisplayOrder = 12,
	}, playerGui)
	local button = new("TextButton", {
		Name = "Cast",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 16, 0.5, 0),
		Size = UDim2.fromOffset(90, 36),
		BackgroundColor3 = CONFIG.Dark,
		BackgroundTransparency = 0.4,
		AutoButtonColor = false,
		FontFace = FONT,
		TextSize = 22,
		TextColor3 = CONFIG.Cream,
		Text = "Cast",
	}, testGui)
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, button)
	button.Activated:Connect(function()
		if FishingUI.IsActive() then
			FishingUI.Cancel()
			return
		end
		FishingUI.SetCatch("Raw Fish", "rbxassetid://0")
		FishingUI.StartWaiting()
	end)
end
