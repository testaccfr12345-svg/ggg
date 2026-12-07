local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("HorizonStaminaUI")
if old then
	old:Destroy()
end

local SHOW_TEST_BUTTONS = true

local CONFIG = {
	DrainPerSecond = 10,
	RegenPerSecond = 20,
	RegenWhenEmpty = 14,
	WaitAfterStop = 0.4,
	WaitAfterEmpty = 0.6,
	HideAfterFull = 0.7,
	RedBelow = 25,
	BreathTime = 15,
	BreathRefill = 50,
	LineWidth = 206,
	LineHeight = 14,
	LineThickness = 4.4,
	TrackThickness = 4.7,
	LineY = 19,
	BubbleY = 40,
	HeldLift = 32,
	White = Color3.fromRGB(255, 255, 255),
	Red = Color3.fromRGB(196, 85, 63),
	Track = Color3.fromRGB(22, 27, 25),
	Air = Color3.fromRGB(196, 228, 242),
	Drown = Color3.fromRGB(224, 122, 110),
	Cream = Color3.fromRGB(237, 232, 220),
	Dark = Color3.fromRGB(16, 21, 19),
	Font = Enum.Font.PatrickHand,
}

local WAVE = {
	{ 0.0, 3.07 }, { 7.3, 4.01 }, { 14.7, 3.72 }, { 22.0, 2.73 }, { 29.3, 2.63 }, { 36.7, 2.35 }, { 44.0, 2.65 },
	{ 51.3, 3.12 }, { 58.7, 2.70 }, { 66.0, 2.94 }, { 73.3, 4.00 }, { 80.7, 3.32 }, { 88.0, 3.33 }, { 95.3, 2.03 },
	{ 102.7, 2.35 }, { 110.0, 2.74 }, { 117.3, 2.46 }, { 124.7, 3.73 }, { 132.0, 4.00 }, { 139.3, 3.03 },
	{ 146.7, 2.82 }, { 154.0, 3.05 }, { 161.3, 3.14 }, { 168.7, 2.27 }, { 176.0, 2.14 },
}

local BUBBLE_R = { 6.4, 5.9, 6.6, 6.1, 6.2, 6.6, 5.9, 6.4, 6.1, 6.2 }
local BUBBLE_DY = { 0, -1.1, 0.5, -0.4, 0.9, -0.7, 0.4, -0.9, 0.7, 0 }

local StaminaHooks = {}

function StaminaHooks.Exhausted(isOut) end

function StaminaHooks.OutOfAir(isOut) end

function StaminaHooks.IsUnderwater(head)
	local p = head.Position
	local low = Vector3.new(math.floor(p.X / 4) * 4, math.floor(p.Y / 4) * 4, math.floor(p.Z / 4) * 4)
	local ok, materials, occupancy = pcall(function()
		return workspace.Terrain:ReadVoxels(Region3.new(low, low + Vector3.new(4, 4, 4)), 4)
	end)
	if not ok or not materials or not materials[1] or not materials[1][1] then
		return false
	end
	return materials[1][1][1] == Enum.Material.Water and occupancy[1][1][1] > 0.5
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

local function tween(object, time, props, style, direction)
	local t = TweenService:Create(object, TweenInfo.new(time, style or Enum.EasingStyle.Sine, direction or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local gui = new("ScreenGui", {
	Name = "HorizonStaminaUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 9,
}, playerGui)
local setStaminaEvent = new("BindableEvent", { Name = "SetStamina" }, gui)
local setBreathEvent = new("BindableEvent", { Name = "SetBreath" }, gui)

local root = new("Frame", {
	Name = "StaminaBreath",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -80),
	Size = UDim2.fromOffset(CONFIG.LineWidth, 90),
	BackgroundTransparency = 1,
}, gui)
local rootScale = new("UIScale", {}, root)

local W, H = CONFIG.LineWidth, CONFIG.LineHeight
local line = new("Frame", {
	Name = "Stamina",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 1, -CONFIG.LineY),
	Size = UDim2.fromOffset(W, H),
	BackgroundTransparency = 1,
	Visible = false,
}, root)
local trackHolder = new("Frame", { Name = "Track", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, line)
local fillClip = new("Frame", {
	Name = "FillClip",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
	ZIndex = 2,
}, line)
local fillInner = new("Frame", {
	Name = "Fill",
	Size = UDim2.fromOffset(W, H),
	BackgroundTransparency = 1,
	ZIndex = 2,
}, fillClip)

local points = {}
for _, q in ipairs(WAVE) do
	table.insert(points, Vector2.new(4 + q[1] * (W - 8) / 176, H / 2 + (q[2] - 3.02) * 1.38))
end
local trackParts, fillParts = {}, {}
local function segment(parent, a, b, thick, color, z, list)
	local d = b - a
	local mid = (a + b) / 2
	local part = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(mid.X / W, mid.Y / H),
		Size = UDim2.fromScale((d.Magnitude + thick) / W, thick / H),
		Rotation = math.deg(math.atan2(d.Y, d.X)),
		BackgroundColor3 = color,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = z,
	}, parent)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, part)
	table.insert(list, part)
