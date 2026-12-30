-- THE HIT: what he takes into his hands (client, ReplicatedStorage.Wheel). Roblox's own tool row is off, this is the only way to change.
-- Tap SWAP (Q, Y) = the thing he held before. Hold it = everything stands around the middle of the screen: slide the finger (move the mouse, push the right stick) towards one, let go = it is in his hand.
-- Eight places that never change, so the thumb learns them. Two of one kind share a place: go back to the middle and there again = the other one. The game does not wait meanwhile.
--   Wheel.enable(on)                     MissionClient: only while he plays
--   Wheel.down(finger) Wheel.up()        HitHUD: the button or the key goes down, comes up. finger = InputObject or nil
--   Wheel.pick(n) Wheel.step(-1 | 1)     HitHUD: number keys (1 = top, then clockwise, the same number again = the other one of that place), mouse wheel = the next one
--   Wheel.next() -> icon, word           what a tap would give, nil = he has nothing to change to
--   Wheel.list() -> { names }            what he has, in the order of the places, "" = bare hands
--   Wheel.open() -> boolean
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer

local Control = require(RS:WaitForChild("Control"))
local Ui = require(RS:WaitForChild("Ui"))

-- ============================================================ THE LOOK: all numbers, only here (px = points on an iPhone 11)
local LOOK = {
	wide = 262, high = 146, -- from the middle to the middle of a gun: beside it, over it
	picture = { 86, 56 }, up = 4,
	dark = 0.55, -- how much darker the world gets
	clear = 0.12, -- a gun he does not point at
	dab = { 168, 122 }, -- the yellow paint under the one he points at
	word = 40, rounds = 20, gap = 0,
	show = 0.12, hide = 0.10,
}
local HOLD = 0.22 -- s until a tap is a hold
local AGAIN = 0.25 -- s between two changes: the hands need them
local DEAD = 6 -- points around the start of the finger that point nowhere
local THUMB = 22 -- the ring is big, the way of the thumb is not: its middle comes along, so a small move back chooses again (user, 2026-12-30)
local MOUSE = { 10, 60 } -- the same for the mouse, and how far it can run away
local STICK = 0.5

-- the places, 1 = top, clockwise. Name of the tool, icon and word of the button, name and picture on the ring
local PLACES = {
	{ { "", "Fist", "FISTS", "FISTS", "Fist", { 86, 106, 340, 332 } }, { "Knife", "Knife", "KNIFE", "KNIFE", "Knife" } }, -- the fist is a picture of a button: only its drawn part
	{ { "USP Compact", "Gun_USP", "USP", "USP COMPACT", "Gun_USP" } },
	{ { "USP Compact SD", "Gun_USPSD", "USP SD", "USP COMPACT SD", "Gun_USPSD" } },
	{ { "Mini Uzi", "Gun_Uzi", "UZI", "MINI UZI", "Gun_Uzi" } },
	{ { "Remington 870", "Gun_R870", "870", "REMINGTON 870", "Gun_R870" } },
	{ { "AKM", "Gun_AKM", "AKM", "AKM", "Gun_AKM" }, { "M4A1", "Gun_M4A1", "M4A1", "M4A1", "Gun_M4A1" } },
	{ { "AWM", "Gun_AWM", "AWM", "AWM", "Gun_AWM" } },
	{ { "Desert Eagle", "Gun_Deagle", "DEAGLE", "DESERT EAGLE", "Gun_Deagle" }, { "Gold Desert Eagle", "Gun_Deagle", "GOLD", "GOLDEN DEAGLE", "Gun_Deagle" } },
}
local Wheel = {}
local info, order = {}, {}
for i, place in PLACES do
	for n, t in place do
		info[t[1]], order[t[1]] = t, i * 10 + n
	end
end

-- ============================================================ what he has
local list, now, last, newest = { "" }, "", nil, nil
local tap = nil -- what a tap takes
local on = true
local function each(fn)
	for _, box in { player:FindFirstChildOfClass("Backpack") or false, player.Character or false } do
		for _, t in box and box:GetChildren() or {} do
			if t:IsA("Tool") and info[t.Name] then
				fn(t)
			end
		end
	end
