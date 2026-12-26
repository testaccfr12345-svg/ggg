local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

for _, name in ipairs({ "HorizonBuildUI", "HorizonBuildDim", "HorizonBuildButtons", "HorizonBuildPrompt", "HorizonBuildPieceMenu" }) do
	local existing = playerGui:FindFirstChild(name)
	if existing then
		existing:Destroy()
	end
end

local CONFIG = {
	Accent = Color3.fromRGB(233, 185, 73),
	Text = Color3.fromRGB(237, 232, 220),
	Ink = Color3.fromRGB(27, 26, 20),
	Red = Color3.fromRGB(244, 164, 124),
	PanelColor = Color3.fromRGB(16, 21, 19),
	DimColor = Color3.fromRGB(12, 11, 6),
	DimTransparency = 0.16,
	PanelTransparency = 0.32,
	BlurSize = 12,
	FontEnum = Enum.Font.PatrickHand,
	FontScale = 1.354,
	DesignWidth = 896,
	DesignHeight = 414,
	HammerName = "Hammer",
	TestPieceImage = "",
	ShowWithoutHammer = false,
	ShowPieceMenuForTesting = false,
	TestStability = 0.4,
	TestBlockReason = "",
	ExtraWidth = 100,
	BuildKey = Enum.KeyCode.B,
	RotateKey = Enum.KeyCode.R,
	UpgradeKey = Enum.KeyCode.E,
	RepairKey = Enum.KeyCode.R,
	DestroyKey = Enum.KeyCode.X,
	PickUpKey = Enum.KeyCode.F,

	Icons = {
		Build = "rbxassetid://101709534722383",
		Rotate = "rbxassetid://79907808407701",
		Upgrade = "rbxassetid://102141489103280",
		Repair = "rbxassetid://137499770517153",
		Destroy = "rbxassetid://94996894660218",
		PickUp = "rbxassetid://79330975561485",
		Open = "rbxassetid://108675138719164",
	},

	MaterialIcons = {
		Planks = "rbxassetid://129088461418397",
		Stone = "rbxassetid://122804890575974",
		Metal = "rbxassetid://120251139279768",
	},

	PieceImages = {
		["Wooden Platform"] = "rbxassetid://73209256917422",
		["Stone Platform"] = "rbxassetid://114537773980674",
		["Wooden Triangle Platform"] = "rbxassetid://134978833247137",
		["Stone Triangle Platform"] = "rbxassetid://102210823351988",
		["Wooden Wall"] = "rbxassetid://90489894848728",
		["Stone Wall"] = "rbxassetid://103170750848252",
		["Wooden Half Wall"] = "rbxassetid://124253922732801",
		["Stone Half Wall"] = "rbxassetid://138440188034592",
		["Wooden Low Wall"] = "rbxassetid://133155551963328",
		["Stone Low Wall"] = "rbxassetid://113767380463234",
		["Wooden Window Wall"] = "rbxassetid://113177944296538",
		["Stone Window Wall"] = "rbxassetid://119135011416842",
		["Wooden Door Wall"] = "rbxassetid://86400044048253",
		["Stone Door Wall"] = "rbxassetid://87203191255037",
		["Wooden Ceiling"] = "rbxassetid://75512991946273",
		["Stone Ceiling"] = "rbxassetid://100485121446698",
		["Wooden Triangle Ceiling"] = "rbxassetid://139419271060165",
		["Stone Triangle Ceiling"] = "rbxassetid://74289241840910",
		["Wooden Stairs"] = "rbxassetid://86653124026747",
		["Stone Stairs"] = "rbxassetid://140064267722219",
		["Wooden Roof"] = "rbxassetid://132538917343400",
		["Stone Roof"] = "rbxassetid://87106894557359",
		["Wooden Window"] = "rbxassetid://95225948777433",
		["Stone Window"] = "",
		["Wooden Door"] = "rbxassetid://128555829585923",
		["Stone Door"] = "",
		["Metal Platform"] = "rbxassetid://106294780661350",
		["Metal Triangle Platform"] = "rbxassetid://109387737855622",
		["Metal Wall"] = "rbxassetid://135820662471628",
		["Metal Half Wall"] = "rbxassetid://119829016498244",
		["Metal Low Wall"] = "rbxassetid://140337983711588",
		["Metal Window Wall"] = "rbxassetid://100301907394011",
		["Metal Door Wall"] = "rbxassetid://111351940234974",
		["Metal Ceiling"] = "rbxassetid://100784831150870",
		["Metal Triangle Ceiling"] = "rbxassetid://97021362044172",
		["Metal Stairs"] = "rbxassetid://77997620121649",
		["Metal Roof"] = "rbxassetid://76708165657856",
		["Metal Window"] = "rbxassetid://117016932622390",
		["Metal Door"] = "rbxassetid://113159882787599",
		["Wooden Raised Platform"] = "rbxassetid://93443673953597",
		["Stone Raised Platform"] = "rbxassetid://90467107098245",
		["Metal Raised Platform"] = "rbxassetid://112030072125037",
		["Crafting Table"] = "",
		["Furnace"] = "rbxassetid://91620766368422",
		["Cooking Pot"] = "rbxassetid://131599955851243",
		["Preserving Box"] = "rbxassetid://79294207627116",
		["Compost Bin"] = "rbxassetid://103964804193322",
		["Drying Rack"] = "rbxassetid://120068116177287",
		["Campfire"] = "rbxassetid://93947364989112",
		["Rain Collector"] = "rbxassetid://80909783306050",
		["Water Jug"] = "rbxassetid://121944739604488",
		["Bear Trap"] = "rbxassetid://136753581668149",
		["Fish Trap"] = "rbxassetid://107607537583621",
		["Bed"] = "rbxassetid://76489627063424",
		["Sleeping Mat"] = "rbxassetid://136516912256855",
		["Wooden Table"] = "rbxassetid://123332647540133",
		["Wooden Chair"] = "rbxassetid://74027615161615",
		["Chest"] = "rbxassetid://70784583582289",
		["Big Chest"] = "rbxassetid://139782369718145",
		["Wooden Sign"] = "rbxassetid://132419593722671",
		["Wall Torch"] = "rbxassetid://84819173291890",
		["Ground Torch"] = "rbxassetid://108607877043130",
		["Raft"] = "",
		["Boat"] = "",
		["Sail Raft"] = "rbxassetid://73519644559122",
		["Log Raft"] = "rbxassetid://99462309959366",
	},
}

local TABS = { "Structures" }

local PIECES = {
	Structures = {
		{ "Wooden Platform", "A flat floor to build on." },
		{ "Triangle Platform", "A triangle floor for odd corners." },
		{ "Raised Platform", "A platform up on posts. Goes on a platform or ceiling." },
		{ "Wall", "A solid wall. Keeps the wind and the beasts out." },
		{ "Half Wall", "Half height. Good for railings." },
		{ "Low Wall", "A low wall to mark your space." },
		{ "Window Wall", "A wall with a gap to look through." },
		{ "Door Wall", "A wall with a doorway. Add a door." },
		{ "Ceiling", "A roof piece that goes on top of walls." },
		{ "Triangle Ceiling", "A triangle ceiling for odd corners." },
		{ "Stairs", "Takes you up a floor." },
		{ "Roof", "A slanted roof to keep the rain off." },
		{ "Window", "Fits into a window wall." },
		{ "Door", "Fits into a door wall." },
	},
}

local STONE_WALL_DESC = "Stacked stone blocks. Much harder to break than wood."

local BuildFolder = ReplicatedStorage:WaitForChild("Building")
local Costs = require(BuildFolder:WaitForChild("Costs"))
local Bridge = require(BuildFolder:WaitForChild("ClientBridge"))
local Deploy = require(ReplicatedStorage:WaitForChild("Deployables"):WaitForChild("Shared"))
local DEPLOY_MATERIAL = { planks = "Planks", stone = "Stone" }
local inventoryRemote = ReplicatedStorage:WaitForChild("Inventory"):WaitForChild("Remote")

local materialCounts = {}
inventoryRemote.OnClientEvent:Connect(function(kind, info)
	if kind ~= "state" or type(info) ~= "table" then
		return
	end
	local counts = {}
	for _, list in ipairs({ info.bp or {}, info.hb or {} }) do
		for _, entry in ipairs(list) do
			if type(entry) == "table" and type(entry.id) == "string" then
				counts[entry.id] = (counts[entry.id] or 0) + (tonumber(entry.n) or 0)
			end
		end
	end
	materialCounts = counts
end)
inventoryRemote:FireServer("ready")

local BuildHooks = {}

function BuildHooks.IsHammerEquipped()
	if CONFIG.ShowWithoutHammer then
		return true
	end
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	return tool ~= nil and tool.Name == CONFIG.HammerName
end

function BuildHooks.GetLookedAtPiece()
	if CONFIG.ShowPieceMenuForTesting then
		return {
			Id = 0,
			Name = "Wall",
			Stone = false,
			Structure = true,
			Health = 60,
			MaxHealth = 100,
			UpgradeCost = 5,
			RepairCost = 2,
			RepairMaterial = "Planks",
			Refund = 2,
			RefundMaterial = "Planks",
		}
	end
	if Bridge.looked then
		return Bridge.looked()
	end
	return nil
end

function BuildHooks.GetMaterialCount(material)
	local id = Costs.ITEM[material] or ""
	if shared.InvCount then
		return shared.InvCount(id)
	end
	return materialCounts[id] or 0
end

function BuildHooks.GetPieceCost(name, stone)
	local kind = Deploy.UI[name]
	if kind then
		local cost = Deploy.Defs[kind].cost
		return DEPLOY_MATERIAL[cost[1]], cost[2]
	end
	local id = Costs.idFor(name, stone)
	if not id then
		return nil
	end
	local material, amount = Costs.place(id)
	if not material then
		return nil
	end
	return material, amount
end

function BuildHooks.StartPlacing(name, stone)
	local kind = Deploy.UI[name]
	if kind then
		if Bridge.deployStart then
			Bridge.deployStart(kind)
		end
		return
	end
	local id = Costs.idFor(name, stone)
	if id and Bridge.start then
		Bridge.start(id)
	end
end

function BuildHooks.RotatePlacing()
	if Bridge.deploying or Bridge.deployTool then
		Bridge.deployRotate()
	elseif Bridge.rotate then
		Bridge.rotate()
	end
end

function BuildHooks.PlacePiece(name, stone)
	if Bridge.deploying then
		Bridge.deployPlace()
	elseif Bridge.place then
		Bridge.place()
	end
end

function BuildHooks.CancelPlacing()
	if Bridge.deployCancel then
		Bridge.deployCancel()
	end
	if Bridge.cancel then
		Bridge.cancel()
	end
end

function BuildHooks.GetStability(name, stone)
	if Bridge.deploying then
		return 1
	end
	if Bridge.stability then
		return Bridge.stability()
	end
	return CONFIG.TestStability
end

function BuildHooks.GetPlaceBlockReason(name, stone)
	if Bridge.deploying then
		return Bridge.deployReason()
	end
	if Bridge.blockReason then
		return Bridge.blockReason()
	end
	return CONFIG.TestBlockReason
end

function BuildHooks.Upgrade(piece)
	if piece and Bridge.upgrade then
		Bridge.upgrade(piece.Model)
	end
end

function BuildHooks.Repair(piece)
	if piece and Bridge.repair then
		Bridge.repair(piece.Model)
	end
end

