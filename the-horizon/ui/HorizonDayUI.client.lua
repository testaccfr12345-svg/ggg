local Players = game:GetService("Players")

local DAY = 13
local ICON = "rbxassetid://99539847280229"
local ROW = UDim2.fromOffset(0, 29)

local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("HorizonClockHUD")
local clock = gui:FindFirstChild("Clock", true)
while not clock do
	task.wait(0.1)
	clock = gui:FindFirstChild("Clock", true)
end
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
