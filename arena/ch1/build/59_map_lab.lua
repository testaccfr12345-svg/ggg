-- Map_Lab and Map_LabB: grey test ground of the mission LAB (only with --dev). Every kind of thing that Props, Drive and the director know stands here once: also an example for map builders.
-- You start at z 50 and look to -z. Yard z 60 .. 20, room z 20 .. -10 behind a door, back yard z -10 .. -55 behind a shutter, lane for the van at x 34.
local V, CF = Vector3.new, CFrame.new
local GREY, WALL, DARK = { "Concrete", "", { 118, 120, 122 } }, { "Concrete", "", { 92, 96, 100 } }, { "Metal", "", { 52, 55, 58 } }

local function lab(name)
	local M = K.map(name)
	for _, n in { "Moving", "Marks", "Areas", "Uses", "Paths" } do
		M.F[n] = K.new("Folder", M.map, { Name = n })
	end
	-- a mark: its lower side stands on the ground, it looks along -Z
	function M:mark(n, x, y, z, lx, lz, attr)
		local p = self:part(V(1, 0.4, 1), CFrame.lookAt(V(x, y + 0.2, z), V(lx or x, y + 0.2, lz or z - 5)), { 255, 200, 60 }, "Neon", "Marks", { Name = n, Transparency = 1, CanCollide = false, CanQuery = false })
		for k, v in attr or {} do
			p:SetAttribute(k, v)
		end
		return p
	end
	function M:area(n, x0, x1, z0, z1, y0, y1)
		return self:part(V(x1 - x0, (y1 or 9) - (y0 or 0), z1 - z0), V((x0 + x1) / 2, ((y0 or 0) + (y1 or 9)) / 2, (z0 + z1) / 2), { 80, 200, 120 }, "ForceField", "Areas", { Name = n, Transparency = 1, CanCollide = false, CanQuery = false })
	end
	function M:use(n, at, attr)
		local p = self:part(V(0.4, 0.4, 0.4), at, { 230, 90, 60 }, "Neon", "Uses", { Name = n, Transparency = 1, CanCollide = false, CanQuery = false })
		for k, v in attr do
			p:SetAttribute(k, v)
		end
		return p
	end
	function M:thing(n, attr, folder) -- a Model whose parts come afterwards
		local m = K.new("Model", self.F[folder or "Moving"], { Name = n })
		for k, v in attr do
			m:SetAttribute(k, v)
		end
		return m
	end
	return M
end
local OFF = { CanCollide = false, CanQuery = false }

local M = lab("Map_Lab")
-- ===== floor (with a hole at x -36, z 46: under the map) and walls
M:box(-32, 44, -2, 0, -60, 64, GREY, "Ground", "Floor")
M:box(-40, -32, -2, 0, -60, 42, GREY, "Ground", "FloorW")
M:box(-40, -32, -2, 0, 50, 64, GREY, "Ground", "FloorW")
for _, w in { { -40, 44, 64, 65 }, { -40, 44, -61, -60 }, { -41, -40, -60, 64 }, { 44, 45, -60, 64 } } do
	M:box(w[1], w[2], 0, 11, w[3], w[4], WALL, "Buildings", "Outer")
end
for _, w in { { -40, -2.5, 20, 21, 0, 11 }, { 2.5, 28, 20, 21, 0, 11 }, { -2.5, 2.5, 20, 21, 7.4, 11 }, { -40, 10, -11, -10, 0, 11 }, { 20, 28, -11, -10, 0, 11 }, { 10, 20, -11, -10, 8.6, 11 }, { 27, 28, -10, 20, 0, 11 } } do
	M:box(w[1], w[2], w[5], w[6], w[3], w[4], WALL, "Buildings", "Wall")
end
for _, c in { { -18, -12, -30, -28 }, { 6, 12, -34, -32 }, { -4, 2, -46, -44 } } do -- low cover, 3.2 high
	M:box(c[1], c[2], 0, 3.2, c[3], c[4], WALL, "Buildings", "Cover")
end

