-- THE HIT: what a man sees, hears and walks with (ServerScriptService.Senses). One place for every brain: men with guns (SoldierAI), street and story people (ActorAI), guard cameras (Stealth).
-- Solo game: there is one player. All times are Hub.now(), the clock that stands still in the pause.
--
--	Senses.new(model, part, C) -> me			the table of one man. part = where he was born, C = his numbers (below). Brains put their own fields into it
--	Senses.forget(me)							he is dead or gone: stops walking, no light, nobody asks for him any more
--	Senses.player() -> char, hum, root, head	nil while he is down, dead or not there
--	Senses.you() -> table | nil					the same with more: plr char hum root feet head chest (points, crouched they are lower) crouch speed vel lit (0..1) takes unseen
--	Senses.perceive(me, dt)						writes me.visible .aware (0..1.2) .lastKnown .lastSeen .heard .heardAt .heardKind ("steps" "shot") .hearing .nearMissAt. aware 0.3 = he looks up, 1 = he knows
--	Senses.notice(from, look, C, o) -> rate, distance | nil		can somebody at `from` who looks along `look` see him, and how fast does he notice him (1 a second). o = { cos = half view, look2 = second look, eager, k, hunts }
--	Senses.clear(from, to) -> boolean			nothing in the way for eyes and bullets. Men, the player, glass and invisible walls do not count
--	Senses.ray(from, dir) -> RaycastResult | nil	the first thing that stops an eye or a bullet
--	Senses.lit(pos) -> 0..1, beam				how much light falls there: lamps of the map (RS.Look.<Map>.lamps, flags broke_ dark_), flashlights of men, daylight. beam = true: only a flashlight lights it
--	Senses.hears(me, pos, reach) -> boolean		a noise at pos that carries so far: a wall in between swallows half of it
--	Senses.mute(seconds)						a bell, a train: nobody hears anything for so long (thunder does it by itself: Hub.thunder)
--	Senses.body(me) -> model, place | nil		somebody lies there and he sees him for the first time
--	Senses.go(me, goal, speed, onDone, exact)	walks there by himself (path finding). onDone(true) = he is there. exact = he ends within 0.15 studs of it. goal = Vector3 or CFrame (then he also turns like it)
--	Senses.stop(me)
--	Senses.face(me, point)		turns the whole man (feet too), the chest never turns against the legs
--	Senses.follow(me, point, slack)				the same, but he lets the point go `slack` radians to the side before he steps around
--	Senses.free(me)				he looks where he walks
--	Senses.aim(me, point)		attribute AimAt: where head and gun point. Senses.ahead(me) = nowhere, straight ahead
--	Senses.eye(me) -> Vector3
--	Senses.mark(name) -> CFrame | nil			feet of somebody who stands on that mark (RS.Places). Also takes a part, a CFrame or a Vector3
--	Senses.loop(who) -> list | nil				data.loops[who] of the mission that runs. Senses.data() = all of it
--	Senses.ground(pos, near) -> Vector3 | nil	middle of a man (3 over the floor) who stands there, not more than `near` (5) higher or lower
--	Senses.under(pos) -> Vector3 | nil			middle of a man who stands under this lamp
--	Senses.room(pos) -> boolean					a man fits there
--	Senses.light(me, on)						his flashlight. The cone is Senses.beam(me) -> from, direction, how far
--	Senses.dazzle(pos, look, reach, half, seconds) -> list of men		a strong light goes on there (headlights): whoever stands in the cone and looks at it sees nothing for so long (attribute Dazzled = until when)
--	Senses.map() -> the map in the world | nil,	Senses.flag(name) -> value of F_<name>
--	Senses.men = { [model] = me }				everybody who has senses
--
-- C: sight (studs), fov fovWide (half view in degrees, calm and in a fight), near (this close he feels you), k (how fast he notices, 1 = soldier), hearWalk hearRun hearQuiet hearLoud (studs), ear (1), needs (a camera: so much light must be on you)
-- What a map can say: a floor part with attribute Noise = how loud steps are on it (1 = normal, wood on salt 0.6). A part in Areas with attribute Quiet = 0.4: a machine runs there, so much is left of a step
-- (attribute Flag: only while this flag is set). A part in Areas with attribute Blind = 8: steam, nobody sees farther than 8 studs through it.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local PathfindingService = game:GetService("PathfindingService")
local PhysicsService = game:GetService("PhysicsService")
local RunService = game:GetService("RunService")
local Hub = require(game:GetService("ServerScriptService"):WaitForChild("EnemyHub"))
local Places = require(RS:WaitForChild("Places"))

local V3, ZERO = Vector3.new, Vector3.zero
local clamp, min, max, abs, cos, rad = math.clamp, math.min, math.max, math.abs, math.cos, math.rad
local now = Hub.now

local Senses = { men = {}, now = now, count = { shots = 0, pins = 0, hits = 0 } } -- count: bullets of all men at him, into his cover, and those that hit
local men = Senses.men

local folder = workspace:FindFirstChild("Enemies") or Instance.new("Folder")
folder.Name = "Enemies"
folder.Parent = workspace
Senses.folder = folder

local function flat(v)
	return V3(v.X, 0, v.Z)
end

-- ===== the map and the mission =====
Senses.map = Places.map
function Senses.flag(name)
	local m = Senses.map()
	return m and m:GetAttribute("F_" .. name)
end
Senses.data = Places.data
function Senses.loop(who)
	local d = Senses.data()
	return d.loops and d.loops[who]
end

