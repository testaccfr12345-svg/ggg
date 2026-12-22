-- THE HIT: crosshair (client only, ReplicatedStorage). No hit mark (user, 2026-12-22).
-- The gun in the hand calls show() every frame with its real spread. When nobody calls it, it is gone.
-- Calm for the eye: it stays in the exact middle (the bullets go to the middle of what the player sees), it glides instead of jumping
-- with every shot, and its lines move in parts of a pixel. While the player cannot shoot it fades back.
local Crosshair = { style = 1, scale = 1, gap = 0 } -- style and scale may be changed any time, gap = what is drawn right now (pixels)

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local player = game:GetService("Players").LocalPlayer

local WHITE, EDGE = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local WHITE_A, EDGE_A = 0.95, 0.42 -- how solid the white and its thin dark edge are

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "Crosshair", false, 1
gui.ScreenInsets = Enum.ScreenInsets.None -- its middle is the middle of the 3D picture, notch or not
gui.Enabled = false
local function group(name) -- everything hangs on the middle of the screen
	local f = Instance.new("Frame")
	f.Name, f.BackgroundTransparency, f.Visible = name, 1, false
	f.Position, f.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(0, 0)
	f.Parent = gui
	return f
end
local function plain(parent, colour)
	local f = Instance.new("Frame")
	f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = colour, 1, 0
	f.Parent = parent
	return f
end
local function round(f)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	return f
end

-- ===== pieces. Every piece is a function that is called with its new place and strength (alpha 0..1) =====
local function dot(parent)
	local edge, core = round(plain(parent, EDGE)), round(plain(parent, WHITE))
	edge.AnchorPoint, core.AnchorPoint = Vector2.new(0.5, 0.5), Vector2.new(0.5, 0.5)
	return function(d, alpha)
		edge.Size, core.Size = UDim2.fromOffset(d + 2, d + 2), UDim2.fromOffset(d, d)
		edge.BackgroundTransparency, core.BackgroundTransparency = 1 - EDGE_A * alpha, 1 - WHITE_A * alpha
	end
end
-- a line along x (axis 1) or y (axis 2). Its first and last pixel are only as strong as the part of them that is covered, so it slides smoothly
local function bar(parent)
	local layers = {}
	for i, colour in ipairs({ EDGE, WHITE }) do
		layers[i] = { plain(parent, colour), plain(parent, colour), plain(parent, colour) }
	end
	return function(axis, from, len, thick, alpha)
		local whole = math.floor(from)
		local part = from - whole
		for i, l in ipairs(layers) do
			local grow = i == 1 and 1 or 0
			local a, n = alpha * (i == 1 and EDGE_A or WHITE_A), len + 2 * grow
			local at, across, wide = whole - grow, -thick / 2 - grow, thick + 2 * grow
			for k = 1, 3 do
				local p, s = k == 1 and at or k == 2 and at + 1 or at + n, k == 2 and n - 1 or 1
				local f = l[k]
				f.Position = axis == 1 and UDim2.fromOffset(p, across) or UDim2.fromOffset(across, p)
				f.Size = axis == 1 and UDim2.fromOffset(s, wide) or UDim2.fromOffset(wide, s)
				f.BackgroundTransparency = 1 - a * (k == 1 and 1 - part or k == 2 and 1 or part)
			end
		end
	end
end
local function tilted(parent, degrees) -- a line that points away from the middle in any direction (0 = right, 90 = down)
	local edge, core = plain(parent, EDGE), plain(parent, WHITE)
	local x, y = math.cos(math.rad(degrees)), math.sin(math.rad(degrees))
	for _, f in ipairs({ edge, core }) do
		f.AnchorPoint, f.Rotation = Vector2.new(0.5, 0.5), degrees
	end
	return function(from, len, thick, alpha)
		local m = from + len / 2
		edge.Position, core.Position = UDim2.fromOffset(x * m, y * m), UDim2.fromOffset(x * m, y * m)
		edge.Size, core.Size = UDim2.fromOffset(len + 2, thick + 2), UDim2.fromOffset(len, thick)
		edge.BackgroundTransparency, core.BackgroundTransparency = 1 - EDGE_A * alpha, 1 - WHITE_A * alpha
	end
