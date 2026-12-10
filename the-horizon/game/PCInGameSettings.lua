local function runConsoleSettings()
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local function usePadMenu()
	local player = Players.LocalPlayer
	local pad = player:GetAttribute("HorizonSettingsPad")
	if type(pad) ~= "boolean" then
		local ok, preferred = pcall(function()
			return UserInputService.PreferredInput
		end)
		if ok and preferred then
			pad = preferred == Enum.PreferredInput.Gamepad
		else
			pad = UserInputService.GamepadEnabled and not UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		end
		player:SetAttribute("HorizonSettingsPad", pad)
	end
	return pad
end
if not usePadMenu() then
	return
end
local HorizonSettings = require(ReplicatedStorage:WaitForChild("HorizonSettings"))

local ICONS = {
	display = "rbxassetid://87416244203700",
	hud = "rbxassetid://93361219046437",
	controls = "rbxassetid://130638751737176",
	lobby = "rbxassetid://84917143654767",
	back = "rbxassetid://111560708284255",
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
local NAV_W, CONTENT_W, PANEL_GAP = 264, 680, 20
local MENU_W = NAV_W + PANEL_GAP + CONTENT_W
local SAFE = 0.05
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
	padsens = 5,
	padinvert = false,
	sprint = "Toggle",
	crouch = "Toggle",
}

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
for _, name in ipairs({ "HorizonConsoleSettings", "HorizonConsoleSettingsPopup" }) do
	local old = playerGui:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end
do
local oldBlur = Lighting:FindFirstChild("HorizonConsoleSettingsBlur")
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
local gui = makeGui("HorizonConsoleSettings", 20, true)
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)
pcall(function()
	gui.ClipToDeviceSafeArea = false
end)
gui.Parent = playerGui
clickSound.Parent = gui
local popGui = makeGui("HorizonConsoleSettingsPopup", 40, true)
pcall(function()
	popGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)
pcall(function()
	popGui.ClipToDeviceSafeArea = false
end)
popGui.Parent = playerGui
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
		local mx, my = vp.X * SAFE, vp.Y * SAFE
		local top = math.max(my, GuiService:GetGuiInset().Y + 8)
		local availW, availH = vp.X - mx * 2, vp.Y - top - my
		local s = math.max(math.min(availW / MENU_W, availH / PANEL_H), 0.2)
		if c[4] then
			c[1].Position = UDim2.fromScale(0.5, 0.5)
			c[1].Size = UDim2.fromOffset(0, 0)
		else
			local y = top + (availH - PANEL_H * s) / 2 - PANEL_Y * s
			c[1].Position = UDim2.fromOffset(vp.X / 2, math.floor(y + 0.5) + 360 * s)
			c[1].Size = UDim2.fromOffset(vp.X / s, 720)
		end
		c[2].Scale = s
	end
end

local ui = { sliders = setmetatable({}, { __mode = "k" }), sub = nil }
local state = {
	open = false,
	tab = "Display",
	dialog = nil,
	pad = true,
	built = false,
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
local nav = frame(navHolder, { Name = "MenuPanel", Position = UDim2.new(0.5, -MENU_W / 2, 0, PANEL_Y), Size = UDim2.fromOffset(NAV_W, PANEL_H), BackgroundTransparency = PANEL_T, BackgroundColor3 = C.panel })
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
	Controller = navTab(3, "controls", "Controller"),
}
ui.tabOrder = { "Display", "HUD", "Controller" }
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
local content = frame(pageHolder, { Name = "ContentPanel", Position = UDim2.new(0.5, -MENU_W / 2 + NAV_W + PANEL_GAP, 0, PANEL_Y), Size = UDim2.fromOffset(CONTENT_W, PANEL_H), BackgroundTransparency = PANEL_T, BackgroundColor3 = C.panel })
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
	function s.nudge(dir)
		local v = math.clamp(s.value + dir * (o.step or 1), o.min, o.max)
		if v ~= s.value then
			s.value = v
			glideTo(toP(v))
			if o.onShow then
				o.onShow(v)
			end
			o.onChange(v)
		end
	end
	hit.NextSelectionLeft = hit
	hit.NextSelectionRight = hit
	ui.sliders[hit] = s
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
local function makeSwitch(parent, key, onChange)
	local seg
	seg = makeSegment(parent, { "Off", "On" }, function()
		return values[key] and 2 or 1
	end, function(i)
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

local function makeIconButton(parent, label, iconName, o, fn)
	local box = frame(parent, { Name = label .. "Button", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0, 34.4), Size = UDim2.fromOffset(o.width + SEG_PAD * 2, SEG_H) })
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
	if ICONS[iconName] and ICONS[iconName] ~= "" then
		icon(b, iconName, o.iconSize, C.dark, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, o.iconX, 0.5, 0) })
		text(b, label, SEG_TS, { Name = "Label", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, o.textX, 0.5, 0), Size = UDim2.new(1, -o.textX, 1, 0), TextColor3 = C.dark })
	else
		text(b, label, SEG_TS, { Name = "Label", Size = UDim2.fromScale(1, 1), TextXAlignment = MID, TextColor3 = C.dark })
	end
	onClick(b, fn)
	return box
end

local function applySetting(key, value)
	HorizonSettings.set(key, value)
end

local ROWS = {
	Display = {
		{ "fov", "Field of view", "How much you can see", "slider", 80, 90 },
		{ "names", "Player names", "Names above other players", "switch" },
		{ "bubbles", "Chat bubbles", "Chat above players heads", "switch" },
	},
	HUD = {
		{ "hit", "Hit marker", "Shows when your hit lands", "switch" },
		{ "dmg", "Damage numbers", "Shows how much damage you did", "switch" },
		{ "feed", "Item feed", "Shows what you pick up", "switch" },
		{ "fps", "Show FPS / ping", "Shows how smooth the game runs", "switch" },
		{ "hidehud", "Hide HUD", "Hides everything on your screen", "switch" },
	},
	Controller = {
		{ "padsens", "Camera sensitivity", "How fast the right stick turns", "slider", 1, 20 },
		{ "padinvert", "Invert look up/down", "Push the right stick up to look down", "switch" },
		{ "sprint", "Sprint", "Press once, or keep holding", "choice", { "Toggle", "Hold" } },
		{ "crouch", "Crouch", "Press once, or keep holding", "choice", { "Toggle", "Hold" } },
		{ "padbinds", "Controller buttons", "Choose which button does what", "button", "Change" },
		{ "padlayout", "Controller layout", "See which button does what", "button", "Show" },
	},
}
local SIDE_W = { switch = 170, slider = 320, choice = 200, button = 150 }

