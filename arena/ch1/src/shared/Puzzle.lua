-- THE HIT: the three small games (ReplicatedStorage.Puzzle, only on the client): what he sees, hears and touches. The rules are in PuzzleRules.
-- P.hack(id, level, o)   his phone at the box of a camera: one line from side to side, round the dark fields, against the clock
-- P.pick(id, level, o)   a lock cut open: he lifts the pins with a nail, one after the other, and stops on the click
-- P.dial(id, level, o)   the wheel of a safe and the needle of Marco's stethoscope: right, left, right, it trembles close to the number
--   They yield and give true (done) or false (he left, he was hit, he fell, somebody more important came). level 1 to 3.
--   o, or data.puzzles[id] of the mission: { level, numbers = { 9, 17, 30 } (dial, else new ones), again = true (dial: forget what he has found),
--   only = 2 (dial: this turn is only for the second number, the first one stands there already, the wheel is where he left it: people talk between the turns) }
-- P.Step  BindableEvent(kind, id, n)  a number of the safe has fallen, pin n stands: the mission may let somebody speak. The game goes on
-- P.Slip  BindableEvent(kind, id, n)  mistake number n: it made a noise, a camera turns ..
-- P.open() -> kind, id or nil · P.leave() ends it like the button
-- One finger is enough for all three, anywhere on the glass. Keys: arrows or WASD, E leaves. Pad: stick or cross, B leaves. A safe remembers the numbers he has found when he comes back.
local P = {}

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local Control = require(RS:WaitForChild("Control"))
local Rules = require(RS:WaitForChild("PuzzleRules"))
local Ui = require(RS:WaitForChild("Ui"))
local KeyRow = require(RS:WaitForChild("KeyRow"))
local Late = require(RS:WaitForChild("Late"))
local Motion = require(RS:WaitForChild("GunMotion"))
local Mix, Places, Arms = Late.get("Mix"), Late.get("Places"), Late.get("Arms")
local player = Players.LocalPlayer
local C = Ui.C
local V2, V3 = Vector2.new, Vector3.new
local abs, max, min, exp, sin, cos, rad, pi = math.abs, math.max, math.min, math.exp, math.sin, math.cos, math.rad, math.pi

-- ============================================================ THE LOOK: all numbers, only here. Points on an iPhone 11 (414 high), everything grows with the height of the screen
local LOOK = {
	order = 5, base = 414,
	come = 0.18, go = 0.16, over = 0.9, -- fade in, fade out, how long he looks at what he has done
	leave = { left = 62, bottom = 62, size = 56, word = "LEAVE" },
	help = { css = 16, weight = "Medium", color = C.HELP, top = 24, stay = 6 }, -- on the dark glass of all words, above the game: the lower middle stays free for voices
	hack = { -- his own phone on its side, both hands on it. Studs from the eye (x right, y up, -z ahead), then all of it `near` times as big and as far away: the same picture, but never inside a wall
		near = 0.7, at = V3(0, 0.07, -0.96), nod = -5, lens = 62,
		glass = V3(1.39, 0.71, 0.01), front = 0.068, hand = V3(0.80, -0.27, -0.21), arm = V3(0.6, -1, 0.8), roll = 18,
		below = V3(0, -1.15, 0.2), tilt = { -48, 0, 7 }, -- where it comes from, how it lies there
		up = { 2.6, 0.9, 2.1, 0.85 }, down = { 3.4, 1, 3.4, 1 }, away = 0.22, -- springs: Hz and damping of the way, then of the wrist. away = seconds it goes down
		sway = { 0.0035, 1.5, 0.0024, 0.9 }, -- he breathes: up and down, to the sides: studs, speed
		glow = { Color3.fromRGB(196, 206, 232), 0.5, 5 },
		-- the picture on its glass, in points of the glass
		canvas = V2(1042, 532), ground = Color3.fromRGB(9, 9, 10), side = 150, top = 62, low = 34, gap = 5, corner = 8,
		light = Color3.fromRGB(56, 56, 59), dark = Color3.fromRGB(14, 14, 15), edge = 0.84,
		line = 11, head = 28, color = C.W, wrong = 0.32,
		time = { h = 4, y = 30, late = 0.3 }, -- late = the part of the time that is red
		eye = { size = 74, line = 5, pupil = 22, looks = 14, shut = 0.22 }, -- the eye of the camera at the far end follows the line. In the end it is shut
		count = 60,
	},
	pick = {
		unit = 87.5, -- points for one unit of the picture lock.py draws (10.24 x 5.12)
		travel = 150, -- the thumb goes so far for the whole way of a pin
		lift = 0.66, -- the whole way of a pin in units
		foot = -1.16, shear = 0.42, top = 1.92, radius = 0.27, driver = 0.77, key = 1.68,
		pins = { [3] = { -1.75, 0.10, 1.95 }, [4] = { -2.05, -0.65, 0.75, 2.15 }, [5] = { -2.3, -1.15, 0, 1.15, 2.3 } },
		bore = { 0.72, 2.70, 0.71 }, -- the picture of a bore: wide, high, its middle
		keySpeed = 0.55, -- of the whole way in a second with a key
	},
	dial = {
		x = -103, y = 0.465, radius = 150, wide = 552, -- the wheel: points beside the middle of the screen, part of the height, radius of the disc. wide = so much has to fit on a narrow screen
		drag = 0.30, quick = 0.0011, -- beside the wheel: numbers for one point sideways, and more the faster he pulls
		keys = { 6, 46, 2.2 }, tap = 0.22, -- a key: numbers a second at the start, at most, seconds until then. tap = shorter than this it is one number
		numbers = { x = 204, y = 0.40, css = 44, gap = 14 }, -- beside the middle of the screen
	},
}

