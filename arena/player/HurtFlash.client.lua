local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerHit = RS:WaitForChild("PlayerHit")

local RED = Color3.fromRGB(150, 12, 10)

local gui = Instance.new("ScreenGui")
gui.Name = "HurtFlash"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 3
gui.Parent = player:WaitForChild("PlayerGui")

local edges = {}
local function edge(size, pos, rot)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = RED
	f.BackgroundTransparency = 1
	f.Size = size
	f.Position = pos
	local g = Instance.new("UIGradient")
	g.Rotation = rot
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	g.Parent = f
	f.Parent = gui
	table.insert(edges, f)
end
edge(UDim2.fromScale(1, 0.28), UDim2.fromScale(0, 0), 90)
edge(UDim2.fromScale(1, 0.28), UDim2.fromScale(0, 0.72), -90)
edge(UDim2.fromScale(0.2, 1), UDim2.fromScale(0, 0), 0)
edge(UDim2.fromScale(0.2, 1), UDim2.fromScale(0.8, 0), 180)

local amount = 0

playerHit.OnClientEvent:Connect(function()
	amount = math.min(1, amount + 0.75)
end)

RunService.RenderStepped:Connect(function(dt)
	if amount <= 0 then return end
	amount = math.max(0, amount - dt * 1.8)
	local t = 1 - amount * 0.55
	for _, f in ipairs(edges) do f.BackgroundTransparency = t end
end)
