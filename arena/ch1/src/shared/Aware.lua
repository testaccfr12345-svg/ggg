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

local SIGN = { size = 58, up = 1.25, edge = 0.12, rise = 0.5 } -- css, studs over his head, part of the screen that counts as its edge
local function lineOf(i)
	local l = lines[i]
	if not l then
		local rim = Instance.new("Frame") -- over his head: a painted ? that fills with yellow, then a red !
		rim.Name, rim.BackgroundTransparency, rim.AnchorPoint, rim.Visible, rim.Parent = "Sign" .. i, 1, Vector2.new(0.5, 1), false, gui
		local push = Instance.new("UIScale")
		push.Parent = rim
		local white = Ui.text(rim, { text = "?", css = SIGN.size, color = Ui.C.W, shadow = true, name = "White" })
		local clip = Instance.new("Frame")
		clip.Name, clip.BackgroundTransparency, clip.ClipsDescendants, clip.AnchorPoint, clip.Position, clip.ZIndex, clip.Parent = "Clip", 1, true, Vector2.new(0, 1), UDim2.fromScale(0, 1), 2, rim
		local gold = Ui.text(clip, { text = "?", css = SIGN.size, color = Ui.C.GOLD, name = "Gold" })
		local red = Ui.text(rim, { text = "!", css = SIGN.size * 1.16, color = Ui.C.RED, shadow = true, name = "Red" })
		red.gui.AnchorPoint, red.gui.Position, red.gui.ZIndex = Vector2.new(0.5, 1), UDim2.fromScale(0.5, 1), 3
		local side = Ui.paint(gui, "Stroke", 0, 0, 0, 0, { Name = "Side" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Visible = false }) -- he stands where he does not look: a stroke on that side
		l = { rim = rim, push = push, white = white, clip = clip, gold = gold, red = red, side = side }
		lines[i] = l
	end
	return l
end
local function hide(l)
	l.rim.Visible, l.side.Visible, l.hot = false, false, false
end
local function draw(l, w, seen, red)
	seen = math.clamp(seen, 0, 1)
	if seen <= 0.01 then
		hide(l)
		return
	end
	local cam = workspace.CurrentCamera
	local W, H = Ui.screen()
	local p, on = cam:WorldToViewportPoint(w.at + Vector3.new(0, SIGN.up, 0))
	local e = H * SIGN.edge
	on = on and p.X > e and p.X < W - e and p.Y > e * 0.6 and p.Y < H - e * 0.5
	l.rim.Visible, l.side.Visible = on, not on
	if on then
		local far = math.clamp(16 / math.max(p.Z, 1), 0.5, 1) -- far men have a smaller one
		local a, b = l.white.width, l.white.height
		l.rim.Size, l.rim.Position = UDim2.fromOffset(a, b), UDim2.fromOffset(p.X, p.Y)
		l.clip.Size = UDim2.new(1, 0, math.clamp(w.level, 0, 1) * 0.72 + 0.14, 0)
		l.gold.gui.AnchorPoint, l.gold.gui.Position = Vector2.new(0, 1), UDim2.fromScale(0, 1)
		l.white.gui.Visible, l.clip.Visible, l.red.gui.Visible = not red, not red, red
		if red and not l.hot then -- it jumps out
			l.pop = 0
		end
		l.hot = red
		l.pop = math.min(1, (l.pop or 1) + 0.09)
		local u = l.pop
		l.push.Scale = far * (red and 1 + math.sin(math.min(1, u) * math.pi) * SIGN.rise or 0.7 + 0.3 * seen) * (red and math.max(seen, 0.3) or 1)
	else
		local r, a, k = H * LOOK.round, math.rad(w.angle), Ui.k()
		l.side.Size = UDim2.fromOffset((LOOK.short + (LOOK.long - LOOK.short) * math.clamp(w.level, 0, 1)) * 1.5 * k, 15 * k)
		l.side.Position, l.side.Rotation = UDim2.new(0.5, math.sin(a) * r, 0.5, -math.cos(a) * r), w.angle
		l.side.ImageColor3 = red and Ui.C.RED or Ui.C.W:Lerp(Ui.C.GOLD, math.clamp(w.level * 1.6, 0, 1))
		l.side.ImageTransparency = 1 - seen
	end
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
			draw(lineOf(n), w, w.seen, w.red > 0 or w.done)
		end
	end
	for i = n + 1, #lines do
		hide(lines[i])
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
			hide(l)
		end
	end
end

return A