local HOLD = { scale = LOOK.hack.near } -- his arms as big as the phone
P.Step, P.Slip = Instance.new("BindableEvent"), Instance.new("BindableEvent")

-- ============================================================ what the three share
local run -- the game that is open
local saved = {} -- [id of a safe] = what he has found already
local gui = Ui.gui("Puzzle", LOOK.order, "full")
gui.Enabled = false

local function make(class, parent, props)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function box(parent, name, color, clear, z)
	return make("Frame", parent, { Name = name, BorderSizePixel = 0, BackgroundColor3 = color or C.BLACK, BackgroundTransparency = clear or 0, ZIndex = z or 1 })
end
local function picture(parent, name, z)
	return make("ImageLabel", parent, { Name = name, BackgroundTransparency = 1, BorderSizePixel = 0, Image = Ui.image(name), ZIndex = z or 1 })
end
local function round(n)
	return math.floor(n + 0.5)
end
local function put(o, x, y, w, h) -- by its middle, points of the screen
	o.AnchorPoint = V2(0.5, 0.5)
	o.Position, o.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
end
local function sound(name, o)
	Mix.at(nil, name, o)
end
local function leave(why)
	local r = run
	if r and not r.over then
		r.over, r.result, r.stay = true, false, 0
		r.why = why
	end
end
function P.leave()
	leave("left")
end
function P.open()
	if run then
		return run.kind, run.id
	end
	return nil
end
local function step(r, n)
	P.Step:Fire(r.kind, r.id, n)
end
local function slip(r)
	r.slips += 1
	P.Slip:Fire(r.kind, r.id, r.slips)
end
local function done(r, stay)
	r.over, r.result, r.stay = true, true, stay or LOOK.over
end

local GAME = {} -- kind -> { new(r) -> rules, build(r), layout(r, w, h, u), step(r, dt), down up move key steer, help }