function BuildHooks.Destroy(piece)
	if piece and Bridge.destroy then
		Bridge.destroy(piece.Model)
	end
end

function BuildHooks.PickUp(piece)
	if piece and Bridge.pickup then
		Bridge.pickup(piece.Model)
	end
end

local FONT = Font.fromEnum(CONFIG.FontEnum)
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

local function ts(size)
	return math.floor(size * CONFIG.FontScale + 0.5)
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
	return new("UICorner", { CornerRadius = typeof(radius) == "UDim" and radius or UDim.new(0, radius) }, parent)
end

local function ring(parent, thickness, transparency, radius)
	local frame = new("Frame", {
		Name = "Ring",
		Position = UDim2.fromOffset(thickness, thickness),
		Size = UDim2.new(1, -2 * thickness, 1, -2 * thickness),
		BackgroundTransparency = 1,
	}, parent)
	if typeof(radius) == "UDim" then
		corner(frame, radius)
	else
		corner(frame, math.max(0, radius - thickness))
	end
	local stroke = new("UIStroke", {
		Color = CONFIG.Text,
		Thickness = thickness,
		Transparency = transparency,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, frame)
	return stroke, frame
end

local function text(parent, size, props)
	local label = new("TextLabel", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		FontFace = FONT,
		TextSize = ts(size),
		TextColor3 = CONFIG.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Text = "",
		ZIndex = 2,
	}, parent)
	for key, value in pairs(props or {}) do
		label[key] = value
	end
	return label
end

local function addShadow(label)
	local shadow = label:Clone()
	shadow.Name = label.Name .. "Shadow"
	shadow.TextColor3 = BLACK
	shadow.TextTransparency = 0.55
	shadow.Position = label.Position + UDim2.fromOffset(0, 1.5)
	shadow.ZIndex = label.ZIndex - 1
	shadow.Parent = label.Parent
	label:GetPropertyChangedSignal("Text"):Connect(function()
		shadow.Text = label.Text
	end)
	label:GetPropertyChangedSignal("Visible"):Connect(function()
		shadow.Visible = label.Visible
	end)
	label:GetPropertyChangedSignal("Position"):Connect(function()
		shadow.Position = label.Position + UDim2.fromOffset(0, 1.5)
	end)
	label:GetPropertyChangedSignal("Size"):Connect(function()
		shadow.Size = label.Size
	end)
	return shadow
end

local function spaced(str, px)
	local gap = '<font size="' .. math.max(1, math.floor(px * CONFIG.FontScale / 0.24 + 0.5)) .. '"> </font>'
	local chars = {}
	for _, code in utf8.codes(str) do
		table.insert(chars, utf8.char(code))
	end
	return table.concat(chars, gap)
end

local function textWidth(str, size)
	return TextService:GetTextSize(str, ts(size), CONFIG.FontEnum, Vector2.new(2000, 200)).X
end

local function image(parent, size, props)
	local label = new("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		ImageColor3 = WHITE,
		ZIndex = 2,
	}, parent)
	for key, value in pairs(props or {}) do
		label[key] = value
	end
	return label
end

local function isStructure(tab)
	return tab == "Structures"
end

local function fullName(name, stone, structure)
	if not structure then
		return name
	end
	local short = name == "Wooden Platform" and "Platform" or name
	return (stone == "metal" and "Metal " or stone and "Stone " or "Wooden ") .. short
end

local function pieceImage(name, stone, structure)
	local id = CONFIG.PieceImages[fullName(name, stone, structure)] or ""
	if id == "" then
		return CONFIG.TestPieceImage or ""
	end
	return id
end

local dimGui = new("ScreenGui", {
	Name = "HorizonBuildDim",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 11,
	Enabled = true,
}, playerGui)

local dim = new("TextButton", {
	Name = "Dim",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = CONFIG.DimColor,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "",
	Visible = false,
}, dimGui)

local gui = new("ScreenGui", {
	Name = "HorizonBuildUI",
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 12,
}, playerGui)

local modal = new("TextButton", {
	Name = "MouseUnlock",
	Size = UDim2.fromOffset(0, 0),
	BackgroundTransparency = 1,
	Text = "",
	Modal = true,
	Visible = false,
}, gui)

local blur = Lighting:FindFirstChild("HorizonBuildBlur") or new("BlurEffect", { Name = "HorizonBuildBlur" }, Lighting)
blur.Size = 0

local stage = new("Frame", {
	Name = "Stage",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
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

local INV = {
	DesignWidth = 1280,
	DesignHeight = 720,
	HotbarSlot = 62,
	HotbarBoost = 1,
	HotbarTouchBoost = 1.3,
	ExtraH = 3,
	MenuH = 560,
	PanelsW = 464 + 640,
	PanelGap = 20,
	MenuWidthFraction = 0.878,
	MaxWidthStretch = 1.2,
}
local PANEL_W, PANEL_H = 640, 560
local stretch = 1

local menuHolder = new("Frame", {
	Name = "BuildMenu",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(PANEL_W, PANEL_H),
	BackgroundTransparency = 1,
	ZIndex = 2,
}, dimGui)
local menuScale = new("UIScale", {}, menuHolder)

local menu = new("Frame", {
	Name = "BuildPanel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = CONFIG.PanelColor,
	BackgroundTransparency = CONFIG.PanelTransparency,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
}, menuHolder)
corner(menu, 14)
local openScale = new("UIScale", { Scale = 1 }, menu)

local TITLE_SIZE = 30
text(menu, TITLE_SIZE, { Name = "Title", Position = UDim2.fromOffset(19, 7), Size = UDim2.fromOffset(200, 36), Text = "Build" })

local closeButton = new("TextButton", {
	Name = "Close",
	Position = UDim2.new(1, -59, 0, 17),
	Size = UDim2.fromOffset(41, 41),
	BackgroundColor3 = WHITE,
	BackgroundTransparency = 0.93,
	AutoButtonColor = false,
	Text = "",
}, menu)
corner(closeButton, 18)
for _, rotation in ipairs({ 45, -45 }) do
	local line = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(3, 16),
		Rotation = rotation,
		BackgroundColor3 = CONFIG.Text,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, closeButton)
	corner(line, 2)
end

local function pill(parent, name, label)
	local button = new("TextButton", {
		Name = name,
		Size = UDim2.fromOffset(80, 40),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.93,
		AutoButtonColor = false,
		FontFace = FONT,
		TextSize = 30,
		TextColor3 = CONFIG.Text,
		Text = label,
	}, parent)
	corner(button, 20)
	return button
end

local tabButtons = {}
for _, name in ipairs(TABS) do
	tabButtons[name] = pill(menu, name .. "Tab", name)
end

local function layoutTabs(panelWidth)
	local available = panelWidth - 59 - 8 - (19 + textWidth("Build", TITLE_SIZE) + 16)
	local size = 30 / CONFIG.FontScale
	local function total(textSize)
		local padding = 30 * textSize / (30 / CONFIG.FontScale)
		local sum = 8 * (#TABS - 1)
		for _, name in ipairs(TABS) do
			sum += math.ceil(textWidth(name, textSize)) + padding
		end
		return sum, padding
	end
	local width, padding = total(size)
	while width > available and size > 15 / CONFIG.FontScale do
		size -= 0.25
		width, padding = total(size)
	end
	local right = -59 - 8
	for index = #TABS, 1, -1 do
		local button = tabButtons[TABS[index]]
		local w = math.ceil(textWidth(TABS[index], size)) + padding
		right -= w
		button.TextSize = ts(size)
		button.Size = UDim2.fromOffset(w, 40)
		button.Position = UDim2.new(1, right, 0, 17 + (41 - 40) / 2)
		right -= 8
	end
end

local TILE_W, TILE_GAP, EDGE_FADE = 100, 7, 0.22
local stripFade = new("Frame", {
	Name = "StripFade",
	Position = UDim2.fromOffset(20, 73),
	Size = UDim2.new(1, -40, 0, 100),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
}, menu)

local strips = {}
local tiles = {}
for _, tab in ipairs(TABS) do
	local strip = new("ScrollingFrame", {
		Name = tab .. "Strip",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollingDirection = Enum.ScrollingDirection.X,
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 0,
		ScrollBarImageTransparency = 1,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		Visible = false,
	}, stripFade)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, TILE_GAP),
	}, strip)
	strips[tab] = strip
	tiles[tab] = {}
	for order, entry in ipairs(PIECES[tab]) do
		local name = entry[1]
		local tile = new("TextButton", {
			Name = name,
			LayoutOrder = order,
			Size = UDim2.fromOffset(TILE_W, 100),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.95,
			AutoButtonColor = false,
			Text = "",
		}, strip)
		corner(tile, 10)
		local outline = new("Frame", { Name = "SelectFill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = CONFIG.Text, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0 }, tile)
		corner(outline, 10)
		new("UIGradient", { Rotation = -90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.79), NumberSequenceKeypoint.new(0.75, 1), NumberSequenceKeypoint.new(1, 1) }) }, outline)
		local label = name:gsub("^Wooden ", "")
		local nameSize = 25 / CONFIG.FontScale
		local lines = { label }
		if textWidth(label, nameSize) > TILE_W - 6 then
			nameSize = 23 / CONFIG.FontScale
			if textWidth(label, nameSize) > TILE_W - 6 then
				local best, bestDiff = nil, math.huge
				for position in label:gmatch("() ") do
					local a, b = label:sub(1, position - 1), label:sub(position + 1)
					local diff = math.abs(textWidth(a, nameSize) - textWidth(b, nameSize))
					if diff < bestDiff then
						best, bestDiff = { a, b }, diff
					end
				end
				lines = best or lines
			end
		end
		local iconSize = #lines == 1 and 56 or 46
		local lineHeight = #lines == 1 and 20 or 19
		local gap = #lines == 1 and 6 or 3
		local contentHeight = iconSize + gap + #lines * lineHeight
		local top = (100 - contentHeight) / 2
		local iconHolder = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, top),
			Size = UDim2.fromOffset(iconSize, iconSize),
			BackgroundTransparency = 1,
		}, tile)
		local picture = image(iconHolder, iconSize * 66 / 56, { Position = UDim2.new(0.5, -2, 0.5, 2) })
		for index, line in ipairs(lines) do
			text(tile, nameSize, {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, top + iconSize + gap + (index - 1) * lineHeight + (#lines == 1 and 2 or 0)),
				Size = UDim2.new(1, -4, 0, lineHeight),
				Text = line,
				TextXAlignment = Enum.TextXAlignment.Center,
			})
		end
		tiles[tab][name] = { Button = tile, Stroke = outline, Picture = picture }
	end
end

local preview = new("Frame", {
	Name = "Preview",
	Position = UDim2.fromOffset(20, 186),
	Size = UDim2.new(0.5, -28, 0, 354),
	BackgroundColor3 = WHITE,
	BackgroundTransparency = 0.95,
	BorderSizePixel = 0,
}, menu)
corner(preview, 12)
local previewIconHolder = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(156, 164), BackgroundTransparency = 1 }, preview)
local previewPicture = image(previewIconHolder, 156, { Position = UDim2.fromOffset(78, 91) })
local previewNameHolder = new("Frame", { Name = "NameHolder", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.new(1, -25, 0, 31), BackgroundTransparency = 1 }, preview)
local previewName = text(previewNameHolder, 39, {
	Position = UDim2.fromOffset(0, 16),
	Size = UDim2.fromScale(1, 1),
	TextXAlignment = Enum.TextXAlignment.Center,
})
local previewCategoryHolder = new("Frame", { Name = "CategoryHolder", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.new(1, -24, 0, 22), BackgroundTransparency = 1 }, preview)
local previewCategory = text(previewCategoryHolder, 32 / CONFIG.FontScale, {
	Position = UDim2.fromOffset(0, 30),
	Size = UDim2.fromScale(1, 1),
	TextTransparency = 0.3,
	TextXAlignment = Enum.TextXAlignment.Center,
})
local previewDescHolder = new("Frame", { Name = "DescHolder", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(240, 0), BackgroundTransparency = 1 }, preview)
local previewDesc = text(previewDescHolder, 32 / CONFIG.FontScale, {
	Position = UDim2.fromOffset(0, 13),
	Size = UDim2.fromScale(1, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	TextTransparency = 0.15,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextYAlignment = Enum.TextYAlignment.Top,
})
new("UIPadding", { PaddingTop = UDim.new(0, 12) }, previewDesc)

local side = new("Frame", {
	Name = "Requirements",
	Position = UDim2.new(0.5, 8, 0, 186),
	Size = UDim2.new(0.5, -28, 0, 354),
	BackgroundTransparency = 1,
}, menu)

local typeRow = new("Frame", { Name = "TypeRow", Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1 }, side)
text(typeRow, 30 / CONFIG.FontScale, { Size = UDim2.fromOffset(100, 40), Text = "Type", TextTransparency = 0.3 })
local typeButtons = {}
do
	local right = 0
	for _, entry in ipairs({ { "metal", "Metal" }, { "stone", "Stone" }, { "wood", "Wood" } }) do
		local button = pill(typeRow, entry[2], entry[2])
		local w = math.ceil(textWidth(entry[2], 30 / CONFIG.FontScale)) + 30
		right -= w
		button.TextSize = ts(30 / CONFIG.FontScale)
		button.Size = UDim2.fromOffset(w, 40)
		button.Position = UDim2.new(1, right, 0, 0)
		right -= 8
		typeButtons[entry[1]] = button
	end
end

local materialsLabel = text(side, 30 / CONFIG.FontScale, { Size = UDim2.new(1, 0, 0, 20), Text = "Required materials", TextTransparency = 0.3 })

local materialRow = new("Frame", {
	Name = "MaterialRow",
	Size = UDim2.new(1, 0, 0, 62),
	BackgroundColor3 = WHITE,
	BackgroundTransparency = 0.94,
	BorderSizePixel = 0,
}, side)
corner(materialRow, 10)
local materialIcon = image(materialRow, 50, { Position = UDim2.fromOffset(37, 31) })
local materialName = text(materialRow, 34 / CONFIG.FontScale, { Position = UDim2.fromOffset(74, 6), Size = UDim2.fromOffset(170, 24) })
local materialStatus = text(materialRow, 27 / CONFIG.FontScale, { Position = UDim2.fromOffset(75, 33), Size = UDim2.fromOffset(170, 19) })
local materialAmount = text(materialRow, 25, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -13, 0, -1),
	Size = UDim2.fromOffset(100, 62),
	TextXAlignment = Enum.TextXAlignment.Right,
})

