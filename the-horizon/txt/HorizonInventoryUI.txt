local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local inventoryFolder = ReplicatedStorage:WaitForChild("Inventory")
local Shared = require(inventoryFolder:WaitForChild("Items"))
local remote = inventoryFolder:WaitForChild("Remote")

local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local K = {}

local existing = playerGui:FindFirstChild("HorizonInventoryUI")
if existing then
	existing:Destroy()
end

pcall(function()
	game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

local CONFIG = {
	ToggleKey = Enum.KeyCode.Tab,
	Accent = Color3.fromRGB(233, 185, 73),
	Text = Color3.fromRGB(237, 232, 220),
	DarkText = Color3.fromRGB(27, 26, 20),
	Missing = Color3.fromRGB(244, 164, 124),
	PanelColor = Color3.fromRGB(16, 21, 19),

	PanelTransparency = 0.32,
	FontEnum = Enum.Font.PatrickHand,

	FontScale = 1.354,
	CraftCompleteSound = "rbxassetid://100545760361878",
	QueueMax = 8,
	DurabilityLow = Color3.fromRGB(196, 85, 63),
	BackpackSlots = 24,
	BarResetSpeed = 35,
	BlurSize = 12,
	SelectFade = 0.12,
	DimTransparency = 0.16,
	DimColor = Color3.fromRGB(12, 11, 6),
	MaxWidthStretch = 1.2,
	HotbarBoost = 1,
	HotbarTouchBoost = 1.3,
	MenuWidthFraction = 0.878,

	BagIcon = "rbxassetid://79330975561485",
	DropIcon = "rbxassetid://131337628852406",
	EquipmentIcons = {
		Helmet = "rbxassetid://122411372685446",
		Chest = "rbxassetid://82728361755910",
		Gloves = "rbxassetid://140397145487659",
		Legs = "rbxassetid://109587618198386",
		Boots = "rbxassetid://104349095380038",
	},

	DesignWidth = 1280,
	DesignHeight = 720,
}
local FONT = Font.fromEnum(CONFIG.FontEnum)

local function ts(size)
	return math.floor(size * CONFIG.FontScale + 0.5)
end

local ITEMS = Shared.ITEMS

local RECIPES = Shared.RECIPES
K.CATEGORY_ORDER = { "Tools", "Resources", "Consumables" }

K.CRAFT_TIME = Shared.CRAFT_TIME

K.HOLD_DELAY = 0.30
K.HOLD_FILL = 1.20
K.SLIDE_PX = 200
K.SLIDE_MIN = 8
K.SLIDE_MAX = 30
K.THROW_DELAY = 0.15
K.THROW_TIME = 0.45
K.TAP_GUARD = 0.25
K.FLY_TIME = 0.18
K.FLY_START = 1.12
K.DRAG_START_PX = 10
K.DRAG_SCALE = 1.15
K.DRAG_TOUCH_UP = 36
K.DROP_IN_TIME = 0.12
K.HOTBAR_COUNT = 6
K.touch = function()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end
K.CORAL = Color3.fromRGB(244, 164, 124)

local bp = {}
local hb = {}
local worn = {}
local selectedCategory = "Tools"
local selectedRecipe = "stone_pickaxe"
local pick = nil
local hold = nil
local tapGuardUntil = 0
local selectedHotbar = 1
local isOpen = false

local queue = {}
local unitStarted = false
local unitElapsed = 0
local finishing = nil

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

local function stroke(parent, color, thickness, transparency)
	return new("UIStroke", {
		Color = color,
		Thickness = thickness,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

local function text(parent, props)
	local label = new("TextLabel", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		FontFace = FONT,
		TextColor3 = CONFIG.Text,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Text = "",
	}, parent)
	for key, value in pairs(props) do
		label[key] = value
	end
	label.TextSize = ts(props.TextSize or 18)
	return label
end

local function textButton(parent, props)
	local button = new("TextButton", {
		AutoButtonColor = false,
		BorderSizePixel = 0,
		FontFace = FONT,
		TextColor3 = CONFIG.Text,
		TextSize = 18,
		Text = "",
	}, parent)
	for key, value in pairs(props) do
		button[key] = value
	end
	button.TextSize = ts(props.TextSize or 18)
	return button
end

local function tween(object, duration, props, style, direction)
	local t = TweenService:Create(
		object,
		TweenInfo.new(duration, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
		props
	)
	t:Play()
	return t
end

local function textWidth(str, size)
	return TextService:GetTextSize(str, ts(size), CONFIG.FontEnum, Vector2.new(2000, 200)).X
end

local function panel(parent, name, x, y, w, h)
	local frame = new("Frame", {
		Name = name,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = CONFIG.PanelColor,
		BackgroundTransparency = CONFIG.PanelTransparency,
		BorderSizePixel = 0,
	}, parent)
	corner(frame, 14)
	return frame
end

local function itemIcon(parent, size, position, anchor)
	local image = new("ImageLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(size, size),
		Position = position,
		AnchorPoint = anchor or Vector2.new(0.5, 0.5),
		ScaleType = Enum.ScaleType.Fit,
		Image = "",
	}, parent)
	local fallback = text(image, {
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextWrapped = true,
		TextSize = math.max(12, math.floor(size / 3.6)),
		Visible = false,
	})
	return {
		Image = image,
		Set = function(itemId)
			local item = itemId and ITEMS[itemId]
			local hasImage = item and item.Image ~= "" or false
			image.Image = hasImage and item.Image or ""
			fallback.Text = item and (item.Glyph or item.Name) or ""
			fallback.TextSize = item and item.Glyph and math.floor(size * 0.6) or math.max(12, math.floor(size / 3.6))
			fallback.Visible = item ~= nil and not hasImage
			image.Visible = item ~= nil
		end,
		SetFaded = function(faded)
			image.ImageTransparency = faded and 0.55 or 0
			fallback.TextTransparency = faded and 0.55 or 0
		end,
	}
end

local function findRecipe(id)
	for _, list in pairs(RECIPES) do
		for _, recipe in ipairs(list) do
			if recipe.id == id then
				return recipe
			end
		end
	end
	return nil
end

local function currentRecipe()
	return findRecipe(selectedRecipe) or RECIPES[selectedCategory][1]
end

local function reserved()
	local need = {}
	for index, job in ipairs(queue) do
		local units = job.count - ((index == 1 and unitStarted) and 1 or 0)
		for _, mat in ipairs(job.mats) do
			need[mat[1]] = (need[mat[1]] or 0) + mat[2] * units
		end
	end
	return need
end

local function slotsOf(area)
	return area == "bp" and bp or area == "st" and CONFIG.Station.items or hb
end

local function sizeOf(area)
	return area == "bp" and CONFIG.BackpackSlots or area == "st" and CONFIG.Station.size or K.HOTBAR_COUNT
end

local function countItem(id)
	local total = 0
	for _, area in ipairs({ "bp", "hb" }) do
		local list = slotsOf(area)
		for index = 1, sizeOf(area) do
			local entry = list[index]
			if entry and entry.id == id then
				total += entry.n
			end
		end
	end
	return total
end

local function removeItem(id, amount)
	for _, area in ipairs({ "bp", "hb" }) do
		local list = slotsOf(area)
		for index = sizeOf(area), 1, -1 do
			if amount <= 0 then
				return
			end
			local entry = list[index]
			if entry and entry.id == id then
				local take = math.min(entry.n, amount)
				entry.n -= take
				amount -= take
				if entry.n <= 0 then
					list[index] = nil
				end
			end
		end
	end
end

local function available(id)
	return countItem(id) - (reserved()[id] or 0)
end

local function maxCraftable(recipe)
	if not recipe.mats then
		return 0
	end
	local n = math.huge
	for _, mat in ipairs(recipe.mats) do
		n = math.min(n, math.floor(available(mat[1]) / mat[2]))
	end
	if n == math.huge then
		return 0
	end
	return math.max(0, n)
end

local function canQueue(recipe)
	local last = queue[#queue]
	return (last ~= nil and last.id == recipe.id) or #queue < CONFIG.QueueMax
end

local function addItem(id, amount, d)
	local cap = ITEMS[id].Stack or math.huge
	local stacks = not (ITEMS[id].Tool or ITEMS[id].Durability or ITEMS[id].Wear)
	if stacks then
		for _, area in ipairs({ "bp", "hb" }) do
			local list = slotsOf(area)
			for index = 1, sizeOf(area) do
				local entry = list[index]
				if amount > 0 and entry and entry.id == id and entry.n < cap then
					local put = math.min(amount, cap - entry.n)
					entry.n += put
					amount -= put
				end
			end
		end
		if amount <= 0 then
			return true
		end
	end
	for _, area in ipairs({ "hb", "bp" }) do
		local list = slotsOf(area)
		for index = 1, sizeOf(area) do
			if amount > 0 and not list[index] then
				local put = stacks and math.min(amount, cap) or amount
				list[index] = { id = id, n = put, d = d }
				amount -= put
			end
		end
	end
	return amount <= 0
end

-- (UPDATE 286) is there room for this now (the same rules as addItem / InventoryServer)? - for the screens that show
-- a pick-up before the server confirms it
shared.InvCount = function(id)
	local n = 0
	for _, area in ipairs({ "bp", "hb" }) do
		local list = slotsOf(area)
		for index = 1, sizeOf(area) do
			local entry = list[index]
			if entry and entry.id == id then
				n += tonumber(entry.n) or 0
			end
		end
	end
	return n
end

shared.InvRoom = function(id, amount)
	local def = ITEMS[id]
	if not def then
		return false
	end
	amount = amount or 1
	local cap = def.Stack or math.huge
	local stacks = not (def.Tool or def.Durability or def.Wear)
	for _, area in ipairs({ "bp", "hb" }) do
		local list = slotsOf(area)
		for index = 1, sizeOf(area) do
			local entry = list[index]
			if not entry then
				amount -= stacks and cap or amount
			elseif stacks and entry.id == id and entry.n < cap then
				amount -= cap - entry.n
			end
			if amount <= 0 then
				return true
			end
		end
	end
	return false
end

local gui = new("ScreenGui", {
	Name = "HorizonInventoryUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 10,
}, playerGui)

local craftSound = new("Sound", { Name = "CraftComplete", SoundId = CONFIG.CraftCompleteSound }, gui)
K.whoosh = function()
	local character = game:GetService("Players").LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local sounds = require(game:GetService("ReplicatedStorage"):WaitForChild("WorldSound"))
	if root then
		sounds.play(root, sounds.IDS.whoosh, 0.45, 1.25, 40)
	end
end
K.slotIds = { "rbxassetid://93843696169613", "rbxassetid://114343147068259" }
K.slotSound = new("Sound", { Name = "SlotTap", Volume = 0.45 }, gui)
K.workSound = new("Sound", { Name = "CraftWork", SoundId = "rbxassetid://138685410993291", Looped = true, Volume = 0.35 }, gui)
K.equipSound = new("Sound", { Name = "EquipArmor" }, gui)

local motion = require(script:WaitForChild("InventoryModule")).new(gui, CONFIG, ITEMS, {
	FLY_TIME = K.FLY_TIME,
	FLY_START = K.FLY_START,
	DRAG_SCALE = K.DRAG_SCALE,
	DRAG_TOUCH_UP = K.DRAG_TOUCH_UP,
}, function()
	local camera = workspace.CurrentCamera
	local size = camera and camera.ViewportSize or Vector2.new(CONFIG.DesignWidth, CONFIG.DesignHeight)
	return math.min(size.X / CONFIG.DesignWidth, size.Y / CONFIG.DesignHeight)
end)
motion:tableData(RECIPES, K)
local hoverKey = nil
local pc = nil
local snapOutlines = false

local dim = new("TextButton", {
	Name = "Dim",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = CONFIG.DimColor,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "",
	Visible = false,
}, gui)

local modal = textButton(gui, {
	Name = "MouseUnlock",
	Size = UDim2.fromOffset(0, 0),
	BackgroundTransparency = 1,
	Modal = true,
	Visible = false,
})

local blur = Lighting:FindFirstChild("HorizonInventoryBlur") or new("BlurEffect", { Name = "HorizonInventoryBlur" }, Lighting)
blur.Size = 0

K.INV_W, K.CRAFT_W, K.PANEL_GAP = 464, 640, 20
K.MENU_W, K.MENU_H = K.INV_W + K.PANEL_GAP + K.CRAFT_W, 560
K.INV_HOME, K.CRAFT_HOME = UDim2.fromOffset(0, 0), UDim2.fromOffset(K.INV_W + K.PANEL_GAP, 0)
local stretch = 1
K.INV_EXTRA_H = 3
local dashesBuilt = false
local canvas = new("Frame", {
	Name = "Menu",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(K.MENU_W, K.MENU_H),
	BackgroundTransparency = 1,
}, gui)
local canvasScale = new("UIScale", {}, canvas)

local panels = new("Frame", {
	Name = "Panels",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Visible = false,
}, canvas)
local panelsScale = new("UIScale", { Scale = 0.97 }, panels)

local hudScales = {}
local function hudScale(parent)
	local scale = new("UIScale", {}, parent)
	table.insert(hudScales, scale)
	return scale
end

local invPanel = panel(panels, "InventoryPanel", 0, 0, 464, 560)
invPanel.Active = true
text(invPanel, { Position = UDim2.fromOffset(20, 11), Size = UDim2.fromOffset(300, 32), Text = "Inventory", TextSize = 44 / CONFIG.FontScale })
local usedLabel = text(invPanel, {
	Position = UDim2.fromOffset(20, 10),
	Size = UDim2.new(1, -40, 0, 32),
	TextSize = 32 / CONFIG.FontScale,
	TextTransparency = 0.3,
	TextXAlignment = Enum.TextXAlignment.Right,
})
text(invPanel, { Position = UDim2.fromOffset(20, 63), Size = UDim2.fromOffset(200, 24), Text = "Equipment", TextSize = 28 / CONFIG.FontScale, TextTransparency = 0.3 })

K.EQUIP_LAYOUT = {
	Helmet = { 47, 30, 57, 25 },
	Chest = { 42, 26, 57, 24 },
	Legs = { 42, 27, 55, 24 },
	Boots = { 40, 26, 57, 24 },
	Gloves = { 41, 27, 57, 24 },
}
local equipSlots = {}
for index, slotName in ipairs({ "Helmet", "Chest", "Legs", "Boots", "Gloves" }) do
	local layout = K.EQUIP_LAYOUT[slotName]
	local faded = nil
	local slot = textButton(invPanel, {
		Name = slotName .. "Slot",
		Position = UDim2.new((index - 1) / 5, 20 - (index - 1) * 6.4, 0, 92),
		Size = UDim2.new(1 / 5, -14.4, 0, 72),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.96,
	})
	corner(slot, 10)
	local ring = new("Frame", { Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2), BackgroundTransparency = 1 }, slot)
	corner(ring, 9)
	local border = stroke(ring, CONFIG.Text, 1, 0.88)
	local glow = new("Frame", { Name = "EquipGlow", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(237, 232, 220), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1 }, slot)
	corner(glow, 10)
	new("UIGradient", {
		Rotation = -90,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.79), NumberSequenceKeypoint.new(0.75, 1), NumberSequenceKeypoint.new(1, 1) }),
	}, glow)
	local image = CONFIG.EquipmentIcons[slotName]
	if image and image ~= "" then
		faded = new("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, layout[2]),
			Size = UDim2.fromOffset(layout[1], layout[1]),
			BackgroundTransparency = 1,
			Image = image,
			ImageTransparency = 0.45,
		}, slot)
	end
	local durTrack = new("Frame", { Name = "ArmorDurability", Position = UDim2.fromOffset(6, 8), Size = UDim2.fromOffset(3, 33), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55, BorderSizePixel = 0, Visible = false, ZIndex = 3 }, slot)
	corner(durTrack, 2)
	local durFill = new("Frame", { Name = "Fill", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 1), BackgroundColor3 = CONFIG.Text, BorderSizePixel = 0, ZIndex = 4 }, durTrack)
	corner(durFill, 2)
	local wornIcon = itemIcon(slot, layout[1], UDim2.new(0.5, 0, 0, layout[2]))
	wornIcon.Set(nil)
	local ghost = itemIcon(slot, layout[1], UDim2.new(0.5, 0, 0, layout[2]))
	ghost.Set(nil)
	ghost.Image.ImageTransparency = 0
	ghost.Image.ZIndex = 2
	equipSlots[slotName] = { Button = slot, Faded = faded, WornIcon = wornIcon, Border = border, DurTrack = durTrack, DurFill = durFill, Ghost = ghost, HoverGlow = glow }
	equipSlots[slotName].Label = text(slot, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, layout[3]),
		Size = UDim2.new(1, -8, 0, 18),
		Text = ({ Chest = "Chestplate", Legs = "Leggings" })[slotName] or slotName,
		TextSize = layout[4] / CONFIG.FontScale,
		TextTransparency = 0.45,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
