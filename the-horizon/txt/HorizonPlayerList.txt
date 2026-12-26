local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

for _, name in ipairs({ "HorizonPlayerList", "HorizonPlayerListPopup", "HorizonPlayerListNotify" }) do
	local old = playerGui:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end

local SHOW_TEST_PLAYERS = false

local CONFIG = {
	Cream = Color3.fromRGB(237, 232, 220),
	Accent = Color3.fromRGB(233, 185, 73),
	Red = Color3.fromRGB(196, 85, 63),
	Panel = Color3.fromRGB(16, 21, 19),
	Card = Color3.fromRGB(16, 21, 19),
	Topbar = Color3.fromRGB(17, 18, 22),
	Font = Enum.Font.PatrickHand,
	FontScale = 1.354,
	HoldTime = 1,
	MaxPlayers = 10,
	MaxRows = 5,
	KickCardScale = 0.7,
	Icons = {
		Players = "rbxassetid://114433010356989",
		Kick = "rbxassetid://78651065260272",
		Crown = "rbxassetid://97042884021002",
		Check = "rbxassetid://139970393039228",
		Gear = "rbxassetid://93120520305809",
	},
	TestOwner = true,
	TestPlayers = {
		{ UserId = 156, Name = "builderman", DisplayName = "Milo" },
		{ UserId = 261, Name = "shedletsky", DisplayName = "Sam" },
		{ UserId = 1, Name = "Roblox", DisplayName = "Nova" },
	},
}

local PlayerListHooks = {}

function PlayerListHooks.GetOwnerUserId()
	local owner = workspace:GetAttribute("WorldOwner")
	if type(owner) == "number" then
		return owner
	end
	if SHOW_TEST_PLAYERS and CONFIG.TestOwner then
		return player.UserId
	end
	return nil
end

function PlayerListHooks.KickPlayer(userId)
	local kick = game:GetService("ReplicatedStorage"):FindFirstChild("KickRequest")
	if kick then
		kick:FireServer(userId)
	end
end

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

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

local function round(object, radius)
	return new("UICorner", { CornerRadius = radius or UDim.new(1, 0) }, object)
end

local function label(parent, props)
	props.BackgroundTransparency = 1
	props.Font = CONFIG.Font
	props.TextColor3 = props.TextColor3 or CONFIG.Cream
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	props.TextSize = math.floor(props.TextSize * CONFIG.FontScale + 0.5)
	return new("TextLabel", props, parent)
end

local function tween(object, time, props, style, direction)
	local t = TweenService:Create(object, TweenInfo.new(time, style or Enum.EasingStyle.Sine, direction or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local gui = new("ScreenGui", {
	Name = "HorizonPlayerList",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 38,
}, playerGui)
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)
pcall(function()
	gui.ClipToDeviceSafeArea = false
end)

local pill = new("TextButton", {
	Name = "PlayersButton",
	Text = "",
	AutoButtonColor = false,
	Size = UDim2.fromOffset(70, 44),
	BackgroundColor3 = CONFIG.Topbar,
	BackgroundTransparency = 0.08,
	BorderSizePixel = 0,
}, gui)
round(pill)
new("ImageLabel", {
	Name = "Icon",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 16, 0.5, 0),
	Size = UDim2.fromOffset(21, 21),
	BackgroundTransparency = 1,
	Image = CONFIG.Icons.Players,
	ImageColor3 = CONFIG.Cream,
	ScaleType = Enum.ScaleType.Fit,
	ZIndex = 2,
}, pill)
local pillCount = label(pill, { Name = "Count", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 46, 0.5, 0), Size = UDim2.fromOffset(20, 30), Text = "1", TextSize = 27 / CONFIG.FontScale, ZIndex = 2 })
local function sizePill()
	local width = game:GetService("TextService"):GetTextSize(pillCount.Text, pillCount.TextSize, pillCount.Font, Vector2.new(200, 100)).X
	pillCount.Size = UDim2.fromOffset(math.ceil(width) + 2, 30)
	pill.Size = UDim2.fromOffset(46 + math.ceil(width) + 15, 44)
end
local function pressLook(button)
	local look = new("Frame", {
		Name = "Pressed",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -8, 1, -8),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.93,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 1,
	}, button)
	round(look)
	local pressed = false
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			pressed = true
			look.Visible = true
		end
	end)
	local function release()
		pressed = false
		look.Visible = false
	end
	button.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			release()
		end
	end)
	return look
end
pressLook(pill)
local testGear = nil

