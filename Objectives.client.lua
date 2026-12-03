local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")

local CONFIG = {
	LineImage = "rbxassetid://108505609547062",
	Cream = Color3.fromRGB(237, 232, 220),
	Yellow = Color3.fromRGB(233, 185, 73),
	Font = Enum.Font.PatrickHand,
	FontScale = 1.354,
	DesignWidth = 896,
	DesignHeight = 414,
	LogoX = 16,
	CenterY = 0.42,
	Width = 162,
}

local QUESTS = {
	{ name = "First Steps", steps = { { "Collect wood", 10 }, { "Collect stone", 5 }, { "Light a fire", 1 } } },
	{ name = "Shelter", steps = { { "Build a wall", 4 }, { "Build a roof", 1 } } },
}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
for _, name in ipairs({ "HorizonObjectives", "HorizonObjectivesSafeArea" }) do
	local old = playerGui:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end

local function px(size)
	return size * CONFIG.FontScale
end

local SPACE_UNIT = 1 / (0.23 / 1.354)
local function spaced(str, spacing, trailing)
	local chars = {}
	for c in string.gmatch(str, "[\1-\127\194-\244][\128-\191]*") do
		if c == "&" then
			c = "&amp;"
		elseif c == "<" then
			c = "&lt;"
		elseif c == ">" then
			c = "&gt;"
		end
		table.insert(chars, c)
	end
	if spacing <= 0 or #chars < 2 then
		return table.concat(chars)
	end
	local unit = spacing * SPACE_UNIT
	local out = { chars[1] }
	local last = #chars
	if trailing then
		last = last + 1
	end
	for i = 2, last do
		local g = math.floor((i - 1) * unit + 0.5) - math.floor((i - 2) * unit + 0.5)
		if g > 0 then
			table.insert(out, '<font size="' .. g .. '"> </font>')
		end
		if chars[i] then
			table.insert(out, chars[i])
		end
	end
	return table.concat(out)
end

local function label(parent, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.BorderSizePixel = 0
	t.Font = CONFIG.Font
	t.TextColor3 = CONFIG.Cream
	t.TextStrokeTransparency = 1
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextYAlignment = Enum.TextYAlignment.Center
	for k, v in pairs(props) do
		t[k] = v
	end
	t.Parent = parent
	return t
end

local gui = Instance.new("ScreenGui")
gui.Name = "HorizonObjectives"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 6
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.None
end)
gui.Parent = playerGui

local safeGui = Instance.new("ScreenGui")
safeGui.Name = "HorizonObjectivesSafeArea"
safeGui.ResetOnSpawn = false
safeGui.IgnoreGuiInset = true
pcall(function()
	safeGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)
safeGui.Parent = playerGui
local safeProbe = Instance.new("Frame")
safeProbe.Name = "Probe"
safeProbe.Size = UDim2.fromOffset(0, 0)
safeProbe.BackgroundTransparency = 1
safeProbe.Parent = safeGui

local tracker = Instance.new("Frame")
tracker.Name = "Tracker"
tracker.AnchorPoint = Vector2.new(0, 0.5)
tracker.Size = UDim2.fromOffset(CONFIG.Width, 50)
tracker.BackgroundTransparency = 1
tracker.Parent = gui
local trackerScale = Instance.new("UIScale")
trackerScale.Parent = tracker

local questTitle = label(tracker, {
	Name = "Quest",
	Size = UDim2.fromOffset(CONFIG.Width, 17),
	TextSize = px(17),
	RichText = true,
})
local line = Instance.new("ImageLabel")
line.Name = "Line"
line.Position = UDim2.fromOffset(0, 23)
line.Size = UDim2.fromOffset(CONFIG.Width, 7)
line.BackgroundTransparency = 1
line.Image = CONFIG.LineImage
line.ImageColor3 = CONFIG.Cream
line.ScaleType = Enum.ScaleType.Stretch
line.Parent = tracker
local ROW_Y = 34
local row = Instance.new("Frame")
row.Name = "Step"
row.Position = UDim2.fromOffset(0, ROW_Y)
row.Size = UDim2.fromOffset(CONFIG.Width, 16)
row.BackgroundTransparency = 1
row.Parent = tracker
local stepName = label(row, {
	Name = "StepName",
	Size = UDim2.fromScale(1, 1),
	TextSize = px(16),
	TextTruncate = Enum.TextTruncate.AtEnd,
})
local amountNum = label(row, {
	Name = "Amount",
	Text = "",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(1, 0),
	Size = UDim2.fromOffset(30, 16),
	TextSize = px(16),
	TextXAlignment = Enum.TextXAlignment.Right,
})
local amountTotal = label(row, {
	Name = "Total",
	Text = "",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(1, 0),
	Size = UDim2.fromOffset(30, 16),
	TextSize = px(16),
	TextXAlignment = Enum.TextXAlignment.Right,
})