end

text(invPanel, { Position = UDim2.fromOffset(20, 177), Size = UDim2.fromOffset(150, 24), Text = "Backpack", TextSize = 30 / CONFIG.FontScale, TextTransparency = 0.3 })
local invInfo = text(invPanel, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -20, 0, 178),
	Size = UDim2.fromOffset(274, 24),
	TextSize = 27 / CONFIG.FontScale,
	TextXAlignment = Enum.TextXAlignment.Right,
	Text = "",
})

do
	local right = 20 + math.ceil(textWidth(CONFIG.BackpackSlots .. " / " .. CONFIG.BackpackSlots, 32 / CONFIG.FontScale)) + 16
	local mid = usedLabel.Position.Y.Offset + usedLabel.Size.Y.Offset / 2 + 1
	local icon = new("Frame", {
		Name = "Organize",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -right, 0, mid),
		Size = UDim2.fromOffset(22, 17),
		BackgroundTransparency = 1,
	}, invPanel)
	K.organizeLines = {}
	for i, width in ipairs({ 22, 15, 9 }) do
		local line = new("Frame", {
			Position = UDim2.fromOffset(0, (i - 1) * 7),
			Size = UDim2.fromOffset(width, 3),
			BackgroundColor3 = CONFIG.Text,
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
		}, icon)
		corner(line, 2)
		K.organizeLines[i] = line
	end
	K.organizeButton = textButton(icon, {
		Name = "Hit",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(80, 78),
		BackgroundTransparency = 1,
		ZIndex = 5,
	})
end

local function makeBar(button)
	local track, fill = motion:thinBar(button, "AmountBar", UDim2.fromOffset(8, 6))
	local durTrack, durFill = motion:durBar(button)
	return { Track = track, Fill = fill, Dur = durTrack, DurFill = durFill }
end

local function setBar(bar, kind, fraction)
	if not kind then
		bar.Track.Visible = false
		return
	end
	bar.Track.Visible = true
	bar.Fill.BackgroundColor3 = kind == "throw" and K.CORAL or CONFIG.Accent
	bar.Fill.Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1)
end

local function makeSlotHolder(parent, name, props)
	local holder = new("Frame", { Name = name .. "Holder", BackgroundTransparency = 1 }, parent)
	for key, value in pairs(props) do
		holder[key] = value
	end
	local button = textButton(holder, {
		Name = name,
		Size = UDim2.fromScale(1, 1),
		BorderSizePixel = 0,
	})
	return holder, button
end

local backpackSlots = {}
K.BACKPACK_SLOT_H = (560 - 208 - 3 * 8) / 4
for index = 1, CONFIG.BackpackSlots do
	local column = (index - 1) % 6
	local row = math.floor((index - 1) / 6)
	local holder, slot = makeSlotHolder(invPanel, "Slot" .. index, {
		Position = UDim2.new(column / 6, 20 - column * 16 / 3, 0, 208 + row * (K.BACKPACK_SLOT_H + 8)),
		Size = UDim2.new(1 / 6, -40 / 3, 0, K.BACKPACK_SLOT_H),
	})
	backpackSlots[index] = motion:slotParts(holder, slot, { itemIcon = itemIcon, text = text, makeBar = makeBar })
end

local craftPanel = panel(panels, "CraftingPanel", K.INV_W + K.PANEL_GAP, 0, K.CRAFT_W, 560)
craftPanel.Active = true
text(craftPanel, { Name = "CraftTitle", Position = UDim2.fromOffset(19, 7), Size = UDim2.fromOffset(300, 36), Text = "Crafting", TextSize = 30 })

local closeButton = textButton(craftPanel, {
	Name = "Close",
	Position = UDim2.new(1, -59, 0, 17),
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

local categoryButtons = {}
do
	local tabTextSize = 30 / CONFIG.FontScale
	local tabHeight = 40
	for _, order in ipairs({ K.CATEGORY_ORDER, K.TABLE_ORDER }) do
	local right = -59 - 8
	for index = #order, 1, -1 do
		local name = order[index]
		local label = K.TAB_TEXT[name] or name
		local width = math.ceil(textWidth(label, tabTextSize)) + 30
		right -= width
		local tab = textButton(craftPanel, {
			Name = name .. "Tab",
			Position = UDim2.new(1, right, 0, 17 + (41 - tabHeight) / 2),
			Size = UDim2.fromOffset(width, tabHeight),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.93,
			Text = label,
			TextSize = tabTextSize,
		})
		corner(tab, tabHeight / 2)
		categoryButtons[name] = tab
		right -= 8
	end
	end
end

local strips = {}
local stripFade = new("Frame", {
	Name = "StripFade",
	Position = UDim2.fromOffset(20, 73),
	Size = UDim2.new(1, -40, 0, 112),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
}, craftPanel)
for _, category in ipairs(K.ALL_CATS) do
	local strip = new("ScrollingFrame", {
		Name = "ItemStrip",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollingDirection = Enum.ScrollingDirection.X,
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 0,
		ScrollBarImageTransparency = 1,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		Visible = category == selectedCategory,
	}, stripFade)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}, strip)
	strips[category] = strip
end
motion:edgeFadeItems(strips, function()
	return panels.Visible
end)

local recipeTiles = {}
for _, category in ipairs(K.ALL_CATS) do
	for order, recipe in ipairs(RECIPES[category]) do
		local tile = textButton(strips[category], {
			Name = recipe.id,
			LayoutOrder = order,
			Size = UDim2.fromOffset(90, 100),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.95,
		})
		corner(tile, 10)
		local content = new("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
		}, tile)
		new("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
		}, content)
		local iconHolder = new("Frame", { LayoutOrder = 1, Size = UDim2.fromOffset(56, 56), BackgroundTransparency = 1 }, content)
		local icon = itemIcon(iconHolder, 66, UDim2.new(0.5, -2, 0.5, 2))
		icon.Set(recipe.id)
		local nameSize = 25 / CONFIG.FontScale
		local nameLines = 1
		local nameHolder = new("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 20 * nameLines), BackgroundTransparency = 1 }, content)
		local nameLabel = text(nameHolder, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 2),
			Size = UDim2.new(1, -8, 0, ts(nameSize) + 2),
			Text = ITEMS[recipe.id].Name,
			TextSize = nameSize,
			LineHeight = 0.82,
			TextWrapped = false,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		new("UITextSizeConstraint", { MaxTextSize = nameLabel.TextSize }, nameLabel)
		nameLabel.TextScaled = true
		local badge = new("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -5, 0, 5),
			Size = UDim2.fromOffset(18, 18),
			BackgroundColor3 = CONFIG.Accent,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 3,
		}, tile)
		corner(badge, 9)
		local badgeText = text(badge, {
			Size = UDim2.fromScale(1, 1),
			TextSize = 11,
			TextColor3 = CONFIG.DarkText,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 3,
		})
		local pop = new("UIScale", {}, tile)
		recipeTiles[category .. "|" .. recipe.id] = { Id = recipe.id, Button = tile, Icon = icon, NameLabel = nameLabel, Badge = badge, BadgeText = badgeText, Category = category, Pop = pop }
		motion:selectParts(recipeTiles[category .. "|" .. recipe.id], 10)
	end
end

local preview = new("Frame", {
	Name = "Preview",
	Position = UDim2.fromOffset(20, 198),
	Size = UDim2.new(0.5, -28, 0, 342),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.95,
	BorderSizePixel = 0,
}, craftPanel)
corner(preview, 12)
local previewIconHolder = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(156, 164), BackgroundTransparency = 1 }, preview)
local previewIcon = itemIcon(previewIconHolder, 156, UDim2.fromOffset(78, 91))
local previewNameHolder = new("Frame", { Name = "NameHolder", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.new(1, -25, 0, 31), BackgroundTransparency = 1 }, preview)
local previewName = text(previewNameHolder, {
	Position = UDim2.fromOffset(0, 16),
	Size = UDim2.fromScale(1, 1),
	TextSize = 39,
	TextXAlignment = Enum.TextXAlignment.Center,
})
local previewCategoryHolder = new("Frame", { Name = "CategoryHolder", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.new(1, -24, 0, 22), BackgroundTransparency = 1 }, preview)
local previewCategory = text(previewCategoryHolder, {
	Position = UDim2.fromOffset(0, 30),
	Size = UDim2.fromScale(1, 1),
	TextSize = 32 / CONFIG.FontScale,
	TextTransparency = 0.3,
	TextXAlignment = Enum.TextXAlignment.Center,
})
local previewDescHolder = new("Frame", { Name = "DescHolder", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(240, 0), BackgroundTransparency = 1 }, preview)
local previewDesc = text(previewDescHolder, {
	Position = UDim2.fromOffset(0, 13),
	Size = UDim2.fromScale(1, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	TextSize = 32 / CONFIG.FontScale,
	TextTransparency = 0.15,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextYAlignment = Enum.TextYAlignment.Top,
})
new("UIPadding", { PaddingTop = UDim.new(0, 12) }, previewDesc)

local function layoutPreview()
	local descHeight = 0
	if previewDesc.Text ~= "" then
		descHeight = TextService:GetTextSize(previewDesc.Text, previewDesc.TextSize, CONFIG.FontEnum, Vector2.new(240, 2000)).Y
	end
	local descHolderHeight = 13 + 12 + descHeight
	local gap = 4
	local total = 164 + 31 + 22 + descHolderHeight + gap * 3
	local y = (342 - total) / 2
	previewIconHolder.Position = UDim2.new(0.5, 0, 0, y)
	y += 164 + gap
	previewNameHolder.Position = UDim2.new(0.5, 0, 0, y)
	y += 31 + gap
	previewCategoryHolder.Position = UDim2.new(0.5, 0, 0, y)
	y += 22 + gap
	previewDescHolder.Position = UDim2.new(0.5, 0, 0, y)
	previewDescHolder.Size = UDim2.fromOffset(240, descHolderHeight)
end

local right = new("Frame", {
	Name = "Requirements",
	Position = UDim2.new(0.5, 8, 0, 198),
	Size = UDim2.new(0.5, -28, 0, 342),
	BackgroundTransparency = 1,
}, craftPanel)
text(right, { Size = UDim2.new(1, 0, 0, 20), Text = "Required materials", TextSize = 30 / CONFIG.FontScale, TextTransparency = 0.3 })

local materialRows = {}
for index = 1, 5 do
	local row = new("Frame", {
		Position = UDim2.fromOffset(0, 31 + (index - 1) * 60),
		Size = UDim2.new(1, 0, 0, 52),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.94,
		BorderSizePixel = 0,
		Visible = false,
	}, right)
	corner(row, 10)
	local icon = itemIcon(row, 42, UDim2.fromOffset(32, 26))
	local name = text(row, { Position = UDim2.fromOffset(64, 4), Size = UDim2.fromOffset(149, 20), TextSize = 30 / CONFIG.FontScale })
	local status = text(row, { Position = UDim2.fromOffset(65, 28), Size = UDim2.fromOffset(150, 16), TextSize = 24 / CONFIG.FontScale })
	local amount = text(row, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -13, 0, -1),
		Size = UDim2.fromOffset(80, 52),
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	materialRows[index] = { Row = row, Icon = icon, Name = name, Status = status, Amount = amount }
end

local noRecipe = new("Frame", {
	Position = UDim2.fromOffset(0, 31),
	Size = UDim2.new(1, 0, 0, 56),
	BackgroundTransparency = 1,
	Visible = false,
}, right)
corner(noRecipe, 10)
stroke(noRecipe, CONFIG.Text, 2, 0.8)
text(noRecipe, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -32, 0, 56), Text = "Recipe not set yet", TextTransparency = 0.25 })

local queuedLabel = text(right, { Position = UDim2.fromOffset(0, 256), Size = UDim2.fromOffset(180, 26), TextSize = 17, TextTransparency = 0.3 })
local clearButton = textButton(right, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 256),
	Size = UDim2.fromOffset(104, 26),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.92,
	Text = "Clear queue",
	TextSize = 15,
	Visible = false,
})
corner(clearButton, 13)

local craftButton = textButton(right, {
	Position = UDim2.fromOffset(0, 290),
	Size = UDim2.new(1, 0, 0, 52),
	BackgroundColor3 = CONFIG.Accent,
	TextSize = 32,
	Text = "Craft",
})
corner(craftButton, 12)

K.HOTBAR_SLOT, K.HOTBAR_GAP = 62, 6
K.BAG_SLOT = K.HOTBAR_SLOT * 0.8
K.HOTBAR_W = K.HOTBAR_COUNT * K.HOTBAR_SLOT + (K.HOTBAR_COUNT - 1) * K.HOTBAR_GAP

