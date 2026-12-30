-- THE HIT: everything he can press (StarterPlayerScripts, version 2): the buttons on the glass, the keys and the pad of everything nobody else hears, and the rounds of the gun.
-- Others listen to the events in PlayerGui.HitHUD: FireDown FireUp (the red button) · SecondDown SecondUp (BLOCK) · ShovePressed · ReloadPressed · UsePressed UseReleased · SwapPressed · PausePressed ·
--   AimPressed (nothing = the other way round, false = he let go of a long press)
-- WHO HEARS WHAT. A finger: only this script. Mouse buttons, R and F: guns, knife and fists themselves. Pad: the fists themselves, for a gun and the knife R2 and X come from here.
--   E and X at a prompt, Q, wheel, 1 to 9 and Y for the weapon, P, Tab and Select for the pause: only here.
-- WHAT IS THERE comes from player attributes: GunName Ammo AmmoReserve AmmoMax (guns) · MainWord (HIT and KNIFE have an icon, any other word stands alone) · FistFight (BLOCK and SHOVE do something) ·
--   BlockNow (a blow is on its way) · Scope (this gun has one: AIM is there) · Aiming · Crouch Sprint, and from Control: somebody has `hud` = all of it fades away, somebody has `act` = he lets go of everything that fights. A button that does nothing is not there.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer

local Ui = require(RS:WaitForChild("Ui"))
local gui = Ui.gui("HitHUD", 5, "safe")
local event = {}
for _, name in { "FireDown", "FireUp", "SecondDown", "SecondUp", "ShovePressed", "ReloadPressed", "UsePressed", "UseReleased", "SwapPressed", "PausePressed", "AimPressed" } do -- first of all: many wait for them
	event[name] = Instance.new("BindableEvent")
	event[name].Name, event[name].Parent = name, gui
end
local Control = require(RS:WaitForChild("Control"))
local Settings = require(RS:WaitForChild("Settings"))
local Wheel = require(RS:WaitForChild("Wheel"))
local Late = require(RS:WaitForChild("Late"))
local Use, Held = Late.get("Use"), Late.get("Held")

-- ============================================================ THE LOOK: all numbers, only here
local LOOK = {
	-- points from the right and the lower edge of the free area to the MIDDLE of the button, and its size. The first five are his (19 December)
	Jump = { right = 48, bottom = 46, size = 64, icon = "Jump", word = "JUMP" },
	Run = { right = 67, bottom = 133, size = 58, icon = "Run", word = "RUN" },
	Crouch = { right = 124, bottom = 35, size = 56, icon = "Crouch", word = "CROUCH" },
	Fire = { right = 196, bottom = 112, size = 88, icon = "Fire", word = "FIRE", red = true },
	Reload = { right = 67, bottom = 214, size = 54, icon = "Reload", word = "RELOAD" },
	Block = { right = 280, bottom = 122, size = 58, icon = "Block", word = "BLOCK" },
	Aim = { right = 280, bottom = 122, size = 56, word = "+", css = 30 }, -- where BLOCK stands without a gun. The scope has its own buttons, all of this is away then
	Swap = { right = 134, bottom = 194, size = 62, word = "HOLD" }, -- tap = fists or the gun, hold = all of them
	Use = { right = 236, bottom = 112, size = 78, css = 19 }, -- only for what is in his hand: AWAY, NEXT. A thing in the world has its word on itself (Use)
	Hand = { right = 236, bottom = 208, size = 66, icon = "Hand" }, -- there is something to take, open, press or hold in front of him: always the same place for the thumb (user, 2026-12-30). The word on the thing says what
	Shove = { right = 236, bottom = 208, size = 58, icon = "Hand", word = "SHOVE" }, -- the same place, never both
	Phone = { left = 36, top = 150, size = 50 }, -- under what he has to do. Contacts
	Pause = { left = 28, top = 34, size = 44 }, -- left = from the last button of Roblox's own bar, top = the middle of Roblox's own round button
	bars = { 4, 16, 4 }, -- pause: two bars wide, high, apart. Nothing around them
	ammo = { right = 26, top = 12, icon = { 44, 36 }, mag = 46, rest = 20, gap = 7, low = 0.25 },
	life = { w = 160, h = 9, low = 0.3, up = 17, plus = 15, run = { w = 104, h = 6, up = 15 } }, -- in the middle at the bottom: a white plus and the white bar, over it the yellow one while he runs
	breath = { run = 9, back = 5, again = 0.3 }, -- s until he is out of breath, s until it is full again, part from which he may run again
	fill = { 2, 30, 0.02 }, -- a held USE: its outline fills from the thumb (30 degrees under the right) both ways round: thick, where from, soft
	stay = { Run = 0.25, Jump = 0.25, Use = 0.06, Hand = 0.12 }, -- a button that is gone for less than this does not blink
	slip = 6, -- points a finger may move before it turns the view
	long = 0.3, -- s: a finger that stays longer on AIM looks through the scope only as long as it lies there
	quiet = { 8, 0.35 }, -- letting go of CROUCH so near (studs) to a man who knows nothing: he stands up so much later (s)
}

