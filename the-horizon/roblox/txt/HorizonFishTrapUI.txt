local Players = game:GetService("Players")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local existing = playerGui:FindFirstChild("HorizonFishTrapUI")
if existing then
	existing:Destroy()
end

local SHOW_TEST_BUTTONS = true

local CONFIG = {
	Accent = Color3.fromRGB(233, 185, 73),
	Text = Color3.fromRGB(237, 232, 220),
	DarkText = Color3.fromRGB(27, 26, 20),
	PanelColor = Color3.fromRGB(16, 21, 19),
	PanelTransparency = 0.32,
	FontEnum = Enum.Font.PatrickHand,
	FontScale = 1.354,
	TrapSlots = 12,
	DoubleTapTime = 0.35,
	TrapTitle = "Fish Trap",
	HelpText = "Catches fish over time while it sits in water.",
}
local FONT = Font.fromEnum(CONFIG.FontEnum)

local ITEM_DEFS = {
	raw_fish = { Name = "Raw Fish", Image = "" },
}

local trap = { Id = nil, Size = CONFIG.TrapSlots, Slots = {} }
local isOpen = false

local FishTrapHooks = {}

function FishTrapHooks.OpenTrap(trapId) end

function FishTrapHooks.TakeFish(slot, amount) end

function FishTrapHooks.TakeAll() end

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
	Name = "HorizonFishTrapUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 9,
}, playerGui)

local host = playerGui:WaitForChild("HorizonInventoryUI"):WaitForChild("Station")
local changed = new("BindableEvent", { Name = "Changed" }, gui)

local panel = new("Frame", {
	Name = "FishTrapPanel",
	Size = UDim2.fromOffset(463, 563),
	BackgroundColor3 = CONFIG.PanelColor,
	BackgroundTransparency = CONFIG.PanelTransparency,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
}, gui)
corner(panel, 14)

text(panel, { Name = "TrapTitle", Position = UDim2.fromOffset(20, 11), Size = UDim2.fromOffset(300, 32), Text = CONFIG.TrapTitle, TextSize = 42 / CONFIG.FontScale })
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
	Name = "HelpText",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 0, 477),
	Size = UDim2.new(1, -40, 0, 44),
	Text = CONFIG.HelpText,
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

local function encode()
	local out = {}
	for index = 1, trap.Size do
		local entry = trap.Slots[index]
		if entry then
			table.insert(out, { i = index, id = entry.id, n = entry.n, d = entry.d })
		end
	end
	return out
end

local function refreshCount()
	local used = 0
	for index = 1, trap.Size do
		if trap.Slots[index] then
			used += 1
		end
	end
	count.Text = used .. " / " .. trap.Size
end

local function open(trapId)
	trap.Id = trapId
	refreshCount()
	isOpen = true
	FishTrapHooks.OpenTrap(trapId)
	host:Fire("open", {
		Panel = panel,
		Home = gui,
		Size = trap.Size,
		Items = encode(),
		GridY = 92,
		GridH = 477 - 44 - 92,
		Changed = changed,
		Hint = "a fish to take it",
		Put = "none",
		TapTakes = true,
		NoDrop = true,
		DoubleTap = CONFIG.DoubleTapTime,
		ItemDefs = ITEM_DEFS,
	})
end

changed.Event:Connect(function(kind, a, b, c, d, e)
	if kind == "items" then
		table.clear(trap.Slots)
		for _, entry in ipairs(a) do
			trap.Slots[entry.i] = { id = entry.id, n = entry.n, d = entry.d }
		end
		refreshCount()
	elseif kind == "moved" then
		if a == "st" and c ~= "st" then
			FishTrapHooks.TakeFish(b, e)
		end
	elseif kind == "all" then
		if a == "st" then
			FishTrapHooks.TakeAll()
		end
	elseif kind == "closed" then
		isOpen = false
	end
end)

closeButton.Activated:Connect(function()
	host:Fire("close")
end)
takeAllButton.Activated:Connect(function()
	host:Fire("ask", "st")
end)

if SHOW_TEST_BUTTONS then
	local testButtons = new("Frame", {
		Name = "TestButtons",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 16, 0.5, 0),
		Size = UDim2.fromOffset(90, 78),
		BackgroundTransparency = 1,
	}, gui)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, testButtons)
	local b = button(testButtons, {
		Name = "FishTrap",
		Size = UDim2.fromOffset(90, 36),
		BackgroundColor3 = CONFIG.PanelColor,
		BackgroundTransparency = 0.4,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 22 / CONFIG.FontScale,
		Text = "Fish Trap",
	})
	corner(b, 8)
	b.Activated:Connect(function()
		if not isOpen then
			table.clear(trap.Slots)
			trap.Slots[1] = { id = "raw_fish", n = 1 }
			open("TestTrap")
		end
	end)
end

local openEvent = new("BindableEvent", { Name = "OpenFishTrap" }, gui)
local closeEvent = new("BindableEvent", { Name = "CloseFishTrap" }, gui)
local stateEvent = new("BindableEvent", { Name = "SetFishTrapState" }, gui)
openEvent.Event:Connect(function(trapId)
	if not isOpen then
		open(trapId)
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
		table.clear(trap.Slots)
		for index = 1, trap.Size do
			local entry = state.Items[index]
			if entry and entry.id and (entry.n or 0) > 0 then
				trap.Slots[index] = { id = entry.id, n = entry.n }
			end
		end
	end
	refreshCount()
	if isOpen then
		host:Fire("set", encode())
	end
end)
