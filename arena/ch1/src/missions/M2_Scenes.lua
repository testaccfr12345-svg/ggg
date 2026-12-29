-- M2 HIS GUNS: the one film. Everything else is played by the director (M2.lua), he keeps control there.
--   salt_snow, 20 s, the six pictures of the script: low at the open back door · his two hands on the door edge · the roof lifts, a wall of light · from behind the seats,
--   salt and wipers, Rosa's eyes in the mirror · an empty crossing, one red light · from a dark window, him under the shutter.
-- Picture 4 to 6 are small sets of the client far off the map. The van of pictures 1 to 5 is a copy of the van on the quay (the real one is out of sight meanwhile).
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local V, CF, ANG, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local rgb = Color3.fromRGB
local CROSS, SHOP = V(3000, 0, -600), V(3000, 0, 600) -- where the small sets stand
local QUAYVAN = CF(69.4, 4, -60) * ANG(0, rad(-90), 0) -- if the map has no van: where it would wait
local SPEED = 11 -- how fast the quay goes away
local EYE, EYE2 = 69.4 - 5.2, 69.4 - 6.35 + 11 * 3.5 -- where the camera of picture 1 and of picture 2 starts (x)

-- picture 3: the road has curved, the back of the van looks square at the hall
local NORTH = V(0, 0, -1)
local TURNED = CFrame.lookAt(V(2, 4, -136), V(2, 4, -146))

local rig -- everything the film has made, and what it has hidden

local function part(size, cf, color, material, parent)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, material or Enum.Material.SmoothPlastic
	p.Parent = parent or rig.folder
	return p
end
local function new(class, parent, props)
	local x = Instance.new(class)
	for k, v in props do
		x[k] = v
	end
	x.Parent = parent
	return x
end
local function step(fn) -- every frame until the film is over
	table.insert(rig.steps, { fn = fn, t = 0 })
end
local function hide(model)
	for _, p in model and model:GetDescendants() or {} do
		if p:IsA("BasePart") or p:IsA("Decal") then
			table.insert(rig.hidden, p)
		end
	end
end
local function realVan()
	for _, c in workspace:GetChildren() do
		if string.sub(c.Name, 1, 4) == "Map_" then
			local m = c:FindFirstChild("Van", true)
			if m and m:IsA("Model") then
				return m
			end
		end
	end
end

local function van() -- the copy: parts by name, each at its place in the van (front = -z, floor 2.35)
	if not rig.van then
		local source = realVan()
		if not source then
			return nil
		end
		local pivot, parts = source:GetPivot(), {}
		local m = Instance.new("Model")
		m.Name = "FilmVan"
		for _, p in source:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 and p.Name ~= "GlassF" and p.Name ~= "WinRL" then
				local c = p:Clone()
				c:ClearAllChildren()
				for _, k in p:GetChildren() do
					if k:IsA("SurfaceAppearance") or k:IsA("SpecialMesh") then
						k:Clone().Parent = c
					end
				end
				c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch = true, false, false, false
				c.Parent = m
				table.insert(parts, { p = c, at = pivot:ToObjectSpace(p.CFrame) })
			end
		end
		m.Parent = rig.folder
		rig.van = { parts = parts, cf = pivot, turn = {} }
		hide(source)
	end
	return rig.van
end
local function place(cf) -- the whole copy, with its back doors as they hang
	local v = van()
	if not v then
		return
	end
	v.cf = cf
	for _, e in v.parts do
		local turn = v.turn[e.p.Name == "GlassRL" and "DoorRL" or e.p.Name]
		e.p.CFrame = cf * (turn and turn * e.at or e.at)
	end
end
local function door(name, degrees) -- a back door around its hinge (outer edge of the rear face)
	local v = van()
	if v then
		local side = name == "DoorRL" and -1 or 1
		local h = CF(2.75 * side, 4.8, 8.75)
		v.turn[name] = h * ANG(0, rad(degrees * side), 0) * h:Inverse()
	end
end

local function begin()
	if rig then
		return
	end
	rig = { steps = {}, hidden = {}, folder = new("Folder", workspace, { Name = "M2_Film" }) }
	local v = van()
	rig.home = QUAYVAN -- the pictures are measured for this spot, the van waits there
	local man = workspace:FindFirstChild("ROSA", true)
	if man and man:IsA("Model") and not man:GetAttribute("Stage") then
		hide(man)
	end
	hide(Players.LocalPlayer.Character)
	rig.conn = RunService.RenderStepped:Connect(function(dt)
		for _, p in rig.hidden do
			p.LocalTransparencyModifier = 1
		end
		for _, s in rig.steps do
			s.t += dt
			s.fn(s.t, dt)
		end
	end)
	rig.run = workspace:GetAttributeChangedSignal("Run")
