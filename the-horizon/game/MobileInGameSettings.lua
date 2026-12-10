local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local function onTouchDevice()
	local ok, preferred = pcall(function()
		return UserInputService.PreferredInput
	end)
	if ok and preferred then
		return preferred == Enum.PreferredInput.Touch
	end
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end
if onTouchDevice() ~= true then
	return
end
local HorizonSettings = require(ReplicatedStorage:WaitForChild("HorizonSettings"))

local ICONS = {
	gear = "rbxassetid://93120520305809",
	display = "rbxassetid://87416244203700",
	hud = "rbxassetid://93361219046437",
	controls = "rbxassetid://130638751737176",
	reset = "rbxassetid://71974012930914",
	save = "rbxassetid://111286788745824",
	lobby = "rbxassetid://84917143654767",
	back = "rbxassetid://111560708284255",
	chevron = "rbxassetid://137935344939357",
	editorTab = "",
	editorChevron = "",
	move = "rbxassetid://112814575203769",
}
local HUD_DASH = {
	HudDashRing = "rbxassetid://101659275169543",
	HudDashCorner = "rbxassetid://93808409683378",
	HudDashTile = "rbxassetid://139154466229189",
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
	dim = Color3.fromRGB(12, 11, 6),
	topbar = Color3.fromRGB(17, 18, 22),
}
local PANEL_T = 0.32
local QUAD, QUINT = Enum.EasingStyle.Quad, Enum.EasingStyle.Quint
local OUT, IN = Enum.EasingDirection.Out, Enum.EasingDirection.In
local LEFT, RIGHT, MID = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
local ANIM = {
	pageIn = 0.4,
	pageRise = 28,
	pageLate = 0.06,
	pageOut = 0.16,
	pageLift = 14,
	dimIn = 0.18,
	dimOut = 0.14,
	tabOut = 0.12,
	tabLift = 8,
	tabIn = 0.3,
	tabRise = 12,
	popIn = 0.32,
	popRise = 20,
	popOut = 0.12,
	blurIn = 0.2,
	blur = 12,
	select = 0.12,
	navSwitch = 0.2,
}
local PANEL_Y = 86
local PANEL_H = 530
local ROW_FIRST, ROW_H = 68.85, 69.85
local ROWS_TOP = 48

local DEFAULTS = {
	fov = 80,
	perf = false,
	names = true,
	bubbles = true,
	hit = true,
	dmg = true,
	feed = true,
	keys = true,
	fps = false,
	hidehud = false,
	sens = 45,
	camsens = 5,
	sprint = "Toggle",
	crouch = "Toggle",
}
local EDIT_BUTTONS = { "Jump", "Sprint", "Crouch", "Clock", "Hotbar", "Bag", "Health", "RaftLeft", "RaftRight", "RaftHop", "RaftSpeed" }
local EDIT_PAGES = { "Buttons", "Raft" }
local EDIT_ITEMS = {
	Jump = { label = "Jump", page = "Buttons", gui = "HorizonMobileButtons", path = { "Jump" }, round = true },
	Sprint = { label = "Sprint", page = "Buttons", gui = "HorizonMobileButtons", path = { "Sprint" }, round = true },
	Crouch = { label = "Crouch", page = "Buttons", gui = "HorizonMobileButtons", path = { "Crouch" }, round = true },
	Clock = { label = "Clock", page = "Buttons", gui = "HorizonClockHUD", path = { "Stage", "Clock" }, ink = 0.55, pad = { 6, 5 } },
	Hotbar = { label = "Hotbar", page = "Buttons", gui = "HorizonInventoryUI", path = { "HotbarGroup", "Hotbar" }, pad = { 4, 4 }, face = "Bag" },
	Bag = { label = "Bag", page = "Buttons", gui = "HorizonInventoryUI", path = { "HotbarGroup", "OpenInventory" }, pad = { 4, 4 }, face = "Hotbar" },
	Health = { label = "Health", page = "Buttons", gui = "HorizonSurvivalHUD", path = { "SurvivalStats" }, ink = 1, leaf = "Marks", pad = { 6, 5 } },
	RaftLeft = { label = "Left", page = "Raft", gui = "HorizonRaftButtons", path = { "Left" }, round = true },
	RaftRight = { label = "Right", page = "Raft", gui = "HorizonRaftButtons", path = { "Right" }, round = true },
	RaftHop = { label = "Hop off", page = "Raft", gui = "HorizonRaftButtons", path = { "HopOff" }, round = true },
	RaftSpeed = { label = "Speed", page = "Raft", gui = "HorizonRaftUI", path = { "Speed" }, pad = { 6, 6 } },
}
local SIZE_MIN, SIZE_MAX, SIZE_STEP = 50, 150, 2
local NUDGE = 4

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
for _, name in ipairs({ "HorizonSettings", "HorizonSettingsGear", "HorizonSettingsPopup", "HorizonButtonEditor" }) do
	local old = playerGui:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end
do
local oldBlur = Lighting:FindFirstChild("HorizonSettingsBlur")
if oldBlur then
	oldBlur:Destroy()
end
end

local FADE_PROPS = {
	Frame = { "BackgroundTransparency" },
	TextLabel = { "BackgroundTransparency", "TextTransparency" },
	TextButton = { "BackgroundTransparency", "TextTransparency" },
	ImageLabel = { "BackgroundTransparency", "ImageTransparency" },
	ImageButton = { "BackgroundTransparency", "ImageTransparency" },
	UIStroke = { "Transparency" },
}
local base, memberOf, lookTweens, hoverState = {}, {}, {}, {}
local building = nil
local function effective(g)
	local v = 1
	while g do
		v = v * g.v
		g = g.parent
	end
	return v
end
local function applyOne(inst, e)
	local b = base[inst]
	if not b then
		return
	end
	e = e or effective(memberOf[inst])
	for prop, value in pairs(b) do
		inst[prop] = 1 - (1 - value) * e
	end
end
local function applyGroup(g)
	local e = effective(g)
	for inst in pairs(g.items) do
		applyOne(inst, e)
	end
	for _, child in pairs(g.children) do
		if child.v > 0 then
			applyGroup(child)
		end
	end
end
local function newGroup(parent)
	local g = { v = 0, parent = parent, items = {}, children = {}, root = nil, tween = nil }
	g.value = Instance.new("NumberValue")
	g.value.Changed:Connect(function(x)
		g.v = x
		applyGroup(g)
	end)
	if parent then
		table.insert(parent.children, g)
	end
	return g
end
local function fade(g, to, time, style, dir)
	if g.tween then
		g.tween:Cancel()
		g.tween = nil
	end
	if to > 0 then
		g.root.Visible = true
	end
	local tw = TweenService:Create(g.value, TweenInfo.new(time, style or QUAD, dir or OUT), { Value = to })
	g.tween = tw
	tw.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed and g.tween == tw then
			g.tween = nil
			if to <= 0 then
				g.root.Visible = false
			end
		end
	end)
	tw:Play()
	return tw
end
local function showNow(g, on)
	if g.tween then
		g.tween:Cancel()
		g.tween = nil
	end
	g.value.Value = on and 1 or 0
	g.v = g.value.Value
	applyGroup(g)
	g.root.Visible = on
end
local function new(className, props)
	local inst = Instance.new(className)
	if inst:IsA("GuiObject") then
		inst.BorderSizePixel = 0
	end
	local parent = props.Parent
	props.Parent = nil
	for k, v in pairs(props) do
		inst[k] = v
	end
	inst.Parent = parent
	local fp = FADE_PROPS[className]
	if fp and building then
		local b = {}
		for _, p in ipairs(fp) do
			b[p] = inst[p]
		end
		base[inst] = b
		memberOf[inst] = building
		building.items[inst] = true
		applyOne(inst)
	end
	return inst
end
local function forget(inst)
	local g = memberOf[inst]
	if g then
		g.items[inst] = nil
	end
	base[inst] = nil
	memberOf[inst] = nil
	lookTweens[inst] = nil
	hoverState[inst] = nil
end
local function destroy(inst)
	for _, d in ipairs(inst:GetDescendants()) do
		forget(d)
	end
	forget(inst)
	inst:Destroy()
end
local function setLook(inst, props, time)
	time = time or 0
	local b = base[inst]
	local direct = {}
	local anyDirect = false
	for prop, value in pairs(props) do
		if b and b[prop] ~= nil then
			lookTweens[inst] = lookTweens[inst] or {}
			local running = lookTweens[inst][prop]
			if running then
				running.tw:Cancel()
				running.nv:Destroy()
				lookTweens[inst][prop] = nil
			end
			if time <= 0 then
				b[prop] = value
				applyOne(inst)
			else
				local nv = Instance.new("NumberValue")
				nv.Value = b[prop]
				nv.Changed:Connect(function(x)
					b[prop] = x
					applyOne(inst)
				end)
				local tw = TweenService:Create(nv, TweenInfo.new(time, QUAD, OUT), { Value = value })
				local entry = { tw = tw, nv = nv }
				lookTweens[inst][prop] = entry
				tw.Completed:Connect(function(state)
					if state == Enum.PlaybackState.Completed and lookTweens[inst] and lookTweens[inst][prop] == entry then
						lookTweens[inst][prop] = nil
						nv:Destroy()
					end
				end)
				tw:Play()
			end
		else
			direct[prop] = value
			anyDirect = true
		end
	end
	if anyDirect then
		if time <= 0 then
			for prop, value in pairs(direct) do
				inst[prop] = value
			end
		else
			TweenService:Create(inst, TweenInfo.new(time, QUAD, OUT), direct):Play()
		end
	end
