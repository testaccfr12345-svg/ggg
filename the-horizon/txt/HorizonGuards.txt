local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")
local SoundService = game:GetService("SoundService")

local CONFIG = {
	ToolName = "Whistle",
	ItemId = "whistle",
	Key = Enum.KeyCode.T,
	Range = 400,
	Test = false,
	TestGuards = { "Rusk", "Moss", "Flint" },
	Icons = {
		whistle = "rbxassetid://91421593583239",
		follow = "rbxassetid://87823129025521",
		go = "rbxassetid://114773096771002",
		attack = "rbxassetid://91056168237444",
		patrol = "rbxassetid://92591126176230",
		guard = "rbxassetid://75463935271566",
		stay = "rbxassetid://74623468574034",
		passive = "rbxassetid://103639096194281",
		raft = "rbxassetid://80428306009361",
		aggressive = "rbxassetid://76232361555330",
		more = "rbxassetid://72383201399790",
		light = "rbxassetid://90906964734080",
		line = "rbxassetid://83528739194783",
	},
	Click = "rbxassetid://117258347937945",
	Text = Color3.fromRGB(237, 232, 220),
	Panel = Color3.fromRGB(16, 21, 19),
	Middle = Color3.fromRGB(8, 11, 10),
	Dim = Color3.fromRGB(12, 11, 6),
	Low = Color3.fromRGB(233, 185, 73),
}

local ORDERS = {
	{ Name = "Follow", Text = "Follow me", Icon = "follow", Doing = "Following" },
	{ Name = "GoThere", Text = "Go there", Icon = "go", Doing = "Going there" },
	{ Name = "Attack", Text = "Attack that", Icon = "attack", Doing = "Attacking" },
	{ Name = "Patrol", Text = "Patrol", Icon = "patrol", Doing = "Patrolling" },
	{ Name = "GuardHere", Text = "Guard here", Icon = "guard", Doing = "Guarding" },
	{ Name = "Stay", Text = "Stay", Icon = "stay", Doing = "Staying" },
	{ Name = "Mode", Text = "Passive", Icon = "passive" },
	{ Name = "Raft", Text = "Get on raft", Icon = "raft" },
}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local min, max, sin, cos, rad = math.min, math.max, math.sin, math.cos, math.rad

local OUT, IN, SIZE = 141, 54, 282
local ROW, LIST = 46, 148

local S = { open = false, list = false, guards = {}, who = nil, aggressive = false, slices = {}, rows = {}, fade = {}, listFade = {}, token = 0 }

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function tween(o, time, props)
	local t = TweenService:Create(o, TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function fades(group, o, prop)
	local e = { o = o, p = prop, v = o[prop] }
	o[prop] = 1
	table.insert(group, e)
	return e
end

local function play(group, on, time)
	for _, e in ipairs(group) do
		tween(e.o, time, { [e.p] = on and e.v or 1 })
	end
end

local function level(e, value, shown)
	if e.v ~= value then
		e.v = value
		if shown then
			tween(e.o, 0.12, { [e.p] = value })
		end
	end
end

local function icon(name, size, position, parent)
	return new("ImageLabel", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Image = CONFIG.Icons[name], ImageColor3 = CONFIG.Text, Active = false }, parent)
end

local function text(name, value, size, props, parent)
	local o = new("TextLabel", { Name = name, BackgroundTransparency = 1, Font = Enum.Font.PatrickHand, Text = value, TextSize = size, TextColor3 = CONFIG.Text, Active = false }, parent)
	for k, v in pairs(props) do
		o[k] = v
	end
	return o
end

local function round(o, scale, offset)
	new("UICorner", { CornerRadius = UDim.new(scale, offset) }, o)
end

