-- RaftWaterFx (LocalScript - StarterPlayer.StarterPlayerScripts) - the water round a sailing raft (2026-12-06).
-- User: "do these ... make them look good and match the vfx we already have". The same particles as PlayerWaterFx (thin
-- white jets, fine drops, lacy foam / boil patches from the lace flipbook, soft mist - no rings, no trails, no lines):
--
--   bow spray    - white water breaking off the front of the two side logs: jets and drops thrown out and forward, white
--                  boil at the log's nose, a little mist at speed. Bigger the faster it goes, nothing when it stops.
--   foam wake    - lacy foam peeling off along the outside of both side logs and the white wash behind their ends and
--                  the stern; each patch stays where it was put on the water (the raft sails on from it), spreads and
--                  breaks up - a short wake that fades, never a line.
--   rudder churn - steering hard at speed: white water churned up at the rudder, thrown to the side it pushes.
--   idle lapping - sitting still (moored or barely moving): soft lacy foam patches coming and going round the logs where
--                  the swell laps at them, and every second or so a little slap - a few drops tossed up off a log's side
--                  with a bit of white water (2026-12-06, user: "add idle vfx"). It fades out as the raft gets going.
--
-- Every bit sits on the water surface at its own spot (a ray onto the water there each time, a small LIFT + ZOffset so the
-- wave crests don't cut it), and the thrown water is gone by the time it falls back to the water. Sailing rafts (the
-- idle lapping: any raft on the water) within FX_RANGE of the camera; BoatSpeed / BoatSteer come from BoatServer. Looks only.
-- Builds on the raft count as part of it: nothing is drawn under them or thrown into them; the wake and spray follow
-- their outside edge.

local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local FX_RANGE = 220
local rng = Random.new()