-- ============================================================ what the others say
local has = {} -- the attributes, asked once and then only when they change
local news = {} -- [attribute] = who wants to know. Called from here: two listeners of one attribute run in no order one can trust
for _, name in { "GunName", "Ammo", "AmmoReserve", "AmmoMax", "MainWord", "FistFight", "BlockNow", "Scope", "Aiming", "Crouch", "Sprint" } do
	has[name] = player:GetAttribute(name)
	player:GetAttributeChangedSignal(name):Connect(function()
		has[name] = player:GetAttribute(name)
		if news[name] then
			news[name]()
		end
	end)
end

-- ============================================================ the buttons
local buttons = {}
for name, l in LOOK do
	if type(l) == "table" and l.size then
		local b = Ui.round(gui, { name = name, right = l.right, bottom = l.bottom, left = l.left, top = l.top, size = l.size, icon = l.icon, word = l.word, red = l.red, css = l.css })
		buttons[name] = b
	end
end

-- pause: two white strokes, nothing around them
do
	local b, l = buttons.Pause, LOOK.bars
	b.ring.Visible = false
	for i = -1, 1, 2 do
		local bar = Instance.new("Frame")
		bar.Name, bar.BorderSizePixel, bar.BackgroundColor3 = "Bar", 0, Ui.C.W
		bar.AnchorPoint, bar.Size = Vector2.new(0.5, 0.5), UDim2.fromOffset(l[1], l[2])
		bar.Position = UDim2.new(0.5, i * (l[1] + l[3]) / 2, 0.5, 0)
		bar.Parent = b.inside
	end
	local free = Ui.gui("HitTop", 5, "top") -- an empty one: it lies where Roblox's own bar leaves room, whatever stands in the bar
	local function place()
		local size, at, edge = free.AbsoluteSize, free.AbsolutePosition, gui.AbsolutePosition
		if size.X > 1 and size.Y > 1 then
			b.o.left, b.o.top = at.X - edge.X + LOOK.Pause.left, at.Y - edge.Y + math.min(LOOK.Pause.top, size.Y / 2 + 5)
		else
			b.o.left, b.o.top = 104 + LOOK.Pause.left, LOOK.Pause.top
		end
		b:layout()
	end
	free:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	free:GetPropertyChangedSignal("AbsolutePosition"):Connect(place)
	Ui.changed:Connect(place)
	place()