end
local function finish()
	if not rig then
		return
	end
	rig.conn:Disconnect()
	if rig.retry then
		rig.retry:Disconnect()
	end
	for _, p in rig.hidden do
		p.LocalTransparencyModifier = 0
	end
	rig.folder:Destroy()
	if rig.blast then
		rig.blast:stop()
	end
	rig = nil
end

-- ===== 1. low at the open back door: the quay goes away
local function away()
	begin()
	rig.retry = workspace:GetAttributeChangedSignal("Run"):Connect(finish) -- a new try in the middle of it
	door("DoorRL", 100)
	door("DoorRR", 96)
	local home = rig.home
	step(function(t)
		if rig.cut then
			return
		end
		-- the van goes where the camera goes: the eye never slips out of it
		local far_ = math.clamp(workspace.CurrentCamera.CFrame.X - EYE, 0, SPEED * 3.5)
		rig.far = far_
		door("DoorRR", 96 + 9 * math.sin(t * 3.1))
		place(home + V(far_, 0, 0))
	end)
end

-- ===== 2. his two hands on the edge of the door, grey with salt, quite still
local function hands()
	rig.cut = true
	local at = rig.home + V(SPEED * 3.5, 0, 0)
	local Arms = require(RS:WaitForChild("Arms"))
	local rng = Random.new(7)
	local skin = Arms.SKIN:Lerp(rgb(176, 176, 178), 0.55)
	local bits = {} -- { part, place in the van }: all of it rides along
	local function add(size, cf, color, material)
		local p = part(size, at * cf, color, material)
		table.insert(bits, { p, cf })
		return p
	end
	local function salt(cf, size, n) -- grains on the upper face and the near face of a block
		for _ = 1, n do
			local s = rng:NextNumber(0.018, 0.045)
			local u, w = rng:NextNumber(-0.48, 0.48) * size.X, rng:NextNumber(-0.48, 0.48) * size.Z
			add(V(s, s * 0.7, s), cf * CF(u, size.Y / 2, w) * ANG(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0), rgb(228, 231, 236), Enum.Material.Sand)
		end
	end
	-- the edge: the top of the loose door leaf, bare steel and old paint
	add(V(3.6, 0.22, 0.2), CF(0, 4.55, 7.9), rgb(120, 124, 128), Enum.Material.Metal)
	add(V(3.6, 0.9, 0.12), CF(0, 4.0, 7.9), rgb(196, 196, 190), Enum.Material.Metal)
	for _ = 1, 70 do
		local s = rng:NextNumber(0.015, 0.04)
		add(V(s, s * 0.6, s), CF(rng:NextNumber(-1.7, 1.7), 4.665, rng:NextNumber(7.82, 7.98)), rgb(222, 226, 232), Enum.Material.Sand)
	end
	for _, side in { -1, 1 } do
		local x = 0.56 * side
		-- the back of the hand lies over the edge, four fingers go down on the far side, the thumb stays on his side
		local palm, psize = CF(x, 4.75, 7.72) * ANG(rad(14), rad(5 * side), 0), V(0.42, 0.15, 0.4)
		add(psize, palm, skin)
		salt(palm, psize, 26)
		for i = 0, 3 do
			local fx = x + (i - 1.5) * 0.105
			local long = (i == 1 or i == 2) and 0.02 or 0
			local top = CF(fx, 4.745, 7.96 + long) * ANG(rad(-22), 0, 0)
			local fsize = V(0.088, 0.1, 0.22)
			add(fsize, top, skin)
			add(V(0.086, 0.27 + long, 0.095), CF(fx, 4.57, 8.085 + long) * ANG(rad(6), 0, 0), skin)
			salt(top, fsize, 5)
		end
		add(V(0.13, 0.12, 0.3), CF(x - 0.24 * side, 4.66, 7.74) * ANG(rad(-12), rad(-24 * side), 0), skin)
		local wrist, elbow = V(x + 0.03 * side, 4.68, 7.54), V(x + 0.5 * side, 3.8, 6.2)
		local way = CFrame.lookAt(elbow, wrist)
		local long = (wrist - elbow).Magnitude
		add(V(0.3, 0.2, 0.3), way * CF(0, 0, -long + 0.1), skin)
		add(V(0.42, 0.36, long - 0.2), way * CF(0, 0, -(long - 0.2) / 2), rgb(46, 46, 52), Enum.Material.Fabric)
	end
	local lamp = add(V(0.1, 0.1, 0.1), CF(-0.6, 6.2, 7.2), rgb(0, 0, 0))
	lamp.Transparency = 1
	new("PointLight", lamp, { Color = rgb(190, 204, 235), Brightness = 0.9, Range = 7 })
	step(function(t) -- the van drives on: only his hands do not shake against it
		if rig.cut2 then
			return
		end
		local cf = at + V(math.clamp(workspace.CurrentCamera.CFrame.X - EYE2, 0, SPEED * 2), math.sin(t * 17) * 0.012, 0)
		place(cf)
		for _, b in bits do
			b[1].CFrame = cf * b[2]
		end
	end)
	rig.bits = bits
