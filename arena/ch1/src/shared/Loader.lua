-- THE HIT: the loading picture (client, ReplicatedStorage.Loader): black, the title, a thin red line. The picture and its times are the approved ones; only the title is another one for every mission.
--   Loader.begin(o)      black and the title come at once, before anybody knows how long it takes (a card was tapped, the director loads a map). Does nothing when the picture is there already
--   Loader.run(o)        the line fills while everything loads that is seen first. Yields until the end of the picture (its black stays), never longer than 20 s
--   Loader.away()        the world stands: the black goes, the player has his hands back at once
--   Loader.up() -> boolean
-- o = { title, line = one sentence under it, day, short = true: the quick ending (from the save, a new place in the middle of a part), map = name }
-- While the picture is there it holds the token "menu": nobody walks, shoots or sees anything.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Ui = require(RS:WaitForChild("Ui"))
local Control = require(RS:WaitForChild("Control"))
local Places = require(RS:WaitForChild("Places"))
local Settings = require(RS:WaitForChild("Settings"))
local Late = require(RS:WaitForChild("Late"))

-- ============================================================ THE LOOK: all numbers, only here (px of the 1280 x 720 canvas)
local S, D = Enum.EasingStyle, Enum.EasingDirection
local LOOK = {
	title = { css = 96, space = 1.3, x = 640, y = 350.5 },
	line = { css = 24, x = 640, y = 452, color = "GREY" },
	bar = { w = 300, h = 2, x = 640, y = 413, back = 0.93 },
	glow = { { 8, 0.94 }, { 4, 0.88 } }, -- wider than the line by, how clear
	tip = { w = 3, h = 6, color = Color3.fromRGB(255, 138, 106) }, halo = { 10, 0.85, Color3.fromRGB(255, 110, 70) },
	-- times (s)
	black = { 0.35, S.Quad, D.Out }, alone = 0.8, bar_in = { 0.25, S.Quint, D.Out },
	least = 2.6, quick = 0.7, -- the line needs at least so long
	full = 0.25, flash = { 0.35, S.Quad, D.Out }, wait = 0.12, close = { 0.35, S.Quint, D.In },
	pause = 0.5, title_out = { 1.4, S.Sine, D.InOut }, rest = 0.7, -- + what the director needs = the second of black he knows
	away = { 0.45, S.Sine, D.InOut },
	short = { close = { 0.2, S.Quint, D.In }, pause = 0, title_out = { 0.4, S.Sine, D.InOut }, rest = 0 },
}
local LIMIT = 20 -- s, then he plays with what is there
local FILM, FILM_LIMIT = { M1 = "intro" }, 6 -- a part that begins with a film: its men and sets are made behind this picture
local PACK, PACK_LIMIT = 12, 12 -- things in one call, s for all of them
local ALL = { "camera", "look", "move", "act", "arms", "hud" }
local REST = { "look", "move", "act", "arms", "hud" }

local Loader = {}
local gui = Ui.gui("HitLoading", 13, "full")
local black, canvas, title, line, bar, fill
local token, number, on = nil, 0, false -- number: a new one with every picture, old threads stop
local since = 0
local texts -- fades of title and line

local function info(t)
	return TweenInfo.new(t[1], t[2], t[3])
end
local function make(class, parent, props)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function round(parent, r)
	make("UICorner", parent, { CornerRadius = r })
end
black = make("TextButton", gui, { Name = "Black", Text = "", AutoButtonColor = false, Selectable = false, Visible = false, BorderSizePixel = 0, BackgroundColor3 = Color3.new(0, 0, 0), Size = UDim2.fromScale(1, 1) })
canvas = Ui.canvas(gui, "middle")
canvas.Visible, canvas.ZIndex = false, 2
title = Ui.text(canvas, { name = "Title", text = " ", css = LOOK.title.css, space = LOOK.title.space, caps = true, align = "center", fit = 1100 })
line = Ui.text(canvas, { name = "Line", text = " ", css = LOOK.line.css, weight = "Regular", color = Ui.C[LOOK.line.color], align = "center" })
for _, e in { { title, LOOK.title }, { line, LOOK.line } } do
	e[1].gui.AnchorPoint, e[1].gui.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(e[2].x, e[2].y)
