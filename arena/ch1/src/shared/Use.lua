-- THE HIT: things he can take, open, read, hold (ReplicatedStorage.Use, client). One word stands at the thing in front of him, never two.
-- Use.add(id, o) -> handle, handle:remove()      the same id again takes the place of the old one
--     o = { part = BasePart | at = Vector3, verb = "TAKE" or function, label = small word under it, reach = 4.5 studs from his eyes, cone = degrees from the middle of the picture (nothing said: 40 near, 18 at the end of the reach),
--           rank = 10 (the higher one wins), hold = seconds or nil, test = function -> boolean, press = function,
--           begin, cancel = function (a held one: his finger is down · he let go too early), thing = what gets the painted outline (else the small thing that lies there), free = true: do not ask for a wall in between }
-- Use.hook(id, h)      hands for it: h = { begin, cancel, press = function(done) end }, nil = away. done() in the frame the hand has the thing, only then o.press runs. No done() for 4 s = nothing happened, the word comes back
-- Use.reached(id)     the hand of a held one is there: from now on the seconds count
-- Use.shown() -> id, word, label, seconds to hold | nil       what he can do right now
-- Use.held() -> 0 .. 1 | nil                                  how far he is with a held one
-- Use.where(id) -> BasePart | Vector3 | nil                   the thing that belongs to it (hands go there)
-- Use.changed                                                 signal: another word stands there, or none
-- Use.reset()                                                 lets go of everything he holds or waits for. The words stay: each belongs to who made it
-- The press comes from UsePressed and UseReleased in PlayerGui.HitHUD (button, E, X of the pad), or from a finger on the word itself.
-- Nothing is there while somebody has `act` (the peace of a mission does not count: Control.reach), while a paper is up, and in a fist fight only what has rank 20 and more.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RS = script.Parent
local Control = require(RS:WaitForChild("Control"))
local Late = require(RS:WaitForChild("Late"))
local Ui = require(RS:WaitForChild("Ui"))
local player = Players.LocalPlayer
local C = Ui.C

-- ============================================================ THE LOOK: all numbers, only here (px of the design)
local LOOK = {
	ring = 48, icon = 24, -- the painted ring with the hand in it, on a computer the letter E
	verb = { css = 22, gap = 8 },
	label = { css = 15, weight = "Regular", gap = 7, down = 5 }, -- on the same line behind the verb
	key = 24,
	above = { right = 12, up = 21, widest = 0.45 }, -- a small thing: the word stands over its left end, so far above it. Wider than that part of the screen: the word stands on it, where he looks
	back = 0.2, -- seconds until the line is empty again
	show = 0.12, hide = 0.08,
	finger = { 64, 48 }, -- a finger hits at least so much around the word
	free = { left = 120, right = 337, top = 70, bottom = 114 }, -- touch: the word stays so far from the edges of the screen, there are the thumbs and the button USE
	edge = 40, -- keys and pad
	outline = { color = C.W, clear = 0.15, biggest = 6 }, -- the thing gets a line around it, as Marco painted one around every tool. biggest = studs, nothing bigger gets one
}
local REACH, NEAR, FAR = 4.5, 40, 18
local WAIT = 4 -- so long a hand may need

local Use = {}
local bell = Instance.new("BindableEvent")
Use.changed = bell.Event

local all, hooks = {}, {} -- id -> entry
local now -- the entry that is offered
local grip -- { e, t, T }: he holds it right now
local waits = {} -- [entry] = seconds left: a hand is on its way to it
local clock, dirty = 0, false

-- ============================================================ where it is
local function at(e)
	local o = e.o
	if o.part then
		return o.part.Position
	end
	return o.at
end
local function look(e, eye) -- distance to the nearest point of it and how far that is from the middle of the picture (degrees)
	local o = e.o
	local p = o.at
	if o.part then
		local cf, half = o.part.CFrame, o.part.Size / 2
		p = cf.Position
		if half.X > 1 or half.Y > 1 or half.Z > 1 then -- a big thing: where he looks at it
			local aim = cf:PointToObjectSpace(eye.Position + eye.LookVector * (p - eye.Position).Magnitude)
			p = cf:PointToWorldSpace(Vector3.new(math.clamp(aim.X, -half.X, half.X), math.clamp(aim.Y, -half.Y, half.Y), math.clamp(aim.Z, -half.Z, half.Z)))
		end
	end
	local d = p - eye.Position
	local far = d.Magnitude
	if far < 0.05 then
		return 0, 0, p
	end
	return far, math.deg(math.acos(math.clamp(d:Dot(eye.LookVector) / far, -1, 1))), p