end
local function round(inst, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = typeof(r) == "UDim" and r or UDim.new(0, r or 12)
	c.Parent = inst
	return c
end
local function frame(parent, props)
	props.Parent = parent
	if props.BackgroundTransparency == nil then
		props.BackgroundTransparency = 1
	end
	return new("Frame", props)
end
local function text(parent, str, size, props)
	props = props or {}
	props.Parent = parent
	props.Text = str
	props.TextSize = size
	props.Font = FONT
	props.TextColor3 = props.TextColor3 or C.text
	if props.BackgroundTransparency == nil then
		props.BackgroundTransparency = 1
	end
	props.Size = props.Size or UDim2.new(1, 0, 0, size + 4)
	props.TextXAlignment = props.TextXAlignment or LEFT
	return new("TextLabel", props)
end
local function addStroke(inst, color, transparency, thickness, inner)
	local s = new("UIStroke", {
		Parent = inst,
		Color = color,
		Transparency = transparency,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
	if inner then
		pcall(function()
			s.BorderStrokePosition = Enum.BorderStrokePosition.Inner
		end)
	end
	return s
end
local function icon(parent, name, size, color, props)
	props = props or {}
	props.Parent = parent
	props.Size = props.Size or UDim2.fromOffset(size, size)
	props.BackgroundTransparency = 1
	props.Image = ICONS[name] or ""
	props.ImageColor3 = color
	props.ScaleType = Enum.ScaleType.Fit
	return new("ImageLabel", props)
end
local function circle(parent, size, color, transparency, props)
	props = props or {}
	props.Size = UDim2.fromOffset(size, size)
	props.BackgroundColor3 = color
	props.BackgroundTransparency = transparency
	local f = frame(parent, props)
	round(f, UDim.new(0.5, 0))
	return f
end
local function hookHover(btn, stroke)
	local st = { hover = false, color = stroke.Color, t = (base[stroke] and base[stroke].Transparency) or stroke.Transparency }
	hoverState[btn] = st
	btn.MouseEnter:Connect(function()
		if UserInputService:GetLastInputType() ~= Enum.UserInputType.MouseMovement then
			return
		end
		st.hover = true
		if st.color == C.accent and st.t < 0.4 then
			return
		end
		setLook(stroke, { Color = C.accent, Transparency = 0.4 }, ANIM.select)
	end)
	btn.MouseLeave:Connect(function()
		if not st.hover then
			return
		end
		st.hover = false
		setLook(stroke, { Color = st.color, Transparency = st.t }, ANIM.select)
	end)
end
local function setBorder(btn, stroke, color, transparency, time)
	local st = hoverState[btn]
	if st then
		st.color = color
		st.t = transparency
		if st.hover and not (color == C.accent and transparency < 0.4) then
			return
		end
	end
	setLook(stroke, { Color = color, Transparency = transparency }, time)
end
local function button(parent, o)
	local b = new("TextButton", {
		Parent = parent,
		Text = "",
		AutoButtonColor = false,
		Size = o.size,
		Position = o.pos or UDim2.new(),
		AnchorPoint = o.anchor or Vector2.zero,
		BackgroundColor3 = o.bg or C.white,
		BackgroundTransparency = o.bgT or 1,
		LayoutOrder = o.order or 0,
		Name = o.name or "Button",
		ZIndex = o.z or 1,
	})
	round(b, o.r or 12)
	local s = addStroke(b, o.stroke or C.text, o.strokeT or 1, o.thick or 1)
	hookHover(b, s)
	return b, s
end
local function textWidth(str, size)
	return TextService:GetTextSize(str, size, FONT, Vector2.new(4000, 4000)).X
end

local clickSound = Instance.new("Sound")
clickSound.SoundId = "rbxassetid://" .. CLICK_SOUND[1]
clickSound.Volume = CLICK_SOUND[2]
local busy = false
local function onClick(btn, fn, when)
	btn.Activated:Connect(function()
		if busy or (when and not when()) then
			return
		end
		clickSound:Play()
		fn()
	end)
end

local function makeGui(name, order, ignoreInset)
	local g = Instance.new("ScreenGui")
	g.Name = name
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = ignoreInset
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.DisplayOrder = order
	g.Enabled = true
	return g
end
local gui = makeGui("HorizonSettings", 20, true)
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)
pcall(function()
	gui.ClipToDeviceSafeArea = false
end)
gui.Parent = playerGui
clickSound.Parent = gui
local popGui = makeGui("HorizonSettingsPopup", 40, true)
pcall(function()
	popGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)
pcall(function()
	popGui.ClipToDeviceSafeArea = false
end)
popGui.Parent = playerGui
local gearGui = makeGui("HorizonSettingsGear", 25, true)
pcall(function()
	gearGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)
pcall(function()
	gearGui.ClipToDeviceSafeArea = false
end)
gearGui.Parent = playerGui
local editGui = makeGui("HorizonButtonEditor", 30, true)
pcall(function()
	editGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)
pcall(function()
	editGui.ClipToDeviceSafeArea = false
end)
editGui.Enabled = false
editGui.Parent = playerGui

local canvases = {}
local function makeCanvas(parentGui, name, z)
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = UDim2.fromOffset(1280, 720)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundTransparency = 1
	f.ZIndex = z
	f.Parent = parentGui
	local s = Instance.new("UIScale")
	s.Parent = f
	table.insert(canvases, { f, s, parentGui })
	return f
end
local function layout()
	for _, c in pairs(canvases) do
		local vp = c[3].AbsoluteSize
		if vp.X < 10 or vp.Y < 10 then
			local cam = workspace.CurrentCamera
			vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		end
		local s = math.max(math.min(vp.Y / 720, vp.X / 1280), 0.2)
		local top = math.max(0, math.min(GuiService:GetGuiInset().Y + 6 - 84 * s, vp.Y - 690 * s))
		if c[4] then
			c[1].Position = UDim2.fromScale(0.5, 0.5)
			c[1].Size = UDim2.fromOffset(0, 0)
		else
			c[1].Position = UDim2.fromOffset(vp.X / 2, math.floor(top + 0.5) + 360 * s)
			c[1].Size = UDim2.fromOffset(vp.X / s, 720)
		end
		c[2].Scale = s
	end
end

local ui = {}
local state = {
	open = false,
	tab = "Display",
	editing = false,
	dialog = nil,
	mobile = true,
	builtFor = nil,
}
local values = {}
for k, v in pairs(DEFAULTS) do
	values[k] = v
end
HorizonSettings.whenLoaded(function()
	for k in pairs(DEFAULTS) do
		local saved = HorizonSettings.get(k)
		if saved ~= nil then
			values[k] = saved
		end
	end
end)

local dimG = newGroup(nil)
building = dimG
local dim = new("TextButton", {
	Parent = gui,
	Name = "Dim",
	Position = UDim2.fromOffset(-300, -300),
	Size = UDim2.new(1, 600, 1, 600),
	BackgroundColor3 = C.dim,
	BackgroundTransparency = 0.16,
	Text = "",
	AutoButtonColor = false,
	Active = true,
	Modal = true,
	Visible = false,
	ZIndex = 1,
})
dimG.root = dim

local canvas = makeCanvas(gui, "Canvas", 2)
local navG = newGroup(nil)
building = navG
local navHolder = frame(canvas, { Name = "First", Size = UDim2.fromScale(1, 1), Visible = false })
navG.root = navHolder
local pageG = newGroup(nil)
local pageHolder = frame(canvas, { Name = "Second", Size = UDim2.fromScale(1, 1), Visible = false })
pageG.root = pageHolder

building = navG
do
local nav = frame(navHolder, { Name = "MenuPanel", Position = UDim2.new(0.5, -552, 0, PANEL_Y), Size = UDim2.fromOffset(264, PANEL_H), BackgroundTransparency = PANEL_T, BackgroundColor3 = C.panel })
round(nav, 14)
text(nav, "Settings", 46, { Name = "Title", Position = UDim2.fromOffset(20, 14), Size = UDim2.new(1, -40, 0, 46) })
text(nav, "Change how the game looks and plays.", 23, {
	Name = "Subtitle",
	Position = UDim2.fromOffset(20, 57.7),
	Size = UDim2.new(1, -40, 0, 23),
	AutomaticSize = Enum.AutomaticSize.Y,
	TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextTransparency = 0.3,
})
local tabsFrame = frame(nav, { Name = "Tabs", Position = UDim2.fromOffset(20, 118.5), Size = UDim2.new(1, -40, 0, 184) })
local tabList = Instance.new("UIListLayout")
tabList.Padding = UDim.new(0, 8)
tabList.SortOrder = Enum.SortOrder.LayoutOrder
tabList.Parent = tabsFrame
local function navTab(order, iconName, label)
	local b, s = button(tabsFrame, { name = label .. "Tab", size = UDim2.new(1, 0, 0, 56), order = order, bgT = 0.93 })
	local ic = icon(b, iconName, 22, C.text, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(28, 28) })
	local lb = text(b, label, 30, { Name = "Label", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 51, 0.5, 0), Size = UDim2.new(1, -60, 0, 30) })
	return { btn = b, stroke = s, icon = ic, label = lb }
end
ui.tabs = {
	Display = navTab(1, "display", "Display"),
	HUD = navTab(2, "hud", "HUD"),
	Controls = navTab(3, "controls", "Controls"),
}
local function navButton(name, iconName, label, y)
	local b = button(nav, { name = name, pos = UDim2.fromOffset(20, y), size = UDim2.new(1, -40, 0, 52), bgT = 0.93, strokeT = 0.86 })
	icon(b, iconName, 26, C.text, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(27, 26) })
	text(b, label, 30, { Name = "Label", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 47, 0.5, 0), Size = UDim2.new(1, -60, 0, 30) })
	return b
end
ui.lobby = navButton("LobbyButton", "lobby", "Return to lobby", PANEL_H - 20 - 52 - 8 - 52)
ui.back = navButton("BackButton", "back", "Back", PANEL_H - 20 - 52)
end

local function paintNavTab(t, on, time)
	setLook(t.btn, { BackgroundColor3 = on and C.accent or C.white, BackgroundTransparency = on and 0 or 0.93 }, time)
	setBorder(t.btn, t.stroke, C.accent, on and 0 or 1, time)
	local fg = on and C.dark or C.text
	setLook(t.icon, { ImageColor3 = fg }, time)
	setLook(t.label, { TextColor3 = fg }, time)
end
local function paintNav(time)
	for name, t in pairs(ui.tabs) do
		paintNavTab(t, name == state.tab, time)
	end
end

building = pageG
local content = frame(pageHolder, { Name = "ContentPanel", Position = UDim2.new(0.5, -268, 0, PANEL_Y), Size = UDim2.fromOffset(820, PANEL_H), BackgroundTransparency = PANEL_T, BackgroundColor3 = C.panel })
round(content, 14)

