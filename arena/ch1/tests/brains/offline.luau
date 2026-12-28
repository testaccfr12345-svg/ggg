-- The brains without the engine: lune run tests/brains/offline.luau TEST [name=value ...] [secs=N] [runs=N] [all=true]
-- The same tests as run.py (TEST.lua + lib.lua) and the REAL scripts of src/server and src/shared, in a small world of boxes: rays, walking, path finding on a grid, a clock of its own.
-- 60 s of a gunfight take some seconds and no engine seat. It proves the thinking, the numbers and the timing, never the picture. What counts at the end is run.py in the real engine.
local fs, luau, process, R = require("@lune/fs"), require("@lune/luau"), require("@lune/process"), require("@lune/roblox")
local HERE = "/home/user/ggg/arena/ch1/"
local V3, CF, Enum = R.Vector3, R.CFrame, R.Enum
local args, W, SECS, ALL, RUNS = process.args, {}, nil, false, 1
local TEST = args[1] or "fight"
for i = 2, #args do
	local k, v = string.match(args[i], "^(%w+)=(.*)$")
	local x = tonumber(v) or v == "true" or (if v == "false" then false else v)
	if v == "false" then x = false end
	if k == "secs" then SECS = x + 10 W.secs = x elseif k == "all" then ALL = true elseif k == "runs" then RUNS = x else W[k] = x end
end

local SHARED, SERVER = { "SoldierMoves", "Clock", "Places", "Sweep", "Barks", "GameRules" }, { "EnemyHub", "Vitals", "Senses", "Stealth", "Maps" }
local text = {} -- reading a file yields to the tool, so all of it happens before the clock starts
for _, n in SHARED do text[HERE .. "src/shared/" .. n .. ".lua"] = fs.readFile(HERE .. "src/shared/" .. n .. ".lua") end
for _, n in SERVER do text[HERE .. "src/server/" .. n .. ".lua"] = fs.readFile(HERE .. "src/server/" .. n .. ".lua") end
text.AI = fs.readFile(HERE .. "src/server/SoldierAI.server.lua")
do
	local test, lib = fs.readFile(HERE .. "tests/brains/" .. TEST .. ".lua"), fs.readFile(HERE .. "tests/brains/lib.lua")
	for x in string.gmatch(test, "%-%- use ([%w_]+)") do lib ..= "local " .. x .. " = (function()\n" .. fs.readFile(HERE .. "tests/brains/" .. x .. ".lua") .. "\nreturn L end)()\n" end
	text.test = lib .. test
end