end
local function inside(e, far, angle, more) -- more = it stands there already: it does not go away for a hair
	local o = e.o
	local reach = o.reach or REACH
	if far > reach + (more and 0.4 or 0) then
		return false
	end
	local cone = o.cone or NEAR + (FAR - NEAR) * math.clamp((far - 2.5) / math.max(reach - 2.5, 0.1), 0, 1)
	return angle <= cone + (more and 5 or 0)
end

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
pcall(function()
	ray.CollisionGroup = "Sight" -- walls, not the invisible fences that only stop him
end)
local OUT = { "Enemies", "Crowd", "Loose", "Marks", "Areas", "Uses" }
local out, outAt = {}, -9
local function leaveOut()
	if clock - outAt > 1 then
		outAt = clock
		table.clear(out)
		table.insert(out, player.Character)
		table.insert(out, workspace.CurrentCamera)
		local map = workspace:FindFirstChild(tostring(workspace:GetAttribute("MapReady")))
		for _, name in OUT do
			table.insert(out, workspace:FindFirstChild(name))
			table.insert(out, map and map:FindFirstChild(name))
		end
		ray.FilterDescendantsInstances = out
	end
end
local function open(e, eye, p, far) -- nothing between his eyes and it. The thing itself may be in the way: it lies in a hand's breadth
	if e.o.free or e.man then
		return true, nil
	end
	leaveOut()
	local hit = workspace:Raycast(eye.Position, (p - eye.Position) * 1.05, ray)
	if not hit then
		return true, nil
	end
	local own = e.o.part and (hit.Instance == e.o.part or hit.Instance:IsDescendantOf(e.o.part))
	return own or (hit.Position - eye.Position).Magnitude > far - 1.1, hit.Instance
end

local function best(eye) -- rank first, then what lies nearest to the middle
	local duel = player:GetAttribute("Duel")
	local first, second
	for _ = 1, 3 do
		local pick, score, where, how
		for _, e in all do
			local o = e.o
			local rank = o.rank or 10
			if not waits[e] and e ~= first and e ~= second and (not duel or rank >= 20) then
				local far, angle, p = look(e, eye)
				if inside(e, far, angle, e == now) then
					local s = rank * 1000 - angle - far * 2 + (e == now and 6 or 0)
					if (not score or s > score) and (not o.test or o.test()) then
						pick, score, where, how = e, s, p, far
					end
				end
			end
		end
		if not pick then
			return nil
		end
		local free, thing = open(pick, eye, where, how)
		if free then
			return pick, thing
		end
		if first then
			second = pick
		else
			first = pick
		end
	end
	return nil
end

-- ============================================================ the word at the thing
local gui = Ui.gui("Use", 4, "full")
local signs, turn = {}, 1
local function word(e)
	local v = e.o.verb
	return if type(v) == "function" then tostring(v() or "") else v or "USE"
