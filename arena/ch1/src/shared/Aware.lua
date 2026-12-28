-- THE HIT: who is about to notice him (ReplicatedStorage.Aware, only on the client). Every man and every guard camera (CollectionService tag `Watcher`) carries the attribute
-- Aware 0..1, written by the server. Under a small value there is nothing on the screen. Then a short stroke of light on the dark glass of all our words: it lies on a circle around the middle,
-- always on the side of the one who looks, and grows as he gets surer. Full = he knows: it turns red for a moment and is gone, from then on his shout and his gun speak.
-- It waits a moment before it shrinks, so it does not flicker at the edge of his view. Never more than three.
-- Aware.enable(on)      off = everything gone at once, also what is remembered of men who know him already
-- Aware.level() -> 0..1, model or nil     the strongest one right now, for whoever wants to do something with it
local A = {}

local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Control = require(RS:WaitForChild("Control"))
local Ui = require(RS:WaitForChild("Ui"))

-- ============================================================ THE LOOK: all numbers, only here (points on an iPhone 11, seconds)
local LOOK = {
	order = 6, -- over the buttons: on small phones they come close
	-- UI_SPEC (NIGHT GLASS), notice(): the numbers of its picture
	round = 70 / 414, -- radius of the circle, part of the height of the screen
	from = 0.05, -- nothing under this
	short = 16, long = 64, thick = 2, -- the stroke at 0 and at 1
	color = Color3.fromRGB(255, 252, 246), light = { 0.55, 1 }, -- how bright at 0 and at 1
	glass = { high = 9, tail = 26, over = 2, dark = 0.74, picture = 104 }, -- the dark behind it: its soft ends, how far the full dark goes over the stroke, how solid, one end in the picture (4 px a point)
	weak = { 0.06, 0.5, 0.2 }, -- he only had a feeling: at 0.06 half as strong, from 0.2 on all of it
	most = 3, beside = 14, -- so many at once, two within so many degrees are one
	rise = 14, wait = 1.0, fall = 0.5, -- how fast it follows (1/s), how long it waits, how much of 1 it loses in a second
	red = 0.5, go = 0.18, -- how long it is red when it is full, fade
	again = 0.6, -- he has to forget him down to here before the line comes again
}
local HIDE = { takedown = true, down = true, scene = true, menu = true } -- who has the HUD: then there is no line

local on = false
local list = {} -- [model or camera] = { raw, level, wait, red, done, links }
local lines = {} -- the frames on the screen
local gui = Ui.gui("Aware", LOOK.order, "full") -- its middle is the middle of the picture, notch or not
gui.Enabled = false

local function lineOf(i)
	local l = lines[i]
	if not l then
		local rim = Instance.new("ImageLabel")
		rim.Name, rim.BackgroundTransparency, rim.Image, rim.ImageColor3, rim.AnchorPoint, rim.Visible = "Line" .. i, 1, Ui.image("AwareGlass"), Ui.C.BLACK, Vector2.new(0.5, 0.5), false
		rim.ScaleType, rim.SliceCenter = Enum.ScaleType.Slice, Rect.new(LOOK.glass.picture, 0, LOOK.glass.picture + 16, 36)
		local light = Instance.new("Frame")
		light.Name, light.BorderSizePixel, light.AnchorPoint, light.Position, light.Parent = "Light", 0, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), rim
		rim.Parent = gui
		l = { rim = rim, light = light, seen = 0 }
		lines[i] = l
	end
	return l
end
local function draw(l, angle, level, seen, red) -- angle in degrees, 0 = ahead, + = to the right
	seen = math.clamp(seen, 0, 1)
	if seen <= 0.01 then
		l.rim.Visible = false
		return
	end
	local k = Ui.k()
	local _, h = Ui.screen()
	local r, a = h * LOOK.round, math.rad(angle)
	local u, G, W = math.clamp(level, 0, 1), LOOK.glass, LOOK.weak
	local long = (LOOK.short + (LOOK.long - LOOK.short) * u) * k
	seen *= math.clamp(W[2] + (1 - W[2]) * (level - W[1]) / (W[3] - W[1]), W[2], 1)
	l.rim.SliceScale = G.tail * k / G.picture
	l.rim.Size = UDim2.fromOffset(long + 2 * (G.over + G.tail) * k, G.high * k)
	l.light.Size = UDim2.fromOffset(long, LOOK.thick * k)
	l.rim.Position = UDim2.new(0.5, math.sin(a) * r, 0.5, -math.cos(a) * r)
	l.rim.Rotation = angle
	l.rim.ImageTransparency = 1 - G.dark * seen
	l.light.BackgroundTransparency = 1 - (red and 1 or LOOK.light[1] + (LOOK.light[2] - LOOK.light[1]) * u) * seen
	l.light.BackgroundColor3 = red and Ui.C.RED or LOOK.color
	l.rim.Visible = true
