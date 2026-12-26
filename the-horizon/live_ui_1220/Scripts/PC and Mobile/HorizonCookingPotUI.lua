local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local existing = playerGui:FindFirstChild("HorizonCookingPotUI")
if existing then
	existing:Destroy()
end

local CONFIG = {
	Accent = Color3.fromRGB(233, 185, 73),
	Text = Color3.fromRGB(237, 232, 220),
	DarkText = Color3.fromRGB(27, 26, 20),
	PanelColor = Color3.fromRGB(16, 21, 19),
	PanelTransparency = 0.32,
	FontEnum = Enum.Font.PatrickHand,
	FontScale = 1.354,
	Slots = 8,
	DoubleTapTime = 0.35,
	Title = "Cooking Pot",
	Every = 12,
	Boil = 30,
}
local FONT = Font.fromEnum(CONFIG.FontEnum)

local Shared = require(ReplicatedStorage:WaitForChild("Inventory"):WaitForChild("Items"))
local ITEMS = Shared.ITEMS
local RECIPE = Shared.POT[1]

local pot = { Id = nil, Size = CONFIG.Slots, Slots = {}, HasFuel = false, Burning = false, TimeLeft = 0, BoilLeft = 0, Soup = false, Boil = false }
local isOpen = false

local stationAction = ReplicatedStorage:WaitForChild("Stations"):WaitForChild("Action")

local function new(className, props, parent)
	local object = Instance.new(className)
	for key, value in pairs(props) do
		object[key] = value
	end
	if parent then
		object.Parent = parent
	end
	return object
end

local function corner(parent, radius)
	return new("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local function text(parent, props, className)
	local label = new(className or "TextLabel", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		FontFace = FONT,
		TextColor3 = CONFIG.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
	}, parent)
	for key, value in pairs(props) do
		label[key] = value
	end
	label.TextSize = math.floor((props.TextSize or 18) * CONFIG.FontScale + 0.5)
	return label
end

local function button(parent, props)
	props.AutoButtonColor = false
	return text(parent, props, "TextButton")
end

local function tween(object, duration, props, style, direction, done)
	local t = TweenService:Create(object, TweenInfo.new(duration, style or Enum.EasingStyle.Sine, direction or Enum.EasingDirection.Out), props)
	if done then
		t.Completed:Once(done)
	end
	t:Play()
	return t
end

local gui = new("ScreenGui", {
	Name = "HorizonCookingPotUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 11,
}, playerGui)

local host = playerGui:WaitForChild("HorizonInventoryUI"):WaitForChild("Station")
local changed = new("BindableEvent", { Name = "Changed" }, gui)

local panel = new("Frame", {
	Name = "CookingPotPanel",
	Size = UDim2.fromOffset(463, 563),
	BackgroundColor3 = CONFIG.PanelColor,
	BackgroundTransparency = CONFIG.PanelTransparency,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
}, gui)
corner(panel, 14)

text(panel, { Name = "Title", Position = UDim2.fromOffset(20, 11), Size = UDim2.fromOffset(300, 32), Text = CONFIG.Title, TextSize = 42 / CONFIG.FontScale })
text(panel, { Name = "ItemsLabel", Position = UDim2.fromOffset(20, 63), Size = UDim2.fromOffset(150, 24), Text = "Items", TextSize = 30 / CONFIG.FontScale, TextTransparency = 0.3 })
local count = text(panel, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -21, 0, 63),
	Size = UDim2.fromOffset(120, 24),
	TextSize = 32 / CONFIG.FontScale,
	TextTransparency = 0.3,
	TextXAlignment = Enum.TextXAlignment.Right,
})

local closeButton = button(panel, {
	Name = "Close",
	Position = UDim2.new(1, -54, 0, 12),
	Size = UDim2.fromOffset(41, 41),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.93,
})
corner(closeButton, 18)
for _, rotation in ipairs({ 45, -45 }) do
	local line = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(3, 16),
		Rotation = rotation,
		BackgroundColor3 = CONFIG.Text,
		BorderSizePixel = 0,
	}, closeButton)
	corner(line, 2)
end

local function card(name, y, h)
	local frame = new("Frame", {
		Name = name,
		Position = UDim2.fromOffset(20, y),
		Size = UDim2.new(1, -40, 0, h),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.95,
		BorderSizePixel = 0,
	}, panel)
	corner(frame, 10)
	local stroke = new("UIStroke", { Color = CONFIG.Accent, Thickness = 1.5, Transparency = 1 }, frame)
	local track = new("Frame", {
		Name = "Progress",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 10, 1, -6),
		Size = UDim2.new(1, -20, 0, 4),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
	}, frame)
	corner(track, 2)
	local fill = new("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = CONFIG.Accent,
		BorderSizePixel = 0,
	}, track)
	corner(fill, 2)
	return { Frame = frame, Stroke = stroke, Fill = fill, Lit = nil }