local drop = new("Frame", {
	Name = "List",
	Size = UDim2.fromOffset(228, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = CONFIG.Panel,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
}, gui)
round(drop, UDim.new(0, 14))
new("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9), PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 7) }, drop)
new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 0) }, drop)
local header = new("Frame", { Name = "Header", LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1 }, drop)
new("ImageLabel", {
	Name = "Icon",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 4, 0.5, 0),
	Size = UDim2.fromOffset(16, 16),
	BackgroundTransparency = 1,
	Image = CONFIG.Icons.Players,
	ImageColor3 = CONFIG.Cream,
	ImageTransparency = 1,
}, header)
label(header, { Name = "Title", Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -100, 1, 0), Text = "Players", TextSize = 18, TextTransparency = 1 })
local headerCount = label(header, { Name = "Count", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 0), Size = UDim2.fromOffset(80, 24), Text = "", TextSize = 16, TextTransparency = 1, TextXAlignment = Enum.TextXAlignment.Right })
local divider = new("Frame", { Name = "Divider", LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 11), BackgroundTransparency = 1 }, drop)
new("Frame", { Name = "Line", Position = UDim2.fromOffset(2, 6), Size = UDim2.new(1, -4, 0, 1), BackgroundColor3 = CONFIG.Cream, BackgroundTransparency = 1, BorderSizePixel = 0 }, divider)
local rowsHolder = new("ScrollingFrame", { Name = "Rows", LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 0), CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 0, ScrollBarImageColor3 = CONFIG.Cream, ScrollBarImageTransparency = 0.6, BackgroundTransparency = 1, BorderSizePixel = 0, ElasticBehavior = Enum.ElasticBehavior.Never }, drop)
local rowsLayout = new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, rowsHolder)
rowsHolder:SetAttribute("BaseScrollBarImageTransparency", 0.6)
rowsHolder.ScrollBarImageTransparency = 1

local state = { Open = false, Fades = {}, Leaving = {}, Gone = {}, Count = 1, Rows = {}, Fakes = {}, Headshots = {}, Token = 0 }
function state.fitRows(time)
	local room = gui.AbsoluteSize.Y - (state.DropY or 62) - 59 - (state.CodeHeight or 0)
	local full = state.Count > CONFIG.MaxRows and CONFIG.MaxRows * 40 - 17 or state.Count * 40
	local goal = UDim2.new(1, 0, 0, math.max(40, math.min(full, room)))
	if time and time > 0 then
		tween(rowsHolder, time, { Size = goal }, Enum.EasingStyle.Quint)
	else
		rowsHolder.Size = goal
	end
	task.defer(state.paintFade)
end
function state.paintFade()
	local top, view = rowsHolder.AbsolutePosition.Y, rowsHolder.AbsoluteWindowSize.Y
	if view < 1 then
		return
	end
	local y = rowsHolder.CanvasPosition.Y
	local rest = rowsLayout.AbsoluteContentSize.Y - view
	local above = rest > 1 and math.clamp(y / 24, 0, 1) or 0
	local below = rest > 1 and math.clamp((rest - y) / 24, 0, 1) or 0
	local band = 28
	for _, item in ipairs(state.Fades) do
		local object = item.Object
		local y0, h = object.AbsolutePosition.Y - top, math.max(1, object.AbsoluteSize.Y)
		local near = (above > 0 and y0 < band) or (below > 0 and y0 + h > view - band)
		if near then
			local points = {}
			for i = 0, 4 do
				local at = y0 + h * i / 4
				local a = math.max(above * math.clamp(1 - at / band, 0, 1), below * math.clamp(1 - (view - at) / band, 0, 1))
				points[i + 1] = NumberSequenceKeypoint.new(i / 4, a)
			end
			item.Gradient.Transparency = NumberSequence.new(points)
			item.On = true
		elseif item.On then
			item.Gradient.Transparency = NumberSequence.new(0)
			item.On = false
		end
	end
end
rowsHolder:GetPropertyChangedSignal("CanvasPosition"):Connect(state.paintFade)
rowsLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(state.paintFade)
rowsHolder:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(state.paintFade)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	state.fitRows()
end)

local FADE_PROPS = {
	Frame = { "BackgroundTransparency" },
	TextLabel = { "TextTransparency", "BackgroundTransparency" },
	TextButton = { "TextTransparency", "BackgroundTransparency" },
	ImageLabel = { "ImageTransparency", "BackgroundTransparency" },
	ImageButton = { "ImageTransparency", "BackgroundTransparency" },
	UIStroke = { "Transparency" },
	ScrollingFrame = { "ScrollBarImageTransparency" },
}
local function remember(object, look)
	for key, value in pairs(look) do
		object:SetAttribute("Base" .. key, value)
	end
