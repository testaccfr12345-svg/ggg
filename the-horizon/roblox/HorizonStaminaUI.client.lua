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
	BreathRefill = 80,
	DrainWhenWalking = true,
	Sheet = "rbxassetid://100923157421399",
	LineWidth = 206,
	LineY = 19,
	BubbleY = 44,
	BubbleSize = 20,
	BubblePitch = 15.9,
	BubbleGap = 8.3,
	HeldLift = 32,
	White = Color3.fromRGB(255, 255, 255),
	Red = Color3.fromRGB(196, 85, 63),
	Drown = Color3.fromRGB(236, 150, 138),
	Cream = Color3.fromRGB(237, 232, 220),
	Dark = Color3.fromRGB(16, 21, 19),
	Font = Enum.Font.PatrickHand,
}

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

local W = CONFIG.LineWidth
local H = math.floor(W * 64 / 1024 + 0.5)
local line = new("Frame", {
	Name = "Stamina",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 1, -CONFIG.LineY),
	Size = UDim2.fromOffset(W, H),
	BackgroundTransparency = 1,
	Visible = false,
}, root)
local track = new("ImageLabel", {
	Name = "Track",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Image = CONFIG.Sheet,
	ImageRectOffset = Vector2.new(0, 0),
	ImageRectSize = Vector2.new(1024, 64),
	ImageColor3 = Color3.new(0, 0, 0),
	ImageTransparency = 1,
	ScaleType = Enum.ScaleType.Stretch,
}, line)
local fillClip = new("Frame", {
	Name = "FillClip",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
	ZIndex = 2,
}, line)
local fill = new("ImageLabel", {
	Name = "Fill",
	Size = UDim2.fromOffset(W, H),
	BackgroundTransparency = 1,
	Image = CONFIG.Sheet,
	ImageRectOffset = Vector2.new(0, 0),
	ImageRectSize = Vector2.new(1024, 64),
	ImageColor3 = CONFIG.White,
	ImageTransparency = 1,
	ScaleType = Enum.ScaleType.Stretch,
	ZIndex = 2,
}, fillClip)

local BS, BP, BG = CONFIG.BubbleSize, CONFIG.BubblePitch, CONFIG.BubbleGap
local BW, BH = math.ceil(BS + 9 * BP + BG), 40
local bubbles = new("Frame", {
	Name = "Breath",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 1, -CONFIG.BubbleY),
	Size = UDim2.fromOffset(BW, BH),
	BackgroundTransparency = 1,
	Visible = false,
}, root)
local bub = {}
for i = 1, 10 do
	local cx = (BW - (9 * BP + BG)) / 2 + (i - 1) * BP + (i > 5 and BG or 0)
	local holder = new("Frame", {
		Name = "Bubble" .. i,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(cx / BW, 0.5),
		Size = UDim2.fromScale(BS / BW, BS / BH),
		BackgroundTransparency = 1,
	}, bubbles)
	local empty = new("ImageLabel", {
		Name = "Empty",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = CONFIG.Sheet,
		ImageRectOffset = Vector2.new(512, 64),
		ImageRectSize = Vector2.new(128, 128),
		ImageColor3 = CONFIG.Cream,
		ImageTransparency = 1,
	}, holder)
	local full = new("ImageLabel", {
		Name = "Full",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = CONFIG.Sheet,
		ImageRectOffset = Vector2.new(((i - 1) % 4) * 128, 64),
		ImageRectSize = Vector2.new(128, 128),
		ImageColor3 = CONFIG.Cream,
		ImageTransparency = 1,
		ZIndex = 2,
	}, holder)
	local fullScale = new("UIScale", {}, full)
	local strokes = {}
	for k = 0, 6 do
		local angle = math.rad(k * 360 / 7 + 12 + i * 9)
		local s = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = math.deg(angle),
			Size = UDim2.fromScale(4.4 / BS, 1.8 / BS),
			BackgroundColor3 = CONFIG.Cream,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, holder)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, s)
		table.insert(strokes, { obj = s, c = math.cos(angle), s = math.sin(angle) })
	end
	bub[i] = { alive = true, holder = holder, home = holder.Position, empty = empty, full = full, scale = fullScale, strokes = strokes, shake = nil, wiggle = nil }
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
	color = 0,
	active = false,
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
	local t1 = TweenService:Create(track, TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { ImageTransparency = on and 0.62 or 1 })
	local t2 = TweenService:Create(fill, TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { ImageTransparency = on and 0 or 1 })
	if not on then
		t2.Completed:Connect(function()
			if S.token == token and not S.shown then
				line.Visible = false
			end
		end)
	end
	t1:Play()
	t2:Play()
end

local function paintColor(value)
	local k = math.clamp((CONFIG.RedBelow - value) / CONFIG.RedBelow, 0, 1)
	if math.abs(k - S.color) < 0.02 and not (k == 0 and S.color ~= 0) then
		return
	end
	S.color = k
	tween(fill, 0.12, { ImageColor3 = CONFIG.White:Lerp(CONFIG.Red, k) })
