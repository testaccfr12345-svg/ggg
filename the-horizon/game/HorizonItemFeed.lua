local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local SHOW_TEST_BUTTONS = false

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local existing = playerGui:FindFirstChild("HorizonItemFeed")
if existing then
	existing:Destroy()
end

local CONFIG = {
	Added = Color3.fromRGB(237, 232, 220),
	Removed = Color3.fromRGB(224, 122, 110),
	Shadow = Color3.fromRGB(24, 19, 15),
	FontEnum = Enum.Font.PatrickHand,
	FontScale = 1.354,
	TextSize = 16,
	IconSize = 16,
	LetterSpacing = 0.6,
	Left = 18,
	Bottom = 79,
	LineHeight = 25,
	MaxLines = 3,
	RankAlpha = { 1, 0.7, 0.4 },
	ShowTime = 2,
	FadeInTime = 0.18,
	FadeOutTime = 0.25,
	MoveTime = 0.18,
	DesignWidth = 896,
	DesignHeight = 414,
	Icons = {
		Wood = "",
		Planks = "rbxassetid://78387750873126",
		Stone = "rbxassetid://127351259030040",
		Thatch = "",
		Fiber = "rbxassetid://85899584797851",
		Rope = "rbxassetid://94728420315409",
		Leaves = "rbxassetid://94252892154991",
		Scrap = "rbxassetid://123247338574784",
		Plastic = "rbxassetid://126538877519520",
		Nails = "rbxassetid://100720163739756",
		Hide = "rbxassetid://137106848150031",
	},
}

local TEST_ITEMS = { "Planks", "Stone", "Leaves" }

local FONT = Font.fromEnum(CONFIG.FontEnum)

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

local function spaced(str, px)
	local gap = '<font size="' .. math.max(1, math.floor(px * CONFIG.FontScale / 0.24 + 0.5)) .. '"> </font>'
	local chars = {}
	for _, code in utf8.codes(str) do
		table.insert(chars, utf8.char(code))
	end
	return table.concat(chars, gap)
end

local gui = new("ScreenGui", {
	Name = "HorizonItemFeed",
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 15,
}, playerGui)

local stage = new("Frame", {
	Name = "Stage",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.fromOffset(CONFIG.DesignWidth, CONFIG.DesignHeight),
	BackgroundTransparency = 1,
}, gui)
local stageScale = new("UIScale", {}, stage)

local function updateScale()
	local size = gui.AbsoluteSize
	if size.X < 1 or size.Y < 1 then
		return
	end
	local sc = math.min(size.X / CONFIG.DesignWidth, size.Y / CONFIG.DesignHeight)
	stageScale.Scale = sc
	stage.Size = UDim2.fromOffset(size.X / sc, size.Y / sc)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)
updateScale()

local lines = {}

local feedColumn = new("Frame", {
	Name = "FeedColumn",
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, CONFIG.Left, 1, -CONFIG.Bottom),
	Size = UDim2.fromOffset(0, 0),
	BackgroundTransparency = 1,
}, gui)
local feedScale = new("UIScale", {}, feedColumn)
local tune = { X = CONFIG.Left, Y = CONFIG.Bottom, S = 100 }
local function placeFeed()
	local size = gui.AbsoluteSize
	local input = game:GetService("UserInputService")
	local pc = input.KeyboardEnabled and not input.TouchEnabled
	pcall(function()
		pc = input.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	end)
	local s = pc and math.clamp(math.min(size.X / 1280, size.Y / 720), 0.75, 2.5) * 2 or 1
	feedScale.Scale = s * (tune.S / 100)
	feedColumn.Position = UDim2.new(0, tune.X, 1, -(tune.Y + 63 * (s - 1) + (pc and 15 * s or 0)))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeFeed)
placeFeed()

local function applyLine(line)
	local alpha = line.Fade.Value * line.RankAlpha.Value
	line.Label.TextTransparency = 1 - alpha
	line.Icon.ImageTransparency = 1 - alpha
	line.Shadow.Transparency = 1 - 0.6 * alpha
