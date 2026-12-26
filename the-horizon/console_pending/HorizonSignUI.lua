local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ContextActionService = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")

local SHOW_TEST_BUTTONS = false

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local existing = playerGui:FindFirstChild("HorizonSignUI")
if existing then
	existing:Destroy()
end

local CONFIG = {
	Accent = Color3.fromRGB(233, 185, 73),
	Text = Color3.fromRGB(237, 232, 220),
	DarkText = Color3.fromRGB(27, 26, 20),
	PanelColor = Color3.fromRGB(16, 21, 19),
	PanelTransparency = 0.32,
	DimColor = Color3.fromRGB(12, 11, 6),
	DimTransparency = 0.16,
	BlurSize = 12,
	FontEnum = Enum.Font.PatrickHand,
	FontScale = 1.354,
	DesignWidth = 896,
	DesignHeight = 414,
	MenuScale = 0.7,
	MaxLength = 60,
	Title = "Write on sign",
}

local SignHooks = {}

function SignHooks.OpenSign(signId) end

function SignHooks.SaveSign(signId, text)
	game:GetService("ReplicatedStorage"):WaitForChild("Stations"):WaitForChild("Action"):FireServer(signId, "sign", text)
end

local FONT = Font.fromEnum(CONFIG.FontEnum)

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

local function ts(size)
	return math.floor(size * CONFIG.FontScale + 0.5)
end

local function corner(parent, radius)
	return new("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local gui = new("ScreenGui", {
	Name = "HorizonSignUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 20,
}, playerGui)

local dim = new("TextButton", {
	Name = "Dim",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = CONFIG.DimColor,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "",
	Selectable = false,
	Visible = false,
}, gui)

local modal = new("TextButton", {
	Name = "MouseUnlock",
	Size = UDim2.fromOffset(0, 0),
	BackgroundTransparency = 1,
	Text = "",
	Modal = true,
	Selectable = false,
	Visible = false,
}, gui)

local blur = Lighting:FindFirstChild("HorizonSignBlur") or new("BlurEffect", { Name = "HorizonSignBlur" }, Lighting)
blur.Size = 0

local canvas = new("Frame", {
	Name = "Menu",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(420, 176),
	BackgroundTransparency = 1,
}, gui)
local canvasScale = new("UIScale", {}, canvas)

local box = new("Frame", {
	Name = "SignPanel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = CONFIG.PanelColor,
	BackgroundTransparency = CONFIG.PanelTransparency,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
}, canvas)
corner(box, 13)
local boxScale = new("UIScale", { Scale = 0.985 }, box)

new("TextLabel", {
	Name = "Title",
	Position = UDim2.fromOffset(18, 18),
	Size = UDim2.fromOffset(384, 33),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextSize = ts(24),
	TextColor3 = CONFIG.Text,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Text = CONFIG.Title,
}, box)

local field = new("Frame", {
	Name = "Field",
	Position = UDim2.fromOffset(19, 63),
	Size = UDim2.fromOffset(382, 42),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.93,
	BorderSizePixel = 0,
}, box)
corner(field, 9)
new("UIStroke", {
	Color = Color3.new(1, 1, 1),
	Thickness = 1,
	Transparency = 0.82,
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, field)

local input = new("TextBox", {
	Name = "Input",
	Position = UDim2.fromOffset(11, 0),
	Size = UDim2.new(1, -22, 1, 0),
	BackgroundTransparency = 1,
	ClearTextOnFocus = false,
	MultiLine = false,
	ClipsDescendants = true,
	FontFace = FONT,
	TextSize = ts(19),
	TextColor3 = CONFIG.Text,
	PlaceholderText = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "",
}, field)

local counter = new("TextLabel", {
	Name = "Count",
	Position = UDim2.fromOffset(18, 118),
	Size = UDim2.fromOffset(150, 40),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextSize = ts(14),
	TextColor3 = CONFIG.Text,
	TextTransparency = 0.45,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "0 / " .. CONFIG.MaxLength,
}, box)

local function button(name, x, label, fill, fillTransparency, textColor)
	local b = new("TextButton", {
		Name = name,
		Position = UDim2.fromOffset(x, 118),
		Size = UDim2.fromOffset(105, 40),
		BackgroundColor3 = fill,
		BackgroundTransparency = fillTransparency,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		FontFace = FONT,
		TextSize = ts(20),
		TextColor3 = textColor,
		Text = label,
	}, box)
	corner(b, 8)
	return b
end
local cancelButton = button("Cancel", 182, "Cancel", Color3.new(1, 1, 1), 0.91, CONFIG.Text)
local saveButton = button("Save", 297, "Save", CONFIG.Accent, 0, CONFIG.DarkText)

local selectRing = new("Frame", { Name = "PadSelect", Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), BackgroundTransparency = 1 })
corner(selectRing, 8)
new("UIStroke", { Color = CONFIG.Accent, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, selectRing)
for _, object in ipairs({ input, cancelButton, saveButton }) do
	object.Selectable = true
	object.SelectionImageObject = selectRing
end
box.SelectionGroup = true
for _, side in ipairs({ "Up", "Down", "Left", "Right" }) do
	box["SelectionBehavior" .. side] = Enum.SelectionBehavior.Stop
end

local function padOn()
	local ok, pad = pcall(function()
		return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	end)
	if ok then
		return pad
	end
	return string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad" or (UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled)
end

local function updateScale()
	local size = gui.AbsoluteSize
	if size.X < 1 or size.Y < 1 then
		return
	end
	canvasScale.Scale = math.min(size.X / CONFIG.DesignWidth, size.Y / CONFIG.DesignHeight) * CONFIG.MenuScale
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)
updateScale()

