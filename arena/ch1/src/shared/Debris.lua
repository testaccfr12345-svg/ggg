-- THE HIT: things that break (ReplicatedStorage.Debris, client only). Real pieces, cut at the place that was hit: they fall, hit an edge, slap down flat, slide, lie a moment and fade.
-- No physics engine: every piece knows its bow (one short ray at a time looks ahead), so it costs next to nothing and never jitters. Never more than 40 parts at once, on a weak phone 14 to 30.
--
-- Debris.smash(thing, point, dir, o) -> boolean    a part or model breaks. What it is: o.kind or its attribute Breaks or Kind: "glass" "carglass" "lamp" "bottle" "crate" "plaster". false = nothing that breaks
--     The thing itself is not touched: whoever calls hides it (Props does, with LocalTransparencyModifier, so it can be whole again after a fall). o.hide = true: do it here
--     o.color o.material      other look than the thing has · o.inside = "salt" (or attribute Inside): what runs out of a crate or a bottle · o.quiet = true: no sound
-- Debris.glass(pane, point, dir)     a pane: cracks run from the hole to the frame, some teeth stay in it, the last piece falls late. pane = thin part
-- Debris.carglass(pane, point, dir)  safety glass: crumbs
-- Debris.lamp(thing, point, dir)     bulb or tube: a small bang of light, glass, a thread of smoke. The lamp itself goes out through Graphics.broke
-- Debris.bottle(thing, point, dir)   a bottle of water
-- Debris.crate(thing, point, dir)    boards
-- Debris.plaster(hit, dir)           hit = RaycastResult (or { Position, Normal, Instance }): a piece of the wall comes off, brick behind it, dust. The wall stays
-- Debris.shatter(point, { color, material, count = 7, dir, size = 0.2, look = part })      loose shards of anything
-- Debris.throw(o) -> piece           one big piece flies and lands (Blast): size, at = CFrame, v, w (turns, radians a second), look = part or { Color, Material .. }, pull = 78, drag = 0, spring = 0.2, stay = 6, landed = function(place, speed)
-- Debris.warm()                      makes all parts now (Loader), so nothing is made in a fight · Debris.count() parts in use · Debris.clear()
local RS = game:GetService("ReplicatedStorage")
local Flames = require(RS:WaitForChild("Flames"))
local Fx = Flames.fx

local V3, ZERO, UP = Vector3.new, Vector3.zero, Vector3.yAxis
local random, clamp, abs, min, max, floor, exp = math.random, math.clamp, math.abs, math.min, math.max, math.floor, math.exp
local rgb, between, seq = Color3.fromRGB, Fx.between, Fx.seq
local M = Enum.Material

local Debris = {}
local MOST = { [0] = 14, 20, 30, 40 } -- parts at once on the four levels
local STAY = { [0] = 2.5, 4, 6, 8 } -- seconds a piece lies there
local LOOK = 0.13 -- so many seconds of its way a piece looks ahead with one ray

-- ===== parts are made once and used again =====
local pool, used = { wedge = {}, block = {}, cylinder = {} }, 0
local pieces, runner = {}, nil
local function make(shape)
	local p = Instance.new(shape == "wedge" and "WedgePart" or "Part")
	if shape == "cylinder" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = "Piece", true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return p
end
local function give(piece) -- its parts go back into the box
	for i, p in piece.parts do
		p.Parent = nil
		table.insert(pool[piece.shape], p)
		used -= 1
		piece.parts[i] = nil
	end
	piece.gone = true
end
local function room(n) -- makes room for n parts: first what lies there longest, then what flies longest. Returns how many there may be
	local most = MOST[Fx.level()]
	n = min(n, most)
	for _, lying in { true, false } do
		local i = 1
		while used + n > most and i <= #pieces do
			local o = pieces[i]
			if not o.gone and (o.rest ~= nil) == lying then
				give(o)
				table.remove(pieces, i)
			else
				i += 1
			end
		end
	end
	return n
end
local function part(shape, size, cframe, look)
	local p = table.remove(pool[shape]) or make(shape)
	used += 1
	p.Size, p.CFrame = size, cframe
	p.Color, p.Material, p.Transparency, p.Reflectance = look.Color, look.Material, look.Transparency or 0, look.Reflectance or 0
	p.Parent = Fx.folder()
	return p
end
function Debris.warm()
	for shape, n in { wedge = 24, block = 16, cylinder = 2 } do
		while #pool[shape] < n do
			table.insert(pool[shape], make(shape))
		end
	end
	Flames.fx.host()
end
function Debris.count()
	return used
end
function Debris.clear()
	for _, o in pieces do
		if not o.gone then
			give(o)
		end
	end
	table.clear(pieces)
end
Fx.onReset(function()
	for shape in pool do -- the folder they lie in goes too
		for _, p in pool[shape] do
			p.Parent = nil
		end
	end
	Debris.clear()
end)

