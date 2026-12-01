local Players = game:GetService("Players")

local SHOW_TEST_BUTTONS = true

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local FishingUI = require(script:WaitForChild("FishingUI"))

FishingUI.OnResult = function(caught) end

if SHOW_TEST_BUTTONS then
	local old = playerGui:FindFirstChild("HorizonFishingTest")
	if old then
		old:Destroy()
	end
	local testGui = Instance.new("ScreenGui")
	testGui.Name = "HorizonFishingTest"
	testGui.ResetOnSpawn = false
	testGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	testGui.DisplayOrder = 12
	testGui.Parent = playerGui
	local button = Instance.new("TextButton")
	button.Name = "Cast"
	button.AnchorPoint = Vector2.new(0, 0.5)
	button.Position = UDim2.new(0, 16, 0.5, 0)
	button.Size = UDim2.fromOffset(90, 36)
	button.BackgroundColor3 = Color3.fromRGB(16, 21, 19)
	button.BackgroundTransparency = 0.4
	button.AutoButtonColor = false
	button.FontFace = Font.fromEnum(Enum.Font.PatrickHand)
	button.TextSize = 22
	button.TextColor3 = Color3.fromRGB(237, 232, 220)
	button.Text = "Cast"
	button.Parent = testGui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = button
	button.Activated:Connect(function()
		if FishingUI.IsActive() then
			FishingUI.Cancel()
			return
		end
		FishingUI.SetCatch("Raw Fish", "rbxassetid://0")
		FishingUI.StartWaiting()
	end)
end
