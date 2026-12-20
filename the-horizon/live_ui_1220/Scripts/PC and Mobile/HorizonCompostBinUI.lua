local Players = game:GetService("Players")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local existing = playerGui:FindFirstChild("HorizonCompostBinUI")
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
	BinSlots = 16,
	DoubleTapTime = 0.35,
	BinTitle = "Compost Bin",
	HelpText = "Put spoiled food and leaves in. It slowly turns into fertilizer.",
	Fertilizer = "fertilizer",
	Compostable = { leaves = true, spoiled_food = true, spoiled_jerky = true, spoiled_crab = true, spoiled_fish = true, spoiled_starfish = true },
}
local FONT = Font.fromEnum(CONFIG.FontEnum)

local ITEM_DEFS = {
	spoiled_food = { Name = "Spoiled Food", Image = "" },
	spoiled_jerky = { Name = "Spoiled Jerky", Image = "" },
	spoiled_crab = { Name = "Spoiled Crab", Image = "" },
	spoiled_fish = { Name = "Spoiled Fish", Image = "" },
	spoiled_starfish = { Name = "Spoiled Starfish", Image = "" },
	fertilizer = { Name = "Fertilizer", Image = "" },
}

local bin = { Id = nil, Size = CONFIG.BinSlots, Slots = {} }
local isOpen = false

local CompostBinHooks = {}

function CompostBinHooks.OpenBin(binId) end

function CompostBinHooks.MoveToBin(slot, amount) end

function CompostBinHooks.TakeFromBin(slot, amount) end

function CompostBinHooks.TakeFertilizer() end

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
	Name = "HorizonCompostBinUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 9,
}, playerGui)

local host = playerGui:WaitForChild("HorizonInventoryUI"):WaitForChild("Station")
local changed = new("BindableEvent", { Name = "Changed" }, gui)

local panel = new("Frame", {
	Name = "CompostBinPanel",
	Size = UDim2.fromOffset(463, 563),
	BackgroundColor3 = CONFIG.PanelColor,
	BackgroundTransparency = CONFIG.PanelTransparency,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
}, gui)
corner(panel, 14)

text(panel, { Name = "BinTitle", Position = UDim2.fromOffset(20, 11), Size = UDim2.fromOffset(300, 32), Text = CONFIG.BinTitle, TextSize = 42 / CONFIG.FontScale })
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
	Name = "TakeFertilizer",
	Position = UDim2.fromOffset(20, BUTTON_Y),
	Size = UDim2.new(1, -40, 0, 52),
	BackgroundColor3 = CONFIG.Accent,
	BackgroundTransparency = 0,
	TextColor3 = CONFIG.DarkText,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 32,
	Text = "Take fertilizer",
})
corner(takeAllButton, 12)

local function encode()
	local out = {}
	for index = 1, bin.Size do
		local entry = bin.Slots[index]
		if entry then
			table.insert(out, { i = index, id = entry.id, n = entry.n, d = entry.d })
		end
	end
	return out
end

local function refreshCount()
	local used = 0
	for index = 1, bin.Size do
		if bin.Slots[index] then
			used += 1
		end
	end
	count.Text = used .. " / " .. bin.Size
	local hasFertilizer = false
	for index = 1, bin.Size do
		local entry = bin.Slots[index]
		if entry and entry.id == CONFIG.Fertilizer then
			hasFertilizer = true
		end
	end
	takeAllButton.Active = hasFertilizer
	takeAllButton.BackgroundColor3 = hasFertilizer and CONFIG.Accent or Color3.new(1, 1, 1)
	takeAllButton.BackgroundTransparency = hasFertilizer and 0 or 0.92
	takeAllButton.TextColor3 = hasFertilizer and CONFIG.DarkText or CONFIG.Text
	takeAllButton.TextTransparency = hasFertilizer and 0 or 0.5
end

local function open(binId)
	bin.Id = binId
	refreshCount()
	isOpen = true
	CompostBinHooks.OpenBin(binId)
	host:Fire("open", {
		Panel = panel,
		Home = gui,
		Size = bin.Size,
		Items = encode(),
		GridY = 92,
		GridH = 477 - 44 - 92,
		Changed = changed,
		ServerId = bin.Id,
		Hint = "leaves or spoiled food to put it in",
		Put = CONFIG.Compostable,
		Refuse = "Can't compost this",
		Full = "Bin is full",
		DoubleTap = CONFIG.DoubleTapTime,
		ItemDefs = ITEM_DEFS,
	})
end

changed.Event:Connect(function(kind, a, b, c, d, e)
	if kind == "items" then
		table.clear(bin.Slots)
		for _, entry in ipairs(a) do
			bin.Slots[entry.i] = { id = entry.id, n = entry.n, d = entry.d }
		end
		refreshCount()
	elseif kind == "moved" then
		if c == "st" and a ~= "st" then
			CompostBinHooks.MoveToBin(b, e)
		elseif a == "st" and c ~= "st" then
			CompostBinHooks.TakeFromBin(b, e)
		end
	elseif kind == "all" then
		if a == "st" and b == CONFIG.Fertilizer then
			CompostBinHooks.TakeFertilizer()
		end
	elseif kind == "closed" then
		isOpen = false
	end
end)

closeButton.Activated:Connect(function()
	host:Fire("close")
end)
takeAllButton.Activated:Connect(function()
	if isOpen and takeAllButton.Active then
		host:Fire("takeId", CONFIG.Fertilizer)
	end
end)

if SHOW_TEST_BUTTONS then
	local testButtons = playerGui:WaitForChild("HorizonTestMenu"):WaitForChild("TestList")
	local b = button(testButtons, {
		Name = "CompostBin",
		LayoutOrder = 7,
		Size = UDim2.fromOffset(130, 36),
		BackgroundColor3 = CONFIG.PanelColor,
		BackgroundTransparency = 0.4,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 22 / CONFIG.FontScale,
		Text = "Compost Bin",
	})
	corner(b, 8)
	b.Activated:Connect(function()
		if not isOpen then
			table.clear(bin.Slots)
			bin.Slots[1] = { id = "spoiled_food", n = 5 }
			bin.Slots[2] = { id = "leaves", n = 12 }
			bin.Slots[3] = { id = CONFIG.Fertilizer, n = 2 }
			open("TestBin")
		end
	end)
end

local openEvent = new("BindableEvent", { Name = "OpenCompostBin" }, gui)
local closeEvent = new("BindableEvent", { Name = "CloseCompostBin" }, gui)
local stateEvent = new("BindableEvent", { Name = "SetCompostBinState" }, gui)
openEvent.Event:Connect(function(binId)
	if not isOpen then
		open(binId)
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
		table.clear(bin.Slots)
		for index = 1, bin.Size do
			local entry = state.Items[index]
			if entry and entry.id and (entry.n or 0) > 0 then
				bin.Slots[index] = { id = entry.id, n = entry.n }
			end
		end
	end
	refreshCount()
	if isOpen then
		host:Fire("set", encode())
	end
end)
