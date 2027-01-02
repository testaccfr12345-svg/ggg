local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local existing = playerGui:FindFirstChild("HorizonCropPlotUI")
if existing then
	existing:Destroy()
end

local SHOW_TEST_BUTTONS = false

local CONFIG = {
	Accent = Color3.fromRGB(233, 185, 73),
	Text = Color3.fromRGB(237, 232, 220),
	DarkText = Color3.fromRGB(27, 26, 20),
	Coral = Color3.fromRGB(244, 164, 124),
	Low = Color3.fromRGB(196, 85, 63),
	PanelColor = Color3.fromRGB(16, 21, 19),
	PanelTransparency = 0.32,
	FontEnum = Enum.Font.PatrickHand,
	FontScale = 1.354,
	PlotSlots = 21,
	WaterSlot = 21,
	DoubleTapTime = 0.35,
	PlotTitle = "Crop Plot",
	MaxWater = 200,
	WaterItem = "bucket_seawater",
	WaterPerCup = 100,
	PlotItems = { carrot_seeds = true, potato_seeds = true, wheat_seeds = true, fertilizer = true, bucket_seawater = true },
	Icons = { Water = "rbxassetid://130702319262470", Fertilizer = "rbxassetid://79840989348951", Bucket = "rbxassetid://97882506747401" },
	Stages = {
		carrot_seeds = { "rbxassetid://82989312491076", "rbxassetid://140252123603113", "rbxassetid://111242750721925" },
		potato_seeds = { "rbxassetid://80751593222607", "rbxassetid://127287307790220", "rbxassetid://92294764009544", "rbxassetid://78055544593267" },
		wheat_seeds = { "rbxassetid://72739257254088", "rbxassetid://75863333592801", "rbxassetid://102901700898846", "rbxassetid://140441067731025", "rbxassetid://119514302027055" },
	},
	TestWaterUse = 1,
	TestFertilizerUse = 0.5,
	TestFertilizerPerItem = 50,
	TestCropTime = 20,
	TestCrop = "carrot",
}
local FONT = Font.fromEnum(CONFIG.FontEnum)

local ITEM_DEFS = {}

local plot = { Id = nil, Size = CONFIG.PlotSlots, Slots = {}, Spots = {}, Water = 0, Fertilizer = 0, Grow = 0, Growing = 0, Ripe = 0 }
local isOpen = false

local stationAction = game:GetService("ReplicatedStorage"):WaitForChild("Stations"):WaitForChild("Action")

local CropHooks = {}

function CropHooks.OpenPlot(plotId) end

function CropHooks.MoveToPlot(slot, amount) end

function CropHooks.TakeFromPlot(slot, amount) end

function CropHooks.TakeAll() end

function CropHooks.AddWater()
	stationAction:FireServer(plot.Id, "water")
	if shared.StationPredict and plot.Water < CONFIG.MaxWater then
		local items = {}
		for index = 1, plot.Size do
			local e = plot.Slots[index]
			items[index] = e and { id = e.id, n = e.n } or false
		end
		local pail = items[CONFIG.WaterSlot]
		if pail and pail.id == CONFIG.WaterItem then
			items[CONFIG.WaterSlot] = { id = "wooden_bucket", n = 1 }
		end
		shared.StationPredict(plot.Id, "water", { Water = math.min(CONFIG.MaxWater, plot.Water + CONFIG.WaterPerCup), Items = items })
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
	Name = "HorizonCropPlotUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 11,
}, playerGui)

local host = playerGui:WaitForChild("HorizonInventoryUI"):WaitForChild("Station")
local changed = new("BindableEvent", { Name = "Changed" }, gui)

local PANEL_H = 470
local panel = new("Frame", {
	Name = "CropPlotPanel",
	Size = UDim2.fromOffset(463, 563),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
}, gui)
local background = new("Frame", {
	Name = "Background",
	Size = UDim2.new(1, 0, 0, PANEL_H),
	BackgroundColor3 = CONFIG.PanelColor,
	BackgroundTransparency = CONFIG.PanelTransparency,
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 0,
}, panel)
corner(background, 14)