end
-- PHONE: drawn by hand, and a red dot with the number of the new messages
local dot
do
	local b = buttons.Phone.inside
	local function part(parent, name, color, clear, w, h, x, y, round)
		local f, c = Instance.new("Frame"), Instance.new("UICorner")
		f.Name, f.BorderSizePixel, f.BackgroundColor3, f.BackgroundTransparency = name, 0, color, clear
		f.AnchorPoint, f.Size, f.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(w, h), UDim2.fromScale(x, y)
		c.CornerRadius, c.Parent = UDim.new(round, 0), f
		f.Parent = parent
		return f
	end
	local body = part(b, "Body", Ui.C.WHITE, 0, 0.27, 0.45, 0.5, 0.5, 0.16)
	body.ZIndex = 3
	part(body, "Glass", Color3.fromRGB(24, 25, 30), 0, 0.76, 0.68, 0.5, 0.46, 0.05)
	dot = Ui.paint(b, "DabWhite", 0, 0, 0, 0, { Name = "New", ImageColor3 = Ui.C.RED:Lerp(Color3.new(1, 0.3, 0.2), 0.3), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.56, 0.54), Position = UDim2.fromScale(0.92, 0.12) })
	dot.Visible, dot.ZIndex = false, 5
	local n = Ui.text(dot, { name = "Count", text = "1", css = 14, k = false, color = Ui.C.WHITE })
	n.gui.AnchorPoint, n.gui.Position, n.gui.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.48), 2
	local function news()
		local k = player:GetAttribute("PhoneNew") or 0
		if k > 0 and not dot.Visible then -- it is dabbed on
			dot.Size = UDim2.fromScale(0.9, 0.86)
			game:GetService("TweenService"):Create(dot, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromScale(0.56, 0.54) }):Play()
		end
		dot.Visible = k > 0
		n:set(k > 9 and "9+" or tostring(k))
	end
	player:GetAttributeChangedSignal("PhoneNew"):Connect(news)
	news()
end
local Contacts = Late.get("Contacts")
for _, b in buttons do
	b:show(false, 0)
end

