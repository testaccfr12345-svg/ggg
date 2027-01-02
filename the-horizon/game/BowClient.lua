-- BowClient (LocalScript, StarterPlayerScripts) - 2026-11-25
-- L = +1 arrow (BowServer decides who may). With the Bow: hold click to draw (needs arrows - otherwise a
-- "No arrows" pop-up), let go to shoot where the screen's centre (or the mouse, in third person) points.
-- Draws every flying arrow (yours at once, others' from the server's "fired"), with a wind burst at the bow, a
-- wind trail behind the arrow and a puff where it lands. The server places the stuck arrow.
-- Your own arrows check the animals here (they only move on screens) and tell the server what they hit.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
-- (a miss landing near animals spooks them - AnimalRelocate)
local Relocate = require(ReplicatedStorage:WaitForChild("AnimalRelocate"))
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local bowEvent = ReplicatedStorage:WaitForChild("BowEvent")
local assets = ReplicatedStorage:WaitForChild("BowAssets")
local arrowModel = assets:WaitForChild("ArrowModel")
-- every species' hitboxes: a capsule per bone, built from its skinned mesh (ReplicatedStorage.AnimalHitboxes)
local hitboxModule = ReplicatedStorage:WaitForChild("AnimalHitboxes", 10)
local hitboxData = hitboxModule and require(hitboxModule) or {}
-- a dead body's own hitboxes once its death clip is over (fixed to the body, from its real skin in that last pose -
-- the bone tubes leave most of a dead body's skin outside them, so arrows went through it into the ground)
local corpseHitboxModule = ReplicatedStorage:WaitForChild("AnimalCorpseHitboxes", 10)
local corpseHitboxData = corpseHitboxModule and require(corpseHitboxModule) or {}
-- best: its REAL surface - every triangle of its mesh in that last pose (ReplicatedStorage.AnimalCorpseMesh, one
-- module per species, loaded the first time one is shot at); the tubes are only used if a species has none
local corpseMeshFolder = ReplicatedStorage:WaitForChild("AnimalCorpseMesh", 10)
-- some copies of an animal are scaled (Model:ScaleTo): all the per-species data was measured on one copy, so it is
-- multiplied by this copy's scale / that one's (ReplicatedStorage.AnimalRefScales)
local refScaleModule = ReplicatedStorage:FindFirstChild("AnimalRefScales")
local refScales = refScaleModule and require(refScaleModule) or {}
local function scaleOf(model, species)
	local ref = refScales[species or model.Name]
	local ok, s = pcall(function()
		return model:GetScale()
	end)
	return (ref and ok and s and ref > 0) and s / ref or 1
end
local corpseMeshes = {}
local MESH_EDGE = 0.002
local function corpseMesh(species, scale)
	scale = scale or 1
	local key = species .. "@" .. string.format("%.4f", scale)
	if corpseMeshes[key] == nil then
		local mod = corpseMeshFolder and corpseMeshFolder:FindFirstChild(species)
		local ok, d = false, nil
		if mod then
			ok, d = pcall(require, mod)
		end
		if ok and type(d) == "table" and d.v then
			local pts = {}
			for i = 1, #d.v, 3 do
				pts[#pts + 1] = Vector3.new(d.v[i], d.v[i + 1], d.v[i + 2]) * scale
			end
			local g = table.clone(d.g)
			for gi = 1, #g, 6 do
				g[gi], g[gi + 1], g[gi + 2], g[gi + 3] = g[gi] * scale, g[gi + 1] * scale, g[gi + 2] * scale, g[gi + 3] * scale
			end
			corpseMeshes[key] = { p = pts, t = d.t, g = g }
		else
			corpseMeshes[key] = false
		end
	end
	return corpseMeshes[key] or nil
end
-- how far along a shot it first meets that surface (the regions it passes, then their triangles)
local function meshHit(mesh, pivot, from, step)
	local o = pivot:PointToObjectSpace(from)
	local d = pivot:VectorToObjectSpace(step)
	local len = d.Magnitude
	if len < 1e-6 then
		return nil
	end
	local dir = d / len
	local g, t, p = mesh.g, mesh.t, mesh.p
	local best, bestSide, bestTri
	for gi = 1, #g, 6 do
		local c = Vector3.new(g[gi], g[gi + 1], g[gi + 2])
		local s = math.clamp((c - o):Dot(dir), 0, len)
		if (o + dir * s - c).Magnitude <= g[gi + 3] then
			for ti = g[gi + 4], g[gi + 5] do
				local k = (ti - 1) * 3
				local p0 = p[t[k + 1]]
				local e1, e2 = p[t[k + 2]] - p0, p[t[k + 3]] - p0
				local h = dir:Cross(e2)
				local a = e1:Dot(h)
				if a > 1e-9 or a < -1e-9 then
					local fa = 1 / a
					local sv = o - p0
					local u = fa * sv:Dot(h)
					-- (each triangle a hair wider - MESH_EDGE - so a shot along an edge or through a corner never slips
					-- between two: the points are rounded to 0.01 stud)
					if u >= -MESH_EDGE and u <= 1 + MESH_EDGE then
						local q = sv:Cross(e1)
						local w = fa * dir:Dot(q)
						if w >= -MESH_EDGE and u + w <= 1 + MESH_EDGE then
							local tt = fa * e2:Dot(q)
							if tt >= 0 and tt <= len and (not best or tt < best) then
								best, bestSide, bestTri = tt, a > 0 and 1 or -1, ti
							end
						end
					end
				end
			end
		end
	end
	return best, bestSide, bestTri -- (bestSide: which way that triangle faces the shot)
end
-- a LIVING animal's real surface (and a body still falling / held as it lay): its mesh skinned to its bones the way
-- Roblox draws it - each vertex = its bones' TransformedWorldCFrame * its bind-pose spot in their space, by weight
-- (ReplicatedStorage.AnimalSkinMesh, one module per species, loaded the first time one is shot at). Posed from the
-- bones only when an arrow comes near it, once per frame. The bone tubes were a rough fit: arrows went in short of the
-- skin, too deep or through.
local skinFolder = ReplicatedStorage:WaitForChild("AnimalSkinMesh", 10)
local skinData = {}
local function skinMeshData(species)
	if skinData[species] == nil then
		local mod = skinFolder and skinFolder:FindFirstChild(species)
		local ok, d = false, nil
		if mod then
			ok, d = pcall(require, mod)
		end
		if ok and type(d) == "table" and d.v then
			local verts = {}
			local i = 1
			while i <= #d.v do
				local n = d.v[i]
				local bi, w, l, ws = {}, {}, {}, 0
				for k = 0, n - 1 do
					local q = i + 1 + k * 5
					bi[k + 1], w[k + 1], l[k + 1] = d.v[q], d.v[q + 1], Vector3.new(d.v[q + 2], d.v[q + 3], d.v[q + 4])
					ws += d.v[q + 1]
				end
				for k = 1, n do
					w[k] /= ws -- (weights were rounded: they must add up to 1 exactly, or the point drifts off)
				end
				verts[#verts + 1] = { bi, w, l }
				i += 1 + n * 5
			end
			skinData[species] = { bones = d.b, verts = verts, t = d.t, groups = d.g }
		else
			skinData[species] = false
		end
	end
	return skinData[species] or nil
end
local skinPosed = setmetatable({}, { __mode = "k" })
local function skinnedMesh(model, species, scale)
	local sd = skinMeshData(species)
	if not sd then
		return nil
	end
	local now = os.clock()
	local c = skinPosed[model]
	if c and c.sd == sd and now - c.at < 0.004 then
		return c.mesh, c
	end
	local byIndex = c and c.sd == sd and c.byIndex
	if not byIndex then
		local byName = {}
		for _, b in ipairs(model:GetDescendants()) do
			if b:IsA("Bone") then
				byName[b.Name] = b
			end
		end
		byIndex = {}
		for i, name in ipairs(sd.bones) do
			byIndex[i] = byName[name] or false
		end
	end
	scale = scale or 1
	local cfs = {}
	for i, b in ipairs(byIndex) do
		cfs[i] = b and b.TransformedWorldCFrame or false
	end
	local pts = {}
	for vi, v in ipairs(sd.verts) do
		local bi, w, l = v[1], v[2], v[3]
		local p = Vector3.zero
		for k = 1, #bi do
			local cf = cfs[bi[k]]
			if cf then
				p += (cf * (l[k] * scale)) * w[k]
			end
		end
		pts[vi] = p
	end
	-- (each bone's triangles: a box round them as posed now, so a shot only tests the ones it passes)
	local g, t = {}, sd.t
	for gi = 1, #sd.groups, 2 do
		local first, last = sd.groups[gi], sd.groups[gi + 1]
		local mn = pts[t[first * 3 - 2]]
		local mx = mn
		for k = first * 3 - 2, last * 3 do
			local p = pts[t[k]]
			mn, mx = mn:Min(p), mx:Max(p)
		end
		local cc = (mn + mx) * 0.5
		table.insert(g, cc.X)
		table.insert(g, cc.Y)
		table.insert(g, cc.Z)
		table.insert(g, (mx - mn).Magnitude * 0.5 + 0.01)
		table.insert(g, first)
		table.insert(g, last)
	end
	c = { at = now, mesh = { p = pts, t = t, g = g }, byIndex = byIndex, sd = sd }
	skinPosed[model] = c
	return c.mesh, c
end
-- how far an arrow goes in where it met a dead body's surface: PIERCE_MIN, but at most half the body's thickness
-- there (a thin ear / leg) - looked for from right at the surface, so a paper-thin flap isn't stepped over.
-- Its far side: the next surface along. But right behind the entry triangle the one next to it (and doubled faces)
-- shows up again within a few hundredths, facing the same way - taken for the far side, that made a leg look
-- paper-thin, and the old "thin layer, more body behind" step then sent the arrow 0.4 past the leg's real far side.
-- So a surface within 0.03 facing the same way as the entry is skipped; anything else counts as the far side (the
-- meshes' faces aren't all wound the same way, so facing alone can't be trusted further in). Never deeper than half
-- the thickness to that far side.
local SKIN_PIERCE = 0.4 -- (= PIERCE_MIN, defined further down)
local function pierceAt(mesh, pivot, entry, dir)
	local _, inSide = meshHit(mesh, pivot, entry - dir * 0.01, dir * 0.03)
	local t0 = 0
	for _ = 1, 8 do
		local t, sd = meshHit(mesh, pivot, entry + dir * (t0 + 0.002), dir * 12)
		if not t then
			return t0 > 0 and math.clamp(t0 * 0.5, 0.005, SKIN_PIERCE) or 0.02 -- (nothing behind: a single-sided flap)
		end
		t0 += 0.002 + t
		if not (t0 < 0.03 and inSide and sd == inSide) then
			return math.clamp(t0 * 0.5, 0.005, SKIN_PIERCE)
		end
	end
	return math.clamp(t0 * 0.5, 0.005, SKIN_PIERCE)
end
local deathClipsFolder = ReplicatedStorage:FindFirstChild("AnimalDeathClips")
local clipLengths = {}
local function deathClipLength(species)
	if clipLengths[species] == nil then
		local mod = deathClipsFolder and deathClipsFolder:FindFirstChild(species)
		local ok, clip = false, nil
		if mod then
			ok, clip = pcall(require, mod)
		end
		clipLengths[species] = ok and clip and clip.length or 0
	end
	return clipLengths[species]
end

-- (the same flight as BowServer)
local SPEED_MIN, SPEED_MAX = 55, 230
local GRAVITY = 60
-- the flight: an arrow flies almost straight at first and gravity only takes over after a while - longer for a harder
-- draw (GRAVITY_HOLD .. GRAVITY_HOLD_FULL s), then eases in over GRAVITY_RAMP s (the same in BowServer and BowClient)
local GRAVITY_HOLD, GRAVITY_HOLD_FULL, GRAVITY_RAMP = 0.12, 0.45, 0.45
local function gravityAt(age, charge)
	local x = math.clamp((age - (GRAVITY_HOLD + (GRAVITY_HOLD_FULL - GRAVITY_HOLD) * (charge or 0))) / GRAVITY_RAMP, 0, 1)
	return GRAVITY * x * x * (3 - 2 * x)
end
local DRAW_START, DRAW_FULL = 0.15, 1.0
local TIP = 1.3
local TIP_TURN = CFrame.Angles(math.rad(225), 0, 0)
local WIND_STREAK = "rbxassetid://91289351379057"
local WIND_PUFF = "rbxassetid://81497968078344"
-- blood (stylised: dark red drops, no flesh). Nothing the moment an arrow goes in; after a few seconds the wound
-- starts to drip - slowly: a drop swells at the wound, falls and leaves a small mark where it lands - and a wounded
-- animal that moves leaves drops behind it. A body keeps dripping where it lies.
local BLOOD_DROP = "rbxassetid://96646303894008"
local BLOOD_SPLASH = "rbxassetid://90380207856235"
local BLOOD_DARK, BLOOD_RED = Color3.fromRGB(122, 8, 12), Color3.fromRGB(185, 18, 24)
local BLEED_TIME = 10 -- s an arrow wound keeps dripping / leaving a trail (after it starts)
local BLEED_DELAY = { 2.5, 4 } -- s after the hit before the wound starts to drip
local DRIP_EVERY = { 1.1, 3 } -- s between drops: fresh wound .. by the end of BLEED_TIME
local TRAIL_STEP = 1.3 -- studs moved between drops on the ground
local SPLAT_LIFE = 30 -- s a drop on the ground stays (then fades)
local SPLAT_MAX = 150
local NO_BLOOD = { "roach", "crab", "squid", "octopus", "starfish" } -- (no red blood)
-- under water the wound bleeds red clouds that drift and spread (no drops, nothing on the ground), bigger for big
-- animals (x their size, up to CLOUD_SCALE_MAX)
local CLOUD_SCALE_MAX = 4
-- holding the bow drawn too long: the arms tire and the aim sways (the camera, so the shot goes where it points)
local CROSSHAIR_SCALE = 0.7 -- the crosshair's size
local CROSS_SHEET = "rbxassetid://123785513666688"
local CROSS_U = 3.2
local MOBILE = (function()
	local UIS = game:GetService("UserInputService")
	local ok, pref = pcall(function()
		return UIS.PreferredInput
	end)
	if ok and pref then
		return pref == Enum.PreferredInput.Touch
	end
	return UIS.TouchEnabled and not UIS.KeyboardEnabled
end)()
-- the kill shown at once on the shooter's screen (no wait for the server): BowServer's own rules - damage by draw,
-- head shots x HEAD_MULT, a clean kill for an animal of at most HEADSHOT_KILL_MAX health - against its health now
local DAMAGE_MIN, DAMAGE_MAX, HEAD_MULT, HEADSHOT_KILL_MAX = 12, 40, 3, 120
local PREDICT_UNDO = 2.5 -- s: if the server didn't kill it after all, it comes back
local ARROW_RADIUS = 0.05 -- the shaft's thickness counts when it meets an animal (a thin tail or ear is still hit)
local PIERCE_MIN, PIERCE_EXTRA, PIERCE_MAX = 0.4, 0.35, 0.65 -- how far an arrow goes in: past the skin, a little more
-- on a thick part (x its depth to the middle), never more than PIERCE_MAX (deeper buried them to the feathers). Was: to just past
-- the middle of it (the hitbox tubes are a little bigger than the skin - stopping at their surface left arrows floating)
local SWAY_AFTER, SWAY_RAMP, SWAY_MAX = 2.5, 4, math.rad(8) -- s steady after full draw, s to the worst, radians

local flying = {} -- [key] = { model, pos, vel, age, own, id, stopped }
local inAnimals = {} -- arrows stuck in animals: { arrow, part, bone, ... } - onto the body when the animal dies
-- (the bones of the head: a hit there is a head shot - BowServer has the same list)
local HEAD_WORDS = { "head", "jaw", "eye", "%f[%a]ear", "horn", "nose", "mouth", "tongue", "beak", "skull", "antler" }
local function isHeadBone(name)
	local n = name:lower()
	for _, w in ipairs(HEAD_WORDS) do
		if n:find(w) then
			return true
		end
	end
	return false
end
-- (is this arrow still in that body? BowServer lists them in the body's "ArrowIds"; no list yet = yes)
local function arrowStillIn(corpse, arrowId)
	local list = corpse and corpse:GetAttribute("ArrowIds")
	if typeof(list) ~= "string" then
		return corpse ~= nil and corpse:GetAttribute("ArrowIds") == nil and corpse.Parent ~= nil
	end
	for x in list:gmatch("%d+") do
		if tonumber(x) == arrowId then
			return true
		end
	end
	return false
end
local fxFolder = Instance.new("Folder")
fxFolder.Name = "BowFx"
fxFolder.Parent = workspace

-- ---- the "No arrows" pop-up
local gui = Instance.new("ScreenGui")
gui.Name = "BowHint"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")
local hint = Instance.new("TextLabel")
hint.AnchorPoint = Vector2.new(0.5, 0.5)
hint.Position = UDim2.fromScale(0.5, 0.72)
hint.Size = UDim2.fromScale(0.3, 0.05)
hint.BackgroundTransparency = 1
hint.Font = Enum.Font.FredokaOne
hint.TextScaled = true
hint.TextColor3 = Color3.fromRGB(255, 235, 200)
hint.TextTransparency = 1
hint.Parent = gui
local hintStroke = Instance.new("UIStroke")
hintStroke.Color = Color3.fromRGB(24, 22, 36)
hintStroke.Thickness = 2.5
hintStroke.Transparency = 1
hintStroke.Parent = hint
local hintScale = Instance.new("UIScale")
hintScale.Parent = hint
local hintToken = 0
local function showHint(text)
	hintToken += 1
	local my = hintToken
	hint.Text = text
	hint.TextTransparency, hintStroke.Transparency = 0, 0
	hintScale.Scale = 0.6
	TweenService:Create(hintScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(1.2, function()
		if my == hintToken then
			TweenService:Create(hint, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
			TweenService:Create(hintStroke, TweenInfo.new(0.3), { Transparency = 1 }):Play()
		end
	end)
end

-- ---- effects
local function fxPart(cf)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = cf
	p.Parent = fxFolder
	return p
end
local function windBurst(pos, dir, charge)
	local p = fxPart(CFrame.lookAt(pos, pos + dir))
	-- streaks of air rushing along the shot
	local streaks = Instance.new("ParticleEmitter")
	streaks.Texture = WIND_STREAK
	streaks.Orientation = Enum.ParticleOrientation.VelocityParallel
	streaks.EmissionDirection = Enum.NormalId.Front
	streaks.SpreadAngle = Vector2.new(14, 14)
	streaks.Speed = NumberRange.new(25 + 30 * charge, 45 + 45 * charge)
	streaks.Drag = 6
	streaks.Lifetime = NumberRange.new(0.18, 0.32)
	streaks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.9) })
	streaks.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	streaks.LightEmission = 0.3
	streaks.Enabled = false
	streaks.Parent = p
	streaks:Emit(math.floor(8 + 8 * charge))
	-- a ring of air pushed out around the arrow
	local puff = Instance.new("ParticleEmitter")
	puff.Texture = WIND_PUFF
	puff.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	puff.EmissionDirection = Enum.NormalId.Front
	puff.SpreadAngle = Vector2.new(0, 0)
	puff.Speed = NumberRange.new(6, 9)
	puff.Lifetime = NumberRange.new(0.22, 0.3)
	puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1.6 + 1.2 * charge) })
	puff.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	puff.LightEmission = 0.2
	puff.Enabled = false
	puff.Parent = p
	puff:Emit(2)
	task.delay(0.6, function()
		p:Destroy()
	end)
end
local function dustPuff(cf)
	local p = fxPart(CFrame.new(cf.Position))
	local e = Instance.new("ParticleEmitter")
	e.Texture = WIND_PUFF
	e.Color = ColorSequence.new(Color3.fromRGB(196, 178, 150))
	e.SpreadAngle = Vector2.new(70, 70)
	e.EmissionDirection = Enum.NormalId.Top
	e.Speed = NumberRange.new(2, 5)
	e.Drag = 4
	e.Lifetime = NumberRange.new(0.3, 0.5)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1.4) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	e.Enabled = false
	e.Parent = p
	e:Emit(5)
	task.delay(0.8, function()
		p:Destroy()
	end)