local hotbarGroup = new("Frame", {
	Name = "HotbarGroup",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -9),
	Size = UDim2.fromOffset(K.HOTBAR_W, K.HOTBAR_SLOT),
	BackgroundTransparency = 1,
}, gui)
local hotbarScale = new("UIScale", {}, hotbarGroup)

local hotbar = new("Frame", {
	Name = "Hotbar",
	Size = UDim2.fromOffset(K.HOTBAR_W, K.HOTBAR_SLOT),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
}, hotbarGroup)

local function hotbarBox(parent, name, index, size)
	size = size or K.HOTBAR_SLOT
	local box = textButton(parent, {
		Name = name,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, (index - 1) * (K.HOTBAR_SLOT + K.HOTBAR_GAP), 0.5, 0),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = CONFIG.PanelColor,
		BackgroundTransparency = 0.45,
	})
	corner(box, 4)
	return box
end

local hotbarSlots = {}
for index = 1, K.HOTBAR_COUNT do
	local holder, slot = makeSlotHolder(hotbar, "Hotbar" .. index, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, (index - 1) * (K.HOTBAR_SLOT + K.HOTBAR_GAP), 0.5, 0),
		Size = UDim2.fromOffset(K.HOTBAR_SLOT, K.HOTBAR_SLOT),
	})
	slot.BackgroundColor3 = CONFIG.PanelColor
	slot.BackgroundTransparency = 0.45
	corner(slot, 4)
	local ring = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, slot)
	corner(ring, 4)
	local outline = stroke(ring, CONFIG.Accent, 2, 1)
	local icon = itemIcon(slot, 48 * K.HOTBAR_SLOT / 72, UDim2.fromScale(0.5, 0.5))
	local count = text(slot, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -5, 1, -3),
		Size = UDim2.fromOffset(40, 16),
		TextSize = 22 / CONFIG.FontScale,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 2,
	})
	local bar = makeBar(slot)
	local fade, scale = motion:equipLook(slot)
	hotbarSlots[index] = { Holder = holder, Button = slot, Stroke = outline, Icon = icon, Count = count, Bar = bar, Fade = fade, Scale = scale }
	motion:selectParts(hotbarSlots[index], 4)
end

local keyboard = UserInputService.KeyboardEnabled
local openButton = hotbarBox(hotbarGroup, "OpenInventory", K.HOTBAR_COUNT + 1, K.BAG_SLOT)
do
	K.BAG_X = K.HOTBAR_COUNT * (K.HOTBAR_SLOT + K.HOTBAR_GAP) + K.BAG_SLOT / 2
	openButton.AnchorPoint = Vector2.new(0.5, 0.5)
	openButton.Position = UDim2.new(0, K.BAG_X, 0.5, 0)
	K.bagScale = new("UIScale", {}, openButton)
	new("ImageLabel", {
		Name = "BagIcon",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(K.BAG_SLOT * 0.58, K.BAG_SLOT * 0.58),
		BackgroundTransparency = 1,
		Image = CONFIG.BagIcon,
		ScaleType = Enum.ScaleType.Fit,
	}, openButton)
	if keyboard then
		local keyHint = text(openButton, { Name = "KeyHint", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -2), Size = UDim2.fromOffset(40, 14), Text = "TAB", TextSize = 11, TextTransparency = 0.35, TextXAlignment = Enum.TextXAlignment.Center })
		local HS = require(game:GetService("ReplicatedStorage"):WaitForChild("HorizonSettings"))
		local function showKey()
			local k = HS.bind("Inventory") or CONFIG.ToggleKey
			local short = { LeftShift = "Shift", RightShift = "Shift", LeftControl = "Ctrl", RightControl = "Ctrl", LeftAlt = "Alt", RightAlt = "Alt", Return = "Enter", CapsLock = "Caps" }
			keyHint.Text = string.upper(short[k.Name] or k.Name)
		end
		HS.Changed:Connect(function(key)
			if key == "binds" then
				showKey()
			end
		end)
		showKey()
	end
end


local hotName = text(gui, {
	Name = "HeldItemName",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -105),
	Size = UDim2.fromOffset(400, 24),
	TextSize = 22,
	TextTransparency = 1,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextStrokeTransparency = 1,
})
local hotNameScale = new("UIScale", {}, hotName)

local progressHome = UDim2.new(1, -12, 0, 0)
local progressAway = UDim2.new(1, 12, 0, 0)

K.progressHolder = new("Frame", {
	Name = "CraftingProgressHolder",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ZIndex = 0,
}, gui)
local progress = new("Frame", {
	Name = "CraftingProgress",
	AnchorPoint = Vector2.new(1, 0),
	Position = progressAway,
	Size = UDim2.fromOffset(190, 30),
	BackgroundTransparency = 1,
	Visible = false,
}, K.progressHolder)
K.progressScale = hudScale(progress)
do
	local me = game:GetService("Players").LocalPlayer
	local function showHolder()
		K.progressHolder.Visible = me:GetAttribute("MenuOpen") ~= true
	end
	me:GetAttributeChangedSignal("MenuOpen"):Connect(showHolder)
	showHolder()
	task.spawn(function()
		while gui.Parent do
			local clockGui = playerGui:FindFirstChild("HorizonClockHUD")
			local clock = clockGui and clockGui:FindFirstChild("Clock", true)
			local s = K.progressScale.Scale
			local y = 64 * s
			if clock and clock.AbsoluteSize.Y > 0 then
				y = clock.AbsolutePosition.Y + clock.AbsoluteSize.Y - gui.AbsolutePosition.Y + 6 * s
			end
			K.progressHolder.Position = UDim2.fromOffset(0, math.floor(y + 0.5))
			task.wait(0.25)
		end
	end)
end

local progressTitle = text(progress, {
	Size = UDim2.fromOffset(148, 20),
	TextSize = 17,
	TextColor3 = Color3.new(1, 1, 1),
	TextTruncate = Enum.TextTruncate.AtEnd,
	TextStrokeTransparency = 1,
})
local progressAmount = text(progress, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromOffset(190, 0),
	Size = UDim2.fromOffset(42, 20),
	TextSize = 17,
	TextColor3 = Color3.new(1, 1, 1),
	TextXAlignment = Enum.TextXAlignment.Right,
	TextStrokeTransparency = 1,
})
local amountScale = new("UIScale", {}, progressAmount)
local barBack = new("Frame", {
	Position = UDim2.fromOffset(0, 24),
	Size = UDim2.fromOffset(190, 4),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.8,
	BorderSizePixel = 0,
	ClipsDescendants = true,
}, progress)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, barBack)
local barFill = new("Frame", {
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = CONFIG.Accent,
	BorderSizePixel = 0,
}, barBack)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, barFill)

K.titleShadow = new("UIShadow", { Mode = Enum.ApplyShadowMode.Text, Color = Color3.new(0, 0, 0), Offset = UDim2.fromOffset(0, 1), BlurRadius = UDim.new(0, 3), Transparency = 1 }, progressTitle)
K.amountShadow = new("UIShadow", { Mode = Enum.ApplyShadowMode.Text, Color = Color3.new(0, 0, 0), Offset = UDim2.fromOffset(0, 1), BlurRadius = UDim.new(0, 3), Transparency = 1 }, progressAmount)
local progressAlpha = new("NumberValue", { Name = "ProgressAlpha", Value = 1 }, gui)
local function applyProgressAlpha()
	local a = progressAlpha.Value
	progressTitle.TextTransparency = a
	progressAmount.TextTransparency = a
	K.titleShadow.Transparency = 0.55 + 0.45 * a
	K.amountShadow.Transparency = 0.55 + 0.45 * a
	barBack.BackgroundTransparency = 0.8 + 0.2 * a
	barFill.BackgroundTransparency = a
end
progressAlpha.Changed:Connect(applyProgressAlpha)
applyProgressAlpha()

local PP = {}
PP.frame = new("Frame", {
	Name = "PanelProgress",
	Position = UDim2.fromOffset(0, 215),
	Size = UDim2.new(1, 0, 0, 32),
	BackgroundTransparency = 1,
	Visible = false,
}, right)
PP.title = text(PP.frame, {
	Size = UDim2.new(1, -56, 0, 20),
	TextSize = 17,
	TextTruncate = Enum.TextTruncate.AtEnd,
})
PP.amount = text(PP.frame, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 0),
	Size = UDim2.fromOffset(52, 20),
	TextSize = 17,
	TextXAlignment = Enum.TextXAlignment.Right,
})
PP.back = new("Frame", {
	Position = UDim2.fromOffset(0, 25),
	Size = UDim2.new(1, 0, 0, 5),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.85,
	BorderSizePixel = 0,
	ClipsDescendants = true,
}, PP.frame)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, PP.back)
PP.fill = new("Frame", {
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = CONFIG.Accent,
	BorderSizePixel = 0,
}, PP.back)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, PP.fill)
function PP.sync()
	PP.frame.Visible = progress.Visible
	PP.title.Text = progressTitle.Text
	PP.amount.Text = progressAmount.Text
	PP.fill.Size = barFill.Size
	local a = progressAlpha.Value
	PP.title.TextTransparency = a
	PP.amount.TextTransparency = 0.25 + 0.75 * a
	PP.back.BackgroundTransparency = 0.85 + 0.15 * a
	PP.fill.BackgroundTransparency = a
end

local function applyStretch(k)
	if dashesBuilt and math.abs(k - stretch) < 0.001 then
		return
	end
	dashesBuilt = true
	stretch = k
	local st = CONFIG.Station and CONFIG.Station.def
	local invW = K.INV_W * k
	local craftW = (st and K.INV_W or K.CRAFT_W) * k
	K.MENU_W = invW + K.PANEL_GAP + craftW
	craftW = craftW * (K.TABLE and 1.25 or 1)
	K.CRAFT_HOME = UDim2.fromOffset(K.TABLE and (K.MENU_W - craftW) / 2 or invW + K.PANEL_GAP, 0)
	canvas.Size = UDim2.fromOffset(K.MENU_W, K.MENU_H)
	invPanel.Size = UDim2.fromOffset(invW - 1, K.MENU_H + K.INV_EXTRA_H)
	craftPanel.Size = UDim2.fromOffset(craftW, K.MENU_H)
	invPanel.Position = K.INV_HOME
	craftPanel.Position = K.CRAFT_HOME
	if st then
		st.Panel.Size = UDim2.fromOffset(craftW - 1, K.MENU_H + K.INV_EXTRA_H)
		st.Panel.Position = K.CRAFT_HOME
	end
	for _, tile in pairs(recipeTiles) do
		tile.Button.Size = UDim2.fromOffset(90 * k, 100)
	end
	local slotSide = (invW - 1) / 6 - 40 / 3
	for index, slot in ipairs(backpackSlots) do
		local column = (index - 1) % 6
		local row = math.floor((index - 1) / 6)
		slot.Holder.Position = UDim2.new(column / 6, 20 - column * 16 / 3, 0, 208 + row * (slotSide + 8))
		slot.Holder.Size = UDim2.new(1 / 6, -40 / 3, 0, slotSide)
	end
	if CONFIG.Station then
		CONFIG.Station.layout(slotSide)
	end
end

function K.layoutOf(name)
	local mobile = playerGui:FindFirstChild("HorizonMobileButtons")
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	pcall(function()
		touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end)
	if not (mobile and touch) then
		return 0, 0, 1
	end
	return tonumber(mobile:GetAttribute(name .. "X")) or 0, tonumber(mobile:GetAttribute(name .. "Y")) or 0, (tonumber(mobile:GetAttribute(name .. "Size")) or 100) / 100
end

local function updateScale()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local viewport = camera.ViewportSize
	local topInset = GuiService:GetGuiInset().Y

	local sc = math.min(viewport.X / CONFIG.DesignWidth, viewport.Y / CONFIG.DesignHeight)
	for _, uiScale in ipairs(hudScales) do
		uiScale.Scale = sc
	end

	local touchOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local hb = touchOnly and 0.7 * math.clamp(viewport.Y / 414, 0.8, 1.6) or sc * CONFIG.HotbarBoost
	local hx, hy, hk = K.layoutOf("Hotbar")
	local bx, by, bk = hx, hy, hk
	hotbarScale.Scale = hb * hk
	hotNameScale.Scale = hb
	hotbarGroup.Position = UDim2.new(0.5, hx, 1, -(touchOnly and 14 / 0.7 or 9) * hb + hy)
	hotName.Position = UDim2.new(0.5, hx, 1, -(16 + (touchOnly and 8 / 0.7 or 0) + K.HOTBAR_SLOT * hk) * hb + hy)
	openButton.Position = UDim2.fromOffset(K.HOTBAR_W / 2 + ((K.BAG_X - K.HOTBAR_W / 2) * hb + bx - hx) / (hb * hk), K.HOTBAR_SLOT + (-K.HOTBAR_SLOT / 2 * hb + by - hy) / (hb * hk))
	K.bagScale.Scale = bk / hk

	K.progressScale.Scale = sc * 1.25
	progressHome = UDim2.new(1, -12 * sc, 0, 0)
	progressAway = UDim2.new(1, 12 * sc, 0, 0)
	progress.Position = progress.Visible and progressHome or progressAway

	local gap = 8 * sc
	local top = math.max(topInset, 48 * sc) + 2 * sc
	local bottom = viewport.Y - (14 + K.HOTBAR_SLOT) * hb - (28 + K.INV_EXTRA_H) * sc
	local availH = math.max(100, bottom - top)
	local availW = viewport.X - gap * 2
	local fitH = math.min(sc, availH / K.MENU_H)
	applyStretch(math.clamp((viewport.X * CONFIG.MenuWidthFraction / fitH - K.PANEL_GAP) / (K.INV_W + (CONFIG.Station and CONFIG.Station.def and K.INV_W or K.CRAFT_W)), 1, CONFIG.MaxWidthStretch))
	local menuScale = math.min(fitH, availW / K.MENU_W)
	canvasScale.Scale = menuScale
	canvas.Position = UDim2.fromOffset(viewport.X / 2, top + availH / 2)
end
local cameraConnection
local function watchCamera()
	if cameraConnection then
		cameraConnection:Disconnect()
	end
	local camera = workspace.CurrentCamera
	if camera then
		cameraConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	end
	updateScale()
end
watchCamera()
local cameraWatch = workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
do
	local watched, connection = nil, nil
	local function watchLayout()
		local mobile = playerGui:FindFirstChild("HorizonMobileButtons")
		if mobile ~= watched then
			if connection then
				connection:Disconnect()
			end
			watched = mobile
			connection = mobile and mobile.AttributeChanged:Connect(function(attr)
				if attr:sub(1, 6) == "Hotbar" or attr:sub(1, 3) == "Bag" then
					updateScale()
				end
			end)
		end
		updateScale()
	end
	playerGui.ChildAdded:Connect(function(child)
		if child.Name == "HorizonMobileButtons" then
			task.defer(watchLayout)
		end
	end)
	pcall(function()
		UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateScale)
	end)
	watchLayout()
