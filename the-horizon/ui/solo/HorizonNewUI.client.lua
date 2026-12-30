local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local TextService = game:GetService("TextService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local GuiService = game:GetService("GuiService")
local cavemen = ReplicatedStorage:WaitForChild("Cavemen")
local makeConfirm = require(script:WaitForChild("Confirm"))

local gui = playerGui:FindFirstChild("HorizonLobby")
if not gui then
	gui = game:GetService("StarterGui"):WaitForChild("HorizonLobby"):Clone()
	gui.Parent = playerGui
end
local lobby = gui:WaitForChild("Lobby")
local topCanvas = gui:WaitForChild("Top")

local ICON = {
	clock = "rbxassetid://115661349480412",
	moon = "rbxassetid://74695080113778",
	skull = "rbxassetid://81255118681840",
	crown = "rbxassetid://116864781017042",
	trophy = "rbxassetid://137414274118609",
	dna = "rbxassetid://73076808998680",
	robux = "rbxassetid://98526440420710",
	back = "rbxassetid://111560708284255",
	key = "rbxassetid://98837176553982",
	gift = "rbxassetid://77281045327656",
}
local TRAITS = { 134703443523875, 114308483878858, 84312041849462, 77761035149012, 98463663692815, 101734345778856, 128252861673544, 83510710583566 }
local TASKS = {
	{ { image = 75522883477679, text = "Catch 3 fish", have = 1, need = 3 }, { image = 76829177863171, text = "Place 3 wooden spikes", have = 2, need = 3 }, { image = 116914755824625, size = 100, text = "Kill 5 zombies", have = 5, need = 5 } },
	{ { image = 121214031929295, text = "Eat 3 cooked meals", have = 3, need = 3 }, { image = 122804890575974, text = "Mine 30 stone", have = 12, need = 30 }, { image = 110725796272024, size = 134, text = "Survive 1 night", have = 0, need = 1 } },
	{ { image = 77236087233843, text = "Grow 3 plants", have = 1, need = 3 }, { image = 99462309959366, text = "Sail to another island", have = 1, need = 1 }, { image = 129362312634283, text = "Hunt a bear", have = 0, need = 1 } },
}
local NAMES = { { "Kova", 156 }, { "mudfoot", 261 }, { "Nilo", 80254 }, { "Brambleroot", 1000001 }, { "saltyraft", 1000002 }, { "Junia", 1000010 }, { "oldspear", 1000020 }, { "Tavi", 1000030 }, { "driftwood", 1000040 }, { "Marlo", 1000003 } }
local TABS = {
	{ key = "played", icon = "clock", size = 31, title = "Most played", heads = { "World age", "Real time played" }, you = { "214", "Day 21", "38 hours" },
		rows = { { "Day 213", "412 hours" }, { "Day 188", "367 hours" }, { "Day 171", "331 hours" }, { "Day 156", "268 hours" }, { "Day 149", "240 hours" }, { "Day 121", "197 hours" }, { "Day 117", "181 hours" }, { "Day 98", "164 hours" }, { "Day 102", "152 hours" }, { "Day 84", "139 hours" } } },
	{ key = "days", icon = "moon", size = 31, title = "Most days", heads = { "World age" }, you = { "96", "Day 21" },
		rows = { { "Day 213" }, { "Day 188" }, { "Day 171" }, { "Day 156" }, { "Day 149" }, { "Day 121" }, { "Day 117" }, { "Day 102" }, { "Day 98" }, { "Day 84" } } },
	{ key = "zombies", icon = "skull", size = 31, title = "Zombies killed", heads = { "Zombies" }, you = { "152", "64" },
		rows = { { "4,310" }, { "3,874" }, { "3,102" }, { "2,655" }, { "2,410" }, { "1,987" }, { "1,730" }, { "1,522" }, { "1,308" }, { "1,140" } } },
	{ key = "donated", icon = "crown", size = 31, title = "Most donated", heads = { "Donated" }, you = { "-", "R$ 0" }, rows = { { "R$ 1,200" }, { "R$ 350" } } },
}
local DONATIONS = { { 100, "100" }, { 1000, "1,000" }, { 10000, "10,000" }, { 100000, "100,000" } }
local DONATED = { 1200, 350 }
local YOU_DONATED = 0
local ACCENT = Color3.fromRGB(233, 185, 73)
local TEXT = Color3.fromRGB(237, 232, 220)
local DARK = Color3.fromRGB(27, 26, 20)
local PANEL = Color3.fromRGB(16, 21, 19)
local DIM = Color3.fromRGB(6, 9, 8)
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new()
local LEFT, CENTER, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local PANEL_T = 0.32
local MIDDLE = Vector2.new(0.5, 0.5)
local at, dim2 = UDim2.fromOffset, UDim2.new
local FADES = {
	Frame = { "BackgroundTransparency" },
	TextButton = { "BackgroundTransparency", "TextTransparency" },
	TextLabel = { "BackgroundTransparency", "TextTransparency" },
	ImageLabel = { "BackgroundTransparency", "ImageTransparency" },
	ScrollingFrame = { "BackgroundTransparency", "ScrollBarImageTransparency" },
	ViewportFrame = { "BackgroundTransparency", "ImageTransparency" },
	CanvasGroup = { "GroupTransparency" },
	UIStroke = { "Transparency" },
	TextBox = { "BackgroundTransparency", "TextTransparency" },
	ImageButton = { "BackgroundTransparency", "ImageTransparency" },
}

local function fader(ref, prop, full)
	local f = { items = {}, own = 1 }
	local value = Instance.new("NumberValue")
	value.Value = 1
	local function level()
		return (ref and math.clamp((1 - ref[prop]) / (1 - full), 0, 1) or 1) * value.Value
	end
	local function paint(inst, a)
		for name, v in pairs(f.items[inst]) do
			inst[name] = 1 - (1 - v) * a
		end
	end
	local function refresh()
		local a = level()
		for inst in pairs(f.items) do
			paint(inst, a)
		end
	end
	function f.add(inst)
		local b = {}
		for _, name in ipairs(FADES[inst.ClassName] or {}) do
			b[name] = inst[name]
		end
		f.items[inst] = b
		paint(inst, level())
	end
	function f.look(inst, props)
		for name, v in pairs(props) do
			if f.items[inst] and f.items[inst][name] ~= nil then
				f.items[inst][name] = v
			else
				inst[name] = v
			end
		end
		if f.items[inst] then
			paint(inst, level())
		end
	end
	function f.clear(root)
		for _, d in ipairs(root:GetDescendants()) do
			f.items[d] = nil
		end
		f.items[root] = nil
		root:Destroy()
	end
	function f.set(v)
		if f.tween then
			f.tween:Cancel()
			f.tween = nil
		end
		value.Value = v
		refresh()
	end
	function f.to(v, time, style, dir)
		if f.tween then
			f.tween:Cancel()
		end
		f.tween = TweenService:Create(value, TweenInfo.new(time, style, dir), { Value = v })
		f.tween:Play()
	end
	value.Changed:Connect(refresh)
	if ref then
		ref:GetPropertyChangedSignal(prop):Connect(refresh)
	end
	return f
end

local ANIM = {
	pageIn = 0.4, pageRise = 28, pageLate = 0.06, pageOut = 0.16, pageLift = 14,
	dimIn = 0.18, dimOut = 0.14,
	tabOut = 0.12, tabLift = 8, tabIn = 0.3, tabRise = 12,
	popIn = 0.32, popRise = 20, popOut = 0.12, swapIn = 0.18, swapOut = 0.24,
}
local QUAD, QUINT, EVEN = Enum.EasingStyle.Quad, Enum.EasingStyle.Quint, Enum.EasingStyle.Linear
local OUT, IN = Enum.EasingDirection.Out, Enum.EasingDirection.In
local slides = {}
local function slide(inst, from, goal, time, style, dir)
	if slides[inst] then
		slides[inst]:Cancel()
	end
	if from then
		inst.Position = from
	end
	slides[inst] = TweenService:Create(inst, TweenInfo.new(time, style, dir), { Position = goal })
	slides[inst]:Play()
end
local function place(inst, pos)
	if slides[inst] then
		slides[inst]:Cancel()
		slides[inst] = nil
	end
	inst.Position = pos
end

local function curtain(skip)
	local f = fader()
	local away = false
	local c = {}
	function c.hide(root)
		if not away then
			away = true
			f.set(1)
			f.items = {}
			for _, inst in ipairs(root:GetDescendants()) do
				if FADES[inst.ClassName] and not skip[inst] then
					f.add(inst)
				end
			end
		end
		f.to(0, ANIM.swapIn, EVEN, OUT)
	end
	function c.show()
		f.to(1, ANIM.swapOut, EVEN, OUT)
		f.tween.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed then
				away = false
			end
		end)
	end
	return c