end

-- ---- blood
local splats = {}
local function bleeds(model)
	local n = model and (tostring(model:GetAttribute("Species") or "") .. model.Name):lower() or ""
	for _, w in ipairs(NO_BLOOD) do
		if n:find(w) then
			return false
		end
	end
	return model ~= nil
end
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
groundParams.RespectCanCollide = true
-- (only the real ground: never an animal, a dead body, its stand-in, a player or an arrow - a drop that hit one of
-- those was left hanging in the air - and only a floor-like surface, not the side of something)
local function groundBelow(pos, skip)
	local list = { fxFolder }
	-- (ZombieFallFx: a zombie's body falling on this screen - ZombieClient; blood landing on it was left in the air
	-- when it fell, 2026-11-30)
	for _, name in ipairs({ "StuckArrows", "AnimalCorpses", "ZombieFallFx" }) do
		local x = workspace:FindFirstChild(name)
		if x then
			table.insert(list, x)
		end
	end
	if skip then
		table.insert(list, skip) -- (no holes in the list: an entry after a missing folder could be overwritten)
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	for _, m in ipairs(workspace:GetChildren()) do
		-- (zombies / NPCs too: blood that landed on one standing was left in the air when it fell - 2026-11-26)
		if m.Name:sub(1, 4) == "SKM_" or m.Name == "AnimalGhost" or (m:IsA("Model") and m:FindFirstChildOfClass("Humanoid")) then
			table.insert(list, m)
		end
	end
	groundParams.FilterDescendantsInstances = list
	groundParams.IgnoreWater = false
	local from = pos + Vector3.yAxis * 0.5
	for _ = 1, 3 do
		local hit = workspace:Raycast(from, Vector3.yAxis * -14, groundParams)
		if not hit or hit.Normal.Y >= 0.55 then
			return hit
		end
		from = hit.Position - Vector3.yAxis * 0.05
	end
	return nil
end
-- a drop / splash of blood lying on the ground (fades after SPLAT_LIFE)
-- (a flat mark must lie on the ground all over, not just at its middle - on bumpy ground its edges stood up in the
-- air: fit it to the ground under its edge, and make it smaller, or leave it out, where the ground is too uneven)
local function fitGround(pos, normal, size)
	for _ = 1, 3 do
		local up = normal.Magnitude > 0.1 and normal.Unit or Vector3.yAxis
		local side = math.abs(up.Y) < 0.95 and up:Cross(Vector3.yAxis).Unit or Vector3.xAxis
		local fwd = side:Cross(up).Unit
		local r = size * 0.45
		local pts = { pos }
		for _, o in ipairs({ side, -side, fwd, -fwd }) do
			local h = groundBelow(pos + o * r + Vector3.yAxis * 0.6)
			if not h or math.abs(h.Position.Y - pos.Y) > r + 0.3 then
				pts = nil
				break
			end
			table.insert(pts, h.Position)
		end
		if pts then
			local n = (pts[4] - pts[5]):Cross(pts[2] - pts[3])
			if n.Magnitude > 1e-4 then
				n = n.Y < 0 and -n.Unit or n.Unit
				local c = Vector3.zero
				for _, q in ipairs(pts) do
					c += q / #pts
				end
				local worst, high = 0, 0
				for _, q in ipairs(pts) do
					local d = (q - c):Dot(n)
					worst = math.max(worst, math.abs(d))
					high = math.max(high, d)
				end
				if worst <= 0.08 and n.Y >= 0.55 then
					return c + n * high, n, size -- (lifted only as far as the highest point under it)
				end
			end
		end
		size *= 0.6
		if size < 0.15 then
			return nil
		end
	end
	return nil
end
local function splat(pos, normal, size)
	local fitPos, up, fitSize = fitGround(pos, normal, size)
	if not fitPos then
		return
	end
	size = fitSize
	if #splats >= SPLAT_MAX then
		local old = table.remove(splats, 1)
		old:Destroy()
	end
	local side = math.abs(up.Y) < 0.95 and up:Cross(Vector3.yAxis).Unit or Vector3.xAxis
	local cf = CFrame.fromMatrix(fitPos + up * 0.012, side, up) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	local p = fxPart(cf)
	p.Size = Vector3.new(size, 0.02, size)
	local d = Instance.new("Decal")
	d.Face = Enum.NormalId.Top
	d.Texture = size > 0.7 and BLOOD_SPLASH or BLOOD_DROP
	d.Color3 = BLOOD_DARK:Lerp(BLOOD_RED, math.random() * 0.5)
	d.Transparency = 1
	d.Parent = p
	TweenService:Create(d, TweenInfo.new(0.12), { Transparency = 0 }):Play()
	table.insert(splats, p)
	task.delay(SPLAT_LIFE, function()
		if p.Parent then
			TweenService:Create(d, TweenInfo.new(3), { Transparency = 1 }):Play()
			task.delay(3, function()
				local i = table.find(splats, p)
				if i then
					table.remove(splats, i)
				end
				p:Destroy()
			end)
		end
	end)
end
-- is this spot under water? (the terrain's water)
local function inWater(pos)
	local ok, materials = pcall(function()
		local region = Region3.new(pos - Vector3.new(0.5, 0.5, 0.5), pos + Vector3.new(0.5, 0.5, 0.5)):ExpandToGrid(4)
		return workspace.Terrain:ReadVoxels(region, 4)
	end)
	return ok and materials[1] and materials[1][1] and materials[1][1][1] == Enum.Material.Water
end
-- a wound where an arrow is stuck: a drop swells there (stays on the wound), then falls; under water a red cloud
local function makeWound(arrow, at, scale)
	local a = Instance.new("Attachment")
	a.CFrame = at
	a.Parent = arrow
	local cloud = Instance.new("ParticleEmitter")
	cloud.Texture = WIND_PUFF
	cloud.Color = ColorSequence.new(BLOOD_RED, BLOOD_DARK)
	cloud.Speed = NumberRange.new(0.2, 0.8 * scale)
	cloud.SpreadAngle = Vector2.new(180, 180)
	cloud.Drag = 1.5
	cloud.Acceleration = Vector3.new(0, 0.15, 0)
	cloud.Lifetime = NumberRange.new(3, 5)
	cloud.Rotation = NumberRange.new(0, 360)
	cloud.RotSpeed = NumberRange.new(-15, 15)
	cloud.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3 * scale), NumberSequenceKeypoint.new(1, 2.4 * scale) })
	cloud.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.3, 0.6), NumberSequenceKeypoint.new(1, 1) })
	cloud.Rate = 0
	cloud.Parent = a
	local bead = Instance.new("ParticleEmitter")
	bead.Texture = BLOOD_DROP
	bead.Color = ColorSequence.new(BLOOD_RED, BLOOD_DARK)
	bead.Speed = NumberRange.new(0)
	bead.LockedToPart = true
	bead.Lifetime = NumberRange.new(0.6)
	bead.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.04), NumberSequenceKeypoint.new(0.85, 0.2), NumberSequenceKeypoint.new(1, 0.2) })
	bead.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.2, 0), NumberSequenceKeypoint.new(1, 0) })
	bead.Rate = 0
	bead.Parent = a
	local drop = Instance.new("ParticleEmitter")
	drop.Texture = BLOOD_DROP
	drop.Color = ColorSequence.new(BLOOD_DARK)
	drop.Orientation = Enum.ParticleOrientation.VelocityParallel
	drop.Speed = NumberRange.new(0)
	drop.Acceleration = Vector3.new(0, -32, 0)
	drop.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.16) })
	drop.Squash = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, -0.7) })
	drop.Rate = 0
	drop.Parent = a
	return { at = a, bead = bead, drop = drop, cloud = cloud }
end
-- one drop: swells for 0.6 s, falls, and marks the ground where it lands (where the wound was when it fell)
local function dripOnce(e)
	local w = e.wound
	if inWater(w.at.WorldPosition) then
		w.cloud:Emit(math.random(1, 2))
		return
	end
	w.bead:Emit(1)
	task.delay(0.55, function()
		if not w.at.Parent then
			return
		end
		local from = w.at.WorldPosition
		local hit = groundBelow(from, e.model)
		local fall = hit and math.sqrt(2 * math.max(from.Y - hit.Position.Y, 0.05) / 32) or 0.9
		w.drop.Lifetime = NumberRange.new(fall)
		w.drop:Emit(1)
		if hit then
			task.delay(fall, function()
				splat(hit.Position, hit.Normal, 0.3 + math.random() * 0.25)
			end)
		end
	end)
end

-- a flying arrow with a wind trail
-- ---- bow sounds (Creator Store takes; measured, so only the part that matters of each is played: { id, from s,
-- length s, volume }; a little random pitch each time). Heard by everyone near (3D): the draw from the archer, the
-- release from the bow, the hit where the arrow goes in - wood / stone, ground, or an animal.
local BOW_SOUNDS = {
	draw = { { 82271313074659, 0.55, 1.15, 0.7 }, { 109171490051533, 0.05, 1.05, 0.6 } }, -- "[SFX] Bow Draw", "Draw Bow"
	release = { { 9113166206, 0.85, 0.9, 1.3 } }, -- ProSound "Arrow Out, CU launch, whooshing"
	hard = { { 9113161719, 0.45, 0.6, 0.8 }, { 9113161406, 0.55, 0.6, 0.8 } }, -- ProSound "Arrow In And Hit" (wooden)
	ground = { { 9113165314, 2.05, 0.65, 1.6 } }, -- ProSound "Arrow In Landing In Mud" (its impact)
	flesh = { { 115374295541411, 0, 0.6, 0.7 }, { 129822254617682, 0, 0.7, 0.7 }, { 131010454040062, 0, 0.9, 0.7 } },
	-- the spear going into a creature: "melee spear stab" 1-3 (measured: loud 0.04-0.3 s, peak ~0.55 at 0.11-0.15 s)
	stab = { { 7441129018, 0.02, 0.45, 0.85 }, { 7441128032, 0.01, 0.45, 0.85 }, { 7441128600, 0.02, 0.5, 0.85 } },
	-- the sword cutting into a creature: "Sword_Hori", "Slash Body 1" (measured: loudest 0.10 / 0.17 s in)
	slash = { { 137364752797787, 0.03, 0.55, 0.8 }, { 85523032942826, 0.08, 0.6, 0.75 } },
	-- (an axe into a body - 2026-11-27: "axe hit flesh" / "flesh hit sound 2", as loud as the slash - measured)
	chop = { { 72635265890146, 0, 0.6, 0.55 }, { 135119591308242, 0.01, 0.4, 0.55 } },
	-- (a club into a body - 2026-11-27: a wooden club hitting a body - "Body Hits, Head Hits with 2x4 Wood Panel" 10 / 7
	-- (ProSoundEffects); measured: the hit at 0.26-0.28 s (peak 0.68) / 0.34 s (peak 0.59) - each played from just before
	-- it; a little louder than the slash / chop. (Was a boxing-glove thud - not a club.))
	bash = { { 9113502635, 0.23, 0.5, 0.95 }, { 9113502495, 0.31, 0.5, 1.0 } },
}
-- the hit marker's sound, heard by the shooter only (not in the world), several sounds at once: a crisp tick with a
-- soft punch under it; on a head shot the tick higher and a ding on top. { id, from (s), how long, vol, pitch }
-- (measured with an AudioAnalyzer: the CoD MW tick peaks at 0.11 s, the heavy one at 0.06 s, the ding at 0.1-0.25 s)
local MARK_SOUNDS = {
	body = {
		{ 138832207290954, 0.03, 0.4, 0.9, 1 }, -- "Call of Duty Modern Warfare hitmarker sound"
		{ 75881627871349, 0.02, 0.35, 0.35, 0.9 }, -- "heavy hitmarker" (the punch under it)
	},
	head = {
		{ 138832207290954, 0.03, 0.4, 0.95, 1.15 },
		{ 17724154662, 0, 0.8, 0.85, 1 }, -- "Head hitmarker" (the ding)
		{ 75881627871349, 0.02, 0.35, 0.4, 0.85 },
	},
}
-- where an arrow went in (2026-11-26): the heart / lungs - chest, shoulder blades, ribs - hurt much more; a leg less,
-- and it limps (BowServer does the damage - the same numbers here for the instant-kill prediction)
local VITAL_MULT, LEG_MULT = 1.7, 0.6
local VITAL_WORDS = { "chest", "scapula", "rib", "heart", "lung", "thorax", "breast" }
local LEG_WORDS = { "hip", "thigh", "knee", "ankle", "toe", "foot", "hoof", "paw", "leg", "shoulder", "elbow", "wrist", "finger", "hand", "heel" }
local function zoneOf(bone)
	bone = bone:lower()
	for _, w in ipairs(VITAL_WORDS) do
		if bone:find(w) then
			return "vital"
		end
	end
	for _, w in ipairs(LEG_WORDS) do
		if bone:find(w) then
			return "leg"
		end
	end
	return "body"