-- ============================================================ the rounds: his gun, how many are in it, how many more he has
local ammo = Instance.new("Frame")
ammo.Name, ammo.BackgroundTransparency, ammo.AnchorPoint, ammo.Visible = "Ammo", 1, Vector2.new(1, 0), false
ammo.Parent = gui
local ICON = { ["USP Compact"] = "USP", ["USP Compact SD"] = "USPSD", ["Mini Uzi"] = "Uzi", ["Remington 870"] = "R870", AKM = "AKM", M4A1 = "M4A1", AWM = "AWM", ["Desert Eagle"] = "Deagle", ["Gold Desert Eagle"] = "Deagle" }
do
	local C, l = Ui.C, LOOK.ammo
	local mag, rest, pic, push
	local function place()
		if not (mag and rest and pic) then
			return
		end
		local x = rest.width
		ammo.Position, ammo.Size = UDim2.new(1, -Ui.px(l.right), 0, Ui.px(l.top)), UDim2.fromOffset(Ui.px(170), Ui.px(50))
		rest.gui.Position = UDim2.new(1, -x, 0, Ui.px(26))
		x += Ui.px(l.gap) + mag.width
		mag.gui.Position = UDim2.new(1, -x, 0, -Ui.px(4))
		x += Ui.px(l.gap + 3 + l.icon[1])
		pic.Position, pic.Size = UDim2.new(1, -x, 0, Ui.px(6)), UDim2.fromOffset(Ui.px(l.icon[1]), Ui.px(l.icon[2]))
	end
	mag = Ui.text(ammo, { name = "Mag", text = "0", css = l.mag, color = C.W, shadow = true, sized = place })
	rest = Ui.text(ammo, { name = "Reserve", text = "0", css = l.rest, weight = "Regular", color = C.LABEL, shadow = true, sized = place })
	push = Instance.new("UIScale")
	push.Parent = mag.gui
	pic = Ui.icon(ammo, "Gun_USP", l.icon[1], C.W)
	Ui.changed:Connect(function()
		task.defer(place)
	end)
	place()
	local was
	local function show()
		if has.GunName then
			local n = has.Ammo or 0
			local icon = ICON[has.GunName]
			for name, i in ICON do -- the guns write their name in their own way
				icon = icon or string.upper(name) == string.upper(has.GunName) and i or nil
			end
			pic.Image = Ui.image("Gun_" .. (icon or "USP"))
			mag:set(n)
			mag:color(n <= math.max(1, (has.AmmoMax or 1) * l.low) and C.RED:Lerp(C.WHITE, 0.12) or C.W)
			rest:set(has.AmmoReserve or 0)
			if was and n < was then -- one less: the number feels it
				push.Scale = 0.9
				game:GetService("TweenService"):Create(push, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
			was = n
			place()
		end
	end
	for _, name in { "GunName", "Ammo", "AmmoReserve", "AmmoMax" } do
		news[name] = show
	end
	show()
end

-- ============================================================ his health, and his breath while he runs
local life = Instance.new("Frame")
life.Name, life.BackgroundTransparency, life.AnchorPoint, life.Visible = "Life", 1, Vector2.new(0.5, 1), false
life.Parent = gui
local breath, winded = 1, false
local lifeStep
do
	local C, l = Ui.C, LOOK.life
	local plus = Instance.new("Frame")
	plus.Name, plus.BackgroundTransparency, plus.AnchorPoint, plus.Rotation, plus.Parent = "Plus", 1, Vector2.new(0.5, 0.5), 4, life
	for _, e in { { 1, 0.34 }, { 0.34, 1 } } do
		local f = Instance.new("Frame")
		f.BorderSizePixel, f.BackgroundColor3, f.AnchorPoint, f.Position, f.Size, f.Parent = 0, C.W, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(e[1], e[2]), plus
	end
	local bar = Ui.line(life, { name = "Health", w = l.w, h = l.h, color = C.W, back = C.BLACK, rest = 0.5 })
	local run = Ui.line(life, { name = "Breath", w = l.run.w, h = l.run.h, color = C.GOLD, back = C.BLACK, rest = 0.5, slant = true })
	bar.gui.AnchorPoint, run.gui.AnchorPoint = Vector2.new(0.5, 0.5), Vector2.new(0.5, 0.5)
	local function place()
		local _, _, _, low = Ui.safe()
		life.Size, life.Position = UDim2.fromOffset(Ui.px(210), Ui.px(40)), UDim2.new(0.5, 0, 1, low > 0 and Ui.px(4) or -Ui.px(2))
		bar.gui.Position = UDim2.new(0.5, 0, 1, -Ui.px(l.up))
		run.gui.Position = UDim2.new(0.5, 0, 1, -Ui.px(l.up + l.run.up))
		plus.Position, plus.Size = UDim2.new(0.5, -Ui.px(l.w / 2 + 14), 1, -Ui.px(l.up)), UDim2.fromOffset(Ui.px(l.plus), Ui.px(l.plus))
	end
	Ui.changed:Connect(place)
	place()
	Ui.hide(run, 0)
	local shown, running, at = 1, false, 0
	function lifeStep(dt)
		local c = player.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local part = h and math.clamp(h.Health / math.max(1, h.MaxHealth), 0, 1) or 1
		if math.abs(part - shown) > 0.004 then
			bar:to(part, part < shown and 0.18 or 0.4)
			shown = part
		end
		at += dt
		local low = part < l.low and part > 0
		bar:color(low and C.RED:Lerp(C.WHITE, 0.14 + 0.14 * math.sin(at * 7)) or C.W)
		-- breath
		local moves = h and h.MoveDirection.Magnitude > 0.1
		local runs = has.Sprint == true and moves
		breath = math.clamp(breath + (runs and not player:GetAttribute("LongBreath") and -dt / LOOK.breath.run or dt / LOOK.breath.back), 0, 1) -- LongBreath: a chase, nobody stops there
		if breath <= 0 then
			winded = true
		elseif breath >= LOOK.breath.again then
			winded = false
		end
		Control.winded = winded
		if winded and has.Sprint then
			player:SetAttribute("Sprint", false)
		end
		run:to(breath)
		run:color(winded and C.RED:Lerp(C.GOLD, 0.35) or C.GOLD)
		local need = runs or breath < 0.995
		if need ~= running then
			running = need
			if need then
				Ui.show(run, 0.18)
				Ui.sweep(run.paint, 0.22)
			else
				Ui.hide(run, 0.35)
			end
		end
	end
end

-- the outline of USE that fills while he holds it. A line that fills both ways round is a straight cut across the circle, so one gradient does it
local fill = Instance.new("Frame")
fill.Name, fill.BackgroundTransparency, fill.Size, fill.Visible = "Fill", 1, UDim2.fromScale(1, 1), false
local cut = Instance.new("UIGradient")
do
	local c, s = Instance.new("UICorner"), Instance.new("UIStroke")
	c.CornerRadius, c.Parent = UDim.new(0.5, 0), fill
	s.Color, s.Thickness, s.ApplyStrokeMode, s.BorderStrokePosition = Ui.C.GOLD, LOOK.fill[1], Enum.ApplyStrokeMode.Border, Enum.BorderStrokePosition.Inner
	s.Parent = fill
	cut.Rotation, cut.Parent = 180 + LOOK.fill[2], s
	fill.Parent = buttons.Hand.inside
end
local filled = -1
local function holding(part) -- 0 .. 1, or nil = he holds nothing
	part = part and math.floor(part * 50 + 0.5) / 50 or 0
	if part == filled then
		return
	end
	filled = part
	fill.Visible = part > 0
	local a = math.rad(LOOK.fill[2])
	local at = 0.5 - math.cos(math.pi * part) / 2 / (math.cos(a) + math.sin(a)) -- the gradient runs from corner to corner of the square around the circle
	at = math.clamp(at, 0.01, 0.97)
	cut.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(at, 0), NumberSequenceKeypoint.new(math.min(at + LOOK.fill[3], 0.99), 1), NumberSequenceKeypoint.new(1, 1) })
