-- AnimalDeathClient (LocalScript, StarterPlayerScripts) - 2026-11-25
-- Plays each dead animal's death animation on its body (workspace.AnimalCorpses, made by AnimalHealth) and holds
-- the last frame. The clips are the packs' death KeyframeSequences baked into ReplicatedStorage.AnimalDeathClips
-- (one ModuleScript per species: { length, frames, data = { [bone] = 7 numbers, or 7 per frame } }).
-- Smooth, no cut (2026-11-25): the moment a living animal leaves the world its last pose and place on this screen are
-- kept (by its AnimalId); its body then starts exactly there - the body glides from where the animal was here to
-- where it lies (BLEND_MOVE s) and its bones blend from the last live pose into the death clip (BLEND_POSE s). The
-- clip starts when the body appears on this screen. Bodies already lying there when you come show the last frame.
-- It also cries out as it dies: its own hurt sound (ReplicatedStorage.AnimalHurtSounds), from the body.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
-- (the last step: its DRAWN body onto the ground under it)
local GroundContact = require(ReplicatedStorage:WaitForChild("AnimalGroundContact"))

local BLEND_POSE = 0.3 -- s from the last live pose into the death clip
local BLEND_MOVE = 0.5 -- s for the body to glide from where it was on this screen to where it lies
local FRESH = 2 -- s after it died: newer bodies play the whole thing, older ones just lie there
local HEADSHOT_SPEED, HEADSHOT_BLEND = 1.6, 0.12 -- a clean head shot: the death clip this much faster, a short blend
local KNOCK_DIST, KNOCK_LIFT, KNOCK_TIME = 0.6, 0.12, 0.25 -- killed lying down: the hit's knock (studs, studs, s)
local LIMP_ANGLE, LIMP_FREQ, LIMP_DAMP, LIMP_TIME = math.rad(9), 2.4, 3.2, 1.4 -- the knock: loose legs / head swing
-- killed lying down (sphinx, alert, asleep): it slumps over from that pose into the last pose of its own death clip
-- (on its side) in SLUMP_TIME s - it used to keep the lying pose, so a lion lying head-up died "sitting up"
local SLUMP_TIME = 0.9
-- the body rests ON the ground: the death clips end higher or lower than the feet were (an elephant ~2 studs up, a cow
-- 2 down), so while it dies its lowest points (its mesh hitboxes, ReplicatedStorage.AnimalHitboxes) are kept on the
-- ground under them - eased (SETTLE_RATE per s); a body in water is left as it is
local SETTLE_RATE = 8
local SETTLE_UP_MAX = 0.35 -- x its height (at most SETTLE_UP_CAP studs): the most it is lifted out of the ground - and
-- how far above each low point the ground is looked for (so a roof, a ledge or a wall next to it is never taken for it)
local SETTLE_UP_CAP = 4
local SETTLE_LOOK_MIN = 2 -- studs: lifted / looked for from at least this far (a flat body in the ground still finds it)
-- and never pulled down more than its own height (at least SETTLE_DOWN_MIN studs) - nothing far below is taken for it
local SETTLE_DOWN_MIN = 3
local hitboxModule = ReplicatedStorage:FindFirstChild("AnimalHitboxes")
local hitboxData = hitboxModule and require(hitboxModule) or {}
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
local settleParams = RaycastParams.new()
settleParams.FilterType = Enum.RaycastFilterType.Exclude
settleParams.RespectCanCollide = true
settleParams.IgnoreWater = true

local clipsFolder = ReplicatedStorage:WaitForChild("AnimalDeathClips")
local corpses = workspace:WaitForChild("AnimalCorpses")

local cache = {}
local function getClip(name)
	if cache[name] == nil then
		local module = clipsFolder:FindFirstChild(name)
		local ok, clip = false, nil
		if module then
			ok, clip = pcall(require, module)
		end
		cache[name] = ok and clip or false
	end
	return cache[name] or nil
end

local function boneHolder(model)
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") and p:FindFirstChildWhichIsA("Bone", true) then
			return p
		end
	end
	return model:FindFirstChildWhichIsA("BasePart", true)
end