-- ===== how a piece moves =====
-- frame of a piece: Y = through it (the thin way), X and Z lie in it. half = half its size in that frame
local function way(o, t) -- where its middle is t seconds after the last contact, with a little air in the way
	local k = o.drag
	if k < 0.02 then
		return o.p0 + o.v0 * t + V3(0, -0.5 * o.pull * t * t, 0)
	end
	local e = (1 - exp(-k * t)) / k
	return o.p0 + o.v0 * e - V3(0, o.pull * (t - e) / k, 0)
end
local function speed(o, t)
	local k = o.drag
	if k < 0.02 then
		return o.v0 - V3(0, o.pull * t, 0)
	end
	return o.v0 * exp(-k * t) - V3(0, o.pull * (1 - exp(-k * t)) / k, 0)
end
local function turned(o, t)
	return CFrame.fromAxisAngle(o.axis, o.spin * t) * o.rot
end
local function reach(o, rot, n) -- how far it reaches toward a surface, turned like this
	local h = o.half
	return abs(rot.RightVector:Dot(n)) * h.X + abs(rot.UpVector:Dot(n)) * h.Y + abs(rot.LookVector:Dot(n)) * h.Z
end
local function launch(o, p, v, rot, now)
	o.p0, o.v0, o.rot, o.t0, o.seen, o.land, o.flat, o.rest = p, v, rot, now, 0, nil, nil, nil
end
local function touch(o, now) -- it reaches the ground or a wall
	local l = o.land
	local n, t = l.n, l.t
	local v = speed(o, t)
	local rot = turned(o, t)
	local into = -v:Dot(n)
	local along = v + n * into
	o.hops += 1
	if o.hops == 1 and o.landed then
		o.landed(l.p, into)
	end
	if n.Y < 0.55 or (into > 9 and o.hops <= o.jumps) then -- jumps off, turned another way
		local side = along.Magnitude > 0.5 and along.Unit or V3(random() - 0.5, 0, random() - 0.5).Unit
		o.axis = (n:Cross(side) + V3(random() - 0.5, random() - 0.5, random() - 0.5) * 0.9).Unit
		o.spin = clamp(o.spin * 0.6 + along.Magnitude * 0.25 + into * 0.10, 1.5, 12)
		local out = along * 0.55 + n * (into * o.spring) + V3(random() - 0.5, 0, random() - 0.5) * (into * 0.12)
		launch(o, l.p + n * (reach(o, rot, n) + 0.01), out, rot, now)
		return
	end
	-- it stays down: tips over its lowest edge until it lies flat, and slides on
	local face = rot.UpVector:Dot(n) >= 0 and rot.UpVector or -rot.UpVector
	local axis = face:Cross(n)
	local a = math.acos(clamp(face:Dot(n), -1, 1))
	o.flat = { p = l.p, n = n, rot = rot, axis = axis.Magnitude > 1e-3 and axis.Unit or Vector3.xAxis, a = a, long = clamp(math.sqrt(max(o.half.X, o.half.Z) * 2.6 / o.pull) * (0.4 + a), 0.05, 0.9), slide = along * 0.8, t = 0, ask = 0 }