end

local MOVE = TweenInfo.new(CONFIG.MoveTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function layout()
	for index, line in ipairs(lines) do
		local position = UDim2.new(0, 0, 0, -(index - 1) * CONFIG.LineHeight)
		local rankAlpha = CONFIG.RankAlpha[index] or 0
		if line.Placed then
			if line.Rank ~= index then
				TweenService:Create(line.Frame, MOVE, { Position = position }):Play()
				TweenService:Create(line.RankAlpha, MOVE, { Value = rankAlpha }):Play()
			end
		else
			line.Placed = true
			line.Frame.Position = position + UDim2.fromOffset(0, 10)
			line.RankAlpha.Value = rankAlpha
			TweenService:Create(line.Frame, MOVE, { Position = position }):Play()
		end
		line.Rank = index
		applyLine(line)
	end
end

local function setText(line)
	local sign = line.Amount > 0 and "+" or "-"
	line.Label.Text = spaced(sign .. math.abs(line.Amount) .. " " .. line.Item, CONFIG.LetterSpacing)
end

local function removeLine(line, pushed)
	local index = table.find(lines, line)
	if index then
		table.remove(lines, index)
	end
	line.Removed = true
	if line.Tween then
		line.Tween:Cancel()
	end
	local out = TweenService:Create(line.Fade, TweenInfo.new(CONFIG.FadeOutTime, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Value = 0 })
	line.Tween = out
	out.Completed:Once(function()
		line.Frame:Destroy()
	end)
	out:Play()
	if pushed then
		TweenService:Create(line.Frame, TweenInfo.new(CONFIG.FadeOutTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(0, 0, 0, -CONFIG.MaxLines * CONFIG.LineHeight),
		}):Play()
	end
	layout()
end

local function startTimer(line)
	line.Token += 1
	local token = line.Token
	task.delay(CONFIG.ShowTime, function()
		if line.Token == token and not line.Removed then
			removeLine(line)
		end
	end)
end

local function makeLine(item, amount)
	local color = amount > 0 and CONFIG.Added or CONFIG.Removed
	local frame = new("Frame", {
		Name = "Line",
		AnchorPoint = Vector2.new(0, 1),
		Size = UDim2.fromOffset(0, CONFIG.LineHeight),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
	}, feedColumn)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, frame)
	local iconId = CONFIG.Icons[item] or ""
	local icon = new("ImageLabel", {
		Name = "Icon",
		LayoutOrder = 1,
		Size = UDim2.fromOffset(CONFIG.IconSize, CONFIG.IconSize),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		Image = iconId,
		ImageColor3 = Color3.new(1, 1, 1),
		ImageTransparency = 1,
		Visible = iconId ~= "",
	}, frame)
	local label = new("TextLabel", {
		Name = "Text",
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, CONFIG.LineHeight),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		FontFace = FONT,
		TextSize = math.floor(CONFIG.TextSize * CONFIG.FontScale + 0.5),
		TextColor3 = color,
		TextTransparency = 1,
		RichText = true,
		Text = "",
	}, frame)
	local shadow = new("UIShadow", {
		Mode = Enum.ApplyShadowMode.Text,
		Color = CONFIG.Shadow,
		Offset = UDim2.fromOffset(0, 2),
		BlurRadius = UDim.new(0, 3),
		Transparency = 1,
	}, label)
	local fade = new("NumberValue", { Value = 0 }, frame)
	local rankAlpha = new("NumberValue", { Value = 1 }, frame)
	local line = {
		Item = item,
		Added = amount > 0,
		Amount = amount,
		Frame = frame,
		Icon = icon,
		Label = label,
		Shadow = shadow,
		Fade = fade,
		RankAlpha = rankAlpha,
		Placed = false,
		Rank = 1,
		Token = 0,
		Removed = false,
	}
	fade.Changed:Connect(function()
		applyLine(line)
	end)
	rankAlpha.Changed:Connect(function()
		applyLine(line)
	end)
	setText(line)
	return line