end
local SPOOK_RANGE = 20 -- studs: a miss landing this close to an animal spooks it
local FLYBY_RANGE = 10 -- studs: an arrow flying past this close to an animal spooks it too (once it has gone by)
local SPOOK_SIZE = 0.25 -- (big animals notice from further: + this x their size)
-- zoom while drawing: hold Z - the view narrows to ZOOM_FOV x and the mouse turns slower, eased in / out
local ZOOM_KEY, ZOOM_FOV, ZOOM_SENS = Enum.KeyCode.Z, 0.62, 0.65
local BOW_COOLDOWN = 1 -- s from one shot until the bow can be drawn again (BowServer allows 0.9 for the lag)
-- an arrow flying past close by: ProSound "Doppler Whooshes" - each { id, its loudest moment (s), how much of it, vol };
-- started so that moment is when the arrow is nearest your head (measured with an AudioAnalyzer)
local WHOOSH = { { 9114156616, 0.41, 0.85, 1.6 }, { 9114159112, 0.51, 1.05, 1.6 }, { 9114157694, 0.47, 0.95, 1.6 } }
-- (studs: passing / coming down closer than this to your head - a high shot drifts a long way, 8 was almost never
-- met in play; farther off it is just quieter)
local WHOOSH_NEAR = 40
local SOUND_RANGE = { draw = 45, release = 140, hard = 110, ground = 90, flesh = 110, stab = 80, slash = 80, chop = 80, bash = 80 }
local SOFT_GROUND = {
	[Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true, [Enum.Material.Ground] = true,
	[Enum.Material.Mud] = true, [Enum.Material.Sand] = true, [Enum.Material.Snow] = true, [Enum.Material.Salt] = true,
	[Enum.Material.Fabric] = true,
}
task.spawn(function()
	local list = {}
	for _, takes in pairs(BOW_SOUNDS) do
		for _, t in ipairs(takes) do
			local s = Instance.new("Sound")
			s.SoundId = "rbxassetid://" .. t[1]
			table.insert(list, s)
		end
	end
	for _, t in ipairs(WHOOSH) do
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://" .. t[1]
		table.insert(list, s)
	end
	for _, layers in pairs(MARK_SOUNDS) do
		for _, t in ipairs(layers) do
			local s = Instance.new("Sound")
			s.SoundId = "rbxassetid://" .. t[1]
			table.insert(list, s)
		end
	end
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(list)
	end)
end)
-- play one (at a part, following it, or at a spot); returns the Sound
local function bowSound(kind, where)
	local takes = BOW_SOUNDS[kind]
	local t = takes[math.random(#takes)]
	local holder = typeof(where) == "Instance" and where or fxPart(CFrame.new(where))
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. t[1]
	s.Volume = t[4]
	s.PlaybackSpeed = 0.94 + math.random() * 0.12
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 6
	s.RollOffMaxDistance = SOUND_RANGE[kind]
	s.Parent = holder
	s.TimePosition = t[2]
	s:Play()
	s.TimePosition = t[2]
	task.delay(t[3] / s.PlaybackSpeed, function()
		if s.Parent then
			TweenService:Create(s, TweenInfo.new(0.08), { Volume = 0 }):Play()
			task.delay(0.1, function()
				s:Destroy()
				if holder ~= where then
					holder:Destroy()
				end
			end)
		end
	end)
	return s
end
-- the hit marker's sound: only the shooter hears it, not placed in the world - its layers all at once, the same
-- small random pitch for all of them (so it never sounds machine-gun identical)
local function markSound(kind)
	local vary = 0.97 + math.random() * 0.06
	for _, t in ipairs(MARK_SOUNDS[kind]) do
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://" .. t[1]
		s.Volume = t[4]
		s.PlaybackSpeed = t[5] * vary
		s.Parent = game:GetService("SoundService")
		s.TimePosition = t[2]
		s:Play()
		task.delay(t[3] / s.PlaybackSpeed + 0.1, function()
			s:Destroy()
		end)
	end
end
-- an arrow about to fly past your head: its whoosh, on the arrow (so it sweeps past), timed so the loudest moment is
-- when it is nearest (startIn: seconds till then)
local function whooshPast(arrowPart, startIn, t)
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. t[1]
	s.Volume = t[4]
	s.PlaybackSpeed = 0.95 + math.random() * 0.1
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 8
	s.RollOffMaxDistance = 80
	s.Parent = arrowPart
	s.TimePosition = math.max(0, t[2] - startIn)
	s:Play()
	task.delay(t[3], function()
		if s.Parent then
			TweenService:Create(s, TweenInfo.new(0.1), { Volume = 0 }):Play()
			task.delay(0.12, function()
				s:Destroy()
			end)
		end
	end)
end
-- stop a sound early, softly (letting go before the draw is over)
local function hushSound(s)
	if s and s.Parent then
		TweenService:Create(s, TweenInfo.new(0.1), { Volume = 0 }):Play()
		task.delay(0.12, function()
			s:Destroy()
		end)
	end
end
local otherDraws = {} -- [userId] = their draw sound
local spearsIn = {} -- [spear id] = a thrown spear in an animal here: { spear, part, bone, boneRel, rel, mine, at, animal, out, sent }

local function makeArrow(pos, vel)
	local a = arrowModel:Clone()
	a.CFrame = CFrame.lookAt(pos, pos + vel) * TIP_TURN
	local axis = Vector3.new(0, 1, 1).Unit
	local a0 = Instance.new("Attachment")
	a0.Position = -axis * 1.1 + Vector3.new(0, 0.05, -0.05)
	a0.Parent = a
	local a1 = Instance.new("Attachment")
	a1.Position = -axis * 1.1 - Vector3.new(0, 0.05, -0.05)
	a1.Parent = a
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.22
	trail.FaceCamera = true
	trail.LightEmission = 0.35
	trail.Color = ColorSequence.new(Color3.fromRGB(235, 245, 255))
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) })
	trail.Parent = a
	a.Parent = fxFolder
	return a
end

-- ---- the thrown spear (Q with the Stone Spear - ToolViewModelClient throws it, BowServer flies it; the numbers and the
-- flight are ReplicatedStorage.SpearThrow's, the same as the server's)
local Spear = require(ReplicatedStorage:WaitForChild("SpearThrow"))
-- (the bow as everyone sees it - the user's draw / held / shot animations on the character: ReplicatedStorage.Tool3P,
-- 2026-12-02)
local Tool3P = require(ReplicatedStorage:WaitForChild("Tool3P"))
-- (someone else's throw: its whoosh, there - "javelin_throw", loudest 0.1 s in: { id, loudest at, volume })
local SPEAR_RELEASE = { { 608600954, 0.10, 1.2 } }
-- (each spear's own mesh, by its tool's name - the Stone / Iron Spear; 2026-11-27)
local spearMeshes = {}
local spearNames = {} -- [spear id] = its tool's name ("fired")
local function spearPart(name)
	name = typeof(name) == "string" and game:GetService("StarterPack"):FindFirstChild(name) and name or "Stone Spear"
	local spearMesh = spearMeshes[name]
	if not spearMesh then
		local tool = game:GetService("StarterPack"):FindFirstChild(name)
		local h = tool and tool:FindFirstChild("Handle")
		if h then
			spearMesh = h:Clone()
			for _, c in ipairs(spearMesh:GetChildren()) do
				if not (c:IsA("SurfaceAppearance") or c:IsA("SpecialMesh")) then
					c:Destroy()
				end
			end
		else
			-- (no spear mesh to copy: a plain shaft the same size)
			spearMesh = Instance.new("Part")
			spearMesh.Size = Vector3.new(0.34, 5.93, 6.36)
			spearMesh.Transparency = 1
		end
		spearMesh.Anchored, spearMesh.CanCollide, spearMesh.CanTouch, spearMesh.CanQuery = true, false, false, false
		spearMesh.Massless, spearMesh.CastShadow = true, true
		spearMeshes[name] = spearMesh
	end
	return spearMesh:Clone()
end
-- a flying spear: the mesh, a faint trail of air off its back half, wind streaks peeling off the point (the first moment)
local function makeSpear(pos, vel, charge, name)
	charge = charge or 1
	local sp = spearPart(name)
	sp.Name = "FlyingSpear"
	sp.CFrame = Spear.cf(sp, pos, vel)
	local a, half = Spear.axis(sp)
	local across = Vector3.xAxis:Cross(a)
	local a0 = Instance.new("Attachment")
	a0.Position = -a * half * 0.8 + across * 0.05
	a0.Parent = sp
	local a1 = Instance.new("Attachment")
	a1.Position = -a * half * 0.8 - across * 0.05
	a1.Parent = sp
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.2 + 0.08 * charge
	trail.FaceCamera = true
	trail.LightEmission = 0.15
	trail.Color = ColorSequence.new(Color3.fromRGB(235, 245, 255))
	-- (a faint wake of air - soft at the spear, gone at its end)
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.82 - 0.1 * charge), NumberSequenceKeypoint.new(0.4, 0.9),
		NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.25) })
	trail.Parent = sp
	-- (streaks of air left along its path - pointing back along the shaft)
	local tip = Instance.new("Attachment")
	tip.CFrame = CFrame.lookAt(a * half * 0.7, a * half * 0.7 - a)
	tip.Parent = sp
	local streak = Instance.new("ParticleEmitter")
	streak.Texture = WIND_STREAK
	streak.Orientation = Enum.ParticleOrientation.VelocityParallel
	streak.EmissionDirection = Enum.NormalId.Front
	streak.SpreadAngle = Vector2.new(6, 6)
	streak.Speed = NumberRange.new(2, 4)
	streak.Lifetime = NumberRange.new(0.1, 0.16)
	streak.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(1, 0.42) })
	streak.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.78), NumberSequenceKeypoint.new(1, 1) })
	streak.LightEmission = 0.15
	streak.Rate = 10 + 16 * charge
	streak.Parent = tip
	sp.Parent = fxFolder
	return sp, trail, streak
end
-- (into the water: a splash and a ring at the surface; under it, bubbles off the shaft instead of the air's trail)
local function spearSplash(f, quiet)
	local p = fxPart(CFrame.new(f.pos))
	if quiet then
		p.Parent = nil -- (thrown under water: no splash - just the bubbles)
	end
	local drops = Instance.new("ParticleEmitter")
	drops.Texture = WIND_PUFF
	drops.Color = ColorSequence.new(Color3.fromRGB(225, 240, 255))
	drops.EmissionDirection = Enum.NormalId.Top
	drops.SpreadAngle = Vector2.new(30, 30)
	drops.Speed = NumberRange.new(8, 16)
	drops.Acceleration = Vector3.new(0, -50, 0)
	drops.Lifetime = NumberRange.new(0.35, 0.6)
	drops.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.15) })
	drops.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	drops.Rate = 0
	drops.Parent = p
	drops:Emit(16)
	local ring = Instance.new("ParticleEmitter")
	ring.Texture = WIND_PUFF
	ring.Color = ColorSequence.new(Color3.fromRGB(240, 248, 255))
	ring.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	ring.EmissionDirection = Enum.NormalId.Top
	ring.SpreadAngle = Vector2.new(0, 0)
	ring.Speed = NumberRange.new(0.5)
	ring.Lifetime = NumberRange.new(0.5, 0.6)
	ring.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 3.2) })
	ring.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	ring.Rate = 0
	ring.Parent = p
	ring:Emit(2)
	task.delay(1, function()
		p:Destroy()
	end)
	if f.trail then
		f.trail.Enabled = false
	end
	if f.streak then
		f.streak.Enabled = false
	end
	-- (bubbles off the shaft under water)
	local b = Instance.new("ParticleEmitter")
	b.Texture = WIND_PUFF
	b.Color = ColorSequence.new(Color3.fromRGB(230, 245, 255))
	b.Speed = NumberRange.new(0.5, 1.5)
	b.SpreadAngle = Vector2.new(180, 180)
	b.Acceleration = Vector3.new(0, 6, 0)
	b.Lifetime = NumberRange.new(0.5, 0.9)
	b.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(1, 0.22) })
	b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	b.Rate = 40
	b.Parent = f.model
	f.bubbles = b
end