end

-- ===== who can see him =====
local function drop(m)
	local w = list[m]
	if w then
		list[m] = nil
		for _, c in w.links do
			c:Disconnect()
		end
	end
end
local function add(m)
	if list[m] then
		return
	end
	local w = { raw = m:GetAttribute("Aware") or 0, level = 0, wait = 0, red = 0, seen = 0, done = false, links = {} }
	w.done = w.raw >= 1 -- he knows him already, that is no news
	w.links[1] = m:GetAttributeChangedSignal("Aware"):Connect(function()
		w.raw = m:GetAttribute("Aware") or 0
	end)
	list[m] = w
end
CollectionService:GetInstanceAddedSignal("Watcher"):Connect(add)
CollectionService:GetInstanceRemovedSignal("Watcher"):Connect(drop)
for _, m in CollectionService:GetTagged("Watcher") do
	add(m)
end

local function place(m) -- his eyes, or the lens
	local head = m:FindFirstChild("Head")
	if head then
		return head:IsA("Model") and head:GetPivot().Position or head.Position
	end
	return m:GetPivot().Position
end
local shown = {} -- the ones on the screen in this frame, strongest first
local function stronger(a, b)
	return a.level > b.level
end
local function step(dt)
	if Control.still() then
		return
	end
	dt = math.min(dt, 0.1)
	table.clear(shown)
	local hidden = HIDE[Control.owner("hud")] == true
	for m, w in list do
		if w.raw > 0 or w.level > 0 then
			local raw = m:GetAttribute("Dead") and 0 or w.raw
			if w.done then
				if raw < LOOK.again then
					w.done = false
				end
				if w.red > 0 then
					w.red -= dt
				else
					w.seen = math.max(0, w.seen - dt / LOOK.go)
					w.level = w.seen > 0 and 1 or 0
				end
			else
				if raw >= w.level then
					w.level += (raw - w.level) * (1 - math.exp(-LOOK.rise * dt))
					w.wait = LOOK.wait
					if raw >= 1 and w.level > 0.97 then
						w.level, w.done, w.red = 1, true, LOOK.red
					end
				elseif w.wait > 0 then
					w.wait -= dt
				else
					w.level = math.max(raw, w.level - LOOK.fall * dt)
				end
				local want = w.level >= LOOK.from and 1 or 0
				w.seen += math.clamp(want - w.seen, -dt / LOOK.go, dt / LOOK.go)
			end
			if w.seen > 0 and not hidden then
				w.at = place(m)
				table.insert(shown, w)
			end
		end
	end
	if #shown > 1 then
		table.sort(shown, stronger)
	end
	local cam, n = workspace.CurrentCamera.CFrame, 0
	for i, w in shown do
		if n >= LOOK.most then
			break
		end
		local v = cam:PointToObjectSpace(w.at)
		w.angle = math.deg(math.atan2(v.X, -v.Z))
		local twin = false
		for j = 1, i - 1 do -- two who stand behind each other are one line
			local d = math.abs((shown[j].angle - w.angle + 180) % 360 - 180)
			twin = twin or d < LOOK.beside
		end
		if not twin then
			n += 1
			draw(lineOf(n), w.angle, w.level, w.seen, w.red > 0 or w.done)
		end
	end
	for i = n + 1, #lines do
		lines[i].rim.Visible = false
	end
end

function A.level()
	local best, who = 0, nil
	for m, w in list do
		if w.raw > best then
			best, who = w.raw, m
		end
	end
	return best, who
end
function A.enable(want)
	want = want == true
	if want == on then
		return
	end
	on = want
	gui.Enabled = on
	if on then
		RunService:BindToRenderStep("AwareLines", Enum.RenderPriority.Camera.Value + 6, step) -- after everybody who moves the camera
	else
		RunService:UnbindFromRenderStep("AwareLines")
		for _, w in list do
			w.level, w.wait, w.red, w.seen, w.done = 0, 0, 0, 0, w.raw >= 1
		end
		for _, l in lines do
			l.rim.Visible = false
		end
	end
end

return A
