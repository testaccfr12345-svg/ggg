local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local existing = playerGui:FindFirstChild("HorizonForgeUI")
if existing then
	existing:Destroy()
end

local SHOW_TEST_BUTTONS = false

local CONFIG = {
	Accent = Color3.fromRGB(233, 185, 73),
	Text = Color3.fromRGB(237, 232, 220),
	DarkText = Color3.fromRGB(27, 26, 20),
	PanelColor = Color3.fromRGB(16, 21, 19),
	PanelTransparency = 0.32,
	FontEnum = Enum.Font.PatrickHand,
	FontScale = 1.354,
	ForgeSlots = 18,
	DoubleTapTime = 0.35,
	ForgeTitle = "Refining Forge",
	TestFuelItems = { planks = true, fiber = true, coal = true },
	TestBurnTime = 16,
	DoneSound = "rbxassetid://100545760361878",
}
local FONT = Font.fromEnum(CONFIG.FontEnum)

local forge = { Id = nil, Size = CONFIG.ForgeSlots, Slots = {}, HasFuel = false, Burning = false, TimeLeft = 0 }
local isOpen = false

local stationAction = game:GetService("ReplicatedStorage"):WaitForChild("Stations"):WaitForChild("Action")

local ForgeHooks = {}

function ForgeHooks.OpenForge(forgeId) end

function ForgeHooks.MoveToForge(slot, amount) end

function ForgeHooks.TakeFromForge(slot, amount) end

function ForgeHooks.TakeAll() end

function ForgeHooks.LightFire()
	stationAction:FireServer(forge.Id, "light")
	if shared.StationPredict then
		shared.StationPredict(forge.Id, "light")
	end
end

function ForgeHooks.PutOutFire()
	stationAction:FireServer(forge.Id, "out")
	if shared.StationPredict then
		shared.StationPredict(forge.Id, "out")
	end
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

local function corner(parent, radius)
	return new("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local function text(parent, props, className)
	local label = new(className or "TextLabel", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		FontFace = FONT,
		TextColor3 = CONFIG.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
	}, parent)
	for key, value in pairs(props) do
		label[key] = value
	end
	label.TextSize = math.floor((props.TextSize or 18) * CONFIG.FontScale + 0.5)
	return label
end

local function button(parent, props)
	props.AutoButtonColor = false
	return text(parent, props, "TextButton")
end

local function tween(object, duration, props, style, direction, done)
	local t = TweenService:Create(object, TweenInfo.new(duration, style, direction), props)
	if done then
		t.Completed:Once(done)
	end
	t:Play()
	return t
end

local gui = new("ScreenGui", {
	Name = "HorizonForgeUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 11,
}, playerGui)

local host = playerGui:WaitForChild("HorizonInventoryUI"):WaitForChild("Station")
local changed = new("BindableEvent", { Name = "Changed" }, gui)

local panel = new("Frame", {
	Name = "ForgePanel",
	Size = UDim2.fromOffset(463, 563),
	BackgroundColor3 = CONFIG.PanelColor,
	BackgroundTransparency = CONFIG.PanelTransparency,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
}, gui)
corner(panel, 14)

text(panel, { Name = "ForgeTitle", Position = UDim2.fromOffset(20, 11), Size = UDim2.fromOffset(300, 32), Text = CONFIG.ForgeTitle, TextSize = 42 / CONFIG.FontScale })
local status = text(panel, {
	Name = "RefiningStatus",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 389),
	Size = UDim2.new(1, -40, 0, 32),
	TextSize = 40 / CONFIG.FontScale,
	TextColor3 = CONFIG.Accent,
	TextXAlignment = Enum.TextXAlignment.Center,
	Visible = false,
})
text(panel, { Name = "ItemsLabel", Position = UDim2.fromOffset(20, 63), Size = UDim2.fromOffset(150, 24), Text = "Items", TextSize = 30 / CONFIG.FontScale, TextTransparency = 0.3 })
local count = text(panel, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -21, 0, 63),
	Size = UDim2.fromOffset(120, 24),
	TextSize = 32 / CONFIG.FontScale,
	TextTransparency = 0.3,
	TextXAlignment = Enum.TextXAlignment.Right,
})

local closeButton = button(panel, {
	Name = "Close",
	Position = UDim2.new(1, -54, 0, 12),
	Size = UDim2.fromOffset(41, 41),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.93,
})
corner(closeButton, 18)
for _, rotation in ipairs({ 45, -45 }) do
	local line = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(3, 16),
		Rotation = rotation,
		BackgroundColor3 = CONFIG.Text,
		BorderSizePixel = 0,
	}, closeButton)
	corner(line, 2)
