-- THE HIT, Mission 4: the ride (ReplicatedStorage.StreetLoop, client). Rosa's van stands still at 0,0,0 of Map_M4b, the street runs past its open back doors and three cars hunt it.
-- It starts by itself with the map (a small script in the map calls StreetLoop.start). A mission needs no code: it sets FLAGS and hears EVENTS. After a fall the flags come back and with them the whole ride.
--
-- FLAGS, server word { "flag", name, value }
--   loop          "go" 62 studs/s · "cruise" 46 · "slow" 30 · "brake" "brake2" .. Rosa stands on it (14 for 2.4 s, then cruise; a new word every time, else nothing changes) · "stop" · or a number. The first one after a start or a fall counts at once, without speeding up
--   loop_road     "streets" (as from the beginning) · "bridge" (the next free piece is its head, then it goes on as long as you want)
--   loop_shut     true: both back doors are pulled shut (the use `doors` sets it) · nil: they swing. The first bend, and then the next one after 30 s, slams both shut for about 3 s: time to reload. In the others one wing only swings
--   loop_fire     false: nobody shoots at the van
--   loop_Car1 loop_Car2 loop_Black     "come" (out of the dark, then he hangs on, 18 to 70 studs behind) · "near" (he is there, 30 studs behind: while the doors are shut) · "side" (shoots out of the next side street, at most 6 s later) · "ram" "ram2" .. (a run-up of 1.4 s, a blow, he drops back and hunts on. Before his first blow the black one can not be stopped) · "leave"
--   broke_Car1 ..  set by the director when a radiator is done: that car does not come back
-- EVENTS of a beat (on = { ["ride:left"] = { again = true, ... } })
--   ride:left ride:right      1.3 s before a bend · ride:slam   it is one of those that slam the doors · ride:open   they fall open again · ride:bridge ride:land       the back wheels are on the bridge, on land again · ride:stopped
--   shotAt:Car1               a bullet in his radiator or a front tire · broke:Car1   it was the eighth, or the second tire is flat: steam, dark, he rolls out · ride:out:Car1   he is out of sight or stands still
--   ride:aim:Car1             his window comes down and his lamps glare: 1.3 s. Any bullet that hits the car now spoils it · ride:hit:1 :2 :3   it was not spoiled: a burst in the van (3 = back to the checkpoint)
--   ride:ram:Black            1.4 s before the blow · ride:rammed:Black
-- The driver of the black car: { "order", "BODYGUARD", "ride", "Black", { seat = "SeatD" } }, when it stands { seat = "Stand", pose = "stand" }: beside his door, the road carries him away with the car
-- FUNCTIONS (only for scenes and tests)
--   StreetLoop.start(map) .stop() .set(name, value) = a flag only on this screen · StreetLoop.state() -> { v, turn, gforce, bridge, way (studs), piece, doors = 0..1, hits, gap = { Car1 = studs }, left = { Car1 = bullets } }   the same table every time
--   StreetLoop.bullet(part, point)   what a gun hit. Guns need not know: RS.Struck "bullet" and GunFx.hit both end here, one bullet counts once
--   StreetLoop.pose(length, turn, u) -> CFrame   the middle line of a piece (build step and mesh maker use the same curve)
-- The clock is Clock.now: in a pause everything stands. A frame makes no tables. Numbers of the pieces and cars: maps/Map_M4b/layout.json
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StreetLoop = {}

local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local floor, min, max, abs, sin, cos, sqrt, clamp, noise = math.floor, math.min, math.max, math.abs, math.sin, math.cos, math.sqrt, math.clamp, math.noise
local HALF = ANG(0, math.pi, 0)
local AWAY = CF(0, -600, 0)

local SPEED = { go = 62, cruise = 46, slow = 30, stop = 0, brake = 14 }
local GAS, BRAKE, STAMP = 15, 24, 42 -- studs/s2: a heavy van, its brakes, both feet on them
local SIDE = 16 -- studs/s2 he takes in a bend: about 40 studs/s
local REAR = 9.2 -- the rear bumper
local LEAN, DIP = 0.0024, 0.0013 -- radians for a stud/s2: the body on its springs
local NEED = 8 -- bullets for a radiator
local AIM, PAUSE = 1.3, 3.4 -- seconds: he aims so long, so long nobody does
local SLAM = 30 -- seconds between two bends that slam the doors
local LIGHTS = { [0] = 2, 3, 4, 5 } -- street lamps that really shine, by level
local APART = 45 -- studs from lamp to lamp
local M1_AIR = { ["diner fan"] = true, ["dryer vent"] = true, ["manhole"] = true, ["steam stack"] = true, ["knuckle drain"] = true, ["pipe leak"] = true, ["yard drain"] = true, ["gangway vent"] = true, flames = true, sparks = true, smoke = true }
local TAIL, STOP = Color3.fromRGB(120, 14, 10), Color3.fromRGB(255, 52, 36) -- rear lamps of the van
local CONE = {} -- the rain in the light under a lamp, 0 to 8: how clear
for i = 0, 8 do
	CONE[i] = NumberSequence.new(1 - 0.085 * i / 8)
end

-- ===== the middle line of a piece: heading = turn * (3t^2 - 2t^3), so the wheel is never torn round =====
local lines = {}
local function line(length, turn) -- one point every stud: x, z. A right bend is the mirror of the left one
	local key = length * 1000 + abs(turn)
	local c = lines[key]
	if not c then
		local rad, x, z = math.rad(abs(turn)), 0, 0
		c = { xs = { 0 }, zs = { 0 }, n = floor(length + 0.5) }
		for i = 1, c.n * 8 do
			local t = (i - 0.5) / (c.n * 8)
			local h = rad * t * t * (3 - 2 * t)
			x, z = x - sin(h) * length / (c.n * 8), z - cos(h) * length / (c.n * 8)
			if i % 8 == 0 then
				c.xs[i / 8 + 1], c.zs[i / 8 + 1] = x, z
			end
		end
		lines[key] = c
	end
	return c
end
local function pose(length, turn, u)
	if turn == 0 then
		return CF(0, 0, -u)
	end
	local c = line(length, turn)
	local t = clamp(u / length, 0, 1)
	local i = min(c.n - 1, floor(t * c.n))
	local k = t * c.n - i
	local x, z = c.xs[i + 1] + (c.xs[i + 2] - c.xs[i + 1]) * k, c.zs[i + 1] + (c.zs[i + 2] - c.zs[i + 1]) * k
	return CF(turn > 0 and x or -x, 0, z) * ANG(0, math.rad(turn) * t * t * (3 - 2 * t), 0)
end
StreetLoop.pose = pose

-- ===== what is in the world. Everything below lives only while the map stands =====
local map, folder, links, unhook
local on = false
local pieces, cars, order = {}, {}, {} -- by name · by name · names of the cars
local ring, first, count = {}, 1, 0 -- pieces of the way that stand now, ring[first] is the oldest
for i = 1, 14 do
	ring[i] = { s = 0, len = 0, turn = 0, frame = CF(), base = CF(), piece = nil, flip = false, told = false, entered = false }