end
local function fadeTree(root, on, time)
	local list = root:GetDescendants()
	table.insert(list, root)
	for _, object in ipairs(list) do
		local props = FADE_PROPS[object.ClassName]
		if props then
			local goal = {}
			for _, prop in ipairs(props) do
				local base = object:GetAttribute("Base" .. prop)
				if base ~= nil then
					goal[prop] = on and base or 1
				end
			end
			if next(goal) then
				if time > 0 then
					tween(object, time, goal)
				else
					for key, value in pairs(goal) do
						object[key] = value
					end
				end
			end
		end
	end
end

remember(drop, { BackgroundTransparency = 0.1 })
remember(header:FindFirstChild("Icon"), { ImageTransparency = 0 })
remember(header:FindFirstChild("Title"), { TextTransparency = 0 })
remember(headerCount, { TextTransparency = 0.45 })
remember(divider:FindFirstChild("Line"), { BackgroundTransparency = 0.9 })

function state.setCode(code)
	code = type(code) == "string" and string.sub(string.upper(string.gsub(code, "%s", "")), 1, 8) or ""
	if state.Code == code then
		return
	end
	state.Code = code
	if state.CodeRow then
		state.CodeRow:Destroy()
		state.CodeRow = nil
	end
	state.CodeHeight = code ~= "" and 74 or 0
	state.fitRows()
	if code == "" then
		return
	end
	local holder = new("Frame", { Name = "WorldCode", LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 74), BackgroundTransparency = 1 }, drop)
	local line = new("Frame", { Name = "Line", Position = UDim2.fromOffset(2, 6), Size = UDim2.new(1, -4, 0, 1), BackgroundColor3 = CONFIG.Cream, BackgroundTransparency = 1, BorderSizePixel = 0 }, holder)
	remember(line, { BackgroundTransparency = 0.9 })
	state.CodeRow = holder
	local title = label(holder, { Name = "Title", Position = UDim2.fromOffset(4, 15), Size = UDim2.new(1, -8, 0, 18), Text = "World code", TextSize = 14, TextTransparency = 1 })
	remember(title, { TextTransparency = 0.45 })
	local count, gap, room = #code, 5, 202
	local width = math.floor((room - gap * (count - 1)) / count)
	local extra = room - gap * (count - 1) - width * count
	local x = 4
	for i = 1, count do
		local w = width + (i <= extra and 1 or 0)
		local tile = new("Frame", { Name = "Tile" .. i, Position = UDim2.fromOffset(x, 37), Size = UDim2.fromOffset(w, 32), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0 }, holder)
		round(tile, UDim.new(0, 7))
		remember(tile, { BackgroundTransparency = 0.64 })
		local letter = label(tile, { Name = "Letter", Size = UDim2.fromScale(1, 1), Text = string.sub(code, i, i), TextSize = 21, TextColor3 = CONFIG.Accent, TextTransparency = 1, TextXAlignment = Enum.TextXAlignment.Center })
		remember(letter, { TextTransparency = 0 })
		x += w + gap
	end
	fadeTree(holder, state.Open, 0)
end

local function headshot(userId, image)
	local cached = state.Headshots[userId]
	if cached then
		image.Image = cached
		return
	end
	task.spawn(function()
		local ok, content = pcall(function()
			return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
		end)
		if ok and content then
			state.Headshots[userId] = content
			if image.Parent then
				image.Image = content
			end
		end
	end)
end

local function everyone()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if not state.Gone[p.UserId] then
			table.insert(list, { UserId = p.UserId, Name = p.Name, DisplayName = p.DisplayName, Player = p })
		end
	end
	for _, fake in ipairs(state.Fakes) do
		table.insert(list, fake)
	end
	return list
end

local popup