end
for i = 1, #points - 1 do
	segment(trackHolder, points[i], points[i + 1], CONFIG.TrackThickness, CONFIG.Track, 1, trackParts)
	segment(fillInner, points[i], points[i + 1], CONFIG.LineThickness, CONFIG.White, 2, fillParts)
end

local bubbles = new("Frame", {
	Name = "Breath",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 1, -CONFIG.LineY),
	Size = UDim2.fromOffset(150, 40),
	BackgroundTransparency = 1,
	Visible = false,
}, root)
local BW, BH = 150, 40
local function circle(parent, cx, cy, d, color, z)
	local c = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(cx / BW, cy / BH),
		Size = UDim2.fromScale(d / BW, d / BH),
		BackgroundColor3 = color,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = z,
	}, parent)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, c)
	return c
end
local bub = {}
for i = 1, 10 do
	local r = BUBBLE_R[i]
	local cx = 7 + (i - 1) * 13.45 + (i > 5 and 12.1 or 0)
	local cy = BH / 2 + BUBBLE_DY[i] * 1.79
	local sw = 3.4
	local dot = circle(bubbles, cx, cy, r * 0.64, CONFIG.Air, 1)
	local dotScale = new("UIScale", {}, dot)
	local ring = circle(bubbles, cx, cy, r * 2 - 2.5, CONFIG.Air, 2)
	local ringScale = new("UIScale", {}, ring)
	local ringStroke = new("UIStroke", { Color = CONFIG.Air, Thickness = 2.5, Transparency = 1 }, ring)
	local specks = {}
	for k = 0, 3 do
		local angle = math.rad(k * 90 + 35 + i * 17)
		local s = circle(bubbles, cx, cy, 2.7, CONFIG.Air, 2)
		table.insert(specks, { obj = s, x = cx, y = cy, dx = math.cos(angle) * r * 2.4, dy = math.sin(angle) * r * 2.4 - r * 0.6 })
	end
	local holder = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(cx / BW, cy / BH),
		Size = UDim2.fromScale(r * 2 / BW, r * 2 / BH),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, bubbles)
	local holderScale = new("UIScale", {}, holder)
	local body = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale((r * 2 - sw * 2) / (r * 2), (r * 2 - sw * 2) / (r * 2)),
		BackgroundColor3 = CONFIG.Air,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, holder)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, body)
	local bodyStroke = new("UIStroke", { Color = CONFIG.Air, Thickness = sw, Transparency = 1 }, body)
	local shine = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5 - 0.2, 0.5 - 0.22),
		Size = UDim2.fromScale(0.36, sw * 0.75 / (r * 2)),
		Rotation = -50,
		BackgroundColor3 = CONFIG.Air,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, holder)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, shine)
	bub[i] = {
		alive = true,
		dot = dot,
		dotScale = dotScale,
		ring = ring,
		ringScale = ringScale,
		ringStroke = ringStroke,
		specks = specks,
		scale = holderScale,
		body = body,
		stroke = bodyStroke,
		shine = shine,
		pulse = {},
	}
end

local S = {
	v = 100,
	v0 = 100,
	t0 = 0,
	mode = "full",
	waitUntil = 0,
	out = false,
	shown = false,
	hideAt = nil,
	step = 0,
	fill = nil,
	external = false,
	token = 0,
}
local A = {
	v = 100,
	lit = 10,
	shown = false,
	hideAt = nil,
	drowning = false,
	external = false,
	testUnder = false,
	last = os.clock(),
	token = 0,
	lift = 0,
	upper = false,
}

local function setFill(value, time, linear)
	if S.fill then
		S.fill:Cancel()
	end
	S.fill = TweenService:Create(fillClip, TweenInfo.new(time, linear and Enum.EasingStyle.Linear or Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Size = UDim2.fromScale(math.clamp(value, 0, 100) / 100, 1) })
	S.fill:Play()
end