end
local BEHIND, AHEAD = 330, 130
local flags = {}
local P, C, fixed = {}, {}, 0 -- parts and their places for BulkMoveTo. The first ones belong to van and cars
local dirty = true
local S = { s = 0, v = 0, a = 0, target = 0, stamp = 0, last = 0, now = 0, turn = 0, g = 0, settle = 0, hits = 0, bridge = false, x = 0, yaw = 0, spin = 0, headed = false,
	face = 0, swing = 0, swingV = 0, red = 0, roll = 0, rollV = 0, pitch = 0, pitchV = 0, shy = 0, shyV = 0, nextStreet = 1, nextSpan = 1, lap = 0, slammed = -1e3, dt = 0 }
local W = CF() -- the whole world as the van sees it
local van = { doors = {}, parts = {}, rel = {}, kind = {}, coats = {} }
local far = {} -- the city round about, the water
local shine = {} -- the lights of the city, long and thin on the black water: only from the bridge
local lamps, lampAt, lampOf = {}, 0, {} -- pool of lights · lamps given out so far · queue of lamps on the way
local shooter, shootAt, burst = nil, 0, 0
local remote, struck, Late, Clock, Graphics, Mix
local out = { gap = {}, left = {} }
local bell

local function event(name)
	if remote then
		remote:FireServer("event", name)
	end
	if bell then
		bell:Fire(name)
	end
end
local function sound(where, name, o)
	if Late.has("Mix", "at") then
		pcall(Mix.at, where, name, o)
	end
end

