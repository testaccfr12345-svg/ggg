local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local CONFIG = {
	OpenOnStart = true,
	BodyImages = { Man = "", Woman = "" },
	Parts = {
		{ key = "Skin", colors = nil, swatch = "Skin", man = true, woman = true, names = { "Pale", "Light", "Tan", "Olive", "Brown", "Dark" }, images = { "", "", "", "", "", "" } },
		{ key = "Hair", colors = nil, man = true, woman = true, names = { "Bald", "Buzz", "Messy", "Side part", "Curly", "Long", "Bun", "Ponytail" }, images = { "", "", "", "", "", "", "", "" } },
		{ key = "Beard", colors = nil, man = true, woman = false, names = { "None", "Stubble", "Full", "Goatee", "Mustache", "Chinstrap" }, images = { "", "", "", "", "", "" } },
		{ key = "Eyebrows", colors = nil, man = true, woman = true, names = { "None", "Straight", "Arched", "Thick", "Thin", "Angry" }, images = { "", "", "", "", "", "" } },
		{ key = "Eyes", colors = nil, man = true, woman = true, names = { "Dots", "Round", "Sleepy", "Wide", "Narrow", "Lashes" }, images = { "", "", "", "", "", "" } },
		{ key = "Mouth", colors = nil, man = true, woman = true, names = { "Smile", "Flat", "Smirk", "Grin", "Frown", "Small" }, images = { "", "", "", "", "", "" } },
	},
	Colors = {
		Skin = {
			Color3.fromRGB(243, 211, 181),
			Color3.fromRGB(232, 185, 143),
			Color3.fromRGB(211, 155, 106),
			Color3.fromRGB(176, 122, 76),
			Color3.fromRGB(138, 90, 54),
			Color3.fromRGB(94, 59, 36),
		},
		Hair = {
			Color3.fromRGB(30, 27, 24),
			Color3.fromRGB(62, 42, 30),
			Color3.fromRGB(107, 74, 46),
			Color3.fromRGB(201, 163, 91),
			Color3.fromRGB(162, 83, 46),
			Color3.fromRGB(142, 140, 134),
			Color3.fromRGB(220, 215, 204),
		},
		Eye = {
			Color3.fromRGB(30, 27, 24),
			Color3.fromRGB(74, 50, 34),
			Color3.fromRGB(63, 110, 156),
			Color3.fromRGB(78, 122, 74),
			Color3.fromRGB(122, 127, 134),
		},
	},
	Defaults = {
		Man = { Skin = 2, Hair = 3, Beard = 3, Eyebrows = 2, Eyes = 1, Mouth = 1 },
		Woman = { Skin = 2, Hair = 6, Eyebrows = 3, Eyes = 6, Mouth = 1 },
	},
}

local ICONS = {
	Back = "rbxassetid://111560708284255",
	Next = "rbxassetid://137935344939357",
	Check = "rbxassetid://139970393039228",
	Dice = "rbxassetid://104121956964547",
	Glow = "",
	Hair = "rbxassetid://119040797834906",
	Beard = "rbxassetid://124123134994142",
	Eyebrows = "rbxassetid://76580055290221",
	Eyes = "rbxassetid://126064127180948",
	Mouth = "rbxassetid://99755460236190",
	Skin = "rbxassetid://120281685634463",
}
local CLICK_SOUND = { 117258347937945, 0.7 }