end
local waiting = false
local function look() -- something came or went: many news in one frame are one
	waiting = false
	table.clear(list)
	table.insert(list, "")
	local held = ""
	each(function(t)
		if not table.find(list, t.Name) then
			table.insert(list, t.Name)
		end
		if t.Parent == player.Character then
			held = t.Name
		end
	end)
	table.sort(list, function(a, b)
		return order[a] < order[b]
	end)
	if held ~= now and Control.free("arms") then -- a tool that somebody put away for a moment is still his choice
		last, now = now, held
	end
	if newest and not table.find(list, newest) then
		newest = nil
	end
	tap = nil
	for _, name in { last or false, newest or false, list[#list], list[1] } do
		if name and name ~= now and table.find(list, name) then
			tap = name
			break
		end
	end
end
local function news()
	if not waiting then
		waiting = true
		task.delay(0.05, look)
	end
end
local function watch(box, bag)
	if not box then
		return
	end
	box.ChildAdded:Connect(function(t)
		if t:IsA("Tool") then
			if bag and info[t.Name] and not table.find(list, t.Name) then
				newest = t.Name
			end
			news()
		end
	end)
	box.ChildRemoved:Connect(function(t)
		if t:IsA("Tool") then
			news()
		end
	end)
	news()
end
player.ChildAdded:Connect(function(o)
	if o:IsA("Backpack") then
		watch(o, true)
	end
end)
player.CharacterAdded:Connect(function(c)
	now, last = "", nil
	watch(c)
end)
watch(player:FindFirstChildOfClass("Backpack"), true)
watch(player.Character)
Control.onChange(function(thing)
	if thing == "arms" then
		news()
	end
end)

local changed = -9
local function take(name)
	if on and name and name ~= now and os.clock() - changed >= AGAIN and Control.free("arms") and Control.free("act") and table.find(list, name) then
		changed = os.clock()
		Control.hand(name ~= "" and name or false)
	end
end
local function ofPlace(n, not_) -- the thing of this place he has. not_ = rather the other one, if there are two
	local first
	for _, t in PLACES[n] or {} do
		if table.find(list, t[1]) then
			if t[1] ~= not_ then
				return t[1]
			end
			first = t[1]
		end
	end
	return first
end
function Wheel.next()
	if on and tap then
		return info[tap][2], info[tap][3]
	end
	return nil
end
function Wheel.list()
	return table.clone(list)
end
function Wheel.pick(n)
	take(ofPlace(n, now))
end
function Wheel.step(by)
	take(list[((table.find(list, now) or 1) - 1 + by) % #list + 1])
end

-- ============================================================ the ring
local gui = Ui.gui("HitWheel", 6, "full")
local dim, box, title, rounds, mark -- made when he holds SWAP for the first time
local pictures = {}
local token, at, chosen = nil, nil, nil -- at = place he points at, chosen = the thing there
local press, waitingTap = 0, 0 -- number of the last time the button went down, and the press that may still become a tap
local finger, from = nil, nil -- his finger and where it went down
local mouse = Vector2.zero -- how far the mouse went since the ring came

local function make(class, parent, props)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function build()
	dim = make("Frame", gui, { Name = "Dim", BackgroundColor3 = Ui.C.BLACK, BackgroundTransparency = 1 - LOOK.dark, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Visible = false })
	box = make("Frame", dim, { Name = "Ring", BackgroundTransparency = 1, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, 0) })
	for i in PLACES do
		pictures[i] = make("ImageLabel", box, { Name = "Place" .. i, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ImageColor3 = Ui.C.WHITE })
	end
	mark = Ui.paint(box, "DabGold", 0, 0, 0, 0, { Name = "Mark", AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 0 })
	title = Ui.text(box, { name = "Name", text = " ", css = LOOK.word, caps = true, align = "center", shadow = true })
	rounds = Ui.text(box, { name = "Rounds", text = " ", css = LOOK.rounds, weight = "Regular", color = Ui.C.LABEL, align = "center", shadow = true })
	title.gui.AnchorPoint, rounds.gui.AnchorPoint = Vector2.new(0.5, 1), Vector2.new(0.5, 0)
end
local function put(i, open_) -- the middle of place i
	local a = math.rad(-90 + (i - 1) * 45)
	return math.floor(math.cos(a) * Ui.px(LOOK.wide) * open_ + 0.5), math.floor(math.sin(a) * Ui.px(LOOK.high) * open_ + 0.5)
end
local function place()
	if not token then
		return
	end
	box.Position = UDim2.new(0.5, 0, 0.5, -Ui.px(LOOK.up))
	local w, high = Ui.px(LOOK.picture[1]), Ui.px(LOOK.picture[2])
	for i, p in pictures do
		p.Position, p.Size = UDim2.fromOffset(put(i, 1)), UDim2.fromOffset(w, high)
	end
	mark.Size = UDim2.fromOffset(Ui.px(LOOK.dab[1]), Ui.px(LOOK.dab[2]))
	if at then
		mark.Position = UDim2.fromOffset(put(at, 1))
	end
	title.gui.Position, rounds.gui.Position = UDim2.fromOffset(0, Ui.px(LOOK.gap)), UDim2.fromOffset(0, Ui.px(LOOK.gap))
end
local function draw(p, name)
	local r = info[name][6]
	p.Image = Ui.image(info[name][5])
	p.ImageRectOffset, p.ImageRectSize = r and Vector2.new(r[1], r[2]) or Vector2.zero, r and Vector2.new(r[3], r[4]) or Vector2.zero
end
local function show(name) -- the words in the middle: what he points at, else what he holds
	title:set(info[name][4])
	local left
	each(function(t)
		if t.Name == name then
			left = t:GetAttribute("Left") or t:GetAttribute("Load")
		end
	end)
	rounds:set(left and left.X >= 0 and string.format("%d / %d", left.X, left.Y) or " ")
end
local function choose(i) -- a place, or nil = back in the middle
	if i == at then
		return
	end
	at = i
	local name = i and ofPlace(i, i == order[chosen or now] // 10 and (chosen or now) or nil)
	if i and not name then -- nothing there yet
		at = nil
	end
	chosen = name or chosen
	for n, p in pictures do
		p.ImageTransparency = n == at and 0 or p:GetAttribute("Clear") or LOOK.clear
		p.ImageColor3 = n == at and Ui.C.INK or Ui.C.W
	end
	if name then
		draw(pictures[i], name)
	end
	mark.Visible = at ~= nil
	if at then
		Ui.sound("ui_tick")
		Ui.sweep(mark, 0.16)
	end
	show(at and chosen or now)
	place()
end
local function point(x, y) -- a way from the middle, x to the right, y down
	local to, best, far = math.deg(math.atan2(y, x)) + 90, nil, 100
	for i in PLACES do -- the nearest place where something stands: he need not hit it exactly
		local off = ofPlace(i) and math.abs((to - (i - 1) * 45 + 180) % 360 - 180)
		if off and off < far then
			best, far = i, off
		end
	end
	choose(best)
end
local function close(pick)
	local name = pick and at and chosen
	press += 1
	finger = nil
	if token then
		local t = token
		token = nil
		t:free()
		Ui.hide(dim, LOOK.hide)
		if name then
			take(name)
		end
	end
	at, chosen = nil, nil
end
local function open()
	token = Control.take("pickup", { "look" }, { tag = "wheel", lost = close })
	if not token then
		return
	end
	if not dim then
		build()
	end
	mouse, at, chosen = Vector2.zero, nil, nil
	for i, p in pictures do
		local name = ofPlace(i) -- what stands there: the one he holds, if it is of this place
		name = order[now] // 10 == i and now or name
		p.Visible = name ~= nil
		if name then
			draw(p, name)
		end
		p.ImageTransparency = LOOK.clear
	end
	mark.Visible = false
	show(now)
	place()
	for i, p in pictures do -- they fly out from the middle to their places
		p.ImageColor3 = Ui.C.W
		p.Position = UDim2.fromOffset(put(i, 0.72))
		game:GetService("TweenService"):Create(p, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(put(i, 1)) }):Play()
	end
	Ui.sound("ui_ring")
	Ui.show(dim, LOOK.show)
end
Ui.changed:Connect(place)
task.spawn(function() -- the pictures are there before he holds the button for the first time
	local names = {}
	for _, t in info do
		table.insert(names, Ui.image(t[5]))
	end
	pcall(ContentProvider.PreloadAsync, ContentProvider, names)
end)

function Wheel.open()
	return token ~= nil
end
function Wheel.down(input)
	if not on or token or #list < 2 then
		return
	end
	press += 1
	local my = press
	waitingTap = my
	finger, from = input, input and Vector2.new(input.Position.X, input.Position.Y)
	task.delay(HOLD, function()
		if press == my then
			press += 1 -- it is no tap any more
			open()
		end
	end)
end
function Wheel.up()
	if token then
		close(true)
	elseif press == waitingTap then
		press += 1
		take(tap)
	end
end
function Wheel.enable(yes)
	on = yes ~= false
	if not on then
		close(false)
	end
end
UIS.InputChanged:Connect(function(input)
	if not token then
		return
	elseif input == finger then
		local x, y = input.Position.X - from.X, input.Position.Y - from.Y
		if x * x + y * y >= DEAD * DEAD then
			local long = math.sqrt(x * x + y * y)
			if long > THUMB then
				from += Vector2.new(x, y) * (1 - THUMB / long)
			end
			point(x, y)
		else
			choose(nil)
		end
	elseif input.UserInputType == Enum.UserInputType.MouseMovement then
		mouse += Vector2.new(input.Delta.X, input.Delta.Y)
		if mouse.Magnitude > MOUSE[2] then
			mouse = mouse.Unit * MOUSE[2]
		end
		if mouse.Magnitude >= MOUSE[1] then
			point(mouse.X, mouse.Y)
		else
			choose(nil)
		end
	elseif input.KeyCode == Enum.KeyCode.Thumbstick2 and input.Position.Magnitude >= STICK then
		point(input.Position.X, -input.Position.Y)
	end
end)

return Wheel