local function makeSlider(parent, o)
	local holder = frame(parent, { Name = o.name or "Slider", AnchorPoint = o.anchor, Position = o.pos, Size = o.size })
	local track = frame(holder, { Name = "Track", Position = o.trackPos, Size = UDim2.fromOffset(o.width, o.height), BackgroundColor3 = C.black, BackgroundTransparency = 0.68 })
	round(track, UDim.new(0.5, 0))
	local fill = frame(track, { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.accent, BackgroundTransparency = 0 })
	round(fill, UDim.new(0.5, 0))
	local knob = circle(track, o.knob, C.text, 0, { Name = "Knob", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), ZIndex = 2 })
	local knobScale = Instance.new("UIScale")
	knobScale.Parent = knob
	local hit = new("TextButton", {
		Parent = holder,
		Name = "Hit",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Position = o.trackPos - UDim2.fromOffset(o.knob / 2, o.grab),
		Size = UDim2.fromOffset(o.width + o.knob, o.height + o.grab * 2),
		ZIndex = 3,
	})
	local s = { holder = holder, track = track, value = o.value }
	local shown, target = 0, 0
	local glide = nil
	local function draw(p)
		fill.Size = UDim2.fromScale(p, 1)
		knob.Position = UDim2.fromScale(p, 0.5)
	end
	local function toP(v)
		return (v - o.min) / (o.max - o.min)
	end
	local function glideTo(p)
		target = p
		if glide then
			return
		end
		glide = RunService.RenderStepped:Connect(function(dt)
			shown = shown + (target - shown) * (1 - math.exp(-dt * 28))
			if math.abs(target - shown) < 0.0005 then
				shown = target
				glide:Disconnect()
				glide = nil
			end
			draw(shown)
		end)
	end
	function s.set(v)
		s.value = v
		if glide then
			glide:Disconnect()
			glide = nil
		end
		shown = toP(v)
		target = shown
		draw(shown)
		if o.onShow then
			o.onShow(v)
		end
	end
	local function fromX(x)
		local w = track.AbsoluteSize.X
		if w <= 0 then
			return
		end
		local p = math.clamp((x - track.AbsolutePosition.X) / w, 0, 1)
		local step = o.step or 1
		local v = math.clamp(math.floor((o.min + (o.max - o.min) * p) / step + 0.5) * step, o.min, o.max)
		glideTo(p)
		if v ~= s.value then
			s.value = v
			if o.onShow then
				o.onShow(v)
			end
			o.onChange(v)
		end
	end
	local PRESS = TweenInfo.new(0.12, QUAD, OUT)
	local dragging = nil
	local function release()
		dragging = nil
		TweenService:Create(knobScale, PRESS, { Scale = 1 }):Play()
		glideTo(toP(s.value))
	end
	hit.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			dragging = input
			TweenService:Create(knobScale, PRESS, { Scale = 1.03 }):Play()
			fromX(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging then
			return
		end
		if input == dragging or (dragging.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
			fromX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if dragging and (input == dragging or input.UserInputType == Enum.UserInputType.MouseButton1 and dragging.UserInputType == Enum.UserInputType.MouseButton1) then
			release()
		end
	end)
	s.set(o.value)
	return s
end

local SEG_H, SEG_PAD, SEG_TS = 46, 3, 27
local SEG_MOVE = TweenInfo.new(0.22, QUINT, OUT)
local function makeSegment(parent, options, getIndex, onPick, pillLook)
	local widths, total = {}, SEG_PAD * 2
	for i, opt in ipairs(options) do
		widths[i] = math.max(70, math.ceil(textWidth(opt, SEG_TS)) + 28)
		total = total + widths[i]
	end
	local box = frame(parent, { Name = "Options", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0, 34.4), Size = UDim2.fromOffset(total, SEG_H), BackgroundColor3 = C.black, BackgroundTransparency = 0.68 })
	round(box, 12)
	local pill = frame(box, { Name = "Pill", Size = UDim2.fromOffset(widths[1], SEG_H - SEG_PAD * 2), Position = UDim2.fromOffset(SEG_PAD, SEG_PAD), BackgroundColor3 = C.accent, BackgroundTransparency = 0 })
	round(pill, 10)
	local xs, labels = {}, {}
	local x = SEG_PAD
	for i, opt in ipairs(options) do
		xs[i] = x
		local b = new("TextButton", {
			Parent = box,
			Name = opt,
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(x, SEG_PAD),
			Size = UDim2.fromOffset(widths[i], SEG_H - SEG_PAD * 2),
			ZIndex = 2,
		})
		labels[i] = text(b, opt, SEG_TS, { Name = "Label", Size = UDim2.fromScale(1, 1), TextXAlignment = MID, ZIndex = 2 })
		onClick(b, function()
			onPick(i)
		end, function()
			return getIndex() ~= i
		end)
		x = x + widths[i]
	end
	local seg = {}
	function seg.paint(time)
		local cur = getIndex()
		local pos = UDim2.fromOffset(xs[cur], SEG_PAD)
		local size = UDim2.fromOffset(widths[cur], SEG_H - SEG_PAD * 2)
		if time and time > 0 then
			TweenService:Create(pill, SEG_MOVE, { Position = pos, Size = size }):Play()
		else
			pill.Position = pos
			pill.Size = size
		end
		local color, transparency = C.accent, 0
		if pillLook then
			color, transparency = pillLook(cur)
		end
		setLook(pill, { BackgroundColor3 = color, BackgroundTransparency = transparency }, time)
		for i, lb in ipairs(labels) do
			local on = i == cur
			setLook(lb, { TextColor3 = on and C.dark or C.text, TextTransparency = on and 0 or 0.4 }, time)
		end
	end
	seg.paint(0)
	return seg
end
local askPerf
local function makeSwitch(parent, key, onChange)
	local seg
	seg = makeSegment(parent, { "Off", "On" }, function()
		return values[key] and 2 or 1
	end, function(i)
		if key == "perf" and askPerf and (i == 2) ~= (values[key] == true) then
			askPerf(i == 2, function()
				values[key] = i == 2
				seg.paint(0.22)
				onChange(key, values[key])
			end)
			return
		end
		values[key] = i == 2
		seg.paint(0.22)
		onChange(key, values[key])
	end, function(i)
		if i == 1 then
			return C.text, 0.15
		end
		return C.accent, 0
	end)
	return seg
end
local function makeChoice(parent, key, options, onChange)
	local seg
	seg = makeSegment(parent, options, function()
		for i, opt in ipairs(options) do
			if opt == values[key] then
				return i
			end
		end
		return 1
	end, function(i)
		values[key] = options[i]
		seg.paint(0.22)
		onChange(key, values[key])
	end)
	return seg
end

local function makeEditButton(parent, label, fn)
	local box = frame(parent, { Name = label .. "Button", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0, 34.4), Size = UDim2.fromOffset(92, SEG_H) })
	local b = new("TextButton", {
		Parent = box,
		Name = "Pill",
		Text = "",
		AutoButtonColor = false,
		Position = UDim2.fromOffset(SEG_PAD, SEG_PAD),
		Size = UDim2.new(1, -SEG_PAD * 2, 1, -SEG_PAD * 2),
		BackgroundColor3 = C.accent,
		BackgroundTransparency = 0,
	})
	round(b, 10)
	if ICONS.move ~= "" then
		icon(b, "move", 16, C.dark, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 24.8, 0.5, 0) })
		text(b, label, SEG_TS, { Name = "Label", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 43, 0.5, 0), Size = UDim2.new(1, -43, 1, 0), TextColor3 = C.dark })
	else
		text(b, label, SEG_TS, { Name = "Label", Size = UDim2.fromScale(1, 1), TextXAlignment = MID, TextColor3 = C.dark })
	end
	onClick(b, fn)
	return box
end
local function makeActionButton(parent, label, fn)
	local w = math.max(120, math.ceil(textWidth(label, 27)) + 40)
	local b = button(parent, { name = label .. "Button", anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, 0, 0, 34.4), size = UDim2.fromOffset(w, 44), bgT = 0.93, strokeT = 0.86 })
	text(b, label, 27, { Name = "Label", Size = UDim2.fromScale(1, 1), TextXAlignment = MID })
	onClick(b, fn)
	return b
end

local function applySetting(key, value)
	HorizonSettings.set(key, value)
end

local openEditor
local function rowsFor(mobile)
	local r = {
		Display = {
			{ "fov", "Field of view", "How much you can see", "slider", 80, 90 },
			{ "perf", "Performance mode", "Only for old or slow phones. Rejoin to apply", "switch" },
			{ "names", "Player names", "Names above other players", "switch" },
			{ "bubbles", "Chat bubbles", "Chat above players heads", "switch" },
		},
		HUD = {
			{ "hit", "Hit marker", "Shows when your hit lands", "switch" },
			{ "dmg", "Damage numbers", "Shows how much damage you did", "switch" },
			{ "feed", "Item feed", "Shows what you pick up", "switch" },
		},
		Controls = {},
	}
	if not mobile then
		table.insert(r.HUD, { "keys", "Build key hints", "Shows the keys while building", "switch" })
	end
	table.insert(r.HUD, { "fps", "Show FPS / ping", "Shows how smooth the game runs", "switch" })
	table.insert(r.HUD, { "hidehud", "Hide HUD", "Hides everything on your screen", "switch" })
	if mobile then
		table.insert(r.Controls, { "camsens", "Camera sensitivity", "How fast the camera turns", "slider", 1, 20 })
	end
	table.insert(r.Controls, { "sprint", "Sprint", "Tap once, or keep holding", "choice", { "Toggle", "Hold" } })
	table.insert(r.Controls, { "crouch", "Crouch", "Tap once, or keep holding", "choice", { "Toggle", "Hold" } })
	if mobile then
		table.insert(r.Controls, { "edit", "Mobile buttons", "Move them and change their size", "button", "Edit" })
	else
		table.insert(r.Controls, { "rebind", "Key binds", "Change which key does what", "button", "Rebind" })
	end
	return r
end

local tabGroups = {}
local function buildTabs()
	for _, g in pairs(tabGroups) do
		destroy(g.root)
		for i, child in pairs(pageG.children) do
			if child == g then
				table.remove(pageG.children, i)
				break
			end
		end
	end
	tabGroups = {}
	local keep = building
	for name, rows in pairs(rowsFor(state.mobile)) do
		local g = newGroup(pageG)
		building = g
		g.root = frame(content, { Name = name, Position = UDim2.fromOffset(24, 20), Size = UDim2.new(1, -48, 0, PANEL_H - 40), Visible = false })
		g.base = g.root.Position
		text(g.root, name, 41, { Name = "Header", Size = UDim2.new(1, 0, 0, 40) })
		for i, row in ipairs(rows) do
			local key, title, sub, kind = row[1], row[2], row[3], row[4]
			local rowY = i == 1 and ROWS_TOP or ROWS_TOP + ROW_FIRST + (i - 2) * ROW_H
			local rowFrame = frame(g.root, { Name = title, Position = UDim2.fromOffset(0, rowY), Size = UDim2.new(1, 0, 0, i == 1 and ROW_FIRST or ROW_H) })
			local top = 0
			if i > 1 then
				frame(rowFrame, { Name = "Line", Size = UDim2.new(1, 0, 0, 1), BackgroundTransparency = 0.9, BackgroundColor3 = C.text })
				top = 1
			end
			local r = frame(rowFrame, { Name = "Content", Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 1, -top) })
			text(r, title, 30, { Name = "Title", Position = UDim2.fromOffset(0, 9.2), Size = UDim2.new(1, -330, 0, 30) })
			text(r, sub, 23, { Name = "Sub", Position = UDim2.fromOffset(0, 35.5), Size = UDim2.new(1, -330, 0, 23), TextTransparency = 0.3 })
			if kind == "switch" then
				makeSwitch(r, key, applySetting)
			elseif kind == "slider" then
				local valueLabel
				makeSlider(r, {
					name = "Slider",
					anchor = Vector2.new(1, 0.5),
					pos = UDim2.new(1, 0, 0, 34.4),
					size = UDim2.fromOffset(302, 44),
					trackPos = UDim2.fromOffset(0, 17),
					width = 240,
					height = 10,
					knob = 28,
					grab = 17,
					min = row[5],
					max = row[6],
					value = values[key],
					onShow = function(v)
						if valueLabel then
							valueLabel.Text = tostring(v)
						end
					end,
					onChange = function(v)
						values[key] = v
						applySetting(key, v)
					end,
				})
				valueLabel = text(r:FindFirstChild("Slider"), tostring(values[key]), 30, { Name = "Value", Position = UDim2.fromOffset(258, 0), Size = UDim2.fromOffset(44, 44), TextXAlignment = RIGHT })
			elseif kind == "choice" then
				makeChoice(r, key, row[5], applySetting)
			elseif kind == "button" then
				if key == "edit" then
					makeEditButton(r, row[5], function()
						openEditor()
					end)
				else
					makeActionButton(r, row[5], function()
					end)
				end
			end
		end
		tabGroups[name] = g
	end
	building = keep
	state.builtFor = state.mobile
end

local slides = {}
local function slide(f, pos, time, style, dir)
	local old = slides[f]
	if old then
		old.tween:Cancel()
		old.value:Destroy()
		slides[f] = nil
	end
	local nv = Instance.new("NumberValue")
	nv.Value = f.Position.Y.Offset
	local target = pos.Y.Offset
	local function apply(v)
		local sc = canvases[1][2].Scale
		local y = target + math.floor((v - target) * sc + 0.5) / sc
		f.Position = UDim2.new(pos.X.Scale, pos.X.Offset, pos.Y.Scale, y)
	end
	nv.Changed:Connect(apply)
	local tw = TweenService:Create(nv, TweenInfo.new(time, style, dir), { Value = target })
	local entry = { tween = tw, value = nv }
	slides[f] = entry
	tw.Completed:Connect(function(st)
		if st == Enum.PlaybackState.Completed and slides[f] == entry then
			slides[f] = nil
			f.Position = pos
			nv:Destroy()
		end
	end)
	apply(nv.Value)
	tw:Play()