local function outline(o, transparency)
	local s = new("UIStroke", { Color = CONFIG.Text, Transparency = transparency, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	pcall(function()
		s.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	end)
	return s
end

local function at(r, degrees, down)
	local a = rad(degrees)
	return UDim2.fromScale(0.5 + r * sin(a) / SIZE, 0.5 + ((down or 0) - r * cos(a)) / SIZE)
end

local function flat(gui)
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.None
	end)
	pcall(function()
		gui.ClipToDeviceSafeArea = false
	end)
end

local gui = new("ScreenGui", { Name = "HorizonGuards", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 12, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false }, playerGui)
flat(gui)
local Action = new("BindableEvent", { Name = "Action" }, gui)
local SetGuards = new("BindableEvent", { Name = "SetGuards" }, gui)
local click = new("Sound", { Name = "HorizonGuardsClick", SoundId = CONFIG.Click, Volume = 0.7 }, SoundService)

local dim = new("Frame", { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = CONFIG.Dim, BackgroundTransparency = 0.7, BorderSizePixel = 0, Active = false }, gui)
fades(S.fade, dim, "BackgroundTransparency")
local wheel = new("Frame", { Name = "Wheel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.471), Size = UDim2.fromOffset(SIZE, SIZE), BackgroundColor3 = CONFIG.Panel, BackgroundTransparency = 0.28, BorderSizePixel = 0 }, gui)
round(wheel, 0.5, 0)
local fit = new("UIScale", { Name = "Fit" }, wheel)
fades(S.fade, wheel, "BackgroundTransparency")

for i, order in ipairs(ORDERS) do
	local angle = (i - 1) * 45
	local slice = {}
	slice.light = new("ImageLabel", { Name = "Light" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = at(95.25, angle), Size = UDim2.fromScale(112 / SIZE, 94.5 / SIZE), Rotation = angle, BackgroundTransparency = 1, Image = CONFIG.Icons.light, ImageColor3 = CONFIG.Text, ImageTransparency = 1 }, wheel)
	local line = new("ImageLabel", { Name = "Line" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = at(96.5, angle + 22.5), Size = UDim2.fromScale(80 / SIZE, 5 / SIZE), Rotation = angle + 22.5 - 90, BackgroundTransparency = 1, Image = CONFIG.Icons.line, ImageColor3 = CONFIG.Text, ImageTransparency = 0.85 }, wheel)
	fades(S.fade, line, "ImageTransparency")
	slice.icon = icon(order.Icon, 26, at(100, angle, -9.5), wheel)
	slice.text = text("Order" .. i, order.Text, 20, { AnchorPoint = Vector2.new(0.5, 0.5), Position = at(100, angle, 15), Size = UDim2.fromOffset(92, 22), ZIndex = 2 }, wheel)
	slice.icon.ZIndex = 2
	slice.a = fades(S.fade, slice.icon, "ImageTransparency")
	slice.b = fades(S.fade, slice.text, "TextTransparency")
	slice.shown = order.Icon .. order.Text
	S.slices[i] = slice
end

local middle = new("Frame", { Name = "Middle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(IN * 2, IN * 2), BackgroundColor3 = CONFIG.Middle, BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 3 }, wheel)
round(middle, 0.5, 0)
fades(S.fade, middle, "BackgroundTransparency")
local ring = fades(S.fade, outline(middle, 0.75), "Transparency")
local whoName = text("WhoName", "Everyone", 32, { AnchorPoint = Vector2.new(0.493, 0.5), Position = UDim2.new(0.5, 0, 0.5, -16), Size = UDim2.fromOffset(96, 34) }, middle)
local whoDoing = text("WhoDoing", "", 19, { AnchorPoint = Vector2.new(0.51, 0.5), Position = UDim2.new(0.5, 0, 0.5, 6), Size = UDim2.fromOffset(96, 22), TextTransparency = 0.4 }, middle)
fades(S.fade, whoName, "TextTransparency")
fades(S.fade, whoDoing, "TextTransparency")
local more = icon("more", 13, UDim2.new(0.5, 0, 0.5, 35), middle)
more.AnchorPoint = Vector2.new(0.525, 0.5)
local moreFade = fades(S.fade, more, "ImageTransparency")

local function healthLine(parent, position, anchor, width, group)
	local track = new("Frame", { Name = "Health", AnchorPoint = anchor, Position = position, Size = UDim2.fromOffset(width, 3), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, BorderSizePixel = 0, Visible = false }, parent)
	round(track, 0.5, 0)
	local fill = new("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = CONFIG.Text, BackgroundTransparency = 0, BorderSizePixel = 0 }, track)
	round(fill, 0.5, 0)
	fades(group, track, "BackgroundTransparency")
	fades(group, fill, "BackgroundTransparency")
	return { track = track, fill = fill }
end

local function setHealth(line, value)
	line.track.Visible = value ~= nil
	if value then
		value = min(1, max(0, value))
		line.fill.BackgroundColor3 = value > 0.3 and CONFIG.Text or CONFIG.Low
		if S.open then
			tween(line.fill, 0.2, { Size = UDim2.fromScale(value, 1) })
		else
			line.fill.Size = UDim2.fromScale(value, 1)
		end
	end
end

local whoHealth = healthLine(middle, UDim2.new(0.5, 0, 0.5, 20), Vector2.new(0.5, 0.5), 60, S.fade)
local hit = new("TextButton", { Name = "Touch", Text = "", AutoButtonColor = false, Modal = true, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 }, wheel)
round(hit, 0.5, 0)

local list = new("Frame", { Name = "List", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, 10, 0.5, 0), Size = UDim2.fromOffset(LIST, 200), BackgroundColor3 = CONFIG.Panel, BackgroundTransparency = 0.28, BorderSizePixel = 0, Active = true, Visible = false }, wheel)
round(list, 0, 14)
fades(S.listFade, list, "BackgroundTransparency")
local scroll = new("ScrollingFrame", { Name = "Rows", Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), ElasticBehavior = Enum.ElasticBehavior.WhenScrollable }, list)

local function guardById(id)
	for _, g in ipairs(S.guards) do
		if g.Id == id then
			return g
		end
	end
	return nil
end

local function picked()
	if S.who == nil then
		return S.guards
	end
	return { guardById(S.who) }
end

local function any(key)
	for _, g in ipairs(picked()) do
		if g[key] then
			return true
		end
	end
	return false
end

local function count()
	local n = #S.guards
	return n == 1 and "1 guard" or n .. " guards"
end

local function put(slice, name, value)
	local key = name .. value
	if slice.shown == key then
		return
	end
	slice.shown = key
	local function set()
		slice.icon.Image = CONFIG.Icons[name]
		slice.text.Text = value
	end
	if not S.open then
		set()
		return
	end
	tween(slice.icon, 0.09, { ImageTransparency = 1 })
	tween(slice.text, 0.09, { TextTransparency = 1 })
	task.delay(0.09, function()
		if slice.shown ~= key then
			return
		end
		set()
		if S.open then
			tween(slice.icon, 0.16, { ImageTransparency = slice.a.v })
			tween(slice.text, 0.16, { TextTransparency = slice.b.v })
		end
	end)
end

local render

local function choose(id)
	if S.who ~= id then
		S.who = id
		click:Play()
	end
	render()
	S.showList(false)
end

local function row(i)
	local r = S.rows[i]
	if r then
		return r
	end
	r = {}
	r.button = new("TextButton", { Name = "Row" .. i, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(0, (i - 1) * ROW), Size = UDim2.new(1, 0, 0, ROW - 2), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0 }, scroll)
	round(r.button, 0, 10)
	r.light = new("Frame", { Name = "Light", Size = UDim2.fromScale(1, 1), BackgroundColor3 = CONFIG.Text, BackgroundTransparency = 1, BorderSizePixel = 0, Active = false }, r.button)
	round(r.light, 0, 10)
	new("UIGradient", { Rotation = -90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.65), NumberSequenceKeypoint.new(0.75, 1), NumberSequenceKeypoint.new(1, 1) }) }, r.light)
	r.name = text("Name", "", 24, { Position = UDim2.fromOffset(12, 3), Size = UDim2.new(1, -24, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2 }, r.button)
	r.doing = text("Doing", "", 17, { Position = UDim2.fromOffset(12, 23), Size = UDim2.new(1, -62, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 0.4, ZIndex = 2 }, r.button)
	r.lit = fades(S.listFade, r.light, "BackgroundTransparency")
	r.lit.v = 1
	local a = fades(S.listFade, r.name, "TextTransparency")
	local b = fades(S.listFade, r.doing, "TextTransparency")
	r.health = healthLine(r.button, UDim2.new(1, -12, 0, 32), Vector2.new(1, 0.5), 36, S.listFade)
	if S.list then
		r.name.TextTransparency = a.v
		r.doing.TextTransparency = b.v
		r.health.track.BackgroundTransparency = 0.5
		r.health.fill.BackgroundTransparency = 0
	end
	r.button.Activated:Connect(function()
		if S.list then
			choose(r.id)
		end
	end)
	S.rows[i] = r
	return r
end

render = function()
	if S.who ~= nil and not guardById(S.who) then
		S.who = nil
	end
	local one = S.who ~= nil and guardById(S.who) or nil
	local none = #S.guards == 0
	local name = none and "No guards" or one and one.Name or "Everyone"
	if whoName.Text ~= name or not S.sized then
		S.sized = true
		local w = TextService:GetTextSize(name, 32, Enum.Font.PatrickHand, Vector2.new(1000, 100)).X
		whoName.TextSize = math.floor(min(32, 32 * 94 / max(w, 1)))
		whoName.Text = name
	end
	whoDoing.Text = none and "Free prisoners" or one and (one.Doing or "Waiting") or count()
	setHealth(whoHealth, one and (one.Health or 1) or nil)
	more.Visible = not none
	for i, slice in ipairs(S.slices) do
		level(slice.a, none and 0.7 or 0, S.open)
		level(slice.b, none and 0.7 or 0, S.open)
	end
	local aggressive = any("Aggressive")
	put(S.slices[7], aggressive and "aggressive" or "passive", aggressive and "Aggressive" or "Passive")
	put(S.slices[8], "raft", any("OnRaft") and "Get off raft" or "Get on raft")
	local n = none and 0 or #S.guards + 1
	for i = 1, n do
		local r = row(i)
		local g = S.guards[i - 1]
		r.id = g and g.Id or nil
		r.name.Text = g and g.Name or "Everyone"
		r.doing.Text = g and (g.Doing or "Waiting") or count()
		setHealth(r.health, g and (g.Health or 1) or nil)
		r.button.Visible = true
		level(r.lit, r.id == S.who and 0 or 1, S.list)
	end
	for i = n + 1, #S.rows do
		S.rows[i].button.Visible = false
	end
	scroll.CanvasSize = UDim2.fromOffset(0, n * ROW - 2)
	list.Size = UDim2.fromOffset(LIST, min(n * ROW - 2, 5.5 * ROW) + 12)
	if none and S.list then
		S.showList(false)
	end
end

S.showList = function(on)
	on = on and #S.guards > 0
	if S.list == on then
		return
	end
	S.list = on
	level(ring, on and 0.1 or 0.75, S.open)
	tween(more, 0.16, { Rotation = on and 180 or 0 })
	if on then
		list.Visible = true
		scroll.CanvasPosition = Vector2.new(0, 0)
	end
	play(S.listFade, on, on and 0.16 or 0.12)
	if not on then
		task.delay(0.14, function()
			if not S.list then
				list.Visible = false
			end
		end)
	end
end

local function light(i, amount, time)
	for k, slice in ipairs(S.slices) do
		local want = k == i and amount or 1
		if slice.want ~= want then
			slice.want = want
			tween(slice.light, time or 0.1, { ImageTransparency = want })
		end
	end
	if not S.list then
		level(ring, i == 0 and 0.35 or 0.75, S.open)
	end
end

local function aim()
	local camera = workspace.CurrentCamera
	local from, way = camera.CFrame.Position, camera.CFrame.LookVector * CONFIG.Range
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip = { camera }
	if player.Character then
		table.insert(skip, player.Character)
	end
	params.FilterDescendantsInstances = skip
	local ray = workspace:Raycast(from, way, params)
	return ray and ray.Position or from + way, ray and ray.Instance or nil
end

local function living(part)
	local model = part and part:FindFirstAncestorOfClass("Model")
	return model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil
end

local function layout()
	local v = gui.AbsoluteSize
	if v.X > 0 then
		fit.Scale = min(1.45, max(0.8, min(v.X / 896, v.Y / 414)))
	end
end

local buttonLabel

local function show(on)
	if S.open == on then
		return
	end
	S.open = on
	S.token = S.token + 1
	local token = S.token
	if on then
		S.position, S.object = aim()
		gui.Enabled = true
		layout()
		render()
		hit.Visible = true
	else
		S.finger = nil
		hit.Visible = false
		S.showList(false)
		light(nil, 1, 0.16)
	end
	play(S.fade, on, on and 0.18 or 0.16)
	buttonLabel.Text = on and "Close" or "Orders"
	if not on then
		task.delay(0.2, function()
			if S.token == token then
				gui.Enabled = false
			end
		end)
	end
end

local function send(name, position, object)
	Action:Fire(name, S.who or "all", position, object)
end

local function act(i)
	if #S.guards == 0 then
		return
	end
	click:Play()
	if i == 0 then
		S.showList(not S.list)
		return
	end
	local order = ORDERS[i]
	if order.Name == "Mode" then
		local on = not any("Aggressive")
		for _, g in ipairs(picked()) do
			g.Aggressive = on
		end
		send(on and "Aggressive" or "Passive")
		render()
		return
	end
	if order.Name == "Raft" then
		local on = not any("OnRaft")
		for _, g in ipairs(picked()) do
			g.OnRaft = on
			g.Doing = on and "On the raft" or "Following"
		end
		send(on and "GetOnRaft" or "GetOffRaft")
	else
		for _, g in ipairs(picked()) do
			g.Doing = order.Doing
		end
		local position, object = aim()
		if order.Name == "Attack" and not living(object) and living(S.object) then
			position, object = S.object.Position, S.object
		end
		send(order.Name, position, object)
	end
	show(false)
end

local function sliceAt(p)
	local c = wheel.AbsolutePosition + wheel.AbsoluteSize / 2
	local x, y = (p.X - c.X) / fit.Scale, (p.Y - c.Y) / fit.Scale
	local r = math.sqrt(x * x + y * y)
	if r <= IN then
		return 0
	elseif r > OUT + 8 then
		return nil
	end
	return math.floor((math.deg(math.atan2(x, -y)) % 360 + 22.5) / 45) % 8 + 1
end

local function press(input)
	return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end

hit.InputBegan:Connect(function(input)
	if S.open and not S.finger and press(input) then
		S.finger = input
		light(sliceAt(input.Position), 0)
	end
end)
hit.InputChanged:Connect(function(input)
	if S.open and not S.finger and input.UserInputType == Enum.UserInputType.MouseMovement then
		light(sliceAt(input.Position), 0.45)
	end
end)
hit.MouseLeave:Connect(function()
	if S.open and not S.finger then
		light(nil, 1)
	end
end)
UserInputService.InputChanged:Connect(function(input)
	local f = S.finger
	if f and (input == f or f.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
		light(sliceAt(input.Position), 0)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if S.finger and input == S.finger then
		S.finger = nil
		local i = sliceAt(input.Position)
		if S.open and i then
			act(i)
		end
		light(nil, 1, 0.2)
	end
end)

SetGuards.Event:Connect(function(guards)
	S.guards = {}
	for _, g in ipairs(guards or {}) do
		table.insert(S.guards, { Id = g.Id, Name = g.Name or "Guard", Doing = g.Doing, Health = g.Health, Aggressive = g.Aggressive, OnRaft = g.OnRaft })
	end
	render()
end)

local buttonGui = new("ScreenGui", { Name = "HorizonGuardsButton", ResetOnSpawn = false, DisplayOrder = 13, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = touch }, playerGui)
pcall(function()
	buttonGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)
local button = new("TextButton", { Name = "Whistle", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(48, 48), BackgroundColor3 = CONFIG.Panel, BackgroundTransparency = 0.5, BorderSizePixel = 0, Visible = false }, buttonGui)
round(button, 0.5, 0)
outline(button, 0.75)
local content = new("Frame", { Name = "Content", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(48, 48), BackgroundTransparency = 1, Active = false }, button)
icon("whistle", 17, UDim2.fromOffset(24, 18), content).ImageColor3 = Color3.new(1, 1, 1)
buttonLabel = text("Label", "Orders", 15, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 27), Size = UDim2.new(1, 0, 0, 11) }, content)

local function pressed(on)
	TweenService:Create(button, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = on and 0.46 or 0.5 }):Play()
end

local function putButton()
	local cx, cy
	local touchGui = playerGui:FindFirstChild("TouchGui")
	local frame = touchGui and touchGui:FindFirstChild("TouchControlFrame")
	local jump = frame and frame:FindFirstChild("JumpButton")
	if jump and jump.AbsoluteSize.X > 0 then
		local p = jump.AbsolutePosition - buttonGui.AbsolutePosition
		cx, cy = p.X + jump.AbsoluteSize.X / 2, p.Y + jump.AbsoluteSize.Y / 2
	else
		local v = buttonGui.AbsoluteSize
		local tiny = min(v.X, v.Y) <= 500
		local size = tiny and 70 or 120
		cx, cy = v.X + (tiny and -95 or -170) + size / 2, v.Y + (tiny and -90 or -210) + size / 2
	end
	button.Position = UDim2.fromOffset(cx + 26.5, cy - 131)
end

local function held()
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if tool then
		return tool.Name == CONFIG.ToolName
	end
	return character ~= nil and character:GetAttribute("HeldItem") == CONFIG.ItemId
end

local function menuOpen()
	local inventory = playerGui:FindFirstChild("HorizonInventoryUI")
	local unlock = inventory and inventory:FindFirstChild("MouseUnlock")
	return unlock ~= nil and unlock.Visible and inventory.Enabled
end

local function ready()
	return held() and not menuOpen()
end

button.InputBegan:Connect(function(input)
	if press(input) then
		S.buttonFinger = input
		pressed(true)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if S.buttonFinger and input == S.buttonFinger then
		S.buttonFinger = nil
		pressed(false)
	end
end)
button.Activated:Connect(function()
	click:Play()
	show(not S.open)
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or UserInputService:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == CONFIG.Key or input.UserInputType == Enum.UserInputType.MouseButton1 then
		if S.open or ready() then
			show(not S.open)
		end
	end
end)
UserInputService.TouchTap:Connect(function(_, processed)
	if S.open and not processed then
		show(false)
	end
end)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
buttonGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(putButton)

if CONFIG.Test then
	for i, name in ipairs(CONFIG.TestGuards) do
		table.insert(S.guards, { Id = i, Name = name, Doing = "Following", Health = ({ 1, 0.62, 0.24 })[i] or 1 })
	end
end
render()

while true do
	local on = ready()
	if S.open and not on then
		show(false)
	end
	if on and touch and not button.Visible then
		putButton()
	end
	button.Visible = on and touch
	task.wait(0.1)
end

task.spawn(function()
	local list = {}
	for _, id in pairs(CONFIG.Icons) do
		local image = Instance.new("ImageLabel")
		image.Image = id
		table.insert(list, image)
	end
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(list)
	end)
	for _, image in ipairs(list) do
		image:Destroy()
	end
end)