end

local function make(class, props, parent, f)
	local inst = Instance.new(class)
	if inst:IsA("GuiObject") then
		inst.BorderSizePixel = 0
		inst.BackgroundTransparency = 1
	end
	for name, v in pairs(props) do
		inst[name] = v
	end
	inst.Parent = parent
	if f and FADES[class] then
		f.add(inst)
	end
	return inst
end
local function round(inst, r)
	make("UICorner", { CornerRadius = UDim.new(0, r) }, inst)
	return inst
end
local function stroke(inst, t, f)
	return make("UIStroke", { Color = TEXT, Transparency = t, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, inst, f)
end
local function label(parent, str, size, pos, area, f, more)
	local p = { Font = Enum.Font.PatrickHand, Text = str, TextSize = size, TextColor3 = TEXT, Position = pos, Size = area, TextXAlignment = LEFT }
	for name, v in pairs(more or {}) do
		p[name] = v
	end
	return make("TextLabel", p, parent, f)
end
local function picture(parent, image, size, x, y, color, f, more)
	local p = { Image = image, Size = at(size, size), AnchorPoint = MIDDLE, Position = at(x, y), ImageColor3 = color, ScaleType = Enum.ScaleType.Fit }
	for name, v in pairs(more or {}) do
		p[name] = v
	end
	return make("ImageLabel", p, parent, f)
end
local function creamFade(parent, on, r, f)
	local s = round(make("Frame", { Name = "SelectFade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = TEXT, BackgroundTransparency = on and 0 or 1, ZIndex = 0 }, parent, f), r)
	make("UIGradient", { Rotation = -90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.65), NumberSequenceKeypoint.new(0.75, 1), NumberSequenceKeypoint.new(1, 1) }) }, s)
	return s
end
local function tap(btn, fn)
	btn.Activated:Connect(function()
		local sound = SoundService:FindFirstChild("Horizon_click")
		if sound then
			SoundService:PlayLocalSound(sound)
		end
		fn()
	end)
end

local blurred
local function blurPage(page)
	if blurred then
		blurred.f.to(0.6, ANIM.swapIn, EVEN, OUT)
		return
	end
	local size = gui.AbsoluteSize
	local part = make("Part", { Name = "BlurredPage", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1 })
	local screen = make("SurfaceGui", { Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = size, LightInfluence = 0, ZIndexBehavior = gui.ZIndexBehavior }, part)
	local copy = lobby:Clone()
	for _, c in ipairs(copy:GetChildren()) do
		if c:IsA("GuiObject") and c.Name ~= page.Name then
			c:Destroy()
		end
	end
	copy.Parent = screen
	local f = fader()
	f.set(0)
	for _, inst in ipairs(copy:GetDescendants()) do
		if FADES[inst.ClassName] then
			f.add(inst)
		end
		if inst:IsA("ViewportFrame") then
			inst.CurrentCamera = inst:FindFirstChildOfClass("Camera")
		end
	end
	local function follow()
		local camera = workspace.CurrentCamera
		local tall = 2 * math.tan(math.rad(camera.FieldOfView) / 2)
		part.Size = Vector3.new(tall * size.X / size.Y, tall, 0.05)
		part.CFrame = camera.CFrame * CFrame.new(0, 0, -1.025)
	end
	follow()
	part.Parent = workspace
	blurred = { part = part, f = f, link = game:GetService("RunService").RenderStepped:Connect(follow) }
	f.to(0.6, ANIM.swapIn, EVEN, OUT)
end
local function sharpPage()
	if blurred then
		blurred.link:Disconnect()
		blurred.part:Destroy()
		blurred = nil
	end
end

local function popup(card, popF, spot, skip, page)
	page = page or lobby.Pages
	popF.set(0)
	card.Visible = false
	local behind = curtain(skip)
	local shade = make("TextButton", { Name = card.Name .. "Shade", Position = at(-300, -300), Size = dim2(1, 600, 1, 600), Text = "", AutoButtonColor = false, ZIndex = 4, Visible = false }, gui)
	local open = false
	local turn = 0
	local function pop(on)
		if open == on then
			return false
		end
		open = on
		turn += 1
		local mine = turn
		if on then
			shade.Visible = true
			blurPage(page)
			behind.hide(page)
			card.Visible = true
			slide(card, spot + at(0, ANIM.popRise), spot, ANIM.popIn, QUINT, OUT)
			popF.to(1, ANIM.popIn, QUAD, OUT)
		else
			popF.to(0, ANIM.popOut, QUAD, OUT)
			behind.show()
			if blurred then
				blurred.f.to(0, ANIM.swapOut, EVEN, OUT)
			end
			task.delay(ANIM.swapOut + 0.05, function()
				if mine == turn then
					card.Visible = false
					shade.Visible = false
					sharpPage()
				end
			end)
		end
		return true
	end
	return pop, shade
end

local function donateWindow()
	local f = fader()
	local card = round(make("Frame", { Name = "DonateWindow", AnchorPoint = MIDDLE, Position = dim2(0.5, 0, 0, 372), Size = at(760, 412), BackgroundColor3 = PANEL, BackgroundTransparency = PANEL_T, Active = true, ZIndex = 20 }, gui:WaitForChild("Top"), f), 14)
	local Z = { ZIndex = 22 }
	label(card, "Donate", 45, at(24, 17), at(500, 44), f, Z)
	label(card, "Your support helps The Horizon grow.", 27, at(24, 58), at(600, 28), f, { TextTransparency = 0.4, ZIndex = 22 })
	make("Frame", { Name = "Line", Position = at(24, 314), Size = at(712, 2), BackgroundColor3 = TEXT, BackgroundTransparency = 0.88, ZIndex = 21 }, card, f)
	local back = round(make("TextButton", { Name = "BackButton", Position = at(24, 336), Size = at(140, 56), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, Text = "", AutoButtonColor = false, ZIndex = 21 }, card, f), 12)
	stroke(back, 0.86, f)
	picture(back, ICON.back, 26, 29, 28, TEXT, f, Z)
	label(back, "Back", 32, at(50, 0), dim2(1, -54, 1, 0), f, Z)
	label(card, "You will be", 25, at(188, 335), at(200, 25), f, { TextTransparency = 0.4, ZIndex = 22 })
	local spot = label(card, "", 40, at(188, 356), at(240, 38), f, Z)
	local send = round(make("TextButton", { Name = "Send", Position = at(464, 336), Size = at(272, 56), BackgroundColor3 = ACCENT, BackgroundTransparency = 0, Text = "", AutoButtonColor = false, ZIndex = 21 }, card, f), 12)
	local sendText = label(send, "", 36, at(0, -1), UDim2.fromScale(1, 1), f, { TextXAlignment = CENTER, TextColor3 = DARK, ZIndex = 22 })
	local marks = {}
	local lights, words = {}, make("NumberValue", {})
	local picks = 0
	words.Changed:Connect(function(v)
		f.look(spot, { TextTransparency = v })
		f.look(sendText, { TextTransparency = v })
	end)
	local function light(m)
		local v = make("NumberValue", { Value = 1 })
		local fade = m:FindFirstChildOfClass("UIGradient")
		v.Changed:Connect(function(t)
			f.look(m, { BackgroundTransparency = t })
			fade.Offset = Vector2.new(0, t * 0.45)
		end)
		return v
	end
	local function glide(v, goal, time)
		TweenService:Create(v, TweenInfo.new(time, Enum.EasingStyle.Sine, OUT), { Value = goal }):Play()
	end
	local chosen = 2
	local function write(i)
		local total, above = YOU_DONATED + DONATIONS[i][1], 0
		for _, n in ipairs(DONATED) do
			if n > total then
				above += 1
			end
		end
		spot.Text = above + 1 .. (({ "st", "nd", "rd" })[above + 1] or "th") .. " place"
		sendText.Text = "Donate R$ " .. DONATIONS[i][2]
	end
	local function pick(i, now)
		if chosen == i and not now then
			return
		end
		chosen = i
		picks += 1
		local mine = picks
		for k, v in ipairs(lights) do
			glide(v, k == i and 0 or 1, now and 0 or k == i and 0.28 or 0.2)
		end
		if now then
			glide(words, 0, 0)
			write(i)
			return
		end
		glide(words, 0.6, 0.08)
		task.delay(0.08, function()
			if mine == picks then
				write(i)
				glide(words, 0, 0.2)
			end
		end)
	end
	for i, d in ipairs(DONATIONS) do
		local b = round(make("TextButton", { Name = "Amount" .. i, Position = at(24 + (i - 1) % 2 * 361, 104 + math.floor((i - 1) / 2) * 96), Size = at(351, 86), BackgroundColor3 = WHITE, BackgroundTransparency = 0.94, Text = "", AutoButtonColor = false, ZIndex = 21 }, card, f), 12)
		marks[i] = creamFade(b, false, 12, f)
		marks[i].ZIndex = 21
		lights[i] = light(marks[i])
		picture(b, ICON.robux, 38, 44, 43, ACCENT, f, Z)
		label(b, d[2], 42, at(78, 0), dim2(1, -90, 1, -2), f, Z)
		tap(b, function()
			pick(i)
		end)
	end
	local pop = popup(card, f, dim2(0.5, 0, 0, 372), {})
	tap(back, function()
		pop(false)
	end)
	tap(send, function() end)
	return function()
		pick(2, true)
		pop(true)
	end
end

local home = lobby.Main.Second
local menu = home.MenuButtons
local update = home.UpdatePanel

local function move(btn, pos)
	btn.Position = pos
	if btn:GetAttribute("IntroHome") then
		btn:SetAttribute("IntroHome", pos)
	end
end
local function menuPart()
	local ach, board, set = menu.AchievementsButton, menu.SupportButton, menu.SettingsButton
	move(ach, at(5, 188))
	move(board, at(5, 254))
	board.Size = ach.Size
	board.Icon.Image = ICON.trophy
	board.Icon.Size = at(30, 30)
	board.Icon.Position = ach.Icon.Position
	board.Label.Text = "Leaderboard"
	board.Label.TextSize = ach.Label.TextSize
	board.Label.Position = ach.Label.Position
	board.Label.Size = ach.Label.Size
	local foot = update.Footer
	set.Parent = foot
	move(set, at(0, 0))
	set.Size = at(48, 48)
	set.BackgroundColor3 = Color3.fromRGB(38, 43, 40)
	set.Label.Visible = false
	set.Icon.Position = at(24, 24)
	set.Icon.Size = at(29, 29)
	foot.Version.Position = at(62, 1.8)
	foot.VersionNote.Position = at(62, 22.6)
end

local function badge(btn, f, z)
	local b = round(make("Frame", { Name = "New", AnchorPoint = MIDDLE, Position = dim2(1, -5, 0, 3), Size = at(24, 24), BackgroundColor3 = ACCENT, BackgroundTransparency = 0, ZIndex = z }, btn, f), 12)
	label(b, "1", 20, at(0, 0), UDim2.fromScale(1, 1), f, { TextXAlignment = CENTER, TextColor3 = DARK, ZIndex = z + 1 })
end
local function goldBall(parent, x, y, size, words, f, z)
	local ball = round(make("Frame", { AnchorPoint = MIDDLE, Position = dim2(x, 0, 0, y), Size = at(size, size), BackgroundColor3 = WHITE, BackgroundTransparency = 0, ZIndex = z }, parent, f), size / 2)
	make("UIGradient", { Rotation = 55, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(248, 220, 146)), ColorSequenceKeypoint.new(0.45, ACCENT), ColorSequenceKeypoint.new(1, Color3.fromRGB(160, 120, 24)) }) }, ball)
	label(ball, "SPIN", words, at(0, -2), UDim2.fromScale(1, 1), f, { TextXAlignment = CENTER, TextColor3 = DARK, ZIndex = z + 1 })
