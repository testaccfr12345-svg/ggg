-- AnimalHealth (Script, ServerScriptService) - 2026-11-25
-- Gives every animal (workspace models named SKM_...) health, and lets weapons kill them.
--   weapons: ServerStorage.AnimalDamage:Fire(model, damage, player, bodyCFrame)   (BowServer's arrows do)
--   model attributes: Health, MaxHealth (by species, below)
-- Animals move only on players' screens (their brains are client scripts), so the weapon passes where the body
-- was on the attacker's screen (bodyCFrame). At 0 health the animal is taken out of the world (every screen's brain
-- lets it go), its body stays where it fell playing its death animation (AnimalDeathClient; seen by everyone,
-- CORPSE_TIME - no animation: on its side), and the animal comes back
-- at its home spot with full health after RESPAWN_TIME.

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")

local CORPSE_TIME = 180 -- s the body lies there
local RESPAWN_TIME = 240 -- s until the animal is back at home
local DEFAULT_HEALTH = 80

-- health by species (the name between "SKM_" and "_Animations" / "_Rig" / "_Animation")
local HEALTH = {
	Cockroach = 8, Crab = 12, Starfish = 10, Fish = 12, Rat = 15, Squirrel = 15, DoveRock = 15, Hen = 18,
	Rabbit = 20, Penguin = 25, Snake = 25, Beaver = 30, Capybara = 35, Octopus = 60, Eagle = 40,
	Pig = 50, Goat = 55, Boar = 70, Chimpanzee = 70, Deer = 70, Wolf = 70, Wolf_Legacy = 70,
	Reindeer = 100,
	-- (big ones: more health, and a head shot doesn't kill them outright - BowServer HEADSHOT_KILL_MAX 120; a full-draw
	-- head shot does 120: lions / cow / panda / camel / tiger 2, bear / buffalo / giraffe / croc 3, hippo 4, elephants 5)
	Lion_Female = 170, Cow = 180, Panda = 180, Lion_Male = 220, Camel_Bactrian = 210, Tiger = 240,
	Crocodile = 300, Bear = 320, Buffalo = 320, Giraffe = 320, Hippo = 450, Elephant_Female = 520, Elephant = 600,
	-- (the sea's big ones: far more - a full-draw head shot does 120: seal 2, dolphin 3, walrus 3, shark 4, orca 8,
	-- whale 17; body shots 12-40)
	Seal = 180, Dolphin = 250, Walrus = 300, Shark = 450, Orca = 900, Whale = 2000,
}

local MEAT = {
	Rat = { 1, 1 }, Squirrel = { 1, 1 }, DoveRock = { 1, 1 }, Hen = { 1, 1 }, Rabbit = { 1, 1 }, Snake = { 1, 1 },
	Crab = { 1, 1 }, Eagle = { 1, 1 }, Penguin = { 1, 1 },
	Beaver = { 2, 3 }, Capybara = { 2, 3 }, Octopus = { 2, 3 }, Pig = { 2, 3 }, Goat = { 2, 3 }, Boar = { 2, 3 },
	Chimpanzee = { 2, 3 }, Deer = { 2, 3 }, Wolf = { 2, 3 }, Wolf_Legacy = { 2, 3 }, Reindeer = { 2, 3 },
	Lion_Female = { 4, 6 }, Lion_Male = { 4, 6 }, Cow = { 4, 6 }, Panda = { 4, 6 }, Camel_Bactrian = { 4, 6 },
	Tiger = { 4, 6 }, Crocodile = { 4, 6 }, Bear = { 4, 6 }, Buffalo = { 4, 6 }, Giraffe = { 4, 6 }, Hippo = { 4, 6 },
	Elephant_Female = { 4, 6 }, Elephant = { 4, 6 },
	Seal = { 4, 6 }, Dolphin = { 4, 6 }, Walrus = { 4, 6 }, Shark = { 4, 6 }, Orca = { 4, 6 }, Whale = { 4, 6 },
}

