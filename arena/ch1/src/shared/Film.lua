-- THE HIT: plays the intro film LIGHT (125 s) and picture 5 "home" (ReplicatedStorage.Film, client). Camera: Shots, acting: CutData, words and faces: Subs, sounds: Cues, light: FilmLook, things: FilmThings.
-- Film.play(name, o) -> "end" | "skip" | "stop" | "error"   yields. name = "intro" | "home". o = { from = film second, to = film second } only for the preview tool
-- Film.at(T, name)     stands still at a film second (preview, light work). Film.at(nil) = over. The same again = the lamps are read again
-- Film.warm()          unpacks the acting and makes the men and the sets, call it behind the loading picture. Yields a moment, can be called again
-- Film.stop()          ends the running film now, everything is cleaned up
-- Stage.play("intro") does the same: whoever wants a scene only needs Stage
local RS = game:GetService("ReplicatedStorage")
local Encoding = game:GetService("EncodingService")
local here = script.Parent
local Core = require(here:WaitForChild("CutCore"))
local Shell = require(here:WaitForChild("SceneShell"))
local Things = require(here:WaitForChild("FilmThings"))
local Look = require(here:WaitForChild("FilmLook"))
local Lamps = require(here:WaitForChild("SceneLamps"))
local Shots = require(here:WaitForChild("Shots"))
local Cues = require(here:WaitForChild("Cues"))
local Cut = require(here:WaitForChild("Payback")) -- the list that is played: his story. The old shots and their acting are only its material
local Arms = require(here:WaitForChild("Arms"))
local Graphics = require(here:WaitForChild("Graphics"))
local GameRules = require(here:WaitForChild("GameRules"))
local HudText = require(here:WaitForChild("HudText"))
local Voice = require(here:WaitForChild("Voice"))
local Face = require(here:WaitForChild("Face"))
local Places = require(here:WaitForChild("Places"))

local Film = {}
local AWAY = CFrame.new(0, -800, 0)
local Fix = require(here:WaitForChild("ShotFix"))
for _, s in Shots do
	if type(s) == "table" and s.id and Fix.cams[s.id] then
		s.keys = Fix.cams[s.id]
	end
end
local MEN = { marco = "MARCO", vargo = "VARGO", heavy = "BIGMAN", driver = "BODYGUARD", you = "YOU", rosa = "ROSA" }
local BIG = { heavy = 1.12 } -- the acting is made for a man of this size
local OFF = { marco = { "Hat", "Extra_Chain" }, you = { "Extra_Chain" }, vargo = { "Extra_Chain" } } -- his cap lies on the cart, the chain with the nut is moved by the film. You get it only in the ashes
local NOBODY, HAT = {}, {}
local OLD = {}
for _, s in Shots do
	if type(s) == "table" and s.id then
		OLD[s.id] = s
	end
