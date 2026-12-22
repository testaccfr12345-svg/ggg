-- TEMP (user 2026-12-22): buttons at the top to try the crosshair styles and sizes in the game. Remove when he has picked one.
local Cross = require(game:GetService("ReplicatedStorage"):WaitForChild("Crosshair"))
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "CrosshairTest", false, 60
gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local row = Instance.new("Frame")
row.AnchorPoint, row.Position, row.Size, row.BackgroundTransparency = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 4), UDim2.fromOffset(326, 34), 1
row.Parent = gui
local function button(x, w, text, tap)
	local b = Instance.new("TextButton")
	b.Position, b.Size = UDim2.fromOffset(x, 0), UDim2.fromOffset(w, 34)
	b.BackgroundColor3, b.BackgroundTransparency, b.BorderSizePixel = Color3.fromRGB(18, 18, 20), 0.35, 0
	b.TextColor3, b.Font, b.TextSize, b.Text = Color3.new(1, 1, 1), Enum.Font.GothamMedium, 15, text
	local c = Instance.new("UICorner")
	c.CornerRadius, c.Parent = UDim.new(0, 6), b
	b.Activated:Connect(tap)
	b.Parent = row
	return b
end
local name
local SIZES = { { "S", 0.8 }, { "M", 1 }, { "L", 1.3 } }
local size = 2
local function go(step)
	Cross.style = (Cross.style - 1 + step) % #Cross.names + 1
	name.Text = Cross.style .. " / " .. #Cross.names .. "   " .. Cross.names[Cross.style]
end
button(0, 44, "<", function() go(-1) end)
name = button(48, 150, "", function() go(1) end)
button(202, 44, ">", function() go(1) end)
local s
s = button(254, 72, "SIZE M", function()
	size = size % #SIZES + 1
	Cross.scale = SIZES[size][2]
	s.Text = "SIZE " .. SIZES[size][1]
end)
go(0)