local HIDE = {
	Rabbit = { 1, 1 }, Beaver = { 1, 1 }, Capybara = { 1, 1 }, Pig = { 1, 1 }, Goat = { 1, 1 }, Boar = { 1, 1 }, Chimpanzee = { 1, 1 },
	Deer = { 1, 2 }, Wolf = { 1, 2 }, Wolf_Legacy = { 1, 2 }, Reindeer = { 1, 2 }, Seal = { 1, 2 },
	Lion_Female = { 2, 3 }, Lion_Male = { 2, 3 }, Cow = { 2, 3 }, Panda = { 2, 3 }, Camel_Bactrian = { 2, 3 }, Tiger = { 2, 3 },
	Crocodile = { 2, 3 }, Bear = { 2, 3 }, Buffalo = { 2, 3 }, Giraffe = { 2, 3 }, Walrus = { 2, 3 },
	Hippo = { 3, 4 }, Elephant_Female = { 3, 4 }, Elephant = { 3, 4 },
}
local HARVEST = { fade = 1.5, steps = 15 }
local loot = {}

local function species(model)
	local n = model.Name:gsub("^SKM_", "")
	n = n:gsub("_Animations$", ""):gsub("_Animation$", ""):gsub("_Rig$", "")
	return n
end
local function isAnimal(m)
	return m:IsA("Model") and m.Name:sub(1, 4) == "SKM_" and m:FindFirstChildWhichIsA("MeshPart") ~= nil
end

local damageEvent = ServerStorage:FindFirstChild("AnimalDamage")
if not damageEvent then
	damageEvent = Instance.new("BindableEvent")
	damageEvent.Name = "AnimalDamage"
	damageEvent.Parent = ServerStorage
end
local deadFolder = ServerStorage:FindFirstChild("DeadAnimals")
if not deadFolder then
	deadFolder = Instance.new("Folder")
	deadFolder.Name = "DeadAnimals"
	deadFolder.Parent = ServerStorage
end
local corpseFolder = workspace:FindFirstChild("AnimalCorpses")
if not corpseFolder then
	corpseFolder = Instance.new("Folder")
	corpseFolder.Name = "AnimalCorpses"
	corpseFolder.Parent = workspace
end