local BUTTON_Y = 60
local giveButton = Instance.new("TextButton")
giveButton.Name = "GiveOne"
giveButton.Position = UDim2.fromOffset(0, BUTTON_Y + 6)
giveButton.BackgroundTransparency = 1
giveButton.TextTransparency = 1
giveButton.Visible = false
giveButton.Size = UDim2.fromOffset(44, 26)
giveButton.AutoButtonColor = false
giveButton.BackgroundColor3 = CONFIG.Yellow
giveButton.BorderSizePixel = 0
giveButton.Font = CONFIG.Font
giveButton.Text = "+1"
giveButton.TextSize = px(15)
giveButton.TextColor3 = Color3.fromRGB(27, 26, 20)
giveButton.TextStrokeTransparency = 1
giveButton.Parent = tracker
local giveCorner = Instance.new("UICorner")
giveCorner.CornerRadius = UDim.new(0, 7)
giveCorner.Parent = giveButton

for _, t in ipairs({ questTitle, stepName, amountNum, amountTotal }) do
	t.TextTransparency = 1
end
line.ImageTransparency = 1

local POP_TOP = 14
local pop = Instance.new("Frame")
pop.Name = "QuestPopup"
pop.AnchorPoint = Vector2.new(0.5, 0)
pop.Size = UDim2.fromOffset(500, 41)
pop.BackgroundTransparency = 1
pop.Visible = false
pop.Parent = gui
local popScale = Instance.new("UIScale")
popScale.Parent = pop
local popKind = label(pop, {
	Name = "Kind",
	Size = UDim2.new(1, 0, 0, 13.65),
	TextSize = px(13),
	TextColor3 = CONFIG.Yellow,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextTransparency = 1,
	RichText = true,
})
local popTitle = label(pop, {
	Name = "Title",
	Position = UDim2.fromOffset(0, 15.65),
	Size = UDim2.new(1, 0, 0, 25.2),
	TextSize = px(24),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextTransparency = 1,
})

local scale = 1
local trackerX = 0
local function trackerPos(dy)
	return UDim2.new(0, trackerX, CONFIG.CenterY, math.floor(dy * scale + 0.5))
end
local function popPos(dy)
	return UDim2.new(0.5, 0, 0, math.floor((POP_TOP + dy) * scale + 0.5))
end
local function layout()
	local size = gui.AbsoluteSize
	if size.X < 1 or size.Y < 1 then
		return
	end
	local safe = safeGui.AbsoluteSize
	if safe.X < 1 or safe.Y < 1 then
		safe = size
	end
	scale = math.min(safe.X / CONFIG.DesignWidth, safe.Y / CONFIG.DesignHeight)
	trackerScale.Scale = scale
	popScale.Scale = scale
	trackerX = safeProbe.AbsolutePosition.X - gui.AbsolutePosition.X + CONFIG.LogoX
	tracker.Position = trackerPos(0)
	pop.Position = popPos(0)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
safeGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
safeProbe:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)

local tweens = {}
local function stopTween(obj, prop)
	local list = tweens[obj]
	local old = list and list[prop]
	if old then
		old:Cancel()
		list[prop] = nil
	end
end
local function tween(obj, tweenInfo, goal, onDone)
	local prop = next(goal)
	stopTween(obj, prop)
	local tw = TweenService:Create(obj, tweenInfo, goal)
	tweens[obj] = tweens[obj] or {}
	tweens[obj][prop] = tw
	if onDone then
		tw.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed then
				onDone()
			end
		end)
	end
	tw:Play()
	return tw
end
local function info(time, style, dir, delay)
	return TweenInfo.new(time, Enum.EasingStyle[style], Enum.EasingDirection[dir], 0, false, delay or 0)
end