local FONT = Enum.Font.PatrickHand
local C = {
	accent = Color3.fromRGB(233, 185, 73),
	text = Color3.fromRGB(237, 232, 220),
	dark = Color3.fromRGB(27, 26, 20),
	panel = Color3.fromRGB(16, 21, 19),
	white = Color3.new(1, 1, 1),
	black = Color3.new(0, 0, 0),
}
local K = {
	panelT = 0.32,
	tileT = 0.93,
	offT = 0.92,
	lineT = 0.9,
	ghostLineT = 0.86,
	mutedT = 0.3,
	quint = Enum.EasingStyle.Quint,
	quad = Enum.EasingStyle.Quad,
	sine = Enum.EasingStyle.Sine,
	out = Enum.EasingDirection.Out,
	inn = Enum.EasingDirection.In,
	openT = 0.25,
	closeT = 0.18,
	screenIn = 0.3,
	screenOut = 0.16,
	select = 0.18,
	lift = 0.22,
	contentOut = 0.1,
	contentIn = 0.22,
	resize = 0.22,
	grow = 0.985,
}

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
for _, name in ipairs({ "HorizonAvatar", "HorizonAvatarBack" }) do
	local old = playerGui:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end

local B, ACTIVE = {}, {}
local FADE = {
	Frame = { "BackgroundTransparency" },
	TextLabel = { "BackgroundTransparency", "TextTransparency" },
	TextButton = { "BackgroundTransparency", "TextTransparency" },
	ImageLabel = { "BackgroundTransparency", "ImageTransparency" },
	ImageButton = { "BackgroundTransparency", "ImageTransparency" },
	ViewportFrame = { "BackgroundTransparency", "ImageTransparency" },
	UIStroke = { "Transparency" },
}
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	local p = FADE[class]
	if p then
		local t = {}
		for _, key in ipairs(p) do
			t[key] = o[key]
		end
		B[o] = t
	end
	o.Parent = parent
	return o
end
local function px(n)
	return math.floor(n * 1.354 + 0.5)
end
local function L(x, y)
	return UDim2.new(0, x, 0, y)
end
local function R(x, y)
	return UDim2.new(1, x - 1280, 0, y)
end
local function M(x, y)
	return UDim2.new(0.5, x - 640, 0, y)
end
local function round(o, r)
	new("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end
local function stroke(o, color, t, thick)
	return new("UIStroke", { Color = color, Transparency = t, Thickness = thick, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
local function label(parent, str, size, pos, w, props)
	local h = px(size)
	local t = {
		Text = str,
		TextSize = h,
		Font = FONT,
		TextColor3 = C.text,
		BackgroundTransparency = 1,
		Position = pos + UDim2.fromOffset(0, -h / 2),
		Size = UDim2.fromOffset(w, h),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
	}
	if props then
		for k, v in pairs(props) do
			t[k] = v
		end
	end
	return new("TextLabel", t, parent)
end
local function selectFill(parent, r, peak, z)
	local f = new("Frame", { Name = "SelectFill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.text, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = z or 0 }, parent)
	round(f, r)
	new("UIGradient", { Rotation = -90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, peak), NumberSequenceKeypoint.new(0.75, 1), NumberSequenceKeypoint.new(1, 1) }) }, f)
	return f
end
local function tween(o, t, goal, style, dir, done)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or K.quint, dir or K.out), goal)
	if done then
		tw.Completed:Connect(done)
	end
	tw:Play()
	return tw
end
local function setBase(o, prop, value, t, style)
	if B[o] and B[o][prop] ~= nil then
		B[o][prop] = value
	end
	if t and t > 0 then
		tween(o, t, { [prop] = value }, style or K.quad, K.out)
	else
		o[prop] = value
	end
end
local function fade(root, a, t, style, dir, done)
	local list = root:GetDescendants()
	table.insert(list, root)
	local first = nil
	for _, o in ipairs(list) do
		local b = B[o]
		if b then
			local goal = {}
			for prop, v in pairs(b) do
				goal[prop] = 1 - (1 - v) * a
			end
			if ACTIVE[o] then
				ACTIVE[o]:Cancel()
			end
			if t <= 0 then
				for prop, v in pairs(goal) do
					o[prop] = v
				end
				ACTIVE[o] = nil
			else
				local tw = TweenService:Create(o, TweenInfo.new(t, style or K.quad, dir or K.out), goal)
				ACTIVE[o] = tw
				if not first then
					first = tw
				end
			end
		end
	end
	if first then
		if done then
			first.Completed:Connect(function(state)
				if state == Enum.PlaybackState.Completed then
					done()
				end
			end)
		end
		for _, o in ipairs(list) do
			if ACTIVE[o] then
				ACTIVE[o]:Play()
			end
		end
	elseif done then
		done()
	end