-- ===== the way =====
local function seg(i) -- 0 = the oldest
	return ring[(first + i - 1) % #ring + 1]
end
local function put(name, flip)
	local p = pieces[name]
	local q = seg(count)
	if count > 0 then
		local b = seg(count - 1)
		q.s, q.frame = b.s + b.len, b.frame * pose(b.len, b.turn, b.len)
	else
		q.s, q.frame = 0, CF()
	end
	q.piece, q.flip, q.len, q.turn = p, flip, p.len, flip and -p.turn or p.turn
	q.base = flip and q.frame * HALF * pose(p.len, p.turn, p.len):Inverse() or q.frame
	q.told, q.entered, q.hard = false, false, false
	p.busy = true
	count += 1
	dirty = true
	local n = #p.lamps
	for i = 1, n do -- in the order in which the van passes them
		local l = p.lamps[flip and n + 1 - i or i]
		local slot = lampOf[lampOf.tail % #lampOf + 1]
		slot.s, slot.seg, slot.lamp = q.s + (flip and p.len - l.u or l.u), q, l
		lampOf.tail += 1
	end
end
local function drop()
	local q = seg(0)
	q.piece.busy = false
	for i, part in ipairs(q.piece.parts) do
		part.CFrame = AWAY * q.piece.rel[i]
	end
	q.piece = nil
	first = first % #ring + 1
	count -= 1
	dirty = true
	if count > 0 and seg(0).frame.Position.Magnitude > 3000 then -- numbers stay small, however long he drives
		local back = seg(0).frame:Inverse()
		for i = 0, count - 1 do
			local e = seg(i)
			e.frame, e.base = (back * e.frame):Orthonormalize(), (back * e.base):Orthonormalize()
		end
	end
end
local function nextPiece()
	local lastKind = seg(count - 1).piece.kind
	if flags.loop_road == "bridge" then
		if lastKind == "street" and not pieces[S.head].busy then
			return put(S.head, false)
		end
		if lastKind ~= "street" then
			local name = S.spans[S.nextSpan]
			if not pieces[name].busy then
				S.nextSpan = S.nextSpan % #S.spans + 1
				return put(name, false)
			end
		end
	elseif lastKind == "bridge" then -- off the bridge again: the same head the other way round, when it is free
		if not pieces[S.head].busy then
			return put(S.head, true)
		end
		local name = S.spans[S.nextSpan]
		S.nextSpan = S.nextSpan % #S.spans + 1
		return put(name, false)
	end
	for _ = 1, #S.streets do
		local name = S.streets[S.nextStreet]
		local flip = S.lap % 2 == 1 -- the second time round every piece stands the other way: left becomes right, a new street
		S.nextStreet += 1
		if S.nextStreet > #S.streets then
			S.nextStreet = 1
			S.lap += 1
		end
		if not pieces[name].busy then
			return put(name, flip)
		end
	end
end
local function find(s) -- piece of the way at s
	for i = count - 1, 0, -1 do
		local q = seg(i)
		if s >= q.s then
			return q
		end
	end
	return seg(0)
end
local function place(s) -- middle line at s, seen from the first piece
	local q = find(s)
	if s < q.s then
		return q.frame * CF(0, 0, q.s - s)
	end
	return q.frame * pose(q.len, q.turn, s - q.s)
end
local function bendAt(s) -- + = left
	local q = find(s)
	if q.turn == 0 then
		return 0
	end
	local t = clamp((s - q.s) / q.len, 0, 1)
	return math.rad(q.turn) * 6 * t * (1 - t) / q.len
end
local function lay(bridge) -- a new way: some of it already behind the van
	while count > 0 do
		drop()
	end
	first, S.nextStreet, S.nextSpan, S.lap, lampOf.head, lampOf.tail, lampAt = 1, 1, 1, 0, 0, 0, 0
	for _, l in ipairs(lamps) do
		l.of = nil
		l.light.Enabled, l.board.Enabled, l.cone.Enabled = false, false, false
	end
	local list = bridge and S.startBridge or S.startStreets
	for _, name in ipairs(list) do
		put(name, false)
	end
	S.s = seg(count - 1).s + (bridge and S.startBridgeAt or S.startAt)
	S.bridge = bridge
	if bridge then
		S.nextSpan = #list % #S.spans + 1
	else
		S.nextStreet = table.find(S.streets, list[#list]) % #S.streets + 1
	end
	for i = 0, count - 1 do
		local q = seg(i)
		q.told, q.entered = q.s <= S.s, q.s <= S.s
	end
end

-- ===== the cars =====
local function steam(c)
	local k = c.hits / NEED
	c.steam.Rate = (c.state == "dead" and 34 or c.hits == 0 and 0 or 3 + 20 * k) * S.share
	c.steam.Enabled = c.hits > 0
end
local function glow(c, k) -- 0 dark, 1 on, 2 glaring
	k = c.dark and 0 or k -- the black one drives without lamps
	if c.lit ~= k then
		c.lit = k
		c.light.Enabled = k > 0
		c.light.Brightness = 3.2 * k
		for _, p in ipairs(c.eyes) do
			p.Material = k > 0 and Enum.Material.Neon or Enum.Material.Glass
			p.Color = k > 0 and (k > 1 and Color3.fromRGB(255, 250, 236) or Color3.fromRGB(236, 222, 190)) or Color3.fromRGB(38, 40, 42)
		end
		for _, f in ipairs(c.flare) do
			f.Enabled = k > 0
			f.Size = UDim2.fromScale(k > 1 and 11 or 6, k > 1 and 11 or 6)
		end
	end
end
local function hide(c)
	c.state, c.off = "away", false
	c.steam.Enabled = false
	glow(c, 0)
	for i, part in ipairs(c.parts) do
		part.CFrame = AWAY * c.rel[i]
	end
	dirty = true
	if shooter == c then
		shooter = nil
	end
end
local function come(c, gap)
	c.state, c.hits, c.gap, c.rate, c.v, c.x, c.xv, c.yaw, c.since, c.ram = "hunt", 0, gap, gap > 60 and -26 or 0, S.v, c.lane, 0, 0, S.now, 0
	c.flat, c.flatL, c.flatR, c.sink, c.gone, c.rammed = 0, false, false, 0, false, false
	c.s = S.s - REAR - c.nose - gap
	glow(c, 1)
	steam(c)
	c.steam:Clear()
	dirty = true
	sound(c.root, "car_chase", { lead = true })
end
local function sideStreet(c) -- waits until an open side street has just gone past the van. nil = not yet
	for i = 0, count - 1 do
		local q = seg(i)
		local u, side = q.piece.sideU, q.piece.sideX
		if u then
			local at = q.s + (q.flip and q.len - u or u)
			if S.s - at > 26 and S.s - at < 60 then
				come(c, S.s - at - REAR - c.nose)
				c.state, c.turnS, c.from = "side", at, q.flip and -side or side
				c.x = c.from * 70
				return
			end
		end
	end
end
local function side(c) -- out of the houses, over the kerb, the tail swings round
	local t = S.now - c.since
	local a, b = clamp(t / 1.15, 0, 1), clamp((t - 0.7) / 0.75, 0, 1)
	local before, was = c.s, c.x
	c.x = c.from * 70 + (c.lane - c.from * 70) * (a * (1.6 - 0.6 * a))
	b = b * b * (3 - 2 * b)
	c.yaw = c.from * 1.5 * (1 - b)
	c.v = (S.v + 14) * b
	c.s += c.v * S.dt
	c.spin += abs(c.x - was)
	c.gap = S.s - REAR - c.nose - c.s
	if t > 1.5 then
		c.state, c.xv, c.rate, c.since = "hunt", 0, S.v - c.v, S.now
	end
end
local function die(c)
	c.state, c.since = "dead", S.now
	glow(c, 0)
	steam(c)
	if shooter == c then
		shooter = nil
		shootAt = S.now + PAUSE
	end
	sound(c.root, "radiator_burst")
	event("broke:" .. c.name)
end
local LAST = { at = 0, n = 0, point = V3(0, 1e5, 0) } -- the last shot: a shell of buckshot counts twice at most
function StreetLoop.bullet(part, point)
	local c = on and cars[part]
	if not c or c.state ~= "hunt" and c.state ~= "ram" and c.state ~= "side" then
		return
	end
	local now = os.clock()
	if now - LAST.at > 0.06 then
		LAST.n = 0
	elseif LAST.n >= 2 or point and (point - LAST.point).Magnitude < 1e-3 then
		return
	end
	LAST.at, LAST.n, LAST.point = now, LAST.n + 1, point or LAST.point
	if shooter == c and burst == 0 then -- glass in his face: he ducks and tears at the wheel
		shooter, shootAt = nil, S.now + PAUSE
		glow(c, 1)
		c.xv += c.x > 0 and -9 or 9
	end
	if part.Name == "Radiator" then
		c.hits += (S.stamp > S.now and c.gap < 24) and 2 or 1 -- Rosa brakes: his nose is right in front of you
		if c.dark and not c.rammed then -- the black one is Rosa's: three bullets stay over until he has rammed and she brakes
			c.hits = min(c.hits, NEED - 3)
		end
		steam(c)
		event("shotAt:" .. c.name)
		if c.hits >= NEED then
			die(c)
		end
	elseif (c.rammed or not c.dark) and (part.Name == "TireL" and not c.flatL or part.Name == "TireR" and not c.flatR) then
		c[part.Name == "TireL" and "flatL" or "flatR"] = true
		c.flat += 1
		c.xv += part.Name == "TireL" and -7 or 7 -- it drags him to that side
		sound(c.root, "tyre_burst")
		event("shotAt:" .. c.name)
		if c.flat == 2 then
			die(c)
		end
	end
end
local function jolt(pitch, shy, roll)
	S.pitchV += pitch
	S.shyV += shy
	S.rollV += roll
end
local function hunt(c, dt)
	local goal, lane = c.far, c.lane
	local t = S.now + c.lane
	if c.state == "ram" then
		c.ram += dt
		if c.ram < 1.4 then -- the run-up: he falls back a little, then he comes with all he has
			lane = 0
			goal = c.ram < 0.45 and c.gap + 6 or 0
			local left = 1.4 - c.ram
			if c.ram >= 0.45 then
				c.rate = -max(0, c.gap) / max(left, dt) * (0.55 + 0.9 * (1 - left))
			end
		elseif c.ram < 9 then
			c.ram, c.gap, c.rate, c.rammed = 10, 0, 17, true
			jolt(-0.55, c.x * 0.02 + 0.18, 0.2)
			for _, d in ipairs(van.doors) do
				d.w += d == van.doors[1] and -260 or -190
			end
			sound(c.root, "car_ram")
			event("ride:rammed:" .. c.name)
		elseif c.gap > 13 then
			c.state = "hunt"
		else
			lane, goal = 0, 20
		end
	elseif shooter == c then
		goal = c.near + 4
	else -- he comes and goes, never at the same beat as the others
		local wave = 0.5 + 0.5 * sin(t * 0.47) * cos(t * 0.19 + 1)
		goal = c.near + (c.far - c.near) * wave
		if S.stamp > S.now then
			goal = 9
		end
	end
	if c.name == "Black" and c.state == "hunt" and S.stamp <= S.now then -- he will not hold still for you, only when Rosa brakes
		lane = 7.5 * sin(t * 0.9) + 2 * sin(t * 2.3)
	end
	if c.state ~= "ram" or c.ram > 9 then
		local want = clamp((goal - c.gap) * 0.9, -34, 22)
		c.rate += (want - c.rate) * min(1, dt * 2.4)
		if S.a < -6 then -- you brake, he sees it too late
			c.rate += S.a * dt * 0.5
		end
	end
	c.gap += c.rate * dt
	if c.gap < 4 and c.state ~= "ram" then
		c.gap, c.rate = 4, max(0, c.rate)
	end
	c.xv += ((lane + 1.2 * sin(t * 1.3) - c.x) * 2.2 - c.xv * 2.4) * dt
	c.x += c.xv * dt
	c.v = max(0, S.v - c.rate)
	c.s = S.s - REAR - c.nose - c.gap
	c.yaw = -c.xv / max(14, c.v)
end
local function roll(c, dt) -- without water: he coasts to the kerb. The black one goes sideways and shuts the road
	local black = c.name == "Black"
	local age = S.now - c.since
	c.v = max(0, c.v - (black and 30 or 15) * dt)
	c.s += c.v * dt
	c.gap = S.s - REAR - c.nose - c.s
	local side = c.lane < 0 and -12.4 or 12.4
	if black then
		c.yaw += ((c.v > 1 and 1.25 or c.yaw) - c.yaw) * min(1, dt * 1.7)
		c.x += (2.5 - c.x) * min(1, dt * 0.8)
	else
		local k = min(1, dt * 0.9) * min(1, c.v / 12)
		c.yaw = -(side - c.x) * 0.9 * min(1, c.v / 12) / max(14, c.v)
		c.x += (side - c.x) * k
	end
	if not c.gone and (c.gap > 120 or c.v == 0) then
		c.gone = true
		event("ride:out:" .. c.name)
	end
	c.off = c.gap > BEHIND - 30 or age > 30
end
local function shots(dt) -- one at a time leans out. First his lamps glare, then he shoots
	if flags.loop_fire == false or van.shut > 0.6 and (not shooter or burst == 0) then
		if shooter then
			glow(shooter, 1)
			shooter = nil
		end
		shootAt = max(shootAt, S.now + 1.2)
		return
	end
	if not shooter then
		if S.now >= shootAt then
			local best
			for _, name in ipairs(order) do
				local c = cars[name]
				if c.state == "hunt" and not c.dark and S.now - c.since > 5 and c.gap < 74 and (not best or c.lastShot < best.lastShot) then
					best = c
				end
			end
			if best then
				shooter, burst, best.aimAt, best.lastShot = best, 0, S.now, S.now
				glow(best, 2)
				event("ride:aim:" .. best.name)
			else
				shootAt = S.now + 0.5
			end
		end
		return
	end
	local c = shooter
	if c.state ~= "hunt" then
		shooter = nil
		return
	end
	local t = S.now - c.aimAt - AIM
	if t < 0 then
		return
	end
	local n = min(4, floor(t / 0.095) + 1)
	if n > burst then
		burst = n
		c.flash.Enabled = true
		c.flashOff = S.now + 0.045
		c.spark:Emit(3)
		sound(c.root, "uzi_far")
		if n == 1 then
			van.sparks:Emit(9)
			sound(van.model, "van_hit")
			jolt(0.05, 0.05, 0.05)
		end
	end
	if t > 0.42 then
		shooter, shootAt = nil, S.now + PAUSE + 1.4 * noise(S.now, 3.3)
		glow(c, 1)
		S.hits += 1
		event("ride:hit:" .. S.hits)
	end
end

-- ===== the back doors: loose wings on their hinges =====
local function doors(dt)
	local q = find(S.s)
	local t = q.turn ~= 0 and (S.s - q.s) / q.len or 0
	local slam = q.hard and t > 0.1 and t < 0.86
	if van.slam ~= slam then
		if van.slam and not slam and on then
			event("ride:open")
		end
		van.slam = slam
	end
	van.shut = 1
	for i, d in ipairs(van.doors) do
		local goal = 103 + 3 * noise(S.now * 3, i * 9) * min(1, S.v / 30)
		if flags.loop_shut or slam and (t > 0.16 or (q.turn > 0) == (i == 1)) then -- the wing on the outside first, then the other
			goal = 0
		elseif abs(S.g) > 6 and (q.turn > 0) == (i == 1) then -- a softer bend: one wing swings half shut
			goal = 58
		end
		d.w += ((goal - d.a) * (goal == 0 and 34 or 20) - d.w * 5) * dt
		d.a += d.w * dt
		if d.a < 0 then
			if d.w < -90 then
				sound(van.model, "van_door_slam")
			end
			d.a, d.w = 0, flags.loop_shut and 0 or -d.w * 0.28
		elseif d.a > 109 then
			d.a, d.w = 109, -d.w * 0.3
		end
		d.cf = d.hinge * ANG(0, d.way * math.rad(d.a), 0) * d.hinge:Inverse()
		van.shut = min(van.shut, 1 - d.a / 103)
	end
end

-- ===== lamps, and their long picture on the wet road =====
local function streak(b, x, y, z, k) -- one flat band where the lamp's mirror picture would lie
	local eye = workspace.CurrentCamera.CFrame.Position
	local dx, dz = x - eye.X, z - eye.Z
	local D = sqrt(dx * dx + dz * dz)
	local show = k > 0.06 and D > 8 and eye.Y > 1 and D < 150
	if show ~= b.show then
		b.show = show
		b.beam.Enabled = show
	end
	if show then
		local ux, uz = dx / D, dz / D
		local mid = D * eye.Y / (eye.Y + y)
		local a, e = max(4, mid * 0.5), min(D - 0.5, mid * 1.9)
		local d, side = V3(ux, 0, uz), V3(-uz, 0, ux)
		b.a0.CFrame = CFrame.fromMatrix(V3(eye.X + ux * a, 0.09, eye.Z + uz * a), d, side)
		b.a1.CFrame = CFrame.fromMatrix(V3(eye.X + ux * e, 0.09, eye.Z + uz * e), d, side)
	end
end
local function sea(show) -- the bridge is straight: they are laid once, when the first span stands behind the van
	if S.sea == show then
		return
	end
	S.sea = show
	for _, b in ipairs(shine) do
		b.beam.Enabled = show
		if show then
			local dir = b.dir
			b.a0.CFrame = CFrame.fromMatrix(dir * b.near + V3(0, -14.7, 0), dir, dir:Cross(V3(0, 1, 0)))
			b.a1.CFrame = CFrame.fromMatrix(dir * b.far + V3(0, -14.7, 0), dir, dir:Cross(V3(0, 1, 0)))
		end
	end
end
local function lights()
	local many = LIGHTS[S.level]
	while lampOf.head < lampOf.tail do
		local e = lampOf[lampOf.head % #lampOf + 1]
		if e.s > S.s + 8 then
			break
		end
		lampOf.head += 1
		if e.s > S.s - APART * many then
			lampAt = lampAt % many + 1
			local l = lamps[lampAt]
			local d = e.lamp
			l.of, l.s, l.seg, l.rel, l.b = d, e.s, e.seg, d.rel, d.bright
			l.light.Color, l.light.Range, l.light.Angle = d.color, d.range, d.angle
			l.glow.ImageColor3 = d.color
			l.cone.Color = d.tint
			l.cone.Attachment1.Position = V3(0, 0, -min(d.high, d.range))
			l.board.Enabled, l.cone.Enabled = true, S.level >= 1
			l.streak.beam.Color = d.tint
		end
	end
	for _, l in ipairs(lamps) do
		if l.of then
			local d = S.s - l.s
			local k = clamp((d + 8) / 12, 0, 1) * clamp((APART * many + 30 - d) / 40, 0, 1)
			if k <= 0 and d > 0 or l.seg.piece == nil then
				l.of = nil
				l.light.Enabled = false
				l.board.Enabled, l.cone.Enabled = false, false
				l.streak.beam.Enabled, l.streak.show = false, false
			else
				local cf = W * l.seg.base * l.rel
				l.part.CFrame = cf
				l.light.Enabled = k > 0.02
				if l.of.dead then -- it wants to, it can not
					k *= noise(S.now * 9, 4.5) > 0.22 and 1 or 0.04
				end
				l.light.Brightness = l.b * k
				streak(l.streak, cf.X, cf.Y, cf.Z, k)
				local step = floor(k * 8 + 0.5)
				if step ~= l.step then
					l.step = step
					l.glow.ImageTransparency = 1 - 0.62 * step / 8
					l.cone.Transparency = CONE[step]
				end
			end
		end
	end
	for _, name in ipairs(order) do
		local c = cars[name]
		if c.shown and c.lit > 0 then
			local p = c.cf * CF(0, 1.9, -c.nose)
			streak(c.streak, p.X, p.Y, p.Z, 1)
		elseif c.streak.show then
			c.streak.show = false
			c.streak.beam.Enabled = false
		end
	end
end

-- ===== one picture =====
local function gather() -- who moves from now on
	dirty = false
	table.clear(P)
	table.clear(C)
	for i, p in ipairs(van.parts) do
		P[i] = p
	end
	local n = #van.parts
	van.n = n
	for i, f in ipairs(far) do
		P[n + i] = f.part
	end
	n += #far
	for _, name in ipairs(order) do
		local c = cars[name]
		c.shown = c.state ~= "away" and c.state ~= "wait"
		if c.shown then
			for _, p in ipairs(c.parts) do
				n += 1
				P[n] = p
			end
		end
	end
	fixed = n
	for i = 0, count - 1 do
		for _, p in ipairs(seg(i).piece.parts) do
			n += 1
			P[n] = p
		end
	end
end
local function fresh() -- a start, or a new try after a fall
	S.settle = -1
	S.v, S.a, S.stamp = 0, 0, 0
	S.roll, S.rollV, S.pitch, S.pitchV, S.shy, S.shyV = 0, 0, 0, 0, 0, 0
	S.hits, shooter, shootAt, burst, S.slammed = 0, nil, S.now + 6, 0, -1e3
	for _, name in ipairs(order) do
		cars[name].hits = 0
		hide(cars[name])
	end
	for _, d in ipairs(van.doors) do
		d.a, d.w = flags.loop_shut and 0 or 103, 0
	end
	lay(flags.loop_road == "bridge")
	S.v = S.target
	for _, name in ipairs(order) do
		local order_ = flags["loop_" .. name]
		if order_ and order_ ~= "leave" and not flags["broke_" .. name] then
			come(cars[name], 110)
		end
	end
end
local function speed(v)
	S.target = type(v) == "number" and v or SPEED[string.match(tostring(v), "^%a+")] or 0
	if S.target == SPEED.brake then
		S.stamp = S.now + 2.4
		sound(van.model, "tyres_brake")
	end
end
local function apply(name, value) -- a flag has changed
	flags[name] = value
	if name == "loop" then
		speed(value)
		S.settle = S.settle > 0 and min(S.settle, 0.08) or S.settle
	elseif S.settle > 0 then
		return -- all of it is read when the new try begins
	end
	local c = cars[string.match(name, "^loop_(%w+)$") or ""]
	if c then
		if (value == "come" or value == "near") and c.state == "away" and not flags["broke_" .. c.name] then
			come(c, value == "near" and 30 or 215)
			if c.dark then -- the road belongs to him: the others give way
				for _, other in ipairs(order) do
					if other ~= c.name and cars[other].state == "hunt" then
						cars[other].state = "leave"
						glow(cars[other], 1)
					end
				end
			end
		elseif value == "side" and c.state == "away" and not flags["broke_" .. c.name] then
			c.state = "wait"
		elseif value == "leave" and c.state == "hunt" then
			c.state = "leave"
		elseif type(value) == "string" and string.sub(value, 1, 3) == "ram" and c.state == "hunt" then
			c.state, c.ram = "ram", 0
			if shooter == c then
				shooter = nil
			end
			glow(c, 2)
			event("ride:ram:" .. c.name)
		end
	end
end
function StreetLoop.set(name, value)
	if on then
		apply(name, value)
	end
end

local function step()
	local now = Clock.now()
	local dt = min(0.1, now - S.last)
	S.last = now
	if dt <= 0 then
		return -- pause
	end
	S.now, S.dt = now, dt
	if S.settle > 0 then
		S.settle -= dt
		if S.settle > 0 then
			return
		end
		fresh()
	end
	-- speed
	local goal = S.target
	if goal == SPEED.brake and S.stamp <= now then
		goal = SPEED.cruise
	end
	for i = 0, 2 do
		local k = abs(bendAt(S.s + i * 22))
		if k > 1e-4 then
			goal = min(goal, sqrt(SIDE / k))
		end
	end
	local before = S.v
	if S.v < goal then
		S.v = min(goal, S.v + GAS * dt)
	else
		S.v = max(goal, S.v - (S.stamp > now and STAMP or BRAKE) * dt)
		if S.v == 0 and before > 0 then
			event("ride:stopped")
		end
	end
	S.a = (S.v - before) / dt
	S.s += S.v * dt
	S.spin += S.v * dt
	-- the way
	while seg(count - 1).s + seg(count - 1).len < S.s + AHEAD do
		local n = count
		nextPiece()
		if n == count then
			break
		end
	end
	while count > 1 and seg(0).s + seg(0).len < S.s - BEHIND do
		drop()
	end
	local here = find(S.s)
	if not here.entered then
		here.entered = true
		local bridge = here.piece.kind == "bridge"
		if bridge ~= S.bridge then
			S.bridge = bridge
			event(bridge and "ride:bridge" or "ride:land")
		end
	end
	local soon = find(S.s + S.v * 1.3)
	if not soon.told then
		soon.told = true
		if soon.turn ~= 0 then
			soon.hard = S.now - S.slammed > SLAM and not S.bridge and not flags.loop_shut
			if soon.hard then
				S.slammed = S.now
				event("ride:slam")
			end
			event(soon.turn > 0 and "ride:left" or "ride:right")
		end
	end
	sea(S.bridge and seg(0).piece.kind ~= "street")
	-- the body of the van on its springs: he stands still, so the world leans
	local k = bendAt(S.s)
	S.turn = k
	S.face += k * S.v * dt
	S.g = S.v * S.v * k
	local n = max(1, math.ceil(dt / 0.02))
	local h = dt / n
	for _ = 1, n do
		S.rollV += ((S.g * LEAN - S.roll) * 60 - S.rollV * 6) * h
		S.roll += S.rollV * h
		S.pitchV += ((-S.a * DIP - S.pitch) * 75 - S.pitchV * 6.5) * h
		S.pitch += S.pitchV * h
		S.shyV += (-S.shy * 60 - S.shyV * 8) * h
		S.shy += S.shyV * h
	end
	S.swingV += (-S.g * 0.055 - S.swing * 9 - S.swingV * 1.1) * dt -- the clothes on the rail want to go on straight
	S.swing = clamp(S.swing + S.swingV * dt, -1.1, 1.1)
	local rough = min(1, S.v / 40)
	local x = 1.1 * sin(S.s / 97) + 0.5 * sin(S.s / 41 + 1) - clamp(k * 260, -2.4, 2.4) -- he cuts the bends
	local yaw = S.v > 1 and -(x - S.x) / max(0.01, S.v * dt) or 0
	S.x, S.yaw = x, S.yaw + (clamp(yaw, -0.06, 0.06) - S.yaw) * min(1, dt * 6)
	local bump = rough * (0.035 * noise(S.s / 6, 1.5) + (S.bridge and 0.05 * max(0, sin(S.s * math.pi / 9)) ^ 12 or 0)) -- on the bridge the joints of the deck
	W = ANG(S.pitch, S.shy, S.roll + rough * 0.004 * noise(S.s / 11, 7.5)) * (place(S.s) * CF(x, bump, 0) * ANG(0, S.yaw, 0)):Inverse()

	if dirty then
		gather()
	end
	-- van: doors and wheels
	doors(dt)
	local wheel = ANG(-(S.spin / 1.15) % (2 * math.pi), 0, 0)
	for i, kind in ipairs(van.kind) do
		if kind < 0 then -- a coat on the rail: every one a little later than the one before
			local h = van.coats[-kind]
			C[i] = van.home * h.at * ANG(S.pitch * 3, 0, S.swing * h.k + 0.03 * noise(now * 0.9, kind)) * h.at:Inverse() * van.rel[i]
		elseif kind == 0 then
			C[i] = van.home * CF(van.rel[i].Position) * wheel * van.rel[i].Rotation
		else
			C[i] = van.home * van.doors[kind].cf * van.rel[i]
		end
	end
	-- cars
	local at = #van.parts + #far
	for _, name in ipairs(order) do
		local c = cars[name]
		if c.state == "wait" then
			sideStreet(c)
		elseif c.state == "side" then
			side(c)
		elseif c.state == "dead" then
			roll(c, dt)
		elseif c.state == "leave" then
			c.rate += (30 - c.rate) * min(1, dt)
			c.gap += c.rate * dt
			c.v, c.s = max(0, S.v - c.rate), S.s - REAR - c.nose - c.gap
			c.off = c.gap > BEHIND - 30
		elseif c.state ~= "away" then
			hunt(c, dt)
			if c.state == "hunt" and c.lit == 2 and shooter ~= c then
				glow(c, 1)
			end
		end
		if c.shown then
			c.spin += c.v * dt
			c.sink += (min(1, c.flat) - c.sink) * min(1, dt * 6)
			c.cf = W * place(c.s) * CF(c.x, 0.02 * noise(c.s / 5, c.lane), 0) * ANG(-0.03 * c.sink, c.yaw, c.flatL ~= c.flatR and (c.flatL and 0.035 or -0.035) * c.sink or 0)
			local turn = ANG(-(c.spin / 1.07) % (2 * math.pi), 0, 0)
			for i, rel in ipairs(c.rel) do
				C[at + i] = c.wheel[i] and c.cf * CF(rel.Position) * turn * rel.Rotation or c.cf * rel
			end
			at += #c.rel
			if c.flashOff and now > c.flashOff then
				c.flash.Enabled, c.flashOff = false, nil
			end
		end
	end
	shots(dt)
	-- the street
	at = fixed
	for i = 0, count - 1 do
		local q = seg(i)
		local base = W * q.base
		for j, rel in ipairs(q.piece.rel) do
			C[at + j] = base * rel
		end
		at += #q.piece.rel
	end
	local lean = ANG(S.pitch, S.shy, S.roll) -- the city stands where it stands: when the van turns it goes round
	local round = lean * ANG(0, -S.face, 0)
	for i, f in ipairs(far) do
		C[van.n + i] = f.flows and lean * CF(0, 0, S.s % 50) * f.rel or round * f.rel
	end
	workspace:BulkMoveTo(P, C, Enum.BulkMoveMode.FireCFrameChanged)
	for _, name in ipairs(order) do -- who is out of sight goes now, when nobody counts places any more
		local c = cars[name]
		if c.off then
			if c.state == "leave" then
				event("ride:out:" .. name)
			end
			hide(c)
		end
	end
	lights()
	-- what the van throws behind itself: its room lamp through the open doors, and red when Rosa stands on the brake
	local red = (S.a < -4 or S.stamp > now) and 1 or 0
	S.red += (red - S.red) * min(1, dt * (red > S.red and 26 or 9))
	local open = 1 - max(0, van.shut)
	if abs(open - van.wasOpen) > 0.02 or abs(S.red - van.wasRed) > 0.02 then
		van.wasOpen, van.wasRed = open, S.red
		van.spill.Brightness = 1.7 * open
		van.brake.Brightness = 0.7 + 3.2 * S.red
		for _, p in ipairs(van.tails) do
			p.Color = TAIL:Lerp(STOP, S.red)
		end
	end
	-- rain and spray go with the speed, in steps
	local notch = floor(S.v / 8 + 0.5)
	if notch ~= S.notch then
		S.notch = notch
		van.spray.Rate, van.spray2.Rate = notch * 3 * S.share, notch * 3 * S.share
		van.rain.CFrame = CF(0, 13, 26) * ANG(-math.atan2(S.v, 64), 0, 0)
	end
	if now > S.look then
		if not van.hum and Late.has("Mix", "loop") then
			local ok, h = pcall(Mix.loop, van.model, "van_idle", { fade = 0.5, keep = true, speed = 1.35, loud = 1.3 })
			van.hum = ok and h or nil
		end
		if van.hum then
			pcall(van.hum.volume, van.hum, 0.25 + 0.75 * min(1, S.v / 62), 0.8)
			pcall(van.hum.speed, van.hum, 0.8 + 0.3 * min(1.2, S.v / 62), 0.8)
		end
		S.look = now + 1
		local other = workspace:FindFirstChild("LookFx") -- the look modules still bring the steam and the fire of Mission 1 to every map: a pale blob over the road
		for _, e in ipairs(other and other:GetDescendants() or {}) do
			if e:IsA("ParticleEmitter") and M1_AIR[e.Parent.Name] then
				e:Destroy()
			end
		end
		S.level = Late.has("Graphics", "level") and Graphics.level() or 3
		S.share = ({ [0] = 0.3, 0.45, 0.75, 1 })[S.level]
	end
end

function StreetLoop.state()
	out.v, out.turn, out.gforce, out.bridge, out.way, out.doors, out.hits = S.v, S.turn, S.g, S.bridge, S.s, 1 - (van.shut or 0), S.hits
	out.piece = count > 0 and find(S.s).piece.name or nil
	for _, name in ipairs(order) do
		local c = cars[name]
		out.gap[name] = c.shown and c.gap or nil
		out.left[name] = max(0, NEED - c.hits)
	end
	return out
end

-- ===== start and end =====
local function words(text)
	return string.split(text or "", " ")
end
local function make(class, parent, props)
	local i = Instance.new(class)
	for k, v in pairs(props) do
		i[k] = v
	end
	i.Parent = parent
	return i
end
local function unseen(model) -- boxes for bullets: 0.9 see-through so that a hit gives sparks and no hole that would hang in the air, here they are not drawn at all
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p:GetAttribute("Hit") then
			p.LocalTransparencyModifier = 1
		end
	end
end
local function picture(name)
	local id = require(RS:WaitForChild("Ids"))[name]
	return id and id ~= "" and id or ""
end
local function band(color)
	local a0, a1 = make("Attachment", folder.Anchor, { Name = "S0" }), make("Attachment", folder.Anchor, { Name = "S1" })
	return { a0 = a0, a1 = a1, show = false, beam = make("Beam", folder.Anchor, {
		Texture = picture("Glint"), TextureMode = Enum.TextureMode.Stretch, TextureLength = 1, TextureSpeed = 0, LightEmission = 1, LightInfluence = 0, Brightness = 2, Segments = 6, FaceCamera = false,
		Width0 = 2, Width1 = 6, Color = ColorSequence.new(color), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.3), NumberSequenceKeypoint.new(1, 1) }),
		Attachment0 = a0, Attachment1 = a1, Enabled = false }) }
end
local function seq(...)
	local t, k = { ... }, {}
	for i = 1, #t, 2 do
		table.insert(k, NumberSequenceKeypoint.new(t[i], t[i + 1]))
	end
	return NumberSequence.new(k)
end
local function mist(parent, rate, size, clear, life, speed, back)
	return make("ParticleEmitter", parent, { Texture = picture("Smoke"), Rate = rate, Size = seq(0, size[1], 1, size[2]), Transparency = seq(0, 1, 0.12, clear, 1, 1), Lifetime = NumberRange.new(life * 0.7, life), Speed = NumberRange.new(speed * 0.6, speed),
		SpreadAngle = Vector2.new(24, 24), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60), Acceleration = V3(0, 2, back), Color = ColorSequence.new(Color3.fromRGB(196, 204, 214)), LightInfluence = 0.8, LightEmission = 0.1 })
end

local function readPieces()
	for _, m in ipairs(map.Loop:GetChildren()) do
		local home = m:GetPivot()
		local p = { name = m.Name, len = m:GetAttribute("Length"), turn = m:GetAttribute("Turn") or 0, kind = m:GetAttribute("Kind"), sideU = m:GetAttribute("SideU"), sideX = m:GetAttribute("SideX"), parts = {}, rel = {}, lamps = {}, busy = false }
		for _, x in ipairs(m:GetDescendants()) do
			if x:IsA("BasePart") then
				local rel = home:ToObjectSpace(x.CFrame)
				if x.Name == "Light" then
					local col = x:GetAttribute("Color")
					table.insert(p.lamps, { u = x:GetAttribute("U"), rel = rel, color = col, tint = ColorSequence.new(col), dead = x:GetAttribute("Dead"), high = rel.Y, bright = x:GetAttribute("Bright"), range = x:GetAttribute("Range"), angle = x:GetAttribute("Angle") })
				else
					table.insert(p.parts, x)
					table.insert(p.rel, rel)
				end
			end
		end
		table.sort(p.lamps, function(a, b)
			return a.u < b.u
		end)
		pieces[m.Name] = p
		for i, part in ipairs(p.parts) do
			part.CFrame = AWAY * p.rel[i]
		end
	end
end
local function readCars()
	for _, m in ipairs(map.Moving:GetChildren()) do
		if m:GetAttribute("Chase") then
			local home = m:GetPivot()
			local c = { name = m.Name, model = m, root = m.PrimaryPart, dark = m:GetAttribute("Dark") == true, shown = false, flat = 0, sink = 0, nose = m:GetAttribute("Nose"), lane = m:GetAttribute("Lane"), near = m:GetAttribute("Near"), far = m:GetAttribute("Far"), parts = {}, rel = {}, wheel = {}, eyes = {}, flare = {}, state = "away", hits = 0, gap = 0, rate = 0, s = 0, v = 0,
				x = 0, xv = 0, yaw = 0, spin = 0, lit = -1, lastShot = 0, since = 0, ram = 0, cf = home }
			for _, p in ipairs(m:GetDescendants()) do
				if p:IsA("BasePart") then
					table.insert(c.parts, p)
					table.insert(c.rel, home:ToObjectSpace(p.CFrame))
					table.insert(c.wheel, string.sub(p.Name, 1, 5) == "Wheel")
					if p.Name == "Eye" then
						table.insert(c.eyes, p)
						local b = make("BillboardGui", p, { Name = "Flare", Size = UDim2.fromScale(6, 6), LightInfluence = 0, Brightness = 1.2, MaxDistance = 260, Enabled = false })
						make("ImageLabel", b, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = picture("Glow"), ImageColor3 = Color3.fromRGB(255, 240, 214), ImageTransparency = 0.45 })
						table.insert(c.flare, b)
					elseif p:GetAttribute("Hit") then
						cars[p] = c
					end
				end
			end
			local front = make("Attachment", c.root, { Name = "Lamp", CFrame = c.root.CFrame:ToObjectSpace(home * CF(0, 1.9, -c.nose - 0.3) * ANG(math.rad(-1.5), 0, 0)) })
			c.light = make("SpotLight", front, { Range = 60, Angle = 64, Color = Color3.fromRGB(255, 240, 214), Brightness = 3, Enabled = false, Face = Enum.NormalId.Front })
			local grill = make("Attachment", c.root, { Name = "Steam", CFrame = c.root.CFrame:ToObjectSpace(home * CF(0, 2.7, -c.nose + 0.8)) })
			c.steam = mist(grill, 0, { 1, 6.5 }, 0.72, 1.1, 7, 34)
			c.steam.Enabled = false
			local gun = make("Attachment", c.root, { Name = "Gun", CFrame = c.root.CFrame:ToObjectSpace(home * CF(3.3, 3.5, -2.2)) })
			c.flash = make("PointLight", gun, { Range = 16, Brightness = 5, Color = Color3.fromRGB(255, 206, 130), Enabled = false })
			c.spark = make("ParticleEmitter", gun, { Texture = picture("Glow"), Rate = 0, Size = seq(0, 2.6, 1, 1), Transparency = seq(0, 0, 1, 1), Lifetime = NumberRange.new(0.04, 0.06), Speed = NumberRange.new(0), Color = ColorSequence.new(Color3.fromRGB(255, 214, 140)), LightEmission = 1, LightInfluence = 0 })
			c.streak = band(Color3.fromRGB(255, 240, 214))
			cars[m.Name] = c
			table.insert(order, m.Name)
		end
	end
	table.sort(order, function(a, b) -- Car1, Car2, Black
		return (a == "Black" and "Z" or a) < (b == "Black" and "Z" or b)
	end)
	for _, name in ipairs(order) do
		hide(cars[name])
	end