end
do -- the thin line with its glow and its bright end
	local b = LOOK.bar
	bar = make("Frame", canvas, { Name = "Bar", Visible = false, BorderSizePixel = 0, BackgroundColor3 = Ui.C.WHITE, BackgroundTransparency = b.back, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(b.x, b.y), Size = UDim2.fromOffset(b.w, b.h) })
	fill = make("Frame", bar, { Name = "Fill", BackgroundTransparency = 1, Size = UDim2.fromScale(0, 1) })
	for _, g in LOOK.glow do
		round(make("Frame", fill, { Name = "Glow", BorderSizePixel = 0, BackgroundColor3 = Ui.C.RED, BackgroundTransparency = g[2], AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -g[1] / 2, 0.5, 0), Size = UDim2.new(1, g[1], 0, b.h + g[1]) }), UDim.new(1, 0))
	end
	make("Frame", fill, { Name = "Line", BorderSizePixel = 0, BackgroundColor3 = Ui.C.RED, Size = UDim2.fromScale(1, 1) })
	local h, t = LOOK.halo, LOOK.tip
	round(make("Frame", fill, { Name = "Halo", BorderSizePixel = 0, BackgroundColor3 = h[3], BackgroundTransparency = h[2], AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(h[1], h[1]) }), UDim.new(1, 0))
	make("Frame", fill, { Name = "Tip", BorderSizePixel = 0, BackgroundColor3 = t.color, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(t.w, t.h) })
end

-- one number moves all parts of something: 0 = gone, 1 = as it was built
local function fader(root)
	local parts, value = {}, make("NumberValue", nil, { Value = 1 })
	local function add(o, p)
		if o[p] < 1 then
			table.insert(parts, { o, p, o[p] })
		end
	end
	for _, o in { root, table.unpack(root:GetDescendants()) } do
		if o:IsA("GuiObject") then
			add(o, "BackgroundTransparency")
		end
	end
	local function put(v)
		for _, e in parts do
			e[1][e[2]] = 1 - (1 - e[3]) * v
		end
	end
	value.Changed:Connect(put)
	return function(from, to, t)
		value.Value = from
		put(from)
		local tween = TweenService:Create(value, info(t), { Value = to })
		tween:Play()
		return tween
	end
end
local barFade = fader(bar)

local function hold(mine) -- the token: whoever still has a menu open gives it away in a moment
	if token and token.alive then
		return
	end
	token = Control.take("menu", ALL, { tag = "loading", noStick = true, wait = 5 })
	if token and (number ~= mine or not on) then
		token:free()
		token = nil
	end
end
local function words(o)
	if o.title then
		title:set(o.title)
	end
	line:set(o.line or " ")
end

function Loader.up()
	return on
end
function Loader.begin(o)
	if on then
		return
	end
	on = true
	number += 1
	local mine = number
	since = os.clock()
	words(o or {})
	bar.Visible = false
	black.BackgroundTransparency, black.Visible, canvas.Visible = 1, true, true
	TweenService:Create(black, info(LOOK.black), { BackgroundTransparency = 0 }):Play()
	for _, t in { title, line } do
		Ui.hide(t, 0)
		Ui.show(t, LOOK.black[1])
	end
	task.spawn(hold, mine)
end