end
local function stopSlide(f)
	local old = slides[f]
	if old then
		old.tween:Cancel()
		old.value:Destroy()
		slides[f] = nil
	end
end
local function showTab(g, on)
	showNow(g, on)
	stopSlide(g.root)
	g.root.Position = g.base
end
local function tabOut(g)
	fade(g, 0, ANIM.tabOut, QUAD, IN)
	slide(g.root, g.base + UDim2.fromOffset(0, -ANIM.tabLift), ANIM.tabOut, QUAD, IN)
end
local function tabIn(g)
	g.root.Position = g.base + UDim2.fromOffset(0, -ANIM.tabRise)
	slide(g.root, g.base, ANIM.tabIn, QUINT, OUT)
	fade(g, 1, ANIM.tabIn, QUINT, OUT)
end

local blur = Instance.new("BlurEffect")
blur.Name = "HorizonSettingsBlur"
blur.Size = 0
blur.Enabled = false
blur.Parent = Lighting
local blurTween
local function setBlur(on, time)
	if blurTween then
		blurTween:Cancel()
	end
	blur.Enabled = true
	blurTween = TweenService:Create(blur, TweenInfo.new(time, QUAD, on and OUT or IN), { Size = on and ANIM.blur or 0 })
	blurTween.Completed:Connect(function(s)
		if s == Enum.PlaybackState.Completed and not on then
			blur.Enabled = false
		end
	end)
	blurTween:Play()
end

local gear = Instance.new("TextButton")
gear.Name = "SettingsButton"
gear.Text = ""
gear.AutoButtonColor = false
gear.Size = UDim2.fromOffset(44, 44)
gear.BackgroundColor3 = C.topbar
gear.BackgroundTransparency = 0.08
gear.BorderSizePixel = 0
gear.Parent = gearGui
round(gear, UDim.new(0.5, 0))
local gearIcon = Instance.new("ImageLabel")
gearIcon.Name = "Icon"
gearIcon.AnchorPoint = Vector2.new(0.5, 0.5)
gearIcon.Position = UDim2.fromScale(0.5, 0.5)
gearIcon.Size = UDim2.fromOffset(21, 21)
gearIcon.BackgroundTransparency = 1
gearIcon.Image = ICONS.gear
gearIcon.ScaleType = Enum.ScaleType.Fit
gearIcon.Parent = gear
local GEAR_X, GEAR_Y = 172, 12
local function placeGear()
	local x = GEAR_X
	pcall(function()
		local free = GuiService.TopbarInset.Min.X - gearGui.AbsolutePosition.X
		if free > GEAR_X + 20 then
			x = free
		end
	end)
	gear.Position = UDim2.fromOffset(x, GEAR_Y)
end
gearGui:GetPropertyChangedSignal("AbsolutePosition"):Connect(placeGear)
local gearHighlight = Instance.new("Frame")
gearHighlight.Name = "Pressed"
gearHighlight.AnchorPoint = Vector2.new(0.5, 0.5)
gearHighlight.Position = UDim2.fromScale(0.5, 0.5)
gearHighlight.Size = UDim2.fromOffset(36, 36)
gearHighlight.BackgroundColor3 = C.white
gearHighlight.BackgroundTransparency = 0.93
gearHighlight.BorderSizePixel = 0
gearHighlight.Visible = false
gearHighlight.ZIndex = 1
gearHighlight.Parent = gear
round(gearHighlight, UDim.new(0.5, 0))
gearIcon.ZIndex = 2
local gearPressed = false
local function paintGear()
	gearHighlight.Visible = gearPressed
end
pcall(function()
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placeGear)
end)
placeGear()
gear.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		gearPressed = true
		paintGear()
	end
end)
gear.MouseLeave:Connect(function()
	gearPressed = false
	paintGear()
end)
gear.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		gearPressed = false
		paintGear()
	end
end)

local pageSeq = 0
local function panelsIn()
	pageSeq = pageSeq + 1
	local my = pageSeq
	showNow(navG, false)
	showNow(pageG, false)
	stopSlide(navHolder)
	stopSlide(pageHolder)
	navHolder.Position = UDim2.fromOffset(0, -ANIM.pageRise)
	pageHolder.Position = UDim2.fromOffset(0, -ANIM.pageRise)
	fade(navG, 1, ANIM.pageIn, QUAD, OUT)
	slide(navHolder, UDim2.fromOffset(0, 0), ANIM.pageIn, QUINT, OUT)
	task.delay(ANIM.pageLate, function()
		if pageSeq ~= my then
			return
		end
		fade(pageG, 1, ANIM.pageIn, QUAD, OUT)
		slide(pageHolder, UDim2.fromOffset(0, 0), ANIM.pageIn, QUINT, OUT)
	end)
end
local function setupTabs()
	if state.builtFor ~= state.mobile then
		buildTabs()
	end
	for name, g in pairs(tabGroups) do
		showTab(g, name == state.tab)
	end
	paintNav(0)
end
local function openSettings()
	if state.open or state.editing or busy then
		return
	end
	state.open = true
	Players.LocalPlayer:SetAttribute("OpenUI", "Settings")
	setupTabs()
	paintGear()
	fade(dimG, 1, ANIM.dimIn, QUAD, OUT)
	setBlur(true, ANIM.blurIn)
	panelsIn()
end
local function closeSettings()
	if not state.open or busy then
		return
	end
	busy = true
	pageSeq = pageSeq + 1
	fade(navG, 0, ANIM.pageOut, QUAD, IN)
	fade(pageG, 0, ANIM.pageOut, QUAD, IN)
	slide(navHolder, UDim2.fromOffset(0, -ANIM.pageLift), ANIM.pageOut, QUAD, IN)
	slide(pageHolder, UDim2.fromOffset(0, -ANIM.pageLift), ANIM.pageOut, QUAD, IN)
	fade(dimG, 0, ANIM.dimOut, QUAD, IN)
	setBlur(false, ANIM.pageOut)
	task.wait(ANIM.pageOut)
	state.open = false
	paintGear()
	busy = false
end
local function hideSettingsNow()
	pageSeq = pageSeq + 1
	showNow(navG, false)
	showNow(pageG, false)
	showNow(dimG, false)
	if blurTween then
		blurTween:Cancel()
	end
	blur.Size = 0
	blur.Enabled = false
	state.open = false
	paintGear()
end
Players.LocalPlayer:GetAttributeChangedSignal("OpenUI"):Connect(function()
	if state.open and Players.LocalPlayer:GetAttribute("OpenUI") ~= "Settings" then
		task.spawn(function()
			while busy do
				task.wait()
			end
			if Players.LocalPlayer:GetAttribute("OpenUI") ~= "Settings" then
				closeSettings()
			end
		end)
	end
end)
local function setTab(name)
	if busy or state.tab == name or not state.open then
		return
	end
	busy = true
	local oldG, newG = tabGroups[state.tab], tabGroups[name]
	state.tab = name
	paintNav(ANIM.navSwitch)
	tabOut(oldG)
	task.wait(ANIM.tabOut)
	showTab(oldG, false)
	tabIn(newG)
	busy = false
end
for name, t in pairs(ui.tabs) do
	onClick(t.btn, function()
		task.spawn(setTab, name)
	end, function()
		return state.tab ~= name and state.open
	end)
end
onClick(ui.back, function()
	task.spawn(closeSettings)
end)
gear.Activated:Connect(function()
	if busy or state.editing or state.dialog then
		return
	end
	clickSound:Play()
	if state.open then
		task.spawn(closeSettings)
	else
		openSettings()
	end
end)