local function makeRow(entry, order, ownerId, iAmOwner)
	local me = entry.UserId == player.UserId and entry.Player == player
	local row = new("Frame", { Name = "Row" .. entry.UserId, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1 }, rowsHolder)
	local avatar = new("ImageLabel", {
		Name = "Avatar",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 4, 0.5, 0),
		Size = UDim2.fromOffset(28, 28),
		BackgroundColor3 = Color3.fromRGB(40, 46, 43),
		BackgroundTransparency = 1,
		ImageTransparency = 1,
	}, row)
	round(avatar)
	local ring = new("UIStroke", { Color = CONFIG.Cream, Thickness = 1.5, Transparency = 1 }, avatar)
	remember(avatar, { BackgroundTransparency = 0, ImageTransparency = 0 })
	remember(ring, { Transparency = 0.78 })
	headshot(entry.UserId, avatar)
	local nameLine = new("Frame", { Name = "NameLine", Position = UDim2.fromOffset(41, 3), Size = UDim2.new(1, -110, 0, 20), BackgroundTransparency = 1 }, row)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5) }, nameLine)
	local nameLabel = label(nameLine, { Name = "Name", LayoutOrder = 1, Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, Text = entry.DisplayName, TextSize = 17, TextTransparency = 1, TextTruncate = Enum.TextTruncate.AtEnd })
	remember(nameLabel, { TextTransparency = 0 })
	if ownerId and entry.UserId == ownerId then
		local crown = new("ImageLabel", { Name = "Crown", LayoutOrder = 2, Size = UDim2.fromOffset(13, 13), BackgroundTransparency = 1, Image = CONFIG.Icons.Crown, ImageColor3 = CONFIG.Accent, ImageTransparency = 1 }, nameLine)
		remember(crown, { ImageTransparency = 0 })
	end
	if me then
		local tag = label(nameLine, { Name = "You", LayoutOrder = 3, Size = UDim2.fromOffset(0, 14), AutomaticSize = Enum.AutomaticSize.X, Text = "You", TextSize = 11, BackgroundTransparency = 1, TextTransparency = 1, TextXAlignment = Enum.TextXAlignment.Center })
		tag.BackgroundColor3 = CONFIG.Cream
		tag.BackgroundTransparency = 1
		round(tag, UDim.new(0, 6))
		new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, tag)
		remember(tag, { TextTransparency = 0.15, BackgroundTransparency = 0.88 })
	end
	local userLabel = label(row, { Name = "Username", Position = UDim2.fromOffset(41, 22), Size = UDim2.new(1, -110, 0, 14), Text = "@" .. entry.Name, TextSize = 12, TextTransparency = 1, TextTruncate = Enum.TextTruncate.AtEnd })
	remember(userLabel, { TextTransparency = 0.55 })
	if iAmOwner and not me then
		local kick = new("TextButton", {
			Name = "Kick",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -4, 0.5, 0),
			Size = UDim2.fromOffset(0, 26),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = CONFIG.Red,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
		}, row)
		round(kick)
		remember(kick, { BackgroundTransparency = 0.1 })
		new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 10) }, kick)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5) }, kick)
		local kickIcon = new("ImageLabel", { Name = "Icon", LayoutOrder = 1, Size = UDim2.fromOffset(13, 13), BackgroundTransparency = 1, Image = CONFIG.Icons.Kick, ImageColor3 = CONFIG.Cream, ImageTransparency = 1 }, kick)
		remember(kickIcon, { ImageTransparency = 0 })
		local kickText = label(kick, { Name = "Label", LayoutOrder = 2, Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, Text = "Kick", TextSize = 15, TextTransparency = 1 })
		remember(kickText, { TextTransparency = 0 })
		kick.Activated:Connect(function()
			if state.Open and not state.Leaving[row] then
				popup.Open(entry)
			end
		end)
	end
	return row
end

local function dropRow(frame)
	state.Leaving[frame] = nil
	for i = #state.Fades, 1, -1 do
		if state.Fades[i].Row == frame then
			table.remove(state.Fades, i)
		end
	end
	frame:Destroy()
end

