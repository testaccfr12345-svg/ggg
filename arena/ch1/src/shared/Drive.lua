-- THE HIT: vehicles on rails (ReplicatedStorage.Drive). The way and the speed are a pure function of the clock, so server and client know at every moment where a car is, and a pause stops it.
-- A car = a Model of the map (its name, or the model), pivot in the middle on the ground, it looks along -Z. Everything in it is anchored. Parts by name:
--   WheelFL FR RL RR turn and steer · DoorFL FR RL RR (WinFL .. goes along) with their PivotOffset at the hinge, a sliding door has the attribute Slide (Vector3) · HeadL HeadR lamps · TailL TailR brake lights
--   Seat... = parts or attachments where somebody sits: the surface of the seat, looking to the front
-- A path = data.drives[name] or the folder Paths.<name> or marks name1, name2 .. (Places.path): speed (studs/s), stop = true (stands at the end), start = true (begins from standing), loop = true, grip, brake, gas
-- Client:
--   Drive.go(car, path, o) -> stop(), seconds     o = { at = start on the clock, done = fn, point = fn(n) at every point of the way, lamps = true, sound = false or a name of Mix, from = studs, behind = { car = name, gap = studs } }
--                                                the noise ends when it stands and is loudest when it is nearest to him, also on a long way (car_arrive car_pass car_start van_leave). A car with a sliding door sounds like a van
--   Drive.put(car, path, o)      stands at the end of its way at once (after a fall, CONTINUE)      Drive.hide(car)   out of the world
--   Drive.door(car, "FL", degrees, seconds)       + = opens to the outside. A sliding door: 0 shut .. 1 open
--   Drive.ride(car, seat, o) -> stop()            the player's eye rides along and begins with a look along the seat. seat = name of a part of the car or of a mark
--                                                 o = { stand = true, limit = degrees he may look away from the front, free = true: he keeps the view he has }
--   Drive.driving(car) -> boolean · Drive.lamps(car, on)
--   Drive.home(car) = where the map had put it · Drive.reset() = all of them (a new try)
-- Both sides: Drive.time(path, o) -> seconds of the whole way · Drive.where(path, t, o) -> CFrame, speed (o.axles = Drive.axles(model)) · Drive.seat(model, name) -> CFrame inside of the car
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Clock = require(RS:WaitForChild("Clock"))
local Places = require(RS:WaitForChild("Places"))
local Drive = {}

local STEP = 0.75 -- studs between two known places of a way
local GRIP, GAS, BRAKE = 20, 14, 20 -- studs/s2: how hard he takes a bend, starts, stops
local AXLES = 9.4 -- studs between the axles if the car has no wheels

-- ===== the way: places every STEP studs, and the moment at which he is there =====
local ways = setmetatable({}, { __mode = "k" }) -- list of points -> way
local byName = {} -- path name -> { points, info, map }
local function bend(p0, p1, p2, p3, u) -- a soft line through all points, without loops at sharp corners (centripetal)
	local function t(a, b, last)
		return last + math.max(1e-3, (b - a).Magnitude ^ 0.5)
	end
	local t0 = 0
	local t1 = t(p0, p1, t0)
	local t2 = t(p1, p2, t1)
	local t3 = t(p2, p3, t2)
	local x = t1 + (t2 - t1) * u
	local a1, a2, a3 = p0:Lerp(p1, (x - t0) / (t1 - t0)), p1:Lerp(p2, (x - t1) / (t2 - t1)), p2:Lerp(p3, (x - t2) / (t3 - t2))
	return a1:Lerp(a2, (x - t0) / (t2 - t0)):Lerp(a2:Lerp(a3, (x - t1) / (t3 - t1)), (x - t1) / (t2 - t1))
