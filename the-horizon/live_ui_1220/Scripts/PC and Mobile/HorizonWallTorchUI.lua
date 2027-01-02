local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local existing = playerGui:FindFirstChild("HorizonWallTorchUI")
if existing then
	existing:Destroy()
end

local SHOW_TEST_BUTTONS = false

local CONFIG = {
	Accent = Color3.fromRGB(233, 185, 73),
	Text = Color3.fromRGB(237, 232, 220),
	DarkText = Color3.fromRGB(27, 26, 20),
	PanelColor = Color3.fromRGB(16, 21, 19),
	PanelTransparency = 0.32,
	FontEnum = Enum.Font.PatrickHand,
	FontScale = 1.354,
	TorchSlots = 6,
	DoubleTapTime = 0.35,
	TorchTitle = "Wall Torch",
	FuelItems = { planks = 420, leaves = 30, fiber = 240, coal = 1200 },
}
local FONT = Font.fromEnum(CONFIG.FontEnum)

local torch = { Id = nil, Size = CONFIG.TorchSlots, Slots = {}, HasFuel = false, Burning = false, TimeLeft = 0, Burn = 0 }
local isOpen = false

local stationAction = game:GetService("ReplicatedStorage"):WaitForChild("Stations"):WaitForChild("Action")

local TorchHooks = {}

function TorchHooks.OpenTorch(torchId) end

function TorchHooks.MoveToTorch(slot, amount) end

function TorchHooks.TakeFromTorch(slot, amount) end

function TorchHooks.TakeAll() end

function TorchHooks.LightTorch()
	stationAction:FireServer(torch.Id, "light")
	if shared.StationPredict then
		shared.StationPredict(torch.Id, "light")
	end
end

function TorchHooks.PutOutTorch()
	stationAction:FireServer(torch.Id, "out")
	if shared.StationPredict then
		shared.StationPredict(torch.Id, "out")
	end
end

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
	local t = TweenService:Create(object, TweenInfo.new(duration, style, direction), props)
	if done then
		t.Completed:Once(done)
	end
	t:Play()
	return t
end

local gui = new("ScreenGui", {
	Name = "HorizonWallTorchUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 11,
}, playerGui)

local host = playerGui:WaitForChild("HorizonInventoryUI"):WaitForChild("Station")
local changed = new("BindableEvent", { Name = "Changed" }, gui)

local panel = new("Frame", {
	Name = "WallTorchPanel",
	Size = UDim2.fromOffset(463, 563),
	BackgroundColor3 = CONFIG.PanelColor,
	BackgroundTransparency = CONFIG.PanelTransparency,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
}, gui)
corner(panel, 14)

torch.Title = text(panel, { Name = "WallTorchTitle", Position = UDim2.fromOffset(20, 11), Size = UDim2.fromOffset(300, 32), Text = CONFIG.TorchTitle, TextSize = 42 / CONFIG.FontScale })
local status = text(panel, {
	Name = "BurningStatus",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 389),
	Size = UDim2.new(1, -40, 0, 32),
	TextSize = 40 / CONFIG.FontScale,
	TextColor3 = CONFIG.Accent,
	TextXAlignment = Enum.TextXAlignment.Center,
	Visible = false,
})
text(panel, { Name = "ItemsLabel", Position = UDim2.fromOffset(20, 63), Size = UDim2.fromOffset(150, 24), Text = "Fuel", TextSize = 30 / CONFIG.FontScale, TextTransparency = 0.3 })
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

text(panel, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 0, 477),
	Size = UDim2.new(1, -40, 0, 44),
	Text = "Put fuel in to keep it burning.",
	TextSize = 28 / CONFIG.FontScale,
	TextTransparency = 0.4,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextYAlignment = Enum.TextYAlignment.Bottom,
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
	Text = "Light torch",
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
	for index = 1, torch.Size do
		local entry = torch.Slots[index]
		if entry then
			table.insert(out, { i = index, id = entry.id, n = entry.n, d = entry.d })
		end
	end
	return out
end

local function formatTime(seconds)
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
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

local function refreshState()
	showStatus(torch.Burning)
	status.Text = "Burning... (" .. formatTime(torch.TimeLeft) .. ")"
	local can = torch.HasFuel or torch.SlotFuel or torch.Burning
	fireButton.Active = can
	fireButton.Text = torch.Burning and "Put out" or ((torch.HasFuel or torch.SlotFuel) and "Light torch" or "No fuel")
	fireButton.BackgroundColor3 = can and CONFIG.Accent or Color3.new(1, 1, 1)
	fireButton.BackgroundTransparency = can and 0 or 0.92
	fireButton.TextColor3 = can and CONFIG.DarkText or CONFIG.Text
	fireButton.TextTransparency = can and 0 or 0.5
end

local function refresh()
	local used = 0
	local hasFuel = false
	for index = 1, torch.Size do
		local entry = torch.Slots[index]
		if entry then
			used += 1
			if CONFIG.FuelItems[entry.id] then
				hasFuel = true
			end
		end
	end
	count.Text = used .. " / " .. torch.Size
	torch.SlotFuel = hasFuel
	if SHOW_TEST_BUTTONS then
		torch.HasFuel = hasFuel or torch.Burn > 0
		if not torch.HasFuel then
			torch.Burning = false
		end
	end
	refreshState()
end

local testButtons = nil

