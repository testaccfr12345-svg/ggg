local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local RunService = game:GetService("RunService")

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
local stepAmount = label(row, {
	Name = "Amount",
	Text = "",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(1, 0),
	Size = UDim2.fromOffset(60, 16),
	TextSize = px(16),
	TextXAlignment = Enum.TextXAlignment.Right,
})
local stepAmountNext = label(row, {
	Name = "AmountNext",
	Text = "",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(1, 0),
	Size = UDim2.fromOffset(60, 16),
	TextSize = px(16),
	TextXAlignment = Enum.TextXAlignment.Right,
})

local BUTTON_Y = 60
local giveButton = Instance.new("TextButton")
giveButton.Name = "GiveOne"
giveButton.Position = UDim2.fromOffset(0, BUTTON_Y + 6)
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

local trackerAlpha = Instance.new("NumberValue")
trackerAlpha.Value = 0
local rowAlpha = Instance.new("NumberValue")
rowAlpha.Value = 1
local buttonAlpha = Instance.new("NumberValue")
buttonAlpha.Value = 0
local amountLabels = { stepAmount, stepAmountNext }
local amountAlphas = { Instance.new("NumberValue"), Instance.new("NumberValue") }
amountAlphas[1].Value = 1
amountAlphas[2].Value = 0
local amountFront = 1
local function applyAlpha()
	local t, r, b = trackerAlpha.Value, rowAlpha.Value, buttonAlpha.Value
	questTitle.TextTransparency = 1 - t
	line.ImageTransparency = 1 - t
	stepName.TextTransparency = 1 - t * r
	for i, lb in ipairs(amountLabels) do
		lb.TextTransparency = 1 - t * r * amountAlphas[i].Value
	end
	giveButton.BackgroundTransparency = 1 - t * b
	giveButton.TextTransparency = 1 - t * b
	giveButton.Visible = t * b > 0.01
end
trackerAlpha.Changed:Connect(applyAlpha)
rowAlpha.Changed:Connect(applyAlpha)
buttonAlpha.Changed:Connect(applyAlpha)
amountAlphas[1].Changed:Connect(applyAlpha)
amountAlphas[2].Changed:Connect(applyAlpha)
applyAlpha()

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
	RichText = true,
})
local popTitle = label(pop, {
	Name = "Title",
	Position = UDim2.fromOffset(0, 15.65),
	Size = UDim2.new(1, 0, 0, 25.2),
	TextSize = px(24),
	TextXAlignment = Enum.TextXAlignment.Center,
})
local popAlpha = Instance.new("NumberValue")
popAlpha.Value = 0
local popY = Instance.new("NumberValue")
popY.Value = 0

local scale = 1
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
	local safeLeft = safeProbe.AbsolutePosition.X - gui.AbsolutePosition.X
	trackerScale.Scale = scale
	popScale.Scale = scale
	tracker.Position = UDim2.new(0, safeLeft + CONFIG.LogoX, CONFIG.CenterY, 0)
	pop.Position = UDim2.new(0.5, 0, 0, (POP_TOP + popY.Value) * scale)
end
local function applyPop()
	local a = popAlpha.Value
	popKind.TextTransparency = 1 - a
	popTitle.TextTransparency = 1 - a
	pop.Position = UDim2.new(0.5, 0, 0, (POP_TOP + popY.Value) * scale)
end
popAlpha.Changed:Connect(applyPop)
popY.Changed:Connect(applyPop)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
safeGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
safeProbe:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)

local POP_IN, POP_OUT, POP_TOTAL = 0.4, 0.2, 2.6
local popSeq = 0
local popTweens = {}
local function stopPop()
	for _, tw in ipairs(popTweens) do
		tw:Cancel()
	end
	popTweens = {}
end
local function playPop(obj, info, goal)
	local tw = TweenService:Create(obj, info, goal)
	table.insert(popTweens, tw)
	tw:Play()