-- ============================================================ HACK
-- Everything stands on the glass of the real thing in his hands, so it moves with it. A finger on the screen is followed through to the glass
local hack = { real = true } -- real = no picture over the world: he sees what goes on around him
GAME.hack = hack
hack.help = { touch = "One line to the other side. Not over the dark.", keys = "One line to the other side. Not over the dark." }
local phone -- { parts = { { part, place } }, glass, gui }: made once
local function phoneOf()
	if phone then
		return phone
	end
	local L, K = LOOK.hack, LOOK.hack.near
	local side = CFrame.Angles(0, 0, rad(90)) -- its upper edge to the left
	local parts = {}
	local function add(p, place)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Parent = nil
		table.insert(parts, { p, place })
	end
	local things = RS:FindFirstChild("HeldThings")
	local from = things and things:FindFirstChild("Phone") -- the same phone he reads his messages on (Held)
	if from then
		local m = from:Clone()
		m:ScaleTo(K)
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p.Name ~= "Cracks" and p.Name ~= "Screen" then
				add(p, side * p.CFrame)
			end
		end
	else
		add(make("Part", nil, { Name = "Body", Size = V3(1.64, 0.8, 0.12) * K, Color = Color3.fromRGB(23, 23, 26), Material = Enum.Material.SmoothPlastic }), CFrame.identity)
	end
	local glass = make("Part", nil, { Name = "Display", Size = L.glass * K, Color = Color3.fromRGB(8, 9, 12), Material = Enum.Material.SmoothPlastic })
	add(glass, CFrame.new(0, 0, L.front * K))
	local g = make("SurfaceGui", glass, {
		Name = "Glass", Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = L.canvas, LightInfluence = 0, Brightness = 1.15, ClipsDescendants = true, ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	make("SurfaceLight", glass, { Name = "Glow", Face = Enum.NormalId.Back, Color = L.glow[1], Brightness = L.glow[2], Range = L.glow[3], Angle = 130, Shadows = false })
	local folder = Instance.new("Folder")
	folder.Name = "PuzzlePhone"
	phone = { parts = parts, glass = glass, gui = g, folder = folder }
	return phone
end
function hack.new(r)
	return Rules.hack(r.level)
end
function hack.build(r)
	local L, g = LOOK.hack, r.game
	r.phone = phoneOf()
	r.phone.gui:ClearAllChildren()
	r.glass = box(r.phone.gui, "Glass", L.ground, 0, 1)
	r.glass.Size = UDim2.fromScale(1, 1)
	r.fields = {}
	for i = 1, g.w * g.h do
		local f = box(r.glass, "Field" .. i, L.light, 0, 3)
		make("UICorner", f, { CornerRadius = UDim.new(0, L.corner) })
		local edge = make("UIStroke", f, { Color = C.WHITE, Transparency = L.edge, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
		r.fields[i] = { gui = f, edge = edge, dark = 0, red = 0 }
	end
	r.bars = {} -- pieces of the line, from the middle of a field to the middle of the next
	r.plug = box(r.glass, "Begin", L.color, 0, 5)
	r.eye = box(r.glass, "Eye", L.color, 1, 5)
	make("UICorner", r.eye, { CornerRadius = UDim.new(0.5, 0) })
	r.lid = make("UIStroke", r.eye, { Color = L.color, Thickness = L.eye.line, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	r.pupil = box(r.eye, "Pupil", L.color, 0, 5)
	make("UICorner", r.pupil, { CornerRadius = UDim.new(0.5, 0) })
	r.shut = 0
	r.head = box(r.glass, "Head", L.color, 0, 6)
	make("UICorner", r.head, { CornerRadius = UDim.new(0.5, 0) })
	r.time = box(r.glass, "Time", C.WHITE, 0.88, 4)
	r.left = box(r.time, "Left", L.color, 0, 4)
	r.count = Ui.text(r.glass, { text = "", css = L.count, weight = "Bold", color = C.RED, k = false })
	r.count.gui.AnchorPoint, r.count.gui.Position, r.count.gui.ZIndex, r.count.gui.Visible = V2(0.5, 0.5), UDim2.fromScale(0.5, 0.5), 8, false
	-- the numbers of the glass never change: laid out once
	r.cell = math.floor(min((L.canvas.X - 2 * L.side) / g.w, (L.canvas.Y - L.top - L.low) / g.h))
	r.x0, r.y0 = round((L.canvas.X - g.w * r.cell) / 2), round(L.top + (L.canvas.Y - L.top - L.low - g.h * r.cell) / 2)
	r.time.Position, r.time.Size = UDim2.fromOffset(r.x0, L.time.y), UDim2.fromOffset(g.w * r.cell, L.time.h)
	r.way, r.wrist = { p = 0, v = 0 }, { p = 0, v = 0 }
	hack.grid(r)
	hack.draw(r)
end
local function spot(r, field) -- middle of a field on the glass
	local c, row = r.game:where(field)
	return r.x0 + (c - 0.5) * r.cell, r.y0 + (row - 0.5) * r.cell
end
function hack.grid(r)
	local L, g = LOOK.hack, r.game
	for i, f in r.fields do
		local x, y = spot(r, i)
		put(f.gui, x, y, r.cell - L.gap, r.cell - L.gap)
	end
	local _, y = spot(r, g.from)
	put(r.plug, r.x0 / 2, y, r.x0, L.line)
	_, y = spot(r, g.to)
	r.eyeX, r.eyeY = r.x0 + g.w * r.cell + r.x0 / 2, y
end
local function bar(r, i)
	local b = r.bars[i]
	if not b then
		b = box(r.glass, "Line" .. i, LOOK.hack.color, 0, 5)
		make("UICorner", b, { CornerRadius = UDim.new(0.5, 0) })
		r.bars[i] = b
	end
	return b
end
function hack.draw(r) -- the line runs through the middle of the fields, never under the finger
	local L, g = LOOK.hack, r.game
	local n = #g.line
	for i = 1, max(#r.bars, n - 1) do
		local b = bar(r, i)
		b.Visible = i < n
		if i < n then
			local x1, y1 = spot(r, g.line[i])
			local x2, y2 = spot(r, g.line[i + 1])
			put(b, (x1 + x2) / 2, (y1 + y2) / 2, abs(x2 - x1) + L.line, abs(y2 - y1) + L.line)
			b.BackgroundColor3, b.BackgroundTransparency = L.color, 0
		end
	end
	r.head.Visible = n > 0
	if n > 0 then
		r.hx, r.hy = spot(r, g.line[n])
		put(r.head, r.hx, r.hy, L.head, L.head)
	else
		r.hx = nil
	end
	r.plug.BackgroundTransparency = n > 0 and 0 or 0.4
end
local function toFields(r, x, y) -- a point of the screen, seen through to the glass, in fields
	local glass, c = r.phone.glass, LOOK.hack.canvas
	local ray = workspace.CurrentCamera:ViewportPointToRay(x, y)
	local o, d = glass.CFrame:PointToObjectSpace(ray.Origin), glass.CFrame:VectorToObjectSpace(ray.Direction)
	local t = (glass.Size.Z / 2 - o.Z) / min(d.Z, -0.01)
	return ((0.5 + (o.X + d.X * t) / glass.Size.X) * c.X - r.x0) / r.cell, ((0.5 - (o.Y + d.Y * t) / glass.Size.Y) * c.Y - r.y0) / r.cell
end
local function said(r, e)
	local g = r.game
	if e == "dark" or e == "late" then -- his line turns red and is gone
		r.red = 1
		if e == "dark" and g.bad then
			r.fields[g.bad].red = 1
		end
		sound("beep_code", { take = 3 })
		slip(r)
		return
	elseif e == "step" then
		sound("beep_key", { loud = 0.5 })
	elseif e == "open" then
		hack.grid(r)
	elseif e == "done" then
		sound("cam_lens")
		done(r, 0.9)
	end
	hack.draw(r)
end
function hack.down(r, x, y)
	said(r, r.game:down(toFields(r, x, y)))
end
function hack.move(r, x, y)
	local e = r.game:move(toFields(r, x, y))
	if e then
		said(r, e)
	end
end
function hack.up(r)
	r.game:up()
end
function hack.key(r, dx, dy)
	local e = r.game:key(dx, dy)
	if e then
		said(r, e)
	end
end
function hack.hold(r, dt) -- where the phone is in this frame, and his hands on it
	local L, K = LOOK.hack, LOOK.hack.near
	local s = r.closing and L.down or L.up
	local goal = r.closing and 0 or 1
	local u, w = Motion.spring(r.way, goal, s[1], s[2], dt), Motion.spring(r.wrist, goal, s[3], s[4], dt)
	local a, t = L.sway, r.age
	local eye = workspace.CurrentCamera.CFrame
	local at = L.at + L.below * (1 - u) + V3(a[3] * sin(a[4] * t), a[1] * sin(a[2] * t), 0)
	local P = eye * CFrame.new(at * K) * CFrame.Angles(rad(L.nod + L.tilt[1] * (1 - w)), rad(L.tilt[2] * (1 - w)), rad(L.tilt[3] * (1 - w)))
	local folder = r.phone.folder
	for _, x in r.phone.parts do
		x[1].CFrame = P * x[2]
		if x[1].Parent ~= folder then
			x[1].Parent = folder
		end
	end
	if folder.Parent ~= workspace.CurrentCamera then
		folder.Parent = workspace.CurrentCamera
	end
	local mirror = V3(-1, 1, 1)
	local R, Left = P * (L.hand * K), P * (L.hand * mirror * K)
	Arms.pose("puzzle", Arms.world(eye, R, R + eye:VectorToWorldSpace(L.arm), K, -L.roll), Arms.world(eye, Left, Left + eye:VectorToWorldSpace(L.arm * mirror), K, L.roll), HOLD)
	return u
end
function hack.away(r) -- out of the world
	r.phone.folder.Parent = nil
	r.phone.gui:ClearAllChildren()
end
function hack.step(r, dt)
	local L, g = LOOK.hack, r.game
	local up = hack.hold(r, dt)
	if not r.ready then
		r.ready = up > 0.93 and not r.closing
	end
	local e = r.ready and not r.over and g:step(dt)
	if e then
		said(r, e)
	end
	local seen = g:seen()
	local lock = g.locked and 0.55 or 0
	r.dim = (r.dim or 0) + (lock - (r.dim or 0)) * (1 - exp(-12 * dt))
	for i, f in r.fields do
		local want = g.dark[i] and seen or 0
		f.dark += (want - f.dark) * (1 - exp(-14 * dt))
		f.red = max(0, f.red - dt / (L.wrong * 2))
		f.gui.BackgroundColor3 = L.light:Lerp(L.dark, max(f.dark, r.dim)):Lerp(C.RED, f.red)
		f.edge.Transparency = L.edge + (1 - L.edge) * max(f.dark, r.dim)
	end
	if r.red then
		r.red -= dt / L.wrong
		local clear = 1 - max(0, r.red)
		for _, b in r.bars do
			b.BackgroundColor3, b.BackgroundTransparency = C.RED, clear
		end
		r.head.BackgroundColor3, r.head.BackgroundTransparency = C.RED, clear
		if r.red <= 0 then
			r.red = nil
			r.head.BackgroundColor3, r.head.BackgroundTransparency = L.color, 0
			hack.draw(r)
		end
	end
	local part = g.locked and 0 or g.left / (g.level.time + (g.slips > 0 and min(g.slips, 4) * 2 or 0))
	r.left.Size = UDim2.fromScale(math.clamp(part, 0, 1), 1)
	r.left.BackgroundColor3 = part < L.time.late and C.RED or L.color
	r.count.gui.Visible = g.locked ~= nil and not r.red
	if g.locked then
		r.count:set(tostring(math.ceil(g.locked)))
	end
	-- the eye looks where the line is; when the line has reached it, it is shut
	local E = L.eye
	r.shut = math.clamp(r.shut + (g.done and dt or -dt) / E.shut, 0, 1)
	local s = r.shut * r.shut * (3 - 2 * r.shut)
	put(r.eye, r.eyeX, r.eyeY, E.size, E.size + (E.line - E.size) * s)
	local dx, dy = (r.hx or 0) - r.eyeX, (r.hy or r.eyeY) - r.eyeY
	local far = max(1, math.sqrt(dx * dx + dy * dy))
	local px, py = dx / far * E.looks, dy / far * E.looks
	r.px, r.py = (r.px or px) + (px - (r.px or px)) * (1 - exp(-9 * dt)), (r.py or py) + (py - (r.py or py)) * (1 - exp(-9 * dt))
	put(r.pupil, E.size / 2 + r.px, (E.size + (E.line - E.size) * s) / 2 + r.py * (1 - s), E.pupil, E.pupil * (1 - s))
	r.pupil.Visible = s < 0.9
end

-- ============================================================ PICK
local pick = {}
GAME.pick = pick
pick.help = { touch = "Push the pin up. Stop on the click.", keys = "Hold W. Let go on the click." }
function pick.new(r)
	return Rules.pick(r.level)
end
function pick.build(r)
	local n = #r.game.pins
	r.back = { picture(r.top, "Ui_LockA", 1), picture(r.top, "Ui_LockB", 1) }
	r.pins = {}
	for i = 1, n do
		local bore = picture(r.top, "Ui_LockBore", 2)
		local key, driver, spring = picture(r.top, "Ui_LockKey", 3), picture(r.top, "Ui_LockDriver", 3), picture(r.top, "Ui_LockSpring", 3)
		r.pins[i] = { bore = bore, key = key, driver = driver, spring = spring, flash = 0 }
	end
	r.tool = picture(r.top, "Ui_LockTool", 4)
	r.nail = picture(r.top, "Ui_LockNail", 5)
	r.line = box(r.top, "Shear", C.W, 0.55, 6) -- the line that has to be free
	r.nailX, r.nailY, r.turn = nil, 0, 0
end
function pick.layout(r, w, h, u)
	local L = LOOK.pick
	u *= max(1, w / u / (10.24 * L.unit)) -- it fills the widest screen too
	r.cx, r.cy, r.k, r.u = w / 2, h * 0.47, L.unit * u, u
	for i, half in r.back do
		put(half, r.cx + (i * 2 - 3) * 2.56 * r.k, r.cy, 5.12 * r.k + 1, 5.12 * r.k)
	end
	for i, x in L.pins[#r.game.pins] do
		put(r.pins[i].bore, r.cx + x * r.k, r.cy - L.bore[3] * r.k, L.bore[1] * r.k, L.bore[2] * r.k)
	end
end
local function xy(r, x, y) -- from the units of the picture to the screen
	return r.cx + x * r.k, r.cy - y * r.k
end
function pick.down(r, _, y)
	r.grip, r.from = y, r.game.goal
end
function pick.move(r, _, y)
	if r.grip then
		r.game:want(r.from + (r.grip - y) / (LOOK.pick.travel * r.u))
	end
end
function pick.up(r) -- the nail stays where it is for a moment, then the spring pushes the pin down
	r.grip, r.rest = nil, 0.35
end
function pick.steer(r, _, y, dt) -- a key or a stick is held
	r.game:want(r.game.goal + y * LOOK.pick.keySpeed * dt)
	r.steers = true
end
function pick.step(r, dt)
	local L, g = LOOK.pick, r.game
	if r.steers then
		r.steers, r.rest = false, 0.35
	elseif not r.grip then
		r.rest = max(0, (r.rest or 0) - dt)
		if r.rest <= 0 then
			g:want(g.goal * exp(-7 * dt))
		end
	end
	local was = g.now
	local e = not r.over and g:step(dt)
	if e == "click" then
		sound("pick_pin")
		r.pins[g.now].flash = 1
	elseif e == "soft" then
		sound("pick_pin", { loud = 0.35 })
	elseif e == "set" then
		sound("key_turn", { take = 2, loud = 0.6 })
		step(r, was)
		if r.grip then -- the next pin begins from where the thumb is
			r.grip, r.from = r.lastY, 0
		end
	elseif e == "slip" or e == "fell" then
		sound("pick_slip")
		r.grip = nil
		slip(r)
	elseif e == "done" then
		sound("lock_open", { take = 1 })
		step(r, was)
		done(r, 1.0)
	end
	r.turn += ((g.done and 1 or g.turned * 0.22) - r.turn) * (1 - exp(-10 * dt))
	local at = L.pins[#g.pins]
	for i, p in r.pins do
		local pin = g.pins[i]
		local long = L.shear - L.foot - pin.at * L.lift -- the lower pin is so long that its top stands on the line when it is right
		local lift = pin.lift * L.lift
		local x = at[i]
		local d = L.radius * 2 * 1.185
		local bottom = L.foot + lift
		-- the lower pin: its picture is as long as the longest one, the upper end is cut off
		local kw, kh = d * r.k, (long + 0.04) * r.k
		local px, py = xy(r, x, bottom + (long - 0.04) / 2)
		p.key.ImageRectOffset, p.key.ImageRectSize = V2(0, round((L.key - long) * 300)), V2(192, round((long + 0.04) * 300))
		put(p.key, px, py, kw, kh)
		local foot = bottom + long + 0.012
		px, py = xy(r, x, foot + L.driver / 2)
		put(p.driver, px, py, kw, (L.driver + 0.06) * r.k)
		local from = foot + L.driver
		px, py = xy(r, x, (from + L.top) / 2)
		put(p.spring, px, py, kw, max(4, (L.top - from) * r.k))
		p.flash = max(0, p.flash - dt / 0.35)
		local shade = pin.set and 1 or i == g.now and 0.9 or 0.62
		local c = Color3.new(shade, shade, shade)
		p.key.ImageColor3, p.driver.ImageColor3, p.spring.ImageColor3 = c, c, c
	end
	-- the line glows where the pin under the nail is right
	local p = r.pins[min(g.now, #r.pins)]
	local x, y = xy(r, at[min(g.now, #at)], L.shear)
	put(r.line, x, y, 0.62 * r.k, max(1, 1.5 * r.u))
	r.line.BackgroundTransparency = 1 - max(0.25, p.flash)
	-- the nail goes to the next pin and lifts it
	local pin = g.pins[min(g.now, #g.pins)]
	local wantX = at[min(g.now, #at)] + (g.busy > 0 and -0.35 or 0)
	local wantY = L.foot + (g.done and 0 or pin.lift * L.lift) - (g.busy > 0 and 0.12 or 0)
	r.nailX = (r.nailX or wantX - 1.4) + (wantX - (r.nailX or wantX - 1.4)) * (1 - exp(-13 * dt))
	r.nailY += (wantY - r.nailY) * (1 - exp(-26 * dt))
	local long, high = 8.82, 1.0 -- size of the picture of the nail, its tip lies at 0.12 from the right edge and 0.4 from the top
	local a = math.atan2(r.nailY - (L.foot - 0.1), 7) -- he lifts it from far away
	local tx, ty = xy(r, r.nailX + 0.05, r.nailY)
	local dx, dy = (-long / 2 + 0.12) * r.k, (-high / 2 + 0.4 + 0.25) * -r.k
	put(r.nail, tx + dx * cos(a) + dy * sin(a), ty - dx * sin(a) + dy * cos(a), long * r.k, high * r.k)
	r.nail.Rotation = -math.deg(a)
	local kx, ky = xy(r, -3.75, -1.18)
	put(r.tool, kx + 0.62 * r.k, ky + 1.85 * r.k, 1.95 * r.k, 4.0 * r.k)
	r.tool.Rotation = r.turn * 9
end

-- ============================================================ DIAL
local dial = {}
GAME.dial = dial
dial.help = { touch = "Turn slowly. Stop where the needle trembles.", keys = "A and D turn. Stop where the needle trembles." }
function dial.new(r)
	local o = r.o
	local s = not o.again and saved[r.id] or nil
	local only = tonumber(o.only)
	if only and o.numbers then
		local from = o.numbers[only - 1] or 0
		s = { list = o.numbers, n = only, pos = from, angle = -from, last = only }
	end
	return Rules.dial(r.level, nil, o.numbers, s)
end
function dial.build(r)
	r.back = { picture(r.top, "Ui_SafeA", 1), picture(r.top, "Ui_SafeB", 1) }
	r.disc = picture(r.top, "Ui_SafeDial", 2)
	r.shine = picture(r.top, "Ui_SafeShine", 3)
	r.needle = picture(r.top, "Ui_SafeNeedle", 4)
	r.speed, r.shook = 0, 0
	local N = LOOK.dial.numbers
	r.words = {}
	for i = 1, #r.game.list do
		r.words[i] = Ui.text(r.top, { text = "--", css = N.css, weight = "Bold", color = C.GREY, k = false, space = 1 })
		r.words[i].gui.ZIndex = 5
	end
	r.arrow = Ui.text(r.top, { text = "", css = 16, weight = "SemiBold", color = C.HELP, k = false, space = 2, caps = true })
	r.arrow.gui.ZIndex = 5
end
function dial.layout(r, w, h, u)
	local L = LOOK.dial
	u = min(u, w / L.wide)
	r.u, r.dx, r.dy, r.radius = u, w / 2 + L.x * u, h * L.y, L.radius * u
	local k = r.radius / 0.375 -- points for one stud of the safe
	for i, half in r.back do -- the middle of the door lies 0.2 beside the wheel
		put(half, r.dx + (0.2 + (i * 2 - 3) * 0.64) * k, r.dy, 1.28 * k + 1, 1.28 * k)
	end
	put(r.disc, r.dx, r.dy, 0.80 * k, 0.80 * k)
	put(r.shine, r.dx, r.dy, 0.80 * k, 0.80 * k)
	r.nk = k
	local N = L.numbers
	local x = w / 2 + N.x * u
	for i, t in r.words do
		t:size(N.css * u)
		t.gui.AnchorPoint = V2(0.5, 0.5)
		t.gui.Position = UDim2.fromOffset(x + (i - (#r.words + 1) / 2) * (N.css * 1.05 + N.gap) * u, h * N.y)
	end
	r.arrow:size(16 * u)
	r.arrow.gui.AnchorPoint, r.arrow.gui.Position = V2(0.5, 0.5), UDim2.fromOffset(x, h * N.y + 48 * u)
end
function dial.down(r, x, y)
	local ox, oy = x - r.dx, y - r.dy
	r.on = ox * ox + oy * oy < (r.radius * 1.12) ^ 2 -- on the wheel he turns it, beside it he pulls sideways
	r.last = r.on and math.atan2(oy, ox) or x
end
function dial.move(r, x, y, dt)
	if not r.last then
		return
	end
	if r.on then
		local a = math.atan2(y - r.dy, x - r.dx)
		local d = (a - r.last + pi) % (2 * pi) - pi
		r.last = a
		r.game:turn(d / (2 * pi) * 100)
	else
		local d = (x - r.last) / r.u
		r.last = x
		r.game:turn(d * (LOOK.dial.drag + min(1.2, abs(d) * LOOK.dial.quick * 60)))
	end
end
function dial.up(r)
	r.last = nil
end
function dial.key(r, dx) -- a short press = one number, a long one turns on
	if dx ~= 0 then
		r.game:turn(dx)
		r.taps = LOOK.dial.tap
	end
end
function dial.steer(r, x, _, dt)
	local K = LOOK.dial.keys
	r.taps = (r.taps or 0) - dt
	r.steers = true
	if r.taps > 0 or x == 0 then
		return
	end
	r.held = (r.held or 0) + dt
	r.game:turn(x * (K[1] + (K[2] - K[1]) * min(1, r.held / K[3]) ^ 1.6) * dt)
end
function dial.step(r, dt)
	local L, g = LOOK.dial, r.game
	if not r.steers then
		r.held = 0
	end
	r.steers = false
	local n = g.n
	local e = not r.over and g:step(dt)
	if g.ticks > 0 then
		sound(g.deep and "dial_deep" or "dial_tick", { loud = g.off > 0 and 0.4 or 1 })
		if g.deep then
			r.shook = 1
		end
	end
	g.ticks, g.deep = 0, false
	if e == "fell" or e == "done" then
		sound("dial_deep", { loud = 1.6 })
		saved[r.id] = not r.o.only and g:state() or nil
		step(r, n)
		if e == "done" then
			sound("safe_open")
			done(r, 1.2)
		end
	elseif e == "slip" then
		sound("pick_scrape")
		slip(r)
	end
	r.disc.Rotation = g.angle * 3.6
	-- the needle leans on the steel beside the wheel. It trembles with what moves inside
	r.shook = max(0, r.shook - dt / 0.25)
	r.t = (r.t or 0) + dt
	local a = g.near * 1.6 + r.shook * 1.2
	local shake = a * (sin(r.t * 71) + 0.6 * sin(r.t * 113 + 1))
	local off = g.off > 0 and min(1, g.off / 0.25) or 0
	local k = r.nk
	put(r.needle, r.dx - 0.98 * k + shake * 0.6 - off * 40 * r.u, r.dy + 0.30 * k + shake + off * 26 * r.u, 1.2 * k, 0.9 * k)
	r.needle.Rotation = shake * 0.22 - off * 6
	for i, t in r.words do
		if i < g.n then
			t:set(string.format("%02d", g.list[i]))
			t:color(C.W)
		elseif i == g.n then
			t:set(string.format("%02d", round(g.pos) % 100))
			t:color(g.near > 0.6 and C.WHITE or C.GREY)
		else
			t:set("--")
			t:color(C.LOCK)
		end
	end
	r.arrow:set(g.done and "" or g.way == 1 and "RIGHT" or "LEFT")
end

-- ============================================================ fingers, keys, stick
local KC = Enum.KeyCode
local ARROWS = { [KC.W] = { 0, 1 }, [KC.Up] = { 0, 1 }, [KC.S] = { 0, -1 }, [KC.Down] = { 0, -1 }, [KC.A] = { -1, 0 }, [KC.Left] = { -1, 0 }, [KC.D] = { 1, 0 }, [KC.Right] = { 1, 0 },
	[KC.DPadUp] = { 0, 1 }, [KC.DPadDown] = { 0, -1 }, [KC.DPadLeft] = { -1, 0 }, [KC.DPadRight] = { 1, 0 }, [KC.Space] = { 0, 1 } }
local AWAY = { [KC.E] = true, [KC.Backspace] = true, [KC.ButtonB] = true }
local pressed = {} -- keys that are down
local stick = V3(0, 0, 0)
local function playing()
	return run ~= nil and run.ready and not run.over and not Control.still()
end
local function where(input) -- a point on the whole screen
	local o = gui.AbsolutePosition
	return input.Position.X - o.X, input.Position.Y - o.Y
end
UIS.InputBegan:Connect(function(input, taken)
	if not playing() then
		return
	end
	local kind = input.UserInputType
	if kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 then
		if not taken and not run.finger then
			run.finger = input
			local x, y = where(input)
			run.lastY = y
			run.G.down(run, x, y)
		end
		return
	end
	local key = input.KeyCode
	if AWAY[key] then
		leave("left")
	elseif ARROWS[key] and not pressed[key] then
		pressed[key] = true
		if run.G.key then
			run.G.key(run, ARROWS[key][1], -ARROWS[key][2])
		end
	end
end)
UIS.InputChanged:Connect(function(input)
	if not run then
		return
	end
	local kind = input.UserInputType
	if run.finger and (input == run.finger or kind == Enum.UserInputType.MouseMovement and run.finger.UserInputType == Enum.UserInputType.MouseButton1) then
		if playing() then
			local x, y = where(input)
			run.lastY = y
			run.G.move(run, x, y)
		end
	elseif input.KeyCode == KC.Thumbstick1 or input.KeyCode == KC.Thumbstick2 then
		stick = input.Position
	end
end)
UIS.InputEnded:Connect(function(input)
	pressed[input.KeyCode] = nil
	if run and (input == run.finger or run.finger and input.UserInputType == Enum.UserInputType.MouseButton1 and run.finger.UserInputType == input.UserInputType) then
		run.finger = nil
		if not run.over then
			run.G.up(run)
		end
	end
end)
UIS.WindowFocusReleased:Connect(function()
	table.clear(pressed)
	stick = V3(0, 0, 0)
	if run and run.finger then
		run.finger = nil
		run.G.up(run)
	end
end)
local function steer(r, dt) -- keys that are held, and the stick
	local x, y = 0, 0
	for key in pressed do
		x += ARROWS[key][1]
		y += ARROWS[key][2]
	end
	if stick.Magnitude > 0.25 then
		x += stick.X
		y += stick.Y
	end
	x, y = math.clamp(x, -1, 1), math.clamp(y, -1, 1)
	if r.G.steer and (x ~= 0 or y ~= 0) then
		r.G.steer(r, x, y, dt)
	elseif r.G.key and stick.Magnitude > 0.6 then -- one field for every push of the stick
		if not r.pushed then
			r.pushed = true
			local side = abs(stick.X) > abs(stick.Y)
			r.G.key(r, side and math.sign(stick.X) or 0, side and 0 or -math.sign(stick.Y))
		end
	else
		r.pushed = false
	end
end

-- ============================================================ open and shut
local ALL = { "camera", "look", "move", "act", "arms", "hud" }
local function layout(r)
	local w, h = Ui.screen()
	if r.G.layout then
		r.G.layout(r, w, h, h / LOOK.base)
	end
	if r.help then
		r.help.gui.Position = UDim2.new(0.5, 0, 0, round(LOOK.help.top * h / LOOK.base))
	end
end
local function finish(r) -- everything of it goes, whatever happened
	if run ~= r then
		return
	end
	run = nil
	RunService:UnbindFromRenderStep("PuzzleStep")
	table.clear(pressed)
	if r.G.away then
		r.G.away(r)
	end
	if r.button then
		r.button:release()
	end
	r.token:free({ look = r.look, blend = 0.12 })
	Mix.state("play")
	local top = r.shade
	Ui.hide(top, LOOK.go, function()
		top:Destroy()
		if not run then
			gui.Enabled = false
		end
	end)
	task.spawn(r.wake, r.result == true)
end
local function frame(dt)
	local r = run
	if not r or Control.still() then
		return
	end
	dt = min(dt, 0.1)
	r.age += dt
	if not r.begun then
		if not (Control.armsReady() or r.age > 0.5) then
			return
		end
		r.begun, r.ready = true, not r.G.real -- the phone has to come up first
	end
	if not r.over then
		local h = r.hum
		if h and (h.Health <= 0 or not h.Parent) then
			leave("died")
		else
			steer(r, dt)
		end
	end
	r.G.step(r, dt)
	if r.help and r.age > LOOK.help.stay then
		Ui.hide(r.help, 0.4)
		r.help = nil
	end
	if r.over then
		r.stay -= dt
		if r.stay <= 0 and r.G.away and not r.closing then -- the phone goes down
			r.closing, r.stay = true, LOOK.hack.away
		elseif r.stay <= 0 then
			finish(r)
		end
	end
end
local knows = {} -- games he has done once: no help line any more
local function play(kind, id, level, o)
	if run then
		return false
	end
	local data = Places.data and Places.data()
	local e = data and data.puzzles and data.puzzles[id] or {}
	o = table.clone(o or {})
	for k, v in e do
		if o[k] == nil then
			o[k] = v
		end
	end
	local cam = workspace.CurrentCamera
	local r = { kind = kind, id = id, level = e.level or level or 1, o = o, G = GAME[kind], age = 0, slips = 0, result = false, look = cam.CFrame.LookVector }
	local from = cam.CFrame
	r.token = Control.take("puzzle", ALL, { tag = kind, noStick = true, longest = 175, cam = function()
		return from, r.G.real and 70 + (LOOK.hack.lens - 70) * min(1, r.age / 0.35) or 70 -- he leans in
	end, lost = function()
		r.result = false
		finish(r)
	end })
	if not r.token then
		return false
	end
	run = r
	r.hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	gui.Enabled = true
	r.shade = box(gui, "Game", C.BG, r.G.real and 1 or 0, 1)
	r.shade.Size, r.shade.Visible = UDim2.fromScale(1, 1), false
	r.top = box(r.shade, "Top", C.BLACK, 1, 1)
	r.top.Size, r.top.ClipsDescendants = UDim2.fromScale(1, 1), true
	r.game = r.G.new(r)
	r.G.build(r)
	if Ui.touch() then
		r.button = Ui.round(r.shade, { left = LOOK.leave.left + Ui.safe(), bottom = LOOK.leave.bottom + select(4, Ui.safe()), size = LOOK.leave.size, word = LOOK.leave.word, name = "Leave" })
		r.button.gui.ZIndex = 9
		r.button.down:Connect(function()
			leave("left")
		end)
	else
		KeyRow.new(r.shade, { { "E", LOOK.leave.word, pad = "ButtonB" } }).ZIndex = 9
	end
	if not knows[kind] then
		local strip = Ui.strip(r.shade, "say")
		strip.gui.AnchorPoint, strip.gui.ZIndex = V2(0.5, 0), 9
		Ui.text(strip.gui, { text = r.G.help[Ui.touch() and "touch" or "keys"], css = LOOK.help.css, weight = LOOK.help.weight, color = LOOK.help.color, sized = function(self)
			strip:fit(self.width, self.height)
		end })
		r.help = strip
	end
	layout(r)
	r.G.step(r, 0)
	Ui.show(r.shade, LOOK.come)
	Mix.state("puzzle")
	RunService:BindToRenderStep("PuzzleStep", Enum.RenderPriority.Camera.Value + 3, frame)
	local co = coroutine.running()
	r.wake = function(result)
		if result then
			knows[kind] = true
		end
		task.spawn(co, result)
	end
	return coroutine.yield()
end
Ui.changed:Connect(function()
	if run then
		layout(run)
	end
end)
local hit = RS:FindFirstChild("PlayerHit")
local function struck()
	leave("hit")
end
if hit then
	hit.OnClientEvent:Connect(struck)
else
	RS.ChildAdded:Connect(function(x)
		if x.Name == "PlayerHit" and x:IsA("RemoteEvent") then
			x.OnClientEvent:Connect(struck)
		end
	end)
end

function P.hack(id, level, o)
	return play("hack", id, level, o)
end
function P.pick(id, level, o)
	return play("pick", id, level, o)
end
function P.dial(id, level, o)
	return play("dial", id, level, o)
end
return P