end

local function icon(parent, id, x, y, side)
	local box = new("Frame", {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(side, side),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.93,
		BorderSizePixel = 0,
	}, parent)
	corner(box, 8)
	new("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.8, 0.8),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		Image = ITEMS[id] and ITEMS[id].Image or "",
	}, box)
	return box
end

local soup = card("SoupCard", 286, 116)
icon(soup.Frame, RECIPE.id, 10, 10, 70)
text(soup.Frame, { Position = UDim2.fromOffset(92, 6), Size = UDim2.fromOffset(230, 28), Text = ITEMS[RECIPE.id].Name, TextSize = 32 / CONFIG.FontScale })
local soupNote = text(soup.Frame, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 8),
	Size = UDim2.fromOffset(150, 24),
	TextSize = 26 / CONFIG.FontScale,
	TextTransparency = 0.35,
	TextXAlignment = Enum.TextXAlignment.Right,
})
local chips = {}
for i, m in ipairs(RECIPE.mats) do
	local chip = new("Frame", {
		Position = UDim2.fromOffset(92 + (i - 1) * 64, 40),
		Size = UDim2.fromOffset(58, 62),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.93,
		BorderSizePixel = 0,
	}, soup.Frame)
	corner(chip, 8)
	new("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 4),
		Size = UDim2.fromOffset(32, 32),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		Image = ITEMS[m[1]] and ITEMS[m[1]].Image or "",
	}, chip)
	local have = text(chip, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -3),
		Size = UDim2.new(1, -4, 0, 22),
		TextSize = 24 / CONFIG.FontScale,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local tip = text(chip, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -4),
		Size = UDim2.fromOffset(0, 24),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = ITEMS[m[1]] and ITEMS[m[1]].Name or m[1],
		TextSize = 22 / CONFIG.FontScale,
		TextXAlignment = Enum.TextXAlignment.Center,
		BackgroundColor3 = Color3.fromRGB(16, 21, 19),
		BackgroundTransparency = 1,
		TextTransparency = 1,
		ZIndex = 20,
	})
	corner(tip, 6)
	new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, tip)
	local tipOn = 0
	local function showTip(on)
		tipOn += 1
		tween(tip, 0.15, { TextTransparency = on and 0 or 1, BackgroundTransparency = on and 0.2 or 1, Position = UDim2.new(0.5, 0, 0, on and -6 or -2) })
	end
	chip.MouseEnter:Connect(function()
		showTip(true)
	end)
	chip.MouseLeave:Connect(function()
		showTip(false)
	end)
	chip.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			showTip(true)
			local n = tipOn
			task.delay(1.6, function()
				if tipOn == n then
					showTip(false)
				end
			end)
		end
	end)
	chips[i] = { Frame = chip, Have = have, Id = m[1], Need = m[2], Met = nil }
end

local boil = card("BoilCard", 410, 64)
icon(boil.Frame, "cup_sea", 10, 8, 44)
text(boil.Frame, { Position = UDim2.fromOffset(56, 14), Size = UDim2.fromOffset(24, 30), Text = ">", TextSize = 30 / CONFIG.FontScale, TextTransparency = 0.4, TextXAlignment = Enum.TextXAlignment.Center })
icon(boil.Frame, "cup_clean", 82, 8, 44)
text(boil.Frame, { Position = UDim2.fromOffset(140, 6), Size = UDim2.fromOffset(200, 28), Text = "Boil Water", TextSize = 30 / CONFIG.FontScale })
local boilNote = text(boil.Frame, { Position = UDim2.fromOffset(140, 30), Size = UDim2.fromOffset(260, 24), TextSize = 24 / CONFIG.FontScale, TextTransparency = 0.4 })

local status = text(panel, {
	Name = "CookingStatus",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -64, 0, 18),
	Size = UDim2.fromOffset(240, 30),
	TextSize = 30 / CONFIG.FontScale,
	TextColor3 = CONFIG.Accent,
	TextXAlignment = Enum.TextXAlignment.Right,
	Visible = false,
})

local BUTTON_Y = 563 - 20 - 52
local fireButton = button(panel, {
	Name = "Fire",
	Position = UDim2.fromOffset(20, BUTTON_Y),
	Size = UDim2.new(0.5, -26, 0, 52),
	BackgroundColor3 = CONFIG.Accent,
	BackgroundTransparency = 0,
	TextColor3 = CONFIG.DarkText,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 32,
	Text = "Light fire",
})
corner(fireButton, 12)
local takeAllButton = button(panel, {
	Name = "TakeAll",
	Position = UDim2.new(0.5, 6, 0, BUTTON_Y),
	Size = UDim2.new(0.5, -26, 0, 52),
	BackgroundColor3 = CONFIG.Accent,
	BackgroundTransparency = 0,
	TextColor3 = CONFIG.DarkText,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 32,
	Text = "Take all",
})
corner(takeAllButton, 12)