-- ===== rays =====
local eyes = RaycastParams.new()
eyes.FilterType, eyes.IgnoreWater = Enum.RaycastFilterType.Exclude, true
local floor = RaycastParams.new()
floor.FilterType, floor.IgnoreWater, floor.RespectCanCollide = Enum.RaycastFilterType.Exclude, true, true
local bodies = OverlapParams.new()
bodies.FilterType, bodies.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
do
	local ok, there = pcall(function()
		return PhysicsService:IsCollisionGroupRegistered("Sight")
	end)
	if ok and there then
		eyes.CollisionGroup = "Sight"
	end
end
local function filter(char)
	local list = { folder }
	for _, name in ipairs({ "Loose", "Crowd" }) do -- things that lie about, people of the street: nobody hides behind them and no bullet stops at them
		local f = workspace:FindFirstChild(name)
		if f then
			table.insert(list, f)
		end
	end
	if char then
		table.insert(list, char)
	end
	eyes.FilterDescendantsInstances, floor.FilterDescendantsInstances, bodies.FilterDescendantsInstances = list, list, list
end
filter()
workspace.ChildAdded:Connect(function(c)
	if c.Name == "Loose" or c.Name == "Crowd" then
		local plr = Players:GetPlayers()[1]
		filter(plr and plr.Character)
	end
end)
-- walls of houses are invisible boxes with the attribute Surface. Everything else one can look through does not stop an eye: glass, triggers, walls for the player only
function Senses.ray(from, dir)
	for _ = 1, 5 do
		local r = workspace:Raycast(from, dir, eyes)
		if not r then
			return nil
		end
		local p = r.Instance
		if p.Transparency < 0.5 or p:GetAttribute("Surface") ~= nil then
			return r
		end
		local on = r.Position + dir.Unit * 0.05
		dir -= on - from
		from = on
	end
	return nil
end
local ray = Senses.ray
local AXES = { "X", "Y", "Z" }
local blind = {} -- boxes of steam in this map
local function steam(from, to)
	for _, p in ipairs(blind) do
		local a, b, half = p.CFrame:PointToObjectSpace(from), p.CFrame:PointToObjectSpace(to), p.Size / 2
		local d, t0, t1 = b - a, 0, 1
		for _, axis in ipairs(AXES) do
			if abs(d[axis]) < 1e-4 then
				if abs(a[axis]) > half[axis] then
					t1 = -1
				end
			else
				local u, v = (-half[axis] - a[axis]) / d[axis], (half[axis] - a[axis]) / d[axis]
				t0, t1 = max(t0, min(u, v)), min(t1, max(u, v))
			end
		end
		if t1 > t0 and d.Magnitude > (typeof(p) == "Instance" and p:GetAttribute("Blind") or 8) then
			return true
		end
	end
	return false
end
function Senses.clear(from, to)
	return ray(from, to - from) == nil and not (blind[1] and steam(from, to))
end

function Senses.ground(p, near)
	local r = workspace:Raycast(p + V3(0, 7, 0), V3(0, -18, 0), floor)
	if not r or r.Normal.Y < 0.6 then
		return nil
	end
	local s = r.Position + V3(0, 3, 0)
	if abs(s.Y - p.Y) > (near or 5) then -- a roof over him, or a hole: once more from just over his head
		r = workspace:Raycast(p + V3(0, 1.5, 0), V3(0, -9, 0), floor)
		s = r and r.Position + V3(0, 3, 0)
		if not s or abs(s.Y - p.Y) > (near or 5) then
			return nil
		end
	end
	return s
end
function Senses.under(p) -- a man on the floor under a thing that hangs up there
	local r = workspace:Raycast(p - V3(0, 0.4, 0), V3(0, -60, 0), floor)
	return r and r.Position + V3(0, 3, 0)
end
local BOX = V3(2.2, 4.0, 2.2)
function Senses.room(pos)
	return #workspace:GetPartBoundsInBox(CFrame.new(pos + V3(0, 0.45, 0)), BOX, bodies) == 0
end

-- ===== the player =====
local you, youAt, last = nil, -1, {}
local Y = {} -- one table, filled anew once a frame when somebody asks
local frame = 0
RunService.Heartbeat:Connect(function()
	frame += 1
end)
local LOUD = { -- steps on this ground. A map part with the attribute Noise knows better
	[Enum.Material.Salt] = 1.7, [Enum.Material.Pebble] = 1.6, [Enum.Material.Snow] = 1.3, [Enum.Material.Metal] = 1.3, [Enum.Material.DiamondPlate] = 1.35, [Enum.Material.CorrodedMetal] = 1.35,
	[Enum.Material.Carpet] = 0.5, [Enum.Material.Fabric] = 0.5, [Enum.Material.Grass] = 0.7, [Enum.Material.LeafyGrass] = 0.8, [Enum.Material.Sand] = 0.7,
}
local quiet = {}
local slowAt = -9
local function around(y) -- what changes slowly: ten times a second is too often for the ground under him and the light on him
	local t = os.clock()
	if t - slowAt < 0.15 and last.char == y.char then
		y.noise, y.lit, y.dark, y.beam = last.noise, last.lit, last.dark, last.beam
		return
	end
	slowAt = t
	local r = workspace:Raycast(y.root.Position, V3(0, -4.5, 0), floor)
	local k = r and (r.Instance:GetAttribute("Noise") or LOUD[r.Material]) or 1
	for _, p in ipairs(quiet) do
		local a, half = p.CFrame:PointToObjectSpace(y.root.Position), p.Size / 2
		local f = p:GetAttribute("Flag")
		if abs(a.X) < half.X and abs(a.Y) < half.Y + 2 and abs(a.Z) < half.Z and (not f or Senses.flag(f)) then
			k = min(k, 1) * (p:GetAttribute("Quiet") or 0.4)
		end
	end
	y.noise = k
	y.lit, y.beam = Senses.lit(y.chest)
	y.dark = y.lit < 0.35
	if y.plr:GetAttribute("Dark") ~= (y.dark or nil) then
		y.plr:SetAttribute("Dark", y.dark or nil) -- for his screen
	end
