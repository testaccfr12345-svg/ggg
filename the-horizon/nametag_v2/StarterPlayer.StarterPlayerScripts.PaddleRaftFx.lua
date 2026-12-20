-- PaddleRaftFx (LocalScript - StarterPlayer.StarterPlayerScripts) - the water round the small paddled log raft
-- (PaddleRaftServer / PaddleRaftClient), 2026-12-06. User: "splashes when the blade goes in and comes out ... a small foam
-- splash and drip a little when the blade lifts out, in the same lacy foam style as the big raft" / "a wake behind the
-- raft, same style" / "other vfx you think are needed". The same particles as RaftWaterFx / PlayerWaterFx (thin white
-- jets, fine drops, lacy foam / boil patches from the lace flipbook, soft mist - no rings, no trails, no lines):
--
--   blade in     - where the blade cuts the water: a short burst of jets and drops, white boil and a foam patch
--   pulling      - white water boiling off the blade while it pulls, lacy foam left behind where it went (stays put)
--   blade out    - a lift of drops and a little boil where it leaves, then the blade drips for a moment as it swings on
--   wake         - lacy foam peeling off along both sides of the logs and white wash behind the stern, more the faster
--                  it goes; going back, the other way round
--   bow wave     - white water pushed up at the front logs, a little spray at speed
--   idle lapping - sitting still: soft lacy foam patches coming and going round the logs where the swell laps at them,
--                  and now and then a little slap of drops off a log's side (2026-12-06, user: "add idle vfx"); it fades
--                  out once it's paddled along
--
-- Every bit sits on the water at its own spot (a ray onto the water there, a small LIFT + ZOffset so wave crests don't
-- cut it), and thrown water is gone by the time it falls back to the water. Rafts within FX_RANGE of the camera; the
-- blade is read off the paddle part itself (PaddleRaftClient moves it on every screen), the speed is PaddleRaftServer's
-- PaddleSpeed. Looks only.
-- Sounds (UPDATE 123, the user's ElevenLabs takes - SND.ids): the paddle going in on every stroke (no lift-out sound -
-- the user's call), an idle water loop (no moving-water loop - removed, the user's call), the odd
-- creak of the logs and a thump when someone sits down / gets off (those two silent until uploaded). All kept low. 3D.

local RunService = game:GetService("RunService")

local FX_RANGE = 180
local rng = Random.new()

-- ============================================================================================
-- the particles - RaftWaterFx's own kinds and look (copied, so they match)
-- ============================================================================================
local HFX = { budget = 0.55 }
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
	-- sizes in steps of 0.25, up to 6 each)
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
		att.Name = "PaddleRaftFx_" .. f.name .. "_" .. q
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

-- how long water thrown up at v studs/s takes to fall back to where it started, and how long a drop takes to fall h
-- studs (from rest): thrown water lives just that long, so none of it sinks into the water and shows half
local function backDown(v, g, drag)
	local y, t = 0, 0
	repeat
		v -= (g + v * drag * math.log(2)) / 60
		y += v / 60
		t += 1 / 60
	until y <= 0 or t > 2
	return t
end
local function fallTime(h, v, g, drag)
	local y, t = h, 0
	repeat
		v -= (g + v * drag * math.log(2)) / 60
		y += v / 60
		t += 1 / 60
	until y <= 0 or t > 2
	return t
end