end

local function tasksWindow(page)
	local f = fader()
	local Z = { ZIndex = 22 }
	local card = round(make("Frame", { Name = "TasksWindow", AnchorPoint = MIDDLE, Position = dim2(0.5, 0, 0, 372), Size = at(900, 444), BackgroundColor3 = PANEL, BackgroundTransparency = PANEL_T, Active = true, ZIndex = 20 }, topCanvas, f), 14)
	label(card, "Daily tasks", 45, at(24, 17), at(500, 44), f, Z)
	label(card, "Finish all 3 and the free spin is yours.", 27, at(24, 58), at(540, 28), f, { TextTransparency = 0.4, ZIndex = 22 })
	local days = {}
	for d, set in ipairs(TASKS) do
		local group = make("Frame", { Name = "Day" .. d, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 21 }, card)
		days[d] = group
		for i, q in ipairs(set) do
			local done = q.have >= q.need
			local c = round(make("Frame", { Position = at(24 + (i - 1) * 188, 104), Size = at(180, 222), BackgroundColor3 = WHITE, BackgroundTransparency = 0.94, ZIndex = 21 }, group, f), 12)
			if done then
				creamFade(c, true, 12, f).ZIndex = 21
			end
			picture(c, "rbxassetid://" .. q.image, q.size or 88, 90, 60, WHITE, f, Z)
			label(c, q.text, 27, at(6, 114), at(168, 56), f, { TextXAlignment = CENTER, TextWrapped = true, LineHeight = 0.9, ZIndex = 22 })
			label(c, done and "Done" or q.have .. " / " .. q.need, 35, at(0, 174), at(180, 36), f, { TextXAlignment = CENTER, TextColor3 = done and ACCENT or TEXT, ZIndex = 22 })
		end
	end
	make("Frame", { Position = at(601, 24), Size = at(2, 302), BackgroundColor3 = TEXT, BackgroundTransparency = 0.88, ZIndex = 21 }, card, f)
	local prize = make("Frame", { Name = "Reward", Position = at(624, 14), Size = at(252, 312), ZIndex = 21 }, card)
	goldBall(prize, 0.5, 129, 206, 70, f, 22)
	label(prize, "1 free spin", 44, at(0, 258), at(252, 46), f, { TextXAlignment = CENTER, ZIndex = 22 })
	make("Frame", { Position = at(24, 344), Size = at(852, 2), BackgroundColor3 = TEXT, BackgroundTransparency = 0.88, ZIndex = 21 }, card, f)
	local back = round(make("TextButton", { Name = "BackButton", Position = at(24, 366), Size = at(140, 56), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, Text = "", AutoButtonColor = false, ZIndex = 21 }, card, f), 12)
	stroke(back, 0.86, f)
	picture(back, ICON.back, 26, 29, 28, TEXT, f, Z)
	label(back, "Back", 32, at(50, 0), dim2(1, -54, 1, 0), f, Z)
	label(card, "New tasks in", 25, at(188, 365), at(200, 25), f, { TextTransparency = 0.4, ZIndex = 22 })
	local left = label(card, "", 40, at(188, 386), at(240, 38), f, Z)
	local skip = round(make("TextButton", { Name = "Skip", Position = at(624, 366), Size = at(252, 56), BackgroundColor3 = ACCENT, BackgroundTransparency = 0, AutoButtonColor = false, Font = Enum.Font.PatrickHand, Text = "Skip R$ 15", TextSize = 36, TextColor3 = DARK, ZIndex = 21 }, card, f), 12)
	local pop, shade = popup(card, f, dim2(0.5, 0, 0, 372), {}, page)
	local day = 0
	local function close()
		pop(false)
	end
	tap(back, close)
	shade.Activated:Connect(close)
	tap(skip, function() end)
	return function()
		if card.Visible then
			return
		end
		day = day % #days + 1
		for d, group in ipairs(days) do
			group.Visible = d == day
		end
		local hours = math.ceil((86400 - os.time() % 86400) / 3600)
		left.Text = hours .. (hours == 1 and " hour" or " hours")
		pop(true)
	end