end
function Senses.you()
	if youAt == frame then
		return you
	end
	youAt, you = frame, nil
	local plr = Players:GetPlayers()[1]
	local c = plr and plr.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local head = c and c:FindFirstChild("Head")
	if not (hum and root and head) or hum.Health <= 0 or plr:GetAttribute("Down") then
		return nil
	end
	if last.char ~= c then
		filter(c)
	end
	local crouch = c:GetAttribute("Crouching") == true
	local takes = plr:GetAttribute("Takes") -- somebody is in his arms: he stands still on his phone, but the server keeps the last speed it heard of
	local v = takes and ZERO or root.AssemblyLinearVelocity
	local at = root.Position
	local y = Y
	y.plr, y.char, y.hum, y.root, y.headPart, y.at, y.feet = plr, c, hum, root, head, at, at - V3(0, 3, 0)
	-- his body on the server always stands upright. Crouched his head is 2.6 and his chest 1.5 over his feet: what is lower than that hides him
	y.head, y.chest = at + V3(0, crouch and -0.4 or 1.4, 0), at + V3(0, crouch and -1.5 or 0, 0)
	y.crouch, y.vel, y.speed, y.takes, y.unseen = crouch, v, flat(v).Magnitude, takes, plr:GetAttribute("Unseen") == true
	y.behind = now() - (plr:GetAttribute("BehindAt") or -9) < 0.8 -- the button to grab somebody is there: on a phone the thumb has to leave CROUCH for it, nobody hears that
	y.shotAt = plr:GetAttribute("ShotAt") or 0
	if last.shotAt ~= nil and y.shotAt ~= last.shotAt then
		last.flashAt = now() -- the fire of his gun shows where he stands. The number itself may come from another clock, only that it is new counts
	end
	y.flash = now() - (last.flashAt or -9) < 0.5 and not plr:GetAttribute("ShotQuiet")
	around(y)
	last.char, last.shotAt, last.noise, last.lit, last.dark, last.beam = c, y.shotAt, y.noise, y.lit, y.dark, y.beam
	you = y
	return y
end
function Senses.player()
	local y = Senses.you()
	if y then
		return y.char, y.hum, y.root, y.headPart
	end
	return nil
end

-- ===== light and dark =====
-- A lamp lights a round piece of floor: 0.45 of its range, never wider than its cone. `lit` in the lamp's data says it better (0 = moonlight, a candle: nobody is seen by it)
local M1 = { A1 = 13, A2 = 11, K1 = 14, L1 = 12, K2 = 10, P1 = 10, P2 = 10, W1 = 10, B1 = 11, E1 = 11, Y1 = 11, G1 = 9, F1 = 17, S1 = 22, S2 = 22, S3 = 22, N1 = 8, H1 = 8, G2 = 7, C1 = 0, Y2 = 0, M1 = 0 } -- measured in the alley
local lamps, lampsOf, day = {}, false, false
local function vec(t)
	return typeof(t) == "Vector3" and t or type(t) == "table" and V3(t[1] or t.X or 0, t[2] or t.Y or 0, t[3] or t.Z or 0) or nil
