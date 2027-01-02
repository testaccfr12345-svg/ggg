local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HorizonSettings = require(ReplicatedStorage:WaitForChild("HorizonSettings"))

local FORCE_SHOW = false

local CREAM = Color3.fromRGB(237, 232, 220)
local DARK = Color3.fromRGB(16, 21, 19)
local FONT = Enum.Font.PatrickHand
local ROWS = {
	{ name = "Sprint", key = "Shift", icon = "rbxassetid://116064107344508", attr = "Sprinting" },
	{ name = "Crouch", key = "C", icon = "rbxassetid://116577259921226", attr = "Crouching" },
	{ name = "Jump", key = "Space", icon = "rbxassetid://90498940473124" },
	{ name = "Throw", key = "Q", icon = "rbxassetid://108750053403690" },
	{ name = "Unlock", key = "M", icon = "rbxassetid://127343280749706" },
}
local FADE = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild("HorizonKeyHints")
if old then
	old:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "HorizonKeyHints"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local root = Instance.new("Frame")
root.Name = "Controls"
root.AnchorPoint = Vector2.new(1, 1)
root.Size = UDim2.fromOffset(148, 26 * #ROWS + 7 * (#ROWS - 1))
root.BackgroundTransparency = 1
root.Parent = gui
local rootScale = Instance.new("UIScale")
rootScale.Parent = root
local list = Instance.new("UIListLayout")
list.FillDirection = Enum.FillDirection.Vertical
list.Padding = UDim.new(0, 7)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = root

local rows = {}
for i, r in ipairs(ROWS) do
	local row = Instance.new("Frame")
	row.Name = r.name
	row.Size = UDim2.fromOffset(148, 26)
	row.BackgroundTransparency = 1
	row.LayoutOrder = i
	row.Parent = root

	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromOffset(11, 13)
	icon.Size = UDim2.fromOffset(19, 19)
	icon.BackgroundTransparency = 1
	icon.Image = r.icon
	icon.ImageColor3 = Color3.new(1, 1, 1)
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Parent = row

	local label = Instance.new("TextLabel")
	label.Name = "Name"
	label.Position = UDim2.fromOffset(30, 0)
	label.Size = UDim2.fromOffset(58, 26)
	label.BackgroundTransparency = 1
	label.Font = FONT
	label.TextSize = 23
	label.TextColor3 = CREAM
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = r.name
	label.Parent = row

	local key = Instance.new("TextLabel")
	key.Name = "Key"
	key.Position = UDim2.fromOffset(96, 0)
	key.Size = UDim2.fromOffset(52, 26)
	key.BackgroundColor3 = DARK
	key.BackgroundTransparency = 0.5
	key.BorderSizePixel = 0
	key.Font = FONT
	key.TextSize = 20
	key.TextColor3 = CREAM
	key.Text = r.key
	key.Parent = row
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = key
	local stroke = Instance.new("UIStroke")
	stroke.Color = CREAM
	stroke.Thickness = 1
	stroke.Transparency = 0.82
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	pcall(function()
		stroke.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	end)
	stroke.Parent = key

	local fade = Instance.new("NumberValue")
	fade.Value = 0.85
	local look = { bg = 0.5, ring = 0.82 }
	local function apply()
		local a = fade.Value
		icon.ImageTransparency = 1 - a
		label.TextTransparency = 1 - a
		key.TextTransparency = 1 - a
		key.BackgroundTransparency = 1 - (1 - look.bg) * a
		stroke.Transparency = 1 - (1 - look.ring) * a
	end
	fade.Changed:Connect(apply)
	apply()
	rows[r.name] = { def = r, keyLabel = key, fade = fade, look = look, stroke = stroke, apply = apply, tweens = {} }
end

local function setRow(row, opacity, on)
	for _, tw in ipairs(row.tweens) do
		tw:Cancel()
	end
	row.look.bg = on and 0.38 or 0.5
	row.look.ring = on and 0 or 0.82
	row.stroke.Thickness = on and 1.2 or 1
	local tw = TweenService:Create(row.fade, FADE, { Value = opacity })
	row.tweens = { tw }
	tw:Play()
	row.apply()
end

local jumping = false
local flags = { throwUntil = 0, free = false }
local function refresh()
	local active
	if os.clock() < flags.throwUntil then
		active = "Throw"
	elseif jumping then
		active = "Jump"
	elseif player:GetAttribute("Sprinting") == true then
		active = "Sprint"
	elseif player:GetAttribute("Crouching") == true then
		active = "Crouch"
	end
	for name, row in pairs(rows) do
		local me = active == name or (name == "Unlock" and flags.free)
		setRow(row, me and 1 or (active and 0.5 or 0.85), me)
	end
end
player:GetAttributeChangedSignal("Sprinting"):Connect(refresh)
player:GetAttributeChangedSignal("Crouching"):Connect(refresh)
local function watchJump(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	humanoid.StateChanged:Connect(function(_, new)
		local was = jumping
		if new == Enum.HumanoidStateType.Jumping then
			jumping = true
		elseif new ~= Enum.HumanoidStateType.Freefall then
			jumping = false
		end
		if jumping ~= was then
			refresh()
		end
	end)
end
player.CharacterAdded:Connect(function(character)
	jumping = false
	refresh()
	watchJump(character)
end)
if player.Character then
	task.spawn(watchJump, player.Character)
end

local KEY_NAMES = { LeftShift = "Shift", RightShift = "Shift", LeftControl = "Ctrl", RightControl = "Ctrl", LeftAlt = "Alt", RightAlt = "Alt", Return = "Enter", CapsLock = "Caps" }
local function refreshKeys()
	for name, row in pairs(rows) do
		local bound = HorizonSettings.bind(name)
		if bound then
			row.keyLabel.Text = KEY_NAMES[bound.Name] or bound.Name
		end
	end
end

local function resize()
	local vp = gui.AbsoluteSize
	if vp.X <= 0 or vp.Y <= 0 then
		return
	end
	local s = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.75, 2.5)
	rootScale.Scale = s
	root.Position = UDim2.new(1, -28 * s, 1, -26 * s)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)