end

local function showLine(on)
	if S.shown == on then
		return
	end
	S.shown = on
	paintLine(on, on and 0.18 or 0.3)
end

local function refreshLine()
	showLine(S.active or A.shown)
end

local function lift(amount)
	if A.lift == amount then
		return
	end
	A.lift = amount
	tween(line, 0.18, { Position = UDim2.new(0.5, 0, 1, -(CONFIG.LineY + amount)) })
	tween(bubbles, 0.18, { Position = UDim2.new(0.5, 0, 1, -(CONFIG.BubbleY + amount)) })
end

local function bubbleLook(b, time)
	local a = A.shown
	tween(b.full, time, { ImageTransparency = (a and b.alive) and 0 or 1 })
	tween(b.empty, time, { ImageTransparency = (a and not b.alive) and 0.78 or 1 })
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
	refreshLine()
end

local function pop(b)
	if not b.alive then
		return
	end
	b.alive = false
	b.scale.Scale = 1
	tween(b.scale, 0.15, { Scale = 0.6 }, Enum.EasingStyle.Quad)
	tween(b.full, 0.15, { ImageTransparency = 1 }, Enum.EasingStyle.Quad)
	tween(b.empty, 0.06, { ImageTransparency = 0.78 })
	for _, st in ipairs(b.strokes) do
		st.obj.Position = UDim2.fromScale(0.5 + st.c * 7.6 / BS, 0.5 + st.s * 7.6 / BS)
		st.obj.Size = UDim2.fromScale(4.4 / BS, 1.8 / BS)
		st.obj.BackgroundTransparency = 0
	end
	task.delay(0.05, function()
		for _, st in ipairs(b.strokes) do
			tween(st.obj, 0.3, {
				Position = UDim2.fromScale(0.5 + st.c * 14.5 / BS, 0.5 + st.s * 14.5 / BS),
				Size = UDim2.fromScale(1.3 / BS, 1.8 / BS),
				BackgroundTransparency = 1,
			}, Enum.EasingStyle.Quad)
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
		tween(b.empty, 0.12, { ImageTransparency = 1 })
		b.scale.Scale = 0.2
		tween(b.scale, 0.26, { Scale = 1 }, Enum.EasingStyle.Back)
		tween(b.full, 0.15, { ImageTransparency = 0 })
	end)
end

local function setDrowning(on)
	if A.drowning == on then
		return
	end
	A.drowning = on
	StaminaHooks.OutOfAir(on)
	for i, b in ipairs(bub) do
		if b.shake then
			b.shake:Cancel()
			b.shake = nil
		end
		if b.wiggle then
			b.wiggle:Cancel()
			b.wiggle = nil
		end
		tween(b.empty, 0.35, { ImageColor3 = on and CONFIG.Drown or CONFIG.Cream })
		if on then
			local dir = i % 2 == 0 and 1 or -1
			local angle = 12 + (i * 7) % 6
			local spin = 0.2 + ((i * 37) % 90) / 1000
			local drift = 0.33 + ((i * 53) % 140) / 1000
			local dx = (((i * 29) % 7) - 3) * 0.28
			local dy = (((i * 17) % 5) - 2) * 0.35 + 0.15
			b.holder.Rotation = -angle * dir
			b.shake = TweenService:Create(b.holder, TweenInfo.new(spin, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = angle * dir })
			b.wiggle = TweenService:Create(b.holder, TweenInfo.new(drift, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
				Position = UDim2.new(b.home.X.Scale + dx / BW, 0, b.home.Y.Scale + dy / BH, 0),
			})
			local t1, t2 = b.shake, b.wiggle
			task.delay(((i * 61) % 230) / 1000, function()
				if b.shake == t1 then
					t1:Play()
				end
			end)
			task.delay(((i * 43) % 310) / 1000, function()
				if b.wiggle == t2 then
					t2:Play()
				end
			end)
		else
			tween(b.holder, 0.12, { Rotation = 0, Position = b.home })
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
			grow(bub[i], (i - A.lit - 1) * 0.04)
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
	return (player:GetAttribute("Sprinting") == true or CONFIG.DrainWhenWalking) and humanoid.MoveDirection.Magnitude > 0.1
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
	paintColor(v)
	if S.mode ~= "full" then
		S.active = true
		refreshLine()
	elseif S.hideAt and now >= S.hideAt then
		S.hideAt = nil
		S.active = false
		refreshLine()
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
	paintColor(value)
	if value < 100 then
		S.hideAt = nil
		S.active = true
		refreshLine()
	else
		S.hideAt = os.clock() + CONFIG.HideAfterFull
		task.delay(CONFIG.HideAfterFull, function()
			if S.hideAt and os.clock() >= S.hideAt then
				S.hideAt = nil
				S.active = false
				refreshLine()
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
	S.active = false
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