local tabGroups = {}
local function buildTabs()
	local keep = building
	for name, rows in pairs(ROWS) do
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
			local side = SIDE_W[kind] or 330
			text(r, title, 30, { Name = "Title", Position = UDim2.fromOffset(0, 9.2), Size = UDim2.new(1, -side, 0, 30) })
			text(r, sub, 23, { Name = "Sub", Position = UDim2.fromOffset(0, 35.5), Size = UDim2.new(1, -side, 0, 23), TextTransparency = 0.3 })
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
				local which = key == "padbinds" and "binds" or "layout"
				local box = makeIconButton(r, row[5], "", { width = math.max(107, math.ceil(textWidth(row[5], SEG_TS)) + 48) }, function()
					task.spawn(ui.subOpen, which)
				end)
				ui.subFrom = ui.subFrom or {}
				ui.subFrom[which] = box:FindFirstChild("Pill")
			end
		end
		tabGroups[name] = g
	end
	building = keep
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
blur.Name = "HorizonConsoleSettingsBlur"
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
	if not state.built then
		state.built = true
		buildTabs()
		ui.padPrep(content)
	end
	for name, g in pairs(tabGroups) do
		showTab(g, name == state.tab)
	end
	paintNav(0)
end
local function openSettings()
	if state.open or busy then
		return
	end
	state.open = true
	Players.LocalPlayer:SetAttribute("OpenUI", "Settings")
	setupTabs()
	fade(dimG, 1, ANIM.dimIn, QUAD, OUT)
	setBlur(true, ANIM.blurIn)
	panelsIn()
	ui.padOpened()