end

local function validatePick()
	if not pick then
		return
	end
	local entry = slotsOf(pick.area)[pick.i]
	if not entry then
		pick = nil
	elseif pick.n and pick.n >= entry.n then
		pick.n = nil
	end
end

K.spoilSeen = {}
K.spoilSeenN = 0
function K.spoilLook(ui, area, entry)
	local life = entry and ITEMS[entry.id] and ITEMS[entry.id].Spoil
	local label = ui.SpoilTime
	if not (life and type(entry.d) == "number") or (ui.Hidden or 0) > 0 then
		if label then
			label.Visible = false
		end
		return
	end
	local now = workspace:GetServerTimeNow()
	local left = entry.d - now
	local st = CONFIG.Station
	local slow = area == "st" and st.def and K.stId and st.def.ServerId == K.stId and Shared.PRESERVE[K.stKind or ""] or nil
	if slow then
		local key = K.stId .. ":" .. entry.d
		local at = K.spoilSeen[key]
		if not at then
			if K.spoilSeenN > 400 then
				table.clear(K.spoilSeen)
				K.spoilSeenN = 0
			end
			at = now
			K.spoilSeen[key] = at
			K.spoilSeenN += 1
		end
		left = (entry.d - at) * slow - (now - at)
	end
	local s = math.max(math.ceil(left), 0)
	if not label then
		label = text(ui.Button, {
			Name = "SpoilTime",
			Position = UDim2.fromOffset(7, 4),
			Size = UDim2.fromOffset(60, 16),
			TextSize = 21 / CONFIG.FontScale,
			ZIndex = 2,
		})
		ui.SpoilTime = label
	end
	label.Text = s >= 3600 and (math.floor(s / 3600) .. "h " .. math.floor(s % 3600 / 60) .. "m") or (math.floor(s / 60) .. ":" .. string.format("%02d", s % 60))
	local f = math.clamp(left / (life * (slow or 1)), 0, 1)
	local color = f <= 0.15 and CONFIG.DurabilityLow or f <= 0.4 and CONFIG.Accent or CONFIG.Text
	label.TextColor3 = color
	label.Visible = true
end