-- ============================================================================================
-- the particles - PlayerWaterFx's own kinds and look (copied, so both match)
-- ============================================================================================
local HFX = { budget = 0.55 } -- (2026-12-06: all counts x0.55 - the same look with far fewer sprites)
do
	local function make(name, props)
		return { name = name, props = props, size = props.Size, pools = {} }
	end
	local NS, NK = NumberSequence.new, NumberSequenceKeypoint.new
	local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
	local function lace(props)
		props.Texture = "rbxassetid://126067312778918"
		props.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
		props.FlipbookMode = Enum.ParticleFlipbookMode.Loop
		props.FlipbookFramerate = NumberRange.new(0)
		props.FlipbookStartRandom = true
		return props
	end
	HFX.jet = make("Jet", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(240, 247, 252)),
		LightEmission = 0.15,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NS(-2),
		Size = NS({ NK(0, 0.38), NK(1, 0.16) }),
		Transparency = NS({ NK(0, 0), NK(0.7, 0.15), NK(1, 1) }),
		Lifetime = NumberRange.new(0.45, 0.8),
		SpreadAngle = Vector2.new(30, 30),
		Acceleration = Vector3.new(0, -60, 0),
		Drag = 0.3,
		ZOffset = 0.25,
	})
	HFX.drop = make("Drop", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
		LightEmission = 0.15,
		Size = NS({ NK(0, 0.16), NK(1, 0.1) }),
		Transparency = NS({ NK(0, 0), NK(0.8, 0.2), NK(1, 1) }),
		Lifetime = NumberRange.new(0.6, 1.1),
		SpreadAngle = Vector2.new(45, 45),
		Acceleration = Vector3.new(0, -50, 0),
		Drag = 0.4,
		ZOffset = 0.2,
	})
	HFX.foam = make("Foam", lace({
		Color = ColorSequence.new(Color3.fromRGB(245, 250, 252)),
		LightEmission = 0.1,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Size = NS({ NK(0, 3), NK(1, 10) }),
		Transparency = NS({ NK(0, 0.15), NK(0.5, 0.45), NK(1, 1) }),
		Lifetime = NumberRange.new(1.4, 2),
		Speed = NumberRange.new(0.01),
		SpreadAngle = Vector2.new(0, 0),
		Rotation = NumberRange.new(0, 360),
		ZOffset = 0.35,
	}))
	HFX.boil = make("Boil", lace({
		Color = ColorSequence.new(Color3.fromRGB(248, 252, 255)),
		LightEmission = 0.05,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Size = NS({ NK(0, 1.1, 0.35), NK(1, 2.4, 0.6) }),
		Transparency = NS({ NK(0, 0.3), NK(0.25, 0.4), NK(0.7, 0.78), NK(1, 1) }),
		Lifetime = NumberRange.new(0.6, 1),
		Speed = NumberRange.new(0.01),
		SpreadAngle = Vector2.new(0, 0),
		Rotation = NumberRange.new(0, 360),
		ZOffset = 0.35,
	}))
	-- (idle lapping: softer than the wake's foam - it washes in, then dissolves slowly)
	HFX.lap = make("Lap", lace({
		Color = ColorSequence.new(Color3.fromRGB(245, 250, 252)),
		LightEmission = 0.05,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Size = NS({ NK(0, 2.6, 0.6), NK(1, 6, 1.2) }),
		Transparency = NS({ NK(0, 1), NK(0.15, 0.45), NK(0.55, 0.65), NK(1, 1) }),
		Lifetime = NumberRange.new(1.8, 2.8),
		Speed = NumberRange.new(0.01),
		SpreadAngle = Vector2.new(0, 0),
		Rotation = NumberRange.new(0, 360),
		ZOffset = 0.35,
	}))
	HFX.mist = make("Mist", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(235, 242, 247)),
		LightEmission = 0,
		Size = NS({ NK(0, 2), NK(1, 5.5) }),
		Transparency = NS({ NK(0, 0.6), NK(0.5, 0.8), NK(1, 1) }),
		Lifetime = NumberRange.new(1, 1.6),
		SpreadAngle = Vector2.new(70, 70),
		Acceleration = Vector3.new(0, 1.2, 0),
		Drag = 2.5,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-30, 30),
		ZOffset = 2,
	})
	local function scaled(seq, k)
		local kp = {}
		for _, p in ipairs(seq.Keypoints) do
			table.insert(kp, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k))
		end
		return NumberSequence.new(kp)
	end
	-- (a free emitter of this kind at this size - one that hasn't emitted in the last 0.12 s, so its last puff stays put;
	-- (2026-12-06, "make it way less laggy") sizes in steps of 0.25 (was 0.04: ~180 emitters at speed), up to 6 each)
	local function slotFor(f, scale)
		local q = math.max(0.25, math.floor(scale * 4 + 0.5) / 4)
		local pool = f.pools[q]
		if not pool then
			pool = {}
			f.pools[q] = pool
		end
		local clock = os.clock()
		local oldest
		for _, slot in ipairs(pool) do
			if clock - slot.t >= 0.12 then
				return slot
			end
			if not oldest or slot.t < oldest.t then
				oldest = slot
			end
		end
		if #pool >= 6 then
			return oldest
		end
		local att = Instance.new("Attachment")
		att.Name = "RaftWaterFx_" .. f.name .. "_" .. q
		local e = Instance.new("ParticleEmitter")
		e.Enabled = false
		for k, v in pairs(f.props) do
			e[k] = v
		end
		e.Size = q ~= 1 and scaled(f.size, q) or f.size
		e.Parent = att
		att.Parent = workspace.Terrain
		local slot = { att = att, e = e, t = -1 }
		table.insert(pool, slot)
		return slot
	end
	function HFX.emit(kind, at, n, scale, smin, smax, dir, life)
		local f = HFX[kind]
		local cam = workspace.CurrentCamera
		local d = cam and (cam.CFrame.Position - at).Magnitude or 0
		if not f or d > FX_RANGE then
			return
		end
		n = math.floor(n * HFX.budget * math.clamp(1.25 - d / 160, 0.35, 1) + rng:NextNumber())
		if n <= 0 then
			return
		end
		local slot = slotFor(f, scale or 1)
		slot.t = os.clock()
		slot.att.WorldCFrame = dir and CFrame.lookAt(at, at + dir) * CFrame.Angles(-math.pi / 2, 0, 0) or CFrame.new(at)
		if smin then
			slot.e.Speed = NumberRange.new(smin, smax or smin)
		end
		slot.e.Lifetime = life or f.props.Lifetime
		slot.e:Emit(n)
	end