end

local api = Instance.new("Folder")
api.Name = "HorizonAvatar"
local ev = {}
for _, n in ipairs({ "Open", "Close", "Changed", "Finished" }) do
	local e = Instance.new("BindableEvent")
	e.Name = n
	e.Parent = api
	ev[n] = e
end

local back = new("ScreenGui", { Name = "HorizonAvatarBack", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
pcall(function()
	back.ScreenInsets = Enum.ScreenInsets.None
end)
local blackFrame = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.black, BackgroundTransparency = 0, BorderSizePixel = 0 }, back)
back.Parent = playerGui

local gui = new("ScreenGui", { Name = "HorizonAvatar", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 61, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
end)
pcall(function()
	gui.ClipToDeviceSafeArea = false
end)
gui.Parent = playerGui
api.Parent = gui

local clickSound = Instance.new("Sound")
clickSound.SoundId = "rbxassetid://" .. CLICK_SOUND[1]
clickSound.Volume = CLICK_SOUND[2]
clickSound.Parent = gui

local canvas = new("Frame", { Name = "Canvas", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1280, 720), BackgroundTransparency = 1 }, gui)
local canvasScale = new("UIScale", {}, canvas)
local openScale = new("Frame", { Name = "Root", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, canvas)
local rootScale = new("UIScale", {}, openScale)

local function layout()
	local vp = gui.AbsoluteSize
	if vp.X < 10 or vp.Y < 10 then
		local cam = workspace.CurrentCamera
		vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	end
	local s = math.max(math.min(vp.Y / 720, vp.X / 1280), 0.2)
	canvasScale.Scale = s
	canvas.Size = UDim2.fromOffset(math.floor(vp.X / s + 0.5), 720)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

local st = { open = false, busy = false, step = 1, body = nil, tab = "Hair", sel = {} }
local ui = { cards = {}, tabs = {} }

local function click(btn, fn, quiet)
	btn.Activated:Connect(function()
		if st.busy then
			return
		end
		if quiet and quiet() then
			return
		end
		clickSound:Play()
		fn()
	end)
end
local function snapshot()
	local d = { Body = st.body }
	for k, v in pairs(st.sel) do
		d[k] = v
	end
	return d
end
local function changed()
	ev.Changed:Fire(snapshot())
end
local function partFor(key)
	for _, p in ipairs(CONFIG.Parts) do
		if p.key == key then
			return p
		end
	end
	return nil
end
local function partsForBody()
	local list = {}
	for _, p in ipairs(CONFIG.Parts) do
		if (st.body == "Man" and p.man) or (st.body == "Woman" and p.woman) then
			table.insert(list, p)
		end
	end
	return list
end

local function button(parent, pos, w, kind, str, icon, iconFirst)
	local b = new("TextButton", {
		Name = str,
		Text = "",
		AutoButtonColor = false,
		Position = pos,
		Size = UDim2.fromOffset(w, 56),
		BackgroundColor3 = kind == "yellow" and C.accent or C.panel,
		BackgroundTransparency = kind == "yellow" and 0 or K.panelT,
		BorderSizePixel = 0,
	}, parent)
	round(b, 12)
	local s = stroke(b, kind == "yellow" and C.accent or C.text, kind == "yellow" and 1 or K.ghostLineT, 1)
	local row = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, b)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	local fg = kind == "yellow" and C.dark or C.text
	local t = new("TextLabel", { Text = str, TextSize = px(24), Font = FONT, TextColor3 = fg, BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 56), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2 }, row)
	local i = nil
	if icon then
		i = new("ImageLabel", { Image = icon, ImageColor3 = fg, BackgroundTransparency = 1, Size = UDim2.fromOffset(22, 22), LayoutOrder = iconFirst and 1 or 3 }, row)
	end
	return b, t, i, s