local POP_IN, POP_OUT, POP_TOTAL = 0.4, 0.2, 2.6
local popSeq = 0
local function showPopup(kind, questName)
	popSeq = popSeq + 1
	local my = popSeq
	popKind.Text = spaced(kind, 3, true)
	popTitle.Text = questName
	popKind.TextTransparency = 1
	popTitle.TextTransparency = 1
	pop.Position = popPos(-16)
	pop.Visible = true
	local inInfo = info(POP_IN, "Quint", "Out")
	tween(popKind, inInfo, { TextTransparency = 0 })
	tween(popTitle, inInfo, { TextTransparency = 0 })
	tween(pop, inInfo, { Position = popPos(0) })
	task.delay(POP_TOTAL - POP_OUT, function()
		if my ~= popSeq then
			return
		end
		local outInfo = info(POP_OUT, "Quad", "In")
		tween(popKind, outInfo, { TextTransparency = 1 })
		tween(popTitle, outInfo, { TextTransparency = 1 })
		tween(pop, outInfo, { Position = popPos(-8) }, function()
			if my == popSeq then
				pop.Visible = false
			end
		end)
	end)
end

local current = { quest = nil, step = 1, amount = 0, busy = false }
local function findQuest(name)
	for i, q in ipairs(QUESTS) do
		if q.name == name then
			return i, q
		end
	end
	return nil
end

local AMOUNT_OUT = info(0.08, "Sine", "In")
local AMOUNT_IN = info(0.14, "Sine", "Out")
local function textWidth(text)
	if text == "" then
		return 0
	end
	return math.ceil(TextService:GetTextSize(text, px(16), CONFIG.Font, Vector2.new(1000, 100)).X) + 1
end
local amountSeq = 0
local function placeAmount(numText, totalText)
	local totalW = textWidth(totalText)
	local numW = textWidth(numText)
	amountNum.Text = numText
	amountTotal.Text = totalText
	amountTotal.Size = UDim2.fromOffset(totalW, 16)
	amountNum.Size = UDim2.fromOffset(numW, 16)
	amountNum.Position = UDim2.new(1, -totalW, 0, 0)
	if numText ~= "" then
		stepName.Size = UDim2.new(1, -(numW + totalW + 8), 1, 0)
	else
		stepName.Size = UDim2.fromScale(1, 1)
	end
end
local function setAmount(num, total, animate)
	local numText = total > 1 and tostring(num) or ""
	local totalText = total > 1 and ("/" .. total) or ""
	amountSeq = amountSeq + 1
	local my = amountSeq
	if not animate or amountNum.Text == "" or amountTotal.Text ~= totalText then
		placeAmount(numText, totalText)
		return
	end
	if amountNum.Text == numText then
		return
	end
	tween(amountNum, AMOUNT_OUT, { TextTransparency = 1 }, function()
		if my ~= amountSeq then
			return
		end
		placeAmount(numText, totalText)
		tween(amountNum, AMOUNT_IN, { TextTransparency = 0 })
	end)
end

local function drawStep(animateAmount)
	local q = current.quest
	if not q then
		return
	end
	local st = q.steps[current.step]
	questTitle.Text = spaced(string.upper(q.name), 1)
	stepName.Text = st[1]
	setAmount(current.amount, st[2], animateAmount)
end

local buttonShown = false
local buttonGone = false
local function rowParts()
	return { stepName, amountNum, amountTotal }
end
local function fadeTracker(show)
	local i = show and info(0.45, "Sine", "Out") or info(0.35, "Sine", "In")
	local to = show and 0 or 1
	if show then
		tracker.Position = trackerPos(8)
	end
	tween(tracker, i, { Position = trackerPos(show and 0 or -6) })
	tween(questTitle, i, { TextTransparency = to })
	tween(line, i, { ImageTransparency = to })
	for _, t in ipairs(rowParts()) do
		tween(t, i, { TextTransparency = to })
	end
	if buttonShown then
		tween(giveButton, i, { BackgroundTransparency = to })
		tween(giveButton, i, { TextTransparency = to })
	end
end

local BUTTON_IN = info(0.4, "Sine", "Out")
local BUTTON_OUT = info(0.3, "Sine", "In")
local function showButton()
	if buttonGone then
		return
	end
	buttonShown = true
	giveButton.Visible = true
	giveButton.Position = UDim2.fromOffset(0, BUTTON_Y + 6)
	tween(giveButton, BUTTON_IN, { Position = UDim2.fromOffset(0, BUTTON_Y) })
	tween(giveButton, BUTTON_IN, { BackgroundTransparency = 0 })
	tween(giveButton, BUTTON_IN, { TextTransparency = 0 })