local home = {} -- [model] = its pivot when it was first seen (the server's copy never moves)
local nextId = 0

local function setup(model)
	if home[model] then
		return
	end
	home[model] = model:GetPivot()
	-- (an id its body keeps too: arrows in it move over to the body - BowClient)
	nextId += 1
	model:SetAttribute("AnimalId", nextId)
	local max = HEALTH[species(model)] or DEFAULT_HEALTH
	model:SetAttribute("MaxHealth", max)
	model:SetAttribute("Health", max)
end
for _, m in ipairs(workspace:GetChildren()) do
	if isAnimal(m) then
		setup(m)
	end
end
workspace.ChildAdded:Connect(function(m)
	if isAnimal(m) then
		setup(m)
	end
end)

-- the part the animal's bones are in (its body mesh, or for some rigs - bear, cow, giraffe - an invisible RootPart)
local function boneHolder(model)
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") and p:FindFirstChildWhichIsA("Bone", true) then
			return p
		end
	end
	return model:FindFirstChildWhichIsA("MeshPart")
end

-- some copies of an animal are scaled (Model:ScaleTo): all the per-species data was measured on one copy, so it is
-- multiplied by this copy's scale / that one's (ReplicatedStorage.AnimalRefScales)
local refScaleModule = game:GetService("ReplicatedStorage"):FindFirstChild("AnimalRefScales")
local refScales = refScaleModule and require(refScaleModule) or {}
local function scaleOf(model, species)
	local ref = refScales[species or model.Name]
	local ok, s = pcall(function()
		return model:GetScale()
	end)
	return (ref and ok and s and ref > 0) and s / ref or 1
end
-- (and Roblox doesn't scale a bone's Transform offset on a scaled model: a death pose set by script is scaled here)
local function poseCF(cf, sc)
	return sc == 1 and cf or CFrame.new(cf.Position * sc) * cf.Rotation
end
-- room to fall: the death animation tips the body over sideways - next to a wall it would sink into it. The end pose
-- of its own death clip is measured (how far its bones reach left and right of where it stands, plus the body's
-- thickness), and before it falls the body is slid sideways away from anything closer than that.
local function clipReach(corpse, clip, right, centre, size, sc)
	sc = sc or 1
	local bones = {}
	for _, b in ipairs(corpse:GetDescendants()) do
		if b:IsA("Bone") then
			local d = clip.data[b.Name]
			if d then
				local k = #d > 7 and (clip.frames - 1) * 7 or 0
				b.Transform = poseCF(CFrame.new(d[k + 1], d[k + 2], d[k + 3], d[k + 4], d[k + 5], d[k + 6], d[k + 7]), sc)
				table.insert(bones, b)
			end
		end
	end
	local lo, hi = 0, 0
	for _, b in ipairs(corpse:GetDescendants()) do
		if b:IsA("Bone") then
			local x = (b.TransformedWorldCFrame.Position - centre):Dot(right)
			lo, hi = math.min(lo, x), math.max(hi, x)
		end
	end
	for _, b in ipairs(bones) do
		b.Transform = CFrame.identity -- (the clients play it; the server only measured)
	end
	local thick = math.min(size.X, size.Y) * 0.6 -- (the body's flesh, horns, ears past the bones)
	return -lo + thick, hi + thick
end

local function roomToFall(corpse, bodyCFrame, model, clip)
	local box, size = corpse:GetBoundingBox()
	local right = Vector3.new(bodyCFrame.RightVector.X, 0, bodyCFrame.RightVector.Z)
	if right.Magnitude < 0.1 then
		return
	end
	right = right.Unit
	local needLeft, needRight = size.Y, size.Y
	if clip then
		needLeft, needRight = clipReach(corpse, clip, right, box.Position, size, scaleOf(model))
	end
	local need = math.max(needLeft, needRight)
	local ignore = { corpse, model, corpseFolder }
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.IgnoreWater = true
	local bottom = box.Position.Y - size.Y / 2
	local function room(dir)
		local d = need * 2 -- (far enough to also see the room it could slide into)
		for _, h in ipairs({ 0.3, 0.6 }) do
			local from = Vector3.new(box.Position.X, bottom + size.Y * h, box.Position.Z)
			local hit = workspace:Raycast(from, dir * need * 2, params)
			if hit then
				d = math.min(d, hit.Distance)
			end
		end
		return d
	end
	local left, rightRoom = room(-right), room(right)
	local shift = 0
	if left < needLeft and rightRoom < needRight then
		shift = ((rightRoom - needRight) - (left - needLeft)) / 2 -- (tight both ways: as even as it gets)
	elseif left < needLeft then
		shift = math.min(needLeft - left, rightRoom - needRight)
	elseif rightRoom < needRight then
		shift = -math.min(needRight - rightRoom, left - needLeft)
	end
	if math.abs(shift) > 0.01 then
		corpse:PivotTo(corpse:GetPivot() + right * shift)
	end
end

-- the body ON the ground, for everyone and for good: its death clip's last pose is set for a moment and the lowest
-- points of its mesh hitboxes (ReplicatedStorage.AnimalHitboxes) are put on the ground under them - the clips end
-- higher or lower than the feet were (an elephant ~2 studs up, a cow 2 down). Lifted at most GROUND_UP (x its height,
-- 2..4 studs - or as far as its clip sinks it below its standing feet), lowered at most its height (at least 3); left as it is in water. AnimalDeathClient eases it the same way
-- while the clip plays, so it starts where the animal stood and ends here.
local GROUND_UP, GROUND_UP_MIN, GROUND_UP_MAX, GROUND_DOWN_MIN = 0.35, 2, 4, 3
local hitboxModule = game:GetService("ReplicatedStorage"):FindFirstChild("AnimalHitboxes")
local hitboxData = hitboxModule and require(hitboxModule) or {}
local function inWater(pos)
	local ok, materials = pcall(function()
		local region = Region3.new(pos - Vector3.new(0.5, 0.5, 0.5), pos + Vector3.new(0.5, 0.5, 0.5)):ExpandToGrid(4)
		return workspace.Terrain:ReadVoxels(region, 4)
	end)
	return ok and materials[1] and materials[1][1] and materials[1][1][1] == Enum.Material.Water
end
-- (better: the real skin's underside in the last pose - ReplicatedStorage.AnimalRestPoints, built from the meshes;
-- the hitbox tubes reach a little past the skin, so a body rested on them floated a little)
local restModule = game:GetService("ReplicatedStorage"):FindFirstChild("AnimalRestPoints")
local restData = restModule and require(restModule) or {}
local function groundBySkin(corpse, model)
	local rest = restData[model.Name]
	if not rest or #rest == 0 then
		return false
	end
	if inWater(corpse:GetPivot().Position) then
		return true
	end
	local height = corpse:GetExtentsSize().Y
	local up, down = math.max(height * 0.6, GROUND_UP_MIN), math.max(height, GROUND_DOWN_MIN)
	local ignore = { corpse, model, corpseFolder }
	for _, m in ipairs(workspace:GetChildren()) do
		if m.Name:sub(1, 4) == "SKM_" or m:FindFirstChildOfClass("Humanoid") or m.Name == "BowFx" or m.Name == "StuckArrows" then
			table.insert(ignore, m)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	params.IgnoreWater = true
	local pivot = corpse:GetPivot()
	local sc = scaleOf(model)
	local gap
	for _, p in ipairs(rest) do
		local w = pivot * (Vector3.new(p[1], p[2], p[3]) * sc)
		local hit = workspace:Raycast(w + Vector3.yAxis * (up + 0.5), Vector3.yAxis * -(up + 0.5 + down), params)
		if hit then
			gap = math.min(gap or math.huge, w.Y - hit.Position.Y)
		end
	end
	if gap then
		corpse:PivotTo(pivot + Vector3.yAxis * math.clamp(-gap, -down, up))
	end
	return true
end
-- two bodies dying side by side lay inside each other (user, two lions: "glitched when died next to each other").
-- Each body's outline on the ground in its last pose - the box round its skin's resting points (AnimalRestPoints),
-- on the body's own axes - is kept on it (FootC / FootR / FootH attributes), and a new body is slid out of every one
-- it overlaps before it is put on the ground (at most FOOT_PUSH_MAX studs)
local FOOT_PAD, FOOT_GAP, FOOT_PUSH_MAX = 0.35, 0.25, 12
local function footprint(corpse, model)
	local pivot = corpse:GetPivot()
	local r = Vector3.new(pivot.RightVector.X, 0, pivot.RightVector.Z)
	r = r.Magnitude > 0.1 and r.Unit or Vector3.xAxis
	local f = Vector3.yAxis:Cross(r)
	local rest = restData[model.Name]
	if rest and #rest > 0 then
		local sc = scaleOf(model)
		local lo1, hi1, lo2, hi2 = math.huge, -math.huge, math.huge, -math.huge
		for _, p in ipairs(rest) do
			local w = pivot * (Vector3.new(p[1], p[2], p[3]) * sc)
			local a, b = w:Dot(r), w:Dot(f)
			lo1, hi1, lo2, hi2 = math.min(lo1, a), math.max(hi1, a), math.min(lo2, b), math.max(hi2, b)
		end
		local pad = FOOT_PAD * sc
		return r * ((lo1 + hi1) / 2) + f * ((lo2 + hi2) / 2), r, (hi1 - lo1) / 2 + pad, (hi2 - lo2) / 2 + pad
	end
	local size = corpse:GetExtentsSize()
	local h = math.min(size.X, size.Z) * 0.4
	return Vector3.new(pivot.Position.X, 0, pivot.Position.Z), r, h, h
end
local function keepFoot(corpse, model)
	local c, r, hr, hf = footprint(corpse, model)
	corpse:SetAttribute("FootC", c)
	corpse:SetAttribute("FootR", r)
	corpse:SetAttribute("FootH", Vector3.new(hr, 0, hf))
end
local function clearOfBodies(corpse, model)
	if inWater(corpse:GetPivot().Position) then
		return
	end
	local c, r, hr, hf = footprint(corpse, model)
	local f = Vector3.yAxis:Cross(r)
	local moved = Vector3.zero
	for _ = 1, 6 do
		local worst
		for _, o in ipairs(corpseFolder:GetChildren()) do
			local oc, orr, oh = o:GetAttribute("FootC"), o:GetAttribute("FootR"), o:GetAttribute("FootH")
			if o ~= corpse and typeof(oc) == "Vector3" and typeof(orr) == "Vector3" and typeof(oh) == "Vector3" then
				local cc = c + moved
				if (oc - cc).Magnitude < hr + hf + oh.X + oh.Z then
					local of = Vector3.yAxis:Cross(orr)
					-- (separating axes: the four box sides; the one needing the least push wins)
					local best, bestAxis
					for _, ax in ipairs({ r, f, orr, of }) do
						local mine = hr * math.abs(r:Dot(ax)) + hf * math.abs(f:Dot(ax))
						local theirs = oh.X * math.abs(orr:Dot(ax)) + oh.Z * math.abs(of:Dot(ax))
						local d = (cc - oc):Dot(ax)
						local overlap = mine + theirs + FOOT_GAP - math.abs(d)
						if overlap <= 0 then
							best = nil
							break
						end
						if not best or overlap < best then
							best, bestAxis = overlap, (d >= 0 and ax or -ax)
						end
					end
					if best and (not worst or best > worst.d) then
						worst = { d = best, ax = bestAxis }
					end
				end
			end
		end
		if not worst then
			break
		end
		moved += worst.ax * worst.d
	end
	if moved.Magnitude > FOOT_PUSH_MAX then
		moved = moved.Unit * FOOT_PUSH_MAX
	end
	if moved.Magnitude > 0.01 then
		corpse:PivotTo(corpse:GetPivot() + moved)
	end
end
local function groundCorpse(corpse, model, clip)
	local caps = hitboxData[model.Name]
	if not caps or not clip or inWater(corpse:GetPivot().Position) then
		return
	end
	local sc = scaleOf(model)
	local bones = {}
	for _, b in ipairs(corpse:GetDescendants()) do
		if b:IsA("Bone") then
			bones[b.Name] = b
		end
	end
	-- (its lowest point standing, then in the clip's last pose: a clip that ends deep below the feet may lift it that much)
	local function lowest()
		local lo = math.huge
		for _, c in ipairs(caps) do
			local b = bones[c[1]]
			if b then
				local cf = b.TransformedWorldCFrame
				lo = math.min(lo, (cf * (Vector3.new(c[2], c[3], c[4]) * sc)).Y - c[8] * sc, (cf * (Vector3.new(c[5], c[6], c[7]) * sc)).Y - c[8] * sc)
			end
		end
		return lo
	end
	local standLow = lowest()
	for _, b in pairs(bones) do
		local d = clip.data[b.Name]
		if d then
			local k = #d > 7 and (clip.frames - 1) * 7 or 0
			b.Transform = poseCF(CFrame.new(d[k + 1], d[k + 2], d[k + 3], d[k + 4], d[k + 5], d[k + 6], d[k + 7]), sc)
		end
	end
	local pts = {}
	for _, c in ipairs(caps) do
		local b = bones[c[1]]
		if b then
			local cf = b.TransformedWorldCFrame
			local p, q = cf * (Vector3.new(c[2], c[3], c[4]) * sc), cf * (Vector3.new(c[5], c[6], c[7]) * sc)
			table.insert(pts, Vector3.new(p.X, p.Y - c[8] * sc, p.Z))
			table.insert(pts, Vector3.new(q.X, q.Y - c[8] * sc, q.Z))
		end
	end
	for _, b in pairs(bones) do
		b.Transform = CFrame.identity -- (the clients play it; the server only measured)
	end
	if #pts == 0 then
		return
	end
	table.sort(pts, function(a, b)
		return a.Y < b.Y
	end)
	local height = corpse:GetExtentsSize().Y
	local up = math.max(math.clamp(height * GROUND_UP, GROUND_UP_MIN, GROUND_UP_MAX), math.min(standLow - pts[1].Y + 0.5, height))
	local down = math.max(height, GROUND_DOWN_MIN)
	local ignore = { corpse, model, corpseFolder }
	for _, m in ipairs(workspace:GetChildren()) do
		if m.Name:sub(1, 4) == "SKM_" or m:FindFirstChildOfClass("Humanoid") or m.Name == "BowFx" or m.Name == "StuckArrows" then
			table.insert(ignore, m)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	params.IgnoreWater = true
	local gap
	for i = 1, math.min(6, #pts) do
		local hit = workspace:Raycast(pts[i] + Vector3.yAxis * (up + 0.5), Vector3.yAxis * -(up + 0.5 + down), params)
		if hit then
			gap = math.min(gap or math.huge, pts[i].Y - hit.Position.Y)
		end
	end
	if gap then
		corpse:PivotTo(corpse:GetPivot() + Vector3.yAxis * math.clamp(-gap, -down, up))
	end
end

-- the body where it fell: a copy of the animal (every mesh), placed where its body was on the attacker's screen.
-- With a death animation (ReplicatedStorage.AnimalDeathClips - every species but the fish and the starfish)
-- AnimalDeathClient plays it on every screen and holds the last frame; without one it lies on its side.
local deathClips = game:GetService("ReplicatedStorage"):FindFirstChild("AnimalDeathClips")
local function fadeOut(corpse)
	if not corpse.Parent or corpse:GetAttribute("Fading") then
		return
	end
	loot[corpse] = nil
	corpse:SetAttribute("Harvest", nil)
	corpse:SetAttribute("Fading", true)
	local shown = {}
	for _, d in ipairs(corpse:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanQuery = false
			table.insert(shown, { d, d.Transparency })
		elseif d:IsA("Decal") or d:IsA("Texture") then
			table.insert(shown, { d, d.Transparency })
		end
	end
	for i = 1, HARVEST.steps do
		if not corpse.Parent then
			return
		end
		for _, s in ipairs(shown) do
			s[1].Transparency = s[2] + (1 - s[2]) * i / HARVEST.steps
		end
		task.wait(HARVEST.fade / HARVEST.steps)
	end
	corpse:Destroy()
end

local function makeCorpse(model, bodyCFrame, headshot, hitDir)
	local body = boneHolder(model)
	if not body then
		return
	end
	local corpse = model:Clone()
	corpse.Name = "Corpse_" .. species(model)
	for name in pairs(corpse:GetAttributes()) do
		if name:sub(1, 4) ~= "RBX_" then -- (Roblox's own can't be touched)
			corpse:SetAttribute(name, nil)
		end
	end
	for _, tag in ipairs(CollectionService:GetTags(corpse)) do
		CollectionService:RemoveTag(corpse, tag)
	end
	for _, d in ipairs(corpse:GetDescendants()) do
		if d:IsA("BaseScript") or d:IsA("BindableEvent") or d:IsA("RemoteEvent") or d:IsA("Sound") or d:IsA("AnimationController")
			or d:IsA("ObjectValue") or (d:IsA("Folder") and (d.Name:find("Clips") or d.Name == "InitialPoses")) then
			d:Destroy()
		else
			for _, tag in ipairs(CollectionService:GetTags(d)) do
				CollectionService:RemoveTag(d, tag)
			end
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanTouch = false
				d.CanQuery = true
			end
		end
	end
	-- (which animal it was: its id - for the arrows in it - its kind - for its cry - and when it died)
	corpse:SetAttribute("AnimalId", model:GetAttribute("AnimalId"))
	corpse:SetAttribute("Species", model.Name)
	corpse:SetAttribute("DiedAt", workspace:GetServerTimeNow())
	if headshot then
		corpse:SetAttribute("Headshot", true) -- (a clean head shot: dead at once, silent - AnimalDeathClient)
	end
	if hitDir then
		corpse:SetAttribute("HitDir", hitDir) -- (the way the killing hit pushed it: a sleeping body gets a small knock)
	end
	-- (where the whole model goes so its body sits at bodyCFrame)
	local bodyToPivot = body.CFrame:ToObjectSpace(model:GetPivot())
	local hasClip = deathClips and deathClips:FindFirstChild(model.Name)
	if hasClip then
		corpse:SetAttribute("DeathClip", model.Name)
		corpse:PivotTo(bodyCFrame * bodyToPivot)
		local ok, clip = pcall(require, hasClip)
		clearOfBodies(corpse, model)
		roomToFall(corpse, bodyCFrame, model, ok and clip or nil)
		if not groundBySkin(corpse, model) then
			groundCorpse(corpse, model, ok and clip or nil)
		end
	else
		-- rolled onto its side (the body's sideways axis turns upright), resting on the ground below
		local cf = bodyCFrame * CFrame.Angles(0, 0, math.rad(90))
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { model, corpseFolder }
		params.IgnoreWater = true
		local down = workspace:Raycast(bodyCFrame.Position + Vector3.yAxis * 4, Vector3.new(0, -60, 0), params)
		if down then
			cf = cf - Vector3.new(0, cf.Position.Y - (down.Position.Y + body.Size.X / 2 * 0.85), 0)
		end
		corpse:PivotTo(cf * bodyToPivot)
		clearOfBodies(corpse, model)
	end
	keepFoot(corpse, model)
	-- (never streamed out on a screen while it lies there: streamed back in it came back as new parts that nothing
	-- was looking after - BowClient / AnimalDeathClient lost it, the body vanished or stood up in its standing pose)
	corpse.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local meat, hide = MEAT[species(model)], HIDE[species(model)]
	local list = { meat = meat and math.random(meat[1], meat[2]) or 0, hide = hide and math.random(hide[1], hide[2]) or 0 }
	loot[corpse] = list
	corpse:SetAttribute("Harvest", math.max(list.meat, list.hide))
	corpse.Destroying:Connect(function()
		loot[corpse] = nil
	end)
	corpse.Parent = corpseFolder
	task.delay(CORPSE_TIME, function()
		fadeOut(corpse)
	end)
end

local harvestEvent = ServerStorage:FindFirstChild("AnimalHarvest")
if not harvestEvent then
	harvestEvent = Instance.new("BindableEvent")
	harvestEvent.Name = "AnimalHarvest"
	harvestEvent.Parent = ServerStorage
end
harvestEvent.Event:Connect(function(corpse, player)
	local list = typeof(corpse) == "Instance" and loot[corpse]
	if not list or list.busy or math.max(list.meat, list.hide) <= 0 or corpse.Parent ~= corpseFolder or corpse:GetAttribute("Fading") then
		return
	end
	if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
		return
	end
	local api = ServerStorage:FindFirstChild("InventoryApi")
	if not api then
		return
	end
	local wantMeat, wantHide = list.meat > 0, list.hide > 0
	list.busy = true
	local ok, given = pcall(function()
		if wantMeat and not api:Invoke("give", player, "raw_meat", 1) then
			return false
		end
		if wantHide and not api:Invoke("give", player, "hide", 1) then
			if wantMeat then
				api:Invoke("take", player, "raw_meat", 1)
			end
			return false
		end
		return true
	end)
	list.busy = nil
	if not (ok and given) or loot[corpse] ~= list then
		return
	end
	list.meat = math.max(list.meat - 1, 0)
	list.hide = math.max(list.hide - 1, 0)
	local left = math.max(list.meat, list.hide)
	corpse:SetAttribute("Harvest", left)
	if left <= 0 then
		task.spawn(fadeOut, corpse)
	end
end)

-- (caught: a fish run through by a spear - BowServer - no body left: it's on the spear / in the bag; straight out of
-- the world, back after RESPAWN_TIME like the rest)
local function kill(model, bodyCFrame, headshot, hitDir, caught)
	model:SetAttribute("Health", 0)
	if caught then
		model.Parent = deadFolder
		task.delay(RESPAWN_TIME, function()
			if model.Parent == deadFolder then
				model:PivotTo(home[model])
				model:SetAttribute("Health", model:GetAttribute("MaxHealth"))
				model.Parent = workspace
			end
		end)
		return
	end
	-- ("Dying": every screen keeps its pose in a stand-in and hides it, right away - AnimalDeathClient - so there's
	-- no moment with nothing there; it's taken out a second later)
	model:SetAttribute("Dying", true)
	makeCorpse(model, bodyCFrame, headshot, hitDir)
	task.wait(1)
	model:SetAttribute("Dying", nil)
	-- out of the world: every screen's brain lets it go
	model.Parent = deadFolder
	task.delay(RESPAWN_TIME, function()
		if model.Parent == deadFolder then
			model:PivotTo(home[model])
			model:SetAttribute("Health", model:GetAttribute("MaxHealth"))
			model:SetAttribute("AttackTarget", nil)
			model:SetAttribute("AttackUntil", nil)
			model.Parent = workspace
		end
	end)
end

damageEvent.Event:Connect(function(model, damage, player, bodyCFrame, headshot, hitDir, caught)
	if typeof(model) ~= "Instance" or model.Parent ~= workspace or not home[model] then
		return
	end
	if typeof(damage) ~= "number" or not (damage > 0) or not ((model:GetAttribute("Health") or 0) > 0) then
		return -- (no damage - or not a number at all: NaN - or already dead)
	end
	-- (where the body was on the attacker's screen: only a real position near the animal - a NaN one put the body a
	-- million studs under the map, 2026-11-29)
	-- (and a real turn: a NaN rotation with a good position still made it vanish, 2026-11-30)
	if typeof(bodyCFrame) == "CFrame" and not ((bodyCFrame.Position - model:GetPivot().Position).Magnitude < 2000
		and math.abs(bodyCFrame.LookVector.Magnitude - 1) < 0.01 and math.abs(bodyCFrame.UpVector.Magnitude - 1) < 0.01) then
		bodyCFrame = nil
	end
	if typeof(hitDir) == "Vector3" and not (hitDir.Magnitude < 1e4) then
		hitDir = nil
	end
	local health = (model:GetAttribute("Health") or 0) - damage
	if health <= 0 then
		local body = boneHolder(model)
		kill(model, typeof(bodyCFrame) == "CFrame" and bodyCFrame or (body and body.CFrame) or model:GetPivot(), headshot == true,
			typeof(hitDir) == "Vector3" and hitDir or nil, caught == true)
	else
		model:SetAttribute("Health", health)
	end
end)