end

local function screen(name)
	local f = new("Frame", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, openScale)
	local s = new("UIScale", {}, f)
	return f, s
end

do
	local s1, s1Scale = screen("SelectBody")
	ui.s1, ui.s1Scale = s1, s1Scale
	label(s1, "Select your character", 46, L(48, 53), 800)
	local names = { "Man", "Woman" }
	for i, body in ipairs(names) do
		local x = i == 1 and 288 or 658
		local card = new("TextButton", {
			Name = body,
			Text = "",
			AutoButtonColor = false,
			Position = M(x + 2, 145),
			Size = UDim2.fromOffset(330, 460),
			BackgroundColor3 = C.panel,
			BackgroundTransparency = K.panelT,
			BorderSizePixel = 0,
		}, s1)
		round(card, 16)
		local cs = stroke(card, C.text, K.lineT, 2)
		local cf = selectFill(card, 16, 0.79)
		new("ImageLabel", { Name = "Avatar", Image = CONFIG.BodyImages[body], BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 28), Size = UDim2.fromOffset(230, 330), ScaleType = Enum.ScaleType.Fit }, card)
		label(card, body == "Man" and "Male" or "Female", 34, UDim2.new(0, 0, 0, 420), 330, { TextXAlignment = Enum.TextXAlignment.Center })
		ui.cards[body] = { card = card, stroke = cs, fill = cf, x = x + 2 }
	end
	local nb, nt, ni = button(s1, R(1022, 616), 210, "yellow", "Next", ICONS.Next, false)
	nb.Size = UDim2.fromOffset(210, 64)
	nt.TextSize = px(30)
	nt.Size = UDim2.fromOffset(0, 64)
	ni.Size = UDim2.fromOffset(22, 22)
	nb:FindFirstChildWhichIsA("Frame"):FindFirstChildWhichIsA("UIListLayout").Padding = UDim.new(0, 8)
	ui.next, ui.nextText, ui.nextIcon = nb, nt, ni
end

do
	local s2, s2Scale = screen("Customize")
	ui.s2, ui.s2Scale = s2, s2Scale
	label(s2, "Customize", 46, L(48, 53), 800)
	label(s2, "Make your survivor yours", 20, L(48, 96), 800, { TextColor3 = C.text, TextTransparency = K.mutedT })
	local lp = new("Frame", { Name = "Tabs", Position = L(48, 128), Size = UDim2.fromOffset(250, 360), BackgroundColor3 = C.panel, BackgroundTransparency = K.panelT }, s2)
	round(lp, 14)
	ui.left = lp
	new("ImageLabel", { Name = "Glow", Image = ICONS.Glow, ImageColor3 = C.accent, ImageTransparency = 0.72, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = M(565, 600), Size = UDim2.fromOffset(270, 30) }, s2)
	local vp = new("ViewportFrame", { Name = "Preview", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = M(565, 170), Size = UDim2.fromOffset(280, 430), Ambient = Color3.fromRGB(200, 200, 200), LightColor = Color3.new(1, 1, 1) }, s2)
	ui.preview = vp
	local pv = Instance.new("ObjectValue")
	pv.Name = "Preview"
	pv.Value = vp
	pv.Parent = api
	local rp = new("Frame", { Name = "Options", Position = R(832, 128), Size = UDim2.fromOffset(400, 352), BackgroundColor3 = C.panel, BackgroundTransparency = K.panelT, ClipsDescendants = true }, s2)
	round(rp, 14)
	ui.right = rp
	local function big(b, t, i, size)
		b.Size = UDim2.fromOffset(b.Size.X.Offset, 64)
		t.TextSize = px(size)
		t.Size = UDim2.fromOffset(0, 64)
		if i then
			i.Size = UDim2.fromOffset(22, 22)
		end
		b:FindFirstChildWhichIsA("Frame"):FindFirstChildWhichIsA("UIListLayout").Padding = UDim.new(0, 8)
	end
	local bb, bt, bi = button(s2, L(48, 616), 160, "ghost", "Back", ICONS.Back, true)
	big(bb, bt, bi, 28)
	ui.back = bb
	local rb, rt, ri = button(s2, R(790, 616), 220, "ghost", "Randomize", ICONS.Dice, true)
	big(rb, rt, ri, 28)
	ui.random = rb
	local db, dt = button(s2, R(1022, 616), 210, "yellow", "Done", nil, false)
	big(db, dt, nil, 30)
	ui.done = db
