-- THE HIT: body and legs of everybody who carries no gun (ServerScriptService.Walker). ActorAI and Crowd use it, one walker per person.
-- He speeds up and slows down, turns no faster than a man turns, and always goes where his chest looks: so the client can nail his feet.
-- All times are sums of dt: nobody steps him while the world stands still (pause, takedown), afterwards he goes on where he was.
--   Walker.body(name, cframe, parent, health) -> model      a copy of RS.People.<name>, feet on cframe
--   Walker.new(model) -> w      w.root w.hum w.yaw w.speed w.mode (nil "go" "turn" "glide" "leap" "line")
--   w:go(goal, o)               o = { speed, pace = fn(w) -> speed, path = points, through = true (passes the goal at full speed), slack, side = studs to the right of his way, shy = false (does not step aside for others), most = no way longer than this, tight = true (a plank: exactly on the line), quick = true (starts and stops like a man who runs, also when he walks), done = fn(ok) }
--   w:turn(point or yaw, done, quick)      w:stop()      w:put(cframe)
--   w:glide(cframe, seconds, done, stay)   through chairs and tables, stay = he is fixed there (sits)
--   w:leap(to, { speed, rise }, done) -> seconds of the flight      w:line(to, speed, done)   along a rope, a plank, a ladder
--   w:hold(on)  w:step(dt)  w:gone()  w:with(other walker)
--   Walker.path(from, to) -> points or nil (yields)      Walker.length(points)      Walker.floor(place) -> y or nil      Walker.free(place, from) -> this place, or a free one beside it, or nil
local PathfindingService = game:GetService("PathfindingService")
local PhysicsService = game:GetService("PhysicsService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Walker = {}
Walker.__index = Walker

local FEET = Vector3.new(0, 3, 0) -- from the floor to the middle of the root
local FLAT = Vector3.new(1, 0, 1)
local BLOCKS = { "HumanoidRootPart", "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local all = {} -- every walker there is: they step aside for each other

local function wrap(a)
	return (a + math.pi) % (2 * math.pi) - math.pi
end
local function yawOf(v)
	return math.atan2(-v.X, -v.Z)
end
local function ahead(yaw)
	return Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
end
-- Both go over the net with every change: only what one can see is written
local function face(w, exactly)
	if exactly or math.abs(wrap(w.yaw - w.told)) > 0.006 then
		w.told = w.yaw
		w.align.CFrame = CFrame.Angles(0, w.yaw, 0)
	end
end
local function stride(w)
	if w.speed == 0 or math.abs(w.hum.WalkSpeed - w.speed) > 0.05 then
		w.hum.WalkSpeed = w.speed
	end
end

-- ===== the body
local OFF = { "Climbing", "Swimming", "FallingDown", "Ragdoll", "Seated", "Flying" } -- a walking man needs none of them, and without them nothing throws him over
local function plain(name) -- his model is not in the game: grey blocks, so that the story goes on
	local m = Instance.new("Model")
	local function block(n, size, at, color)
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Color, p.Material = n, size, CFrame.new(at), color, Enum.Material.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = m
		return p
	end
	local function joint(n, a, b)
		local j = Instance.new("Motor6D")
		j.Name, j.Part0, j.Part1, j.C0 = n, a, b, CFrame.new(b.Position - a.Position)
		j.Parent = a
	end
	local skin, cloth = Color3.fromRGB(168, 122, 90), Color3.fromRGB(62, 64, 70)
	local root = block("HumanoidRootPart", Vector3.new(2, 2, 1), FEET, cloth)
	root.Transparency = 1
	local torso = block("Torso", Vector3.new(2, 2, 1), FEET, cloth)
	joint("RootJoint", root, torso)
	joint("Neck", torso, block("Head", Vector3.new(1.2, 1, 1.2), FEET + Vector3.new(0, 1.5, 0), skin))
	joint("Right Shoulder", torso, block("Right Arm", Vector3.new(1, 2, 1), FEET + Vector3.new(1.5, 0, 0), skin))
	joint("Left Shoulder", torso, block("Left Arm", Vector3.new(1, 2, 1), FEET + Vector3.new(-1.5, 0, 0), skin))
	joint("Right Hip", torso, block("Right Leg", Vector3.new(1, 2, 1), FEET + Vector3.new(0.5, -2, 0), cloth))
	joint("Left Hip", torso, block("Left Leg", Vector3.new(1, 2, 1), FEET + Vector3.new(-0.5, -2, 0), cloth))
	local h = Instance.new("Humanoid")
	h.RigType = Enum.HumanoidRigType.R6
	h.Parent = m
	m.PrimaryPart = m:FindFirstChild("Head")
	m:SetAttribute("Missing", name)
	return m
end
function Walker.body(name, cf, parent, health)
	local people = RS:FindFirstChild("People")
	local from = people and people:FindFirstChild(name)
	local m = from and from:Clone() or plain(name)
	local root, hum = m:FindFirstChild("HumanoidRootPart"), m:FindFirstChildOfClass("Humanoid")
	hum.BreakJointsOnDeath, hum.RequiresNeck, hum.AutoRotate = false, false, false
	hum.MaxHealth, hum.Health = health or 100, health or 100
	hum.WalkSpeed = 0
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	for _, s in OFF do
		hum:SetStateEnabled(Enum.HumanoidStateType[s], false)
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			if not (d.Parent == m and table.find(BLOCKS, d.Name)) then -- clothes, hair, what he carries: only to look at
				d.CanCollide, d.CanTouch, d.CanQuery, d.Massless = false, false, false, true
			end
		end
	end
	m:PivotTo((cf + FEET) * root.CFrame:ToObjectSpace(m:GetPivot()))
	CollectionService:AddTag(m, "Person")
	m.Parent = parent
	return m
end

-- Collision group of all walkers. They step aside for each other, but nobody can push or block another one: two who meet in a door both get through.
-- To everything else (walls, you, bullets) they are what they were in the group Default
Walker.GROUP = "Walkers"
local known = 0
local function register()
	local list = PhysicsService:GetRegisteredCollisionGroups()
	if #list ~= known then
		if not PhysicsService:IsCollisionGroupRegistered(Walker.GROUP) then
			PhysicsService:RegisterCollisionGroup(Walker.GROUP)
			list = PhysicsService:GetRegisteredCollisionGroups()
		end
		known = #list
		for _, g in list do
			PhysicsService:CollisionGroupSetCollidable(Walker.GROUP, g.name, g.name ~= Walker.GROUP and g.name ~= "Held" and PhysicsService:CollisionGroupsAreCollidable("Default", g.name))
		end
	end
end

function Walker.new(m)
	local root = m:FindFirstChild("HumanoidRootPart")
	register()
	for _, n in BLOCKS do
		local p = m:FindFirstChild(n)
		if p then
			p.CollisionGroup = Walker.GROUP
		end
	end
	local at = Instance.new("Attachment")
	at.Name = "TurnAt"
	at.Parent = root
	local align = Instance.new("AlignOrientation")
	align.Mode, align.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, at
	align.MaxTorque, align.Responsiveness = 1e6, 60
	local w = setmetatable({
		model = m, root = root, hum = m:FindFirstChildOfClass("Humanoid"), align = align,
		yaw = yawOf(root.CFrame.LookVector), spin = 0, speed = 0, still = 0, dodge = 0, wait = 0, thin = 0, near = 0, best = math.huge, stuck = 0, tries = 0, told = 9,
		mode = nil, fixed = false, held = false, -- fixed: he sits, held: somebody else has him
	}, Walker)
	face(w, true)
	align.Parent = root
	pcall(root.SetNetworkOwner, root, nil)
	all[w] = true
	return w
end
function Walker:gone()
	all[self] = nil
	self.mode, self.token = nil, nil
	self.align.Enabled = false
end

-- ===== the way
local solid = RaycastParams.new()
solid.FilterType, solid.RespectCanCollide, solid.IgnoreWater = Enum.RaycastFilterType.Exclude, true, true
local near = OverlapParams.new()
near.FilterType, near.RespectCanCollide, near.MaxParts = Enum.RaycastFilterType.Exclude, true, 1
local filled = -9
local function world() -- rays that meet walls, floors and furniture, but nobody's body
	if os.clock() - filled > 0.5 then
		filled = os.clock()
		local list = { workspace:FindFirstChild("Enemies"), workspace:FindFirstChild("Crowd") }
		for _, p in Players:GetPlayers() do
			table.insert(list, p.Character)
		end
		local clean = {}
		for _, x in pairs(list) do
			table.insert(clean, x)
		end
		solid.FilterDescendantsInstances = clean
	end
	return solid
end
function Walker.floor(at)
	local hit = workspace:Raycast(at + Vector3.new(0, 2.5, 0), Vector3.new(0, -9, 0), world())
	return hit and hit.Position.Y
end
local function straight(a, b) -- wide enough for him, and floor all the way
	local d = b - a
	local f = d * FLAT
	if math.abs(d.Y) > 0.7 or f.Magnitude > 60 then
		return false
	elseif f.Magnitude < 0.5 then
		return true
	end
	local from, box = CFrame.lookAt(a + Vector3.new(0, 2.6, 0), a + Vector3.new(0, 2.6, 0) + f), Vector3.new(4, 3.6, 0.4)
	near.FilterDescendantsInstances = world().FilterDescendantsInstances
	if #workspace:GetPartBoundsInBox(from, box, near) > 0 or workspace:Blockcast(from, box, f, solid) then -- the cast does not see what he touches already
		return false
	end
	for k = 2, f.Magnitude, 2 do
		local y = Walker.floor(a + d * (k / f.Magnitude))
		if not y or math.abs(y - (a.Y + d.Y * k / f.Magnitude)) > 0.7 then
			return false
		end
	end
	return true
end
local RADII = { 2, 1.4, 0.9 } -- his arms are 2 studs from the middle. Through a narrow door he goes all the same
local function ask(a, b, r)
	local p = PathfindingService:CreatePath({ AgentRadius = r, AgentHeight = 5, AgentCanJump = false, AgentCanClimb = false, WaypointSpacing = math.huge })
	local ok = pcall(p.ComputeAsync, p, a, b)
	if not ok or p.Status ~= Enum.PathStatus.Success then
		return nil
	end
	local pts = {}
	for _, q in p:GetWaypoints() do
		local last = pts[#pts]
		if not last or (q.Position - last).Magnitude > 0.2 then
			table.insert(pts, q.Position)
		end
	end
	if #pts < 2 then
		return nil
	end
	pts[1] = a
	if (pts[#pts] - b).Magnitude < 1.5 then
		pts[#pts] = b
	else
		table.insert(pts, b)
	end
	return pts
end
local function fits(at) -- he can stand and turn there
	near.FilterDescendantsInstances = world().FilterDescendantsInstances
	return #workspace:GetPartBoundsInBox(CFrame.new(at + Vector3.new(0, 2.6, 0)), Vector3.new(2, 3.6, 2), near) == 0
end
local function beside(p, to, far) -- a free place next to somebody who stands in a corner or between chair and table
	local best, d
	for i = 0, 7 do
		local v = Vector3.new(math.cos(i * math.pi / 4), 0, math.sin(i * math.pi / 4)) * (far or 2.4)
		local q = p + v
		local y = Walker.floor(q)
		if y and math.abs(y - p.Y) < 0.8 and fits(Vector3.new(q.X, y, q.Z)) and not workspace:Raycast(p + Vector3.new(0, 2.6, 0), v, solid) then
			local n = (q - to).Magnitude
			if not d or n < d then
				best, d = Vector3.new(q.X, y, q.Z), n
			end
		end
	end
	return best
end
function Walker.free(p, from)
	local y = Walker.floor(p)
	local at = Vector3.new(p.X, y or p.Y, p.Z)
	return y and fits(at) and at or beside(at, from or at, 1.3) or beside(at, from or at)
end
function Walker.path(a, b)
	if straight(a, b) then
		return { a, b }
	end
	local best, long
	for _, r in RADII do
		local pts = ask(a, b, r)
		if pts then
			local n = Walker.length(pts)
			if not best or n < long * 0.65 then -- a narrow door is better than a way around the block
				best, long = pts, n
			end
			if long < ((b - a) * FLAT).Magnitude * 1.6 + 6 then
				break
			end
		end
	end
	if not best then
		local a2, b2 = beside(a, b), beside(b, a)
		if a2 or b2 then
			best = ask(a2 or a, b2 or b, 1.4) or ask(a2 or a, b2 or b, 0.9)
			if best then
				if a2 then
					table.insert(best, 1, a)
				end
				if b2 then
					table.insert(best, b)
				end
			end
		end
	end
	return best
end
function Walker.length(pts)
	local n = 0
	for i = 2, #pts do
		n += ((pts[i] - pts[i - 1]) * FLAT).Magnitude
	end
	return n
end

-- ===== small things
local groups = 0
local function ghost(w, on) -- through furniture: for sitting down and for jumps, nothing may catch his foot
	if on == (w.was ~= nil) then
		return
	elseif on then
		local list = PhysicsService:GetRegisteredCollisionGroups()
		if #list ~= groups then
			groups = #list
			if not PhysicsService:IsCollisionGroupRegistered("Ghost") then
				PhysicsService:RegisterCollisionGroup("Ghost")
				list = PhysicsService:GetRegisteredCollisionGroups()
				groups = #list
			end
			for _, g in list do
				PhysicsService:CollisionGroupSetCollidable("Ghost", g.name, false)
			end
		end
	end
	local was = w.was or {}
	w.was = on and was or nil
	for _, n in BLOCKS do
		local p = w.model:FindFirstChild(n)
		if p then
			if on then
				was[n] = p.CollisionGroup
				p.CollisionGroup = "Ghost"
			else
				p.CollisionGroup = was[n] or Walker.GROUP
			end
		end
	end
end
local function thin(w, on) -- does not touch you, but everything else
	if not w.was then
		for _, n in BLOCKS do
			local p = w.model:FindFirstChild(n)
			if p and p.CollisionGroup == (on and Walker.GROUP or "Held") then
				p.CollisionGroup = on and "Held" or Walker.GROUP
			end
		end
	end
end
local function loose(w) -- he moves again: a body that was fixed forgets that it belongs to the server
	if w.held then
		return
	end
	w.still = 0
	if w.root.Anchored then
		w.root.Anchored = false
		pcall(w.root.SetNetworkOwner, w.root, nil)
	end
end
local function fly(w, on) -- his Humanoid lets go, we lead him ourselves
	if on then
		loose(w)
		w.hum:Move(Vector3.zero)
		w.hum.PlatformStand = true -- not the state Physics: Rustudio makes a ragdoll of it, every block falls back into its first pose (31 Dec 2026)
		ghost(w, true)
	else
		ghost(w, false)
		w.root.AssemblyLinearVelocity = Vector3.zero
		w.hum.PlatformStand = false
		w.hum:ChangeState(Enum.HumanoidStateType.Running)
	end
end
local function finish(w, ok) -- what he did is over: who gave it to him hears it
	local done = w.done
	w.mode, w.done, w.o = nil, nil, nil
	if done then
		done(ok)
	end
end
local function drop(w) -- something new: the old thing ends here, nobody hears of it
	if w.mode == "glide" or w.mode == "leap" or w.mode == "line" then
		fly(w, false)
	end
	w.mode, w.done, w.o, w.fixed = nil, nil, nil, false
	if w.thin > 0 then
		w.thin = 0
		thin(w, false)
	end
	loose(w)
end

-- ===== what he can do
function Walker:go(goal, o)
	if self.mode ~= "go" then
		drop(self)
		self.pts, self.at = nil, 1
	end
	self.mode, self.goal, self.o, self.done = "go", goal, o, o.done
	self.stuck, self.tries, self.best = 0, 0, math.huge
	local token = {}
	self.token = token
	if o.path then
		self.pts, self.at = o.path, 1
	else -- he goes on with the old way until the new one is there
		task.spawn(function()
			local pts = Walker.path(self.root.Position - FEET, goal)
			if self.token == token and self.mode == "go" then
				if pts and (not o.most or Walker.length(pts) < o.most) then
					self.pts, self.at, self.best = pts, 1, math.huge
				else
					self.speed = 0
					self.hum:Move(Vector3.zero)
					finish(self, false)
				end
			end
		end)
	end
end
function Walker:turn(to, done, quick)
	if self.mode then
		drop(self)
	end
	loose(self)
	self.mode, self.done, self.quick = "turn", done, quick
	self.to = typeof(to) == "Vector3" and yawOf(to - self.root.Position) or to
end
function Walker:stop()
	if self.mode == "go" or self.mode == "turn" then
		self.mode, self.done, self.o, self.token = nil, nil, nil, nil
	end
end
function Walker:put(cf)
	drop(self)
	self.speed, self.spin = 0, 0
	self.yaw = yawOf(cf.LookVector)
	face(self, true)
	self.hum:Move(Vector3.zero)
	self.root.CFrame = CFrame.new(cf.Position + FEET) * CFrame.Angles(0, self.yaw, 0)
	self.root.AssemblyLinearVelocity = Vector3.zero
end
function Walker:fix() -- sits: nothing moves him
	self.fixed = true
	self.root.Anchored = true
end
local function begin(w, mode, to, seconds, done)
	drop(w)
	fly(w, true)
	w.mode, w.done, w.from, w.to, w.len, w.t = mode, done, w.root.Position, to + FEET, seconds, 0
end
function Walker:glide(cf, seconds, done, stay)
	begin(self, "glide", cf.Position, seconds, done)
	self.face, self.stay = yawOf(cf.LookVector), stay
end
function Walker:line(to, speed, done)
	begin(self, "line", to, math.max(0.2, (to + FEET - self.root.Position).Magnitude / speed), done)
	local f = (to - self.root.Position) * FLAT
	self.face, self.stay = f.Magnitude > 0.5 and yawOf(f) or self.yaw, false
end
-- An arc that ends exactly there. rise = how high over the higher end. Gravity is his own, between 34 and 110: for a man of 5 studs the real one
-- is about 28, with the 196 of Roblox he would go up like a ball
function Walker:leap(to, o, done)
	local a = self.root.Position - FEET
	local dy = to.Y - a.Y
	local top = math.max(dy, 0) + (o.rise or 0.9)
	local s = math.sqrt(2 * top) + math.sqrt(2 * (top - dy))
	local T = math.max(((to - a) * FLAT).Magnitude / (o.speed or 18), s / math.sqrt(110), 0.25)
	if T > s / math.sqrt(34) then -- a wide gap: he has to go up higher to stay in the air so long
		local x = T * math.sqrt(34)
		top = ((x * x + 2 * dy) / (2 * x)) ^ 2 / 2
		s = x
	end
	begin(self, "leap", to, T, done)
	self.pull = (s / T) ^ 2
	self.up = math.sqrt(2 * self.pull * top)
	self.face, self.stay = yawOf(to - a), false
	return T
end
function Walker:hold(on)
	self.held = on
	if on then
		self.root.Anchored = true
	elseif not self.fixed then
		self.yaw, self.spin, self.speed = yawOf(self.root.CFrame.LookVector), 0, 0 -- he may stand somewhere else now
		face(self, true)
		loose(self)
	end
end

-- ===== one step
local function steer(w, want, dt, quick, keen) -- turns like a man: starts, turns, slows down. Gives what is left, in radians
	local left = wrap(want - w.yaw)
	keen = keen or 0
	local top, push = (quick and 5.6 or 3) * (1 + keen), (quick and 44 or 17) * (1 + keen)
	w.spin += math.clamp(math.clamp(left * 6, -top, top) - w.spin, -push * dt, push * dt)
	local by = w.spin * dt
	if by * left > 0 and math.abs(by) > math.abs(left) then
		by, w.spin = left, 0
	end
	w.yaw = wrap(w.yaw + by)
	face(w, by == left)
	return math.abs(left)
end
local function each(w, fn) -- everybody else who has a body here, and you
	for o in all do
		if o ~= w and (o ~= w.friend or w.near <= 0) then
			fn(o.root.Position, false)
		end
	end
	for _, p in Players:GetPlayers() do
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if r then
			fn(r.Position, true)
		end
	end
end
local function aside(w, here, way, dt) -- somebody is in his way: so far he goes to the side
	local side = 0
	local right = Vector3.new(-way.Z, 0, way.X)
	each(w, function(at, you)
		local d = (at - here) * FLAT
		local f, x = d:Dot(way), d:Dot(right)
		local r = you and 2.9 or 2.6
		if f > -0.4 and f < 5 + w.speed * 0.35 and math.abs(x) < r and math.abs(at.Y - here.Y) < 4 and not (you and w.thin > 0) then
			-- to the side he is on already, exactly in front of him: to his right, so two who meet do the same
			side = (x > 0.15 or x > -0.15 and w.dodge < -0.3) and math.min(side, x - r) or math.max(side, x + r)
		end
	end)
	if side ~= 0 and workspace:Raycast(here, way * 1.5 + right * (side + math.sign(side) * 1.5), world()) then -- there is a wall: the other side
		side = side > 0 and side - 5.4 or side + 5.4
		if workspace:Raycast(here, way * 1.5 + right * (side + math.sign(side) * 1.5), world()) then
			side = 0
		end
	end
	w.dodge += math.clamp(side - w.dodge, -5 * dt, 5 * dt)
	return w.dodge
end
local function room(w, here, look) -- how fast he may go without running into somebody's back
	local slow, by = 1, false
	local right = Vector3.new(-look.Z, 0, look.X)
	each(w, function(at, you)
		local d = (at - here) * FLAT
		local f, x = d:Dot(look), math.abs(d:Dot(right))
		if f > 0.3 and x < 1.7 and math.abs(at.Y - here.Y) < 4 and not (you and w.thin > 0) then
			if f < 2.1 then
				slow, by = 0, by or you
			elseif f < 3.6 then
				slow = math.min(slow, 0.45)
			end
		end
	end)
	return slow, by
end
local function walk(w, dt)
	local o, pts = w.o, w.pts
	local here = w.root.Position
	local run = w.speed > 8
	if not pts then -- the way is still being looked for
		w.speed = math.max(0, w.speed - 12 * dt)
		stride(w)
		return
	end
	-- where he is on his way
	local a, b, u, len
	while true do
		a, b = pts[w.at], pts[w.at + 1]
		local d = (b - a) * FLAT
		len = d.Magnitude
		u = len > 0.05 and math.clamp(((here - a) * FLAT):Dot(d) / (len * len), 0, 1) or 1
		if u < 1 or w.at >= #pts - 1 then
			break
		end
		w.at += 1
	end
	local rest = len * (1 - u)
	for i = w.at + 2, #pts do
		rest += ((pts[i] - pts[i - 1]) * FLAT).Magnitude
	end
	local miss = ((pts[#pts] - here) * FLAT).Magnitude
	-- a point a little ahead of him: so he rounds the corners
	local far = o.tight and 0.9 or math.clamp(0.6 + w.speed * 0.28, 0.9, 3.6)
	local goal, left = pts[#pts], far + u * len
	for i = w.at, #pts - 1 do
		local d = (pts[i + 1] - pts[i]) * FLAT
		if d.Magnitude >= left then
			goal = pts[i] + d.Unit * left
			break
		end
		left -= d.Magnitude
	end
	local way = (goal - here) * FLAT
	way = way.Magnitude > 0.3 and way.Unit or (b - a) * FLAT
	way = way.Magnitude > 0.01 and way.Unit or ahead(w.yaw)
	if o.shy ~= false then
		local by = aside(w, here, way, dt) + (o.side or 0) * math.clamp(rest / 4, 0, 1)
		if by ~= 0 then
			way = (way * far + Vector3.new(-way.Z, 0, way.X) * by).Unit
		end
	end
	local keen = o.keen and o.keen() or 0 -- 0 to 1: somebody is at his heels, he turns and starts harder
	local off = steer(w, yawOf(way), dt, run, keen)
	-- how fast
	local pace = o.pace and o.pace(w, rest) or o.speed or 3
	local slow, you = 1, false
	if o.shy ~= false then
		slow, you = room(w, here, ahead(w.yaw))
		w.wait = you and pace > 0.5 and w.wait + dt or math.max(0, w.wait - dt)
		if w.wait > 4 then -- you stand in the door and do not move: the story goes on, he squeezes past
			w.wait, w.thin = 0, 3
			thin(w, true)
		elseif w.thin > 0 then
			w.thin -= dt
			if w.thin <= 0 then
				thin(w, false)
			end
		end
	end
	local quick = pace > 8 or o.quick
	local up, down = quick and 24 + 30 * keen or 5, quick and 30 or 5.5
	local want = pace * slow * math.clamp(1.35 - off / (0.95 + keen), 0, 1) -- far off his way he turns first, then he goes
	if not o.through then
		want = math.min(want, math.sqrt(2 * down * math.max(0, (rest > 2 and rest or math.min(rest, miss + 0.2)) - (o.slack or 0.05)))) -- on stairs the goal may lie right over his head
	end
	w.speed += math.clamp(want - w.speed, -down * 1.6 * dt, up * dt)
	w.speed = math.max(w.speed, 0)
	local go = ahead(w.yaw)
	if rest < 1.2 and not o.through and miss > 0.05 then -- the last step goes exactly there
		go = go:Lerp((pts[#pts] - here) * FLAT / miss, 1 - rest / 1.2)
		go = go.Magnitude > 0.1 and go.Unit or ahead(w.yaw)
	end
	stride(w)
	w.hum:Move(w.speed > 0.02 and go or Vector3.zero)
	if o.through and rest < math.max(0.4, w.speed * dt) or not o.through and rest < 1.5 + (o.slack or 0) and (miss < (o.slack or 0.05) + 0.06 or rest < 0.4 and w.speed < 0.25 and want < 0.3) then
		if not o.through then
			w.speed = 0
			w.hum:Move(Vector3.zero)
		end
		finish(w, true)
		return
	end
	-- does he get on? What counts is what is left of his way, not that he moves
	if rest < w.best - 0.1 then
		w.best, w.stuck = rest, 0
	elseif pace * slow > 0.6 then
		w.stuck += dt
	end
	if w.stuck > (miss < 1.6 and 1.8 or 2.4) then
		w.stuck, w.best = 0, math.huge
		w.tries += 1
		if w.tries > 3 or miss < 1.6 and rest < 3 then -- another way would end at the same corner
			w.speed = 0
			w.hum:Move(Vector3.zero)
			finish(w, false)
			return
		end
		local token = {}
		w.token = token
		task.spawn(function() -- another way from where he stands now
			local new = Walker.path(w.root.Position - FEET, w.goal)
			if new and w.token == token and w.mode == "go" then
				w.pts, w.at, w.best = new, 1, math.huge
			end
		end)
	end
end
local function lead(w, at, v, dt) -- keeps him on a line through the air, exactly. In the last frame he does not fly past the end of it
	local left = w.len - w.t
	w.root.AssemblyLinearVelocity = (left < dt and (w.to - w.root.Position) / dt or v + (at - w.root.Position) * (0.7 / dt)) + Vector3.new(0, workspace.Gravity * dt / 2, 0)
	w.root.AssemblyAngularVelocity = Vector3.zero
end
function Walker:with(o) -- for the next moment they walk together: nobody steps aside for the other one
	self.friend, self.near = o, 0.5
end
function Walker:step(dt)
	if self.held then
		return
	end
	dt = math.min(dt, 0.1)
	self.near = math.max(0, self.near - dt)
	local mode = self.mode
	if mode == "go" then
		walk(self, dt)
	elseif mode then
		if mode == "turn" then
			self.speed = math.max(0, self.speed - 14 * dt)
			stride(self)
			if steer(self, self.to, dt, self.quick) < 0.035 and math.abs(self.spin) < 0.3 then
				self.hum:Move(Vector3.zero)
				finish(self, true)
			end
			return
		end
		self.t += dt
		local T, t = self.len, math.min(self.t, self.len)
		local at, v
		if mode == "leap" then
			local d = (self.to - self.from) * FLAT / T
			at = self.from + d * t + Vector3.new(0, self.up * t - self.pull * t * t / 2, 0)
			v = d + Vector3.new(0, self.up - self.pull * t, 0)
		else
			local u, d = t / T, self.to - self.from
			at = self.from + d * (mode == "line" and u or u * u * (3 - 2 * u))
			v = d * (mode == "line" and 1 or 6 * u * (1 - u)) / T
		end
		steer(self, self.face, dt, true)
		if self.t >= T then
			fly(self, false)
			self.speed = mode == "glide" and 0 or (v * FLAT).Magnitude
			if (self.root.Position - self.to).Magnitude > 0.02 then
				self.root.CFrame = CFrame.new(self.to) * CFrame.Angles(0, self.yaw, 0)
			end
			if self.stay then
				self.yaw, self.spin = self.face, 0
				face(self, true)
				self.root.CFrame = CFrame.new(self.to) * CFrame.Angles(0, self.yaw, 0)
				self:fix()
			end
			finish(self, true)
		else
			lead(self, at, v, dt)
		end
	elseif not self.fixed and not self.root.Anchored then -- stands: slows down, then he is fixed, so that nobody pushes him and he costs nothing
		if self.speed > 0 then
			self.speed = math.max(0, self.speed - (self.speed > 6 and 30 or 9) * dt)
			stride(self)
			self.hum:Move(self.speed > 0 and ahead(self.yaw) or Vector3.zero)
		else
			self.still += dt
			if self.still > 0.6 and self.root.AssemblyLinearVelocity.Magnitude < 0.05 then
				self.root.Anchored = true
			end
		end
	end
end

return Walker