local noRecipe = new("Frame", {
	Name = "NoRecipe",
	Size = UDim2.new(1, 0, 0, 56),
	BackgroundTransparency = 1,
	Visible = false,
}, side)
corner(noRecipe, 10)
new("UIStroke", { Color = CONFIG.Text, Thickness = 2, Transparency = 0.8, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, noRecipe)
text(noRecipe, 18, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -32, 0, 56), Text = "Recipe not set yet", TextTransparency = 0.25 })

local selectButton = new("TextButton", {
	Name = "Select",
	Position = UDim2.fromOffset(0, 294),
	Size = UDim2.new(1, 0, 0, 60),
	BackgroundColor3 = CONFIG.Accent,
	AutoButtonColor = false,
	FontFace = FONT,
	TextSize = ts(36),
	TextColor3 = CONFIG.Ink,
	Text = "",
}, side)
corner(selectButton, 12)

local buttonGui = new("ScreenGui", {
	Name = "HorizonBuildButtons",
	ResetOnSpawn = false,
	DisplayOrder = 13,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)
pcall(function()
	buttonGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)

local PRESS = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TOGGLE = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function mobileButton(name, iconId, label)
	local button = new("TextButton", {
		Name = name,
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(48, 48),
		BackgroundColor3 = CONFIG.PanelColor,
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		Visible = false,
	}, buttonGui)
	corner(button, UDim.new(0.5, 0))
	local stroke = new("UIStroke", {
		Color = CONFIG.Text,
		Thickness = 1,
		Transparency = 0.75,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, button)
	pcall(function()
		stroke.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	end)
	local inner = new("Frame", {
		Name = "Content",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(48, 48),
		BackgroundTransparency = 1,
	}, button)
	local fit = new("UIScale", {}, inner)
	local top = (48 - (16 + 1 + 11)) / 2
	new("ImageLabel", {
		Name = "Icon",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, top),
		Size = UDim2.fromOffset(16, 16),
		BackgroundTransparency = 1,
		Image = iconId,
		ImageColor3 = WHITE,
		ScaleType = Enum.ScaleType.Fit,
	}, inner)
	new("TextLabel", {
		Name = "Label",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, top + 16 + 1),
		Size = UDim2.new(1, 0, 0, 11),
		BackgroundTransparency = 1,
		Font = CONFIG.FontEnum,
		Text = label,
		TextSize = 15,
		TextColor3 = CONFIG.Text,
	}, inner)
	local entry = { Button = button, Stroke = stroke, Fit = fit, On = false }
	local holdInput = nil
	local function setPressed(on)
		TweenService:Create(fit, PRESS, { Scale = on and 0.985 or 1 }):Play()
		TweenService:Create(button, PRESS, { BackgroundTransparency = on and 0.46 or 0.5 }):Play()
	end
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			holdInput = input
			setPressed(true)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == holdInput then
			holdInput = nil
			setPressed(false)
		end
	end)
	return entry
end

local buildButton = mobileButton("Build", CONFIG.Icons.Build, "Build")
local rotateButton = mobileButton("Rotate", CONFIG.Icons.Rotate, "Rotate")

local function setButtonOn(entry, on)
	if entry.On == on then
		return
	end
	entry.On = on
	TweenService:Create(entry.Stroke, TOGGLE, { Transparency = 0.75 }):Play()
end

local touchGui, nativeJump
local touchWatch = {}

local function placeButtons()
	local cx, cy
	if nativeJump and touchGui and nativeJump.AbsoluteSize.X > 0 then
		local position = nativeJump.AbsolutePosition - buttonGui.AbsolutePosition
		local size = nativeJump.AbsoluteSize
		cx, cy = position.X + size.X / 2, position.Y + size.Y / 2
	else
		local viewport = buttonGui.AbsoluteSize
		local small = math.min(viewport.X, viewport.Y) <= 500
		local size = small and 70 or 120
		local x, y = small and -95 or -170, small and -90 or -210
		cx, cy = viewport.X + x + size / 2, viewport.Y + y + size / 2
	end
	buildButton.Button.Position = UDim2.fromOffset(cx + 26.5, cy - 131)
	rotateButton.Button.Position = UDim2.fromOffset(cx + 26.5, cy - 189)
end

local function bindTouchGui()
	for _, c in ipairs(touchWatch) do
		c:Disconnect()
	end
	table.clear(touchWatch)
	touchGui = playerGui:FindFirstChild("TouchGui")
	if touchGui and touchGui:IsA("ScreenGui") then
		buttonGui.IgnoreGuiInset = touchGui.IgnoreGuiInset
	end
	local frame = touchGui and touchGui:FindFirstChild("TouchControlFrame")
	nativeJump = frame and frame:FindFirstChild("JumpButton")
	if frame then
		table.insert(touchWatch, frame.ChildAdded:Connect(function(c)
			if c.Name == "JumpButton" then
				task.defer(bindTouchGui)
			end
		end))
	end
	if nativeJump then
		table.insert(touchWatch, nativeJump:GetPropertyChangedSignal("AbsolutePosition"):Connect(placeButtons))
		table.insert(touchWatch, nativeJump:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeButtons))
	elseif touchGui then
		table.insert(touchWatch, touchGui.DescendantAdded:Connect(function(d)
			if d.Name == "JumpButton" or d.Name == "TouchControlFrame" then
				task.defer(bindTouchGui)
			end
		end))
	end
	placeButtons()
end

playerGui.ChildAdded:Connect(function(c)
	if c.Name == "TouchGui" then
		task.defer(bindTouchGui)
	end
end)
buttonGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeButtons)
buttonGui:GetPropertyChangedSignal("AbsolutePosition"):Connect(placeButtons)
bindTouchGui()

local function keycap(parent, props)
	local cap = new("Frame", {
		Name = "Keycap",
		Size = UDim2.fromOffset(30, 26),
		BackgroundColor3 = CONFIG.PanelColor,
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
	}, parent)
	for key, value in pairs(props or {}) do
		cap[key] = value
	end
	corner(cap, 6)
	local stroke = ring(cap, 1, 0.82, 6)
	local label = text(cap, 15, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
	local icon = image(cap, 15, { Position = UDim2.fromScale(0.5, 0.5), Visible = false })
	return { Frame = cap, Stroke = stroke, Label = label, Icon = icon }
end

local function setKeycapOn(cap, on)
	cap.Frame.BackgroundTransparency = on and 0.38 or 0.5
	cap.Stroke.Transparency = on and 0.3 or 0.82
end

local legend = new("Frame", {
	Name = "BuildKeys",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -28, 1, -22),
	Size = UDim2.fromOffset(144, 58),
	BackgroundTransparency = 1,
	Visible = false,
}, stage)

local function legendRow(iconId, label, key, y)
	local row = new("Frame", { Name = label .. "Row", Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(144, 26), BackgroundTransparency = 1 }, legend)
	image(row, 17, { Position = UDim2.fromOffset(10, 13), Image = iconId })
	local name = text(row, 16, { Position = UDim2.fromOffset(28, 0), Size = UDim2.fromOffset(56, 26), Text = label })
	addShadow(name)
	local cap = keycap(row, { Position = UDim2.fromOffset(92, 0), Size = UDim2.fromOffset(52, 26) })
	cap.Label.Text = key
	return { Row = row, Cap = cap }
end

local rotateKeyRow = legendRow(CONFIG.Icons.Rotate, "Rotate", "R", 0)
local buildKeyRow = legendRow(CONFIG.Icons.Build, "Build", "B", 32)

local function placeLegend()
	local size = gui.AbsoluteSize
	if size.X < 1 or size.Y < 1 then
		return
	end
	local sc = math.min(size.X / CONFIG.DesignWidth, size.Y / CONFIG.DesignHeight)
	local ks = math.clamp(math.min(size.X / 1280, size.Y / 720), 0.75, 2.5)
	local hints = playerGui:FindFirstChild("HorizonKeyHints")
	local controls = hints and hints:FindFirstChild("Controls")
	local high = controls and controls.AbsoluteSize.Y > 0 and controls.AbsoluteSize.Y or 158 * ks
	legend.Position = UDim2.new(1, -28, 1, -((26 + 8) * ks + high) / sc)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeLegend)
placeLegend()
task.spawn(function()
	local hints = playerGui:WaitForChild("HorizonKeyHints", 60)
	local controls = hints and hints:WaitForChild("Controls", 10)
	if controls then
		controls:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeLegend)
		placeLegend()
	end
