local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local existing = playerGui:FindFirstChild("HorizonRainCollectorUI")
if existing then
	existing:Destroy()
end

local CONFIG = {
	Accent = Color3.fromRGB(233, 185, 73),
	Text = Color3.fromRGB(237, 232, 220),
	DarkText = Color3.fromRGB(27, 26, 20),
	Water = Color3.fromRGB(104, 178, 204),
	PanelColor = Color3.fromRGB(16, 21, 19),
	PanelTransparency = 0.32,
	FontEnum = Enum.Font.PatrickHand,
	FontScale = 1.354,
	Slots = 1,
	DoubleTapTime = 0.35,
	Title = "Rain Collector",
	CupItem = "cup_empty",
	Icons = { Water = "rbxassetid://130702319262470", Cup = "rbxassetid://119082157686558" },
}
local FONT = Font.fromEnum(CONFIG.FontEnum)

local box = { Id = nil, Size = CONFIG.Slots, Slots = {}, Water = 0, Cups = 0, MaxCups = 10 }
local isOpen = false

local stationAction = game:GetService("ReplicatedStorage"):WaitForChild("Stations"):WaitForChild("Action")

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

local function tween(object, duration, props)
	local t = TweenService:Create(object, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local gui = new("ScreenGui", {
	Name = "HorizonRainCollectorUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 11,
}, playerGui)

local host = playerGui:WaitForChild("HorizonInventoryUI"):WaitForChild("Station")
local changed = new("BindableEvent", { Name = "Changed" }, gui)

local panel = new("Frame", {
	Name = "RainCollectorPanel",
	Size = UDim2.fromOffset(463, 563),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
}, gui)
local background = new("Frame", {
	Name = "Background",
	Size = UDim2.new(1, 0, 0, 330),
	BackgroundColor3 = CONFIG.PanelColor,
	BackgroundTransparency = CONFIG.PanelTransparency,
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 0,
}, panel)
corner(background, 14)

text(panel, { Name = "RainCollectorTitle", Position = UDim2.fromOffset(20, 11), Size = UDim2.fromOffset(300, 32), Text = CONFIG.Title, TextSize = 42 / CONFIG.FontScale })
local status = text(panel, {
	Name = "RainStatus",
	Position = UDim2.fromOffset(20, 60),
	Size = UDim2.new(1, -150, 0, 30),
	TextSize = 30 / CONFIG.FontScale,
	TextColor3 = CONFIG.Accent,
	Text = "Collecting rain...",
})
local cupsLabel = text(panel, {
	Name = "Cups",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -21, 0, 63),
	Size = UDim2.fromOffset(150, 24),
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

local waterFrame = new("Frame", { Name = "Water", Position = UDim2.fromOffset(20, 104), Size = UDim2.new(1, -40, 0, 54), BackgroundTransparency = 1 }, panel)
new("ImageLabel", {
	Name = "Icon",
	Position = UDim2.fromOffset(0, 3),
	Size = UDim2.fromOffset(22, 22),
	BackgroundTransparency = 1,
	Image = CONFIG.Icons.Water,
	ImageColor3 = CONFIG.Text,
}, waterFrame)
text(waterFrame, { Name = "Label", Position = UDim2.fromOffset(28, 0), Size = UDim2.fromOffset(140, 28), Text = "Water", TextSize = 26 / CONFIG.FontScale, TextTransparency = 0.25 })
local waterValue = text(waterFrame, { Name = "Value", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(110, 28), TextSize = 26 / CONFIG.FontScale, TextXAlignment = Enum.TextXAlignment.Right, Text = "0%" })
local track = new("Frame", { Name = "Track", Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55, BorderSizePixel = 0, ClipsDescendants = true }, waterFrame)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
local fill = new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = CONFIG.Water, BorderSizePixel = 0 }, track)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
new("UIGradient", {
	Color = ColorSequence.new(Color3.fromRGB(150, 210, 228), Color3.new(1, 1, 1)),
	Rotation = 90,
}, fill)

text(panel, { Name = "CupLabel", Position = UDim2.fromOffset(20, 172), Size = UDim2.fromOffset(150, 24), Text = "Cup", TextSize = 30 / CONFIG.FontScale, TextTransparency = 0.3 })
local GRID_Y = 204
local cupHint = text(panel, {
	Name = "CupHint",
	Position = UDim2.fromOffset(110, GRID_Y),
	Size = UDim2.new(1, -130, 0, 60),
	TextSize = 26 / CONFIG.FontScale,
	TextTransparency = 0.4,
	TextWrapped = true,
	Text = "Put an empty cup here",
})

local takeButton = button(panel, {
	Name = "TakeWater",
	Position = UDim2.fromOffset(20, 280),
	Size = UDim2.new(1, -40, 0, 52),
	BackgroundColor3 = CONFIG.Accent,
	BackgroundTransparency = 0,
	TextColor3 = CONFIG.DarkText,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 32,
	Text = "Take water",
})
corner(takeButton, 12)

local ghost = new("ImageLabel", {
	Name = "CupGhost",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(46, 46),
	BackgroundTransparency = 1,
	Image = CONFIG.Icons.Cup,
	ImageColor3 = Color3.fromRGB(160, 160, 160),
	ImageTransparency = 0.6,
})

local function cupCount()
	local total = 0
	for index = 1, box.Size do
		local entry = box.Slots[index]
		if entry and entry.id == CONFIG.CupItem then
			total += entry.n
		end
	end
	return total