end

local function setNext(on, t)
	setBase(ui.next, "BackgroundColor3", on and C.accent or C.white, t)
	setBase(ui.next, "BackgroundTransparency", on and 0 or K.offT, t)
	setBase(ui.nextText, "TextColor3", on and C.dark or C.text, t)
	setBase(ui.nextText, "TextTransparency", on and 0 or 0.5, t)
	setBase(ui.nextIcon, "ImageColor3", on and C.dark or C.text, t)
	setBase(ui.nextIcon, "ImageTransparency", on and 0 or 0.5, t)
end
local function setCards(t)
	for body, c in pairs(ui.cards) do
		local on = st.body == body
		setBase(c.fill, "BackgroundTransparency", on and 0 or 1, t)
		local goal = M(c.x, on and 139 or 145)
		if t and t > 0 then
			tween(c.card, K.lift, { Position = goal }, K.quint, K.out)
		else
			c.card.Position = goal
		end
	end
	setNext(st.body ~= nil, t)
end

local buildOptions
local function styleTab(tb, on, t)
	setBase(tb.btn, "BackgroundColor3", on and C.accent or C.white, t)
	setBase(tb.btn, "BackgroundTransparency", on and 0 or K.tileT, t)
	setBase(tb.text, "TextColor3", on and C.dark or C.text, t)
	setBase(tb.icon, "ImageColor3", on and C.dark or C.text, t)
