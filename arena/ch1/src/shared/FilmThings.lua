-- THE HIT: everything of the film LIGHT that is not a person (ReplicatedStorage.FilmThings, client): the shop in its states, roll door, lamp, car, tools, chain, phone, fire.
-- Things.new(map) -> t
--   t:place(name)              day | dusk | fire | morning | ashes | room | tonight | home: the right shop stands there, the one of the map is gone (only on this client) or back
--   t:frame(shot, at, T, men, cam)  moves everything for this picture. men[who] = list of 6 CFrames (torso, head, right arm, left arm, right leg, left leg) or nil. All in the space of the shot
--   t.parts, t.cfs, t.n        what has to be moved in this picture (world), Film gives it to BulkMoveTo together with the men
--   t.seen                     what the lamps want to know: bulb, torch { at, to }, car (CFrame), carLit, phone, camera
--   t.arms                     nil or { right CFrame, left CFrame, scale, shade } of the player's own arms (world)
--   t.hood                     true: the hood of YOU is up
--   t:close()                  everything as it was
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Look = require(script.Parent:WaitForChild("FilmLook"))
local Arms = require(script.Parent:WaitForChild("Arms"))
local FilmFx = require(script.Parent:WaitForChild("FilmFx"))
local Lines = require(script.Parent:WaitForChild("Lines"))
local Fix = require(script.Parent:WaitForChild("ShotFix"))
local Core = require(script.Parent:WaitForChild("CutCore"))

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, rad, TAU = math.sin, math.cos, math.rad, 2 * math.pi
local Things = {}
Things.__index = Things
Things.SHOP, Things.ROOM = CF(18.05, 0, -60), CF(600, 0, 600)
local AWAY = CF(0, -800, 0)
local HOOK, HUNG = V(-3.4, 9.6, -5.2), 2.97 -- hook of the work lamp, how far the bulb hangs under it
local NUT = V(1.5, 3.02, -10.15) -- the nut of the engine
local ASHNUT = V(-0.75, 0.14, -6.9) -- where the chain lies in the ashes
local OPEN, HALF, SLAT = 8.6, 5.4, 0.43 -- lower edge of the roll door: open, half open; one slat
local BIGGER = 1.4 -- the car of the film against its model (owner, 30 Dec 2026: "make car bigger if u need to"): a man fits through its door. film/lab/car.py has the same number
local WHEEL = 1.08 * BIGGER

local function cl(x)
	return math.clamp(x, 0, 1)
end
local function E(t, a, b)
	local u = cl((t - a) / (b - a))
	return u * u * (3 - 2 * u)
end
local function mix(a, b, u)
	return a + (b - a) * u
end
local function toward(from, to) -- at from, +Z runs to the point
	local d = from - to
	return CFrame.lookAt(from, from + d, math.abs(d.Unit.Y) > 0.98 and Vector3.zAxis or Vector3.yAxis)
