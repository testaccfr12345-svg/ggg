local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local remote = ReplicatedStorage:WaitForChild("Inventory"):WaitForChild("Remote")

local existing = playerGui:FindFirstChild("HorizonStorageUI")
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
	SmallSlots = 18,
	LargeSlots = 36,
	VaultSlots = 64,
	BarrelSlots = 46,
	DoubleTapTime = 0.35,
}
local FONT = Font.fromEnum(CONFIG.FontEnum)

local STORAGES = {
	Small = { Title = "Small Storage", Size = CONFIG.SmallSlots, Slots = {} },
	Large = { Title = "Large Storage", Size = CONFIG.LargeSlots, Slots = {} },
	Vault = { Title = "Vault", Size = CONFIG.VaultSlots, Slots = {} },
	Barrel = { Title = "Storage Barrel", Size = CONFIG.BarrelSlots, Slots = {} },
}
local storage = STORAGES.Small
local isOpen = false
local storageId = nil
local peeks = setmetatable({}, { __mode = "k" })
local waiting = nil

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
	Name = "HorizonStorageUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 9,
}, playerGui)

local host = playerGui:WaitForChild("HorizonInventoryUI"):WaitForChild("Station")
local changed = new("BindableEvent", { Name = "Changed" }, gui)

local panel = new("Frame", {
	Name = "StoragePanel",
	Size = UDim2.fromOffset(463, 563),
	BackgroundColor3 = CONFIG.PanelColor,
	BackgroundTransparency = CONFIG.PanelTransparency,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
}, gui)
corner(panel, 14)

local title = text(panel, { Position = UDim2.fromOffset(20, 11), Size = UDim2.fromOffset(300, 32), Text = "Small Storage", TextSize = 40 / CONFIG.FontScale })
local count = text(panel, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -21, 0, 63),
	Size = UDim2.fromOffset(120, 24),
	TextSize = 32 / CONFIG.FontScale,
	TextTransparency = 0.3,
	TextXAlignment = Enum.TextXAlignment.Right,
})
text(panel, { Position = UDim2.fromOffset(20, 63), Size = UDim2.fromOffset(200, 24), Text = "Storage", TextSize = 28 / CONFIG.FontScale, TextTransparency = 0.3 })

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

local BUTTON_Y = 563 - 20 - 52
local allButtons = {}
for index, label in ipairs({ "Take all", "Store all" }) do
	local b = button(panel, {
		Name = index == 1 and "TakeAll" or "StoreAll",
		Position = index == 1 and UDim2.fromOffset(20, BUTTON_Y) or UDim2.new(0.5, 6, 0, BUTTON_Y),
		Size = UDim2.new(0.5, -26, 0, 52),
		BackgroundColor3 = CONFIG.Accent,
		BackgroundTransparency = 0,
		TextColor3 = CONFIG.DarkText,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 32,
		Text = label,
	})
	corner(b, 12)
	allButtons[index] = b
end

local function encode()
	local out = {}
	for index = 1, storage.Size do
		local entry = storage.Slots[index]
		if entry then
			table.insert(out, { i = index, id = entry.id, n = entry.n, d = entry.d })
		end
	end
	return out
end

local function refreshCount()
	local used = 0
	for index = 1, storage.Size do
		if storage.Slots[index] then
			used += 1
		end
	end
	count.Text = used .. " / " .. storage.Size
end

local function fillSlots(items)
	table.clear(storage.Slots)
	for _, entry in ipairs(items or {}) do
		storage.Slots[entry.i] = { id = entry.id, n = entry.n, d = entry.d }
	end
end

local function open(info, predicted)
	storage = STORAGES[info.kind] or storage
	storage.Size = info.size or storage.Size
	fillSlots(info.items)
	storageId = info.id
	title.Text = storage.Title
	refreshCount()
	isOpen = true
	host:Fire("open", {
		Panel = panel,
		Home = gui,
		Size = storage.Size,
		Items = encode(),
		GridY = 92,
		GridH = BUTTON_Y - 14 - 92,
		GridRows = storage.Size > CONFIG.LargeSlots and 6 or nil,
		ScrollBar = storage.Size > CONFIG.LargeSlots,
		Changed = changed,
		Hint = "an item to store it",
		Full = "Storage is full",
		DoubleTap = CONFIG.DoubleTapTime,
		ServerId = info.id,
		Predict = predicted and info or nil,
	})
end

changed.Event:Connect(function(kind, arr)
	if kind == "items" then
		table.clear(storage.Slots)
		for _, entry in ipairs(arr) do
			storage.Slots[entry.i] = { id = entry.id, n = entry.n, d = entry.d }
		end
		refreshCount()
	elseif kind == "closed" then
		isOpen = false
		remote:FireServer("closeStorage", storageId)
		storageId = nil
	end
end)

remote.OnClientEvent:Connect(function(kind, info, model)
	if kind == "peek" and type(info) == "table" and typeof(model) == "Instance" then
		peeks[model] = info
		return
	end
	if kind ~= "storage" then
		return
	end
	if type(info) == "table" and not STORAGES[info.kind] then
		return
	end
	if type(info) == "table" then
		if isOpen and storageId == info.id then
			waiting = nil
			fillSlots(info.items)
			refreshCount()
			host:Fire("set", info.items, info.size)
		else
			open(info)
		end
	elseif isOpen then
		host:Fire("close")
	end
end)

-- (bad ping: open from the contents the server sent ahead; the server's own reply then confirms it)
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt, player)
	if player ~= Players.LocalPlayer or isOpen or prompt.ActionText ~= "Open" then
		return
	end
	local model = prompt:FindFirstAncestorWhichIsA("Model")
	while model and not model:GetAttribute("Storage") do
		model = model:FindFirstAncestorWhichIsA("Model")
	end
	local info = model and peeks[model]
	if not info or not STORAGES[info.kind] then
		return
	end
	local token = {}
	waiting = token
	open(info, true)
	task.delay(6, function()
		if waiting == token then
			waiting = nil
			if isOpen and storageId == info.id then
				host:Fire("close")
			end
		end
	end)
end)

closeButton.Activated:Connect(function()
	host:Fire("close")
end)
allButtons[1].Activated:Connect(function()
	host:Fire("ask", "st")
end)
allButtons[2].Activated:Connect(function()
	host:Fire("ask", "bp")
end)

if SHOW_TEST_BUTTONS then
	local testButtons = playerGui:WaitForChild("HorizonTestMenu"):WaitForChild("TestList")
	for order, kind in ipairs({ "Small", "Large" }) do
		local b = button(testButtons, {
			Name = kind,
			LayoutOrder = order,
			Size = UDim2.fromOffset(90, 36),
			BackgroundColor3 = CONFIG.PanelColor,
			BackgroundTransparency = 0.4,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextSize = 22 / CONFIG.FontScale,
			Text = kind .. " Storage",
		})
		corner(b, 8)
		b.Activated:Connect(function()
			if not isOpen then
				remote:FireServer("openStorage", "test:" .. kind)
			end
		end)
	end
end
