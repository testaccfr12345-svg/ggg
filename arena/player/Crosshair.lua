-- THE HIT: crosshair (client only, ReplicatedStorage). Picked by the user on 2026-12-22: four lines and a dot, a ring for the shotgun, no hit mark.
-- The gun in the hand calls show() every frame with its real spread, so the lines always show where the bullets can go.
-- When nobody calls it, it is gone.
local Crosshair = {}

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local player = game:GetService("Players").LocalPlayer

local LINE, THICK, DOT, RING = 7, 2, 3, 1.6 -- sizes on a phone, bigger screens get bigger ones
local GAP_MIN, GAP_MORE = 5, 2 -- the lines never touch the dot, and leave a little air around the spread
local WHITE, EDGE = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local WHITE_T, EDGE_T = 0.04, 0.53

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "Crosshair", false, 1
gui.ScreenInsets = Enum.ScreenInsets.None -- its middle is the middle of the 3D picture, notch or not
gui.Enabled = false
local middle = Instance.new("Frame")
middle.Name, middle.BackgroundTransparency, middle.Size = "Middle", 1, UDim2.fromOffset(0, 0)
middle.Parent = gui

local function box(parent, round)
	local edge, core = Instance.new("Frame"), Instance.new("Frame")
	edge.AnchorPoint, core.AnchorPoint = Vector2.new(0.5, 0.5), Vector2.new(0.5, 0.5)
	core.Position = UDim2.fromScale(0.5, 0.5)
	edge.BackgroundColor3, edge.BackgroundTransparency, edge.BorderSizePixel = EDGE, EDGE_T, 0
	core.BackgroundColor3, core.BackgroundTransparency, core.BorderSizePixel = WHITE, WHITE_T, 0
	if round then
		for _, f in ipairs({ edge, core }) do
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0.5, 0)
			c.Parent = f
		end
	end
	core.Parent = edge
	edge.Parent = parent
	return function(x, y, w, h)
		edge.Position, edge.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w + 2, h + 2)
		core.Size = UDim2.fromOffset(w, h)
	end
end
local dot = box(middle, true)
local cross = Instance.new("Frame")
cross.Name, cross.BackgroundTransparency, cross.Size = "Cross", 1, UDim2.fromOffset(0, 0)
cross.Parent = middle
local lines = { box(cross), box(cross), box(cross), box(cross) }

-- ring in four pieces: each corner shows only its own part of the circle, that makes the gaps without a picture
local ring = Instance.new("Frame")
ring.Name, ring.BackgroundTransparency, ring.Size, ring.Visible = "Ring", 1, UDim2.fromOffset(0, 0), false
ring.Parent = middle
local OPEN = math.sin(math.rad(20)) -- half of a gap
local arcs = {}
for _, s in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
	local clip = Instance.new("Frame")
	clip.BackgroundTransparency, clip.ClipsDescendants = 1, true
	clip.AnchorPoint = Vector2.new(s[1] < 0 and 1 or 0, s[2] < 0 and 1 or 0)
	clip.Parent = ring
	local a = { x = s[1], y = s[2], clip = clip, rings = {} }
	for i = 1, 2 do -- dark edge below, white on top
		local c = Instance.new("Frame")
		c.AnchorPoint, c.BackgroundTransparency = Vector2.new(0.5, 0.5), 1
		local k = Instance.new("UICorner")
		k.CornerRadius = UDim.new(0.5, 0)
		k.Parent = c
		local line = Instance.new("UIStroke")
		line.Color, line.Transparency = i == 1 and EDGE or WHITE, i == 1 and EDGE_T or WHITE_T
		line.Parent = c
		c.Parent = clip
		a.rings[i] = { frame = c, line = line }
	end
	arcs[#arcs + 1] = a
end
gui.Parent = player:WaitForChild("PlayerGui")

local want -- what the gun asked for in this frame: kind, half angle of the spread in degrees, where the bullet goes
local open, drawn, scaleNow = nil, nil, 0
-- every frame from the gun in the hand. kind = "lines" or "ring", degrees = from the middle to the edge of the spread, aim = CFrame the shot would take
function Crosshair.show(kind, degrees, aim)
	want = want or {}
	want.kind, want.degrees, want.aim, want.now = kind, degrees, aim, true
end

local function draw(kind, r, k)
	local t = math.floor(THICK * k + 0.5)
	if kind == "ring" then
		local d, m = 2 * r, RING * k + 3
		for _, a in ipairs(arcs) do
			local from, to = OPEN * r, r + m
			a.clip.Position = UDim2.fromOffset(a.x * from, a.y * from)
			a.clip.Size = UDim2.fromOffset(to - from, to - from)
			for i, c in ipairs(a.rings) do
				c.frame.Size = UDim2.fromOffset(d, d)
				c.frame.Position = UDim2.new(a.x < 0 and 1 or 0, -a.x * from, a.y < 0 and 1 or 0, -a.y * from)
				c.line.Thickness = i == 1 and RING * k + 1 or RING * k
			end
		end
	else
		local n = math.floor(LINE * k + 0.5)
		local o = r + n / 2
		lines[1](-o, 0, n, t)
		lines[2](o, 0, n, t)
		lines[3](0, -o, t, n)
		lines[4](0, o, t, n)
	end
end

RunService:BindToRenderStep("Crosshair", Enum.RenderPriority.Camera.Value + 5, function(dt)
	if not (want and want.now) then
		if gui.Enabled then
			gui.Enabled, open = false, nil
			UserInputService.MouseIconEnabled = true
		end
		return
	end
	want.now = false
	local camera = workspace.CurrentCamera
	local view = camera.ViewportSize
	local k = math.clamp(view.Y / 480, 1, 2.4)
	local goal = view.Y / 2 * math.tan(math.rad(want.degrees)) / math.tan(math.rad(camera.FieldOfView / 2))
	if want.kind ~= "ring" then
		goal = math.max(GAP_MIN * k, goal + GAP_MORE * k)
	end
	open = open and open + (goal - open) * (1 - math.exp(-dt * (goal > open and 40 or 13))) or goal -- jumps open with the shot, closes slower
	local at = camera:WorldToViewportPoint(camera.CFrame.Position + want.aim.LookVector * 500) -- the shake of the view does not move the aim, so the crosshair stays on it
	middle.Position = UDim2.fromOffset(math.floor(at.X + 0.5), math.floor(at.Y + 0.5))
	local r = math.floor(open + 0.5)
	if r ~= drawn or k ~= scaleNow or ring.Visible ~= (want.kind == "ring") then
		drawn, scaleNow = r, k
		ring.Visible, cross.Visible = want.kind == "ring", want.kind ~= "ring"
		local d = math.floor(DOT * k + 0.5)
		dot(0, 0, d, d)
		draw(want.kind, r, k)
	end
	if not gui.Enabled then
		gui.Enabled = true
		UserInputService.MouseIconEnabled = false -- one mark in the middle is enough on a computer
	end
end)

return Crosshair