end
local CORNER = {}
for i = 0, 7 do
	CORNER[i + 1] = Vector3.new(i % 2 * 2 - 1, i // 2 % 2 * 2 - 1, i // 4 * 2 - 1) / 2
end
local function rect(body, eye, W, H, f) -- the box of a thing on the glass: left, top, wide. nil = a part of it is behind him
	local cf, size
	if body:IsA("Model") then
		cf, size = body:GetBoundingBox()
	else
		cf, size = body.CFrame, body.Size
	end
	cf = eye:ToObjectSpace(cf)
	local l, r, t = math.huge, -math.huge, math.huge
	for _, c in CORNER do
		local q = cf * (c * size)
		if q.Z > -0.2 then
			return nil
		end
		local x, y = q.X / -q.Z, -q.Y / -q.Z
		l, r, t = math.min(l, x), math.max(r, x), math.min(t, y)
	end
	return W / 2 + l * f, H / 2 + t * f, (r - l) * f
end
local function place(s, eye)
	local cam = workspace.CurrentCamera
	local W, H = Ui.screen()
	local L, _, R, B = Ui.safe()
	local f = H / 2 / math.tan(math.rad(cam.FieldOfView) / 2)
	local w, h = s.w, s.h
	local x, y
	if s.body and s.body.Parent then
		local l, t, wide = rect(s.body, eye, W, H, f)
		if l and wide < W * LOOK.above.widest then
			x, y = l + Ui.px(LOOK.above.right), t - Ui.px(LOOK.above.up) - h
		end
	end
	if not x then
		local q = eye:PointToObjectSpace(at(s.e) or eye.Position)
		local z = math.max(-q.Z, 0.05)
		x, y = W / 2 + q.X / z * f - w / 2, H / 2 - q.Y / z * f - h / 2
	end
	local x0, x1, y0, y1
	if Ui.touch() then
		local m = LOOK.free
		x0, x1, y0, y1 = L + Ui.px(m.left) - 47, W - R - Ui.px(m.right) + 47, Ui.px(m.top), H - B - Ui.px(m.bottom) + 21
	else
		local m = Ui.px(LOOK.edge)
		x0, x1, y0, y1 = m, W - m, m, H - m
	end
	x = math.floor(math.clamp(x, x0, math.max(x0, x1 - w)) + 0.5)
	y = math.floor(math.clamp(y, y0, math.max(y0, y1 - h)) + 0.5)
	if x ~= s.x or y ~= s.y then
		s.x, s.y = x, y
		s.root.Position = UDim2.fromOffset(x, y)
	end
end
local function fit(s) -- the ring, the word beside it
	local keys, pad = not Ui.touch(), Ui.device() == "pad"
	s.hand.Visible, s.letter.gui.Visible, s.pad.Visible = not keys, keys and not pad, pad
	if pad and s.pad.Image == "" then
		s.pad.Image = UserInputService:GetImageForKeyCode(Enum.KeyCode.ButtonX)
	end
	local n, i = Ui.px(LOOK.ring), Ui.px(LOOK.icon)
	s.disc.Size = UDim2.fromOffset(n, n)
	s.hand.Size, s.hand.Position = UDim2.fromOffset(i, i), UDim2.fromScale(0.5, 0.5)
	local from = n + Ui.px(LOOK.verb.gap)
	local small = s.label.words ~= ""
	s.verb.gui.Position = UDim2.fromOffset(from, math.floor((n - s.verb.height) / 2))
	s.label.gui.Visible = small
	s.label.gui.Position = UDim2.fromOffset(from + s.verb.width + Ui.px(LOOK.label.gap), math.floor((n - s.verb.height) / 2) + Ui.px(LOOK.label.down))
	s.w, s.h = from + s.verb.width + (small and Ui.px(LOOK.label.gap) + s.label.width or 0), n
	s.root.Size = UDim2.fromOffset(s.w, s.h)
	s.finger.Size = UDim2.fromOffset(math.max(s.w + Ui.px(24), LOOK.finger[1]), math.max(n + Ui.px(16), LOOK.finger[2]))
	s.finger.Visible = not keys
	s.x = nil
end
local down, up -- a press, further down
local function sign()
	local s = { w = 0, h = 0 }
	s.root = Instance.new("Frame")
	s.root.Name, s.root.BackgroundTransparency, s.root.Visible = "Sign", 1, false
	s.root.Parent = gui
	s.disc = Instance.new("Frame")
	s.disc.Name, s.disc.BackgroundTransparency, s.disc.Parent = "Disc", 1, s.root
	s.push = Instance.new("UIScale")
	s.push.Parent = s.disc
	local whole = UDim2.fromScale(1, 1)
	s.ring = Ui.paint(s.disc, "Ring1", 0, 0, 0, 0, { Name = "Ring", Size = whole })
	local gold = Ui.paint(s.disc, "Ring1", 0, 0, 0, 0, { Name = "Gold", Size = whole, ImageColor3 = C.GOLD, ZIndex = 2 })
	local fill = Instance.new("UIGradient") -- while he holds, the yellow climbs up in the ring
	fill.Rotation = -90
	fill.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.49, 0), NumberSequenceKeypoint.new(0.51, 1), NumberSequenceKeypoint.new(1, 1) })
	fill.Parent = gold
	s.line = {}
	function s.line.to(_, part, seconds)
		local goal = Vector2.new(0, 0.5 - math.clamp(part, 0, 1))
		if s.back then
			s.back:Cancel()
			s.back = nil
		end
		if seconds then
			s.back = TweenService:Create(fill, TweenInfo.new(seconds), { Offset = goal })
			s.back:Play()
		else
			fill.Offset = goal
		end
	end
	function s.line.whole(_, yes) -- nothing to hold: the ring is yellow from the start
		if yes then
			s.line:to(1)
		else
			s.line:to(0)
		end
	end
	s.hand = Ui.icon(s.disc, "Hand", LOOK.icon, C.WHITE)
	s.hand.AnchorPoint, s.hand.ZIndex = Vector2.new(0.5, 0.5), 3
	s.letter = Ui.text(s.disc, { text = "E", css = LOOK.key, color = C.WHITE, name = "Letter" })
	s.letter.gui.AnchorPoint, s.letter.gui.Position, s.letter.gui.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), 3
	s.pad = Instance.new("ImageLabel")
	s.pad.Name, s.pad.BackgroundTransparency, s.pad.AnchorPoint, s.pad.Position, s.pad.Size, s.pad.ScaleType, s.pad.Visible, s.pad.ZIndex = "Pad", 1, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.55, 0.55), Enum.ScaleType.Fit, false, 3
	s.pad.Parent = s.disc
	local function again()
		if s.finger and s.label then
			fit(s)
		end
	end
	local v, l = LOOK.verb, LOOK.label
	s.verb = Ui.text(s.root, { text = "", css = v.css, color = C.W, caps = true, shadow = true, sized = again, name = "Verb" })
	s.finger = Instance.new("TextButton")
	s.finger.Name, s.finger.Text, s.finger.BackgroundTransparency, s.finger.AutoButtonColor, s.finger.Selectable = "Finger", "", 1, false, false
	s.finger.AnchorPoint, s.finger.Position, s.finger.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), 5
	local function press(on)
		TweenService:Create(s.push, TweenInfo.new(on and 0.05 or 0.22, on and Enum.EasingStyle.Quad or Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = on and 0.86 or 1 }):Play()
	end
	s.finger.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and now and s.e == now then
			s.touch = input
			press(true)
			Ui.tick(0.6)
			down()
		end
	end)
	s.finger.InputEnded:Connect(function(input)
		if input == s.touch then
			s.touch = nil
			press(false)
			up()
		end
	end)
	s.finger.Parent = s.root
	s.label = Ui.text(s.root, { text = "", css = l.css, weight = l.weight, color = C.LABEL, shadow = true, sized = again, name = "Label" })
	local h = Instance.new("Highlight")
	h.Name, h.FillTransparency, h.OutlineColor, h.OutlineTransparency, h.DepthMode, h.Enabled = "UseOutline", 1, LOOK.outline.color, 1, Enum.HighlightDepthMode.Occluded, false
	h.Parent = workspace
	s.high = h
	fit(s)
	return s