end

-- ============================================================ what they do
local function act() -- may he fight, take, change right now
	return Control.free("act")
end
local function phone()
	if Held.up() == "phone" or Control.reach() and not Held.up() then
		Contacts.toggle()
	end
end
local MINE = { HIT = "Fist", KNIFE = "Knife" } -- words of the red button that belong to the normal game, and their icon
local function red() -- does the red button do something
	local word = has.MainWord
	if word and not MINE[word] then
		return true -- a word of a special moment: it stands there also while somebody else has his hands
	end
	return act() and (word ~= nil or has.GunName ~= nil)
end

local down = { Crouch = false, Run = false, Jump = false } -- what a finger holds down. The last one wins: RUN and JUMP end CROUCH
local letting = 0 -- number of the last time he let go of CROUCH
local function crouch(on)
	if player:GetAttribute("Crouch") ~= on then
		player:SetAttribute("Crouch", on)
	end
end
local function sprint(on)
	if player:GetAttribute("Sprint") ~= on then
		player:SetAttribute("Sprint", on)
	end
end
local function unaware() -- a man who knows nothing stands very near
	local men, c = workspace:FindFirstChild("Enemies"), player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	for _, m in men and root and men:GetChildren() or {} do
		local state = m:GetAttribute("State")
		if (state == "calm" or state == "phone") and m:IsA("Model") and (m:GetPivot().Position - root.Position).Magnitude < LOOK.quiet[1] then
			return true
		end
	end
	return false
end