local function open(kind)
	torch.Id = kind
	refresh()
	isOpen = true
	TorchHooks.OpenTorch(kind)
	host:Fire("open", {
		Panel = panel,
		Home = gui,
		Size = torch.Size,
		Items = encode(),
		GridY = 92,
		GridH = 389 - 92,
		Changed = changed,
		ServerId = torch.Id,
		Hint = "fuel to put it in",
		Put = CONFIG.FuelItems,
		Refuse = "That's not fuel",
		Full = "Torch is full",
		DoubleTap = CONFIG.DoubleTapTime,
	})
end

changed.Event:Connect(function(kind, a, b, c, d, e)
	if kind == "items" then
		table.clear(torch.Slots)
		for _, entry in ipairs(a) do
			torch.Slots[entry.i] = { id = entry.id, n = entry.n, d = entry.d }
		end
		refresh()
	elseif kind == "moved" then
		if c == "st" then
			TorchHooks.MoveToTorch(b, e)
		elseif a == "st" then
			TorchHooks.TakeFromTorch(b, e)
		end
	elseif kind == "all" then
		if a == "st" then
			TorchHooks.TakeAll()
		end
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
	if torch.Burning then
		TorchHooks.PutOutTorch()
		if SHOW_TEST_BUTTONS then
			torch.Burning = false
		end
	elseif torch.HasFuel or torch.SlotFuel then
		TorchHooks.LightTorch()
		if SHOW_TEST_BUTTONS then
			if torch.Burn <= 0 then
				torch.BurnNext()
			end
			torch.Burning = torch.Burn > 0
		end
	end
	refreshState()
end)

if SHOW_TEST_BUTTONS then
	testButtons = playerGui:WaitForChild("HorizonTestMenu"):WaitForChild("TestList")
	local b = button(testButtons, {
		Name = "WallTorch",
		LayoutOrder = 13,
		Size = UDim2.fromOffset(90, 36),
		BackgroundColor3 = CONFIG.PanelColor,
		BackgroundTransparency = 0.4,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 22 / CONFIG.FontScale,
		Text = "Wall Torch",
	})
	corner(b, 8)
	b.Activated:Connect(function()
		if not isOpen then
			open("TestWallTorch")
		end
	end)
end

local shownTime = new("NumberValue", { Value = 0 }, gui)
local countUntil = 0
local lastTime = 0
function torch.FuelLeft()
	local total = 0
	for index = 1, torch.Size do
		local entry = torch.Slots[index]
		local each = entry and CONFIG.FuelItems[entry.id]
		if each then
			total += each * entry.n
		end
	end
	return total
end

function torch.BurnNext()
	for index = 1, torch.Size do
		local entry = torch.Slots[index]
		local each = entry and CONFIG.FuelItems[entry.id]
		if each then
			entry.n -= 1
			if entry.n <= 0 then
				torch.Slots[index] = nil
			end
			torch.Burn += each
			if isOpen then
				host:Fire("set", encode(), torch.Size)
			end
			refresh()
			return true
		end
	end
	return false
end

local beat = RunService.Heartbeat:Connect(function(dt)
	if SHOW_TEST_BUTTONS then
		if torch.Burning then
			torch.Burn -= dt
			if torch.Burn <= 0 then
				torch.Burn = 0
				if not torch.BurnNext() then
					torch.Burning = false
					refresh()
				end
			end
		end
		torch.TimeLeft = torch.Burning and (torch.Burn + torch.FuelLeft()) or 0
	elseif torch.Burning and torch.TimeLeft > 0 then
		torch.TimeLeft = math.max(torch.TimeLeft - dt, 0)
	end
	if torch.TimeLeft > lastTime + 1 and isOpen then
		countUntil = os.clock() + 0.4
		shownTime.Value = math.min(lastTime, torch.TimeLeft)
		tween(shownTime, 0.4, { Value = torch.TimeLeft }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	end
	lastTime = torch.TimeLeft
	if os.clock() >= countUntil then
		shownTime.Value = torch.TimeLeft
	end
	if isOpen and torch.Burning then
		status.Text = "Burning... (" .. formatTime(shownTime.Value) .. ")"
	end
end)

local openEvent = new("BindableEvent", { Name = "OpenWallTorch" }, gui)
local closeEvent = new("BindableEvent", { Name = "CloseWallTorch" }, gui)
local stateEvent = new("BindableEvent", { Name = "SetWallTorchState" }, gui)
openEvent.Event:Connect(function(torchId, title)
	if not isOpen then
		torch.Title.Text = title or CONFIG.TorchTitle
		open(torchId)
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
		table.clear(torch.Slots)
		for index = 1, torch.Size do
			local entry = state.Items[index]
			if entry and entry.id and (entry.n or 0) > 0 then
				torch.Slots[index] = { id = entry.id, n = entry.n }
			end
		end
	end
	if state.HasFuel ~= nil then
		torch.HasFuel = state.HasFuel == true
	end
	if state.Burning ~= nil then
		torch.Burning = state.Burning == true
	end
	if type(state.TimeLeft) == "number" then
		torch.TimeLeft = state.TimeLeft
	end
	refresh()
	if isOpen and type(state.Items) == "table" then
		host:Fire("set", encode(), torch.Size)
	end
end)

gui.Destroying:Connect(function()
	beat:Disconnect()
end)

refresh()