end)

local PROMPT_SETTINGS = {
	PC = {
		X = 0,
		Y = 3,
		Scale = 117,
		BoxWidth = 29,
		BoxHeight = 29,
		HintTextSize = 19,
		ActionTextSize = 28,
		Gap = 3,
		KeyY = 3,
		BoxTransparency = 50,
		CornerRadius = 5,
		BoxEdgeBlur = 5,
		ShadowOpacity = 55,
		ShadowOffset = 2,
		ShadowBlur = 2,
		FadeInTime = 0.1,
		FadeOutTime = 0.1,
	},
	Mobile = {
		X = 0,
		Y = 3,
		Scale = 117,
		BoxHeight = 29,
		HintTextSize = 19,
		ActionTextSize = 28,
		Gap = 3,
		KeyY = 3,
		BoxTransparency = 50,
		CornerRadius = 5,
		BoxEdgeBlur = 5,
		ShadowOpacity = 55,
		ShadowOffset = 2,
		ShadowBlur = 2,
		FadeInTime = 0.1,
		FadeOutTime = 0.1,
	},
}

local PROMPT_IVORY = Color3.fromRGB(237, 232, 220)
local PROMPT_KEY_BACKGROUND = Color3.fromRGB(37, 30, 24)
local PROMPT_SHADOW = Color3.fromRGB(24, 19, 15)
local PX = {}
PX.PROMPT_GREEN = Color3.fromRGB(156, 203, 142)
PX.PROMPT_YELLOW = Color3.fromRGB(233, 185, 73)
PX.PROMPT_RED = Color3.fromRGB(224, 122, 110)
PX.PROMPT_DARK = Color3.fromRGB(16, 21, 19)

local function promptLabel(parent, name, color)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Active = false
	label.Font = Enum.Font.GothamMedium
	label.TextColor3 = color
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = ""
	label.Parent = parent
	return label
end

local function promptTextShadow(label, name)
	local shadow = Instance.new("UIShadow")
	shadow.Name = name
	shadow.Mode = Enum.ApplyShadowMode.Text
	shadow.Color = PROMPT_SHADOW
	shadow.Parent = label
	return shadow
end

local promptGui = Instance.new("ScreenGui")
promptGui.Name = "HorizonBuildPrompt"
promptGui.ResetOnSpawn = false
promptGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
promptGui.SafeAreaCompatibility = Enum.SafeAreaCompatibility.None
promptGui.DisplayOrder = 20
promptGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local promptRoot = Instance.new("Frame")
promptRoot.Name = "SafeArea"
promptRoot.BackgroundTransparency = 1
promptRoot.Size = UDim2.fromScale(1, 1)
promptRoot.Parent = promptGui

local prompt = Instance.new("Frame")
prompt.Name = "Prompt"
prompt.AnchorPoint = Vector2.new(0.5, 1)
prompt.BackgroundTransparency = 1
prompt.Visible = false
prompt.Parent = promptRoot

local promptHaze = Instance.new("ImageLabel")
promptHaze.Name = "Haze"
promptHaze.AnchorPoint = Vector2.new(0.5, 0.5)
promptHaze.Position = UDim2.fromScale(0.5, 0.5)
promptHaze.Size = UDim2.new(1, 60, 1, 46)
promptHaze.BackgroundTransparency = 1
promptHaze.Image = "rbxassetid://130881451468251"
promptHaze.ImageColor3 = Color3.new(0, 0, 0)
promptHaze.ImageTransparency = 1
promptHaze.ZIndex = 0
promptHaze.Parent = prompt

local promptKeycap = Instance.new("Frame")
promptKeycap.Name = "Keycap"
promptKeycap.AnchorPoint = Vector2.new(0.5, 0)
promptKeycap.Position = UDim2.fromScale(0.5, 0)
promptKeycap.BackgroundColor3 = PROMPT_KEY_BACKGROUND
promptKeycap.BorderSizePixel = 0
promptKeycap.Parent = prompt

local promptCorner = Instance.new("UICorner")
promptCorner.Parent = promptKeycap

local promptKeycapShadow = Instance.new("UIShadow")
promptKeycapShadow.Name = "KeycapShadow"
promptKeycapShadow.Color = PROMPT_KEY_BACKGROUND
promptKeycapShadow.Offset = UDim2.fromOffset(0, 0)
promptKeycapShadow.Spread = UDim2.fromOffset(0, 0)
promptKeycapShadow.ShowBehindParent = false
promptKeycapShadow.Transparency = 0.45
promptKeycapShadow.Parent = promptKeycap

local promptKey = promptLabel(promptKeycap, "Key", PROMPT_IVORY)
promptKey.Size = UDim2.fromScale(1, 1)
promptKey.Text = "CLICK"
promptKey.Font = Enum.Font.PatrickHand

local promptTap = promptLabel(promptKeycap, "Tap", PROMPT_IVORY)
promptTap.Size = UDim2.fromScale(1, 1)
promptTap.Text = "TAP"
promptTap.Font = Enum.Font.PatrickHand
local promptTapShadow = promptTextShadow(promptTap, "TapShadow")

local promptAction = promptLabel(prompt, "Action", PROMPT_IVORY)
promptAction.Font = Enum.Font.PatrickHand
promptAction.ZIndex = 2
local promptActionShadow = promptTextShadow(promptAction, "ActionShadow")

PX.promptStatus = promptLabel(prompt, "Status", PX.PROMPT_GREEN)
PX.promptStatus.Font = Enum.Font.PatrickHand
PX.promptStatus.RichText = true
PX.promptStatus.TextTruncate = Enum.TextTruncate.None
PX.promptStatus.ZIndex = 2
PX.promptStatusShadow = promptTextShadow(PX.promptStatus, "StatusShadow")

PX.promptBar = Instance.new("Frame")
PX.promptBar.Name = "Stability"
PX.promptBar.AnchorPoint = Vector2.new(0.5, 0)
PX.promptBar.BackgroundColor3 = PX.PROMPT_DARK
PX.promptBar.BackgroundTransparency = 1
PX.promptBar.BorderSizePixel = 0
PX.promptBar.ZIndex = 2
PX.promptBar.Parent = prompt
PX.promptBarCorner = Instance.new("UICorner")
PX.promptBarCorner.CornerRadius = UDim.new(1, 0)
PX.promptBarCorner.Parent = PX.promptBar
PX.promptBarStroke = Instance.new("UIStroke")
PX.promptBarStroke.Color = PROMPT_IVORY
PX.promptBarStroke.Thickness = 1
PX.promptBarStroke.Transparency = 1
PX.promptBarStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
PX.promptBarStroke.Parent = PX.promptBar
PX.promptBarFill = Instance.new("Frame")
PX.promptBarFill.Name = "Fill"
PX.promptBarFill.Size = UDim2.fromScale(0, 1)
PX.promptBarFill.BackgroundColor3 = PX.PROMPT_YELLOW
PX.promptBarFill.BackgroundTransparency = 1
PX.promptBarFill.BorderSizePixel = 0
PX.promptBarFill.ZIndex = 3
PX.promptBarFill.Parent = PX.promptBar
PX.promptFillCorner = Instance.new("UICorner")
PX.promptFillCorner.CornerRadius = UDim.new(1, 0)
PX.promptFillCorner.Parent = PX.promptBarFill

PX.promptSupport = promptLabel(prompt, "Support", PX.PROMPT_YELLOW)
PX.promptSupport.Font = Enum.Font.PatrickHand
PX.promptSupport.TextXAlignment = Enum.TextXAlignment.Left
PX.promptSupport.ZIndex = 2
PX.promptSupportShadow = promptTextShadow(PX.promptSupport, "SupportShadow")

PX.promptCost = promptLabel(prompt, "Cost", PROMPT_IVORY)
PX.promptCost.Font = Enum.Font.PatrickHand
PX.promptCost.TextXAlignment = Enum.TextXAlignment.Right
PX.promptCost.ZIndex = 2
PX.promptCostShadow = promptTextShadow(PX.promptCost, "CostShadow")

PX.promptKeyFactor = Instance.new("NumberValue")
PX.promptKeyFactor.Name = "PromptKeyFactor"
PX.promptKeyFactor.Value = 1
PX.promptStatusRaw = ""
PX.promptLetterSpacing = 1

local promptTouch = false
local promptFadeTween = nil
local promptWanted = false

local promptOpacity = Instance.new("NumberValue")
promptOpacity.Name = "PromptOpacity"
promptOpacity.Value = 0
promptOpacity.Parent = promptGui

local function applyPromptOpacity()
	local settings = PROMPT_SETTINGS[promptTouch and "Mobile" or "PC"]
	local alpha = promptOpacity.Value
	local keyAlpha = alpha * PX.promptKeyFactor.Value
	promptKey.TextTransparency = 1 - keyAlpha
	promptTap.TextTransparency = 1 - keyAlpha
	promptAction.TextTransparency = 1 - alpha
	promptKeycap.BackgroundTransparency = 1 - (1 - settings.BoxTransparency / 100) * keyAlpha
	local shadowTransparency = 1 - settings.ShadowOpacity / 100 * alpha
	promptTapShadow.Transparency = 1 - settings.ShadowOpacity / 100 * keyAlpha
	promptActionShadow.Transparency = shadowTransparency
	PX.promptStatusShadow.Transparency = shadowTransparency
	PX.promptSupportShadow.Transparency = shadowTransparency
	PX.promptCostShadow.Transparency = 1 - settings.ShadowOpacity / 100 * 0.7 * alpha
	PX.promptStatus.TextTransparency = 1 - alpha
	PX.promptSupport.TextTransparency = 1 - alpha
	PX.promptCost.TextTransparency = 1 - 0.7 * alpha
	PX.promptBar.BackgroundTransparency = 1 - 0.55 * alpha
	PX.promptBarStroke.Transparency = 1 - 0.08 * alpha
	PX.promptBarFill.BackgroundTransparency = 1 - alpha
	promptKeycapShadow.Transparency = 1 - 0.55 * keyAlpha
	promptHaze.ImageTransparency = 1 - 0.18 * alpha
end

local function fadePrompt(visible)
	if promptWanted == visible and (visible or not prompt.Visible) then
		return
	end
	promptWanted = visible
	if promptFadeTween then
		promptFadeTween:Cancel()
		promptFadeTween = nil
	end
	local target = visible and 1 or 0
	local distance = math.abs(target - promptOpacity.Value)
	if distance < 0.001 then
		promptOpacity.Value = target
		prompt.Visible = visible
		return
	end
	local settings = PROMPT_SETTINGS[promptTouch and "Mobile" or "PC"]
	local duration = (visible and settings.FadeInTime or settings.FadeOutTime) * distance
	local direction = visible and Enum.EasingDirection.Out or Enum.EasingDirection.In
	local t = TweenService:Create(promptOpacity, TweenInfo.new(duration, Enum.EasingStyle.Sine, direction), { Value = target })
	promptFadeTween = t
	prompt.Visible = true
	t.Completed:Once(function(playbackState)
		if promptFadeTween == t and playbackState == Enum.PlaybackState.Completed then
			promptFadeTween = nil
			prompt.Visible = visible
		end
	end)
	t:Play()
end