end
local function buildTabs()
	for _, c in ipairs(ui.left:GetChildren()) do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	ui.tabs = {}
	local list = partsForBody()
	ui.left.Size = UDim2.fromOffset(250, 30 + 66 * #list)
	for i, p in ipairs(list) do
		local b = new("TextButton", { Name = p.key, Text = "", AutoButtonColor = false, Position = L(20, 20 + (i - 1) * 66), Size = UDim2.fromOffset(210, 56), BackgroundColor3 = C.white, BackgroundTransparency = K.tileT, BorderSizePixel = 0 }, ui.left)
		round(b, 12)
		local ic = new("ImageLabel", { Image = ICONS[p.key] or "", ImageColor3 = C.text, BackgroundTransparency = 1, Position = UDim2.fromOffset(17, 15), Size = UDim2.fromOffset(26, 26) }, b)
		local tx = label(b, p.key, 24, UDim2.fromOffset(56, 28), 145)
		local tb = { btn = b, text = tx, icon = ic }
		ui.tabs[p.key] = tb
		styleTab(tb, st.tab == p.key)
		click(b, function()
			local prev = ui.tabs[st.tab]
			st.tab = p.key
			if prev then
				styleTab(prev, false, K.select)
			end
			styleTab(tb, true, K.select)
			buildOptions(true)
		end, function()
			return st.tab == p.key
		end)
	end
end

local function styleTile(tile, on, t)
	setBase(tile.fill, "BackgroundTransparency", on and 0 or 1, t)
end
local function styleSwatch(sw, on, t)
	setBase(sw.ring, "Transparency", on and 0 or 1, t)
end
local function fillOptions(holder, p)
	local key = p.key
	local title = label(holder, key, 34, UDim2.fromOffset(22, 38), 200)
	title.Name = "Title"
	local nameLabel = label(holder, p.names[st.sel[key]] or "", 21, UDim2.fromOffset(178, 43), 200, { TextXAlignment = Enum.TextXAlignment.Right, TextTransparency = K.mutedT })
	nameLabel.Name = "Choice"
	local tiles = {}
	for i = 1, #p.names do
		local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
		local b = new("TextButton", { Name = "Option" .. i, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(22 + col * 92, 72 + row * 92), Size = UDim2.fromOffset(78, 78), BackgroundColor3 = C.white, BackgroundTransparency = K.tileT, BorderSizePixel = 0 }, holder)
		round(b, 10)
		local s = selectFill(b, 10, 0.79)
		if p.swatch then
			local chip = new("Frame", { Name = "Swatch", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.58, 0.58), BackgroundColor3 = CONFIG.Colors[p.swatch][i], BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 2 }, b)
			round(chip, 12)
			stroke(chip, C.white, 0.88, 1)
		else
			new("ImageLabel", { Name = "Image", Image = p.images[i] or "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.84, 0.84), ScaleType = Enum.ScaleType.Fit, ZIndex = 2 }, b)
		end
		local tile = { btn = b, fill = s }
		tiles[i] = tile
		styleTile(tile, st.sel[key] == i)
		click(b, function()
			local old = tiles[st.sel[key]]
			st.sel[key] = i
			if old then
				styleTile(old, false, K.select)
			end
			styleTile(tile, true, K.select)
			nameLabel.Text = p.names[i]
			changed()
		end, function()
			return st.sel[key] == i
		end)
	end
	local rows = math.ceil(#p.names / 4)
	local gridBottom = 72 + rows * 92 - 14
	if not p.colors then
		return gridBottom + 20
	end
	label(holder, "Color", 24, UDim2.fromOffset(22, gridBottom + 18 + 15), 200)
	local cy = gridBottom + 18 + 30 + 10
	local swatches = {}
	local ck = key .. "Color"
	for i, color in ipairs(CONFIG.Colors[p.colors]) do
		local sw = new("TextButton", { Name = "Color" .. i, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(22 + (i - 1) * 52, cy), Size = UDim2.fromOffset(42, 42), BackgroundColor3 = color, BackgroundTransparency = 0, BorderSizePixel = 0 }, holder)
		round(sw, 21)
		stroke(sw, C.white, 0.88, 1)
		local ringFrame = new("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(48, 48), BackgroundTransparency = 1 }, sw)
		round(ringFrame, 24)
		local ring = stroke(ringFrame, C.text, 1, 2)
		local s = { ring = ring }
		swatches[i] = s
		styleSwatch(s, st.sel[ck] == i)
		click(sw, function()
			local old = swatches[st.sel[ck]]
			st.sel[ck] = i
			if old then
				styleSwatch(old, false, K.select)
			end
			styleSwatch(s, true, K.select)
			changed()
		end, function()
			return st.sel[ck] == i
		end)
	end
	return cy + 42 + 22
end

buildOptions = function(animate)
	local p = partFor(st.tab)
	local old = ui.content
	local holder = new("Frame", { Name = "Content", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, ui.right)
	ui.content = holder
	local h = fillOptions(holder, p)
	if not animate then
		if old then
			old:Destroy()
		end
		ui.right.Size = UDim2.fromOffset(400, h)
		return
	end
	fade(holder, 0, 0)
	if old then
		fade(old, 0, K.contentOut, K.quad, K.inn, function()
			old:Destroy()
		end)
	end
	tween(ui.right, K.resize, { Size = UDim2.fromOffset(400, h) }, K.quint, K.out)
	fade(holder, 1, K.contentIn, K.quad, K.out)
end

local function showScreen(f, s, done)
	f.Visible = true
	fade(f, 0, 0)
	s.Scale = K.grow
	tween(s, K.screenIn, { Scale = 1 }, K.quint, K.out)
	fade(f, 1, K.screenIn, K.quad, K.out, done)
end
local function hideScreen(f, s, done)
	tween(s, K.screenOut, { Scale = K.grow }, K.quad, K.inn)
	fade(f, 0, K.screenOut, K.quad, K.inn, function()
		f.Visible = false
		if done then
			done()
		end
	end)
end
local function goStep(n)
	if st.busy or st.step == n then
		return
	end
	st.busy = true
	local fromF, fromS = st.step == 1 and ui.s1 or ui.s2, st.step == 1 and ui.s1Scale or ui.s2Scale
	local toF, toS = n == 1 and ui.s1 or ui.s2, n == 1 and ui.s1Scale or ui.s2Scale
	hideScreen(fromF, fromS, function()
		st.step = n
		if n == 2 then
			buildTabs()
			buildOptions(false)
		end
		showScreen(toF, toS, function()
			st.busy = false
		end)
	end)
end

local function resetSelection()
	st.sel = {}
	local d = CONFIG.Defaults[st.body]
	for k, v in pairs(d) do
		st.sel[k] = v
	end
	st.tab = "Hair"
end

for body, c in pairs(ui.cards) do
	click(c.card, function()
		st.body = body
		setCards(K.select)
	end, function()
		return st.body == body
	end)
end
click(ui.next, function()
	resetSelection()
	changed()
	goStep(2)
end, function()
	return st.body == nil
end)
click(ui.back, function()
	goStep(1)
end)
click(ui.random, function()
	local list = partsForBody()
	local hc = math.random(1, #CONFIG.Colors.Hair)
	for _, p in ipairs(list) do
		st.sel[p.key] = math.random(1, #p.names)
		if p.colors == "Hair" then
			st.sel[p.key .. "Color"] = hc
		elseif p.colors then
			st.sel[p.key .. "Color"] = math.random(1, #CONFIG.Colors[p.colors])
		end
	end
	buildOptions(true)
	changed()
end)

local function close()
	if not st.open then
		return
	end
	st.open = false
	st.busy = true
	tween(rootScale, K.closeT, { Scale = 0.96 }, K.quad, K.inn)
	fade(blackFrame, 0, K.closeT, K.quad, K.inn)
	fade(openScale, 0, K.closeT, K.quad, K.inn, function()
		gui.Enabled = false
		back.Enabled = false
		ui.s1.Visible = false
		ui.s2.Visible = false
		st.busy = false
	end)
end
local function finish()
	if not st.open then
		return
	end
	st.open = false
	st.busy = true
	tween(rootScale, 0.3, { Scale = 0.96 }, K.quad, K.inn)
	fade(openScale, 0, 0.3, K.quad, K.inn, function()
		gui.Enabled = false
		ui.s1.Visible = false
		ui.s2.Visible = false
		task.delay(1.5, function()
			fade(blackFrame, 0, 1, K.sine, Enum.EasingDirection.InOut, function()
				back.Enabled = false
				st.busy = false
			end)
		end)
	end)
end
click(ui.done, function()
	ev.Finished:Fire(snapshot())
	finish()
end)

local function open()
	if st.open then
		return
	end
	st.open = true
	st.busy = true
	st.step = 1
	st.body = nil
	st.sel = {}
	setCards(0)
	ui.s2.Visible = false
	ui.s1.Visible = true
	fade(openScale, 0, 0)
	fade(blackFrame, 0, 0)
	back.Enabled = true
	gui.Enabled = true
	layout()
	rootScale.Scale = K.grow
	tween(rootScale, K.openT, { Scale = 1 }, K.quint, K.out)
	fade(blackFrame, 1, K.openT, K.quad, K.out)
	fade(ui.s1, 1, K.openT, K.quad, K.out, function()
		st.busy = false
	end)
end

ev.Open.Event:Connect(open)
ev.Close.Event:Connect(close)
if CONFIG.OpenOnStart then
	open()
end
