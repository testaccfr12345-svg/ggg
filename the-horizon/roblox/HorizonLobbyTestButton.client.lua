local Players = game:GetService("Players")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local playerScripts = player:WaitForChild("PlayerScripts")

local function openLobby()
	local lobby = playerScripts:FindFirstChild("HorizonLobbyUI")
	if not lobby or lobby.Enabled then
		return
	end
	for _, g in ipairs(playerGui:GetChildren()) do
		if g:IsA("ScreenGui") and g.Enabled then
			g.Enabled = false
		end
	end
	lobby.Enabled = true
end

local menu = playerGui:WaitForChild("HorizonTestMenu", 30)
local list = menu and menu:WaitForChild("TestList", 30)
if list then
	local b = Instance.new("TextButton")
	b.Name = "Lobby"
	b.LayoutOrder = 17
	b.BackgroundColor3 = Color3.fromRGB(16, 21, 19)
	b.BackgroundTransparency = 0.4
	b.BorderSizePixel = 0
	b.AutoButtonColor = false
	b.FontFace = Font.fromEnum(Enum.Font.PatrickHand)
	b.TextSize = 22
	b.TextColor3 = Color3.fromRGB(237, 232, 220)
	b.Text = "Lobby"
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = b
	b.Parent = list
	b.Activated:Connect(openLobby)
end