end
local function closeSettings()
	if not state.open or busy then
		return
	end
	busy = true
	ui.padClosed()
	pageSeq = pageSeq + 1
	fade(navG, 0, ANIM.pageOut, QUAD, IN)
	fade(pageG, 0, ANIM.pageOut, QUAD, IN)
	slide(navHolder, UDim2.fromOffset(0, -ANIM.pageLift), ANIM.pageOut, QUAD, IN)
	slide(pageHolder, UDim2.fromOffset(0, -ANIM.pageLift), ANIM.pageOut, QUAD, IN)
	fade(dimG, 0, ANIM.dimOut, QUAD, IN)
	setBlur(false, ANIM.pageOut)
	if ui.sub then
		ui.subFadeOut()
	end
	task.wait(ANIM.pageOut)
	state.open = false
	busy = false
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
	if busy or state.tab == name or not state.open or not tabGroups[name] then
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
local box = buildConfirm({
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
local dlg = box.card
dlgG.root = dlg
ui.dlgCancel = box.cancel
ui.dlgOk = box.ok
building = nil

local DIALOGS = {
	lobby = { title = "Return to lobby?", text = "Your world is saved. You can come back any time.", no = "Cancel", yes = "Leave" },
	padReset = { title = "Reset controller buttons?", text = "All buttons go back to default.", no = "Cancel", yes = "Reset" },
}
local function openDialog(kind)
	local info = DIALOGS[kind]
	state.dialog = kind
	box.set({ title = info.title, note = info.text, no = info.no, yes = info.yes })
	dlg.Position = UDim2.new(0.5, 0, 0.5, -ANIM.popRise)
	fade(dlgDimG, 1, ANIM.dimIn, QUAD, OUT)
	fade(dlgG, 1, ANIM.popIn, QUINT, OUT)
	slide(dlg, UDim2.fromScale(0.5, 0.5), ANIM.popIn, QUINT, OUT)
	state.dialogFrom = GuiService.SelectedObject
	GuiService.SelectedObject = box.cancel.Visible and box.cancel or box.ok
end
local function closeDialog()
	if not state.dialog then
		return
	end
	state.dialog = nil
	fade(dlgDimG, 0, ANIM.popOut, QUAD, IN)
	fade(dlgG, 0, ANIM.popOut, QUAD, IN)
	local from = state.dialogFrom
	state.dialogFrom = nil
	local sel = GuiService.SelectedObject
	if sel and sel:IsDescendantOf(popGui) or (not sel and from) then
		if state.open and from and from:IsDescendantOf(gui) then
			ui.padSelect(from)
		else
			GuiService.SelectedObject = nil
		end
	end
end
onClick(box.close, function()
	closeDialog()
end)
onClick(ui.lobby, function()
	openDialog("lobby")
end)

local function answer(yes)
	local kind = state.dialog
	if not kind then
		return
	end
	closeDialog()
	if kind == "lobby" and yes then
		task.spawn(closeSettings)
		local travel = playerGui:FindFirstChild("HorizonTravelScreen")
		local back = travel and travel:FindFirstChild("Return")
		if back then
			back:Fire()
		end
	elseif kind == "padReset" and yes then
		HorizonSettings.resetPadBinds()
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

do
	local ContextActionService = game:GetService("ContextActionService")
	local PRIORITY = Enum.ContextActionPriority.High.Value + 200
	local K = Enum.KeyCode
	local MENU_KEYS = { K.ButtonB, K.ButtonL1, K.ButtonR1, K.ButtonX, K.ButtonY, K.ButtonL2, K.ButtonR2, K.ButtonL3, K.ButtonR3 }
	local PAD_KEYS = { K.ButtonA, K.ButtonB, K.ButtonX, K.ButtonY, K.ButtonL1, K.ButtonR1, K.ButtonL2, K.ButtonR2, K.ButtonL3, K.ButtonR3, K.ButtonSelect, K.DPadUp, K.DPadDown, K.DPadLeft, K.DPadRight }
	local MENU_FIXED = { [K.ButtonA] = true, [K.ButtonB] = true, [K.ButtonL1] = true, [K.ButtonR1] = true, [K.DPadUp] = true, [K.DPadDown] = true, [K.DPadLeft] = true, [K.DPadRight] = true }
	local ACTIONS = {
		{ "Jump", "Jump" },
		{ "Crouch", "Crouch" },
		{ "Sprint", "Sprint" },
		{ "Interact", "Use / interact" },
		{ "Inventory", "Inventory" },
		{ "Attack", "Attack / use" },
		{ "Aim", "Aim" },
		{ "PrevItem", "Previous item" },
		{ "NextItem", "Next item" },
		{ "PutAway", "Put item away" },
		{ "Settings", "Settings" },
	}
	local GAME_ROWS = {
		{ "Move", { "Thumbstick1" } },
		{ "Look", { "Thumbstick2" } },
		{ "Jump", { "@Jump" } },
		{ "Crouch", { "@Crouch" } },
		{ "Sprint", { "@Sprint" } },
		{ "Use / interact", { "@Interact" } },
		{ "Inventory", { "@Inventory" } },
		{ "Previous / next item", { "@PrevItem", "@NextItem" } },
		{ "Put item away", { "@PutAway" } },
		{ "Attack / use / draw bow", { "@Attack" } },
		{ "Aim", { "@Aim" } },
		{ "Settings", { "@Settings" } },
	}
	local MENU_ROWS = {
		{ "Move", { "DPad", "Thumbstick1" } },
		{ "Select", { "ButtonA" } },
		{ "Back", { "ButtonB" } },
		{ "Switch tabs", { "ButtonL1", "ButtonR1" } },
	}
	local SHORT = {
		Thumbstick1 = "LS", Thumbstick2 = "RS", ButtonA = "A", ButtonB = "B", ButtonX = "X", ButtonY = "Y",
		ButtonL1 = "LB", ButtonR1 = "RB", ButtonL2 = "LT", ButtonR2 = "RT", ButtonL3 = "L3", ButtonR3 = "R3",
		ButtonSelect = "View", DPad = "D-pad", DPadUp = "Up", DPadDown = "Down", DPadLeft = "Left", DPadRight = "Right",
	}
	local W, ROW, KEYS_W, GLYPH, CHIP_TS = MENU_W, 42, 128, 34, 20
	local COL_W = (W - 72) / 2
	local WAIT = 5
	local WAIT_TS = 24

	local selImg = Instance.new("Frame")
	selImg.Name = "PadSelection"
	selImg.BackgroundTransparency = 1
	selImg.Size = UDim2.fromScale(1, 1)
	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.BackgroundTransparency = 1
	ring.Position = UDim2.fromOffset(-5, -5)
	ring.Size = UDim2.new(1, 10, 1, 10)
	ring.Parent = selImg
	round(ring, 15)
	local ringStroke = Instance.new("UIStroke")
	ringStroke.Color = C.accent
	ringStroke.Thickness = 3
	ringStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ringStroke.Parent = ring
	local noSelect = { [dim] = true, [dlgDim] = true }
	function ui.padPrep(root)
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("GuiButton") then
				if noSelect[d] then
					d.Selectable = false
				else
					d.Selectable = true
					d.SelectionImageObject = selImg
				end
			end
		end
	end
	pcall(function()
		for _, f in ipairs({ canvas, dlg }) do
			f.SelectionGroup = true
			f.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
			f.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
			f.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
			f.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
		end
	end)

	local function ours(obj)
		return obj ~= nil and (obj:IsDescendantOf(gui) or obj:IsDescendantOf(popGui))
	end
	function ui.padSelect(obj)
		GuiService.SelectedObject = obj
		task.defer(function()
			if state.open and not busy and GuiService.SelectedObject == nil and obj.Parent then
				GuiService.SelectedObject = obj
			end
		end)
	end

	local glyphs = {}
	local function glyph(parent, keyName, order)
		local f = frame(parent, { Name = keyName, Size = UDim2.fromOffset(GLYPH, GLYPH), LayoutOrder = order })
		local img = new("ImageLabel", { Parent = f, Name = "Icon", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Image = "" })
		local chip = text(f, SHORT[keyName] or keyName, CHIP_TS, { Name = "Chip", Size = UDim2.fromScale(1, 1), TextXAlignment = MID, BackgroundColor3 = C.white, BackgroundTransparency = 0.9, Visible = false })
		round(chip, 8)
		local g = { f = f, img = img, chip = chip }
		if keyName:sub(1, 1) == "@" then
			g.bind = keyName:sub(2)
		elseif keyName == "DPad" then
			g.kc = K.DPadUp
		else
			g.kc = K[keyName]
		end
		table.insert(glyphs, g)
		return g
	end
	local function refreshGlyphs()
		for _, g in ipairs(glyphs) do
			if g.bind then
				g.kc = HorizonSettings.padBind(g.bind) or HorizonSettings.PAD_BIND_DEFAULTS[g.bind]
				g.chip.Text = SHORT[g.kc.Name] or g.kc.Name
			end
			local image = ""
			pcall(function()
				local r = UserInputService:GetImageForKeyCode(g.kc)
				if type(r) == "string" then
					image = r
				end
			end)
			g.img.Image = image
			g.img.Visible = image ~= ""
			g.chip.Visible = image == ""
			g.f.Size = UDim2.fromOffset(image ~= "" and GLYPH or math.max(GLYPH, math.ceil(textWidth(g.chip.Text, CHIP_TS)) + 16), GLYPH)
		end
	end

	local subs = {}
	local function subPanel(name, title, subText, closeLabel)
		local g = newGroup(nil)
		building = g
		local holder = frame(canvas, { Name = name, Size = UDim2.fromScale(1, 1), Visible = false })
		g.root = holder
		local panel = frame(holder, { Name = name .. "Panel", Position = UDim2.new(0.5, -W / 2, 0, PANEL_Y), Size = UDim2.fromOffset(W, PANEL_H), BackgroundTransparency = PANEL_T, BackgroundColor3 = C.panel })
		round(panel, 14)
		text(panel, title, 41, { Name = "Title", Position = UDim2.fromOffset(24, 14.6), Size = UDim2.fromOffset(560, 41) })
		text(panel, subText, 23, { Name = "Sub", Position = UDim2.fromOffset(24, 49.7), Size = UDim2.fromOffset(560, 23), TextTransparency = 0.3 })
		local closeW = math.ceil(54 + textWidth(closeLabel, 28) + 22)
		local closeBtn = button(panel, { name = "CloseButton", pos = UDim2.fromOffset(W - 24 - closeW, 19), size = UDim2.fromOffset(closeW, 50), bgT = 0.93, strokeT = 0.86 })
		local closeKey = frame(closeBtn, { Name = "Keys", Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(40, GLYPH) })
		glyph(closeKey, "ButtonB", 1)
		text(closeBtn, closeLabel, 28, { Name = "Label", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 54, 0.5, 0), Size = UDim2.new(1, -54, 0, 28) })
		local sp = { group = g, holder = holder, panel = panel, close = closeBtn, closeW = closeW }
		onClick(closeBtn, function()
			task.spawn(ui.subClose)
		end)
		return sp
	end
	local function section(panel, title, y)
		text(panel, title, 27, { Name = title, Position = UDim2.fromOffset(24, y), Size = UDim2.fromOffset(W - 48, 30), TextColor3 = C.accent })
	end
	local function entries(panel, list, perCol, top)
		for i, item in ipairs(list) do
			local col = math.floor((i - 1) / perCol)
			local row = frame(panel, { Name = item[1], Position = UDim2.fromOffset(24 + col * (COL_W + 24), top + ((i - 1) % perCol) * ROW), Size = UDim2.fromOffset(COL_W, ROW) })
			frame(row, { Name = "Line", Size = UDim2.new(1, 0, 0, 1), BackgroundTransparency = 0.9, BackgroundColor3 = C.text })
			local keysF = frame(row, { Name = "Keys", Position = UDim2.fromOffset(0, 1), Size = UDim2.new(0, KEYS_W, 1, -1) })
			local lay = Instance.new("UIListLayout")
			lay.FillDirection = Enum.FillDirection.Horizontal
			lay.VerticalAlignment = Enum.VerticalAlignment.Center
			lay.SortOrder = Enum.SortOrder.LayoutOrder
			lay.Padding = UDim.new(0, 6)
			lay.Parent = keysF
			for k, keyName in ipairs(item[2]) do
				if k > 1 then
					text(keysF, "/", 24, { Name = "Or", Size = UDim2.fromOffset(8, GLYPH), TextXAlignment = MID, TextTransparency = 0.4, LayoutOrder = k * 2 - 1 })
				end
				glyph(keysF, keyName, k * 2)
			end
			text(row, item[1], 27, { Name = "Label", Position = UDim2.fromOffset(KEYS_W + 10, 1), Size = UDim2.new(1, -KEYS_W - 10, 1, -1) })
		end
	end

	do
		local sp = subPanel("ControllerLayout", "Controller layout", "What each button does", "Close")
		section(sp.panel, "In game", 84)
		entries(sp.panel, GAME_ROWS, 6, 120)
		section(sp.panel, "In menus (always the same)", 386)
		entries(sp.panel, MENU_ROWS, 2, 422)
		subs.layout = sp
	end

	local rb = { listening = nil, token = 0, cooldown = 0, deadline = 0, rows = {} }
	local waitW = math.ceil(textWidth("Press a button... " .. WAIT, WAIT_TS)) + 28
	local function paintBind(id, time)
		local r = rb.rows[id]
		local on = rb.listening == id
		r.wait.Visible = on
		r.glyph.f.Visible = not on
		r.btn.Size = UDim2.fromOffset(on and waitW or 120, 44)
		setLook(r.btn, { BackgroundColor3 = on and C.accent or C.white, BackgroundTransparency = on and 0 or 0.93 }, time)
		setBorder(r.btn, r.stroke, on and C.accent or C.text, on and 0 or 0.8, time)
	end
	local function stopListening()
		local id = rb.listening
		if not id then
			return
		end
		rb.listening = nil
		rb.cooldown = os.clock()
		ContextActionService:UnbindAction("HorizonPadRebindListen")
		refreshGlyphs()
		paintBind(id, ANIM.select)
		if state.open and ui.sub == "binds" and not state.dialog then
			ui.padSelect(rb.rows[id].btn)
		end
	end
	local function listen(id)
		if rb.listening or busy or state.dialog or ui.sub ~= "binds" or os.clock() - rb.cooldown < 0.3 then
			return
		end
		rb.listening = id
		rb.deadline = os.clock() + WAIT
		rb.token = rb.token + 1
		local token = rb.token
		local started = os.clock()
		local r = rb.rows[id]
		r.wait.Text = "Press a button... " .. WAIT
		paintBind(id, ANIM.select)
		ContextActionService:BindActionAtPriority("HorizonPadRebindListen", function(_, inputState, input)
			if inputState == Enum.UserInputState.Begin and rb.listening == id and os.clock() - started > 0.1 and HorizonSettings.isPadKey(input.KeyCode) then
				HorizonSettings.setPadBind(id, input.KeyCode)
				clickSound:Play()
				stopListening()
			end
			return Enum.ContextActionResult.Sink
		end, false, PRIORITY + 10, table.unpack(PAD_KEYS))
		task.spawn(function()
			while rb.listening == id and rb.token == token do
				local left = rb.deadline - os.clock()
				if left <= 0 then
					stopListening()
					break
				end
				r.wait.Text = "Press a button... " .. math.ceil(left)
				task.wait(0.1)
			end
		end)
	end
	ui.listen = listen
	do
		local sp = subPanel("ControllerButtons", "Controller buttons", "Pick an action and press A, then press the new button", "Back")
		local resetW = math.ceil(textWidth("Reset to defaults", 28)) + 40
		local reset = button(sp.panel, { name = "ResetButton", pos = UDim2.fromOffset(W - 24 - sp.closeW - 12 - resetW, 19), size = UDim2.fromOffset(resetW, 50), bgT = 0.93, strokeT = 0.86 })
		text(reset, "Reset to defaults", 28, { Name = "Label", Size = UDim2.fromScale(1, 1), TextXAlignment = MID })
		onClick(reset, function()
			if not state.dialog and not rb.listening then
				openDialog("padReset")
			end
		end)
		local BROW, BTOP, PER = 56, 92, 6
		for i, a in ipairs(ACTIONS) do
			local col = math.floor((i - 1) / PER)
			local row = frame(sp.panel, { Name = a[1], Position = UDim2.fromOffset(24 + col * (COL_W + 24), BTOP + ((i - 1) % PER) * BROW), Size = UDim2.fromOffset(COL_W, BROW) })
			frame(row, { Name = "Line", Size = UDim2.new(1, 0, 0, 1), BackgroundTransparency = 0.9, BackgroundColor3 = C.text })
			text(row, a[2], 27, { Name = "Label", Position = UDim2.fromOffset(0, 1), Size = UDim2.new(1, -140, 1, -1) })
			local b, st = button(row, { name = "Key", anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, 0, 0.5, 0), size = UDim2.fromOffset(120, 44), r = 10, bgT = 0.93, strokeT = 0.8 })
			local g = glyph(b, "@" .. a[1], 1)
			g.f.AnchorPoint = Vector2.new(0.5, 0.5)
			g.f.Position = UDim2.fromScale(0.5, 0.5)
			local w = text(b, "", WAIT_TS, { Name = "Wait", Size = UDim2.fromScale(1, 1), TextXAlignment = MID, TextColor3 = C.dark, Visible = false })
			rb.rows[a[1]] = { btn = b, stroke = st, glyph = g, wait = w }
			onClick(b, function()
				listen(a[1])
			end, function()
				return not rb.listening and not state.dialog and os.clock() - rb.cooldown >= 0.3
			end)
			if i == 1 then
				sp.first = b
			end
		end
		text(sp.panel, "Waits " .. WAIT .. " seconds for a button. D-pad, A, B, LB and RB always work the same in menus.", 23, { Name = "Hint", Position = UDim2.fromOffset(24, BTOP + PER * BROW + 16), Size = UDim2.fromOffset(W - 48, 23), TextTransparency = 0.3 })
		subs.binds = sp
	end
	building = nil
	refreshGlyphs()

	function ui.subFadeOut()
		local sp = subs[ui.sub]
		stopListening()
		ui.sub = nil
		if sp then
			fade(sp.group, 0, ANIM.pageOut, QUAD, IN)
			slide(sp.holder, UDim2.fromOffset(0, -ANIM.pageLift), ANIM.pageOut, QUAD, IN)
		end
	end
	function ui.subOpen(name)
		local sp = subs[name]
		if busy or ui.sub or not sp or not state.open or state.dialog then
			return
		end
		busy = true
		if ours(GuiService.SelectedObject) then
			GuiService.SelectedObject = nil
		end
		pageSeq = pageSeq + 1
		fade(navG, 0, ANIM.pageOut, QUAD, IN)
		fade(pageG, 0, ANIM.pageOut, QUAD, IN)
		slide(navHolder, UDim2.fromOffset(0, -ANIM.pageLift), ANIM.pageOut, QUAD, IN)
		slide(pageHolder, UDim2.fromOffset(0, -ANIM.pageLift), ANIM.pageOut, QUAD, IN)
		task.wait(ANIM.pageOut)
		refreshGlyphs()
		ui.sub = name
		showNow(sp.group, false)
		stopSlide(sp.holder)
		sp.holder.Position = UDim2.fromOffset(0, -ANIM.pageRise)
		fade(sp.group, 1, ANIM.pageIn, QUAD, OUT)
		slide(sp.holder, UDim2.fromOffset(0, 0), ANIM.pageIn, QUINT, OUT)
		busy = false
		if state.open then
			ui.padSelect(sp.first or sp.close)
		end
	end
	function ui.subClose()
		if busy or not ui.sub then
			return
		end
		busy = true
		local name = ui.sub
		if ours(GuiService.SelectedObject) then
			GuiService.SelectedObject = nil
		end
		ui.subFadeOut()
		task.wait(ANIM.pageOut)
		busy = false
		panelsIn()
		local from = ui.subFrom and ui.subFrom[name]
		if state.open and from and from.Parent then
			ui.padSelect(from)
		end
	end

	function ui.padBack()
		if busy then
			return
		end
		clickSound:Play()
		if state.dialog then
			closeDialog()
		elseif ui.sub then
			task.spawn(ui.subClose)
		else
			task.spawn(closeSettings)
		end
	end
	function ui.padTab(dir)
		if busy or state.dialog or ui.sub or not state.open then
			return
		end
		local list = ui.tabOrder
		local name = list[((table.find(list, state.tab) or 1) - 1 + dir) % #list + 1]
		clickSound:Play()
		GuiService.SelectedObject = ui.tabs[name].btn
		task.spawn(setTab, name)
	end
	local toggleKey = nil
	local function menuAction(_, inputState, input)
		if input.KeyCode == toggleKey and not MENU_FIXED[toggleKey] then
			return Enum.ContextActionResult.Pass
		end
		if inputState == Enum.UserInputState.Begin and state.open then
			if input.KeyCode == K.ButtonB then
				ui.padBack()
			elseif input.KeyCode == K.ButtonL1 then
				ui.padTab(-1)
			elseif input.KeyCode == K.ButtonR1 then
				ui.padTab(1)
			end
		end
		return Enum.ContextActionResult.Sink
	end
	function ui.padOpened()
		ContextActionService:BindActionAtPriority("HorizonSettingsPadMenu", menuAction, false, PRIORITY, table.unpack(MENU_KEYS))
		ui.padSelect((ui.tabs[state.tab] or ui.tabs.Display).btn)
	end
	function ui.padClosed()
		ContextActionService:UnbindAction("HorizonSettingsPadMenu")
		stopListening()
		if ours(GuiService.SelectedObject) then
			GuiService.SelectedObject = nil
		end
	end
	local function toggleAction(_, inputState, input)
		if inputState ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Sink
		end
		if state.open then
			if MENU_FIXED[input.KeyCode] or busy or rb.listening then
				return Enum.ContextActionResult.Pass
			end
			if state.dialog then
				closeDialog()
			end
			clickSound:Play()
			task.spawn(closeSettings)
		elseif not busy then
			clickSound:Play()
			openSettings()
		end
		return Enum.ContextActionResult.Sink
	end
	local function bindToggle()
		local key = HorizonSettings.padBind("Settings") or K.ButtonSelect
		if key == toggleKey then
			return
		end
		toggleKey = key
		ContextActionService:UnbindAction("HorizonSettingsPadToggle")
		ContextActionService:BindActionAtPriority("HorizonSettingsPadToggle", toggleAction, false, PRIORITY - 1, key)
	end
	bindToggle()
	HorizonSettings.Changed:Connect(function(key)
		if key == "padbinds" then
			bindToggle()
			refreshGlyphs()
		end
	end)
	pcall(function()
		GuiService.AutoSelectGuiEnabled = false
	end)

	local DPAD = { [K.DPadLeft] = -1, [K.DPadRight] = 1, [K.DPadUp] = 0, [K.DPadDown] = 0 }
	local heldToken = nil
	UserInputService.InputBegan:Connect(function(input)
		local dir = DPAD[input.KeyCode]
		if not state.open or not dir or rb.listening then
			return
		end
		local sel = GuiService.SelectedObject
		local slider = sel and ui.sliders[sel]
		if slider and dir ~= 0 then
			slider.nudge(dir)
			local token = {}
			heldToken = token
			task.delay(0.4, function()
				while heldToken == token and state.open and GuiService.SelectedObject == sel do
					slider.nudge(dir)
					task.wait(0.08)
				end
			end)
		elseif sel == nil and not busy then
			if state.dialog then
				ui.padSelect(box.cancel.Visible and box.cancel or box.ok)
			elseif ui.sub then
				ui.padSelect(subs[ui.sub].first or subs[ui.sub].close)
			else
				ui.padSelect((ui.tabs[state.tab] or ui.tabs.Display).btn)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if DPAD[input.KeyCode] then
			heldToken = nil
		end
	end)
	ui.padPrep(gui)
	ui.padPrep(popGui)
end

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
end
local function runPCSettings()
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
if onTouchDevice() ~= false then
	return
end
local function usePadMenu()
	local player = Players.LocalPlayer
	local pad = player:GetAttribute("HorizonSettingsPad")
	if type(pad) ~= "boolean" then
		local ok, preferred = pcall(function()
			return UserInputService.PreferredInput
		end)
		if ok and preferred then
			pad = preferred == Enum.PreferredInput.Gamepad
		else
			pad = UserInputService.GamepadEnabled and not UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		end
		player:SetAttribute("HorizonSettingsPad", pad)
	end
	return pad
end
if usePadMenu() then
	return
end
local HorizonSettings = require(ReplicatedStorage:WaitForChild("HorizonSettings"))

local ICONS = {
	gear = "rbxassetid://93120520305809",
	display = "rbxassetid://87416244203700",
	hud = "rbxassetid://93361219046437",
	controls = "rbxassetid://130638751737176",
	lobby = "rbxassetid://84917143654767",
	reset = "rbxassetid://71974012930914",
	save = "rbxassetid://111286788745824",
	back = "rbxassetid://111560708284255",
	keyboard = "rbxassetid://129169249218508",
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
	padsens = 5,
	padinvert = false,
	sprint = "Toggle",
	crouch = "Toggle",
}

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
for _, name in ipairs({ "HorizonPCSettings", "HorizonPCSettingsGear", "HorizonPCSettingsPopup" }) do
	local old = playerGui:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end
do
local oldBlur = Lighting:FindFirstChild("HorizonPCSettingsBlur")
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
local gui = makeGui("HorizonPCSettings", 20, true)
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)
pcall(function()
	gui.ClipToDeviceSafeArea = false
end)
gui.Parent = playerGui
clickSound.Parent = gui
local popGui = makeGui("HorizonPCSettingsPopup", 40, true)
pcall(function()
	popGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)