-- the paddle mesh (as in PaddleRaftServer): handle end and blade tip in its own space; the blade is its last ~2 studs
local P_HANDLE, P_TIP = Vector3.new(2.5, 0, -2.3), Vector3.new(-2.4, 0, 2.2)
local P_AXIS = (P_TIP - P_HANDLE).Unit
local P_BLADE = P_TIP - P_AXIS * 2
local TICK = 1 / 16 -- (each source emits at most this often: fewer, fuller puffs - the emitters' 0.12 s rule)

-- ============================================================================================
-- the sounds - each plays a slice of its take (PlaybackRegion) with a short fade in/out; 0 = not uploaded: silent
-- ============================================================================================
local SND = {
	ids = { stroke = 82509833890575, idle = 72284088498406, creak = 0, board = 0 },
	-- [name] = { slice start, slice end (s, in the take), volume, fade in, fade out }  (the user found them too loud: low)
	cut = {
		stroke = { 0, 3, 0.35, 0, 0.6 },
		board = { 0, 1.15, 0.35, 0, 0.15 },
		creak = { 0, 1.37, 0.25, 0, 0.15 },
	},
	-- the water loops: volume and pitch at rest -> at full speed (st.s 0..1), smoothed
	loops = {
		{ name = "idle", vol0 = 0.12, vol1 = 0.04, pitch0 = 1, pitch1 = 1 },
	},
	SEATS = { "PaddleSeat", "RaftPassengerSeat" },
}
local function occupantOf(model, name)
	local seat = model:FindFirstChild(name)
	return seat and (seat:IsA("Seat") or seat:IsA("VehicleSeat")) and seat.Occupant or nil
end
function SND.new(st, model, root)
	local s = { fades = {}, occ = {}, nextCreak = os.clock() + rng:NextNumber(3, 7), loopV = {} }
	s.att = Instance.new("Attachment")
	s.att.Name = "PaddleRaftSounds"
	s.att.Parent = root
	s.bladeAtt = Instance.new("Attachment")
	s.bladeAtt.Name = "PaddleRaftBladeSounds"
	s.bladeAtt.Parent = root
	local function make(name, att, looped)
		local id = SND.ids[name]
		if not id or id == 0 then
			return nil
		end
		local snd = Instance.new("Sound")
		snd.Name = name
		snd.SoundId = "rbxassetid://" .. id
		snd.RollOffMode = Enum.RollOffMode.InverseTapered
		snd.RollOffMinDistance = 8
		snd.RollOffMaxDistance = 110
		snd.Looped = looped or false
		snd.Volume = 0
		snd.Parent = att
		return snd
	end
	s.stroke = { make("stroke", s.bladeAtt), make("stroke", s.bladeAtt) } -- (two, so a stroke's tail isn't cut off)
	s.board = { make("board", s.att) }
	s.creak = { make("creak", s.att) }
	s.idle = make("idle", s.att, true)
	for _, name in ipairs(SND.SEATS) do
		s.occ[name] = occupantOf(model, name) or false
	end
	st.snd = s
end
function SND.play(s, name, vol, start)
	local list, c = s[name], SND.cut[name]
	local snd = list and list[1]
	if not snd then
		return
	end
	if #list > 1 then
		table.insert(list, table.remove(list, 1))
	end
	start = start or c[1]
	snd.PlaybackRegionsEnabled = true
	snd.PlaybackRegion = NumberRange.new(start, start + c[2] - c[1])
	snd.PlaybackSpeed = rng:NextNumber(0.94, 1.06)
	snd.Volume = c[4] > 0 and 0 or c[3] * (vol or 1)
	snd.TimePosition = start
	snd:Play()
	s.fades[snd] = { t = 0, len = (c[2] - c[1]) / snd.PlaybackSpeed, vol = c[3] * (vol or 1), fin = c[4], fout = c[5] }
end
-- the blade going in (the stroke: harder pulls louder), from where it cuts the water; nothing when it comes out
function SND.blade(s, cut, wet, v)
	if wet then
		s.bladeAtt.WorldPosition = cut
		SND.play(s, "stroke", math.clamp(0.6 + v / 12, 0.6, 1.1))
	end
end
function SND.update(st, model, root, dt)
	if not st.snd then
		SND.new(st, model, root)
	end
	local s = st.snd
	local now = os.clock()
	for snd, f in pairs(s.fades) do
		f.t += dt
		if f.t >= f.len then
			snd:Stop()
			s.fades[snd] = nil
		else
			local a = f.fin > 0 and math.min(1, f.t / f.fin) or 1
			snd.Volume = f.vol * math.min(a, (f.len - f.t) / math.max(f.fout, 0.01), 1)
		end
	end
	-- the water: the idle loop, a little quieter as it speeds up
	for _, l in ipairs(SND.loops) do
		local snd = s[l.name]
		if snd then
			local v = s.loopV[l.name] or 0
			v += (l.vol0 + (l.vol1 - l.vol0) * st.s - v) * math.min(1, dt * 2)
			s.loopV[l.name] = v
			snd.Volume = v
			snd.PlaybackSpeed = l.pitch0 + (l.pitch1 - l.pitch0) * st.s
			if not snd.Playing then
				snd.TimePosition = rng:NextNumber(0, 12)
				snd:Play()
			end
		end
	end
	-- someone sitting down / getting off
	local busy = st.s > 0.05
	for _, name in ipairs(SND.SEATS) do
		local occ = occupantOf(model, name) or false
		if occ ~= s.occ[name] then
			SND.play(s, "board", occ and 1 or 0.6)
			s.occ[name] = occ
		end
		busy = busy or occ ~= false
	end
	-- the logs creak now and then while it's in use
	if now >= s.nextCreak then
		s.nextCreak = now + rng:NextNumber(4, 9)
		if busy then
			SND.play(s, "creak", 0.6 + 0.6 * st.s)
		end
	end
end
function SND.stop(st)
	local s = st.snd
	if s then
		for snd in pairs(s.fades) do
			snd:Stop()
		end
		table.clear(s.fades)
		for _, l in ipairs(SND.loops) do
			if s[l.name] then
				s[l.name]:Stop()
			end
		end
		table.clear(s.loopV)
	end
end

-- ============================================================================================
-- the rafts (PaddleRaftServer's RaftRoot inside each paddled raft model)
-- ============================================================================================
local rafts = {} -- [root] = state
local function track(d)
	if d.Name == "RaftRoot" and d:IsA("BasePart") and d.Parent and d.Parent.Name == "raft" then
		rafts[d] = rafts[d] or { acc = 0, bladeAcc = 0, s = 0, wet = false, drip = 0 }
	end
end
workspace.DescendantAdded:Connect(track)
for _, d in ipairs(workspace:GetDescendants()) do
	track(d)
end

-- the logs' extent in the root's space (forward = -Z): half width, half length - measured once
local function measure(st, model, root)
	local halfX, halfZ = 0, 0
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Name:match("^log") then
			local lc, sz = root.CFrame:ToObjectSpace(p.CFrame), p.Size
			local hx = (math.abs(lc.RightVector.X) * sz.X + math.abs(lc.UpVector.X) * sz.Y + math.abs(lc.LookVector.X) * sz.Z) / 2
			local hz = (math.abs(lc.RightVector.Z) * sz.X + math.abs(lc.UpVector.Z) * sz.Y + math.abs(lc.LookVector.Z) * sz.Z) / 2
			halfX = math.max(halfX, math.abs(lc.X) + hx)
			halfZ = math.max(halfZ, math.abs(lc.Z) + hz)
		end
	end
	if halfX > 0 then
		st.halfX, st.halfZ = halfX, halfZ
	end
end

-- the blade: in / pulling / out / dripping
local function blade(st, model, root, dt)
	local holder = model:FindFirstChild("paddle")
	local paddle = holder and (holder:IsA("BasePart") and holder or holder:FindFirstChildWhichIsA("BasePart"))
	local waterY = model:GetAttribute("WaterY")
	if not paddle or not waterY then
		return
	end
	local cf = paddle.CFrame
	local tip, top = cf * P_TIP, cf * P_BLADE
	-- (where the blade cuts the water: on the line top -> tip at the water's height)
	local k = top.Y ~= tip.Y and math.clamp((top.Y - waterY) / (top.Y - tip.Y), 0, 1) or 1
	local cut = top:Lerp(tip, k)
	local cutV = st.cut and (cut - st.cut) / math.max(dt, 1 / 240) or Vector3.zero
	st.cut = cut
	local hv = Vector3.new(cutV.X, 0, cutV.Z)
	local out = Vector3.new(cut.X - root.Position.X, 0, cut.Z - root.Position.Z)
	out = out.Magnitude > 0.1 and out.Unit or Vector3.xAxis
	local depth = waterY - tip.Y
	local wet = st.wet and depth > -0.02 or (not st.wet and depth > 0.1)
	-- the stroke sound ("it plays when it doesn't even hit the water" - a resting paddle bobbing with the raft, or the
	-- swing over the logs, crossed the 0.1 line): once per stroke (PaddleRaftServer's StrokeT), only around the catch
	-- (from just before the swing ends to 0.35 s into the dip), only beside the logs, and only clearly under (past the
	-- waves)
	local strokeT = model:GetAttribute("StrokeT")
	if st.snd and strokeT and strokeT ~= st.sndStroke and depth > 0.3 then
		local el = workspace:GetServerTimeNow() - strokeT
		local swing = tonumber(model:GetAttribute("StrokeSwing")) or 0.2
		local lc = root.CFrame:PointToObjectSpace(cut)
		local beside = not st.halfX or math.abs(lc.X) > st.halfX + 0.1 or math.abs(lc.Z) > st.halfZ + 0.1
		if el >= swing - 0.1 and el <= swing + 0.35 and beside then
			st.sndStroke = strokeT
			SND.blade(st.snd, cut, true, Vector3.new(cutV.X, 0, cutV.Z).Magnitude)
		end
	end
	if wet ~= st.wet then
		st.wet = wet
		local p = surfaceAt(cut)
		if p then
			if wet then
				-- in: a short burst thrown up and out, white water and a foam patch where it went in
				local dir = (out * 0.6 + Vector3.yAxis * 1.1 - hv.Unit * (hv.Magnitude > 0.5 and 0.25 or 0)).Unit
				local life = backDown(6 * dir.Y, 55, 0.35)
				HFX.emit("jet", p + Vector3.new(0, 0.1, 0), 9, 0.55, 3.5, 7, dir, NumberRange.new(life * 0.7, life))
				HFX.emit("drop", p + Vector3.new(0, 0.1, 0), 16, 0.8, 2.5, 6.5, dir, NumberRange.new(life * 0.8, life * 1.05))
				HFX.emit("boil", p + Vector3.new(0, LIFT, 0), 6, 1.1)
				HFX.emit("foam", p + Vector3.new(0, LIFT + 0.02, 0), 3, 0.3, nil, nil, nil, NumberRange.new(1.2, 1.8))
			else
				-- out: drops lifted with it and a little boil where it left; then it drips as it swings on
				local up = (Vector3.yAxis * 1.2 + (hv.Magnitude > 0.5 and hv.Unit * 0.5 or Vector3.zero) + out * 0.2).Unit
				local life = backDown(3 * up.Y, 50, 0.4)
				HFX.emit("drop", p + Vector3.new(0, 0.1, 0), 12, 0.7, 1.5, 4, up, NumberRange.new(life * 0.8, life))
				HFX.emit("boil", p + Vector3.new(0, LIFT, 0), 4, 0.9)
				st.drip = 0.9
			end
		end
	end
	st.bladeAcc += dt
	if st.bladeAcc < TICK then
		return
	end
	local T = st.bladeAcc
	st.bladeAcc = 0
	if wet then
		-- pulling: white water off the blade, lacy foam left where it passed (only while it really moves through)
		local v = hv.Magnitude
		if v > 1.5 then
			local p = surfaceAt(cut)
			if p then
				local f = math.clamp(v / 10, 0.2, 1)
				HFX.emit("boil", p + Vector3.new(0, LIFT, 0), (6 + 10 * f) * T, 0.9 + 0.5 * f)
				HFX.emit("foam", p + Vector3.new(0, LIFT + 0.02, 0) - hv.Unit * 0.4, (4 + 8 * f) * T, 0.25 + 0.15 * f, nil, nil, nil, NumberRange.new(1.4, 2))
			end
		end
	elseif st.drip > 0 then
		-- dripping off the blade tip on its way forward (each drop gone as it reaches the water)
		st.drip -= T
		local h = tip.Y - waterY
		if h > 0.2 then
			local life = fallTime(h, 0.3, 50, 0.4)
			HFX.emit("drop", tip, 10 * T * math.clamp(st.drip / 0.9, 0.2, 1) * 2, 0.55, 0.1, 0.4, Vector3.new(0.05, 1, 0.03).Unit, NumberRange.new(life * 0.9, life))
		end
	end
end

-- idle lapping (2026-12-06, user: "add idle vfx"): as on the big raft - soft foam patches hugging the outside of the logs
-- that wash in and dissolve (~2.5 a second), and every second or two a small slap of drops off a log's side with a bit of
-- white water. idle = 1 sitting still .. 0 under way.
local function idleFx(st, root, T, idle)
	if idle < 0.05 or not st.halfX then
		return
	end
	local cf = root.CFrame
	local f, r = cf.LookVector, cf.RightVector
	local fwd = Vector3.new(f.X, 0, f.Z).Unit
	local side = Vector3.new(r.X, 0, r.Z).Unit
	local hx, hz = st.halfX, st.halfZ
	-- (a spot on the water just off the logs, anywhere round them - the long sides more often than the ends)
	local function spot(off)
		local u = rng:NextNumber() * (hz + hx) * 4
		local x, z, out
		if u < hz * 4 then
			local sx = u < hz * 2 and 1 or -1
			x, z, out = sx * (hx + off), rng:NextNumber(-hz, hz), side * sx
		else
			local sz = u < hz * 4 + hx * 2 and 1 or -1
			x, z, out = rng:NextNumber(-hx, hx), sz * (hz + off), fwd * sz
		end
		return surfaceAt(cf.Position + side * x + fwd * z), out
	end
	if rng:NextNumber() < 2.5 * T * idle then
		local p = spot(rng:NextNumber(0.1, 0.6))
		if p then
			HFX.emit("lap", p + Vector3.new(0, LIFT + 0.02, 0), 2, 0.25)
		end
	end
	st.slapIn = (st.slapIn or rng:NextNumber(0.4, 1.6)) - T
	if st.slapIn <= 0 then
		st.slapIn = rng:NextNumber(0.9, 2.2)
		if rng:NextNumber() < idle then
			local p, out = spot(0.1)
			if p then
				local dir = (out * 0.45 + Vector3.yAxis).Unit
				local v1, v2 = 4, 6.5 -- (up ~0.15-0.4 studs: 1.2-3 fell back in 0.08 s - too quick to see)
				local life = backDown((v1 + v2) / 2 * dir.Y, 50, 0.4)
				HFX.emit("drop", p + Vector3.new(0, 0.1, 0), 6, 0.5, v1, v2, dir, NumberRange.new(life * 0.8, life))
				HFX.emit("boil", p + Vector3.new(0, LIFT, 0) + out * 0.2, 2, 0.5)
			end
		end
	end
end

-- the wake and bow wave
local function wake(st, model, root, dt)
	local speed = tonumber(model:GetAttribute("PaddleSpeed")) or 0
	local want = math.clamp((math.abs(speed) - 1.5) / 11, 0, 1)
	st.s += (want - st.s) * math.min(1, dt * 3)
	st.acc += dt
	if st.acc < TICK then
		return
	end
	local T = st.acc
	st.acc = 0
	local s = st.s
	idleFx(st, root, T, 1 - math.clamp(math.abs(speed) / 4, 0, 1)) -- (idle lapping: gone by 4 studs/s)
	if s < 0.02 or not st.halfX then
		return
	end
	local cf = root.CFrame
	local f, r = cf.LookVector, cf.RightVector
	local fwd = Vector3.new(f.X, 0, f.Z).Unit -- (the way it faces)
	local side = Vector3.new(r.X, 0, r.Z).Unit
	local lead = speed >= 0 and 1 or -1
	local hx, hz = st.halfX, st.halfZ
	local function at(x, z) -- (x across, z ahead of the middle)
		return surfaceAt(cf.Position + side * x + fwd * z)
	end
	for _, sx in ipairs({ 1, -1 }) do
		-- foam peeling off along the outside of the logs, front to back (each patch stays where it was laid)
		local wz = lead * (hz - rng:NextNumber() * 2 * hz * (0.4 + 0.6 * s))
		local wp = at(sx * (hx + rng:NextNumber() * (0.3 + 0.9 * s)), wz)
		if wp then
			local life = math.clamp(16 / math.max(math.abs(speed), 1), 0.8, 2)
			HFX.emit("foam", wp + Vector3.new(0, LIFT + 0.02, 0), (8 + 14 * s) * T, 0.25 + 0.2 * s, nil, nil, nil, NumberRange.new(life * 0.8, life))
		end
	end
	-- white wash breaking up behind the stern
	local tp = at(rng:NextNumber(-hx * 0.8, hx * 0.8), -lead * (hz + 0.4))
	if tp then
		HFX.emit("boil", tp + Vector3.new(0, LIFT, 0), (5 + 10 * s) * T * s, 1.2 + 1.4 * s)
	end
	-- bow wave: white water pushed up at the front logs, a little spray thrown out at speed
	local nx = rng:NextNumber(-hx * 0.7, hx * 0.7)
	local np = at(nx, lead * (hz + 0.2))
	if np then
		HFX.emit("boil", np + Vector3.new(0, LIFT, 0), (4 + 10 * s) * T, 1.1 + 1.2 * s)
		if s > 0.45 then
			local out = side * (nx >= 0 and 1 or -1)
			local dir = (out * 0.8 + fwd * lead * 0.6 + Vector3.yAxis * 1.0).Unit
			local v1, v2 = 3 + 3 * s, 6 + 5 * s
			local life = backDown((v1 + v2) / 2 * dir.Y, 60, 0.3)
			HFX.emit("drop", np + Vector3.new(0, 0.15, 0), 22 * (s - 0.3) * T, 0.8, v1, v2, dir, NumberRange.new(life * 0.8, life))
			HFX.emit("jet", np + Vector3.new(0, 0.15, 0), 10 * (s - 0.3) * T, 0.55, v1, v2, dir, NumberRange.new(life * 0.7, life))
		end
	end
end

RunService.RenderStepped:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local cam = workspace.CurrentCamera
	for root, st in pairs(rafts) do
		local model = root.Parent
		if not model or not root:IsDescendantOf(workspace) then
			rafts[root] = nil
		elseif cam and (cam.CFrame.Position - root.Position).Magnitude < FX_RANGE + 30 then
			if not st.halfX then
				measure(st, model, root)
			end
			SND.update(st, model, root, dt)
			blade(st, model, root, dt)
			wake(st, model, root, dt)
		else
			st.cut, st.wet, st.drip = nil, false, 0
			SND.stop(st)
		end
	end
end)