end

local function geneticsPart(go, MAIN)
	badge(menu.GeneticsButton, fader(update, "BackgroundTransparency", PANEL_T), 6)
	local page = make("Frame", { Name = "GeneticsPage", Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 3 }, lobby)
	local first = make("Frame", { Name = "First", Size = UDim2.fromScale(1, 1), ZIndex = 3 }, page)
	local second = make("Frame", { Name = "Second", Size = UDim2.fromScale(1, 1), ZIndex = 3 }, page)
	local f1, f2 = fader(), fader()
	label(first, "Genetics", 97, at(40, 84), at(600, 68), f1, { ZIndex = 3 })
	local function button(name, x, w, icon, size)
		local b = round(make("TextButton", { Name = name, Position = at(x, 636), Size = at(w, 48), BackgroundColor3 = PANEL, BackgroundTransparency = PANEL_T, Text = "", AutoButtonColor = false, ZIndex = 3 }, first, f1), 11)
		stroke(b, 0.84, f1)
		picture(b, ICON[icon], size, 26, 24, TEXT, f1, { ZIndex = 4 })
		label(b, name, 30, at(44, 0), dim2(1, -46, 1, 0), f1, { ZIndex = 4 })
		return b
	end
	local back = button("Back", 13, 160, "back", 24)
	local codes = button("Codes", 181, 110, "key", 25)
	local tasks = button("Daily tasks", 299, 180, "gift", 26)
	badge(tasks, f1, 5)
	label(first, "2 free spins", 27, at(502, 640), at(130, 27), f1, { ZIndex = 3 })
	label(first, "join Quartz Interactive", 18, at(502, 661), at(150, 18), f1, { TextTransparency = 0.3, ZIndex = 3 })
	label(first, "Join", 23, at(652, 648), at(50, 23), f1, { TextColor3 = ACCENT, ZIndex = 3 })
	goldBall(second, 0.5, 330, 220, 70, f2, 4)
	for i, id in ipairs(TRAITS) do
		local a = (i - 1) / #TRAITS * math.pi * 2 - math.pi / 2
		picture(second, "rbxassetid://" .. id, 60, 0, 0, TEXT, f2, { Position = dim2(0.5, 296 * math.cos(a), 0, 330 + 176 * math.sin(a)), ImageTransparency = 0.4, ZIndex = 3 })
	end
	f1.set(0)
	f2.set(0)
	local GENES = { page, first, second, f1, f2 }
	tap(menu.GeneticsButton, function()
		go(MAIN, GENES, function() end)
	end)
	tap(back, function()
		go(GENES, MAIN, function() end)
	end)
	tap(codes, function() end)
	tap(tasks, tasksWindow(page))