end
local function up(from, to) -- at from, +Y runs to the point
	local d = (to - from).Unit -- (never by way of the world's up: nearly upright things flipped by 90 degrees from one picture to the next)
	local side = math.abs(d.Z) < 0.95 and d:Cross(Vector3.zAxis).Unit or d:Cross(Vector3.xAxis).Unit
	return CFrame.fromMatrix(from, side, d)
end

-- ===== things that move: a list of parts with their places seen from the pivot
local function thing(inst, pivot, keep)
	local o = { parts = {}, offs = {}, on = false }
	pivot = pivot or inst:GetPivot()
	for _, p in inst:IsA("BasePart") and { inst, table.unpack(inst:GetDescendants()) } or inst:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
			table.insert(o.parts, p)
			table.insert(o.offs, pivot:ToObjectSpace(p.CFrame))
		end
	end
	if not keep then
		for _, p in o.parts do
			p.CFrame = AWAY
		end
	end
	return o
end
function Things:put(name, cf) -- in the space of the shot
	local o = self.things[name]
	if not o then
		return
	end
	o.want = self.count
	local parts, cfs, n = self.parts, self.cfs, self.n
	cf = self.space * cf
	for i, p in o.parts do
		n += 1
		parts[n], cfs[n] = p, cf * o.offs[i]
	end
	self.n = n
	o.on = true
end
local function sweep(self) -- what nobody asked for in this picture goes away, once
	for _, o in self.things do
		if o.on and o.want ~= self.count then
			o.on = false
			for _, p in o.parts do
				self.n += 1
				self.parts[self.n], self.cfs[self.n] = p, AWAY
			end
		end
	end
end

-- ===== begin
local FAR = { "House_Far_a", "House_Far_b", "House_Far_c", "House_Far_shop", "Far_a", "Far_b", "Far_c", "Far_shop", "R1_street", "L1_street" } -- the houses across the street
local function around(inst) -- middle of a thing of the map, in shop space, and how big it is
	local cf, size
	if inst:IsA("Model") then
		cf, size = inst:GetBoundingBox()
	elseif inst:IsA("BasePart") then
		cf, size = inst.CFrame, inst.Size
	else
		return nil
	end
	return Things.SHOP:PointToObjectSpace(cf.Position), math.max(size.X, size.Z)
end
function Things.new(map)
	local self = setmetatable({ parts = {}, cfs = {}, n = 0, count = 0, things = {}, seen = {}, bright = false, state = nil, space = Things.SHOP }, Things)
	self.map = map
	self.fx = FilmFx.new(Things.SHOP, Things.ROOM)
	local sets = RS:FindFirstChild("Sets")
	self.folder = Instance.new("Folder")
	self.folder.Name = "FilmStage"
	self.folder.Parent = workspace
	self.store = Instance.new("Folder") -- what is not on the stage right now
	local function take(name)
		local m = sets and sets:FindFirstChild(name)
		if not m then
			return nil
		end
		m = m:Clone()
		m.Parent = self.store
		return m
	end
	self.sets = { clean = take("ShopClean"), burnt = take("ShopBurnt"), room = take("FilmRoom") }
	for _, m in self.sets do
		m:PivotTo(m == self.sets.room and Things.ROOM or Things.SHOP)
	end
	local box = self.sets.clean and self.sets.clean:FindFirstChild("Hd_ToolBox", true)
	for _, a in box and box:GetDescendants() or {} do -- in the low sun its red was pink
		if a:IsA("SurfaceAppearance") then
			pcall(function()
				(a :: any).Color = Color3.fromRGB(168, 58, 48)
			end)
		end
	end
	-- the moving parts of both shops. Pivots stay in shop space
	local function split(shop, tag)
		if not shop then
			return
		end
		local back = Things.SHOP:Inverse()
		local slats = shop:FindFirstChild("Slats")
		for i = 1, 20 do
			local s = slats and slats:FindFirstChild("Slat" .. i)
			if s then
				self.things[tag .. "Slat" .. i] = { parts = { s }, offs = { CF() }, on = true } -- it stands there already: who does not ask for it sees it go
			end
		end
		local lamp = shop:FindFirstChild("Lamp")
		if lamp then
			self.things[tag .. "Lamp"] = thing(lamp, CF(Things.SHOP * HOOK), true)
			self.things[tag .. "Lamp"].on = true
			self.glass = self.glass or {}
			table.insert(self.glass, lamp:FindFirstChild("Glass"))
		end
	end
	split(self.sets.clean, "clean")
	split(self.sets.burnt, "burnt")
	self.letters = {}
	local sign = self.sets.clean and self.sets.clean:FindFirstChild("Sign")
	for i = 1, 11 do
		local l = sign and sign:FindFirstChild(string.format("L%02d", i))
		if l then
			table.insert(self.letters, { part = l, now = nil })
		end
	end
	-- the car: body, wheels, the door toward the shop with its window, the window toward the street
	local car = take("FilmCar")
	if car then
		car:ScaleTo(BIGGER)
		local at = car:GetPivot()
		local function piece(name, names, pivot)
			local g = Instance.new("Folder")
			g.Name = name
			for _, n in names do
				local p = car:FindFirstChild(n)
				if p then
					p.Parent = g
				end
			end
			g.Parent = self.folder
			local o = { parts = {}, offs = {}, on = false }
			for _, p in g:GetChildren() do
				table.insert(o.parts, p)
				table.insert(o.offs, (at * pivot):ToObjectSpace(p.CFrame))
				p.CFrame = AWAY
			end
			self.things[name] = o
		end
		for _, p in car:GetChildren() do -- dark glass on every side: it was black in one shot and clear in the next
			if p:IsA("BasePart") and p.Material == Enum.Material.Glass then
				p.Material, p.Transparency, p.Reflectance, p.Color = Enum.Material.SmoothPlastic, 0.3, 0.06, Color3.fromRGB(10, 12, 14)
			end
		end
		piece("carDoor", { "DoorRR", "WinRR" }, CF(V(2.75, 1.7, 0.66) * BIGGER))
		piece("carWindow", { "WinRL" }, CF())
		for _, w in { "FL", "FR", "RL", "RR" } do
			local p = car:FindFirstChild("Wheel" .. w)
			if p then
				local c = at:PointToObjectSpace(p.Position)
				piece("wheel" .. w, { "Wheel" .. w }, CF(c))
				self.things["wheel" .. w].at = c
			end
		end
		for _, n in { "HeadL", "HeadR", "TailL", "TailR" } do -- they only glow when the lamps are on
			local p = car:FindFirstChild(n)
			if p then
				self["glow" .. n] = p
			end
		end
		local body = Instance.new("Folder")
		body.Name = "carBody"
		for _, p in car:GetChildren() do
			p.Parent = body
		end
		body.Parent = self.folder
		self.things.carBody = thing(body, at)
		car:Destroy()
	end
	-- small things
	local bits = sets and sets:FindFirstChild("Bits")
	for _, b in bits and bits:GetChildren() or {} do
		local c = b:Clone()
		c.Parent = self.folder
		self.things[b.Name] = thing(c)
	end
	if self.things.Strand then -- a chain has two sides
		local c = bits.Strand:Clone()
		c.Parent = self.folder
		self.things.Strand2 = thing(c)
	end
	if self.things.Can then
		local c = bits.Can:Clone()
		c.Parent = self.folder
		self.things.Can2 = thing(c)
	end
	local near = self.folder:FindFirstChild("PhoneNear") -- the words on his phone stand in LIGHT_Data like all others
	local gui = near and near:FindFirstChild("Gui", true)
	if gui then
		local d = require(RS:WaitForChild("Missions"):WaitForChild("LIGHT_Data")).phone
		gui.Who.Text, gui.Clock.Text, gui.One.Text.Text, gui.Two.Text.Text = d.who, d.clock, Lines.phone(d.one).text, Lines.phone(d.two).text
		self.gui, self.words = gui, d
	end
	-- the gold gun of the boss and the shell it leaves
	local gold = RS:FindFirstChild("Guns") and RS.Guns:FindFirstChild("DesertEagle357_Gold")
	if gold then
		local g = gold:Clone()
		for _, x in g:GetDescendants() do
			if x:IsA("JointInstance") or x:IsA("WeldConstraint") or x:IsA("BaseScript") then
				x:Destroy()
			end
		end
		g.Parent = self.folder
		self.things.Gold = thing(g)
	end
	local brass = Instance.new("Model")
	for _, p in { { "Case", 0.25, 0.125, 0.02, Color3.fromRGB(158, 112, 44) }, { "Neck", 0.05, 0.112, 0.145, Color3.fromRGB(146, 100, 40) }, { "Groove", 0.03, 0.105, -0.115, Color3.fromRGB(74, 48, 20) }, { "Rim", 0.026, 0.14, -0.14, Color3.fromRGB(168, 122, 52) }, { "Primer", 0.004, 0.05, -0.1535, Color3.fromRGB(150, 146, 136) }, { "Mouth", 0.004, 0.09, 0.1705, Color3.fromRGB(14, 11, 8) } } do
		local c = Instance.new("Part")
		c.Name, c.Shape, c.Size, c.Color, c.Material, c.Reflectance = p[1], Enum.PartType.Cylinder, V(p[2], p[3], p[3]), p[5], p[1] == "Mouth" and Enum.Material.SmoothPlastic or Enum.Material.Metal, p[1] == "Mouth" and 0 or 0.22
		c.TopSurface, c.BottomSurface, c.CFrame, c.Parent = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth, CF(p[4], 0, 0), brass
	end
	brass.WorldPivot, brass.Parent = CF(), self.folder
	self.things.Shell = thing(brass, CF())
	-- what of the map stands where the film builds its own shop, and the houses that would keep the low sun away
	self.shop, self.far = {}, {}
	if map then
		local whole = map:FindFirstChild("MarcoShop", true)
		if whole then
			table.insert(self.shop, whole)
		else
			for _, folder in { "Houses", "Things", "Buildings", "Props", "Ground", "Moving" } do
				for _, inst in map:FindFirstChild(folder) and map[folder]:GetChildren() or {} do
					local c, size = around(inst)
					if c and size < 30 and c.X > -9 and c.X < 13 and c.Z > -28 and c.Z < 8.4 and (c.Y > 0.05 or c.Z < -1) then
						table.insert(self.shop, inst)
					end
				end
			end
		end
		local houses = map:FindFirstChild("Houses")
		for _, name in FAR do
			for _, p in houses and houses:FindFirstChild(name) and houses[name]:GetDescendants() or {} do
				if p:IsA("BasePart") then
					table.insert(self.far, p)
				end
			end
		end
		for _, p in map:FindFirstChild("Buildings") and map.Buildings:GetChildren() or {} do -- the bodies of the houses
			if p:IsA("BasePart") and p.Position.Z > -20 then
				table.insert(self.far, p)
			end
		end
		self.nightly = {} -- candles and the lamp of tonight, on the spot of our shop: only out of sight, the look of the map goes on counting them
		local lights = map:FindFirstChild("Lights")
		for _, inst in lights and lights:GetChildren() or {} do
			local c = around(inst)
			if c and c.X > -9 and c.X < 13 and c.Z > -28 and c.Z < 6 then
				local id = inst:GetAttribute("Id")
				if type(id) == "string" then
					local flag = "F_broke_" .. id
					table.insert(self.nightly, { flag, c.Z < -1, { map:GetAttribute(flag) } })
				end
				for _, x in inst:GetDescendants() do
					if x:IsA("BasePart") or x:IsA("ParticleEmitter") or x:IsA("Beam") then
						table.insert(self.nightly, { x, c.Z < -1 })
					end
				end
			end
		end
		self.works = {} -- the road works and the covered car were not there yet on that day: the black car needs the lane
		for _, x in map:GetDescendants() do
			if (x.Name == "RoadWorks" or x.Name == "CoveredCar") and x:IsA("Model") then
				table.insert(self.works, { x, x.Parent })
			end
		end
		self.panes = {} -- windows and signs that shine by themselves. By day nobody has the light on
		for _, p in map:GetDescendants() do
			if p:IsA("BasePart") and p.Material == Enum.Material.Neon and p.Transparency < 1 and not (lights and p:IsDescendantOf(lights)) then
				table.insert(self.panes, { p, p.Color })
			end
		end
	end
	return self
end

-- ===== day and night: the map is a night map. By day the sky of the engine, no lamp of the street burns, no window
local SKY = { "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp" }
local PANE = Color3.fromRGB(34, 40, 46)
local function daylight(self, on)
	if (self.bright or false) == on or not self.map then -- never lit yet = nothing to undo (a film that was only warmed)
		return
	end
	self.bright = on
	if on then
		self.power = { self.map:GetAttribute("F_dark_all") } -- only on this client
		self.map:SetAttribute("F_dark_all", true)
	else
		self.map:SetAttribute("F_dark_all", self.power[1])
	end
	local air = workspace:FindFirstChild("LookFx") -- the steam of the street is made for the night: by day it was a white spot on the houses (his video, 30 Dec 2026)
	air = air and air:FindFirstChild("Anchor")
	for _, e in air and air:GetDescendants() or {} do
		if e:IsA("ParticleEmitter") then
			e.LocalTransparencyModifier = on and 1 or 0
		end
	end
	for _, w in self.panes do
		w[1].Material = on and Enum.Material.Glass or Enum.Material.Neon
		w[1].Color = on and PANE or w[2]
	end
	local sky = on and Lighting:FindFirstChildOfClass("Sky") or self.sky and self.sky.of
	if sky and on then
		local plain = Instance.new("Sky")
		self.sky = { of = sky, body = sky.CelestialBodiesShown }
		for _, k in SKY do
			self.sky[k] = sky[k]
			sky[k] = plain[k]
		end
		sky.CelestialBodiesShown = true
	elseif sky then
		for _, k in SKY do
			sky[k] = self.sky[k]
		end
		sky.CelestialBodiesShown = self.sky.body
		self.sky = nil
	end
end
local function nightly(self, front, inside) -- seen in front of the door, seen in the shop
	for _, r in self.nightly or {} do
		local x, seen = r[1], if r[2] then inside else front
		if type(x) == "string" then -- the lamp itself: broken for as long as the film stands there, only on this client
			self.map:SetAttribute(x, if seen then r[3][1] else true)
		elseif x:IsA("BasePart") then
			x.LocalTransparencyModifier = seen and 0 or 1
		elseif not seen and x.Enabled then
			x.Enabled = false
			x:SetAttribute("FilmOff", true)
		elseif seen and x:GetAttribute("FilmOff") then
			x.Enabled = true
			x:SetAttribute("FilmOff", nil)
		end
	end
end

-- ===== the shop changes: all in one picture
local PLACES = { day = "clean", dusk = "clean", fire = "clean", morning = "burnt", ashes = "burnt", room = "room", home = "burnt" }
local GONE = { fire = { "Cart", "Lamp", "Radio" }, morning = { "Boards", "Candles", "Lock", "Lamp" }, ashes = { "Boards", "Candles", "Lock", "Lamp" }, home = { "Lock", "Candles" } }
local function hide(self, on)
	if on and not self.taken then
		self.taken = {}
		for _, inst in self.shop do
			table.insert(self.taken, { inst, inst.Parent })
			inst.Parent = nil
		end
	elseif not on and self.taken then
		for _, r in self.taken do
			pcall(function()
				r[1].Parent = r[2]
			end)
		end
		self.taken = nil
	end
end
function Things:place(name)
	if self.state == name then
		return
	end
	self.state = name
	local want = PLACES[name]
	self.space = want == "room" and Things.ROOM or Things.SHOP
	for k, m in self.sets do
		m.Parent = k == want and self.folder or self.store
	end
	hide(self, want == "clean" or want == "burnt")
	daylight(self, name == "day" or name == "morning" or name == "ashes")
	nightly(self, want == nil or name == "home", want == nil)
	self.fx:place(name, self.sets[want])
	for _, w in self.works or {} do
		w[1].Parent = name ~= "day" and w[2] or nil
	end
	for _, child in self.gone or {} do
		child[1].Parent = child[2]
	end
	self.gone = {}
	for _, n in GONE[name] or {} do
		local c = self.sets[want] and self.sets[want]:FindFirstChild(n)
		if c then
			table.insert(self.gone, { c, c.Parent })
			c.Parent = nil
		end
	end
	local shade = name ~= "day"
	if self.shade ~= shade then
		self.shade = shade
		for _, p in self.far do
			if not shade then
				p:SetAttribute("Shade", p.CastShadow)
				p.CastShadow = false
			elseif p:GetAttribute("Shade") ~= nil then
				p.CastShadow = p:GetAttribute("Shade")
				p:SetAttribute("Shade", nil)
			end
		end
	end
end

-- ===== pieces that several shots need
local ORDER = { 6, 1, 8, 3, 11, 7, 2, 10 } -- the letters die one after the other, last the O of MARCO
local COLD, WARM = Color3.fromRGB(70, 66, 60), Color3.fromRGB(255, 226, 170)
local function letters(self, id, t, T)
	local on = id == "S17" or self.state == "dusk" or self.state == "fire"
	for i, l in self.letters do
		local v = on and 1 or 0
		if on and id ~= "S17" and self.state ~= "dusk" then
			if i == 4 or i == 9 then
				v = 0
			elseif i == 8 then
				v = (sin(T * 23) + sin(T * 7.1) > 0.2) and 1 or 0.25
			end
			if id == "S22" then
				local n = i == 5 and 9 or table.find(ORDER, i)
				if n and t > 2.16 + (n - 1) * 0.15875 then
					v = 0
				end
			end
		end
		if l.now ~= v then
			l.now = v
			local s = l.part:FindFirstChildOfClass("SurfaceAppearance")
			if v > 0 and s then -- a letter that burns has no picture of painted steel
				l.kept, l.picture = s, l.part.TextureID
				s.Parent, l.part.TextureID = nil, ""
			elseif v == 0 and l.kept then
				l.kept.Parent, l.part.TextureID = l.part, l.picture
				l.kept = nil
			end
			l.part.Material = v > 0 and Enum.Material.Neon or Enum.Material.Metal
			l.part.Color = v > 0 and COLD:Lerp(WARM, v) or self.state == "day" and Color3.new(1, 1, 1) or COLD
		end
	end
end
local function door(self, edge, bent) -- the roll door: edge = its lower end
	local tag = PLACES[self.state] == "burnt" and "burnt" or "clean"
	for i = 1, 20 do
		local y = edge + 0.215 + (i - 1) * SLAT
		local cf = CF(0, y, -0.75)
		if bent and (i == 1 or i == 2 or i == 4) then -- three slats are out of their rails
			cf = CF(0, y - 0.1, -0.63) * A(0, 0, rad(i == 1 and 1.6 or i == 2 and -1 or 0.9))
		end
		if y < OPEN + 0.25 then
			self:put(tag .. "Slat" .. i, cf)
		end
	end
end
local function lamp(self, T, burnt)
	local cf = CF(HOOK) * A(0, 0, rad(Look.swing(T)))
	self:put(burnt and "burntLamp" or "cleanLamp", cf)
	self.seen.bulb = cf * V(0, -HUNG, 0)
end
local function glow(self, cf, lit) -- its lamps
	self.seen.car, self.seen.carLit = cf, lit
	if self.lit ~= lit then
		self.lit = lit
		for _, n in { "HeadL", "HeadR", "TailL", "TailR" } do
			local p = self["glow" .. n]
			if p then
				local tail = string.sub(n, 1, 4) == "Tail"
				p.Material = lit and Enum.Material.Neon or Enum.Material.SmoothPlastic
				p.Color = lit and (tail and Color3.fromRGB(255, 40, 24) or Color3.fromRGB(255, 240, 214)) or Color3.new(1, 1, 1)
				local s = p:FindFirstChildOfClass("SurfaceAppearance") or self["skin" .. n]
				if s then
					self["skin" .. n] = s
					s.Parent = not lit and p or nil
				end
			end
		end
	end
end
local function car(self, cf, turn, doorAngle, windowDown, lit) -- turn = how far the wheels have turned (radians)
	self:put("carBody", cf)
	self:put("carDoor", cf * CF(V(2.75, 1.7, 0.66) * BIGGER) * A(0, rad(doorAngle or 0), 0))
	self:put("carWindow", cf * CF(0, -0.95 * (windowDown or 0), 0))
	for _, w in { "FL", "FR", "RL", "RR" } do
		local o = self.things["wheel" .. w]
		if o then
			self:put("wheel" .. w, cf * CF(o.at) * A(turn, 0, 0))
		end
	end
	glow(self, cf, lit)
end
local six = {}
local function ride(self, shot, t, lit) -- the car as it was animated in Blender: body, door, four wheels
	local track = self.acting and self.acting[shot] and self.acting[shot].car
	if not (track and Core.pose(track, math.clamp(t, 0, (#track.frames - 1) / 30), six)) then
		return
	end
	self:put("carBody", six[1])
	self:put("carWindow", six[1])
	self:put("carDoor", six[2])
	glow(self, six[1], lit)
	for i, w in { "FL", "FR", "RL", "RR" } do
		self:put("wheel" .. w, six[i + 2])
	end
end
local function stands(self) -- it waits at the curb
	ride(self, "OUT", 0, false)
end
local NOSE = A(0, rad(90), 0) -- the car looks to -x
local function parked(self, x)
	return CF(x, 0, 10.2) * NOSE
end
local function nut(self, at, turn) -- the brass nut on its chain, flat to +z
	self:put("Nut", CF(at) * (turn or CF()))
end
local function strand(self, name, from, to) -- half a chain, exactly as long as from here to there (it was always 1.4 long: its ends stood up beside his cheeks and came out of Vargo's arm, video of 30 Dec 2026)
	local o = self.things[name]
	if not o then
		return
	end
	if not o.size then
		o.size, o.base = {}, table.clone(o.offs)
		for i, p in o.parts do
			o.size[i] = p.Size
		end
	end
	local k = math.clamp((to - from).Magnitude / 1.41, 0.08, 1)
	if math.abs(k - (o.k or 1)) > 0.01 then
		o.k = k
		local w = math.clamp(math.sqrt(k), 0.6, 1)
		for i, p in o.parts do
			p.Size = o.size[i] * V(w, k, w)
			o.offs[i] = CF(o.base[i].Position * V(w, k, w)) * o.base[i].Rotation
		end
	end
	self:put(name, up(from, to))
end
local function pendant(self, m, sway) -- hangs out of his collar. Bent over, it swings free in front of him
	if not m then
		return nil
	end
	local T = m[1]
	local bend = math.max(0, T.ZVector.Y)
	local lies = T * V((sway or 0) * 0.5, 0.33, -0.6) -- upright or leaning back it lies on his chest, bent over it hangs free
	local hangs = T * V(0, 0.95, -0.55) + V(sway or 0, -0.62 - 0.1 * bend, 0)
	local p = mix(lies, hangs, cl(bend * 6))
	strand(self, "Strand", p, T * V(0.3, 0.97, -0.535))
	strand(self, "Strand2", p, T * V(-0.3, 0.97, -0.535))
	nut(self, p - V(0, 0.12, 0), CFrame.lookAt(Vector3.zero, (T.LookVector * V(1, 0, 1)).Unit))
	return p
end
local function hand(m, side) -- the end of an arm
	local arm = m[side == "r" and 3 or 4]
	return arm * V(0, -1, 0)
end
local function wrench(self, jaw, to)
	self:put("Wrench", toward(jaw, to))
end
local function own(self, cam, aim, o) -- his own arm with the torch, exactly like in the game. aim = where the light goes
	o = o or {}
	local home, turn = o.hand or V(0.6, -0.62, -1.5), self.lookTurn
	local H, grip, dir
	local at = home
	for _ = 1, 2 do -- the light goes there because his hand goes there (owner, 29 Dec 2026: "if u move the hand the light should move with it, not the light without the hand")
		H = cam * at
		grip = H + cam:VectorToWorldSpace(V(-0.01, 0.2, 0.06))
		dir = (aim - grip).Unit
		if turn then -- the player may move the light a little
			dir = (CFrame.lookAt(Vector3.zero, dir) * turn).LookVector
		end
		local seen = cam:VectorToObjectSpace(dir)
		at = home + V(math.clamp(seen.X, -0.6, 0.6) * 0.95, math.clamp(seen.Y, -0.6, 0.6) * 0.7, 0)
	end
	local seen = cam:VectorToObjectSpace(dir)
	local back = cam:VectorToWorldSpace(CFrame.Angles(seen.Y * 0.5, -seen.X * 0.8, 0) * V(0.42, -0.95, 1.15)) -- and his arm turns with it
	self.arms = { right = self.space * Arms.world(cam, H, H + back, 1, -18), shade = o.shade }
	local cf = CFrame.lookAt(grip, grip + dir)
	self:put("Torch", cf)
	self.seen.torch = o.off and nil or { at = cf * V(0, 0, -0.36), to = cf * V(0, 0, -10) }
	return cf * V(0, 0, -0.36)
end
local function path(t, list) -- { { second, point } ... } with soft stops
	local i = 1
	while i < #list and list[i + 1][1] <= t do
		i += 1
	end
	local a, b = list[i], list[i + 1]
	return b and mix(a[2], b[2], E(t, a[1], b[1])) or a[2]
end
local function flat(self, name, at, yaw) -- lies on something
	self:put(name, CF(at) * A(0, rad(yaw or 0), 0))
end
local CART = 3.07 -- top of the red cart
local function onCart(self, env, away) -- what lies on the cart: his knife, the keys, the envelope
	self:put(not away and "Knife" or "none", CF(-3.1, CART + 0.05, -5.12) * A(0, rad(8), 0) * A(0, 0, rad(-90)) * A(rad(0), rad(90), 0))
	flat(self, "Keys", V(-3.35, CART, -3.72), 70)
	flat(self, "Cap", V(-2.45, CART + 0.06, -4.1), -14) -- his red cap with the black thumb on the peak. The spy will wear it
	if env then
		flat(self, "Envelope", V(env, CART, -4.5), 186) -- FRI can be read from where we look
	end
end

-- ===== every shot: t = seconds in it, T = film second
local SHOT = {}
function SHOT.S02(self, t, T, men, cam)
	door(self, HALF)
	lamp(self, T)
	onCart(self)
	local m = men.marco
	local w = t < 1.38 and t or t + 1.5 -- the second of the first cut, his work and the light were staged in it
	local sway = 0.12 * sin(w * 2.9)
	local p = m and pendant(self, m, sway) or NUT
	local head = m and m[2].Position or NUT
	local aim = mix(V(4.2, 2.9, -9.2), NUT, E(w, 0.35, 0.85))
	aim = mix(aim, p - V(0, 0.12, 0), E(w, 2.9, 3.5))
	aim = mix(aim, head + V(-0.3, 0.1, -0.4), E(w, 4.2, 4.8))
	aim = mix(aim, NUT, E(w, 7.3, 7.9))
	if m then
		wrench(self, NUT, hand(m, "r") + V(0.05, -0.02, -0.05))
	end
	own(self, cam, aim)
end
function SHOT.S03(self, t, T, men, cam)
	door(self, HALF)
	lamp(self, T)
	local m = men.marco
	pendant(self, m, 0.14 * sin(t * 2.9))
	local x = 13 - 9 * E(t, 2.8, 5)
	car(self, parked(self, x), -x / WHEEL, 0, 0, false)
	local cut = V(1, 3.05, -9.9)
	local at = mix(mix(cut + V(0.1, -0.12, 0.1), cut + V(-0.25, 0.4, 0.35), E(t, 0.55, 0.75)), V(0.3, 3.27, -9.72), E(t, 1.2, 1.8))
	local q = E(t, 1.2, 1.7)
	self:put("Knife", CF(at) * A(0, rad(70 - 6 * q), 0) * A(rad(14 * (1 - q)), 0, 0) * A(0, 0, rad(-35 - 55 * q)) * A(rad(-90), 0, 0))
	onCart(self, nil, true)
	self.seen.torch = { at = V(-0.95, 3.7, -11.9), to = m and m[2].Position or NUT } -- you still hold it, beside the camera
end
function SHOT.S04(self, t, T)
	door(self, HALF)
	lamp(self, T)
	onCart(self)
	local x = Fix.stop4(t)
	car(self, parked(self, x), -x / WHEEL, Fix.HOLD * E(t, 1.2, 1.8), 0, false)
end
function SHOT.S05(self, t, T, men, cam)
	door(self, HALF)
	lamp(self, T)
	onCart(self)
	car(self, parked(self, -0.5), 0, 62 * (1 - E(t, 0.75, 1)), 0, false)
	local m = men.marco
	pendant(self, m, 0)
	local down = E(t, 1.35, 2)
	own(self, cam, (m and m[2].Position or cam * V(0, 0, -4)) - V(0, 2.2 * down, 0), { hand = V(0.6 - 0.05 * down, -0.62 - 1.1 * down, -1.5), off = t >= 1.1 })
end
function SHOT.S06(self, t, T)
	door(self, HALF + (OPEN - HALF) * (1 - (1 - cl((t - 0.7) / 0.42)) ^ 2) + (t > 1.12 and t < 1.37 and 0.04 * sin((t - 1.12) * TAU * 9) * (1.37 - t) / 0.25 or 0))
	lamp(self, T)
	onCart(self)
	stands(self)
end
local function talk(self, T, men, env) -- the shop during the talk at the cart
	door(self, OPEN)
	lamp(self, T)
	onCart(self, env)
	stands(self)
	pendant(self, men.marco, 0)
end
function SHOT.S07(self, _, T, men)
	talk(self, T, men)
end
function SHOT.S08(self, t, T, men)
	talk(self, T, men)
	local v = men.vargo
	local x = v and t < 0.75 and hand(v, "l").X + 0.5 or -4
	flat(self, "Envelope", V(x, CART + (t < 0.75 and v and math.max(0, hand(v, "l").Y - 3.35) or 0), -4.5), 186)
end
function SHOT.S09(self, _, T, men)
	talk(self, T, men, -4)
	local m = men.marco
	if m then -- the rag between his hands
		local a, b = hand(m, "r"), hand(m, "l")
		self:put("Rag", CF((a + b) / 2) * A(0, rad(20), rad(30)))
	end
end
function SHOT.S10(self, t, T, men)
	local x = -3.3
	if men.marco then -- the wrench comes out of his fist, its jaw pushes the envelope over the steel
		local H = hand(men.marco, "r")
		local to = V(-4.7, H.Y, -4.55) - H
		local down = H.Y - (CART + 0.1)
		local jaw = H + to.Unit * math.sqrt(math.max(0.2, 1.62 ^ 2 - down ^ 2)) - V(0, down, 0)
		x = math.min(x, jaw.X - 0.42)
		wrench(self, jaw, H)
	end
	talk(self, T, men, x)
end
function SHOT.S11(self, _, T, men)
	talk(self, T, men, -4.15)
end
SHOT.S12 = SHOT.S11
function SHOT.S13(self, t, T, men) -- one finger lifts the nut from his chest, it rests, it slides off
	door(self, OPEN)
	lamp(self, T)
	stands(self)
	local m = men.marco
	if not m then
		return
	end
	local C = m[1]
	local rest, high = C * V(0, 0.33, -0.62), C * V(0, 0.52, -0.92)
	local fall = cl((t - 2.2) / 0.12)
	local q = E(t, 0.75, 1.3) * (1 - fall * fall)
	local after = t > 2.32 and math.exp(-(t - 2.32) * 5) * sin((t - 2.32) * 22) * 0.05 or 0
	local at = mix(rest, high, q) + C.LookVector * after
	local u = V(-0.86, -0.24, 0.42).Unit -- his arm comes from there, the open side of the hand is up
	local n = (Vector3.yAxis - u * u.Y).Unit
	local flat = CFrame.lookAt(Vector3.zero, n, -u)
	local turn = CFrame.lookAt(Vector3.zero, C.LookVector):Lerp(flat, q)
	local ring = at + mix(V(0, 0.12, 0), -u * 0.13, q) -- where the chain goes through
	strand(self, "Strand", ring, C * V(0.3, 0.97, -0.535))
	strand(self, "Strand2", ring, C * V(-0.3, 0.97, -0.535))
	nut(self, at, turn)
	local under = u * mix(0.12, -0.2, q) - n * (0.235 + mix(0.15, 0.05, q)) -- the nut lies in his hand
	local low = V(-1.9, 2.6, -5.7)
	local tip = t < 2.2 and mix(low, at + under, E(t, 0, 0.72)) or mix(high + under, low, E(t, 2.2, 2.9))
	self:put("HandNear", toward(tip, tip + u))
end
SHOT.S14 = SHOT.S11
function SHOT.S15(self, t, T, men)
	door(self, OPEN)
	lamp(self, T)
	onCart(self, -4.15)
	ride(self, "OUT", Fix.back(t), t > 4.7) -- the same way back in, he pulls the door shut himself
end
function SHOT.S16(self, t, T, men, cam)
	door(self, OPEN)
	lamp(self, T)
	onCart(self, -4.15)
	local w = t < 2.5 and t or t + 0.5
	local m = men.marco
	pendant(self, m, 0.05 * sin(w * 2.9))
	if m then
		wrench(self, NUT, w < 2.4 and hand(m, "r") or V(NUT.X - 0.4, NUT.Y + 0.4, NUT.Z + 1))
	end
	own(self, cam, mix(NUT, V(0.9, 2.9, -9.4), E(w, 4.6, 5.2)))
end
function SHOT.S17(self, t, T, men)
	door(self, OPEN - 4.1 * E(t, 2.4, 3.6))
	lamp(self, 0)
	onCart(self)
	pendant(self, men.marco, 0)
end
function SHOT.S18(self)
	door(self, 4.5)
end
function SHOT.S19(self, t)
	door(self, 4.5)
	local f = cl((t - 0.75) / 0.28) ^ 2
	self:put("Bag", CF(mix(V(9.9, 2.1, 26.2), V(9.9, -0.18, 26.2), f)) * A(0, rad(25), 0) * A(0, 0, rad(72 * f)))
	if t > 1.05 then
		local q = 1 - (1 - cl((t - 1.05) / 1.2)) ^ 2
		self:put("Can", CF(mix(V(9.8, -0.36, 26), V(9.1, -0.36, 24), q)) * A(0, rad(60), 0) * A(-q * 8.5, 0, 0))
		self:put("Can2", CF(mix(V(9.8, -0.36, 26), V(10.2, -0.36, 22.8), q)) * A(0, rad(-10), 0) * A(-q * 12, 0, 0))
	end
end
function SHOT.S20(self, t)
	door(self, 4.5)
	local x = 8.5 - 5.6 * t
	car(self, CF(x, -0.6, 25.4) * NOSE, -x / WHEEL, 0, 1 - E(t, 1.6, 2.8), true)
end
function SHOT.S21(self, t)
	door(self, 4.5)
	local x = -26 - 13 * t
	car(self, CF(x, -0.6, 22) * NOSE, -x / WHEEL, 0, 0, true)
end
SHOT.S22 = SHOT.S18
function SHOT.S23(self)
	door(self, 4.5, true)
end
local WAY = { { 0, V(2.4, 2.9, -8.8) }, { 1.4, V(-3.7, 0.03, -4.7) }, { 2.2, V(-3.1, 0.03, -4.2) }, { 3.2, V(-0.7, 0.1, -7.2) }, { 4.2, V(1.5, 0.1, -7.8) }, { 5.2, ASHNUT }, { 9, ASHNUT } }
function SHOT.S24(self, t, _, _, cam)
	door(self, 4.5, true)
	local w = t + 0.4 * E(t, 2.2, 2.6) -- (it was a jump: the light was somewhere else from one picture to the next)
	local shake = 0.12 * (1 - E(w, 4.9, 5.6)) -- his hand trembles until he hears the words
	own(self, cam, path(w, WAY) + V(shake * sin(w * TAU * 4.3), 0, shake * sin(w * TAU * 5.2)), { shade = 0.5 })
	self:put("ChainLying", CF(ASHNUT))
end
function SHOT.S25(self, t)
	door(self, 4.5, true)
	local y = 0.75 + 1.15 * E(t, 0.9, 2.4)
	local H = V(-1.15, y + 0.25, -6.55)
	local S = H + V(-1.2, 1.35, 1.4)
	self.arms = { right = self.space * Arms.block(H, S, 1.5, 0), scale = 1.5, shade = 0.55 }
	local p = H + (H - S).Unit * 0.05 + V(0.1, -0.35, 0)
	local sway = 0.1 * sin(t * 4.4) * E(t, 0.9, 1.4)
	local n = p + V(sway, -0.62 * E(t, 0.5, 1.4) - 0.1, 0)
	self:put("Strand", up(n, p + V(0.13, 0.1, 0)))
	self:put("Strand2", up(n, p + V(-0.13, 0.1, 0)))
	nut(self, n - V(0, 0.12, 0), A(0, rad(40) * sin(t * 2), 0))
	self.seen.torch = t < 3.45 and { at = V(-1.9, 3.2, -3.2), to = n } or nil
end
local TABLE = V(2.2, 2.06, -2.6) -- top of the small table beside the bed
local function bedside(self, phoneOn)
	flat(self, "Cup", TABLE + V(-0.42, 0, -0.42) + (phoneOn and V(sin(phoneOn * 190) * 0.006, 0, 0) or Vector3.zero), 30)
	self:put("Phone", CF(TABLE + V(0.1, 0, 0.25)) * A(0, rad(14) + (phoneOn and sin(phoneOn * 190) * 0.004 or 0), 0))
	self.seen.phone = TABLE + V(0.1, 0.42, 0.25)
end
local function message(self, t, clock) -- what stands on the glass at second t of the talk
	local gui = self.gui
	if not gui then
		return
	end
	local two, dots = t >= 3.9, t >= 2.5 and t < 3.9
	if self.said ~= (two and 3 or dots and 2 or t >= 0.5 and 1 or 0) then
		self.said = two and 3 or dots and 2 or t >= 0.5 and 1 or 0
		gui.One.Visible, gui.Two.Visible, gui.Dots.Visible = self.said >= 1, two, dots
		gui.Clock.Text = clock or self.words.clock
	end
	if dots then
		for i = 1, 3 do
			gui.Dots["Dot" .. i].BackgroundTransparency = 0.15 + 0.6 * (0.5 - 0.5 * sin(t * 7 - i * 0.9))
		end
	end
end
function SHOT.S26(self, t, _, men)
	bedside(self, t > 3.9 and t or nil)
	local y = men.you
	if y then -- the gold shell between his fingers, he turns it over and over until the phone wakes up
		local arm = y[3]
		self:put("Shell", CF(arm * V(0, -1.07, -0.12)) * A(0, rad(20), rad(70 + 40 * sin(math.min(t, 3.9) * 2.1))))
	end
end
local HP = V(0, -0.17, -1.95) -- the whole message is in the picture
function SHOT.S28(self, t, _, _, cam)
	local breath = 0.004 * sin(TAU * 0.25 * t)
	local grip = 0.02 * (E(t, 5.6, 5.75) - 0.6 * E(t, 5.75, 5.9))
	local P = cam * CF(HP + V(0, breath, grip)) * A(rad(-6), 0, 0)
	self:put("PhoneNear", P)
	message(self, t)
	local E0 = P * V(-0.42 + grip * 0.4, 0.08, -0.22)
	self.arms = { left = self.space * Arms.world(cam, E0, E0 + cam:VectorToWorldSpace(V(-0.55, -1, 0.75)), 1, 18) }
	self.seen.phone = cam * V(0, 0.1, -0.9)
end
function SHOT.S29(self, t)
	bedside(self)
	if t >= 2.4 then
		self.seen.phone = nil
	end
	self.hood = t >= 2.1
	flat(self, "Shell", TABLE + V(0.42, 0.07, -0.1), 40)
end
function SHOT.S30(self, _, _, men, cam)
	self.hood = true
	local y = men.you
	if y then
		self:put("Phone", CF(-5.25, 3.55, 6.7) * A(0, rad(169), 0) * A(rad(55), 0, 0))
		self.seen.phone = V(-5.2, 3.9, 6.9)
	else -- his own eyes now: arm and phone where the game goes on with them
		local P = cam * CF(-0.42, -0.10, -1.55) * A(rad(-6), rad(4), 0)
		self:put("PhoneNear", P)
		message(self, 9, self.words and self.words.later)
		local E0 = P * V(-0.42, -0.45, -0.22)
		self.arms = { left = self.space * Arms.world(cam, E0, E0 + cam:VectorToWorldSpace(V(-0.55, -1, 0.75)), 1, 18) }
		self.seen.phone = cam * V(-0.42, 0, -1.05)
	end
end
function SHOT.HOME(self, t) -- picture 5: his door is open again, the lamp swings, somebody stands in the light. The same place, another brother
	self.hood = true
	door(self, 7)
	lamp(self, Look.swingFrom + 4 + t, true)
end

-- for the shots of Payback: the same pieces
Things.kit = { strand = strand, ride = ride, stands = stands, E = E, cl = cl, mix = mix, up = up, toward = toward, door = door, lamp = lamp, car = car, parked = parked, nut = nut, pendant = pendant, onCart = onCart, flat = flat, own = own, OPEN = OPEN, HALF = HALF, WHEEL = WHEEL }
function Things:frame(shot, t, T, men, cam)
	self.count += 1
	self.n = 0
	self.arms, self.hood = nil, false
	table.clear(self.seen)
	self.seen.camera = cam
	self.seen.car = CF(0, -400, 0)
	self.seen.bulb = HOOK - V(0, HUNG, 0)
	local f = SHOT[shot.id]
	if shot.things then
		shot.things(Things.kit, self, t, T, men, cam)
	elseif f then
		f(self, t, T, men, cam)
	end
	letters(self, shot.id, t, T)
	self.fx:frame(T, self.seen)
	if self.glass then
		local burning = (self.state == "day" and not (shot.id == "S15" and t >= 0.45)) or self.state == "dusk" or self.state == "home"
		if self.burning ~= burning then
			self.burning = burning
			for _, g in self.glass do
				g.Material = burning and Enum.Material.Neon or Enum.Material.Glass
				g.Color = burning and Color3.fromRGB(255, 214, 160) or Color3.fromRGB(60, 58, 54)
			end
		end
	end
	sweep(self)
	for i = #self.parts, self.n + 1, -1 do
		self.parts[i], self.cfs[i] = nil, nil
	end
end

function Things:close()
	self:place("tonight")
	self.fx:close()
	self.folder:Destroy()
	self.store:Destroy()
	for _, m in self.sets do
		m:Destroy()
	end
	table.clear(self.things)
end

return Things