end

local ItemFeed = {}

function ItemFeed.Add(itemName, amount)
	amount = math.floor(tonumber(amount) or 0)
	if amount == 0 or type(itemName) ~= "string" or itemName == "" then
		return
	end
	local line = makeLine(itemName, amount)
	table.insert(lines, 1, line)
	while #lines > CONFIG.MaxLines do
		local oldest = lines[#lines]
		table.remove(lines, #lines)
		removeLine(oldest, true)
	end
	layout()
	line.Tween = TweenService:Create(line.Fade, TweenInfo.new(CONFIG.FadeInTime, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Value = 1 })
	line.Tween:Play()
	startTimer(line)
end

local feedEvent = new("BindableEvent", { Name = "ItemFeedAdd" }, gui)
feedEvent.Event:Connect(ItemFeed.Add)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local inventoryFolder = ReplicatedStorage:WaitForChild("Inventory")
local InventoryItems = require(inventoryFolder:WaitForChild("Items"))
local inventoryRemote = inventoryFolder:WaitForChild("Remote")
local lastCounts = nil
local lastDefs = nil

-- (UPDATE 286) a line shown before the server's reply: ItemFeedPredict(item id or name, amount) adds it now; the
-- server's own change for that item then fills it in (more than guessed goes onto the same line) instead of a second
-- line. ItemFeedCancel(item) takes back what the server hasn't confirmed, and so does PREDICT_WAIT s with no reply.
local PREDICT_WAIT = 4
local predicted = {}
local function nameOf(x)
	local def = InventoryItems.ITEMS[x]
	if type(def) ~= "table" then
		for _, d in pairs(InventoryItems.ITEMS) do
			if type(d) == "table" and d.Name == x then
				def = d
				break
			end
		end
	end
	local name = type(def) == "table" and def.Name or x
	if type(def) == "table" and type(def.Image) == "string" and def.Image ~= "" then
		CONFIG.Icons[name] = def.Image
	end
	return name
end
local function dropPrediction(p, name)
	local list = predicted[name]
	local i = list and table.find(list, p)
	if i then
		table.remove(list, i)
		if #list == 0 then
			predicted[name] = nil
		end
	end
	if p.left ~= 0 and not p.line.Removed then
		if p.left == p.amount then
			removeLine(p.line)
		else
			p.line.Amount -= p.left
			setText(p.line)
		end
	end
	p.left = 0
end
local function showChange(name, change)
	local list = predicted[name]
	if list then
		for _, p in ipairs(list) do
			if p.left ~= 0 and (p.left > 0) == (change > 0) then
				local take = change > 0 and math.min(change, p.left) or math.max(change, p.left)
				p.left -= take
				change -= take
				if change == 0 then
					return
				end
			end
		end
		local last = list[#list]
		if last and (last.amount > 0) == (change > 0) and not last.line.Removed then
			last.amount += change
			last.line.Amount += change
			setText(last.line)
			startTimer(last.line)
			return
		end
	end
	ItemFeed.Add(name, change)
end
new("BindableEvent", { Name = "ItemFeedPredict" }, gui).Event:Connect(function(x, amount)
	amount = math.floor(tonumber(amount) or 0)
	if amount == 0 or type(x) ~= "string" or x == "" then
		return
	end
	local name = nameOf(x)
	ItemFeed.Add(name, amount)
	local p = { amount = amount, left = amount, line = lines[1] }
	predicted[name] = predicted[name] or {}
	table.insert(predicted[name], p)
	task.delay(PREDICT_WAIT, dropPrediction, p, name)
end)
new("BindableEvent", { Name = "ItemFeedCancel" }, gui).Event:Connect(function(x)
	if type(x) ~= "string" then
		return
	end
	local name = nameOf(x)
	for _, p in ipairs(table.clone(predicted[name] or {})) do
		dropPrediction(p, name)
	end
end)
inventoryRemote.OnClientEvent:Connect(function(kind, info, amount)
	if kind == "feed" and type(info) == "string" and type(amount) == "number" then
		local def = InventoryItems.ITEMS[info]
		local name = type(def) == "table" and def.Name or info
		if type(def) == "table" and type(def.Image) == "string" and def.Image ~= "" then
			CONFIG.Icons[name] = def.Image
		end
		showChange(name, amount)
		return
	end
	if kind == "ack" and type(info) == "table" and type(info.feed) == "table" and lastCounts then
		for id, change in pairs(info.feed) do
			if type(id) == "string" and type(change) == "number" and change ~= 0 then
				lastCounts[id] = (lastCounts[id] or 0) + change
				local def = InventoryItems.ITEMS[id] or (type(lastDefs) == "table" and lastDefs[id])
				local name = type(def) == "table" and def.Name or id
				if type(def) == "table" and type(def.Image) == "string" and def.Image ~= "" then
					CONFIG.Icons[name] = def.Image
				end
				showChange(name, change)
			end
		end
		return
	end
	if kind ~= "state" or type(info) ~= "table" then
		return
	end
	lastDefs = info.defs
	local counts = {}
	for _, list in ipairs({ info.bp or {}, info.hb or {}, info.worn or {} }) do
		for _, entry in ipairs(list) do
			if type(entry) == "table" and type(entry.id) == "string" then
				counts[entry.id] = (counts[entry.id] or 0) + (tonumber(entry.n) or 0)
			end
		end
	end
	local previous = lastCounts
	lastCounts = counts
	if not previous then
		return
	end
	local ids = {}
	for id in pairs(counts) do
		ids[id] = true
	end
	for id in pairs(previous) do
		ids[id] = true
	end
	local BUCKETS = { wooden_bucket = true, bucket_sand = true, bucket_seawater = true }
	local up, down = false, false
	for id in pairs(ids) do
		if BUCKETS[id] and (counts[id] or 0) > (previous[id] or 0) then
			up = true
		elseif BUCKETS[id] and (counts[id] or 0) < (previous[id] or 0) then
			down = true
		end
	end
	local swapped = up and down
	for id in pairs(ids) do
		local change = (counts[id] or 0) - (previous[id] or 0)
		if change ~= 0 and not (swapped and BUCKETS[id]) then
			local def = InventoryItems.ITEMS[id] or (type(info.defs) == "table" and info.defs[id])
			local name = type(def) == "table" and def.Name or id
			if type(def) == "table" and type(def.Image) == "string" and def.Image ~= "" then
				CONFIG.Icons[name] = def.Image
			end
			showChange(name, change)
		end
	end
end)
inventoryRemote:FireServer("ready")

if SHOW_TEST_BUTTONS then
	local testButtons = new("Frame", {
		Name = "TestButtons",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.fromOffset(74, 66),
		BackgroundTransparency = 1,
	}, stage)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, testButtons)
	for order, entry in ipairs({ { "+ Item", 1 }, { "- Item", -1 } }) do
		local button = new("TextButton", {
			Name = entry[2] > 0 and "AddItem" or "RemoveItem",
			LayoutOrder = order,
			Size = UDim2.fromOffset(74, 30),
			BackgroundColor3 = Color3.fromRGB(16, 21, 19),
			BackgroundTransparency = 0.4,
			AutoButtonColor = false,
			FontFace = FONT,
			TextSize = 20,
			TextColor3 = entry[2] > 0 and CONFIG.Added or CONFIG.Removed,
			Text = entry[1],
		}, testButtons)
		new("UICorner", { CornerRadius = UDim.new(0, 8) }, button)
		button.Activated:Connect(function()
			ItemFeed.Add(TEST_ITEMS[math.random(1, #TEST_ITEMS)], math.random(1, 6) * entry[2])
		end)
	end
end

local function isOwner()
	if game.CreatorType == Enum.CreatorType.Group then
		local ok, rank = pcall(function()
			return player:GetRankInGroup(game.CreatorId)
		end)
		return ok and type(rank) == "number" and rank >= 254
	end
	return player.UserId == game.CreatorId
end

local function buildTuner()
	local UserInputService = game:GetService("UserInputService")
	local PANEL = Color3.fromRGB(16, 21, 19)
	local CREAM = Color3.fromRGB(237, 232, 220)
	local TUNER_FONT = Enum.Font.PatrickHand
	local PANEL_W, PANEL_H = 436, 94
	local DEMO = { { "Planks", 2 }, { "Stone", -1 }, { "Rope", 1 } }
	local SPOTS = {
		{ Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 8) },
		{ Vector2.new(1, 0), UDim2.new(1, -8, 0, 8) },
		{ Vector2.new(1, 0.5), UDim2.new(1, -8, 0.5, 0) },
		{ Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, 0) },
	}

	local old = playerGui:FindFirstChild("HorizonItemFeedTuner")
	if old then
		old:Destroy()
	end

	local tunerGui = new("ScreenGui", {
		Name = "HorizonItemFeedTuner",
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 60,
	}, playerGui)
	local panel = new("Frame", {
		Name = "Panel",
		AnchorPoint = SPOTS[1][1],
		Position = SPOTS[1][2],
		Size = UDim2.fromOffset(PANEL_W, PANEL_H),
		BackgroundColor3 = PANEL,
		BackgroundTransparency = 0.15,
		Active = true,
	}, tunerGui)
	local panelScale = new("UIScale", {}, panel)
	new("UICorner", { CornerRadius = UDim.new(0, 10) }, panel)
	new("UIPadding", {
		PaddingLeft = UDim.new(0, 6),
		PaddingRight = UDim.new(0, 6),
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
	}, panel)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, panel)

	local box = new("TextBox", {
		Name = "Values",
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundColor3 = PANEL,
		BackgroundTransparency = 0.3,
		ClearTextOnFocus = false,
		MultiLine = false,
		Font = TUNER_FONT,
		TextSize = 24,
		TextColor3 = CREAM,
		Text = "",
	}, panel)
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, box)
	new("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = CREAM,
		Transparency = 0.6,
		Thickness = 1,
	}, box)

	local row = new("Frame", {
		Name = "Controls",
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundTransparency = 1,
	}, panel)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 4),
	}, row)

	local order = 0
	local function addLabel(text, width)
		order += 1
		new("TextLabel", {
			LayoutOrder = order,
			Size = UDim2.fromOffset(width, 40),
			BackgroundTransparency = 1,
			Font = TUNER_FONT,
			TextSize = 22,
			TextColor3 = CREAM,
			Text = text,
		}, row)
	end
	local function addButton(text, width, textSize)
		order += 1
		local b = new("TextButton", {
			LayoutOrder = order,
			Size = UDim2.fromOffset(width, 40),
			BackgroundColor3 = CREAM,
			BackgroundTransparency = 0.85,
			AutoButtonColor = true,
			Font = TUNER_FONT,
			TextSize = textSize,
			TextColor3 = CREAM,
			Text = text,
		}, row)
		new("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
		return b
	end

	local function refresh()
		box.Text = string.format("Feed X %d Y %d S %d", tune.X, tune.Y, tune.S)
		placeFeed()
	end

	local function addStepper(text, key, delta, lo, hi)
		local b = addButton(text, 40, 28)
		local hold = 0
		local function step()
			tune[key] = math.clamp(tune[key] + delta, lo, hi)
			refresh()
		end
		b.InputBegan:Connect(function(input)
			local kind = input.UserInputType
			if kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1 then
				return
			end
			hold += 1
			local id = hold
			step()
			task.delay(0.4, function()
				while hold == id
					and input.UserInputState ~= Enum.UserInputState.End
					and input.UserInputState ~= Enum.UserInputState.Cancel
					and (kind == Enum.UserInputType.Touch or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1))
				do
					step()
					task.wait(0.06)
				end
			end)
		end)
		b.InputEnded:Connect(function(input)
			local kind = input.UserInputType
			if kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 then
				hold += 1
			end
		end)
	end

	addLabel("X", 20)
	addStepper("-", "X", -2, 0, 2000)
	addStepper("+", "X", 2, 0, 2000)
	addLabel("Y", 20)
	addStepper("-", "Y", -2, 0, 2000)
	addStepper("+", "Y", 2, 0, 2000)
	addLabel("Size", 38)
	addStepper("-", "S", -5, 30, 400)
	addStepper("+", "S", 5, 30, 400)
	local demoButton = addButton("Demo", 70, 22)

	local demoOn = false
	local demoLines = {}
	local function clearDemo()
		for _, line in ipairs(demoLines) do
			if not line.Removed then
				removeLine(line)
			end
		end
		table.clear(demoLines)
	end
	local function fillDemo()
		local intact = #demoLines == #DEMO
		for _, line in ipairs(demoLines) do
			if line.Removed then
				intact = false
			end
		end
		if intact then
			return
		end
		clearDemo()
		for _, entry in ipairs(DEMO) do
			ItemFeed.Add(entry[1], entry[2])
			local line = lines[1]
			if line then
				line.Token += 1
				table.insert(demoLines, line)
			end
		end
	end
	local function paintDemo()
		demoButton.BackgroundTransparency = demoOn and 0.1 or 0.85
		demoButton.TextColor3 = demoOn and PANEL or CREAM
	end
	demoButton.Activated:Connect(function()
		demoOn = not demoOn
		if demoOn then
			fillDemo()
		else
			clearDemo()
		end
		paintDemo()
	end)

	box.FocusLost:Connect(function()
		local text = box.Text
		local function read(letter, lo, hi)
			local value = tonumber(string.match(text, letter .. "%s*:?%s*(%-?%d+%.?%d*)"))
			if value then
				return math.clamp(math.floor(value + 0.5), lo, hi)
			end
			return nil
		end
		tune.X = read("[Xx]", 0, 2000) or tune.X
		tune.Y = read("[Yy]", 0, 2000) or tune.Y
		tune.S = read("[Ss]", 30, 400) or tune.S
		refresh()
	end)

	local function placePanel()
		local size = tunerGui.AbsoluteSize
		if size.X < 1 or size.Y < 1 then
			return
		end
		local k = math.min(1, (size.X - 16) / PANEL_W, (size.Y - 16) / PANEL_H)
		panelScale.Scale = k
		local pw, ph = PANEL_W * k, PANEL_H * k
		local origin = gui.AbsolutePosition
		local fs = feedScale.Scale
		local p = feedColumn.AbsolutePosition - origin
		local x0, y0 = p.X, p.Y - CONFIG.MaxLines * CONFIG.LineHeight * fs
		local x1, y1 = p.X + 240 * fs, p.Y
		for _, child in ipairs(feedColumn:GetChildren()) do
			if child:IsA("GuiObject") then
				local a = child.AbsolutePosition - origin
				local b = a + child.AbsoluteSize
				x0 = math.min(x0, a.X)
				y0 = math.min(y0, a.Y)
				x1 = math.max(x1, b.X)
				y1 = math.max(y1, b.Y)
			end
		end
		local chosen = SPOTS[1]
		for _, spot in ipairs(SPOTS) do
			local ax = spot[2].X.Scale * size.X + spot[2].X.Offset - spot[1].X * pw
			local ay = spot[2].Y.Scale * size.Y + spot[2].Y.Offset - spot[1].Y * ph
			if ax + pw + 6 < x0 or ax - 6 > x1 or ay + ph + 6 < y0 or ay - 6 > y1 then
				chosen = spot
				break
			end
		end
		panel.AnchorPoint = chosen[1]
		panel.Position = chosen[2]
	end

	refresh()
	paintDemo()
	placePanel()
	tunerGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placePanel)
	task.spawn(function()
		while tunerGui.Parent do
			if demoOn then
				fillDemo()
			end
			placePanel()
			task.wait(0.25)
		end
	end)
end

task.spawn(function()
	if isOwner() then
		buildTuner()
	end
end)
