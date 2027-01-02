local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local existing = playerGui:FindFirstChild("HorizonLootBagUI")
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
	DoubleTapTime = 0.35,
	BagTitle = "Loot Bag",
	BagRows = 4,
	CloseDelay = 0.18 + 0.1,
}
local FONT = Font.fromEnum(CONFIG.FontEnum)

local KNOWN = {}
for id in pairs(require(game:GetService("ReplicatedStorage"):WaitForChild("Inventory"):WaitForChild("Items")).ITEMS) do
	KNOWN[id] = true
end

local bag = { Id = nil, Slots = {} }

local LootHooks = {}

function LootHooks.OpenBag(bagId) end

function LootHooks.TakeFromBag(slot, amount) end

function LootHooks.TakeAll() end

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
	Name = "HorizonLootBagUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 11,
}, playerGui)

local host = playerGui:WaitForChild("HorizonInventoryUI"):WaitForChild("Station")
local changed = new("BindableEvent", { Name = "Changed" }, gui)

local panel = new("Frame", {
	Name = "LootBagPanel",
	Size = UDim2.fromOffset(463, 563),
	BackgroundColor3 = CONFIG.PanelColor,
	BackgroundTransparency = CONFIG.PanelTransparency,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
}, gui)
corner(panel, 14)

text(panel, { Name = "BagTitle", Position = UDim2.fromOffset(20, 11), Size = UDim2.fromOffset(300, 32), Text = CONFIG.BagTitle, TextSize = 42 / CONFIG.FontScale })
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
	Text = "Tap an item to take it.",
	TextSize = 28 / CONFIG.FontScale,
	TextTransparency = 0.4,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextYAlignment = Enum.TextYAlignment.Bottom,
})

local BUTTON_Y = 563 - 20 - 52
local takeAllButton = button(panel, {
	Name = "TakeAll",
	Position = UDim2.fromOffset(20, BUTTON_Y),
	Size = UDim2.new(1, -40, 0, 52),
	BackgroundColor3 = CONFIG.Accent,
	BackgroundTransparency = 0,
	TextColor3 = CONFIG.DarkText,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 32,
	Text = "Take all",
})
corner(takeAllButton, 12)
local takeKey = text(takeAllButton, {
	Name = "KeyHint",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -10, 0.5, 0),
	Size = UDim2.fromOffset(34, 34),
	BackgroundColor3 = CONFIG.DarkText,
	BackgroundTransparency = 0.85,
	TextColor3 = CONFIG.DarkText,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 24 / CONFIG.FontScale,
	Text = "E",
	Visible = UserInputService.KeyboardEnabled,
})
corner(takeKey, 8)
new("UIStroke", { Color = CONFIG.DarkText, Thickness = 1.5, Transparency = 0.55, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, takeKey)

local function encode()
	local out = {}
	for index, entry in ipairs(bag.Slots) do
		table.insert(out, { i = index, id = entry.id, n = entry.n, d = entry.d })
	end
	return out
end

local function refresh()
	local used = #bag.Slots
	count.Text = used .. (used == 1 and " item" or " items")
	takeAllButton.Active = used > 0
	if used == 0 and isOpen then
		task.delay(CONFIG.CloseDelay, function()
			if isOpen and #bag.Slots == 0 then
				host:Fire("close")
			end
		end)
	end
end

local function setBagItems(items)
	table.clear(bag.Slots)
	if type(items) == "table" then
		for _, entry in ipairs(items) do
			if type(entry) == "table" and entry.id and KNOWN[entry.id] and (entry.n or 0) > 0 then
				table.insert(bag.Slots, { id = entry.id, n = entry.n })
			end
		end
	end
end

local testButtons = nil

local function open(kind)
	bag.Id = kind
	LootHooks.OpenBag(kind)
	refresh()
	isOpen = true
	host:Fire("open", {
		Panel = panel,
		Home = gui,
		Size = #bag.Slots,
		Items = encode(),
		GridY = 92,
		GridRows = CONFIG.BagRows,
		GridH = 477 - 28 - 10 - 92,
		ScrollBar = true,
		BackpackFull = "Inventory full",
		Changed = changed,
		ServerId = bag.Id,
		Put = "none",
		Compact = true,
		NoDrop = true,
		DoubleTap = CONFIG.DoubleTapTime,
	})
end

changed.Event:Connect(function(kind, a, b, c, d, e)
	if kind == "items" then
		local shifted = false
		table.clear(bag.Slots)
		for rank, entry in ipairs(a) do
			table.insert(bag.Slots, { id = entry.id, n = entry.n, d = entry.d })
			if entry.i ~= rank then
				shifted = true
			end
		end
		if shifted and isOpen then
			host:Fire("set", encode())
		end
		refresh()
	elseif kind == "moved" then
		if a == "st" then
			LootHooks.TakeFromBag(b, e)
		end
	elseif kind == "all" then
		if a == "st" and not b then
			LootHooks.TakeAll()
		end
	elseif kind == "closed" then
		isOpen = false
	end
end)

closeButton.Activated:Connect(function()
	host:Fire("close")
end)
takeAllButton.Activated:Connect(function()
	if isOpen and #bag.Slots > 0 then
		host:Fire("all", "st")
	end
end)
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.E and isOpen and #bag.Slots > 0 and not UserInputService:GetFocusedTextBox() then
		host:Fire("all", "st")
	end
end)

local TEST_LOOT = { { "planks", 12 }, { "stone", 9 }, { "leaves", 14 }, { "rope", 3 }, { "fiber", 6 }, { "scrap", 2 }, { "hide", 3 }, { "cup_clean", 1 } }

if SHOW_TEST_BUTTONS then
	testButtons = playerGui:WaitForChild("HorizonTestMenu"):WaitForChild("TestList")
	for _, test in ipairs({ { "Loot Bag", 10 }, { "Loot Bag 31", 31 } }) do
		local b = button(testButtons, {
			Name = "LootBag" .. test[2],
			LayoutOrder = test[2] == 10 and 9 or 10,
			Size = UDim2.fromOffset(90, 36),
			BackgroundColor3 = CONFIG.PanelColor,
			BackgroundTransparency = 0.4,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextSize = 22 / CONFIG.FontScale,
			Text = test[1],
		})
		corner(b, 8)
		b.Activated:Connect(function()
			if not isOpen then
				table.clear(bag.Slots)
				for index = 1, test[2] do
					local entry = TEST_LOOT[(index - 1) % #TEST_LOOT + 1]
					bag.Slots[index] = { id = entry[1], n = entry[2] }
				end
				open("TestBag")
			end
		end)
	end
end

local openEvent = new("BindableEvent", { Name = "OpenLootBag" }, gui)
local closeEvent = new("BindableEvent", { Name = "CloseLootBag" }, gui)
local itemsEvent = new("BindableEvent", { Name = "SetLootBagItems" }, gui)
openEvent.Event:Connect(function(bagId, items)
	if not isOpen then
		setBagItems(items)
		if #bag.Slots > 0 then
			open(bagId)
		end
	end
end)
closeEvent.Event:Connect(function()
	if isOpen then
		host:Fire("close")
	end
end)
itemsEvent.Event:Connect(function(items)
	setBagItems(items)
	if isOpen then
		host:Fire("set", encode(), #bag.Slots)
	end
	refresh()
end)

refresh()
