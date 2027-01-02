local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remote = ReplicatedStorage:WaitForChild("WaypointEvent")
local okItems, Items = pcall(function()
	return require(ReplicatedStorage:WaitForChild("Inventory"):WaitForChild("Items"))
end)
if not okItems or type(Items) ~= "table" then
	Items = {}
end

local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local ARROW_FONT = Font.fromEnum(Enum.Font.GothamBold)
local EDGE = 52
local RANGE = 1500
local LIFT = 2.5
local NORTH = Vector3.new(0, 0, -1)
local KINDS = {
	home = { color = Color3.fromRGB(233, 185, 73), near = 12 },
	death = { color = Color3.fromRGB(235, 90, 80), near = 6 },
	pin = { color = Color3.fromRGB(110, 200, 245), near = 8 },
	friend = { color = Color3.fromRGB(130, 220, 120), near = 6 },
}
local HOME_ICON = Items.sleeping_mat and Items.sleeping_mat.Image or ""
local SHEET = "rbxassetid://111805746570623"
local ICON_COUNT = 9
local NAME_MAX = 20
local function cellOf(i)
	return Vector2.new((i - 1) % 4 * 128, math.floor((i - 1) / 4) * 128)
end

local gui = Instance.new("ScreenGui")
gui.Name = "Waypoints"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 40
gui.Parent = playerGui