end
UserInputService.InputEnded:Connect(function(input) -- the finger slid off the word before it let go
	for _, s in signs do
		if s.touch == input then
			s.touch = nil
			up()
		end
	end
end)
Ui.changed:Connect(function()
	for _, s in signs do
		fit(s)
	end
end)

local function small(x) -- only a small thing gets the line, never a wall or half a street
	if not x then
		return nil
	end
	local n = LOOK.outline.biggest
	local m = x:FindFirstAncestorOfClass("Model")
	if m and m.Parent ~= workspace then
		local size = m:GetExtentsSize()
		if math.max(size.X, size.Y, size.Z) <= n then
			return m
		end
	end
	return x:IsA("BasePart") and x.Transparency < 1 and math.max(x.Size.X, x.Size.Y, x.Size.Z) <= n and x or nil
end
local function outline(s, on)
	local h = s.high
	s.fade = TweenService:Create(h, TweenInfo.new(on and LOOK.show or LOOK.hide, Enum.EasingStyle.Sine), { OutlineTransparency = on and LOOK.outline.clear or 1 })
	s.fade:Play()
	if on then
		h.Enabled = true
	else
		local e = s.e
		task.delay(LOOK.hide + 0.02, function()
			if s.gone and s.e == e then
				h.Enabled, h.Adornee = false, nil
			end
		end)
	end