-- ===== things that move with a flag
local door = M:thing("Door", { Kind = "door", Flag = "door1", Open = CFrame.Angles(0, math.rad(100), 0), Seconds = 0.9, Sound = "door_open", SoundShut = "door_shut" }) -- opens away from you, hinge at its left edge
M:part(V(5, 7.4, 0.3), V(0, 3.7, 20.5), { 96, 70, 52 }, "Wood", door, { Name = "Leaf" })
local handle = K.new("Model", door, { Name = "Handle" }) -- moves by itself and goes along with the door
M:part(V(0.9, 0.12, 0.12), V(1.75, 3.4, 20.2), { 180, 170, 150 }, "Metal", handle, { Name = "Bar", CanCollide = false })
handle.WorldPivot = CF(2.1, 3.4, 20.2)
for k, v in { Kind = "lever", Flag = "door1", Open = CFrame.Angles(0, 0, math.rad(-40)) } do
	handle:SetAttribute(k, v)
end
door.WorldPivot = CF(-2.5, 0, 20.5)
local shutter = M:thing("Shutter", { Kind = "shutter", Flag = "shutter1", Open = 7, Top = 8.6, Grip = 0.47, Seconds = 1.7, Sound = "shutter_up" })
for i = 0, 19 do
	M:part(V(10, 0.41, 0.16), V(15, 0.215 + i * 0.43, -10.5), { 78, 82, 86 }, "Metal", shutter, { Name = "Slat" })
end
shutter.WorldPivot = CF(15, 0, -10.5)
local wing = M:thing("Wing", { Kind = "swing", Flag = "cut", Angle = 96, Sound = "gate_creak" })
M:part(V(3.4, 7, 0.2), V(-31.7, 3.5, 5), { 70, 74, 78 }, "Metal", wing, { Name = "Leaf" })
wing.WorldPivot = CF(-33.4, 0, 5)
M:part(V(0.24, 2.2, 0.24), V(-29.8, 4.2, 5.2), { 150, 130, 96 }, "Fabric", "Moving", { Name = "Rope", CanCollide = false }):SetAttribute("Kind", "drop")
local rope = M.F.Moving.Rope
rope:SetAttribute("Flag", "cut")
rope:SetAttribute("Fall", 4)
rope:SetAttribute("Thin", true)
local lever = M:thing("Lever", { Kind = "lever", Flag = "dark_room", Open = CFrame.Angles(math.rad(-70), 0, 0) })
M:part(V(0.16, 1.1, 0.16), V(-26, 4.6, 19.7), { 170, 60, 40 }, "Metal", lever, { Name = "Arm", CanCollide = false })
lever.WorldPivot = CF(-26, 4.1, 19.7)
local slide = M:part(V(0.4, 7, 6), V(27.5, 3.5, 56), { 88, 92, 96 }, "Metal", "Moving", { Name = "SlideDoor" })
slide:SetAttribute("Kind", "slide")
slide:SetAttribute("Flag", "!alarm") -- stands open until the alarm comes: then it shuts
slide:SetAttribute("Move", V(0, 0, 6))
local sign = M:part(V(2.4, 1.2, 0.1), V(8, 6, 21.1), { 216, 69, 42 }, "Neon", "Moving", { Name = "AlarmSign", CanCollide = false })
sign:SetAttribute("Kind", "show")
sign:SetAttribute("Flag", "alarm")
local tape = M:part(V(5, 0.3, 0.1), V(0, 3, 21.2), { 240, 210, 60 }, "Plastic", "Moving", { Name = "Tape", CanCollide = false })
tape:SetAttribute("Kind", "hide")
tape:SetAttribute("Flag", "door1")
for i = 1, 3 do
	local w = M:part(V(2, 2.6, 0.1), V(-20 + i * 5, 7, 21.1), { 255, 214, 150 }, "Neon", "Moving", { Name = "Window" .. i, CanCollide = false })
	w:SetAttribute("Kind", "dark")
	w:SetAttribute("Flag", "loud")
	w:SetAttribute("Order", i)
end
local block = M:part(V(10, 8, 0.6), V(15, 4, -11.6), { 255, 0, 0 }, "SmoothPlastic", "Moving", { Name = "Block", Transparency = 1 }) -- nothing to see: only solid until the flag is set
block:SetAttribute("Flag", "shutter1")
block:SetAttribute("On", "open")

-- ===== things to take: gone when they were used
M:box(6, 10, 2.4, 2.7, 8, 10, DARK, "Props", "Table")
local key = M:part(V(0.5, 0.08, 0.2), V(8, 2.76, 9), { 210, 190, 120 }, "Metal", "Props", { Name = "Key", CanCollide = false })
key:SetAttribute("Kind", "item")
key:SetAttribute("Id", "key")
for i = 1, 3 do
	local bag = M:part(V(1.4, 0.9, 0.9), V(-4 + i * 2, 0.45, -52), { 66, 70, 58 }, "Fabric", "Props", { Name = "Bag" .. i, CanCollide = false })
	bag:SetAttribute("Kind", "item")
	bag:SetAttribute("Id", "bag" .. i)