local function startFlight(key, pos, vel, own, id, charge, kind, vis, spearName)
	if kind == "spear" then
		local model, trail, streak = makeSpear(pos, vel, charge, spearName)
		local _, half = Spear.axis(model)
		flying[key] = {
			model = model, pos = pos, vel = vel, age = 0, own = own, id = id, charge = 1, from = pos, spear = true, tip = half,
			tipAt = pos - vel.Unit * Spear.START, trail = trail, streak = streak, wet = Spear.isWater(pos),
			-- (your own: drawn first where the spear in your hand was, gliding onto its real line - vis)
			vis = typeof(vis) == "Vector3" and vis.Magnitude < 12 and vis or nil,
		}
		trail.Enabled = false -- (on once it's off your face - the flight below)
		-- (your own: unseen until it is wholly in front of your face - till then the spear in your hand flies on off it
		-- (ToolViewModelClient); drawn from beside the eye it was a huge shaft across the view)
		if own then
			model.LocalTransparencyModifier = 1
			flying[key].hidden = true
		end
		if flying[key].wet then
			spearSplash(flying[key], true)
		elseif not own then
			windBurst(pos + vel.Unit * 2, vel.Unit, 0.1 + 0.35 * (charge or 1)) -- (a small puff of air off their hand)
		end
		if not own then
			local t = SPEAR_RELEASE[math.random(#SPEAR_RELEASE)]
			local holder = fxPart(CFrame.new(pos))
			local snd = Instance.new("Sound")
			snd.SoundId = "rbxassetid://" .. t[1]
			snd.Volume = t[3] * (0.55 + 0.45 * (charge or 1))
			snd.PlaybackSpeed = (1.04 - 0.1 * (charge or 1)) * (0.97 + math.random() * 0.06)
			snd.RollOffMode = Enum.RollOffMode.InverseTapered
			snd.RollOffMinDistance = 6
			snd.RollOffMaxDistance = 90
			snd.Parent = holder
			snd.TimePosition = math.max(0, t[2] - 0.06)
			snd:Play()
			task.delay(1.5, function()
				holder:Destroy()
			end)
		end
		return
	end
	flying[key] = { model = makeArrow(pos, vel), pos = pos, vel = vel, age = 0, own = own, id = id, charge = charge or 0, from = pos,
		tipAt = pos - vel.Unit * 1.5 } -- (the first ray from the head: not through a wall right in front of you)
	windBurst(pos, vel.Unit, charge)
	bowSound("release", pos)
end
local function endFlight(key)
	local f = flying[key]
	if f then
		flying[key] = nil
		f.model:Destroy()
	end
end

-- ---- aiming and shooting
local bowTool -- the equipped Bow
local drawAt
local cross = { kick = 0, charge = 0, hitAt = -10, lockAt = -10 } -- the crosshair (built further down)
do
	local menuGui = player:WaitForChild("PlayerGui")
	cross.modals = {}
	local function trackModal(d)
		if d:IsA("GuiButton") and d.Modal then
			table.insert(cross.modals, d)
		end
	end
	for _, d in ipairs(menuGui:GetDescendants()) do
		trackModal(d)
	end
	menuGui.DescendantAdded:Connect(trackModal)
	cross.menuOpen = function()
		for i = #cross.modals, 1, -1 do
			local b = cross.modals[i]
			if not b:IsDescendantOf(menuGui) then
				table.remove(cross.modals, i)
			else
				local node, shown = b, true
				while node and not node:IsA("LayerCollector") do
					if node:IsA("GuiObject") and not node.Visible then
						shown = false
						break
					end
					node = node.Parent
				end
				if shown and node and node.Enabled then
					return true
				end
			end
		end
		return false
	end
end
-- a hit of yours landed: the marker flashes (bigger and red on a head) and you hear it
-- (silent: the spear's thrust - no hit sounds for it, user 2026-11-26)
local dmgGui = Instance.new("ScreenGui")
dmgGui.Name = "HorizonDamageNumbers"
dmgGui.ResetOnSpawn = false
dmgGui.IgnoreGuiInset = true
dmgGui.DisplayOrder = 6
dmgGui.Parent = player:WaitForChild("PlayerGui")
local dmgLive = {}
local function showDamage(amount, red, big)
	local n = math.floor(amount + 0.5)
	if n < 1 then
		return
	end
	local slot = 0
	for _, d in ipairs(dmgLive) do
		if os.clock() - d.born < 1.1 then
			slot += 1
		end
	end
	slot %= 3
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0, 0.5)
	label.Size = UDim2.fromOffset(60, 24)
	label.Font = Enum.Font.PatrickHand
	label.Text = tostring(n)
	label.TextSize = big and 20 or 15
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = red and Color3.fromRGB(229, 83, 61) or Color3.fromRGB(237, 232, 220)
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.TextStrokeTransparency = 0.55
	local sc = Instance.new("UIScale")
	sc.Parent = label
	label.Parent = dmgGui
	local d = { label = label, scale = sc, born = os.clock(), slot = slot }
	table.insert(dmgLive, d)
end
RunService.RenderStepped:Connect(function()
	if #dmgLive == 0 then
		return
	end
	local camera = workspace.CurrentCamera
	local mid = camera and camera.ViewportSize / 2 or Vector2.zero
	for i = #dmgLive, 1, -1 do
		local d = dmgLive[i]
		local t = os.clock() - d.born
		if t > 1.1 then
			d.label:Destroy()
			table.remove(dmgLive, i)
		else
			local k = t / 1.1
			local rise = 1 - (1 - math.min(1, k * 2)) ^ 3
			d.label.Position = UDim2.fromOffset(mid.X + 16, mid.Y - 9 - d.slot * 14 - rise * 6)
			d.scale.Scale = t < 0.1 and 1.3 - 0.3 * t / 0.1 or 1
			local fadeK = k < 0.65 and 0 or (k - 0.65) / 0.35
			d.label.TextTransparency = fadeK
			d.label.TextStrokeTransparency = 0.55 + 0.45 * fadeK
		end
	end
end)
local healthSeen = setmetatable({}, { __mode = "k" })
local function healthOf(m)
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		return hum.Health, hum.MaxHealth
	end
	local h = m:GetAttribute("Health")
	if type(h) == "number" then
		local max = m:GetAttribute("MaxHealth")
		return h, type(max) == "number" and max or h
	end
	return nil, nil
end

local function markHit(head, silent, target, killed)
	local Settings = require(game:GetService("ReplicatedStorage"):WaitForChild("HorizonSettings"))
	local shown = Settings.get("hit") ~= false
	local numbers = MOBILE and Settings.get("dmg") ~= false
	local t0 = os.clock()
	if shown then
		cross.hitAt, cross.hitHead, cross.hitKill = t0, head, killed == true
	end
	if not silent then
		markSound(head and "head" or "body")
	end
	if not MOBILE or typeof(target) ~= "Instance" or not (shown or numbers) then
		return
	end
	local before = healthSeen[target]
	if before == nil then
		local _, max = healthOf(target)
		before = max
	end
	local numberDone = not numbers or before == nil
	local killDone = not shown or killed == true
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local hum = target:FindFirstChildOfClass("Humanoid")
		local dead = target:GetAttribute("Dying") == true or (target:GetAttribute("Health") or 1) <= 0 or (hum ~= nil and hum.Health <= 0)
		if not numberDone then
			local h = healthOf(target)
			if h and h < before - 0.5 then
				numberDone = true
				healthSeen[target] = h
				showDamage(before - h, head or dead or killed, head or dead or killed)
			end
		end
		if not killDone and dead then
			killDone = true
			if cross.hitAt == t0 then
				cross.hitAt, cross.hitKill = os.clock(), true
			end
		end
		if (numberDone and killDone) or os.clock() - t0 > 0.8 or not target.Parent then
			conn:Disconnect()
		end
	end)
end
local tokens = {} -- [token] = local key, until the server's id comes back

local function aimDirection(head)
	local camera = workspace.CurrentCamera
	local firstPerson = (camera.CFrame.Position - head.Position).Magnitude < 1
	-- (2026-12-04, user: "center the cursor for the mobile players in middle so the cursor cant move") a phone / tablet (touch, no mouse): the middle of the screen, like first person
	local screen = (firstPerson or (UserInputService.TouchEnabled and not UserInputService.MouseEnabled)) and camera.ViewportSize / 2 or UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(screen.X, screen.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character, fxFolder, workspace:FindFirstChild("StuckArrows") }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	local target = hit and hit.Position or ray.Origin + ray.Direction * 1000
	local dir = target - head.Position
	return dir.Magnitude > 0.1 and dir.Unit or camera.CFrame.LookVector
end

local lastShotAt = -10
local wantDraw = false -- (pressed while the bow was still cooling down: drawn the moment it can be)
local function onActivated()
	-- (swimming: no bow - only the spear in the water, user 2026-12-03)
	local swimHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if player:GetAttribute("Sleeping") or swimHum and swimHum:GetState() == Enum.HumanoidStateType.Swimming then
		wantDraw = false
		return
	end
	if os.clock() - lastShotAt < BOW_COOLDOWN then
		wantDraw = true
		return
	end
	wantDraw = false
	if (player:GetAttribute("Arrows") or 0) <= 0 then
		local inv = player:FindFirstChildOfClass("PlayerGui") and player.PlayerGui:FindFirstChild("HorizonInventoryUI")
		local toast = inv and inv:FindFirstChild("ShowToast")
		if toast then
			toast:Fire("stone_arrows", "No arrows")
		else
			showHint("No arrows")
		end
		return
	end
	drawAt = os.clock()
	bowEvent:FireServer("draw")
	Tool3P.bow(player.Character, "draw")
	local head = player.Character and player.Character:FindFirstChild("Head")
	if head then
		hushSound(cross.drawSound)
		cross.drawSound = bowSound("draw", head)
	end
end
local function onDeactivated()
	wantDraw = false
	if not drawAt then
		return
	end
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local held = os.clock() - drawAt
	drawAt = nil
	hushSound(cross.drawSound)
	cross.drawSound = nil
	-- (drawn on land, then into the water: let down, not shot - spear only in the water)
	local swimHum = character and character:FindFirstChildOfClass("Humanoid")
	local swim = swimHum ~= nil and swimHum:GetState() == Enum.HumanoidStateType.Swimming
	if not head or swim or (player:GetAttribute("Arrows") or 0) <= 0 then
		Tool3P.bow(character, "cancel")
		return
	end
	local dir = aimDirection(head)
	local token = math.random(1, 2 ^ 30)
	bowEvent:FireServer("release", dir, token)
	Tool3P.bow(character, "shot")
	lastShotAt = os.clock()
	cross.kick = 1
	-- (drawn right away on this screen; the server's copy is matched to it by the token)
	local charge = math.clamp((held - DRAW_START) / DRAW_FULL, 0, 1)
	local key = "t" .. token
	tokens[token] = key
	startFlight(key, head.Position + dir * 1.5, dir * (SPEED_MIN + (SPEED_MAX - SPEED_MIN) * charge), true, nil, charge)
	task.delay(3, function()
		tokens[token] = nil
	end)
end

-- (your own spear throw: ToolViewModelClient - drawn at once; the server's "fired" makes it that spear)
local throwLocal = Instance.new("BindableEvent")
throwLocal.Name = "SpearThrowLocal"
throwLocal.Parent = player
throwLocal.Event:Connect(function(pos, vel, token, vis, charge, spearName)
	if typeof(pos) ~= "Vector3" or typeof(vel) ~= "Vector3" or typeof(token) ~= "number" then
		return
	end
	local key = "t" .. token
	tokens[token] = key
	startFlight(key, pos, vel, true, nil, typeof(charge) == "number" and charge or 1, "spear", vis, spearName)
	cross.kick = 1
	task.delay(3, function()
		tokens[token] = nil
		-- (the server never took that throw: its flight here goes too)
		local fl = flying[key]
		if fl and not fl.id then
			endFlight(key)
		end
	end)
end)

local toolConnections = {}
local function watchTool(tool)
	for _, c in ipairs(toolConnections) do
		c:Disconnect()
	end
	table.clear(toolConnections)
	bowTool = tool
	drawAt = nil
	wantDraw = false
	hushSound(cross.drawSound)
	cross.drawSound = nil
	if tool then
		table.insert(toolConnections, tool.Activated:Connect(onActivated))
		table.insert(toolConnections, tool.Deactivated:Connect(onDeactivated))
	end
end

-- ---- held drawn too long: the aim sways more and more (slow drift + trembling arms), settles when let go.
-- The camera turns by the change since last frame (the camera script carries on from where it points), so it
-- never drifts off for good and the shot goes where you see it point.
local swayAmt, swayLast = 0, CFrame.identity
RunService:BindToRenderStep("BowSway", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local camera = workspace.CurrentCamera
	local target = 0
	if drawAt and bowTool and bowTool.Parent == player.Character then
		local x = math.clamp((os.clock() - drawAt - DRAW_START - DRAW_FULL - SWAY_AFTER) / SWAY_RAMP, 0, 1)
		target = x * x * (3 - 2 * x)
	end
	swayAmt += (target - swayAmt) * math.min(1, dt * (target > swayAmt and 2 or 6))
	local sway = CFrame.identity
	if swayAmt > 0.001 then
		local t = os.clock()
		local a = SWAY_MAX * swayAmt
		local yaw = (math.noise(t * 0.6, 1.7) * 1.3 + math.noise(t * 2.2, 4.1) * 0.3) * a
		local pitch = (math.noise(t * 0.5, 7.3) * 1.1 + math.noise(t * 2.0, 9.9) * 0.3) * a
		pitch += math.noise(t * 13, 3.3) * math.rad(0.35) * swayAmt -- (trembling)
		sway = CFrame.Angles(pitch, yaw, 0)
	end
	if camera and sway ~= swayLast then
		camera.CFrame = camera.CFrame * swayLast:Inverse() * sway
	end
	swayLast = sway
end)

-- ---- the crosshair (with the Bow) - "clean dot" (style C, picked by the user): a dot and a soft circle, with a power
-- bar under it. The circle tightens as you draw and the bar fills; at full draw it locks on (gold, a short pulse); a
-- tired, swaying aim widens the circle and turns it orange-red; a shot kicks it open; your arrow hitting an animal
-- flashes a hit marker (bigger and red on a head shot). In third person it is where the mouse is (the shot goes there),
-- in first person the middle of the screen. Dimmed with no arrows.
do
	local gui = Instance.new("ScreenGui")
	gui.Name = "BowCrosshair"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 5
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")
	local root = Instance.new("Frame")
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Size = UDim2.fromOffset(140, 140)
	local small = Instance.new("UIScale") -- (the user: smaller)
	small.Scale = CROSSHAIR_SCALE
	small.Parent = root
	root.BackgroundTransparency = 1
	root.Parent = gui
	local function round(f, parent)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = f
		f.Parent = parent or root
		return f
	end
	local function frame(w, h, color)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromOffset(w, h)
		f.BackgroundColor3 = color or Color3.new(1, 1, 1)
		f.BorderSizePixel = 0
		return f
	end
	local DARK = Color3.fromRGB(20, 18, 28)
	local function sprite(cell, units)
		local f = Instance.new("ImageLabel")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromOffset(units * CROSS_U, units * CROSS_U)
		f.BackgroundTransparency = 1
		f.Image = CROSS_SHEET
		f.ImageRectSize = Vector2.new(128, 128)
		f.ImageRectOffset = Vector2.new(cell % 4 * 128, math.floor(cell / 4) * 128)
		f.Parent = root
		return f
	end
	if MOBILE then
		cross.penRing = sprite(9, 128 / 8.5)
		cross.penRing.Visible = false
		cross.dot = sprite(0, 128 / 36)
		cross.plainDot = round(frame(8, 8))
		cross.plainDot.BackgroundTransparency = 1
		cross.lineA, cross.ringP, cross.dotS, cross.goldK = 0, 0, 1, 0
	else
		-- the dot (with a dark edge)
		local dot = round(frame(7, 7))
		local dotEdge = Instance.new("UIStroke")
		dotEdge.Color = DARK
		dotEdge.Thickness = 1.5
		dotEdge.Transparency = 0.25
		dotEdge.Parent = dot
		cross.dot = dot
		-- the soft circle: a thin light line over a wider dark one, so it reads on sky and grass
		local function circle(thick, color, z)
			local f = round(frame(46, 46))
			f.BackgroundTransparency = 1
			f.ZIndex = z
			local s = Instance.new("UIStroke")
			s.Thickness = thick
			s.Color = color
			s.Parent = f
			return f, s
		end
		cross.ringShadow, cross.ringShadowStroke = circle(3.5, DARK, 1)
		cross.ring, cross.ringStroke = circle(1.5, Color3.new(1, 1, 1), 2)
	end
	-- the power bar under it
	local bar = round(frame(48, 8, DARK))
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.BackgroundTransparency = 0.45
	local fill = round(frame(4, 4), bar)
	fill.AnchorPoint = Vector2.new(0, 0.5)
	fill.Position = UDim2.new(0, 2, 0.5, 0)
	if MOBILE then
		bar.Visible = false
	end
	cross.bar, cross.barFill = bar, fill
	-- the hit marker: four short slanted bars round the middle
	local hm = frame(44, 44)
	hm.BackgroundTransparency = 1
	hm.Parent = root
	cross.marks = {}
	for i = 1, 4 do
		if MOBILE then
			local m = sprite(1, 128 / 30 * 2.3 / 3.9)
			m.Rotation = 45 + 90 * (i - 1)
			m.Parent = hm
			cross.marks[i] = { img = m, angle = math.rad(45 + 90 * (i - 1)) }
		else
			local a = math.rad(45 + 90 * (i - 1))
			local f = round(frame(3, 10), hm)
			f.Rotation = 45 + 90 * (i - 1) + 90
			f.Position = UDim2.new(0.5, math.cos(a) * 11, 0.5, math.sin(a) * 11)
			local s = Instance.new("UIStroke")
			s.Color = DARK
			s.Thickness = 1.5
			s.Transparency = 0.2
			s.Parent = f
			cross.marks[i] = f
		end
	end
	cross.hm = hm
	cross.hmScale = Instance.new("UIScale")
	cross.hmScale.Parent = hm
	cross.gui, cross.root = gui, root
end
local GOLD, TIRED, WHITE = MOBILE and Color3.fromRGB(233, 185, 73) or Color3.fromRGB(255, 214, 120), Color3.fromRGB(255, 110, 70), Color3.new(1, 1, 1)
RunService:BindToRenderStep("BowCrosshair", Enum.RenderPriority.Camera.Value + 2, function(dt)
	-- (the spear shows it too - user 2026-11-26: the same dot and circle and its hit marker; no power bar, no arrows)
	local held = player.Character and player.Character:FindFirstChildOfClass("Tool")
	local spearHeld = held ~= nil and (held:GetAttribute("ViewModel") == "SpearStabAnim1" or held:GetAttribute("ViewModel") == "IronSpearStabAnim1")
	local heldVM = held ~= nil and held:GetAttribute("ViewModel")
	local swordHeld = heldVM == "SwordSwingAnim1" or heldVM == "IronSwordSwingAnim1" or heldVM == "CutlassSwingAnim1" or heldVM == "CaptainCutlassSwingAnim1"
		or heldVM == "AxeChopAnim1" or heldVM == "MetalAxeChopAnim1" -- (the swords and axes too - 2026-11-27)
		or heldVM == "PickaxeSwingAnim1" or heldVM == "MetalPickaxeSwingAnim1" -- (and the pickaxes)
		or heldVM == "ClubSwingAnim1" or heldVM == "KnifeSwingAnim1" -- (and the club, the knife)
		or heldVM == "BuildHammerAnim1" -- (and the building hammer - to aim what it taps)
		or heldVM == "CrossbowGrappleAnim1" -- (and the grappling hook - where it will hook, 2026-11-29)
		or (held ~= nil and held.Name == "Building Plan") -- (and the building plan - where it places, 2026-12-02)
	-- (2026-12-04, user: "make the cursor for the fists as well the normal fists without eaquopping anything for pc and
	-- mobile all") nothing in hand = the fists (ToolViewModelClient): the crosshair too - not in the water and not at a
	-- raft's helm (no fists there); no bar, never dimmed
	local fistHum = (held == nil and player.Character) and player.Character:FindFirstChildOfClass("Humanoid") or nil
	local fistsOn = fistHum ~= nil and fistHum.Health > 0 and fistHum:GetState() ~= Enum.HumanoidStateType.Swimming
		and not (fistHum.SeatPart and fistHum.SeatPart.Name == "Helm")
	local equipped = ((bowTool ~= nil and bowTool.Parent == player.Character) or spearHeld or swordHeld or fistsOn) and not cross.menuOpen()
	if equipped ~= cross.on then
		cross.on = equipped
		cross.gui.Enabled = equipped
		UserInputService.MouseIconEnabled = not equipped
		cross.charge, cross.kick = 0, 0
	end
	if not equipped then
		return
	end
	-- (the crosshair is the cursor while it shows - the mouse's own icon stays hidden, even if another script showed it)
	if UserInputService.MouseIconEnabled then
		UserInputService.MouseIconEnabled = false
	end
	-- (the building plan's piece wheel open (hold RMB): no crosshair over it)
	local buildUI = held ~= nil and held.Name == "Building Plan" and player.PlayerGui:FindFirstChild("BuildingUI")
	local wheelUI = buildUI and buildUI:FindFirstChild("Wheel")
	cross.gui.Enabled = not (wheelUI and wheelUI.Visible)
	local camera = workspace.CurrentCamera
	local head = player.Character and player.Character:FindFirstChild("Head")
	local firstPerson = head and camera and (camera.CFrame.Position - head.Position).Magnitude < 1
	-- (2026-12-04, user: "center the cursor for the mobile players in middle so the cursor cant move") a phone / tablet (touch, no mouse): the middle of the screen, like first person
	local at = (firstPerson or not camera or (UserInputService.TouchEnabled and not UserInputService.MouseEnabled)) and (camera and camera.ViewportSize / 2 or Vector2.zero) or UserInputService:GetMouseLocation()
	cross.root.Position = UDim2.fromOffset(at.X, at.Y)
	local now = os.clock()
	-- (charging a spear throw - Q held: its charge, like the bow's draw)
	local throwC = spearHeld and player:GetAttribute("SpearThrowCharge") or nil
	local drawing = drawAt ~= nil or throwC ~= nil
	local target = throwC or (drawAt and math.clamp((now - drawAt - DRAW_START) / DRAW_FULL, 0, 1)) or 0
	cross.charge += (target - cross.charge) * math.min(1, dt * (target > cross.charge and 16 or 10))
	cross.kick = math.max(0, cross.kick - dt * 5)
	local c = cross.charge
	local ease = c * c * (3 - 2 * c)
	-- locked on at full draw: a short pulse
	if target >= 1 and not cross.locked then
		cross.locked, cross.lockAt = true, now
	elseif target < 1 then
		cross.locked = false
	end
	local pulse = cross.locked and math.exp(-(now - cross.lockAt) * 9) or 0
	local noArrows = not (spearHeld or swordHeld or fistsOn) and (player:GetAttribute("Arrows") or 0) <= 0
	local tired = swayAmt
	local color
	if MOBILE then
		cross.goldK = math.clamp(cross.goldK + (cross.locked and dt / 0.05 or -dt / 0.1), 0, 1)
		local goldMix = cross.goldK * cross.goldK * (3 - 2 * cross.goldK)
		color = WHITE:Lerp(GOLD, goldMix):Lerp(TIRED, math.clamp(tired * 1.2, 0, 1))
	else
		color = WHITE:Lerp(GOLD, cross.locked and 1 or ease * 0.35):Lerp(TIRED, math.clamp(tired * 1.2, 0, 1))
	end
	local fade = noArrows and 0.55 or 0
	local kick = cross.kick * cross.kick
	-- the circle: tightens as you draw, opens with sway / a shot, pulses on lock
	local size = 0
	if MOBILE then
		local promptOn = player:GetAttribute("PromptAim") == true
		cross.ringP = promptOn and math.min(1, cross.ringP + dt / 0.1) or math.max(0, cross.ringP - dt / 0.08)
		local ringFrame = math.clamp(math.ceil(cross.ringP * 8 - 0.05), 0, 8)
		cross.penRing.Visible = ringFrame > 0
		if ringFrame > 0 then
			local cell = 1 + ringFrame
			cross.penRing.ImageRectOffset = Vector2.new(cell % 4 * 128, math.floor(cell / 4) * 128)
			cross.penRing.ImageColor3 = GOLD
			cross.penRing.ImageTransparency = math.max(fade, 1 - math.min(1, cross.ringP * 3))
		end
		cross.lineA += ((drawing and math.min(1, ease * 3 + 0.35) or kick) - cross.lineA) * math.min(1, dt * 14)
		local wantS = (promptOn and 0.8 or 1) + (cross.locked and 0.12 or 0) + pulse * 0.1
		cross.dotS += (wantS - cross.dotS) * math.min(1, dt * 18)
		local dotPx = 128 / 36 * CROSS_U * cross.dotS
		cross.dot.Size = UDim2.fromOffset(dotPx, dotPx)
		cross.dot.ImageColor3 = promptOn and GOLD or color
		local bowMix = 0
		cross.dot.ImageTransparency = math.max(fade, bowMix)
		cross.plainDot.Size = UDim2.fromOffset(dotPx * 0.78, dotPx * 0.69)
		cross.plainDot.Position = UDim2.new(0.5, 0, 0.5, dotPx * 0.043)
		cross.plainDot.BackgroundColor3 = promptOn and GOLD or color
		cross.plainDot.BackgroundTransparency = math.max(fade, 1 - bowMix)
	else
		size = (46 - 18 * ease + tired * 22 + kick * 26) * (1 + pulse * 0.22)
		cross.ring.Size = UDim2.fromOffset(size, size)
		cross.ringShadow.Size = cross.ring.Size
		local ringT = 0.55 - 0.45 * ease
		cross.ringStroke.Color = color
		cross.ringStroke.Transparency = math.max(ringT, fade)
		cross.ringShadowStroke.Transparency = math.min(1, math.max(ringT, fade) + 0.4)
		cross.dot.BackgroundColor3 = color
		cross.dot.BackgroundTransparency = fade
	end
	-- the power bar: under the circle, fills with the draw (gold when full)
	cross.bar.Position = UDim2.new(0.5, 0, 0.5, MOBILE and 42 or size / 2 + 10)
	cross.bar.BackgroundTransparency = 0.45 + 0.55 * (1 - math.min(1, ease * 4 + (drawing and 1 or 0)))
	cross.barFill.Size = UDim2.fromOffset(math.max(4, 44 * c), 4)
	cross.barFill.BackgroundColor3 = color:Lerp(GOLD, 0.5)
	cross.barFill.BackgroundTransparency = math.max(fade, drawing and 0 or 1 - c)
	-- (cooling down after a shot: the bar shows the time left, draining, in grey)
	local coolLeft = BOW_COOLDOWN - (os.clock() - lastShotAt)
	if coolLeft > 0 and not drawAt and not spearHeld and not swordHeld and not fistsOn then
		local k = coolLeft / BOW_COOLDOWN
		cross.bar.BackgroundTransparency = math.max(fade, 0.55)
		cross.barFill.Size = UDim2.fromOffset(math.max(4, 44 * k), 4)
		cross.barFill.BackgroundColor3 = Color3.fromRGB(170, 170, 170)
		cross.barFill.BackgroundTransparency = math.max(fade, 0.25)
	end
	-- (the spear: its cooldown, like the bow's - the bar draining in grey until the next thrust can go; ToolViewModelClient's
	-- "SpearCharge" (0 just thrust .. 1 ready - 1.6 s, longer under water))
	if (spearHeld and not throwC) or swordHeld then
		-- (the sword: its swing's cooldown the same way - "SwordCharge")
		-- (the grappling hook: its own - "GrappleCharge", GrappleClient, 2026-11-29)
		local key = heldVM == "CrossbowGrappleAnim1" and "GrappleCharge" or (swordHeld and "SwordCharge" or "SpearCharge")
		local left = 1 - (player:GetAttribute(key) or 1)
		local coolShow = left > 0
		cross.bar.BackgroundTransparency = coolShow and 0.55 or 1
		cross.barFill.Size = UDim2.fromOffset(math.max(4, 44 * math.clamp(left, 0, 1)), 4)
		cross.barFill.BackgroundColor3 = Color3.fromRGB(170, 170, 170)
		cross.barFill.BackgroundTransparency = coolShow and 0.25 or 1
	end
	-- hit marker
	local since = now - cross.hitAt
	if MOBILE then
		local markLife = cross.hitKill and 0.5 or 0.32
		if since < markLife then
			local k = since / markLife
			local out = 1 - (1 - k) ^ 3
			local s = (cross.hitKill and 1.35 or cross.hitHead and 1.2 or 1) * (1 - 0.3 * k)
			local markPx = 128 / 30 * CROSS_U * 2.3 / 3.9 * s
			local r = (2.2 + 2.2 * out) * CROSS_U + 1.15 * CROSS_U * s
			cross.hm.Visible = true
			cross.hmScale.Scale = 1
			for _, m in ipairs(cross.marks) do
				m.img.Size = UDim2.fromOffset(markPx, markPx)
				m.img.Position = UDim2.new(0.5, math.sin(m.angle) * r, 0.5, -math.cos(m.angle) * r)
				m.img.ImageColor3 = (cross.hitHead or cross.hitKill) and Color3.fromRGB(229, 83, 61) or WHITE
				m.img.ImageTransparency = k * k
			end
		else
			cross.hm.Visible = false
		end
	else
		if since < 0.45 then
			local k = since / 0.45
			cross.hm.Visible = true
			cross.hmScale.Scale = (cross.hitHead and 1.35 or 1) * (1 + 0.5 * math.exp(-since * 18))
			for _, m in ipairs(cross.marks) do
				m.BackgroundColor3 = cross.hitHead and Color3.fromRGB(255, 70, 70) or WHITE
				m.BackgroundTransparency = k * k
			end
		else
			cross.hm.Visible = false
		end
	end
end)

-- ---- the server
-- ---- the spear's thrust went in (BowServer "stabbed"): a spurt of blood where the point went in - drops flying back
-- out of the wound and spattering the ground - and the wound bleeds on like an arrow wound (drips, a trail if it runs,
-- on its body if it dies) - an invisible carrier on that bone. No sound. Every screen; the marker on your own.
local function stabBlood(cf, scale, inWaterNow, skip)
	local p = fxPart(cf)
	p.Size = Vector3.new(0.1, 0.1, 0.1)
	local a = Instance.new("Attachment")
	a.Parent = p
	if inWaterNow then
		local cloud = Instance.new("ParticleEmitter")
		cloud.Texture = WIND_PUFF
		cloud.Color = ColorSequence.new(BLOOD_RED, BLOOD_DARK)
		cloud.Speed = NumberRange.new(0.5, 1.5 * scale)
		cloud.SpreadAngle = Vector2.new(180, 180)
		cloud.Drag = 1.5
		cloud.Lifetime = NumberRange.new(2.5, 4)
		cloud.Rotation = NumberRange.new(0, 360)
		cloud.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4 * scale), NumberSequenceKeypoint.new(1, 2.8 * scale) })
		cloud.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
		cloud.Rate = 0
		cloud.Parent = a
		cloud:Emit(4)
	else
		-- (a quick fine mist at the wound)
		local mist = Instance.new("ParticleEmitter")
		mist.Texture = WIND_PUFF
		mist.Color = ColorSequence.new(BLOOD_RED)
		mist.EmissionDirection = Enum.NormalId.Back
		mist.SpreadAngle = Vector2.new(60, 60)
		mist.Speed = NumberRange.new(1, 3)
		mist.Drag = 4
		mist.Lifetime = NumberRange.new(0.25, 0.4)
		mist.Rotation = NumberRange.new(0, 360)
		mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3 * scale), NumberSequenceKeypoint.new(1, 1.1 * scale) })
		mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
		mist.Rate = 0
		mist.Parent = a
		mist:Emit(2)
		-- (the drops: 6-8 thrown out of the wound - back towards the thruster, up a little - each one flying its own arc and
		-- leaving a round mark exactly where it lands; every drop you see fly ends up on the ground - user 2026-11-26).
		-- Each looks like the old spurt's particles (user: "keep the vfx blood"): the BLOOD_DROP image in the red / dark
		-- colours, stretched and turned along its flight on screen - not a ball
		groundBelow(cf.Position, skip) -- (sets groundParams' list: never a body, a player, an arrow)
		local back = -cf.LookVector
		local side = back:Cross(Vector3.yAxis)
		side = side.Magnitude > 0.05 and side.Unit or Vector3.xAxis
		local drops = {}
		for _ = 1, math.random(6, 8) do
			local size = (0.09 + math.random() * 0.07) * math.clamp(scale, 0.9, 1.4)
			local d = fxPart(cf)
			d.Name = "BloodDrop"
			d.Size = Vector3.new(0.05, 0.05, 0.05)
			local g = Instance.new("BillboardGui")
			g.Size = UDim2.fromScale(size * 1.6, size * 1.6) -- (studs)
			g.LightInfluence = 0
			g.Adornee = d
			g.Parent = d
			local mesh = Instance.new("ImageLabel")
			mesh.BackgroundTransparency = 1
			mesh.Image = BLOOD_DROP
			mesh.ImageColor3 = BLOOD_RED:Lerp(BLOOD_DARK, math.random() * 0.7)
			mesh.AnchorPoint = Vector2.new(0.5, 0.5)
			mesh.Position = UDim2.fromScale(0.5, 0.5)
			mesh.Size = UDim2.fromScale(0.62, 1)
			mesh.Parent = g
			local dir = (back + side * (math.random() - 0.5) * 1.1 + Vector3.yAxis * (0.2 + math.random() * 0.45)).Unit
			table.insert(drops, { part = d, mesh = mesh, pos = cf.Position, vel = dir * (3 + math.random() * 4.5), size = size, age = 0 })
		end
		local conn
		conn = RunService.Heartbeat:Connect(function(dt)
			for i = #drops, 1, -1 do
				local dr = drops[i]
				local vel = dr.vel - Vector3.yAxis * 55 * dt
				local step = (dr.vel + vel) * 0.5 * dt
				local hit = workspace:Raycast(dr.pos, step, groundParams)
				dr.age += dt
				if hit or dr.age > 3 then
					dr.part:Destroy()
					table.remove(drops, i)
					if hit and hit.Material ~= Enum.Material.Water then
						-- (a round mark: a bigger drop, a bigger mark)
						splat(hit.Position, hit.Normal, 0.2 + dr.size * 1.8 + math.random() * 0.08)
					end
				else
					dr.pos += step
					dr.vel = vel
					dr.part.CFrame = CFrame.new(dr.pos)
					-- (the image turned along the way it flies on screen, like the particles' VelocityParallel; a little longer
					-- the faster it goes)
					local cam = workspace.CurrentCamera
					if cam then
						local a = cam:WorldToViewportPoint(dr.pos)
						local b = cam:WorldToViewportPoint(dr.pos + vel.Unit * 0.5)
						local dx, dy = b.X - a.X, b.Y - a.Y
						if dx * dx + dy * dy > 1e-4 then
							dr.mesh.Rotation = math.deg(math.atan2(dx, -dy))
						end
					end
					dr.mesh.Size = UDim2.fromScale(0.62, math.min(1, 0.7 + vel.Magnitude * 0.04))
				end
			end
			if #drops == 0 then
				conn:Disconnect()
			end
		end)
	end
	task.delay(1.5, function()
		p:Destroy()
	end)
end

-- (just started - joined late / rejoined: the arrows already in animals and bodies, so they show here and can be
-- picked up here too - once the animals are in, 2026-11-30)
task.delay(5, function()
	bowEvent:FireServer("arrowSync")
end)
-- (2026-12-06) a melee hit of yours is shown here the moment it lands (ToolViewModelClient's MeleeLocalHit, below); the
-- server's "stabbed" for it, coming back a round trip later, is then skipped here - one per hit shown (a head off still
-- shows: only the server knows the finisher killed)
local predicted = {} -- [model] = { n = hits shown here not yet back from the server, t = the last }
local function onBowEvent(action, id, a, b, c, d, e, g, h, mine)
	if action == "stabbed" then
		local model, part, boneName, rel, dead, npc, kind = a, b, c, d, e, g, h
		if not mine and id == player.UserId and kind ~= "behead" and typeof(model) == "Instance" then
			local p = predicted[model]
			if p and p.n > 0 and os.clock() - p.t < 1.5 then
				p.n -= 1
				return
			end
		end
		-- (a player: no hit marker, no hit sound - only animals and NPCs, 2026-11-29)
		local onPlayer = typeof(model) == "Instance" and Players:GetPlayerFromCharacter(model) ~= nil
		if id == player.UserId and not onPlayer then
			markHit(typeof(boneName) == "string" and isHeadBone(boneName), true, typeof(model) == "Instance" and model or nil, dead == true)
		end
		if typeof(part) ~= "Instance" or not part:IsA("BasePart") or typeof(rel) ~= "CFrame" or not part:IsDescendantOf(workspace) then
			return
		end
		local animal = typeof(model) == "Instance" and model or part:FindFirstAncestorOfClass("Model")
		local bone = not npc and typeof(boneName) == "string" and part:FindFirstChild(boneName, true)
		if bone and not bone:IsA("Bone") then
			bone = nil
		end
		local function where()
			return bone and bone.TransformedWorldCFrame * rel or part.CFrame * rel
		end
		local cf = where()
		-- (the stab's sound, there - heard by everyone near)
		if not onPlayer then
			bowSound((kind == "slash" or kind == "behead") and "slash" or (kind == "chop" or kind == "bash") and kind or kind == "punch" and "bash" or "stab", cf.Position) -- (the sword's own; the axes'; the club's; the fists: the club's thud)
		end
		if kind == "punch" then
			return -- (a punch: no blood, 2026-12-06)
		end
		if not npc and not bleeds(animal) then
			return -- (a crab / roach / octopus: no red blood)
		end
		local size = animal and animal:GetExtentsSize() or Vector3.new(4, 4, 4)
		local scale = math.clamp(math.max(size.X, size.Y, size.Z) / 6, 0.8, 2)
		local water = inWater(cf.Position)
		stabBlood(cf, scale, water, animal)
		-- (a head off: a bigger burst from the neck, and again a moment later)
		if kind == "behead" then
			stabBlood(cf, scale * 1.5, water, animal)
			task.delay(0.12, function()
				if part.Parent then
					stabBlood(where(), scale * 1.2, inWater(cf.Position), animal)
				end
			end)
		end
		if npc or dead then
			return
		end
		-- (the wound bleeds on - like an arrow's, on an invisible carrier moving with that bone; nothing to pick up)
		local s = fxPart(cf)
		s.Name = "StabWound"
		s.Size = Vector3.new(0.1, 0.1, 0.1)
		s.Transparency = 1
		if not bone then
			s.Anchored = false
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = part, s
			weld.Parent = s
		end
		local wound = makeWound(s, CFrame.new(), math.clamp(math.max(size.X, size.Y, size.Z) / 6, 1, CLOUD_SCALE_MAX))
		local bleedAt = os.clock() + 0.4 -- (a stab wound bleeds at once)
		local entry = {
			arrow = s, part = part, bone = bone or nil, rel = bone and rel or nil, boneName = bone and boneName or nil,
			bodyRel = part.CFrame:ToObjectSpace(cf), animalId = animal and animal:GetAttribute("AnimalId"), model = animal,
			wound = wound, bleedAt = bleedAt, bleedUntil = bleedAt + BLEED_TIME, nextDrip = bleedAt, lastDrop = nil,
		}
		table.insert(inAnimals, entry)
		task.delay(60, function()
			if not entry.onCorpse then
				s:Destroy()
			end
		end)
		return
	end
	if action == "drawing" then
		-- (someone else drawing their bow: heard from them)
		local other = Players:GetPlayerByUserId(id)
		local head = other and other ~= player and other.Character and other.Character:FindFirstChild("Head")
		if head then
			hushSound(otherDraws[id])
			otherDraws[id] = bowSound("draw", head)
		end
	elseif action == "fired" then
		local pos, vel, userId, token, charge = a, b, c, d, e
		if g == "spear" and typeof(h) == "string" then
			spearNames[id] = h -- (which spear it is: its mesh in an animal later)
		end
		hushSound(otherDraws[userId])
		otherDraws[userId] = nil
		local key = userId == player.UserId and tokens[token]
		if key and flying[key] then
			flying[key].id = id -- (already flying here: from now on it's that arrow)
			local f = flying[key]
			flying[key] = nil
			flying[id] = f
			if f.pendingAnimal then
				bowEvent:FireServer("animalHit", id, table.unpack(f.pendingAnimal))
			end
		elseif not key then
			startFlight(id, pos, vel, false, id, charge or 0, g, nil, h)
		end
	elseif action == "stuckAnimal" then
		-- (an arrow in an animal: on the bone it went in at - moving with the neck / head / legs on this screen -
		-- or, without one, welded to the body)
		local part, rel, boneName, boneRel = a, b, c, d
		-- (already here - "arrowSync" on a late start can repeat one)
		local have = false
		for _, x in ipairs(inAnimals) do
			if id ~= nil and x.arrowId == id then
				have = true
				break
			end
		end
		if not have and typeof(part) == "Instance" and part:IsA("BasePart") and typeof(rel) == "CFrame" then
			local s = arrowModel:Clone()
			s.Name = "ArrowInAnimal"
			local bone = typeof(boneName) == "string" and typeof(boneRel) == "CFrame" and part:FindFirstChild(boneName, true)
			if bone and bone:IsA("Bone") then
				s.Anchored = true
				s.CFrame = bone.TransformedWorldCFrame * boneRel
			else
				bone = nil
				s.Anchored = false
				s.CFrame = part.CFrame * rel
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1 = part, s
				weld.Parent = s
			end
			s.Parent = fxFolder
			-- (which animal: if it dies, the arrow moves onto its body - same bone, same spot)
			local animal = part:FindFirstAncestorOfClass("Model")
			-- (the wound: where the shaft goes in, TIP - 0.45 studs ahead of the arrow's centre - it bleeds later)
			local wound
			if bleeds(animal) then
				local fwd = (s.CFrame * TIP_TURN:Inverse()).LookVector
				local size = animal:GetExtentsSize()
				local scale = math.clamp(math.max(size.X, size.Y, size.Z) / 6, 1, CLOUD_SCALE_MAX)
				wound = makeWound(s, s.CFrame:ToObjectSpace(CFrame.new(s.Position + fwd * (TIP - 0.45))), scale)
			end
			local bleedAt = os.clock() + BLEED_DELAY[1] + math.random() * (BLEED_DELAY[2] - BLEED_DELAY[1])
			local entry = {
				arrow = s, part = part, bone = bone, rel = boneRel, boneName = boneName, bodyRel = rel,
				animalId = animal and animal:GetAttribute("AnimalId"), model = animal, arrowId = id,
				wound = wound, bleedAt = bleedAt, bleedUntil = wound and bleedAt + BLEED_TIME or 0, nextDrip = bleedAt,
				lastDrop = nil,
			}
			table.insert(inAnimals, entry)
				-- (pick it back out - even while the animal lives: user 2026-11-27)
				if typeof(id) == "number" and animal then
					local prompt = Instance.new("ProximityPrompt")
					prompt.Name = "LivePrompt"
					prompt.ActionText = "Pick up"
					prompt.ObjectText = "Arrow"
					prompt.KeyboardKeyCode = Enum.KeyCode.E
					prompt.HoldDuration = 0
					prompt.MaxActivationDistance = 9
					prompt.RequiresLineOfSight = false
					prompt:SetAttribute("Sub", "+1 Arrow")
					prompt.Parent = s
					prompt.Triggered:Connect(function()
						if not entry.onCorpse then
							bowEvent:FireServer("takeArrowLive", animal, id, s.Position)
						end
					end)
				end
			-- (it stays in until it's picked out or the animal dies - it vanished in mid-air after 60 s, 2026-11-30)
		end
	elseif action == "stuckCorpse" then
		-- (an arrow shot into a dead body: on the bone it went in at, with its E prompt)
		local corpse, part, rel, boneName, boneRel = a, b, c, d, e
		local have = false
		for _, x in ipairs(inAnimals) do
			if id ~= nil and x.arrowId == id then
				have = true
				break
			end
		end
		if not have and typeof(corpse) == "Instance" and typeof(part) == "Instance" and part:IsA("BasePart") and typeof(rel) == "CFrame" then
			local s = arrowModel:Clone()
			s.Name = "ArrowInBody"
			s.Anchored = true
			local bone = typeof(boneName) == "string" and typeof(boneRel) == "CFrame" and part:FindFirstChild(boneName, true)
			if bone and bone:IsA("Bone") then
				s.CFrame = bone.TransformedWorldCFrame * boneRel
			else
				bone = nil
				s.CFrame = part.CFrame * rel
			end
			s.Parent = fxFolder
			table.insert(inAnimals, {
				arrow = s, part = part, bone = bone, rel = boneRel, boneName = boneName, bodyRel = rel, model = corpse,
				arrowId = id, onCorpse = true, corpse = corpse, frozen = true, bleedUntil = 0, seated = true,
			})
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Pick up"
			prompt.ObjectText = "Arrow"
			prompt.KeyboardKeyCode = Enum.KeyCode.E
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 8
			prompt.RequiresLineOfSight = false
			prompt:SetAttribute("Sub", "+1 Arrow")
			prompt.Parent = s
			prompt.Triggered:Connect(function()
				bowEvent:FireServer("takeArrow", corpse, id)
			end)
		end
	elseif action == "spearIn" then
		-- (a thrown spear in an animal: on the bone it went in at, moving with it, until it falls out)
		local part, rel, boneName, boneRel, ownerId = a, b, c, d, e
		if typeof(part) == "Instance" and part:IsA("BasePart") and typeof(rel) == "CFrame" then
			local sp = spearPart(spearNames[id])
			sp.Name = "SpearInAnimal"
			local bone = typeof(boneName) == "string" and typeof(boneRel) == "CFrame" and part:FindFirstChild(boneName, true)
			if not (bone and bone:IsA("Bone")) then
				bone = nil
			end
			sp.CFrame = bone and bone.TransformedWorldCFrame * boneRel or part.CFrame * rel
			sp.Parent = fxFolder
			spearsIn[id] = {
				spear = sp, part = part, bone = bone, boneRel = boneRel, rel = rel, mine = ownerId == player.UserId,
				at = os.clock(), animal = part:FindFirstAncestorOfClass("Model"),
			}
			-- (pick it back out of the animal while it lives - user 2026-11-27)
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Pick up"
			prompt.ObjectText = "Spear"
			prompt.KeyboardKeyCode = Enum.KeyCode.E
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 9
			prompt.RequiresLineOfSight = false
			prompt.Parent = sp
			prompt.Triggered:Connect(function()
				bowEvent:FireServer("spearTake", id, sp.Position)
			end)
		end
	elseif action == "spearOut" then
		local e = spearsIn[id]
		if e then
			e.out = os.clock()
		end
	elseif action == "spearTaken" then
		local e = spearsIn[id]
		if e then
			e.spear:Destroy()
			spearsIn[id] = nil
		end
	elseif action == "arrowTaken" then
		for i = #inAnimals, 1, -1 do
			local e = inAnimals[i]
			if e.arrowId == id and not e.onCorpse then
				e.arrow:Destroy()
				table.remove(inAnimals, i)
			end
		end
	elseif action == "hint" then
		if typeof(id) == "string" then
			showHint(id)
		end
	elseif action == "landed" then
		local cf = a
		local f = flying[id]
		if f and f.hidden then
			f.hidden = false
			f.model.LocalTransparencyModifier = 0
		end
		if f and f.spear and not f.hitAnimal then
			-- (a spear: it stays where it went in until the server's spear is there - watchThrown - so it never blinks out)
			f.stopped = true
			task.delay(1.5, function()
				if flying[id] == f then
					endFlight(id)
				end
			end)
		else
			endFlight(id)
		end
		if cf and (not f or not f.hitAnimal) then
			dustPuff(cf)
		end
	end
end
bowEvent.OnClientEvent:Connect(onBowEvent)
do
	local localHit = ReplicatedStorage:FindFirstChild("MeleeLocalHit")
	if not localHit then
		localHit = Instance.new("BindableEvent")
		localHit.Name = "MeleeLocalHit"
		localHit.Parent = ReplicatedStorage
	end
	localHit.Event:Connect(function(model, part, boneName, rel, dead, npc, kind)
		local p = predicted[model]
		if not p or os.clock() - p.t >= 1.5 then
			p = { n = 0 }
			predicted[model] = p
		end
		p.n += 1
		p.t = os.clock()
		onBowEvent("stabbed", player.UserId, model, part, boneName, rel, dead, npc, kind, true)
	end)
	-- (gone models out of the list)
	task.spawn(function()
		while true do
			task.wait(10)
			for m, p in pairs(predicted) do
				if os.clock() - p.t > 5 then
					predicted[m] = nil
				end
			end
		end
	end)
end

-- ---- arrows on animals' bones: placed where the bone is this frame (after the animal's own update)
-- An arrow that went into a LIVING animal is held on a bone; once it's dead and its body has its death pose, the
-- skin (blended between bones) is somewhere else than that bone carries it - the arrow ended up buried or poking out
-- of the far side. So once the body's death clip is over, each such arrow is re-seated on the body's real surface:
-- along its own line, from behind, to where that line meets the surface (AnimalCorpseMesh), PIERCE_MIN in - eased over
-- SEAT_TIME. (No line through the body - it was hanging beside it - then towards the body's middle.)
local SEAT_TIME = 0.25
local function seatOnBody(e, now)
	local corpse = e.corpse
	if corpse:GetAttribute("HeldPose") then
		e.seated = true -- (frozen as it lay: the live pose, its bones are right)
		return
	end
	local species = corpse:GetAttribute("Species") or ""
	if workspace:GetServerTimeNow() < (corpse:GetAttribute("DiedAt") or 0) + deathClipLength(species) + 0.6 then
		return -- (still falling)
	end
	e.seated = true
	local mesh = corpseMesh(species, scaleOf(corpse, species))
	if not mesh then
		return
	end
	local pivot = corpse:GetPivot()
	local cf = e.bone.TransformedWorldCFrame * e.rel
	local fwd = (cf * TIP_TURN:Inverse()).LookVector
	local tip = cf.Position + fwd * TIP
	-- (the first place its line ENTERS the body, coming from far outside on the shooter's side - where an arrow
	-- flying along that line would have gone in; a start only a little behind the tip could already be inside a big
	-- body and find where the line leaves it)
	local function firstEntry(dir, through)
		local start = (through or tip) - dir * 30
		local t = meshHit(mesh, pivot, start, dir * 40)
		return t and start + dir * t
	end
	local entry = firstEntry(fwd)
	if not entry then
		-- (its line misses the body: re-aimed from where its nock is, keeping about its angle - through the middle of
		-- the nearest patch of the body's surface (a region's centre sits just inside the skin, so the line goes in
		-- instead of grazing it), else the box's middle, else the nearest surface point)
		local tipLocal = pivot:PointToObjectSpace(tip)
		local nock = tip - fwd * (TIP * 2)
		local aims = {}
		local g = mesh.g
		local bestC, bestD = nil, math.huge
		for gi = 1, #g, 6 do
			local c = Vector3.new(g[gi], g[gi + 1], g[gi + 2])
			local d = (c - tipLocal).Magnitude - g[gi + 3]
			if d < bestD then
				bestC, bestD = c, d
			end
		end
		if bestC then
			table.insert(aims, pivot * bestC)
		end
		table.insert(aims, corpse:GetBoundingBox().Position)
		local bestP, bestPD = nil, math.huge
		for _, q in ipairs(mesh.p) do
			local d = (q - tipLocal).Magnitude
			if d < bestPD then
				bestP, bestPD = q, d
			end
		end
		if bestP then
			table.insert(aims, pivot * bestP)
		end
		for _, aim in ipairs(aims) do
			if (aim - nock).Magnitude > 0.01 then
				local dir = (aim - nock).Unit
				local hit = firstEntry(dir, aim)
				if hit then
					fwd, entry = dir, hit
					break
				end
			end
		end
	end
	if entry then
		-- (in PIERCE_MIN - but never more than half the body's thickness there: a thin ear / leg / small animal
		-- would have the tip coming out of the other side)
		local pierce = pierceAt(mesh, pivot, entry, fwd)
		local at = entry + fwd * pierce
		local target = CFrame.lookAt(at - fwd * TIP, at) * TIP_TURN
		e.seatFrom, e.seatTo, e.seatAt = e.rel, e.bone.TransformedWorldCFrame:ToObjectSpace(target), now
	end
end
-- the thrown spears: in animals on their bones (yours: after Spear.IN_BODY s, or when it dies / is gone, this screen
-- tells the server where it fell out); and the spear in the world falling onto the ground / sinking (BowServer's
-- FallFrom / FallTime / FallAt) with a little bounce as it lands
local fallers = {}
local thrownFolder = workspace:WaitForChild("ThrownSpears", 30)
local function watchThrown(model)
	if not model:IsA("Model") then
		return
	end
	local id = model:GetAttribute("SpearId")
	-- (the flying one on this screen that became this one)
	local fl = id and flying[id]
	if fl and fl.spear then
		endFlight(id)
	end
	local inA = id and spearsIn[id]
	if inA then
		inA.spear:Destroy()
		spearsIn[id] = nil
	end
	local from, time, at = model:GetAttribute("FallFrom"), model:GetAttribute("FallTime"), model:GetAttribute("FallAt")
	if typeof(from) ~= "CFrame" or typeof(time) ~= "number" or typeof(at) ~= "number" or time <= 0 then
		return
	end
	if workspace:GetServerTimeNow() >= at + time then
		return
	end
	local rest = model:GetPivot()
	local sp = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	local a = sp and Spear.axis(sp) or Vector3.yAxis
	table.insert(fallers, { model = model, rest = rest, from = from, time = time, at = at, water = model:GetAttribute("FallWater"),
		tilt = Vector3.xAxis:Cross(a).Unit })
	model:PivotTo(from)
end
if thrownFolder then
	for _, m in ipairs(thrownFolder:GetChildren()) do
		watchThrown(m)
	end
	thrownFolder.ChildAdded:Connect(watchThrown)
end
RunService:BindToRenderStep("ThrownSpears", Enum.RenderPriority.Last.Value, function()
	local now = os.clock()
	for id, e in pairs(spearsIn) do
		if not e.spear.Parent then
			spearsIn[id] = nil
		elseif not e.out then
			if e.bone and e.bone.Parent then
				e.spear.CFrame = e.bone.TransformedWorldCFrame * e.boneRel
			elseif e.part.Parent then
				e.spear.CFrame = e.part.CFrame * e.rel
			end
			if e.mine and not e.sent then
				local gone = not e.part:IsDescendantOf(workspace) or (e.animal and e.animal:GetAttribute("Dying"))
				if gone or now - e.at >= Spear.IN_BODY then
					e.sent = true
					bowEvent:FireServer("spearOut", id, e.spear.CFrame)
				end
			end
		elseif now - e.out > 1.5 then
			e.spear:Destroy()
			spearsIn[id] = nil
		end
	end
	local t = workspace:GetServerTimeNow()
	for i = #fallers, 1, -1 do
		local fl = fallers[i]
		if not fl.model.Parent then
			table.remove(fallers, i)
		else
			local u = (t - fl.at) / fl.time
			if u >= 1 then
				-- (down: a little bounce of one end, settling)
				local k = (t - fl.at - fl.time) / 0.3
				if not fl.landed then
					fl.landed = true
					dustPuff(fl.rest)
				end
				if k >= 1 then
					fl.model:PivotTo(fl.rest)
					table.remove(fallers, i)
				else
					fl.model:PivotTo(fl.rest * CFrame.fromAxisAngle(fl.tilt, math.sin(k * math.pi) * (1 - k) * 0.12))
				end
			else
				u = math.max(u, 0)
				-- (air: falling faster and faster, tipping over to lie flat early; water: a slow, even sink)
				local p = fl.water and u * u * (3 - 2 * u) or u * u
				local r = fl.water and u * u * (3 - 2 * u) or u * (2 - u)
				fl.model:PivotTo(fl.from.Rotation:Lerp(fl.rest.Rotation, r) + fl.from.Position:Lerp(fl.rest.Position, p))
			end
		end
	end
end)

RunService:BindToRenderStep("ArrowsOnBones", Enum.RenderPriority.Last.Value, function()
	local now = os.clock()
	for _, e in ipairs(inAnimals) do
		if e.bone and e.arrow.Parent and e.bone.Parent then
			if e.onCorpse and e.corpse and not e.seated then
				seatOnBody(e, now)
			end
			if e.seatTo then
				local k = math.clamp((now - e.seatAt) / SEAT_TIME, 0, 1)
				e.rel = e.seatFrom:Lerp(e.seatTo, k * k * (3 - 2 * k))
				if k >= 1 then
					e.rel, e.seatTo = e.seatTo, nil
				end
			end
			e.arrow.CFrame = e.bone.TransformedWorldCFrame * e.rel
		end
	end
end)

-- ---- bleeding wounds: slow drips from each wound once it has started; a wounded animal that moves also leaves
-- drops behind it (one trail per animal)
local nextTrail = 0
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	if now < nextTrail then
		return
	end
	nextTrail = now + 0.1
	local done = {}
	for _, e in ipairs(inAnimals) do
		local bleeding = e.wound and now >= e.bleedAt and now < e.bleedUntil and e.arrow.Parent ~= nil
		if bleeding and now >= e.nextDrip then
			local age = (now - e.bleedAt) / BLEED_TIME
			e.nextDrip = now + (DRIP_EVERY[1] + (DRIP_EVERY[2] - DRIP_EVERY[1]) * age) * (0.75 + math.random() * 0.5)
			dripOnce(e)
		end
		if bleeding and not e.onCorpse and e.model and not done[e.model] then
			done[e.model] = true
			local pos = e.wound.at.WorldPosition
			e.lastDrop = e.lastDrop or pos
			local moved = Vector3.new(pos.X - e.lastDrop.X, 0, pos.Z - e.lastDrop.Z).Magnitude
			-- (fresher wounds bleed more: drops closer together)
			local step = TRAIL_STEP * (1 + (1 - (e.bleedUntil - now) / BLEED_TIME) * 1.5)
			if moved >= step and inWater(pos) then
				e.lastDrop = pos
				e.wound.cloud:Emit(1) -- (swimming off: a trail of red in the water)
			elseif moved >= step then
				e.lastDrop = pos
				local hit = groundBelow(pos, e.model)
				if hit then
					splat(hit.Position, hit.Normal, 0.4 + math.random() * 0.35)
					if math.random() < 0.35 then
						local o = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 1.2
						splat(hit.Position + o, hit.Normal, 0.3 + math.random() * 0.3)
					end
				end
			end
		end
	end
end)

-- ---- hitting animals where they really are: their bones move (a grazing goat's head goes down out of its body's
-- collision box), so each step also checks the bones of the animals near it (radius from the animal's size)
local animalCache, animalCacheAt = {}, -10
local animalByModel = {}
local capsCache = setmetatable({}, { __mode = "k" }) -- [model] = its tubes (built once, not every refresh)
local capModels = {} -- animals with mesh hitboxes (left out of the plain ray: their capsules decide)
local function animalsNow()
	if os.clock() - animalCacheAt > 2 then
		animalCacheAt = os.clock()
		table.clear(animalCache)
		table.clear(animalByModel)
		table.clear(capModels)
		for _, m in ipairs(workspace:GetChildren()) do
			if m:IsA("Model") and m.Name:sub(1, 4) == "SKM_" then
				local holder
				for _, p in ipairs(m:GetChildren()) do
					if p:IsA("BasePart") and p:FindFirstChildWhichIsA("Bone", true) then
						holder = p
						break
					end
				end
				if holder then
					local bones = {}
					for _, b in ipairs(holder:GetDescendants()) do
						if b:IsA("Bone") then
							table.insert(bones, b)
						end
					end
					local size = m:GetExtentsSize()
					local entry = {
						model = m, part = holder, bones = bones,
						-- (tight: about the thickness of a goat's neck - near the head in the air doesn't count)
						radius = math.clamp(math.min(size.X, size.Z) * 0.13, 0.12, 0.9),
						-- (how far from its bones its body's surface can be: a hit on its collision box further than
						-- this from every bone is somewhere it isn't any more)
						flesh = math.min(size.X, size.Z) * 0.55,
						reach = size.Magnitude,
						species = m.Name,
						scale = scaleOf(m, m.Name),
					}
					-- (its hitboxes: the capsules from its mesh, on its bones)
					local data = hitboxData[m.Name]
					local cached = capsCache[m]
					if cached and cached[1] and cached[1].bone:IsDescendantOf(m) then
						entry.caps = cached
						table.insert(capModels, m)
					elseif data then
						local byName = {}
						for _, b in ipairs(m:GetDescendants()) do
							if b:IsA("Bone") then
								byName[b.Name] = b
							end
						end
						local caps = {}
						local sc = scaleOf(m, m.Name)
						for _, c in ipairs(data) do
							local b = byName[c[1]]
							if b then
								table.insert(caps, { bone = b, a = Vector3.new(c[2], c[3], c[4]) * sc, b = Vector3.new(c[5], c[6], c[7]) * sc, r = c[8] * sc })
							end
						end
						if #caps > 0 then
							entry.caps = caps
							capsCache[m] = caps
							table.insert(capModels, m)
						end
					end
					table.insert(animalCache, entry)
					animalByModel[m] = entry
				end
			end
		end
		-- (dead bodies too: their collision stays in the standing pose, so arrows meet their mesh hitboxes - on the
		-- bones as the body lies - instead)
		local corpses = workspace:FindFirstChild("AnimalCorpses")
		for _, c in ipairs(corpses and corpses:GetChildren() or {}) do
			local data = c:IsA("Model") and hitboxData[c:GetAttribute("Species") or ""]
			local holder
			for _, p in ipairs(data and c:GetChildren() or {}) do
				if p:IsA("BasePart") and p:FindFirstChildWhichIsA("Bone", true) then
					holder = p
					break
				end
			end
			if holder then
				local byName = {}
				for _, b in ipairs(c:GetDescendants()) do
					if b:IsA("Bone") then
						byName[b.Name] = b
					end
				end
				local caps = {}
				local sc = scaleOf(c, c:GetAttribute("Species"))
				for _, d in ipairs(data) do
					if byName[d[1]] then
						table.insert(caps, { bone = byName[d[1]], a = Vector3.new(d[2], d[3], d[4]) * sc, b = Vector3.new(d[5], d[6], d[7]) * sc, r = d[8] * sc })
					end
				end
				if #caps > 0 then
					local entry = { model = c, part = holder, bones = {}, caps = caps, corpse = true, reach = c:GetExtentsSize().Magnitude }
					-- (its real surface / fixed tubes, for once its death clip is over)
					local species = c:GetAttribute("Species") or ""
					entry.species = species
					entry.scale = sc
					entry.staticFrom = (c:GetAttribute("DiedAt") or 0) + deathClipLength(species) + 0.6
					local fixed = corpseHitboxData[species]
					if fixed then
						entry.static = {}
						for _, d in ipairs(fixed) do
							table.insert(entry.static, { a = Vector3.new(d[1], d[2], d[3]) * sc, b = Vector3.new(d[4], d[5], d[6]) * sc, r = d[7] * sc })
						end
						entry.staticFrom = (c:GetAttribute("DiedAt") or 0) + deathClipLength(species) + 0.6
					end
					table.insert(animalCache, entry)
					animalByModel[c] = entry
					table.insert(capModels, c)
				end
			end
		end
	end
	return animalCache
end
-- (a new body: seen at once, not up to 2 s later)
task.spawn(function()
	local corpses = workspace:WaitForChild("AnimalCorpses", 60)
	if corpses then
		corpses.ChildAdded:Connect(function()
			task.defer(function()
				animalCacheAt = -10
			end)
		end)
	end
end)
local function boneSweep(from, step)
	local len = step.Magnitude
	if len < 1e-4 then
		return nil
	end
	local dir = step / len
	local best, bestT
	for _, a in ipairs(animalsNow()) do
		if not a.caps and a.model.Parent == workspace and a.part.Parent and not a.model:GetAttribute("Dying") then
			local c = a.part.Position
			local tc = math.clamp((c - from):Dot(dir), 0, len)
			if (from + dir * tc - c).Magnitude < a.reach + 2 then
				for _, b in ipairs(a.bones) do
					local p = b.TransformedWorldCFrame.Position
					local t = math.clamp((p - from):Dot(dir), 0, len)
					if (from + dir * t - p).Magnitude <= a.radius and (not bestT or t < bestT) then
						bestT, best = t, { Position = from + dir * t, Instance = a.part }
					end
				end
			end
		end
	end
	return best, bestT
end

-- the closest points of two segments (p1 + d1 * s, p2 + d2 * t; s, t in 0..1)
local function closestOnSegments(p1, d1, p2, d2)
	local r = p1 - p2
	local a, e, f = d1:Dot(d1), d2:Dot(d2), d2:Dot(r)
	if a <= 1e-9 and e <= 1e-9 then
		return 0, 0
	end
	if a <= 1e-9 then
		return 0, math.clamp(f / e, 0, 1)
	end
	local c = d1:Dot(r)
	if e <= 1e-9 then
		return math.clamp(-c / a, 0, 1), 0
	end
	local b = d1:Dot(d2)
	local denom = a * e - b * b
	local s = denom > 1e-9 and math.clamp((b * f - c * e) / denom, 0, 1) or 0
	local t = (b * s + f) / e
	if t < 0 then
		return math.clamp(-c / a, 0, 1), 0
	elseif t > 1 then
		return math.clamp((b - c) / a, 0, 1), 1
	end
	return s, t
end
-- an arrow step against the animals' mesh hitboxes, where they are this frame: the first capsule it enters
local function capsuleSweep(from, step)
	local len = step.Magnitude
	if len < 1e-4 then
		return nil
	end
	local dir = step / len
	local best, bestT
	for _, a in ipairs(animalsNow()) do
		if a.caps and a.model.Parent and a.part.Parent and not a.model:GetAttribute("Dying") then
			local c = a.part.Position
			local tc = math.clamp((c - from):Dot(dir), 0, len)
			if (from + dir * tc - c).Magnitude < a.reach + 2 then
				-- (a dead body whose clip is over: its fixed tubes; while it falls, or frozen as it lay: the bone tubes)
				local list, pivot = a.caps, nil
				if a.corpse and not a.model:GetAttribute("HeldPose") and workspace:GetServerTimeNow() >= a.staticFrom then
					local mesh = corpseMesh(a.species, a.scale)
					if mesh then
						-- (its real surface: exact - no tube)
						list = {}
						local pv = a.model:GetPivot()
						local tt = meshHit(mesh, pv, from, step)
						if tt and (not bestT or tt < bestT) then
							-- (how deep: PIERCE_MIN, at most half the body's thickness there - a thin ear / leg)
							local at = from + dir * tt
							local pierce = pierceAt(mesh, pv, at, dir)
							bestT, best = tt, { Position = at, Instance = a.part, Model = a.model, Depth = 0, Pierce = pierce }
						end
					elseif a.static then
						list, pivot = a.static, a.model:GetPivot()
					end
				end
				if list == a.caps and a.species then
					-- (alive, or a body still falling: its real skin as drawn right now - exact, no tube)
					local mesh, posed = skinnedMesh(a.model, a.species, a.scale)
					if mesh then
						list = {}
						local tt, _, tri = meshHit(mesh, CFrame.identity, from, step)
						if tt and (not bestT or tt < bestT) then
							local at = from + dir * tt
							-- (it's held on the bone that moves that spot most)
							local v = posed.sd.verts[mesh.t[(tri - 1) * 3 + 1]]
							local bone = posed.byIndex[v[1][1]]
							if bone then
								local pierce = pierceAt(mesh, CFrame.identity, at, dir)
								bestT, best = tt, { Position = at, Instance = a.part, Bone = bone, Model = a.model, Depth = 0, Pierce = pierce }
							end
						end
					end
				end
				for _, cap in ipairs(list) do
					local p, q
					if pivot then
						p, q = pivot * cap.a, pivot * cap.b
					else
						local cf = cap.bone.TransformedWorldCFrame
						p, q = cf * cap.a, cf * cap.b
					end
					local s, t = closestOnSegments(from, step, p, q - p)
					local d = (from + step * s - (p + (q - p) * t)).Magnitude
					local rr = cap.r + ARROW_RADIUS
					if d <= rr then
						-- (where it meets the surface: back along the shot from the closest point; Depth = how far on
						-- to the middle of that body part)
						local inTo = math.sqrt(rr * rr - d * d)
						local tt = math.max(0, s * len - inTo)
						if not bestT or tt < bestT then
							bestT, best = tt, { Position = from + dir * tt, Instance = a.part, Bone = cap.bone, Model = a.model, Depth = inTo }
						end
					end
				end
			end
		end
	end
	return best, bestT
end

-- ---- every frame: the equipped bow, and the flying arrows
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.IgnoreWater = true
RunService.Heartbeat:Connect(function(dt)
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if not (tool and tool:GetAttribute("ViewModel") == "BowShotAnim2") then
		tool = nil
	end
	if tool ~= bowTool then
		watchTool(tool)
	end
	-- (pressed while the bow was cooling down and still held: the draw starts the moment it can)
	if wantDraw and os.clock() - lastShotAt >= BOW_COOLDOWN then
		onActivated()
	end
	for i = #inAnimals, 1, -1 do
		local e = inAnimals[i]
		if not e.arrow.Parent then
			table.remove(inAnimals, i)
		elseif e.corpse and not arrowStillIn(e.corpse, e.arrowId) then
			-- (someone picked this arrow up off the body - BowServer)
			e.arrow:Destroy()
			table.remove(inAnimals, i)
		elseif not e.onCorpse and (not e.part:IsDescendantOf(workspace) or (e.model and e.model:GetAttribute("Dying"))) then
			-- (its animal is dying: the arrow stays right where it is - the stand-in holds that same pose - and goes onto
			-- its body, same bone and spot, as soon as the body is there; gone with the body)
			if not e.frozen then
				e.frozen, e.bone = true, nil
				for _, w in ipairs(e.arrow:GetChildren()) do
					if w:IsA("WeldConstraint") then
						w:Destroy()
					end
				end
				e.arrow.Anchored = true
			end
			local moved = false
			local corpses = not e.onCorpse and e.animalId and workspace:FindFirstChild("AnimalCorpses")
			if corpses then
				for _, c in ipairs(corpses:GetChildren()) do
					if c:GetAttribute("AnimalId") == e.animalId then
						local bone = e.boneName and c:FindFirstChild(e.boneName, true)
						local holder
						for _, p in ipairs(c:GetChildren()) do
							if p:IsA("BasePart") and p:FindFirstChildWhichIsA("Bone", true) then
								holder = p
								break
							end
						end
						holder = holder or c:FindFirstChildWhichIsA("BasePart")
						if holder then
							e.onCorpse, e.part, e.corpse, moved = true, holder, c, true
							if bone and bone:IsA("Bone") and e.rel then
								e.bone = bone
								e.arrow.Anchored = true
							else
								e.bone = nil
								for _, w in ipairs(e.arrow:GetChildren()) do
									if w:IsA("WeldConstraint") then
										w:Destroy()
									end
								end
								e.arrow.Anchored = true
								e.arrow.CFrame = holder.CFrame * e.bodyRel
							end
						end
						break
					end
				end
			end
			if moved then
				local live = e.arrow:FindFirstChild("LivePrompt")
				if live then
					live:Destroy()
				end
				-- (on the body: an E prompt on the arrow itself, if it can still be picked up)
				if e.arrowId and arrowStillIn(e.corpse, e.arrowId) then
					local prompt = Instance.new("ProximityPrompt")
					prompt.ActionText = "Pick up"
					prompt.ObjectText = "Arrow"
					prompt.KeyboardKeyCode = Enum.KeyCode.E
					prompt.HoldDuration = 0
					prompt.MaxActivationDistance = 8
					prompt.RequiresLineOfSight = false
					prompt:SetAttribute("Sub", "+1 Arrow")
					prompt.Parent = e.arrow
					local corpse, arrowId = e.corpse, e.arrowId
					prompt.Triggered:Connect(function()
						bowEvent:FireServer("takeArrow", corpse, arrowId)
					end)
				end
			elseif not e.part:IsDescendantOf(workspace) then
				e.lostAt = e.lostAt or os.clock()
				if os.clock() - e.lostAt > 1.5 then
					e.arrow:Destroy()
					table.remove(inAnimals, i)
				end
			end
		elseif e.onCorpse and not e.part:IsDescendantOf(workspace) then
			-- (the body is gone)
			e.arrow:Destroy()
			table.remove(inAnimals, i)
		end
	end
	for key, f in pairs(flying) do
		if not f.stopped then
			animalsNow()
			local ignore = { fxFolder, workspace:FindFirstChild("StuckArrows"), character }
			for _, m in ipairs(capModels) do
				table.insert(ignore, m)
			end
			params.FilterDescendantsInstances = ignore
			local vel, wet
			if f.spear then
				vel, wet = Spear.step(f.pos, f.vel, dt) -- (the spear: plain gravity; water drags it to a stop)
				if wet and not f.wet then
					spearSplash(f)
				end
				f.wet = wet
				-- (your own: shown once its butt is 1.5 studs in front of your eye)
				if f.hidden then
					local cam = workspace.CurrentCamera
					local camCF = cam and cam.CFrame
					local butt = f.pos - f.vel.Unit * f.tip
					if not camCF or camCF:PointToObjectSpace(butt).Z < -1.5 or f.age > 0.4 then
						f.hidden = false
						f.model.LocalTransparencyModifier = 0
					end
				end
				-- (its air trail: on once it is a few studs from the camera and off its first glide - never a smear on the view)
				if f.trail and not f.trailOn and not wet and f.age > 0.08 then
					local cam = workspace.CurrentCamera
					if not cam or (f.pos - cam.CFrame.Position).Magnitude > 7 then
						f.trailOn = true
						f.trail.Enabled = true
					end
				end
				if f.streak and f.age > 0.3 then
					f.streak.Enabled = false
				end
			else
				vel = f.vel - Vector3.yAxis * gravityAt(f.age, f.charge) * dt
			end
			local step = (f.vel + vel) * 0.5 * dt
			-- (an arrow about to pass close by your head: you hear it whoosh past)
			-- (your own too, coming back down near you - not while it is just leaving the bow)
			if not f.whooshed and f.model and (not f.own or f.age > 0.4) then
				local head = character and character:FindFirstChild("Head")
				if head then
					f.whooshTake = f.whooshTake or WHOOSH[math.random(#WHOOSH)]
					-- (where it will be over the next moments - its real curve, falling - and how near your head it comes;
					-- started when it is as far off as the whoosh takes to its loudest moment)
					local g = f.spear and Spear.GRAVITY or gravityAt(f.age, f.charge)
					local hp = head.Position
					local bestD, bestT = (f.pos - hp).Magnitude, 0
					for k = 1, 12 do
						local t = k * 0.05
						local p = f.pos + f.vel * t - Vector3.yAxis * (0.5 * g * t * t)
						local d = (p - hp).Magnitude
						if d < bestD then
							bestD, bestT = d, t
						end
					end
					if bestT > 0 and bestT <= f.whooshTake[2] and bestD < WHOOSH_NEAR then
						f.whooshed = true
						whooshPast(f.model, bestT, f.whooshTake)
					end
				end
			end
			-- (an arrow whooshing past an animal: it is scared - it and its group run off, like a miss landing near it;
			-- only once the arrow has gone by and is getting further away, so an arrow on its way INTO it is a hit, not this)
			do
				local seg = step
				local segLen2 = seg:Dot(seg)
				f.near = f.near or {}
				for _, a in ipairs(animalsNow()) do
					if not a.corpse and a.model.Parent == workspace and not a.model:GetAttribute("Dying") then
						local p = a.part.Position
						local t = segLen2 > 0 and math.clamp((p - f.pos):Dot(seg) / segLen2, 0, 1) or 0
						local d = (f.pos + seg * t - p).Magnitude
						local c = f.near[a.model]
						if not c and d < FLYBY_RANGE + a.reach * SPOOK_SIZE then
							c = { d = d }
							f.near[a.model] = c
						end
						if c and not c.done then
							c.d = math.min(c.d, d)
							if d > c.d + 3 then
								c.done = true
								Relocate.spook(a.model, p, f.from or f.pos, f.age + (f.charge or 0))
							end
						end
					end
				end
			end
			-- (from where last frame's ray ended to where the tip is now: no gap as it noses over - BowServer the same)
			local tipLen = f.tip or TIP
			local from = f.tipAt or f.pos + f.vel.Unit * tipLen
			local seg = f.pos + step + vel.Unit * tipLen - from
			animalsNow()
			local result = workspace:Raycast(from, seg, params)
			local deployables = workspace:FindFirstChild("Deployables")
			while result and deployables and result.Instance.Transparency >= 0.95 and not result.Instance.CanCollide and result.Instance:IsDescendantOf(deployables) do
				local list = table.clone(params.FilterDescendantsInstances)
				table.insert(list, result.Instance)
				params.FilterDescendantsInstances = list
				result = workspace:Raycast(from, seg, params)
			end
			-- (an animal's collision box stays in its standing pose - where a grazing goat's head used to be is
			-- empty air now: a hit there only counts near one of its bones, otherwise the ray goes on past it)
			-- (a dead body: its physics hull is its STANDING shape, not how it lies - never a hit; capsuleSweep below tests
			-- its real skin. It has no bones in the list, so it is always skipped here.)
			local corpseFolderNow = workspace:FindFirstChild("AnimalCorpses")
			for _ = 1, 3 do
				local top = result and result.Instance
				while top and top.Parent ~= workspace and top.Parent ~= corpseFolderNow do
					top = top.Parent
				end
				local a = top and animalByModel[top]
				if not a then
					break
				end
				-- (the trunk is thick - root / spine / chest / pelvis / hips; neck, head, ears, legs, tail are thin)
				local near = false
				for _, b in ipairs(a.bones) do
					local n = b.Name:lower()
					local trunk = n:find("root") or n:find("spine") or n:find("chest") or n:find("pelvis") or n:find("hip")
					local allowed = trunk and a.flesh or a.radius * 1.6
					if (b.TransformedWorldCFrame.Position - result.Position).Magnitude <= allowed then
						near = true
						break
					end
				end
				if near then
					break
				end
				local list = table.clone(params.FilterDescendantsInstances)
				table.insert(list, top)
				params.FilterDescendantsInstances = list
				result = workspace:Raycast(from, seg, params)
			end
			-- (an animal's bone first along the way counts as hitting that animal)
			local boneHit, boneT = boneSweep(from, seg)
			if boneHit and (not result or boneT < (result.Position - from).Magnitude) then
				result = boneHit
			end
			-- (the mesh hitboxes: the real body, moving with its animation)
			local capHit, capT = capsuleSweep(from, seg)
			if capHit and (not result or capT < (result.Position - from).Magnitude) then
				result = capHit
			end
			f.age += dt
			if result then
				-- (stops here; the server's stuck arrow replaces it - or it's gone if the server never says)
				f.stopped = true
				local dir = f.vel.Unit
				-- (a hitbox hit is a table with Depth / Model / Bone; a Roblox RaycastResult errors on fields it hasn't got)
				local hx = typeof(result) == "table" and result or {}
				-- (into an animal / a body: past the skin, a little more on a thick part)
				-- (a thin part - an ear, a leg: never deeper than 1.5 x its depth to the middle, or it comes out the far side)
				local pierce = hx.Pierce
					or hx.Depth and math.clamp(PIERCE_MIN + hx.Depth * PIERCE_EXTRA, 0.08, math.min(PIERCE_MAX, math.max(hx.Depth * 1.5, 0.08)))
					or 0.45
				if f.spear then
					f.model.CFrame = Spear.cf(f.model, result.Position + dir * Spear.SINK - dir * f.tip, dir)
					for _, fx in ipairs({ f.trail, f.streak, f.bubbles }) do
						fx.Enabled = false
					end
				else
					f.model.CFrame = CFrame.lookAt(result.Position + dir * pierce - dir * TIP, result.Position + dir * pierce) * TIP_TURN
				end
				local stuckPart = result.Instance
				if not hx.Model and typeof(stuckPart) == "Instance" and stuckPart:IsA("BasePart") and not stuckPart:IsA("Terrain") then
					f.stuckTo, f.stuckOff = stuckPart, stuckPart.CFrame:ToObjectSpace(f.model.CFrame)
				end
				local top = result.Instance
				while top and top.Parent ~= workspace do
					top = top.Parent
				end
				local animal = hx.Model or (top and top:IsA("Model") and (top.Name:sub(1, 4) == "SKM_" or top:FindFirstChild("Hit")) and top)
				-- (heard ONLY when it goes into an animal or an NPC (a zombie...) - alive or dead: ground, trees, rocks and
				-- players make no sound and no hit marker - user 2026-11-26)
				local corpseFolder = workspace:FindFirstChild("AnimalCorpses")
				local isAnimal = animal ~= nil and animal ~= false
				local hitNpc = result.Instance and result.Instance:FindFirstAncestorWhichIsA("Model")
				if hitNpc == workspace then
					hitNpc = nil -- (Workspace is a Model too - and this place has a loose Humanoid right in it: ground hits counted as an NPC)
				end
				local npcHum = not animal and hitNpc and hitNpc:FindFirstChildOfClass("Humanoid")
				local isNpc = npcHum and hitNpc ~= character and not Players:GetPlayerFromCharacter(hitNpc)
				if (isAnimal or isNpc) and not f.spear then -- (a spear: the server's "stabbed" - its stab sound, the blood)
					bowSound("flesh", result.Position)
				elseif isAnimal or isNpc then
					-- (nothing here: BowServer's "stabbed")
				else
					-- (a miss: animals within SPOOK_RANGE of where it landed are spooked - they and their group run off,
					-- away from where the shot came from, before a second shot; on every screen, with its own animals)
					for _, a in ipairs(animalsNow()) do
						if not a.corpse and a.model.Parent == workspace and not a.model:GetAttribute("Dying") then
							local d = a.part.Position - result.Position
							if Vector3.new(d.X, 0, d.Z).Magnitude <= SPOOK_RANGE + a.reach * SPOOK_SIZE and math.abs(d.Y) < 15 then
								Relocate.spook(a.model, a.part.Position, f.from or result.Position, f.age + (f.charge or 0))
							end
						end
					end
				end
				if animal then
					f.hitAnimal = true
					f.model.Transparency = 1
					if f.own then
						-- (where it went in, on the part that was hit - the server sends it to every screen)
						-- (relative to the animal's body mesh: the part the server knows - some animals hit through
						-- collision boxes that only exist on screens)
						local body
						for _, p in ipairs(animal:GetChildren()) do
							if p:IsA("BasePart") and p:FindFirstChildWhichIsA("Bone", true) then
								body = p -- (the part its bones are in: the body mesh, or a RootPart for bear / cow / giraffe)
								break
							end
						end
						body = body or animal:FindFirstChildWhichIsA("MeshPart") or result.Instance
						-- (and the bone nearest the tip: the arrow moves with it - neck, head, legs - not just the body)
						local tip = f.model.CFrame.Position + f.vel.Unit * TIP
						local boneName, boneRel, best = nil, nil, math.huge
						-- (in the head: a head-part bone - head, jaw, eye, ear, horn, nose... - close to the tip wins even
						-- if another bone is a little nearer, so a shot in the head counts as one)
						local size = animal:GetExtentsSize()
						local headReach = math.min(size.X, size.Z) * 0.35
						local headName, headRel, headBest = nil, nil, math.huge
						for _, bone in ipairs(body:GetDescendants()) do
							if bone:IsA("Bone") then
								local d = (bone.TransformedWorldCFrame.Position - tip).Magnitude
								if d < best then
									best, boneName = d, bone.Name
									boneRel = bone.TransformedWorldCFrame:ToObjectSpace(f.model.CFrame)
								end
								if d < headBest and d <= headReach and isHeadBone(bone.Name) then
									headBest, headName = d, bone.Name
									headRel = bone.TransformedWorldCFrame:ToObjectSpace(f.model.CFrame)
								end
							end
						end
						if headName then
							boneName, boneRel = headName, headRel
						end
						-- (a mesh hitbox says exactly which bone's flesh it went into)
						if hx.Bone and hx.Bone.Parent then
							boneName = hx.Bone.Name
							boneRel = hx.Bone.TransformedWorldCFrame:ToObjectSpace(f.model.CFrame)
						end
						markHit(isHeadBone(boneName or ""), f.spear, animal)
						-- (would this arrow kill it? then it dies here now - frozen in this pose, out of the fight - and the
						-- server's kill follows; if it didn't come, it's undone)
						local live = animalByModel[animal]
						if live and not live.corpse and not animal:GetAttribute("Dying") then
							local health = animal:GetAttribute("Health") or math.huge
							local dmg = f.spear and Spear.DAMAGE * Spear.damageFactor(f.vel.Magnitude)
								or DAMAGE_MIN + (DAMAGE_MAX - DAMAGE_MIN) * (f.charge or 0)
							local zone = zoneOf(boneName or "")
							dmg *= zone == "vital" and VITAL_MULT or zone == "leg" and LEG_MULT or 1
							if isHeadBone(boneName or "") then
								dmg = (animal:GetAttribute("MaxHealth") or math.huge) <= HEADSHOT_KILL_MAX and math.huge or dmg * HEAD_MULT
							end
							if dmg >= health then
								animal:SetAttribute("Health", 0) -- (here only: AnimalDeathClient takes its pose at 0 health + Dying)
								animal:SetAttribute("Dying", true)
								local id = animal:GetAttribute("AnimalId")
								task.delay(PREDICT_UNDO, function()
									if animal.Parent == workspace then -- (a real kill takes it out of the world after 1 s)
										animal:SetAttribute("Dying", nil)
										animal:SetAttribute("Health", health)
										for _, p in ipairs(animal:GetDescendants()) do
											if p:IsA("BasePart") then
												p.LocalTransparencyModifier = 0
											end
										end
										for _, g in ipairs(workspace:GetChildren()) do
											if g.Name == "AnimalGhost" and g:GetAttribute("AnimalId") == id then
												g:Destroy()
											end
										end
									end
								end)
							end
						end
						local report = { animal, body, body.CFrame:ToObjectSpace(f.model.CFrame), body.CFrame, boneName, boneRel }
						if f.id then
							bowEvent:FireServer("animalHit", f.id, table.unpack(report))
						else
							f.pendingAnimal = report
						end
					end
				elseif f.own then
					-- (a zombie / NPC: the server does the damage - here the marker, and red on the head; never for a player)
					local hitModel = hitNpc
					local hum = hitModel and hitModel:FindFirstChildOfClass("Humanoid")
					if hum and hitModel ~= character and not Players:GetPlayerFromCharacter(hitModel) then
						local inst = result.Instance
						markHit(inst.Name == "Head" or (inst.Parent and inst.Parent:IsA("Accessory")) or false, f.spear, hitModel)
					end
				end
				task.delay(1.5, function()
					if flying[key] == f then
						endFlight(key)
					end
				end)
			else
				f.vel = vel
				f.pos += step
				f.tipAt = from + seg
				if f.spear then
					-- (its point along the flight with its shiver; your own glides from your hand onto its line)
					local off = f.vis and f.vis * math.exp(-f.age / 0.09) or Vector3.zero
					f.model.CFrame = Spear.cf(f.model, f.pos + off, Spear.wobble(vel.Unit, f.age))
					if wet and vel.Magnitude < Spear.STOP_SPEED then
						f.stopped = true -- (the water has stopped it: BowServer lets it sink - "landed" takes this one away)
					end
				else
					f.model.CFrame = CFrame.lookAt(f.pos, f.pos + vel) * TIP_TURN
				end
				if f.age > 15 or f.pos.Y < -500 then -- (a full-power shot straight up is ~9 s in the air: it came down after it had been dropped at 6 s - no whoosh, gone mid-air)
					endFlight(key)
				end
			end
		elseif f.stuckTo and f.stuckTo.Parent then
			f.model.CFrame = f.stuckTo.CFrame * f.stuckOff
		end
	end
end)

-- ---- zoom: hold Z while drawing (the bow in hand) - the view narrows and the mouse slows a little for long shots;
-- let go, loose the arrow or put the bow away and it eases back to what it was
local zoom = { held = false, k = 0, base = nil, sens = nil }
UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == ZOOM_KEY and not processed then
		zoom.held = true
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == ZOOM_KEY then
		zoom.held = false
	end
end)
RunService.RenderStepped:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local want = (zoom.held and ((bowTool and drawAt) or player:GetAttribute("SpearThrowCharge"))) and 1 or 0
	if want == 1 and not zoom.base then
		zoom.base = camera.FieldOfView
		zoom.sens = UserInputService.MouseDeltaSensitivity
	end
	if not zoom.base then
		return
	end
	zoom.k += (want - zoom.k) * math.min(1, dt * 12)
	local e = zoom.k * zoom.k * (3 - 2 * zoom.k)
	camera.FieldOfView = zoom.base * (1 - (1 - ZOOM_FOV) * e)
	UserInputService.MouseDeltaSensitivity = zoom.sens * (1 - (1 - ZOOM_SENS) * e)
	if want == 0 and zoom.k < 0.01 then
		camera.FieldOfView = zoom.base
		UserInputService.MouseDeltaSensitivity = zoom.sens
		zoom.base, zoom.sens, zoom.k = nil, nil, 0
	end
end)