end

local pages = lobby.Pages
local nav = pages.First.MenuPanel
local content = pages.Second.ContentPanel

local function boardPart()
	local navF = fader(nav, "BackgroundTransparency", PANEL_T)
	local pageF = fader(content, "BackgroundTransparency", PANEL_T)
	local navTitle, navSub
	for _, c in ipairs(nav:GetChildren()) do
		if c:IsA("TextLabel") then
			if c.TextSize > 40 then
				navTitle = c
			else
				navSub = c
			end
		end
	end
	local hidden = make("Frame", { Name = "OldTabs", Visible = false }, nav)
	nav:FindFirstChild("SupportTab", true).Parent.Parent = hidden
	local support = make("Frame", { Name = "SupportHolder", Size = UDim2.fromScale(1, 1), Visible = false }, content)
	content.SupportUs.Parent = support
	local tabs = make("Frame", { Name = "LeaderboardTabs", Position = at(20, 118), Size = dim2(1, -40, 0, 320), Visible = false }, nav)
	local HOME = at(24, 20)
	local page = make("Frame", { Name = "Leaderboard", Position = HOME, Size = dim2(1, -48, 0, 532), Visible = false }, content)
	local title = label(page, "", 41, at(0, 0), dim2(1, 0, 0, 40), pageF)
	local left = label(page, "2 days left", 24, at(0, 0), dim2(1, 0, 0, 40), pageF, { TextTransparency = 0.3 })
	local donate = round(make("TextButton", { Name = "Donate", AnchorPoint = Vector2.new(1, 0), Position = dim2(1, 0, 0, -3), Size = at(170, 54), BackgroundColor3 = WHITE, BackgroundTransparency = 0, AutoButtonColor = false, Text = "", ZIndex = 5 }, page, pageF), 12)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(ACCENT, Color3.fromRGB(250, 224, 150)) }, donate)
	label(donate, "Donate", 36, at(0, -1), UDim2.fromScale(1, 1), pageF, { TextXAlignment = CENTER, TextColor3 = DARK, ZIndex = 6 })

	local GROUND = 250
	local STEPS = { { 261, 98, 130, 0.12 }, { 0, 82, 118, 0.3 }, { 522, 68, 112, -0.3 } }
	local men = {}
	for i, s in ipairs(STEPS) do
		local v = make("ViewportFrame", { Name = "Player" .. i, AnchorPoint = Vector2.new(0.5, 1), Position = at(s[1] + 125, GROUND - s[2] + 6), Size = at(s[3] * 1.7, s[3]), Ambient = Color3.fromRGB(150, 142, 132), LightColor = Color3.fromRGB(255, 226, 188), LightDirection = Vector3.new(-0.6, -0.7, 0.7) }, page, pageF)
		local world = make("WorldModel", {}, v)
		local rig = cavemen:WaitForChild("Player" .. i):Clone()
		rig.Parent = world
		local head = rig:WaitForChild("Head").CFrame
		local aim = head.Position + Vector3.new(0, -0.72, 0)
		local cam = make("Camera", { FieldOfView = 20 }, v)
		cam.CFrame = CFrame.lookAt(aim + (head.LookVector + head.RightVector * s[4]).Unit * 12.2 + Vector3.new(0, 0.5, 0), aim)
		v.CurrentCamera = cam
		men[i] = v
		local home, spot = v.Position, v.Size
		v.AnchorPoint = Vector2.zero
		v.Position = at(0, 0)
		v.Parent = gui
		pageF.look(v, { ImageTransparency = 0 })
		v.ImageTransparency = 0.99
		task.spawn(function()
			pcall(ContentProvider.PreloadAsync, ContentProvider, { rig })
			local stop = os.clock() + 3
			while os.clock() < stop and not page.Visible do
				v.ImageTransparency = 0.99
				task.wait()
			end
			v.AnchorPoint = Vector2.new(0.5, 1)
			v.Position = home
			v.Size = spot
			v.Parent = page
			pageF.look(v, { ImageColor3 = v.ImageColor3 })
		end)
	end

	local function cells(parent, row, y, h, size, f)
		local last = #row
		for i, value in ipairs(row) do
			label(parent, value, size, at((i == last and 744 or 590) - 200, y), at(200, h), f, { TextXAlignment = RIGHT })
		end
	end
	local function face(parent, id, size, x, y, f)
		return round(make("ImageLabel", { Position = at(x, y), Size = at(size, size), BackgroundColor3 = BLACK, BackgroundTransparency = 0.75, Image = "rbxthumb://type=AvatarHeadShot&id=" .. id .. "&w=150&h=150" }, parent, f), size)
	end
	local body
	local function draw(tab)
		if body then
			pageF.clear(body)
		end
		body = make("Frame", { Name = "Body", Size = UDim2.fromScale(1, 1), ZIndex = 2 }, page)
		title.Text = tab.title
		local money = tab.key == "donated"
		donate.Visible = money
		left.TextXAlignment = money and LEFT or RIGHT
		left.Position = at(money and TextService:GetTextSize(tab.title, 41, Enum.Font.PatrickHand, Vector2.new(1000, 100)).X + 22 or 0, money and 2 or 0)
		for i, s in ipairs(STEPS) do
			local row = tab.rows[i]
			local v = men[i]
			v.ImageColor3 = row and WHITE or BLACK
			pageF.look(v, { ImageTransparency = row and 0 or 0.45 })
			local card = round(make("Frame", { Name = "Step" .. i, Position = at(s[1], GROUND - s[2]), Size = at(250, s[2]), BackgroundColor3 = Color3.fromRGB(44, 54, 48), BackgroundTransparency = 0 }, body, pageF), 12)
			stroke(card, 0.86, pageF)
			if i == 1 then
				local glow = creamFade(card, true, 12, pageF)
				glow:FindFirstChildOfClass("UIGradient").Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.75, 1), NumberSequenceKeypoint.new(1, 1) })
			end
			label(card, tostring(i), 50, at(18, 0), at(40, s[2] - 2), pageF, { TextColor3 = i == 1 and ACCENT or TEXT, TextTransparency = i == 1 and 0 or 0.35 })
			if row then
				local y = (s[2] - 56) / 2
				label(card, NAMES[i][1], 31, at(62, y), at(176, 30), pageF, { TextTruncate = Enum.TextTruncate.AtEnd })
				label(card, row[1], 26, at(62, y + 30), at(100, 26), pageF, { TextTransparency = 0.1 })
				if row[2] then
					label(card, row[2], 26, at(138, y + 30), at(108, 26), pageF, { TextTransparency = 0.1 })
				end
			else
				label(card, "Nobody yet", 28, at(62, 0), at(176, s[2] - 2), pageF, { TextTransparency = 0.5 })
			end
		end
		local last = #tab.heads
		for i, head in ipairs(tab.heads) do
			label(body, head, 22, at((i == last and 744 or 590) - 200, GROUND + 8), at(200, 24), pageF, { TextXAlignment = RIGHT, TextTransparency = 0.45 })
		end
		local y = GROUND + 32
		local h = 464 - y
		local group = make("CanvasGroup", { Name = "Rows", Position = at(0, y), Size = at(772, h) }, body, pageF)
		make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1 - 40 / h, 0), NumberSequenceKeypoint.new(1, 1) }) }, group)
		local list = make("ScrollingFrame", { Name = "List", Size = UDim2.fromScale(1, 1), CanvasSize = at(0, 7 * 50 + 32), ScrollBarThickness = 4, ScrollBarImageColor3 = TEXT, ScrollBarImageTransparency = 0.75, ScrollingDirection = Enum.ScrollingDirection.Y }, group)
		for k = 4, 10 do
			local row = tab.rows[k]
			local line = make("Frame", { Name = "Row" .. k, Position = at(0, (k - 4) * 50), Size = at(756, 50) }, list)
			label(line, tostring(k), 30, at(4, 0), at(40, 50), nil, { TextXAlignment = CENTER, TextTransparency = 0.4 })
			if row then
				face(line, NAMES[k][2], 38, 58, 6)
				cells(line, row, 0, 50, 28)
			else
				stroke(round(make("Frame", { Position = at(58, 6), Size = at(38, 38), BackgroundColor3 = BLACK, BackgroundTransparency = 0.75 }, line), 38), 0.88)
			end
			label(line, row and NAMES[k][1] or "Nobody yet", 30, at(112, 0), at(320, 50), nil, { TextTransparency = row and 0 or 0.6 })
			make("Frame", { Position = at(0, 49), Size = at(756, 1), BackgroundColor3 = TEXT, BackgroundTransparency = 0.92 }, line)
		end
		local you = round(make("Frame", { Name = "You", Position = at(0, 474), Size = at(772, 58), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93 }, body, pageF), 12)
		label(you, tab.you[1], 30, at(4, 0), at(48, 58), pageF, { TextXAlignment = CENTER, TextTransparency = 0.4 })
		face(you, math.max(player.UserId, 1), 40, 57, 9, pageF)
		label(you, "You", 30, at(112, 0), at(300, 58), pageF)
		cells(you, { select(2, table.unpack(tab.you)) }, 0, 58, 28, pageF)
	end

	local buttons = {}
	local shown
	local turn = 0
	local function paintTabs()
		for key, b in pairs(buttons) do
			local on = key == shown
			navF.look(b.btn, { BackgroundColor3 = on and ACCENT or WHITE, BackgroundTransparency = on and 0 or 0.93 })
			b.icon.ImageColor3 = on and DARK or TEXT
			b.label.TextColor3 = on and DARK or TEXT
		end
	end
	local function setTitle(a, b)
		navTitle.Text = a
		navSub.Text = b
	end
	local function leave()
		pageF.to(0, ANIM.tabOut, QUAD, IN)
		slide(page, nil, HOME - at(0, ANIM.tabLift), ANIM.tabOut, QUAD, IN)
	end
	local function show(tab)
		if shown == tab.key then
			return
		end
		turn += 1
		local mine = turn
		shown = tab.key
		paintTabs()
		setTitle("Leaderboard", "New winners every month.")
		leave()
		task.wait(ANIM.tabOut)
		if mine ~= turn then
			return
		end
		page.Visible = true
		pageF.set(0)
		draw(tab)
		slide(page, HOME - at(0, ANIM.tabRise), HOME, ANIM.tabIn, QUINT, OUT)
		pageF.to(1, ANIM.tabIn, QUINT, OUT)
	end
	for i, tab in ipairs(TABS) do
		local b = round(make("TextButton", { Name = tab.key, Position = at(0, (i - 1) * 64), Size = dim2(1, 0, 0, 56), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, AutoButtonColor = false, Text = "" }, tabs, navF), 12)
		buttons[tab.key] = { btn = b, icon = picture(b, ICON[tab.icon], tab.size, 28, 28, TEXT, navF), label = label(b, tab.title, 30, at(51, 0), dim2(1, -56, 1, 0), navF) }
		tap(b, function()
			show(tab)
		end)
	end
	local give = donateWindow()
	tap(donate, function()
		pageF.set(1)
		place(page, HOME)
		give()
	end)
	local function watch()
		local now = navTitle.Text
		if now == "Support us" then
			turn += 1
			tabs.Visible = true
			shown = "played"
			paintTabs()
			page.Visible = true
			place(page, HOME)
			pageF.set(1)
			draw(TABS[1])
			setTitle("Leaderboard", "New winners every month.")
		elseif now ~= "Leaderboard" then
			tabs.Visible = false
			turn += 1
			page.Visible = false
		end
	end
	navTitle:GetPropertyChangedSignal("Text"):Connect(function()
		task.defer(watch)
	end)