end
local shown -- the sign that is on
local function offer(e, thing)
	if shown then
		shown.gone = true
		Ui.hide(shown.root, LOOK.hide)
		outline(shown, false)
		shown = nil
	end
	now = e
	if e then
		turn = 3 - turn
		local s = signs[turn] or sign()
		signs[turn] = s
		s.e, s.gone, s.said = e, false, word(e)
		s.verb:set(s.said)
		s.label:set(e.o.label or "")
		s.line:whole(e.o.hold == nil)
		s.push.Scale = 0.7
		TweenService:Create(s.push, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		local mark = not e.man and (e.o.thing or small(thing)) or nil
		s.body = mark or not e.man and small(e.o.part) or nil
		place(s, workspace.CurrentCamera.CFrame)
		Ui.show(s.root, LOOK.show)
		s.high.Adornee = mark
		if mark then
			outline(s, true)
		else
			s.high.Enabled = false
		end
		shown = s
	end
	bell:Fire()
end

-- ============================================================ a press
local function finish(e) -- the hand has it
	waits[e] = nil
	if all[e.id] == e and e.o.press then
		task.spawn(e.o.press)
	end
	dirty = true
end
local function fire(e)
	local h = hooks[e.id]
	if h and h.press then
		waits[e] = WAIT
		dirty = true
		local once = false
		task.spawn(h.press, function()
			if not once and waits[e] then
				once = true
				finish(e)
			end
		end)
	else
		finish(e)
	end
end
local function letGo() -- too early, or it is not there any more
	local g = grip
	if g then
		grip = nil
		if shown and shown.e == g.e then
			shown.line:to(0, LOOK.back)
		end
		local h = hooks[g.e.id]
		if h and h.cancel then
			task.spawn(h.cancel)
		end
		if g.e.o.cancel then
			task.spawn(g.e.o.cancel)
		end
	end
end
function down()
	local e = now
	if not e or grip or waits[e] or not Control.reach() or e.o.test and not e.o.test() then
		return
	end
	local T = e.o.hold
	if T and T > 0 then
		local h = hooks[e.id]
		grip = { e = e, t = 0, T = T, lead = h and h.begin and 1.1 or 0 } -- first the hand gets there, then it fills (user, 2026-12-29). Use.reached says so, or it takes too long
		if h and h.begin then
			task.spawn(h.begin, T)
		end
		if e.o.begin then
			task.spawn(e.o.begin)
		end
	else
		fire(e)
	end
end
function up()
	letGo()
end
task.spawn(function() -- the button, E and X belong to HitHUD
	local hud = player:WaitForChild("PlayerGui"):WaitForChild("HitHUD", 120)
	if hud then
		hud:WaitForChild("UsePressed", 60).Event:Connect(function()
			down()
		end)
		hud:WaitForChild("UseReleased", 60).Event:Connect(function()
			up()
		end)
	end
end)

-- ============================================================ every frame
local Held = nil
local seek = 0
local function reading()
	Held = Held or Late.get("Held")
	return Held.up() and true or false
end
RunService:BindToRenderStep("Use", Enum.RenderPriority.Camera.Value + 6, function(dt)
	if next(all) == nil and not now or Control.still() then
		return
	end
	dt = math.min(dt, 0.1)
	clock += dt
	seek -= dt
	for e, left in waits do
		if left <= dt or all[e.id] ~= e then
			waits[e] = nil
			dirty = true
		else
			waits[e] = left - dt
		end
	end
	local eye = workspace.CurrentCamera.CFrame
	local can = Control.reach()
	if grip then
		local e = grip.e
		local far, angle = look(e, eye)
		if not can or all[e.id] ~= e or far > (e.o.reach or REACH) + 1.2 or angle > 75 or e.o.test and seek <= 0 and not e.o.test() then
			letGo()
			dirty = true
		else
			if grip.lead > 0 then
				grip.lead -= dt
			else
				grip.t += dt
			end
			if shown and shown.e == e then
				shown.line:to(grip.t / grip.T)
			end
			if grip.t >= grip.T then
				grip = nil
				fire(e)
			end
		end
	end
	if dirty or seek <= 0 then
		dirty, seek = false, 0.1
		if not grip then
			local e, thing = nil, nil
			if can and next(all) ~= nil and not reading() then
				e, thing = best(eye)
			end
			if e ~= now then
				offer(e, thing)
			elseif e and shown then
				local w = word(e)
				if w ~= shown.said then -- OPEN becomes SHUT
					shown.said = w
					shown.verb:set(w)
					bell:Fire()
				end
			end
		end
	elseif now and not can then
		offer(nil)
	end
	if shown then
		place(shown, eye)
	end
end)

-- ============================================================ for everybody
function Use.reached(id) -- his hand lies on it
	if grip and grip.e.id == id then
		grip.lead = 0
	end
end
function Use.add(id, o)
	local e = { id = id, o = o }
	local body = o.part and o.part:FindFirstAncestorOfClass("Model")
	e.man = body ~= nil and body:FindFirstChildOfClass("Humanoid") ~= nil -- who wants to grab a man has looked at him himself
	all[id] = e
	dirty = true
	return {
		remove = function()
			if all[id] == e then
				all[id] = nil
				waits[e] = nil
				if grip and grip.e == e then
					grip = nil
				end
				if now == e then
					offer(nil)
				end
				dirty = true
			end
		end,
	}
end
function Use.hook(id, h)
	hooks[id] = h
end
function Use.shown()
	if now and all[now.id] == now and not waits[now] then
		return now.id, shown and shown.said or word(now), now.o.label, now.o.hold
	end
	return nil
end
function Use.held()
	return grip and math.min(1, grip.t / grip.T) or nil
end
function Use.where(id)
	local e = all[id]
	return e and (e.o.part or e.o.at)
end
function Use.reset()
	letGo()
	table.clear(waits)
	dirty = true
end
return Use