end
local function readFar()
	for i = 1, 26 do
		local a = i * 2 * math.pi / 26 + 0.09 * sin(i * 7.3)
		local dir = V3(sin(a), 0, cos(a))
		if abs(dir.X) > 0.16 then -- not under the bridge
			local b = band(i % 4 == 0 and Color3.fromRGB(150, 176, 200) or i % 7 == 0 and Color3.fromRGB(214, 60, 44) or Color3.fromRGB(222, 164, 104))
			b.dir, b.near, b.far = dir, 60 + 50 * abs(sin(i * 3.1)), 330 + 60 * sin(i * 1.7)
			b.beam.Width0, b.beam.Width1, b.beam.Brightness, b.beam.Segments = 7, 13, 1.7, 8
			table.insert(shine, b)
		end
	end
	for _, p in ipairs(map.Moving.Far:GetChildren()) do
		if p:IsA("BasePart") then
			table.insert(far, { part = p, rel = p.CFrame, flows = p.Name == "Water" })
		end
	end
end
local function readVan()
	local m = map.Moving.Van
	van.model, van.home, van.shut = m.PrimaryPart, m:GetPivot(), 0
	for i, d in ipairs({ { "RL", V3(-2.76, 4.8, 8.87), -1 }, { "RR", V3(2.76, 4.8, 8.87), 1 } }) do -- models.json of the van: they open by 108 to the outside
		van.doors[i] = { hinge = CF(d[2]), way = d[3], a = 103, w = 0, cf = CF(), name = d[1] }
	end
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local kind = string.sub(p.Name, 1, 5) == "Wheel" and 0 or nil
			local coat = tonumber(string.match(p.Name, "^Coat(%d)"))
			if coat then
				kind = -coat
				van.coats[coat] = { at = CF(p.Position.X, 7.7, p.Position.Z), k = 1.12 - 0.14 * coat }
			end
			for i, d in ipairs(van.doors) do
				if string.match(p.Name, "%u%u$") == d.name and kind == nil then
					kind = i
				end
			end
			if kind then
				table.insert(van.parts, p)
				table.insert(van.rel, van.home:ToObjectSpace(p.CFrame))
				table.insert(van.kind, kind)
			end
		end
	end
	van.spill = make("SpotLight", make("Attachment", folder.Anchor, { Name = "Spill", CFrame = CFrame.lookAt(V3(0, 7.5, 7.2), V3(0, 1.5, 30)) }), { Range = 42, Angle = 92, Color = Color3.fromRGB(255, 226, 188), Brightness = 1.7, Shadows = false })
	van.brake = make("SpotLight", make("Attachment", folder.Anchor, { Name = "Brake", CFrame = CFrame.lookAt(V3(0, 3.4, 9.2), V3(0, 0, 20)) }), { Range = 30, Angle = 150, Color = Color3.fromRGB(255, 46, 30), Brightness = 0.9, Shadows = false })
	van.wasOpen, van.wasRed, van.tails = -1, -1, {}
	for _, x in ipairs({ -2.96, 2.96 }) do
		table.insert(van.tails, make("Part", folder, { Name = "Tail", Size = V3(0.34, 0.62, 0.05), CFrame = CF(x, 3.72, 8.88), Material = Enum.Material.Neon, Color = TAIL, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }))
	end
	local function under(x)
		return make("Attachment", folder.Anchor, { Name = "Spray", CFrame = CF(x, 0.5, 6.6) * ANG(math.rad(64), 0, 0) })
	end
	van.spray, van.spray2 = mist(under(-2.8), 0, { 1, 7 }, 0.88, 0.7, 26, 20), mist(under(2.8), 0, { 1, 7 }, 0.88, 0.7, 26, 20)
	van.rain = make("Part", folder, { Name = "RainBox", Size = V3(34, 0.2, 40), Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CFrame = CF(0, 13, 26) })
	make("ParticleEmitter", van.rain, { Name = "Rain", Texture = picture("Drop"), Rate = 70, Size = NumberSequence.new(0.5), Squash = NumberSequence.new(2), Lifetime = NumberRange.new(0.16, 0.2), Speed = NumberRange.new(76), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.zero,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Transparency = NumberSequence.new(0.5), LightInfluence = 0.6, LightEmission = 0.15 })
	local frame = make("Attachment", folder.Anchor, { Name = "Frame", CFrame = CF(-2.6, 7.4, 8.6) * ANG(0, math.pi, 0) })
	van.sparks = make("ParticleEmitter", frame, { Texture = picture("Glow"), Rate = 0, Size = seq(0, 0.28, 1, 0.05), Lifetime = NumberRange.new(0.15, 0.4), Speed = NumberRange.new(6, 18), SpreadAngle = Vector2.new(70, 70), Acceleration = V3(0, -40, 0), Color = ColorSequence.new(Color3.fromRGB(255, 200, 120)), LightEmission = 1, LightInfluence = 0 })