local function encode()
	local out = {}
	for index = 1, pot.Size do
		local entry = pot.Slots[index]
		if entry then
			table.insert(out, { i = index, id = entry.id, n = entry.n, d = entry.d })
		end
	end
	return out
end

local function have(id)
	local total = 0
	for index = 1, pot.Size do
		local entry = pot.Slots[index]
		if entry and entry.id == id then
			total += entry.n
		end
	end
	return total
end

local function formatTime(seconds)
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function light(c, on)
	if c.Lit == on then
		return
	end
	c.Lit = on
	tween(c.Stroke, 0.2, { Transparency = on and 0.35 or 1 })
	tween(c.Frame, 0.2, { BackgroundTransparency = on and 0.9 or 0.95 })
end

local statusShown = nil
local statusTween = nil
local function showStatus(on)
	if statusShown == on then
		return
	end
	statusShown = on
	if statusTween then
		statusTween:Cancel()
		statusTween = nil
	end
	if not isOpen then
		status.Visible = on
		status.TextTransparency = on and 0 or 1
		return
	end
	if on and not status.Visible then
		status.TextTransparency = 1
	end
	status.Visible = true
	local t = nil
	t = tween(status, on and 0.15 or 0.12, { TextTransparency = on and 0 or 1 }, Enum.EasingStyle.Sine, on and Enum.EasingDirection.Out or Enum.EasingDirection.In, function(state)
		if state == Enum.PlaybackState.Completed and statusTween == t and not statusShown then
			status.Visible = false
		end
	end)
	statusTween = t
end

local function statusText(seconds)
	if pot.Soup then
		return "Cooking soup... (" .. formatTime(seconds) .. ")"
	elseif pot.Boil then
		return "Boiling water... (" .. formatTime(seconds) .. ")"
	end
	return "Fire burning (" .. formatTime(seconds) .. ")"
end

local function refreshState()
	showStatus(pot.Burning)
	status.Text = statusText(pot.TimeLeft)
	local can = pot.HasFuel or pot.Burning
	fireButton.Active = can
	fireButton.Text = pot.Burning and "Put out fire" or (pot.HasFuel and "Light fire" or "No fuel")
	fireButton.BackgroundColor3 = can and CONFIG.Accent or Color3.new(1, 1, 1)
	fireButton.BackgroundTransparency = can and 0 or 0.92
	fireButton.TextColor3 = can and CONFIG.DarkText or CONFIG.Text
	fireButton.TextTransparency = can and 0 or 0.5
end

local function refresh()
	local used = 0
	for index = 1, pot.Size do
		if pot.Slots[index] then
			used += 1
		end
	end
	count.Text = used .. " / " .. pot.Size
	local ready = true
	for _, chip in ipairs(chips) do
		local n = have(chip.Id)
		local met = n >= chip.Need
		ready = ready and met
		chip.Have.Text = math.min(n, 99) .. "/" .. chip.Need
		if chip.Met ~= met then
			chip.Met = met
			tween(chip.Frame, 0.18, { BackgroundTransparency = met and 0.8 or 0.93, BackgroundColor3 = met and CONFIG.Accent or Color3.new(1, 1, 1) })
			tween(chip.Have, 0.18, { TextColor3 = met and CONFIG.Accent or CONFIG.Text, TextTransparency = met and 0 or 0.35 })
		end
	end
	soupNote.Text = ready and (pot.Burning and "Cooking" or "Ready - light fire") or "Add ingredients"
	local sea = have("cup_sea") + have("cup_cave")
	local crabs = have("raw_crab")
	local pails = have("bucket_seawater")
	local stars = have("raw_starfish")
	local parts = {}
	if sea > 0 then
		table.insert(parts, "Water cups: " .. sea)
	end
	if pails > 0 then
		table.insert(parts, "Water buckets: " .. pails)
	end
	if crabs > 0 then
		table.insert(parts, "Crabs: " .. crabs)
	end
	if stars > 0 then
		table.insert(parts, "Starfish: " .. stars)
	end
	boilNote.Text = #parts > 0 and (table.concat(parts, ", ") .. (pot.Burning and "" or " - light fire")) or "Put seawater, cave water, crabs or starfish in"
	light(soup, ready)
	light(boil, sea > 0 or crabs > 0 or pails > 0 or stars > 0)
	refreshState()
end

