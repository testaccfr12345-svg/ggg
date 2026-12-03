local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local RunService = game:GetService("RunService")

-- UI only: the quest list, real progress tracking and saving are TODOs
local CONFIG = {
	LineImage = "", -- TODO: upload Horizon_ObjectiveLine.png and put its id here (rbxassetid://...)
	Cream = Color3.fromRGB(237, 232, 220),
	Yellow = Color3.fromRGB(233, 185, 73),
	Font = Enum.Font.PatrickHand,
	FontScale = 1.354,
	DesignWidth = 896,
	DesignHeight = 414,
	LogoX = 16, -- left edge of the Roblox logo inside the safe area (64 on an iPhone 11)
	CenterY = 0.42,
	Width = 162,
}

-- TODO: real quest list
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

-- Letter spacing (same trick as the lobby): thin spaces between letters.
-- A Patrick Hand space is 0.17 of the text size, so a space this many times the spacing fills it.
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

-- Only used to read where the safe area starts (so the tracker lines up with the Roblox logo)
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

-- Objective tracker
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
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(1, 0),
	Size = UDim2.fromOffset(60, 16),
	TextSize = px(16),
	TextXAlignment = Enum.TextXAlignment.Right,
})

-- Tracker fade (whole tracker) and step fade (only the step row)
local trackerAlpha = Instance.new("NumberValue")
trackerAlpha.Value = 0
local rowAlpha = Instance.new("NumberValue")
rowAlpha.Value = 1
local function applyAlpha()
	local t, r = trackerAlpha.Value, rowAlpha.Value
	questTitle.TextTransparency = 1 - t
	line.ImageTransparency = 1 - t
	stepName.TextTransparency = 1 - t * r
	stepAmount.TextTransparency = 1 - t * r
end
trackerAlpha.Changed:Connect(applyAlpha)
rowAlpha.Changed:Connect(applyAlpha)
applyAlpha()

-- Pop-up (New quest / Quest completed)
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

-- Layout: scale like the other HUD (896 x 414 design), left edge on the Roblox logo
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

-- Pop-up: 2.6s. Down from 16 above + fade in (0.4s, Quint Out), stay, up 8 + fade out (last 0.2s)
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

-- Quest state
local current = { quest = nil, step = 1, amount = 0, busy = false }
local function findQuest(name)
	for i, q in ipairs(QUESTS) do
		if q.name == name then
			return i, q
		end
	end
	return nil
end
local function drawStep()
	local q = current.quest
	if not q then
		return
	end
	local st = q.steps[current.step]
	questTitle.Text = spaced(string.upper(q.name), 1)
	stepName.Text = st[1]
	if st[2] > 1 then
		stepAmount.Text = current.amount .. "/" .. st[2]
		local w = TextService:GetTextSize(stepAmount.Text, px(16), CONFIG.Font, Vector2.new(1000, 100)).X
		stepAmount.Size = UDim2.fromOffset(math.ceil(w) + 2, 16)
		stepName.Size = UDim2.new(1, -(math.ceil(w) + 2 + 8), 1, 0)
	else
		stepAmount.Text = ""
		stepName.Size = UDim2.fromScale(1, 1)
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
		warn("[Objectives] Unknown quest: " .. tostring(questName))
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

local function nextQuest()
	-- TODO: pick the real next quest
	local i = findQuest(current.quest.name)
	local nextQ = QUESTS[(i % #QUESTS) + 1]
	setQuest(nextQ.name)
end

local function stepDone()
	local q = current.quest
	current.busy = true
	if current.step < #q.steps then
		-- Step done: wait 0.7s, old step up 6 + fade out, next step from 6 below + fade in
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
		-- Last step: wait 0.5s, Quest completed pop-up + tracker fades out, then the next quest after 2.9s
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
	drawStep()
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

-- Other systems can call these:
--   playerGui.HorizonObjectives.SetQuest:Fire("Shelter")
--   playerGui.HorizonObjectives.SetProgress:Fire(3)
--   playerGui.HorizonObjectives.CompleteStep:Fire()
-- TODO: hook these to the real actions (collecting, building, ...) and save progress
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

-- Hide while Settings, the Mobile Button Editor or Hide HUD is on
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
	-- TODO: the Hide HUD setting should set this attribute once settings do real things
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

-- Joining with an active quest: show it with the New quest pop-up once
-- TODO: load the player's real active quest and progress
task.delay(0.5, function()
	setQuest(QUESTS[1].name)
end)