buttons.Fire.down:Connect(function()
	event.FireDown:Fire()
end)
buttons.Fire.up:Connect(function()
	event.FireUp:Fire()
end)
buttons.Block.down:Connect(function()
	event.SecondDown:Fire()
end)
buttons.Block.up:Connect(function()
	event.SecondUp:Fire()
end)
buttons.Shove.down:Connect(function()
	event.ShovePressed:Fire()
end)
buttons.Reload.down:Connect(function()
	event.ReloadPressed:Fire()
end)
buttons.Run.down:Connect(function()
	down.Run, down.Crouch = true, false
	crouch(false)
	sprint(true)
end)
buttons.Run.up:Connect(function()
	down.Run = false
	sprint(false)
end)
buttons.Jump.down:Connect(function()
	if player:GetAttribute("Crouch") then -- the first press only gets him up
		down.Crouch = false
		crouch(false)
	else
		down.Jump = true
	end
end)
buttons.Jump.up:Connect(function()
	down.Jump = false
end)
buttons.Crouch.down:Connect(function()
	letting += 1
	sprint(false)
	down.Run = false
	if Settings.get("crouch") == "tap" then
		crouch(not player:GetAttribute("Crouch"))
	else
		down.Crouch = true
		crouch(true)
	end
end)
buttons.Crouch.up:Connect(function()
	if not down.Crouch then
		return
	end
	down.Crouch = false
	letting += 1
	local n = letting
	if unaware() then
		task.delay(LOOK.quiet[2], function()
			if letting == n then
				crouch(false)
			end
		end)
	else
		crouch(false)
	end
end)

local using = false
local function useDown() -- what is in his hand goes away first, then the thing in front of him
	if Held.up() then
		Held.close()
	elseif Control.reach() and Use.shown() then
		using = true
		event.UsePressed:Fire()
	end
end
local function useUp()
	if using then
		using = false
		event.UseReleased:Fire()
	end
end
for _, name in { "Use", "Hand" } do
	buttons[name].down:Connect(useDown)
	buttons[name].up:Connect(useUp)
end

local function swapDown(input) -- input = his finger, it may slide on to choose
	if act() then
		Wheel.down(input)
		event.SwapPressed:Fire()
	end
end
buttons.Swap.down:Connect(swapDown)
buttons.Swap.up:Connect(Wheel.up)
buttons.Phone.up:Connect(phone)
buttons.Pause.up:Connect(function() -- not when it goes away under his finger
	if Control.free("hud") then
		event.PausePressed:Fire()
	end
end)

-- only the finger on FIRE (and on the scope) still turns the view. RUN, CROUCH, JUMP and the rest hold it still (user, 2026-12-30)
local fingers = {} -- [InputObject] = { x, y, turning }
local function follow(input)
	fingers[input] = { input.Position.X, input.Position.Y, false }
end
buttons.Fire.down:Connect(follow)
buttons.Fire.up:Connect(function(input)
	fingers[input] = nil
end)
local aims = {} -- a finger on AIM and since when. The button goes away under it as soon as the scope is up, so it counts until it really leaves the glass
buttons.Aim.down:Connect(function(input)
	aims[input] = os.clock()
	follow(input)
	event.AimPressed:Fire()
end)
UIS.InputEnded:Connect(function(input)
	local since = aims[input]
	if since then
		aims[input], fingers[input] = nil, nil
		if has.Aiming and os.clock() - since > LOOK.long then
			event.AimPressed:Fire(false)
		end
	end
end)
UIS.InputChanged:Connect(function(input)
	local f = fingers[input]
	if not f then
		return
	end
	local x, y = input.Position.X, input.Position.Y
	local dx, dy = x - f[1], y - f[2]
	if f[3] then
		Control.drag(dx, dy)
	elseif dx * dx + dy * dy < LOOK.slip ^ 2 then
		return
	end
	f[1], f[2], f[3] = x, y, true
end)

-- ============================================================ keys and pad
local K = Enum.KeyCode
local NUMBER = { [K.One] = 1, [K.Two] = 2, [K.Three] = 3, [K.Four] = 4, [K.Five] = 5, [K.Six] = 6, [K.Seven] = 7, [K.Eight] = 8, [K.Nine] = 9 }
local trigger = false -- R2 is down for a gun
local function letGo()
	if trigger then
		trigger = false
		event.FireUp:Fire()
	end