local function open(id)
	pot.Id = id
	refresh()
	isOpen = true
	host:Fire("open", {
		Panel = panel,
		Home = gui,
		Size = pot.Size,
		Items = encode(),
		GridY = 92,
		GridH = 184,
		GridRows = 2,
		Changed = changed,
		ServerId = pot.Id,
		Hint = "fuel, soup food, seawater or crabs to put it in",
		Put = { planks = true, fiber = true, coal = true, cup_sea = true, cup_cave = true, salt = true, carrot = true, berries = true, cup_empty = true, leaves = true, raw_crab = true, raw_starfish = true, bucket_seawater = true },
		Full = "Cooking Pot is full",
		DoubleTap = CONFIG.DoubleTapTime,
		ItemDefs = {},
	})
end

changed.Event:Connect(function(kind, a)
	if kind == "items" then
		table.clear(pot.Slots)
		for _, entry in ipairs(a) do
			pot.Slots[entry.i] = { id = entry.id, n = entry.n, d = entry.d }
		end
		refresh()
	elseif kind == "closed" then
		isOpen = false
		refreshState()
	end
end)

closeButton.Activated:Connect(function()
	host:Fire("close")
end)
takeAllButton.Activated:Connect(function()
	if isOpen then
		host:Fire("ask", "st")
	end
end)
local fireReadyAt = 0
fireButton.Activated:Connect(function()
	if not isOpen or os.clock() < fireReadyAt then
		return
	end
	fireReadyAt = os.clock() + 0.5
	local verb = pot.Burning and "out" or (pot.HasFuel and "light" or nil)
	if verb then
		stationAction:FireServer(pot.Id, verb)
		if shared.StationPredict then
			shared.StationPredict(pot.Id, verb)
		end
	end
	refreshState()
end)

local shownTime = new("NumberValue", { Value = 0 }, gui)
local countUntil = 0
local lastTime = 0
local beat = RunService.Heartbeat:Connect(function(dt)
	if pot.Burning and pot.TimeLeft > 0 then
		pot.TimeLeft = math.max(pot.TimeLeft - dt, 0)
	end
	if pot.Burning and pot.BoilLeft > 0 then
		pot.BoilLeft = math.max(pot.BoilLeft - dt, 0)
	end
	if pot.TimeLeft > lastTime + 1 and isOpen then
		countUntil = os.clock() + 0.4
		shownTime.Value = math.min(lastTime, pot.TimeLeft)
		tween(shownTime, 0.4, { Value = pot.TimeLeft })
	end
	lastTime = pot.TimeLeft
	if os.clock() >= countUntil then
		shownTime.Value = pot.TimeLeft
	end
	if isOpen then
		local busy = pot.Burning and (pot.Soup or pot.Boil)
		local f = busy and math.clamp(1 - shownTime.Value / CONFIG.Every, 0, 1) or 0
		soup.Fill.Size = UDim2.fromScale(busy and pot.Soup and f or 0, 1)
		boil.Fill.Size = UDim2.fromScale(pot.Burning and pot.Boil and math.clamp(1 - pot.BoilLeft / CONFIG.Boil, 0, 1) or 0, 1)
		if pot.Burning then
			status.Text = statusText(shownTime.Value)
		end
	end
end)

local openEvent = new("BindableEvent", { Name = "OpenCookingPot" }, gui)
local closeEvent = new("BindableEvent", { Name = "CloseCookingPot" }, gui)
local stateEvent = new("BindableEvent", { Name = "SetCookingPotState" }, gui)
openEvent.Event:Connect(function(id)
	if not isOpen then
		open(id)
	end
end)
closeEvent.Event:Connect(function()
	if isOpen then
		host:Fire("close")
	end
end)
stateEvent.Event:Connect(function(state)
	if type(state) ~= "table" then
		return
	end
	if type(state.Items) == "table" then
		table.clear(pot.Slots)
		for index = 1, pot.Size do
			local entry = state.Items[index]
			if entry and entry.id and (entry.n or 0) > 0 then
				pot.Slots[index] = { id = entry.id, n = entry.n, d = entry.d }
			end
		end
	end
	if state.HasFuel ~= nil then
		pot.HasFuel = state.HasFuel == true
	end
	if state.Burning ~= nil then
		pot.Burning = state.Burning == true
	end
	if state.Soup ~= nil then
		pot.Soup = state.Soup == true
	end
	if state.Boil ~= nil then
		pot.Boil = state.Boil == true
	end
	if type(state.TimeLeft) == "number" then
		pot.TimeLeft = state.TimeLeft
	end
	if type(state.BoilLeft) == "number" then
		pot.BoilLeft = state.BoilLeft
	end
	refresh()
	if isOpen and type(state.Items) == "table" then
		host:Fire("set", encode(), pot.Size)
	end
end)

gui.Destroying:Connect(function()
	beat:Disconnect()
end)

refresh()