end

local function hardcorePart()
	local new = content.NewWorld
	local ref
	for _, c in ipairs(new:GetChildren()) do
		if c:IsA("TextLabel") and c.Text == "Difficulty" then
			ref = c
		end
	end
	local f = fader(ref, "TextTransparency", 0)
	local survival = new:FindFirstChild("SurvivalMode", true)
	local creative = new:FindFirstChild("CreativeMode", true)
	local modes = survival.Parent
	local cards = new:FindFirstChild("DifficultyIcon", true).Parent.Parent
	local third = dim2(1 / 3, -20 / 3, 1, 0)

	local function words(btn)
		local a, b
		for _, c in ipairs(btn:GetChildren()) do
			if c:IsA("TextLabel") then
				if c.TextSize > 30 then
					a = c
				else
					b = c
				end
			end
		end
		return a, b
	end
	local function mode(name, line, order)
		local b = round(make("TextButton", { Name = name, Size = third, LayoutOrder = order, BackgroundColor3 = WHITE, BackgroundTransparency = 0.95, AutoButtonColor = false, Text = "" }, modes, f), 12)
		local s = creamFade(b, false, 12, f)
		label(b, name, 35, at(18, 6), dim2(1, -26, 0, 35), f)
		label(b, line, 23, at(18, 42), dim2(1, -26, 0, 23), f, { TextTransparency = 0.28 })
		return b, s
	end
	survival.LayoutOrder, creative.LayoutOrder = 1, 3
	survival.Size, creative.Size = third, third
	for btn, line in pairs({ [survival] = "Gather, craft, survive", [creative] = "You make the rules" }) do
		local _, desc = words(btn)
		desc.Size = dim2(1, -26, 0, 23)
		desc.Text = line
		desc:GetPropertyChangedSignal("Text"):Connect(function()
			if desc.Text ~= line then
				desc.Text = line
			end
		end)
	end
	local twin = mode("Survival", "Gather, craft, survive", 1)
	twin.Visible = false
	local hard, hardFade = mode("Hardcore", "One life, always Hard", 2)

	local locked = make("Frame", { Name = "HardcoreDifficulty", Position = cards.Position, Size = cards.Size, Visible = false }, new)
	local LEVEL = { Easy = 1, Medium = 2, Hard = 3 }
	for _, real in ipairs(cards:GetChildren()) do
		if real:IsA("TextButton") then
			local name, desc = words(real)
			local n = LEVEL[name.Text]
			local on = n == 3
			local c = round(make("Frame", { Name = name.Text, Size = third, Position = dim2((n - 1) / 3, (n - 1) * 10 / 3, 0, 0), BackgroundColor3 = WHITE, BackgroundTransparency = on and 0.95 or 0.975 }, locked, f), 12)
			if on then
				creamFade(c, true, 12, f)
			end
			for k = 1, 3 do
				round(make("Frame", { Position = at(18 + (k - 1) * 9, 25.5), Size = at(6, 14), BackgroundColor3 = TEXT, BackgroundTransparency = on and 0 or k <= n and 0.55 or 0.88 }, c, f), 2)
			end
			label(c, name.Text, 35, at(50, 14.5), dim2(1, -58, 0, 35), f, { TextTransparency = on and 0 or 0.62 })
			label(c, desc.Text, 23, at(18, 49.5), dim2(1, -26, 0, 23), f, { TextTransparency = on and 0.28 or 0.72, TextTruncate = Enum.TextTruncate.AtEnd })
		end
	end
	local create
	for _, c in ipairs(new:GetChildren()) do
		if c:IsA("TextButton") and c.Size == at(260, 60) then
			create = c
		end
	end
	local cover = make("TextButton", { Name = "HardcoreCreate", AnchorPoint = Vector2.new(1, 0), Position = dim2(1, 0, 0, 472), Size = at(260, 60), Text = "", AutoButtonColor = false, ZIndex = create.ZIndex + 5, Visible = false }, new)

	local function set(on)
		survival.Visible = not on
		twin.Visible = on
		cards.Visible = not on
		locked.Visible = on
		cover.Visible = on
		f.look(hardFade, { BackgroundTransparency = on and 0 or 1 })
	end

	local popF = fader()
	local box = makeConfirm({ make = function(class, props, parent)
		return make(class, props, parent, popF)
	end, look = popF.look, parent = gui.Top, z = 20, text = TEXT, accent = ACCENT, dark = DARK, panel = PANEL, danger = Color3.fromRGB(196, 85, 63) })
	box.card.Name = "HardcoreWarning"
	popF.look(box.card, { BackgroundTransparency = PANEL_T })
	popF.clear(box.close)
	box.set({ title = "Hardcore", note = "You only get one life. When everyone in your world is dead, it is deleted forever.", yes = "I understand" })
	local pop, shade = popup(box.card, popF, UDim2.fromScale(0.5, 0.5), f.items)
	local function cancel()
		if pop(false) then
			set(false)
		end
	end
	tap(hard, function()
		if not locked.Visible then
			set(true)
			pop(true)
		end
	end)
	tap(twin, function()
		set(false)
	end)
	tap(cover, function()
		pop(true)
	end)
	creative.Activated:Connect(function()
		local lock = creative:FindFirstChildOfClass("ImageLabel")
		if not lock or lock.ImageTransparency > 0.9 then
			set(false)
		end
	end)
	tap(box.cancel, cancel)
	tap(shade, cancel)
	tap(box.ok, function()
		pop(false)
	end)