local function rebuild(time)
	time = state.Open and time or 0
	if time == 0 then
		local old = {}
		for frame in pairs(state.Leaving) do
			table.insert(old, frame)
		end
		for _, frame in ipairs(old) do
			dropRow(frame)
		end
	end
	local list = everyone()
	local ownerId = PlayerListHooks.GetOwnerUserId()
	local iAmOwner = ownerId == player.UserId
	table.sort(list, function(a, b)
		local ao, bo = a.UserId == ownerId and 0 or 1, b.UserId == ownerId and 0 or 1
		if ao ~= bo then
			return ao < bo
		end
		return string.lower(a.DisplayName) < string.lower(b.DisplayName)
	end)
	local keep = {}
	for index, entry in ipairs(list) do
		local look = table.concat({ entry.DisplayName, entry.Name, tostring(entry.UserId == ownerId), tostring(iAmOwner) }, "|")
		local row = state.Rows[entry.UserId]
		if row and row.Look ~= look then
			dropRow(row.Frame)
			row = nil
		end
		if row then
			row.Frame.LayoutOrder = index * 2
		else
			local frame = makeRow(entry, index * 2, ownerId, iAmOwner)
			state.Rows[entry.UserId] = { Frame = frame, Look = look }
			for _, part in ipairs(frame:GetDescendants()) do
				local stroke = part:IsA("UIStroke")
				if stroke or part:IsA("ImageLabel") or part:IsA("TextLabel") or part:IsA("TextButton") then
					table.insert(state.Fades, { Row = frame, Object = stroke and part.Parent or part, Gradient = new("UIGradient", { Name = "EdgeFade", Rotation = 90 }, part), On = false })
				end
			end
			if state.Open then
				fadeTree(frame, true, time)
			end
		end
		keep[entry.UserId] = true
	end
	for userId, row in pairs(state.Rows) do
		if not keep[userId] then
			local frame = row.Frame
			state.Rows[userId] = nil
			if time > 0 then
				state.Leaving[frame] = true
				frame.LayoutOrder -= 1
				frame.ClipsDescendants = true
				fadeTree(frame, false, time * 0.55)
				tween(frame, time, { Size = UDim2.new(1, 0, 0, 0) }, Enum.EasingStyle.Quint)
				task.delay(time + 0.02, function()
					if state.Leaving[frame] then
						dropRow(frame)
					end
				end)
			else
				dropRow(frame)
			end
		end
	end
	state.Count = #list
	state.fitRows(time)
	pillCount.Text = tostring(#list)
	sizePill()
	headerCount.Text = #list .. " / " .. CONFIG.MaxPlayers
end

local function placeAll()
	local x, y = 224, 12
	local realGear = false
	for _, name in ipairs({ "HorizonSettingsGear", "HorizonPCSettingsGear" }) do
		local gearGui = playerGui:FindFirstChild(name)
		local gear = gearGui and gearGui:FindFirstChild("SettingsButton")
		if gear and not state.GearHooked then
			state.GearHooked = {}
		end
		if gear and not state.GearHooked[gear] then
			state.GearHooked[gear] = true
			gear:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
				task.defer(placeAll)
			end)
		end
		if gear and gear.AbsoluteSize.X > 0 and gearGui.Enabled then
			local p = gear.AbsolutePosition - gui.AbsolutePosition
			x, y = p.X + gear.AbsoluteSize.X + 8, p.Y
			realGear = true
		end
	end
	if not realGear then
		pcall(function()
			local inset = GuiService.TopbarInset
			if inset.Min.X > 0 and inset.Max.X > inset.Min.X then
				x = math.floor(inset.Min.X - gui.AbsolutePosition.X + 0.5) + 60
			end
		end)
	end
	pill.Position = UDim2.fromOffset(x, y)
	state.DropY = y + 50
	state.fitRows()
	drop.Position = UDim2.fromOffset(x, state.DropY)
	if testGear then
		testGear.Visible = not realGear
		testGear.Position = UDim2.fromOffset(x - 52, y)
	end
end
gui:GetPropertyChangedSignal("AbsolutePosition"):Connect(placeAll)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeAll)
pcall(function()
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placeAll)
end)
playerGui.ChildAdded:Connect(function(child)
	if child.Name == "HorizonSettingsGear" or child.Name == "HorizonPCSettingsGear" then
		task.delay(0.2, placeAll)
	end
end)

