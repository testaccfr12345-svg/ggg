-- THE HIT: crosshair (client only, ReplicatedStorage). Picked by the user on 2026-12-22 out of eight:
-- a small white plus that never moves for every gun, the open ring of the pellets for the shotgun. No dark outlines, no hit mark.
-- The gun in the hand calls show() every frame. When nobody calls it, it is gone. It sits in the exact middle: the bullets go there.
-- While somebody else has the HUD, the trigger or the view (Control: phone, talk, menu, choice of weapons) it fades away by itself. The pointer of the mouse is the business of HitHUD.
local Crosshair = { gap = 0 } -- gap = radius of the ring right now (pixels)

local RunService = game:GetService("RunService")
local Control = require(script.Parent:WaitForChild("Control"))
local player = game:GetService("Players").LocalPlayer

local WHITE = Color3.new(1, 1, 1)
local PLUS, THICK, PLUS_A = 8, 2, 0.70 -- pixels on a phone, bigger screens get bigger ones. PLUS_A = how solid it is
local RING, DOT, RING_A = 1.5, 3, 0.95

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "Crosshair", false, 1
gui.ScreenInsets = Enum.ScreenInsets.None -- its middle is the middle of the 3D picture, notch or not
gui.Enabled = false
local function group(name)
	local f = Instance.new("Frame")
	f.Name, f.BackgroundTransparency, f.Visible = name, 1, false
	f.Position, f.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(0, 0)
	f.Parent = gui
	return f
end
local function box(parent, round)
	local f = Instance.new("Frame")
	f.AnchorPoint, f.BackgroundColor3, f.BorderSizePixel = Vector2.new(0.5, 0.5), WHITE, 0
	if round then
		local c = Instance.new("UICorner")
		c.CornerRadius, c.Parent = UDim.new(0.5, 0), f
	end
	f.Parent = parent
	return f
end
local plus, ring = group("Plus"), group("Ring")
local flat, up, low = box(plus), box(plus), box(plus) -- three pieces, so nothing lies on top of each other and shines through twice
local dot = box(ring, true)
local OPEN = math.sin(math.rad(20)) -- half of a gap in the ring
local arcs = {}
for _, s in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do -- four windows, each one shows its own part of the circle
	local clip = Instance.new("Frame")
	clip.BackgroundTransparency, clip.ClipsDescendants = 1, true
	clip.AnchorPoint = Vector2.new(s[1] < 0 and 1 or 0, s[2] < 0 and 1 or 0)
	clip.Parent = ring
	local c = box(clip, true)
	c.BackgroundTransparency = 1
	local line = Instance.new("UIStroke")
	line.Color, line.Parent = WHITE, c
	arcs[#arcs + 1] = { x = s[1], y = s[2], clip = clip, circle = c, line = line }
end
gui.Parent = player:WaitForChild("PlayerGui")

local want -- what the gun asked for in this frame
local open, speed, shown = nil, 0, 0
-- every frame from the gun in the hand. kind = "lines" (bullets) or "ring" (pellets), degrees = from the middle to the edge of the spread,
-- seen = 1, or less while it cannot shoot
function Crosshair.show(kind, degrees, seen)
	want = want or {}
	want.kind, want.degrees, want.seen, want.now = kind, degrees, seen or 1, true
end

local function even(n) -- whole and even, so it sits exactly on the middle
	return math.max(2, math.floor(n / 2 + 0.5) * 2)
end
RunService:BindToRenderStep("Crosshair", Enum.RenderPriority.Camera.Value + 5, function(dt)
	if not (want and want.now) then
		if gui.Enabled then
			gui.Enabled, open, shown = false, nil, 0
		end
		return
	end
	want.now = false
	dt = math.min(dt, 0.1)
	local camera = workspace.CurrentCamera
	local k = math.clamp(camera.ViewportSize.Y / 480, 1, 2.4)
	local pellets = want.kind == "ring"
	local may = Control.free("hud") and Control.free("act") and Control.free("look")
	shown += ((may and want.seen or 0) - shown) * (1 - math.exp(-dt * (may and 11 or 22)))
	plus.Visible, ring.Visible = not pellets, pellets
	if pellets then
		-- the circle all pellets stay in. It glides out quickly and back slowly
		local goal = camera.ViewportSize.Y / 2 * math.tan(math.rad(want.degrees)) / math.tan(math.rad(camera.FieldOfView / 2))
		if open then
			local w = goal > open and 40 or 17
			local d = open - goal
			local c, e = speed + w * d, math.exp(-w * dt)
			open, speed = goal + (d + c * dt) * e, (speed - c * w * dt) * e
		else
			open, speed = goal, 0
		end
		Crosshair.gap = open
		dot.Size, dot.BackgroundTransparency = UDim2.fromOffset(even(DOT * k), even(DOT * k)), 1 - RING_A * shown
		local from, to = OPEN * open, open + RING * k + 2
		for _, a in ipairs(arcs) do
			a.clip.Position, a.clip.Size = UDim2.fromOffset(a.x * from, a.y * from), UDim2.fromOffset(to - from, to - from)
			a.circle.Size = UDim2.fromOffset(2 * open, 2 * open)
			a.circle.Position = UDim2.new(a.x < 0 and 1 or 0, -a.x * from, a.y < 0 and 1 or 0, -a.y * from)
			a.line.Thickness, a.line.Transparency = RING * k, 1 - RING_A * shown
		end
	else
		Crosshair.gap = 0
		local n, t = even(PLUS * k), even(THICK * k)
		local half = (n - t) / 2
		flat.Size = UDim2.fromOffset(n, t)
		up.Size, low.Size = UDim2.fromOffset(t, half), UDim2.fromOffset(t, half)
		up.Position, low.Position = UDim2.fromOffset(0, -(half + t) / 2), UDim2.fromOffset(0, (half + t) / 2)
		for _, f in ipairs({ flat, up, low }) do
			f.BackgroundTransparency = 1 - PLUS_A * shown
		end
	end
	if not gui.Enabled then
		gui.Enabled = true
	end
end)

return Crosshair