end

-- ===== 3. the roof lifts, a wall of light in the fog, the sound 0.8 s later, the van sways
local function boom()
	rig.cut2 = true
	for _, b in rig.bits or {} do
		b[1]:Destroy()
	end
	local at = TURNED
	door("DoorRR", 104)
	place(at)
	rig.blast = require(RS:WaitForChild("Blast")).far(CFrame.lookAlong(V(0, 4, 0), NORTH), V(72, 26, 92), { late = 0.8, seconds = 25,
		gaps = { { CFrame.lookAlong(V(0, 9, -46), NORTH), 12, 10 }, { CFrame.lookAlong(V(-27, 7.8, -46), NORTH), 4.5, 7.5 } } }) -- the real hall: gate and small door look to the quay (same numbers as tests/fx/blast_m2.lua)
	step(function(t)
		if t > 3.5 or rig.cut3 then
			return
		end
		local u = t - 0.8
		local sway = u > 0 and math.exp(-u * 1.6) * math.sin(u * 11) or 0
		door("DoorRR", 104 + 34 * sway)
		place(at * CF(0.25 * sway, 0, 0) * ANG(0, 0, rad(2.6) * sway))
	end)
end

-- ===== 4. from behind the two seats: salt on the windscreen, the wipers, her eyes in the mirror
local function snow(where, size, rate, speed) -- salt that comes down
	local p = part(size, where, rgb(0, 0, 0))
	p.Transparency = 1
	local e = new("ParticleEmitter", p, { Rate = rate, Lifetime = NumberRange.new(2.5, 4), Speed = NumberRange.new(speed, speed * 1.6), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(9, 9),
		Size = NumberSequence.new(0.09), Color = ColorSequence.new(rgb(230, 234, 242)), LightInfluence = 0.35, Transparency = NumberSequence.new(0.1) })
	e:Emit(math.floor(rate * 2))