end
local parts, cfs = {}, {}
local function put(o, cf)
	for i, p in o.parts do
		parts[#parts + 1] = p
		cfs[#cfs + 1] = cf * o.rel[i]
	end
end
local function fade(o, k)
	for i, p in o.parts do
		p.Transparency = o.clear + (1 - o.clear) * k
	end
end
local function step(_, dt, now)
	table.clear(parts)
	table.clear(cfs)
	local i = 1
	while i <= #pieces do
		local o = pieces[i]
		if not o.gone then
			if o.wait then
				o.wait -= dt
				if o.wait <= 0 then
					o.wait = nil
					launch(o, o.p0, o.v0, o.rot, now)
				end
			elseif o.stuck then -- a tooth in the frame
				if now >= o.stuck then
					o.stuck, o.fade = nil, now
					o.rest = now
				end
			elseif o.rest then
				if not o.fade and now >= o.rest + o.stay then
					o.fade = now
				end
				if o.fade then
					local k = (now - o.fade) / 0.7
					if k >= 1 then
						give(o)
					else
						fade(o, k)
					end
				end
			elseif o.flat then
				local f = o.flat
				f.t += dt
				local u = min(1, f.t / f.long)
				local rot = CFrame.fromAxisAngle(f.axis, f.a * u * u) * f.rot -- slow at first, then it slaps down
				local slow = o.rub * o.pull * dt
				local v = f.slide.Magnitude
				f.slide = v > slow and f.slide * (1 - slow / v) or ZERO
				f.p += f.slide * dt
				if v > slow and now >= f.ask then -- does the floor go on?
					f.ask = now + 0.1
					local hit = Fx.ray(f.p + f.n * 0.4, -f.n * 0.9 + f.slide * 0.1)
					if not hit then
						o.axis, o.spin = f.n:Cross(f.slide).Unit, 3
						launch(o, f.p + f.n * (reach(o, rot, f.n) + 0.02), f.slide, rot, now)
						put(o, CFrame.new(o.p0) * rot)
						i += 1
						continue
					elseif hit.Normal:Dot(f.n) < 0.8 then
						f.slide = ZERO
					end
				end
				put(o, CFrame.new(f.p + f.n * (reach(o, rot, f.n) + 0.004)) * rot)
				if u >= 1 and f.slide == ZERO then
					o.rest = now
				end
			else
				local t = now - o.t0
				if not o.land and t + 0.02 > o.seen then -- one ray for the next bit of the way
					local a, b = way(o, o.seen), way(o, o.seen + LOOK)
					local d = b - a
					local l = d.Magnitude
					local hit = l > 1e-3 and Fx.ray(a, d * ((l + 0.15) / l))
					if hit then
						local n = hit.Normal
						local e = reach(o, turned(o, o.seen + LOOK * 0.5), n)
						local t0, t1 = o.seen, o.seen + LOOK
						local f0, f1 = (a - hit.Position):Dot(n) - e, (b - hit.Position):Dot(n) - e
						local at = t0
						if f0 > 0 and f1 < f0 then
							at = clamp(t0 + (t1 - t0) * f0 / (f0 - f1), t0, t1)
						end
						o.land = { t = max(at, t), p = hit.Position, n = n }
						local q = way(o, o.land.t)
						o.land.p = q - n * ((q - hit.Position):Dot(n)) -- straight under it
					else
						o.seen += LOOK
					end
				end
				if o.land and t >= o.land.t then
					touch(o, now)
					if o.flat then
						put(o, CFrame.new(o.flat.p + o.flat.n * (reach(o, o.flat.rot, o.flat.n) + 0.004)) * o.flat.rot)
					end
				else
					local p = way(o, t)
					put(o, CFrame.new(p) * turned(o, t))
					if t > 6 or p.Y < -400 then
						give(o)
					end
				end
			end
		end
		if o.gone then
			table.remove(pieces, i)
		else
			i += 1
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	if #pieces == 0 then
		runner:kill()
	end
end
-- o: parts, rel, half, p0, rot (CFrame without a place), v0, axis, spin, look, wait, stuck
local function add(o)
	o.pull, o.drag, o.spring, o.rub, o.jumps = o.pull or 78, o.drag or 0, o.spring or 0.16, o.rub or 0.42, o.jumps or 1
	o.stay = (o.stay or STAY[Fx.level()]) * between(0.75, 1.25)
	o.hops, o.clear = 0, o.look.Transparency or 0
	if o.axis.Magnitude < 1e-3 then
		o.axis = Vector3.xAxis
	end
	launch(o, o.p0, o.v0, o.rot, Fx.now)
	table.insert(pieces, o)
	if not runner then
		runner = Fx.live({ step = step, gone = function() -- whoever ends it (fx off): the parts go back into the box
			runner = nil
			Debris.clear()
		end })
	end
	return o
end

-- ===== cutting =====
local function lookOf(x, o) -- colour and surface of a part
	return {
		Color = o and o.color or x.Color, Material = o and o.material or x.Material,
		Transparency = min(x.Transparency, 0.8), Reflectance = x.Reflectance,
	}
end
local function corners(a, b, c) -- a triangle is two wedges. Sizes and frames, thin along X
	local ab, ac, bc = b - a, c - a, c - b
	local x, y, z = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if x > y and x > z then
		c, a = a, c
	elseif y > z and y > x then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab)
	if right.Magnitude < 1e-4 then
		return nil
	end
	right = right.Unit
	local up, back = bc:Cross(right).Unit, bc.Unit
	return abs(ab:Dot(up)), abs(ab:Dot(back)), CFrame.fromMatrix((a + b) / 2, right, up, back), abs(ac:Dot(back)), CFrame.fromMatrix((a + c) / 2, -right, up, -back)
end
local function triangle(a, b, c, n, thick, o) -- a real piece out of a plate: a b c in the world, n = through the plate
	local high, w1, cf1, w2, cf2 = corners(a, b, c)
	if not high or high < 0.02 then
		return nil
	end
	local mid = (a + b + c) / 3
	local side = (b - a).Unit
	local cf = CFrame.fromMatrix(mid, side, n)
	o.shape, o.parts, o.rel = "wedge", {}, {}
	local rx, rz = 0, 0
	for _, q in { a, b, c } do
		local d = cf:PointToObjectSpace(q)
		rx, rz = max(rx, abs(d.X)), max(rz, abs(d.Z))
	end
	for _, w in { { w1, cf1 }, { w2, cf2 } } do
		if w[1] > 0.015 then
			table.insert(o.parts, part("wedge", V3(thick, high, w[1]), w[2], o.look))
			table.insert(o.rel, cf:ToObjectSpace(w[2]))
		end
	end
	o.half = V3(rx * 0.8, thick / 2, rz * 0.8)
	o.p0, o.rot = mid, cf.Rotation
	return add(o)
end
local function splinter(p, size, look, v, o) -- one wedge or block, turned any way
	o = o or {}
	local cf = o.at or CFrame.Angles(random() * 6.28, random() * 6.28, random() * 6.28)
	o.shape = o.shape or "wedge"
	-- thin along X of the part, along Y of the piece
	local rel = o.shape == "wedge" and CFrame.fromMatrix(ZERO, -UP, Vector3.xAxis) or CFrame.identity
	local s = o.shape == "wedge" and V3(size.Y, size.X, size.Z) or size
	o.look, o.rel, o.half = look, { rel }, size / 2
	o.p0, o.rot, o.v0 = p, cf.Rotation, v
	o.axis = o.axis or V3(random() - 0.5, random() - 0.5, random() - 0.5)
	if o.axis.Magnitude > 1e-3 then
		o.axis = o.axis.Unit
	end
	o.spin = o.spin or between(4, 14)
	o.parts = { part(o.shape, s, CFrame.new(p) * o.rot * rel, look) }
	return add(o)
end

-- ===== what flies beside the pieces: small chips and dust, one set that takes turns =====
local puffs, puffAt = {}, 0
Fx.onReset(function()
	puffs = {}
end)
local GRID = { FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookStartRandom = true, FlipbookFramerate = NumberRange.new(0) }
local function set(more)
	local t = table.clone(GRID)
	for k, v in more do
		t[k] = v
	end
	return t
end
local KINDS = {
	ChipGlass = set({ Size = Fx.spread(0.4, 0, 0.13, 1, 0.12), Lifetime = NumberRange.new(0.3, 0.7), Speed = NumberRange.new(4, 13), SpreadAngle = Vector2.new(55, 55), Drag = 1, Acceleration = V3(0, -70, 0), Rotation = Fx.TURN, RotSpeed = NumberRange.new(-500, 500), LightInfluence = 0, Transparency = seq(0, 0, 0.8, 0.1, 1, 1) }),
	ChipWood = set({ Size = Fx.spread(0.4, 0, 0.19, 1, 0.17), Lifetime = NumberRange.new(0.35, 0.8), Speed = NumberRange.new(5, 15), SpreadAngle = Vector2.new(50, 50), Drag = 1.2, Acceleration = V3(0, -62, 0), Rotation = Fx.TURN, RotSpeed = NumberRange.new(-420, 420), LightInfluence = 0, Transparency = seq(0, 0, 0.8, 0, 1, 1) }),
	ChipStone = set({ Size = Fx.spread(0.4, 0, 0.13, 1, 0.12), Lifetime = NumberRange.new(0.35, 0.8), Speed = NumberRange.new(2, 9), SpreadAngle = Vector2.new(55, 55), Drag = 1, Acceleration = V3(0, -70, 0), Rotation = Fx.TURN, RotSpeed = NumberRange.new(-400, 400), LightInfluence = 0, Transparency = seq(0, 0, 0.85, 0, 1, 1) }),
	FxDrops = set({ Size = Fx.spread(0.5, 0, 0.07, 1, 0.05), Lifetime = NumberRange.new(0.3, 0.65), Speed = NumberRange.new(4, 14), SpreadAngle = Vector2.new(70, 70), Drag = 0.8, Acceleration = V3(0, -72, 0), Rotation = Fx.TURN, LightInfluence = 0, Transparency = seq(0, 0, 0.8, 0.1, 1, 1) }),
	FxDust = { Size = Fx.spread(0.25, 0, 0.25, 0.25, 0.7, 1, 1.25), Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(1.5, 5), SpreadAngle = Vector2.new(40, 40), Drag = 4, Rotation = Fx.TURN, RotSpeed = NumberRange.new(-60, 60), LightInfluence = 0, Transparency = seq(0, 0.35, 0.4, 0.6, 1, 1),
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookBlendFrames = true },
}
local function puff(p, dir, picture, n, color, big) -- n chips or clouds of this picture
	puffAt = puffAt % 6 + 1
	local b = puffs[puffAt]
	if not b or not b.at:IsDescendantOf(workspace) then
		b = { at = Fx.at(p) }
		puffs[puffAt] = b
	end
	b.at.CFrame = Fx.aim(p, dir)
	local e = b[picture]
	if not e then
		e = Fx.emitter(b.at, picture, KINDS[picture])
		b[picture] = e
	end
	e.Color = ColorSequence.new(Fx.lit(p + dir.Unit * 0.5, color))
	if picture == "FxDust" then
		big = big or 1
		e.Size = Fx.spread(0.25, 0, 0.25 * big, 0.25, 0.7 * big, 1, 1.25 * big)
	end
	e:Emit(Fx.many(n))
end
Debris.puff = puff

local function loud(o, p, name, more)
	if not (o and o.quiet) then
		Fx.sound(p, name, more)
	end
end
local function rattle(o, name) -- the first piece that lands is heard
	local once = false
	return function(p)
		if not once then
			once = true
			loud(o, p, name, { loud = 0.8 })
		end
	end
end

-- ===== a pane =====
local function plate(pane) -- middle, half width, half height and the three ways of a thin part. through = the thinnest
	local s, cf = pane.Size, pane.CFrame
	local x, y, z = cf.RightVector, cf.UpVector, -cf.LookVector
	if s.X <= s.Y and s.X <= s.Z then
		return cf.Position, z, y, x, s.Z / 2, s.Y / 2, s.X
	elseif s.Z <= s.X and s.Z <= s.Y then
		return cf.Position, x, y, z, s.X / 2, s.Y / 2, s.Z
	end
	return cf.Position, x, z, y, s.X / 2, s.Z / 2, s.Y
end
function Debris.glass(pane, point, dir, o)
	o = o or {}
	local mid, u, v, n, hu, hv, thick = plate(pane)
	dir = dir and dir.Magnitude > 0.01 and dir.Unit or n
	local look = lookOf(pane, o)
	thick = clamp(thick, 0.03, 0.12)
	local rel = (point or mid) - mid
	local a, b = clamp(rel:Dot(u), -hu * 0.9, hu * 0.9), clamp(rel:Dot(v), -hv * 0.9, hv * 0.9)
	local hole = mid + u * a + v * b
	-- where the cracks reach the frame: the four corners, and some places between them, more on the long sides
	local rim = { { -hu, -hv }, { hu, -hv }, { hu, hv }, { -hu, hv } }
	local level = Fx.level()
	local extra = level >= 3 and 6 or level == 2 and 4 or 2
	local perimeter = 4 * (hu + hv)
	for i = 1, extra do
		local d = ((i - 0.5) / extra + (random() - 0.5) * 0.55 / extra) * perimeter
		local p
		if d < 2 * hu then
			p = { -hu + d, -hv }
		elseif d < 2 * hu + 2 * hv then
			p = { hu, -hv + d - 2 * hu }
		elseif d < 4 * hu + 2 * hv then
			p = { hu - (d - 2 * hu - 2 * hv), hv }
		else
			p = { -hu, hv - (d - 4 * hu - 2 * hv) }
		end
		table.insert(rim, p)
	end
	for _, p in rim do
		p[3] = math.atan2(p[2] - b, p[1] - a)
	end
	table.sort(rim, function(p, q)
		return p[3] < q[3]
	end)
	local n2 = room(#rim * 2) -- on a weak phone the last pieces are left out
	local big = max(hu, hv)
	local lands = rattle(o, "prop_shards")
	for i, p in rim do
		local q = rim[i % #rim + 1]
		if used + 2 > MOST[level] or n2 <= 0 then
			break
		end
		n2 -= 2
		local A, B = mid + u * p[1] + v * p[2], mid + u * q[1] + v * q[2]
		local far = ((A + B) / 2 - hole).Magnitude / big
		local tooth = random() < (hv > 1 and 0.34 or 0.2)
		if tooth then -- a short jag stays in the frame, the rest of it is dust
			triangle((A + B) / 2 + (hole - (A + B) / 2) * between(0.16, 0.42) + (B - A) * between(-0.2, 0.2), A, B, n, thick, { look = look, v0 = ZERO, axis = u, spin = 0, stuck = Fx.now + between(7, 15) })
		else
			local c = (A + B + hole) / 3
			local out = dir * between(1.5, 5.5) * (1.3 - 0.6 * min(1, far)) + (c - hole) * 0.7 + V3(random() - 0.5, 0, random() - 0.5)
			-- upper pieces come first and tip forward, one always hangs on a moment longer
			local late = 0.03 + 0.10 * far * random() + (random() < 0.22 and between(0.25, 0.95) or 0)
			triangle(hole, A, B, n, thick, { look = look, v0 = out, axis = (dir:Cross(UP) + V3(random() - 0.5, random() - 0.5, random() - 0.5) * 0.7), spin = -between(0.6, 3.2), wait = late, landed = lands, spring = 0.10, rub = 0.34 })
		end
	end
	local back = -dir
	puff(hole, dir, "ChipGlass", 12, rgb(236, 244, 244))
	puff(hole, back, "FxDust", 2, rgb(226, 232, 234), 0.7)
	loud(o, hole, "prop_glass")
	if o.hide then
		pane.LocalTransparencyModifier = 1
	end
	return true
end
function Debris.carglass(pane, point, dir, o)
	o = o or {}
	local mid, u, v, n, hu, hv = plate(pane)
	dir = dir and dir.Magnitude > 0.01 and dir.Unit or n
	local look = lookOf(pane, o)
	look.Transparency = min(look.Transparency, 0.45)
	look.Color = look.Color:Lerp(rgb(214, 232, 228), 0.6)
	local k = room(Fx.many(14))
	local lands = rattle(o, "prop_shards")
	for _ = 1, k do -- crumbs, everywhere where the pane was, from the top a little later
		local a, b = between(-0.95, 0.95), between(-0.95, 0.95)
		local s = between(0.05, 0.13)
		splinter(mid + u * (hu * a) + v * (hv * b), V3(s, s * 0.8, s * between(0.8, 1.6)), look, dir * between(1, 7) + V3(random() - 0.5, random(), random() - 0.5) * 2, { shape = "block", wait = 0.02 + 0.05 * random(), landed = lands, spring = 0.24, jumps = 2, stay = 4 })
	end
	for _ = 1, 3 do
		puff(mid + u * (hu * between(-0.6, 0.6)) + v * (hv * between(-0.6, 0.6)), dir, "ChipGlass", 9, rgb(226, 240, 238))
	end
	loud(o, mid, "car_glass")
	if o.hide then
		pane.LocalTransparencyModifier = 1
	end
	return true
end

-- ===== loose shards =====
function Debris.shatter(point, o)
	o = o or {}
	local base = o.look
	local look = { Color = o.color or base and base.Color or rgb(210, 216, 214), Material = o.material or base and base.Material or M.Glass, Transparency = base and base.Transparency or 0, Reflectance = base and base.Reflectance or 0 }
	local glass = look.Material == M.Glass
	if glass and not base then
		look.Transparency = 0.35
	end
	local dir = o.dir and o.dir.Magnitude > 0.01 and o.dir.Unit or UP
	local size = o.size or 0.2
	local lands = rattle(o, o.lands or glass and "prop_shards" or nil)
	for _ = 1, room(Fx.many(o.count or 7)) do
		local v = dir * between(0.5, 7) + V3(random() - 0.5, random() * 0.8, random() - 0.5) * 8
		splinter(point + V3(random() - 0.5, random() - 0.5, random() - 0.5) * size, V3(size * between(0.5, 1.4), size * (glass and 0.12 or 0.3), size * between(0.5, 1.6)), look, v, { landed = lands, spring = 0.2 })
	end
	if glass then
		puff(point, dir, "ChipGlass", 7, look.Color:Lerp(Color3.new(1, 1, 1), 0.5))
	end
	return true
end

local function middle(thing) -- the glass of a lamp, or the middle of anything
	if thing:IsA("Model") then
		for _, name in { "Glass", "Bulb", "Tube", "Glow" } do
			local p = thing:FindFirstChild(name, true)
			if p and p:IsA("BasePart") then
				return p
			end
		end
		return thing.PrimaryPart or thing:FindFirstChildWhichIsA("BasePart", true)
	end
	return thing
end
function Debris.lamp(thing, point, dir, o)
	o = o or {}
	local g = middle(thing)
	local p = g and g.Position or point
	local long = g and max(g.Size.X, g.Size.Y, g.Size.Z) or 0.4
	local at = Fx.at(p)
	local flash = Fx.glint(at, clamp(long * 1.1, 0.7, 2.2), rgb(255, 236, 206))
	flash:Emit(2)
	Fx.live({ things = { flash, at }, till = Fx.now + 0.3 })
	local spit = Fx.at(Fx.aim(p, -UP))
	local e = Fx.sparks(spit, { Size = Fx.spread(0.4, 0, 0.10, 1, 0.03), Squash = NumberSequence.new(-1.6), Speed = NumberRange.new(3, 11), SpreadAngle = Vector2.new(80, 80), Lifetime = NumberRange.new(0.25, 0.6), Drag = 0.7, Acceleration = V3(0, -58, 0) })
	e:Emit(Fx.many(6))
	Fx.live({ things = { e, spit }, till = Fx.now + 0.7 })
	Debris.shatter(p, { color = o.color or rgb(224, 228, 222), material = M.Glass, count = long > 2 and 9 or 6, dir = ((dir or -UP) * 0.5 - UP * 0.8), size = clamp(long * 0.32, 0.12, 0.34), quiet = o.quiet })
	Flames.wisp(p, 1.3, { size = 1.2 })
	loud(o, p, "prop_lamp")
	if o.hide and g then
		g.LocalTransparencyModifier = 1
	end
	return true
end

function Debris.bottle(thing, point, dir, o)
	o = o or {}
	local b = middle(thing)
	local cf, s = b.CFrame, b.Size
	dir = dir and dir.Magnitude > 0.01 and dir.Unit or UP
	local up, high, r = cf.UpVector, s.Y, min(s.X, s.Z) / 2
	if s.X > s.Y and s.X > s.Z then
		up, high, r = cf.RightVector, s.X, min(s.Y, s.Z) / 2
	elseif s.Z > s.Y and s.Z > s.X then
		up, high, r = -cf.LookVector, s.Z, min(s.X, s.Y) / 2
	end
	local look = lookOf(b, o)
	look.Transparency = max(look.Transparency, 0.3)
	local lands = rattle(o, "prop_shards")
	if room(2 + Fx.many(6)) > 3 then
		local side = up:Cross(abs(up.X) < 0.9 and Vector3.xAxis or Vector3.zAxis).Unit
		for i, q in { { -0.26, 0.42, 1 }, { 0.33, 0.30, 0.42 } } do -- the foot falls over, the neck flies
			local lies = CFrame.fromMatrix(ZERO, up, side) -- a cylinder lies along its X
			splinter(b.Position + up * (high * q[1]), V3(high * q[2], r * 2 * q[3], r * 2 * q[3]), look, dir * (i == 1 and between(1, 3) or between(3, 7)) + V3(random() - 0.5, i == 1 and 0.4 or 2.5, random() - 0.5) * 1.6, { shape = "cylinder", at = lies, landed = lands, spin = i == 1 and 2 or 9, axis = dir:Cross(UP) + V3(0.01, 0, 0) })
		end
	end
	Debris.shatter(b.Position, { look = { Color = look.Color, Material = look.Material, Transparency = look.Transparency, Reflectance = look.Reflectance }, count = 5, dir = dir, size = clamp(r * 1.3, 0.1, 0.3), quiet = true })
	puff(b.Position, UP + dir * 0.6, "FxDrops", 20, rgb(236, 243, 250)) -- the water: drops, no cloud
	puff(b.Position, dir - UP * 0.2, "FxDrops", 12, rgb(236, 243, 250))
	loud(o, b.Position, "prop_bottle_break")
	if o.hide then
		b.LocalTransparencyModifier = 1
	end
	return true
end

local WOODS = { [M.Wood] = true, [M.WoodPlanks] = true }
function Debris.crate(thing, point, dir, o)
	o = o or {}
	local cf, s
	if thing:IsA("Model") then
		cf, s = thing:GetBoundingBox()
	else
		cf, s = thing.CFrame, thing.Size
	end
	local body = middle(thing)
	local look = lookOf(body, o)
	if not WOODS[look.Material] then
		look.Material, look.Color = M.Wood, o.color or rgb(150, 116, 78)
	end
	look.Transparency = 0
	point = point or cf.Position
	dir = dir and dir.Magnitude > 0.01 and dir.Unit or cf.LookVector
	local h = cf:PointToObjectSpace(point)
	local long = s.X >= s.Z -- the boards run along the longer side
	local a = long and Vector3.xAxis or Vector3.zAxis -- along
	local c = long and Vector3.zAxis or Vector3.xAxis -- the way out of the two long sides
	local la, lc = (long and s.X or s.Z), (long and s.Z or s.X)
	local front = h:Dot(c) >= 0 and 1 or -1
	local level = Fx.level()
	local rows = level >= 3 and 4 or 3
	local w, t = s.Y / rows, clamp(s.Y * 0.05, 0.08, 0.2)
	local lands = rattle(o, "wood_fall")
	room(level >= 3 and 16 or level == 2 and 11 or 8)
	local function board(at, size, along, through, v, wait) -- in the space of the crate
		if used >= MOST[level] then
			return
		end
		local rot = CFrame.fromMatrix(ZERO, along, through) -- X along the board, Y through it
		local tone = look.Color:Lerp(random() < 0.5 and rgb(70, 52, 34) or rgb(196, 166, 122), random() * 0.22)
		splinter(cf * at, size, { Color = tone, Material = look.Material, Transparency = 0 }, cf:VectorToWorldSpace(v) + dir * between(0, 3), {
			shape = "block", at = cf.Rotation * rot, wait = wait, landed = lands, spring = 0.2, rub = 0.55, axis = cf:VectorToWorldSpace(along) * (random() < 0.5 and -1 or 1) + UP * between(-0.9, 0.9), spin = between(1.5, 5),
		})
	end
	local cut = clamp(h:Dot(a) + between(-0.1, 0.1) * la, -la * 0.32, la * 0.32)
	local row = clamp(floor((h.Y + s.Y / 2) / w) + 1, 1, rows)
	for i = 1, rows do
		local y = -s.Y / 2 + (i - 0.5) * w
		local size = function(l)
			return V3(l, t, w * between(0.86, 0.96))
		end
		if abs(i - row) <= 0 or i == row + 1 and level >= 3 then -- the board that was hit breaks right there, its ends fly in
			local l1, l2 = cut + la / 2, la / 2 - cut
			board(c * (front * lc / 2) + a * (cut - l1 / 2) + UP * y, size(l1 * 0.96), a, c, c * (-front * between(1, 4)) + UP * between(0, 3), 0.01)
			board(c * (front * lc / 2) + a * (cut + l2 / 2) + UP * y, size(l2 * 0.96), a, c, c * (-front * between(1, 4)) + UP * between(0, 3), 0.02)
		else
			board(c * (front * lc / 2) + UP * y, size(la), a, c, c * (front * between(1, 3)) + UP * between(-0.5, 1.5), between(0.03, 0.16))
		end
		if i % 2 == 1 or level >= 3 then
			board(c * (-front * lc / 2) + UP * y, size(la), a, c, c * (-front * between(1.5, 4)), between(0.04, 0.2))
		end
	end
	for _, q in { -1, 1 } do -- the two ends and the lid fall last
		board(a * (q * la / 2), V3(lc * 0.94, t, s.Y * 0.5), c, a, a * (q * between(1, 3)), between(0.06, 0.18))
	end
	board(UP * (s.Y / 2), V3(la, t, lc * 0.45), a, UP, V3(random() - 0.5, 0.6, random() - 0.5) * 3, 0.08)
	puff(point, -dir, "ChipWood", 12, rgb(214, 180, 128))
	local inside = o.inside or thing:GetAttribute("Inside")
	local dust = inside == "salt" and rgb(240, 242, 244) or look.Color:Lerp(rgb(190, 176, 156), 0.6)
	puff(cf.Position, UP, "FxDust", inside == "salt" and 7 or 3, dust, clamp(s.Magnitude * 0.42, 0.8, 3) * (inside == "salt" and 1.5 or 1))
	loud(o, cf.Position, "crate_break")
	if o.hide then
		for _, p in thing:IsA("Model") and thing:GetDescendants() or { thing } do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = 1
			end
		end
	end
	return true
end

-- ===== plaster =====
local patches, patchAt = {}, 0
Fx.onReset(function()
	for _, p in patches do
		p.part:Destroy()
	end
	patches = {}
end)
function Debris.plaster(hit, dir, o)
	o = o or {}
	local p, n = hit.Position, hit.Normal
	local wall = hit.Instance
	local color = o.color or wall and wall:IsA("BasePart") and wall.Color or rgb(196, 188, 174)
	local picture = Fx.picture("FxPlaster")
	local size = o.size or between(0.9, 1.7)
	if picture and abs(n.Y) < 0.5 then -- the bare place, brick courses level
		patchAt = patchAt % 8 + 1
		local q = patches[patchAt]
		if not q or not q.part.Parent then
			local x = Fx.ghost("Bare", V3(1, 1, 0.02), CFrame.new(p))
			local d = Instance.new("Decal")
			d.Face, d.Texture, d.Parent = Enum.NormalId.Front, picture, x
			q = { part = x, decal = d }
			patches[patchAt] = q
		end
		q.part.Size = V3(size, size * between(0.8, 1), 0.02)
		q.part.CFrame = CFrame.lookAt(p + n * 0.013, p + n, UP) * CFrame.Angles(0, 0, (random() < 0.5 and math.pi or 0) + (random() - 0.5) * 0.12)
		q.decal.Color3 = Color3.new(1, 1, 1):Lerp(color, 0.25)
		q.decal.Transparency = 0
		local mine = {}
		q.owner = mine
		Fx.live({ till = Fx.now + 75, last = 1.5, step = function(self, _, now)
			if self.ends and q.owner == mine then
				q.decal.Transparency = clamp(1 - (self.ends - now) / 1.5, 0, 1)
			end
		end })
	end
	local side = n:Cross(abs(n.Y) < 0.9 and UP or Vector3.xAxis).Unit
	local up = side:Cross(n)
	local look = { Color = color, Material = M.Plaster, Transparency = 0 }
	local lands = rattle(o, "stone_fall")
	for i = 1, room(Fx.many(6)) do -- flat pieces slide down along the wall
		local s = size * between(0.13, 0.30) * (i == 1 and 1.5 or 1)
		local at = p + side * (size * between(-0.3, 0.3)) + up * (size * between(-0.25, 0.3)) + n * 0.06
		splinter(at, V3(s, s * 0.28, s * between(0.7, 1.4)), look, n * between(0.8, 3.6) + side * between(-1.2, 1.2) + UP * between(-0.5, 1.2), { at = CFrame.fromMatrix(ZERO, side, n), landed = lands, wait = 0.01 + (i > 3 and between(0.1, 0.5) or 0), spin = between(1, 5), spring = 0.12, rub = 0.7 })
	end
	puff(p, n + UP * 0.2, "ChipStone", 9, color:Lerp(Color3.new(1, 1, 1), 0.3))
	puff(p, n * 0.7 - UP * 0.4, "FxDust", 4, color:Lerp(rgb(226, 220, 210), 0.5), size * 0.9)
	loud(o, p, "plaster_hit")
	return true
end

-- ===== one big piece for others =====
function Debris.throw(o)
	if used >= MOST[Fx.level()] and room(1) < 1 then
		return nil
	end
	local look = o.look or {}
	local at = o.at
	local s = o.size
	local w = o.w or ZERO
	return splinter(at.Position, s, { Color = look.Color or rgb(120, 124, 128), Material = look.Material or M.Metal, Transparency = look.Transparency or 0, Reflectance = look.Reflectance or 0 }, o.v or ZERO, {
		shape = o.shape or "block", at = at.Rotation, axis = w.Magnitude > 1e-3 and w or Vector3.xAxis, spin = w.Magnitude, wait = o.wait, pull = o.pull, drag = o.drag, spring = o.spring or 0.2, stay = o.stay, landed = o.landed, jumps = o.jumps or 1, rub = o.rub,
	})
end

local DO = { glass = Debris.glass, carglass = Debris.carglass, lamp = Debris.lamp, neon = Debris.lamp, bottle = Debris.bottle, crate = Debris.crate }
function Debris.smash(thing, point, dir, o)
	o = o or {}
	local x, kind = thing, o.kind
	while not kind and x and x ~= workspace do
		kind = x:GetAttribute("Breaks") or x:GetAttribute("Kind")
		if not kind then
			x = x.Parent
		end
	end
	if kind == "plaster" then
		return Debris.plaster({ Position = point, Normal = o.normal or dir and -dir or UP, Instance = thing }, dir, o)
	end
	local fn = DO[kind]
	if not fn then
		return false
	end
	x = x and x ~= workspace and x or thing
	if (kind == "glass" or kind == "carglass") and x:IsA("Model") then
		x = thing:IsA("BasePart") and thing or middle(x)
	end
	return fn(x, point, dir, o)
end

return Debris