end
local function readLamps(map)
	lampsOf, lamps, day = map, {}, false
	table.clear(blind)
	table.clear(quiet)
	if not map then
		return
	end
	local areas = map:FindFirstChild("Areas")
	for _, p in ipairs(areas and areas:GetDescendants() or {}) do
		if p:IsA("BasePart") then
			if p:GetAttribute("Blind") then
				table.insert(blind, p)
			end
			if p:GetAttribute("Quiet") then
				table.insert(quiet, p)
			end
		end
	end
	local looks = RS:FindFirstChild("Look")
	local alley = map.Name == "Map_M1"
	local m = looks and looks:FindFirstChild(map.Name) or alley and RS:FindFirstChild("AlleyData")
	local ok, data = pcall(function()
		return m and require(m)
	end)
	data = ok and type(data) == "table" and data or nil
	if data and type(data.lamps) == "table" then
		local sky = type(data.look) == "table" and data.look or data
		local hour = data.clock or type(data.sky) == "table" and data.sky.clock
		if type(data.day) == "boolean" then -- as LookKit: nothing said = day when the sky is bright
			day = data.day
		else
			day = type(sky.Brightness) == "number" and sky.Brightness >= 1.5 or type(hour) == "number" and hour > 6.4 and hour < 18
		end
		for _, l in ipairs(data.lamps) do
			local at, aim = vec(l.pos), vec(l.aim)
			if at then
				local range, wide = l.range or 20, l.angle and l.angle > 0 and l.angle < 179 and rad(l.angle / 2) or nil
				local flag, unless = l.flag or alley and l.kind == "head" and "car" or nil, nil
				if flag and string.sub(flag, 1, 1) == "!" then
					flag, unless = nil, string.sub(flag, 2)
				end
				local lamp = { id = l.id or "", fix = l.fix, at = at, range = range, zone = l.zone, small = l.zone and string.lower(l.zone), flag = flag, unless = unless }
				local dir = aim and aim.Magnitude > 0.01 and aim.Unit
				if dir and abs(dir.Y) < 0.45 then -- a headlight, a floodlight on a wall: a beam
					lamp.dir, lamp.cos, lamp.far = dir, cos(min(wide or 0.44, 0.6)), l.lit or (alley and M1[l.id]) or range * 0.66
				else -- a round pool on the floor, where the middle of its cone comes down
					dir = dir and dir.Y < 0 and dir or V3(0, -1, 0)
					local g = workspace:Raycast(at + dir * 0.8, dir * max(range, 12) * 1.4, floor)
					local way = g and (g.Position - at).Magnitude or min(range, 14)
					lamp.mid = at + dir * way
					lamp.lit = l.lit or alley and M1[l.id] or min(range * 0.45, wide and way * math.tan(min(wide, 1.35)) or 1e3)
					lamp.far = lamp.lit
				end
				if lamp.far > 0 then
					table.insert(lamps, lamp)
				end
			end
		end
		for _, s in ipairs(data.steam or {}) do -- { name, x, y, z, direction, rate, size0, size1, life, colour, strength, hides men }
			if s[12] == true and type(s[5]) == "table" then
				local way = V3(s[5][1], s[5][2] * 0.3, s[5][3])
				local size = V3(s[8] or 6, 5.5, s[8] or 6)
				table.insert(blind, { CFrame = CFrame.new(V3(s[2], s[3], s[4]) + way * size.X * 0.45), Size = size })
			end
		end
	else -- a map without a list: the lamps that hang in it
		for _, d in ipairs(map:GetDescendants()) do
			if d:IsA("Light") and d.Enabled and d.Brightness > 0.2 then
				local host = d.Parent
				local at = host and (host:IsA("Attachment") and host.WorldPosition or host:IsA("BasePart") and host.Position)
				if at then
					table.insert(lamps, { id = d:GetAttribute("Id") or d.Name, at = at, mid = at, range = d.Range, lit = d.Range * 0.45, far = d.Range * 0.45, light = d })
				end
			end
		end
		day = #lamps == 0 -- no light is known at all: then nobody is hidden by a mistake
	end
end
local function burns(l, map) -- also for Stealth
	if l.light then
		return l.light.Parent ~= nil and l.light.Enabled
	end
	return not map:GetAttribute("F_broke_" .. l.id) and not (l.zone and (map:GetAttribute("F_dark_" .. l.zone) or map:GetAttribute("F_dark_" .. l.small))) and not (l.flag and not map:GetAttribute("F_" .. l.flag)) and not (l.unless and map:GetAttribute("F_" .. l.unless))
end
Senses.burns = burns
local function shine(l, pos) -- 0..1 of this lamp there, without the ray
	local d = pos - l.at
	if l.dir then
		local n = d.Magnitude
		return n < l.far and n > 0.01 and d:Dot(l.dir) / n > l.cos and clamp((l.far - n) / (l.far * 0.25), 0, 1) or 0
	end
	local n = flat(pos - l.mid).Magnitude
	if n >= l.lit or d.Y > 2 or pos.Y < l.mid.Y - 4 then
		return 0
	end
	return clamp((l.lit - n) / (l.lit * 0.22), 0, 1)
end
function Senses.lamps() -- { { id, at, zone, on } }: Stealth watches them
	local map = Senses.map()
	if map ~= lampsOf then
		readLamps(map)
	end
	return lamps, map
end
local lights = {} -- men with a flashlight that is on
Senses.LIGHT = { far = 45, half = 23 } -- the cone of a flashlight: studs, degrees to each side
local INBEAM = cos(rad(Senses.LIGHT.half))
function Senses.lit(pos)
	local map = Senses.map()
	if map ~= lampsOf then
		readLamps(map)
	end
	local best = day and 1 or 0
	if map and best < 1 and not map:GetAttribute("F_dark_all") then
		for _, l in ipairs(lamps) do
			local k = shine(l, pos)
			if k > best and burns(l, map) then
				local d = l.at - pos
				local n = d.Magnitude
				if n < 2 or ray(pos, d * ((n - 1.6) / n)) == nil then -- not the housing of the lamp itself
					best = k
					if best >= 1 then
						return 1
					end
				end
			end
		end
	elseif not map then
		return 1 -- the empty test ground
	end
	if best < 1 then
		for me in pairs(lights) do
			local from, dir, far = Senses.beam(me)
			local d = pos - from
			local n = d.Magnitude
			if n < far and n > 0.5 and d:Dot(dir) / n > INBEAM and Senses.clear(from, pos) then
				return 1, best < 0.35
			end
		end
	end
	return best
end
function Senses.light(me, on)
	on = on == true
	if (lights[me] == true) ~= on then
		lights[me] = on or nil
		me.model:SetAttribute("Light", on or nil)
	end
end
local DOWN = rad(-21) -- gun half up, muzzle at the ground some steps ahead of him (SoldierLife, hold HALF)
function Senses.beam(me) -- his lamp sits on the gun, so it shines where SoldierLife holds the gun: up at the target, else half down. Standing he takes it with his eyes, on a calm walk only a little
	local root = me.hrp.CFrame
	local look = root.LookVector
	local from = root.Position + look * 1.4 + V3(0, 0.6, 0)
	local d = me.aimAt and me.aimAt - from
	if d and me.model:GetAttribute("Aim") and d.Magnitude > 1 then
		local side = flat(d)
		if side.Magnitude > 0.05 and side.Unit:Dot(look) > 0 then
			return from, d.Unit, Senses.LIGHT.far
		end
	end
	local yaw, pitch = 0, DOWN
	if d and flat(d).Magnitude > 0.5 then
		yaw = clamp(Senses.yawTo(me, me.aimAt), -1.57, 1.57) * (me.moving and me.state == "calm" and 0.2 or 1)
		pitch += 0.4 * clamp(math.atan2(d.Y, flat(d).Magnitude), -0.7, 0.7)
	end
	return from, (CFrame.lookAt(ZERO, look) * CFrame.fromOrientation(pitch, yaw, 0)).LookVector, Senses.LIGHT.far