end
local function cab()
	rig.cut3 = true
	if rig.blast then
		rig.blast:stop()
		rig.blast = nil
	end
	local base = CF(CROSS + V(0, 0, 200))
	door("DoorRL", 0)
	door("DoorRR", 0)
	place(base)
	part(V(80, 1, 300), base * CF(0, -0.5, -100), rgb(26, 27, 31), Enum.Material.Asphalt)
	for i = 1, 5 do -- a few lamps of a street at night, far ahead
		local x = (i % 2 == 0 and 1 or -1) * 12
		part(V(0.3, 14, 0.3), base * CF(x, 7, -22 - i * 17), rgb(30, 30, 34), Enum.Material.Metal)
		local bulb = part(V(1.4, 0.3, 0.6), base * CF(x * 0.9, 13.8, -22 - i * 17), rgb(255, 214, 160), Enum.Material.Neon)
		new("PointLight", bulb, { Color = bulb.Color, Brightness = 2.2, Range = 30 })
		part(V(10, 16, 9), base * CF(x * 2, 8, -28 - i * 17), rgb(20, 21, 26), Enum.Material.Brick)
	end
	local head = part(V(0.2, 0.2, 0.2), base * CF(0, 3, -12), rgb(0, 0, 0))
	head.Transparency = 1
	new("PointLight", head, { Color = rgb(255, 228, 190), Brightness = 1.6, Range = 26 })
	snow(base * CF(0, 12, -13), V(16, 0.2, 9), 90, 4)
	-- the windscreen: u 0 = its lower edge, 1 = the upper one
	local low, high = V(0, 5.12, -6.98), V(0, 7.42, -5.76)
	local up = (high - low).Unit
	local out = V(1, 0, 0):Cross(up).Unit -- out of the glass, toward the road
	if out.Z > 0 then
		out = -out
	end
	local tall = (high - low).Magnitude
	local function on(x, h, deep) -- a place on the inside of the glass: x across, h studs up the glass
		return low + up * h + V(x, 0, 0) - out * (deep or 0.03)
	end
	local glass = CFrame.fromMatrix(V(0, 0, 0), V(1, 0, 0), up)
	local rng = Random.new(3)
	local grains = {}
	local function grain(x, h, big)
		local s = big or rng:NextNumber(0.022, 0.06)
		local p = part(V(s, s, 0.012), base * (glass + on(x, h)) * ANG(0, 0, rng:NextNumber(0, 1.5)), rgb(232, 236, 244), Enum.Material.Neon)
		p.Transparency = 0.15
		table.insert(grains, { p = p, x = x, h = h })
	end
	local arms = {}
	for _, x in { -1.75, 0.55 } do
		local a = { x = x, h = 0.02, blade = part(V(1.9, 0.07, 0.05), base, rgb(8, 8, 9)), arm = part(V(1.9, 0.035, 0.03), base, rgb(30, 30, 32), Enum.Material.Metal) }
		table.insert(arms, a)
	end
	local function wipe(a, angle)
		local dir = V(math.cos(angle), 0, 0) + up * math.sin(angle)
		local turn = CFrame.fromMatrix(V(0, 0, 0), dir, dir:Cross(out).Unit)
		a.blade.CFrame = base * (turn + on(a.x, a.h, 0.0) + dir * 1.15)
		a.arm.CFrame = base * (turn + on(a.x, a.h, 0.02) + dir * 0.95)
	end
	for _, a in arms do
		wipe(a, 0.06)
	end
	local made, was = 0, 0.06
	step(function(t)
		if t > 4 then
			return
		end
		local want = t < 0.25 and 0 or t < 0.7 and 1 or math.min(420, math.floor((t - 0.7) ^ 2 * 260) + 1) -- one grain, then thousands
		while made < want do
			made += 1
			if made == 1 then
				grain(-0.35, 1.2, 0.09)
			else
				grain(rng:NextNumber(-2.45, 2.45), rng:NextNumber(0.05, tall - 0.05))
			end
		end
		local angle = 0.06
		if t > 1.6 then
			angle = 0.06 + (1 - math.cos((t - 1.6) * math.pi / 0.62)) / 2 * 2.25
		end
		for _, a in arms do
			wipe(a, angle)
			local lo, hi = math.min(was, angle), math.max(was, angle)
			for i = #grains, 1, -1 do
				local g = grains[i]
				local dx, dh = g.x - a.x, g.h - a.h
				local r, q = math.sqrt(dx * dx + dh * dh), math.atan2(dh, dx)
				if r > 0.15 and r < 2.15 and q >= lo - 0.03 and q <= hi + 0.03 then
					g.p:Destroy()
					table.remove(grains, i)
					made -= 1
				end
			end
		end
		was = angle
	end)
	-- the mirror, and in it her eyes: first on the road, then down on his hands
	local mirror = base * CF(-0.2, 6.92, -5.45) * ANG(0, rad(8), 0)
	part(V(1.66, 0.6, 0.1), mirror * CF(0, 0, -0.04), rgb(12, 12, 14))
	part(V(0.07, 0.45, 0.07), mirror * CF(0, 0.45, -0.08), rgb(12, 12, 14))
	part(V(1.54, 0.48, 0.02), mirror * CF(0, 0, 0.02), rgb(150, 112, 96))
	part(V(1.54, 0.1, 0.03), mirror * CF(0, 0.2, 0.03), rgb(44, 30, 24)) -- her hair
	local eyes = {}
	for _, x in { -0.34, 0.34 } do
		part(V(0.3, 0.13, 0.015), mirror * CF(x, -0.02, 0.035), rgb(222, 218, 212))
		part(V(0.34, 0.045, 0.02), mirror * CF(x, 0.1, 0.045) * ANG(0, 0, rad(x * 14)), rgb(40, 26, 20))
		part(V(0.33, 0.04, 0.02), mirror * CF(x, 0.055, 0.047), rgb(96, 62, 52))
		local iris = part(V(0.11, 0.11, 0.02), mirror * CF(x, -0.02, 0.05), rgb(36, 22, 14))
		local glint = part(V(0.028, 0.028, 0.01), mirror * CF(x + 0.025, 0.005, 0.065), rgb(235, 238, 245), Enum.Material.Neon)
		table.insert(eyes, { x = x, iris = iris, glint = glint })
	end
	local fill = part(V(0.1, 0.1, 0.1), base * CF(0.6, 7.3, -3.6), rgb(0, 0, 0))
	fill.Transparency = 1
	new("PointLight", fill, { Color = rgb(150, 170, 210), Brightness = 0.7, Range = 8 })
	step(function(t)
		local u = math.clamp((t - 2.4) / 0.35, 0, 1)
		for _, e in eyes do
			local x, y = e.x + 0.07 * u, -0.02 - 0.03 * u
			e.iris.CFrame = mirror * CF(x, y, 0.05)
			e.glint.CFrame = mirror * CF(x + 0.025, y + 0.025, 0.065)
		end
	end)
	-- she herself, from behind, in the left seat
	local people = RS:FindFirstChild("People")
	local rosa = people and people:FindFirstChild("ROSA")
	if rosa then
		local m = rosa:Clone()
		local root = m:FindFirstChild("HumanoidRootPart")
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
			end
		end
		m:SetAttribute("Pose", "drive")
		m:SetAttribute("Seat", base.Y + 3.35)
		root.Anchored = true
		root.CFrame = base * CF(-1.62, 4.45, -3.6)
		m.Parent = rig.folder
		game:GetService("CollectionService"):AddTag(m, "Person")
	end
