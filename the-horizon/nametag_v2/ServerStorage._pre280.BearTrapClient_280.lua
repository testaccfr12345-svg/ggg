-- BearTrapClient (LocalScript, StarterPlayerScripts) - 2026-12-10, UPDATE 280
-- Caught in a bear trap (character attribute Trapped, BearTrapServer): a panel shows how to get out - look down at the
-- trap and hold E (or hold the panel on a touch screen) for FREE_TIME s; the bar fills while you hold, and drains if
-- you let go or look up. Prompts (E) are off while caught.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("BearTrap")

local FREE_TIME = 4
local LOOK_DOWN = -0.5
local FONT = Font.fromEnum(Enum.Font.PatrickHand)
local LOOK = {
	Yellow = Color3.fromRGB(233, 185, 73),
	Cream = Color3.fromRGB(237, 232, 220),
	Panel = Color3.fromRGB(16, 21, 19),
	Fill = Color3.fromRGB(78, 140, 134),
}

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local gui = new("ScreenGui", { Name = "BearTrapUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6, Enabled = true }, player:WaitForChild("PlayerGui"))
local group = new("CanvasGroup", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.64, 0),
	Size = UDim2.fromOffset(330, 92),
	BackgroundColor3 = LOOK.Panel,
	BackgroundTransparency = 0.18,
	GroupTransparency = 1,
	Visible = false,
	Active = true,
}, gui)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, group)
local stroke = new("UIStroke", { Color = LOOK.Yellow, Thickness = 1.5, Transparency = 0.55, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, group)
local scale = new("UIScale", { Scale = 0.85 }, group)
new("TextLabel", {
	Position = UDim2.fromOffset(0, 8),
	Size = UDim2.new(1, 0, 0, 26),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextSize = 26,
	TextColor3 = LOOK.Yellow,
	Text = "Caught in a bear trap!",
}, group)
local hint = new("TextLabel", {
	Position = UDim2.fromOffset(0, 36),
	Size = UDim2.new(1, 0, 0, 22),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextSize = 21,
	TextColor3 = LOOK.Cream,
	RichText = true,
	Text = "",
}, group)
local track = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 68),
	Size = UDim2.new(1, -44, 0, 10),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.45,
	BorderSizePixel = 0,
}, group)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = LOOK.Fill, BorderSizePixel = 0 }, track)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
new("UIGradient", {
	Rotation = 90,
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.35) }),
}, fill)

local shown = false
local holding = false
local touchHeld = false
local sent = false
local startAt = 0
local progress = 0
local promptsWere = nil
local hintKey = nil

local function setHint(key, text)
	if hintKey ~= key then
		hintKey = key
		hint.Text = text
	end
end

local function show(on)
	if on == shown then
		return
	end
	shown = on
	local info = TweenInfo.new(on and 0.28 or 0.22, on and Enum.EasingStyle.Back or Enum.EasingStyle.Quad, on and Enum.EasingDirection.Out or Enum.EasingDirection.In)
	if on then
		group.Visible = true
		scale.Scale = 0.85
		promptsWere = ProximityPromptService.Enabled
		ProximityPromptService.Enabled = false
	else
		if promptsWere ~= nil then
			ProximityPromptService.Enabled = promptsWere
			promptsWere = nil
		end
	end
	TweenService:Create(group, info, { GroupTransparency = on and 0 or 1 }):Play()
	local tw = TweenService:Create(scale, info, { Scale = on and 1 or 0.9 })
	tw:Play()
	if not on then
		tw.Completed:Connect(function()
			if not shown then
				group.Visible = false
			end
		end)
	end
end

group.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		touchHeld = true
	end
end)
group.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		touchHeld = false
	end
end)

RunService.RenderStepped:Connect(function(dt)
	local character = player.Character
	local trapped = character and character:GetAttribute("Trapped") == true
	show(trapped)
	if not trapped then
		if holding then
			holding = false
		end
		sent = false
		touchHeld = false
		progress = 0
		fill.Size = UDim2.fromScale(0, 1)
		return
	end
	local camera = workspace.CurrentCamera
	local down = camera and camera.CFrame.LookVector.Y < LOOK_DOWN
	local key = UserInputService:IsKeyDown(Enum.KeyCode.E) and UserInputService:GetFocusedTextBox() == nil
	local want = down and (key or touchHeld)
	if want and not holding then
		holding = true
		sent = false
		progress = 0
		startAt = os.clock()
		remote:FireServer("hold")
	elseif not want and holding then
		holding = false
		sent = false
		remote:FireServer("stop")
	end
	if holding then
		progress = math.min(1, (os.clock() - startAt) / FREE_TIME)
	else
		progress = math.max(0, progress - dt * 1.5)
	end
	if holding and progress >= 1 and not sent then
		sent = true
		remote:FireServer("free")
	end
	fill.Size = UDim2.fromScale(progress, 1)
	fill.BackgroundColor3 = LOOK.Fill:Lerp(LOOK.Yellow, progress * progress)
	stroke.Transparency = holding and 0.2 or 0.55
	if not down then
		setHint("look", "Look down at the trap")
	elseif holding then
		setHint("hold", "Prying the jaws open...")
	else
		setHint("key", UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and "Hold here to free yourself" or "Hold <font color=\"#E9B949\">E</font> to free yourself")
	end
end)
