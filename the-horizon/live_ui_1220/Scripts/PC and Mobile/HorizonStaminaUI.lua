local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("HorizonStaminaUI")
if old then
	old:Destroy()
end

local SHOW_TEST_BUTTONS = false

local CONFIG = {
	DrainPerSecond = 10,
	RegenPerSecond = 20,
	RegenWhenEmpty = 14,
	WaitAfterStop = 0.4,
	WaitAfterEmpty = 0.6,
	HideAfterFull = 0.7,
	RedBelow = 25,
	DrainWhenWalking = true,
	Sheet = "rbxassetid://100923157421399",
	LineWidth = 206,
	LineY = 19,
	HeldLift = 32,
	White = Color3.fromRGB(255, 255, 255),
	Red = Color3.fromRGB(196, 85, 63),
	Cream = Color3.fromRGB(237, 232, 220),
	Dark = Color3.fromRGB(16, 21, 19),
	Font = Enum.Font.PatrickHand,
}

local StaminaHooks = {}

function StaminaHooks.Exhausted(isOut) end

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

local root = new("Frame", {
	Name = "Stamina",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -80),
	Size = UDim2.fromOffset(CONFIG.LineWidth, 90),
	BackgroundTransparency = 1,
}, gui)
local rootScale = new("UIScale", {}, root)

local W = CONFIG.LineWidth
local H = math.floor(W * 64 / 1024 + 0.5)
local line = new("Frame", {
	Name = "Line",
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
	external = true,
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
	showLine(S.active or player:GetAttribute("BreathShowing") == true)
end

local function lift(amount)
	if S.lift == amount then
		return
	end
	S.lift = amount
	tween(line, 0.18, { Position = UDim2.new(0.5, 0, 1, -(CONFIG.LineY + amount)) })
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

local hotbarWatch = {}
local function place()
	local inventory = playerGui:FindFirstChild("HorizonInventoryUI")
	local group = inventory and inventory:FindFirstChild("HotbarGroup")
	local scale = gui.AbsoluteSize.Y / 414 * 0.73
	local top = gui.AbsoluteSize.Y - 70
	local x = gui.AbsoluteSize.X / 2
	if group and group.AbsoluteSize.Y > 0 then
		scale = group.AbsoluteSize.Y / 62
		top = group.AbsolutePosition.Y - gui.AbsolutePosition.Y
		x = group.AbsolutePosition.X + group.AbsoluteSize.X / 2 - gui.AbsolutePosition.X
	end
	rootScale.Scale = scale
	root.Position = UDim2.new(0, math.floor(x + 0.5), 0, math.floor(top + 0.5))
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
player:GetAttributeChangedSignal("BreathShowing"):Connect(refreshLine)

player.CharacterAdded:Connect(function()
	S.out = false
	S.v = 100
	S.mode = "full"
	S.hideAt = nil
	player:SetAttribute("Exhausted", false)
	setFill(100, 0.01)
	S.active = false
	refreshLine()
end)

local function loop()
	tickStamina(os.clock())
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
	end)
end

local LAGS = { rest = 0, rate = 0, at = os.clock(), ray = RaycastParams.new() }
LAGS.ray.FilterType = Enum.RaycastFilterType.Exclude
function LAGS.use(character)
	if character:GetAttribute("AdrenalineSurge") == true then
		return 0
	end
	return character:GetAttribute("IronLungs") == true and 0.4 or 1
end
function LAGS.server()
	local s = tonumber(player:GetAttribute("Stamina"))
	if not s then
		return
	end
	if not LAGS.v then
		LAGS.v = s
		return
	end
	local target = math.clamp(s + LAGS.rate * (player:GetNetworkPing() * 0.5 + 0.05), 0, 100)
	local err = target - LAGS.v
	LAGS.v = math.abs(err) > 6 and target or LAGS.v + err * 0.35
end
function LAGS.step()
	local now = os.clock()
	local dt = math.min(0.5, now - LAGS.at)
	LAGS.at = now
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not LAGS.v or not humanoid or not root or humanoid.Health <= 0 then
		LAGS.rate = 0
		return
	end
	local v = root.AssemblyLinearVelocity
	local swimming = humanoid:GetState() == Enum.HumanoidStateType.Swimming
	if not swimming then
		LAGS.ray.FilterDescendantsInstances = { character }
		local floor = workspace:Raycast(root.Position, Vector3.new(0, -6, 0), LAGS.ray)
		if floor and not floor.Instance:IsA("Terrain") then
			v -= floor.Instance:GetVelocityAtPosition(floor.Position)
		end
	end
	local moving = not humanoid.Sit and (swimming and v.Magnitude or Vector3.new(v.X, 0, v.Z).Magnitude) > 2
	local cap = 100 * math.clamp(tonumber(player:GetAttribute("StaminaCap")) or 1, 0, 1)
	local was = LAGS.v
	if LAGS.v > cap then
		LAGS.v = math.max(cap, LAGS.v - 10 * dt)
	end
	local out = player:GetAttribute("Exhausted") == true
	if not out and humanoid.WalkSpeed >= 20 and moving and not character:GetAttribute("Grappled") then
		LAGS.v = math.max(0, LAGS.v - 10 * dt * LAGS.use(character))
		LAGS.rest = now + (LAGS.v <= 0 and 2 or 0.4)
	elseif now >= LAGS.rest and LAGS.v < cap then
		LAGS.v = math.min(cap, LAGS.v + (out and 14 or 20) * dt)
	end
	LAGS.rate = dt > 0 and (LAGS.v - was) / dt or 0
	local shown = math.floor(LAGS.v + 0.5)
	if shown ~= LAGS.shown then
		LAGS.shown = shown
		setStaminaEvent:Fire(shown)
	end
end
function LAGS.hook(character)
	LAGS.v = 100
	LAGS.rest = 0
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	humanoid.StateChanged:Connect(function(old, new)
		local S = Enum.HumanoidStateType
		if new ~= S.Jumping or not LAGS.v or humanoid.Health <= 0 or not (old == S.Running or old == S.RunningNoPhysics or old == S.Landed or old == S.Swimming) then
			return
		end
		local now = os.clock()
		if old == S.Swimming then
			if now - (LAGS.waterJump or 0) < 1 then
				return
			end
			LAGS.waterJump = now
		end
		LAGS.v = math.max(0, LAGS.v - 10 * LAGS.use(character))
		LAGS.rest = math.max(LAGS.rest, now + 0.4)
	end)
end
player.CharacterAdded:Connect(LAGS.hook)
if player.Character then
	task.spawn(LAGS.hook, player.Character)
end
player:GetAttributeChangedSignal("Stamina"):Connect(LAGS.server)
player:GetAttributeChangedSignal("Exhausted"):Connect(function()
	if player:GetAttribute("Exhausted") == true then
		LAGS.rest = math.max(LAGS.rest, os.clock() + 2 - player:GetNetworkPing() * 0.5)
	end
end)
LAGS.server()
task.spawn(function()
	while gui.Parent do
		LAGS.step()
		task.wait(0.1)
	end
end)

setFill(100, 0.01)
watchHotbar()
task.delay(2, watchHotbar)
loop()
