-- THE HIT: what he takes into his hands (client, ReplicatedStorage.Wheel). Roblox's own tool row is off, this is the only way to change.
-- Tap SWAP (Q, Y) = the thing he held before. Hold it = everything he has stands around the middle: slide the finger (move the mouse, push the right stick) to one, let go = it is in his hand.
-- 1 to 9 = the same things from the top on, clockwise. Mouse wheel = the next one. The game does not wait meanwhile.
--   Wheel.enable(on)                     MissionClient: only while he plays
--   Wheel.down(finger) Wheel.up()        HitHUD: the button or the key goes down, comes up. finger = InputObject or nil
--   Wheel.pick(n) Wheel.step(-1 | 1)     HitHUD: number keys, mouse wheel
--   Wheel.next() -> icon, word           what a tap would give, nil = he has nothing to change to
--   Wheel.list() -> { names }            what he has, in the order of the ring, "" = bare hands
--   Wheel.open() -> boolean
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer

local Control = require(RS:WaitForChild("Control"))
local Ui = require(RS:WaitForChild("Ui"))

-- name of the tool, icon and short word of the button, name and picture on the ring. The order is the order of the ring
local THINGS = {
	{ "", "Fist", "FISTS", "FISTS", "Fist" },
	{ "Knife", "Knife", "KNIFE", "KNIFE", "Knife" },
	{ "USP Compact", "Gun_USP", "USP", "USP COMPACT", "Row_USP" },
	{ "USP Compact SD", "Gun_USPSD", "USP SD", "USP COMPACT SD", "Row_USPSD" },
	{ "Desert Eagle", "Gun_Deagle", "DEAGLE", "DESERT EAGLE", "Row_Deagle" },
	{ "Gold Desert Eagle", "Gun_Deagle", "GOLD", "GOLD DESERT EAGLE", "Row_Deagle" },
	{ "Mini Uzi", "Gun_Uzi", "UZI", "MINI UZI", "Row_Uzi" },
	{ "Remington 870", "Gun_R870", "870", "REMINGTON 870", "Row_R870" },
	{ "AKM", "Gun_AKM", "AKM", "AKM", "Row_AKM" },
	{ "M4A1", "Gun_M4A1", "M4A1", "M4A1", "Row_M4A1" },
	{ "AWM", "Gun_AWM", "AWM", "AWM", "Row_AWM" },
}
-- ============================================================ THE LOOK of the ring: all numbers, only here (px = points on an iPhone 11)
local LOOK = {
	radius = { 172, 112 }, -- from the middle of the screen to the middle of a plate: sideways, up and down
	plate = { 124, 44 }, corner = 4, dark = 0.85, edge = 0.12, row = { 96, 36 }, -- one plate and the gun on it
	mine = 0.7, -- edge of the thing he holds
	word = { 15, 2 }, rounds = { 13, 1 }, -- css, space
	free = 168, -- points from the right edge that belong to SWAP and the thumb on it
	show = 0.12, hide = 0.10,
}
local waitingTap = 0 -- the press that may still become a tap
local HOLD = 0.22 -- s until a tap is a hold
local AGAIN = 0.25 -- s between two changes: the hands need them
local SLIDE = 16 -- points from where the finger went down until it points somewhere
local MOUSE = { 10, 60 } -- the same for the mouse, and how far it can run away
local STICK = 0.5

local Wheel = {}
local info, order = {}, {}
for i, t in THINGS do
	info[t[1]], order[t[1]] = t, i
end