end
local function showPopup(kind, questName)
	popSeq = popSeq + 1
	local my = popSeq
	stopPop()
	popKind.Text = spaced(kind, 3, true)
	popTitle.Text = questName
	popAlpha.Value = 0
	popY.Value = -16
	pop.Visible = true
	local inInfo = TweenInfo.new(POP_IN, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	playPop(popAlpha, inInfo, { Value = 1 })
	playPop(popY, inInfo, { Value = 0 })
	task.delay(POP_TOTAL - POP_OUT, function()
		if my ~= popSeq then
			return
		end
		local outInfo = TweenInfo.new(POP_OUT, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		playPop(popAlpha, outInfo, { Value = 0 })
		playPop(popY, outInfo, { Value = -8 })
		task.delay(POP_OUT, function()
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
local AMOUNT_MOVE = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function setAmount(text, animate)
	local front = amountLabels[amountFront]
	local width = 0
	if text ~= "" then
		width = math.ceil(TextService:GetTextSize(text, px(16), CONFIG.Font, Vector2.new(1000, 100)).X) + 2
		stepName.Size = UDim2.new(1, -(width + 8), 1, 0)
	else
		stepName.Size = UDim2.fromScale(1, 1)
	end
	if front.Text == text then
		return
	end
	if not animate or text == "" or front.Text == "" then
		for i, lb in ipairs(amountLabels) do
			lb.Position = UDim2.fromScale(1, 0)
			amountAlphas[i].Value = i == amountFront and 1 or 0
		end
		front.Text = text
		front.Size = UDim2.fromOffset(width, 16)
		return
	end
	local backIndex = amountFront == 1 and 2 or 1
	local back = amountLabels[backIndex]
	back.Text = text
	back.Size = UDim2.fromOffset(width, 16)
	back.Position = UDim2.new(1, 0, 0, 5)
	amountAlphas[backIndex].Value = 0
	TweenService:Create(back, AMOUNT_MOVE, { Position = UDim2.fromScale(1, 0) }):Play()
	TweenService:Create(amountAlphas[backIndex], AMOUNT_MOVE, { Value = 1 }):Play()
	TweenService:Create(front, AMOUNT_MOVE, { Position = UDim2.new(1, 0, 0, -5) }):Play()
	TweenService:Create(amountAlphas[amountFront], AMOUNT_MOVE, { Value = 0 }):Play()
	amountFront = backIndex
end

local function drawStep(animateAmount)
	local q = current.quest
	if not q then
		return
	end
	local st = q.steps[current.step]
	questTitle.Text = spaced(string.upper(q.name), 1)
	stepName.Text = st[1]
	if st[2] > 1 then
		setAmount(current.amount .. "/" .. st[2], animateAmount)
	else
		setAmount("", false)
	end
end

local FADE_TRACKER = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local ROW_MOVE = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function fadeTracker(to)
	TweenService:Create(trackerAlpha, FADE_TRACKER, { Value = to }):Play()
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
	rowAlpha.Value = 1
	row.Position = UDim2.fromOffset(0, ROW_Y)
	drawStep()
	fadeTracker(1)
	if not quiet then
		showPopup("NEW QUEST", q.name)
	end
end

local BUTTON_MOVE = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local buttonGone = false
local function showButton()
	if buttonGone then
		return
	end
	giveButton.Position = UDim2.fromOffset(0, BUTTON_Y + 6)
	TweenService:Create(buttonAlpha, BUTTON_MOVE, { Value = 1 }):Play()
	TweenService:Create(giveButton, BUTTON_MOVE, { Position = UDim2.fromOffset(0, BUTTON_Y) }):Play()
end
local function hideButton()
	buttonGone = true
	TweenService:Create(buttonAlpha, BUTTON_MOVE, { Value = 0 }):Play()
	TweenService:Create(giveButton, BUTTON_MOVE, { Position = UDim2.fromOffset(0, BUTTON_Y - 6) }):Play()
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

local function stepDone()
	local q = current.quest
	current.busy = true
	if current.step < #q.steps then
		task.delay(0.7, function()
			TweenService:Create(rowAlpha, ROW_MOVE, { Value = 0 }):Play()
			TweenService:Create(row, ROW_MOVE, { Position = UDim2.fromOffset(0, ROW_Y - 6) }):Play()
			task.wait(0.25)
			current.step = current.step + 1
			current.amount = 0
			drawStep()
			row.Position = UDim2.fromOffset(0, ROW_Y + 6)
			TweenService:Create(rowAlpha, ROW_MOVE, { Value = 1 }):Play()
			TweenService:Create(row, ROW_MOVE, { Position = UDim2.fromOffset(0, ROW_Y) }):Play()
			current.busy = false
		end)
	else
		task.delay(0.5, function()
			showPopup("QUEST COMPLETED", q.name)
			fadeTracker(0)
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
	if buttonGone or buttonAlpha.Value < 0.99 or not current.quest or current.busy then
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

local function shouldHide()
	for _, name in ipairs({ "HorizonSettings", "HorizonPCSettings" }) do
		local g = playerGui:FindFirstChild(name)
		local dim = g and g:FindFirstChild("Dim")
		if dim and dim.Visible then
			return true
		end
	end
	local editor = playerGui:FindFirstChild("HorizonButtonEditor")
	if editor and editor.Enabled then
		return true
	end
	return player:GetAttribute("HideHUD") == true
end
RunService.RenderStepped:Connect(function()
	local hide = shouldHide()
	if tracker.Visible == hide then
		tracker.Visible = not hide
	end
end)

layout()
task.defer(layout)

task.delay(0.5, function()
	setQuest(QUESTS[1].name)
	showButton()
end)