end
function Senses.dazzle(pos, look, reach, half, seconds)
	local edge, t, list = cos(rad(half or 28)), now(), {}
	look = flat(look).Unit
	for _, me in pairs(men) do
		local d = me.hrp.Position - pos
		local n = flat(d).Magnitude
		if me.alive and n < (reach or 70) and n > 0.5 and flat(d).Unit:Dot(look) > edge and me.hrp.CFrame.LookVector:Dot(-d.Unit) > -0.2 and Senses.clear(Senses.eye(me), pos) then
			me.dazzled = t + (seconds or 3)
			me.model:SetAttribute("Dazzled", me.dazzled)
			table.insert(list, me)
		end
	end
	return list
end

-- ===== seeing =====
local CALM = { calm = true, suspicious = true, curious = true, phone = true }
function Senses.notice(from, look, C, o)
	local y = Senses.you()
	if not y or y.unseen and not o.hunts then
		return nil
	end
	local d = y.head - from
	local dist = d.Magnitude
	local sight = C.sight
	local lit = y.flash and 1 or y.lit
	if C.needs and lit < C.needs then -- a camera shows nothing but black there
		return nil
	end
	if lit < 1 then -- the dark hides him: from farther away nobody makes him out at all
		local dark = o.hunts and 0.72 or y.crouch and (y.speed < 1 and 0.22 or 0.36) or 0.6
		sight *= dark + (1 - dark) * lit
	end
	local close = dist < (C.near or 0) and not y.behind
	if dist > sight and not close then
		return nil
	end
	local way = flat(d)
	way = way.Magnitude > 0.1 and way.Unit or look
	local dot = way:Dot(look)
	if o.look2 then
		dot = max(dot, way:Dot(o.look2))
	end
	if not close and dot < o.cos then
		return nil
	end
	if o.tall and abs(d.Y) > o.tall * max(flat(d).Magnitude, 1) then -- a camera has an upper and a lower edge
		return nil
	end
	if not (Senses.clear(from, y.head) or Senses.clear(from, y.chest)) then
		return nil
	end
	local middle = clamp((dot - o.cos) / (1 - o.cos), 0, 1)
	local rate = (C.k or 1) * clamp(3.6 - dist / 28, 0.5, 3.4) * (0.45 + 0.55 * middle) * (y.crouch and 0.55 or 1) * (y.speed < 1 and 0.75 or y.speed > 15 and 1.4 or 1) * (0.4 + 0.6 * lit)
	rate *= (1 - 0.2 * min(workspace:GetAttribute("Falls") or 0, 3)) * (o.eager or 1) -- he fell here before: they notice him slower, nobody tells him
	if y.takes then
		rate = lit > 0.4 and 12 or max(rate * 2, 1.5) -- he sees how a friend is grabbed: no doubt any more. In the dark it is only something that moves
	end
	if y.beam and not o.hunts and not y.flash and not y.takes and dist > 7 then
		rate = min(rate, 0.62) -- a lamp slides over you: he has to look twice. That is your second and a half
	end
	return close and max(rate, 8) or rate, dist
end
function Senses.eye(me)
	return me.hrp.Position + V3(0, me.crouch and (me.up and 0.55 or 0.2) or me.up and 1.3 or 1.5, 0) -- SoldierLife: on the knee hidden he looks out at 3.2, aiming at 3.55; standing with the gun up his head is a little lower
end
local eyeOf = Senses.eye

function Senses.perceive(me, dt)
	local C, y, t = me.C, Senses.you(), now()
	local search = me.state == "search"
	local hunts = not CALM[me.state] and not search
	me.hearing = false
	local rate
	if y then
		local look = flat(me.hrp.CFrame.LookVector)
		look = look.Magnitude > 0.1 and look.Unit or Vector3.zAxis
		local eye = eyeOf(me)
		local ad = me.aimAt and flat(me.aimAt - eye)
		me.view = me.view or { cos = 0 }
		local o = me.view
		o.cos = hunts and me.cosWide or search and me.cosLook or me.cosCalm
		o.look2 = ad and ad.Magnitude > 0.5 and ad.Unit or nil
		o.hunts, o.eager = hunts, me.eager * (search and 2 or me.state == "curious" and 1.3 or 1)
		if not (me.phone and me.phone > t or me.dazzled and me.dazzled > t) then -- he looks at his phone, or into headlights
			rate = Senses.notice(eye, look, C, o)
		end
		if not rate then
			Senses.listen(me, y, eye, t)
		else
			Senses.shots(me, y, eye, t)
		end
	end
	if rate then
		me.target, me.visible = y.plr, true
		me.lastKnown, me.lastSeen, me.lastVel = y.at, t, y.vel
		me.seenTime = (me.seenTime or 0) + dt
		me.aware = min(1.2, me.aware + dt * (hunts and 10 or rate))
	else
		me.visible = false
		me.seenTime = max(0, (me.seenTime or 0) - dt * 0.6)
		if not hunts then
			if me.hearing then
				me.aware = min(1.2, max(me.aware, 0.4) + dt * 0.9) -- steps behind him: he turns around, about 0.7 s later he is sure
				me.lastKnown = me.heard
			else
				me.aware = max(0, me.aware - dt * 0.12)
			end
		end
	end