end
local function make(points, info)
	local n = #points
	local loop = info.loop == true
	local raw, knots = {}, {} -- knots: how far along each point lies
	local last = loop and n or n - 1
	for i = 1, last do
		local p1, p2 = points[i], points[i % n + 1]
		local p0 = points[i - 1] or loop and points[n] or p1 * 2 - p2
		local p3 = points[(i + 1) % n + 1]
		if i + 2 > n and not loop then
			p3 = p2 * 2 - p1
		end
		local cuts = math.max(2, math.ceil((p2 - p1).Magnitude / 0.5))
		for k = 0, cuts - 1 do
			table.insert(raw, { bend(p0, p1, p2, p3, k / cuts), k == 0 and i or nil })
		end
	end
	table.insert(raw, { loop and points[1] or points[n], loop and n + 1 or n })
	local at, sum = { raw[1][1] }, 0
	knots[1] = 0
	for i = 2, #raw do -- the same step everywhere
		local a, b = raw[i - 1][1], raw[i][1]
		local d = (b - a).Magnitude
		while sum + d >= #at * STEP do
			table.insert(at, a:Lerp(b, (#at * STEP - sum) / d))
		end
		sum += d
		if raw[i][2] then
			knots[raw[i][2]] = sum
		end
	end
	local over = sum - (#at - 1) * STEP
	if over > 1e-3 then
		table.insert(at, raw[#raw][1])
	end
	local W = { at = at, len = sum, knots = knots, loop = loop, stop = info.stop == true, info = info }
	-- how fast everywhere: slower in bends, starts and stops like a heavy car
	local m, top = #at, info.speed or 30
	local v, s, when = table.create(m, top), table.create(m, 0), table.create(m, 0)
	for i = 1, m do
		s[i] = i == m and sum or (i - 1) * STEP
	end
	for i = 5, m - 4 do -- over 6 studs, a single corner is no bend
		local a, b = at[i] - at[i - 4], at[i + 4] - at[i]
		local turn = math.acos(math.clamp(a.Unit:Dot(b.Unit), -1, 1)) / (4 * STEP)
		if turn > 1e-3 then
			v[i] = math.min(top, math.sqrt((info.grip or GRIP) / turn))
		end
	end
	if info.start then
		v[1] = 0
	end
	if W.stop then
		v[m] = 0
	end
	for i = 2, m do
		v[i] = math.min(v[i], math.sqrt(v[i - 1] ^ 2 + 2 * (info.gas or GAS) * (s[i] - s[i - 1])))
	end
	for i = m - 1, 1, -1 do
		v[i] = math.min(v[i], math.sqrt(v[i + 1] ^ 2 + 2 * (info.brake or BRAKE) * (s[i + 1] - s[i])))
	end
	for i = 2, m do
		when[i] = when[i - 1] + 2 * (s[i] - s[i - 1]) / math.max(0.4, v[i] + v[i - 1])
	end
	W.v, W.s, W.when, W.time = v, s, when, when[m]
	return W
end
local function way(path, o)
	if type(path) == "table" and path.when then
		return path
	end
	local points, info
	if type(path) == "string" then
		local key, map = path .. "|" .. tostring(o and o.speed), Places.map()
		local known = byName[key]
		if known and known.map == map and known.data == Places.data() then
			return known.way
		end
		points, info = Places.path(path)
		assert(#points > 1, "Drive: no way called " .. path)
		local W = make(points, o and o.speed and setmetatable({ speed = o.speed }, { __index = info }) or info)
		byName[key] = { way = W, map = map, data = Places.data() }
		return W
	end
	if not ways[path] then -- a list of places or names of marks
		points = {}
		for _, p in ipairs(path) do
			table.insert(points, typeof(p) == "Vector3" and p or typeof(p) == "CFrame" and p.Position or assert(Places.mark(p), "Drive: no mark " .. tostring(p)).Position)
		end
		ways[path] = make(points, o or {})
	end
	return ways[path]
end
Drive.way = way
function Drive.time(path, o)
	return way(path, o).time
end
local function moment(W, t) -- how far he is, how fast, how he speeds up
	if t <= 0 then
		return 0, W.v[1], 0
	elseif t >= W.time then
		return W.len, W.v[#W.v], 0
	end
	local a, b = 1, #W.when
	while b - a > 1 do
		local c = (a + b) // 2
		if W.when[c] <= t then
			a = c
		else
			b = c
		end
	end
	local T = W.when[b] - W.when[a]
	local u = t - W.when[a]
	local acc = (W.v[b] - W.v[a]) / T
	return math.min(W.s[b], W.s[a] + W.v[a] * u + acc * u * u / 2), W.v[a] + acc * u, acc
end
local function point(W, s)
	if W.loop then
		s %= W.len
	end
	if s < 0 or s > W.len then -- before the start and after the end it goes on straight
		local a, b = s < 0 and W.at[2] or W.at[#W.at - 1], s < 0 and W.at[1] or W.at[#W.at]
		return b + (b - a).Unit * (s < 0 and -s or s - W.len)
	end
	local i = math.min(#W.at - 1, s // STEP + 1)
	local a, b = W.at[i], W.at[i + 1]
	local d = W.s[i + 1] - W.s[i]
	return a:Lerp(b, d > 0 and (s - W.s[i]) / d or 0)
end
local function pose(W, s, axles) -- both axles run on the line, so the body cuts every bend a little, as real cars do
	local back, front = point(W, s - axles / 2), point(W, s + axles / 2)
	return CFrame.lookAt((back + front) / 2, front + (front - back))
end
local function stretch(W, t, o) -- loop and start further along
	local s, v, a = moment(W, W.loop and t % W.time or t)
	if W.loop and t >= W.time then
		v = math.max(v, W.v[2] or v)
	end
	return s + (o and o.from or 0), v, a
end
function Drive.where(path, t, o)
	local W = way(path, o)
	local s, v = stretch(W, t, o)
	return pose(W, s, o and o.axles or AXLES), v
end
local function wheels(model) -- front and back axle in the car's own space
	local z0, z1
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and string.match(p.Name, "^Wheel[FR]") then
			local z = model:GetPivot():PointToObjectSpace(p.Position).Z
			z0, z1 = math.min(z0 or z, z), math.max(z1 or z, z)
		end
	end
	return z0, z1
end
function Drive.axles(model) -- studs between them
	local z0, z1 = wheels(model)
	return z0 and z1 - z0 > 2 and z1 - z0 or AXLES
end
function Drive.seat(model, name) -- the place of a seat in the car's own space
	local p = type(name) == "string" and model:FindFirstChild(name, true)
	local cf = p and (p:IsA("Attachment") and p.WorldCFrame or p:IsA("BasePart") and p.CFrame * CFrame.new(0, p.Size.Y / 2, 0) or p:GetPivot())
	return cf and model:GetPivot():ToObjectSpace(cf) or CFrame.new(0, 1.6, 0)
end
if not RunService:IsClient() then
	return Drive
end

-- ===== only the client draws =====
local Late = require(RS:WaitForChild("Late"))
Late.wait({ "Mix", "Graphics" }, 0)
local function noise(where, name, o)
	if Late.has("Mix", "at") then
		local fine, s = pcall(Late.get("Mix").at, where, name, o)
		return s or not fine
	end
	return true
end
local cars = {} -- model -> what we know about it
local running = {} -- those that move, turn a door or rock on their springs
local rides
local bound = false

local FRONT, SIDE = { F = true }, { L = -1, R = 1 }
local function know(car)
	local m = type(car) == "string" and Places.thing(car) or car
	if typeof(m) ~= "Instance" then
		return nil
	end
	local c = cars[m]
	if c then
		return c
	end
	local home = (m :: Model):GetPivot()
	c = { model = m, home = home, cf = home, parts = {}, cfs = {}, rel = {}, wheels = {}, doors = {}, part = {}, spin = 0, steer = 0, nose = 0, noseV = 0, lean = 0, leanV = 0 }
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local i = #c.parts + 1
			c.parts[i], c.rel[i], c.part[i] = p, home:ToObjectSpace(p.CFrame), "body"
			local wheel = string.match(p.Name, "^Wheel([FR][LR]?)")
			local door = p:GetAttribute("Door") or string.match(p.Name, "^Door([%w]+)$") or string.match(p.Name, "^Win([FR][LR])$")
			if wheel then
				c.part[i] = "wheel"
				c.wheels[i] = { front = FRONT[string.sub(wheel, 1, 1)] == true, r = math.max(0.4, math.max(p.Size.Y, p.Size.Z) / 2) }
			elseif door then
				c.part[i] = door
				local d = c.doors[door] or { at = 0, goal = 0, from = 0, t = 1, T = 1, way = string.find(door, "L$") and -1 or 1 }
				c.doors[door] = d
				if string.find(p.Name, "^Door") or not d.hinge then
					local rel = c.rel[i]
					local pin = p.PivotOffset.Position
					d.slide = p:GetAttribute("Slide")
					d.hinge = CFrame.new(pin.Magnitude > 0.01 and (rel * CFrame.new(pin)).Position or (rel * CFrame.new(0, 0, -p.Size.Z / 2)).Position) -- not told: its front edge
				end
			end
		end
	end
	c.axles = Drive.axles(m)
	c.solid = {}
	for _, d in pairs(c.doors) do
		c.van = c.van or d.slide ~= nil -- a van sounds like a van
	end
	cars[m] = c
	m.Destroying:Once(function()
		cars[m], running[c] = nil, nil
	end)
	return c
end

local function draw(c, dt)
	local v, a, turn = c.v or 0, c.a or 0, c.turn or 0
	-- the body on its springs: the nose dips when he brakes and rocks back twice, in a bend it leans to the outside
	local n = math.max(1, math.ceil(dt / 0.02))
	local h = dt / n
	for _ = 1, n do
		c.noseV += ((math.clamp(a * 0.0019, -0.042, 0.03) - c.nose) * 90 - c.noseV * 5.2) * h
		c.nose += c.noseV * h
		c.leanV += ((math.clamp(-v * v * turn * 0.0021, -0.05, 0.05) - c.lean) * 90 - c.leanV * 7) * h
		c.lean += c.leanV * h
	end
	local body = c.cf * CFrame.new(0, 1.1, 0) * CFrame.Angles(c.nose, 0, c.lean) * CFrame.new(0, -1.1, 0)
	local busy = c.way ~= nil or math.abs(c.nose) + math.abs(c.lean) > 2e-4 or math.abs(c.noseV) + math.abs(c.leanV) > 2e-3
	for _, d in pairs(c.doors) do
		if d.t < d.T then
			d.t = math.min(d.T, d.t + dt)
			local u = d.t / d.T
			d.at = d.from + (d.goal - d.from) * (1 - (1 - u) ^ 3 * (1 + 2 * u)) -- pushed, then it runs out against its stop
			busy = true
		end
		d.cf = d.slide and CFrame.new(d.slide * d.at) or d.hinge * CFrame.Angles(0, d.way * math.rad(d.at), 0) * d.hinge:Inverse()
	end
	local steer = math.atan(c.axles * turn)
	c.steer += (math.clamp(steer, -0.6, 0.6) - c.steer) * math.min(1, dt * 8)
	for i, kind in ipairs(c.part) do
		local rel = c.rel[i]
		if kind == "body" then
			c.cfs[i] = body * rel
		elseif kind == "wheel" then
			local w = c.wheels[i]
			c.cfs[i] = c.cf * CFrame.new(rel.Position) * CFrame.Angles(0, w.front and c.steer or 0, 0) * CFrame.Angles(-(c.spin / w.r) % (2 * math.pi), 0, 0) * rel.Rotation
		else
			c.cfs[i] = body * c.doors[kind].cf * rel
		end
	end
	workspace:BulkMoveTo(c.parts, c.cfs, Enum.BulkMoveMode.FireCFrameChanged)
	return busy
end
local function solid(c, on) -- while it drives nothing of it collides: a wall that is moved by hand throws the player through the world
	for i, p in ipairs(c.parts) do
		if on then
			if c.solid[i] then
				p.CanCollide = true
			end
		elseif p.CanCollide then
			c.solid[i] = true
			p.CanCollide = false
		end
	end
end

workspace:GetAttributeChangedSignal("MapReady"):Connect(function() -- another map: nobody keeps the old cars
	for m, c in pairs(cars) do
		if not m:IsDescendantOf(workspace) then
			cars[m], running[c] = nil, nil
		end
	end
	table.clear(byName)
end)

local lampsOf = {} -- model -> lights
function Drive.lamps(car, on)
	local c = know(car)
	if not c then
		return
	end
	local list = lampsOf[c.model]
	if on and not list then
		list = {}
		for _, name in ipairs({ "HeadL", "HeadR" }) do
			local p = c.model:FindFirstChild(name, true)
			if p and p:IsA("BasePart") then
				local a = Instance.new("Attachment")
				a.Name, a.CFrame = "DriveLamp", p.CFrame:ToObjectSpace(CFrame.lookAt(p.Position, p.Position + c.cf.LookVector * 20 - Vector3.new(0, 1.4, 0)))
				local l = Instance.new("SpotLight")
				l.Range, l.Angle, l.Color, l.Brightness, l.Enabled = 60, 52, Color3.fromRGB(255, 244, 224), 0, false
				l:SetAttribute("B0", 5)
				l.Parent, a.Parent = a, p
				table.insert(list, l)
			end
		end
		lampsOf[c.model] = list
	end
	for _, l in ipairs(list or {}) do
		local whole = not l.Parent.Parent:GetAttribute("Out") -- its glass is shot
		l.Enabled = on == true and whole
		l.Brightness = on and whole and l:GetAttribute("B0") or 0
	end
	if Late.has("Graphics", "guest") then -- the light budget counts them
		pcall(Late.get("Graphics").guest, "car " .. c.model.Name, on and list or nil, { shadow = true })
	end
	if not on and list then
		for _, l in ipairs(list) do
			l.Parent:Destroy()
		end
		lampsOf[c.model] = nil
	end
end
local function brake(c, on) -- the red ones behind burn brighter
	if c.braking ~= on then
		c.braking = on
		for _, name in ipairs({ "TailL", "TailR" }) do
			local p = c.model:FindFirstChild(name, true)
			if p and p:IsA("BasePart") then
				c.tail = c.tail or p.Color
				p.Color = on and Color3.fromRGB(255, 60, 44) or c.tail
			end
		end
	end
end

local function finish(c, whole)
	local o = c.o
	c.way, c.o, c.v, c.a, c.turn = nil, nil, 0, 0, 0
	solid(c, true)
	brake(c, false)
	if o and o.lamps and not o.keep then
		Drive.lamps(c.model, false)
	end
	if whole and o and o.done then
		task.spawn(o.done)
	end
end
local function advance(c, dt)
	local W, o = c.way, c.o
	local t = Clock.now() - c.t0
	local s, v, a = stretch(W, t, o)
	if o.behind then -- stays so far behind another one, whatever that one does
		local lead = know(o.behind.car)
		if lead and lead.s then
			local want = lead.s - o.behind.gap
			c.s = c.s and c.s + math.clamp(want - c.s, -60 * dt, 90 * dt) or want
			s, v = c.s, lead.v or 0
		end
	end
	local before = c.cf
	c.s, c.v, c.a = s, v, a
	c.cf = pose(W, s, c.axles)
	local gone = s - (c.last or s)
	c.spin += W.loop and gone % W.len or gone
	c.last = s
	local step = (c.cf.Position - before.Position).Magnitude
	if step > 0.02 and step < 8 then
		local y = before.LookVector:Cross(c.cf.LookVector).Y
		c.turn = (c.turn or 0) + (math.clamp(math.asin(math.clamp(y, -1, 1)) / step, -0.15, 0.15) - (c.turn or 0)) * math.min(1, dt * 10)
	end
	brake(c, a < -4 or v < 0.5)
	while o.point and W.knots[c.next] and s >= W.knots[c.next] do
		task.spawn(o.point, c.next)
		c.next += 1
	end
	if not W.loop and not o.behind and t >= W.time then
		if not W.stop and o.away ~= false then -- it drove past: out of the world
			c.cf = CFrame.new(0, -200, 0)
		end
		finish(c, true)
	end
end

local function step(dt)
	for c in pairs(running) do
		if c.model.Parent then
			if c.way then
				advance(c, dt)
			end
			if not draw(c, dt) then
				running[c] = nil
			end
		else
			running[c] = nil
		end
	end
	if rides then
		rides(dt)
	elseif not next(running) then
		bound = false
		RunService:UnbindFromRenderStep("Drive")
	end
end
local function wake(c)
	if c then
		running[c] = true
	end
	if not bound then
		bound = true
		RunService:BindToRenderStep("Drive", Enum.RenderPriority.Camera.Value - 2, step) -- men and cars stand before the camera looks
	end
end

local function nearest(c, W, o) -- the second of its way in which it is nearest to his eyes
	local eye, best, at = workspace.CurrentCamera.CFrame.Position, math.huge, W.time
	for t = 0, W.time, 0.1 do
		local d = (pose(W, (stretch(W, t, o)), c.axles).Position - eye).Magnitude
		if d < best then
			best, at = d, t
		end
	end
	return at
end
local function engine(c, W, o) -- one long sound for the whole way. Its moment (it stands, it is nearest) comes in the same picture
	local name = type(o.sound) == "string" and o.sound or W.stop and "car_arrive" or W.info.start and (c.van and "van_leave" or "car_start") or "car_pass"
	local moment = W.stop and W.time or name == "car_pass" and not W.loop and nearest(c, W, o) or nil
	local mine = {}
	c.engine = mine
	task.spawn(function()
		if moment then
			local lead = Late.has("Mix", "lead") and Late.get("Mix").lead(name) or 0
			while c.engine == mine and c.way == W and Clock.now() < c.t0 + moment - lead do -- a long way: it is not heard yet
				task.wait()
			end
		end
		if c.engine == mine and c.way == W then
			while c.engine == mine and c.way == W do -- a car that is still too far away: it is heard as soon as it comes near (Tito's car started 246 studs away and stayed silent)
				if noise(c.model.PrimaryPart or c.parts[1], name, moment and { hits = math.max(0, c.t0 + moment - Clock.now()) } or nil) or moment and Clock.now() > c.t0 + moment then
					break
				end
				task.wait(0.15)
			end
		end
	end)
end
function Drive.go(car, path, o)
	local c = know(car)
	if not c then
		warn("Drive: no car " .. tostring(car))
		return function() end, 0
	end
	local W = way(path, o)
	if c.way then
		finish(c)
	end
	o = setmetatable(o or {}, { __index = W.info })
	c.way, c.o, c.t0, c.next, c.last, c.s = W, o, o.at or Clock.now(), 1, nil, nil
	c.nose, c.noseV, c.lean, c.leanV = 0, 0, 0, 0
	solid(c, false)
	if o.lamps then
		Drive.lamps(c.model, true)
	end
	if o.sound ~= false then
		engine(c, W, o)
	end
	wake(c)
	return function()
		if c.way == W then
			finish(c)
			wake(c)
		end
	end, W.time
end
function Drive.put(car, path, o)
	local c = know(car)
	if c then
		local W = way(path, o)
		if c.way then
			finish(c)
		end
		c.cf = pose(W, W.len + (o and o.from or 0), c.axles)
		c.nose, c.noseV, c.lean, c.leanV, c.a, c.v = 0, 0, 0, 0, 0, 0
		draw(c, 0)
		solid(c, true)
	end
end
function Drive.hide(car)
	local c = know(car)
	if c then
		if c.way then
			finish(c)
		end
		Drive.lamps(c.model, false)
		c.cf = CFrame.new(0, -200, 0)
		c.a, c.v = 0, 0
		draw(c, 0)
	end
end
function Drive.home(car) -- where the map had put it
	local c = know(car)
	if c then
		if c.way then
			finish(c)
		end
		c.cf = c.home
		for _, d in pairs(c.doors) do
			d.at, d.goal, d.t = 0, 0, d.T
		end
		draw(c, 0)
		solid(c, true)
	end
end
function Drive.reset()
	for m in pairs(cars) do
		if m:IsDescendantOf(workspace) then
			Drive.home(m)
		end
	end
end
function Drive.pivot(car) -- where it really is now (the parts are moved, the model itself does not know)
	local c = know(car)
	return c and c.way and c.cf or nil
end
function Drive.driving(car)
	local c = know(car)
	return c ~= nil and c.way ~= nil
end
function Drive.door(car, name, degrees, seconds)
	local c = know(car)
	local d = c and c.doors[name]
	if not d then
		return
	end
	d.from, d.goal, d.t, d.T = d.at, degrees, 0, math.max(0.05, seconds or 0.6)
	local shut, back = degrees == 0, string.sub(name, 1, 1) ~= "F"
	if d.slide then
		noise(c.model.PrimaryPart or c.parts[1], "van_slide", { take = 2 })
	elseif c.van and shut then
		noise(c.model.PrimaryPart or c.parts[1], "van_door", { take = back and 1 or 3 })
	else
		noise(c.model.PrimaryPart or c.parts[1], "car_doors", { take = shut and 3 or 1 })
	end
	wake(c)
end

-- ===== the player sits in it =====
local player = game:GetService("Players").LocalPlayer
local SIT, STAND = 1, 3 -- middle of his body over the seat, over the floor
function Drive.ride(car, seat, o)
	o = o or {}
	local limit = o.stand and (o.limit or 180) or math.min(o.limit or 90, 90) -- in a seat: from side to side, never behind him (user, 2026-12-29)
	local Control = require(RS:WaitForChild("Control"))
	local c = car and know(car)
	local mark = not c and Places.mark(seat)
	if not c and not mark then
		warn("Drive: nothing to ride in, " .. tostring(car) .. " " .. tostring(seat))
		return function() end
	end
	local rel = c and Drive.seat(c.model, seat)
	local ok, token = pcall(Control.take, "ride", { "move" }, { stay = true, tag = "ride" })
	token = ok and token or nil
	local before, hum
	local quiet = not c
	for _, p in ipairs(c and c.parts or {}) do
		quiet = quiet or p:GetAttribute("Room") ~= nil -- the map has its own sound for the inside of this one
	end
	local function inside(on) -- what one hears in a car that drives
		if hum and not on then
			hum:stop(0.6)
			hum = nil
		elseif on and not hum and not quiet and Late.has("Mix", "loop") then
			local fine, h = pcall(Late.get("Mix").loop, nil, "bed_van")
			hum, quiet = fine and h or nil, not fine
		end
	end
	local function mine(dt)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		if c then
			inside(c.way ~= nil and (c.v or 0) > 1.5)
		end
		local frame = c and c.cf * CFrame.Angles(c.nose * 0.5, 0, c.lean * 0.5) or mark
		local at = c and frame * rel or mark
		local front = at.LookVector * Vector3.new(1, 0, 1)
		front = front.Magnitude > 0.01 and front.Unit or -Vector3.zAxis
		local look = workspace.CurrentCamera.CFrame.LookVector
		if before then -- the car turns, his view turns with it
			local yaw = math.deg(math.asin(math.clamp(before:Cross(front).Y, -1, 1)))
			local flat = look * Vector3.new(1, 0, 1)
			if flat.Magnitude > 0.05 then
				local off = math.deg(math.atan2(front:Cross(flat.Unit).Y, front:Dot(flat.Unit)))
				if math.abs(off) > limit then
					yaw -= (math.abs(off) - limit) * math.sign(off) * math.min(1, dt * 14)
				end
			end
			if yaw ~= 0 then
				Control.turn(yaw, 0)
			end
		elseif not o.free then -- he has just sat down: his eyes go to where the seat looks
			Control.face(front, 0)
			look = front
		end
		before = front
		local flat = look * Vector3.new(1, 0, 1)
		local p = at.Position + Vector3.new(0, o.stand and STAND or SIT, 0)
		root.CFrame = CFrame.lookAt(p, p + (flat.Magnitude > 0.05 and flat.Unit or front))
	end
	rides = mine
	wake(nil)
	return function()
		inside(false)
		if rides == mine then
			rides = nil
		end
		if token then
			token:free()
			token = nil
		end
	end
end
return Drive
