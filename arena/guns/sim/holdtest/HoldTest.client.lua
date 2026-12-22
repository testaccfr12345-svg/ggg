-- TEMP: switch between the old hold and the two new ones while playing. Delete after the pick
local player = game:GetService("Players").LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "HoldTest", false, 50
local row = Instance.new("Frame")
row.AnchorPoint, row.Position, row.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 6), UDim2.fromOffset(222, 38)
row.BackgroundTransparency = 1
row.Parent = gui
local list = Instance.new("UIListLayout")
list.FillDirection, list.Padding, list.SortOrder = Enum.FillDirection.Horizontal, UDim.new(0, 6), Enum.SortOrder.LayoutOrder
list.HorizontalAlignment = Enum.HorizontalAlignment.Center
list.Parent = row
local all = {}
local function pick(name)
	_G.HoldPick = name
	for n, b in all do
		local on = n == name
		b.BackgroundColor3 = on and Color3.fromRGB(216, 69, 42) or Color3.fromRGB(28, 32, 28)
		b.BackgroundTransparency = on and 0 or 0.4
	end
end
for i, name in ipairs({ "NOW", "A", "B" }) do
	local b = Instance.new("TextButton")
	b.Size, b.LayoutOrder, b.AutoButtonColor = UDim2.fromOffset(70, 38), i, false
	b.Text, b.TextSize, b.TextColor3 = name == "NOW" and "OLD" or name, 18, Color3.new(1, 1, 1)
	b.FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.SemiBold)
	b.BorderSizePixel = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = b
	b.Parent = row
	b.Activated:Connect(function()
		pick(name)
	end)
	all[name] = b
end
gui.Parent = player:WaitForChild("PlayerGui")
pick("A")