end

text(panel, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 0, 477),
	Size = UDim2.new(1, -40, 0, 44),
	Text = "Requires fuel to activate. Put unrefined resources in this to refine them.",
	TextSize = 28 / CONFIG.FontScale,
	TextTransparency = 0.4,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextYAlignment = Enum.TextYAlignment.Bottom,
})

local BUTTON_Y = 563 - 20 - 52
local fireButton = button(panel, {
	Name = "Fire",
	Position = UDim2.fromOffset(20, BUTTON_Y),
	Size = UDim2.new(0.5, -26, 0, 52),
	BackgroundColor3 = CONFIG.Accent,
	BackgroundTransparency = 0,
	TextColor3 = CONFIG.DarkText,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 32,
	Text = "Light fire",
})
corner(fireButton, 12)
local takeAllButton = button(panel, {
	Name = "TakeAll",
	Position = UDim2.new(0.5, 6, 0, BUTTON_Y),
	Size = UDim2.new(0.5, -26, 0, 52),
	BackgroundColor3 = CONFIG.Accent,
	BackgroundTransparency = 0,
	TextColor3 = CONFIG.DarkText,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 32,
	Text = "Take all",
})
corner(takeAllButton, 12)

local function encode()
	local out = {}
	for index = 1, forge.Size do
		local entry = forge.Slots[index]
		if entry then
			table.insert(out, { i = index, id = entry.id, n = entry.n, d = entry.d })
		end
	end
	return out
end

local function formatTime(seconds)
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local statusShown = nil
local statusTween = nil
local function showStatus(on)
	if statusShown == on then
		return
	end
	statusShown = on
	if statusTween then
		statusTween:Cancel()
		statusTween = nil
	end
	if not isOpen then
		status.Visible = on
		status.TextTransparency = on and 0 or 1
		return
	end
	if on and not status.Visible then
		status.TextTransparency = 1
	end
	status.Visible = true
	local t = nil
	t = tween(status, on and 0.15 or 0.12, { TextTransparency = on and 0 or 1 }, Enum.EasingStyle.Sine, on and Enum.EasingDirection.Out or Enum.EasingDirection.In, function(state)
		if state == Enum.PlaybackState.Completed and statusTween == t and not statusShown then
			status.Visible = false
		end
	end)
	statusTween = t
end

local function refreshState()
	showStatus(forge.Burning)
	status.Text = "Refining... (" .. formatTime(forge.TimeLeft) .. ")"
	local can = forge.HasFuel or forge.Burning
	fireButton.Active = can
	fireButton.Text = forge.Burning and "Put out fire" or (forge.HasFuel and "Light fire" or "No fuel")
	fireButton.BackgroundColor3 = can and CONFIG.Accent or Color3.new(1, 1, 1)
	fireButton.BackgroundTransparency = can and 0 or 0.92
	fireButton.TextColor3 = can and CONFIG.DarkText or CONFIG.Text
	fireButton.TextTransparency = can and 0 or 0.5
end

local function refresh()
	local used = 0
	local hasFuel = false
	for index = 1, forge.Size do
		local entry = forge.Slots[index]
		if entry then
			used += 1
			if CONFIG.TestFuelItems[entry.id] then
				hasFuel = true
			end
		end
	end
	count.Text = used .. " / " .. forge.Size
	if SHOW_TEST_BUTTONS then
		forge.HasFuel = hasFuel
		if not hasFuel then
			forge.Burning = false
		end
	end
	refreshState()
end

local testButtons = nil

local function open(kind)
	forge.Id = kind
	refresh()
	isOpen = true
	ForgeHooks.OpenForge(kind)
	host:Fire("open", {
		Panel = panel,
		Home = gui,
		Size = forge.Size,
		Items = encode(),
		GridY = 92,
		GridH = 389 - 92,
		Changed = changed,
		ServerId = forge.Id,
		Hint = "ore or fuel to put it in",
		Put = { planks = true, fiber = true, coal = true, metal_ore = true, bucket_sand = true, bucket_seawater = true },
		Full = "Forge is full",
		DoubleTap = CONFIG.DoubleTapTime,
	})
end