text(panel, { Name = "CropPlotTitle", Position = UDim2.fromOffset(20, 11), Size = UDim2.fromOffset(300, 32), Text = CONFIG.PlotTitle, TextSize = 42 / CONFIG.FontScale })
local status = text(panel, {
	Name = "CropStatus",
	Position = UDim2.fromOffset(20, 60),
	Size = UDim2.new(1, -150, 0, 30),
	TextSize = 30 / CONFIG.FontScale,
	TextColor3 = CONFIG.Accent,
	Visible = false,
})
local itemsLabel = text(panel, { Name = "ItemsLabel", Position = UDim2.fromOffset(20, 63), Size = UDim2.fromOffset(150, 24), Text = "Items", TextSize = 30 / CONFIG.FontScale, TextTransparency = 0.3 })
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

local STATS_Y = 246
local function makeStat(name, label, position)
	local frame = new("Frame", { Name = name, Position = position, Size = UDim2.new(0.5, -31, 0, 40), BackgroundTransparency = 1 }, panel)
	local hasIcon = CONFIG.Icons[name] ~= ""
	new("ImageLabel", {
		Name = "Icon",
		Position = UDim2.fromOffset(0, 3),
		Size = UDim2.fromOffset(22, 22),
		BackgroundTransparency = 1,
		Image = CONFIG.Icons[name],
		ImageColor3 = CONFIG.Text,
		Visible = hasIcon,
	}, frame)
	text(frame, { Name = "Label", Position = UDim2.fromOffset(hasIcon and 28 or 0, 0), Size = UDim2.fromOffset(140, 28), Text = label, TextSize = 26 / CONFIG.FontScale, TextTransparency = 0.25 })
	local value = text(frame, { Name = "Value", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(110, 28), TextSize = 26 / CONFIG.FontScale, TextXAlignment = Enum.TextXAlignment.Right })
	local track = new("Frame", { Name = "Track", Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55, BorderSizePixel = 0 }, frame)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
	local fill = new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = CONFIG.Text, BorderSizePixel = 0 }, track)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	return { Frame = frame, Value = value, Fill = fill, Shown = nil }
end
local stats = {
	Water = makeStat("Water", "Water", UDim2.fromOffset(20, STATS_Y)),
	Fertilizer = makeStat("Fertilizer", "Fertilizer", UDim2.new(0.5, 11, 0, STATS_Y)),
}

local BUTTON_Y = PANEL_H - 20 - 52
local waterButton = button(panel, {
	Name = "AddWater",
	Position = UDim2.fromOffset(20, BUTTON_Y),
	Size = UDim2.new(0.5, -26, 0, 52),
	BackgroundColor3 = CONFIG.Accent,
	BackgroundTransparency = 0,
	TextColor3 = CONFIG.DarkText,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 32,
	Text = "Add water",
})
corner(waterButton, 12)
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