local function setOpen(on)
	if state.Open == on then
		return
	end
	state.Open = on
	state.Token += 1
	local mine = state.Token
	if on then
		player:SetAttribute("OpenUI", "PlayerList")
		rowsHolder.CanvasPosition = Vector2.new(0, 0)
		rebuild(0)
		fadeTree(drop, false, 0)
		drop.Visible = true
		local x = drop.Position.X.Offset
		drop.Position = UDim2.fromOffset(x, (state.DropY or 62) - 6)
		tween(drop, 0.18, { Position = UDim2.fromOffset(x, state.DropY or 62) }, Enum.EasingStyle.Quint)
		fadeTree(drop, true, 0.15)
	else
		tween(drop, 0.12, { Position = UDim2.fromOffset(drop.Position.X.Offset, (state.DropY or 62) - 4) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		fadeTree(drop, false, 0.12)
		task.delay(0.13, function()
			if mine == state.Token and not state.Open then
				drop.Visible = false
			end
		end)
	end
end

player:GetAttributeChangedSignal("OpenUI"):Connect(function()
	if state.Open and player:GetAttribute("OpenUI") ~= "PlayerList" then
		setOpen(false)
	end
end)

pill.Activated:Connect(function()
	setOpen(not state.Open)
end)
UserInputService.InputBegan:Connect(function(input)
	if not state.Open or popup.IsOpen() then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local p = input.Position
	for _, frame in ipairs({ drop, pill }) do
		local a, s = frame.AbsolutePosition, frame.AbsoluteSize
		if p.X >= a.X and p.X <= a.X + s.X and p.Y >= a.Y and p.Y <= a.Y + s.Y then
			return
		end
	end
	setOpen(false)
end)

local notify
do
	local notifyGui = new("ScreenGui", {
		Name = "HorizonPlayerListNotify",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 58,
	}, playerGui)
	pcall(function()
		notifyGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end)
	pcall(function()
		notifyGui.ClipToDeviceSafeArea = false
	end)
	local canvas = new("Frame", { Name = "Canvas", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(1280, 720), BackgroundTransparency = 1 }, notifyGui)
	local canvasScale = new("UIScale", {}, canvas)
	local function layout()
		local vp = notifyGui.AbsoluteSize
		if vp.X < 10 or vp.Y < 10 then
			local cam = workspace.CurrentCamera
			vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		end
		local sc = math.max(math.min(vp.Y / 720, vp.X / 1280), 0.2)
		local top = math.max(0, math.min(GuiService:GetGuiInset().Y + 6 - 84 * sc, vp.Y - 690 * sc))
		canvas.Position = UDim2.fromOffset(vp.X / 2, top + 360 * sc)
		canvas.Size = UDim2.fromOffset(vp.X / sc, 720)
		canvasScale.Scale = sc
	end
	notifyGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	local REST = UDim2.new(0.5, 0, 0, 18)
	local function at(dy)
		return UDim2.new(0.5, 0, 0, 18 + dy)
	end
	local row = new("Frame", { Name = "Notification", AnchorPoint = Vector2.new(0.5, 0), Position = REST, Size = UDim2.fromOffset(0, 37.4), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Visible = false, ZIndex = 20 }, canvas)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10) }, row)
	local icon = new("ImageLabel", { Name = "Icon", LayoutOrder = 1, Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Image = CONFIG.Icons.Check, ImageColor3 = Color3.new(1, 1, 1), ImageTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 20 }, row)
	local text = new("TextLabel", { Name = "Text", LayoutOrder = 2, Size = UDim2.fromOffset(0, 37.4), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Font = CONFIG.Font, TextSize = 45, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 1, Text = "", ZIndex = 20 }, row)
	local stroke = new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 1 }, text)
	local seq = 0
	notify = function(message)
		seq += 1
		local my = seq
		text.Text = message
		row.Visible = true
		row.Position = at(-28)
		icon.ImageTransparency = 1
		text.TextTransparency = 1
		stroke.Transparency = 1
		local info = TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		TweenService:Create(row, info, { Position = REST }):Play()
		TweenService:Create(icon, info, { ImageTransparency = 0 }):Play()
		TweenService:Create(text, info, { TextTransparency = 0 }):Play()
		TweenService:Create(stroke, info, { Transparency = 0.85 }):Play()
		task.delay(2.4, function()
			if my ~= seq then
				return
			end
			local out = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			local last = TweenService:Create(row, out, { Position = at(-14) })
			last.Completed:Connect(function(playback)
				if playback == Enum.PlaybackState.Completed and my == seq then
					row.Visible = false
				end
			end)
			TweenService:Create(icon, out, { ImageTransparency = 1 }):Play()
			TweenService:Create(text, out, { TextTransparency = 1 }):Play()
			TweenService:Create(stroke, out, { Transparency = 1 }):Play()
			last:Play()
		end)
	end
end