end
local muted = -9
function Senses.mute(seconds) -- a bell, a train: nobody hears a step or a shot for so long
	muted = now() + seconds
end
function Senses.shots(me, y, eye, t) -- a shot of the player since the last look?
	if y.shotAt == me.heardShot then
		return
	end
	local fresh = me.heardShot ~= nil -- nil: he was just born, that one is old
	me.heardShot = y.shotAt
	local from, along = y.plr:GetAttribute("ShotPos"), y.plr:GetAttribute("ShotDir")
	if not fresh or typeof(from) ~= "Vector3" then
		return
	end
	local C = me.C
	if Hub.deaf() and (from - eye).Magnitude > 45 or t < muted then -- under the thunder, or under a bell
		return
	end
	local range = y.plr:GetAttribute("ShotQuiet") and (C.hearQuiet or 16) or C.hearLoud or 160
	if typeof(along) == "Vector3" then -- did it go past his head?
		local to = eye - (from + V3(0, 1.5, 0))
		local far = to:Dot(along)
		if far > 0 and (to - along * far).Magnitude < 3.5 then
			me.nearMissAt = t
			range = max(range, 200)
		end
	end
	if (from - eye).Magnitude < range then
		me.heard, me.heardAt, me.heardKind = from, t, "shot"
	end
end
function Senses.listen(me, y, eye, t)
	Senses.shots(me, y, eye, t)
	if y.behind or y.unseen or Hub.deaf() or t < muted then
		return
	end
	local C = me.C
	local ear = y.speed > 15 and (C.hearRun or 38) or y.speed > 7 and not y.crouch and (C.hearWalk or 18) or y.speed > 2 and y.crouch and y.noise >= 1.5 and 7 or 0
	ear *= y.noise * (C.ear or 1)
	if ear <= 0 then
		return
	end
	local dist = (y.at - eye).Magnitude
	if dist > ear or dist > ear * 0.55 and not Senses.clear(eye, y.head) then -- a wall in between swallows half of it
		return
	end
	me.heard, me.heardAt, me.heardKind, me.hearing = y.at, t, "steps", true
end
function Senses.hears(me, pos, reach)
	local eye = eyeOf(me)
	local dist = (pos - eye).Magnitude
	reach *= me.C.ear or 1
	return dist < reach and (dist < reach * 0.55 or Senses.clear(eye, pos + V3(0, 0.6, 0)))
end

-- ===== somebody lies there =====
local lying = {} -- { model, at, t, found = { [me] = true } }
Hub.Died:Connect(function(m, how)
	local root = m:FindFirstChild("HumanoidRootPart")
	if root and how ~= "ran" then
		table.insert(lying, { model = m, at = m:GetAttribute("Lies") or root.Position - V3(0, 2.4, 0), t = now(), found = {} })
	end
end)
table.insert(Hub.clearing, function(stay) -- after a fall of the player: only the bodies that lay there at the checkpoint
	for i = #lying, 1, -1 do
		if not stay[lying[i].model] then
			table.remove(lying, i)
		end
	end
end)
Senses.lying = lying
function Senses.body(me)
	local eye, t = nil, now()
	for i = #lying, 1, -1 do
		local b = lying[i]
		if not b.model.Parent then
			table.remove(lying, i)
		elseif not b.found[me] and t - b.t > 0.8 then
			eye = eye or eyeOf(me)
			local d = b.at - eye
			local dist = d.Magnitude
			if dist < 45 and flat(d).Magnitude > 0.1 and flat(d).Unit:Dot(me.hrp.CFrame.LookVector) > 0.35 and Senses.clear(eye, b.at + V3(0, 0.7, 0)) and (dist < 12 or Senses.lit(b.at + V3(0, 0.6, 0)) > 0.3) then
				b.found[me] = true
				return b.model, b.at
			end
		end
	end
	return nil
end

-- ===== turning (the chest never turns against the legs: the whole man turns, head, arms and gun do the last bit on the client) =====
Senses.BLADE = rad(14) -- with a rifle he stands a little sideways, left foot in front, so both arms reach the gun
function Senses.yawTo(me, point)
	local d = flat(point - me.hrp.Position)
	if d.Magnitude < 0.5 then
		return 0
	end
	local look = me.hrp.CFrame.LookVector
	local a = math.atan2(-d.X, -d.Z) - math.atan2(-look.X, -look.Z)
	return (a + math.pi) % (2 * math.pi) - math.pi
end
local function turnRate(me) -- a calm man who stands turns without hurry
	local w = me.state == "calm" and not me.moving and 2.3 or 7
	if me.turnRate ~= w then
		me.turnRate = w
		me.align.MaxAngularVelocity = w
	end
end
local function turnTo(me, look, blade)
	turnRate(me)
	me.align.CFrame = CFrame.lookAt(ZERO, look) * CFrame.Angles(0, -blade, 0)
	if not me.align.Enabled then
		me.align.Enabled = true
		me.hum.AutoRotate = false
	end
end
function Senses.face(me, point)
	local d = flat(point - me.hrp.Position)
	if d.Magnitude > 0.5 then
		turnTo(me, d.Unit, me.blade or 0)
	end
end
function Senses.free(me)
	me.turning = false
	if me.align.Enabled or not me.hum.AutoRotate then
		me.align.Enabled = false
		me.hum.AutoRotate = true
	end