local function paintLine(on, time)
	S.token += 1
	local token = S.token
	if on then
		line.Visible = true
	end
	local target = on and 0 or 1
	local tweens = {}
	for _, list in ipairs({ trackParts, fillParts }) do
		for _, part in ipairs(list) do
			table.insert(tweens, TweenService:Create(part, TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { BackgroundTransparency = target }))
		end
	end
	if not on then
		tweens[#tweens].Completed:Connect(function()
			if S.token == token and not S.shown then
				line.Visible = false
			end
		end)
	end
	for _, t in ipairs(tweens) do
		t:Play()
	end
end

local function colorStep(value)
	if value >= CONFIG.RedBelow then
		return 0
	end
	return math.clamp(math.ceil((CONFIG.RedBelow - value) / (CONFIG.RedBelow / 5)), 1, 5)
end

local function paintColor(step)
	if step == S.step then
		return
	end
	S.step = step
	local color = CONFIG.White:Lerp(CONFIG.Red, step / 5)
	for _, part in ipairs(fillParts) do
		tween(part, 0.2, { BackgroundColor3 = color })
	end
end

local function placeRows(time)
	local bubbleY = S.shown and CONFIG.BubbleY or CONFIG.LineY
	if A.upper ~= S.shown then
		A.upper = S.shown
		tween(bubbles, time, { Position = UDim2.new(0.5, 0, 1, -(bubbleY + A.lift)) }, Enum.EasingStyle.Quint)
	end
end

local function lift(amount)
	if A.lift == amount then
		return
	end
	A.lift = amount
	local bubbleY = A.upper and CONFIG.BubbleY or CONFIG.LineY
	tween(line, 0.18, { Position = UDim2.new(0.5, 0, 1, -(CONFIG.LineY + amount)) })
	tween(bubbles, 0.18, { Position = UDim2.new(0.5, 0, 1, -(bubbleY + amount)) })
end

local function showLine(on)
	if S.shown == on then
		return
	end
	S.shown = on
	paintLine(on, on and 0.18 or 0.3)
	placeRows(0.25)
end

local function bubbleLook(b, time)
	local a = A.shown
	local alive = b.alive
	tween(b.body, time, { BackgroundTransparency = (a and alive) and 0.82 or 1 })
	tween(b.stroke, time, { Transparency = (a and alive) and 0 or 1 })
	tween(b.shine, time, { BackgroundTransparency = (a and alive) and 0 or 1 })
	tween(b.dot, time, { BackgroundTransparency = (a and not alive) and 0.65 or 1 })
end

local function showBubbles(on)
	if A.shown == on then
		return
	end
	A.shown = on
	A.token += 1
	local token = A.token
	if on then
		bubbles.Visible = true
	end
	for _, b in ipairs(bub) do
		b.scale.Scale = 1
		bubbleLook(b, on and 0.18 or 0.3)
	end
	if not on then
		task.delay(0.32, function()
			if A.token == token and not A.shown then
				bubbles.Visible = false
			end
		end)
	end
end