end

-- ===== 5. outside, wide, still: an empty crossing, one red light, the white van alone
local function crossing()
	local c = CF(CROSS)
	for _, x in rig.folder:GetChildren() do
		if x ~= (rig.folder:FindFirstChild("FilmVan")) then
			x:Destroy()
		end
	end
	place(c * CF(-4, 0, 6) * ANG(0, rad(-90), 0)) -- nose at the stop line, to the right
	part(V(220, 1, 220), c * CF(0, -0.5, 0), rgb(30, 31, 36), Enum.Material.Asphalt)
	for i = -5, 5 do
		part(V(5, 0.06, 1.4), c * CF(12, 0.02, 6 + i * 2.6), rgb(150, 150, 150), Enum.Material.Concrete)
	end
	part(V(0.8, 0.06, 13), c * CF(6.6, 0.02, 8), rgb(160, 160, 160), Enum.Material.Concrete)
	for _, b in { { -26, -20, 26, 20 }, { 6, -24, 20, 27 }, { 34, -18, 22, 16 }, { -52, -14, 18, 24 } } do
		part(V(b[3], b[4], 12), c * CF(b[1], b[4] / 2, b[2]), rgb(22, 23, 29), Enum.Material.Brick)
		part(V(b[3] + 1, 0.8, 13), c * CF(b[1], b[4], b[2]), rgb(34, 36, 44), Enum.Material.Concrete)
	end
	part(V(0.45, 11, 0.45), c * CF(9, 5.5, 0), rgb(38, 40, 44), Enum.Material.Metal)
	part(V(1.3, 3.2, 1), c * CF(9, 11.6, 0.2), rgb(14, 15, 17), Enum.Material.Metal)
	local red = part(V(0.85, 0.85, 0.85), c * CF(9, 12.5, 0.8), rgb(255, 40, 30), Enum.Material.Neon)
	red.Shape = Enum.PartType.Ball
	new("PointLight", red, { Color = red.Color, Brightness = 5, Range = 22 })
	for _, y in { 11.55, 10.6 } do
		local dead = part(V(0.7, 0.7, 0.4), c * CF(9, y, 0.6), rgb(40, 34, 22))
		dead.Shape = Enum.PartType.Ball
	end
	local moon = part(V(0.2, 0.2, 0.2), c * CF(-8, 17, 16), rgb(0, 0, 0))
	moon.Transparency = 1
	new("PointLight", moon, { Color = rgb(184, 202, 240), Brightness = 6, Range = 44 })
	snow(c * CF(0, 22, 4), V(60, 0.2, 40), 110, 3)
	-- the salt on the roof, and how it goes
	local rng = Random.new(5)
	local heaps = {}
	for i = 1, 46 do
		local x, z = rng:NextNumber(-10, 5), rng:NextNumber(4.2, 8.2)
		local p = part(V(rng:NextNumber(0.8, 1.9), rng:NextNumber(0.14, 0.3), rng:NextNumber(0.7, 1.6)), c * CF(x, 8.4, z), rgb(226, 230, 238), Enum.Material.Sand)
		heaps[i] = { p = p, x = x, y = 8.4, z = z, go = i % 3 == 0 and rng:NextNumber(0.4, 3.2) or 99 }
	end
	step(function(t)
		for _, h in heaps do
			local u = t - h.go
			if u > 0 then
				local slide = math.min(u * u * 3, 8.8 - h.z) -- to the edge on this side, then down
				local fall = math.max(0, u - math.sqrt(math.max(0, 8.8 - h.z) / 3))
				h.p.CFrame = c * CF(h.x, math.max(0.1, h.y - 25 * fall * fall), h.z + slide + fall * 2) * ANG(fall * 3, 0, 0)
			end
		end
	end)
