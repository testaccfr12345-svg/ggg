local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local existing = playerGui:FindFirstChild("HorizonDryingRackUI")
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
	RackSlots = 12,
	DoubleTapTime = 0.35,
	RackTitle = "Drying Rack",
	DryInto = { raw_meat = "jerky", raw_fish = "jerky", raw_clownfish = "jerky", raw_blue_tang = "jerky", raw_damsel = "jerky", raw_sergeant_major = "jerky" },
	DryYield = { raw_meat = 4, raw_fish = 4, raw_clownfish = 4, raw_blue_tang = 4, raw_damsel = 4, raw_sergeant_major = 4 },
	JerkyItem = "jerky",
	TestDryTime = 120,
	DoneSound = "rbxassetid://100545760361878",
}
local FONT = Font.fromEnum(CONFIG.FontEnum)

local ITEM_DEFS = {
	raw_meat = { Name = "Raw Meat", Image = "" },
	raw_fish = { Name = "Raw Fish", Image = "" },
	jerky = { Name = "Jerky", Image = "" },
}

local rack = { Id = nil, Size = CONFIG.RackSlots, Slots = {}, Drying = false, TimeLeft = 0 }

local RackHooks = {}

function RackHooks.OpenRack(rackId) end

function RackHooks.MoveToRack(slot, amount) end

function RackHooks.TakeFromRack(slot, amount) end

function RackHooks.TakeJerky() end

local isOpen = false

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

local gui = new("ScreenGui", {
	Name = "HorizonDryingRackUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 11,
}, playerGui)

local host = playerGui:WaitForChild("HorizonInventoryUI"):WaitForChild("Station")
local changed = new("BindableEvent", { Name = "Changed" }, gui)

local panel = new("Frame", {
	Name = "RackPanel",
	Size = UDim2.fromOffset(463, 563),
	BackgroundColor3 = CONFIG.PanelColor,
	BackgroundTransparency = CONFIG.PanelTransparency,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
}, gui)
corner(panel, 14)

text(panel, { Name = "RackTitle", Position = UDim2.fromOffset(20, 11), Size = UDim2.fromOffset(300, 32), Text = CONFIG.RackTitle, TextSize = 42 / CONFIG.FontScale })
local rackStatus = text(panel, {
	Name = "DryingStatus",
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
	Text = "Hang raw meat or fish. 1 meat = 4 jerky.",
	TextSize = 28 / CONFIG.FontScale,
	TextTransparency = 0.4,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextYAlignment = Enum.TextYAlignment.Bottom,
})

local BUTTON_Y = 563 - 20 - 52
local takeJerkyButton = button(panel, {
	Name = "TakeJerky",
	Position = UDim2.fromOffset(20, BUTTON_Y),
	Size = UDim2.new(1, -40, 0, 52),
	BackgroundColor3 = CONFIG.Accent,
	TextColor3 = CONFIG.DarkText,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 32,
	Text = "Take jerky",
})
corner(takeJerkyButton, 12)

local function encode()
	local out = {}
	for index = 1, rack.Size do
		local entry = rack.Slots[index]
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
		rackStatus.Visible = on
		rackStatus.TextTransparency = on and 0 or 1
		return
	end
	if on and not rackStatus.Visible then
		rackStatus.TextTransparency = 1
	end
	rackStatus.Visible = true
	local t = TweenService:Create(rackStatus, TweenInfo.new(on and 0.15 or 0.12, Enum.EasingStyle.Sine, on and Enum.EasingDirection.Out or Enum.EasingDirection.In), { TextTransparency = on and 0 or 1 })
	statusTween = t
	t.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and statusTween == t and not statusShown then
			rackStatus.Visible = false
		end
	end)
	t:Play()
end

local function hasJerky()
	for index = 1, rack.Size do
		local entry = rack.Slots[index]
		if entry and entry.id == CONFIG.JerkyItem then
			return true
		end
	end
	return false
end

local function testDryCheck()
	if not SHOW_TEST_BUTTONS then
		return
	end
	local hasRaw = false
	for index = 1, rack.Size do
		local entry = rack.Slots[index]
		if entry and CONFIG.DryInto[entry.id] then
			hasRaw = true
		end
	end
	if hasRaw and not rack.Drying then
		rack.TimeLeft = CONFIG.TestDryTime
	end
	rack.Drying = hasRaw
	if not hasRaw then
		rack.TimeLeft = 0
	end
end

local function refresh()
	local used = 0
	for index = 1, rack.Size do
		if rack.Slots[index] then
			used += 1
		end
	end
	count.Text = used .. " / " .. rack.Size
	testDryCheck()
	showStatus(rack.Drying)
	rackStatus.Text = "Drying... (" .. formatTime(rack.TimeLeft) .. ")"
	local can = hasJerky()
	takeJerkyButton.Active = can
	takeJerkyButton.BackgroundColor3 = can and CONFIG.Accent or Color3.new(1, 1, 1)
	takeJerkyButton.BackgroundTransparency = can and 0 or 0.92
	takeJerkyButton.TextColor3 = can and CONFIG.DarkText or CONFIG.Text
	takeJerkyButton.TextTransparency = can and 0 or 0.5