end

-- ===== things that answer a bullet, a step, a body
local lamp = M:thing("Lamp", { Kind = "lamp", Id = "lamp1" }, "Lights")
M:part(V(0.7, 0.5, 0.7), V(-10, 9.6, 5), { 60, 62, 64 }, "Metal", lamp, { Name = "Body", CanCollide = false })
local glass = M:part(V(0.5, 0.3, 0.5), V(-10, 9.2, 5), { 255, 226, 180 }, "Neon", lamp, { Name = "Glass", CanCollide = false })
K.new("PointLight", glass, { Range = 24, Brightness = 1.2, Color = Color3.fromRGB(255, 222, 176) })
local bottle = M:part(V(0.3, 0.9, 0.3), V(7, 3.15, 8.6), { 90, 140, 150 }, "Glass", "Props", { Name = "Bottle", CanCollide = false, Transparency = 0.35 })
bottle:SetAttribute("Kind", "bottle")
bottle:SetAttribute("Id", "bottle1")
local pane = M:part(V(4, 4, 0.12), V(-30, 6, 21.2), { 180, 200, 204 }, "Glass", "Props", { Name = "Glass", CanCollide = false, Transparency = 0.5 })
pane:SetAttribute("Kind", "glass")
pane:SetAttribute("Id", "pane")
local bin = M:thing("Bin", { Kind = "bin", Id = "bin1" }, "Props")
M:part(V(1.8, 2.6, 1.8), V(-14, 1.3, 26), { 58, 62, 66 }, "Metal", bin, { Name = "Can", CanCollide = false, CanQuery = true })
bin.WorldPivot = CF(-14, 0, 26)
local crate = M:part(V(2.4, 2.4, 2.4), V(27, 1.2, 27), { 150, 116, 78 }, "Wood", "Props", { Name = "Crate" }) -- solid until a bullet takes it apart
crate:SetAttribute("Kind", "crate")
crate:SetAttribute("Id", "crate1")
local radio = M:part(V(1.5, 1, 0.5), V(9, 3.2, 9.4), { 48, 48, 50 }, "Plastic", "Props", { Name = "Radio", CanCollide = false })
radio:SetAttribute("Kind", "radio")
radio:SetAttribute("Id", "radio1")
local can = M:part(V(0.5, 0.8, 0.5), V(-36, 3.6, 30), { 138, 40, 32 }, "Metal", "Props", { Name = "Can", CanCollide = false })
can:SetAttribute("Kind", "can")
can:SetAttribute("Id", "can1")
M:box(-37, -35, 0, 3.2, 29, 31, DARK, "Props", "CanBox")
local dog = M:thing("DogDoor", { Kind = "dog", Id = "dog", Reach = 9, Noise = 45, Shake = 1.2 })
M:part(V(0.3, 7, 4), V(-39.7, 3.5, 24), { 80, 84, 74 }, "Metal", dog, { Name = "Leaf" })
dog.WorldPivot = CF(-39.7, 0, 22)
local fan = M:thing("Fan", { Kind = "spin", Flag = "!loud", Spin = 300 }) -- turns until the first shot
for i = 0, 2 do
	M:part(V(0.12, 4.6, 0.9), CF(43.6, 7, 30) * CFrame.Angles(math.rad(60 * i), 0, 0) * CFrame.Angles(0, math.rad(24), 0), { 128, 136, 132 }, "Metal", fan, { Name = "Blade", CanCollide = false })