local popCanvas = makeCanvas(popGui, "Center", 2)
canvases[#canvases][4] = true
local function buildConfirm(o)
	local TextService = game:GetService("TextService")
	local TweenService = game:GetService("TweenService")
	local W = 460
	local z = o.z or 1
	local make = o.make
	local look = o.look or function(inst, props)
		for key, value in pairs(props) do
			inst[key] = value
		end
	end
	local api = { tiles = {}, holdMode = false }
	local function corner(inst, r)
		local c = Instance.new("UICorner")
		c.CornerRadius = typeof(r) == "UDim" and r or UDim.new(0, r)
		c.Parent = inst
	end
	local function label(parent, props)
		props.BackgroundTransparency = 1
		props.BorderSizePixel = 0
		props.Font = Enum.Font.PatrickHand
		props.TextColor3 = props.TextColor3 or o.text
		props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
		props.TextSize = props.TextSize * 1.354
		props.ZIndex = z + (props.ZIndex or 1)
		return make("TextLabel", props, parent)
	end
	local card = make("Frame", {
		Name = "Confirm",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, 302),
		BackgroundColor3 = o.panel,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Active = true,
		Visible = false,
		ZIndex = z,
	}, o.parent)
	corner(card, 14)
	api.card = card
	api.title = label(card, { Name = "Title", Position = UDim2.fromOffset(20, 18), Size = UDim2.fromOffset(W - 96, 40), TextSize = 30, TextTruncate = Enum.TextTruncate.AtEnd })
	local close = make("TextButton", {
		Name = "Close",
		Position = UDim2.fromOffset(W - 56, 20),
		Size = UDim2.fromOffset(36, 36),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.94,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		ZIndex = z + 1,
	}, card)
	corner(close, UDim.new(1, 0))
	for _, rotation in ipairs({ 45, -45 }) do
		local line = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(2, 16),
			Rotation = rotation,
			BackgroundColor3 = o.text,
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
			ZIndex = z + 2,
		}, close)
		corner(line, 1)
	end
	api.close = close
	local sub = label(card, { Name = "Sub", Position = UDim2.fromOffset(20, 72), Size = UDim2.fromOffset(W - 140, 24), TextSize = 18, TextTransparency = 0.3 })
	local count = label(card, { Name = "Count", Position = UDim2.fromOffset(W - 140, 72), Size = UDim2.fromOffset(120, 24), TextSize = 18, TextTransparency = 0.3, TextXAlignment = Enum.TextXAlignment.Right })
	local row = make("ScrollingFrame", {
		Name = "Items",
		Position = UDim2.fromOffset(20, 107),
		Size = UDim2.fromOffset(W - 40, 72),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.X,
		CanvasSize = UDim2.new(),
		ZIndex = z + 1,
	}, card)
	local note = label(card, { Name = "Note", Position = UDim2.fromOffset(20, 72), Size = UDim2.fromOffset(W - 40, 24), TextSize = 18, TextTransparency = 0.4, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
	local thumb = make("Frame", {
		Name = "Thumb",
		Position = UDim2.fromOffset(20, 74),
		Size = UDim2.fromOffset(72, 72),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = z + 1,
	}, card)
	corner(thumb, 8)
	local thumbGradient = Instance.new("UIGradient")
	thumbGradient.Rotation = 90
	thumbGradient.Color = ColorSequence.new(Color3.fromRGB(69, 84, 64), Color3.fromRGB(49, 59, 44))
	thumbGradient.Parent = thumb
	make("UIStroke", { Color = Color3.fromRGB(88, 100, 82), Thickness = 1, Transparency = 0 }, thumb)
	local thumbName = label(card, { Name = "ThumbName", Position = UDim2.fromOffset(110, 87), Size = UDim2.fromOffset(W - 130, 24), TextSize = 24, TextTruncate = Enum.TextTruncate.AtEnd })
	local thumbText = label(card, { Name = "ThumbText", Position = UDim2.fromOffset(110, 116), Size = UDim2.fromOffset(W - 130, 24), TextSize = 16, TextTransparency = 0.4 })
	local cancel = make("TextButton", {
		Name = "Cancel",
		Size = UDim2.fromOffset(204, 52),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.93,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Font = Enum.Font.PatrickHand,
		TextSize = 24 * 1.354,
		TextColor3 = o.text,
		Text = "Cancel",
		ZIndex = z + 1,
	}, card)
	corner(cancel, 12)
	api.cancel = cancel
	local ok = make("TextButton", {
		Name = "Confirm",
		Size = UDim2.fromOffset(204, 52),
		BackgroundColor3 = o.accent,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		ZIndex = z + 1,
	}, card)
	corner(ok, 12)
	api.ok = ok
	local fill = make("Frame", {
		Name = "HoldFill",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = o.danger,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = z + 2,
	}, ok)
	corner(fill, 12)
	local grad = Instance.new("UIGradient")
	grad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(0.501, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	grad.Offset = Vector2.new(-0.501, 0)
	grad.Parent = fill
	local okLabel = label(ok, { Name = "Label", Size = UDim2.fromScale(1, 1), TextSize = 24, TextColor3 = o.dark, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })
	api.okLabel = okLabel

	local HOLD = o.holdTime or 1
	local holdTween, holding, done = nil, false, false
	local function holdTo(target, time, style)
		if holdTween then
			holdTween:Cancel()
		end
		holdTween = TweenService:Create(grad, TweenInfo.new(time, style or Enum.EasingStyle.Linear, Enum.EasingDirection.Out), { Offset = Vector2.new(target, 0) })
		return holdTween
	end
	local function isPress(input)
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end
	ok.InputBegan:Connect(function(input)
		if not api.holdMode or done or not isPress(input) then
			return
		end
		holding = true
		local t = holdTo(0.499, math.max(0.499 - grad.Offset.X, 0) * HOLD)
		t.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed and holding and api.holdMode and not done then
				done = true
				holding = false
				if api.onHold then
					api.onHold()
				end
			end
		end)
		t:Play()
	end)
	local function release()
		if not holding then
			return
		end
		holding = false
		if not done then
			holdTo(-0.501, 0.2, Enum.EasingStyle.Quad):Play()
		end
	end
	ok.InputEnded:Connect(function(input)
		if isPress(input) then
			release()
		end
	end)
	ok.MouseLeave:Connect(release)

	local function lineHeight(str, size)
		local bounds = TextService:GetTextSize(str, size * 1.354, Enum.Font.PatrickHand, Vector2.new(W - 40, 1000))
		return math.max(bounds.Y, size * 1.354)
	end

	function api.set(info)
		api.title.Text = info.title or ""
		sub.Text = info.sub or ""
		count.Text = info.count or ""
		sub.Visible = info.sub ~= nil
		count.Visible = info.count ~= nil
		for _, tile in ipairs(api.tiles) do
			if o.forget then
				o.forget(tile)
			end
			tile:Destroy()
		end
		table.clear(api.tiles)
		local hasItems = info.items ~= nil
		row.Visible = hasItems
		if hasItems then
			for index, item in ipairs(info.items) do
				local tile = make("Frame", {
					Position = UDim2.fromOffset((index - 1) * 80, 0),
					Size = UDim2.fromOffset(72, 72),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.93,
					BorderSizePixel = 0,
					ZIndex = z + 2,
				}, row)
				corner(tile, 7)
				if item.image and item.image ~= "" then
					make("ImageLabel", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromOffset(52, 52),
						BackgroundTransparency = 1,
						BorderSizePixel = 0,
						Image = item.image,
						ImageTransparency = 0,
						ScaleType = Enum.ScaleType.Fit,
						ZIndex = z + 3,
					}, tile)
				else
					label(tile, { Size = UDim2.fromScale(1, 1), Text = item.name or "", TextSize = 13, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })
				end
				if item.n and item.n > 1 then
					label(tile, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -3), Size = UDim2.fromOffset(40, 23), Text = tostring(item.n), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4 })
				end
				table.insert(api.tiles, tile)
			end
			row.CanvasSize = UDim2.fromOffset(math.max(#api.tiles * 80 - 8, 0), 0)
			row.CanvasPosition = Vector2.zero
		end
		local hasThumb = info.thumbName ~= nil
		thumb.Visible = hasThumb
		thumbName.Visible = hasThumb
		thumbText.Visible = hasThumb
		thumbName.Text = info.thumbName or ""
		thumbText.Text = info.thumbText or ""
		note.Visible = info.note ~= nil
		note.Text = info.note or ""
		local y
		if hasItems then
			if info.note then
				local h = lineHeight(info.note, 16)
				note.TextSize = 16 * 1.354
				note.Position = UDim2.fromOffset(20, 203 - 8 * 1.354)
				note.Size = UDim2.fromOffset(W - 40, h)
				y = 230 + h - 16 * 1.354
			else
				y = 195
			end
		elseif hasThumb then
			y = 164
		else
			local h = info.note and lineHeight(info.note, 18) or 18 * 1.354
			note.TextSize = 18 * 1.354
			note.Position = UDim2.fromOffset(20, 84 - 9 * 1.354)
			note.Size = UDim2.fromOffset(W - 40, h)
			y = 113 + h - 18 * 1.354
		end
		local single = info.no == false
		cancel.Visible = not single
		cancel.Text = info.no or "Cancel"
		cancel.Position = UDim2.fromOffset(20, y)
		ok.Position = UDim2.fromOffset(single and 20 or 236, y)
		ok.Size = UDim2.fromOffset(single and W - 40 or 204, 52)
		card.Size = UDim2.fromOffset(W, y + 72)
		okLabel.Text = info.yes or "Ok"
		api.holdMode = info.hold == true
		holding, done = false, false
		if holdTween then
			holdTween:Cancel()
		end
		grad.Offset = Vector2.new(-0.501, 0)
		fill.Visible = api.holdMode
		look(ok, { BackgroundColor3 = api.holdMode and o.danger or o.accent, BackgroundTransparency = api.holdMode and 0.76 or 0 })
		look(okLabel, { TextColor3 = api.holdMode and o.text or o.dark })
	end

	return api
end

local dlgDimG = newGroup(nil)
building = dlgDimG
local dlgDim = new("TextButton", {
	Parent = popGui,
	Name = "PopupDim",
	Position = UDim2.fromOffset(-300, -300),
	Size = UDim2.new(1, 600, 1, 600),
	BackgroundColor3 = C.dim,
	BackgroundTransparency = 0.42,
	Text = "",
	AutoButtonColor = false,
	Modal = true,
	Visible = false,
	ZIndex = 1,
})
dlgDimG.root = dlgDim
local dlgG = newGroup(nil)
building = dlgG
ui.box = buildConfirm({
	make = function(className, props, parent)
		props.Parent = parent
		return new(className, props)
	end,
	look = setLook,
	parent = popCanvas,
	z = 1,
	text = C.text,
	accent = C.accent,
	dark = C.dark,
	panel = C.panel,
	danger = Color3.fromRGB(196, 85, 63),
})
local dlg = ui.box.card
dlgG.root = dlg
ui.dlgCancel = ui.box.cancel
ui.dlgOk = ui.box.ok
building = nil

local DIALOGS = {
	perf = { title = "Performance mode", text = "You must rejoin for this to take effect.", no = "Cancel", yes = "Turn on" },
	lobby = { title = "Return to lobby?", text = "Your world is saved. You can come back any time.", no = "Cancel", yes = "Leave" },
	reset = { title = "Reset buttons?", text = "All mobile buttons go back to where they started.", no = "Cancel", yes = "Reset" },
	save = { title = "Save changes?", text = "You changed some settings.", no = "Discard", yes = "Save" },
}
local perfPending = nil
local function openDialog(kind)
	local info = DIALOGS[kind]
	state.dialog = kind
	ui.box.set({ title = info.title, note = info.text, no = info.no, yes = info.yes })
	dlg.Position = UDim2.new(0.5, 0, 0.5, -ANIM.popRise)
	fade(dlgDimG, 1, ANIM.dimIn, QUAD, OUT)
	fade(dlgG, 1, ANIM.popIn, QUINT, OUT)
	slide(dlg, UDim2.fromScale(0.5, 0.5), ANIM.popIn, QUINT, OUT)
end
local function closeDialog()
	if not state.dialog then
		return
	end
	state.dialog = nil
	fade(dlgDimG, 0, ANIM.popOut, QUAD, IN)
	fade(dlgG, 0, ANIM.popOut, QUAD, IN)
end
askPerf = function(on, apply)
	perfPending = apply
	DIALOGS.perf.yes = on and "Turn on" or "Turn off"
	openDialog("perf")
end
onClick(ui.box.close, function()
	closeDialog()
end)
onClick(ui.lobby, function()
	openDialog("lobby")
end)

local edit = { sel = "Jump", page = "Buttons", collapsed = false, snapshot = nil, rings = {}, conn = nil, clampAt = {} }
local function mobileGui()
	return playerGui:FindFirstChild("HorizonMobileButtons")
end
function edit.ink(obj, item)
	local lo, hi
	local function walk(o, cl, ch, scale)
		if not o.Visible then
			return
		end
		local p, sz = o.AbsolutePosition, o.AbsoluteSize
		local u = o:FindFirstChildOfClass("UIScale")
		if u then
			scale = scale * u.Scale
		end
		local a, b
		if o.Name == item.leaf then
			a, b = p, p + sz
		elseif o:IsA("TextLabel") and o.Text ~= "" and o.TextTransparency < 1 then
			local ok, ts = pcall(TextService.GetTextSize, TextService, o.Text, o.TextSize, o.Font, Vector2.new(4000, 4000))
			local w = ok and ts.X * scale or sz.X
			local lh = o.TextSize * scale
			local ax, ay = o.TextXAlignment, o.TextYAlignment
			local x = ax == LEFT and p.X or ax == RIGHT and p.X + sz.X - w or p.X + (sz.X - w) / 2
			local y = ay == Enum.TextYAlignment.Top and p.Y or ay == Enum.TextYAlignment.Bottom and p.Y + sz.Y - lh or p.Y + (sz.Y - lh) / 2
			a, b = Vector2.new(x, y + lh * 0.28), Vector2.new(x + w, y + lh * 0.77)
		elseif (o:IsA("ImageLabel") or o:IsA("ImageButton")) and o.Image ~= "" and o.ImageTransparency < 0.8 then
			local k = (1 - (item.ink or 1)) / 2
			a, b = p + sz * k, p + sz * (1 - k)
		elseif o.BackgroundTransparency < 0.8 then
			a, b = p, p + sz
		end
		if a then
			a, b = a:Max(cl), b:Min(ch)
			if b.X > a.X and b.Y > a.Y then
				lo = lo and lo:Min(a) or a
				hi = hi and hi:Max(b) or b
			end
		end
		if o.Name == item.leaf then
			return
		end
		if o.ClipsDescendants then
			cl, ch = cl:Max(p), ch:Min(p + sz)
		end
		for _, c in ipairs(o:GetChildren()) do
			if c:IsA("GuiObject") then
				walk(c, cl, ch, scale)
			end
		end
	end
	local scale = 1
	local up = obj.Parent
	while up and not up:IsA("LayerCollector") do
		local u = up:FindFirstChildOfClass("UIScale")
		if u then
			scale = scale * u.Scale
		end
		up = up.Parent
	end
	walk(obj, Vector2.new(-1e5, -1e5), Vector2.new(1e5, 1e5), scale)
	return lo, hi
end
function edit.bounds(name)
	local item = EDIT_ITEMS[name]
	local g = item and playerGui:FindFirstChild(item.gui)
	if not (g and g:IsA("ScreenGui") and g.Enabled) then
		return nil
	end
	local obj = g
	for _, step in ipairs(item.path) do
		obj = obj and obj:FindFirstChild(step)
		if not (obj and obj:IsA("GuiObject") and obj.Visible) then
			return nil
		end
	end
	if obj.AbsoluteSize.X <= 0 then
		return nil
	end
	local lo, hi = obj.AbsolutePosition, obj.AbsolutePosition + obj.AbsoluteSize
	if item.ink then
		lo, hi = edit.ink(obj, item)
		if not lo then
			return nil
		end
	end
	local origin = editGui.AbsolutePosition
	return (lo + hi) / 2 - origin, hi - lo, g.AbsolutePosition - origin, g.AbsolutePosition + g.AbsoluteSize - origin
end
function edit.preview(on)
	local raft = playerGui:FindFirstChild("HorizonRaftButtons")
	if raft then
		raft:SetAttribute("Preview", on)
	end
end
local function readLayout()
	local mg = mobileGui()
	local lay = {}
	for _, name in ipairs(EDIT_BUTTONS) do
		lay[name] = {
			x = mg and tonumber(mg:GetAttribute(name .. "X")) or 0,
			y = mg and tonumber(mg:GetAttribute(name .. "Y")) or 0,
			size = mg and tonumber(mg:GetAttribute(name .. "Size")) or 100,
		}
	end
	return lay
end
local function writeButton(name, l)
	local mg = mobileGui()
	if not mg then
		return
	end
	mg:SetAttribute(name .. "X", l.x)
	mg:SetAttribute(name .. "Y", l.y)
	mg:SetAttribute(name .. "Size", l.size)
end
local function writeLayout(lay)
	for name, l in pairs(lay) do
		writeButton(name, l)
	end
end
local function layoutChanged()
	local now = readLayout()
	for name, l in pairs(now) do
		local s = edit.snapshot[name]
		if l.x ~= s.x or l.y ~= s.y or l.size ~= s.size then
			return true
		end
	end
	return false
end
local function saveLayout()
end

local function px(n)
	return math.floor(n * 1.354 + 0.5)
end
do
local edDim = Instance.new("Frame")
edDim.Name = "Dim"
edDim.Position = UDim2.fromOffset(-300, -300)
edDim.Size = UDim2.new(1, 600, 1, 600)
edDim.BackgroundColor3 = C.dim
edDim.BackgroundTransparency = 0.7
edDim.BorderSizePixel = 0
edDim.Active = true
edDim.ZIndex = 1
edDim.Parent = editGui
end
local ringLayer = Instance.new("Frame")
ringLayer.Name = "Buttons"
ringLayer.Size = UDim2.fromScale(1, 1)
ringLayer.BackgroundTransparency = 1
ringLayer.ZIndex = 2
ringLayer.Parent = editGui

local function edBox(parent, o)
	local b = Instance.new("TextButton")
	b.Name = o.name
	b.Text = ""
	b.AutoButtonColor = false
	b.Size = o.size
	b.Position = o.pos or UDim2.new()
	b.AnchorPoint = o.anchor or Vector2.zero
	b.BackgroundColor3 = o.yellow and C.accent or C.white
	b.BackgroundTransparency = o.yellow and 0 or 0.93
	b.BorderSizePixel = 0
	b.ZIndex = 5
	b.Parent = parent
	round(b, 7)
	local s = Instance.new("UIStroke")
	s.Color = o.yellow and C.accent or C.text
	s.Transparency = o.yellow and 0 or 0.86
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	pcall(function()
		s.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	end)
	s.Parent = b
	if not o.yellow then
		b.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				b.BackgroundTransparency = 0.86
			end
		end)
		b.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				b.BackgroundTransparency = 0.93
			end
		end)
	end
	return b