end
UIS.InputBegan:Connect(function(input, typed)
	local k = input.KeyCode
	if typed or k == K.Unknown then
		return
	elseif k == K.P or k == K.Tab or k == K.ButtonSelect then
		event.PausePressed:Fire()
	elseif Control.still() then
		return
	elseif k == K.E then
		useDown()
	elseif k == K.N or k == K.DPadDown and Control.reach() then
		phone()
	elseif k == K.ButtonX then
		if Held.up() or Use.shown() then
			useDown()
		elseif act() and has.GunName then
			event.ReloadPressed:Fire()
		end
	elseif not act() then
		return
	elseif k == K.ButtonR2 then
		if has.GunName or has.MainWord == "KNIFE" then
			trigger = true
			event.FireDown:Fire()
		end
	elseif k == K.Q or k == K.ButtonY then
		swapDown()
	elseif NUMBER[k] then
		Wheel.pick(NUMBER[k])
	end
end)
UIS.InputEnded:Connect(function(input)
	local k = input.KeyCode
	if k == K.E or k == K.ButtonX then
		useUp()
	elseif k == K.Q or k == K.ButtonY then
		Wheel.up()
	elseif k == K.ButtonR2 then
		letGo()
	end
end)
UIS.InputChanged:Connect(function(input, typed)
	if input.UserInputType == Enum.UserInputType.MouseWheel and not typed and act() and Control.free("look") then
		Wheel.step(input.Position.Z > 0 and -1 or 1)
	end
end)

Control.onChange(function(thing, who)
	if thing == "act" and who ~= "play" then -- a finger that still lies there when it is over counts no more. CROUCH stays: he may read a paper on his knees
		for _, name in { "Fire", "Block", "Shove", "Reload", "Swap", "Jump", "Aim" } do
			buttons[name]:release()
		end
		if not Control.mayRun() then -- he may run on while he picks something up
			buttons.Run:release()
		end
		letGo()
		useUp()
	end
	if thing == "move" and who ~= "play" then
		buttons.Crouch:release()
	end
end)

-- ============================================================ every frame: what is there, what is on
local gone = {} -- since when a button is not wanted
local function see(name, on, hard)
	local b = buttons[name]
	if on then
		gone[name] = nil
	elseif b.shown and not hard and LOOK.stay[name] then
		gone[name] = gone[name] or os.clock()
		on = os.clock() - gone[name] < LOOK.stay[name]
	end
	b:show(on and true or false)
end
local alive = nil
local counting = false -- the rounds are on the screen
-- the swap ring is yellow and says HOLD, all guns, for a while whenever he has a new one
local learn, guns = 0, 1
do
	local b = buttons.Swap
	b:on(true)
	local box = Instance.new("Frame")
	box.Name, box.BackgroundTransparency, box.AnchorPoint, box.Position, box.Size, box.Visible = "Hint", 1, Vector2.new(1, 0.5), UDim2.new(0, -6, 0.5, 0), UDim2.fromOffset(70, 36), false
	box.Parent = b.inside
	local one, two = Ui.text(box, { text = "HOLD", css = 19, shadow = true }), Ui.text(box, { text = "all guns", css = 14, weight = "Regular", color = Ui.C.LABEL, shadow = true })
	local function place()
		one.gui.AnchorPoint, one.gui.Position = Vector2.new(1, 0), UDim2.fromScale(1, 0)
		two.gui.AnchorPoint, two.gui.Position = Vector2.new(1, 0), UDim2.new(1, 0, 0, Ui.px(19))
	end
	Ui.changed:Connect(place)
	place()
	local on = false
	function b.hint(_, yes)
		if yes ~= on then
			on = yes
			if yes then
				Ui.show(box, 0.3)
			else
				Ui.hide(box, 0.4)
			end
		end
	end
	task.spawn(function()
		while true do
			local n = #Wheel.list()
			if n > guns and n > 1 then
				learn = os.clock() + 9
			end
			guns = n
			task.wait(0.5)
		end
	end)
