-- THE HIT: the eye at a glass (ReplicatedStorage.Scope, only on the client): the sight of the AWM and the binoculars. Picture, sway, breath, zoom, marks on people.
-- The view stays free: one finger, mouse or stick turns it, slower the closer the picture is (Control.lens). Whatever takes `hud` or `move` ends it: a fall, a scene, a grab. The pause only stops it.
--
-- Scope.on(kind, o)   kind = "awm" | "glass" (binoculars). o = {
--                       zoom = { 4, 8 }  times, the first one counts at the start. One entry = no button for it
--                       hold = 1.2       seconds a person has to stay in the middle (glass)
--                       away = true      he may lower the binoculars himself (button, key) -> Scope.Away
--                       low = -12        degrees: the view never goes lower (the edge of a roof) · night = true | false: light or dark cross, nothing = by the hour of the map }
-- Scope.off() · Scope.active() -> "awm" | "glass" | nil
-- Scope.sway() -> CFrame    where the cross stands beside the middle of the camera right now: a shot goes along camera.CFrame * Scope.sway(). It is in the picture already, nobody adds it to the camera
-- Scope.inside(x, y, rim)   is this point in the glass? Points beside the middle of the screen (x right, y down), rim = so far from its edge at least (6). The binoculars are two circles that lie over each other
-- Scope.next(by)            the next zoom step (+1, -1; nothing = round and round) · Scope.breathe(on) holds the breath, 3.5 s at most
-- Scope.ring(seconds, stay) a thin ring closes around the cross and is shut after so many seconds (a stroke of the bell), it stays shut for `stay` (0.35)
-- Scope.mark(who, on)       a person keeps the small sign he got when he was seen (true), or loses it (false). Scope.mark() = nobody has one any more
-- Scope.Spotted  BindableEvent(who)   glass: a person (attribute Who, in workspace.Enemies or workspace.Crowd) or a thing stayed in the middle for `hold` seconds. Once each until Scope.mark()
-- Scope.Away     BindableEvent(kind)  he lowered it himself
-- WORDS under the glass when somebody is seen: attribute Glass = "Feeds pigeons." on the model, or data.glass = { WHO = "Feeds pigeons." } of the mission. Attribute Closer = 13 on him: the glass goes so close by itself.
-- THINGS that can be found: data.glass = { FRAME = { thing = "name in the map" | mark = "name", words = "..", hold = 1, size = studs } }
-- BUTTONS on a phone: FIRE and AIM go to the gun through the events of HitHUD (FireDown FireUp AimPressed), nobody else has to know. Keys: Shift = breath, wheel or Z = zoom. Pad: L3 = breath, Y = zoom
local S = {}

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local Control = require(RS:WaitForChild("Control"))
local Ui = require(RS:WaitForChild("Ui"))
local KeyRow = require(RS:WaitForChild("KeyRow"))
local Late = require(RS:WaitForChild("Late"))
local Mix, Places = Late.get("Mix"), Late.get("Places")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

