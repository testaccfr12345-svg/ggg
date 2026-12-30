-- THE HIT: everything in a map that moves, breaks or can be used (StarterPlayerScripts). For ALL maps: a map says with attributes what a thing is, no map has a script of its own.
-- A thing = a part or a Model anywhere in the map. A closed door stands in the map closed, everything as it is before the story has touched it.
--
-- 1. MOVES WITH A FLAG. Attributes: Flag = "vault" (or "!alarm": while it is not set), Kind, and where it needs them:
--      Seconds (how long, else the time that fits the kind) · Delay · Sound, SoundEnd, SoundShut (names of Mix) · Thin = true: never solid. What is solid is done by the server (Maps)
--      door    turns around its pivot (put it into the hinge): Open = CFrame in its own space, or Angle = degrees around y (95)
--      slide   Open = CFrame, or Move = Vector3 in its own space (sliding door, drawer, lift, crate that is pushed)      lever = the same as door, quick (switch, handle)
--      shutter rolls up: Open = studs (7), Top = height of the drum in the world (what is over it is not seen)
--      swing   a wing that falls open by its own weight: Angle (100), Fade (2.4), Wave (3.1)
--      drop    falls down (rope, padlock): Fall = studs, Gone = true: lies out of sight then
--      show    is only there once the flag is set      hide = until it is set      item = the same as hide, and also gone when the use with its Id was used
--      dark    lit window or lamp glass that goes out: Order = 1, 2, 3 .. one after the other
--      spin    turns around its pivot as long as the flag is set: Spin = degrees a second (a fan, a press), SpinAxis = Vector3 (1, 0, 0). It comes to rest slowly
--      Grip = 0..1: it already moves so far while the button of the use with the name of its flag is held (LIFT)
--      car     a vehicle on rails: Flag set = it stands at the end of Path. Without Flag it is out of the world until the director drives it
-- 2. BREAKS OR SOUNDS WHEN IT IS HIT. Kind, Id = its name in the events shotAt:Id and broke:Id (flag broke_<Id>, so it stays broken), Noise = studs it is heard
--      lamp neon (its glass: parts named Glass, Tube, Red ..) · bottle glass carglass crate (fall to pieces, a crate needs an Id: then its place is free) · plaster (a wall: every shot takes a piece) · radio · camera (Follow = true: its Head turns after him until it is broken) · bin (falls over, also when he runs into it)
--      can (jumps away, again and again) · barrel · alarm (a car: lights and noise for 8 s) · sheet (loose steel on the floor) · dog (a door with a dog behind it: barks when he walks past upright within Reach, or when it bangs near by. Shake = degrees)
--    ALWAYS MOVES A LITTLE, no Kind and no flag: Spin, SpinAxis (turns for ever) · Swing = degrees to each side, SwingAxis (chain, hanging lamp) · Wind (the same, stronger with the storm: curtain, awning)
--      Knock = true: a loose sign, every 3 to 5 s the wind lifts it and it falls back with a knock, until the flag KnockUntil is set. All of them around their pivot
-- 3. CAN BE USED. A part in the folder Uses, its name = the id, the event is use:<id>. Attributes (or the same words with small letters in data.uses, the data wins):
--      Verb "OPEN" · Label · Hold (s) · Reach (6) · Need = flag or tool he must have, several with a comma, "!x" = must not have · Without = event when he tries it and lacks it (else there is no word at all)
--      Flag = sets this flag by itself, a door needs no line in a mission · Toggle = true: open and shut again, VerbOn = word while it is open · Again = true: can be used many times · Always = true: also in a beat that does not wait for it
--      Keep = true: his hand decides (HOLD, LET GO): hold:<id> when he takes it, free:<id> when he lets go too early, use:<id> when he held on for all of Hold
--      Paper, Photo = id of what he reads (or an entry of the same id in papers), Thread = key in data.threads (a phone). The word shows only while the beat that runs (or the part) waits for use:<id> or away:<id>
-- 4. LIES BESIDE A FALLEN MAN: data.loot (form: Loot). 5. A fallen man's gun: he walks over it, event rounds:<WHO>, once
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local remote = RS:WaitForChild("Mission")
local Clock, Places, Lines, Loot, Drive = require(RS:WaitForChild("Clock")), require(RS:WaitForChild("Places")), require(RS:WaitForChild("Lines")), require(RS:WaitForChild("Loot")), require(RS:WaitForChild("Drive"))
local Use, Held = require(RS:WaitForChild("Use")), require(RS:WaitForChild("Held"))
local Chapter = require(RS:WaitForChild("Missions"):WaitForChild("Chapter"))

local function bindable(name) -- one of the client's own bells: whoever comes first makes it
	local e = RS:FindFirstChild(name)
	if not e then
		e = Instance.new("BindableEvent")
		e.Name = name
		e.Parent = RS
	end
	return e
end
local Struck = bindable("Struck") -- instance, "bullet" "fist" "blade" "slam" "step" "sneak", point, direction: guns, fists, steps ring it
local Late = require(RS:WaitForChild("Late"))
Late.wait({ "Mix", "Graphics", "Debris" }, 0)
local Foley = require(RS:WaitForChild("Foley"))
local function sound(where, name, o)
	if name and name ~= "" and Late.has("Mix", "at") then
		pcall(Late.get("Mix").at, where, name, o)
	end
end
local function event(name)
	remote:FireServer("event", name)
end

local map -- the one we know
local movers, things, cars, items = {}, {}, {}, {} -- movers: flag -> list. things: part or model -> what it is. items: use id -> list of parts
local moving = {} -- movers on their way
local handles = {} -- prompts: id -> handle of Use
local pressed = {} -- id -> when he used it: the word waits for the answer of the server
local lying = {} -- loot id -> { model, handle }
local taken = {} -- men whose rounds he has
local eyes, dogs = {}, {} -- cameras whose head turns after him, dogs behind doors
local airs = {} -- what always moves a little
local follow

-- ===== 1. things that move with a flag =====
local TIME = { door = 0.9, slide = 0.8, lever = 0.22, shutter = 1.6 }
local function partsOf(x)
	local list = x:IsA("BasePart") and { x } or {}
	for _, p in ipairs(x:GetDescendants()) do
		if p:IsA("BasePart") then
			table.insert(list, p)
		end
	end
	return list
end
local function glide(u) -- starts from rest, is fastest early, comes to rest: a heavy thing that is pushed once
	if u >= 1 then
		return 1
	end
	local x = 5.8 * u
	return (1 - (1 + x) * math.exp(-x)) / 0.9794