end

-- ===== 6. from a black window over the diner: him from behind, both hands under the shutter, white boots, white steps from the curb
local function street()
	for _, x in rig.folder:GetChildren() do
		x:Destroy()
	end
	rig.van = nil
	table.clear(rig.steps)
	local c = CF(SHOP)
	local sets = RS:FindFirstChild("Sets")
	local shop = sets and sets:FindFirstChild("ShopBurnt")
	if shop then
		local s = shop:Clone()
		s:PivotTo(c)
		s.Parent = rig.folder
		local slats = s:FindFirstChild("Slats")
		for _, m in slats and slats:GetChildren() or {} do
			local cf = m:GetPivot()
			if cf.Y - SHOP.Y + 5.3 > 8.9 then
				m:Destroy() -- rolled up in its box
			else
				m:PivotTo(cf + V(0, 5.3, 0))
			end
		end
	end
	part(V(80, 1, 10), c * CF(2, -0.52, 4.6), rgb(78, 78, 80), Enum.Material.Concrete)
	part(V(80, 1, 40), c * CF(2, -1.02, 29.6), rgb(27, 28, 33), Enum.Material.Asphalt)
	part(V(80, 0.55, 0.6), c * CF(2, -0.27, 9.8), rgb(120, 120, 122), Enum.Material.Concrete)
	for _, x in { -18.5, 22.5 } do -- the houses beside it, dark
		part(V(20, 26, 10), c * CF(x, 13, -5), rgb(34, 30, 30), Enum.Material.Brick)
	end
	local people = RS:FindFirstChild("People")
	local you = people and people:FindFirstChild("YOU")
	if you then
		local m = you:Clone()
		local root = m:FindFirstChild("HumanoidRootPart")
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
			end
		end
		m:SetAttribute("Pose", "hands_up")
		root.Anchored = true
		root.CFrame = c * CF(0, root.Size.Y * 1.5, 0.7)
		m.Parent = rig.folder
		game:GetService("CollectionService"):AddTag(m, "Person")
		for _, x in { -0.5, 0.5 } do -- white boots
			part(V(1.02, 1.0, 1.5), c * CF(x * 1.02, 0.48, 0.66), rgb(232, 235, 240), Enum.Material.Sand)
		end
	end
	for i = 0, 7 do -- his steps, from the curb to the boots
		local z = 9.2 - i * 1.05
		local x = (i % 2 == 0 and -0.45 or 0.45) + (7 - i) * 0.09
		part(V(0.46, 0.03, 0.8), c * CF(x, 0.005, z) * ANG(0, rad(5), 0), rgb(236, 238, 244), Enum.Material.Sand)
		part(V(0.4, 0.03, 0.26), c * CF(x + 0.03, 0.005, z + 0.66), rgb(226, 228, 236), Enum.Material.Sand)
	end
	local lamp = part(V(0.2, 0.2, 0.2), c * CF(-7, 12, 9), rgb(0, 0, 0))
	lamp.Transparency = 1
	new("PointLight", lamp, { Color = rgb(202, 214, 244), Brightness = 2.2, Range = 30 })
	local door_ = part(V(0.2, 0.2, 0.2), c * CF(0, 6, -4), rgb(0, 0, 0))
	door_.Transparency = 1
	new("PointLight", door_, { Color = rgb(255, 190, 130), Brightness = 0.6, Range = 12 })
	-- the window we look out of: its frame stays dark at the edge of the picture
	local frame = {}
	for i = 1, 5 do
		frame[i] = part(V(1, 1, 0.05), c, rgb(3, 3, 4))
	end
	step(function()
		local cam = workspace.CurrentCamera
		local h = math.tan(rad(cam.FieldOfView) / 2) * 2 * 2 -- the picture two studs before the eye
		local w = h * cam.ViewportSize.X / cam.ViewportSize.Y
		local function bar(p, x, y, sx, sy)
			p.Size = V(sx, sy, 0.05)
			p.CFrame = cam.CFrame * CF(x, y, -2)
		end
		bar(frame[1], -w * 0.45, 0, w * 0.14, h * 1.1)
		bar(frame[2], w * 0.45, 0, w * 0.14, h * 1.1)
		bar(frame[3], 0, h * 0.45, w * 1.1, h * 0.13)
		bar(frame[4], 0, -h * 0.45, w * 1.1, h * 0.13)
		bar(frame[5], w * 0.27, 0, w * 0.012, h * 1.1) -- the bar of the window
	end)