local function layoutPrompt()
	local size = promptRoot.AbsoluteSize
	if size.X <= 24 or size.Y <= 24 then
		return
	end
	local settings = PROMPT_SETTINGS[promptTouch and "Mobile" or "PC"]
	local deviceScale = math.clamp(math.min(size.X, size.Y) / 610, 0.8, 1.35)
	local boxWidth = settings.BoxWidth or settings.BoxHeight
	local actionLineHeight = math.max(25, settings.ActionTextSize + 5)
	local totalHeight = settings.BoxHeight + settings.Gap + actionLineHeight
	local scale = math.min(deviceScale * settings.Scale / 100, (size.X - 24) / boxWidth, (size.Y - 8) / totalHeight)

	local hintTextSize = math.max(1, math.round(settings.HintTextSize * scale))
	local keyLabel = promptTouch and promptTap or promptKey
	local keyBounds = TextService:GetTextSize(keyLabel.Text, hintTextSize, keyLabel.Font, Vector2.new(10000, 10000))
	local hintWidth = math.max(math.round(boxWidth * scale), math.ceil(keyBounds.X) + math.round(10 * scale))
	local hintHeight = math.round(settings.BoxHeight * scale)
	local actionHeight = math.round(actionLineHeight * scale)
	local textUnit = settings.ActionTextSize / 17
	local lengthUnit = textUnit / CONFIG.FontScale
	local smallText = math.max(1, math.round(13 * textUnit * scale))
	local statusTop = math.round(settings.KeyY * scale) + hintHeight + math.round(4 * lengthUnit * scale)
	local actionTop = statusTop + smallText
	local nameBaseline = (actionLineHeight - settings.ActionTextSize) / 2 + settings.ActionTextSize * 1.042 / CONFIG.FontScale
	local barTop = actionTop + math.round((nameBaseline + 10 * lengthUnit) * scale)
	local barWidth = math.round(200 * lengthUnit * scale)
	local barHeight = math.max(2, math.round(4 * lengthUnit * scale))
	local smallEm = 13 * textUnit / CONFIG.FontScale
	local rowTop = barTop + barHeight + math.max(1, math.round((8.5 * lengthUnit - (1.042 - 0.661) * smallEm) * scale))
	local promptHeight = rowTop + smallText

	PX.promptStatus.Position = UDim2.fromOffset(0, statusTop)
	PX.promptStatus.Size = UDim2.new(1, 0, 0, smallText)
	PX.promptStatus.TextSize = smallText
	PX.promptLetterSpacing = lengthUnit * scale
	PX.promptStatus.Text = spaced(PX.promptStatusRaw, PX.promptLetterSpacing)
	PX.promptBar.Position = UDim2.new(0.5, 0, 0, barTop)
	PX.promptBar.Size = UDim2.fromOffset(barWidth, barHeight)
	PX.promptSupport.Position = UDim2.new(0.5, -math.floor(barWidth / 2), 0, rowTop)
	PX.promptSupport.Size = UDim2.fromOffset(math.floor(barWidth * 0.65), smallText)
	PX.promptSupport.TextSize = smallText
	PX.promptCost.AnchorPoint = Vector2.new(1, 0)
	PX.promptCost.Position = UDim2.new(0.5, math.ceil(barWidth / 2), 0, rowTop)
	PX.promptCost.Size = UDim2.fromOffset(math.floor(barWidth * 0.5), smallText)
	PX.promptCost.TextSize = smallText

	promptKeycap.Size = UDim2.fromOffset(hintWidth, hintHeight)
	promptKeycap.Position = UDim2.new(0.5, 0, 0, math.round(settings.KeyY * scale))
	promptCorner.CornerRadius = UDim.new(0, math.round(settings.CornerRadius * scale))
	promptKeycapShadow.Enabled = settings.BoxEdgeBlur > 0 and settings.BoxTransparency < 100
	promptKeycapShadow.BlurRadius = UDim.new(0, settings.BoxEdgeBlur)

	promptKey.TextSize = hintTextSize
	promptTap.TextSize = hintTextSize
	promptAction.Position = UDim2.fromOffset(0, actionTop)
	promptAction.Size = UDim2.new(1, 0, 0, actionHeight)
	promptAction.TextSize = math.max(1, math.round(settings.ActionTextSize * scale))

	local shadowOffset = UDim2.fromOffset(0, settings.ShadowOffset)
	local shadowBlur = UDim.new(0, settings.ShadowBlur)
	promptTapShadow.Offset = shadowOffset
	promptTapShadow.BlurRadius = shadowBlur
	promptActionShadow.Offset = shadowOffset
	promptActionShadow.BlurRadius = shadowBlur
	for _, shadow in ipairs({ PX.promptStatusShadow, PX.promptSupportShadow, PX.promptCostShadow }) do
		shadow.Offset = shadowOffset
		shadow.BlurRadius = shadowBlur
	end

	local textBounds = TextService:GetTextSize(promptAction.Text, promptAction.TextSize, promptAction.Font, Vector2.new(10000, 10000))
	local promptWidth = math.min(size.X - 24, math.max(hintWidth, math.ceil(textBounds.X) + 12, barWidth))
	local xLimit = math.floor((size.X - promptWidth - 24) / 2)
	local x = math.clamp(math.round(settings.X * deviceScale), -xLimit, xLimit)
	local bottom = size.Y * 0.81 + settings.Y * deviceScale
	bottom = math.clamp(bottom, math.min(promptHeight, size.Y), size.Y)

	prompt.Size = UDim2.fromOffset(promptWidth, promptHeight)
	prompt.Position = UDim2.new(0.5, x, 0, math.round(bottom))
	applyPromptOpacity()
end

local function updatePromptInput()
	local ok, preferred = pcall(function()
		return UserInputService.PreferredInput
	end)
	if ok and preferred then
		promptTouch = preferred == Enum.PreferredInput.Touch
	else
		promptTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	end
	promptKey.Visible = not promptTouch
	promptTap.Visible = promptTouch
	layoutPrompt()
end

promptRoot:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutPrompt)
pcall(function()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updatePromptInput)
end)
promptOpacity:GetPropertyChangedSignal("Value"):Connect(applyPromptOpacity)
PX.promptKeyFactor:GetPropertyChangedSignal("Value"):Connect(applyPromptOpacity)
applyPromptOpacity()
promptGui.Parent = playerGui
updatePromptInput()

local pieceGui = new("ScreenGui", {
	Name = "HorizonBuildPieceMenu",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 19,
}, playerGui)

local PIECE_W = 320
local pieceMenu = new("Frame", {
	Name = "PieceMenu",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromScale(0.5, 0.8),
	Size = UDim2.fromOffset(PIECE_W, 126),
	BackgroundTransparency = 1,
	Visible = false,
}, pieceGui)
local pieceScale = new("UIScale", {}, pieceMenu)

local function pieceText(parent, size, props)
	local label = new("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = FONT,
		TextSize = size,
		TextColor3 = PROMPT_IVORY,
		TextXAlignment = Enum.TextXAlignment.Center,
		RichText = true,
		Text = "",
		ZIndex = 2,
	}, parent)
	for key, value in pairs(props) do
		label[key] = value
	end
	local shadow = promptTextShadow(label, "Shadow")
	shadow.Offset = UDim2.fromOffset(0, 2)
	shadow.BlurRadius = UDim.new(0, 2)
	shadow.Transparency = 0.45
	return label, shadow
end

local pieceName = pieceText(pieceMenu, 21, { Size = UDim2.new(1, 0, 0, 24) })
local healthBack = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 30),
	Size = UDim2.fromOffset(86, 3),
	BackgroundColor3 = WHITE,
	BackgroundTransparency = 0.75,
	BorderSizePixel = 0,
}, pieceMenu)
corner(healthBack, 2)
local healthFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = PROMPT_IVORY, BorderSizePixel = 0 }, healthBack)
corner(healthFill, 2)

local function pieceRow(kind, title, keyLabel, iconId)
	local column = new("TextButton", {
		Name = kind,
		Size = UDim2.fromOffset(100, 82),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
	}, pieceMenu)
	local cap = new("Frame", {
		Name = "Keycap",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 2),
		Size = UDim2.fromOffset(29, 29),
		BackgroundColor3 = PROMPT_KEY_BACKGROUND,
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
	}, column)
	corner(cap, 5)
	local capShadow = new("UIShadow", {
		Color = PROMPT_KEY_BACKGROUND,
		Offset = UDim2.fromOffset(0, 0),
		Spread = UDim2.fromOffset(0, 0),
		ShowBehindParent = false,
		Transparency = 0.45,
		BlurRadius = UDim.new(0, 5),
	}, cap)
	local icon = new("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(17, 17),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		Image = iconId,
		ZIndex = 2,
	}, cap)
	local key = new("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		FontFace = FONT,
		TextSize = 19,
		TextColor3 = PROMPT_IVORY,
		Text = keyLabel,
		ZIndex = 2,
	}, cap)
	local name, nameShadow = pieceText(column, 25, { Position = UDim2.fromOffset(-20, 35), Size = UDim2.new(1, 40, 0, 28), Text = spaced(title, 1.5) })
	local cost, costShadow = pieceText(column, 19, { Position = UDim2.fromOffset(-20, 62), Size = UDim2.new(1, 40, 0, 20) })
	return {
		Kind = kind,
		Button = column,
		Cap = cap,
		CapShadow = capShadow,
		Icon = icon,
		Key = key,
		Name = name,
		NameShadow = nameShadow,
		Cost = cost,
		CostShadow = costShadow,
	}
end

local pieceRows = {
	pieceRow("Open", "OPEN", "E", CONFIG.Icons.Open),
	pieceRow("Upgrade", "UPGRADE", "E", CONFIG.Icons.Upgrade),
	pieceRow("Repair", "REPAIR", "R", CONFIG.Icons.Repair),
	pieceRow("PickUp", "PICK UP", "F", CONFIG.Icons.PickUp),
	pieceRow("Destroy", "DESTROY", "X", CONFIG.Icons.Destroy),
}

PX.promptShown = setmetatable({}, { __mode = "k" })
do
	local promptService = game:GetService("ProximityPromptService")
	PX.blocked = {}
	PX.blockPrompts = false
	PX.blocks = function(p)
		return PX.blockPrompts and p ~= PX.doorPrompt and not p:GetAttribute("NoBlock") and (PX.blockBags or not p:FindFirstAncestor("LootBag"))
	end
	PX.setBlock = function(on, bags)
		if PX.blockPrompts == on and PX.blockBags == bags then
			return
		end
		PX.blockPrompts, PX.blockBags = on, bags
		for p in pairs(PX.blocked) do
			if not PX.blocks(p) then
				PX.blocked[p] = nil
				if p.Parent then
					p.Enabled = true
				end
			end
		end
		for p in pairs(PX.promptShown) do
			if PX.blocks(p) then
				PX.blocked[p] = true
				p.Enabled = false
			end
		end
	end
	promptService.PromptShown:Connect(function(p)
		PX.promptShown[p] = true
		if PX.blocks(p) then
			PX.blocked[p] = true
			p.Enabled = false
		end
	end)
	promptService.PromptHidden:Connect(function(p)
		PX.promptShown[p] = nil
	end)
	promptService.PromptTriggered:Connect(function(p)
		PX.promptHit, PX.promptHitAt = p, os.clock()
	end)
end