end
function Senses.follow(me, point, slack)
	local off = abs(Senses.yawTo(me, point) - (me.blade or 0))
	if me.moving or off > slack then
		me.turning = true
	elseif off < rad(4) then
		me.turning = false
	end
	if me.turning then
		Senses.face(me, point)
	end
end
function Senses.ahead(me) -- his eyes go where he goes
	if me.aimAt or me.aimSent then
		me.aimAt, me.aimSent = nil, nil
		me.model:SetAttribute("AimAt", nil)
	end
end
function Senses.aim(me, point)
	me.aimAt = point
	local was = me.aimSent
	if not was or (point - was).Magnitude > 0.15 then -- every new value goes over the network
		me.aimSent = point
		me.model:SetAttribute("AimAt", point)
	end
end

-- ===== walking =====
function Senses.stop(me)
	me.moveToken += 1
	me.way, me.moving, me.running = nil, false, false
	if me.hum.Health > 0 and not me.hrp.Anchored then
		me.hum:MoveTo(me.hrp.Position)
	end
end
local function spread(me, goal) -- keep goals apart, so that two men never stand inside each other
	for _ = 1, 3 do
		local moved = false
		for _, o in pairs(men) do
			if o ~= me and o.alive then
				local op = o.moving and o.moveGoal or o.hrp.Position
				local d = flat(goal - op)
				if d.Magnitude < 4 and abs(goal.Y - op.Y) < 5 then
					local away = d.Magnitude > 0.2 and d.Unit or flat(me.hrp.Position - op)
					away = away.Magnitude > 0.01 and away.Unit or Vector3.xAxis
					goal = op + away * 4.5 + V3(0, goal.Y - op.Y, 0)
					moved = true
				end
			end
		end
		if not moved then
			break
		end
	end
	return goal
end
local WIDE = V3(1.7, 2.4, 0.2)
local function straight(from, to) -- nothing between here and there, and a floor all the way: no path needed
	local d = to - from
	local n = flat(d).Magnitude
	if n > 14 or abs(d.Y) > 0.8 then
		return false
	end
	if n < 0.6 then
		return true
	end
	local face = CFrame.lookAt(from - V3(0, 0.6, 0), to - V3(0, 0.6, 0))
	if workspace:Blockcast(face, WIDE, d, floor) then
		return false
	end
	for i = 1, math.floor(n / 3) do
		local r = workspace:Raycast(from + d * (i * 3 / n), V3(0, -4.2, 0), floor)
		if not r or r.Distance < 2.2 then
			return false
		end
	end
	return true
end
local function finish(me, w, reached)
	me.way, me.moving, me.running = nil, false, false
	if w.look then
		turnTo(me, w.look, 0)
	end
	if w.onDone then
		task.spawn(w.onDone, reached)
	end
end
function Senses.go(me, goal, speed, onDone, exact, tries) -- (tries: only for step)
	local look
	if typeof(goal) == "CFrame" then
		look = flat(goal.LookVector)
		look = look.Magnitude > 0.1 and look.Unit or nil
		goal = goal.Position + V3(0, 3, 0)
	end
	if not exact then
		goal = spread(me, goal)
	end
	me.moveToken += 1
	local token = me.moveToken
	if not me.moving then -- from standing: he has to get going first (gather)
		me.hum.WalkSpeed = min(speed, 2)
	end
	me.moving, me.running, me.moveGoal = true, speed > 9, goal
	local here = me.hrp.Position
	local w = { onDone = onDone, exact = exact, look = look, speed = speed, i = 1, tries = tries or 0, best = 1e9, bestAt = now(), sent = -9 }
	if straight(here, goal) then
		w.points = { goal }
		me.way = w
		return
	end
	me.way = nil
	task.spawn(function()
		local path, ok
		for _, p in ipairs(me.paths) do -- first with elbow room, then through narrow doors and over catwalks
			path = p
			ok = pcall(function()
				path:ComputeAsync(me.hrp.Position, goal)
			end)
			if me.moveToken ~= token or not me.alive then
				return
			elseif ok and path.Status == Enum.PathStatus.Success then
				break
			end
		end
		local points = {}
		if ok and path.Status == Enum.PathStatus.Success then
			for i, p in ipairs(path:GetWaypoints()) do
				if i > 1 then
					table.insert(points, p.Position + V3(0, 3, 0))
				end
			end
		else
			w.lost = true -- no way there: he goes as far as he can
		end
		if #points == 0 then
			points[1] = goal
		end
		w.points, w.bestAt = points, now()
		me.way = w
	end)
end
local FREE = { V3(1, 0, 0), V3(-1, 0, 0), V3(0, 0, 1), V3(0, 0, -1), V3(0.7, 0, 0.7), V3(-0.7, 0, 0.7), V3(0.7, 0, -0.7), V3(-0.7, 0, -0.7) }
local function loose(me, p) -- pressed against something: the direction in which he comes free
	local away = ZERO
	for _, d in ipairs(FREE) do
		local r = workspace:Raycast(p - V3(0, 0.8, 0), d * 2.4, floor)
		if r then
			away -= d * (2.6 - r.Distance)
		end
	end
	return away.Magnitude > 0.05 and away.Unit or me.hrp.CFrame.RightVector * (math.random() < 0.5 and 1 or -1)
end
local function gather(me, w, left, dt) -- nobody runs from one picture to the next: half a second until he is that fast, and before he stops he brakes (31 Dec 2026)
	local want = left and min(w.speed, math.sqrt(44 * math.max(left - 0.6, 0)) + 2.5) or w.speed
	local is = me.hum.WalkSpeed
	local new = want > is and min(want, is + (9 + 1.4 * w.speed) * dt) or math.max(want, is - 34 * dt)
	if math.abs(new - is) > 0.02 then
		me.hum.WalkSpeed = new
	end