end

-- places in the van of picture 1 to 3 (x right, y up, -z = its nose): the van waits with its nose to +x, at x = 69.4 and drives on
local function q(x, y, z, dx)
	return { 69.4 + (dx or 0) - z, 4 + y, -60 + x }
end
local function turned(x, y, z)
	local p = TURNED * V(x, y, z)
	return { p.X, p.Y, p.Z }
end
local X = CROSS
local function far(base, x, y, z)
	return { base.X + x, base.Y + y, base.Z + z }
end

return {
	salt_snow = {
		mode = "film", skip = false, cast = {},
		-- 1 · 3.5 s: his eyes, low at the open back door, the quay and its lamps go away backwards
		{ "run", away },
		{ "shot", q(0.3, 5.1, 5.2), q(0, 3.9, 20), lens = 58, hand = 0.6, move = { q(0.3, 5.1, 5.2, SPEED * 3.5), q(0, 3.9, 20, SPEED * 3.5), lens = 58, secs = 3.5, ease = "even" } },
		{ "sound", "van_idle", q(0, 4, 0, 20) },
		{ "wait", 3.5 },
		-- 2 · 2.0 s: close, his two hands on the edge of the door, grey with salt, quite still
		{ "run", hands },
		{ "shot", q(0.05, 5.85, 6.35, SPEED * 3.5), q(0, 4.62, 8.0, SPEED * 3.5), lens = 46, hand = 0, move = { q(0.05, 5.85, 6.35, SPEED * 5.5), q(0, 4.62, 8.0, SPEED * 5.5), lens = 46, secs = 2, ease = "even" } },
		{ "wait", 2 },
		-- 3 · 3.5 s: the roof lifts, a wall of light in the fog, the sound 0.8 s later, the van sways
		{ "shot", turned(-0.2, 5.6, 4.9), turned(0, 13, 90), lens = 42, hand = 0.5 },
		{ "run", boom },
		{ "shake", 3, 0.9, late = 0.85 },
		{ "wait", 3.5 },
		-- 4 · 4.0 s: from behind the two seats through the windscreen: salt, the wipers, in the mirror her eyes on his hands
		{ "run", cab },
		{ "shot", far(X, 0.15, 6.75, 200 - 2.55), far(X, -0.15, 6.3, 200 - 8), lens = 50, hand = 0.2 },
		{ "sound", "spot_wipers", far(X, 0, 6, 194), late = 1.6 },
		{ "wait", 4 },
		-- 5 · 4.0 s: outside, wide, the camera stands still: an empty crossing, one red light, the white van alone
		{ "run", crossing },
		{ "shot", far(X, -13, 12, 38), far(X, 0, 6.5, 2), lens = 40, hand = 0 },
		{ "wait", 4 },
		-- 6 · 3.0 s: from a black window: him from behind under the shutter. H2 shows this frame again as picture twenty
		{ "run", street },
		{ "shot", far(SHOP, 5, 13.5, 32), far(SHOP, 0.6, 2.7, 0), lens = 27, hand = 0 },
		{ "wait", 3 },
		{ "black", 1, 0.4 }, { "run", finish }, { "wait", 1.5 },
	},
}