-- ============================================================ what has to be there before he sees it
local once = false -- the sounds of the whole game are here
local function things(map)
	local list, seen = {}, {}
	local function add(o, id)
		if id and id ~= "" and not seen[id] then
			seen[id] = true
			table.insert(list, o)
		end
	end
	local function scan(top)
		for _, o in top:GetDescendants() do
			if o:IsA("MeshPart") then
				add(o, o.MeshId)
				add(o, o.TextureID)
			elseif o:IsA("SurfaceAppearance") then
				local ok, id = pcall(function() -- not every engine lets a script read it
					return o.ColorMap
				end)
				add(o, ok and id)
			elseif o:IsA("Decal") then -- also Texture
				add(o, o.Texture)
			elseif o:IsA("Sound") then
				add(o, o.SoundId)
			end
		end
	end
	if map then
		scan(map)
	end
	for _, m in RS:GetChildren() do -- smoke, sparks, flames: else the first of them is empty. The list is made by build/26_fx.lua
		for _, id in m.Name == "FxIds" and require(m) or {} do
			id = type(id) == "number" and string.format("rbxassetid://%.0f", id) or id -- a whole address when everything lies inside the file
			add(make("Decal", nil, { Texture = id }), id)
		end
	end
	local people = RS:FindFirstChild("People")
	for who, man in people and Places.data().men or {} do
		local model = type(man) == "table" and people:FindFirstChild(tostring(man.body or who)) or people:FindFirstChild(tostring(who))
		if model then
			scan(model)
		end
	end
	for name, fn in { Mix = "list", Voice = "warm" } do -- all short sounds the first time, the voices of this part every time
		local ok, more = pcall(function()
			return not (name == "Mix" and once) and Late.has(name, fn) and Late.get(name)[fn](workspace:GetAttribute("Mission"))
		end)
		for _, s in ok and type(more) == "table" and more or {} do
			if typeof(s) == "Instance" and s:IsA("Sound") then
				add(s, s.SoundId)
			end
		end
	end
	once = true
	return list
end
local function spots(map) -- where he will look first: the engine only gets the last pictures of a surface when it has to draw it
	local list = {}
	local cams = map and map:FindFirstChild("Cams")
	for _, c in cams and cams:GetChildren() or {} do
		if c:IsA("BasePart") and #list < 6 then
			table.insert(list, c.CFrame)
		end
	end
	local start = Places.mark("PlayerStart")
	if start and #list < 4 then
		for i = 0, 3 do
			table.insert(list, start * CFrame.new(0, 4.5, 0) * CFrame.Angles(0, math.rad(90 * i), 0))
		end
	end
	return list