local function freezer()
	local saved = nil
	local cameraBefore = nil
	local function freeze(on)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if on then
			if humanoid and not saved then
				saved = { Humanoid = humanoid, WalkSpeed = humanoid.WalkSpeed, JumpPower = humanoid.JumpPower, JumpHeight = humanoid.JumpHeight }
				humanoid.WalkSpeed = 0
				humanoid.JumpPower = 0
				humanoid.JumpHeight = 0
			end
		elseif saved then
			if saved.Humanoid.Parent then
				saved.Humanoid.WalkSpeed = saved.WalkSpeed
				saved.Humanoid.JumpPower = saved.JumpPower
				saved.Humanoid.JumpHeight = saved.JumpHeight
			end
			saved = nil
		end
		local camera = workspace.CurrentCamera
		if on then
			if not cameraBefore then
				cameraBefore = camera.CameraType
			end
			camera.CameraType = Enum.CameraType.Scriptable
		elseif cameraBefore then
			camera.CameraType = cameraBefore
			cameraBefore = nil
		end
	end
	return freeze
end
local freeze = freezer()

local fadeEntries = {}
local fadeActive = false
local fadeValue = new("NumberValue", { Name = "MenuFade", Value = 1 }, gui)
local textFadeValue = new("NumberValue", { Name = "MenuTextFade", Value = 1 }, gui)

local function applyFade(a, textA)
	for _, entry in ipairs(fadeEntries) do
		local object = entry[1]
		for prop, base in pairs(entry[2]) do
			object[prop] = 1 - (1 - base) * a
		end
		if entry[3] then
			for prop, base in pairs(entry[3]) do
				object[prop] = 1 - (1 - base) * textA
			end
		end
	end
end

local function endFade()
	if fadeActive then
		applyFade(1, 1)
		fadeActive = false
	end
end

local function startFade()
	endFade()
	table.clear(fadeEntries)
	local list = box:GetDescendants()
	table.insert(list, box)
	for _, d in ipairs(list) do
		local props, textProps = nil, nil
		if d:IsA("GuiObject") then
			props = { BackgroundTransparency = d.BackgroundTransparency }
			if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
				textProps = { TextTransparency = d.TextTransparency }
			end
		elseif d:IsA("UIStroke") then
			props = { Transparency = d.Transparency }
		end
		if props then
			table.insert(fadeEntries, { d, props, textProps })
		end
	end
	fadeActive = true
end

local function onFadeChanged()
	if fadeActive then
		applyFade(fadeValue.Value, textFadeValue.Value)
	end
end
fadeValue.Changed:Connect(onFadeChanged)
textFadeValue.Changed:Connect(onFadeChanged)

local menuTweens = {}
local function stopMenuTweens()
	for _, t in ipairs(menuTweens) do
		t:Cancel()
	end
	table.clear(menuTweens)
end
local function menuTween(object, duration, props, style, direction)
	local t = TweenService:Create(object, TweenInfo.new(duration, style, direction), props)
	t:Play()
	table.insert(menuTweens, t)
	return t
end

local testButtons = nil
local isOpen = false
local signId = nil
local menuLockUntil = 0
local touchControlsBefore = nil