end
-- a circle, or pieces of it: each piece is a window that shows only its own part. windows = { x, y, width, height } in radii
local function circle(parent, windows)
	local parts = {}
	for i, w in ipairs(windows or { false }) do
		local holder = parent
		if w then
			holder = Instance.new("Frame")
			holder.BackgroundTransparency, holder.ClipsDescendants = 1, true
			holder.Parent = parent
		end
		local lines = {}
		for k, colour in ipairs({ EDGE, WHITE }) do -- dark edge below, white on top
			local f = round(plain(holder, colour))
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			local s = Instance.new("UIStroke")
			s.Color, s.Parent = colour, f
			lines[k] = { f, s }
		end
		parts[i] = { w = w, holder = holder, lines = lines }
	end
	return function(r, thick, alpha)
		local m = thick + 3
		for _, p in ipairs(parts) do
			local x, y = 0, 0
			if p.w then
				-- a side of the window that lies on the circle gets a little air for the line
				local left, top = p.w[1] * r - (p.w[1] <= -1 and m or 0), p.w[2] * r - (p.w[2] <= -1 and m or 0)
				local right, low = (p.w[1] + p.w[3]) * r + (p.w[1] + p.w[3] >= 1 and m or 0), (p.w[2] + p.w[4]) * r + (p.w[2] + p.w[4] >= 1 and m or 0)
				p.holder.Position, p.holder.Size = UDim2.fromOffset(left, top), UDim2.fromOffset(right - left, low - top)
				x, y = -left, -top
			end
			for k, l in ipairs(p.lines) do
				l[1].Position, l[1].Size = UDim2.fromOffset(x, y), UDim2.fromOffset(2 * r, 2 * r)
				l[2].Thickness, l[2].Transparency = k == 1 and thick + 1.2 or thick, 1 - (k == 1 and EDGE_A or WHITE_A) * alpha
			end
		end
	end
end
local function even(n) -- whole and even, so it sits exactly on the middle
	return math.max(2, math.floor(n / 2 + 0.5) * 2)
end

-- ===== the styles. draw(gap, k, alpha, open): gap = pixels to the edge of the spread, k = size of the screen, open = 0 at rest .. 1 wide open =====
local STYLES = {
	{ "LINES", function(g)
		local d, l, r, t, b = dot(g), bar(g), bar(g), bar(g), bar(g)
		return function(gap, k, a)
			local n, w = math.floor(7 * k + 0.5), even(2 * k)
			d(even(3 * k), a)
			l(1, -gap - n, n, w, a)
			r(1, gap, n, w, a)
			t(2, -gap - n, n, w, a)
			b(2, gap, n, w, a)
		end
	end },
	{ "T", function(g) -- nothing above the dot: the head you aim at stays free
		local d, l, r, b = dot(g), bar(g), bar(g), bar(g)
		return function(gap, k, a)
			local n, w = math.floor(7 * k + 0.5), even(2 * k)
			d(even(3 * k), a)
			l(1, -gap - n, n, w, a)
			r(1, gap, n, w, a)
			b(2, gap, n, w, a)
		end
	end },
	{ "DOT", function(g) -- only a dot. A thin circle fades in while the gun is not steady
		local d, c = dot(g), circle(g)
		return function(gap, k, a, open)
			d(even(4 * k), a)
			c(gap + 2 * k, 1.2 * k, a * 0.55 * open)
		end
	end },
	{ "CIRCLE", function(g)
		local d, c = dot(g), circle(g)
		return function(gap, k, a)
			d(even(3 * k), a)
			c(gap + 3 * k, 1.4 * k, a * 0.85)
		end
	end },
	{ "SIDES", function(g) -- ( . )
		local d, c = dot(g), circle(g, { { -1, -0.62, 0.22, 1.24 }, { 0.78, -0.62, 0.22, 1.24 } })
		return function(gap, k, a)
			d(even(3 * k), a)
			c(gap + 6 * k, 1.7 * k, a)
		end
	end },
	{ "THREE", function(g) -- one down, two up to the sides
		local d, l, r, b = dot(g), tilted(g, 210), tilted(g, 330), bar(g)
		return function(gap, k, a)
			local n, w = math.floor(6 * k + 0.5), even(2 * k)
			d(even(3 * k), a)
			l(gap, n, w, a)
			r(gap, n, w, a)
			b(2, gap, n, w, a)
		end
	end },
	{ "X", function(g)
		local d, p = dot(g), {}
		for i = 1, 4 do
			p[i] = tilted(g, i * 90 - 45)
		end
		return function(gap, k, a)
			d(even(3 * k), a)
			for i = 1, 4 do
				p[i](gap + k, math.floor(6 * k + 0.5), even(2 * k), a)
			end
		end
	end },
	{ "SMALL +", function(g) -- never moves, half see-through
		local x, y = bar(g), bar(g)
		return function(_, k, a)
			local n = even(8 * k)
			x(1, -n / 2, n, even(2 * k), a * 0.72)
			y(2, -n / 2, n, even(2 * k), a * 0.72)
		end
	end },
}
Crosshair.names = {}
local built = {}
for i, s in ipairs(STYLES) do
	Crosshair.names[i] = s[1]
