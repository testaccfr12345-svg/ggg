-- THE HIT: the loading picture (client, ReplicatedStorage.Loader): the title in worn white paint, a torn picture of the shop, a painted yellow bar (ui/paint/ui.html 09, approved)
--   Loader.begin(o)      black and the title come at once, before anybody knows how long it takes (a card was tapped, the director loads a map). Does nothing when the picture is there already
--   Loader.run(o)        the line fills while everything loads that is seen first. Yields until the end of the picture (its black stays), as long as something still arrives
--   Loader.after(o)      after a film: waits for what stands around him, shows the picture only if that is not here yet
--   Loader.away()        the world stands: the black goes, the player has his hands back at once
--   Loader.up() -> boolean
-- o = { title, line = one sentence under it, day, short = true: the quick ending (from the save, a new place in the middle of a part), map = name }
-- While the picture is there it holds the token "menu": nobody walks, shoots or sees anything.
local MaterialService = game:GetService("MaterialService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fetch = require(RS:WaitForChild("Fetch"))
local Ui = require(RS:WaitForChild("Ui"))
local Control = require(RS:WaitForChild("Control"))
local Places = require(RS:WaitForChild("Places"))
local Settings = require(RS:WaitForChild("Settings"))
local Late = require(RS:WaitForChild("Late"))

-- ============================================================ THE LOOK: all numbers, only here (px of the 1280 x 720 canvas)
local S, D = Enum.EasingStyle, Enum.EasingDirection
local LOOK = {
	title = { css = 76, x = 448, y = 62 },
	line = { css = 15, x = 448, y = 345 },
	bar = { w = 400, h = 9, x = 448, y = 378 },
	count = { css = 15, x = 660, y = 378, after = 7 }, -- a slow phone: how far it is, after so many seconds
	-- times (s)
	black = { 0.35, S.Quad, D.Out }, alone = 0.8, bar_in = { 0.25, S.Quint, D.Out },
	least = 2.6, quick = 0.7, -- the line needs at least so long
	full = 0.25, flash = { 0.35, S.Quad, D.Out }, wait = 0.12, close = { 0.35, S.Quint, D.In },
	pause = 0.5, title_out = { 1.4, S.Sine, D.InOut }, rest = 0.7, -- + what the director needs = the second of black he knows
	away = { 0.45, S.Sine, D.InOut },
	short = { close = { 0.2, S.Quint, D.In }, pause = 0, title_out = { 0.4, S.Sine, D.InOut }, rest = 0 },
}
local LIMIT, STILL = 330, 45 -- s at most · nothing new has come for so long: then he plays with what is there. A phone on a bad line gets 100 KB a second (his does), and a film without heads is worse than waiting
local FILM, FILM_LIMIT = { M1 = "intro" }, 6 -- a part that begins with a film: its men and sets are made behind this picture
local BIG = { HitAir = true, HitPlaces = true, HitHands = true } -- beds and long files: they may come while he plays
local BEHIND = { ShopBurnt = true, FilmRoom = true } -- sets of the second half of the film: they come while the first half runs
local SPEAKS = { V_PEOPLE = true, V_NEW = true } -- the files with the lines of Marco and Vargo in the opening film
local STREET = 55 -- studs around the start that the film shows
local NEAR, WHOLE = 110, 12 -- studs around the start that have to be there · s he waits for the rest of the map too, then it comes while he plays
local ALL = { "camera", "look", "move", "act", "arms", "hud" }
local REST = { "look", "move", "act", "arms", "hud" }

local Loader = {}
local gui = Ui.gui("HitLoading", 13, "full")
local black, canvas, title, line, bar, fill, count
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
canvas = Ui.canvas(gui, "middle", 896, 414)
canvas.Visible, canvas.ZIndex = false, 2
local photo = Ui.paint(canvas, "PicWide", 448, 223, 944, 222, { Name = "Photo", AnchorPoint = Vector2.new(0.5, 0.5) })
title = Ui.text(canvas, { name = "Title", text = " ", css = LOOK.title.css, caps = true, align = "center", fit = 760 })
local worn = Ui.worn(title.gui, Color3.new(0, 0, 0), 10, 10, 90, 300)
line = Ui.text(canvas, { name = "Line", text = " ", css = LOOK.line.css, family = "Merriweather", weight = "Regular", color = Ui.C.LABEL, align = "center" })
count = Ui.text(canvas, { name = "Count", text = " ", css = LOOK.count.css, weight = "Regular", color = Ui.C.GREY, align = "left" })
count.gui.AnchorPoint, count.gui.Position = Vector2.new(0, 0.5), UDim2.fromOffset(LOOK.count.x, LOOK.count.y)
for _, e in { { title, LOOK.title }, { line, LOOK.line } } do
	e[1].gui.AnchorPoint, e[1].gui.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(e[2].x, e[2].y)
end
do
	local b = LOOK.bar
	local painted = Ui.line(canvas, { name = "Fills", w = b.w, h = b.h })
	bar, fill = painted.gui, painted.fill
	bar.Visible, bar.AnchorPoint, bar.Position = false, Vector2.new(0.5, 0.5), UDim2.fromOffset(b.x, b.y)
	fill.Size = UDim2.fromScale(0, 1)
	local function wide() -- the picture reaches over both edges of every screen
		local w, h = Ui.screen()
		photo.Size = UDim2.fromOffset(math.max(1040, w / math.max(0.01, canvas.Fit.Scale) + 140), 222)
	end
	photo.ScaleType = Enum.ScaleType.Crop
	Ui.changed:Connect(wide)
	wide()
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
		if o:IsA("ImageLabel") then
			add(o, "ImageTransparency")
		elseif o:IsA("GuiObject") then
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
		worn.Size = UDim2.fromOffset(title.width + 8, title.height)
		worn.ImageRectSize = Vector2.new(1024, 1024 * title.height / math.max(1, title.width))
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
	bar.Visible, count.gui.Visible = false, false
	black.BackgroundTransparency, black.Visible, canvas.Visible = 1, true, true
	TweenService:Create(black, info(LOOK.black), { BackgroundTransparency = 0 }):Play()
	for _, t in { title, line, photo } do
		Ui.hide(t, 0)
		Ui.show(t, LOOK.black[1])
	end
	photo.Position = UDim2.fromOffset(436, 223)
	TweenService:Create(photo, TweenInfo.new(14, Enum.EasingStyle.Linear), { Position = UDim2.fromOffset(460, 223) }):Play()
	task.spawn(hold, mine)
end

-- ============================================================ what has to be there before he sees it
local HEAR = 200 -- s at most for all sounds the first time, then he plays and the rest comes while he does
local sounds -- all of them, one job for the whole game (user, 30 Dec 2026: "load all", nothing may load while he plays)
local heard = false
local function silent(list, stop, tell) -- every sound runs once at volume 0: then the phone has really unpacked it
	for i = 1, #list, 8 do
		local some = table.move(list, i, math.min(i + 7, #list), 1, {})
		for _, s in some do
			if s.IsLoaded then
				s.Volume = 0
				s:Play()
			end
		end
		local till = os.clock() + 0.15
		repeat
			task.wait()
		until os.clock() > till
		for _, s in some do
			s:Stop()
		end
		tell(math.min(1, (i + 7) / #list))
		if os.clock() > stop then
			return
		end
	end
end
local function pictures(o) -- the addresses this thing needs from the net
	if o:IsA("MeshPart") then
		return o.MeshId, o.TextureID
	elseif o:IsA("SurfaceAppearance") then
		local ok, id = pcall(function() -- not every engine lets a script read it
			return o.ColorMap
		end)
		return ok and id or nil
	elseif o:IsA("Decal") then -- also Texture
		return o.Texture
	elseif o:IsA("Sound") then
		return o.SoundId
	end
	return nil
end
local function things(map, film) -- -> what has to be there, what may come while he plays. Both in the order he needs it
	local must, soon, later, seen = {}, {}, {}, {} -- soon: before he walks himself
	local function add(list, o, ...)
		local new = false
		for _, id in { ... } do
			if id ~= "" and not seen[id] then
				seen[id], new = true, true
			end
		end
		if new then
			table.insert(list, o)
		end
	end
	local function scan(top, list)
		for _, o in top:GetDescendants() do
			add(list or must, o, pictures(o))
		end
	end
	local function walls(top, list) -- the walls of its rooms: they were plain for a moment and then jumped to brick
		for _, p in top:GetDescendants() do
			local v = p:IsA("BasePart") and p.MaterialVariant ~= "" and MaterialService:FindFirstChild(p.MaterialVariant, true)
			if v then
				add(list, v, "look " .. p.MaterialVariant)
			end
		end
	end
	local second = {}
	for _, top in film and Late.has("Stage", "things") and Late.get("Stage").things(film) or {} do
		for _, x in top:GetChildren() do
			if BEHIND[x.Name] then
				table.insert(second, x)
			else
				scan(x)
				walls(x, must)
			end
		end
	end
	for _, x in second do
		scan(x, soon)
		walls(x, soon)
	end
	for name, fn in { Voice = "warm" } do -- the voices of this part every time, all short sounds the first time
		local ok, more = pcall(function()
			return Late.has(name, fn) and Late.get(name)[fn](workspace:GetAttribute("Mission"))
		end)
		for _, s in ok and type(more) == "table" and more or {} do
			if typeof(s) == "Instance" and s:IsA("Sound") then
				add(BIG[s.Name] and not (film and s.Name == "HitHands") and later or film and string.find(s.Name, "^V_") and not SPEAKS[s.Name] and soon or must, s, s.SoundId) -- in the film only Marco and Vargo speak, and its doors, boots and shells lie in HitHands
			end
		end
	end
	if map then -- what stands next to him first
		local rows, from = {}, {}
		local start, me = Places.mark("PlayerStart"), Players.LocalPlayer.Character
		for _, at in { start and start.Position or false, me and me:GetPivot().Position or false } do
			if at then
				table.insert(from, at)
			end
		end
		local function note(o, part, ...)
			local far = #from > 0 and math.huge or 0
			for _, at in from do
				far = math.min(far, (part.Position - at).Magnitude - part.Size.Magnitude / 2)
			end
			table.insert(rows, { far = far, o = o, ids = { ... } })
		end
		for _, o in map:GetDescendants() do
			local a, b = pictures(o)
			local part = o:IsA("BasePart") and o or o:FindFirstAncestorWhichIsA("BasePart")
			if a and part then
				note(o, part, a, b)
			end
			local look = o:IsA("BasePart") and o.MaterialVariant or ""
			if look ~= "" then -- the ground and the walls
				local v = MaterialService:FindFirstChild(look, true)
				if v then
					note(v, part, "look " .. look)
				end
			end
		end
		table.sort(rows, function(x, y)
			return x.far < y.far
		end)
		for _, r in rows do
			add(r.far < (film and STREET or NEAR) and must or r.far < NEAR and soon or later, r.o, table.unpack(r.ids))
		end
	end
	local people = RS:FindFirstChild("People")
	for who, man in people and Places.data().men or {} do
		local model = type(man) == "table" and people:FindFirstChild(tostring(man.body or who)) or people:FindFirstChild(tostring(who))
		if model then
			scan(model, film and soon or must)
		end
	end
	for _, m in RS:GetChildren() do -- smoke, sparks, flames: else the first of them is empty. The list is made by build/26_fx.lua
		for _, id in m.Name == "FxIds" and require(m) or {} do
			id = type(id) == "number" and string.format("rbxassetid://%.0f", id) or id -- a whole address when everything lies inside the file
			add(film and soon or must, make("Decal", nil, { Texture = id }), id)
		end
	end
	return must, soon, later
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
local rest, near -- the far things of this map, they come while he plays · what he needs before he walks himself (only after a film)
local function load(o, mine, tell) -- tell(0..1)
	local stop = os.clock() + LIMIT
	local function over()
		return number ~= mine or os.clock() > stop or os.clock() - math.max(since, Fetch.news) > STILL
	end
	if not sounds and Late.has("Mix", "list") then -- first in the queue, before every picture
		sounds = Fetch.job(table.clone(Late.get("Mix").list()), 1)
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
	Ui.ready(15)
	if token and token.alive then -- up into the empty sky: what the engine draws it also downloads, and that took the line away from the film
		token.cam = function()
			return CFrame.new(0, 9000, 0) * CFrame.Angles(math.rad(85), 0, 0), 30
		end
	end
	local must, soon, later = things(map, film)
	for _, j in { rest or false, near or false } do
		if j then
			j:stop()
		end
	end
	local job = Fetch.job(must, 2)
	near = Fetch.job(soon, 4)
	rest = Fetch.job(later, 6)
	local whole = os.clock() + WHOLE
	local ears = os.clock() + HEAR
	while not over() and (job.done < job.all or sounds and not heard and sounds.done < sounds.all and os.clock() < ears or not film and rest.done < rest.all and os.clock() < whole) do
		local all, done = job.all, job.done
		if sounds and not heard then
			all, done = all + sounds.all * 4, done + sounds.done * 4 -- a sound is bigger than a picture
		end
		tell(0.35 + 0.4 * done / math.max(1, all))
		task.wait()
	end
	if sounds and not heard then
		silent(Late.get("Mix").list(), os.clock() + 8, function(p)
			tell(0.75 + 0.05 * p)
		end)
		heard = sounds.done >= sounds.all
	end
	tell(0.8)
	if not o.short and not film and token and token.alive then -- a look around while nobody sees it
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

function Loader.after(o) -- the film is over (or skipped): what stands around him has to be there before he walks. Shows the picture only when it is needed. Yields
	local job = near
	if not job or job.done >= job.all then
		return
	end
	Loader.begin(o)
	black.BackgroundTransparency = 0
	bar.Visible, count.gui.Visible = true, true
	barFade(0, 1, LOOK.bar_in)
	fill.Size = UDim2.fromScale(0, 1)
	local mine, stop, was = number, os.clock() + LIMIT, -1
	while number == mine and job.done < job.all and os.clock() < stop and os.clock() - Fetch.news < STILL do
		local u = job.done / job.all
		fill.Size = UDim2.fromScale(u, 1)
		if math.floor(u * 100) ~= was then
			was = math.floor(u * 100)
			count:set(was .. " %")
		end
		task.wait()
	end
	if number == mine then
		Loader.away()
	end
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
	fill.Size, bar.Visible = UDim2.fromScale(0, 1), true
	barFade(0, 1, LOOK.bar_in)
	local limit, told = os.clock() + LIMIT + 6, nil
	while number == mine and not (through and shown >= 1) and os.clock() < limit do
		local dt = math.min(RunService.RenderStepped:Wait(), 1 / 20) -- after a long frame it goes on, it does not jump
		shown = math.min(target, shown + dt / (o.short and LOOK.quick or LOOK.least))
		fill.Size = UDim2.fromScale(shown, 1)
		local p = math.floor(shown * 100)
		if p ~= told and os.clock() - since > LOOK.count.after then
			told = p
			count:set(p .. " %")
			count.gui.Visible = true
		end
	end
	count.gui.Visible = false
	if not nap(LOOK.full) then
		return
	end
	if not nap(LOOK.wait) then
		return
	end
	barFade(1, 0, look.close)
	if not nap(look.close[1]) then
		return
	end
	bar.Visible = false
	nap(look.pause)
	for _, t in { title, line, photo } do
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
	canvas.Visible, bar.Visible, count.gui.Visible = false, false, false
	local tween = TweenService:Create(black, info(LOOK.away), { BackgroundTransparency = 1 })
	tween:Play()
	task.delay(LOOK.away[1], function()
		if number == mine then
			black.Visible = false
		end
	end)
end

return Loader