local function placePieceMenu()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local viewport = camera.ViewportSize
	local sc = math.min(viewport.X / 1280, viewport.Y / 720)
	local touchOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local hb = sc * (touchOnly and 1.3 or 1)
	local hotbarTop = viewport.Y - (9 + 62) * hb
	local bottom = hotbarTop - 35 * sc - 8 * sc
	pieceScale.Scale = math.clamp(math.min(viewport.X, viewport.Y) / 610, 0.8, 1.35) * 1.17
	pieceMenu.Position = UDim2.new(0.5, 0, 0, math.floor(bottom + 0.5))
end

local state = {
	hammer = false,
	menuOpen = false,
	tab = "Structures",
	selected = PIECES.Structures[1][1],
	stone = false,
	placing = nil,
	piece = nil,
	pieceKey = nil,
	rowOff = {},
}

local function isMobile()
	local ok, preferred = pcall(function()
		return UserInputService.PreferredInput
	end)
	if ok and preferred then
		return preferred == Enum.PreferredInput.Touch
	end
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local tabsLaidOut = nil
local function updateMenuLayout()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local viewport = camera.ViewportSize
	local topInset = GuiService:GetGuiInset().Y
	local sc = math.min(viewport.X / INV.DesignWidth, viewport.Y / INV.DesignHeight)
	local touchOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local hb = sc * (touchOnly and INV.HotbarTouchBoost or INV.HotbarBoost)
	local top = math.max(topInset, 48 * sc) + 2 * sc
	local bottom = viewport.Y - (14 + INV.HotbarSlot) * hb - (28 + INV.ExtraH) * sc
	local availH = math.max(100, bottom - top)
	local availW = viewport.X - 16 * sc
	local fitH = math.min(sc, availH / INV.MenuH)
	stretch = math.clamp((viewport.X * INV.MenuWidthFraction / fitH - INV.PanelGap) / INV.PanelsW, 1, INV.MaxWidthStretch)
	local invMenuW = INV.PanelsW * stretch + INV.PanelGap
	local scale = math.min(fitH, availW / invMenuW)
	local pitch = 90 * stretch + 8
	local count = math.ceil((PANEL_W * stretch - 40 + 8) / pitch)
	local panelWidth = math.max(520, 40 + count * pitch - 8 + CONFIG.ExtraWidth)
	menuHolder.Size = UDim2.fromOffset(panelWidth, PANEL_H)
	menuScale.Scale = scale
	menuHolder.Position = UDim2.new(0.5, 0, 0, top + availH / 2)
	if tabsLaidOut ~= panelWidth then
		tabsLaidOut = panelWidth
		layoutTabs(panelWidth)
	end
end

local leftEdge = new("NumberValue", { Value = 0 }, stripFade)
local rightEdge = new("NumberValue", { Value = 0 }, stripFade)
local function drawEdges()
	local strip = strips[state.tab]
	if not strip then
		return
	end
	local A, B = leftEdge.Value, rightEdge.Value
	local start, window = strip.AbsolutePosition.X, strip.AbsoluteWindowSize.X
	if window <= 0 then
		return
	end
	local function g(t)
		t = math.clamp(t, 0, 1)
		if t < EDGE_FADE then
			return A * (1 - t / EDGE_FADE)
		elseif t > 1 - EDGE_FADE then
			return B * (t - (1 - EDGE_FADE)) / EDGE_FADE
		end
		return 0
	end
	for _, object in ipairs(strip:GetDescendants()) do
		local kind = object.ClassName
		if (kind == "TextLabel" or kind == "TextButton" or kind == "ImageLabel" or kind == "ImageButton" or (kind == "Frame" and object.BackgroundTransparency < 1)) then
			local own = object:FindFirstChildOfClass("UIGradient")
			if not own or own.Name == "EdgeFade" then
				local a, w = object.AbsolutePosition.X, object.AbsoluteSize.X
				local ta, tb = (a - start) / window, (a + w - start) / window
				if (A == 0 or ta >= EDGE_FADE) and (B == 0 or tb <= 1 - EDGE_FADE) or w <= 0 then
					if own then
						own:Destroy()
					end
				else
					local points = { 0, 1 }
					for _, edge in ipairs({ 0, EDGE_FADE, 1 - EDGE_FADE, 1 }) do
						local u = (edge - ta) / (tb - ta)
						if u > 0.001 and u < 0.999 then
							table.insert(points, u)
						end
					end
					table.sort(points)
					local keys = {}
					for _, u in ipairs(points) do
						table.insert(keys, NumberSequenceKeypoint.new(u, g(ta + (tb - ta) * u)))
					end
					if not own then
						own = new("UIGradient", { Name = "EdgeFade" }, object)
					end
					own.Transparency = NumberSequence.new(keys)
				end
			end
		end
	end
end
leftEdge.Changed:Connect(drawEdges)
rightEdge.Changed:Connect(drawEdges)
drawEdges()
local edgeState = {}
local function edgeTarget(left, right)
	for _, entry in ipairs({ { leftEdge, left }, { rightEdge, right } }) do
		local value, on = entry[1], entry[2]
		if edgeState[value] ~= on then
			edgeState[value] = on
			if menu.Visible then
				TweenService:Create(value, TweenInfo.new(0.18, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Value = on and 1 or 0 }):Play()
			else
				value.Value = on and 1 or 0
			end
		end
	end
end

local function applyStripFade()
	local strip = strips[state.tab]
	if not strip then
		return
	end
	local first, last = nil, nil
	for _, tile in pairs(tiles[state.tab]) do
		local order = tile.Button.LayoutOrder
		if tile.Button.Visible and (not first or order < first.LayoutOrder) then
			first = tile.Button
		end
		if tile.Button.Visible and (not last or order > last.LayoutOrder) then
			last = tile.Button
		end
	end
	if not first then
		return
	end
	local stripLeft = strip.AbsolutePosition.X
	local stripRight = stripLeft + strip.AbsoluteWindowSize.X
	local left = first.AbsolutePosition.X < stripLeft - 1
	local right = last.AbsolutePosition.X + last.AbsoluteSize.X > stripRight + 1
	edgeTarget(left, right)
	drawEdges()
end

local fadeQueued = false
local function updateStripFade()
	applyStripFade()
	if fadeQueued then
		return
	end
	fadeQueued = true
	task.defer(function()
		fadeQueued = false
		applyStripFade()
	end)
end

for _, strip in pairs(strips) do
	for _, property in ipairs({ "CanvasPosition", "AbsoluteCanvasSize", "AbsoluteWindowSize", "AbsolutePosition" }) do
		strip:GetPropertyChangedSignal(property):Connect(function()
			if strip.Visible then
				updateStripFade()
			end
		end)
	end
end

local function pieceDesc(tab, name, stone)
	for _, entry in ipairs(PIECES[tab]) do
		if entry[1] == name then
			if stone == true and name == "Wall" then
				return STONE_WALL_DESC
			end
			return entry[2] or ""
		end
	end
	return ""
end

local function costInfo(name, stone)
	local material, amount = BuildHooks.GetPieceCost(name, stone)
	if not material then
		return nil
	end
	local have = BuildHooks.GetMaterialCount(material)
	return { material = material, amount = amount, have = have, ok = have >= amount }
end

local function layoutPreview()
	local descHeight = 0
	if previewDesc.Text ~= "" then
		descHeight = TextService:GetTextSize(previewDesc.Text, previewDesc.TextSize, CONFIG.FontEnum, Vector2.new(240, 2000)).Y
	end
	local descHolderHeight = 13 + 12 + descHeight
	local gap = 4
	local total = 164 + 31 + 22 + descHolderHeight + gap * 3
	local y = (354 - total) / 2
	previewIconHolder.Position = UDim2.new(0.5, 0, 0, y)
	y += 164 + gap
	previewNameHolder.Position = UDim2.new(0.5, 0, 0, y)
	y += 31 + gap
	previewCategoryHolder.Position = UDim2.new(0.5, 0, 0, y)
	y += 22 + gap
	previewDescHolder.Position = UDim2.new(0.5, 0, 0, y)
	previewDescHolder.Size = UDim2.fromOffset(240, descHolderHeight)
end

