local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer
if not UIS.TouchEnabled then return end
local pg = player:WaitForChild("PlayerGui")

local WHITE = Color3.new(1, 1, 1)

local gui = Instance.new("ScreenGui")
gui.Name = "TouchButtons"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Parent = pg

local function bar(parent, size, pos, rot, color, trans)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = size
	f.Position = pos
	f.Rotation = rot or 0
	f.BackgroundColor3 = color or WHITE
	f.BackgroundTransparency = trans or 0
	f.BorderSizePixel = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	f.Parent = parent
	return f
end

local function button(name)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.AutoButtonColor = false
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.BackgroundColor3 = Color3.new(0, 0, 0)
	b.BackgroundTransparency = 0.55
	b.Active = true
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = b
	local s = Instance.new("UIStroke")
	s.Color = WHITE
	s.Thickness = 2
	s.Transparency = 0.45
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = b
	local sc = Instance.new("UIScale")
	sc.Parent = b
	b.Parent = gui
	return b, s, sc
end

local punch, punchStroke, punchScale = button("Punch")
bar(punch, UDim2.fromScale(0.42, 0.24), UDim2.fromScale(0.5, 0.6))
for i = 0, 3 do
	bar(punch, UDim2.fromScale(0.1, 0.17), UDim2.fromScale(0.335 + i * 0.11, 0.43))
end
bar(punch, UDim2.fromScale(0.24, 0.05), UDim2.fromScale(0.45, 0.55), 0, Color3.new(0, 0, 0), 0.55)

local crouch, crouchStroke = button("Crouch")
bar(crouch, UDim2.fromScale(0.3, 0.08), UDim2.fromScale(0.385, 0.42), 40)
bar(crouch, UDim2.fromScale(0.3, 0.08), UDim2.fromScale(0.615, 0.42), -40)
bar(crouch, UDim2.fromScale(0.46, 0.07), UDim2.fromScale(0.5, 0.66))

local sprint, sprintStroke = button("Sprint")
for _, y in ipairs({ 0.4, 0.62 }) do
	bar(sprint, UDim2.fromScale(0.28, 0.08), UDim2.fromScale(0.395, y), -40)
	bar(sprint, UDim2.fromScale(0.28, 0.08), UDim2.fromScale(0.605, y), 40)
end

local jump
local function layout()
	local tg = pg:FindFirstChild("TouchGui")
	jump = jump or (tg and tg:FindFirstChild("JumpButton", true))
	if not jump then return end
	gui.IgnoreGuiInset = tg.IgnoreGuiInset
	local J = jump.AbsoluteSize.X
	local jc = jump.AbsolutePosition + jump.AbsoluteSize / 2
	punch.Size = UDim2.fromOffset(J * 1.15, J * 1.15)
	punch.Position = UDim2.fromOffset(jc.X - J * 1.3, jc.Y - J * 0.5)
	crouch.Size = UDim2.fromOffset(J * 0.8, J * 0.8)
	crouch.Position = UDim2.fromOffset(jc.X, jc.Y - J * 1.2)
	sprint.Size = UDim2.fromOffset(J * 0.8, J * 0.8)
	sprint.Position = UDim2.fromOffset(jc.X - J * 1.45, jc.Y - J * 1.65)
end

local function press(b, scale, down)
	b.BackgroundTransparency = down and 0.35 or 0.55
	if scale then scale.Scale = down and 0.92 or 1 end
end

local punchInput
punch.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.Touch or punchInput then return end
	punchInput = input
	press(punch, punchScale, true)
	player:SetAttribute("PunchHeld", true)
end)

UIS.TouchEnded:Connect(function(input)
	if input == punchInput then
		punchInput = nil
		press(punch, punchScale, false)
		player:SetAttribute("PunchHeld", false)
	end
end)

local function showCrouch()
	local on = player:GetAttribute("Crouch") == true
	crouch.BackgroundTransparency = on and 0.3 or 0.55
	crouchStroke.Transparency = on and 0 or 0.45
end

crouch.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.Touch then return end
	player:SetAttribute("Crouch", not (player:GetAttribute("Crouch") == true))
end)

player:GetAttributeChangedSignal("Crouch"):Connect(showCrouch)
showCrouch()

local function showSprint()
	local on = player:GetAttribute("Sprint") == true
	sprint.BackgroundTransparency = on and 0.3 or 0.55
	sprintStroke.Transparency = on and 0 or 0.45
end

sprint.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.Touch then return end
	local on = not (player:GetAttribute("Sprint") == true)
	if on then player:SetAttribute("Crouch", false) end
	player:SetAttribute("Sprint", on)
end)

player:GetAttributeChangedSignal("Sprint"):Connect(showSprint)
showSprint()

task.spawn(function()
	while not jump do
		layout()
		task.wait(0.5)
	end
	jump:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
	jump:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
end)