-- ---- the living animals' last pose and place, kept for a moment when they leave the world
local CollectionService = game:GetService("CollectionService")
local lastSeen = {} -- [AnimalId] = { at = os.clock(), body = CFrame, bones = { [name] = Transform }, ghost }
-- AnimalHealth marks a dying animal "Dying" (Health 0) and only takes it out a second later: right then its pose and
-- place are kept, a stand-in copy holds them on screen and the animal itself is hidden here
local function capture(m)
	local id = m:IsA("Model") and m.Name:sub(1, 4) == "SKM_" and m:GetAttribute("AnimalId")
	if not id or (m:GetAttribute("Health") or 1) > 0 or (lastSeen[id] and os.clock() - lastSeen[id].at < 3) then
		return
	end
	local holder = boneHolder(m)
	if not holder then
		return
	end
	local bones = {}
	for _, b in ipairs(holder:GetDescendants()) do
		if b:IsA("Bone") then
			bones[b.Name] = b.Transform
		end
	end
	-- (asleep / lying down when it died? then it just stays like that - no death animation, no breathing: its own
	-- script says so ("Doing": sleep / lie / rest / roost, not a standing sleep) and its root has really come down)
	local doing = string.lower(tostring(m:GetAttribute("Doing") or ""))
	local lyingWord = (doing:find("sleep") and not doing:find("stand")) or doing:find("lie") or doing:find("lying")
		or doing:find("roost") or doing:find("rest")
	local drop = 0
	local rootBone = holder:FindFirstChildWhichIsA("Bone")
	if rootBone then
		local height = m:GetExtentsSize().Y
		drop = (rootBone.WorldCFrame.Position.Y - rootBone.TransformedWorldCFrame.Position.Y) / math.max(height, 0.1)
	end
	local seen = {
		at = os.clock(), body = holder.CFrame, bones = bones,
		lying = (lyingWord and drop > 0.25) or drop > 0.45,
	}
	lastSeen[id] = seen
	-- (a stand-in shows it, frozen in that pose, until its body arrives - so it never vanishes for a moment)
	local ok, ghost = pcall(function()
		return m:Clone()
	end)
	if ok and ghost then
		for _, d in ipairs(ghost:GetDescendants()) do
			if d:IsA("BaseScript") or d:IsA("Sound") or d:IsA("ProximityPrompt") then
				d:Destroy()
			else
				for _, tag in ipairs(CollectionService:GetTags(d)) do
					CollectionService:RemoveTag(d, tag)
				end
				if d:IsA("BasePart") then
					d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
				elseif d:IsA("Bone") and bones[d.Name] then
					d.Transform = bones[d.Name]
				end
			end
		end
		for _, tag in ipairs(CollectionService:GetTags(ghost)) do
			CollectionService:RemoveTag(ghost, tag)
		end
		ghost.Name = "AnimalGhost"
		ghost.Parent = workspace
		seen.ghost = ghost
		-- (the living one hidden on this screen until it's taken out)
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = 1
			end
		end
	end
	task.delay(4, function()
		if seen.ghost then
			seen.ghost:Destroy()
		end
		if lastSeen[id] == seen then
			lastSeen[id] = nil
		end
	end)
end
local function watch(m)
	if m:IsA("Model") and m.Name:sub(1, 4) == "SKM_" then
		m:GetAttributeChangedSignal("Dying"):Connect(function()
			if m:GetAttribute("Dying") then
				capture(m)
			end
		end)
	end
end
for _, m in ipairs(workspace:GetChildren()) do
	watch(m)
end
workspace.ChildAdded:Connect(watch)
-- (and if it's taken out before that was seen)
workspace.ChildRemoved:Connect(capture)

-- ---- its cry as it dies: the animal's own hurt sound, from its body - only for a fresh death
local hurtSounds = ReplicatedStorage:FindFirstChild("AnimalHurtSounds")
hurtSounds = hurtSounds and require(hurtSounds) or {}
local function cry(corpse)
	local list = hurtSounds[corpse:GetAttribute("Species") or ""]
	local diedAt = corpse:GetAttribute("DiedAt")
	if not list or #list == 0 or typeof(diedAt) ~= "number" or workspace:GetServerTimeNow() - diedAt > 1.5 then
		return
	end
	if corpse:GetAttribute("Headshot") then
		return -- (a clean head shot: silent)
	end
	local at = boneHolder(corpse)
	if not at then
		return
	end
	local e = list[math.random(#list)]
	local s = Instance.new("Sound")
	s.SoundId = e.id
	s.Volume = math.min(10, (e.vol or 1) * 0.5)
	s.RollOffMode = Enum.RollOffMode.LinearSquare
	s.RollOffMinDistance = 15
	s.RollOffMaxDistance = 80
	s.Parent = at
	s.TimePosition = e.start or 0
	s:Play()
	local length = math.max(0.1, (e.stop or 1) - (e.start or 0))
	task.delay(length, function()
		s:Destroy()
	end)
end

-- ---- the bodies
local playing = {} -- [corpse] = { clip, bones = { [bone] = data }, startAt, from, glide, done }

local function frameCF(d, i)
	local k = (i - 1) * 7
	return CFrame.new(d[k + 1], d[k + 2], d[k + 3], d[k + 4], d[k + 5], d[k + 6], d[k + 7])
end
local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- (how loosely each bone swings when a body lying there is knocked: legs, head, ears, tail most; the trunk barely)
local LIMP_WORDS = {
	{ "ear", 1.3 }, { "tail", 1.2 }, { "jaw", 0.9 }, { "head", 0.7 }, { "neck", 0.6 },
	{ "toe", 1 }, { "foot", 1 }, { "ankle", 1 }, { "wrist", 1 }, { "hand", 1 }, { "finger", 1 }, { "knee", 1 },
	{ "elbow", 1 }, { "leg", 1 }, { "arm", 1 }, { "hip", 0.8 }, { "shoulder", 0.8 }, { "scapula", 0.8 },
	{ "spine", 0.12 }, { "chest", 0.12 },
}
local function limpWeight(name)
	local n = name:lower()
	if n:find("root") or n:find("pelvis") then
		return 0
	end
	for _, w in ipairs(LIMP_WORDS) do
		if n:find(w[1]) then
			return w[2]
		end
	end
	return 0.5
end

local function inWater(pos)
	local ok, materials = pcall(function()
		local region = Region3.new(pos - Vector3.new(0.5, 0.5, 0.5), pos + Vector3.new(0.5, 0.5, 0.5)):ExpandToGrid(4)
		return workspace.Terrain:ReadVoxels(region, 4)
	end)
	return ok and materials[1] and materials[1][1] and materials[1][1][1] == Enum.Material.Water
end
local settleListAt = -10 -- (the settle rays' ignore list: rebuilt once a second, not for every body every frame - 2026-11-29)
-- how far the body must move up (+) / down (-) so that its lowest points rest on the ground under them
local function settleError(corpse, entry)
	local pts = {}
	for _, cap in ipairs(entry.caps) do
		if cap.bone.Parent then
			local cf = cap.bone.TransformedWorldCFrame
			local p, q = cf * cap.a, cf * cap.b
			table.insert(pts, Vector3.new(p.X, p.Y - cap.r, p.Z))
			table.insert(pts, Vector3.new(q.X, q.Y - cap.r, q.Z))
		end
	end
	if #pts == 0 then
		return 0
	end
	table.sort(pts, function(a, b)
		return a.Y < b.Y
	end)
	if os.clock() - settleListAt > 1 then
		settleListAt = os.clock()
		local list = { corpses }
		for _, m in ipairs(workspace:GetChildren()) do
			if m.Name:sub(1, 4) == "SKM_" or m.Name == "AnimalGhost" or m.Name == "BowFx" or m.Name == "StuckArrows" or m:FindFirstChildOfClass("Humanoid") then
				table.insert(list, m)
			end
		end
		settleParams.FilterDescendantsInstances = list
	end
	local lift = math.clamp(entry.height * SETTLE_UP_MAX, SETTLE_LOOK_MIN, SETTLE_UP_CAP)
	local look = lift + 0.5
	local down = math.max(entry.height, SETTLE_DOWN_MIN)
	local gap
	for i = 1, math.min(6, #pts) do
		local p = pts[i]
		local hit = workspace:Raycast(p + Vector3.yAxis * look, Vector3.yAxis * -(look + down), settleParams)
		if hit then
			gap = math.min(gap or math.huge, p.Y - hit.Position.Y)
		end
	end
	if not gap then
		return 0
	end
	return math.clamp(-gap, -down, lift)
end

local function start(corpse)
	if playing[corpse] or not corpse:IsA("Model") then
		return
	end
	local name = corpse:GetAttribute("DeathClip")
	local clip = name and getClip(name)
	local diedAt = corpse:GetAttribute("DiedAt")
	local fresh = typeof(diedAt) == "number" and workspace:GetServerTimeNow() - diedAt < FRESH
	local entry = { clip = clip, bones = {}, allBones = {}, startAt = os.clock(), speed = 1, blend = BLEND_POSE }
	-- (Roblox doesn't scale a bone's Transform offset on a scaled copy: the clip's offsets are scaled to this one)
	entry.sc = scaleOf(corpse, corpse:GetAttribute("Species"))
	if corpse:GetAttribute("Headshot") then
		-- (a clean head shot: it drops at once)
		entry.speed, entry.blend = HEADSHOT_SPEED, HEADSHOT_BLEND
	end
	local holder = boneHolder(corpse)
	-- where the animal was on this screen, and the pose it was in
	local seen = fresh and lastSeen[corpse:GetAttribute("AnimalId") or 0]
	if seen and seen.ghost then
		seen.ghost:Destroy() -- (the body takes over from the stand-in, in the same pose and place)
		seen.ghost = nil
	end
	if seen and holder and seen.lying then
		-- (it died lying / asleep: where it lay, from that pose - it slumps over into its death clip's last pose)
		corpse:PivotTo(seen.body * holder.CFrame:ToObjectSpace(corpse:GetPivot()))
		entry.hold = seen.bones
		if clip then
			local targets = {}
			for _, b in ipairs(corpse:GetDescendants()) do
				local d = b:IsA("Bone") and clip.data[b.Name]
				if d then
					local last = frameCF(d, #d <= 7 and 1 or clip.frames)
					targets[b] = entry.sc ~= 1 and CFrame.new(last.Position * entry.sc) * last.Rotation or last
				end
			end
			entry.slump = { from = seen.bones, targets = targets }
		end
		corpse:SetAttribute("HeldPose", true) -- (this screen only: BowClient then keeps using its bone hitboxes)
		local function holdBone(b)
			if b:IsA("Bone") then
				b.Transform = seen.bones[b.Name] or CFrame.identity
			end
		end
		for _, b in ipairs(corpse:GetDescendants()) do
			holdBone(b)
		end
		corpse.DescendantAdded:Connect(holdBone)
		-- (the hit's small knock: the body slides a little away from the shooter, the pose stays)
		local dir = corpse:GetAttribute("HitDir")
		if typeof(dir) == "Vector3" and dir.Magnitude > 0.01 then
			entry.knock = { from = corpse:GetPivot(), dir = Vector3.new(dir.X, 0, dir.Z).Unit }
			-- (and the body is limp: its legs, head, ears and tail swing with the knock and settle, nothing stiff)
			local swing = Vector3.yAxis:Cross(entry.knock.dir)
			entry.limp = {}
			for _, b in ipairs(corpse:GetDescendants()) do
				local w = b:IsA("Bone") and limpWeight(b.Name) or 0
				if w > 0 then
					local cf = b.TransformedWorldCFrame
					table.insert(entry.limp, {
						bone = b, base = b.Transform, w = w * (0.8 + math.random() * 0.4),
						a1 = cf:VectorToObjectSpace(swing), a2 = cf:VectorToObjectSpace(Vector3.yAxis),
						ph = math.random() * 0.6, f = LIMP_FREQ * (0.85 + math.random() * 0.3),
					})
				end
			end
		elseif not entry.slump then
			entry.done = true
		else
			-- (no hit direction: no knock, but it still slumps over)
			entry.knock = { from = corpse:GetPivot(), dir = Vector3.zero }
		end
		playing[corpse] = entry
		return
	end
	-- (its hitboxes, to keep it on the ground - not in water)
	entry.rest, entry.yOff, entry.last, entry.instant = corpse:GetPivot(), 0, os.clock(), not fresh
	entry.height = corpse:GetExtentsSize().Y
	local data = hitboxData[corpse:GetAttribute("Species") or ""]
	if data and not inWater(corpse:GetPivot().Position) then
		local byName = {}
		for _, b in ipairs(corpse:GetDescendants()) do
			if b:IsA("Bone") then
				byName[b.Name] = b
			end
		end
		entry.caps = {}
		local sc = scaleOf(corpse, corpse:GetAttribute("Species"))
		for _, c in ipairs(data) do
			if byName[c[1]] then
				table.insert(entry.caps, { bone = byName[c[1]], a = Vector3.new(c[2], c[3], c[4]) * sc, b = Vector3.new(c[5], c[6], c[7]) * sc, r = c[8] * sc })
			end
		end
	end
	if seen and holder then
		entry.from = seen.bones
		-- (the body starts where the animal was here, then glides to where it lies)
		local target = corpse:GetPivot()
		local startPivot = seen.body * holder.CFrame:ToObjectSpace(target)
		if (startPivot.Position - target.Position).Magnitude < 30 then
			entry.glide = { from = startPivot, to = target }
			corpse:PivotTo(startPivot)
		end
	end
	if not fresh then
		entry.startAt = os.clock() - (clip and clip.length or 0) - BLEND_POSE -- (just lies there)
	end
	local function addBone(b)
		if b:IsA("Bone") then
			entry.allBones[b] = true
			if clip and clip.data[b.Name] then
				entry.bones[b] = clip.data[b.Name]
			end
		end
	end
	for _, b in ipairs(corpse:GetDescendants()) do
		addBone(b)
	end
	-- (parts streamed in later bring their bones with them)
	corpse.DescendantAdded:Connect(function(b)
		addBone(b)
		entry.done = false
		entry.grounded = false
		entry.tipped = false
	end)
	playing[corpse] = entry
end

local function pose(entry, t)
	local clip = entry.clip
	local w = entry.from and smooth(t / entry.blend) or 1
	local f, i, k = 1, 1, 0
	if clip then
		f = clip.frames > 1 and math.clamp(t * entry.speed / clip.length, 0, 1) * (clip.frames - 1) + 1 or 1
		i = math.floor(f)
		k = f - i
	end
	for bone in pairs(entry.allBones) do
		local d = entry.bones[bone]
		local target = CFrame.identity
		if d then
			if #d <= 7 then
				target = frameCF(d, 1)
			else
				local a = frameCF(d, i)
				target = (i < clip.frames and k > 0) and a:Lerp(frameCF(d, i + 1), k) or a
			end
			if entry.sc ~= 1 then
				target = CFrame.new(target.Position * entry.sc) * target.Rotation
			end
		end
		if w < 1 then
			local from = entry.from[bone.Name] or CFrame.identity
			target = from:Lerp(target, w)
		end
		bone.Transform = target
	end
end

for _, c in ipairs(corpses:GetChildren()) do
	start(c)
end
corpses.ChildAdded:Connect(function(c)
	-- (its attributes and bones arrive with it; a moment for streaming)
	task.defer(function()
		cry(c)
		start(c)
	end)
end)
corpses.ChildRemoved:Connect(function(c)
	playing[c] = nil
end)

RunService.PreRender:Connect(function()
	local now = os.clock()
	for corpse, entry in pairs(playing) do
		if not corpse.Parent then
			playing[corpse] = nil
		elseif entry.done and not entry.grounded and (entry.tipTo or not entry.tipped) then
			-- (first: a body propped up on its head / tusks / a leg tips over until its trunk is down - eased, not snapped)
			if not entry.tipped then
				entry.tipped = true
				local from = corpse:GetPivot()
				if GroundContact.tip(corpse, corpse:GetAttribute("Species")) > 0.02 then
					entry.tipFrom, entry.tipTo, entry.tipAt = from, corpse:GetPivot(), now
					corpse:PivotTo(from)
				end
			end
			if entry.tipTo then
				local k = math.clamp((now - entry.tipAt) / 0.35, 0, 1)
				k = k * k * (3 - 2 * k)
				corpse:PivotTo(entry.tipFrom:Lerp(entry.tipTo, k))
				if k >= 1 then
					entry.tipTo = nil
				end
			end
		elseif entry.done and not entry.grounded then
			-- (lying still at last: its real skin as drawn now, measured against the ground right under it, and the gap
			-- taken out - a body frozen as it lay, on a slope, or of a scaled copy rests ON the ground, never in the air.
			-- Measured a few times while it eases down; given up after ~2 s or if there's nothing to measure)
			entry.gTries = entry.gTries or 0
			if not entry.gNext or now >= entry.gNext then
				entry.gNext = now + 0.15
				entry.gTries += 1
				local g = GroundContact.gap(corpse, corpse:GetAttribute("Species"), true, 2.2, nil, true) -- (wet: over water it floats)
				corpse:SetAttribute("GroundGap", g and math.floor(g * 1000 + 0.5) / 1000 or -99) -- (this screen only: what it found)
				if g and math.abs(g) > 0.02 and g > -1.5 and g < 6 then
					entry.gLeft = g
				else
					entry.gLeft = 0
					if g or entry.gTries > 3 then
						entry.grounded = true
					end
				end
				if entry.gTries > 14 then
					entry.grounded = true
				end
			end
			if entry.gLeft and entry.gLeft ~= 0 then
				local step = entry.gLeft * (entry.instant and 1 or math.min(1, (now - (entry.gLast or now)) * 10 + 0.2))
				entry.gLeft -= step
				corpse:PivotTo(corpse:GetPivot() - Vector3.yAxis * step)
			end
			entry.gLast = now
		elseif not entry.done and entry.hold then
			-- (killed lying down: only the knock moves it, the pose stays)
			local k = entry.knock
			local x = math.clamp((now - entry.startAt) / KNOCK_TIME, 0, 1)
			local e = 1 - (1 - x) ^ 3
			corpse:PivotTo(k.from + k.dir * KNOCK_DIST * e + Vector3.yAxis * KNOCK_LIFT * math.sin(math.pi * x))
			-- (loose limbs: they trail the push, swing past, and come to rest a little flung that way)
			local t = now - entry.startAt
			-- (the slump: from the lying pose into the death clip's last pose - the limbs' swing rides on top)
			if entry.slump then
				local w = smooth(math.min(t / SLUMP_TIME, 1))
				for bone, target in pairs(entry.slump.targets) do
					if bone.Parent then
						bone.Transform = (entry.slump.from[bone.Name] or CFrame.identity):Lerp(target, w)
					end
				end
				for _, l in ipairs(entry.limp or {}) do
					l.base = l.bone.Transform
				end
			end
			local fade = math.exp(-LIMP_DAMP * t)
			local rest = -0.3 * (1 - (1 - math.min(t / 0.6, 1)) ^ 2)
			for _, l in ipairs(entry.limp or {}) do
				if l.bone.Parent then
					local s1 = math.sin(2 * math.pi * l.f * t) * fade + rest
					local s2 = math.sin(2 * math.pi * l.f * t + 1.3 + l.ph) * fade
					local amp = LIMP_ANGLE * l.w
					l.bone.Transform = l.base
						* CFrame.fromAxisAngle(l.a1, amp * s1)
						* CFrame.fromAxisAngle(l.a2, amp * 0.5 * s2)
				end
			end
			if x >= 1 and t >= LIMP_TIME and (not entry.slump or t >= SLUMP_TIME) then
				entry.done = true
			end
		elseif not entry.done then
			local t = now - entry.startAt
			local dt = math.min(now - entry.last, 0.1)
			entry.last = now
			local base = entry.rest
			if entry.glide then
				local g = smooth(t / BLEND_MOVE)
				base = entry.glide.from:Lerp(entry.glide.to, g)
				if g >= 1 then
					entry.glide = nil
				end
			end
			corpse:PivotTo(base + Vector3.yAxis * entry.yOff)
			pose(entry, t)
			-- (onto the ground: eased while it falls; a body that was already lying there when you came, at once)
			local settled = true
			local clipOver = t >= (entry.clip and entry.clip.length / entry.speed or 0) + entry.blend
			if clipOver and entry.yOff ~= 0 then
				-- (the clip is over: the server already put the body exactly on the ground by its real skin - ease there)
				entry.yOff += (0 - entry.yOff) * (entry.instant and 1 or math.min(1, dt * SETTLE_RATE))
				if math.abs(entry.yOff) < 0.005 then
					entry.yOff = 0
				end
				corpse:PivotTo(base + Vector3.yAxis * entry.yOff)
				settled = entry.yOff == 0
			elseif not clipOver and entry.caps and #entry.caps > 0 then
				local err = settleError(corpse, entry)
				entry.yOff += err * (entry.instant and 1 or math.min(1, dt * SETTLE_RATE))
				corpse:PivotTo(base + Vector3.yAxis * entry.yOff)
				settled = math.abs(err) < 0.03
				entry.settleFrames = (entry.settleFrames or 0) + 1
				if entry.settleFrames > 240 then
					settled = true -- (never forever)
				end
			end
			if t >= (entry.clip and entry.clip.length / entry.speed or 0) + entry.blend and not entry.glide and settled then
				entry.done = true -- (the last frame stays)
			end
		end
	end
end)