-- ============================================================ THE LOOK: all numbers, only here (points on an iPhone 11 unless something else stands there)
local LOOK = {
	awm = {
		high = 0.86, -- diameter of the glass, part of the height of the screen
		come = 0.10, go = 0.12, lens = 0.16, -- seconds
		zoom = { 4, 8 },
		sway = { rest = 10, held = 1, after = 17, low = 0.7 }, -- how far the cross wanders at most: normal, breath held, out of breath; x low when he crouches
		breath = { hold = 3.5, back = 3.0, gasp = 1.6 }, -- seconds
	},
	glass = {
		high = 0.94, come = 0.18, go = 0.16, lens = 0.22, -- high = diameter of each of the two circles
		zoom = { 4 },
		sway = { rest = 5, held = 1, after = 7, low = 0.7 },
		breath = { hold = 3.5, back = 3.0, gasp = 1.6 },
	},
	cross = { line = 1.25, gap = 20, post = 3.5, thin = 0.42, dot = 2, day = Color3.fromRGB(14, 14, 15), night = Color3.fromRGB(233, 230, 225), solid = 0.9 }, -- thin = part of the radius that has the fine line
	ring = { from = 90, to = 22, line = 1.5, solid = 0.85, stay = 0.35, go = 0.25 },
	seen = { near = 26, slip = 0.3, wide = 46, mark = 14, line = 2, under = 5, hold = 1.2 }, -- a person counts as in the middle up to `near`, `slip` seconds outside are forgiven, `wide` = the line that grows under his feet
	words = { css = 18, up = 0.80, stay = 2.6 }, -- up = part of the height of the screen
	closer = { after = 0.6, take = 0.35 },
	buttons = { -- to the middle of the button from the right (or left) and lower edge
		Fire = { right = 196, bottom = 112, size = 74, icon = "Fire", word = "FIRE", red = true },
		Breath = { left = 196, bottom = 112, size = 74, word = "BREATH" },
		Zoom = { right = 67, bottom = 133, size = 56, word = "ZOOM" },
		Aim = { right = 67, bottom = 214, size = 52, word = "AIM" },
	},
	order = { glass = 2, buttons = 5 },
}
-- the pictures: black with one round hole, or with two that lie over each other. wide = width by height, hole = radius of a hole, apart = its middle beside the middle, both as parts of the height
local PIC = { awm = { image = "ScopeTube", wide = 1, hole = 0.45, apart = 0 }, glass = { image = "GlassTwo", wide = 1.6, hole = 0.45, apart = 0.216 } }
local SLIP = 8 -- so far a finger on FIRE has to go before it turns the view, points

S.Spotted, S.Away = Instance.new("BindableEvent"), Instance.new("BindableEvent")

-- ============================================================ state
local rad, abs, max, min, sin, exp, tau = math.rad, math.abs, math.max, math.min, math.sin, math.exp, 2 * math.pi
local now -- what is on: { kind, look, o, token, step, .. } or nil
local marks = {} -- [who] = true: has been seen
local lean = Vector3.zero -- degrees (up, left) the cross is beside the middle
local V3, V2 = Vector3.new, Vector2.new

function S.active()
	return now and now.kind or nil
end
function S.sway()
	return now and CFrame.Angles(rad(lean.X), rad(lean.Y), 0) or CFrame.identity
end
local function fovOf(times)
	return 2 * math.deg(math.atan(math.tan(rad(35)) / times))
end
local function high() -- height of the picture in points
	return max(1, workspace.CurrentCamera.ViewportSize.Y)
end
local function degrees(points) -- so many points beside the middle of the screen
	return math.deg(math.atan(points / (high() / 2) * math.tan(rad(workspace.CurrentCamera.FieldOfView) / 2)))
end

-- ============================================================ the picture
local gui = Ui.gui("ScopeGlass", LOOK.order.glass, "full")
local function frame(parent, name, color, clear)
	local f = Instance.new("Frame")
	f.Name, f.BorderSizePixel, f.BackgroundColor3, f.BackgroundTransparency = name, 0, color or Color3.new(), clear or 0
	f.Parent = parent
	return f
end
local top = frame(gui, "Glass", nil, 1)
top.Size, top.Visible = UDim2.fromScale(1, 1), false
local tube = Instance.new("ImageLabel")
tube.Name, tube.BackgroundTransparency, tube.AnchorPoint, tube.Position, tube.Image = "Tube", 1, V2(0.5, 0.5), UDim2.fromScale(0.5, 0.5), Ui.image("ScopeTube")
tube.Parent = top
local sides = {} -- the black around the picture
for i, name in { "Left", "Right", "Top", "Bottom" } do
	sides[i] = frame(top, name)
end
local veil = Instance.new("ImageLabel") -- the dark that comes in from the edge while he holds his breath
veil.Name, veil.BackgroundTransparency, veil.AnchorPoint, veil.Position, veil.Image, veil.ImageTransparency = "Veil", 1, V2(0.5, 0.5), UDim2.fromScale(0.5, 0.5), Ui.image("ScopeVeil"), 1
veil.Parent = top
local cross = frame(top, "Cross", nil, 1)
cross.AnchorPoint, cross.Position = V2(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
local arms = {}
for i, d in { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } } do
	local fine, post = frame(cross, "Fine" .. i), frame(cross, "Post" .. i)
	fine.AnchorPoint, post.AnchorPoint = V2(0.5, 0.5), V2(0.5, 0.5)
	arms[i] = { x = d[1], y = d[2], fine = fine, post = post }
