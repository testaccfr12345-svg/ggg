local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local COLORS = {
	Color3.fromRGB(233, 185, 73),
	Color3.fromRGB(110, 200, 245),
	Color3.fromRGB(240, 110, 110),
	Color3.fromRGB(130, 220, 120),
	Color3.fromRGB(200, 140, 240),
	Color3.fromRGB(245, 160, 80),
	Color3.fromRGB(240, 240, 240),
	Color3.fromRGB(90, 220, 200),
	Color3.fromRGB(245, 130, 200),
}
local FONT = Font.fromEnum(Enum.Font.GothamBold)
local EDGE = 46

local gui = Instance.new("ScreenGui")
gui.Name = "PlayerFinder"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 50
gui.Enabled = false
gui.Parent = playerGui

local banner = Instance.new("TextLabel")
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, 64)
banner.Size = UDim2.fromOffset(260, 22)
banner.BackgroundTransparency = 1
banner.FontFace = FONT
banner.TextSize = 15
banner.TextColor3 = Color3.fromRGB(237, 232, 220)
banner.TextStrokeTransparency = 0.4
banner.Text = "Showing players - press 0 to hide"
banner.Parent = gui

local folder = Instance.new("Folder")
folder.Name = "PlayerFinderMarks"
local on = false
local marks = {}

local function label(parent, size)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = FONT
	l.TextSize = size
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.2
	l.Parent = parent
	return l
end

local function make(other, color)
	local anchor = Instance.new("Part")
	anchor.Name = other.Name
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.CastShadow = true, false, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Parent = folder
	local board = Instance.new("BillboardGui")
	board.AlwaysOnTop = true
	board.LightInfluence = 0
	board.MaxDistance = math.huge
	board.Size = UDim2.fromOffset(220, 44)
	board.StudsOffsetWorldSpace = Vector3.new(0, 3.6, 0)
	board.Adornee = anchor
	board.Parent = anchor
	local name = label(board, 16)
	name.Size = UDim2.new(1, 0, 0, 20)
	name.TextColor3 = color
	name.Text = other.DisplayName
	local dist = label(board, 13)
	dist.Position = UDim2.fromOffset(0, 20)
	dist.Size = UDim2.new(1, 0, 0, 16)
	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0)
	dot.Position = UDim2.new(0.5, 0, 0, 38)
	dot.Size = UDim2.fromOffset(6, 6)
	dot.BackgroundColor3 = color
	dot.BorderSizePixel = 0
	Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
	dot.Parent = board
	local edge = Instance.new("Frame")
	edge.AnchorPoint = Vector2.new(0.5, 0.5)
	edge.Size = UDim2.fromOffset(150, 40)
	edge.BackgroundTransparency = 1
	edge.Visible = false
	edge.Parent = gui
	local arrow = Instance.new("Frame")
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Position = UDim2.fromScale(0.5, 0.5)
	arrow.Size = UDim2.fromOffset(28, 28)
	arrow.BackgroundTransparency = 1
	arrow.Parent = edge
	local tip = label(arrow, 26)
	tip.Size = UDim2.fromScale(1, 1)
	tip.Text = "▲"
	tip.TextColor3 = color
	local edgeText = label(edge, 13)
	edgeText.AnchorPoint = Vector2.new(0.5, 0.5)
	edgeText.Size = UDim2.fromOffset(150, 16)
	edgeText.TextColor3 = color
	local hl = Instance.new("Highlight")
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.FillColor = color
	hl.FillTransparency = 0.7
	hl.OutlineColor = color
	hl.OutlineTransparency = 0
	return { anchor = anchor, dist = dist, edge = edge, arrow = arrow, edgeText = edgeText, hl = hl, color = color }
end

local function drop(other)
	local m = marks[other]
	if m then
		m.anchor:Destroy()
		m.edge:Destroy()
		m.hl:Destroy()
		marks[other] = nil
	end
end

local function setOn(v)
	on = v
	gui.Enabled = v
	folder.Parent = v and workspace or nil
	if not v then
		for other in pairs(marks) do
			drop(other)
		end
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or UserInputService:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == Enum.KeyCode.Zero or input.KeyCode == Enum.KeyCode.KeypadZero then
		setOn(not on)
	end
end)
Players.PlayerRemoving:Connect(drop)

RunService.RenderStepped:Connect(function()
	if not on then
		return
	end
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local from = myRoot and myRoot.Position or camera.CFrame.Position
	local vp = camera.ViewportSize
	local centre = vp / 2
	local i = 0
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			i += 1
			local character = other.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local pos = root and root.Position or other:GetAttribute("FindAt")
			if typeof(pos) ~= "Vector3" then
				drop(other)
				continue
			end
			local m = marks[other]
			if not m then
				m = make(other, COLORS[(i - 1) % #COLORS + 1])
				marks[other] = m
			end
			m.anchor.CFrame = CFrame.new(pos)
			if m.hl.Adornee ~= character then
				m.hl.Adornee = character
				m.hl.Parent = character and folder or nil
			end
			local d = math.floor((pos - from).Magnitude + 0.5)
			m.dist.Text = d .. " studs"
			local sp = camera:WorldToViewportPoint(pos + Vector3.new(0, 3.6, 0))
			local inView = sp.Z > 0 and sp.X >= 0 and sp.X <= vp.X and sp.Y >= 0 and sp.Y <= vp.Y
			m.edge.Visible = not inView
			if not inView then
				local dir = Vector2.new(sp.X, sp.Y) - centre
				if sp.Z < 0 then
					dir = -dir
				end
				if dir.Magnitude < 1 then
					dir = Vector2.new(0, -1)
				end
				dir = dir.Unit
				local hx, hy = centre.X - EDGE, centre.Y - EDGE
				local k = math.min(math.abs(dir.X) > 1e-3 and hx / math.abs(dir.X) or math.huge, math.abs(dir.Y) > 1e-3 and hy / math.abs(dir.Y) or math.huge)
				local at = centre + dir * k
				m.edge.Position = UDim2.fromOffset(at.X, at.Y)
				m.arrow.Rotation = math.deg(math.atan2(dir.Y, dir.X)) + 90
				m.edgeText.Position = UDim2.new(0.5, -dir.X * 34, 0.5, -dir.Y * 26)
				m.edgeText.Text = other.DisplayName .. " " .. d
			end
		end
	end
end)