end
local Fit = require(here:WaitForChild("BodyFit"))
local BLOCKS = { "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }

-- ===== the acting, unpacked once
local acting, unpacking
local function unpack()
	if acting then
		return acting
	end
	if unpacking then
		repeat
			task.wait()
		until not unpacking
		return acting
	end
	unpacking = true
	local ok, err = pcall(function()
		local D = require(here:WaitForChild("CutData"))
		local bytes = Encoding:DecompressBuffer(Encoding:Base64Decode(buffer.fromstring(D.data)), Enum.CompressionAlgorithm.Zstd)
		assert(buffer.len(bytes) == D.size, "the acting has the wrong length")
		acting = Core.actors(D.tracks, bytes)
		for _, name in { "CutData2", "CutData3" } do -- 3 = the car and the man who gets out of it, made in Blender (film/lab/car.py)
			local D2 = require(here:WaitForChild(name))
			local more = Encoding:DecompressBuffer(Encoding:Base64Decode(buffer.fromstring(D2.data)), Enum.CompressionAlgorithm.Zstd)
			assert(buffer.len(more) == D2.size, "the new acting has the wrong length")
			for id, men in Core.actors(D2.tracks, more) do
				acting[id] = men
			end
		end
		local D4 = require(here:WaitForChild("CutData4")) -- the opening as it is played: smooth, nothing pushed apart any more (film/lab/calm; user, 30 Dec 2026: "the avatars jiggle like theyre bugged")
		local calm = Encoding:DecompressBuffer(Encoding:Base64Decode(buffer.fromstring(D4.data)), Enum.CompressionAlgorithm.Zstd)
		assert(buffer.len(calm) == D4.size, "the calm acting has the wrong length")
		acting.calm = Core.actors(D4.tracks, calm)
	end)
	unpacking = false
	if not ok then
		error(err, 0)
	end
	return acting
end

-- ===== a man of the film: a copy without joints, the film puts every block where it belongs
local function man(who, film)
	local source = RS:FindFirstChild("People") and RS.People:FindFirstChild(MEN[who])
	if not source then
		return nil
	end
	local m = source:Clone()
	m.Name = "Film_" .. who
	for _, name in film == "intro" and OFF[who] or {} do
		local p = m:FindFirstChild(name)
		if p then
			p:Destroy()
		end
	end
	local size = m.Torso.Size.Y / 2
	if BIG[who] and size < BIG[who] - 0.02 then
		m:ScaleTo(BIG[who] / size)
	end
	local index, offs, parts, blocks = {}, {}, {}, {}
	for i, name in BLOCKS do
		index[m[name]] = i
	end
	for _, w in m:GetDescendants() do -- what is welded to a block goes with it
		if (w:IsA("Weld") or w:IsA("WeldConstraint")) and index[w.Part0] and not index[w.Part1] then
			table.insert(parts, w.Part1)
			table.insert(blocks, index[w.Part0])
			table.insert(offs, w.Part0.CFrame:ToObjectSpace(w.Part1.CFrame))
		end
	end
	for part, i in index do
		table.insert(parts, part)
		table.insert(blocks, i)
		table.insert(offs, CFrame.identity)
	end
	for _, x in m:GetDescendants() do
		if x:IsA("JointInstance") or x:IsA("WeldConstraint") or x:IsA("Humanoid") or x:IsA("BaseScript") or x.Name == "HumanoidRootPart" then
			x:Destroy()
		elseif x:IsA("BasePart") then
			x.Anchored, x.CanCollide, x.CanTouch, x.CanQuery = true, false, false, false
			x.CFrame = AWAY
		end
	end
	local hoods, plates, hatAt = {}, {}, nil
	for i, p in parts do
		if p.Name == "Hat" then
			hatAt = i
		elseif string.find(p.Name, "Hood") then
			table.insert(hoods, p)
		elseif string.find(p.Name, "^Eyes_") or string.find(p.Name, "^Mouth_") then
			table.insert(plates, p)
		end
	end
	local hairAt, full = nil, nil
	if who == "vargo" then -- his own hair is open at the top, the hat covers that. While the hat is in his hand he wears whole hair (the grey one of Conta: no sideburns, those of the big man hung loose on his cheek)
		local big = RS.People:FindFirstChild("CONTA")
		local h, own = big and big:FindFirstChild("Hair"), m:FindFirstChild("Hair")
		if h and own then
			local k = big.Torso.Size.Y / 2
			local c = h:Clone()
			for _, x in c:GetChildren() do
				if x:IsA("JointInstance") or x:IsA("WeldConstraint") then
					x:Destroy()
				end
			end
			c.Name, c.Size = "HairWhole", c.Size / k
			local look = c:FindFirstChildOfClass("SurfaceAppearance")
			pcall(function() -- as dark as the hair one sees under his hat
				look.Color = Color3.fromRGB(176, 168, 160)
			end)
			c.Anchored, c.CanCollide, c.CanTouch, c.CanQuery, c.CFrame, c.Parent = true, false, false, false, AWAY, m
			local off = big.Head.CFrame:ToObjectSpace(h.CFrame)
			table.insert(parts, c)
			table.insert(blocks, 2)
			table.insert(offs, CFrame.new(off.Position / k) * off.Rotation)
			hairAt, full = table.find(parts, own), #parts
		end
	end
	m:SetAttribute("Film", true)
	return { model = m, parts = parts, blocks = blocks, offs = offs, pose = table.create(6, AWAY), on = false, hoods = hoods, plates = plates, hat = hatAt, hair = hairAt, whole = full }
end

local function face(m, eyes, mouth) -- the plates of a face are pictures with clear pixels: only a part that is a hair see-through lets the skin under them shine through
	pcall(Face.set, m.model, eyes, mouth)
	for _, p in m.plates do
		if p.Transparency == 0 then
			p.Transparency = 0.02
		end
	end
end

-- ===== sounds: names of Cues through SoundData.film, played by Mix. Without the modules or the files the film is silent
local sound = {}
do
	local mix, data = here:FindFirstChild("Mix"), here:FindFirstChild("SoundData")
	if mix and data then
		local ok, M, D = pcall(function()
			return require(mix), require(data)
		end)
		if ok then
			sound.M, sound.D = M, D
		end
	end
end
local function filmOf(name) -- a line of the film: its own table, else any sound of the game (ElevenLabs ones, 30 Dec 2026)
	local Data = sound.D -- (was sound.Data, a name nobody sets: the whole film had no bang, no door and no step, his video of 30 Dec 2026)
	local d = Data and Data.film and Data.film[name]
	if not d and Data and Data.pack then
		local own = name == "cloth" and "crouch" or name
		local p = Data.pack[own] or Data.pack["el_" .. own]
		d = p and { pack = own, take = { 1, 2 }, speed = 1, k = p.volume * 2.5 }
	end
	return d
end
local turnOf = {}
function sound.hit(name, loud, at)
	local shot = string.match(name, "^gun:(.+)$")
	if shot then -- a sound of the guns
		pcall(function()
			local eagle = shot == "eagle" -- (G.eagle() goes into the group of the guns, and that is shut while the film runs: no shot was heard)
			require(here.GunSounds).film(eagle and "de_in_1" or shot, loud * (eagle and 0.8 or 1), sound.M.G.Scene)
		end)
		return
	end
	local M, d = sound.M, filmOf(name)
	if not (M and d and d.pack) then
		return
	end
	turnOf[name] = (turnOf[name] or 0) % #d.take + 1 -- one take after the other, never by chance: the film is always the same
	pcall(M.at, at, d.pack, { take = d.take[turnOf[name]], speed = d.speed, volume = loud * d.k * 2, group = M.G and M.G.Scene, near = at and 14 or nil, far = at and 160 or nil })
end
function sound.hits() -- the lines of Cues, each so much earlier as its sound needs until things touch: the bang is there when the door hits the top
	local list = {}
	for i, h in Cut.hits do
		local d = filmOf(h[2])
		local ok, lead = pcall(function()
			return sound.M.lead(d.pack) / d.speed
		end)
		lead = ok and type(lead) == "number" and lead < 0.7 and lead or 0 -- longer: something that arrives. There the line says when it is heard first
		list[i] = { h[1] - lead, h[2], h[3], h[4] }
	end
	table.sort(list, function(a, b)
		return a[1] < b[1]
	end)
	return list
end
function sound.long(row, T)
	local M, d = sound.M, sound.D and sound.D.filmLong and sound.D.filmLong[row.name]
	local ok, s, loop = pcall(function()
		if M and d then
			return M.make(d[1], nil, M.G.Scene)
		end
		return nil
	end)
	if not (ok and s) then
		return nil
	end
	require(here.Start).play(s, loop.from + (T - row.from) % (loop.to - loop.from), 1)
	return { s = s, row = row, k = d[2] }
end
local function loudness(row, T) -- comes in, goes out, steps back, 0 to 1
	local v = row.loud
	if row.fadeIn > 0 then
		v *= math.clamp((T - row.from) / row.fadeIn, 0, 1)
	end
	if row.fadeOut > 0 then
		v *= math.clamp((row.to - T) / row.fadeOut, 0, 1)
	end
	if row.duck and T >= row.duck[1] and T < row.duck[2] then
		v *= row.duck[3]
	end
	if row.grow then -- something comes nearer
		v *= row.grow + (1 - row.grow) * ((T - row.from) / (row.to - row.from)) ^ 2
	end
	return v
end

-- ===== one showing
local Run = {}
Run.__index = Run
local FREE = { S02 = { 9, 5, 0.4 }, S16 = { 9, 5, 0.4 }, S24 = { 9, 5, 0.4 }, S07 = { 1.5, 1.5, 1 }, S14 = { 1.5, 1.5, 1 }, S28 = { 1.5, 1.5, 1 } } -- where the player may look around: degrees to the side, up, share of the camera
local function begin(name)
	local self = setmetatable({ name = name, T = 0, men = {}, now = nil, longs = {}, voiceAt = 1, faceAt = 1, hitAt = 1, look = Vector2.zero, moves = {}, cfs = {}, poses = {} }, Run)
	self.shots = name == "home" and Shots.home or Cut.shots
	self.acting = unpack()
	local map = Places.map()
	self.folder = Instance.new("Folder")
	self.folder.Name = "FilmMen"
	for who in name == "home" and { you = 1 } or MEN do
		local m = man(who, name)
		if m then
			self.men[who] = m
			m.model.Parent = self.folder
			pcall(Face.auto, m.model, false)
			face(m, "open", "rest")
		end
	end
	pcall(function()
		require(here.GunSounds).holds(self.folder)
	end)
	self.folder.Parent = workspace
	self.things = Things.new(map)
	self.things.acting = self.acting
	self.lamps = Lamps.new()
	return self
end
function Run:list() -- pictures and meshes of everything, also of what comes later
	return { self.folder, self.things.folder, self.things.store }
end
function Run:clean()
	for _, l in self.longs do
		if l.s and not l.row.keep then
			l.s:Destroy()
		end
	end
	pcall(Graphics.scene, nil)
	pcall(Graphics.guest, "filmLamp", nil)
	pcall(Graphics.rain, self.rainBefore or workspace:GetAttribute("Rain") or 0, 0)
	for _, x in { self.things, self.lamps } do -- one that fails must not keep the others on the stage
		local ok, err = pcall(x.close, x)
		if not ok then
			warn("[Film] clean-up: " .. tostring(err))
		end
	end
	self.folder:Destroy()
	Voice.stop("MARCO")
	Voice.stop("VARGO")
end

-- a cut: other place, other light, other lamps, all in this one picture
function Run:cut(shot)
	self.now, self.late = shot, not shot.as and Look.late[shot.id] or nil
	self.things:place(shot.place)
	local air = Look.of(shot)
	local lights = self.lamps:cut(Look.lamps[shot.as or shot.id] or {})
	self.lights = lights
	Graphics.guest("filmLamp", nil)
	if air then
		Graphics.scene(air, lights)
	else -- the street as the mission lights it, plus what we bring along
		Graphics.scene(nil)
		if #lights > 0 then
			Graphics.guest("filmLamp", lights, { shadow = true })
		end
	end
	self.look = Vector2.zero
	if shot.id == "S30" and self.heard and sound.M then -- the sounds of the mission come in under the last picture
		pcall(sound.M.state, "out")
	end
end
function Run:words(T)
	while true do
		local w = Cut.words[self.voiceAt]
		if not w or w[1] > T then
			return
		end
		self.voiceAt += 1
		if T - w[1] < 0.3 then
			if w[5] == "caption" then
				HudText.caption(w[3], w[2] - w[1])
			else
				local m = w[4] and self.men[w[4]]
				local from = m and m.model
				if m and not m.on then -- he stands beside the picture: his voice comes from there and not from 800 studs under the map
					from = (workspace.CurrentCamera.CFrame * CFrame.new(1, 0, -3)).Position
				end
				Voice.play(w[3], w[5] == "head" and "head" or from or "head", { ghost = w[5] == "head", film = true })
				self.speaks = m and w[5] ~= "head" and { m = m, till = w[2] } or nil
			end
		end
	end
end
function Run:faces(T)
	while true do
		local f = Cut.faces[self.faceAt]
		if not f or f[1] > T then
			break
		end
		self.faceAt += 1
		local m = self.men[f[2]]
		if m then
			m.eyes, m.mouth = f[3], f[4]
			face(m, f[3], f[4])
		end
	end
	local s = self.speaks
	if s then -- the mouth follows the voice
		local loud = Voice.loud(s.m.model)
		local mouth = T >= s.till and s.m.mouth or loud > 0.62 and "a" or loud > 0.34 and "e" or loud > 0.12 and "o" or s.m.mouth
		if s.last ~= mouth then
			s.last = mouth
			face(s.m, s.m.eyes or "open", mouth or "rest")
		end
		if T >= s.till then
			self.speaks = nil
		end
	end
end
function Run:sounds(T)
	while true do
		local h = self.hits[self.hitAt]
		if not h or h[1] > T then
			break
		end
		self.hitAt += 1
		if T - h[1] < 0.3 then
			sound.hit(h[2], h[3], h[4] and self.things.space * h[4])
		end
	end
	for i, row in Cut.long do
		local l = self.longs[i]
		if not l and T >= row.from and T < row.to then
			l = sound.long(row, T) or { row = row, none = true }
			self.longs[i] = l
		end
		if l and l.s then
			if T >= row.to and not row.keep then
				l.s:Destroy()
				l.s, l.none = nil, true
			else
				l.s.Volume = loudness(row, math.min(T, row.to)) * l.k
			end
		end
	end
end

-- the picture of film second T: gives camera and field of view, nil after the end
function Run:frame(T, dt, still)
	local shot, index, t = Core.shotAt(self.shots, T)
	if not shot then
		return nil
	end
	if self.name == "home" and not still then
		t = T
	end
	local film = T
	if shot ~= self.now then
		self:cut(shot)
	end
	local from = shot.from or 0
	local cf, lens
	if shot.keys then
		cf, lens = Core.camera(shot, index, t)
	else -- the camera of the old shot, at its own second
		cf, lens = Core.camera(OLD[shot.id], index, t + from)
	end
	local base = OLD[shot.id]
	T, t = shot.T and shot.T + t or base and base.at + from + t or T, t + from -- from here on the clock of the old film: lamps, swings and things know only that one
	local free = FREE[shot.id]
	if free and GameRules.FilmLook ~= false then -- his thumb moves the light or the look a little, it comes back by itself
		self.look = self.look:Lerp(Vector2.zero, 1 - math.exp(-dt * 0.9))
		self.look = Vector2.new(math.clamp(self.look.X, -free[1], free[1]), math.clamp(self.look.Y, -free[2], free[2]))
		local turn = CFrame.Angles(math.rad(self.look.Y), math.rad(self.look.X), 0)
		self.things.lookTurn = turn
		cf *= CFrame.Angles(math.rad(self.look.Y * free[3]), math.rad(self.look.X * free[3]), 0)
	else
		self.things.lookTurn = nil
	end
	if self.late and t >= self.late[1] then -- the light of the place changes in the middle of a picture: the main switch
		self.late = nil
		Graphics.scene(Look.of(shot, true), self.lights)
	end
	-- people
	local men, tracks = self.poses, self.acting[shot.id] or {}
	local other = shot.borrow or NOBODY
	local calm = self.name ~= "home" and self.acting.calm[shot.id] or NOBODY
	local since = t - from
	table.clear(men)
	for who, m in self.men do
		local track, second = tracks[who], t
		if other[who] then
			local b = other[who]
			track, second = self.acting[b[1]] and self.acting[b[1]][who], b[2] + t
		elseif shot.hide and table.find(shot.hide, who) then
			track = nil
		end
		local mine = track and Fix.pose[shot.id] and Fix.pose[shot.id][who]
		if mine then
			m.last = m.last or {}
			Core.pose(track, (track.first + #track.frames - 1) / 30, m.last)
		end
		if calm[who] then
			if Core.pose(calm[who], since, m.pose) then
				men[who] = m.pose
			end
		elseif mine and mine(second, m.pose, m.last, self.acting) or not mine and track and Core.pose(track, second, m.pose) then
			men[who] = m.pose
			local after = Fix.after[shot.id] and Fix.after[shot.id][who]
			if after then
				after(t, m.pose)
			end
			if not mine then
				m.push = m.push or {}
				Fit.world(m.pose, m.push, dt)
			end
			if table.find(Fix.arms[shot.id] or {}, who) then
				local k = BIG[who] or 1
				m.pose[3] = m.pose[1] * CFrame.new(1.5 * k, 0, 0) * CFrame.Angles(0.06, 0, 0.05)
				m.pose[4] = m.pose[1] * CFrame.new(-1.5 * k, 0, 0) * CFrame.Angles(0.06, 0, -0.05)
			end
		end
	end
	if shot.id == "S30" and (cf.Position - Vector3.new(-4.55, 4.5, 8)).Magnitude < 2.6 then -- the lids are shut: from now on these are his own eyes
		men.you = nil
	end
	self.things:frame(shot, t, T, men, cf)
	-- everything that moves, in one go
	local parts, cfs, n = self.moves, self.cfs, 0
	for i = 1, self.things.n do
		parts[i], cfs[i] = self.things.parts[i], self.things.cfs[i]
	end
	n = self.things.n
	local space = self.things.space
	for who, m in self.men do
		local seen = men[who] ~= nil
		if seen or m.on then
			m.on = seen
			local hat = seen and m.hat and who == "vargo" and (calm.hat and Core.pose(calm.hat, since, HAT) and HAT[1] or not calm.hat and Fix.hat[shot.id] and Fix.hat[shot.id](t, m.pose, self.acting)) -- in his hand and not on his head
			local bare = hat and (m.pose[2]:Inverse() * hat.Position - Vector3.new(0, 0.59, 0)).Magnitude > 0.28
			for i, p in m.parts do
				n += 1
				if m.whole and (i == m.whole and not bare or i == m.hair and bare) then
					parts[n], cfs[n] = p, AWAY
				else
					parts[n], cfs[n] = p, seen and space * (hat and i == m.hat and hat or m.pose[m.blocks[i]] * m.offs[i]) or AWAY
				end
			end
		end
	end
	for i = #parts, n + 1, -1 do
		parts[i], cfs[i] = nil, nil
	end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	local y = self.men.you
	if y and y.hood ~= self.things.hood then
		y.hood = self.things.hood
		for _, p in y.hoods do
			local up = string.find(p.Name, "Up") ~= nil
			p.Transparency = up == y.hood and 0 or 1
		end
	end
	local a = self.things.arms
	if a then
		Arms.pose("scene", a.right, a.left, a)
	end
	self.lamps:step(space, nil, t, T, self.things.seen)
	local rain = nil
	if self.name ~= "home" and shot.id ~= "S30" then
		rain = film >= Cut.rainFrom and film < Cut.rainTo and Cut.rain.k * Core.E(film, Cut.rainFrom, Cut.rainFrom + 4) or 0
	end
	if rain and rain ~= self.rain then
		self.rain = rain
		Graphics.rain(rain, 0)
	elseif rain == nil and self.rain then
		self.rain = nil
		Graphics.rain(self.rainBefore or workspace:GetAttribute("Rain") or 0, 0)
	end
	local view = workspace.CurrentCamera.ViewportSize
	local fov, bar = Core.screen(lens, view.X, view.Y)
	if shot.id == "S30" then -- the bars slide away: from here on it is the game
		bar *= 1 - Core.E(t, 3.9, 4.8)
		fov += (lens - fov) * Core.E(t, 3.9, 4.8)
	end
	return space * cf, fov, bar
end

local ready -- a showing that waits behind the loading picture
local function prepare(name)
	if ready and ready.name == name then
		local r = ready
		ready = nil
		return r
	end
	if ready then
		ready:clean()
		ready = nil
	end
	return begin(name)
end
function Film.warm(name)
	if not (ready or Shell.now()) then
		ready = begin(name or "intro")
		local mine = ready
		task.delay(90, function() -- nobody showed it: its men and its set do not stay in the world
			if ready == mine then
				ready:clean()
				ready = nil
			end
		end)
	end
end
function Film.things() -- what the waiting showing needs from the net, for the Loader
	return ready and ready:list() or {}
end

function Film.play(name, o)
	name, o = name or "intro", o or {}
	local ok, run = pcall(prepare, name)
	if not ok then
		warn("[Film] " .. tostring(run))
		return "error"
	end
	local T = o.from or 0
	local last = run.shots[#run.shots]
	local over = math.min(o.to or math.huge, last.at + last.len)
	run.rainBefore = workspace:GetAttribute("Rain")
	run.hits = sound.hits()
	for list, field in { [Cut.words] = "voiceAt", [Cut.faces] = "faceAt", [run.hits] = "hitAt" } do -- a start in the middle: what is long over is not played
		while field ~= "faceAt" and list[run[field]] and list[run[field]][1] < T - 0.05 do
			run[field] += 1
		end
	end
	if name == "home" then
		run.voiceAt, run.faceAt, run.hitAt = 1e6, 1e6, 1e6
	end
	local shell
	local tool = nil
	if name == "intro" then -- the first part begins with empty hands
		tool = false
	end
	local first = true -- everything it shows first is here already: Loader has waited for it, the rest comes behind it (Loader.after)
	shell = Shell.open({
		tag = name,
		longest = 200,
		skip = name ~= "home",
		cam = function(dt)
			if not first then
				T += dt
			end
			first = false
			local cf, fov, bar = nil, nil, 0
			if T < over then
				cf, fov, bar = run:frame(T, dt)
			end
			if not cf then
				shell:close("end", { look = run.lastLook, blend = name == "intro" and 0.3 or 0, tool = tool })
				return run.lastCf, run.lastFov
			end
			run.lastCf, run.lastFov, run.lastLook = cf, fov, cf.LookVector
			if name ~= "home" then
				run:words(T)
				run:faces(T)
				run:sounds(T)
			end
			shell:frame(bar, name == "home" and 0 or Core.black(T, Cut.black), name == "home" and 0 or Core.lids(T, Cut.lids))
			return cf, fov
		end,
	})
	if not shell then
		run:clean()
		return "error"
	end
	shell:own(function()
		run:clean()
	end)
	for _, c in Shell.thumb(function(d)
		run.look += d
	end) do
		shell:own(c)
	end
	if sound.M and sound.M.state and name ~= "home" then
		run.heard = true
		pcall(sound.M.state, "scene")
		shell:own(function()
			pcall(sound.M.state, "play")
			pcall(sound.M.cool, "kit_film")
		end)
	end
	return shell:wait()
end

function Film.stop()
	Shell.stop()
	if ready then
		ready:clean()
		ready = nil
	end
end

local held -- the picture that stands still
function Film.at(T, name)
	if held then
		if T then
			held.T, held.run.now = T, nil
			return
		end
		held.shell:close("end")
		held = nil
		return
	elseif not T then
		return
	end
	local run = prepare(name or "intro")
	local h = { T = T, run = run }
	held = h
	h.shell = Shell.open({
		tag = "still",
		longest = 1e6,
		skip = false,
		cam = function(dt)
			local cf, fov, bar = run:frame(h.T, dt, true)
			run.faceAt = 1
			run:faces(h.T)
			h.shell:frame(bar, Core.black(h.T, Cut.black), 0)
			return cf, fov
		end,
	})
	h.shell:own(function()
		run:clean()
	end)
end

return Film