pcall(function()
	popGui.ClipToDeviceSafeArea = false
end)
popGui.Parent = playerGui
local gearGui = makeGui("HorizonPCSettingsGear", 25, true)
pcall(function()
	gearGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)
pcall(function()
	gearGui.ClipToDeviceSafeArea = false
end)
gearGui.Parent = playerGui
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

local ui = { sliders = setmetatable({}, { __mode = "k" }) }
local state = {
	open = false,
	tab = "Display",
	editing = false,
	dialog = nil,
	mobile = false,
	pad = false,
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
ui.tabOrder = { "Display", "HUD", "Controls" }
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
	function s.nudge(dir)
		local v = math.clamp(s.value + dir * (o.step or 1), o.min, o.max)
		if v ~= s.value then
			s.value = v
			glideTo(toP(v))
			if o.onShow then
				o.onShow(v)
			end
			o.onChange(v)
		end
	end
	hit.NextSelectionLeft = hit
	hit.NextSelectionRight = hit
	ui.sliders[hit] = s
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

local function makeIconButton(parent, label, iconName, o, fn)
	local box = frame(parent, { Name = label .. "Button", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0, 34.4), Size = UDim2.fromOffset(o.width + SEG_PAD * 2, SEG_H) })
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
	if ICONS[iconName] and ICONS[iconName] ~= "" then
		icon(b, iconName, o.iconSize, C.dark, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, o.iconX, 0.5, 0) })
		text(b, label, SEG_TS, { Name = "Label", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, o.textX, 0.5, 0), Size = UDim2.new(1, -o.textX, 1, 0), TextColor3 = C.dark })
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