end
local FACE = {} -- what stands on a button now
local function face(name, icon, word)
	local f = FACE[name]
	if not f then
		f = {}
		FACE[name] = f
	end
	if f.icon ~= icon or f.word ~= word then
		f.icon, f.word = icon, word
		buttons[name]:icon(icon)
		buttons[name]:word(word)
	end
end
RunService.Heartbeat:Connect(function(dt)
	lifeStep(dt)
	local hud, fight = Control.free("hud"), act()
	local glass = hud and Ui.touch()
	local paper = Held.up()
	local ring = Wheel.open() -- he chooses a weapon: only the button under his finger stays
	local open = glass and paper ~= "paper" and not ring -- with a paper before his eyes only AWAY is there
	local id, verb = nil, nil
	if Control.reach() then -- also in the peace among friends, where nobody fights
		id, verb = Use.shown()
	end
	local word, gun = has.MainWord, has.GunName ~= nil

	see("Jump", open and Control.mayJump(), not open)
	see("Run", open and Control.mayRun(), not open)
	see("Crouch", open and Control.free("move"))
	see("Fire", open and red())
	see("Reload", open and fight and gun)
	see("Block", open and fight and has.FistFight == true)
	see("Aim", open and fight and gun and has.Scope == true)
	see("Use", glass and not ring and paper, not glass or ring)
	see("Hand", open and not paper and id ~= nil, not glass or ring)
	see("Shove", open and fight and has.FistFight == true and not id)
	see("Pause", open)
	see("Phone", open and Control.reach() and not paper and has.FistFight ~= true)
	local icon, short = Wheel.next()
	see("Swap", ring and glass or open and fight and short ~= nil)
	if short then
		face("Swap", icon, "HOLD")
		buttons.Swap:hint(os.clock() < learn and has.FistFight ~= true and id == nil) -- the hand button lies where its words stand
	end
	if word then
		face("Fire", MINE[word], word)
	elseif gun then
		face("Fire", LOOK.Fire.icon, LOOK.Fire.word)
	end
	if paper then
		face("Use", nil, Held.word() or "AWAY") -- the next page, the other side, away
	end

	holding(Use.held())
	buttons.Run:on(has.Sprint == true)
	buttons.Crouch:on(has.Crouch == true)
	buttons.Block:on(has.BlockNow == true)
	buttons.Aim:on(has.Aiming == true)
	if hud ~= alive then
		alive = hud
		if hud then
			Ui.show(life, 0.2)
		else
			Ui.hide(life, 0.12)
		end
	end
	if (hud and gun) ~= counting then
		counting = hud and gun
		if counting then
			Ui.show(ammo)
		else
			Ui.hide(ammo)
		end
	end

	-- held is held, whatever somebody else wrote meanwhile
	if down.Run and Control.mayRun() then
		sprint(true)
	end
	if down.Crouch and Control.free("move") then
		crouch(true)
	end
	if down.Jump and Control.mayJump() then
		local c = player.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if h then
			h.Jump = true
		end
	end
	-- the pointer of the mouse is only there where there is something to click
	local owner = Control.owner("look")
	local pointer = owner == "menu" or owner == "puzzle"
	if UIS.MouseIconEnabled ~= pointer then
		UIS.MouseIconEnabled = pointer
	end
end)

-- ============================================================ Roblox's own things go: tool row, player list, chat, health bar, jump button
task.spawn(function()
	for _ = 1, 40 do -- the first call may come before Roblox's scripts are ready
		if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, false) then
			break
		end
		task.wait(0.25)
	end
	pcall(function()
		GuiService.AutoSelectGuiEnabled = false -- Select is our pause
	end)
end)
task.spawn(function()
	local native
	while not native do
		local touch = player.PlayerGui:FindFirstChild("TouchGui")
		native = touch and touch:FindFirstChild("JumpButton", true)
		if not native then
			if not UIS.TouchEnabled then
				return
			end
			task.wait(0.5)
		end
	end
	local function hide()
		if native.Visible then
			native.Visible = false
		end
	end
	native:GetPropertyChangedSignal("Visible"):Connect(hide)
	hide()
end)