local data = {}
local marks = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function label(parent, size, color, font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = font or FONT
	l.TextSize = size
	l.TextColor3 = color or Color3.fromRGB(245, 240, 228)
	l.TextStrokeTransparency = 0.35
	l.Parent = parent
	return l
end

local function badge(parent, size, color, image, letter, cell)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromOffset(size, size)
	f.BackgroundColor3 = Color3.fromRGB(28, 26, 22)
	f.BackgroundTransparency = 0.15
	Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = 2
	stroke.Parent = f
	if cell then
		local im = Instance.new("ImageLabel")
		im.BackgroundTransparency = 1
		im.AnchorPoint = Vector2.new(0.5, 0.5)
		im.Position = UDim2.fromScale(0.5, 0.5)
		im.Size = UDim2.fromScale(0.68, 0.68)
		im.Image = SHEET
		im.ImageRectSize = Vector2.new(128, 128)
		im.ImageRectOffset = cellOf(cell)
		im.Parent = f
	elseif image and image ~= "" then
		local im = Instance.new("ImageLabel")
		im.BackgroundTransparency = 1
		im.AnchorPoint = Vector2.new(0.5, 0.5)
		im.Position = UDim2.fromScale(0.5, 0.5)
		im.Size = UDim2.fromScale(0.74, 0.74)
		im.Image = image
		im.Parent = f
		Instance.new("UICorner", im).CornerRadius = UDim.new(1, 0)
	else
		local t = label(f, math.floor(size * 0.55), color)
		t.Size = UDim2.fromScale(1, 1)
		t.Text = letter or ""
	end
	f.Parent = parent
	return f
end

local function fmt(d)
	if d >= 1000 then
		return string.format("%.1fk studs", d / 1000)
	end
	return math.floor(d + 0.5) .. " studs"
end

local function make(kind, title, image, letter, cell)
	local K = KINDS[kind]
	local at = Instance.new("Attachment")
	at.Name = "Waypoint"
	at.Parent = workspace.Terrain
	local board = Instance.new("BillboardGui")
	board.AlwaysOnTop = true
	board.LightInfluence = 0
	board.MaxDistance = math.huge
	board.Size = UDim2.fromOffset(160, 62)
	board.StudsOffsetWorldSpace = Vector3.new(0, LIFT, 0)
	board.Adornee = at
	board.ResetOnSpawn = false
	board.Parent = at
	local scale = Instance.new("UIScale")
	scale.Scale = 0.4
	scale.Parent = board
	local icon = badge(board, 30, K.color, image, letter, cell)
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.Position = UDim2.fromScale(0.5, 0)
	local name = label(board, 15, K.color)
	name.Position = UDim2.fromOffset(0, 32)
	name.Size = UDim2.new(1, 0, 0, 16)
	name.Text = title
	local dist = label(board, 13)
	dist.Position = UDim2.fromOffset(0, 47)
	dist.Size = UDim2.new(1, 0, 0, 14)
	local edge = Instance.new("Frame")
	edge.AnchorPoint = Vector2.new(0.5, 0.5)
	edge.Size = UDim2.fromOffset(34, 34)
	edge.BackgroundTransparency = 1
	edge.Visible = false
	edge.Parent = gui
	local eIcon = badge(edge, 30, K.color, image, letter, cell)
	eIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	eIcon.Position = UDim2.fromScale(0.5, 0.5)
	local arrow = label(edge, 16, K.color, ARROW_FONT)
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Size = UDim2.fromOffset(18, 18)
	arrow.Text = "▲"
	local edgeText = label(edge, 12)
	edgeText.AnchorPoint = Vector2.new(0.5, 0)
	edgeText.Size = UDim2.fromOffset(110, 14)
	local eScale = Instance.new("UIScale")
	eScale.Scale = 0.4
	eScale.Parent = edge
	local pop = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	TweenService:Create(scale, pop, { Scale = 1 }):Play()
	TweenService:Create(eScale, pop, { Scale = 1 }):Play()
	return { at = at, board = board, dist = dist, edge = edge, arrow = arrow, edgeText = edgeText, kind = kind, title = title, image = image, letter = letter, cell = cell }
end

local function drop(key)
	local m = marks[key]
	if m then
		m.at:Destroy()
		m.edge:Destroy()
		marks[key] = nil
	end
end

local function wanted()
	local list = {}
	if false then
		local item = type(data.homeKind) == "string" and Items[data.homeKind]
		list.home = { kind = "home", title = "Home", pos = data.home, image = item and item.Image or HOME_ICON }
	end
	if typeof(data.death) == "Vector3" then
		list.death = { kind = "death", title = "Your loot", pos = data.death, letter = "X" }
	end
	for i, p in ipairs(type(data.pins) == "table" and data.pins or {}) do
		if type(p) == "table" and typeof(p.pos) == "Vector3" then
			local icon = type(p.icon) == "number" and math.clamp(math.floor(p.icon), 1, ICON_COUNT) or 1
			local name = type(p.name) == "string" and p.name ~= "" and p.name or "Pin " .. i
			list["pin" .. i] = { kind = "pin", title = name, pos = p.pos, cell = icon }
		end
	end
	for _, f in ipairs(type(data.friends) == "table" and data.friends or {}) do
		if type(f) == "table" and typeof(f.pos) == "Vector3" and type(f.id) == "number" then
			local other = Players:GetPlayerByUserId(f.id)
			local r = other and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			list["f" .. f.id] = { kind = "friend", title = tostring(f.name or "Friend"), pos = r and r.Position or f.pos,
				image = "rbxthumb://type=AvatarHeadShot&id=" .. f.id .. "&w=48&h=48" }
		end
	end
	return list
end

local function place(m, pos, from, camera, vp, centre)
	local d = (pos - from).Magnitude
	local show = d > KINDS[m.kind].near
	m.at.WorldPosition = pos
	m.board.Enabled = show
	local text = fmt(d)
	m.dist.Text = text
	local sp = camera:WorldToViewportPoint(pos + Vector3.new(0, LIFT, 0))
	local inView = sp.Z > 0 and sp.X >= 0 and sp.X <= vp.X and sp.Y >= 0 and sp.Y <= vp.Y
	m.edge.Visible = show and not inView
	if show and not inView then
		local dir = Vector2.new(sp.X, sp.Y) - centre
		if sp.Z < 0 then
			dir = -dir
		end
		if dir.Magnitude < 1 then
			dir = Vector2.new(0, -1)
		end
		dir = dir.Unit
		local hx, hy = centre.X - EDGE, centre.Y - EDGE
		local k = math.min(math.abs(dir.X) > 1e-3 and hx / math.abs(dir.X) or math.huge, math.abs(dir.Y) > 1e-3 and hy / math.abs(dir.Y) or math.huge)
		local at = centre + dir * k
		m.edge.Position = UDim2.fromOffset(at.X, at.Y)
		m.arrow.Position = UDim2.new(0.5, dir.X * 25, 0.5, dir.Y * 25)
		m.arrow.Rotation = math.deg(math.atan2(dir.Y, dir.X)) + 90
		m.edgeText.Position = UDim2.new(0.5, 0, dir.Y > 0.5 and -0.75 or 1, dir.Y > 0.5 and -2 or 2)
		m.edgeText.Text = m.title .. "  " .. text
	end
end

local function holding()
	local character = player.Character
	return character ~= nil and character:GetAttribute("HeldItem") == "compass"
end

local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local hint = label(gui, 15)
hint.AnchorPoint = Vector2.new(0.5, 1)
hint.Position = UDim2.new(0.5, 0, 1, -128)
hint.Size = UDim2.fromOffset(420, 20)
hint.Text = touch and "Tap Pin to mark the spot you look at (max 3)" or "Click to add a pin (max 3) - click a pin to edit it"
hint.TextTransparency = 1
hint.TextStrokeTransparency = 1
local pinButton = Instance.new("TextButton")
pinButton.AnchorPoint = Vector2.new(0.5, 1)
pinButton.Position = UDim2.new(0.5, 0, 1, -154)
pinButton.Size = UDim2.fromOffset(96, 38)
pinButton.BackgroundColor3 = Color3.fromRGB(28, 26, 22)
pinButton.BackgroundTransparency = 0.15
pinButton.FontFace = FONT
pinButton.TextSize = 18
pinButton.TextColor3 = KINDS.pin.color
pinButton.Text = "Pin"
pinButton.Visible = false
pinButton.Parent = gui
Instance.new("UICorner", pinButton).CornerRadius = UDim.new(0, 10)
local pinStroke = Instance.new("UIStroke")
pinStroke.Color = KINDS.pin.color
pinStroke.Thickness = 2
pinStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
pinStroke.Parent = pinButton
local hintOn = false

local UI = {
	Accent = Color3.fromRGB(233, 185, 73),
	Text = Color3.fromRGB(237, 232, 220),
	DarkText = Color3.fromRGB(27, 26, 20),
	Panel = Color3.fromRGB(16, 21, 19),
	Red = Color3.fromRGB(235, 110, 95),
	Font = Font.fromEnum(Enum.Font.PatrickHand),
}
local function ts(size)
	return math.floor(size * 1.354 + 0.5)
end
local function uiNew(className, props, parent)
	local o = Instance.new(className)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function round(o, r)
	uiNew("UICorner", { CornerRadius = UDim.new(0, r) }, o)
	return o
end
local pinGui = uiNew("ScreenGui", { Name = "WaypointPin", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 20 }, playerGui)
local dim = uiNew("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(12, 11, 6), BackgroundTransparency = 1, AutoButtonColor = false, Text = "", Visible = false }, pinGui)
local unlock = uiNew("TextButton", { Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Text = "", Modal = true, Visible = false }, pinGui)
local blur = Lighting:FindFirstChild("WaypointPinBlur") or uiNew("BlurEffect", { Name = "WaypointPinBlur", Size = 0 }, Lighting)
blur.Size = 0
local canvas = uiNew("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(440, 270), BackgroundTransparency = 1, Visible = false }, pinGui)
local canvasScale = uiNew("UIScale", {}, canvas)
local panel = round(uiNew("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.Panel, BackgroundTransparency = 0.32, BorderSizePixel = 0, GroupTransparency = 1 }, canvas), 13)
local popScale = uiNew("UIScale", { Scale = 0.94 }, panel)
local function text(props, size, parent)
	props.BackgroundTransparency = 1
	props.FontFace = UI.Font
	props.TextSize = ts(size)
	props.TextColor3 = props.TextColor3 or UI.Text
	return uiNew("TextLabel", props, parent or panel)
end
local title = text({ Position = UDim2.fromOffset(19, 14), Size = UDim2.fromOffset(250, 34), TextXAlignment = Enum.TextXAlignment.Left, Text = "New pin" }, 24)
local away = text({ Position = UDim2.fromOffset(250, 20), Size = UDim2.fromOffset(171, 26), TextXAlignment = Enum.TextXAlignment.Right, TextTransparency = 0.45, Text = "" }, 14)
local field = round(uiNew("Frame", { Position = UDim2.fromOffset(19, 56), Size = UDim2.fromOffset(402, 42), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.93, BorderSizePixel = 0 }, panel), 9)
local fieldStroke = uiNew("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.82, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, field)
local input = uiNew("TextBox", { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -80, 1, 0), BackgroundTransparency = 1, ClearTextOnFocus = false, ClipsDescendants = true, FontFace = UI.Font, TextSize = ts(19), TextColor3 = UI.Text, PlaceholderText = "Name (optional)", PlaceholderColor3 = Color3.fromRGB(150, 148, 140), TextXAlignment = Enum.TextXAlignment.Left, Text = "" }, field)
local count = text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(60, 42), TextXAlignment = Enum.TextXAlignment.Right, TextTransparency = 0.55, Text = "0/" .. NAME_MAX }, 14, field)
local tiles = {}
for i = 1, ICON_COUNT do
	local tile = round(uiNew("TextButton", { Position = UDim2.fromOffset(21 + (i - 1) * 45, 114), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.93, AutoButtonColor = false, Text = "" }, panel), 10)
	local stroke = uiNew("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.8, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tile)
	local img = uiNew("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(28, 28), BackgroundTransparency = 1, Image = SHEET, ImageRectSize = Vector2.new(128, 128), ImageRectOffset = cellOf(i) }, tile)
	tiles[i] = { tile = tile, stroke = stroke, img = img, scale = uiNew("UIScale", {}, tile) }
end
local note = text({ Position = UDim2.fromOffset(19, 170), Size = UDim2.fromOffset(402, 22), TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 0.5, Text = "" }, 13)
local function button(x, label, fill, fillT, color)
	local b = round(uiNew("TextButton", { Position = UDim2.fromOffset(x, 208), Size = UDim2.fromOffset(122, 42), BackgroundColor3 = fill, BackgroundTransparency = fillT, AutoButtonColor = false, FontFace = UI.Font, TextSize = ts(20), TextColor3 = color, Text = label }, panel), 9)
	local s = uiNew("UIScale", {}, b)
	b.MouseEnter:Connect(function()
		TweenService:Create(s, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = 1.04 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(s, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
	end)
	b.MouseButton1Down:Connect(function()
		TweenService:Create(s, TweenInfo.new(0.06, Enum.EasingStyle.Quad), { Scale = 0.95 }):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(s, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
	return b
end
local removeButton = button(19, "Remove", UI.Red, 0.85, UI.Red)
local cancelButton = button(159, "Cancel", Color3.new(1, 1, 1), 0.91, UI.Text)
local okButton = button(299, "Place pin", UI.Accent, 0, UI.DarkText)

local pin = { open = false, icon = 1 }
local function pick(i, pop)
	pin.icon = i
	for k, t in ipairs(tiles) do
		local on = k == i
		t.tile.BackgroundColor3 = on and UI.Accent or Color3.new(1, 1, 1)
		t.tile.BackgroundTransparency = on and 0.78 or 0.93
		t.stroke.Color = on and UI.Accent or Color3.new(1, 1, 1)
		t.stroke.Transparency = on and 0 or 0.8
		t.stroke.Thickness = on and 2 or 1
		t.img.ImageColor3 = on and UI.Accent or UI.Text
	end
	if pop then
		tiles[i].scale.Scale = 1.18
		TweenService:Create(tiles[i].scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end
for i, t in ipairs(tiles) do
	t.tile.Activated:Connect(function()
		pick(i, true)
	end)
	t.tile.MouseEnter:Connect(function()
		if pin.icon ~= i then
			TweenService:Create(t.scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = 1.08 }):Play()
		end
	end)
	t.tile.MouseLeave:Connect(function()
		TweenService:Create(t.scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
	end)
end
input:GetPropertyChangedSignal("Text"):Connect(function()
	local t = input.Text:gsub("[\r\n]", " ")
	if utf8.len(t) and utf8.len(t) > NAME_MAX then
		t = t:sub(1, utf8.offset(t, NAME_MAX + 1) - 1)
	end
	if t ~= input.Text then
		input.Text = t
		return
	end
	count.Text = (utf8.len(t) or #t) .. "/" .. NAME_MAX
end)
input.Focused:Connect(function()
	TweenService:Create(fieldStroke, TweenInfo.new(0.15), { Color = UI.Accent, Transparency = 0.3 }):Play()
end)
input.FocusLost:Connect(function()
	TweenService:Create(fieldStroke, TweenInfo.new(0.15), { Color = Color3.new(1, 1, 1), Transparency = 0.82 }):Play()
end)

local function updateScale()
	local size = pinGui.AbsoluteSize
	if size.X > 1 and size.Y > 1 then
		canvasScale.Scale = math.min(size.X / 896, size.Y / 414) * 0.7
	end
end
pinGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)
updateScale()

local saved, touchBefore = nil, nil
local function freeze(on)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if on and hum and not saved then
		saved = { h = hum, w = hum.WalkSpeed, jp = hum.JumpPower, jh = hum.JumpHeight }
		hum.WalkSpeed, hum.JumpPower, hum.JumpHeight = 0, 0, 0
	elseif not on and saved then
		if saved.h.Parent then
			saved.h.WalkSpeed, saved.h.JumpPower, saved.h.JumpHeight = saved.w, saved.jp, saved.jh
		end
		saved = nil
	end
	if touch then
		if on and touchBefore == nil then
			touchBefore = GuiService.TouchControlsEnabled
			GuiService.TouchControlsEnabled = false
		elseif not on and touchBefore ~= nil then
			GuiService.TouchControlsEnabled = touchBefore
			touchBefore = nil
		end
	end
end

local tweens = {}
local function play(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Sine, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	table.insert(tweens, tw)
	return tw
end
local function setOpen(open)
	for _, tw in ipairs(tweens) do
		tw:Cancel()
	end
	table.clear(tweens)
	pin.open = open
	unlock.Visible = open
	freeze(open)
	if open then
		updateScale()
		canvas.Visible, dim.Visible = true, true
		canvas.Position = UDim2.new(0.5, 0, 0.5, 18)
		popScale.Scale = 0.94
		play(canvas, 0.3, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Quint)
		play(popScale, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
		play(panel, 0.2, { GroupTransparency = 0 })
		play(dim, 0.2, { BackgroundTransparency = 0.45 })
		play(blur, 0.2, { Size = 8 })
	else
		if input:IsFocused() then
			input:ReleaseFocus()
		end
		local out = play(popScale, 0.16, { Scale = 0.92 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		play(canvas, 0.16, { Position = UDim2.new(0.5, 0, 0.5, 14) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		play(panel, 0.16, { GroupTransparency = 1 }, nil, Enum.EasingDirection.In)
		play(dim, 0.16, { BackgroundTransparency = 1 }, nil, Enum.EasingDirection.In)
		play(blur, 0.16, { Size = 0 }, nil, Enum.EasingDirection.In)
		out.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and not pin.open then
				canvas.Visible, dim.Visible = false, false
			end
		end)
	end
end
local function pinList()
	return type(data.pins) == "table" and data.pins or {}
end
local function openPin(index, pos)
	local list = pinList()
	local p = index and list[index]
	pin.index, pin.pos = index, p and p.pos or pos
	title.Text = p and "Edit pin" or "New pin"
	okButton.Text = p and "Save" or "Place pin"
	removeButton.Visible = p ~= nil
	input.Text = p and type(p.name) == "string" and p.name or ""
	input.PlaceholderText = "Pin " .. (index or math.min(#list + 1, 3)) .. " (optional name)"
	note.Text = ""
	if not p and #list >= 3 then
		local old = list[1]
		note.Text = "You have 3 pins - this replaces " .. (type(old.name) == "string" and old.name ~= "" and old.name or "Pin 1")
	end
	pick(p and math.clamp(math.floor(tonumber(p.icon) or 1), 1, ICON_COUNT) or 1, false)
	setOpen(true)
end
local function confirm()
	if not pin.open then
		return
	end
	if pin.index then
		remote:FireServer("edit", pin.index, input.Text, pin.icon)
	else
		remote:FireServer("pin", pin.pos, input.Text, pin.icon)
	end
	setOpen(false)
end
okButton.Activated:Connect(confirm)
cancelButton.Activated:Connect(function()
	if pin.open then
		setOpen(false)
	end
end)
dim.Activated:Connect(function()
	if pin.open then
		setOpen(false)
	end
end)
removeButton.Activated:Connect(function()
	if pin.open and pin.index then
		remote:FireServer("unpin", pin.index)
		setOpen(false)
	end
end)
input.FocusLost:Connect(function(enter)
	if enter then
		confirm()
	end
end)

local function act(screen)
	local camera = workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if pin.open or not (camera and root and holding()) then
		return
	end
	for i, p in ipairs(pinList()) do
		if type(p) == "table" and typeof(p.pos) == "Vector3" then
			local sp = camera:WorldToViewportPoint(p.pos + Vector3.new(0, LIFT, 0))
			if sp.Z > 0 and (Vector2.new(sp.X, sp.Y) - screen).Magnitude < 34 then
				openPin(i)
				return
			end
		end
	end
	local ray = camera:ViewportPointToRay(screen.X, screen.Y)
	params.FilterDescendantsInstances = { character, camera }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * RANGE, params)
	openPin(nil, hit and hit.Position or root.Position)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or input.UserInputType ~= Enum.UserInputType.MouseButton1 or UserInputService:GetFocusedTextBox() then
		return
	end
	act(UserInputService:GetMouseLocation())
end)
pinButton.Activated:Connect(function()
	local camera = workspace.CurrentCamera
	if camera then
		act(camera.ViewportSize / 2)
	end
end)

remote.OnClientEvent:Connect(function(d)
	if type(d) == "table" then
		data = d
	end
end)

local needles = setmetatable({}, { __mode = "k" })
local compasses = {}
local lastFind = -1
local function needleOf(model)
	local n = model and model:FindFirstChild("Needle")
	local g = model and model:FindFirstChild("Grip")
	if not (n and g and n:IsA("BasePart") and g:IsA("BasePart") and model:FindFirstChild("Case")) then
		return nil
	end
	local e = needles[n]
	if e then
		return e
	end
	local w = n:FindFirstChildOfClass("Weld")
	if not w then
		local wc = n:FindFirstChildOfClass("WeldConstraint")
		if not wc then
			return nil
		end
		w = Instance.new("Weld")
		w.Part0, w.Part1 = g, n
		w.C0 = g.CFrame:ToObjectSpace(n.CFrame)
		wc.Enabled = false
		w.Parent = n
	end
	e = { w = w, base = w.C0, ang = 0, vel = 0 }
	needles[n] = e
	return e
end
local function findCompasses()
	table.clear(compasses)
	for _, other in ipairs(Players:GetPlayers()) do
		local character = other.Character
		local e = character and character:GetAttribute("HeldItem") == "compass" and needleOf(character:FindFirstChild("HeldItem"))
		if e then
			table.insert(compasses, e)
		end
	end
	local camera = workspace.CurrentCamera
	if camera and holding() then
		for _, m in ipairs(camera:GetChildren()) do
			local n = m:IsA("Model") and m:FindFirstChild("Needle", true)
			local e = n and needleOf(n.Parent)
			if e then
				table.insert(compasses, e)
			end
		end
	end
end
local function wrap(a)
	return (a + math.pi) % (2 * math.pi) - math.pi
end
local function turnNeedles(dt)
	for _, e in ipairs(compasses) do
		local g = e.w.Part0
		if g and g.Parent and e.w.Parent then
			local up = e.base.UpVector
			local v = g.CFrame:VectorToObjectSpace(NORTH)
			v -= up * v:Dot(up)
			if v.Magnitude > 0.2 then
				v = v.Unit
				local f = e.base.LookVector
				local target = math.atan2(up:Dot(f:Cross(v)), f:Dot(v))
				e.vel += (wrap(target - e.ang) * 60 - e.vel * 7) * dt
				e.ang = wrap(e.ang + e.vel * dt)
			end
			e.w.C0 = CFrame.new(e.base.Position) * CFrame.fromAxisAngle(up, e.ang) * e.base.Rotation
		end
	end
end

RunService.RenderStepped:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local now = os.clock()
	if now - lastFind > 0.5 then
		lastFind = now
		findCompasses()
	end
	turnNeedles(dt)
	local held = holding()
	if held ~= hintOn then
		hintOn = held
		local t = TweenInfo.new(0.25)
		TweenService:Create(hint, t, { TextTransparency = held and 0 or 1, TextStrokeTransparency = held and 0.35 or 1 }):Play()
		pinButton.Visible = held and touch
	end
	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local from = myRoot and myRoot.Position or camera.CFrame.Position
	if pin.open then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not held or not hum or hum.Health <= 0 or (pin.index and not pinList()[pin.index]) then
			setOpen(false)
		elseif typeof(pin.pos) == "Vector3" then
			away.Text = fmt((pin.pos - from).Magnitude) .. " away"
		end
	end
	local vp = camera.ViewportSize
	local centre = vp / 2
	local want = wanted()
	for key, m in pairs(marks) do
		local w = want[key]
		if not w or w.title ~= m.title or w.image ~= m.image or w.cell ~= m.cell then
			drop(key)
		end
	end
	for key, w in pairs(want) do
		local m = marks[key]
		if not m then
			m = make(w.kind, w.title, w.image, w.letter, w.cell)
			marks[key] = m
		end
		place(m, w.pos, from, camera, vp, centre)
	end
end)