local function rowsFor()
	return {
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
			{ "keys", "Build key hints", "Shows the keys while building", "switch" },
			{ "fps", "Show FPS / ping", "Shows how smooth the game runs", "switch" },
			{ "hidehud", "Hide HUD", "Hides everything on your screen", "switch" },
		},
		Controls = {
			{ "sprint", "Sprint", "Tap once, or keep holding", "choice", { "Toggle", "Hold" } },
			{ "crouch", "Crouch", "Tap once, or keep holding", "choice", { "Toggle", "Hold" } },
			{ "rebind", "Key binds", "Change which key does what", "button", "Rebind" },
		},
	}
end

local kb = { visible = false }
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
	for name, rows in pairs(rowsFor()) do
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
				makeIconButton(r, row[5], "keyboard", { width = 107, iconSize = 18, iconX = 25.8, textX = 45.3 }, function()
					task.spawn(kb.open)
				end)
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
blur.Name = "HorizonPCSettingsBlur"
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
	state.pad = ui.isPad()
	if state.builtFor ~= state.mobile then
		buildTabs()
		ui.padPrep(content)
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
	ui.padOpened()
end
local function closeSettings()
	if not state.open or busy then
		return
	end
	busy = true
	ui.padClosed()
	pageSeq = pageSeq + 1
	fade(navG, 0, ANIM.pageOut, QUAD, IN)
	fade(pageG, 0, ANIM.pageOut, QUAD, IN)
	slide(navHolder, UDim2.fromOffset(0, -ANIM.pageLift), ANIM.pageOut, QUAD, IN)
	slide(pageHolder, UDim2.fromOffset(0, -ANIM.pageLift), ANIM.pageOut, QUAD, IN)
	fade(dimG, 0, ANIM.dimOut, QUAD, IN)
	setBlur(false, ANIM.pageOut)
	if kb.visible then
		kb.fadeOut()
	end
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
	ui.padClosed()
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
	if busy or state.tab == name or not state.open or not tabGroups[name] then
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
local box = buildConfirm({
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
local dlg = box.card
dlgG.root = dlg
ui.dlgCancel = box.cancel
ui.dlgOk = box.ok
building = nil

local DIALOGS = {
	perf = { title = "Performance mode", text = "You must rejoin for this to take effect.", no = "Cancel", yes = "Turn on" },
	lobby = { title = "Return to lobby?", text = "Your world is saved. You can come back any time.", no = "Cancel", yes = "Leave" },
	kbReset = { title = "Reset key binds?", text = "All keys go back to default.", no = "Cancel", yes = "Reset" },
	kbSave = { title = "Save changes?", text = "You changed some settings.", no = "Discard", yes = "Save" },
}
local perfPending = nil
local function openDialog(kind)
	local info = DIALOGS[kind]
	state.dialog = kind
	box.set({ title = info.title, note = info.text, no = info.no, yes = info.yes })
	dlg.Position = UDim2.new(0.5, 0, 0.5, -ANIM.popRise)
	fade(dlgDimG, 1, ANIM.dimIn, QUAD, OUT)
	fade(dlgG, 1, ANIM.popIn, QUINT, OUT)
	slide(dlg, UDim2.fromScale(0.5, 0.5), ANIM.popIn, QUINT, OUT)
	state.dialogFrom = GuiService.SelectedObject
	if state.dialogFrom or state.pad then
		GuiService.SelectedObject = box.cancel.Visible and box.cancel or box.ok
	end
end
local function closeDialog()
	if not state.dialog then
		return
	end
	state.dialog = nil
	fade(dlgDimG, 0, ANIM.popOut, QUAD, IN)
	fade(dlgG, 0, ANIM.popOut, QUAD, IN)
	local from = state.dialogFrom
	state.dialogFrom = nil
	local sel = GuiService.SelectedObject
	if sel and sel:IsDescendantOf(popGui) or (not sel and from) then
		if state.open and from and from:IsDescendantOf(gui) then
			ui.padSelect(from)
		else
			GuiService.SelectedObject = nil
		end
	end
end
askPerf = function(on, apply)
	perfPending = apply
	DIALOGS.perf.yes = on and "Turn on" or "Turn off"
	openDialog("perf")
end
onClick(box.close, function()
	closeDialog()
end)
onClick(ui.lobby, function()
	openDialog("lobby")
end)

do
	local ACTIONS = {
		{ id = "Sprint", desc = "Run faster", key = Enum.KeyCode.LeftShift },
		{ id = "Crouch", desc = "Get low and sneak", key = Enum.KeyCode.C },
		{ id = "Jump", desc = "Jump up", key = Enum.KeyCode.Space },
		{ id = "Inventory", desc = "Open your bag", key = Enum.KeyCode.Tab },
		{ id = "Throw", desc = "Throw the item in your hand (Ctrl: the whole stack)", key = Enum.KeyCode.Q },
		{ id = "Unlock", desc = "Free the mouse in first person", key = Enum.KeyCode.M },
	}
	local KEY_NAMES = {
		LeftShift = "Shift", RightShift = "Shift", LeftControl = "Ctrl", RightControl = "Ctrl",
		LeftAlt = "Alt", RightAlt = "Alt", Return = "Enter", CapsLock = "Caps",
		Zero = "0", One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6", Seven = "7", Eight = "8", Nine = "9",
		Backquote = "`", Minus = "-", Equals = "=", LeftBracket = "[", RightBracket = "]", Semicolon = ";",
		Quote = "'", Comma = ",", Period = ".", Slash = "/", BackSlash = "\\",
	}
	local KEY_TS = 28
	kb.binds = {}
	for _, a in ipairs(ACTIONS) do
		kb.binds[a.id] = a.key
	end
	HorizonSettings.whenLoaded(function()
		for _, a in ipairs(ACTIONS) do
			local saved = HorizonSettings.bind(a.id)
			if saved then
				kb.binds[a.id] = saved
			end
		end
	end)
	local function keyName(k)
		return KEY_NAMES[k.Name] or k.Name
	end

	local kbG = newGroup(nil)
	building = kbG
	local holder = frame(canvas, { Name = "KeyBinds", Size = UDim2.fromScale(1, 1), Visible = false })
	kbG.root = holder
	local panel = frame(holder, { Name = "KeyBindsPanel", Position = UDim2.new(0.5, -380, 0, 81), Size = UDim2.fromOffset(760, math.max(500, 101 + #ACTIONS * ROW_H)), BackgroundTransparency = PANEL_T, BackgroundColor3 = C.panel })
	round(panel, 14)
	text(panel, "Key binds", 41, { Name = "Title", Position = UDim2.fromOffset(24, 14.6), Size = UDim2.fromOffset(340, 41) })
	text(panel, "Click a key to change it", 23, { Name = "Sub", Position = UDim2.fromOffset(24, 49.7), Size = UDim2.fromOffset(340, 23), TextTransparency = 0.3 })

	local doneW = 90
	local resetW = math.ceil(textWidth("Reset", KEY_TS)) + 48
	local backW = math.ceil(49.7 + textWidth("Back", KEY_TS) + 23)
	local doneX = 736 - doneW
	local resetX = doneX - 12 - resetW
	local backX = resetX - 12 - backW
	local back = button(panel, { name = "BackButton", pos = UDim2.fromOffset(backX, 19), size = UDim2.fromOffset(backW, 50), bgT = 0.93, strokeT = 0.86 })
	icon(back, "back", 22, C.text, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(31, 25) })
	text(back, "Back", KEY_TS, { Name = "Label", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 49.7, 0.5, 0), Size = UDim2.new(1, -49.7, 0, KEY_TS) })
	local reset = button(panel, { name = "ResetButton", pos = UDim2.fromOffset(resetX, 19), size = UDim2.fromOffset(resetW, 50), bgT = 0.93, strokeT = 0.86 })
	text(reset, "Reset", KEY_TS, { Name = "Label", Size = UDim2.fromScale(1, 1), TextXAlignment = MID })
	local done = button(panel, { name = "DoneButton", pos = UDim2.fromOffset(doneX, 19), size = UDim2.fromOffset(doneW, 50), bg = C.accent, bgT = 0, stroke = C.accent, strokeT = 0, thick = 2 })
	text(done, "Done", KEY_TS, { Name = "Label", Size = UDim2.fromScale(1, 1), TextXAlignment = MID, TextColor3 = C.dark })

	local keys = {}
	local function paintKey(a, time)
		local k = keys[a.id]
		local listening = kb.listening == a.id
		local label = listening and "Press a key..." or keyName(kb.binds[a.id])
		k.label.Text = label
		k.btn.Size = UDim2.fromOffset(math.max(120, math.ceil(textWidth(label, KEY_TS)) + 26), 40)
		setLook(k.btn, { BackgroundColor3 = listening and C.accent or C.white, BackgroundTransparency = listening and 0 or 0.93 }, time)
		setBorder(k.btn, k.stroke, listening and C.accent or C.text, listening and 0 or 0.8, time)
		setLook(k.label, { TextColor3 = listening and C.dark or C.text }, time)
	end
	local function paintAll(time)
		for _, a in ipairs(ACTIONS) do
			paintKey(a, time)
		end
	end
	kb.paintAll = paintAll
	for i, a in ipairs(ACTIONS) do
		local row = frame(panel, { Name = a.id, Position = UDim2.fromOffset(24, 85 + (i - 1) * ROW_H), Size = UDim2.new(1, -48, 0, ROW_H) })
		frame(row, { Name = "Line", Size = UDim2.new(1, 0, 0, 1), BackgroundTransparency = 0.9, BackgroundColor3 = C.text })
		local r = frame(row, { Name = "Content", Position = UDim2.fromOffset(0, 1), Size = UDim2.new(1, 0, 1, -1) })
		text(r, a.id, 30, { Name = "Title", Position = UDim2.fromOffset(0, 9.2), Size = UDim2.new(1, -200, 0, 30) })
		text(r, a.desc, 23, { Name = "Sub", Position = UDim2.fromOffset(0, 35.5), Size = UDim2.new(1, -200, 0, 23), TextTransparency = 0.3 })
		local b, st = button(r, { name = "Key", anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, 0, 0, 34.4), size = UDim2.fromOffset(120, 40), r = 10, bgT = 0.93, strokeT = 0.8 })
		local lb = text(b, "", KEY_TS, { Name = "Label", Size = UDim2.fromScale(1, 1), TextXAlignment = MID })
		keys[a.id] = { btn = b, stroke = st, label = lb }
		onClick(b, function()
			if state.dialog then
				return
			end
			kb.listening = kb.listening ~= a.id and a.id or nil
			paintAll(ANIM.select)
		end)
	end
	building = nil
	paintAll(0)

	function kb.onKey(input)
		if not kb.listening or state.dialog or input.UserInputType ~= Enum.UserInputType.Keyboard then
			return false
		end
		local k = input.KeyCode
		if k ~= Enum.KeyCode.Escape and k ~= Enum.KeyCode.Unknown then
			local id = kb.listening
			local old = kb.binds[id]
			for other, key in pairs(kb.binds) do
				if other ~= id and key == k then
					kb.binds[other] = old
				end
			end
			kb.binds[id] = k
		end
		kb.listening = nil
		paintAll(ANIM.select)
		return true
	end

	local function copyBinds()
		local c = {}
		for id, k in pairs(kb.binds) do
			c[id] = k
		end
		return c
	end
	function kb.changed()
		for id, k in pairs(kb.binds) do
			if kb.snapshot[id] ~= k then
				return true
			end
		end
		return false
	end
	function kb.resetBinds()
		for _, a in ipairs(ACTIONS) do
			kb.binds[a.id] = a.key
		end
		kb.listening = nil
		paintAll(ANIM.select)
	end
	function kb.restore()
		kb.binds = kb.snapshot
		kb.snapshot = copyBinds()
		paintAll(0)
	end
	function kb.save()
		HorizonSettings.setBinds(kb.binds)
	end
	function kb.fadeOut()
		kb.listening = nil
		fade(kbG, 0, ANIM.pageOut, QUAD, IN)
		slide(holder, UDim2.fromOffset(0, -ANIM.pageLift), ANIM.pageOut, QUAD, IN)
		kb.visible = false
		state.keybinds = false
	end
	function kb.open()
		if busy or kb.visible or not state.open then
			return
		end
		busy = true
		pageSeq = pageSeq + 1
		fade(navG, 0, ANIM.pageOut, QUAD, IN)
		fade(pageG, 0, ANIM.pageOut, QUAD, IN)
		slide(navHolder, UDim2.fromOffset(0, -ANIM.pageLift), ANIM.pageOut, QUAD, IN)
		slide(pageHolder, UDim2.fromOffset(0, -ANIM.pageLift), ANIM.pageOut, QUAD, IN)
		task.wait(ANIM.pageOut)
		kb.snapshot = copyBinds()
		kb.listening = nil
		paintAll(0)
		kb.visible = true
		state.keybinds = true
		showNow(kbG, false)
		stopSlide(holder)
		holder.Position = UDim2.fromOffset(0, -ANIM.pageRise)
		fade(kbG, 1, ANIM.pageIn, QUAD, OUT)
		slide(holder, UDim2.fromOffset(0, 0), ANIM.pageIn, QUINT, OUT)
		busy = false
	end
	function kb.close()
		if busy or not kb.visible then
			return
		end
		busy = true
		kb.fadeOut()
		task.wait(ANIM.pageOut)
		busy = false
		panelsIn()
	end
	function kb.back()
		if kb.changed() then
			kb.listening = nil
			paintAll(ANIM.select)
			openDialog("kbSave")
		else
			task.spawn(kb.close)
		end
	end
	onClick(back, function()
		if not state.dialog then
			kb.back()
		end
	end)
	onClick(reset, function()
		if not state.dialog then
			kb.listening = nil
			paintAll(ANIM.select)
			openDialog("kbReset")
		end
	end)
	onClick(done, function()
		if not state.dialog then
			kb.save()
			task.spawn(kb.close)
		end
	end)
end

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
	if kind == "lobby" and yes then
		task.spawn(closeSettings)
		local travel = playerGui:FindFirstChild("HorizonTravelScreen")
		local back = travel and travel:FindFirstChild("Return")
		if back then
			back:Fire()
		end
	elseif kind == "kbReset" and yes then
		kb.resetBinds()
	elseif kind == "kbSave" then
		if yes then
			kb.save()
		else
			kb.restore()
		end
		task.spawn(kb.close)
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
	if kb.onKey(input) then
		return
	end
	if input.KeyCode == Enum.KeyCode.Escape then
		if state.dialog then
			closeDialog()
		elseif kb.visible then
			kb.back()
		elseif state.open then
			task.spawn(closeSettings)
		end
		return
	end
	if processed or input.KeyCode ~= Enum.KeyCode.P then
		return
	end
	if state.editing or state.dialog or busy or kb.visible then
		return
	end
	if state.open then
		task.spawn(closeSettings)
	else
		openSettings()
	end
end)

do
	local ContextActionService = game:GetService("ContextActionService")
	local PRIORITY = Enum.ContextActionPriority.High.Value + 200
	local MENU_KEYS = { Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonL2, Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonL3, Enum.KeyCode.ButtonR3 }
	function ui.isPad()
		local ok, preferred = pcall(function()
			return UserInputService.PreferredInput
		end)
		if ok and preferred then
			return preferred == Enum.PreferredInput.Gamepad
		end
		return UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled
	end

	local selImg = Instance.new("Frame")
	selImg.Name = "PadSelection"
	selImg.BackgroundTransparency = 1
	selImg.Size = UDim2.fromScale(1, 1)
	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.BackgroundTransparency = 1
	ring.Position = UDim2.fromOffset(-4, -4)
	ring.Size = UDim2.new(1, 8, 1, 8)
	ring.Parent = selImg
	round(ring, 14)
	local ringStroke = Instance.new("UIStroke")
	ringStroke.Color = C.accent
	ringStroke.Thickness = 2
	ringStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ringStroke.Parent = ring
	local noSelect = { [dim] = true, [dlgDim] = true }
	function ui.padPrep(root)
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("GuiButton") then
				if noSelect[d] then
					d.Selectable = false
				else
					d.Selectable = true
					d.SelectionImageObject = selImg
				end
			end
		end
	end
	gear.Selectable = false
	pcall(function()
		for _, f in ipairs({ canvas, dlg }) do
			f.SelectionGroup = true
			f.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
			f.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
			f.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
			f.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
		end
	end)

	local function ours(obj)
		return obj ~= nil and (obj:IsDescendantOf(gui) or obj:IsDescendantOf(popGui))
	end
	function ui.padSelect(obj)
		GuiService.SelectedObject = obj
		task.defer(function()
			if state.open and not busy and GuiService.SelectedObject == nil and obj.Parent then
				GuiService.SelectedObject = obj
			end
		end)
	end

	function ui.padBack()
		if busy then
			return
		end
		if state.dialog then
			clickSound:Play()
			closeDialog()
		elseif kb.visible then
			kb.back()
		else
			clickSound:Play()
			task.spawn(closeSettings)
		end
	end
	function ui.padTab(dir)
		if busy or state.dialog or kb.visible then
			return
		end
		local list = {}
		for _, name in ipairs(ui.tabOrder) do
			if ui.tabs[name].btn.Visible and tabGroups[name] then
				table.insert(list, name)
			end
		end
		if #list < 2 then
			return
		end
		local name = list[((table.find(list, state.tab) or 1) - 1 + dir) % #list + 1]
		clickSound:Play()
		GuiService.SelectedObject = ui.tabs[name].btn
		task.spawn(setTab, name)
	end
	local function menuAction(_, inputState, input)
		if inputState == Enum.UserInputState.Begin and state.open then
			if input.KeyCode == Enum.KeyCode.ButtonB then
				ui.padBack()
			elseif input.KeyCode == Enum.KeyCode.ButtonL1 then
				ui.padTab(-1)
			elseif input.KeyCode == Enum.KeyCode.ButtonR1 then
				ui.padTab(1)
			end
		end
		return Enum.ContextActionResult.Sink
	end
	function ui.padOpened()
		ContextActionService:BindActionAtPriority("HorizonSettingsPadMenu", menuAction, false, PRIORITY, table.unpack(MENU_KEYS))
		if state.pad then
			ui.padSelect((ui.tabs[state.tab] or ui.tabs.Display).btn)
		end
	end
	function ui.padClosed()
		ContextActionService:UnbindAction("HorizonSettingsPadMenu")
		if ours(GuiService.SelectedObject) then
			GuiService.SelectedObject = nil
		end
	end
	ContextActionService:BindActionAtPriority("HorizonSettingsPadToggle", function(_, inputState)
		if inputState ~= Enum.UserInputState.Begin or busy then
			return Enum.ContextActionResult.Sink
		end
		if state.open then
			if state.dialog then
				closeDialog()
			end
			if kb.visible then
				kb.back()
				return Enum.ContextActionResult.Sink
			end
			clickSound:Play()
			task.spawn(closeSettings)
		elseif not state.editing then
			clickSound:Play()
			openSettings()
		end
		return Enum.ContextActionResult.Sink
	end, false, PRIORITY, Enum.KeyCode.ButtonSelect)
	pcall(function()
		GuiService.AutoSelectGuiEnabled = false
	end)

	local DPAD = { [Enum.KeyCode.DPadLeft] = -1, [Enum.KeyCode.DPadRight] = 1, [Enum.KeyCode.DPadUp] = 0, [Enum.KeyCode.DPadDown] = 0 }
	local heldToken = nil
	UserInputService.InputBegan:Connect(function(input)
		local dir = DPAD[input.KeyCode]
		if not state.open or not dir then
			return
		end
		local sel = GuiService.SelectedObject
		local slider = sel and ui.sliders[sel]
		if slider and dir ~= 0 then
			slider.nudge(dir)
			local token = {}
			heldToken = token
			task.delay(0.4, function()
				while heldToken == token and state.open and GuiService.SelectedObject == sel do
					slider.nudge(dir)
					task.wait(0.08)
				end
			end)
		elseif sel == nil and not busy then
			if state.dialog then
				ui.padSelect(box.cancel.Visible and box.cancel or box.ok)
			elseif not kb.visible then
				ui.padSelect((ui.tabs[state.tab] or ui.tabs.Display).btn)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if DPAD[input.KeyCode] then
			heldToken = nil
		end
	end)
	ui.padPrep(gui)
	ui.padPrep(popGui)
end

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
end
task.spawn(runConsoleSettings)
task.spawn(runPCSettings)