end
local dot = frame(cross, "Dot")
dot.AnchorPoint, dot.Position = V2(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
Instance.new("UICorner", dot).CornerRadius = UDim.new(0.5, 0)
local bell = frame(top, "Bell", nil, 1)
bell.AnchorPoint, bell.Position, bell.Visible = V2(0.5, 0.5), UDim2.fromScale(0.5, 0.5), false
Instance.new("UICorner", bell).CornerRadius = UDim.new(0.5, 0)
local bellLine = Instance.new("UIStroke")
bellLine.Color, bellLine.Parent = Ui.C.W, bell

local radius, apart = 178, 0 -- of the glass, and how far the middles of the two stand beside the middle: points
local function even(n)
	return max(2, math.floor(n / 2 + 0.5) * 2)
end
local function layout()
	local look = now and now.look or LOOK.awm
	local w, h = Ui.screen()
	radius = math.floor(h * look.high / 2 + 0.5)
	local pic = PIC[now and now.kind or "awm"]
	local side = even(radius / pic.hole)
	local wide = even(side * pic.wide)
	apart = side * pic.apart
	tube.Image, tube.Size, veil.Size = Ui.image(pic.image), UDim2.fromOffset(wide, side), UDim2.fromOffset(side, side)
	local x, y = math.ceil((w - wide) / 2) + 2, math.ceil((h - side) / 2) + 2 -- two points under the picture: no gap
	sides[1].Size, sides[1].Position = UDim2.new(0, max(0, x), 1, 0), UDim2.fromOffset(0, 0)
	sides[2].Size, sides[2].Position = UDim2.new(0, max(0, x), 1, 0), UDim2.new(1, -max(0, x), 0, 0)
	sides[3].Size, sides[3].Position = UDim2.new(1, 0, 0, max(0, y)), UDim2.fromOffset(0, 0)
	sides[4].Size, sides[4].Position = UDim2.new(1, 0, 0, max(0, y)), UDim2.new(0, 0, 1, -max(0, y))
	for i, f in sides do
		f.Visible = i <= 2 and x > 2 or i > 2 and y > 2
	end
	local c, k = LOOK.cross, Ui.k()
	local gap, thin = c.gap * k / 2, radius * c.thin
	for _, a in arms do
		local function line(f, from, to, thick)
			local long, mid = to - from, (from + to) / 2
			f.Size = a.x ~= 0 and UDim2.fromOffset(long, thick) or UDim2.fromOffset(thick, long)
			f.Position = UDim2.new(0.5, a.x * mid, 0.5, a.y * mid)
		end
		line(a.fine, gap, thin, c.line * k)
		line(a.post, thin, radius, c.post * k)
	end
	dot.Size = UDim2.fromOffset(c.dot * k, c.dot * k)
	bellLine.Thickness = LOOK.ring.line * k
end
local function paint() -- dark lines by day, light ones at night
	local night = now and now.o.night
	if night == nil then
		local t = Lighting.ClockTime
		night = t < 6.4 or t > 18.2
	end
	local c = LOOK.cross
	for _, a in arms do
		for _, f in { a.fine, a.post } do
			f.BackgroundColor3, f.BackgroundTransparency = night and c.night or c.day, 1 - c.solid
		end
	end
	dot.BackgroundColor3, dot.BackgroundTransparency = Ui.C.RED, 0
end

-- ============================================================ the ring of the bell
local ring -- { t, T, stay }
function S.ring(seconds, stay)
	ring = { t = 0, T = max(0.05, tonumber(seconds) or 0.8), stay = tonumber(stay) or LOOK.ring.stay }
end
local function bellStep(dt)
	local r = ring
	if not r then
		return
	end
	r.t += dt
	local L, k = LOOK.ring, Ui.k()
	local u = min(1, r.t / r.T)
	local d = even(2 * (L.from + (L.to - L.from) * u) * k)
	local solid = L.solid * min(1, r.t / 0.08)
	if r.t > r.T + r.stay then
		solid *= 1 - (r.t - r.T - r.stay) / L.go
	end
	if solid <= 0 and r.t > r.T then
		ring, bell.Visible = nil, false
		return
	end
	bell.Visible = now ~= nil and now.kind == "awm"
	bell.Size = UDim2.fromOffset(d, d)
	bellLine.Transparency = 1 - solid
	bellLine.Color = u >= 1 and r.t <= r.T + r.stay and Ui.C.RED or Ui.C.W
end

-- ============================================================ breath and sway
function S.breathe(on)
	local n = now
	if not n or n.holds == (on == true) then
		return
	end
	if on and (n.air <= 0.12 or n.gasp > 0) then
		return -- first he has to breathe
	end
	n.holds = on == true
	if n.buttons.Breath then
		n.buttons.Breath:on(n.holds)
	end
	Mix.at(nil, "breath", { take = on and 1 or 2 })
end
local function swayStep(n, dt)
	local W, B = n.look.sway, n.look.breath
	if n.holds then
		n.air = max(0, n.air - dt / B.hold)
		if n.air <= 0 then
			S.breathe(false)
			n.gasp = B.gasp
		end
	else
		n.air = min(1, n.air + dt / B.back)
	end
	n.gasp = max(0, n.gasp - dt)
	local goal = n.gasp > 0 and W.after or n.holds and W.held or W.rest
	if player:GetAttribute("Crouch") == true then
		goal *= W.low
	end
	n.wide += (goal - n.wide) * (1 - exp(-dt * (n.holds and 9 or 3.2)))
	n.t += dt
	local t, a = n.t, n.wide * Ui.k()
	-- he breathes (up and down), the arms drift, the heart beats: three waves that never meet again
	local x = 0.60 * sin(tau * 0.17 * t + 2.1) + 0.32 * sin(tau * 0.40 * t) + 0.08 * sin(tau * 1.90 * t + 0.4)
	local y = 0.68 * sin(tau * 0.25 * t) + 0.24 * sin(tau * 0.43 * t + 0.7) + 0.08 * sin(tau * 2.30 * t)
	local beat = (t * 1.15) % 1
	y += (beat < 0.16 and sin(beat / 0.16 * math.pi) or 0) * 0.9 / max(n.wide, 1)
	local come = min(1, n.t / 0.5) -- the first moment is still
	lean = V3(degrees(y * a * come), degrees(x * a * come), 0)
	local shake = Control.shake
	if shake < 0.05 then -- somebody who switched the shaking off holds the rifle still
		lean = Vector3.zero
		Control.lean("scope", nil)
	else
		Control.lean("scope", lean / shake) -- Control makes it smaller again by the setting
	end
	veil.ImageTransparency = 1 - 0.85 * max(0, 1 - n.air / 0.7) ^ 1.5
end

-- ============================================================ zoom
local function closer(n, times, seconds)
	n.times = times
	Control.lens(fovOf(times), seconds or n.look.lens)
end
function S.next(by)
	local n = now
	if not n or #n.steps < 2 then
		return
	end
	n.step = by and math.clamp(n.step + by, 1, #n.steps) or n.step % #n.steps + 1
	closer(n, n.steps[n.step], 0.18)
	if n.buttons.Zoom then
		n.buttons.Zoom:word("X" .. n.steps[n.step % #n.steps + 1])
	end
end

-- ============================================================ people in the glass
local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
local pool = {} -- { who, model or nil, at = function -> middle, foot, half }
local pooled = -9
local function group()
	pcall(function()
		rays.CollisionGroup = "Sight"
	end)
end
local function words(who, model)
	local g = model and model:GetAttribute("Glass")
	local data = Places.data and Places.data()
	local e = data and data.glass and data.glass[who]
	return g or type(e) == "string" and e or type(e) == "table" and e.words or nil
end
local function gather() -- who can be looked at. Twice a second is enough
	table.clear(pool)
	for _, box in { workspace:FindFirstChild("Enemies") or false, workspace:FindFirstChild("Crowd") or false } do
		for _, m in box and box:GetChildren() or {} do
			local who, root = m:GetAttribute("Who"), m:FindFirstChild("HumanoidRootPart")
			if who and root and not m:GetAttribute("Dead") then
				table.insert(pool, { who = who, model = m, root = root, half = 2.4, hold = nil })
			end
		end
	end
	local data = Places.data and Places.data()
	for who, e in data and data.glass or {} do
		if type(e) == "table" and (e.thing or e.mark) then
			local thing = e.thing and Places.thing(e.thing)
			local cf = e.mark and Places.mark(e.mark) or thing and (thing:IsA("Model") and thing:GetPivot() or thing:IsA("BasePart") and thing.CFrame)
			if cf then
				table.insert(pool, { who = who, thing = thing or nil, at = cf.Position, half = (e.size or 1.5) / 2, hold = e.hold })
			end
		end
	end
end
local function middle(p) -- of a person or a thing, and how far down his feet are
	return p.at or p.root.Position
end
local function clear(p, eye) -- nothing between us?
	rays.FilterDescendantsInstances = { player.Character or workspace.CurrentCamera, workspace.CurrentCamera }
	local to = middle(p) + (p.model and V3(0, 0.9, 0) or Vector3.zero)
	local hit = workspace:Raycast(eye, (to - eye) * 0.995, rays)
	return not hit or p.model and hit.Instance:IsDescendantOf(p.model) or p.thing and (hit.Instance == p.thing or hit.Instance:IsDescendantOf(p.thing)) or not p.model and (hit.Position - to).Magnitude < 2
end
local box = frame(top, "People", nil, 1)
box.Size = UDim2.fromScale(1, 1)
local lines = {} -- [who] = the line under his feet
local function lineOf(who)
	local l = lines[who]
	if not l then
		l = frame(box, "Line")
		l.AnchorPoint = V2(0.5, 0)
		lines[who] = l
	end
	return l
end
local say -- { text, strip, till }
local function speak(text)
	if not say then
		local strip = Ui.strip(gui, "say")
		strip.gui.AnchorPoint = V2(0.5, 1)
		local t = Ui.text(strip.gui, { text = "", css = LOOK.words.css, weight = "Medium", color = Ui.C.SAY, sized = function(self)
			strip:fit(self.width, self.height)
		end })
		say = { strip = strip, text = t }
		strip.gui.Visible = false
	end
	say.strip.gui.Position = UDim2.new(0.5, 0, LOOK.words.up, 0)
	say.text:set(text)
	Ui.show(say.strip, 0.12)
	say.till = LOOK.words.stay
end
function S.mark(who, on)
	if who == nil then
		table.clear(marks)
	else
		marks[who] = on ~= false or nil
	end
end
function S.inside(x, y, rim)
	if not now then
		return false
	end
	local side, r = max(0, abs(x) - apart), radius - (rim or 6)
	return side * side + y * y < r * r
end
local function place(p, wide, color) -- the line under him, hidden when he is out of the glass
	local camera = workspace.CurrentCamera
	local l = lineOf(p.who)
	local foot = middle(p) - V3(0, p.model and 3 or p.half, 0)
	local v, on = camera:WorldToViewportPoint(foot)
	local c = camera.ViewportSize / 2
	local dx, dy = v.X - c.X, v.Y - c.Y
	local seen = on and wide > 0.5 and S.inside(dx, dy)
	l.Visible = seen
	if seen then
		local k = Ui.k()
		l.Size = UDim2.fromOffset(wide * k, max(1, LOOK.seen.line * k))
		l.Position = UDim2.new(0.5, dx, 0.5, dy + LOOK.seen.under * k)
		l.BackgroundColor3 = color
	end
end
local sees = {} -- [who] = { asked at, he is not behind something }
local function lookStep(n, dt)
	local camera = workspace.CurrentCamera
	local L, k = LOOK.seen, Ui.k()
	if n.t - pooled > 0.5 or n.t < pooled then
		pooled = n.t
		gather()
	end
	for _, l in lines do
		l.Visible = false
	end
	local eye = camera.CFrame
	local best, far
	if n.kind == "glass" then
		local per = high() / 2 / math.tan(rad(camera.FieldOfView) / 2) -- points per stud at one stud
		for _, p in pool do
			local at = middle(p) + (p.model and V3(0, 0.6, 0) or Vector3.zero)
			local v = eye:PointToObjectSpace(at)
			if v.Z < -4 and (p.at or p.root.Parent) then
				local x, y = v.X / -v.Z * per, v.Y / -v.Z * per
				local tall = p.half / -v.Z * per
				local d = max(abs(x) - tall * 0.35, abs(y) - tall, 0)
				if d < L.near * k and (not far or abs(x) < far) and not marks[p.who] then
					best, far = p, abs(x)
				end
			end
		end
		n.lookAt = (n.lookAt or 0) - dt
		if best and (best.who ~= n.asked or n.lookAt <= 0) then
			n.asked, n.lookAt, n.free = best.who, 0.15, clear(best, eye.Position)
		end
		if best and not n.free then
			best = nil
		end
		local hold = best and best.hold or n.hold
		if best and best.who ~= n.who then
			if n.out > L.slip or not n.who then
				n.who, n.part, n.watched = best.who, 0, best
				n.out = 0
			else
				n.out += dt
			end
		elseif best then
			n.out = 0
			n.part += dt / hold
			local m = best.model
			local near = m and m:GetAttribute("Closer")
			if near and n.part * hold >= LOOK.closer.after and not n.close then
				n.close = true
				closer(n, near, LOOK.closer.take)
			end
			if n.part >= 1 then
				marks[best.who] = true
				local w = words(best.who, m)
				if w then
					speak(w)
				end
				S.Spotted:Fire(best.who)
				n.who, n.part = nil, 0
				return
			end
		elseif n.who then
			n.out += dt
			if n.out > L.slip then
				n.who, n.part, n.watched = nil, 0, nil
			end
		end
		if n.close and not n.who and n.out > L.slip then
			n.close = nil
			closer(n, n.steps[n.step], LOOK.closer.take)
		end
		if n.who and n.watched then
			place(n.watched, L.wide * min(1, n.part), Ui.C.W)
		end
	end
	for _, p in pool do
		if marks[p.who] and (p.at or p.root.Parent) then
			local c = sees[p.who]
			if not c or n.t < c[1] or n.t - c[1] > 0.2 then -- behind a tower there is no line in the air
				c = { n.t, clear(p, eye.Position) }
				sees[p.who] = c
			end
			if c[2] then
				place(p, L.mark, Ui.C.RED)
			end
		end
	end
end

-- ============================================================ hands: buttons, keys, pad
local hands = Ui.gui("ScopeHud", LOOK.order.buttons, "safe")
local fingers = {} -- [InputObject] = { x, y, turning }: a finger on FIRE still turns the view
local function tell(event) -- the gun listens to the events of the HUD, wherever the button stands
	local hud = pg:FindFirstChild("HitHUD")
	local e = hud and hud:FindFirstChild(event)
	if e then
		e:Fire()
	end
end
local function lower()
	local n = now
	if n and n.kind == "awm" then
		tell("AimPressed")
	elseif n and n.o.away then
		S.off()
		S.Away:Fire(n.kind)
	end
end
local function buttons(n)
	if not Ui.touch() then
		local list = {}
		if n.kind == "awm" then
			table.insert(list, { "Shift", LOOK.buttons.Breath.word, pad = "ButtonL3" })
		end
		if #n.steps > 1 then
			table.insert(list, { "Z", LOOK.buttons.Zoom.word, pad = "ButtonY" })
		end
		if n.o.away then
			table.insert(list, { "E", LOOK.buttons.Aim.word, pad = "ButtonB" })
		end
		if #list > 0 then
			n.keys = KeyRow.new(hands, list)
		end
		return
	end
	local B = LOOK.buttons
	local function add(name, down, up)
		local b = Ui.round(hands, B[name])
		n.buttons[name] = b
		b.down:Connect(down)
		if up then
			b.up:Connect(up)
		end
		b.gui.Visible = false
		Ui.show(b.gui, n.look.come)
		return b
	end
	if n.kind == "awm" then
		add("Fire", function(input)
			fingers[input] = { input.Position.X, input.Position.Y, false }
			tell("FireDown")
		end, function(input)
			fingers[input or 0] = nil
			tell("FireUp")
		end)
		add("Aim", lower):on(true)
		add("Breath", function()
			S.breathe(true)
		end, function()
			S.breathe(false)
		end)
	elseif n.o.away then
		add("Aim", lower):on(true)
	end
	if #n.steps > 1 then
		add("Zoom", function()
			S.next()
		end):word("X" .. n.steps[2])
	end
end
local KC = Enum.KeyCode
UIS.InputBegan:Connect(function(input, typed)
	if not now or typed or Control.still() then
		return
	end
	local key = input.KeyCode
	if key == KC.LeftShift or key == KC.RightShift or key == KC.ButtonL3 then
		S.breathe(true)
	elseif key == KC.Z or key == KC.ButtonY then
		S.next()
	elseif (key == KC.E or key == KC.ButtonB) and now.kind == "glass" then
		lower()
	end
end)
UIS.InputEnded:Connect(function(input)
	local key = input.KeyCode
	if now and (key == KC.LeftShift or key == KC.RightShift or key == KC.ButtonL3) then
		S.breathe(false)
	end
end)
UIS.InputChanged:Connect(function(input)
	if not now or Control.still() then
		return
	end
	local f = fingers[input]
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		S.next(input.Position.Z > 0 and 1 or -1)
	elseif f then
		local x, y = input.Position.X, input.Position.Y
		local dx, dy = x - f[1], y - f[2]
		if f[3] then
			Control.drag(dx, dy)
		elseif dx * dx + dy * dy < SLIP * SLIP then
			return
		end
		f[1], f[2], f[3] = x, y, true
	end
end)

-- ============================================================ on and off
local function step(dt)
	local n = now
	if not n or Control.still() then
		return
	end
	dt = min(dt, 0.1)
	swayStep(n, dt)
	bellStep(dt)
	lookStep(n, dt)
	if say and say.till then
		say.till -= dt
		if say.till <= 0 then
			say.till = nil
			Ui.hide(say.strip, 0.16)
		end
	end
	local low = n.o.low
	if low then
		local pitch = math.deg(math.asin(math.clamp(workspace.CurrentCamera.CFrame.LookVector.Y, -1, 1)))
		if pitch < low then
			Control.turn(0, low - pitch)
		end
	end
end

function S.off()
	local n = now
	if not n then
		return
	end
	now = nil
	table.clear(fingers)
	RunService:UnbindFromRenderStep("ScopeView")
	Control.lean("scope", nil)
	Control.lens(nil, n.look.go)
	lean, ring, bell.Visible = Vector3.zero, nil, false
	for _, b in n.buttons do
		b:release()
		Ui.hide(b.gui, n.look.go, function()
			b.gui:Destroy()
		end)
	end
	if n.keys then
		n.keys:Destroy()
	end
	if say and say.till then
		say.till = nil
		Ui.hide(say.strip, 0.1)
	end
	Ui.hide(top, n.look.go)
	n.token:free({ blend = 0 })
end

function S.on(kind, o)
	local look = LOOK[kind] or error("Scope.on: awm or glass, not " .. tostring(kind), 2)
	if now then
		if now.kind == kind then
			return
		end
		S.off()
	end
	o = o or {}
	local steps = type(o.zoom) == "table" and #o.zoom > 0 and o.zoom or type(o.zoom) == "number" and { o.zoom } or look.zoom
	local n = { kind = kind, look = look, o = o, steps = steps, step = 1, t = 0, wide = 0, air = 1, gasp = 0, holds = false, buttons = {}, hold = tonumber(o.hold) or LOOK.seen.hold, part = 0, out = 0 }
	-- the lowest rank: everything more important ends it by itself. The binoculars need both hands
	n.token = Control.take("ride", kind == "glass" and { "hud", "move", "act", "arms" } or { "hud", "move" }, { tag = "scope", noStick = true, lost = function()
		if now == n then
			S.off()
		end
	end })
	if not n.token then
		return
	end
	now, pooled = n, -9
	group()
	layout()
	paint()
	cross.Visible = kind == "awm"
	veil.ImageTransparency = 1
	Ui.show(top, look.come)
	closer(n, steps[1], look.lens)
	buttons(n)
	RunService:BindToRenderStep("ScopeView", Enum.RenderPriority.Camera.Value + 2, step) -- before the guns (203) and the leans (204)
end
Ui.changed:Connect(function()
	if now then
		layout()
	end
end)

return S