end
fan.WorldPivot = CF(43.6, 7, 30)
local chain = M:part(V(0.2, 3, 0.2), V(-30, 9.5, 30), { 120, 124, 128 }, "Metal", "Props", { Name = "Chain", CanCollide = false }) -- always swings a little
chain.PivotOffset = CF(0, 1.5, 0)
chain:SetAttribute("Swing", 10)
chain:SetAttribute("SwingAxis", V(0, 0, 1))
local plate = M:part(V(6, 1.4, 0.2), V(-10, 8.6, 21.2), { 150, 146, 132 }, "Metal", "Props", { Name = "LooseSign", CanCollide = false }) -- knocks in the wind until the first shot
plate:SetAttribute("Knock", true)
plate:SetAttribute("KnockUntil", "loud")
local cam = M:thing("Camera", { Kind = "camera", Id = "cam1", Follow = true }, "Props")
M:part(V(0.5, 0.5, 1.2), CF(24, 8.4, -9.2) * CFrame.Angles(0, math.pi, 0), { 70, 74, 78 }, "Metal", cam, { Name = "Head", CanCollide = false })
local barrel = M:part(V(2, 3, 2), V(20, 1.5, -40), { 88, 66, 52 }, "CorrodedMetal", "Props", { Name = "Barrel" })
barrel:SetAttribute("Kind", "barrel")
barrel:SetAttribute("Id", "barrel1")
local sheet = M:part(V(4, 0.1, 3), V(-8, 0.06, 40), { 120, 124, 128 }, "Metal", "Props", { Name = "Sheet", CanQuery = true })
sheet:SetAttribute("Kind", "sheet")
local parked = M:thing("ParkedCar", { Kind = "alarm", Id = "parked" }, "Props")
M:part(V(6, 3.6, 13), V(-26, 1.8, 50), { 74, 80, 88 }, "Metal", parked, { Name = "Body" })
M:part(V(1.4, 0.5, 0.2), V(-28, 2, 43.4), { 230, 226, 214 }, "Glass", parked, { Name = "HeadL", CanCollide = false })
M:part(V(1.4, 0.5, 0.2), V(-24, 2, 43.4), { 230, 226, 214 }, "Glass", parked, { Name = "HeadR", CanCollide = false })

-- ===== vehicles: pivot in the middle on the ground, they look along -Z, the parts have names Drive knows
local function vehicle(name, at, color, attr)
	local c = M:thing(name, attr or {})
	local function p(n, size, x, y, z, col, mat, o)
		return M:part(size, at * CF(x, y, z), col, mat, c, (function(t) t.Name = n return t end)(o or {}))
	end
	p("Body", V(6.4, 0.5, 15), 0, 1.4, 0, color, "Metal")
	p("Cab", V(6.4, 3, 0.3), 0, 3.2, -4.2, color, "Metal", { CanCollide = false })
	p("Roof", V(6.4, 0.3, 11), 0, 7.6, 1.8, color, "Metal")
	p("SideL", V(0.2, 5.8, 8), -3.1, 4.6, 3.2, color, "Metal")
	p("SideR", V(0.2, 5.8, 8), 3.1, 4.6, 3.2, color, "Metal")
	for n, x in { DoorFL = -3.15, DoorFR = 3.15 } do
		local d = p(n, V(0.2, 5, 3.6), x, 4.2, -2.6, color, "Metal")
		d.PivotOffset = CF(0, 0, -1.8) -- the hinge: its front edge
	end
	for n, w in { WheelFL = { -2.9, -4.8 }, WheelFR = { 2.9, -4.8 }, WheelRL = { -2.9, 4.8 }, WheelRR = { 2.9, 4.8 } } do
		p(n, V(0.7, 2.1, 2.1), w[1], 1.05, w[2], { 28, 28, 30 }, "SmoothPlastic", { CanCollide = false })
	end
	for n, x in { HeadL = -2.2, HeadR = 2.2 } do
		p(n, V(1, 0.6, 0.2), x, 2, -7.5, { 240, 236, 220 }, "Glass", { CanCollide = false })
	end
	for n, x in { TailL = -2.4, TailR = 2.4 } do
		p(n, V(0.6, 0.8, 0.2), x, 2.4, 7.5, { 120, 24, 20 }, "Glass", { CanCollide = false })
	end
	p("SeatP", V(1.6, 0.4, 1.6), 1.6, 1.9, -1.6, { 40, 42, 46 }, "Fabric", { CanCollide = false })
	p("StandBack", V(1, 0.1, 1), 0, 1.65, 4, { 40, 42, 46 }, "Fabric", { CanCollide = false, Transparency = 1 })
	c.WorldPivot = at
	return c
end
vehicle("Van", CF(36, 0, 52), { 196, 198, 200 })
vehicle("DarkCar", CF(36, 0, -20) * CFrame.Angles(0, math.pi, 0), { 40, 42, 46 }, { Kind = "car", Flag = "carHere", Path = "arrive" }) -- not in the world until its flag is set
vehicle("PassingCar", CF(36, 0, 0), { 90, 40, 36 }, { Kind = "car" })
local lane = K.new("Folder", M.F.Paths, { Name = "lane" })
for k, v in { Speed = 26, Start = true, Stop = true } do
	lane:SetAttribute(k, v)