end
local function load(o, mine, tell) -- tell(0..1)
	local stop = os.clock() + LIMIT
	local function over()
		return number ~= mine or os.clock() > stop
	end
	local map = Places.whole(o.map, LIMIT, function() -- it asks every frame
		local m = Places.map()
		tell(m and 0.35 * math.min(0.9, #m:GetDescendants() / math.max(1, m:GetAttribute("Count") or 1)) or 0)
		return over()
	end)
	tell(0.35)
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	local function behind(fn, limit) -- something that must not hold everything up when it hangs
		local through = false
		task.spawn(function()
			local ok, err = pcall(fn)
			if not ok then
				warn("Loader: " .. tostring(err))
			end
			through = true
		end)
		limit += os.clock()
		while not through and os.clock() < limit and not over() do
			task.wait()
		end
	end
	if Late.has("Debris", "warm") then -- the pieces of glass, wood and stone are made now, none in a fight
		behind(Late.get("Debris").warm, 2)
	end
	local film = not o.short and FILM[workspace:GetAttribute("Mission")]
	if film and Late.has("Stage", "warm") then
		behind(function()
			Late.get("Stage").warm(film)
		end, FILM_LIMIT)
	end
	local list = things(map)
	local packs, done = math.max(1, math.ceil(#list / PACK)), 0
	for i = 1, packs do
		task.spawn(function()
			local chunk = table.move(list, (i - 1) * PACK + 1, math.min(i * PACK, #list), 1, {})
			if #chunk > 0 then
				pcall(ContentProvider.PreloadAsync, ContentProvider, chunk)
			end
			done += 1
		end)
	end
	local late = os.clock() + PACK_LIMIT
	while done < packs and os.clock() < late and not over() do
		tell(0.35 + 0.45 * done / packs)
		task.wait()
	end
	tell(0.8)
	if not o.short and token and token.alive then -- a look around while nobody sees it
		local views = spots(map)
		local n = 0
		token.cam = function()
			return views[n], 70
		end
		for i, cf in views do
			if over() then
				break
			end
			n = i
			tell(0.8 + 0.15 * i / #views)
			for _ = 1, 8 do
				RunService.RenderStepped:Wait()
			end
		end
		if Settings.get("graphics") == "auto" and Late.has("Graphics", "pick") and not Loader.picked and not over() then -- how much this phone can draw, measured once
			Loader.picked = true
			token.cam = function() -- Graphics moves the camera itself
				return workspace.CurrentCamera.CFrame, 70
			end
			local gaveUp = false -- a slow phone: pick ends after we left, then it must not set the camera back to Scriptable
			behind(function()
				Late.get("Graphics").pick(function()
					return gaveUp or over()
				end)
			end, 5)
			gaveUp = true
		end
	end
	if token and token.alive then -- from here on the camera is his own again: the director says where he looks first, before the black goes
		token:free({ blend = 0 })
		token = Control.take("menu", REST, { tag = "loading", noStick = true })
	end
	tell(1)
end

function Loader.run(o)
	o = o or {}
	if not on then
		Loader.begin(o)
		black.BackgroundTransparency = 0 -- it was dark already
	else
		words(o)
	end
	local mine = number
	local look = o.short and LOOK.short or LOOK
	local target, shown, through = 0, 0, false
	task.spawn(function()
		local ok, err = xpcall(load, debug.traceback, o, mine, function(p)
			target = math.max(target, p)
		end)
		if not ok then
			warn("Loader: " .. tostring(err))
		end
		target, through = 1, true
	end)
	local function nap(t)
		local stop = os.clock() + t
		while number == mine and os.clock() < stop do
			task.wait()
		end
		return number == mine
	end
	if not nap(math.max(0, since + LOOK.black[1] + LOOK.alone - os.clock())) then
		return
	end
	fill.Size, bar.Size, bar.Visible = UDim2.fromScale(0, 1), UDim2.fromOffset(LOOK.bar.w, LOOK.bar.h), true
	barFade(0, 1, LOOK.bar_in)
	local limit = os.clock() + LIMIT + 6
	while number == mine and not (through and shown >= 1) and os.clock() < limit do
		local dt = math.min(RunService.RenderStepped:Wait(), 1 / 20) -- after a long frame it goes on, it does not jump
		shown = math.min(target, shown + dt / (o.short and LOOK.quick or LOOK.least))
		fill.Size = UDim2.fromScale(shown, 1)
	end
	if not nap(LOOK.full) then
		return
	end
	for _, p in fill:GetChildren() do -- it is full: one white blink, then it closes to the middle
		local c = p.BackgroundColor3
		p.BackgroundColor3 = Ui.C.WHITE
		TweenService:Create(p, info(LOOK.flash), { BackgroundColor3 = c }):Play()
	end
	if not nap(LOOK.wait) then
		return
	end
	TweenService:Create(bar, info(look.close), { Size = UDim2.fromOffset(0, LOOK.bar.h) }):Play()
	barFade(1, 0, look.close)
	if not nap(look.close[1]) then
		return
	end
	bar.Visible = false
	nap(look.pause)
	for _, t in { title, line } do
		Ui.hide(t, look.title_out[1])
	end
	nap(look.title_out[1] + look.rest)
end

function Loader.away()
	if not on then
		return
	end
	on = false
	number += 1
	local mine = number
	if token then
		local t = token
		token = nil
		t:free()
	end
	canvas.Visible, bar.Visible = false, false
	local tween = TweenService:Create(black, info(LOOK.away), { BackgroundTransparency = 1 })
	tween:Play()
	task.delay(LOOK.away[1], function()
		if number == mine then
			black.Visible = false
		end
	end)
end

return Loader