local function updateCount()
	counter.Text = (utf8.len(input.Text) or #input.Text) .. " / " .. CONFIG.MaxLength
end

input:GetPropertyChangedSignal("Text"):Connect(function()
	local text = input.Text:gsub("[\r\n]", " ")
	if utf8.len(text) and utf8.len(text) > CONFIG.MaxLength then
		text = text:sub(1, utf8.offset(text, CONFIG.MaxLength + 1) - 1)
	end
	if text ~= input.Text then
		input.Text = text
		return
	end
	updateCount()
end)

local function setOpen(open, id)
	if isOpen == open and box.Visible == open then
		return
	end
	if os.clock() < menuLockUntil then
		return
	end
	menuLockUntil = os.clock() + (open and 0.26 or 0.18) + 0.1
	isOpen = open
	modal.Visible = open
	if testButtons then
		testButtons.Visible = not open
	end
	freeze(open)

	if UserInputService.TouchEnabled then
		if open then
			touchControlsBefore = GuiService.TouchControlsEnabled
			GuiService.TouchControlsEnabled = false
		elseif touchControlsBefore ~= nil then
			GuiService.TouchControlsEnabled = touchControlsBefore
			touchControlsBefore = nil
		end
	end

	stopMenuTweens()
	if open then
		signId = id
		input.Text = ""
		updateCount()
		SignHooks.OpenSign(id)
		updateScale()
		startFade()
		fadeValue.Value = 0
		textFadeValue.Value = 0
		applyFade(0, 0)
		boxScale.Scale = 0.985
		box.Visible = true
		dim.Visible = true
		menuTween(boxScale, 0.26, { Scale = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		menuTween(fadeValue, 0.2, { Value = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		local fadeIn = menuTween(textFadeValue, 0.2, { Value = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		menuTween(dim, 0.2, { BackgroundTransparency = CONFIG.DimTransparency }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		menuTween(blur, 0.2, { Size = CONFIG.BlurSize }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		fadeIn.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and isOpen then
				endFade()
			end
		end)
		if padOn() then
			GuiService.SelectedObject = input
		end
	else
		if input:IsFocused() then
			input:ReleaseFocus()
		end
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(gui) then
			GuiService.SelectedObject = nil
		end
		startFade()
		fadeValue.Value = 1
		textFadeValue.Value = 1
		menuTween(textFadeValue, 0.07, { Value = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		local out = TweenService:Create(boxScale, TweenInfo.new(0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.In, 0, false, 0.06), { Scale = 0.96 })
		out:Play()
		table.insert(menuTweens, out)
		menuTween(fadeValue, 0.18, { Value = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		menuTween(dim, 0.16, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		menuTween(blur, 0.16, { Size = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		out.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and not isOpen then
				box.Visible = false
				dim.Visible = false
				endFade()
			end
		end)
	end
end

local function save()
	if not isOpen then
		return
	end
	SignHooks.SaveSign(signId, input.Text)
	setOpen(false)
end

cancelButton.Activated:Connect(function()
	if isOpen then
		setOpen(false)
	end
end)
saveButton.Activated:Connect(save)
input.FocusLost:Connect(function(enterPressed)
	if enterPressed then
		save()
	end
end)

local padSunk = false
ContextActionService:BindActionAtPriority("HorizonSignPad", function(_, state)
	if state ~= Enum.UserInputState.Begin then
		if padSunk and state ~= Enum.UserInputState.Change then
			padSunk = false
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end
	if not isOpen or input:IsFocused() then
		return Enum.ContextActionResult.Pass
	end
	padSunk = true
	setOpen(false)
	return Enum.ContextActionResult.Sink
end, false, Enum.ContextActionPriority.High.Value + 100, Enum.KeyCode.ButtonB)

local openEvent = new("BindableEvent", { Name = "OpenSign" }, gui)
local closeEvent = new("BindableEvent", { Name = "CloseSign" }, gui)
openEvent.Event:Connect(function(id)
	if not isOpen then
		setOpen(true, id)
	end
end)
closeEvent.Event:Connect(function()
	if isOpen then
		setOpen(false)
	end
end)

if SHOW_TEST_BUTTONS then
	local testGui = new("ScreenGui", {
		Name = "HorizonSignTest",
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		DisplayOrder = 19,
	}, playerGui)
	gui.Destroying:Connect(function()
		testGui:Destroy()
	end)
	testButtons = new("Frame", {
		Name = "TestButtons",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 16, 0.5, 0),
		Size = UDim2.fromOffset(90, 36),
		BackgroundTransparency = 1,
	}, testGui)
	local testButton = new("TextButton", {
		Name = "Sign",
		Size = UDim2.fromOffset(90, 36),
		BackgroundColor3 = CONFIG.PanelColor,
		BackgroundTransparency = 0.4,
		AutoButtonColor = false,
		FontFace = FONT,
		TextSize = ts(22 / CONFIG.FontScale),
		TextColor3 = CONFIG.Text,
		Text = "Sign",
	}, testButtons)
	corner(testButton, 8)
	testButton.Activated:Connect(function()
		if not isOpen then
			setOpen(true, "TestSign")
		end
	end)
end

gui.Destroying:Connect(function()
	if isOpen then
		freeze(false)
		if touchControlsBefore ~= nil then
			GuiService.TouchControlsEnabled = touchControlsBefore
		end
	end
	ContextActionService:UnbindAction("HorizonSignPad")
	blur:Destroy()
end)