changed.Event:Connect(function(kind, a, b, c, d, e)
	if kind == "items" then
		table.clear(forge.Slots)
		for _, entry in ipairs(a) do
			forge.Slots[entry.i] = { id = entry.id, n = entry.n, d = entry.d }
		end
		refresh()
	elseif kind == "moved" then
		if c == "st" then
			ForgeHooks.MoveToForge(b, e)
		elseif a == "st" then
			ForgeHooks.TakeFromForge(b, e)
		end
	elseif kind == "all" then
		if a == "st" then
			ForgeHooks.TakeAll()
		end
	elseif kind == "closed" then
		isOpen = false
		refreshState()
	end
end)

closeButton.Activated:Connect(function()
	host:Fire("close")
end)
takeAllButton.Activated:Connect(function()
	if isOpen then
		host:Fire("ask", "st")
	end
end)
local fireReadyAt = 0
fireButton.Activated:Connect(function()
	if not isOpen or os.clock() < fireReadyAt then
		return
	end
	fireReadyAt = os.clock() + 0.5
	if forge.Burning then
		ForgeHooks.PutOutFire()
		if SHOW_TEST_BUTTONS then
			forge.Burning = false
		end
	elseif forge.HasFuel then
		ForgeHooks.LightFire()
		if SHOW_TEST_BUTTONS then
			forge.Burning = true
			forge.TimeLeft = CONFIG.TestBurnTime
		end
	end
	refreshState()
end)

if SHOW_TEST_BUTTONS then
	testButtons = playerGui:WaitForChild("HorizonTestMenu"):WaitForChild("TestList")
	local b = button(testButtons, {
		Name = "Forge",
		LayoutOrder = 3,
		Size = UDim2.fromOffset(90, 36),
		BackgroundColor3 = CONFIG.PanelColor,
		BackgroundTransparency = 0.4,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 22 / CONFIG.FontScale,
		Text = "Forge",
	})
	corner(b, 8)
	b.Activated:Connect(function()
		if not isOpen then
			open("TestForge")
		end
	end)
end

local doneSound = new("Sound", { Name = "RefineDone", SoundId = CONFIG.DoneSound }, gui)
local shownTime = new("NumberValue", { Value = 0 }, gui)
local countUntil = 0
local lastTime = 0
local beat = RunService.Heartbeat:Connect(function(dt)
	if forge.Burning and forge.TimeLeft > 0 then
		forge.TimeLeft -= dt
		if forge.TimeLeft <= 0 then
			forge.TimeLeft = 0
			if isOpen then
				doneSound:Play()
			end
			if SHOW_TEST_BUTTONS then
				forge.TimeLeft = CONFIG.TestBurnTime
			end
		end
	end
	if forge.TimeLeft > lastTime + 1 and isOpen then
		countUntil = os.clock() + 0.4
		shownTime.Value = math.min(lastTime, forge.TimeLeft)
		tween(shownTime, 0.4, { Value = forge.TimeLeft }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	end
	lastTime = forge.TimeLeft
	if os.clock() >= countUntil then
		shownTime.Value = forge.TimeLeft
	end
	if isOpen and forge.Burning then
		status.Text = "Refining... (" .. formatTime(shownTime.Value) .. ")"
	end
end)

local openEvent = new("BindableEvent", { Name = "OpenForge" }, gui)
local closeEvent = new("BindableEvent", { Name = "CloseForge" }, gui)
local stateEvent = new("BindableEvent", { Name = "SetForgeState" }, gui)
openEvent.Event:Connect(function(forgeId)
	if not isOpen then
		open(forgeId)
	end
end)
closeEvent.Event:Connect(function()
	if isOpen then
		host:Fire("close")
	end
end)
stateEvent.Event:Connect(function(state)
	if type(state) ~= "table" then
		return
	end
	if type(state.Items) == "table" then
		table.clear(forge.Slots)
		for index = 1, forge.Size do
			local entry = state.Items[index]
			if entry and entry.id and (entry.n or 0) > 0 then
				forge.Slots[index] = { id = entry.id, n = entry.n }
			end
		end
	end
	if state.HasFuel ~= nil then
		forge.HasFuel = state.HasFuel == true
	end
	if state.Burning ~= nil then
		forge.Burning = state.Burning == true
	end
	if type(state.TimeLeft) == "number" then
		forge.TimeLeft = state.TimeLeft
	end
	refresh()
	if isOpen and type(state.Items) == "table" then
		host:Fire("set", encode(), forge.Size)
	end
end)

gui.Destroying:Connect(function()
	beat:Disconnect()
end)

refresh()