local function world()
	local now, DT = 0, 1 / 30
	-- ===== signals and threads on the clock of this world =====
	local queue = {} -- { at, thread, args }
	local function crash(co, err)
		print("ERROR " .. tostring(err) .. "\n" .. debug.traceback(co))
	end
	local function resume(co, ...)
		local ok, err = coroutine.resume(co, ...)
		if not ok then crash(co, err) end
	end
	local task = {}
	function task.spawn(f, ...)
		local co = type(f) == "thread" and f or coroutine.create(f)
		resume(co, ...)
		return co
	end
	function task.delay(t, f, ...)
		local co = coroutine.create(f)
		table.insert(queue, { at = now + (t or 0), co = co, args = { ... } })
		return co
	end
	function task.defer(f, ...) return task.delay(0, f, ...) end
	function task.wait(t)
		local from = now
		table.insert(queue, { at = now + (t or 0), co = coroutine.running(), args = {} })
		coroutine.yield()
		return now - from
	end
	function task.cancel(co) for _, q in queue do if q.co == co then q.at = math.huge end end end
	local Sig = {}
	Sig.__index = Sig
	local function signal() return setmetatable({ list = {}, isSignal = true }, Sig) end
	function Sig:Connect(f)
		local c = { f = f, Connected = true }
		function c.Disconnect() c.Connected = false c.f = nil end
		table.insert(self.list, c)
		return c
	end
	function Sig:Once(f)
		local c
		c = self:Connect(function(...) c.Disconnect() f(...) end)
		return c
	end
	function Sig:Wait()
		local co = coroutine.running()
		self:Once(function(...) resume(co, ...) end)
		return coroutine.yield()
	end
	function Sig:Fire(...)
		local any = false
		for _, c in table.clone(self.list) do if c.f then task.spawn(c.f, ...) else any = true end end
		if any then for i = #self.list, 1, -1 do if not self.list[i].f then table.remove(self.list, i) end end end
	end

	-- ===== things =====
	local I, meta = {}, {}
	local PARTS = { Part = true, MeshPart = true, SpawnLocation = true }
	local count = 0
	local solids, solidsOld = {}, true
	local DEFAULT = { Transparency = 0, CanCollide = true, CanQuery = true, CanTouch = true, Anchored = false, CollisionGroup = "Default", Enabled = false, Value = nil, Massless = false }
	local SIGNALS = { HealthChanged = true, Died = true, Destroying = true, ChildAdded = true, ChildRemoved = true, DescendantAdded = true, AttributeChanged = true, Event = true, OnServerEvent = true, OnClientEvent = true, PlayerAdded = true, PlayerRemoving = true, CharacterAdded = true, CharacterRemoving = true, Heartbeat = true, Stepped = true, PreSimulation = true, PostSimulation = true, Touched = true, AncestryChanged = true, Changed = true }
	local function new(class)
		count += 1
		local o = setmetatable({ inst = true, n = count, p = { ClassName = class, Name = class }, a = {}, kids = {}, sig = {}, asig = {} }, meta)
		if PARTS[class] then o.p.CFrame, o.p.Size, o.p.AssemblyLinearVelocity, o.p.Material = CF.new(), V3.new(4, 1, 2), V3.zero, Enum.Material.Plastic end
		if class == "Humanoid" then o.p.Health, o.p.MaxHealth, o.p.WalkSpeed, o.p.AutoRotate = 100, 100, 16, true end
		return o
	end
	local function sig(o, name)
		local s = rawget(o, "sig")[name]
		if not s then s = signal() rawget(o, "sig")[name] = s end
		return s
	end
	meta.__index = function(o, k)
		local f = I[k]
		if f then return f end
		local p = rawget(o, "p")
		local v = p[k]
		if v ~= nil then return v end
		if k == "Position" then return p.CFrame and p.CFrame.Position end
		if k == "WorldPosition" then return p.Parent.CFrame.Position end
		if SIGNALS[k] then return sig(o, k) end
		for _, c in rawget(o, "kids") do if c.p.Name == k then return c end end
		if DEFAULT[k] ~= nil then return DEFAULT[k] end
		return nil
	end
	local function tell(o, child) while o do if o.sig.DescendantAdded then o.sig.DescendantAdded:Fire(child) end o = o.p.Parent end end
	meta.__newindex = function(o, k, v)
		local p = rawget(o, "p")
		if k == "Parent" then
			local old = p.Parent
			if old == v then return end
			if old then local i = table.find(old.kids, o) if i then table.remove(old.kids, i) end if old.sig.ChildRemoved then old.sig.ChildRemoved:Fire(o) end end
			p.Parent = v
			solidsOld = true
			if v then table.insert(v.kids, o) if v.sig.ChildAdded then v.sig.ChildAdded:Fire(o) end tell(v, o) end
			return
		elseif k == "Position" then
			p.CFrame = CF.new(v) * p.CFrame.Rotation
			return
		elseif k == "Health" then
			v = math.clamp(v, 0, p.MaxHealth)
			if v ~= p.Health and not p.dead then
				p.Health = v
				if o.sig.HealthChanged then o.sig.HealthChanged:Fire(v) end
				if v <= 0 and p.Health <= 0 and not p.dead then p.dead = true if o.sig.Died then o.sig.Died:Fire() end end
			end
			return
		elseif k == "CanQuery" or k == "CanCollide" then
			solidsOld = true
		end
		p[k] = v
	end
	meta.__tostring = function(o) return o.p.Name end
	function I.IsA(o, c) local k = o.p.ClassName return k == c or c == "BasePart" and PARTS[k] == true or c == "Instance" or c == "PVInstance" and (k == "Model" or PARTS[k] == true) or c == "LuaSourceContainer" and k == "ModuleScript" end
	function I.GetChildren(o) return table.clone(rawget(o, "kids")) end
	function I.GetDescendants(o)
		local list = {}
		local function add(x) for _, c in rawget(x, "kids") do table.insert(list, c) add(c) end end
		add(o)
		return list
	end
	function I.FindFirstChild(o, name, deep)
		for _, c in rawget(o, "kids") do if c.p.Name == name then return c end end
		if deep then for _, c in I.GetDescendants(o) do if c.p.Name == name then return c end end end
		return nil
	end
	function I.WaitForChild(o, name, limit)
		local c = I.FindFirstChild(o, name)
		local stop = now + (limit or 5)
		while not c and now < stop do task.wait() c = I.FindFirstChild(o, name) end
		if not c and not limit then print("ERROR nobody makes " .. name .. " in " .. o.p.Name) end
		return c
	end
	function I.FindFirstChildOfClass(o, class) for _, c in rawget(o, "kids") do if c.p.ClassName == class then return c end end return nil end
	I.FindFirstChildWhichIsA = function(o, class) for _, c in rawget(o, "kids") do if I.IsA(c, class) then return c end end return nil end
	function I.IsDescendantOf(o, x) local q = o.p.Parent while q do if q == x then return true end q = q.p.Parent end return false end
	function I.GetAttribute(o, n) return rawget(o, "a")[n] end
	function I.GetAttributes(o) return table.clone(rawget(o, "a")) end
	function I.SetAttribute(o, n, v)
		local a = rawget(o, "a")
		if a[n] == v then return end
		a[n] = v
		local s = rawget(o, "asig")[n]
		if s then s:Fire() end
		if o.sig.AttributeChanged then o.sig.AttributeChanged:Fire(n) end
	end
	function I.GetAttributeChangedSignal(o, n) local s = rawget(o, "asig") s[n] = s[n] or signal() return s[n] end
	function I.GetPropertyChangedSignal(o, n) return sig(o, "prop_" .. n) end
	function I.Destroy(o)
		if o.sig.Destroying then o.sig.Destroying:Fire() end
		for _, c in I.GetChildren(o) do I.Destroy(c) end
		o.Parent = nil
	end
	function I.Clone(o)
		local c = new(o.p.ClassName)
		for k, v in rawget(o, "p") do if k ~= "Parent" and k ~= "PrimaryPart" then c.p[k] = v end end
		for k, v in rawget(o, "a") do c.a[k] = v end
		for _, x in rawget(o, "kids") do local y = I.Clone(x) y.p.Parent = c table.insert(c.kids, y) if o.p.PrimaryPart == x then c.p.PrimaryPart = y end end
		return c
	end
	function I.Fire(o, ...) sig(o, "Event"):Fire(...) end
	function I.FireAllClients() end
	function I.FireClient() end
	function I.SetNetworkOwner() end
	function I.SetStateEnabled() end
	function I.GetPivot(o) local r = o.p.PrimaryPart or o return r.p.CFrame or CF.new() end
	function I.PivotTo(o, cf)
		if o.p.ClassName ~= "Model" then o.p.CFrame = cf return end
		local d = cf * I.GetPivot(o):Inverse()
		for _, x in I.GetDescendants(o) do if PARTS[x.p.ClassName] then x.p.CFrame = d * x.p.CFrame end end
	end
	function I.GetScale() return 1 end
	function I.ScaleTo() end
	function I.MoveTo(o, p) o.p.goal, o.p.goalAt = p, now end
	function I.TakeDamage(o, n) if n > 0 then o.Health = o.p.Health - n end end
	function I.GetPlayers(o) return I.GetChildren(o) end
	function I.GetPlayerFromCharacter(o, c) for _, x in rawget(o, "kids") do if x.p.Character == c then return x end end return nil end

	-- ===== the world =====
	local game = new("DataModel")
	local service = {}
	local function get(name)
		if not service[name] then local s = new(name) s.p.Name = name s.p.Parent = game service[name] = s table.insert(game.kids, s) end
		return service[name]
	end
	function I.GetService(_, name) return get(name) end
	local workspace = get("Workspace")
	workspace.p.Gravity = 196
	function I.GetServerTimeNow() return now end
	local RS, SSS, SS, Players = get("ReplicatedStorage"), get("ServerScriptService"), get("ServerStorage"), get("Players")
	get("CollectionService") get("RunService") get("PathfindingService") get("PhysicsService")
	function I.AddTag() end
	function I.RemoveTag() end
	function I.IsCollisionGroupRegistered() return false end
	local function boxes()
		if solidsOld then
			solidsOld, solids = false, {}
			for _, d in I.GetDescendants(workspace) do
				if PARTS[d.p.ClassName] and (d.CanQuery or d.CanCollide) then
					local cf, s = d.p.CFrame, d.p.Size / 2
					local r, u, b = cf.RightVector, cf.UpVector, cf.LookVector
					local ex, ey, ez = math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(b.X) * s.Z, math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(b.Y) * s.Z, math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(b.Z) * s.Z
					local e = { d = d, x0 = cf.X - ex, x1 = cf.X + ex, y0 = cf.Y - ey, y1 = cf.Y + ey, z0 = cf.Z - ez, z1 = cf.Z + ez, moves = not d.Anchored, up = {} }
					local q = d
					while q do e.up[q] = true q = q.p.Parent end
					table.insert(solids, e)
				end
			end
		end
		return solids
	end
	local function out(e, params)
		if params then
			for _, x in params.FilterDescendantsInstances or {} do if e.up[x] then return params.FilterType == Enum.RaycastFilterType.Exclude end end
			if params.FilterType == Enum.RaycastFilterType.Include then return true end
			if params.RespectCanCollide then return not e.d.CanCollide end
		end
		return not e.d.CanQuery
	end
	local rays = 0
	function I.Raycast(_, from, dir, params) -- boxes stand straight here (their outer box counts)
		rays += 1
		local ox, oy, oz, dx, dy, dz = from.X, from.Y, from.Z, dir.X, dir.Y, dir.Z
		local best, hit, axis = 1, nil, 0
		for _, e in boxes() do
			if not e.moves and not out(e, params) then
				local t0, t1, ax = 0, best, 0
				local miss = false
				for i = 1, 3 do
					local o, d, a, b
					if i == 1 then o, d, a, b = ox, dx, e.x0, e.x1 elseif i == 2 then o, d, a, b = oy, dy, e.y0, e.y1 else o, d, a, b = oz, dz, e.z0, e.z1 end
					if math.abs(d) < 1e-9 then
						if o < a or o > b then miss = true break end
					else
						local u, v = (a - o) / d, (b - o) / d
						local s = -1
						if u > v then u, v = v, u s = 1 end
						if u > t0 then t0, ax = u, i * s end
						if v < t1 then t1 = v end
						if t0 > t1 then miss = true break end
					end
				end
				if not miss and ax ~= 0 and t0 < best then best, hit, axis = t0, e, ax end
			end
		end
		if not hit then return nil end
		local s = axis > 0 and 1 or -1
		axis = math.abs(axis)
		return { Instance = hit.d, Position = from + dir * best, Distance = dir.Magnitude * best, Material = hit.d.Material, Normal = V3.new(axis == 1 and s or 0, axis == 2 and s or 0, axis == 3 and s or 0) }
	end
	function I.Blockcast(_, cf, size, dir, params)
		for _, x in { -0.5, 0, 0.5 } do for _, y in { -0.5, 0.5 } do
			local r = I.Raycast(nil, cf * V3.new(size.X * x, size.Y * y, 0), dir, params)
			if r then return r end
		end end
		return nil
	end
	function I.GetPartBoundsInBox(_, cf, size, params)
		local list, p, h = {}, cf.Position, size / 2
		for _, e in boxes() do
			if not e.moves and not out(e, params) and p.X + h.X > e.x0 and p.X - h.X < e.x1 and p.Y + h.Y > e.y0 and p.Y - h.Y < e.y1 and p.Z + h.Z > e.z0 and p.Z - h.Z < e.z1 then table.insert(list, e.d) end
		end
		return list
	end
	-- a way round the boxes: A* on a grid of one stud, corners cut off afterwards
	function I.CreatePath() return new("Path") end
	function I.ComputeAsync(o, a, b)
		local ax, az, bx, bz = math.round(a.X), math.round(a.Z), math.round(b.X), math.round(b.Z)
		local shut = {}
		local list = {}
		for _, e in boxes() do if not e.moves and e.d.CanCollide and e.y1 > a.Y - 2 and e.y0 < a.Y + 2 and e.y1 - e.y0 > 1 then table.insert(list, e) end end
		local function free(x, z)
			local k = x * 4096 + z
			local v = shut[k]
			if v == nil then
				v = true
				for _, e in list do if x > e.x0 - 1.5 and x < e.x1 + 1.5 and z > e.z0 - 1.5 and z < e.z1 + 1.5 then v = false break end end
				shut[k] = v
			end
			return v
		end
		local function near(x, z)
			for r = 0, 5 do for i = -r, r do for j = -r, r do if (math.abs(i) == r or math.abs(j) == r) and free(x + i, z + j) then return x + i, z + j end end end end
			return x, z
		end
		ax, az = near(ax, az) bx, bz = near(bx, bz)
		local open, cost, from, n = { { 0, ax, az } }, { [ax * 4096 + az] = 0 }, {}, 0
		local found = false
		while #open > 0 and n < 6000 do
			n += 1
			local bi, bv = 1, open[1][1]
			for i = 2, #open do if open[i][1] < bv then bi, bv = i, open[i][1] end end
			local c = table.remove(open, bi)
			local x, z = c[2], c[3]
			if x == bx and z == bz then found = true break end
			local g = cost[x * 4096 + z]
			for i = -1, 1 do for j = -1, 1 do
				if (i ~= 0 or j ~= 0) and free(x + i, z + j) and (i == 0 or j == 0 or free(x + i, z) and free(x, z + j)) then
					local k, w = (x + i) * 4096 + z + j, g + (i ~= 0 and j ~= 0 and 1.414 or 1)
					if not cost[k] or w < cost[k] - 1e-6 then cost[k] = w from[k] = { x, z } table.insert(open, { w + math.sqrt((x + i - bx) ^ 2 + (z + j - bz) ^ 2) * 1.001, x + i, z + j }) end
				end
			end end
		end
		o.p.Status = found and Enum.PathStatus.Success or Enum.PathStatus.NoPath
		local way = {}
		if found then
			local x, z = bx, bz
			while true do
				table.insert(way, 1, { x, z })
				local f = from[x * 4096 + z]
				if not f then break end
				x, z = f[1], f[2]
			end
		end
		o.p.way = {}
		for i = 1, #way, 3 do table.insert(o.p.way, { Position = V3.new(way[i][1], a.Y - 3, way[i][2]), Action = Enum.PathWaypointAction.Walk }) end
		if #way > 0 then table.insert(o.p.way, { Position = V3.new(b.X, a.Y - 3, b.Z), Action = Enum.PathWaypointAction.Walk }) end
	end
	function I.GetWaypoints(o) return o.p.way end

	-- ===== somebody =====
	local walkers = {}
	local function body(name, cf, health)
		local m, h = new("Model"), new("Humanoid")
		m.p.Name = name
		h.p.MaxHealth, h.p.Health, h.p.Parent = health or 100, health or 100, m
		table.insert(m.kids, h)
		local parts = {}
		for _, n in { "HumanoidRootPart", "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" } do
			local p = new("Part")
			p.p.Name, p.p.Parent, p.p.Size, p.p.CFrame = n, m, V3.new(1, 2, 1), cf * CF.new(0, n == "Head" and 4.5 or 3, 0)
			table.insert(m.kids, p)
			parts[n] = p
		end
		for n, at in { RootJoint = "HumanoidRootPart", Neck = "Torso", ["Right Shoulder"] = "Torso", ["Left Shoulder"] = "Torso", ["Right Hip"] = "Torso", ["Left Hip"] = "Torso" } do
			local j = new("Motor6D") j.p.Name, j.p.Parent = n, parts[at] table.insert(parts[at].kids, j)
		end
		m.p.PrimaryPart = parts.HumanoidRootPart
		walkers[m] = { h = h, r = parts.HumanoidRootPart, m = m }
		return m
	end
	local floor = { FilterType = Enum.RaycastFilterType.Exclude, FilterDescendantsInstances = {}, RespectCanCollide = true }
	local function yawOf(v) return math.atan2(-v.X, -v.Z) end
	local function move(dt)
		for m, w in walkers do
			local h, r = w.h.p, w.r.p
			if not m.p.Parent then
				if w.was then walkers[m] = nil end
			elseif not r.Anchored and not w.player then
				w.was = true
				local cf, at = r.CFrame, r.CFrame.Position
				local want = V3.zero
				if h.goal and h.Health > 0 and now - h.goalAt < 8 then
					local d = (h.goal - at) * V3.new(1, 0, 1)
					if d.Magnitude > 0.35 then want = d.Unit * h.WalkSpeed end
				end
				local v = r.AssemblyLinearVelocity * V3.new(1, 0, 1)
				v += (want - v) * math.min(1, 14 * dt)
				local x, z = at.X + v.X * dt, at.Z + v.Z * dt
				for _, e in boxes() do
					if not e.moves and e.d.CanCollide and e.y1 > at.Y - 2.4 and e.y0 < at.Y + 1.8 then
						local a, b, c, d = x - (e.x0 - 1), (e.x1 + 1) - x, z - (e.z0 - 1), (e.z1 + 1) - z
						if a > 0 and b > 0 and c > 0 and d > 0 then
							local k = math.min(a, b, c, d)
							if k == a then x -= a elseif k == b then x += b elseif k == c then z -= c else z += d end
						end
					end
				end
				local g = I.Raycast(nil, V3.new(x, at.Y + 0.5, z), V3.new(0, -30, 0), floor)
				local y = g and g.Position.Y + 3 or at.Y
				local yaw = yawOf(cf.LookVector)
				local align = I.FindFirstChild(w.r, "Turn")
				local to
				if align and align.p.Enabled then to, w.rate = yawOf(align.p.CFrame.LookVector), align.p.MaxAngularVelocity elseif h.AutoRotate and v.Magnitude > 0.5 then to, w.rate = yawOf(v), 12 end
				if to then local e = (to - yaw + math.pi) % (2 * math.pi) - math.pi yaw += math.clamp(e * math.min(1, 14 * dt), -w.rate * dt, w.rate * dt) end
				r.CFrame = CF.new(x, y, z) * CF.Angles(0, yaw, 0)
				r.AssemblyLinearVelocity = V3.new((x - at.X) / dt, 0, (z - at.Z) / dt)
			end
		end
	end
	local base = new("Part")
	base.p.Name, base.p.Anchored, base.p.Size, base.p.CFrame, base.Parent = "Baseplate", true, V3.new(1024, 16, 1024), CF.new(0, -8, 0), workspace
	local plr = new("Player")
	plr.p.Name, plr.Parent = "Bot", Players
	local char = body("Bot", CF.new(0, 0, 0), 100)
	walkers[char].player = true
	plr.p.Character = char
	char.Parent = workspace

	-- ===== scripts =====
	local env = {}
	local loaded = {}
	local G = {}
	local RaycastParams = { new = function() return { FilterDescendantsInstances = {}, FilterType = Enum.RaycastFilterType.Exclude } end }
	local cfx = setmetatable({ lookAt = function(at, to, up) -- the one of the tool looks the wrong way
		local look = (to - at).Unit
		local right = look:Cross(up or V3.new(0, 1, 0)).Unit
		return CF.fromMatrix(at, right, right:Cross(look), -look)
	end }, { __index = CF })
	local vx = setmetatable({}, { __index = V3 })
	local open, spent, clock = {}, {}, os.clock -- debug.profilebegin works here too: real milliseconds of the loops "Men ..."
	local dbg = { traceback = debug.traceback, info = debug.info, profilebegin = function(n) table.insert(open, n) table.insert(open, clock()) end,
		profileend = function() local t = clock() - table.remove(open) local n = table.remove(open) spent[n] = spent[n] or {} table.insert(spent[n], t * 1000) end }
	local function run(path, name)
		local e = {
			game = game, workspace = workspace, Instance = { new = function(c, parent) local o = new(c) if parent then o.Parent = parent end return o end }, Vector3 = vx, CFrame = cfx, Vector2 = R.Vector2, Color3 = R.Color3, Enum = Enum, UDim2 = R.UDim2, NumberRange = R.NumberRange,
			task = task, RaycastParams = RaycastParams, OverlapParams = RaycastParams, _G = G, shared = G, warn = function(...) print("WARN", ...) end, script = { Parent = RS },
			typeof = function(x) if type(x) == "table" then if rawget(x, "inst") then return "Instance" elseif rawget(x, "isSignal") then return "RBXScriptSignal" end return "table" end return typeof(x) end,
			debug = dbg, os = { clock = function() return now end, time = os.time }, tick = function() return now end, wait = task.wait, W = W,
			print = function(...) local t = { ... } if ALL or t[1] ~= "TRK" then print(...) end end,
			require = function(m)
				if type(m) == "table" and rawget(m, "inst") then
					local key = m.p.path or m.p.Name
					if loaded[m] == nil then
						if m.p.give then loaded[m] = m.p.give() elseif m.p.path then loaded[m] = run(m.p.path, m.p.Name) else error("no module " .. key) end
					end
					return loaded[m]
				end
				error("require what?")
			end,
		}
		return luau.load(text[path], { debugName = name, environment = e, injectGlobals = true })()
	end
	local function module(box, name, path, give)
		local m = new("ModuleScript")
		m.p.Name, m.p.path, m.p.give = name, path, give
		m.Parent = box
		return m
	end
	for _, n in SHARED do module(RS, n, HERE .. "src/shared/" .. n .. ".lua") end
	for _, n in SERVER do module(SSS, n, HERE .. "src/server/" .. n .. ".lua") end
	module(SSS, "Walker", nil, function() return { body = function(name, cf, parent, health) return body(name, cf, health) end } end)
	local function folder(box, name) local f = new("Folder") f.p.Name = name f.Parent = box return f end
	module(folder(RS, "Look"), "Yard1", nil, function() return G.YardLook1 end)
	module(folder(RS, "Missions"), "YARD1", nil, function() return G.YardMission1 end)
	local guns = folder(RS, "MenGuns")
	for _, n in { "AKM", "USP", "UZI", "R870", "DEAGLE", "DEAGLE_GOLD" } do local g = new("Model") g.p.Name = n local b = new("Part") b.p.Name = "Body" b.p.Parent = g table.insert(g.kids, b) g.p.PrimaryPart = b g.Parent = guns end
	local over = false
	I.GetAttributeChangedSignal(workspace, "TestOver"):Connect(function() over = true end)
	local secs = SECS or tonumber(string.match(text.test, "\n%-%- secs (%d+)")) or 60
	task.spawn(function() run("AI", "SoldierAI") end)
	task.spawn(function() run("test", TEST) end)
	local beat = sig(get("RunService"), "Heartbeat")
	local t0 = os.clock()
	while now < secs and not over do
		now += DT
		move(DT)
		local due = {}
		for i = #queue, 1, -1 do if queue[i].at <= now then table.insert(due, table.remove(queue, i)) end end
		table.sort(due, function(a, b) return a.at < b.at end)
		for _, q in due do if q.at < math.huge then resume(q.co, table.unpack(q.args)) end end
		beat:Fire(DT)
	end
	print(string.format("%s: %.1f s of the world in %.1f s, %d rays, %s", TEST, now, os.clock() - t0, rays, over and "ended by itself" or "time was up"))
	if TEST == "cost" then -- no engine in it: this is the thinking alone, with the rays of this small world
		for n, l in spent do
			table.sort(l)
			local sum = 0 for _, x in l do sum += x end
			print(string.format("RESULT %-12s %d calls, middle %.3f ms, half under %.3f, 95 of 100 under %.3f, all together %.0f ms", n, #l, sum / #l, l[math.max(1, #l // 2)], l[math.max(1, math.floor(#l * 0.95))], sum))
		end
	end
end
for _ = 1, RUNS do world() end