end
local function step(me, t, dt) -- one walking man, every frame
	local w, p = me.way, me.hrp.Position
	if w.outUntil then
		if t > w.outUntil then -- free again: a new way from here
			local goal = w.look and CFrame.lookAt(me.moveGoal - V3(0, 3, 0), me.moveGoal - V3(0, 3, 0) + w.look) or me.moveGoal
			Senses.go(me, goal, w.speed, w.onDone, w.exact, w.tries)
		end
		return
	end
	local points, i = w.points, w.i
	local d = flat(points[i] - p)
	local n = d.Magnitude
	while i < #points do -- cuts the corner a little, like people do. A sharp one less, or his shoulder hangs at the wall
		local on = flat(points[i + 1] - points[i])
		if n > (n > 0.05 and on.Magnitude > 0.05 and d:Dot(on) > 0.85 * n * on.Magnitude and 1.7 or 1.0) then
			break
		end
		i += 1
		w.i, w.best, w.bestAt = i, 1e9, t
		d = flat(points[i] - p)
		n = d.Magnitude
	end
	gather(me, w, i == #points and n or nil, dt)
	if i == #points then
		if w.exact and n < 1.1 then -- the last bit he is put exactly on his mark, slowly, he still makes his step
			if n > 0.1 then
				me.hrp.CFrame += d * min(1, 3 * dt / n)
				return
			end
			me.hum:MoveTo(me.hrp.Position)
			finish(me, w, true)
			return
		elseif n < 0.9 then
			finish(me, w, not w.lost)
			return
		end
	end
	if n < w.best - 0.25 then
		w.best, w.bestAt = n, t
	elseif t - w.bestAt > 0.9 then -- he does not get on
		w.tries += 1
		if w.tries > 2 then
			finish(me, w, false)
			return
		end
		w.outUntil = t + 0.4
		me.hum:MoveTo(p + loose(me, p) * 3)
		return
	end
	if t - w.sent > 0.2 or w.sentI ~= i then -- MoveTo forgets its goal after 8 seconds
		w.sent, w.sentI = t, i
		local to = points[i]
		if i < #points and n < 3 then -- already looks at the next corner: a bend, no zigzag
			local cut = to:Lerp(points[i + 1], 0.35)
			to = straight(p, V3(cut.X, p.Y, cut.Z)) and cut or to
		end
		me.hum:MoveTo(V3(to.X, p.Y, to.Z))
	end
end
RunService.Heartbeat:Connect(function(dt)
	if Hub.paused then
		return
	end
	debug.profilebegin("Men walk")
	local t = now()
	for _, me in pairs(men) do
		if me.way and me.alive and not me.held then
			step(me, t, dt)
		end
	end
	debug.profileend()
end)

-- ===== marks =====
function Senses.mark(name)
	if typeof(name) == "Instance" then
		return name:IsA("BasePart") and name.CFrame * CFrame.new(0, -name.Size.Y / 2, 0) or nil
	elseif typeof(name) == "CFrame" then
		return name
	elseif typeof(name) == "Vector3" then
		return CFrame.new(name)
	end
	return type(name) == "string" and Places.mark(name) or nil
end

-- ===== a man =====
function Senses.new(model, part, C)
	local hrp = model:FindFirstChild("HumanoidRootPart")
	local align = hrp:FindFirstChild("Turn")
	if not align then
		local att = Instance.new("Attachment")
		att.Name, att.Parent = "TurnAt", hrp
		align = Instance.new("AlignOrientation")
		align.Name, align.Mode, align.Attachment0 = "Turn", Enum.OrientationAlignmentMode.OneAttachment, att
		align.MaxTorque, align.Responsiveness, align.MaxAngularVelocity, align.Enabled = 1e6, 14, 7, false -- he steps around, he does not snap
		align.Parent = hrp
	end
	local look = flat(hrp.CFrame.LookVector)
	look = look.Magnitude > 0.1 and look.Unit or V3(0, 0, -1)
	local me = {
		model = model, hum = model:FindFirstChildOfClass("Humanoid"), hrp = hrp, head = model:FindFirstChild("Head"), align = align, part = part, C = C,
		alive = true, held = false, state = "calm", stateAt = now(), aware = 0, visible = false, seenTime = 0, lastSeen = -100, heardAt = -100, hearing = false, eager = 1,
		moveToken = 0, moving = false, running = false, crouch = false, up = false, blade = 0, turnRate = 7,
		home = hrp.Position, homeLook = CFrame.lookAt(hrp.Position, hrp.Position + look),
		cosCalm = cos(rad(C.fov or 62)), cosWide = cos(rad(C.fovWide or 100)), cosLook = cos(rad(min((C.fov or 62) + 16, C.fovWide or 100))),
		paths = {},
	}
	for i, r in ipairs({ 1.6, 1.0 }) do
		me.paths[i] = PathfindingService:CreatePath({ AgentRadius = r, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 4 })
	end
	men[model] = me
	return me
end
function Senses.forget(me)
	me.alive = false
	me.moveToken += 1
	me.way, me.moving = nil, false
	lights[me] = nil
	if men[me.model] == me then
		men[me.model] = nil
	end
end
table.insert(Hub.clearing, function() -- a new try: nobody keeps what he had seen
	last.shotAt, last.flashAt = nil, nil
end)

return Senses