end

local function fitScreen()
	local size = gui.AbsoluteSize
	if size.X < 10 or size.Y < 10 then
		return
	end
	local scale = math.max(math.min(size.Y / 720, size.X / 1280), 0.2)
	local top = math.max(0, math.min(GuiService:GetGuiInset().Y + 6 - 84 * scale, size.Y - 690 * scale))
	for _, canvas in ipairs({ lobby, topCanvas }) do
		canvas.Position = at(size.X / 2, top + 360 * scale)
		canvas.Size = at(size.X / scale, 720)
		canvas:FindFirstChildOfClass("UIScale").Scale = scale
	end
end

local function pagesPart()
	local main = lobby.Main
	local new = content.NewWorld
	local playTabs = nav.PlayTabs
	local mainF1, mainF2, pagesF1, pagesF2 = fader(), fader(), fader(), fader()
	local dimF = fader()
	local function fill(root, f)
		for _, d in ipairs(root:GetDescendants()) do
			if FADES[d.ClassName] then
				f.add(d)
			end
		end
	end
	fill(main.First, mainF1)
	fill(main.Second, mainF2)
	fill(pages.First, pagesF1)
	fill(pages.Second, pagesF2)
	pagesF1.set(0)
	pagesF2.set(0)
	make("Frame", { Name = "Dim", Position = at(-300, -300), Size = dim2(1, 600, 1, 600), BackgroundColor3 = DIM, BackgroundTransparency = 0.58, ZIndex = 2 }, gui, dimF)
	dimF.set(0)
	local blur = make("BlurEffect", { Size = 0 }, game:GetService("Lighting"))
	task.spawn(function()
		local hud = playerGui:WaitForChild("HorizonClockHUD")
		hud:WaitForChild("Stage"):WaitForChild("Clock"):WaitForChild("DayIcon")
		fill(hud, mainF1)
	end)
	pages.Visible = false
	local title, sub
	for _, c in ipairs(nav:GetChildren()) do
		if c:IsA("TextLabel") then
			if c.TextSize > 40 then
				title = c
			else
				sub = c
			end
		end
	end
	local moving = false
	local MAIN = { main, main.First, main.Second, mainF1, mainF2 }
	local SUB = { pages, pages.First, pages.Second, pagesF1, pagesF2 }
	local seq = 0
	local function pageOut(p)
		for i = 2, 3 do
			p[i + 2].to(0, ANIM.pageOut, QUAD, IN)
			slide(p[i], nil, at(0, -ANIM.pageLift), ANIM.pageOut, QUAD, IN)
		end
	end
	local function pageIn(p)
		local mine = seq
		p[1].Visible = true
		for i = 2, 3 do
			p[i + 2].set(0)
			place(p[i], at(0, -ANIM.pageRise))
			task.delay(i == 3 and ANIM.pageLate or 0, function()
				if seq == mine then
					p[i + 2].to(1, ANIM.pageIn, QUAD, OUT)
					slide(p[i], nil, at(0, 0), ANIM.pageIn, QUINT, OUT)
				end
			end)
		end
	end
	local function dim(on)
		local time, dir = on and ANIM.dimIn or ANIM.dimOut, on and OUT or IN
		dimF.to(on and 1 or 0, time, QUAD, dir)
		TweenService:Create(blur, TweenInfo.new(time, QUAD, dir), { Size = on and 14 or 0 }):Play()
	end
	local function go(from, to, prepare)
		if moving then
			return
		end
		moving = true
		seq += 1
		pageOut(from)
		if to == MAIN then
			dim(false)
		end
		task.wait(ANIM.pageOut)
		from[1].Visible = false
		prepare()
		if to ~= MAIN then
			dim(true)
		end
		pageIn(to)
		moving = false
	end
	local function open(play)
		go(MAIN, SUB, function()
			playTabs.Visible = play
			new.Visible = play
			if play then
				title.Text = "Play"
				sub.Text = "Pick a world, make a new one, or join a friend."
			else
				title.Text = "Support us"
			end
			task.wait()
		end)
	end
	tap(menu.PlayButton, function()
		open(true)
	end)
	tap(menu.SupportButton, function()
		open(false)
	end)
	tap(nav.BackButton, function()
		go(SUB, MAIN, function()
			title.Text = "Play"
		end)
	end)

	local cards = {}
	local row = new:FindFirstChild("DifficultyIcon", true).Parent.Parent
	local function pick(chosen)
		for btn, level in pairs(cards) do
			local on = btn == chosen
			pagesF2.look(btn.SelectFade, { BackgroundTransparency = on and 0 or 1 })
			local k = 0
			for _, bar in ipairs(btn.DifficultyIcon:GetChildren()) do
				if bar:IsA("Frame") then
					k += 1
					pagesF2.look(bar, { BackgroundTransparency = k <= level and (on and 0 or 0.25) or 0.82 })
				end
			end
		end
	end
	local level = 0
	for _, btn in ipairs(row:GetChildren()) do
		if btn:IsA("TextButton") then
			level += 1
			cards[btn] = level
			tap(btn, function()
				pick(btn)
			end)
		end
	end
	return go, MAIN
end

fitScreen()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitScreen)
local go, MAIN = pagesPart()
menuPart()
geneticsPart(go, MAIN)
boardPart()
hardcorePart()