local function renderSlot(ui, area, index)
	local entry = slotsOf(area)[index]
	local hidden = (ui.Hidden or 0) > 0
	local dragging = hold and hold.drag and hold.area == area and hold.i == index
	ui.Icon.Set((entry and not hidden) and entry.id or nil)
	local dim = dragging and not hold.dragAmount or false
	if ui.Dimmed ~= dim then
		ui.Dimmed = dim
		if ui.DimTween then
			ui.DimTween:Cancel()
		end
		ui.DimTween = tween(ui.Icon.Image, dim and 0.1 or 0.25, { ImageTransparency = dim and 0.35 or 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	end
	local holding = hold and hold.shown and hold.area == area and hold.i == index
	local picked = pick ~= nil and pick.area == area and pick.i == index
	local amount = nil
	if holding and hold.kind == "pick" then
		amount = hold.amount
	elseif picked and pick.n then
		amount = pick.n
	end
	if hidden then
		ui.Count.Text = ""
	elseif ui.FrozenCount then
		ui.Count.Text = ui.FrozenCount
		ui.Count.TextColor3 = CONFIG.Text
	elseif dragging and hold.dragAmount and entry then
		local left = entry.n - hold.dragAmount
		ui.Count.Text = left > 1 and tostring(left) or ""
		ui.Count.TextColor3 = CONFIG.Text
	elseif entry and amount then
		ui.Count.Text = amount .. "/" .. entry.n
		ui.Count.TextColor3 = CONFIG.Accent
	else
		ui.Count.Text = (entry and entry.n > 1) and tostring(entry.n) or ""
		ui.Count.TextColor3 = CONFIG.Text
	end
	if holding and hold.kind == "throw" then
		setBar(ui.Bar, "throw", hold.progress)
	elseif entry and amount then
		setBar(ui.Bar, "pick", amount / entry.n)
	else
		setBar(ui.Bar, nil)
	end
	local max = entry and not hidden and ITEMS[entry.id].Durability or nil
	local left = max and (entry.d or max) or nil
	ui.Bar.Dur.Visible = left ~= nil
	if left then
		local f = math.clamp(left / max, 0, 1)
		ui.Bar.DurFill.Size = UDim2.fromScale(f, 1)
		ui.Bar.DurFill.BackgroundColor3 = f <= 0.1 and CONFIG.DurabilityLow or f <= 0.3 and CONFIG.Accent or CONFIG.Text
	end
	K.spoilLook(ui, area, not hidden and entry or nil)
	local hovered = hoverKey == area .. index
	local level = (picked or (holding and hold.kind == "pick")) and 2 or (hovered or (pc ~= nil and pc.marks[area .. index] == true)) and 1 or 0
	if area == "hb" then
		motion:setEquipped(ui, selectedHotbar == index)
	end
	motion:selectLook(ui, level, snapOutlines)
end

local function headerText()
	local area, index, amount
	if hold and hold.shown and hold.kind == "pick" then
		area, index, amount = hold.area, hold.i, hold.amount
	elseif pick then
		area, index, amount = pick.area, pick.i, pick.n
	end
	local entry = area and slotsOf(area)[index]
	if not entry then
		return ""
	end
	local name = ITEMS[entry.id].Name
	local max = ITEMS[entry.id].Durability
	if max then
		return name .. "  " .. math.floor(entry.d or max) .. "/" .. max, area
	end
	if amount then
		return name .. "  " .. amount .. " / " .. entry.n, area
	end
	return name .. "  x" .. entry.n, area
end

local function refreshInventory()
	validatePick()
	local used = 0
	for index, ui in ipairs(backpackSlots) do
		if bp[index] then
			used += 1
		end
		renderSlot(ui, "bp", index)
	end
	usedLabel.Text = used .. " / " .. CONFIG.BackpackSlots
	for slotName, ui in pairs(equipSlots) do
		local item = worn[slotName]
		local hidden = (ui.Hidden or 0) > 0
		ui.WornIcon.Set((item and not hidden) and item.id or nil)
		local on = item ~= nil and not hidden
		if ui.Worn ~= on then
			ui.Worn = on
			tween(ui.Label, 0.12, { TextTransparency = on and 0 or 0.45 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		end
		local max = on and ITEMS[item.id].Durability
		local f = max and math.clamp((item.d or max) / max, 0, 1) or nil
		ui.DurTrack.Visible = f ~= nil
		if f then
			ui.DurFill.Size = UDim2.fromScale(1, f)
			ui.DurFill.BackgroundColor3 = f <= 0.1 and CONFIG.DurabilityLow or f <= 0.3 and CONFIG.Accent or CONFIG.Text
		end
		if ui.Faded then
			ui.Faded.Visible = item == nil or hidden
		end
		local ghostId = K.touch() and hoverKey == "eq" .. slotName and K.hoverId and ITEMS[K.hoverId] and ITEMS[K.hoverId].Wear == slotName and K.hoverId or nil
		ui.Ghost.Set(ghostId)
		if ghostId and ui.Ghost.Image.IsLoaded == true then
			ui.WornIcon.Image.Visible = false
			if ui.Faded then
				ui.Faded.Visible = false
			end
		end
		if ui.Lit ~= (ghostId ~= nil) then
			ui.Lit = ghostId ~= nil
			tween(ui.HoverGlow, 0.12, { BackgroundTransparency = ui.Lit and 0 or 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		end
		motion:selectLook(ui, hoverKey == "eq" .. slotName and 1 or 0)
	end
	motion:info(invInfo, headerText())
end

local function queuedCount(id)
	local n = 0
	for _, job in ipairs(queue) do
		if job.id == id then
			n += job.count
		end
	end
	return n
end

local function refreshCrafting(instant)
	for name, tab in pairs(categoryButtons) do
		local on = name == selectedCategory
		tab.BackgroundColor3 = on and CONFIG.Accent or Color3.new(1, 1, 1)
		tab.BackgroundTransparency = on and 0 or 0.93
		tab.TextColor3 = on and CONFIG.DarkText or CONFIG.Text
		tab.Visible = (K.TAB_TEXT[name] ~= nil) == (K.TABLE == true)
	end

	for category, strip in pairs(strips) do
		strip.Visible = category == selectedCategory
	end

	local recipe = currentRecipe()
	for _, tile in pairs(recipeTiles) do
		local id = tile.Id
		local on = id == recipe.id
		local n = queuedCount(id)
		if instant then
			tile.Level = nil
		end
		motion:selectLook(tile, on and 2 or 0, instant)
		local faded = maxCraftable(findRecipe(id)) == 0 and n == 0
		tile.Icon.SetFaded(faded)
		tile.NameLabel.TextTransparency = faded and 0.55 or 0
		tile.Badge.Visible = n > 0
		tile.BadgeText.Text = "x" .. n
		tile.Badge.Size = UDim2.fromOffset(math.max(18, math.ceil(textWidth("x" .. n, 11)) + 8), 18)
	end

	local item = ITEMS[recipe.id]
	previewIcon.Set(recipe.id)
	previewName.Text = item.Name
	previewCategory.Text = K.TAB_TEXT[selectedCategory] or selectedCategory
	previewDesc.Text = K.touch() and (item.Desc or ""):gsub("Press E on it", "Tap it"):gsub("Press E", "Tap") or item.Desc or ""
	layoutPreview()

	local mats = recipe.mats or {}
	local tight = #mats > 3
	local h = tight and 34 or 52
	for index, row in ipairs(materialRows) do
		local mat = mats[index]
		row.Row.Visible = mat ~= nil
		row.Row.Position = UDim2.fromOffset(0, 31 + (index - 1) * (tight and 37 or 60))
		row.Row.Size = UDim2.new(1, 0, 0, h)
		row.Icon.Image.Size = UDim2.fromOffset(tight and 28 or 42, tight and 28 or 42)
		row.Icon.Image.Position = UDim2.fromOffset(32, h / 2)
		row.Name.Position = UDim2.fromOffset(64, tight and 7 or 4)
		row.Status.Visible = not tight
		row.Amount.Size = UDim2.fromOffset(80, h)
		if mat then
			local have = math.max(0, available(mat[1]))
			local ok = have >= mat[2]
			row.Icon.Set(mat[1])
			row.Name.Text = ITEMS[mat[1]].Name
			row.Status.Text = ok and "Ready" or ("Need " .. (mat[2] - have) .. " more")
			row.Status.TextColor3 = ok and CONFIG.Accent or CONFIG.Missing
			row.Amount.Text = have .. " / " .. mat[2]
			row.Amount.TextColor3 = ok and CONFIG.Text or CONFIG.Missing
		end
	end
	noRecipe.Visible = recipe.mats == nil

	local maxN = maxCraftable(recipe)
	local full = not canQueue(recipe)
	local can = maxN > 0 and not full
	craftButton.Text = full and "Queue full" or (maxN > 0 and "Craft" or (recipe.mats and "Missing materials" or "Recipe not set"))
	craftButton.BackgroundColor3 = can and CONFIG.Accent or Color3.new(1, 1, 1)
	craftButton.BackgroundTransparency = can and 0 or 0.92
	craftButton.TextColor3 = can and CONFIG.DarkText or CONFIG.Text
	craftButton.TextTransparency = can and 0 or 0.4
	craftButton.Active = can

	local n = queuedCount(recipe.id)
	queuedLabel.Text = n > 0 and (n .. " in queue") or ""
	clearButton.Visible = #queue > 0
end

local function refreshHotbar()
	validatePick()
	for index, ui in ipairs(hotbarSlots) do
		renderSlot(ui, "hb", index)
	end
	local held = hb[selectedHotbar]
	if held then
		hotName.Text = ITEMS[held.id].Name
	end
	motion:info(invInfo, headerText())
end

local function refreshSlots()
	refreshInventory()
	refreshHotbar()
	local st = CONFIG.Station
	if st then
		st.refresh(renderSlot)
		st.picked(pick and pick.area, pick and pick.i)
	end
end

local progressState = "hidden"
local progressTweens = {}
local progressToken = 0
local displayedFill = 0
local draining = false

local function stopProgressTweens()
	for _, t in ipairs(progressTweens) do
		t:Cancel()
	end
	table.clear(progressTweens)
end

local function updateProgressText()
	local job = queue[1]
	if job then
		progressTitle.Text = "Crafting " .. ITEMS[job.id].Name
		progressAmount.Text = "x" .. job.count
	elseif finishing then
		progressTitle.Text = "Crafted " .. ITEMS[finishing.id].Name
		progressAmount.Text = "x" .. finishing.total
	end

	local amountWidth = math.ceil(textWidth(progressAmount.Text, 17))
	progressAmount.Size = UDim2.fromOffset(amountWidth, 20)
	progressTitle.Size = UDim2.fromOffset(190 - amountWidth - 8, 20)
end

local function showProgress()
	progressToken += 1
	updateProgressText()
	if progressState == "showing" then
		return
	end
	stopProgressTweens()
	if progressState == "hidden" then
		progress.Position = progressAway
		progressAlpha.Value = 1
		displayedFill = 0
		barFill.Size = UDim2.fromScale(0, 1)
	end
	progress.Visible = true
	progressState = "showing"
	table.insert(progressTweens, tween(progress, 0.2, { Position = progressHome }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out))
	table.insert(progressTweens, tween(progressAlpha, 0.16, { Value = 0 }))
end

local function hideProgress()
	progressToken += 1
	local token = progressToken
	stopProgressTweens()
	progressState = "leaving"
	local out = tween(progress, 0.2, { Position = progressAway }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
	table.insert(progressTweens, out)
	table.insert(progressTweens, tween(progressAlpha, 0.16, { Value = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In))
	out.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and token == progressToken then
			progress.Visible = false
			progressState = "hidden"
			finishing = nil
		end
	end)
end

local function finishProgress(job)
	finishing = { id = job.id, total = job.total }
	updateProgressText()
	craftSound:Play()
	progressToken += 1
	local token = progressToken
	task.delay(0.65, function()
		if token ~= progressToken or #queue > 0 then
			return
		end
		hideProgress()
	end)
end

local function popAmount()
	amountScale.Scale = 1
end

local function flashItem(id)
	local old = K.prevBase and K.prevBase.bp or {}
	for index, slot in ipairs(backpackSlots) do
		local entry = bp[index]
		local before = old[index]
		if entry and entry.id == id and not slot.Outlined and not (before and before.id == id and before.n >= entry.n) then
			if K.touch() then
				if slot.Fill then
					slot.Fill.BackgroundTransparency = 0
					tween(slot.Fill, 0.6, { BackgroundTransparency = 1 })
				end
			else
				slot.Stroke.Transparency = 0
				tween(slot.Stroke, 0.6, { Transparency = 1 })
			end
		end
	end
end

K.clearGhosts = function()
	for _, list in ipairs({ bp, hb }) do
		for i, e in pairs(list) do
			if e.g then
				e.n -= e.g
				e.g = nil
				if e.n <= 0 then
					list[i] = nil
				end
			end
		end
	end
end

shared.InvPredictGive = function(id, amount)
	local def = ITEMS[id]
	if not K.ready or not def or type(amount) ~= "number" or amount < 1 then
		return
	end
	local cap = def.Stack or math.huge
	local stacks = not (def.Tool or def.Durability or def.Wear)
	if stacks then
		for _, area in ipairs({ "bp", "hb" }) do
			local list = slotsOf(area)
			for index = 1, sizeOf(area) do
				local entry = list[index]
				if amount > 0 and entry and entry.id == id and entry.n < cap then
					local put = math.min(amount, cap - entry.n)
					entry.n += put
					entry.g = (entry.g or 0) + put
					amount -= put
				end
			end
		end
	end
	for _, area in ipairs({ "hb", "bp" }) do
		local list = slotsOf(area)
		for index = 1, sizeOf(area) do
			if amount > 0 and not list[index] then
				local put = stacks and math.min(amount, cap) or amount
				list[index] = { id = id, n = put, g = put }
				amount -= put
			end
		end
	end
	refreshSlots()
	local stamp = os.clock()
	K.ghostAt = stamp
	task.delay(2.5, function()
		if K.ghostAt == stamp then
			K.clearGhosts()
			refreshSlots()
		end
	end)
end

local function requestCraft(recipe, amount)
	if amount < 1 or not canQueue(recipe) then
		return
	end
	if #queue == 0 then
		local def = ITEMS[recipe.id]
		local stacks = def and not (def.Tool or def.Durability or def.Wear)
		local room = false
		for _, area in ipairs({ { bp, CONFIG.BackpackSlots }, { hb, K.HOTBAR_COUNT } }) do
			for i = 1, area[2] do
				local e = area[1][i]
				local used = false
				for _, mat in ipairs(recipe.mats or {}) do
					used = used or (e and e.id == mat[1] and e.n <= mat[2])
				end
				if not e or used or (stacks and e.id == recipe.id) then
					room = true
					break
				end
			end
			if room then
				break
			end
		end
		if not room then
			motion:toast(recipe.id, "Backpack is full")
			return
		end
	end
	if #queue == 0 then
		K.craftGuess = true
		unitElapsed = 0
	end
	remote:FireServer("craft", recipe.id, amount)
	local last = queue[#queue]
	if last and last.id == recipe.id then
		last.count += amount
		last.total += amount
	else
		table.insert(queue, {
			id = recipe.id,
			dur = K.CRAFT_TIME[recipe.id] or 3,
			mats = recipe.mats,
			count = amount,
			total = amount,
		})
	end
	if finishing then
		draining = true
	end
	finishing = nil
	showProgress()
	refreshSlots()
	refreshCrafting()
end

local function clearQueue()
	if #queue == 0 then
		return
	end
	remote:FireServer("clear")
	queue = {}
	unitStarted = false
	unitElapsed = 0
	hideProgress()
	updateProgressText()
	refreshCrafting()
end

local touchControlsBefore = nil
local freeze = motion:freezer()
local menuTweens = {}
local function stopMenuTweens()
	for _, t in ipairs(menuTweens) do
		t:Cancel()
	end
	table.clear(menuTweens)
end
local function menuTween(object, duration, props, style, direction)
	local t = tween(object, duration, props, style, direction)
	table.insert(menuTweens, t)
	return t
end

local fader = motion:fader(panels)
local fadeValue, textFadeValue = fader.value, fader.textValue
local applyFade, startFade, endFade = fader.apply, fader.start, fader.finish

local menuLockUntil = 0
local function setOpen(open)
	if isOpen == open and panels.Visible == open then
		return
	end
	if os.clock() < menuLockUntil then
		return
	end
	if open then
		local sign = playerGui:FindFirstChild("HorizonSignUI")
		local signPanel = sign and sign:FindFirstChild("SignPanel", true)
		if signPanel and signPanel.Visible then
			return
		end
	end
	menuLockUntil = os.clock() + (open and 0.26 or 0.18) + 0.1
	if open and K.TABLE and not K.TABLE_OPENING then
		K.setTable(false)
	end
	isOpen = open
	modal.Visible = open
	game:GetService("Players").LocalPlayer:SetAttribute("InvOpen", open or nil)
	if open then
		game:GetService("Players").LocalPlayer:SetAttribute("OpenUI", "Inventory")
	end
	if not open then
		if hold and hold.drag then
			motion:ghostCancel()
		end
		motion:pillHide()
		motion:finishAll()
		if motion.clearBox then
			motion.clearBox.hide(true)
			motion.st.closed()
		end
		if pc then
			pc.close()
		end
		hoverKey = nil
		K.hoverId = nil
		pick = nil
		hold = nil
	end
	snapOutlines = not open
	refreshSlots()
	snapOutlines = false
	freeze(open)

	if UserInputService.TouchEnabled then
		if open then
			touchControlsBefore = { GuiService.TouchControlsEnabled, game:GetService("Players").LocalPlayer.Character }
			GuiService.TouchControlsEnabled = false
		elseif touchControlsBefore ~= nil then
			GuiService.TouchControlsEnabled = touchControlsBefore[1] or touchControlsBefore[2] ~= game:GetService("Players").LocalPlayer.Character
			touchControlsBefore = nil
		end
	end

	stopMenuTweens()
	if open then
		updateScale()
		refreshSlots()
		refreshCrafting(true)
		invPanel.Position = K.INV_HOME
		craftPanel.Position = K.CRAFT_HOME
		if motion.st.def then
			motion.st.def.Panel.Position = K.CRAFT_HOME
		end
		startFade()
		fadeValue.Value = 0
		textFadeValue.Value = 0
		applyFade(0, 0)
		panelsScale.Scale = 0.985
		panels.Visible = true
		dim.Visible = true
		menuTween(panelsScale, 0.26, { Scale = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		menuTween(fadeValue, 0.2, { Value = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		local fadeIn = TweenService:Create(textFadeValue, TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Value = 1 })
		fadeIn:Play()
		table.insert(menuTweens, fadeIn)
		menuTween(dim, 0.2, { BackgroundTransparency = CONFIG.DimTransparency }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		menuTween(blur, 0.2, { Size = CONFIG.BlurSize }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		fadeIn.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and isOpen then
				endFade()
			end
		end)
	else
		startFade()
		fadeValue.Value = 1
		textFadeValue.Value = 1
		menuTween(textFadeValue, 0.07, { Value = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		local out = TweenService:Create(panelsScale, TweenInfo.new(0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.In, 0, false, 0.06), { Scale = 0.96 })
		out:Play()
		table.insert(menuTweens, out)
		menuTween(fadeValue, 0.18, { Value = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		menuTween(dim, 0.16, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		menuTween(blur, 0.16, { Size = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		out.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and not isOpen then
				panels.Visible = false
				dim.Visible = false
				endFade()
				motion.st.detach()
				stretch = 0
			end
		end)
	end
end

game:GetService("Players").LocalPlayer:GetAttributeChangedSignal("OpenUI"):Connect(function()
	if isOpen and game:GetService("Players").LocalPlayer:GetAttribute("OpenUI") ~= "Inventory" then
		menuLockUntil = 0
		setOpen(false)
	end
end)

local hotNameToken = 0
local hotNameTweens = {}
local function flashHotName()
	hotNameToken += 1
	local token = hotNameToken
	for _, t in ipairs(hotNameTweens) do
		t:Cancel()
	end
	table.clear(hotNameTweens)
	if hb[selectedHotbar] then
		hotName.Text = ITEMS[hb[selectedHotbar].id].Name
		table.insert(hotNameTweens, tween(hotName, 0.15, { TextTransparency = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out))
		task.delay(1.65, function()
			if token == hotNameToken then
				table.insert(hotNameTweens, tween(hotName, 0.25, { TextTransparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out))
			end
		end)
	else
		table.insert(hotNameTweens, tween(hotName, 0.12, { TextTransparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out))
	end
end

local function selectHotbar(index)
	local touch = K.touch()
	if (touch or index ~= selectedHotbar) and os.clock() < (K.switchAt or 0) then
		return
	end
	if touch and index == selectedHotbar then
		index = 0
	end
	K.switchAt = os.clock() + (touch and 0.15 or 0.3)
	selectedHotbar = index
	refreshHotbar()
	flashHotName()
	K.equip(true)
end

K.setTable = function(on)
	K.lastPick = K.lastPick or {}
	K.lastPick[K.TABLE == true] = { selectedCategory, selectedRecipe }
	K.TABLE = on
	local last = K.lastPick[on == true]
	selectedCategory = last and last[1] or (on and K.TABLE_ORDER[1] or K.CATEGORY_ORDER[1])
	selectedRecipe = last and last[2] or RECIPES[selectedCategory][1].id
	invPanel.Visible = not on
	craftPanel:FindFirstChild("CraftTitle").Text = on and "Crafting Table" or "Crafting"
	stretch = 0
	updateScale()
	refreshCrafting()
end
K.openTable = function()
	if motion.st.def then
		setOpen(false)
		return
	end
	if isOpen and K.TABLE then
		return
	end
	K.setTable(true)
	K.TABLE_OPENING = true
	setOpen(true)
	K.TABLE_OPENING = false
end

local connections = {}
local function connect(signal, fn)
	local c = signal:Connect(fn)
	table.insert(connections, c)
	return c
end

for name, tab in pairs(categoryButtons) do
	connect(tab.Activated, function()
		if selectedCategory == name then
			return
		end
		selectedCategory = name
		selectedRecipe = RECIPES[name][1].id
		strips[name].CanvasPosition = Vector2.zero
		refreshCrafting(true)

	end)
end

for _, tile in pairs(recipeTiles) do
	local id = tile.Id
	connect(tile.Button.Activated, function()
		selectedRecipe = id
		refreshCrafting()
	end)
end

local function showToast(id, message)
	motion:toast(id, message)
end

local function afterItemsChanged()
	refreshSlots()
	refreshCrafting()
	motion.st.sync()
	K.submit()
end

local function dropPicked()
	if not pick or not motion.st.canDrop(pick.area) then
		pick = nil
		refreshSlots()
		return
	end
	local list = slotsOf(pick.area)
	local entry = list[pick.i]
	if entry then
		local amount = pick.n or entry.n
		entry.n -= amount
		if entry.n <= 0 then
			list[pick.i] = nil
		end
	end
	pick = nil
	K.dropping = true
	afterItemsChanged()
end

local function throwHotbar(index, amount)
	local entry = hb[index]
	if not entry then
		return
	end
	entry.n -= amount or entry.n
	if entry.n <= 0 then
		hb[index] = nil
	end
	K.dropping = true
	afterItemsChanged()
end

local function slotUi(area, index)
	return area == "bp" and backpackSlots[index] or area == "st" and motion.st.slots[index] or hotbarSlots[index]
end

local function centerOf(object)
	return object.AbsolutePosition + object.AbsoluteSize / 2
end

local function flyInto(id, fromAbs, ui, picture, hide, fromGhost)
	if hide then
		ui.Hidden = (ui.Hidden or 0) + 1
	end
	local function land(snap)
		if hide then
			ui.Hidden = math.max(0, (ui.Hidden or 1) - 1)
		end
		ui.FrozenCount = nil
		refreshSlots()
		if not snap then
			if hide and ui.Bar then
				motion:fadeBar(ui.Bar)
			end
			if ui.Count and ui.Count.Text ~= "" then
				ui.Count.TextTransparency = 1
				tween(ui.Count, 0.2, { TextTransparency = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
			end
		end
	end
	if fromGhost then
		motion:ghostTo(centerOf(picture), picture.AbsoluteSize, K.DROP_IN_TIME, land)
	else
		motion:fly(id, fromAbs, centerOf(picture), picture.AbsoluteSize, land)
	end
end

local function moveTo(area, index, fromGhost)
	motion:finishAll()
	local fromList = slotsOf(pick.area)
	local from = fromList[pick.i]
	if not from or not motion.st.allow(pick.area, pick.i, area, index) then
		pick = nil
		refreshSlots()
		return false
	end
	local srcUi, dstUi = slotUi(pick.area, pick.i), slotUi(area, index)
	local toList = slotsOf(area)
	local to = toList[index]
	local id = from.id
	local fromAbs = centerOf(srcUi.Icon.Image)
	local def = motion.st.def
	if area == "st" and pick.area ~= "st" and def and def.Cap and not (ITEMS[id].Tool or ITEMS[id].Durability or ITEMS[id].Wear) and not (to and to.id ~= id) then
		local left, placed = pick.n or from.n, 0
		for j = 0, motion.st.size do
			local k = j == 0 and index or j
			if left > 0 and not toList[k] and motion.st.canPut(k, id) then
				local put = math.min(def.Cap, left)
				local ui = slotUi(area, k)
				toList[k] = { id = id, n = put, d = from.d }
				left -= put
				from.n -= put
				placed += put
				flyInto(id, fromGhost and centerOf(dstUi.Icon.Image) or fromAbs, ui, ui.Icon.Image, true, fromGhost and k == index)
				motion.st.moved(pick.area, pick.i, area, k, put)
			end
		end
		if from.n <= 0 then
			fromList[pick.i] = nil
		end
		pick = nil
		if placed == 0 then
			motion:toast(id, def.Full or "Storage is full")
			refreshSlots()
			return false
		end
		afterItemsChanged()
		return true
	end
	local swapped = nil
	local cap = ITEMS[id].Stack or math.huge
	local count = pick.n or from.n
	if pick.n then
		if to and to.id ~= from.id then
			pick = nil
			refreshSlots()
			return false
		end
		count = math.min(pick.n, cap - (to and to.n or 0))
		if count <= 0 then
			pick = nil
			refreshSlots()
			return false
		end
		if to then
			dstUi.FrozenCount = dstUi.Count.Text
			to.n += count
		else
			toList[index] = { id = id, n = count, d = from.d }
		end
		from.n -= count
		if from.n <= 0 then
			fromList[pick.i] = nil
		end
	else
		if not to then
			toList[index] = from
			fromList[pick.i] = nil
		elseif to.id == from.id and not (ITEMS[id].Tool or ITEMS[id].Durability or ITEMS[id].Wear) and to.n < cap then
			dstUi.FrozenCount = dstUi.Count.Text
			count = math.min(from.n, cap - to.n)
			to.n += count
			from.n -= count
			if from.n <= 0 then
				fromList[pick.i] = nil
			end
		else
			toList[index] = from
			fromList[pick.i] = to
			swapped = to
		end
	end
	flyInto(id, fromAbs, dstUi, dstUi.Icon.Image, to == nil or swapped ~= nil, fromGhost)
	if swapped then
		flyInto(swapped.id, centerOf(dstUi.Icon.Image), srcUi, srcUi.Icon.Image, true, false)
	end
	motion.st.moved(pick.area, pick.i, area, index, count)
	pick = nil
	afterItemsChanged()
	return true
end

local tapEquip

K.gather = function(area, index)
	local to = slotsOf(area)[index]
	local def = to and ITEMS[to.id]
	if not def or def.Tool or def.Durability or def.Wear then
		return false
	end
	local cap = def.Stack or math.huge
	motion:finishAll()
	local dstUi = slotUi(area, index)
	local moved = false
	for _, a in ipairs({ "bp", "hb" }) do
		local list = slotsOf(a)
		for j = 1, sizeOf(a) do
			local e = list[j]
			if e and e ~= to and e.id == to.id and to.n < cap then
				local put = math.min(e.n, cap - to.n)
				if not moved then
					dstUi.FrozenCount = dstUi.Count.Text
				end
				local fromAbs = centerOf(slotUi(a, j).Icon.Image)
				to.n += put
				e.n -= put
				if e.n <= 0 then
					list[j] = nil
				end
				flyInto(to.id, fromAbs, dstUi, dstUi.Icon.Image, false, false)
				motion.st.moved(a, j, area, index, put)
				moved = true
			end
		end
	end
	if moved then
		afterItemsChanged()
	end
	return moved
end

K.SORT = {}
for rank, ids in ipairs({
	{ "stone_arrows", "fishing_rod", "hoe", "grappling_hook", "building_plan", "wooden_bucket", "bucket_sand", "bucket_seawater", "compass", "map" },
	{},
	{ "bandage", "bread", "soup", "berries", "carrot", "potato", "cup_clean", "cup_empty", "cup_sea" },
}) do
	for _, id in ipairs(ids) do
		K.SORT[id] = rank
	end
end
K.sortRank = function(id)
	local def = ITEMS[id]
	if def.Wear then
		return 2
	end
	return K.SORT[id] or def.Durability and 1 or def.Spoil and 3 or def.Tool and 4 or 5
end

K.organize = function()
	if hold or pc.holding() or K.lock then
		return false
	end
	motion:finishAll()
	pick = nil
	local flights, order, was = {}, {}, {}
	for i = 1, CONFIG.BackpackSlots do
		local e = bp[i]
		if e then
			local def = ITEMS[e.id]
			local cap = def.Stack or math.huge
			if not (def.Tool or def.Durability or def.Wear) and (e.g or 0) == 0 then
				for _, to in ipairs(order) do
					if e.n > 0 and to.id == e.id and (to.g or 0) == 0 and to.n < cap then
						local put = math.min(e.n, cap - to.n)
						to.n += put
						e.n -= put
						table.insert(flights, { id = e.id, from = i, to = to })
					end
				end
			end
			if e.n > 0 then
				table.insert(order, e)
				was[e] = i
			end
		end
	end
	table.sort(order, function(a, b)
		local ra, rb = K.sortRank(a.id), K.sortRank(b.id)
		if ra ~= rb then
			return ra < rb
		end
		if a.id ~= b.id then
			local na, nb = ITEMS[a.id].Name, ITEMS[b.id].Name
			if na ~= nb then
				return na < nb
			end
			return a.id < b.id
		end
		if a.n ~= b.n then
			return a.n > b.n
		end
		local da, db = a.d or math.huge, b.d or math.huge
		if da ~= db then
			return da > db
		end
		return was[a] < was[b]
	end)
	local place = {}
	for i, e in ipairs(order) do
		place[e] = i
		if was[e] ~= i then
			table.insert(flights, { id = e.id, from = was[e], to = e, move = true })
		end
	end
	if #flights == 0 then
		refreshSlots()
		return false
	end
	for i = 1, CONFIG.BackpackSlots do
		bp[i] = order[i]
	end
	local left = #flights
	for _, f in ipairs(flights) do
		local ui = slotUi("bp", place[f.to])
		f.ui, f.at = ui, centerOf(slotUi("bp", f.from).Icon.Image)
		if f.move then
			ui.Hidden = (ui.Hidden or 0) + 1
		end
	end
	for _, f in ipairs(flights) do
		local picture = f.ui.Icon.Image
		motion:fly(f.id, f.at, centerOf(picture), picture.AbsoluteSize, function()
			if f.move then
				f.ui.Hidden = math.max(0, (f.ui.Hidden or 1) - 1)
			end
			left -= 1
			if left == 0 then
				refreshSlots()
			end
		end)
	end
	afterItemsChanged()
	return true
end

K.doubleTap = function(area, index)
	local entry = slotsOf(area)[index]
	if not isOpen or not entry then
		return
	end
	local wear = ITEMS[entry.id] and ITEMS[entry.id].Wear
	if motion.st.def and (area == "bp" or area == "st") then
		pick = nil
		if motion.st.quickMove(area, index) then
			afterItemsChanged()
		else
			refreshSlots()
		end
		return
	end
	if wear and area ~= "st" then
		pick = nil
		tapEquip(wear, false, true)
		refreshSlots()
		return
	end
	if area == "bp" or area == "hb" then
		local toArea = area == "bp" and "hb" or "bp"
		local toList = slotsOf(toArea)
		for j = 1, sizeOf(toArea) do
			if not toList[j] then
				pick = { area = area, i = index }
				moveTo(toArea, j)
				return
			end
		end
	end
	pick = nil
	refreshSlots()
end

local function tapSlot(area, index)
	if area == "hb" and not isOpen then
		selectHotbar(index)
		return
	end
	if not isOpen then
		return
	end
	local entry = slotsOf(area)[index]
	if K.touch() and not (pick and pick.n) then
		local now = os.clock()
		local t = K.taps
		if t and t.area == area and t.i == index and now - t.t < 0.35 then
			t.n += 1
			t.t = now
		else
			t = { area = area, i = index, n = 1, t = now }
			K.taps = t
		end
		if t.n >= 3 then
			K.taps = nil
			pick = nil
			if not ((area == "bp" or area == "hb") and K.gather(area, index)) then
				refreshSlots()
			end
			return
		elseif t.n == 2 and entry then
			task.delay(0.3, function()
				if K.taps == t and t.n == 2 then
					K.taps = nil
					K.doubleTap(area, index)
				end
			end)
			return
		end
	end
	local quick = motion.st.tap(area, index, entry, pick)
	if quick then
		pick = nil
		if quick == 2 then
			afterItemsChanged()
		else
			refreshSlots()
		end
		return
	end
	if not pick then
		if entry then
			pick = { area = area, i = index }
			K.pickAt = os.clock()
			refreshSlots()
		end
		return
	end
	if pick.area == area and pick.i == index then
		local wear = entry and ITEMS[entry.id] and ITEMS[entry.id].Wear
		if wear and os.clock() - (K.pickAt or 0) < 0.35 then
			tapEquip(wear, false, true)
		end
		pick = nil
		refreshSlots()
		return
	end
	moveTo(area, index)
end

function tapEquip(slotName, fromGhost, force)
	if not isOpen or (not fromGhost and not force and os.clock() < tapGuardUntil) then
		return false
	end
	local ui = equipSlots[slotName]
	if pick then
		local list = slotsOf(pick.area)
		local entry = list[pick.i]
		if not (entry and ITEMS[entry.id].Wear == slotName) then
			return false
		end
		motion:finishAll()
		local srcUi = slotUi(pick.area, pick.i)
		local fromAbs = centerOf(srcUi.Icon.Image)
		local old = worn[slotName]
		worn[slotName] = { id = entry.id, n = 1, d = entry.d }
		local eq = Shared.EQUIP_SOUNDS[ITEMS[entry.id].Equip or ""]
		if eq then
			K.equipSound.SoundId = eq
			K.equipSound:Play()
		end
		entry.n -= 1
		if entry.n <= 0 then
			list[pick.i] = nil
		end
		flyInto(entry.id, fromAbs, ui, ui.WornIcon.Image, true, fromGhost)
		if old then
			if not list[pick.i] then
				list[pick.i] = old
				flyInto(old.id, centerOf(ui.WornIcon.Image), srcUi, srcUi.Icon.Image, true, false)
			else
				addItem(old.id, old.n, old.d)
			end
		end
		pick = nil
		afterItemsChanged()
		return true
	end
	local item = worn[slotName]
	if not item then
		return false
	end
	for index = 1, CONFIG.BackpackSlots do
		if not bp[index] then
			motion:finishAll()
			local fromAbs = centerOf(ui.WornIcon.Image)
			bp[index] = item
			worn[slotName] = nil
			flyInto(item.id, fromAbs, backpackSlots[index], backpackSlots[index].Icon.Image, true, false)
			afterItemsChanged()
			return true
		end
	end
	showToast(item.id, "Backpack is full")
	return false
end

local slotLookup = {}
for index, ui in ipairs(backpackSlots) do
	slotLookup[ui.Button] = { area = "bp", i = index }
end
for index, ui in ipairs(hotbarSlots) do
	slotLookup[ui.Button] = { area = "hb", i = index }
end
for slotName, ui in pairs(equipSlots) do
	slotLookup[ui.Button] = { equip = slotName }
end

local function overPanels(position)
	for _, frame in ipairs({ invPanel, motion.st.def and motion.st.def.Panel or craftPanel, hotbarGroup, openButton }) do
		local p, size = frame.AbsolutePosition, frame.AbsoluteSize
		if frame.Visible and position.X >= p.X and position.X <= p.X + size.X and position.Y >= p.Y and position.Y <= p.Y + size.Y then
			return true
		end
	end
	return false
end

local function dragHover(h)
	local entry = slotsOf(h.area)[h.i]
	if not entry then
		return
	end
	local target = motion:hit(h.lastPos, slotLookup, gui)
	local key = nil
	h.target = nil
	if target then
		if target.equip then
			if ITEMS[entry.id].Wear == target.equip then
				key = "eq" .. target.equip
				h.target = target
			end
		elseif not (target.area == h.area and target.i == h.i) and motion.st.allow(h.area, h.i, target.area, target.i, true) then
			key = target.area .. target.i
			h.target = target
		end
	end
	h.world = target == nil and not overPanels(h.lastPos) and motion.st.canDrop(h.area)
	motion:dropTag(h.world)
	motion:pillHide()
	local id = key and entry.id or nil
	if key ~= hoverKey or id ~= K.hoverId then
		hoverKey = key
		K.hoverId = id
		refreshSlots()
	end
end

local function startDrag(h, entry, position)
	local amount = nil
	if pick and pick.area == h.area and pick.i == h.i and pick.n then
		amount = pick.n
	end
	pick = nil
	h.drag = true
	h.dragAmount = amount
	h.lastPos = position
	h.touch = h.input.UserInputType == Enum.UserInputType.Touch
	motion:finishAll()
	motion:ghostStart(entry.id, slotUi(h.area, h.i).Icon.Image.AbsoluteSize, amount or entry.n)
	local shown = slotUi(h.area, h.i).Icon.Image.Image
	for _, child in ipairs(shown ~= "" and motion.ghost:GetChildren() or {}) do
		if child:IsA("ImageLabel") and child.Image ~= "" then
			child.Image = shown
		end
	end
	motion:ghostMove(position, h.touch)
	dragHover(h)
	refreshSlots()
end

local function finishDrag(h)
	hoverKey = nil
	K.hoverId = nil
	motion:pillHide()
	local entry = slotsOf(h.area)[h.i]
	local srcUi = slotUi(h.area, h.i)
	if entry then
		pick = { area = h.area, i = h.i, n = h.dragAmount }
		if h.target and h.target.equip then
			if tapEquip(h.target.equip, true) then
				return
			end
		elseif h.target then
			if moveTo(h.target.area, h.target.i, true) then
				return
			end
		elseif h.world then
			motion:ghostDrop()
			dropPicked()
			return
		end
	end
	pick = nil
	motion:ghostTo(centerOf(srcUi.Icon.Image), srcUi.Icon.Image.AbsoluteSize, K.FLY_TIME, nil)
	refreshSlots()
end

local function designScale(area)
	if area == "hb" then
		return hotbarScale.Scale
	end
	return canvasScale.Scale * panelsScale.Scale
end

local function isPointer(input)
	return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end

local function beginPress(area, index, input)
	if hold then
		return
	end
	if isOpen and pc and input.UserInputType == Enum.UserInputType.MouseButton1 and pc.press({ area = area, i = index }, "left", input) then
		return
	end
	if area ~= "hb" and not isOpen then
		return
	end
	local entry = slotsOf(area)[index]
	local kind = nil
	if isOpen then
		if entry and entry.n >= 2 and not pick and area ~= "hb" and input.UserInputType == Enum.UserInputType.Touch then
			kind = "pick"
		end
	elseif area == "hb" and entry and input.UserInputType ~= Enum.UserInputType.Touch then
		kind = "throw"
	end
	hold = {
		area = area,
		i = index,
		input = input,
		start = Vector2.new(input.Position.X, input.Position.Y),
		t0 = os.clock(),
		kind = kind,
		total = entry and entry.n or 0,
		amount = 1,
		progress = 0,
		shown = false,
		mode = "pending",
	}
	motion.st.press(hold)
end

local function holdMoved(position)
	local h = hold
	if not h or h.cancelled or h.done then
		return
	end
	if h.drag then
		h.lastPos = position
		dragHover(h)
		return
	end
	local delta = position - h.start
	if not h.shown then
		if delta.Magnitude > K.DRAG_START_PX then
			local entry = slotsOf(h.area)[h.i]
			if isOpen and entry and not motion.st.swipe(h, delta) then
				motion.st.lock(h)
				startDrag(h, entry, position)
			else
				h.cancelled = true
			end
		end
		return
	end
	if h.kind ~= "pick" then
		return
	end
	if h.mode == "auto" and math.abs(delta.X) > 6 then
		h.mode = "slide"
		h.slideX = position.X
		h.slideAmount = h.amount
	end
	if h.mode == "slide" then
		local perItem = math.clamp(K.SLIDE_PX / h.total, K.SLIDE_MIN, K.SLIDE_MAX)
		local moved = (position.X - h.slideX) / math.max(designScale(h.area), 0.01) / perItem
		local steps = moved >= 0 and math.floor(moved) or math.ceil(moved)
		local amount = math.clamp(h.slideAmount + steps, 1, h.total)
		if amount ~= h.amount then
			h.amount = amount
			refreshSlots()
		end
	end
end

local function endPress()
	local h = hold
	hold = nil
	motion.st.release()
	if not h then
		return
	end
	local now = os.clock()
	if h.cancelled then
		refreshSlots()
		return
	end
	if h.drag then
		tapGuardUntil = now + K.TAP_GUARD
		finishDrag(h)
		return
	end
	if h.done or h.shown then
		tapGuardUntil = now + K.TAP_GUARD
		if not h.done and h.kind == "pick" then
			pick = { area = h.area, i = h.i, n = h.amount < h.total and h.amount or nil }
		end
		refreshSlots()
		return
	end
	if now < tapGuardUntil then
		return
	end
	if isOpen and pc and h.input.UserInputType == Enum.UserInputType.MouseButton1 and pc.click(h.area, h.i) then
		return
	end
	tapSlot(h.area, h.i)
end

local function updateHold()
	local h = hold
	if h and h.drag then
		motion:ghostMove(h.lastPos, h.touch)
		return
	end
	if not h or h.cancelled or h.done or not h.kind then
		return
	end
	local now = os.clock()
	if h.kind == "pick" then
		if not h.shown then
			if now - h.t0 >= K.HOLD_DELAY then
				h.shown = true
				motion.st.lock(h)
				h.mode = "auto"
				h.amount = 1
				h.stepAt = now
				refreshSlots()
			end
		elseif h.mode == "auto" and h.amount < h.total then
			local step = math.clamp(K.HOLD_FILL / h.total, 0.06, 0.25)
			local changed = false
			while h.amount < h.total and now - h.stepAt >= step do
				h.amount += 1
				h.stepAt += step
				changed = true
			end
			if changed then
				refreshSlots()
			end
		end
	elseif h.kind == "throw" then
		local elapsed = now - h.t0
		if elapsed >= K.THROW_DELAY then
			h.shown = true
			h.progress = math.clamp((elapsed - K.THROW_DELAY) / K.THROW_TIME, 0, 1)
			renderSlot(hotbarSlots[h.i], "hb", h.i)
			if h.progress >= 1 then
				h.done = true
				K.whoosh()
				throwHotbar(h.i)
			end
		end
	end
end

local function bindSlot(ui, index)
	connect(ui.Button.InputBegan, function(input)
		if isPointer(input) then
			beginPress(ui.Area or "st", index, input)
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 and pc then
			pc.press({ area = ui.Area or "st", i = index }, "right", input)
		end
	end)
end

motion:station({
	gui = gui,
	panels = panels,
	craftPanel = craftPanel,
	slotLookup = slotLookup,
	itemIcon = itemIcon,
	text = text,
	textButton = textButton,
	makeBar = makeBar,
	bind = bindSlot,
	list = slotsOf,
	size = sizeOf,
	slotUi = slotUi,
	flyInto = flyInto,
	centerOf = centerOf,
	changed = afterItemsChanged,
	refresh = refreshSlots,
	give = function(id, n)
		local ok = addItem(id, n)
		if ok then
			afterItemsChanged()
		end
		return ok
	end,
	spend = function(id, n)
		if countItem(id) < n then
			return false
		end
		removeItem(id, n)
		afterItemsChanged()
		return true
	end,
	isOpen = function()
		return isOpen
	end,
	unpick = function(area, index)
		if pick and (not area or (pick.area == area and pick.i == index)) then
			pick = nil
		end
	end,
	openTable = function()
		K.tableWait = nil
		K.openTable()
	end,
	open = function(def)
		K.lock = nil
		if type(def.Predict) == "table" and K.sigOf then
			K.stId = def.Predict.id
			K.stKind = def.Predict.kind
			K.sv = def.Predict.v
			K.stSig = K.sigOf(def.Predict.items or {})
		end
		if def.ServerId ~= nil and typeof(def.Home) == "Instance" and def.Home:GetAttribute("PredictId") == def.ServerId then
			K.lock = { id = def.ServerId, put = def.Put }
			def.Put = "none"
			def.Items = {}
		end
		if K.TABLE then
			K.setTable(false)
		end
		motion.st.open(def)
		stretch = 0
		updateScale()
		if isOpen then
			refreshSlots()
		else
			setOpen(true)
			if not isOpen then
				motion.st.closed()
				motion.st.detach()
			end
		end
	end,
	close = function()
		setOpen(false)
	end,
	ask = function(area)
		local count = 0
		for index = 1, sizeOf(area) do
			if slotsOf(area)[index] then
				count += 1
			end
		end
		if count > 0 then
			motion.clearBox.ask(area, count, slotsOf(area), sizeOf(area))
		end
	end,
})

pc = motion:attachPC({
	list = slotsOf,
	dropped = function()
		K.dropping = true
		K.whoosh()
		afterItemsChanged()
	end,
	over = overPanels,
	canPut = motion.st.canPut,
	canDrop = motion.st.canDrop,
	moved = motion.st.moved,
	tapTakes = function()
		return motion.st.def and motion.st.def.TapTakes
	end,
	quickMove = function(area, index)
		if area == "st" and K.quickAt and os.clock() - K.quickAt < 0.5 then
			return true
		end
		if motion.st.quickMove(area, index) then
			if area == "st" and motion.st.def and motion.st.def.Compact then
				K.quickAt = os.clock()
			end
			afterItemsChanged()
			return true
		end
		return false
	end,
	toHotbar = function(area, index, slot)
		motion:finishAll()
		pick = { area = area, i = index }
		return moveTo("hb", slot)
	end,
	toBackpack = function(index)
		local entry = hb[index]
		if not entry then
			return false
		end
		for i = 1, CONFIG.BackpackSlots do
			if not bp[i] then
				motion:finishAll()
				local fromAbs = centerOf(hotbarSlots[index].Icon.Image)
				bp[i] = entry
				hb[index] = nil
				flyInto(entry.id, fromAbs, backpackSlots[i], backpackSlots[i].Icon.Image, true, false)
				afterItemsChanged()
				return true
			end
		end
		if ITEMS[entry.id].Wear then
			pick = { area = "hb", i = index }
			local ok = tapEquip(ITEMS[entry.id].Wear, false, true)
			pick = nil
			if ok then
				return true
			end
		end
		for i = 1, K.HOTBAR_COUNT do
			if not hb[i] then
				motion:finishAll()
				local fromAbs = centerOf(hotbarSlots[index].Icon.Image)
				hb[i] = entry
				hb[index] = nil
				flyInto(entry.id, fromAbs, hotbarSlots[i], hotbarSlots[i].Icon.Image, true, false)
				afterItemsChanged()
				return true
			end
		end
		showToast(entry.id, "Backpack is full")
		return false
	end,
	worn = worn,
	backpackSlots = backpackSlots,
	slotLookup = slotLookup,
	gui = gui,
	dim = dim,
	isOpen = function()
		return isOpen
	end,
	changed = afterItemsChanged,
	refresh = refreshSlots,
	addItem = addItem,
	setHover = function(key, id)
		id = key and id or nil
		if hoverKey ~= key or K.hoverId ~= id then
			hoverKey = key
			K.hoverId = id
			refreshSlots()
		end
	end,
	equip = function(index)
		local entry = bp[index]
		if entry and ITEMS[entry.id].Wear then
			pick = { area = "bp", i = index }
			tapEquip(ITEMS[entry.id].Wear, false, true)
			pick = nil
		end
	end,
	unequip = function(slotName)
		pick = nil
		tapEquip(slotName, false, true)
	end,
})

for index, ui in ipairs(backpackSlots) do
	ui.Area = "bp"
	bindSlot(ui, index)
end

for index, ui in ipairs(hotbarSlots) do
	ui.Area = "hb"
	bindSlot(ui, index)
end

for slotName, ui in pairs(equipSlots) do
	connect(ui.Button.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 and pc then
			K.eqPress = pc.press({ equip = slotName }, "left", input) and slotName or nil
		end
	end)
	connect(ui.Button.Activated, function(input)
		if input and input.UserInputType == Enum.UserInputType.MouseButton1 and pc and K.eqPress == slotName then
			K.eqPress = nil
			return
		end
		tapEquip(slotName)
	end)
end

connect(dim.Activated, function()
	if isOpen and pick and os.clock() >= tapGuardUntil then
		dropPicked()
	end
end)

connect(UserInputService.InputChanged, function(input)
	if not hold then
		return
	end
	if input == hold.input or (input.UserInputType == Enum.UserInputType.MouseMovement and hold.input.UserInputType == Enum.UserInputType.MouseButton1) then
		holdMoved(Vector2.new(input.Position.X, input.Position.Y))
	end
end)

connect(UserInputService.InputEnded, function(input)
	if not hold then
		return
	end
	if input == hold.input or (input.UserInputType == Enum.UserInputType.MouseButton1 and hold.input.UserInputType == Enum.UserInputType.MouseButton1) then
		endPress()
	end
end)

connect(RunService.RenderStepped, updateHold)

connect(craftButton.Activated, function()
	local recipe = currentRecipe()
	if maxCraftable(recipe) < 1 then
		return
	end
	requestCraft(recipe, 1)
end)

motion.clearBox = motion:confirm({ canvas = canvas, canvasScale = canvasScale })
connect(clearButton.Activated, function()
	motion:askClear(queue, unitStarted)
end)
connect(motion.clearBox.ok.Activated, function()
	local kind = motion.clearBox.area()
	motion.clearBox.hide()
	if kind == "clear" then
		clearQueue()
	elseif kind then
		motion.st.moveAll(kind)
	end
end)
connect(motion.clearBox.cancel.Activated, function()
	motion.clearBox.hide()
end)
connect(K.organizeButton.Activated, function()
	K.organize()
end)
K.organizeLook = function(time, transparency)
	for _, line in ipairs(K.organizeLines) do
		tween(line, time, { BackgroundTransparency = transparency }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	end
end
connect(K.organizeButton.InputBegan, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		K.organizeLook(0.08, 0.55)
	end
end)
connect(K.organizeButton.InputEnded, function()
	K.organizeLook(0.15, 0.15)
end)
connect(closeButton.Activated, function()
	setOpen(false)
end)
connect(openButton.Activated, function()
	setOpen(not isOpen)
end)

local numberKeys = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6,
}
connect(UserInputService.InputBegan, function(input, processed)
	if UserInputService:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == (require(game:GetService("ReplicatedStorage"):WaitForChild("HorizonSettings")).bind("Inventory") or CONFIG.ToggleKey) then
		setOpen(not isOpen)
		return
	end
	if processed then
		return
	end
	local slot = numberKeys[input.KeyCode]
	if slot and not isOpen then
		selectHotbar(slot)
	elseif not isOpen and input.KeyCode == (require(game:GetService("ReplicatedStorage"):WaitForChild("HorizonSettings")).bind("Throw") or Enum.KeyCode.Q) and hb[selectedHotbar] then
		local ctrl = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
		throwHotbar(selectedHotbar, not ctrl and 1 or nil)
	end
end)
connect(UserInputService.InputChanged, function(input, processed)
	if processed or isOpen or input.UserInputType ~= Enum.UserInputType.MouseWheel or input.Position.Z == 0 or UserInputService:GetFocusedTextBox() then
		return
	end
	local step = input.Position.Z < 0 and 1 or -1
	if selectedHotbar < 1 then
		selectHotbar(step > 0 and 1 or K.HOTBAR_COUNT)
	else
		selectHotbar((selectedHotbar - 1 + step) % K.HOTBAR_COUNT + 1)
	end
end)

connect(RunService.Heartbeat, function(dt)
	local job = queue[1]
	if job and (unitStarted or K.craftGuess) then
		unitElapsed = math.min(unitElapsed + dt, job.dur)
	end

	if progress.Visible then
		local target
		local current = queue[1]
		if current then
			target = (unitStarted or K.craftGuess) and math.clamp(unitElapsed / current.dur, 0, 1) or 0
		else
			target = 1
		end
		if draining then
			displayedFill += (target - displayedFill) * math.min(1, dt * CONFIG.BarResetSpeed)
			if math.abs(displayedFill - target) < 0.01 then
				draining = false
				displayedFill = target
			end
		else
			displayedFill = target
		end
		barFill.Size = UDim2.fromScale(displayedFill, 1)
	end
	if isOpen or PP.frame.Visible then
		PP.sync()
	end
end)

gui.Destroying:Connect(function()
	for _, c in ipairs(connections) do
		c:Disconnect()
	end
	if cameraConnection then
		cameraConnection:Disconnect()
	end
	cameraWatch:Disconnect()
	stopProgressTweens()
	blur:Destroy()
	if touchControlsBefore ~= nil then
		GuiService.TouchControlsEnabled = touchControlsBefore[1] or touchControlsBefore[2] ~= game:GetService("Players").LocalPlayer.Character
	end
	freeze(false)
end)

new("BindableEvent", { Name = "ShowToast" }, gui).Event:Connect(showToast)

new("BindableEvent", { Name = "SetDurability" }, gui).Event:Connect(function(area, index, value)
	local entry = (area == "bp" or area == "hb") and slotsOf(area)[index] or area == "eq" and worn[index]
	if entry and ITEMS[entry.id].Durability and type(value) == "number" then
		entry.d = value
		if value <= 0 then
			if area == "eq" then
				worn[index] = nil
			else
				slotsOf(area)[index] = nil
			end
		end
		refreshSlots()
		if area == "hb" and index == selectedHotbar and value <= 0 then
			flashHotName()
		end
	end
end)

local localPlayer = game:GetService("Players").LocalPlayer
K.v = 0
K.sv = 0
K.stId = nil
K.stSig = ""
K.sentSig = nil
K.ready = false
K.equipKey = nil
K.done = nil

local function packList(list, size)
	local out = {}
	for i = 1, size do
		local e = list[i]
		if e and e.n - (e.g or 0) > 0 then
			table.insert(out, { i = i, id = e.id, n = e.n - (e.g or 0) })
		end
	end
	return out
end

local function sigOf(arr)
	local parts = {}
	for _, e in ipairs(arr) do
		table.insert(parts, (e.i or e.s) .. ":" .. e.id .. ":" .. e.n)
	end
	return table.concat(parts, ",")
end
K.sigOf = sigOf

function K.pack()
	local wornList = {}
	for _, slot in ipairs(Shared.WEAR_SLOTS) do
		local e = worn[slot]
		if e then
			table.insert(wornList, { s = slot, id = e.id, n = 1 })
		end
	end
	local payload = { v = K.v, bp = packList(bp, CONFIG.BackpackSlots), hb = packList(hb, K.HOTBAR_COUNT), worn = wornList }
	local sig = sigOf(payload.bp) .. "|" .. sigOf(payload.hb) .. "|" .. sigOf(wornList)
	local st = CONFIG.Station
	local stSig = nil
	if st and st.def and st.def.ServerId and st.def.ServerId == K.stId and not K.lock then
		payload.st = packList(st.items, st.size)
		payload.sid = K.stId
		payload.sv = K.sv
		stSig = sigOf(payload.st)
		sig = sig .. "|" .. stSig
	end
	return payload, sig, stSig
end

function K.equip(force)
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	local entry = not localPlayer:GetAttribute("Sleeping") and character:GetAttribute("Ragdolled") ~= true and character:GetAttribute("PrimalCry") ~= true and hb[selectedHotbar] or nil
	local tool = entry and entry.t
	local backpack = localPlayer:FindFirstChildOfClass("Backpack")
	if tool and not (tool.Parent and (tool.Parent == character or tool.Parent == backpack)) then
		tool = nil
	end
	if entry and not tool and ITEMS[entry.id] and ITEMS[entry.id].Tool and os.clock() > (K.askAt or 0) + 2 then
		K.askAt = os.clock()
		remote:FireServer("ready")
	end
	local heldItems = ReplicatedStorage:FindFirstChild("HeldItems")
	local hold = not tool and entry and heldItems and heldItems:FindFirstChild(entry.id) and selectedHotbar or nil
	local holdKey = hold and (entry.id .. "@" .. hold) or false
	if holdKey ~= K.holdKey or (hold and character:GetAttribute("HeldItem") ~= entry.id and os.clock() > (K.holdAt or 0) + 1) then
		K.holdKey = holdKey
		K.holdAt = os.clock()
		localPlayer:SetAttribute("HeldPredict", hold and entry.id or "")
		localPlayer:SetAttribute("HeldPredictAt", os.clock())
		remote:FireServer("hold", hold)
	end
	local key = tool or false
	if not force and key == K.equipKey then
		return
	end
	K.equipKey = key
	local held = character:FindFirstChildOfClass("Tool")
	if tool then
		if held ~= tool then
			humanoid:EquipTool(tool)
		end
	elseif held and held:GetAttribute("Thrown") ~= true then
		humanoid:UnequipTools()
	end
end

function K.heldBack()
	local held, from, i = pc.cursor()
	local list = (from == "bp" and bp) or (from == "hb" and hb) or nil
	local was = list and K.base and K.base[from][i]
	local now = list and list[i]
	if not (held and was and was.id == held.id and (not now or now.id == held.id) and held.n + (now and now.n or 0) <= was.n) then
		return false
	end
	list[i] = { id = held.id, n = held.n + (now and now.n or 0), d = held.d or was.d }
	local base = { bp = {}, hb = {} }
	for name, l in pairs({ bp = bp, hb = hb }) do
		for j, e in pairs(l) do
			base[name][j] = { id = e.id, n = e.n, d = e.d, t = e.t }
		end
	end
	return { list = list, i = i, now = now, base = base }
end

-- (UPDATE 286) what a move adds to / takes from the backpack + hotbar + worn (taking from a loot bag or a chest,
-- storing, dropping) is shown in the item feed now; HorizonItemFeed then takes the server's own "ack" lines for it
function K.countsOf(...)
	local counts = {}
	for _, list in ipairs({ ... }) do
		for _, e in pairs(list) do
			if type(e) == "table" and type(e.id) == "string" then
				counts[e.id] = (counts[e.id] or 0) + (tonumber(e.n) or 0)
			end
		end
	end
	return counts
end
function K.feedPredict(payload)
	local now = K.countsOf(payload.bp or {}, payload.hb or {}, payload.worn or {})
	local base = K.feedBase
	K.feedBase = now
	local feed = base and playerGui:FindFirstChild("HorizonItemFeed")
	local predict = feed and feed:FindFirstChild("ItemFeedPredict")
	if not predict then
		return
	end
	for id, n in pairs(now) do
		if n ~= (base[id] or 0) then
			predict:Fire(id, n - (base[id] or 0))
		end
	end
	for id, n in pairs(base) do
		if now[id] == nil and n ~= 0 then
			predict:Fire(id, -n)
		end
	end
end

function K.submit()
	if K.submitQueued then
		return
	end
	K.submitQueued = true
	task.defer(function()
		K.submitQueued = false
		if not K.ready then
			return
		end
		local put = pc and pc.holding() and K.heldBack()
		if put == false and pc.holding() then
			return
		end
		local payload, sig, stSig = K.pack()
		if put then
			put.list[put.i] = put.now
		end
		local dropping = K.dropping
		K.dropping = nil
		if sig ~= K.sentSig then
			K.sentSig = sig
			payload.drop = dropping
			if dropping and workspace.CurrentCamera then
				payload.aim = workspace.CurrentCamera.CFrame.LookVector
				local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
				payload.from = root and root.Position
				if root then
					for _, raft in game:GetService("CollectionService"):GetTagged("Raft") do
						local rp = raft:FindFirstChild("RootPart")
						local lo, hi = raft:GetAttribute("RaftBoxMin"), raft:GetAttribute("RaftBoxMax")
						if rp and typeof(lo) == "Vector3" and typeof(hi) == "Vector3" then
							local c = rp.CFrame:PointToObjectSpace(root.Position)
							if c.X >= lo.X and c.X <= hi.X and c.Z >= lo.Z and c.Z <= hi.Z and c.Y >= lo.Y and c.Y <= hi.Y then
								payload.fromRaft, payload.fromRel = raft, c
								payload.aimRel = rp.CFrame:VectorToObjectSpace(payload.aim)
								break
							end
						end
					end
				end
			end
			remote:FireServer("submit", payload)
			K.feedPredict(payload)
			if put then
				K.base = put.base
			end
			K.v += 1
			K.okPend = { v = K.v, sig = sig, at = os.clock() }
			if stSig and stSig ~= K.stSig then
				K.stSig = stSig
				K.sv += 1
			end
		end
		K.equip()
	end)
end

local function fillList(list, arr)
	table.clear(list)
	for _, e in ipairs(arr or {}) do
		if ITEMS[e.id] then
			list[e.i] = { id = e.id, n = e.n, d = e.d, t = e.t }
		end
	end
end

local function applyCraft(c)
	if type(c) ~= "table" then
		return
	end
	local newQueue = {}
	for _, j in ipairs(c.q or {}) do
		local recipe = findRecipe(j.id)
		if recipe and recipe.mats then
			table.insert(newQueue, { id = j.id, dur = K.CRAFT_TIME[j.id] or 3, mats = recipe.mats, count = j.count, total = j.total })
		end
	end
	queue = newQueue
	unitStarted = c.started == true
	if K.craftGuess and #queue > 0 then
		unitElapsed = math.max(unitElapsed, c.elapsed or 0)
		K.craftGuess = not unitStarted or nil
	else
		K.craftGuess = nil
		unitElapsed = math.max(0, c.elapsed or 0)
	end
	local finished = K.done ~= nil and c.done > K.done
	K.done = c.done
	if finished and c.lastId and ITEMS[c.lastId] then
		if #queue > 0 then
			draining = true
			popAmount()
			updateProgressText()
		else
			draining = false
			displayedFill = 1
			finishProgress({ id = c.lastId, total = c.lastTotal })
		end
		flashItem(c.lastId)
	elseif #queue > 0 then
		finishing = nil
		showProgress()
	elseif progressState == "showing" and not finishing then
		hideProgress()
	end
	local working = #queue > 0 and c.full ~= true
	if K.workSound.Playing ~= working then
		K.workSound.Playing = working
	end
end

K.same = function(a, b)
	return a == b or (a ~= nil and b ~= nil and a.id == b.id and a.n == b.n and a.d == b.d)
end

K.edits = function(base)
	local keep = { bp = {}, hb = {} }
	for name, list in pairs({ bp = bp, hb = hb }) do
		local seen = {}
		for i in pairs(list) do
			seen[i] = true
		end
		for i in pairs(base[name]) do
			seen[i] = true
		end
		for i in pairs(seen) do
			if not K.same(list[i], base[name][i]) then
				keep[name][i] = list[i] or false
			end
		end
	end
	return keep
end

local function applyState(s)
	if s.reject == "stale" and K.okPend and K.okPend.v - 1 == s.v then
		return
	end
	for id, def in pairs(s.defs or {}) do
		ITEMS[id] = def
	end
	K.clearGhosts()
	local held = pc and pc.holding()
	local keep = K.base and (held or (s.reject ~= true and (K.okPend or s.reject == "stale"))) and K.edits(K.base)
	fillList(bp, s.bp)
	fillList(hb, s.hb)
	local base = K.base
	K.prevBase = base
	K.base = { bp = {}, hb = {} }
	fillList(K.base.bp, s.bp)
	fillList(K.base.hb, s.hb)
	if keep then
		for name, list in pairs({ bp = bp, hb = hb }) do
			for i, v in pairs(keep[name]) do
				if K.same(K.base[name][i], base[name][i]) then
					list[i] = v or nil
				end
			end
		end
	end
	table.clear(worn)
	for _, e in ipairs(s.worn or {}) do
		if ITEMS[e.id] then
			worn[e.s] = { id = e.id, n = e.n, d = e.d }
		end
	end
	K.v = s.v
	K.ready = true
	K.feedBase = K.countsOf(s.bp or {}, s.hb or {}, s.worn or {})
	local _, sig = K.pack()
	K.sentSig = sig
	local kept = keep and (held or next(keep.bp) ~= nil or next(keep.hb) ~= nil)
	K.okSig = kept and "" or sig
	K.okPend = nil
	refreshSlots()
	applyCraft(s.craft)
	refreshCrafting()
	K.equip()
	if kept and not held then
		K.sentSig = nil
		K.submit()
	end
end

-- (UPDATE 286) a loot bag / station opened from the contents sent ahead (StationLink): its id / version now, so
-- items can be moved straight away (as the chests' instant open does)
new("BindableEvent", { Name = "PredictStorage" }, gui).Event:Connect(function(info)
	if type(info) == "table" and K.sigOf then
		K.stId = info.id
		K.stKind = info.kind
		K.sv = info.v
		K.stSig = K.sigOf(info.items or {})
	end
end)

connect(remote.OnClientEvent, function(kind, a, b)
	if kind == "state" and type(a) == "table" then
		applyState(a)
	elseif kind == "ack" and type(a) == "table" then
		if a.v == K.v then
			if K.okPend and K.okPend.v == a.v then
				K.okSig = K.okPend.sig
				K.okPend = nil
			end
			for _, r in ipairs(a.refs or {}) do
				local entry = (r.a == "bp" and bp or hb)[r.i]
				if entry then
					entry.t = r.t
				end
			end
			K.equip()
		end
	elseif kind == "craft" then
		applyCraft(a)
		refreshCrafting()
	elseif kind == "storage" then
		if type(a) == "table" then
			K.stId = a.id
			K.stKind = a.kind
			K.sv = a.v
			K.stSig = sigOf(a.items or {})
			local lock = K.lock
			local def = motion.st.def
			if lock and lock.id == a.id then
				K.lock = nil
				if def and def.ServerId == a.id then
					def.Put = lock.put
					motion.st.set(a.items or {}, a.size)
				end
			end
		else
			K.stId = nil
		end
	elseif kind == "toast" then
		showToast(a, b)
	end
end)

task.spawn(function()
	while true do
		task.wait(0.5)
		if K.okPend and os.clock() - K.okPend.at > 1.5 then
			K.okPend = nil
		end
		if K.ready and not K.okPend and not K.submitQueued and not (pc and pc.holding()) then
			local _, sig = K.pack()
			if sig ~= K.okSig then
				K.sentSig = nil
				K.submit()
			end
		end
	end
end)

connect(game:GetService("ProximityPromptService").PromptTriggered, function(prompt, player)
	if player ~= localPlayer or prompt.ActionText ~= "Craft" or isOpen or motion.st.def then
		return
	end
	local model = prompt.Parent
	while model and not (model:IsA("Model") and model:GetAttribute("Deployable")) do
		model = model.Parent
	end
	if not model or model:GetAttribute("Deployable") ~= "CraftingTable" then
		return
	end
	local token = {}
	K.tableWait = token
	K.tableModel = model
	K.openTable()
	task.delay(6, function()
		if K.tableWait == token then
			K.tableWait = nil
			if isOpen and K.TABLE then
				setOpen(false)
			end
		end
	end)
end)

task.spawn(function()
	while gui.Parent do
		task.wait(0.25)
		local m = K.tableModel
		if m and not (isOpen and K.TABLE) then
			K.tableModel = nil
		elseif m then
			local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
			if not m.Parent or not root or (root.Position - m:GetBoundingBox().Position).Magnitude > 14 then
				setOpen(false)
			end
		end
	end
end)

function K.watchRagdoll(character)
	if character then
		connect(character:GetAttributeChangedSignal("Ragdolled"), function()
			K.equip(true)
		end)
		connect(character:GetAttributeChangedSignal("PrimalCry"), function()
			K.equip(true)
		end)
		task.spawn(function()
			local hum = character:WaitForChild("Humanoid", 10)
			if hum then
				connect(hum:GetPropertyChangedSignal("SeatPart"), function()
					if not hum.SeatPart then
						K.equip(true)
					end
				end)
			end
		end)
	end
end
connect(localPlayer.CharacterAdded, function(character)
	K.equipKey = nil
	K.holdKey = nil
	K.watchRagdoll(character)
end)
K.watchRagdoll(localPlayer.Character)

task.spawn(function()
	while gui.Parent do
		task.wait(1)
		if isOpen then
			for i, ui in ipairs(backpackSlots) do
				K.spoilLook(ui, "bp", bp[i])
			end
		end
		for i, ui in ipairs(hotbarSlots) do
			K.spoilLook(ui, "hb", hb[i])
		end
		local st = CONFIG.Station
		if st.def then
			for i = 1, st.size do
				local ui = st.slots[i]
				if ui then
					K.spoilLook(ui, "st", st.items[i])
				end
			end
		end
	end
end)

connect(localPlayer:GetAttributeChangedSignal("Sleeping"), function()
	K.equip(true)
end)
K.awayTools = setmetatable({}, { __mode = "k" })
function K.watchTools(holder)
	if not holder then
		return
	end
	holder.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") then
			task.defer(function()
				if not child.Parent then
					K.awayTools[child] = true
				end
			end)
		end
	end)
	if not holder:IsA("Backpack") then
		return
	end
	holder.ChildAdded:Connect(function(child)
		if not child:IsA("Tool") then
			return
		end
		local back = K.awayTools[child]
		K.awayTools[child] = nil
		local entry = hb[selectedHotbar]
		if not entry or not ITEMS[entry.id] then
			return
		end
		local old = entry.t
		local same = old == child or ITEMS[entry.id].Tool == child.Name
		if same and (back or (old ~= child and not (old and old.Parent))) then
			entry.t = child
			K.equip(true)
		end
	end)
end
K.watchTools(localPlayer:FindFirstChildOfClass("Backpack"))
K.watchTools(localPlayer.Character)
connect(localPlayer.ChildAdded, function(child)
	if child:IsA("Backpack") then
		K.watchTools(child)
	end
end)
connect(localPlayer.CharacterAdded, K.watchTools)
remote:FireServer("ready")

refreshSlots()
refreshCrafting()
refreshHotbar()
isOpen = true
setOpen(false)
panels.Visible = false
dim.Visible = false