local function renderMenu()
	for name, button in pairs(tabButtons) do
		local on = name == state.tab
		button.BackgroundColor3 = on and CONFIG.Accent or WHITE
		button.BackgroundTransparency = on and 0 or 0.93
		button.TextColor3 = on and CONFIG.Ink or CONFIG.Text
	end
	local structure = isStructure(state.tab)
	local stone = structure and state.stone
	if stone == true and (state.selected == "Window" or state.selected == "Door") then
		state.selected = PIECES.Structures[1][1]
	end
	for tab, strip in pairs(strips) do
		strip.Visible = tab == state.tab
	end
	for name, tile in pairs(tiles[state.tab]) do
		tile.Button.Visible = not (stone == true and (name == "Window" or name == "Door"))
	end
	updateStripFade()
	for name, tile in pairs(tiles[state.tab]) do
		local on = name == state.selected
		if tile.On ~= on then
			tile.On = on
			TweenService:Create(tile.Stroke, TweenInfo.new(0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { BackgroundTransparency = on and 0 or 1 }):Play()
		end
		tile.Picture.Image = pieceImage(name, stone, structure)
	end

	local name = state.selected
	previewPicture.Image = pieceImage(name, stone, structure)
	previewName.Text = fullName(name, stone, structure)
	previewCategory.Text = state.tab
	previewDesc.Text = pieceDesc(state.tab, name, stone)
	layoutPreview()
	local sig = state.tab .. "|" .. tostring(stone) .. "|" .. tostring(name)
	if PX.menuSig ~= sig then
		local list = { { previewPicture, "ImageTransparency", 1 }, { previewPicture, "Size", UDim2.fromOffset(140, 140) }, { previewName, "TextTransparency", 1 }, { previewDesc, "TextTransparency", 1 } }
		if PX.menuSig and PX.menuSig:match("^[^|]*|[^|]*") ~= sig:match("^[^|]*|[^|]*") then
			for _, tile in pairs(tiles[state.tab]) do
				table.insert(list, { tile.Picture, "ImageTransparency", 1 })
			end
		end
		if PX.menuSig and PX.swap then
			PX.swap(list)
		end
		PX.menuSig = sig
	end

	typeRow.Visible = structure
	for key, button in pairs(typeButtons) do
		local on = key == (state.stone == "metal" and "metal" or state.stone and "stone" or "wood")
		button.BackgroundColor3 = on and CONFIG.Accent or WHITE
		button.BackgroundTransparency = on and 0 or 0.93
		button.TextColor3 = on and CONFIG.Ink or CONFIG.Text
	end
	local top = structure and 52 or 0
	materialsLabel.Position = UDim2.fromOffset(0, top)
	materialRow.Position = UDim2.fromOffset(0, top + 31)
	noRecipe.Position = UDim2.fromOffset(0, top + 31)

	local cost = costInfo(name, stone)
	materialRow.Visible = cost ~= nil
	noRecipe.Visible = cost == nil
	if cost then
		materialIcon.Image = CONFIG.MaterialIcons[cost.material] or ""
		materialName.Text = cost.material
		materialStatus.Text = cost.ok and "Ready" or ("Need " .. (cost.amount - cost.have) .. " more")
		materialStatus.TextColor3 = cost.ok and CONFIG.Accent or CONFIG.Red
		materialAmount.Text = cost.have .. " / " .. cost.amount
		materialAmount.TextColor3 = cost.ok and CONFIG.Text or CONFIG.Red
	end

	local can = cost ~= nil and cost.ok
	selectButton.Active = can
	selectButton.BackgroundColor3 = can and CONFIG.Accent or WHITE
	selectButton.BackgroundTransparency = can and 0 or 0.92
	selectButton.TextColor3 = can and CONFIG.Ink or CONFIG.Text
	selectButton.TextTransparency = can and 0 or 0.4
	selectButton.Text = can and "Select" or (cost and "Missing materials" or "Recipe not set")
end

local function renderPieceMenu()
	local piece = state.piece
	local show = state.hammer and not state.placing and not state.menuOpen and not state.inv and piece ~= nil
	pieceMenu.Visible = show
	local doorPrompt = show and piece.Model and piece.Model:FindFirstChildWhichIsA("ProximityPrompt", true) or nil
	if PX.doorPrompt ~= doorPrompt then
		if PX.doorPrompt then
			PX.doorPrompt.Enabled = true
			PX.doorPrompt:SetAttribute("InMenu", nil)
		end
		PX.doorPrompt = doorPrompt
		if doorPrompt and (piece.Furniture or not (piece.Structure and piece.UpgradeCost ~= nil)) then
			doorPrompt:SetAttribute("InMenu", true)
			if PX.blocked[doorPrompt] then
				PX.blocked[doorPrompt] = nil
				doorPrompt.Enabled = true
			end
		elseif doorPrompt then
			doorPrompt.Enabled = false
		end
	end
	if not show then
		return
	end
	placePieceMenu()
	local mobile = isMobile()
	local maxHealth = math.max(1, piece.MaxHealth or 100)
	local health = math.clamp(piece.Health or maxHealth, 0, maxHealth)
	pieceName.Text = spaced(string.upper(fullName(piece.Name, piece.Stone, piece.Structure)), 2)
	healthFill.Size = UDim2.fromScale(health / maxHealth, 1)

	local shown = {}
	for _, row in ipairs(pieceRows) do
		local visible = true
		local costText, bad, off = "", false, false
		if row.Kind == "Open" then
			visible = (piece.Furniture == true or not (piece.Structure and piece.UpgradeCost ~= nil)) and doorPrompt ~= nil and PX.promptShown[doorPrompt] == true
			if visible then
				row.Name.Text = spaced(string.upper(doorPrompt.ActionText ~= "" and doorPrompt.ActionText or "Open"), 1.5)
			end
		elseif row.Kind == "PickUp" then
			visible = piece.Furniture == true and piece.CanPickUp == true
			costText = "+1 " .. tostring(piece.Name)
		elseif row.Kind == "Upgrade" then
			visible = piece.Structure and piece.UpgradeCost ~= nil
			if visible then
				local amount = piece.UpgradeCost or 0
				local material = piece.UpgradeMaterial or "Stone"
				costText = amount .. " " .. material
				bad = BuildHooks.GetMaterialCount(material) < amount
			end
		elseif row.Kind == "Repair" then
			local material = piece.RepairMaterial or (piece.Stone and "Stone" or "Planks")
			local amount = piece.RepairCost or 0
			off = health >= maxHealth
			costText = off and "Full" or (amount .. " " .. material)
			bad = not off and BuildHooks.GetMaterialCount(material) < amount
		else
			visible = piece.Raft ~= true
			local material = piece.RefundMaterial or (piece.Stone and "Stone" or "Planks")
			costText = piece.Furniture and "" or ("+" .. (piece.Refund or 0) .. " " .. material)
		end
		row.Button.Visible = visible
		state.rowOff[row.Kind] = off or not visible
		if visible then
			table.insert(shown, row)
			local keep = off and 0.45 or 1
			row.Cost.Text = costText
			row.Cost.TextColor3 = bad and CONFIG.Red or PROMPT_IVORY
			row.Cost.TextTransparency = 1 - (bad and 1 or 0.75) * keep
			row.Name.TextTransparency = 1 - keep
			row.NameShadow.Transparency = 1 - 0.55 * keep
			row.CostShadow.Transparency = 1 - 0.55 * keep
			row.Cap.BackgroundTransparency = 1 - 0.5 * keep
			row.CapShadow.Transparency = 1 - 0.55 * keep
			row.Icon.ImageTransparency = 1 - keep
			row.Key.TextTransparency = 1 - keep
			row.Icon.Visible = mobile
			row.Key.Visible = not mobile
			row.Button.Active = mobile and not off
		end
	end
	for index, row in ipairs(shown) do
		local center = PIECE_W / 2 + (index - (#shown + 1) / 2) * 100
		row.Button.Position = UDim2.fromOffset(center - 50, 44)
	end
end

PX.promptInfo = { Status = nil, Bad = nil, Stability = nil, Cost = nil }
PX.PROMPT_TWEEN = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function refreshPromptInfo(placing)
	local cost = not placing.tool and costInfo(placing.name, placing.stone) or nil
	local reason = placing.reason and (placing.reason() or "") or placing.tool and Bridge.deployReason() or BuildHooks.GetPlaceBlockReason(placing.name, placing.stone)
	if reason == "" then
		reason = nil
	end
	if not reason and cost and not cost.ok then
		reason = "NEED " .. (cost.amount - cost.have) .. " MORE " .. cost.material
	end
	local status = reason and string.upper(tostring(reason)) or placing.ready or "READY TO PLACE"
	local bad = reason ~= nil
	if status ~= PX.promptInfo.Status then
		PX.promptInfo.Status = status
		PX.promptStatusRaw = status
		PX.promptStatus.Text = spaced(status, PX.promptLetterSpacing)
		PX.promptStatus.TextColor3 = bad and PX.PROMPT_RED or PX.PROMPT_GREEN
	end
	if bad ~= PX.promptInfo.Bad then
		PX.promptInfo.Bad = bad
		TweenService:Create(PX.promptKeyFactor, PX.PROMPT_TWEEN, { Value = bad and 0.45 or 1 }):Play()
	end
	local stability = placing.tool and 1 or math.clamp(tonumber(BuildHooks.GetStability(placing.name, placing.stone)) or 0, 0, 1)
	if stability ~= PX.promptInfo.Stability then
		PX.promptInfo.Stability = stability
		local color, label = PX.PROMPT_RED, "No support"
		if stability >= 0.7 then
			color, label = PX.PROMPT_GREEN, "Strong support"
		elseif stability >= 0.35 then
			color, label = PX.PROMPT_YELLOW, "Weak support"
		elseif stability > 0 then
			color, label = PX.PROMPT_RED, "Very weak support"
		end
		PX.promptSupport.Text = label
		PX.promptSupport.TextColor3 = color
		TweenService:Create(PX.promptBarFill, PX.PROMPT_TWEEN, { Size = UDim2.fromScale(stability, 1), BackgroundColor3 = color }):Play()
	end
	if placing.note then
		local note = placing.note()
		if PX.promptSupport.Text ~= note then
			PX.promptSupport.Text = note
			PX.promptSupport.TextColor3 = PX.PROMPT_YELLOW
		end
	end
	local costText = cost and (cost.amount .. " " .. cost.material) or ""
	if costText ~= PX.promptInfo.Cost then
		PX.promptInfo.Cost = costText
		PX.promptCost.Text = costText
	end
end

local function renderHud()
	local mobile = isMobile()
	local hammer = state.hammer
	local buildOn = state.menuOpen or state.placing ~= nil
	buildButton.Button.Visible = mobile and hammer and not state.inv
	setButtonOn(buildButton, buildOn)
	rotateButton.Button.Visible = mobile and (hammer and state.placing ~= nil or not hammer and PX.toolPlacing ~= nil) and not state.menuOpen and not state.inv
	local toolPlacing = PX.toolPlacing ~= nil and not hammer
	local toolInv = toolPlacing and PX.inventoryOpen ~= nil and PX.inventoryOpen()
	legend.Visible = not mobile and not state.menuOpen and player:GetAttribute("MenuOpen") ~= true and (hammer and not state.inv or toolPlacing and not toolInv) and require(ReplicatedStorage:WaitForChild("HorizonSettings")).get("keys") ~= false
	rotateKeyRow.Row.Visible = state.placing ~= nil or toolPlacing
	buildKeyRow.Row.Visible = hammer
	setKeycapOn(buildKeyRow.Cap, buildOn)

	local placing = state.placing
	local showPrompt = hammer and placing ~= nil and not state.menuOpen and not state.inv
	if toolPlacing then
		placing = PX.toolPlacing
		showPrompt = not toolInv
	end
	player:SetAttribute("Building", placing ~= nil or nil)
	PX.setBlock(hammer == true or placing ~= nil, placing ~= nil or (hammer == true and not state.menuOpen and not state.inv and state.piece ~= nil))
	if showPrompt then
		local actionText = (placing.verb or "PLACE") .. " " .. string.upper(fullName(placing.name, placing.stone, placing.structure))
		if promptAction.Text ~= actionText then
			promptAction.Text = actionText
			layoutPrompt()
		end
		refreshPromptInfo(placing)
	end
	fadePrompt(showPrompt)
	renderPieceMenu()
end

local fadeEntries = {}
local fadeActive = false
local fadeValue = new("NumberValue", { Name = "BuildMenuFade", Value = 1 }, gui)
local textFadeValue = new("NumberValue", { Name = "BuildMenuTextFade", Value = 1 }, gui)
local fadeTweens = {}

local function applyFade(a, textA)
	for _, entry in ipairs(fadeEntries) do
		local object = entry[1]
		for prop, base in pairs(entry[2]) do
			object[prop] = 1 - (1 - base) * a
		end
		if entry[3] then
			for prop, base in pairs(entry[3]) do
				object[prop] = 1 - (1 - base) * textA
			end
		end
	end
end

local function endFade()
	if fadeActive then
		applyFade(1, 1)
		fadeActive = false
	end
end

local function startFade()
	if PX.swapEnd then
		PX.swapEnd()
	end
	endFade()
	table.clear(fadeEntries)
	for _, object in ipairs(menu:GetDescendants()) do
		local props, textProps = nil, nil
		if object:IsA("GuiObject") then
			props = { BackgroundTransparency = object.BackgroundTransparency }
			if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
				textProps = { TextTransparency = object.TextTransparency }
			elseif object:IsA("ImageLabel") or object:IsA("ImageButton") then
				props.ImageTransparency = object.ImageTransparency
			end
			if object:IsA("ScrollingFrame") then
				props.ScrollBarImageTransparency = object.ScrollBarImageTransparency
			end
		elseif object:IsA("UIStroke") then
			props = { Transparency = object.Transparency }
		end
		if props then
			table.insert(fadeEntries, { object, props, textProps })
		end
	end
	table.insert(fadeEntries, { menu, { BackgroundTransparency = menu.BackgroundTransparency } })
	fadeActive = true
end

local function onFadeChanged()
	if fadeActive then
		applyFade(fadeValue.Value, textFadeValue.Value)
	end
end
fadeValue.Changed:Connect(onFadeChanged)
textFadeValue.Changed:Connect(onFadeChanged)

local function stopFade()
	for _, t in ipairs(fadeTweens) do
		t:Cancel()
	end
	table.clear(fadeTweens)
end

local function fadeTween(object, duration, props, style, direction, delay)
	local t = TweenService:Create(object, TweenInfo.new(duration, style, direction, 0, false, delay or 0), props)
	t:Play()
	table.insert(fadeTweens, t)
	return t
end

PX.SWAP = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
PX.swapTweens, PX.swapBase = {}, {}
function PX.swapEnd()
	for _, t in ipairs(PX.swapTweens) do
		t:Cancel()
	end
	table.clear(PX.swapTweens)
	for _, b in ipairs(PX.swapBase) do
		b[1][b[2]] = b[3]
	end
	table.clear(PX.swapBase)
end
function PX.swap(list)
	PX.swapEnd()
	if fadeActive or not state.menuOpen then
		return
	end
	for _, s in ipairs(list) do
		local object, prop = s[1], s[2]
		local base = object[prop]
		table.insert(PX.swapBase, { object, prop, base })
		object[prop] = s[3]
		local t = TweenService:Create(object, PX.SWAP, { [prop] = base })
		t:Play()
		table.insert(PX.swapTweens, t)
	end
end

local menuLockUntil = 0
local function setMenu(open, instant)
	if state.menuOpen == open then
		return
	end
	if not instant and os.clock() < menuLockUntil then
		return
	end
	menuLockUntil = os.clock() + (open and 0.26 or 0.18) + 0.1
	state.menuOpen = open
	modal.Visible = open
	if open then
		player:SetAttribute("OpenUI", "Build")
	end
	stopFade()
	local Sine, Quint = Enum.EasingStyle.Sine, Enum.EasingStyle.Quint
	local Out, In = Enum.EasingDirection.Out, Enum.EasingDirection.In
	if open then
		updateMenuLayout()
		endFade()
		renderMenu()
		startFade()
		fadeValue.Value = 0
		textFadeValue.Value = 0
		applyFade(0, 0)
		openScale.Scale = 0.985
		menu.Visible = true
		dim.Visible = true
		fadeTween(openScale, 0.26, { Scale = 1 }, Quint, Out)
		fadeTween(fadeValue, 0.2, { Value = 1 }, Sine, Out)
		local fadeIn = fadeTween(textFadeValue, 0.2, { Value = 1 }, Sine, Out)
		fadeTween(dim, 0.2, { BackgroundTransparency = CONFIG.DimTransparency }, Sine, Out)
		fadeTween(blur, 0.2, { Size = CONFIG.BlurSize }, Sine, Out)
		fadeIn.Completed:Once(function(playback)
			if playback == Enum.PlaybackState.Completed and state.menuOpen then
				endFade()
			end
		end)
	elseif instant then
		endFade()
		menu.Visible = false
		dim.Visible = false
		dim.BackgroundTransparency = 1
		blur.Size = 0
		openScale.Scale = 1
	else
		startFade()
		fadeValue.Value = 1
		textFadeValue.Value = 1
		fadeTween(textFadeValue, 0.07, { Value = 0 }, Sine, In)
		local out = fadeTween(openScale, 0.12, { Scale = 0.96 }, Sine, In, 0.06)
		fadeTween(fadeValue, 0.18, { Value = 0 }, Sine, In)
		fadeTween(dim, 0.16, { BackgroundTransparency = 1 }, Sine, In)
		fadeTween(blur, 0.16, { Size = 0 }, Sine, In)
		out.Completed:Once(function(playback)
			if playback == Enum.PlaybackState.Completed and not state.menuOpen then
				menu.Visible = false
				dim.Visible = false
				endFade()
				openScale.Scale = 1
			end
		end)
	end
	renderHud()
end

local function cancelPlacing()
	if state.placing then
		state.placing = nil
		BuildHooks.CancelPlacing()
	end
end

local function inventoryOpen()
	local inv = playerGui:FindFirstChild("HorizonInventoryUI")
	local unlock = inv and inv:FindFirstChild("MouseUnlock")
	return unlock ~= nil and unlock.Visible and inv.Enabled
end

PX.inventoryOpen = inventoryOpen

local function openMenu()
	if not state.hammer or inventoryOpen() then
		return
	end
	cancelPlacing()
	setMenu(true)
end

local function toggleBuild()
	if not state.hammer or inventoryOpen() then
		return
	end
	if state.menuOpen then
		setMenu(false)
	elseif state.placing then
		cancelPlacing()
		renderHud()
	else
		openMenu()
	end
end

player:GetAttributeChangedSignal("OpenUI"):Connect(function()
	if state.menuOpen and player:GetAttribute("OpenUI") ~= "Build" then
		setMenu(false, true)
	end
end)

local function selectPiece()
	local structure = isStructure(state.tab)
	local stone = structure and state.stone
	local cost = costInfo(state.selected, stone)
	if not (cost and cost.ok) then
		return
	end
	state.placing = { name = state.selected, stone = stone, structure = structure }
	setMenu(false)
	BuildHooks.StartPlacing(state.selected, stone)
	renderHud()
end

local function rotatePlacing()
	if state.placing and not state.menuOpen then
		BuildHooks.RotatePlacing()
	elseif not state.hammer and PX.toolPlacing and PX.toolPlacing.rotate then
		PX.toolPlacing.rotate()
	end
end

local function placePiece()
	local placing = state.placing
	if not (state.hammer and placing and not state.menuOpen) then
		return
	end
	local cost = costInfo(placing.name, placing.stone)
	if not (cost and cost.ok) then
		return
	end
	BuildHooks.PlacePiece(placing.name, placing.stone)
end

local function pieceAction(kind)
	if not pieceMenu.Visible or state.rowOff[kind] then
		return
	end
	local piece = state.piece
	if kind == "Upgrade" then
		BuildHooks.Upgrade(piece)
	elseif kind == "Repair" then
		BuildHooks.Repair(piece)
	elseif kind == "Destroy" then
		BuildHooks.Destroy(piece)
	elseif kind == "PickUp" then
		BuildHooks.PickUp(piece)
	elseif kind == "Open" then
		local p, pressed = PX.doorPrompt, os.clock()
		task.delay(0.15, function()
			if p and p.Parent and not (PX.promptHit == p and PX.promptHitAt >= pressed - 0.3) then
				pcall(function()
					p:InputHoldBegin()
					p:InputHoldEnd()
				end)
			end
		end)
	end
end

local function setHammer(on)
	if state.hammer == on then
		return
	end
	state.hammer = on
	if not on then
		cancelPlacing()
		setMenu(false, true)
		state.piece = nil
		state.pieceKey = nil
	end
	renderHud()
end

for name, pill in pairs(tabButtons) do
	pill.Activated:Connect(function()
		if state.tab == name then
			return
		end
		state.tab = name
		state.selected = PIECES[name][1][1]
		strips[name].CanvasPosition = Vector2.zero
		renderMenu()
	end)
end

for tab, list in pairs(tiles) do
	for name, tile in pairs(list) do
		tile.Button.Activated:Connect(function()
			if state.tab == tab then
				state.selected = name
				renderMenu()
			end
		end)
	end
end

for key, pill in pairs(typeButtons) do
	pill.Activated:Connect(function()
		state.stone = key == "metal" and "metal" or key == "stone"
		renderMenu()
	end)
end

for _, row in ipairs(pieceRows) do
	row.Button.Activated:Connect(function()
		if isMobile() then
			pieceAction(row.Kind)
		end
	end)
end

selectButton.Activated:Connect(selectPiece)
closeButton.Activated:Connect(function()
	setMenu(false)
end)
buildButton.Button.Activated:Connect(toggleBuild)
rotateButton.Button.Activated:Connect(rotatePlacing)

UserInputService.InputBegan:Connect(function(input, processed)
	if UserInputService:GetFocusedTextBox() then
		return
	end
	local key = input.KeyCode
	if key == CONFIG.BuildKey then
		toggleBuild()
		return
	end
	if not state.hammer then
		return
	end
	if state.menuOpen then
		return
	end
	if state.placing then
		if key == CONFIG.RotateKey then
			rotatePlacing()
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 and not processed then
			placePiece()
		end
		return
	end
	if key == CONFIG.UpgradeKey then
		pieceAction("Upgrade")
		pieceAction("Open")
	elseif key == CONFIG.PickUpKey then
		pieceAction("PickUp")
	elseif key == CONFIG.RepairKey then
		pieceAction("Repair")
	elseif key == CONFIG.DestroyKey then
		pieceAction("Destroy")
	end
end)

UserInputService.TouchTapInWorld:Connect(function(pos, processedByUI)
	if processedByUI or not state.placing or player:GetAttribute("PromptAim") == true then
		return
	end
	local camera = workspace.CurrentCamera
	local inset = game:GetService("GuiService"):GetGuiInset()
	local fx = (pos.X + inset.X) / camera.ViewportSize.X
	local fy = (pos.Y + inset.Y) / camera.ViewportSize.Y
	if fx >= 0.5 and fy >= 0.14 then
		placePiece()
	end
end)

local function pieceSignature(piece)
	if not piece then
		return nil
	end
	return table.concat({
		tostring(piece.Id), tostring(piece.Name), tostring(piece.Stone), tostring(piece.Structure),
		tostring(piece.Health), tostring(piece.MaxHealth), tostring(piece.UpgradeCost),
		tostring(piece.RepairCost), tostring(piece.RepairMaterial), tostring(piece.Refund), tostring(piece.RefundMaterial),
		tostring(piece.CanPickUp),
	}, "|")
end

local refreshTimer = 0
local lastMobile = isMobile()
RunService.RenderStepped:Connect(function(dt)
	setHammer(BuildHooks.IsHammerEquipped() == true)
	if not state.hammer then
		return
	end
	local inv = inventoryOpen()
	if inv ~= (state.inv == true) then
		state.inv = inv
		if inv then
			if state.menuOpen then
				setMenu(false)
			end
			cancelPlacing()
		end
		renderHud()
	end
	local piece = nil
	if not state.placing and not state.menuOpen then
		piece = BuildHooks.GetLookedAtPiece()
	end
	local signature = pieceSignature(piece)
	local changed = signature ~= state.pieceKey
	state.piece = piece
	state.pieceKey = signature
	refreshTimer += dt
	local mobile = isMobile()
	if mobile ~= lastMobile then
		lastMobile = mobile
		changed = true
	end
	if refreshTimer >= 0.25 then
		refreshTimer = 0
		changed = true
		if state.menuOpen and not fadeActive then
			updateMenuLayout()
			renderMenu()
		end
	end
	if changed then
		renderHud()
	end
end)

gui.Destroying:Connect(function()
	blur:Destroy()
	dimGui:Destroy()
	buttonGui:Destroy()
	promptGui:Destroy()
	pieceGui:Destroy()
end)

do
	local noSelect = new("Frame", { Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1 })
	for _, d in ipairs(menu:GetDescendants()) do
		if d:IsA("GuiButton") then
			d.SelectionImageObject = noSelect
		end
	end
end

renderMenu()
renderHud()

local function promptTick()
	if not promptGui.Parent then
		return
	end
	if state.placing and promptWanted then
		refreshPromptInfo(state.placing)
	end
	if PX.toolPlacing and not state.hammer then
		if (inventoryOpen() == true) == (promptWanted == true) then
			renderHud()
		elseif promptWanted then
			refreshPromptInfo(PX.toolPlacing)
		end
	end
	task.delay(0.1, promptTick)
end
promptTick()

Bridge.toolPrompt = function(name, opts)
	opts = opts or {}
	PX.toolPlacing = name and { name = name, tool = true, verb = opts.verb, ready = opts.ready, reason = opts.reason, note = opts.note, rotate = opts.rotate } or nil
	PX.promptInfo.Stability = nil
	renderHud()
end

player:GetAttributeChangedSignal("MenuOpen"):Connect(renderHud)

require(ReplicatedStorage:WaitForChild("HorizonSettings")).Changed:Connect(function(changedKey)
	if changedKey == "keys" then
		renderHud()
	end
end)