end

local function layout()
	local grid = panel:FindFirstChild("StationFade")
	local gridTop = grid and grid.Position.Y.Offset or GRID_Y
	local gridH = grid and grid.Size.Y.Offset or 60
	cupHint.Position = UDim2.fromOffset(20 + gridH + 16, gridTop)
	cupHint.Size = UDim2.new(1, -(56 + gridH), 0, gridH)
	local buttonY = gridTop + gridH + 20
	takeButton.Position = UDim2.fromOffset(20, buttonY)
	background.Size = UDim2.new(1, 0, 0, buttonY + 52 + 20)
	ghost.Parent = panel:FindFirstChild("StationSlot1", true) or nil
	ghost.Visible = box.Slots[1] == nil
end
local gridWatch = nil
panel.ChildAdded:Connect(function(child)
	if child.Name == "StationFade" then
		if gridWatch then
			gridWatch:Disconnect()
		end
		gridWatch = child:GetPropertyChangedSignal("Size"):Connect(layout)
		task.defer(layout)
	end
end)

local function encode()
	local out = {}
	for index = 1, box.Size do
		local entry = box.Slots[index]
		if entry then
			table.insert(out, { i = index, id = entry.id, n = entry.n, d = entry.d })
		end
	end
	return out
end

local shownWater = nil
local function refresh()
	local water = math.clamp(math.floor(box.Water + 0.5), 0, 100)
	if shownWater ~= water then
		local first = shownWater == nil
		shownWater = water
		waterValue.Text = water .. "%"
		if first then
			fill.Size = UDim2.fromScale(water / 100, 1)
		else
			tween(fill, 0.3, { Size = UDim2.fromScale(water / 100, 1) })
		end
	end
	cupsLabel.Text = box.Cups == 1 and "1 cup" or box.Cups .. " cups"
	status.Text = box.Cups >= box.MaxCups and "Full" or (box.Raining == false and "Waiting for rain..." or "Collecting rain...")
	local cups = cupCount()
	cupHint.Text = cups > 0 and "Ready - take water to fill it" or "Put an empty cup here"
	takeButton.BackgroundTransparency = (cups > 0 and box.Cups >= 1) and 0 or 0.45
	layout()
end

local function open(id, title)
	box.Id = id
	shownWater = nil
	refresh()
	isOpen = true
	host:Fire("open", {
		Panel = panel,
		Home = gui,
		Size = box.Size,
		Items = encode(),
		GridY = GRID_Y,
		GridH = 120,
		GridRows = 1,
		Changed = changed,
		ServerId = box.Id,
		Hint = "an empty cup to put it in",
		Put = { [CONFIG.CupItem] = true },
		Refuse = "Only an empty cup",
		Full = "The cup slot is full",
		DoubleTap = CONFIG.DoubleTapTime,
		ItemDefs = {},
	})
	layout()
	task.defer(layout)
end

changed.Event:Connect(function(kind, a)
	if kind == "items" then
		table.clear(box.Slots)
		for _, entry in ipairs(a) do
			box.Slots[entry.i] = { id = entry.id, n = entry.n, d = entry.d }
		end
		refresh()
	elseif kind == "closed" then
		isOpen = false
	end
end)

closeButton.Activated:Connect(function()
	host:Fire("close")
end)

local takeReadyAt = 0
takeButton.Activated:Connect(function()
	if not isOpen or os.clock() < takeReadyAt then
		return
	end
	takeReadyAt = os.clock() + 0.4
	if cupCount() <= 0 then
		host:Fire("toast", CONFIG.CupItem, "Put an empty cup in first")
		return
	end
	if box.Cups < 1 then
		host:Fire("toast", CONFIG.CupItem, "Not enough water yet")
		return
	end
	stationAction:FireServer(box.Id, "take")
	if shared.StationPredict then
		local items = {}
		local took = false
		for index = 1, box.Size do
			local e = box.Slots[index]
			if e and e.id == CONFIG.CupItem and not took then
				took = true
				items[index] = e.n > 1 and { id = e.id, n = e.n - 1 } or false
			else
				items[index] = e and { id = e.id, n = e.n, d = e.d } or false
			end
		end
		shared.StationPredict(box.Id, "take", { Cups = box.Cups - 1, Items = items })
		if shared.InvPredictGive then
			shared.InvPredictGive("cup_clean", 1)
		end
	end
end)

local openEvent = new("BindableEvent", { Name = "OpenRainCollector" }, gui)
local closeEvent = new("BindableEvent", { Name = "CloseRainCollector" }, gui)
local stateEvent = new("BindableEvent", { Name = "SetRainCollectorState" }, gui)
openEvent.Event:Connect(function(id, title)
	if not isOpen then
		open(id, title)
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
	if type(state.Water) == "number" then
		box.Water = state.Water
	end
	if type(state.Cups) == "number" then
		box.Cups = state.Cups
	end
	if type(state.MaxCups) == "number" then
		box.MaxCups = state.MaxCups
	end
	if type(state.Items) == "table" then
		table.clear(box.Slots)
		for index = 1, box.Size do
			local entry = state.Items[index]
			if entry and entry.id and (entry.n or 0) > 0 then
				box.Slots[index] = { id = entry.id, n = entry.n }
			end
		end
	end
	refresh()
	if isOpen and type(state.Items) == "table" then
		host:Fire("set", encode())
	end
end)