end

local function push()
	refresh()
	if isOpen then
		host:Fire("set", encode(), rack.Size)
	end
end

local testButtons = nil

local function open(kind)
	rack.Id = kind
	RackHooks.OpenRack(kind)
	refresh()
	isOpen = true
	host:Fire("open", {
		Panel = panel,
		Home = gui,
		Size = rack.Size,
		Items = encode(),
		GridY = 92,
		GridH = 389 - 14 - 92,
		Changed = changed,
		ServerId = rack.Id,
		Put = CONFIG.DryInto,
		Hint = "raw meat or fish to dry it",
		Full = "Drying rack is full",
		DoubleTap = CONFIG.DoubleTapTime,
		ItemDefs = ITEM_DEFS,
	})
end

changed.Event:Connect(function(kind, a, b, c, d, e)
	if kind == "items" then
		table.clear(rack.Slots)
		for _, entry in ipairs(a) do
			rack.Slots[entry.i] = { id = entry.id, n = entry.n, d = entry.d }
		end
		refresh()
	elseif kind == "moved" then
		if c == "st" then
			RackHooks.MoveToRack(b, e)
		elseif a == "st" then
			RackHooks.TakeFromRack(b, e)
		end
	elseif kind == "all" then
		if a == "st" and b == CONFIG.JerkyItem then
			RackHooks.TakeJerky()
		end
	elseif kind == "closed" then
		isOpen = false
	end
end)

closeButton.Activated:Connect(function()
	host:Fire("close")
end)
takeJerkyButton.Activated:Connect(function()
	if isOpen and hasJerky() then
		host:Fire("takeId", CONFIG.JerkyItem)
	end
end)

if SHOW_TEST_BUTTONS then
	testButtons = playerGui:WaitForChild("HorizonTestMenu"):WaitForChild("TestList")
	local b = button(testButtons, {
		Name = "DryingRack",
		LayoutOrder = 8,
		Size = UDim2.fromOffset(90, 36),
		BackgroundColor3 = CONFIG.PanelColor,
		BackgroundTransparency = 0.4,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 22 / CONFIG.FontScale,
		Text = "Drying Rack",
	})
	corner(b, 8)
	b.Activated:Connect(function()
		if not isOpen then
			open("TestRack")
		end
	end)
end

local function testDryOne()
	for index = 1, rack.Size do
		local entry = rack.Slots[index]
		if entry and CONFIG.DryInto[entry.id] then
			local into = CONFIG.DryInto[entry.id]
			local yield = CONFIG.DryYield[entry.id] or 1
			entry.n -= 1
			if entry.n <= 0 then
				rack.Slots[index] = nil
			end
			for i = 1, rack.Size do
				local target = rack.Slots[i]
				if target and target.id == into then
					target.n += yield
					return
				end
			end
			for i = 1, rack.Size do
				if not rack.Slots[i] then
					rack.Slots[i] = { id = into, n = yield }
					return
				end
			end
			return
		end
	end
end

local doneSound = new("Sound", { Name = "DryDone", SoundId = CONFIG.DoneSound }, gui)
local shownTime = new("NumberValue", { Value = 0 }, gui)
local countUntil = 0
local lastTime = 0
local beat = RunService.Heartbeat:Connect(function(dt)
	if rack.Drying and rack.TimeLeft > 0 then
		rack.TimeLeft -= dt
		if rack.TimeLeft <= 0 then
			rack.TimeLeft = 0
			if SHOW_TEST_BUTTONS then
				testDryOne()
				rack.Drying = false
				if isOpen then
					doneSound:Play()
				end
				push()
			end
		end
	end
	if rack.TimeLeft > lastTime + 1 and isOpen then
		countUntil = os.clock() + 0.4
		shownTime.Value = math.min(lastTime, rack.TimeLeft)
		TweenService:Create(shownTime, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = rack.TimeLeft }):Play()
	end
	lastTime = rack.TimeLeft
	if os.clock() >= countUntil then
		shownTime.Value = rack.TimeLeft
	end
	if isOpen and rack.Drying then
		rackStatus.Text = "Drying... (" .. formatTime(shownTime.Value) .. ")"
	end
end)
gui.Destroying:Connect(function()
	beat:Disconnect()
end)

local openEvent = new("BindableEvent", { Name = "OpenDryingRack" }, gui)
local closeEvent = new("BindableEvent", { Name = "CloseDryingRack" }, gui)
local stateEvent = new("BindableEvent", { Name = "SetDryingRackState" }, gui)
openEvent.Event:Connect(function(rackId)
	if not isOpen then
		open(rackId)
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
		table.clear(rack.Slots)
		for index = 1, rack.Size do
			local entry = state.Items[index]
			if entry and entry.id and (entry.n or 0) > 0 then
				rack.Slots[index] = { id = entry.id, n = entry.n }
			end
		end
	end
	if state.Drying ~= nil then
		rack.Drying = state.Drying == true
	end
	if type(state.TimeLeft) == "number" then
		rack.TimeLeft = state.TimeLeft
	end
	push()
end)

refresh()