end

-- the water surface at a spot (a ray down onto the terrain's water from above); nil = no water there
local waterRay = RaycastParams.new()
waterRay.FilterType = Enum.RaycastFilterType.Include
waterRay.FilterDescendantsInstances = { workspace.Terrain }
waterRay.IgnoreWater = false
local function surfaceAt(p)
	local hit = workspace:Raycast(Vector3.new(p.X, p.Y + 10, p.Z), Vector3.new(0, -24, 0), waterRay)
	if hit and hit.Material == Enum.Material.Water then
		return Vector3.new(p.X, hit.Position.Y, p.Z)
	end
	return nil
end
local LIFT = workspace.Terrain.WaterWaveSize * 0.7 + 0.04

-- how long water thrown up at v studs/s takes to fall back to where it started (PlayerWaterFx's backDown): thrown water
-- lives just that long, so none of it sinks into the water and shows half
local function backDown(v, g, drag)
	local y, t = 0, 0
	repeat
		v -= (g + v * drag * math.log(2)) / 60
		y += v / 60
		t += 1 / 60
	until y <= 0 or t > 2
	return t
end

-- ============================================================================================
-- the raft's spots (in its RootPart's space: +Z the bow, X across; side logs at X +-10.55, 29.9 long round Z 1.3,
-- ~3.8 thick; rudder at Z -12.9)
-- ============================================================================================
local LOG_X, LOG_R = 10.55, 1.9
local BOW_Z, STERN_Z = 16.2, -13.6
local RUDDER_Z = -13.2
local TICK = 1 / 16 -- (each source emits at most this often: fewer, fuller puffs - the emitters' 0.12 s rule)

local state = {}

-- (2026-12-06, user video 12_25_45: "make it build proof ... the vfx also applies to the builds and not go through them")
-- the raft's builds (workspace.Buildings, Raft / OnRaft = this raft's RaftId) as boxes in its RootPart's space, looked up
-- again every second: nothing is put on the water under a build or thrown into one, the wake runs along the outside of
-- the whole thing (logs + platforms), and platforms out in front push up white water and spray along their front edge.
local HULL_X = LOG_X + LOG_R
-- (2026-12-06, "make it way less laggy") which builds belong to which raft, kept up to date by events (a build added /
-- removed, its Raft / OnRaft changing) - the old once-a-second look through every build on the map is gone
local raftBuilds = {} -- [raftId] = { [model] = true }
local buildsChanged = {} -- [raftId] = true when its list changed
local buildOf = {} -- [model] = the raft id it is filed under
local function file(b)
	local id = b:GetAttribute("OnRaft") or b:GetAttribute("Raft")
	local was = buildOf[b]
	if was == id then
		return
	end
	if was ~= nil and raftBuilds[was] then
		raftBuilds[was][b] = nil
		buildsChanged[was] = true
	end
	buildOf[b] = id
	if id ~= nil then
		raftBuilds[id] = raftBuilds[id] or {}
		raftBuilds[id][b] = true
		buildsChanged[id] = true
	end
end
local function watchBuild(b)
	if not b:IsA("Model") then
		return
	end
	file(b)
	b:GetAttributeChangedSignal("Raft"):Connect(function()
		file(b)
	end)
	b:GetAttributeChangedSignal("OnRaft"):Connect(function()
		file(b)
	end)
end
task.spawn(function()
	local folder = workspace:WaitForChild("Buildings")
	folder.ChildAdded:Connect(watchBuild)
	folder.ChildRemoved:Connect(function(b)
		local id = buildOf[b]
		if id ~= nil and raftBuilds[id] then
			raftBuilds[id][b] = nil
			buildsChanged[id] = true
		end
		buildOf[b] = nil
	end)
	for _, b in ipairs(folder:GetChildren()) do
		watchBuild(b)
	end
end)
local function hullOf(model, cf, st)
	local now = os.clock()
	local id = model:GetAttribute("RaftId")
	if st.boxes and not (id ~= nil and buildsChanged[id]) and now - st.boxesAt < 5 then
		return st.boxes
	end
	if id ~= nil then
		buildsChanged[id] = nil
	end
	local boxes = {}
	if id ~= nil and raftBuilds[id] then
		for b in pairs(raftBuilds[id]) do
			if b.Parent then
				local ok, bcf, size = pcall(b.GetBoundingBox, b)
				if ok then
					local x0, x1, z0, z1, y0 = math.huge, -math.huge, math.huge, -math.huge, math.huge
					for i = 0, 7 do
						local c = Vector3.new(i % 2 == 0 and -0.5 or 0.5, i % 4 < 2 and -0.5 or 0.5, i < 4 and -0.5 or 0.5) * size
						local p = cf:PointToObjectSpace(bcf * c)
						x0, x1 = math.min(x0, p.X), math.max(x1, p.X)
						z0, z1 = math.min(z0, p.Z), math.max(z1, p.Z)
						y0 = math.min(y0, p.Y)
					end
					table.insert(boxes, { x0 = x0, x1 = x1, z0 = z0, z1 = z1, y0 = y0 })
				end
			end
		end
	end
	st.boxes, st.boxesAt = boxes, now
	return boxes
end
-- is (x, z) under one of the builds (m: how far round them counts)
local function covered(boxes, x, z, m)
	for _, b in ipairs(boxes) do
		if x > b.x0 - m and x < b.x1 + m and z > b.z0 - m and z < b.z1 + m then
			return true
		end
	end
	return false
end
-- is (x, z) on the raft itself (the logs) or under a build
local function onHull(boxes, x, z, m)
	return (math.abs(x) < HULL_X + m and z > STERN_Z - m and z < BOW_Z + m) or covered(boxes, x, z, m)
end

-- idle lapping (2026-12-06, user: "add idle vfx"): the swell washing against the logs while it sits still - soft foam
-- patches hugging the outside of the logs (sides and ends) that wash in and dissolve, ~5 a second round the whole raft,
-- and about once a second a small slap: a few drops tossed up off a log's side and a bit of white water. Nothing under a
-- build. idle = 1 sitting still .. 0 under way.
local function idleFx(model, root, st, T, idle)
	if idle < 0.05 then
		return
	end
	local cf = root.CFrame
	local b, r = cf:VectorToWorldSpace(Vector3.zAxis), cf:VectorToWorldSpace(Vector3.xAxis)
	local bow = Vector3.new(b.X, 0, b.Z).Unit
	local side = Vector3.new(r.X, 0, r.Z).Unit
	local boxes = hullOf(model, cf, st)
	local len, wid = BOW_Z - STERN_Z, HULL_X * 2
	-- (a spot on the water just off the logs, anywhere round them - the long sides more often than the ends)
	local function spot(off)
		local u = rng:NextNumber() * (len + wid) * 2
		local x, z, out
		if u < len * 2 then
			local sx = u < len and 1 or -1
			x, z, out = sx * (HULL_X + off), STERN_Z + rng:NextNumber() * len, side * sx
		else
			local sz = u < len * 2 + wid and 1 or -1
			x, z, out = rng:NextNumber(-HULL_X, HULL_X), sz > 0 and BOW_Z + off or STERN_Z - off, bow * sz
		end
		if covered(boxes, x, z, 0.3) then
			return nil
		end
		return surfaceAt(cf.Position + side * x + bow * z), out
	end
	if rng:NextNumber() < 5 * T * idle then
		local p = spot(rng:NextNumber(0.1, 0.9))
		if p then
			HFX.emit("lap", p + Vector3.new(0, LIFT + 0.02, 0), 2, rng:NextNumber() < 0.5 and 0.25 or 0.5)
		end
	end
	st.slapIn = (st.slapIn or rng:NextNumber(0.3, 1.4)) - T
	if st.slapIn <= 0 then
		st.slapIn = rng:NextNumber(0.6, 1.6)
		if rng:NextNumber() < idle then
			local p, out = spot(0.15)
			if p then
				local dir = (out * 0.45 + Vector3.yAxis).Unit
				local v1, v2 = 4.5, 7.5 -- (up ~0.2-0.55 studs: 1.5-3.5 fell back in 0.08 s - too quick to see)
				local life = backDown((v1 + v2) / 2 * dir.Y, 50, 0.4)
				HFX.emit("drop", p + Vector3.new(0, 0.1, 0), 8, 0.55, v1, v2, dir, NumberRange.new(life * 0.8, life))
				HFX.emit("boil", p + Vector3.new(0, LIFT, 0) + out * 0.3, 3, 0.6)
			end
		end
	end
end

local function step(model, root, dt)
	local st = state[model]
	if not st then
		st = { acc = 0, s = 0, c = 0 }
		state[model] = st
	end
	local speed = tonumber(model:GetAttribute("BoatSpeed")) or 0
	local steer = tonumber(model:GetAttribute("BoatSteer")) or 0
	local sailing = model:GetAttribute("Moored") ~= true
	-- (how hard it's going: 0 at a crawl .. 1 at top speed, eased so it never pops on or off)
	local want = sailing and math.clamp((math.abs(speed) - 3) / 40, 0, 1) or 0
	st.s += (want - st.s) * math.min(1, dt * 3)
	local churn = sailing and math.clamp((math.abs(steer) - 0.25) / 0.75, 0, 1) * math.clamp((math.abs(speed) - 8) / 20, 0, 1) or 0
	st.c += (churn - st.c) * math.min(1, dt * 4)
	st.acc += dt
	if st.acc < TICK then
		return
	end
	local T = st.acc
	st.acc = 0
	local s, c = st.s, st.c
	-- (idle lapping: full sitting still, gone by 6 studs/s - the wake takes over; none out of the water)
	idleFx(model, root, st, T, model:GetAttribute("Afloat") == false and 0 or 1 - math.clamp(math.abs(speed) / 6, 0, 1))
	if s < 0.02 and c < 0.02 then
		return
	end
	-- (the raft's own axes, level: +Z the bow, +X its right side)
	local cf = root.CFrame
	local b = cf:VectorToWorldSpace(Vector3.zAxis)
	local r = cf:VectorToWorldSpace(Vector3.xAxis)
	local bow = Vector3.new(b.X, 0, b.Z).Unit
	local side = Vector3.new(r.X, 0, r.Z).Unit
	local fwd = speed >= 0
	local lead = fwd and 1 or -1
	local boxes = hullOf(model, cf, st)
	local function at(x, z)
		return surfaceAt(cf.Position + side * x + bow * z)
	end
	-- (open water at (x, z): not under the raft or a build - else nothing goes there)
	local function open(x, z, m)
		return not covered(boxes, x, z, m or 0.3)
	end
	-- the whole thing's length (logs + builds) and its outer edge at z on one side
	local zmin, zmax = STERN_Z, BOW_Z
	for _, bx in ipairs(boxes) do
		zmin, zmax = math.min(zmin, bx.z0), math.max(zmax, bx.z1)
	end
	local function edgeAt(z, sx)
		local e = (z >= STERN_Z and z <= BOW_Z) and HULL_X or nil
		for _, bx in ipairs(boxes) do
			if z >= bx.z0 and z <= bx.z1 then
				local o = sx > 0 and bx.x1 or -bx.x0
				e = e and math.max(e, o) or o
			end
		end
		return e
	end

	for _, sx in ipairs({ 1, -1 }) do
		local out = side * sx
		local x = LOG_X * sx
		-- 1) bow spray: going ahead, at the nose of each side log (not when a build covers it or is in the way)
		if fwd and s > 0.03 and open(x + sx * LOG_R * 0.8, BOW_Z - 0.8, 1) and open(x + sx * (LOG_R + 2.5), BOW_Z + 2, 1) then
			local nose = at(x + sx * LOG_R * 0.8, BOW_Z - 0.8)
			if nose then
				local p = nose + Vector3.new(0, 0.15, 0)
				local dir = (out * 0.85 + bow * (0.55 + 0.5 * s) + Vector3.yAxis * (0.9 + 0.5 * s)).Unit
				local v1, v2 = 5 + 8 * s, 10 + 14 * s
				local life = backDown((v1 + v2) / 2 * dir.Y, 60, 0.3)
				HFX.emit("jet", p, (14 + 46 * s) * T * s, 1.1 + 0.9 * s, v1, v2, dir, NumberRange.new(life * 0.8, life))
				HFX.emit("drop", p, (24 + 70 * s) * T * s, 1.3 + 0.6 * s, v1 * 0.8, v2, dir, NumberRange.new(life * 0.8, life * 1.05))
				-- (the white water where the log pushes into it - at the nose and a little out along the side)
				HFX.emit("boil", nose + Vector3.new(0, LIFT, 0) + out * (LOG_R * 0.6), (8 + 14 * s) * T, 2.2 + 2 * s)
				if s > 0.45 then
					HFX.emit("mist", p + Vector3.new(0, 0.6 + 0.8 * s, 0) + out * 0.8, 3 * (s - 0.3) * T, 0.8 + 0.5 * s, 1, 3)
				end
			end
		end
		-- 2) foam wake: patches peeling off along the outside of the whole raft (logs and builds), front to back (each
		-- stays where it was laid)
		local len = zmax - zmin
		local wz = fwd and (zmax - rng:NextNumber() * len * (0.35 + 0.65 * s)) or (zmin + rng:NextNumber() * len * (0.35 + 0.65 * s))
		local e = edgeAt(wz, sx)
		if e then
			local wx = sx * (e + rng:NextNumber() * (0.6 + 1.6 * s))
			local wp = open(wx, wz) and at(wx, wz)
			if wp then
				local life = math.clamp(28 / math.max(math.abs(speed), 1), 0.8, 2)
				HFX.emit("foam", wp + Vector3.new(0, LIFT + 0.02, 0), (10 + 20 * s) * T, 0.35 + 0.3 * s, nil, nil, nil, NumberRange.new(life * 0.8, life))
			end
		end
		-- the wash off the log's tail: white boil breaking up behind it (behind the build there, if one covers it)
		local tx = x + sx * rng:NextNumber() * 1.2
		local tz = fwd and STERN_Z - 0.5 or BOW_Z + 0.5
		for _, bx in ipairs(boxes) do
			if tx > bx.x0 - 0.5 and tx < bx.x1 + 0.5 and (fwd and bx.z0 - 0.5 < tz or not fwd and bx.z1 + 0.5 > tz) and (fwd and bx.z1 > tz or not fwd and bx.z0 < tz) then
				tz = fwd and bx.z0 - 0.5 or bx.z1 + 0.5
			end
		end
		local tail = open(tx, tz) and at(tx, tz)
		if tail then
			HFX.emit("boil", tail + Vector3.new(0, LIFT, 0), (6 + 14 * s) * T * s, 2.4 + 2.4 * s)
		end
	end
	-- the stern between the logs: a little churned water behind the middle logs
	local mx, mz = rng:NextNumber(-7, 7), fwd and STERN_Z + 2 or BOW_Z - 4
	local mid = open(mx, mz) and at(mx, mz)
	if mid and fwd then
		HFX.emit("boil", mid + Vector3.new(0, LIFT, 0), 8 * T * s, 1.8 + 1.6 * s)
	end
	-- 1b) platforms out in front: the flat front edge of a build that meets the water first shoves up white water and
	-- low spray along it (only where nothing else is in front of it and it sits down at the water)
	if s > 0.03 and #boxes > 0 then
		local surf = at(0, 0)
		local waterY = surf and cf:PointToObjectSpace(surf).Y
		local leading = {}
		for _, bx in ipairs(boxes) do
			local fz = fwd and bx.z1 + 0.6 or bx.z0 - 0.6
			if waterY and bx.y0 < waterY + 1.2 and bx.x1 - bx.x0 > 1 and not onHull(boxes, (bx.x0 + bx.x1) / 2, fz, 0.2) then
				table.insert(leading, bx)
			end
		end
		local pick = #leading > 0 and leading[rng:NextInteger(1, #leading)]
		local share = math.min(#leading, 3)
		for _, bx in ipairs(pick and { pick } or {}) do
			local fz = fwd and bx.z1 + 0.6 or bx.z0 - 0.6
			local w = bx.x1 - bx.x0
			if waterY and bx.y0 < waterY + 1.2 and w > 1 then
				local fx = rng:NextNumber(bx.x0 + 0.3, bx.x1 - 0.3)
				if not onHull(boxes, fx, fz, 0.2) then
					local fp = at(fx, fz)
					if fp then
						local k = math.min(w / 8, 1.5) * share -- (wider edge, more water; one platform a tick stands for the rest)
						HFX.emit("boil", fp + Vector3.new(0, LIFT, 0), (8 + 14 * s) * T * k, 2.2 + 2 * s)
						local dir = (bow * lead * (0.8 + 0.4 * s) + side * rng:NextNumber(-0.35, 0.35) + Vector3.yAxis * (0.8 + 0.4 * s)).Unit
						local v1, v2 = 4 + 6 * s, 8 + 10 * s
						local life = backDown((v1 + v2) / 2 * dir.Y, 60, 0.3)
						local p = fp + Vector3.new(0, 0.15, 0)
						HFX.emit("drop", p, (16 + 50 * s) * T * s * k, 1.2 + 0.6 * s, v1 * 0.8, v2, dir, NumberRange.new(life * 0.8, life * 1.05))
						HFX.emit("jet", p, (8 + 26 * s) * T * s * k, 1 + 0.8 * s, v1, v2, dir, NumberRange.new(life * 0.8, life))
					end
				end
			end
		end
	end
	-- 3) rudder churn: steering hard at speed - white water at the blade, thrown to the side it sweeps (not when a build
	-- sits over the rudder or in the way it throws)
	if c > 0.03 then
		local push = steer >= 0 and -1 or 1
		local r = open(0, RUDDER_Z - 0.6, 0.8) and open(push * 3, RUDDER_Z - 1, 0.8) and at(0, RUDDER_Z - 0.6)
		if r then
			local pv = side * push
			HFX.emit("boil", r + Vector3.new(0, LIFT, 0) + pv * 0.6, (8 + 12 * c) * T, 2 + 1.6 * c)
			local dir = (pv + Vector3.yAxis * 0.9 - bow * 0.3).Unit
			local life = backDown(6 * dir.Y, 50, 0.4)
			HFX.emit("drop", r + Vector3.new(0, 0.1, 0), 26 * c * T, 0.9, 4, 8, dir, NumberRange.new(life * 0.8, life))
			HFX.emit("jet", r + Vector3.new(0, 0.1, 0), 10 * c * T, 0.7, 5, 8, dir, NumberRange.new(life * 0.7, life * 0.9))
		end
	end
end

RunService.RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera
	for _, model in ipairs(CollectionService:GetTagged("Raft")) do
		local root = model:FindFirstChild("RootPart")
		if root and model:IsDescendantOf(workspace) and cam and (cam.CFrame.Position - root.Position).Magnitude < FX_RANGE + 40 then
			step(model, root, dt)
		else
			state[model] = nil
		end
	end
	for model in pairs(state) do
		if not model.Parent then
			state[model] = nil
		end
	end
end)