-- ============================================================ what he has
local list, now, last, newest = { "" }, "", nil, nil
local tap = nil -- what a tap takes
local on = true
local function tools(fn)
	for _, box in { player:FindFirstChildOfClass("Backpack"), player.Character } do
		for _, t in box:GetChildren() do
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
	tools(function(t)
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
	take(list[n])
end
function Wheel.step(by)
	take(list[((table.find(list, now) or 1) - 1 + by) % #list + 1])
end

-- ============================================================ the ring
local gui = Ui.gui("HitWheel", 6, "full")
local box, title, rounds -- made when he holds SWAP for the first time
local plates = {}
local token, chosen, press = nil, nil, 0 -- press = number of the last time the button went down
local finger, from = nil, nil -- his finger and where it went down
local mouse = Vector2.zero -- how far the mouse went since the ring came
local shown = {} -- the things on the ring: they stay the same until it goes

local function make(class, parent, props)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function build()
	box = make("Frame", gui, { Name = "Ring", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), Visible = false })
	title = Ui.text(box, { name = "Name", text = " ", css = LOOK.word[1], space = LOOK.word[2], caps = true, align = "center", shadow = true })
	rounds = Ui.text(box, { name = "Rounds", text = " ", css = LOOK.rounds[1], space = LOOK.rounds[2], weight = "SemiBold", color = Ui.C.FROM, align = "center", shadow = true })
	title.gui.AnchorPoint, rounds.gui.AnchorPoint = Vector2.new(0.5, 1), Vector2.new(0.5, 0)
end
local function plate(i)
	local p = plates[i]
	if not p then
		p = { gui = make("Frame", box, { Name = "Plate" .. i, AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = Ui.C.BG, BackgroundTransparency = 1 - LOOK.dark }) }
		make("UICorner", p.gui, { CornerRadius = UDim.new(0, LOOK.corner) })
		p.edge = make("UIStroke", p.gui, { Color = Ui.C.WHITE, Transparency = 1 - LOOK.edge, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, BorderStrokePosition = Enum.BorderStrokePosition.Inner })
		p.picture = make("ImageLabel", p.gui, { Name = "Picture", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ImageColor3 = Ui.C.WHITE })
		plates[i] = p
	end
	return p
end
local function place() -- around the middle of the screen, but never under the finger on SWAP
	if not token then
		return
	end
	local w, h = Ui.screen()
	local _, _, right = Ui.safe()
	local rx, ry = Ui.px(LOOK.radius[1]), Ui.px(LOOK.radius[2])
	local wide, high = Ui.px(LOOK.plate[1]), Ui.px(LOOK.plate[2])
	local x = if Ui.touch() then math.min(w / 2, w - right - LOOK.free - wide / 2 - rx) else w / 2
	box.Position = UDim2.fromOffset(math.floor(x + 0.5), math.floor(h / 2 + 0.5))
	for i in shown do
		local a = math.rad(-90 + (i - 1) * 360 / #shown)
		local p = plates[i]
		p.gui.Position = UDim2.fromOffset(math.floor(math.cos(a) * rx + 0.5), math.floor(math.sin(a) * ry + 0.5))
		p.gui.Size = UDim2.fromOffset(wide, high)
		p.picture.Size = UDim2.fromOffset(Ui.px(LOOK.row[1]), Ui.px(LOOK.row[2]))
	end
	title.gui.Position, rounds.gui.Position = UDim2.fromOffset(0, Ui.px(2)), UDim2.fromOffset(0, Ui.px(2))
end
local function words(name) -- the thing he points at, else the one he holds
	title:set(info[name][4] or info[name][3])
	local left
	tools(function(t)
		if t.Name == name then
			left = t:GetAttribute("Left") or t:GetAttribute("Load")
		end
	end)
	rounds:set(left and left.X >= 0 and left.X .. " / " .. left.Y or " ")
end
local function choose(i)
	if i ~= chosen then
		chosen = i
		for n in shown do
			plates[n].gui.BackgroundColor3 = n == i and Ui.C.RED or Ui.C.BG
		end
		words(i and shown[i] or now)
	end
end
local function point(x, y) -- a way from the middle, x to the right, y down
	local n = #shown
	choose(math.floor((math.deg(math.atan2(y, x)) + 90) / (360 / n) + 0.5) % n + 1)
end
local function close(pick)
	local name = pick and chosen and shown[chosen]
	press += 1
	finger, chosen = nil, nil
	if token then
		local t = token
		token = nil
		t:free()
		Ui.hide(box, LOOK.hide)
		if name then
			take(name)
		end
	end
end
local function open()
	token = Control.take("pickup", { "look" }, { tag = "wheel", lost = close })
	if not token then
		return
	end
	if not box then
		build()
	end
	table.clear(shown)
	mouse, chosen = Vector2.zero, false
	for i, name in list do
		shown[i] = name
		local p = plate(i)
		p.picture.Image = Ui.image(info[name][5])
		p.gui.Visible = true
		p.edge.Transparency = 1 - (name == now and LOOK.mine or LOOK.edge)
	end
	for i = #shown + 1, #plates do
		plates[i].gui.Visible = false
	end
	place()
	choose(nil)
	Ui.show(box, LOOK.show)
end
Ui.changed:Connect(place)

function Wheel.open()
	return token ~= nil
end
function Wheel.down(input)
	if not on or token or #list < 2 then
		return
	end
	press += 1
	local my = press
	finger, from = input, input and Vector2.new(input.Position.X, input.Position.Y)
	task.delay(HOLD, function()
		if press == my then
			press += 1 -- it is no tap any more
			open()
		end
	end)
	waitingTap = my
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
		if x * x + y * y >= SLIDE * SLIDE then
			point(x, y)
		end
	elseif input.UserInputType == Enum.UserInputType.MouseMovement then
		mouse += Vector2.new(input.Delta.X, input.Delta.Y)
		if mouse.Magnitude > MOUSE[2] then
			mouse = mouse.Unit * MOUSE[2]
		end
		if mouse.Magnitude >= MOUSE[1] then
			point(mouse.X, mouse.Y)
		end
	elseif input.KeyCode == Enum.KeyCode.Thumbstick2 and input.Position.Magnitude >= STICK then
		point(input.Position.X, -input.Position.Y)
	end
end)

return Wheel