local function isPC()
	local ok, pref = pcall(function()
		return UserInputService.PreferredInput
	end)
	if ok and pref then
		return pref == Enum.PreferredInput.KeyboardAndMouse
	end
	return UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled
end
local function inventoryOpen()
	local inv = playerGui:FindFirstChild("HorizonInventoryUI")
	local unlock = inv and inv:FindFirstChild("MouseUnlock")
	return unlock ~= nil and unlock.Visible and inv.Enabled
end
local function updateEnabled()
	local buildUI = playerGui:FindFirstChild("HorizonBuildUI")
	local stage = buildUI and buildUI:FindFirstChild("Stage")
	local buildKeys = stage and stage:FindFirstChild("BuildKeys")
	local building = buildKeys ~= nil and buildKeys.Visible and buildUI.Enabled
	gui.Enabled = (FORCE_SHOW or isPC()) and HorizonSettings.get("hidehud") ~= true and not inventoryOpen()
end
local function watchInventory(inv)
	task.spawn(function()
		local unlock = inv:WaitForChild("MouseUnlock", 10)
		if unlock then
			unlock:GetPropertyChangedSignal("Visible"):Connect(updateEnabled)
			updateEnabled()
		end
	end)
end
local function watchBuildKeys(buildUI)
	task.spawn(function()
		local stage = buildUI:WaitForChild("Stage", 10)
		local buildKeys = stage and stage:WaitForChild("BuildKeys", 10)
		if buildKeys then
			buildKeys:GetPropertyChangedSignal("Visible"):Connect(updateEnabled)
			updateEnabled()
		end
	end)
end
playerGui.ChildAdded:Connect(function(child)
	if child.Name == "HorizonBuildUI" then
		watchBuildKeys(child)
	elseif child.Name == "HorizonInventoryUI" then
		watchInventory(child)
	end
end)
if playerGui:FindFirstChild("HorizonInventoryUI") then
	watchInventory(playerGui.HorizonInventoryUI)
end
if playerGui:FindFirstChild("HorizonBuildUI") then
	watchBuildKeys(playerGui.HorizonBuildUI)
end
pcall(function()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateEnabled)
end)

HorizonSettings.Changed:Connect(function(changedKey)
	if changedKey == "binds" then
		refreshKeys()
	elseif changedKey == "hidehud" then
		updateEnabled()
	end
end)

local freeGui = Instance.new("ScreenGui")
freeGui.Name = "HorizonMouseFree"
freeGui.ResetOnSpawn = false
freeGui.Parent = playerGui
local freeButton = Instance.new("TextButton")
freeButton.Name = "MouseUnlock"
freeButton.Size = UDim2.fromOffset(0, 0)
freeButton.BackgroundTransparency = 1
freeButton.Text = ""
freeButton.Modal = true
freeButton.Visible = false
freeButton.Parent = freeGui
UserInputService.InputBegan:Connect(function(input, processed)
	if flags.free and not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
		for _, o in playerGui:GetGuiObjectsAtPosition(input.Position.X, input.Position.Y) do
			if o:IsA("GuiButton") or o:IsA("TextBox") then
				return
			end
		end
		flags.free = false
		freeButton.Visible = false
		refresh()
		return
	end
	if processed or input.UserInputType ~= Enum.UserInputType.Keyboard or UserInputService:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == (HorizonSettings.bind("Unlock") or Enum.KeyCode.M) then
		flags.free = not flags.free
		freeButton.Visible = flags.free
		refresh()
	elseif input.KeyCode == (HorizonSettings.bind("Throw") or Enum.KeyCode.Q) and not inventoryOpen() then
		flags.throwUntil = os.clock() + 0.35
		refresh()
		task.delay(0.36, refresh)
	end
end)

refreshKeys()
updateEnabled()
resize()
refresh()