end
for i, p in { { 36, 52 }, { 36, 30 }, { 34, 4 }, { 37, -20 }, { 34, -44 } } do
	M:part(V(1, 0.4, 1), V(p[1], 0.2, p[2]), { 60, 120, 230 }, "Neon", lane, { Name = tostring(i), Transparency = 1, CanCollide = false, CanQuery = false })
end

-- ===== places
M:start(V(0, 0.1, 50), V(0, 0, 0))
M:mark("Start", 0, 0, 50, 0, 0)
M:mark("Yard", 0, 0, 30, 0, 0)
M:mark("Room", 0, 0, 26, 0, -10) -- before the door: after a fall it is shut again
M:mark("Back", 15, 0, -15, 0, -50)
M:mark("Van", 30, 0, 50, 36, 50)
M:mark("End", 0, 0, -20, 0, -60)
M:mark("Tom", 6, 0, 38, 0, 50)
M:mark("TomWalk", -6, 0, 34, 0, 50)
M:mark("Ana", 10, 0, 34, 0, 50)
M:mark("Phone", -12, 0, 44)
M:mark("Guard", 0, 0, -38, 0, -10)
M:mark("Watch", 24, 0, -4, 10, 0)
M:mark("Wave1", -34, 0, -52, 0, -20)
M:mark("Wave2", 26, 0, -54, 0, -20)
M:mark("Box", 8, 0, 9)
M:area("SIDE", -24, -16, 28, 36) -- two parts, one name
M:area("SIDE", 16, 24, 28, 36, 0, 1) -- also a flat one works
M:area("ROOM", -27, 26, -9, 19)
M:area("BACK", -39, 26, -59, -12)
M:area("DOOR", -4, 4, 21, 27)
M:use("door1", V(0, 3.4, 20.5), { Verb = "OPEN", VerbOn = "CLOSE", Flag = "door1", Toggle = true, Reach = 7 })
M:use("key", V(8, 2.8, 9), { Verb = "TAKE", Label = "KEY", Sound = "keys" })
M:use("shutter1", V(15, 1.4, -10), { Verb = "LIFT", Hold = 1.2, Need = "key", Flag = "shutter1", Reach = 7 })
M:use("cut", V(-29.8, 4, 5.2), { Verb = "CUT", Hold = 0.9, Need = "Knife", Without = "noblade" })
M:use("lever", V(-26, 4.4, 19.4), { Verb = "OFF", Flag = "dark_room" })
M:use("S1", V(-8, 3, 19.6), { Verb = "READ", Label = "A NOTE" })
M:use("box", V(9, 3.4, 9.3), { Verb = "OPEN", Hold = 0.8, Again = true })
M:use("terminal", V(26.6, 4, 2), { Verb = "HACK" })
for i = 1, 3 do
	M:use("bag" .. i, V(-4 + i * 2, 0.8, -52), { Verb = "TAKE", Label = "BAG" })
end
M:look({ ClockTime = 14, Brightness = 2, Ambient = Color3.fromRGB(90, 92, 96), OutdoorAmbient = Color3.fromRGB(128, 130, 134), EnvDiffuse = 0.6, EnvSpecular = 0.6, Exposure = 0, AtmoDensity = 0.2, AtmoOffset = 0, AtmoHaze = 1,
	AtmoColor = Color3.fromRGB(180, 186, 194), AtmoDecay = Color3.fromRGB(120, 124, 130), CCContrast = 0, CCSaturation = 0, CCTint = Color3.new(1, 1, 1), BloomIntensity = 0.2, BloomSize = 16, BloomThreshold = 1.4 })
M:done()

-- ===== the second map of the same mission: one room
local B = lab("Map_LabB")
B:box(-20, 20, -2, 0, -20, 20, GREY, "Ground", "Floor")
for _, w in { { -20, 20, 20, 21 }, { -20, 20, -21, -20 }, { -21, -20, -20, 20 }, { 20, 21, -20, 20 } } do
	B:box(w[1], w[2], 0, 10, w[3], w[4], WALL, "Buildings", "Outer")
end
B:start(V(0, 0.1, 15), V(0, 0, 0))
B:mark("Church", 0, 0, 14, 0, 0)
B:mark("Ana2", 0, 0, 2, 0, 14)
B:area("ALTAR", -8, 8, -18, -6)
B:done()