end
-- shotgun: the circle the pellets stay in, open at the top, the bottom and the sides, with a dot
local G = math.sin(math.rad(20))
local ringGroup = group("Ring")
local ringDot, ring = dot(ringGroup), circle(ringGroup, { { -1, -1, 1 - G, 1 - G }, { G, -1, 1 - G, 1 - G }, { -1, G, 1 - G, 1 - G }, { G, G, 1 - G, 1 - G } })
gui.Parent = player:WaitForChild("PlayerGui")

local want -- what the gun asked for in this frame
local open, speed, shown = nil, 0, 0
-- every frame from the gun in the hand. kind = "lines" or "ring" (pellets), degrees = from the middle to the edge of the spread, seen = 1, or less while it cannot shoot
function Crosshair.show(kind, degrees, seen)
	want = want or {}
	want.kind, want.degrees, want.seen, want.now = kind, degrees, seen or 1, true
end

RunService:BindToRenderStep("Crosshair", Enum.RenderPriority.Camera.Value + 5, function(dt)
	if not (want and want.now) then
		if gui.Enabled then
			gui.Enabled, open, shown = false, nil, 0
			UserInputService.MouseIconEnabled = true
		end
		return
	end
	want.now = false
	dt = math.min(dt, 0.1)
	local camera = workspace.CurrentCamera
	local k = math.clamp(camera.ViewportSize.Y / 480, 1, 2.4) * Crosshair.scale
	local px = camera.ViewportSize.Y / 2 / math.tan(math.rad(camera.FieldOfView / 2))
	local goal = math.tan(math.rad(want.degrees)) * px
	local pellets = want.kind == "ring"
	local rest = 5 * k
	if not pellets then
		goal = math.max(rest, goal + 2 * k)
	end
	-- glides out quickly and back slowly, never overshoots
	if open then
		local w = goal > open and 40 or 17
		local d = open - goal
		local c, e = speed + w * d, math.exp(-w * dt)
		open, speed = goal + (d + c * dt) * e, (speed - c * w * dt) * e
	else
		open, speed = goal, 0
	end
	shown += (want.seen - shown) * (1 - math.exp(-dt * 11))
	Crosshair.gap = open
	local style = math.clamp(Crosshair.style, 1, #STYLES)
	local b = built[style]
	if not b and not pellets then
		local g = group(STYLES[style][1])
		b = { g = g, draw = STYLES[style][2](g) }
		built[style] = b
	end
	ringGroup.Visible = pellets
	for i, s in pairs(built) do
		s.g.Visible = i == style and not pellets
	end
	if pellets then
		ringDot(even(3 * k), shown)
		ring(open, 1.5 * k, shown)
	else
		b.draw(open, k, shown, math.clamp((open - rest) / (5 * k), 0, 1))
	end
	if not gui.Enabled then
		gui.Enabled = true
		UserInputService.MouseIconEnabled = false -- one mark in the middle is enough on a computer
	end
end)

return Crosshair