end
local function edLabel(parent, str, size, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = FONT
	t.Text = str
	t.TextSize = size
	t.TextColor3 = C.text
	t.TextXAlignment = LEFT
	t.ZIndex = 6
	for k, v in pairs(props) do
		t[k] = v
	end
	t.Parent = parent
	return t
end
local function edIcon(parent, name, size, rotation, color, props)
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Image = ICONS[name]
	i.ImageColor3 = color or C.text
	i.Size = UDim2.fromOffset(size, size)
	i.Rotation = rotation or 0
	i.ScaleType = Enum.ScaleType.Fit
	i.ZIndex = 6
	for k, v in pairs(props or {}) do
		i[k] = v
	end
	i.Parent = parent
	return i
end

local PANEL_W, H_OPEN, H_CLOSED, edPanel, edBottom, tab, selectedLayout, nudgeTo
do
local PAD_L, PAD_T, PAD_R, PAD_B = 12, 9, 12, 10
local TS_NAME, TS_SUB, TS_BTN, TS_SMALL = px(15), px(11), px(14), px(13)
local nameW = 0
for _, n in ipairs(EDIT_BUTTONS) do
	nameW = math.max(nameW, textWidth(EDIT_ITEMS[n].label, TS_NAME), #EDIT_ITEMS[n].label * TS_NAME * 0.5)
end
nameW = math.ceil(math.max(nameW, textWidth("Selected", TS_SUB), #"Selected" * TS_SUB * 0.5))
local function ebWidth(label, withIcon)
	return math.ceil(textWidth(label, TS_BTN)) + 22 + (withIcon and 18 or 0)
end
local wBack, wReset, wDone = ebWidth("Back", true), ebWidth("Reset"), ebWidth("Done")
local pageW, pageX, segW = {}, {}, 4
for i, page in ipairs(EDIT_PAGES) do
	pageX[i] = segW - 2
	pageW[i] = ebWidth(page) - 4
	segW = segW + pageW[i]
end
local topW = nameW + 12 + segW + 12 + wBack + wReset + wDone + 12
local INNER_W = math.max(topW, 128 + 14 + 84)
local SLIDER_W = INNER_W - 84 - 24
PANEL_W = INNER_W + PAD_L + PAD_R
H_OPEN = PAD_T + 28 + 9 + 1 + 8 + 55 + PAD_B
H_CLOSED = PAD_T + 28 + PAD_B

edPanel = Instance.new("Frame")
edPanel.Name = "EditorPanel"
edPanel.AnchorPoint = Vector2.new(0.5, 0)
edPanel.Position = UDim2.new(0.5, 0, 0, 10)
edPanel.Size = UDim2.fromOffset(PANEL_W, H_OPEN)
edPanel.BackgroundColor3 = C.panel
edPanel.BackgroundTransparency = PANEL_T
edPanel.BorderSizePixel = 0
edPanel.Active = true
edPanel.ZIndex = 4
edPanel.Parent = editGui
round(edPanel, 8)
local edInner = Instance.new("Frame")
edInner.Name = "Inner"
edInner.Position = UDim2.fromOffset(PAD_L, PAD_T)
edInner.Size = UDim2.new(1, -(PAD_L + PAD_R), 1, -(PAD_T + PAD_B))
edInner.BackgroundTransparency = 1
edInner.ZIndex = 4
edInner.Parent = edPanel

ui.edName = edLabel(edInner, EDIT_ITEMS.Jump.label, TS_NAME, { Name = "Selected", Position = UDim2.fromOffset(0, -1), Size = UDim2.fromOffset(nameW + 4, 16), TextYAlignment = Enum.TextYAlignment.Center })
edLabel(edInner, "Selected", TS_SUB, { Name = "Hint", Position = UDim2.fromOffset(0, 15), Size = UDim2.fromOffset(nameW + 4, 12), TextTransparency = 0.3, TextYAlignment = Enum.TextYAlignment.Center })

local pages = Instance.new("Frame")
pages.Name = "Pages"
pages.Position = UDim2.fromOffset(nameW + 12, 0)
pages.Size = UDim2.fromOffset(segW, 28)
pages.BackgroundColor3 = C.white
pages.BackgroundTransparency = 0.93
pages.BorderSizePixel = 0
pages.ZIndex = 5
pages.Parent = edInner
round(pages, 7)
do
local s = Instance.new("UIStroke")
s.Color = C.text
s.Transparency = 0.86
s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
pcall(function()
	s.BorderStrokePosition = Enum.BorderStrokePosition.Inner
end)
s.Parent = pages
end
local pill = Instance.new("Frame")
pill.Name = "Pill"
pill.Position = UDim2.fromOffset(2, 2)
pill.Size = UDim2.fromOffset(pageW[1], 24)
pill.BackgroundColor3 = C.accent
pill.BorderSizePixel = 0
pill.ZIndex = 5
pill.Parent = pages
round(pill, 5)
local pageLabels = {}
for i, page in ipairs(EDIT_PAGES) do
	local b = Instance.new("TextButton")
	b.Name = page
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.Position = UDim2.fromOffset(pageX[i] + 2, 2)
	b.Size = UDim2.fromOffset(pageW[i], 24)
	b.ZIndex = 6
	b.Parent = pages
	pageLabels[i] = edLabel(b, page, TS_BTN, { Name = "Label", Size = UDim2.fromScale(1, 1), TextXAlignment = MID })
	b.Activated:Connect(function()
		if state.dialog or edit.page == page then
			return
		end
		clickSound:Play()
		edit.setPage(page)
	end)
end
function edit.paintPage(animated)
	local cur = table.find(EDIT_PAGES, edit.page) or 1
	local pos = UDim2.fromOffset(pageX[cur] + 2, 2)
	local size = UDim2.fromOffset(pageW[cur], 24)
	if animated then
		TweenService:Create(pill, TweenInfo.new(0.22, QUINT, OUT), { Position = pos, Size = size }):Play()
	else
		pill.Position = pos
		pill.Size = size
	end
	for i, lb in ipairs(pageLabels) do
		lb.TextColor3 = i == cur and C.dark or C.text
		lb.TextTransparency = i == cur and 0 or 0.3
	end
end

ui.edDone = edBox(edInner, { name = "Done", anchor = Vector2.new(1, 0), pos = UDim2.new(1, 0, 0, 0), size = UDim2.fromOffset(wDone, 28), yellow = true })
edLabel(ui.edDone, "Done", TS_BTN, { Name = "Label", Size = UDim2.fromScale(1, 1), TextXAlignment = MID, TextColor3 = C.dark })
ui.edReset = edBox(edInner, { name = "Reset", anchor = Vector2.new(1, 0), pos = UDim2.new(1, -(wDone + 6), 0, 0), size = UDim2.fromOffset(wReset, 28) })
edLabel(ui.edReset, "Reset", TS_BTN, { Name = "Label", Size = UDim2.fromScale(1, 1), TextXAlignment = MID })
ui.edBack = edBox(edInner, { name = "Back", anchor = Vector2.new(1, 0), pos = UDim2.new(1, -(wDone + wReset + 12), 0, 0), size = UDim2.fromOffset(wBack, 28) })
edIcon(ui.edBack, "chevron", 12, 180, C.text, { Name = "Icon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 11, 0.5, 0) })
edLabel(ui.edBack, "Back", TS_BTN, { Name = "Label", Position = UDim2.fromOffset(29, 0), Size = UDim2.new(1, -40, 1, 0) })

edBottom = Instance.new("Frame")
edBottom.Name = "Tools"
edBottom.Position = UDim2.fromOffset(0, 28)
edBottom.Size = UDim2.new(1, 0, 0, 9 + 1 + 8 + 55)
edBottom.BackgroundTransparency = 1
edBottom.ZIndex = 4
edBottom.ClipsDescendants = true
edBottom.Parent = edInner
local divider = Instance.new("Frame")
divider.Name = "Line"
divider.Position = UDim2.fromOffset(0, 9)
divider.Size = UDim2.new(1, 0, 0, 1)
divider.BackgroundColor3 = C.text
divider.BackgroundTransparency = 0.92
divider.BorderSizePixel = 0
divider.ZIndex = 5
divider.Parent = edBottom
local tools = Instance.new("Frame")
tools.Name = "Row"
tools.Position = UDim2.fromOffset(0, 18)
tools.Size = UDim2.new(1, 0, 0, 55)
tools.BackgroundTransparency = 1
tools.ZIndex = 4
tools.Parent = edBottom

local sizeCol = Instance.new("Frame")
sizeCol.Name = "Size"
sizeCol.Position = UDim2.fromOffset(0, 11)
sizeCol.Size = UDim2.fromOffset(SLIDER_W, 33)
sizeCol.BackgroundTransparency = 1
sizeCol.ZIndex = 4
sizeCol.Parent = tools
edLabel(sizeCol, "Size", TS_SMALL, { Name = "Label", Size = UDim2.new(1, 0, 0, 14), TextTransparency = 0.3, TextYAlignment = Enum.TextYAlignment.Center })
ui.edSize = edLabel(sizeCol, "100%", TS_SMALL, { Name = "Value", Size = UDim2.new(1, 0, 0, 14), TextXAlignment = RIGHT, TextYAlignment = Enum.TextYAlignment.Center })

selectedLayout = function()
	return readLayout()[edit.sel]
end
ui.sizeSlider = makeSlider(sizeCol, {
	name = "SizeSlider",
	pos = UDim2.fromOffset(0, 25),
	size = UDim2.fromOffset(SLIDER_W, 6),
	trackPos = UDim2.fromOffset(0, 0),
	width = SLIDER_W,
	height = 6,
	knob = 16,
	grab = 14,
	min = SIZE_MIN,
	max = SIZE_MAX,
	step = SIZE_STEP,
	value = 100,
	onShow = function(v)
		ui.edSize.Text = v .. "%"
	end,
	onChange = function(v)
		local l = selectedLayout()
		l.size = v
		writeButton(edit.sel, l)
	end,
})
for _, d in ipairs(ui.sizeSlider.holder:GetDescendants()) do
	if d:IsA("GuiObject") then
		d.ZIndex = d.ZIndex + 5
	end
end

local pad = Instance.new("Frame")
pad.Name = "Arrows"
pad.AnchorPoint = Vector2.new(1, 0)
pad.Position = UDim2.new(1, 0, 0, 0)
pad.Size = UDim2.fromOffset(84, 55)
pad.BackgroundTransparency = 1
pad.ZIndex = 4
pad.Parent = tools
for _, a in ipairs({ { "Up", 1, 0, 0, -1, -90 }, { "Left", 0, 1, -1, 0, 180 }, { "Down", 1, 1, 0, 1, 90 }, { "Right", 2, 1, 1, 0, 0 } }) do
	local b = edBox(pad, { name = a[1], pos = UDim2.fromOffset(a[2] * 29, a[3] * 29), size = UDim2.fromOffset(26, 26) })
	edIcon(b, "chevron", 13, a[6], C.text, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	b.Activated:Connect(function()
		if state.dialog then
			return
		end
		clickSound:Play()
		nudgeTo(a[4] * NUDGE, a[5] * NUDGE)
	end)
end

tab = Instance.new("TextButton")
tab.Name = "CollapseTab"
tab.Text = ""
tab.AutoButtonColor = false
tab.AnchorPoint = Vector2.new(0.5, 0)
tab.Position = UDim2.new(0.5, 0, 1, 0)
tab.Size = UDim2.fromOffset(70, 16)
tab.BackgroundTransparency = 1
tab.ClipsDescendants = true
tab.ZIndex = 4
tab.Parent = edPanel
local tabShape = Instance.new("Frame")
tabShape.Name = "Shape"
tabShape.AnchorPoint = Vector2.new(0.5, 0)
tabShape.Position = UDim2.new(0.5, 0, 0, -16)
tabShape.Size = UDim2.fromOffset(50, 32)
tabShape.BackgroundColor3 = C.panel
tabShape.BackgroundTransparency = PANEL_T
tabShape.BorderSizePixel = 0
tabShape.ZIndex = 4
tabShape.Parent = tab
round(tabShape, 12)
if ICONS.editorTab ~= "" then
	tabShape.Visible = false
	local img = Instance.new("ImageLabel")
	img.Name = "ShapeImage"
	img.Size = UDim2.fromScale(1, 1)
	img.BackgroundTransparency = 1
	img.Image = ICONS.editorTab
	img.ImageColor3 = C.panel
	img.ImageTransparency = PANEL_T
	img.ScaleType = Enum.ScaleType.Stretch
	img.ZIndex = 4
	img.Parent = tab
end
ui.tabChevron = edIcon(tab, "chevron", 12, -90, C.text, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
if ICONS.editorChevron ~= "" then
	ui.tabChevron.Image = ICONS.editorChevron
	ui.tabChevron.Rotation = 0
end

end
local BOTTOM_H = 9 + 1 + 8 + 55
local FOLD = TweenInfo.new(0.28, QUINT, OUT)
local function paintCollapse(animated)
	local c = edit.collapsed
	local goals = {
		panel = { Size = UDim2.fromOffset(PANEL_W, c and H_CLOSED or H_OPEN) },
		bottom = { Size = UDim2.new(1, 0, 0, c and 0 or BOTTOM_H) },
		chevron = { Rotation = ICONS.editorChevron ~= "" and (c and 180 or 0) or (c and 90 or -90) },
	}
	if animated then
		edBottom.Visible = true
		TweenService:Create(edPanel, FOLD, goals.panel):Play()
		TweenService:Create(ui.tabChevron, FOLD, goals.chevron):Play()
		local tw = TweenService:Create(edBottom, FOLD, goals.bottom)
		tw.Completed:Connect(function(st)
			if st == Enum.PlaybackState.Completed and edit.collapsed then
				edBottom.Visible = false
			end
		end)
		tw:Play()
	else
		edPanel.Size = goals.panel.Size
		edBottom.Size = goals.bottom.Size
		ui.tabChevron.Rotation = goals.chevron.Rotation
		edBottom.Visible = not c
	end
end
tab.Activated:Connect(function()
	if state.dialog then
		return
	end
	clickSound:Play()
	edit.collapsed = not edit.collapsed
	paintCollapse(true)
end)

local edAlpha = Instance.new("NumberValue")
edAlpha.Value = 1
local edItems = {}
local function edApply(v)
	for inst, b in pairs(edItems) do
		for prop, base in pairs(b) do
			inst[prop] = 1 - (1 - base) * v
		end
	end
end
edAlpha.Changed:Connect(edApply)
local function edCapture()
	edItems = {}
	for _, d in ipairs(editGui:GetDescendants()) do
		local b = nil
		if d:IsA("GuiObject") then
			b = { BackgroundTransparency = d.BackgroundTransparency }
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				b.TextTransparency = d.TextTransparency
			elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
				b.ImageTransparency = d.ImageTransparency
			end
		elseif d:IsA("UIStroke") then
			b = { Transparency = d.Transparency }
		end
		if b then
			edItems[d] = b
		end
	end
end
local function paintDashes(ring, on)
	local t = on and 0 or 0.45
	for _, img in ipairs(ring.dashes) do
		img.ImageColor3 = on and C.accent or C.text
		edItems[img] = { BackgroundTransparency = 1, ImageTransparency = t }
		img.ImageTransparency = 1 - (1 - t) * edAlpha.Value
	end
	if on == ring.moving then
		return
	end
	ring.moving = on
	for _, tw in ipairs(ring.tweens) do
		tw:Cancel()
	end
	ring.tweens = {}
	if ring.round then
		local img = ring.dashes[1]
		if img then
			img.Rotation = 0
			if on then
				local tw = TweenService:Create(img, TweenInfo.new(20, Enum.EasingStyle.Linear, OUT, -1), { Rotation = 360 })
				tw:Play()
				table.insert(ring.tweens, tw)
			end
		end
	else
		for _, strip in ipairs(ring.strips) do
			strip.img.Position = strip.from
			if on then
				local tw = TweenService:Create(strip.img, TweenInfo.new(2.5, Enum.EasingStyle.Linear, OUT, -1), { Position = strip.to })
				tw:Play()
				table.insert(ring.tweens, tw)
			end
		end
	end
end
local function makeDashes(ring, w, h)
	ring.w, ring.h = w, h
	if ring.round and ring.dashes[1] then
		return
	end
	for _, tw in ipairs(ring.tweens) do
		tw:Cancel()
	end
	for _, img in ipairs(ring.dashes) do
		edItems[img] = nil
	end
	for _, c in ipairs(ring.parts) do
		c:Destroy()
	end
	ring.tweens, ring.dashes, ring.parts, ring.strips, ring.moving = {}, {}, {}, {}, false
	local function image(parent, id, props)
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Image = id
		img.ImageColor3 = C.text
		img.ImageTransparency = 0.45
		img.ZIndex = 3
		for k, v in pairs(props) do
			img[k] = v
		end
		img.Parent = parent
		table.insert(ring.dashes, img)
		if parent == ring.frame then
			table.insert(ring.parts, img)
		end
		return img
	end
	if ring.round then
		image(ring.frame, HUD_DASH.HudDashRing, { Name = "Dashes", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) })
		return
	end
	for i, rot in ipairs({ 0, 90, 180, 270 }) do
		local a = Vector2.new((i == 2 or i == 3) and 1 or 0, i >= 3 and 1 or 0)
		image(ring.frame, HUD_DASH.HudDashCorner, { Name = "Corner", AnchorPoint = a, Position = UDim2.fromScale(a.X, a.Y), Size = UDim2.fromOffset(8, 8), Rotation = rot })
	end
	for _, e in ipairs({
		{ Vector2.new(0, 0), UDim2.fromOffset(8, 0), false, 1 },
		{ Vector2.new(1, 0), UDim2.new(1, 0, 0, 8), true, 1 },
		{ Vector2.new(0, 1), UDim2.new(0, 8, 1, 0), false, -1 },
		{ Vector2.new(0, 0), UDim2.fromOffset(0, 8), true, -1 },
	}) do
		local vertical = e[3]
		local span = (vertical and h or w) - 16
		if span > 0.5 then
			local p = span / math.max(1, math.floor(span / 8 + 0.5))
			local holder = Instance.new("Frame")
			holder.Name = "Edge"
			holder.AnchorPoint = e[1]
			holder.Position = e[2]
			holder.Size = vertical and UDim2.fromOffset(2, span) or UDim2.fromOffset(span, 2)
			holder.BackgroundTransparency = 1
			holder.ClipsDescendants = true
			holder.ZIndex = 3
			holder.Parent = ring.frame
			table.insert(ring.parts, holder)
			local from, to
			if vertical then
				from, to = UDim2.new(0.5, 0, 0, (span - p) / 2), UDim2.new(0.5, 0, 0, (span + p) / 2)
			else
				from, to = UDim2.fromOffset(-p, 0), UDim2.fromOffset(0, 0)
			end
			if e[4] < 0 then
				from, to = to, from
			end
			local img = image(holder, HUD_DASH.HudDashTile, {
				Name = "Dashes",
				AnchorPoint = vertical and Vector2.new(0.5, 0.5) or Vector2.zero,
				Position = from,
				Size = UDim2.fromOffset(span + p, 2),
				Rotation = vertical and 90 or 0,
				ScaleType = Enum.ScaleType.Tile,
				TileSize = UDim2.fromOffset(p, 2),
			})
			table.insert(ring.strips, { img = img, from = from, to = to })
		end
	end
end
local function makeRing(name)
	local f = Instance.new("TextButton")
	f.Name = name
	f.Text = ""
	f.AutoButtonColor = false
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundColor3 = C.accent
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.ZIndex = 3
	f.Parent = ringLayer
	local ring = { frame = f, dashes = {}, parts = {}, strips = {}, tweens = {}, moving = false, w = 0, h = 0, round = EDIT_ITEMS[name].round == true }
	f.Activated:Connect(function()
		if state.dialog or edit.sel == name then
			return
		end
		clickSound:Play()
		edit.sel = name
		edit.paintSelection()
	end)
	return ring
end
for _, name in ipairs(EDIT_BUTTONS) do
	edit.rings[name] = makeRing(name)
end
local edTween
local function edFade(to, info)
	if edTween then
		edTween:Cancel()
	end
	edTween = TweenService:Create(edAlpha, info, { Value = to })
	edTween:Play()
	return edTween
end
local ED_Y = 10

function edit.paintSelection()
	ui.edName.Text = EDIT_ITEMS[edit.sel].label
	ui.sizeSlider.set(selectedLayout().size)
	for name, ring in pairs(edit.rings) do
		paintDashes(ring, name == edit.sel)
	end
end
function edit.clampItem(name, b)
	if not b or (edit.clampAt[name] or 0) > os.clock() then
		return
	end
	local lo, hi = b[1] - b[2] / 2, b[1] + b[2] / 2
	local function fix(l, h, gl, gh)
		if h - l > gh - gl then
			return 0
		end
		local f = l < gl and gl - l or h > gh and gh - h or 0
		return f > 0 and math.ceil(f) or f < 0 and -math.ceil(-f) or 0
	end
	local fx, fy = fix(lo.X, hi.X, b[3].X, b[4].X), fix(lo.Y, hi.Y, b[3].Y, b[4].Y)
	if fx == 0 and fy == 0 then
		return
	end
	edit.clampAt[name] = os.clock() + 0.3
	local l = readLayout()[name]
	l.x = l.x + fx
	l.y = l.y + fy
	writeButton(name, l)
end
local function trackRings()
	local all = {}
	for name in pairs(edit.rings) do
		if EDIT_ITEMS[name].page == edit.page then
			local center, size, glo, ghi = edit.bounds(name)
			if center then
				all[name] = { center, size, glo, ghi }
			end
		end
	end
	local view = editGui.AbsoluteSize
	for name, ring in pairs(edit.rings) do
		local b = all[name]
		if b then
			local item = EDIT_ITEMS[name]
			local center, size = b[1], b[2]
			local w, h
			if ring.round then
				w = math.max(size.X, size.Y) + 8
				h = w
				center = Vector2.new(math.clamp(center.X, w / 2, math.max(w / 2, view.X - w / 2)), math.clamp(center.Y, h / 2, math.max(h / 2, view.Y - h / 2)))
			else
				local px, py = item.pad[1], item.pad[2]
				local l, t, r, d = px, py, px, py
				local o = item.face and all[item.face]
				if o then
					local dx, dy = o[1].X - center.X, o[1].Y - center.Y
					local gx = math.abs(dx) - (size.X + o[2].X) / 2
					local gy = math.abs(dy) - (size.Y + o[2].Y) / 2
					if gx >= gy and gx < px * 2 then
						if dx > 0 then
							r = 1
						else
							l = 1
						end
					elseif gy > gx and gy < py * 2 then
						if dy > 0 then
							d = 1
						else
							t = 1
						end
					end
				end
				local lo = (center - size / 2 - Vector2.new(l, t)):Max(Vector2.zero)
				local hi = (center + size / 2 + Vector2.new(r, d)):Min(view)
				center, w, h = (lo + hi) / 2, hi.X - lo.X, hi.Y - lo.Y
			end
			ring.frame.Visible = w > 0 and h > 0
			ring.frame.Position = UDim2.fromOffset(center.X, center.Y)
			ring.frame.Size = UDim2.fromOffset(w, h)
			if math.abs(ring.w - w) > 0.5 or math.abs(ring.h - h) > 0.5 then
				makeDashes(ring, w, h)
				paintDashes(ring, name == edit.sel)
			end
		else
			ring.frame.Visible = false
		end
	end
end
nudgeTo = function(dx, dy)
	local name = edit.sel
	local function over()
		local center, size, glo, ghi = edit.bounds(name)
		if not center then
			return 0
		end
		local lo, hi = center - size / 2, center + size / 2
		return math.max(0, glo.X - lo.X) + math.max(0, glo.Y - lo.Y) + math.max(0, hi.X - ghi.X) + math.max(0, hi.Y - ghi.Y)
	end
	local before = over()
	local l = selectedLayout()
	local old = { x = l.x, y = l.y, size = l.size }
	l.x = l.x + dx
	l.y = l.y + dy
	writeButton(name, l)
	task.delay(0.05, function()
		if over() > before + 0.5 then
			local cur = readLayout()[name]
			if cur.x == old.x + dx and cur.y == old.y + dy then
				writeButton(name, old)
			end
		end
	end)
end

local function setButtonsLocked(locked)
	local mg = mobileGui()
	if not mg then
		return
	end
	for _, name in ipairs(EDIT_BUTTONS) do
		local b = mg:FindFirstChild(name)
		if b then
			pcall(function()
				b.Interactable = not locked
			end)
			b.Active = not locked
		end
	end
end

local function closeEditor()
	if busy or not state.editing then
		return
	end
	busy = true
	edit.preview(false)
	edCapture()
	edAlpha.Value = 1
	edFade(0, TweenInfo.new(ANIM.pageOut, QUAD, IN))
	TweenService:Create(edPanel, TweenInfo.new(ANIM.pageOut, QUAD, IN), { Position = UDim2.new(0.5, 0, 0, ED_Y - ANIM.pageLift) }):Play()
	task.wait(ANIM.pageOut)
	editGui.Enabled = false
	for _, ring in pairs(edit.rings) do
		paintDashes(ring, false)
	end
	edAlpha.Value = 1
	edApply(1)
	edPanel.Position = UDim2.new(0.5, 0, 0, ED_Y)
	if edit.conn then
		edit.conn:Disconnect()
		edit.conn = nil
	end
	setButtonsLocked(false)
	state.editing = false
	gearGui.Enabled = true
	local plist = playerGui:FindFirstChild("HorizonPlayerList")
	if plist then
		plist.Enabled = true
	end
	busy = false
	openSettings()
end
openEditor = function()
	if state.editing or busy then
		return
	end
	state.editing = true
	setButtonsLocked(true)
	local plist = playerGui:FindFirstChild("HorizonPlayerList")
	if plist then
		plist.Enabled = false
	end
	if state.open then
		closeSettings()
	end
	busy = true
	gearGui.Enabled = false
	edit.snapshot = readLayout()
	edit.sel = "Jump"
	edit.page = "Buttons"
	edit.collapsed = false
	paintCollapse()
	edApply(1)
	edit.paintPage(false)
	editGui.Enabled = true
	trackRings()
	edit.paintSelection()
	edit.conn = RunService.RenderStepped:Connect(trackRings)
	edCapture()
	edAlpha.Value = 0
	edApply(0)
	edPanel.Position = UDim2.new(0.5, 0, 0, ED_Y - ANIM.pageRise)
	edFade(1, TweenInfo.new(ANIM.pageIn, QUAD, OUT))
	TweenService:Create(edPanel, TweenInfo.new(ANIM.pageIn, QUINT, OUT), { Position = UDim2.new(0.5, 0, 0, ED_Y) }):Play()
	busy = false
end
function edit.setPage(page)
	edit.page = page
	for _, name in ipairs(EDIT_BUTTONS) do
		if EDIT_ITEMS[name].page == page then
			edit.sel = name
			break
		end
	end
	edit.preview(page == "Raft")
	edit.paintPage(true)
	trackRings()
	edit.paintSelection()
end
ui.edDone.Activated:Connect(function()
	if state.dialog then
		return
	end
	clickSound:Play()
	saveLayout()
	closeEditor()
end)
ui.edBack.Activated:Connect(function()
	if state.dialog then
		return
	end
	clickSound:Play()
	if layoutChanged() then
		openDialog("save")
	else
		closeEditor()
	end
end)
ui.edReset.Activated:Connect(function()
	if state.dialog then
		return
	end
	clickSound:Play()
	openDialog("reset")
end)

local function answer(yes)
	local kind = state.dialog
	if not kind then
		return
	end
	closeDialog()
	if kind == "perf" then
		local apply = perfPending
		perfPending = nil
		if yes and apply then
			apply()
		end
		return
	end
	if kind == "lobby" then
		if yes then
			task.spawn(closeSettings)
			local travel = playerGui:FindFirstChild("HorizonTravelScreen")
			local back = travel and travel:FindFirstChild("Return")
			if back then
				back:Fire()
			end
		end
	elseif kind == "reset" then
		if yes then
			local lay = {}
			for _, name in ipairs(EDIT_BUTTONS) do
				lay[name] = { x = 0, y = 0, size = 100 }
			end
			writeLayout(lay)
			edit.paintSelection()
		end
	elseif kind == "save" then
		if yes then
			saveLayout()
		else
			writeLayout(edit.snapshot)
		end
		closeEditor()
	end
end
onClick(ui.dlgCancel, function()
	answer(false)
end)
onClick(ui.dlgOk, function()
	answer(true)
end)
onClick(dlgDim, function()
	local kind = state.dialog
	if not kind then
		return
	end
	closeDialog()
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.Escape then
		if state.dialog then
			closeDialog()
		elseif state.open then
			task.spawn(closeSettings)
		end
		return
	end
	if processed or input.KeyCode ~= Enum.KeyCode.P then
		return
	end
	if state.editing or state.dialog or busy then
		return
	end
	if state.open then
		task.spawn(closeSettings)
	else
		openSettings()
	end
end)

for _, c in pairs(canvases) do
	c[3]:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
end
layout()
paintNav(0)

task.spawn(function()
	local list = {}
	for _, id in pairs(ICONS) do
		local img = Instance.new("ImageLabel")
		img.Image = id
		table.insert(list, img)
	end
	table.insert(list, clickSound)
	pcall(ContentProvider.PreloadAsync, ContentProvider, list)
end)