end
local HIDE = { "Light", "ParticleEmitter", "Beam", "Trail", "SurfaceGui", "BillboardGui", "Highlight", "Fire", "Smoke" }
local function seen(e, on) -- there or not, with everything that hangs on it
	if e.seen == on then
		return
	end
	e.seen = on
	for _, p in ipairs(e.parts) do
		p.LocalTransparencyModifier = on and 0 or 1
	end
	if not e.more then
		e.more = {}
		for _, d in ipairs(e.x:GetDescendants()) do
			for _, class in ipairs(HIDE) do
				if d:IsA(class) then
					table.insert(e.more, { d, d.Enabled })
				end
			end
			if d:IsA("Decal") then
				table.insert(e.more, { d, d.Transparency })
			end
		end
	end
	for _, m in ipairs(e.more) do
		if m[1]:IsA("Decal") then
			m[1].Transparency = on and m[2] or 1
		else
			m[1].Enabled = on and m[2]
		end
	end
end
local cfs = {}
local function base(e) -- where its pivot is as long as it is shut: a handle goes along with its door
	return e.up and e.up.cf and e.up.cf * e.off or e.pivot
end
local function write(e, cf) -- the whole thing by its pivot
	e.cf, e.own = cf, base(e):ToObjectSpace(cf)
	if #e.parts == 1 then
		e.parts[1].CFrame = cf * e.rel[1]
	elseif #e.parts > 1 then
		table.clear(cfs)
		for i, rel in ipairs(e.rel) do
			cfs[i] = cf * rel
		end
		workspace:BulkMoveTo(e.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	if e.kids then
		for _, kid in ipairs(e.kids) do
			write(kid, base(kid) * (kid.own or CFrame.identity))
		end
	end
end
local MOVE = {}
function MOVE.door(e, k)
	write(e, base(e) * CFrame.identity:Lerp(e.open, k))
end
MOVE.slide, MOVE.lever = MOVE.door, MOVE.door
function MOVE.shutter(e, k)
	local up = e.up * k
	for i, p in ipairs(e.parts) do
		local cf = e.pivot * e.rel[i]
		local y = cf.Position.Y + up
		p.CFrame = cf + Vector3.new(0, up, 0)
		p.LocalTransparencyModifier = y > e.top and 1 or 0
	end
end
function MOVE.swing(e, _, t) -- its own weight: it overshoots and comes to rest
	local a = e.goal == 1 and e.angle * (t == math.huge and 1 or 1 - math.exp(-e.fade * t) * math.cos(e.wave * t)) or 0
	write(e, base(e) * CFrame.Angles(0, math.rad(a), 0))
	return t < 4
end
function MOVE.drop(e, _, t)
	local fall = e.goal == 1 and (t == math.huge and e.fall or math.min(e.fall, 60 * t * t)) or 0
	local k = e.fall > 0 and fall / e.fall or 1
	write(e, CFrame.new(0, -fall, 0) * base(e) * CFrame.Angles(k * 1.35, k * 0.6, 0))
	if fall >= e.fall and e.goal == 1 then
		if e.gone then
			seen(e, false)
		end
		return false
	end
	seen(e, true)
	return true
end
function MOVE.spin(e, _, t) -- a fan has weight: it takes a while to run and to stop
	local now = Clock.now()
	local dt = math.clamp(now - (e.last or now), 0, 0.1)
	e.last = now
	local want = e.goal * e.spin
	e.speed = t == math.huge and want or e.speed + (want - e.speed) * (1 - math.exp(-dt / 1.3))
	if e.goal == 0 and math.abs(e.speed) < 2 then
		e.speed = 0
		return false
	end
	e.turn = (e.turn + e.speed * dt) % 360
	if (e.pivot.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < 140 then
		write(e, base(e) * CFrame.fromAxisAngle(e.axis, math.rad(e.turn)))
	end
	return true
end
local function knock(a, now) -- degrees. The wind lifts it slowly, it falls back, hits, jumps once
	if now >= a.next then
		a.from, a.next = now, now + 3 + math.random() * 2
		a.hit = false
	end
	local t = now - (a.from or -9)
	if t < 0.55 then
		return 1.4 * math.sin(math.pi / 2 * t / 0.55) ^ 2
	elseif t < 0.72 then
		return 1.4 * (1 - ((t - 0.55) / 0.17) ^ 2)
	elseif not a.hit then
		a.hit = true
		sound(a.e.pivot.Position, "sign_knock", { now = true })
	end
	return t < 0.9 and 0.25 * math.sin(math.pi * (t - 0.72) / 0.18) or 0
end
local function breeze(dt, now) -- only what he sees
	local eye = workspace.CurrentCamera.CFrame
	local storm = 0.6 + 0.9 * (workspace:GetAttribute("Rain") or 0.3)
	for _, a in ipairs(airs) do
		local d = a.e.pivot.Position - eye.Position
		local far = d.Magnitude
		if far < 110 and (far < 16 or d:Dot(eye.LookVector) > 0) then
			local angle
			if a.spin then
				a.turn = (a.turn + a.spin * dt) % 360
				angle = a.turn
			elseif a.knock then
				angle = map and map:GetAttribute("F_" .. a.untilFlag) and 0 or knock(a, now)
			elseif a.wind then
				angle = a.wind * storm * (0.45 + 0.4 * math.sin(now * 1.35 * a.pace + a.phase) + 0.5 * math.noise(now * 0.35, a.phase))
			else
				angle = a.swing * math.sin(now * 1.9 * a.pace + a.phase)
			end
			if angle ~= a.last then
				a.last = angle
				write(a.e, a.e.pivot * CFrame.fromAxisAngle(a.axis, math.rad(angle)))
			end
		end
	end
end
function MOVE.show(e, k)
	seen(e, k > 0.5)
end
function MOVE.hide(e, k)
	seen(e, k < 0.5)
end
function MOVE.dark(e, k)
	for i, p in ipairs(e.parts) do
		local c = e.colors[i]
		p.Color = c[1]:Lerp(Color3.new(c[1].R * 0.07, c[1].G * 0.08, c[1].B * 0.1), k)
		p.Material = k > 0.5 and c[2] == Enum.Material.Neon and Enum.Material.Glass or c[2]
	end
end
local OWN = { swing = true, drop = true, spin = true } -- they know their own time
local OPENS = { door = true, slide = true, lever = true, swing = true, drop = true, spin = true } -- they move as one piece around a pivot
local AT_ONCE = { show = true, hide = true, item = true, dark = true }

local function settle(e, on) -- as if it had always been so
	moving[e] = nil
	e.goal, e.k, e.from = on and 1 or 0, on and 1 or 0, on and 1 or 0
	if MOVE[e.kind](e, e.k, math.huge) and e.kind == "spin" then
		moving[e], e.t0 = true, Clock.now()
	end
end
local function start(e, on, seconds)
	local goal = type(on) == "number" and on or on and 1 or 0
	if e.goal == goal then
		return
	end
	e.from, e.goal = e.k, goal
	e.T = seconds or AT_ONCE[e.kind] and 0.05 or math.max(0.08, e.seconds * math.abs(goal - e.k))
	e.t0 = Clock.now() + (goal > 0 and e.delay or 0)
	if goal == 1 or goal == 0 and e.shut then
		task.delay(goal == 1 and e.delay or 0, sound, e.parts[1], goal == 1 and e.sound or e.shut)
	end
	moving[e] = true
end
local function flagged(name)
	local v = map and map:GetAttribute("F_" .. name)
	return v ~= nil and v ~= false
end
local function flag(name, animate)
	local on = flagged(name)
	if animate then
		local first = movers[name] and movers[name][1]
		Foley.flag(name, on, first and first.parts[1] or nil)
	end
	for _, e in ipairs(movers[name] or {}) do
		local want = on ~= e.turned
		if animate then
			start(e, want)
		else
			settle(e, want)
		end
	end
	for _, c in ipairs(cars) do
		if c.flag == name and not Drive.driving(c.x) then
			if on then
				Drive.put(c.x, c.path)
			else
				Drive.hide(c.x)
			end
		end
	end
end
local function step(dt) -- men and cars stand before the camera looks, doors too
	local now = Clock.now()
	if not workspace:GetAttribute("PausedAt") then
		if #eyes > 0 then
			follow(dt)
		end
		if #airs > 0 then
			breeze(dt, now)
		end
	end
	for e in pairs(moving) do
		local t = now - e.t0
		if t >= 0 then
			if OWN[e.kind] then
				if not MOVE[e.kind](e, 1, t) then
					moving[e] = nil
				end
			else
				local u = math.min(1, t / e.T)
				e.k = e.from + (e.goal - e.from) * glide(u)
				MOVE[e.kind](e, e.k, t)
				if u >= 1 then
					moving[e] = nil
					if e.done and e.goal == 1 then
						sound(e.parts[1], e.done)
					end
				end
			end
		end
	end
end
RunService:BindToRenderStep("Props", Enum.RenderPriority.Camera.Value - 2, step)

local function mover(x, kind, name)
	local e = { x = x, kind = kind, parts = partsOf(x), rel = {}, pivot = x:GetPivot(), k = 0, goal = 0, from = 0, delay = x:GetAttribute("Delay") or 0, seconds = x:GetAttribute("Seconds") or TIME[kind] or 0.6,
		sound = x:GetAttribute("Sound"), done = x:GetAttribute("SoundEnd"), shut = x:GetAttribute("SoundShut") or x:GetAttribute("Sound") and Foley.SHUT[x:GetAttribute("Sound")], grip = x:GetAttribute("Grip"), turned = string.sub(name, 1, 1) == "!" }
	if #e.parts == 0 then
		return
	end
	name = e.turned and string.sub(name, 2) or name
	for i, p in ipairs(e.parts) do
		e.rel[i] = e.pivot:ToObjectSpace(p.CFrame)
	end
	if kind == "shutter" then
		e.up, e.top = tonumber(x:GetAttribute("Open")) or 7, x:GetAttribute("Top") or 1e4
	elseif kind == "swing" then
		e.angle, e.fade, e.wave = x:GetAttribute("Angle") or 100, x:GetAttribute("Fade") or 2.4, x:GetAttribute("Wave") or 3.1
	elseif kind == "drop" then
		e.fall, e.gone = x:GetAttribute("Fall") or 3, x:GetAttribute("Gone") == true
	elseif kind == "spin" then
		e.spin, e.speed, e.turn, e.axis = x:GetAttribute("Spin") or 200, 0, 0, x:GetAttribute("SpinAxis") or Vector3.xAxis
	elseif kind == "dark" then
		e.colors = {}
		for i, p in ipairs(e.parts) do
			e.colors[i] = { p.Color, p.Material }
		end
		local order = x:GetAttribute("Order") or x:GetAttribute("LitOrder") or 1
		e.delay = x:GetAttribute("Delay") or 0.8 + (order - 1) * 1.04
	else
		local open, move = x:GetAttribute("Open"), x:GetAttribute("Move")
		e.open = typeof(open) == "CFrame" and open or typeof(move) == "Vector3" and CFrame.new(move) or CFrame.Angles(0, math.rad(x:GetAttribute("Angle") or kind == "slide" and 0 or 95), 0)
	end
	movers[name] = movers[name] or {}
	table.insert(movers[name], e)
	return e
end

-- ===== 2. things that answer a bullet =====
local bits, at = {}, 0 -- small pieces, always the same ones
local MOST = 48
local function pieces(point, color, material, n, dir, push)
	for _ = 1, n do
		at = at % MOST + 1
		local b = bits[at]
		if not b then
			b = { part = Instance.new("Part") }
			b.part.Name, b.part.Anchored, b.part.CanCollide, b.part.CanQuery, b.part.CanTouch, b.part.CastShadow = "Bit", true, false, false, false, false
			bits[at] = b
		end
		local s = 0.05 + math.random() * 0.12
		b.part.Size = Vector3.new(s, s * 0.35, s * (0.6 + math.random()))
		b.part.Color, b.part.Material, b.part.Transparency = color, material, material == Enum.Material.Glass and 0.3 or 0
		b.cf = CFrame.new(point) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		b.v = (dir or Vector3.zero) * (push or 4) * math.random() + Vector3.new(math.random() - 0.5, math.random() * 0.7, math.random() - 0.5) * 9
		b.spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 24
		b.t = 0
		local hit = workspace:Raycast(point, Vector3.new(0, -30, 0))
		b.floor = hit and hit.Position.Y + 0.03 or point.Y - 30
		b.part.CFrame = b.cf
		b.part.Parent = workspace.CurrentCamera
	end
end
RunService.Heartbeat:Connect(function(dt)
	for _, b in ipairs(bits) do
		if b.t then
			b.t += dt
			if b.t < 4 and b.cf.Position.Y > b.floor then
				b.v -= Vector3.new(0, 90 * dt, 0)
				b.cf = CFrame.new(b.v * dt) * b.cf * CFrame.Angles(b.spin.X * dt, b.spin.Y * dt, b.spin.Z * dt)
				if b.cf.Position.Y <= b.floor then
					b.cf = CFrame.new(b.cf.Position.X, b.floor, b.cf.Position.Z) * CFrame.Angles(0, math.random() * 6, 0)
				end
				b.part.CFrame = b.cf
			elseif b.t > 5 then
				b.t = nil
				b.part.Parent = nil
			end
		end
	end
end)
local function shards(point, color, material, n, dir)
	if Late.has("Debris", "shatter") and pcall(Late.get("Debris").shatter, point, { color = color, material = material, count = n, dir = dir }) then -- better ones, when they are there
		return
	end
	pieces(point, color, material, n, dir)
end
local function smash(t, x, point, dir) -- cut at the hole, with their own sound. false = the small ones of this file have to do
	if not Late.has("Debris", "smash") then
		return false
	end
	local ok, done = pcall(Late.get("Debris").smash, x, point, dir, { kind = t.kind == "neon" and "lamp" or t.kind })
	return ok and done == true
end
local function noise(t, reach)
	remote:FireServer("noise", t.pos(), t.noise or reach)
end
local GLASS = { "Glass", "Tube", "Bulb", "Red", "RedFace", "RedN", "RedFaceN", "White", "Screen", "Glow" }
local function dim(t, on) -- the light goes with its glass
	if on and not t.lit then
		t.lit = {}
		for _, l in ipairs(t.own and t.x:GetDescendants() or {}) do
			if l:IsA("Light") then
				table.insert(t.lit, { l, l.Enabled })
				l.Enabled = false
			end
		end
	elseif not on and t.lit then
		for _, l in ipairs(t.lit) do
			l[1].Enabled = l[2]
		end
		t.lit = nil
	end
	for _, p in ipairs(t.glass) do -- Drive makes the light of a headlight when it goes on: it looks at this first
		p:SetAttribute("Out", on or nil)
	end
end
local function dead(t, on) -- its glass is dark, or lit again
	dim(t, on)
	for i, p in ipairs(t.glass) do
		local c = t.colors[i]
		p.Color = on and Color3.new(c[1].R * 0.12, c[1].G * 0.12, c[1].B * 0.13) or c[1]
		p.Material = on and c[2] == Enum.Material.Neon and Enum.Material.Glass or c[2]
	end
end
local function off(t, on) -- the parts of a thing that is in pieces
	for _, p in ipairs(t.parts) do
		p.LocalTransparencyModifier = on and 1 or 0
		p.CanQuery = not on and t.query[p] or false
	end
end
local HIT = {}
function HIT.lamp(t, how, point, dir)
	if how == "bullet" or how == "blade" then
		t.broken = true
		if t.id and Late.has("Graphics", "broke") then -- its light goes out in the same picture
			pcall(Late.get("Graphics").broke, t.id)
		end
		local glass = t.glass[1] or t.parts[1]
		if not smash(t, glass, point, dir) then
			shards(glass.Position, Color3.fromRGB(214, 220, 214), Enum.Material.Glass, 7, dir)
			sound(point, "prop_lamp")
		end
		dead(t, true)
		noise(t, 26)
	end
end
HIT.neon = HIT.lamp
function HIT.bottle(t, how, point, dir)
	if how ~= "step" and how ~= "sneak" then
		t.broken = true
		local p = t.parts[1]
		if not smash(t, t.x, point, dir) then
			shards(p.Position, p.Color, Enum.Material.Glass, 8, dir)
			sound(p.Position, "prop_bottle_break")
		end
		off(t, true)
		noise(t, 20)
	end
end
function HIT.glass(t, how, point, dir)
	if how == "bullet" or how == "blade" or how == "slam" then
		t.broken = true
		local pane, near = t.glass[1], math.huge -- a window of several panes: the one that was hit flies
		for _, p in ipairs(t.glass) do
			local at = p.CFrame:PointToObjectSpace(point)
			local d = Vector3.new(math.max(0, math.abs(at.X) - p.Size.X / 2), math.max(0, math.abs(at.Y) - p.Size.Y / 2), math.max(0, math.abs(at.Z) - p.Size.Z / 2)).Magnitude
			if d < near then
				pane, near = p, d
			end
		end
		if not (pane and smash(t, pane, point, dir)) then
			shards(point, Color3.fromRGB(200, 214, 214), Enum.Material.Glass, 14, dir)
			sound(point, "prop_glass")
		end
		for _, p in ipairs(t.glass) do
			p.LocalTransparencyModifier = 1
			p.CanQuery = false
		end
		noise(t, 30)
	end
end
HIT.carglass = HIT.glass
function HIT.crate(t, how, point, dir) -- the server takes its body away as soon as it hears broke:<Id>
	if how ~= "step" and how ~= "sneak" and how ~= "fist" then
		t.broken = true
		if not smash(t, t.x, point, dir) then
			pieces(point, t.parts[1].Color, Enum.Material.Wood, 12, dir)
			sound(point, "prop_box")
		end
		off(t, true)
		noise(t, 30)
	end
end
function HIT.plaster(t, how, point, dir) -- a wall: a piece comes off with every shot, the wall stays
	if (how == "bullet" or how == "slam") and not smash(t, t.x, point, dir) then
		pieces(point, t.parts[1].Color, Enum.Material.Concrete, 6, dir)
	end
end
function HIT.radio(t, how, point, dir)
	if how == "bullet" or how == "blade" then
		t.broken = true
		dead(t, true)
		pieces(point, Color3.fromRGB(60, 60, 62), Enum.Material.SmoothPlastic, 5, dir)
		sound(point, "prop_box")
		noise(t, 12)
	end
end
function HIT.camera(t, how, point, dir)
	if how == "bullet" or how == "blade" then
		t.broken = true
		local head = t.x:FindFirstChild("Head", true)
		if head then -- it hangs down
			t.head = t.head or head:GetPivot()
			head:PivotTo(head:GetPivot() * CFrame.Angles(math.rad(-46), 0, math.rad(9)))
		end
		dead(t, true)
		pieces(point, Color3.fromRGB(70, 72, 74), Enum.Material.Metal, 6, dir)
		sound(point, "prop_lamp")
		noise(t, 20)
	end
end
function HIT.bin(t, how, point, dir)
	if t.fallen or how == "step" or how == "sneak" then
		sound(point, how ~= "step" and how ~= "sneak" and "prop_can" or nil)
		return
	end
	t.fallen = true
	local e = t.mover
	local flat = (dir or Vector3.zAxis) * Vector3.new(1, 0, 1)
	flat = flat.Magnitude > 0.05 and flat.Unit or Vector3.zAxis
	local size = t.x:IsA("Model") and t.x:GetExtentsSize() or t.x.Size
	local axis = Vector3.yAxis:Cross(flat)
	local foot = e.pivot.Position + flat * math.min(size.X, size.Z) * 0.45
	local from = os.clock()
	sound(point, "prop_can_fall")
	noise(t, 30)
	local c
	c = RunService.Heartbeat:Connect(function() -- tips over its lower edge, hits the ground, rocks once
		local s = os.clock() - from
		local a = s < 0.62 and 90 * (s / 0.62) ^ 2.2 or 90 - 7 * math.abs(math.sin((s - 0.62) * 9)) * math.exp(-(s - 0.62) * 5)
		if not t.fallen or s > 1.8 or not t.x:IsDescendantOf(workspace) then
			c:Disconnect()
			a = t.fallen and 90 or 0
		end
		write(e, CFrame.new(foot) * CFrame.fromAxisAngle(axis, math.rad(a)) * CFrame.new(-foot) * e.pivot)
	end)
end
function HIT.can(t, how, point, dir) -- light: it jumps, turns over, clatters and lies still. Again and again
	if how == "step" or how == "sneak" then
		return
	end
	local first = not t.broken
	t.broken = true
	t.flight = (t.flight or 0) + 1
	local mine, e = t.flight, t.mover
	local flat = (dir or Vector3.zAxis) * Vector3.new(1, 0, 1)
	flat = flat.Magnitude > 0.05 and flat.Unit or Vector3.zAxis
	local cf = t.lies or e.pivot
	local v = flat * (9 + math.random() * 5) + Vector3.new(math.random() - 0.5, first and 1.1 or 2.2, math.random() - 0.5) * 6
	local spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 30
	sound(cf.Position, "prop_can", { speed = 1.5, loud = 0.7 })
	if first then
		noise(t, 14)
	end
	local ray = RaycastParams.new()
	ray.FilterDescendantsInstances = { t.x, player.Character }
	local jumps, s = 0, 0
	local c
	c = RunService.Heartbeat:Connect(function(dt)
		s += dt
		if t.flight ~= mine or not t.x:IsDescendantOf(workspace) then
			c:Disconnect()
			return
		end
		v -= Vector3.new(0, 90 * dt, 0)
		local way = v * dt
		local hit = workspace:Raycast(cf.Position, way + way.Unit * 0.25, ray)
		if hit then
			jumps += 1
			if jumps < 4 then
				sound(hit.Position, "prop_can", { speed = 1.6 + jumps * 0.1, loud = 0.5 / jumps })
			end
			local n = hit.Normal
			v = (v - n * (1.35 * v:Dot(n))) * 0.55
			spin *= 0.6
			way = Vector3.zero
			if n.Y > 0.6 and v.Magnitude < 3 then -- it lies on its side
				local side = flat:Cross(Vector3.yAxis)
				cf = CFrame.fromMatrix(hit.Position + Vector3.new(0, 0.22, 0), Vector3.yAxis, side)
				t.lies = cf
				write(e, cf)
				c:Disconnect()
				return
			end
		end
		cf = CFrame.new(way) * cf * CFrame.Angles(spin.X * dt, spin.Y * dt, spin.Z * dt)
		t.lies = cf
		write(e, cf)
		if s > 4 then
			c:Disconnect()
		end
	end)
end
local function bark(t) -- a dog behind a door: it growls, then it goes on for a while, and the door shakes
	if t.broken or t.busy or Clock.now() < (t.quiet or -9) then
		return
	end
	t.busy = true
	local e, try = t.mover, workspace:GetAttribute("Run")
	local function over()
		return t.broken or not t.x:IsDescendantOf(workspace) or workspace:GetAttribute("Run") ~= try
	end
	sound(t.pos(), "dog_growl")
	local at = Clock.now() + 0.6
	while Clock.now() < at and not over() do
		task.wait()
	end
	for i = 1, math.random(3, 5) do
		if over() then
			break
		end
		sound(t.pos(), "dog_bark")
		if i == 1 then
			noise(t, 45)
		end
		local from, len = Clock.now(), 0.3 + math.random() * 0.25
		repeat
			task.wait()
			local s = Clock.now() - from
			write(e, e.pivot * CFrame.Angles(0, math.rad((t.x:GetAttribute("Shake") or 1) * math.exp(-s * 9) * math.sin(s * 62)), 0))
		until s >= len or over()
	end
	write(e, e.pivot)
	t.busy, t.quiet = false, Clock.now() + 12
end
function HIT.dog(t, how) -- a shot into its door: it runs off, and it does not come back
	if how == "bullet" then
		t.broken = true
	elseif how ~= "sneak" and how ~= "step" then
		task.spawn(bark, t)
	end
end
function HIT.barrel(t, how, point, dir)
	if how ~= "step" and how ~= "sneak" then
		pieces(point, Color3.fromRGB(255, 150, 60), Enum.Material.Neon, 6, dir, 7)
		sound(point, "prop_drum")
		noise(t, 20)
	end
end
function HIT.alarm(t, how, point)
	if how == "sneak" or t.rings then
		return
	end
	t.rings = true
	sound(t.pos(), "car_alarm")
	noise(t, 110)
	local lights = {}
	for _, name in ipairs({ "HeadL", "HeadR", "TailL", "TailR" }) do
		local p = t.x:FindFirstChild(name, true)
		if p and p:IsA("BasePart") then
			table.insert(lights, { p, p.Color, p.Material })
		end
	end
	local glow = Instance.new("PointLight") -- under a cover the whole sheet glows
	glow.Color, glow.Range, glow.Brightness, glow.Enabled = Color3.fromRGB(255, 150, 60), 14, 1.6, false
	glow.Parent = t.parts[1]
	for i = 1, 32 do
		local on = i % 2 == 1
		glow.Enabled = on
		for _, l in ipairs(lights) do
			l[1].Color, l[1].Material = on and Color3.fromRGB(255, 170, 80) or l[2], on and Enum.Material.Neon or l[3]
		end
		task.wait(0.25)
		if not t.rings then
			break
		end
	end
	for _, l in ipairs(lights) do
		l[1].Color, l[1].Material = l[2], l[3]
	end
	glow:Destroy()
	t.rings = false
end
function HIT.sheet(t, how, point)
	local loud = how ~= "sneak"
	if os.clock() - (t.last or -9) > 0.6 then
		t.last = os.clock()
		sound(point, "sheet_clang", { loud = loud and 1 or 0.35 })
		remote:FireServer("noise", t.pos(), loud and (t.noise or 24) or 6)
	end
end
HIT.plain = function() end -- only shotAt
local SHOOT = { lamp = true, neon = true, bottle = true, glass = true, carglass = true, crate = true, radio = true, camera = true, can = true, dog = true, plain = true }

function follow(dt)
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, e in ipairs(eyes) do
		local d = e.rest:PointToObjectSpace(eye)
		if not e.t.broken and d.Magnitude < 90 then
			local yaw, pitch = math.atan2(-d.X, -d.Z), math.asin(math.clamp(d.Y / math.max(d.Magnitude, 0.1), -1, 1))
			yaw, pitch = math.clamp(yaw, -1.9, 1.9), math.clamp(pitch, -1.2, 0.3)
			local most = math.rad(40) * dt
			local a, b = math.clamp(yaw - e.yaw, -most, most), math.clamp(pitch - e.pitch, -most, most)
			if math.abs(a) + math.abs(b) > 1e-4 then
				e.yaw, e.pitch = e.yaw + a, e.pitch + b
				e.head:PivotTo(e.rest * CFrame.Angles(0, e.yaw, 0) * CFrame.Angles(e.pitch, 0, 0))
			end
		end
	end
end
local function thing(x, kind, id)
	local t = { x = x, kind = kind, id = id, noise = x:GetAttribute("Noise"), parts = partsOf(x), glass = {}, colors = {}, query = {} }
	if #t.parts == 0 then
		return
	end
	function t.pos()
		return t.parts[1].Position
	end
	for _, p in ipairs(t.parts) do
		if table.find(GLASS, p.Name) or p.Material == Enum.Material.Neon or (kind == "glass" or kind == "carglass") and (p.Material == Enum.Material.Glass or x:IsA("BasePart")) then
			table.insert(t.glass, p)
			table.insert(t.colors, { p.Color, p.Material })
		end
		if SHOOT[kind] and not p.CanCollide and p.Transparency < 1 then -- small things collide with nobody, but a bullet has to find them. Only here: the server's eyes see through
			p.CanQuery = true
		end
		t.query[p] = p.CanQuery
	end
	if #t.glass == 0 and x:IsA("BasePart") and (kind == "lamp" or kind == "neon") then -- a headlight of a car
		t.glass, t.colors = { x }, { { x.Color, x.Material } }
	end
	if kind == "bin" or kind == "can" or kind == "dog" then
		t.mover = { x = x, parts = t.parts, rel = {}, pivot = x:GetPivot() }
		for i, p in ipairs(t.parts) do
			t.mover.rel[i] = t.mover.pivot:ToObjectSpace(p.CFrame)
		end
	end
	local up = x
	repeat -- the lamps of a map (Lights.Lamp_<id>) are lit by Graphics, nobody else touches them
		t.own = string.sub(up.Name, 1, 5) ~= "Lamp_"
		up = up.Parent
	until not t.own or up == map or up == nil
	if kind == "dog" then
		table.insert(dogs, t)
	elseif kind == "camera" and x:GetAttribute("Follow") then
		local head = x:FindFirstChild("Head", true)
		if head then
			table.insert(eyes, { t = t, head = head, rest = head:GetPivot(), yaw = 0, pitch = 0 })
		end
	end
	things[x] = t
end
local owner = setmetatable({}, { __mode = "k" }) -- part -> its thing, false = none
local function thingOf(p)
	if owner[p] == nil then
		local x = p
		while x and x ~= map and not things[x] do
			x = x.Parent
		end
		owner[p] = x and things[x] or false
	end
	return owner[p]
end
local function whole(t) -- as it was built, or broken without any show
	local broken = t.id and flagged("broke_" .. t.id) or false
	t.broken, t.fallen, t.rings = broken, false, false
	if t.kind == "bottle" or t.kind == "crate" then
		off(t, broken)
	elseif t.kind == "glass" or t.kind == "carglass" then
		for _, p in ipairs(t.glass) do
			p.LocalTransparencyModifier = broken and 1 or 0
			p.CanQuery = not broken and t.query[p] or false
		end
	elseif t.kind == "bin" or t.kind == "can" or t.kind == "dog" then
		t.busy, t.quiet, t.lies, t.flight = false, nil, nil, (t.flight or 0) + 1
		if t.kind == "can" and broken then -- it has been shot down before: it lies somewhere below
			local at = t.mover.pivot.Position + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit * 2.4
			local hit = workspace:Raycast(at, Vector3.new(0, -12, 0))
			t.lies = hit and CFrame.new(hit.Position + Vector3.new(0, 0.22, 0)) * CFrame.Angles(0, math.random() * 6, math.pi / 2)
		end
		write(t.mover, t.lies or t.mover.pivot)
	else
		dead(t, broken)
		if t.head and not broken then
			t.x:FindFirstChild("Head", true):PivotTo(t.head)
			t.head = nil
		end
	end
end
Struck.Event:Connect(function(x, how, point, dir)
	if #dogs > 0 and point and how ~= "step" and how ~= "sneak" then
		for _, d in ipairs(dogs) do
			if (d.pos() - point).Magnitude < 25 then
				task.spawn(bark, d)
			end
		end
	end
	local t = typeof(x) == "Instance" and map and x:IsDescendantOf(map) and thingOf(x)
	if not t then
		return
	end
	point = point or t.pos()
	if t.id and how ~= "step" and how ~= "sneak" then
		event("shotAt:" .. t.id)
	end
	local before = t.broken
	if before and t.kind ~= "can" then
		return
	end
	HIT[t.kind](t, how, point, dir)
	if t.broken and not before and t.id then
		event("broke:" .. t.id)
	end
end)

-- ===== 3. things he can use =====
local HUNTS = { alert = true, warn = true, combat = true, search = true }
local calmAt, calmNow = 0, true
local function calm() -- nobody hunts him: only then he reads
	if os.clock() - calmAt > 0.25 then
		calmAt, calmNow = os.clock(), true
		for _, m in ipairs(workspace:FindFirstChild("Enemies") and workspace.Enemies:GetChildren() or {}) do
			if HUNTS[m:GetAttribute("State")] and not m:GetAttribute("Dead") and not m:GetAttribute("Killed") then
				calmNow = false
			end
		end
	end
	return calmNow
end
local function has(name) -- a flag of the map, or a thing he carries
	if flagged(name) then
		return true
	end
	local pack, c = player:FindFirstChild("Backpack"), player.Character
	return pack and pack:FindFirstChild(name) ~= nil or c and c:FindFirstChild(name) ~= nil
end
local function split(need) -- "key,!door1" -> what he must have, what may not be. Read once, asked every frame
	local list = {}
	for word in string.gmatch(need or "", "[^,]+") do
		word = string.match(word, "^%s*(.-)%s*$")
		local no = string.sub(word, 1, 1) == "!"
		table.insert(list, { no and string.sub(word, 2) or word, no })
	end
	return list
end
local function fits(u)
	for _, w in ipairs(u.wants) do
		if has(w[1]) == w[2] then
			return false
		end
	end
	return true
end
local function waits(u) -- does anybody want to hear it now?
	if u.flag and u.flag ~= "" or u.always then
		return true
	end
	local M = Places.mission()
	local B = M and M.beats and M.beats[workspace:GetAttribute("Beat") or ""]
	for _, name in ipairs(u.heard) do
		if B and B.on and B.on[name] or M and M.on and M.on[name] then
			return true
		end
	end
	return false
end
local function reads(id, u)
	return u.paper or u.photo or u.thread or Lines.word("papers", id) ~= nil and u.verb == "READ" or Places.data().threads ~= nil and Places.data().threads[id] ~= nil
end
local function open(id, u) -- a paper, a picture, a phone: in his own hand
	if u.photo then
		Held.photo(u.photo == true and id or u.photo)
	elseif u.thread or Places.data().threads and Places.data().threads[id] then
		local t = Places.data().threads[u.thread or id]
		local lines, list = t.lines or t, {}
		for _, m in ipairs(type(lines) == "function" and lines(map) or lines) do
			table.insert(list, { m.who or m[1], m.text or m[2], m.time or m[3] })
		end
		Held.phone(list, { who = t.who, id = id, now = t.now, answer = t.answer })
	else
		Held.paper(u.paper or id)
	end
end
local function usable(id, u)
	if workspace:GetAttribute("Phase") ~= "play" or not map or os.clock() - (pressed[id] or -9) < 0.7 then
		return false
	elseif map:GetAttribute("T_" .. id) or not u.again and not u.toggle and (flagged(u.gone or id) or u.flag and u.flag ~= "" and flagged(u.flag)) then
		return false
	elseif u.beats and not table.find(u.beats, workspace:GetAttribute("Beat")) or not waits(u) then
		return false
	elseif reads(id, u) and (Held.up() or not calm()) then
		return false
	end
	return u.without ~= nil or fits(u)
end
local function prompt(id, u)
	u.wants, u.heard = split(u.need), { "use:" .. id, "event:use:" .. id, "away:" .. id, "event:away:" .. id }
	local hold = u.hold and u.hold > 0 and u.hold or nil
	local function grip(on, seconds) -- the shutter follows his hands
		for _, e in ipairs(movers[u.flag and u.flag ~= "" and u.flag or id] or {}) do
			if e.grip and e.goal < 1 then
				start(e, on and e.grip or 0, seconds)
			end
		end
	end
	return Use.add(id, {
		part = u.part, at = u.at, label = u.label ~= "" and u.label or nil, reach = u.reach or 6, cone = u.cone, rank = u.rank or 10, hold = hold,
		verb = u.toggle and u.verbon and function()
			return flagged(u.flag) and u.verbon or u.verb or "OPEN"
		end or u.verb or "USE",
		test = function()
			return usable(id, u)
		end,
		begin = hold and function()
			grip(true, hold)
			if u.keep then
				event("hold:" .. id)
			end
		end or nil,
		cancel = hold and function()
			grip(false, 0.4)
			if u.keep then
				event("free:" .. id)
			end
		end or nil,
		press = function()
			if not fits(u) then
				if u.verb == "OPEN" or u.verb == "SLIDE" then
					Foley.locked(u.part or u.at)
				end
				event(u.without)
				return
			end
			pressed[id] = os.clock()
			if u.sound then
				sound(u.part or u.at, u.sound)
			else
				Foley.used(id, u.verb, u.part or u.at)
			end
			if reads(id, u) then
				open(id, u)
			end
			remote:FireServer("use", id)
		end,
	})
end

-- ===== 4. what a fallen man leaves =====
local function clearLoot()
	for _, l in pairs(lying) do
		if l.handle then
			l.handle:remove()
		end
		if l.model then
			l.model:Destroy()
		end
	end
	table.clear(lying)
	workspace:SetAttribute("LootAt", nil)
end
local function lay(l, id, e, cf) -- there it lies, there stands its word
	l.at, l.look = cf, os.clock() + 0.5
	if l.model then
		l.model:PivotTo(cf * CFrame.Angles(0, math.rad(e.yaw or 20), 0))
	end
	if l.handle then
		l.handle:remove()
	end
	l.handle = prompt(id, { at = cf.Position + Vector3.new(0, 0.2, 0), verb = e.verb or "TAKE", label = e.label, rank = 11, reach = e.reach or 7, thread = e.thread, paper = e.paper, always = e.always, need = e.need, gone = e.gone })
end
local function loot()
	for id, e in pairs(Loot.list()) do
		local gone = map:GetAttribute("T_" .. id) or flagged(e.gone or id)
		local there = not gone and map:GetAttribute("D_" .. e.who) ~= nil and (not e.when or flagged(e.when))
		local l = lying[id]
		if there and not l then
			l = { since = os.clock() }
			lying[id] = l
		elseif not there and l then
			if l.handle then
				l.handle:remove()
			end
			if l.model then
				l.model:Destroy()
			end
			lying[id] = nil
		elseif l and not l.done and os.clock() - l.since > 0.5 then -- he lies still by now
			l.done = true
			local cf = Loot.spot(e.who, id)
			local box = RS:FindFirstChild("Things")
			local from = e.thing and box and box:FindFirstChild(e.thing)
			if cf then
				if from then
					local m = from:Clone()
					for _, p in ipairs(partsOf(m)) do
						p.Anchored, p.CanCollide, p.CanQuery = true, false, false
					end
					m.Parent = workspace:FindFirstChild("Loose") or workspace
					l.model = m
				end
				lay(l, id, e, cf)
			end
		elseif l and l.at and os.clock() > l.look then -- somebody else fell on it: it lies beside him
			l.look = os.clock() + 0.5
			local cf = Loot.covered(l.at.Position, 0.45) and Loot.spot(e.who, id)
			if cf and (cf.Position - l.at.Position).Magnitude > 0.5 then
				lay(l, id, e, cf)
			end
		end
	end
	local to, last = nil, 0 -- the pointer of the mission goes to it, to the newest one if he left something lying
	for id, l in pairs(lying) do
		local e = Loot.list()[id]
		if l.at and l.since > last and e and e.goal and Late.has("HudText", "isGoal") and Late.get("HudText").isGoal(e.goal) then
			to, last = l.at.Position, l.since
		end
	end
	if workspace:GetAttribute("LootAt") ~= to then
		workspace:SetAttribute("LootAt", to)
	end
end
local function rounds() -- he walks over the gun of somebody who is down
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	for _, m in ipairs(workspace:FindFirstChild("Enemies") and workspace.Enemies:GetChildren() or {}) do
		local who = m:GetAttribute("Who")
		if who and not taken[who] and map:GetAttribute("D_" .. who) and (m:GetAttribute("Gun") or m:GetAttribute("Kind") == "Gunman") then
			local body = m:FindFirstChild("Torso") or m:FindFirstChild("HumanoidRootPart")
			local d = body and body.Position - root.Position
			if d and math.abs(d.Y) < 5 and (d * Vector3.new(1, 0, 1)).Magnitude < 4.2 then
				taken[who] = true
				event("rounds:" .. who)
			end
		end
	end
end
local shot
local function bump() -- he runs into a bin, he walks past a dog
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local v = root and root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local bang = player:GetAttribute("ShotAt")
	for _, d in ipairs(root and dogs or {}) do
		local far = (d.pos() - root.Position).Magnitude
		if far < (d.x:GetAttribute("Reach") or 9) and v.Magnitude > 4 and not player:GetAttribute("Crouch") or bang ~= shot and far < 60 then
			task.spawn(bark, d)
		end
	end
	shot = bang
	if not v or v.Magnitude < 9 then
		return
	end
	for _, t in pairs(things) do
		if t.kind == "bin" and not t.fallen then
			local d = t.pos() - root.Position
			if math.abs(d.Y) < 4 and (d * Vector3.new(1, 0, 1)).Magnitude < 2.6 and v:Dot(d) > 0 then
				HIT.bin(t, "slam", t.pos(), v.Unit)
			end
		end
	end
end

-- ===== a map comes, a new try begins =====
local links = {}
local ready -- the part and map the prompts belong to
local function home() -- the map a part begins on
	local M = Places.mission()
	return M and (M.map or Chapter.get(M.id).map)
end
local function prompts()
	for id, h in pairs(handles) do
		h:remove()
		handles[id] = nil
	end
	for id, u in pairs(Places.uses()) do
		if u.at then
			handles[id] = prompt(id, u)
		elseif (u.map or home()) == map.Name then -- map = it belongs to another map of this part
			warn("Props: the use " .. id .. " has no place")
		end
	end
end
local function all() -- everything as the flags say, without a show
	table.clear(moving)
	table.clear(pressed)
	table.clear(taken)
	for name in pairs(movers) do
		flag(name, false)
	end
	for _, c in ipairs(cars) do
		if not Drive.driving(c.x) then
			if c.flag and flagged(c.flag) then
				Drive.put(c.x, c.path)
			else
				Drive.hide(c.x)
			end
		end
	end
	for _, t in pairs(things) do
		whole(t)
	end
	for id, list in pairs(items) do
		for _, e in ipairs(list) do
			seen(e, not map:GetAttribute("T_" .. id) and not flagged(id))
		end
	end
	clearLoot()
end
local function nest() -- a thing that moves inside of a thing that moves (a handle in a door, a door in a lift): the outer one takes the inner one along
	local of = {}
	for _, list in pairs(movers) do
		for _, e in ipairs(list) do
			of[e.x] = e
		end
	end
	for x, e in pairs(of) do
		local up = x.Parent
		while up and up ~= map do
			local o = of[up]
			if o and OPENS[o.kind] and OPENS[e.kind] then
				if not e.up then
					e.up, e.off = o, o.pivot:ToObjectSpace(e.pivot)
					o.kids = o.kids or {}
					table.insert(o.kids, e)
				end
				for i = #o.parts, 1, -1 do -- each part has one mover
					if o.parts[i] == x or o.parts[i]:IsDescendantOf(x) then
						table.remove(o.parts, i)
						table.remove(o.rel, i)
					end
				end
			end
			up = up.Parent
		end
	end
end
local function air(x)
	local up = x
	while up and up ~= map do -- the wheels of a car belong to Drive
		if up:GetAttribute("Kind") == "car" or up:HasTag("vehicle") or string.sub(up.Name, 1, 5) == "Wheel" then
			return
		end
		up = up.Parent
	end
	local e = { x = x, parts = partsOf(x), rel = {}, pivot = x:GetPivot() }
	for i, p in ipairs(e.parts) do
		e.rel[i] = e.pivot:ToObjectSpace(p.CFrame)
	end
	if #e.parts > 0 then
		local axis = x:GetAttribute("SpinAxis") or x:GetAttribute("SwingAxis") or x:GetAttribute("Knock") and Vector3.zAxis or Vector3.xAxis
		table.insert(airs, { e = e, axis = axis.Unit, spin = x:GetAttribute("Spin"), swing = x:GetAttribute("Swing"), wind = x:GetAttribute("Wind"), knock = x:GetAttribute("Knock"), untilFlag = x:GetAttribute("KnockUntil") or "",
			turn = 0, next = 0, phase = math.random() * 6, pace = 0.85 + math.random() * 0.3 })
	end
end
local function look() -- read the whole map once
	for _, c in ipairs(links) do
		c:Disconnect()
	end
	table.clear(links)
	clearLoot()
	table.clear(movers)
	table.clear(moving)
	table.clear(things)
	table.clear(items)
	table.clear(owner)
	table.clear(eyes)
	table.clear(dogs)
	table.clear(airs)
	cars = {}
	if not map then
		return
	end
	for _, x in ipairs(map:GetDescendants()) do
		if x:IsA("BasePart") or x:IsA("Model") then
			local kind, name, id = x:GetAttribute("Kind"), x:GetAttribute("Flag"), x:GetAttribute("Id")
			if not kind and not name and (x:GetAttribute("LitOrder") or 0) > 0 then -- the lit windows of the finished houses
				kind, name = "dark", "windows"
			end
			if kind == "gate" and name then -- word of the finished models
				kind = "swing"
			elseif not kind and x:GetAttribute("Spin") and name then
				kind = "spin"
			elseif not name and (x:GetAttribute("Spin") or x:GetAttribute("Swing") or x:GetAttribute("Wind") or x:GetAttribute("Knock")) then
				air(x)
			end
			if kind == "car" then
				table.insert(cars, { x = x, flag = name, path = x:GetAttribute("Path") })
			elseif kind == "item" then
				local e = { x = x, parts = partsOf(x) }
				id = id or x.Name
				items[id] = items[id] or {}
				table.insert(items[id], e)
			elseif type(name) == "string" and name ~= "" and MOVE[kind] then
				mover(x, kind, name)
			elseif HIT[kind] then
				thing(x, kind, id)
			elseif id and x:GetAttribute("Shot") then
				thing(x, "plain", id)
			end
		end
	end
	nest()
	table.insert(links, map.AttributeChanged:Connect(function(key)
		local name = string.match(key, "^F_(.+)$")
		if name then
			flag(name, true)
			local lamp = string.match(name, "^broke_(.+)$")
			for _, t in pairs(lamp and things or {}) do
				if t.id == lamp and (t.broken or false) ~= flagged(name) then -- broken by the story, or set up again
					whole(t)
				end
			end
		end
		local id = string.match(key, "^[TF]_(.+)$")
		for _, e in ipairs(id and items[id] or {}) do
			seen(e, not map:GetAttribute("T_" .. id) and not flagged(id))
		end
	end))
	all()
end
local function newMap()
	local name = workspace:GetAttribute("MapReady")
	local limit = os.clock() + 30
	while name and not Places.map() and workspace:GetAttribute("MapReady") == name and os.clock() < limit do -- the word may be here before the map itself: then nothing of the second map of a part ever worked
		task.wait()
	end
	local found = Places.map()
	if found then -- all of it has to be here first
		Places.whole(nil, 30, function()
			return found ~= Places.map()
		end)
		if found ~= Places.map() then
			return
		end
	end
	if found ~= map then
		map, ready = found, nil -- also the same map again is a new one: the words hang on its parts
		look()
	end
end
workspace:GetAttributeChangedSignal("MapReady"):Connect(newMap)
workspace:GetAttributeChangedSignal("Run"):Connect(function()
	if map then
		all()
	end
end)
local slow = 0
RunService.Heartbeat:Connect(function(dt)
	slow += dt
	if slow < 0.1 or not map then
		return
	end
	slow = 0
	local key = tostring(workspace:GetAttribute("Mission")) .. map.Name
	if ready ~= key then
		ready = key
		prompts()
	end
	if workspace:GetAttribute("Phase") == "play" then
		loot()
		rounds()
		bump()
	end
end)
newMap()