local function pop(b)
	if not b.alive then
		return
	end
	b.alive = false
	b.scale.Scale = 1
	tween(b.scale, 0.2, { Scale = 1.45 }, Enum.EasingStyle.Quad)
	tween(b.body, 0.2, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(b.stroke, 0.2, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(b.shine, 0.12, { BackgroundTransparency = 1 })
	task.delay(0.06, function()
		b.ringScale.Scale = 1
		b.ringStroke.Transparency = 0.2
		tween(b.ringScale, 0.32, { Scale = 2.2 }, Enum.EasingStyle.Quad)
		tween(b.ringStroke, 0.32, { Transparency = 1 }, Enum.EasingStyle.Quad)
		for _, s in ipairs(b.specks) do
			s.obj.Position = UDim2.fromScale(s.x / BW, s.y / BH)
			s.obj.BackgroundTransparency = 0
			tween(s.obj, 0.34, { Position = UDim2.fromScale((s.x + s.dx) / BW, (s.y + s.dy) / BH), BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
		end
	end)
	task.delay(0.18, function()
		if not b.alive and A.shown then
			tween(b.dot, 0.2, { BackgroundTransparency = 0.65 })
		end
	end)
end

local function grow(b, delay)
	if b.alive then
		return
	end
	b.alive = true
	task.delay(delay, function()
		if not b.alive or not A.shown then
			return
		end
		tween(b.dot, 0.12, { BackgroundTransparency = 1 })
		b.scale.Scale = 0.2
		tween(b.scale, 0.26, { Scale = 1 }, Enum.EasingStyle.Back)
		tween(b.body, 0.15, { BackgroundTransparency = 0.82 })
		tween(b.stroke, 0.15, { Transparency = 0 })
		tween(b.shine, 0.15, { BackgroundTransparency = 0 })
	end)
end

local function setDrowning(on)
	if A.drowning == on then
		return
	end
	A.drowning = on
	StaminaHooks.OutOfAir(on)
	for _, b in ipairs(bub) do
		for _, t in ipairs(b.pulse) do
			t:Cancel()
		end
		table.clear(b.pulse)
		if on then
			local info = TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			local t1 = TweenService:Create(b.dot, info, { BackgroundColor3 = CONFIG.Drown })
			local t2 = TweenService:Create(b.dotScale, info, { Scale = 1.6 })
			table.insert(b.pulse, t1)
			table.insert(b.pulse, t2)
			t1:Play()
			t2:Play()
		else
			tween(b.dot, 0.15, { BackgroundColor3 = CONFIG.Air })
			tween(b.dotScale, 0.15, { Scale = 1 })
		end
	end
end

local function setLit(lit)
	if lit < A.lit then
		for i = A.lit, lit + 1, -1 do
			pop(bub[i])
		end
	elseif lit > A.lit then
		for i = A.lit + 1, lit do
			grow(bub[i], (i - A.lit - 1) * 0.06)
		end
	end
	A.lit = lit
end

local function staminaNow(now)
	if S.mode == "drain" then
		return math.max(0, S.v0 - CONFIG.DrainPerSecond * (now - S.t0))
	elseif S.mode == "regen" then
		local rate = S.out and CONFIG.RegenWhenEmpty or CONFIG.RegenPerSecond
		return math.min(100, S.v0 + rate * (now - S.t0))
	end
	return S.v
end

local function wantsSprint()
	if S.out then
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Sit or humanoid.Health <= 0 then
		return false
	end
	return player:GetAttribute("Sprinting") == true and humanoid.MoveDirection.Magnitude > 0.1
end

local function tickStamina(now)
	if S.external then
		return
	end
	local v = staminaNow(now)
	local sprinting = wantsSprint()
	if S.mode == "drain" then
		if v <= 0 then
			S.v = 0
			S.mode = "wait"
			S.waitUntil = now + CONFIG.WaitAfterEmpty
			S.out = true
			player:SetAttribute("Exhausted", true)
			StaminaHooks.Exhausted(true)
		elseif not sprinting then
			S.v = v
			S.mode = "wait"
			S.waitUntil = now + CONFIG.WaitAfterStop
			setFill(v, 0.08, true)
		end
	elseif sprinting and v > 0 then
		S.v0 = v
		S.t0 = now
		S.mode = "drain"
		S.hideAt = nil
		setFill(0, v / CONFIG.DrainPerSecond, true)
	elseif S.mode == "wait" and now >= S.waitUntil then
		S.v0 = S.v
		S.t0 = now
		S.mode = "regen"
		local rate = S.out and CONFIG.RegenWhenEmpty or CONFIG.RegenPerSecond
		setFill(100, (100 - S.v) / rate, true)
	elseif S.mode == "regen" and v >= 100 then
		S.v = 100
		S.mode = "full"
		S.hideAt = now + CONFIG.HideAfterFull
		if S.out then
			S.out = false
			player:SetAttribute("Exhausted", false)
			StaminaHooks.Exhausted(false)
		end
	end
	v = staminaNow(now)
	paintColor(colorStep(v))
	if S.mode ~= "full" then
		showLine(true)
	elseif S.hideAt and now >= S.hideAt then
		S.hideAt = nil
		showLine(false)
	end
end

local function underwater()
	if A.testUnder then
		return true
	end
	local flag = player:GetAttribute("Underwater")
	if flag ~= nil then
		return flag == true
	end
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not head or not humanoid or humanoid.Health <= 0 then
		return false
	end
	return StaminaHooks.IsUnderwater(head)
end

local function tickBreath(now)
	local dt = math.min(0.5, now - A.last)
	A.last = now
	if A.external then
		return
	end
	local under = underwater()
	if under then
		A.v = math.max(0, A.v - 100 / CONFIG.BreathTime * dt)
	else
		A.v = math.min(100, A.v + CONFIG.BreathRefill * dt)
	end
	local lit = math.clamp(math.ceil(A.v / 10 - 0.0001), 0, 10)
	if under or A.v < 100 then
		A.hideAt = nil
		showBubbles(true)
	elseif A.shown and not A.hideAt then
		A.hideAt = now + CONFIG.HideAfterFull
	end
	setLit(lit)
	setDrowning(under and A.v <= 0)
	if A.hideAt and now >= A.hideAt and lit == 10 then
		A.hideAt = nil
		showBubbles(false)
	end
end

setStaminaEvent.Event:Connect(function(value)
	S.external = true
	value = math.clamp(tonumber(value) or 100, 0, 100)
	S.v = value
	S.mode = value >= 100 and "full" or "wait"
	S.waitUntil = math.huge
	setFill(value, 0.2)
	paintColor(colorStep(value))
	if value < 100 then
		S.hideAt = nil
		showLine(true)
	else
		S.hideAt = os.clock() + CONFIG.HideAfterFull
		task.delay(CONFIG.HideAfterFull, function()
			if S.hideAt and os.clock() >= S.hideAt then
				S.hideAt = nil
				showLine(false)
			end
		end)
	end
end)

setBreathEvent.Event:Connect(function(value)
	A.external = true
	if value == nil then
		setDrowning(false)
		setLit(10)
		showBubbles(false)
		return
	end
	A.v = math.clamp(tonumber(value) or 100, 0, 100)
	showBubbles(true)
	setLit(math.clamp(math.ceil(A.v / 10 - 0.0001), 0, 10))
	setDrowning(A.v <= 0)
end)

local hotbarWatch = {}
local function place()
	local inventory = playerGui:FindFirstChild("HorizonInventoryUI")
	local group = inventory and inventory:FindFirstChild("HotbarGroup")
	local scale = gui.AbsoluteSize.Y / 414 * 0.73
	local top = gui.AbsoluteSize.Y - 70
	if group and group.AbsoluteSize.Y > 0 then
		scale = group.AbsoluteSize.Y / 62
		top = group.AbsolutePosition.Y - gui.AbsolutePosition.Y
	end
	rootScale.Scale = scale
	root.Position = UDim2.new(0.5, 0, 0, math.floor(top + 0.5))
end
local function watchHotbar()
	for _, connection in ipairs(hotbarWatch) do
		connection:Disconnect()
	end
	table.clear(hotbarWatch)
	local inventory = playerGui:FindFirstChild("HorizonInventoryUI")
	local group = inventory and inventory:FindFirstChild("HotbarGroup")
	if group then
		table.insert(hotbarWatch, group:GetPropertyChangedSignal("AbsolutePosition"):Connect(place))
		table.insert(hotbarWatch, group:GetPropertyChangedSignal("AbsoluteSize"):Connect(place))
	end
	local held = inventory and inventory:FindFirstChild("HeldItemName")
	if held then
		local function check()
			local showing = held.TextTransparency < 0.95 and held.Text ~= "" and held.Visible
			lift(showing and CONFIG.HeldLift or 0)
		end
		table.insert(hotbarWatch, held:GetPropertyChangedSignal("TextTransparency"):Connect(check))
		table.insert(hotbarWatch, held:GetPropertyChangedSignal("Text"):Connect(check))
		check()
	end
	place()
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
playerGui.ChildAdded:Connect(function(child)
	if child.Name == "HorizonInventoryUI" then
		task.delay(0.5, watchHotbar)
	end
end)

player.CharacterAdded:Connect(function()
	S.out = false
	S.v = 100
	S.mode = "full"
	S.hideAt = nil
	player:SetAttribute("Exhausted", false)
	setFill(100, 0.01)
	showLine(false)
	A.v = 100
	A.testUnder = false
	setDrowning(false)
	setLit(10)
	showBubbles(false)
end)

local function loop()
	local now = os.clock()
	tickStamina(now)
	tickBreath(now)
	task.delay(0.1, loop)
end

if SHOW_TEST_BUTTONS then
	task.spawn(function()
		local menu = playerGui:WaitForChild("HorizonTestMenu", 10)
		local list = menu and menu:WaitForChild("TestList", 10)
		if not list then
			return
		end
		local function button(name, text, order, onTap)
			local b = new("TextButton", {
				Name = name,
				LayoutOrder = order,
				Size = UDim2.fromOffset(90, 36),
				BackgroundColor3 = CONFIG.Dark,
				BackgroundTransparency = 0.4,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Font = CONFIG.Font,
				Text = text,
				TextSize = 22,
				TextColor3 = CONFIG.Cream,
			}, list)
			new("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
			b.Activated:Connect(function()
				onTap(b)
			end)
		end
		button("Sprint", "Sprint: off", 19, function(b)
			local on = player:GetAttribute("Sprinting") ~= true
			player:SetAttribute("Sprinting", on)
			b.Text = on and "Sprint: on" or "Sprint: off"
		end)
		button("Underwater", "Water: off", 20, function(b)
			A.testUnder = not A.testUnder
			b.Text = A.testUnder and "Water: on" or "Water: off"
		end)
	end)
end

setFill(100, 0.01)
watchHotbar()
task.delay(2, watchHotbar)
loop()
