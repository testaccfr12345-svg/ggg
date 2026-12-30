local Players = game:GetService("Players")

local DAY = 13
local ICON = "rbxassetid://99539847280229"
local ROW = UDim2.fromOffset(0, 29)
local DESIGN = Vector2.new(896, 414)

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local gui = playerGui:FindFirstChild("HorizonClockHUD")
if not gui then
	gui = game:GetService("StarterGui"):WaitForChild("HorizonClockHUD"):Clone()
	gui.Parent = playerGui
end
local stage = gui:WaitForChild("Stage")
local clock = stage:WaitForChild("Clock")

local function fitScreen()
	local size = gui.AbsoluteSize
	if size.X < 1 or size.Y < 1 then
		return
	end
	local scale = math.min(size.X / DESIGN.X, size.Y / DESIGN.Y)
	stage.UIScale.Scale = scale
	stage.Size = UDim2.fromOffset(size.X / scale, size.Y / scale)
end
fitScreen()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitScreen)

local temp = clock:WaitForChild("Temperature")
local tempIcon = clock:WaitForChild("TempIcon")
local tempHaze = clock:WaitForChild("TempHaze")

while not string.find(temp.Text, "%d") do
	task.wait(0.1)
end

local haze = tempHaze:Clone()
haze.Name = "DayHaze"
haze.Position = tempHaze.Position + ROW + UDim2.fromOffset(-14, 0)
haze.Size = tempHaze.Size + UDim2.fromOffset(28, 0)
haze.Parent = clock

local label = temp:Clone()
label.Name = "Day"
label.Text = "Day " .. DAY
label.TextColor3 = Color3.fromRGB(237, 232, 220)
label.Position = temp.Position + ROW
label.Parent = clock

local icon = tempIcon:WaitForChild("Icon"):Clone()
icon.Name = "DayIcon"
icon.Image = ICON
icon.ImageColor3 = Color3.new(1, 1, 1)
icon.ImageTransparency = 0
icon.Size = UDim2.fromOffset(25, 25)
icon.Position = tempIcon.Position + ROW
icon.Parent = clock