end

function StreetLoop.start(new)
	StreetLoop.stop()
	Late = require(RS:WaitForChild("Late"))
	Clock = require(RS:WaitForChild("Clock"))
	Graphics, Mix = Late.get("Graphics"), Late.get("Mix")
	remote = RS:WaitForChild("Mission", 20)
	map = new
	folder = make("Folder", workspace, { Name = "StreetLoopFx" })
	make("Part", folder, { Name = "Anchor", Size = V3(0.2, 0.2, 0.2), Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CFrame = CF() })
	bell = make("BindableEvent", folder, { Name = "Bell" }) -- every event also rings here (tests, scenes)
	BEHIND, AHEAD = map:GetAttribute("Behind") or BEHIND, map:GetAttribute("Ahead") or AHEAD
	S.streets, S.spans, S.head = words(map:GetAttribute("Streets")), words(map:GetAttribute("Bridge")), map:GetAttribute("Head")
	S.startStreets, S.startBridge = words(map:GetAttribute("StartStreets")), words(map:GetAttribute("StartBridge"))
	S.startAt, S.startBridgeAt = map:GetAttribute("StartAt"), map:GetAttribute("StartBridgeAt")
	S.sea = nil
	S.level, S.share, S.look, S.notch, S.last, S.now, S.settle, S.target = 3, 1, 0, -1, Clock.now(), Clock.now(), 0.15, 0
	for i = 1, 80 do
		lampOf[i] = { s = 0 }
	end
	lampOf.head, lampOf.tail = 0, 0
	for i = 1, LIGHTS[3] do
		local p = make("Part", folder, { Name = "Lamp" .. i, Size = V3(0.2, 0.2, 0.2), Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false })
		local board = make("BillboardGui", p, { Name = "Halo", Size = UDim2.fromScale(9, 9), LightInfluence = 0, Brightness = 1.3, MaxDistance = 400, Enabled = false })
		local halo = make("ImageLabel", board, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = picture("Glow"), ImageTransparency = 1 })
		local cone = make("Beam", p, { Texture = picture("Cone"), TextureMode = Enum.TextureMode.Stretch, TextureLength = 1, TextureSpeed = 0, FaceCamera = true, LightEmission = 1, LightInfluence = 0, Width0 = 1.4, Width1 = 21, Segments = 8, Transparency = CONE[0], Enabled = false,
			Attachment0 = make("Attachment", p, { Name = "Top" }), Attachment1 = make("Attachment", p, { Name = "Foot", Position = V3(0, 0, -21) }) })
		lamps[i] = { board = board, glow = halo, cone = cone, step = 0, part = p, light = make("SpotLight", p, { Face = Enum.NormalId.Front, Enabled = false, Shadows = false }), streak = band(Color3.new(1, 1, 1)) }
	end
	readPieces()
	readVan()
	readFar()
	readCars()
	unseen(map)
	for key, value in pairs(map:GetAttributes()) do
		if string.match(key, "^F_loop") or string.match(key, "^F_broke_") then
			flags[string.sub(key, 3)] = value
		end
	end
	speed(flags.loop)
	links = {
		map.AttributeChanged:Connect(function(key)
			if string.sub(key, 1, 6) == "F_loop" or string.sub(key, 1, 8) == "F_broke_" then
				apply(string.sub(key, 3), map:GetAttribute(key))
			end
		end),
		workspace:GetAttributeChangedSignal("Run"):Connect(function() -- a new try: the flags of the checkpoint arrive in the same moment
			S.settle = 0.15
		end),
	}
	struck = RS:FindFirstChild("Struck")
	if struck then
		table.insert(links, struck.Event:Connect(function(part, how, point)
			if how == "bullet" then
				StreetLoop.bullet(part, point)
			end
		end))
	end
	local Fx = require(RS:WaitForChild("GunFx")) -- every gun reports here what it hit and is no man
	local old = Fx.hit
	local mine = function(hit, small)
		StreetLoop.bullet(hit.Instance, hit.Position)
		return old(hit, small)
	end
	Fx.hit = mine
	unhook = function()
		if Fx.hit == mine then
			Fx.hit = old
		end
	end
	on = true
	RunService:BindToRenderStep("StreetLoop", Enum.RenderPriority.Camera.Value - 3, step)
end
function StreetLoop.stop()
	if not on then
		return
	end
	on = false
	RunService:UnbindFromRenderStep("StreetLoop")
	unhook()
	for _, c in ipairs(links) do
		c:Disconnect()
	end
	for _, t in ipairs({ pieces, cars, order, P, C, flags, lamps, lampOf, van.parts, van.rel, van.kind, van.doors, van.coats, far, shine }) do
		table.clear(t)
	end
	first, count, dirty, shooter, map = 1, 0, true, nil, nil
	if van.hum then
		pcall(van.hum.stop, van.hum, 0.2)
		van.hum = nil
	end
	folder:Destroy()
	folder, bell = nil, nil
end
return StreetLoop