end
local function hideButton()
	buttonGone = true
	buttonShown = false
	tween(giveButton, BUTTON_OUT, { Position = UDim2.fromOffset(0, BUTTON_Y - 6) })
	tween(giveButton, BUTTON_OUT, { BackgroundTransparency = 1 })
	tween(giveButton, BUTTON_OUT, { TextTransparency = 1 }, function()
		giveButton.Visible = false
	end)
end

local function setQuest(questName, quiet)
	local _, q = findQuest(questName)
	if not q then
		return
	end
	current.quest = q
	current.step = 1
	current.amount = 0
	current.busy = false
	row.Position = UDim2.fromOffset(0, ROW_Y)
	drawStep()
	fadeTracker(true)
	if not quiet then
		showPopup("NEW QUEST", q.name)
	end
end

local function nextQuest()
	local i = findQuest(current.quest.name)
	if i >= #QUESTS then
		current.quest = nil
		hideButton()
		return
	end
	setQuest(QUESTS[i + 1].name)
end

local ROW_OUT = info(0.2, "Sine", "In")
local ROW_IN = info(0.32, "Sine", "Out")
local function stepDone()
	local q = current.quest
	current.busy = true
	if current.step < #q.steps then
		task.delay(0.7, function()
			tween(row, ROW_OUT, { Position = UDim2.fromOffset(0, ROW_Y - 6) })
			for _, t in ipairs(rowParts()) do
				tween(t, ROW_OUT, { TextTransparency = 1 })
			end
			task.wait(0.2)
			current.step = current.step + 1
			current.amount = 0
			drawStep()
			row.Position = UDim2.fromOffset(0, ROW_Y + 6)
			tween(row, ROW_IN, { Position = UDim2.fromOffset(0, ROW_Y) })
			for _, t in ipairs(rowParts()) do
				tween(t, ROW_IN, { TextTransparency = 0 })
			end
			current.busy = false
		end)
	else
		task.delay(0.5, function()
			showPopup("QUEST COMPLETED", q.name)
			fadeTracker(false)
			task.wait(2.9)
			nextQuest()
		end)
	end
end

local function setProgress(amount)
	local q = current.quest
	if not q or current.busy then
		return
	end
	local need = q.steps[current.step][2]
	current.amount = math.clamp(math.floor(tonumber(amount) or 0), 0, need)
	drawStep(true)
	if current.amount >= need then
		stepDone()
	end
end

local function completeStep()
	local q = current.quest
	if not q or current.busy then
		return
	end
	setProgress(q.steps[current.step][2])
end

giveButton.Activated:Connect(function()
	if buttonGone or not buttonShown or not current.quest or current.busy then
		return
	end
	setProgress(current.amount + 1)
end)

local api = {
	SetQuest = setQuest,
	SetProgress = setProgress,
	CompleteStep = completeStep,
}
for name, fn in pairs(api) do
	local ev = Instance.new("BindableEvent")
	ev.Name = name
	ev.Event:Connect(fn)
	ev.Parent = gui
end

local function refreshHidden()
	local hide = player:GetAttribute("HideHUD") == true
	for _, name in ipairs({ "HorizonSettings", "HorizonPCSettings" }) do
		local g = playerGui:FindFirstChild(name)
		local dim = g and g:FindFirstChild("Dim")
		if dim and dim.Visible then
			hide = true
		end
	end
	local editor = playerGui:FindFirstChild("HorizonButtonEditor")
	if editor and editor.Enabled then
		hide = true
	end
	tracker.Visible = not hide
end
local hooked = {}
local function hook(inst, prop)
	if inst and not hooked[inst] then
		hooked[inst] = true
		inst:GetPropertyChangedSignal(prop):Connect(refreshHidden)
	end
end
local function hookAll()
	for _, name in ipairs({ "HorizonSettings", "HorizonPCSettings" }) do
		local g = playerGui:FindFirstChild(name)
		hook(g and g:FindFirstChild("Dim"), "Visible")
	end
	hook(playerGui:FindFirstChild("HorizonButtonEditor"), "Enabled")
	refreshHidden()
end
playerGui.ChildAdded:Connect(function()
	task.defer(hookAll)
end)
player:GetAttributeChangedSignal("HideHUD"):Connect(refreshHidden)
hookAll()

layout()
task.defer(layout)

task.delay(0.5, function()
	setQuest(QUESTS[1].name)
	showButton()
end)