do
	local popGui = new("ScreenGui", {
		Name = "HorizonPlayerListPopup",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 40,
		Enabled = false,
	}, playerGui)
	local dim = new("TextButton", { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(12, 11, 6), BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "" }, popGui)
	remember(dim, { BackgroundTransparency = 0.55 })
	local card = new("Frame", { Name = "KickCard", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(380, 246), BackgroundColor3 = CONFIG.Card, BackgroundTransparency = 1, BorderSizePixel = 0, Active = true }, popGui)
	round(card, UDim.new(0, 14))
	remember(card, { BackgroundTransparency = 0 })
	local cardScale = new("UIScale", {}, card)
	local fitScale = 1
	local function fit()
		local camera = workspace.CurrentCamera
		local vp = camera and camera.ViewportSize or Vector2.new(896, 414)
		if vp.X < 10 or vp.Y < 10 then
			vp = Vector2.new(896, 414)
		end
		fitScale = math.clamp(math.min(vp.X / 896, vp.Y / 414), 0.6, 1.6) * CONFIG.KickCardScale
		cardScale.Scale = fitScale
	end
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end
	fit()
	local title = label(card, { Name = "Title", Position = UDim2.fromOffset(20, 12), Size = UDim2.fromOffset(280, 38), Text = "Kick player?", TextSize = 28, TextTransparency = 1 })
	remember(title, { TextTransparency = 0 })
	local close = new("TextButton", { Name = "Close", Position = UDim2.new(1, -48, 0, 16), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "" }, card)
	round(close)
	remember(close, { BackgroundTransparency = 0.94 })
	for _, rotation in ipairs({ 45, -45 }) do
		local line = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(2, 14), Rotation = rotation, BackgroundColor3 = CONFIG.Cream, BackgroundTransparency = 1, BorderSizePixel = 0 }, close)
		round(line, UDim.new(0, 1))
		remember(line, { BackgroundTransparency = 0 })
	end
	local avatar = new("ImageLabel", { Name = "Avatar", Position = UDim2.fromOffset(20, 64), Size = UDim2.fromOffset(60, 60), BackgroundColor3 = Color3.fromRGB(40, 46, 43), BackgroundTransparency = 1, ImageTransparency = 1 }, card)
	round(avatar)
	local ring = new("UIStroke", { Color = CONFIG.Cream, Thickness = 1.5, Transparency = 1 }, avatar)
	remember(avatar, { BackgroundTransparency = 0, ImageTransparency = 0 })
	remember(ring, { Transparency = 0.78 })
	local nameLabel = label(card, { Name = "Name", Position = UDim2.fromOffset(94, 70), Size = UDim2.fromOffset(260, 30), Text = "", TextSize = 26, TextTransparency = 1, TextTruncate = Enum.TextTruncate.AtEnd })
	remember(nameLabel, { TextTransparency = 0 })
	local userLabel = label(card, { Name = "Username", Position = UDim2.fromOffset(94, 100), Size = UDim2.fromOffset(260, 20), Text = "", TextSize = 15, TextTransparency = 1, TextTruncate = Enum.TextTruncate.AtEnd })
	remember(userLabel, { TextTransparency = 0.5 })
	local note = label(card, { Name = "Note", Position = UDim2.fromOffset(20, 140), Size = UDim2.fromOffset(340, 24), Text = "They leave your world but can join again later.", TextSize = 17, TextTransparency = 1, TextWrapped = true })
	remember(note, { TextTransparency = 0.4 })
	local cancel = new("TextButton", { Name = "Cancel", Position = UDim2.new(0, 20, 1, -62), Size = UDim2.new(0.5, -25, 0, 44), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "" }, card)
	round(cancel, UDim.new(0, 12))
	remember(cancel, { BackgroundTransparency = 0.92 })
	local cancelText = label(cancel, { Name = "Label", Size = UDim2.fromScale(1, 1), Text = "Cancel", TextSize = 22, TextTransparency = 1, TextXAlignment = Enum.TextXAlignment.Center })
	remember(cancelText, { TextTransparency = 0 })
	local holdButton = new("TextButton", { Name = "HoldToKick", Position = UDim2.new(0.5, 5, 1, -62), Size = UDim2.new(0.5, -25, 0, 44), BackgroundColor3 = CONFIG.Red, BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, ClipsDescendants = true, Text = "" }, card)
	round(holdButton, UDim.new(0, 12))
	remember(holdButton, { BackgroundTransparency = 0 })
	local holdFill = new("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0 }, holdButton)
	round(holdFill, UDim.new(0, 12))
	local holdGradient = new("UIGradient", {
		Offset = Vector2.new(-1, 0),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.999, 0), NumberSequenceKeypoint.new(1, 1) }),
	}, holdFill)
	remember(holdFill, { BackgroundTransparency = 0.72 })
	local holdContent = new("Frame", { Name = "Content", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, ZIndex = 2 }, holdButton)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 7) }, holdContent)
	local holdIcon = new("ImageLabel", { Name = "Icon", LayoutOrder = 1, Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, Image = CONFIG.Icons.Kick, ImageColor3 = CONFIG.Cream, ImageTransparency = 1, ZIndex = 2 }, holdContent)
	remember(holdIcon, { ImageTransparency = 0 })
	local holdText = label(holdContent, { Name = "Label", LayoutOrder = 2, Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, Text = "Hold to kick", TextSize = 22, TextTransparency = 1, ZIndex = 2 })
	remember(holdText, { TextTransparency = 0 })

	local p = { Target = nil, Holding = nil, Tween = nil, Done = false, Token = 0 }
	popup = {}
	function popup.IsOpen()
		return popGui.Enabled
	end
	local function hide()
		p.Token += 1
		local mine = p.Token
		p.Holding = nil
		if p.Tween then
			p.Tween:Cancel()
			p.Tween = nil
		end
		tween(card, 0.15, { Position = UDim2.new(0.5, 0, 0.5, 6) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		fadeTree(popGui, false, 0.15)
		task.delay(0.16, function()
			if mine == p.Token then
				popGui.Enabled = false
			end
		end)
	end
	function popup.Open(entry)
		p.Token += 1
		p.Target = entry
		p.Done = false
		p.Holding = nil
		holdGradient.Offset = Vector2.new(-1, 0)
		nameLabel.Text = entry.DisplayName
		userLabel.Text = "@" .. entry.Name
		avatar.Image = ""
		headshot(entry.UserId, avatar)
		fit()
		fadeTree(popGui, false, 0)
		popGui.Enabled = true
		card.Position = UDim2.new(0.5, 0, 0.5, 8)
		tween(card, 0.2, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Quint)
		fadeTree(popGui, true, 0.15)
	end
	local function kickNow()
		local target = p.Target
		if not target or p.Done then
			return
		end
		p.Done = true
		PlayerListHooks.KickPlayer(target.UserId)
		for index, fake in ipairs(state.Fakes) do
			if fake == target then
				table.remove(state.Fakes, index)
				break
			end
		end
		hide()
		notify("Successfully kicked " .. target.DisplayName)
		if target.Player then
			state.Gone[target.UserId] = true
			task.delay(6, function()
				state.Gone[target.UserId] = nil
				rebuild(0.22)
			end)
		end
		task.delay(0.1, function()
			rebuild(0.22)
		end)
	end
	local function startHold(input)
		if p.Done or p.Holding then
			return
		end
		p.Holding = input
		if p.Tween then
			p.Tween:Cancel()
		end
		local left = math.max(0.01, -holdGradient.Offset.X * CONFIG.HoldTime)
		local t = TweenService:Create(holdGradient, TweenInfo.new(left, Enum.EasingStyle.Linear), { Offset = Vector2.new(0, 0) })
		t.Completed:Connect(function(playback)
			if playback == Enum.PlaybackState.Completed and p.Holding == input then
				p.Holding = nil
				kickNow()
			end
		end)
		p.Tween = t
		t:Play()
	end
	local function stopHold(input)
		if p.Holding ~= input or p.Done then
			return
		end
		p.Holding = nil
		if p.Tween then
			p.Tween:Cancel()
		end
		local back = math.max(0.12, (1 + holdGradient.Offset.X) * 0.35)
		p.Tween = TweenService:Create(holdGradient, TweenInfo.new(back, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Offset = Vector2.new(-1, 0) })
		p.Tween:Play()
	end
	holdButton.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			startHold(input)
		end
	end)
	holdButton.InputEnded:Connect(stopHold)
	UserInputService.InputEnded:Connect(stopHold)
	cancel.Activated:Connect(hide)
	close.Activated:Connect(hide)
end

Players.PlayerAdded:Connect(function(joined)
	state.Gone[joined.UserId] = nil
	rebuild(0.22)
end)
Players.PlayerRemoving:Connect(function()
	task.defer(function()
		rebuild(0.22)
	end)
end)

local function readCode()
	state.setCode(workspace:GetAttribute("WorldCode") or (SHOW_TEST_PLAYERS and "KB42XT" or ""))
end
workspace:GetAttributeChangedSignal("WorldCode"):Connect(readCode)
readCode()

if SHOW_TEST_PLAYERS then
	testGear = new("TextButton", {
		Name = "TestSettingsButton",
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.fromOffset(44, 44),
		BackgroundColor3 = CONFIG.Topbar,
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
	}, gui)
	round(testGear)
	new("ImageLabel", {
		Name = "Icon",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(21, 21),
		BackgroundTransparency = 1,
		Image = CONFIG.Icons.Gear,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 2,
	}, testGear)
	pressLook(testGear).Size = UDim2.fromOffset(36, 36)
	for _, fake in ipairs(CONFIG.TestPlayers) do
		table.insert(state.Fakes, { UserId = fake.UserId, Name = fake.Name, DisplayName = fake.DisplayName })
	end
end

rebuild(0)
fadeTree(drop, false, 0)
placeAll()
task.delay(1, placeAll)