local ghost = new("ImageLabel", {
	Name = "WaterGhost",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(46, 46),
	BackgroundTransparency = 1,
	Image = CONFIG.Icons.Bucket,
	ImageColor3 = Color3.fromRGB(160, 160, 160),
	ImageTransparency = 0.6,
})
local marks = {}
for i = 1, CONFIG.WaterSlot - 1 do
	local track = new("Frame", {
		Name = "GrowBar",
		Position = UDim2.new(0, 8, 1, -9),
		Size = UDim2.new(1, -16, 0, 3),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		ZIndex = 4,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
	local fill = new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = CONFIG.Text, BorderSizePixel = 0, ZIndex = 4 }, track)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	local ring = new("Frame", { Name = "RipeRing", Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), BackgroundTransparency = 1 })
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, ring)
	new("UIStroke", { Color = CONFIG.Accent, Thickness = 2, Transparency = 0.25, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)
	marks[i] = { Track = track, Fill = fill, Ring = ring }
end

local seedOf = {}
for id, list in pairs(CONFIG.Stages) do
	for _, image in ipairs(list) do
		seedOf[image] = id
	end
end
local ITEMS = require(game:GetService("ReplicatedStorage"):WaitForChild("Inventory"):WaitForChild("Items")).ITEMS
for id in pairs(CONFIG.Stages) do
	local crop = ITEMS[id:gsub("_seeds$", "")]
	if crop then
		seedOf[crop.Image] = id
	end
end
local watched = {}
local function stageArt(i, slot)
	local pic = slot and slot:FindFirstChild("ImageLabel")
	local e, v = plot.Slots[i], plot.Spots[i]
	local key = e and (CONFIG.Stages[e.id] and e.id or e.id .. "_seeds")
	local art = pic and v and CONFIG.Stages[key]
	if not art or seedOf[pic.Image] ~= key or (v == 100) == (key == e.id) then
		return
	end
	local want = v == 100 and art[#art] or art[math.min(#art - 1, 1 + math.floor(v % 1000 / 100 * (#art - 1)))]
	if pic.Image ~= want then
		pic.Image = want
	end
	if not watched[pic] then
		watched[pic] = true
		pic:GetPropertyChangedSignal("Image"):Connect(function()
			stageArt(i, slot)
		end)
	end
end

local function placeGhost()
	ghost.Parent = panel:FindFirstChild("StationSlot" .. CONFIG.WaterSlot, true) or nil
	ghost.Visible = plot.Slots[CONFIG.WaterSlot] == nil
	for i, m in ipairs(marks) do
		local slot = panel:FindFirstChild("StationSlot" .. i, true)
		local v = slot and plot.Slots[i] and plot.Spots[i]
		local growing = v ~= nil and v ~= 100
		if growing and m.Track.Parent ~= slot then
			m.Fill.Size = UDim2.fromScale(v % 1000 / 100, 1)
		elseif growing then
			tween(m.Fill, 0.15, { Size = UDim2.fromScale(v % 1000 / 100, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		end
		m.Fill.BackgroundColor3 = growing and v >= 1000 and CONFIG.Coral or CONFIG.Text
		m.Track.Parent = growing and slot or nil
		m.Ring.Parent = v == 100 and slot or nil
		stageArt(i, slot)
	end
end

local function layout()
	local grid = panel:FindFirstChild("StationFade")
	local gridBottom = grid and (grid.Position.Y.Offset + grid.Size.Y.Offset) or (STATS_Y - 18)
	local statsY = gridBottom + 16
	stats.Water.Frame.Position = UDim2.fromOffset(20, statsY)
	stats.Fertilizer.Frame.Position = UDim2.new(0.5, 11, 0, statsY)
	local buttonY = statsY + 40 + 16
	waterButton.Position = UDim2.fromOffset(20, buttonY)
	takeAllButton.Position = UDim2.new(0.5, 6, 0, buttonY)
	background.Size = UDim2.new(1, 0, 0, buttonY + 52 + 20)
	placeGhost()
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
	for index = 1, plot.Size do
		local entry = plot.Slots[index]
		if entry then
			table.insert(out, { i = index, id = entry.id, n = entry.n, d = entry.d })
		end
	end
	return out
end

local function amountOf(id)
	local total = 0
	for index = 1, plot.Size do
		local entry = plot.Slots[index]
		if entry and entry.id == id then
			total += entry.n
		end
	end
	return total
end

local statusShown = nil
local statusTween = nil
local function showStatus(on)
	if statusShown == on then
		return
	end
	statusShown = on
	itemsLabel.Visible = not on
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

local function paintStat(stat, value, max, label)
	local whole = math.floor(math.clamp(value, 0, max) + 0.5)
	if stat.Shown == whole then
		return
	end
	stat.Shown = whole
	stat.Value.Text = label(whole)
	local f = whole / max
	stat.Fill.BackgroundColor3 = f <= 0.1 and CONFIG.Low or f <= 0.3 and CONFIG.Accent or CONFIG.Text
	tween(stat.Fill, 0.15, { Size = UDim2.fromScale(f, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
end

local function refreshState()
	paintStat(stats.Water, plot.Water, CONFIG.MaxWater, function(v)
		return v .. "/" .. CONFIG.MaxWater
	end)
	paintStat(stats.Fertilizer, plot.Fertilizer, 100, function(v)
		return v .. "%"
	end)
	showStatus(plot.Growing > 0 or plot.Ripe > 0)
	if plot.Growing > 0 and plot.Water <= 0 then
		status.Text = "Needs water - crops are wilting"
		status.TextColor3 = CONFIG.Coral
	elseif plot.Growing > 0 then
		status.Text = "Growing..."
		status.TextColor3 = CONFIG.Accent
	else
		status.Text = "Ready to harvest"
		status.TextColor3 = CONFIG.Accent
	end
end

local function refresh()
	local used = 0
	for index = 1, plot.Size do
		if plot.Slots[index] and index ~= CONFIG.WaterSlot then
			used += 1
		end
	end
	count.Text = used .. " / " .. plot.Size - 1
	placeGhost()
	refreshState()
end

local testButtons = nil

local function open(kind)
	plot.Id = kind
	refresh()
	isOpen = true
	CropHooks.OpenPlot(kind)
	host:Fire("open", {
		Panel = panel,
		Home = gui,
		Size = plot.Size,
		Items = encode(),
		GridY = 92,
		GridH = 420,
		GridRows = 4,
		Columns = 5,
		Cap = 1,
		Reserved = { Slot = CONFIG.WaterSlot, Id = CONFIG.WaterItem },
		Changed = changed,
		ServerId = plot.Id,
		Hint = "seeds to plant them",
		Put = CONFIG.PlotItems,
		Refuse = "Only seeds or fertilizer",
		Full = "Crop plot is full",
		DoubleTap = CONFIG.DoubleTapTime,
		ItemDefs = ITEM_DEFS,
	})
	layout()
	task.defer(layout)
end

changed.Event:Connect(function(kind, a, b, c, d, e)
	if kind == "items" then
		local old = table.clone(plot.Slots)
		table.clear(plot.Slots)
		for _, entry in ipairs(a) do
			plot.Slots[entry.i] = { id = entry.id, n = entry.n, d = entry.d }
		end
		local was, spots, free = plot.Spots, {}, {}
		for i, o in pairs(old) do
			if plot.Slots[i] and plot.Slots[i].id == o.id then
				spots[i] = was[i]
			elseif was[i] then
				free[i] = o.id
			end
		end
		for i, e in pairs(plot.Slots) do
			if not (old[i] and old[i].id == e.id) then
				for j, id in pairs(free) do
					if id == e.id then
						spots[i] = was[j]
						free[j] = nil
						break
					end
				end
			end
		end
		plot.Spots = spots
		refresh()
	elseif kind == "moved" then
		if c == "st" then
			CropHooks.MoveToPlot(b, e)
		elseif a == "st" then
			CropHooks.TakeFromPlot(b, e)
		end
	elseif kind == "all" then
		if a == "st" then
			CropHooks.TakeAll()
		end
	elseif kind == "spent" then
		if a == CONFIG.WaterItem then
			if b then
				CropHooks.AddWater()
				if SHOW_TEST_BUTTONS then
					plot.Water = math.min(CONFIG.MaxWater, plot.Water + CONFIG.WaterPerCup)
					refreshState()
				end
			else
				host:Fire("toast", CONFIG.WaterItem, "You need a Clean Water Cup")
			end
		end
	elseif kind == "closed" then
		isOpen = false
		refreshState()
		placeGhost()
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
local waterReadyAt = 0
waterButton.Activated:Connect(function()
	if not isOpen or os.clock() < waterReadyAt then
		return
	end
	waterReadyAt = os.clock() + 0.5
	if plot.Water >= CONFIG.MaxWater then
		host:Fire("toast", CONFIG.WaterItem, "It's already full of water")
		return
	end
	CropHooks.AddWater()
end)

if SHOW_TEST_BUTTONS then
	testButtons = playerGui:WaitForChild("HorizonTestMenu"):WaitForChild("TestList")
	local b = button(testButtons, {
		Name = "CropPlot",
		LayoutOrder = 14,
		Size = UDim2.fromOffset(90, 36),
		BackgroundColor3 = CONFIG.PanelColor,
		BackgroundTransparency = 0.4,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 22 / CONFIG.FontScale,
		Text = "Crop Plot",
	})
	corner(b, 8)
	b.Activated:Connect(function()
		if not isOpen then
			open("TestCropPlot")
		end
	end)
end

function plot.TakeOne(id)
	for index = 1, plot.Size do
		local entry = plot.Slots[index]
		if entry and entry.id == id then
			entry.n -= 1
			if entry.n <= 0 then
				plot.Slots[index] = nil
			end
			return true
		end
	end
	return false
end

function plot.AddOne(id)
	for index = 1, plot.Size do
		local entry = plot.Slots[index]
		if entry and entry.id == id then
			entry.n += 1
			return true
		end
	end
	for index = 1, plot.Size do
		if not plot.Slots[index] then
			plot.Slots[index] = { id = id, n = 1 }
			return true
		end
	end
	return false
end

function plot.Push()
	if isOpen then
		host:Fire("set", encode(), plot.Size)
	end
	refresh()
end

local beat = RunService.Heartbeat:Connect(function(dt)
	if not SHOW_TEST_BUTTONS then
		return
	end
	if plot.Fertilizer <= CONFIG.TestFertilizerPerItem and amountOf("fertilizer") > 0 then
		plot.TakeOne("fertilizer")
		plot.Fertilizer = math.min(100, plot.Fertilizer + CONFIG.TestFertilizerPerItem)
		plot.Push()
	end
	if amountOf("seeds") > 0 and plot.Water > 0 and plot.Fertilizer > 0 then
		plot.Water = math.max(0, plot.Water - CONFIG.TestWaterUse * dt)
		plot.Fertilizer = math.max(0, plot.Fertilizer - CONFIG.TestFertilizerUse * dt)
		plot.Grow += dt
		if plot.Grow >= CONFIG.TestCropTime then
			plot.Grow = 0
			if plot.AddOne(CONFIG.TestCrop) then
				plot.Push()
			end
		end
		refreshState()
	end
end)

local openEvent = new("BindableEvent", { Name = "OpenCropPlot" }, gui)
local closeEvent = new("BindableEvent", { Name = "CloseCropPlot" }, gui)
local stateEvent = new("BindableEvent", { Name = "SetCropPlotState" }, gui)
openEvent.Event:Connect(function(plotId)
	if not isOpen then
		open(plotId)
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
		table.clear(plot.Slots)
		for index = 1, plot.Size do
			local entry = state.Items[index]
			if entry and entry.id and (entry.n or 0) > 0 then
				plot.Slots[index] = { id = entry.id, n = entry.n }
			end
		end
	end
	if type(state.Water) == "number" then
		plot.Water = state.Water
	end
	if type(state.Fertilizer) == "number" then
		plot.Fertilizer = state.Fertilizer
	end
	plot.Growing = type(state.Growing) == "number" and state.Growing or 0
	plot.Ripe = type(state.Ripe) == "number" and state.Ripe or 0
	table.clear(plot.Spots)
	if type(state.Spots) == "string" then
		local i = 0
		for v in (state.Spots .. ","):gmatch("([^,]*),") do
			i += 1
			plot.Spots[i] = tonumber(v)
		end
	end
	refresh()
	if isOpen and type(state.Items) == "table" then
		host:Fire("set", encode(), plot.Size)
	end
end)

gui.Destroying:Connect(function()
	beat:Disconnect()
end)

layout()
refresh()
