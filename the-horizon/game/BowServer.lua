-- BowServer (Script, ServerScriptService) - 2026-11-25
-- The bow: arrows are counted here (Player attribute "Arrows"); the hotbar shows them as a Tool "Arrow [n]".
--   hold click with the Bow -> "draw" (only with arrows); release -> "release" with the aim direction
-- The server times the draw itself (charge = how long it was drawn), takes one arrow and flies it: speed from the
-- charge, gravity, a ray along each step. It sticks where it lands (ground, trees, walls - stays there, E picks it
-- back up), damages Humanoids (zombies, players; head x1.5) and makes animals react (their Hit event).
-- Every client draws the flying arrow itself from the "fired" message; the stuck arrow is placed by the server.
-- Remote: ReplicatedStorage.BowEvent
-- The spear (2026-11-26): its thrust ("stab"), and Q throws it ("throw" - ReplicatedStorage.SpearThrow has its numbers):
-- flown here like an arrow, drawn on every screen; it goes into people / zombies / animals (its own damage, a fish is
-- caught on it) and lies where it lands - E picks it back up (a fish on it into the bag too); in a living body it falls
-- out after SpearThrow.IN_BODY s (at once if that one dies); nobody picks it up for RETURN_TIME s: back to its thrower.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local SPEED_MIN, SPEED_MAX = 55, 230 -- studs/s at no draw / full draw
local GRAVITY = 60 -- studs/s^2 pulling the arrow down (once gravity has taken over)
-- the flight: an arrow flies almost straight at first and gravity only takes over after a while - longer for a harder
-- draw (GRAVITY_HOLD .. GRAVITY_HOLD_FULL s), then eases in over GRAVITY_RAMP s (the same in BowServer and BowClient)
local GRAVITY_HOLD, GRAVITY_HOLD_FULL, GRAVITY_RAMP = 0.12, 0.45, 0.45
local function gravityAt(age, charge)
	local x = math.clamp((age - (GRAVITY_HOLD + (GRAVITY_HOLD_FULL - GRAVITY_HOLD) * (charge or 0))) / GRAVITY_RAMP, 0, 1)
	return GRAVITY * x * x * (3 - 2 * x)
end
local DRAW_START, DRAW_FULL = 0.15, 1.0 -- s: the draw starts counting after DRAW_START, full after DRAW_FULL more
local DAMAGE_MIN, DAMAGE_MAX = 12, 40 -- by charge; x HEAD_BONUS on the head
local HEAD_BONUS = 1.5
-- animals: a head shot kills outright when the animal has at most HEADSHOT_KILL_MAX health (small / medium ones);
-- a bigger one takes HEAD_MULT x the arrow's damage per head shot (an elephant takes several) and only dies outright
-- on the head shot that finishes it
local HEADSHOT_KILL_MAX = 120
local HEAD_MULT = 3
local LIMP_TIME = 45 -- s a leg shot makes it limp (each new leg shot: worse, longer)
-- where an arrow went in (2026-11-26): the heart / lungs - chest, shoulder blades, ribs - hurt much more; a leg less,
-- and it limps (AnimalRelocate.limpFactor slows it); the head as before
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
local SHOT_GAP = 0.8 -- s between shots (BowClient waits 1 s; a little less here for the lag - 0.9 rejected real shots that arrived 0.1 s close, 2026-11-29)
-- the spear (2026-11-26): the Stone Spear tool (ViewModel "SpearStabAnim1") thrusts - no throwing. Two hands, the rear
-- hand driving the shaft forward: the point reaches ~3.4 m (STAB_REACH studs from the eye). The thruster's screen says
-- where the point went in (animals move only on screens) - which bone, so the zones count like an arrow's (head,
-- heart / lungs, legs: limp); people / zombies are found here along the aim. Every screen shows the blood.
local SPEAR_VM = "SpearStabAnim1"
-- (the spears - 2026-11-27: by the ViewModel their tool shows. damage: a stab on animals / people; zombieHits: how many
-- stabs bring a zombie down, whatever its health; throw: x the thrown damage (SpearThrow.DAMAGE x its speed factor))
local SPEARS = {
	SpearStabAnim1 = { damage = 35, zombieHits = 3, throw = 1 }, -- (the Stone Spear)
	IronSpearStabAnim1 = { damage = 45, zombieHits = 2, throw = 1.4 }, -- (the Iron Spear)
}
local STAB_DAMAGE, STAB_REACH, STAB_GAP = 35, 10, 1.4
-- the sword (2026-11-27): a swing at most every SLASH_GAP s (ToolViewModelClient waits 0.95 s - a little less here for
-- the lag); the blade reaches SLASH_REACH studs from the eye (6.5 on the screen + slack)
local SLASH_DAMAGE, SLASH_REACH, SLASH_GAP = 26, 7.5, 0.8
-- (the swords - 2026-11-27: by the ViewModel their tool shows. damage: on animals / people; zombieHits: how many hits
-- bring a zombie down whatever its health - head or not; the combo's 3rd hit (x1.5) counts one and a half)
local SWORDS = {
	SwordSwingAnim1 = { damage = 26, zombieHits = 4 }, -- (the Stone Sword)
	IronSwordSwingAnim1 = { damage = 34, zombieHits = 3 }, -- (the Iron Sword)
	CutlassSwingAnim1 = { damage = 42, zombieHits = 2, beheadOnKill = true }, -- (the Cutlass: its killing hit takes the head off)
	CaptainCutlassSwingAnim1 = { damage = 55, zombieHits = 1, beheadOnKill = true }, -- (the Captain Cutlass: one hit, head off)
	-- (the axes - 2026-11-27: their chop hits too, weakly - they're tools, not weapons)
	AxeChopAnim1 = { damage = 12, zombieHits = 8, sound = "chop" }, -- (the Stone Axe; its own hit sound - BowClient "chop")
	MetalAxeChopAnim1 = { damage = 16, zombieHits = 6, sound = "chop" }, -- (the Metal Axe)
	-- (the pickaxes - 2026-11-27: the same, weakly - tools too)
	PickaxeSwingAnim1 = { damage = 12, zombieHits = 8, sound = "chop" }, -- (the Stone Pickaxe)
	MetalPickaxeSwingAnim1 = { damage = 16, zombieHits = 6, sound = "chop" }, -- (the Metal Pickaxe)
	-- (the club - 2026-11-27: the sword's combo; blunt - a thud (BowClient "bash"), its finisher never takes a head off)
	ClubSwingAnim1 = { damage = 22, zombieHits = 5, sound = "bash", blunt = true },
	-- (the knife - 2026-11-27: quick and light - a swing every 0.55 s on the screen, so its own gap here)
	KnifeSwingAnim1 = { damage = 15, zombieHits = 7, gap = 0.4 },
}
local SPEAR_ZOMBIE_HITS = 3 -- (the spear's stab: 3 a zombie)
-- (no stamina - user 2026-11-26: every thrust full strength; a cooldown instead - ToolViewModelClient waits
-- SPEAR_COOLDOWN 1.6 s between thrusts, the server STAB_GAP a little less for the lag)
-- (zombies stagger: stumbling back about half a step - ZombieAI - for this long)
local STAGGER_TIME = 0.35
-- (spearfishing: a fish stabbed is caught - in the inventory by kind, "Clownfish 1x" / "Raw Fish 3x"; eating one gives
-- back FISH_HEAL health)
local FISH_HEAL = 15
local FLY_TIME = 15 -- s an arrow may fly before it's dropped (a full-power shot straight up is ~9 s in the air)
local STUCK_TIME = 120 -- s a stuck arrow stays in the world
local STUCK_MAX = 60 -- most stuck arrows at once (the oldest goes)
local IN_BODY_TIME = 20 -- s an arrow stays stuck in a body
local TIP = 1.3 -- studs from the arrow's centre to its tip
local SINK = 0.45 -- how deep a stuck arrow goes in
local Spear = require(ReplicatedStorage:WaitForChild("SpearThrow"))
local ServerStorage = game:GetService("ServerStorage")
local spearAnimalHit -- (the thrown spear into an animal - below, with the rest of the throw)

local assets = ReplicatedStorage:WaitForChild("BowAssets")
local arrowModel = assets:WaitForChild("ArrowModel")
-- (the mesh's tip points along its local (0, 1, 1); this turns that onto the look direction)
local TIP_TURN = CFrame.Angles(math.rad(225), 0, 0)

local bowEvent = ReplicatedStorage:FindFirstChild("BowEvent")
if not bowEvent then
	bowEvent = Instance.new("RemoteEvent")
	bowEvent.Name = "BowEvent"
	bowEvent.Parent = ReplicatedStorage
end
local stuckFolder = workspace:FindFirstChild("StuckArrows")
if not stuckFolder then
	stuckFolder = Instance.new("Folder")
	stuckFolder.Name = "StuckArrows"
	stuckFolder.Parent = workspace
end

local state = {} -- [player] = { drawAt, lastShot, lastKey }
local flying = {} -- list of { id, owner, pos, vel, age, charge }
local nextId = 0

-- ---- the arrows in the hotbar
local function arrowTool(player)
	local function find(container)
		if not container then
			return nil
		end
		for _, t in ipairs(container:GetChildren()) do
			if t:IsA("Tool") and t:GetAttribute("IsArrows") then
				return t
			end
		end
	end
	return find(player.Character) or find(player:FindFirstChildOfClass("Backpack"))
end

local function updateTool(player)
	local count = 0
	local tool = arrowTool(player)
	if count <= 0 then
		if tool then
			tool:Destroy()
		end
		return
	end
	if not tool then
		local backpack = player:FindFirstChildOfClass("Backpack")
		if not backpack then
			return
		end
		tool = Instance.new("Tool")
		tool:SetAttribute("IsArrows", true)
		tool.CanBeDropped = false
		tool.ToolTip = "Arrows for the bow"
		local handle = arrowModel:Clone()
		handle.Name = "Handle"
		handle.Anchored = false
		handle.CFrame = CFrame.new()
		handle.Parent = tool
		-- (held by the middle, tip up)
		local up = Vector3.new(0, 1, 1).Unit
		local back = Vector3.new(1, 0, 0)
		tool.Grip = CFrame.fromMatrix(Vector3.zero, up:Cross(back), up, back)
		tool.Parent = backpack
	end
	tool.Name = "Arrow [" .. count .. "]"
end

local inventoryApi = game:GetService("ServerStorage"):WaitForChild("InventoryApi")
local function addArrows(player, n)
	updateTool(player)
	return inventoryApi:Invoke(n > 0 and "give" or "take", player, "stone_arrows", math.abs(n)) == true
end

-- ---- the catch: one item per kind of fish, like the arrows - "Clownfish 1x", "Blue Tang 2x", "Raw Fish 3x" (player
-- attribute "Fish" = plain fish, "Fish_<kind>" = named ones: the fish model's FishName attribute, spaces dropped);
-- held, a click eats one (FISH_HEAL health)
local PLAIN_FISH = "Raw Fish"
local FISH_ITEM = require(ReplicatedStorage:WaitForChild("Inventory"):WaitForChild("Items")).FISH_ITEM
local fishMeshes = {} -- [kind] = a MeshPart that looks like that kind
local function fishKey(name)
	return name and (name:gsub("[^%w]", "")) or ""
end
local function fishHandle(kind)
	if not fishMeshes[kind] then
		for _, where in ipairs({ workspace, game:GetService("ServerStorage"):FindFirstChild("DeadAnimals") }) do
			for _, m in ipairs(where and where:GetChildren() or {}) do
				local p = m.Name == "SKM_Fish" and fishKey(m:GetAttribute("FishName")) == kind and m:FindFirstChildWhichIsA("MeshPart")
				if p and not fishMeshes[kind] then
					local mesh = p:Clone()
					for _, c in ipairs(mesh:GetChildren()) do
						if not c:IsA("SurfaceAppearance") then
							c:Destroy()
						end
					end
					mesh.Size *= 0.6
					fishMeshes[kind] = mesh
				end
			end
		end
	end
	local fishMesh = fishMeshes[kind]
	local h = fishMesh and fishMesh:Clone() or Instance.new("Part")
	h.Name = "Handle"
	h.Anchored, h.CanCollide, h.Massless = false, false, true
	if not fishMesh then
		h.Size = Vector3.new(0.4, 0.6, 1.2)
		h.Color = Color3.fromRGB(150, 160, 170)
	end
	return h
end
local function fishTool(player, kind)
	for _, container in ipairs({ player.Character, player:FindFirstChildOfClass("Backpack") }) do
		for _, t in ipairs(container and container:GetChildren() or {}) do
			if t:IsA("Tool") and t:GetAttribute("IsFish") and (t:GetAttribute("FishKind") or "") == kind then
				return t
			end
		end
	end
end
local function fishAttr(kind)
	return kind == "" and "Fish" or "Fish_" .. kind
end
local addFish
local function updateFish(player, kind)
	kind = kind or ""
	local count = player:GetAttribute(fishAttr(kind)) or 0
	local tool = fishTool(player, kind)
	if count <= 0 then
		if tool then
			tool:Destroy()
		end
		return
	end
	if not tool then
		local backpack = player:FindFirstChildOfClass("Backpack")
		if not backpack then
			return
		end
		tool = Instance.new("Tool")
		tool:SetAttribute("IsFish", true)
		tool:SetAttribute("FishKind", kind)
		tool.CanBeDropped = false
		tool.ToolTip = (player:GetAttribute(fishAttr(kind) .. "_Name") or PLAIN_FISH) .. " - click to eat"
		fishHandle(kind).Parent = tool
		local last = 0
		tool.Activated:Connect(function()
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if not humanoid or humanoid.Health <= 0 or os.clock() - last < 1 or (player:GetAttribute(fishAttr(kind)) or 0) <= 0 then
				return
			end
			last = os.clock()
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + FISH_HEAL)
			addFish(player, -1, kind)
		end)
		tool.Parent = backpack
	end
	tool.Name = (player:GetAttribute(fishAttr(kind) .. "_Name") or PLAIN_FISH) .. " " .. count .. "x"
end
-- (kind: "" plain, else the fish's key; name: its FishName, shown on the item)
function addFish(player, n, kind, name)
	if n > 0 then
		local api = ServerStorage:FindFirstChild("InventoryApi")
		local ok, given = pcall(function()
			return api:Invoke("give", player, FISH_ITEM[name or PLAIN_FISH] or "raw_fish", n)
		end)
		return ok and given == true
	end
	kind = kind or ""
	if name then
		player:SetAttribute(fishAttr(kind) .. "_Name", name)
	end
	player:SetAttribute(fishAttr(kind), math.max(0, (player:GetAttribute(fishAttr(kind)) or 0) + n))
	updateFish(player, kind)
end
-- (a fish caught on the fishing rod - FishingServer, 2026-12-01: in the bag like a speared one; name = the kind's
-- FishName, nil = a plain "Raw Fish")
do
	local giveFish = Instance.new("BindableFunction")
	giveFish.Name = "GiveFish"
	giveFish.OnInvoke = function(player, name)
		if typeof(player) ~= "Instance" or not player:IsA("Player") then
			return false
		end
		name = type(name) == "string" and name ~= "" and name or nil
		return addFish(player, 1, fishKey(name), name)
	end
	giveFish.Parent = game:GetService("ServerStorage")
end
-- (every kind the player has, e.g. after respawning)
local function updateAllFish(player)
	updateFish(player, "")
	for attr in pairs(player:GetAttributes()) do
		local kind = attr:match("^Fish_(%w+)$")
		if kind then
			updateFish(player, kind)
		end
	end
end

local function onPlayer(player)
	state[player] = { drawAt = nil, lastShot = 0, lastKey = 0, lastStab = 0 }
	player:SetAttribute("Arrows", player:GetAttribute("Arrows") or 0)
	task.spawn(function()
		local isOwner = false
		if game.CreatorType == Enum.CreatorType.Group then
			local ok, rank = pcall(player.GetRankInGroup, player, game.CreatorId)
			isOwner = ok and rank >= 254
		else
			isOwner = player.UserId == game.CreatorId
		end
		if not isOwner then
			return
		end
		local have = player:GetAttribute("Arrows") or 0
		if have < 500 then
			addArrows(player, 500 - have)
		end
		local api = ServerStorage:WaitForChild("InventoryApi", 30)
		for _ = 1, 60 do
			if not api or not player.Parent then
				return
			end
			local n = api:Invoke("count", player, "bow")
			if type(n) == "number" then
				if n < 1 then
					api:Invoke("give", player, "bow", 1)
				end
				return
			end
			task.wait(1)
		end
	end)
	player.CharacterAdded:Connect(function()
		state[player].drawAt = nil
		task.wait() -- (the new backpack)
		updateTool(player)
		updateAllFish(player)
	end)
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in ipairs(Players:GetPlayers()) do
	onPlayer(p)
end
Players.PlayerRemoving:Connect(function(player)
	state[player] = nil
end)

-- the spear in the player's hand, if they're alive and holding it
local function holdingSpear(player)
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if tool and SPEARS[tool:GetAttribute("ViewModel")] and not tool:GetAttribute("Thrown") and humanoid and humanoid.Health > 0 then
		return tool
	end
	return nil
end

-- the sword in the player's hand, if they're alive and holding it (2026-11-27)
local function holdingSword(player)
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if tool and SWORDS[tool:GetAttribute("ViewModel")] and humanoid and humanoid.Health > 0 then
		return tool
	end
	return nil
end

local function holdingBow(player)
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return tool and tool:GetAttribute("ViewModel") == "BowShotAnim2" and humanoid and humanoid.Health > 0
end

-- ---- stuck arrows
-- (a blow to a person / zombie, marked on its model just before the damage: ZombieRagdoll falls it along the shot,
-- harder where it was hit - a head shot snaps the head back. power: studs/s of push)
local function markBlow(model, dir, at, partName, power)
	if model and typeof(dir) == "Vector3" and dir.Magnitude > 0.01 then
		model:SetAttribute("HitDir", dir.Unit)
		model:SetAttribute("HitAt", at)
		model:SetAttribute("HitPart", partName)
		model:SetAttribute("HitPower", power)
		model:SetAttribute("HitTime", workspace:GetServerTimeNow())
	end
end

-- (an arrow whose host has gone - a player respawning / leaving, a loose part removed, a body taken away: it drops onto
-- the ground below, lying flat, still pickable - it fell out of the world / vanished with it, 2026-11-30)
local dropParams = RaycastParams.new()
dropParams.FilterType = Enum.RaycastFilterType.Exclude
dropParams.IgnoreWater = true
local function groundBelow(p)
	if not (p.Magnitude < 1e6) then
		return nil
	end
	local skip = { stuckFolder }
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Character then
			table.insert(skip, pl.Character)
		end
	end
	for _, m in ipairs(workspace:GetChildren()) do
		if m.Name == "AnimalCorpses" or (m:IsA("Model") and m.Name:sub(1, 4) == "SKM_") then
			table.insert(skip, m)
		end
	end
	dropParams.FilterDescendantsInstances = skip
	return workspace:Raycast(p + Vector3.new(0, 4, 0), Vector3.new(0, -80, 0), dropParams)
end
local function flatOn(hit)
	local dir = CFrame.Angles(0, math.random() * math.pi * 2, 0).LookVector
	local at = hit.Position + hit.Normal * 0.12
	return CFrame.lookAt(at, at + dir) * TIP_TURN
end
local function dropToGround(a, p)
	for _, w in ipairs(a:GetChildren()) do
		if w:IsA("WeldConstraint") then
			w:Destroy()
		end
	end
	a.Anchored = true
	local hit = groundBelow(p)
	if hit then
		a.CFrame = flatOn(hit)
	else
		a:Destroy()
	end
end
-- (2026-12-04, user video 12_47_49: "mysterious things flying on top" - arrows shot into a raft / its house while it was
-- moored (all anchored then) were left anchored there, floating in the air where it had been once it sailed off) in a
-- build or a raft, an arrow / a spear is welded on even while that is anchored: it goes where the raft goes, and drops
-- to the ground if the piece is broken
local function rides(part)
	local buildings = workspace:FindFirstChild("Buildings")
	if buildings and part:IsDescendantOf(buildings) then
		return true
	end
	local deployables = workspace:FindFirstChild("Deployables")
	if deployables and part:IsDescendantOf(deployables) then
		return true
	end
	local m = part:FindFirstAncestorOfClass("Model")
	while m do
		if game:GetService("CollectionService"):HasTag(m, "Raft") then
			return true
		end
		m = m:FindFirstAncestorOfClass("Model")
	end
	return false
end
local function stick(cf, part, living)
	local a = arrowModel:Clone()
	a.Name = "StuckArrow"
	a.CFrame = cf
	-- (in a body - even one standing anchored, like a zombie - welded, so it falls with it when it ragdolls)
	if part and (not part.Anchored or living or rides(part)) then
		a.Massless = true
		-- (in something that moves: welded to it)
		a.Anchored = false
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = part
		weld.Part1 = a
		weld.Parent = a
		local hostConn
		hostConn = part.AncestryChanged:Connect(function()
			if part:IsDescendantOf(workspace) then
				return
			end
			hostConn:Disconnect()
			if a.Parent then
				dropToGround(a, a.Position)
			end
		end)
		a.Destroying:Connect(function()
			hostConn:Disconnect()
		end)
	end
	a.Parent = stuckFolder
	-- (on the ground / a tree / a wall - or in a person / zombie, alive or dead (user 2026-11-27): it stays, and can be
	-- picked back up; in a body that goes, it drops with the body gone and can still be picked up)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick up"
	prompt.ObjectText = "Arrow"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Sub", "+1 Arrow")
	prompt.Parent = a
	prompt.Triggered:Connect(function(player)
		if a.Parent and state[player] and addArrows(player, 1) then
			a:Destroy()
		end
	end)
	task.delay(STUCK_TIME, function()
		if a.Parent then
			a:Destroy()
		end
	end)
	local list = stuckFolder:GetChildren()
	if #list > STUCK_MAX then
		list[1]:Destroy()
	end
	return a
end

-- arrows that just landed: if the shooter's screen says it really hit an animal on the way (animals move only on
-- screens), that report may come in a moment after - then the arrow goes into the animal instead
local recent = {} -- [id] = { owner, stuck, t }

local function hitSomething(f, result)
	local part = result.Instance
	local dir = f.vel.Unit
	-- the arrow sinks in a little along its flight, tip at the hit point
	local tipAt = result.Position + dir * SINK
	local cf = CFrame.lookAt(tipAt - dir * TIP, tipAt) * TIP_TURN
	-- who was hit
	local model = part:FindFirstAncestorOfClass("Model")
	if model == workspace then
		model = nil -- (the ground / a map part: Workspace itself counts as a Model)
	end
	local humanoid
	local m = model
	while m and m ~= workspace and not humanoid do
		humanoid = m:FindFirstChildOfClass("Humanoid")
		if not humanoid then
			m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model")
		end
	end
	if m == workspace then
		humanoid, m = nil, nil
	end
	local owner = f.owner
	if humanoid and humanoid.Health > 0 and not (owner.Character and m == owner.Character) then
		local damage = DAMAGE_MIN + (DAMAGE_MAX - DAMAGE_MIN) * f.charge
		if part.Name == "Head" then
			damage *= HEAD_BONUS
		end
		markBlow(m, f.vel, result.Position, part.Name, 5 + 7 * f.charge)
		humanoid:TakeDamage(damage)
	end
	-- animals: their Hit event (they react to the shooter)
	local a = model
	while a do
		local hit = a:FindFirstChild("Hit")
		if hit and hit:IsA("BindableEvent") then
			hit:Fire(owner)
			break
		end
		a = a.Parent and a.Parent:FindFirstAncestorOfClass("Model")
	end
	recent[f.id] = { owner = owner, stuck = stick(cf, part, humanoid ~= nil), t = os.clock(), pos = result.Position, charge = f.charge, hitHumanoid = humanoid ~= nil }
	task.delay(2, function()
		recent[f.id] = nil
	end)
	bowEvent:FireAllClients("landed", f.id, cf)
end

-- ---- the remote
bowEvent.OnServerEvent:Connect(function(player, action, a1, a2)
	local s = state[player]
	if not s then
		return
	end
	local now = os.clock()
	if action == "draw" then
		if now - (s.lastDraw or 0) < 0.3 then
			return -- (not every frame: each one makes every screen play the draw)
		end
		s.lastDraw = now
		if holdingBow(player) and (player:GetAttribute("Arrows") or 0) > 0 and not player:GetAttribute("Sleeping") then
			s.drawAt = now
			bowEvent:FireAllClients("drawing", player.UserId) -- (everyone near hears the bow being drawn)
		end
	elseif action == "release" then
		local drawAt = s.drawAt
		s.drawAt = nil
		if not drawAt or now - s.lastShot < SHOT_GAP or not holdingBow(player) or player:GetAttribute("Sleeping") then
			return
		end
		if (player:GetAttribute("Arrows") or 0) <= 0 then
			return
		end
		if typeof(a1) ~= "Vector3" or not (a1.Magnitude >= 0.5 and a1.Magnitude < 1e4) then
			return
		end
		local token = typeof(a2) == "number" and a2 or 0
		local head = player.Character:FindFirstChild("Head")
		if not head then
			return -- (no head: no shot - and no arrow spent, 2026-11-30)
		end
		s.lastShot = now
		addArrows(player, -1)
		local charge = math.clamp((now - drawAt - DRAW_START) / DRAW_FULL, 0, 1)
		local dir = a1.Unit
		local pos = head.Position + dir * 1.5
		local vel = dir * (SPEED_MIN + (SPEED_MAX - SPEED_MIN) * charge)
		nextId += 1
		local f = { id = nextId, owner = player, pos = pos, vel = vel, age = 0, charge = charge, tipAt = head.Position }
		table.insert(flying, f)
		bowEvent:FireAllClients("fired", f.id, pos, vel, player.UserId, token, charge)
	end
end)

-- ---- animals: they move on each player's screen only (their brains are client scripts), so the server's copies
-- stand still where they spawned - the server's arrows pass through them, and the shooter's screen reports a hit
local animals = {}
-- (a CFrame's turn is a real one: a NaN / garbage rotation from a cheat's client, with a good position, still made the
-- body - and every arrow on it - vanish, 2026-11-30)
local function goodRot(cf)
	local l, u = cf.LookVector, cf.UpVector
	return math.abs(l.Magnitude - 1) < 0.01 and math.abs(u.Magnitude - 1) < 0.01 and math.abs(l:Dot(u)) < 0.01
end
local function isAnimal(m)
	return m:IsA("Model") and (m.Name:sub(1, 4) == "SKM_" or m:FindFirstChild("Hit") ~= nil)
end
local function refreshAnimals()
	table.clear(animals)
	for _, m in ipairs(workspace:GetChildren()) do
		if isAnimal(m) then
			table.insert(animals, m)
		end
	end
end
refreshAnimals()
task.spawn(function()
	while true do
		task.wait(10)
		refreshAnimals()
	end
end)

-- "animalHit": (arrow id, the animal, the part hit, where the arrow sits on that part). Everyone is told, and each
-- screen sticks the arrow into that animal there (welded, so it moves with it) for IN_BODY_TIME.
-- arrows in each animal (by its AnimalId): when it dies its body lists them (attribute "ArrowIds" = "12,15") and each
-- can be picked up on its own. The arrows themselves - and their E prompts - are on every screen (BowClient, on the
-- body's bones); "takeArrow" here gives one back if it's still in that body and the player is close.
local arrowsIn = {} -- [AnimalId] = { { id = arrow id, t = when it went in, part / rel / boneName / boneRel = where } }
-- (where each arrow in a body is - for a screen that starts later, "arrowSync")
local corpseArrows = setmetatable({}, { __mode = "k" }) -- [body] = { [arrow id] = { part, rel, boneName, boneRel } }
-- (the body goes after its time: the arrows still in it drop to the ground under it, still pickable - they vanished
-- with it, 2026-11-30)
-- (where each body lies, kept while it's there: by the time it's being destroyed its parts are already gone - its box
-- read (0, 0, 0) and the arrows went to the middle of the map)
local corpseBox = setmetatable({}, { __mode = "k" })
local function rememberBox(corpse)
	local ok, cf, size = pcall(corpse.GetBoundingBox, corpse)
	if ok and size.Magnitude > 0.01 then
		corpseBox[corpse] = { cf, size }
	end
end
local function dropCorpseArrows(corpse)
	local list = corpse:GetAttribute("ArrowIds")
	local box = corpseBox[corpse]
	if typeof(list) ~= "string" or #list == 0 or not box then
		return
	end
	local cf, size = box[1], box[2]
	local r = math.max(0.5, math.min(size.X, size.Z) * 0.3)
	for _ in list:gmatch("%d+") do
		local turn = math.random() * math.pi * 2
		local hit = groundBelow(cf.Position + Vector3.new(math.cos(turn), 0, math.sin(turn)) * r * math.random())
		if hit then
			stick(flatOn(hit), nil, false)
		end
	end
end
local function onCorpse(corpse)
	corpse.Destroying:Connect(function()
		dropCorpseArrows(corpse)
	end)
	rememberBox(corpse)
	corpse:GetAttributeChangedSignal("ArrowIds"):Connect(function()
		rememberBox(corpse)
	end)
	local id = corpse:GetAttribute("AnimalId")
	local list = id and arrowsIn[id]
	if not list then
		return
	end
	arrowsIn[id] = nil
	local ids = {}
	local info = corpseArrows[corpse] or {}
	corpseArrows[corpse] = info
	-- (all of them - they no longer drop out of a living animal after 60 s, 2026-11-30)
	for _, a in ipairs(list) do
		table.insert(ids, tostring(a.id))
		info[tostring(a.id)] = { rel = a.rel, boneName = a.boneName, boneRel = a.boneRel }
	end
	if #ids > 0 then
		local had = corpse:GetAttribute("ArrowIds")
		corpse:SetAttribute("ArrowIds", (typeof(had) == "string" and #had > 0 and (had .. ",") or "") .. table.concat(ids, ","))
	end
end
-- (a list left behind - an animal that went without a body, a fish caught on a spear: cleared after a while)
task.spawn(function()
	while true do
		task.wait(60)
		for id, list in pairs(arrowsIn) do
			local keep = false
			for _, a in ipairs(list) do
				if (a.part and a.part:IsDescendantOf(workspace)) or os.clock() - a.t < 30 then
					keep = true
					break
				end
			end
			if not keep then
				arrowsIn[id] = nil
			end
		end
	end
end)
task.spawn(function()
	local corpses = workspace:WaitForChild("AnimalCorpses", 60)
	if corpses then
		corpses.ChildAdded:Connect(function(c)
			task.defer(onCorpse, c)
		end)
	end
end)
-- "takeArrowLive" (animal, arrow id, where it is on the taker's screen): one arrow out of a LIVING animal (2026-11-27) -
-- still listed in that animal, the taker next to it (animals move on screens only: where the taker's screen has it,
-- not too far from that animal)
bowEvent.OnServerEvent:Connect(function(player, action, animal, arrowId, at)
	if action ~= "takeArrowLive" or not state[player] or typeof(animal) ~= "Instance" or typeof(arrowId) ~= "number" or typeof(at) ~= "Vector3" then
		return
	end
	if animal.Parent ~= workspace or not isAnimal(animal) then
		return
	end
	local list = arrowsIn[animal:GetAttribute("AnimalId")]
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local body = animal:FindFirstChildWhichIsA("BasePart")
	-- (no check against the server's own copy of the body: it stays at the animal's spawn while every screen has it
	-- wherever it ran - an animal scared off a few times was more than 400 away from it, and its arrows couldn't be
	-- taken, 2026-11-30)
	if not (list and root and body) or not ((root.Position - at).Magnitude <= 16) then
		return
	end
	for i, a in ipairs(list) do
		if a.id == arrowId then
			if addArrows(player, 1) then
				table.remove(list, i)
				bowEvent:FireAllClients("arrowTaken", arrowId)
			end
			return
		end
	end
end)

-- "takeArrow" (body, arrow id): one arrow out of a body
bowEvent.OnServerEvent:Connect(function(player, action, corpse, arrowId)
	if action ~= "takeArrow" or not state[player] or typeof(corpse) ~= "Instance" or typeof(arrowId) ~= "number" then
		return
	end
	local folder = workspace:FindFirstChild("AnimalCorpses")
	local list = folder and corpse.Parent == folder and corpse:GetAttribute("ArrowIds")
	if typeof(list) ~= "string" then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local at = corpse:FindFirstChildWhichIsA("BasePart", true)
	-- (from the body's middle: half its size + reach - a whale's flukes are 30+ studs from it, 2026-11-30)
	local bbCF, bbSize = corpse:GetBoundingBox()
	if not root or not at or not ((root.Position - bbCF.Position).Magnitude <= bbSize.Magnitude * 0.5 + 12) then
		return
	end
	local left, found = {}, false
	for x in list:gmatch("%d+") do
		if not found and tonumber(x) == arrowId then
			found = true
		else
			table.insert(left, x)
		end
	end
	if found and addArrows(player, 1) then
		corpse:SetAttribute("ArrowIds", table.concat(left, ","))
	end
end)

-- "arrowSync": a screen that has just started (joined late / rejoined) gets the arrows already in living animals and
-- bodies, so it shows them and they can be picked up there too (they were only on screens that saw them go in,
-- 2026-11-30). Once per player.
local synced = setmetatable({}, { __mode = "k" })
bowEvent.OnServerEvent:Connect(function(player, action)
	if action ~= "arrowSync" or synced[player] then
		return
	end
	synced[player] = true
	for _, list in pairs(arrowsIn) do
		for _, a in ipairs(list) do
			if a.part and a.part:IsDescendantOf(workspace) and typeof(a.rel) == "CFrame" then
				bowEvent:FireClient(player, "stuckAnimal", a.id, a.part, a.rel, a.boneName, a.boneRel)
			end
		end
	end
	local folder = workspace:FindFirstChild("AnimalCorpses")
	for _, c in ipairs(folder and folder:GetChildren() or {}) do
		local list = c:GetAttribute("ArrowIds")
		local info = corpseArrows[c]
		if typeof(list) == "string" and info then
			local holder
			for _, p in ipairs(c:GetChildren()) do
				if p:IsA("BasePart") and p:FindFirstChildWhichIsA("Bone", true) then
					holder = p
					break
				end
			end
			holder = holder or c:FindFirstChildWhichIsA("BasePart")
			for x in list:gmatch("%d+") do
				local e = info[x]
				local part = e and ((e.part and e.part:IsDescendantOf(c)) and e.part or holder)
				if part and typeof(e.rel) == "CFrame" then
					bowEvent:FireClient(player, "stuckCorpse", tonumber(x), c, part, e.rel, e.boneName, e.boneRel)
				end
			end
		end
	end
end)

-- an arrow into a dead body (2026-11-25): no damage, no reaction - it goes on the body's list of arrows (ArrowIds, so
-- it can be picked up) and every screen sticks it on the bone it went in at. (The body's collision is its standing
-- pose, not how it lies, so the server's own flight passes bodies; the shooter's screen, which sees the real pose
-- through its mesh hitboxes, reports the hit.)
local function arrowInCorpse(player, id, corpse, part, rel, bodyCFrame, charge, boneName, boneRel)
	corpseArrows[corpse] = corpseArrows[corpse] or {}
	corpseArrows[corpse][tostring(id)] = { part = part, rel = rel, boneName = boneName, boneRel = boneRel }
	local list = corpse:GetAttribute("ArrowIds")
	corpse:SetAttribute("ArrowIds", (typeof(list) == "string" and #list > 0 and (list .. ",") or "") .. tostring(id))
	bowEvent:FireAllClients("stuckCorpse", id, corpse, part, rel, boneName, boneRel)
end

-- (the animal reacts, takes the arrow's damage - AnimalHealth, which may kill it - and the arrow shows in it)
-- (kind "stab": the spear's thrust - its own damage, nothing left in the body)
local function arrowInAnimal(player, id, model, part, rel, bodyCFrame, charge, boneName, boneRel, kind)
	local animalId = model:GetAttribute("AnimalId")
	if animalId and kind == nil then
		arrowsIn[animalId] = arrowsIn[animalId] or {}
		table.insert(arrowsIn[animalId], { id = id, t = os.clock(), part = part, rel = rel, boneName = boneName, boneRel = boneRel })
	end
	-- a head shot (the arrow went in at a head / jaw / eye / ear ... bone): a small / medium animal - or a big one
	-- this shot finishes - is dead on the spot, cleanly (no hit reaction, no cry); a big one otherwise just takes more
	local bone = typeof(boneName) == "string" and boneName:lower() or ""
	if kind == "punch" or bone ~= "" and not model:FindFirstChild(boneName, true) then
		bone = "" -- (no such bone on this animal: a made-up name - no head shot)
	end
	local headshot = false
	for _, w in ipairs({ "head", "jaw", "eye", "%f[%a]ear", "horn", "nose", "mouth", "tongue", "beak", "skull", "antler" }) do
		if bone:find(w) then
			headshot = true
			break
		end
	end
	local damage = kind == "stab" and STAB_DAMAGE * (charge > 0 and charge or 1)
		or kind == "slash" and SLASH_DAMAGE * (charge > 0 and charge or 1) -- (the sword)
		or kind == "punch" and 8 * charge
		or kind == "throw" and Spear.DAMAGE * charge -- (charge: SpearThrow.damageFactor - its speed at the hit)
		or DAMAGE_MIN + (DAMAGE_MAX - DAMAGE_MIN) * charge
	local cleanKill = false
	if headshot then
		local health = model:GetAttribute("Health") or 0
		if (model:GetAttribute("MaxHealth") or 0) <= HEADSHOT_KILL_MAX then
			cleanKill, damage = true, math.huge
		else
			damage *= HEAD_MULT
			cleanKill = damage >= health
		end
	end
	local zone = headshot and "head" or zoneOf(bone)
	if zone == "vital" then
		damage *= VITAL_MULT
	elseif zone == "leg" then
		damage *= LEG_MULT
	end
	if zone == "leg" and not cleanKill then
		local now = workspace:GetServerTimeNow()
		local active = (model:GetAttribute("LimpUntil") or 0) > now
		model:SetAttribute("LimpLevel", active and math.min((model:GetAttribute("LimpLevel") or 1) + 1, 3) or 1)
		model:SetAttribute("LimpUntil", now + LIMP_TIME)
	end
	if not cleanKill then
		local hit = model:FindFirstChild("Hit")
		if hit and hit:IsA("BindableEvent") then
			hit:Fire(player)
		else
			-- (animals without a Hit event - goat, fish, octopus: the mark the small animals' scripts read)
			model:SetAttribute("HitBy", player.UserId)
			model:SetAttribute("HitAt", workspace:GetServerTimeNow())
		end
	end
	if kind == nil then
		bowEvent:FireAllClients("stuckAnimal", id, part, rel, boneName, boneRel)
	end
	local damageEvent = game:GetService("ServerStorage"):FindFirstChild("AnimalDamage")
	if damageEvent then
		-- (which way the arrow pushed it: from the shooter to the animal - a sleeping body gets a small knock)
		local head = player.Character and player.Character:FindFirstChild("Head")
		local push = head and (bodyCFrame.Position - head.Position) or Vector3.zero
		push = Vector3.new(push.X, 0, push.Z)
		damageEvent:Fire(model, damage, player, bodyCFrame, cleanKill, push.Magnitude > 0.01 and push.Unit or nil)
	end
end

bowEvent.OnServerEvent:Connect(function(player, action, id, model, part, rel, bodyCFrame, boneName, boneRel)
	if action ~= "animalHit" or typeof(model) ~= "Instance" then
		return
	end
	-- (a living animal, or a dead body)
	local corpses = workspace:FindFirstChild("AnimalCorpses")
	local isCorpse = corpses ~= nil and model.Parent == corpses and model:IsA("Model")
	if not isCorpse and (model.Parent ~= workspace or not isAnimal(model)) then
		return
	end
	if not isCorpse and (model:GetAttribute("Health") or 1) <= 0 then
		return -- (dying: its body takes the arrows once it's down - this one stays where it landed, to be picked up)
	end
	local hitFn = isCorpse and arrowInCorpse or arrowInAnimal
	-- (the bone it went in at, so it moves with the neck / legs on every screen - optional)
	if typeof(boneName) ~= "string" or #boneName > 64 or typeof(boneRel) ~= "CFrame" or not (boneRel.Position.Magnitude <= 30) or not goodRot(boneRel) then
		boneName, boneRel = nil, nil
	end
	if typeof(part) ~= "Instance" or not part:IsA("BasePart") or not part:IsDescendantOf(model) then
		return
	end
	if typeof(rel) ~= "CFrame" or not (rel.Position.Magnitude <= 30) or typeof(bodyCFrame) ~= "CFrame"
		or not (bodyCFrame.Position.Magnitude < 1e6) or not goodRot(rel) or not goodRot(bodyCFrame) then
		return -- (NaN / far-off values compare false with everything: only real ones pass)
	end
	-- (the body has to be near this arrow: where it flies now, or where it just landed)
	local near = 70 + rel.Position.Magnitude
	-- (only for this player's own arrow, still flying)
	for i, f in ipairs(flying) do
		if f.id == id and f.owner == player then
			if not ((bodyCFrame.Position - f.pos).Magnitude <= near) then
				return
			end
			table.remove(flying, i)
			if f.spear then
				spearAnimalHit(player, f, model, part, rel, bodyCFrame, boneName, boneRel, isCorpse)
				return
			end
			hitFn(player, f.id, model, part, rel, bodyCFrame, f.charge, boneName, boneRel)
			bowEvent:FireAllClients("landed", f.id, nil)
			return
		end
	end
	-- (already landed here a moment ago: take it out of the ground and put it in the animal)
	local r = recent[id]
	if r and r.owner == player and os.clock() - r.t < 1.5 and (bodyCFrame.Position - r.pos).Magnitude < near then
		recent[id] = nil
		if r.spear then
			-- (a spear: out of the ground and into the animal)
			spearAnimalHit(player, r.spear, model, part, rel, bodyCFrame, boneName, boneRel, isCorpse)
			return
		end
		-- (not if it already went into someone, or was picked up off the ground meanwhile: one arrow, one hit)
		if r.hitHumanoid or (r.stuck and not r.stuck.Parent) then
			return
		end
		if r.stuck then
			r.stuck:Destroy()
		end
		hitFn(player, id, model, part, rel, bodyCFrame, r.charge, boneName, boneRel)
	end
end)

-- ---- the thrown spear (Q - ToolViewModelClient throws, BowClient draws the flight on every screen)
local thrownFolder = workspace:FindFirstChild("ThrownSpears")
if not thrownFolder then
	thrownFolder = Instance.new("Folder")
	thrownFolder.Name = "ThrownSpears"
	thrownFolder.Parent = workspace
end
local heldTools = ServerStorage:FindFirstChild("ThrownSpearTools") -- (the thrown spears' Tools, until picked up)
if not heldTools then
	heldTools = Instance.new("Folder")
	heldTools.Name = "ThrownSpearTools"
	heldTools.Parent = ServerStorage
end
-- (a fish can be caught once: two players spearing it at the same instant - only the first gets it)
local caughtFish = setmetatable({}, { __mode = "k" })
local spears = {} -- [id] = { id, owner, tool, template (its mesh), model, part, inBody, inAnimal, hasFish, fishName, fishMesh }

-- the spear of that kind (its tool's name - the Stone / Iron Spear) a player has (in hand or in the backpack)
local function spearToolOf(player, name)
	for _, container in ipairs({ player.Character, player:FindFirstChildOfClass("Backpack") }) do
		for _, t in ipairs(container and container:GetChildren() or {}) do
			if t:IsA("Tool") and SPEARS[t:GetAttribute("ViewModel")] and not t:GetAttribute("Thrown") and t.Name == (name or t.Name) then
				return t
			end
		end
	end
end
-- (the tool's parts hidden at the throw - the spear is flying - and shown again when it's given back)
local function showTool(tool, shown)
	for _, p in ipairs(tool:GetDescendants()) do
		if p:IsA("BasePart") then
			if shown then
				local t = p:GetAttribute("ThrowTransparency")
				if t ~= nil then
					p.Transparency = t
					p:SetAttribute("ThrowTransparency", nil)
				end
			elseif p:GetAttribute("ThrowTransparency") == nil then
				p:SetAttribute("ThrowTransparency", p.Transparency)
				p.Transparency = 1
			end
		end
	end
end

local function forget(e)
	if spears[e.id] == e then
		spears[e.id] = nil
	end
	if e.model then
		e.model:Destroy()
		e.model = nil
	end
end
-- the spear to a player's backpack (the same Tool; a fresh one if it was lost with its thrower's body) + a fish on it
local function giveBack(e, player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return false
	end
	forget(e)
	local tool = e.tool
	if not (tool and tool.Parent) then
		local starter = game:GetService("StarterPack"):FindFirstChild(e.toolName or "Stone Spear")
		tool = starter and starter:Clone()
	end
	if tool then
		tool:SetAttribute("Thrown", nil)
		showTool(tool, true)
		tool.Parent = backpack
	end
	if e.hasFish then
		addFish(player, 1, fishKey(e.fishName), e.fishName)
	end
	return true
end
-- nobody picked it up / it flew off the world: back to its thrower - unless they have another spear by now (respawned)
local function returnToOwner(e)
	local owner = e.owner
	if owner and owner.Parent and not spearToolOf(owner, e.toolName) and giveBack(e, owner) then
		return
	end
	forget(e)
	if e.hasFish and owner and owner.Parent then
		addFish(owner, 1, fishKey(e.fishName), e.fishName)
	end
	if e.tool and e.tool.Parent == heldTools then
		e.tool:Destroy()
	end
end
local function pickUp(e, player)
	if spears[e.id] ~= e or not state[player] then
		return
	end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	if spearToolOf(player, e.toolName) then
		bowEvent:FireClient(player, "hint", "You already have a spear")
		return
	end
	giveBack(e, player)
end

-- the spear in the world: a Model (the spear, and a fish on it) - Attributes SpearId, and for its fall onto the
-- ground FallFrom / FallTime / FallAt / FallWater (every screen draws the fall; the server has it lying from the start)
local function spearModel(e, cf, fall)
	local model = Instance.new("Model")
	model.Name = "ThrownSpear"
	model:SetAttribute("SpearId", e.id)
	local part = e.template:Clone()
	part.Name = "Spear"
	part.CFrame = cf
	part.Parent = model
	model.PrimaryPart = part
	if e.hasFish and e.fishMesh then
		-- (the fish run through just behind the stone head, across the shaft, lying on its side: its length (mesh X)
		-- across, its flat side (mesh Z) along the spear's thin side - up when the spear lies on the ground)
		local a = Spear.axis(part)
		local across = Vector3.xAxis:Cross(a).Unit
		local fish = e.fishMesh:Clone()
		fish.Name = "Fish"
		fish.CFrame = cf * CFrame.fromMatrix(a * 1.4, across, Vector3.xAxis:Cross(across))
		fish.Parent = model
	end
	if fall then
		model:SetAttribute("FallFrom", fall.from)
		model:SetAttribute("FallTime", fall.time)
		model:SetAttribute("FallAt", workspace:GetServerTimeNow())
		model:SetAttribute("FallWater", fall.water)
	end
	e.model, e.part = model, part
	model.Parent = thrownFolder
	return model
end
-- its E prompt, and the clock back to its thrower
local function lying(e)
	if spears[e.id] ~= e or not e.part then
		return
	end
	if e.part:FindFirstChildOfClass("ProximityPrompt") then
		return -- (already pickable - in a body that has just died)
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick up"
	prompt.ObjectText = e.hasFish and ("Spear + " .. (e.fishName or "Raw Fish")) or "Spear"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = e.part
	prompt.Triggered:Connect(function(player)
		pickUp(e, player)
	end)
	local since = os.clock()
	e.since = since
	task.delay(Spear.RETURN_TIME, function()
		if spears[e.id] == e and e.since == since then
			returnToOwner(e)
		end
	end)
end

-- what a falling spear lands on: not people, zombies, animals, bodies, arrows or other spears
local restParams = RaycastParams.new()
restParams.FilterType = Enum.RaycastFilterType.Exclude
restParams.IgnoreWater = true
local function restIgnore()
	local list = { thrownFolder, stuckFolder, workspace:FindFirstChild("AnimalCorpses") }
	for _, m in ipairs(workspace:GetChildren()) do
		if m:IsA("Model") and (m.Name:sub(1, 4) == "SKM_" or m:FindFirstChild("Hit") or m:FindFirstChildOfClass("Humanoid")) then
			table.insert(list, m)
		end
	end
	return list
end
-- it falls out (of a body, of the water's grip) from `fromCF` and lies on the ground / the bottom below
local function dropFrom(e, fromCF)
	if spears[e.id] ~= e then
		return
	end
	if e.model then
		e.model:Destroy()
		e.model = nil
	end
	e.inBody, e.inAnimal = false, nil
	local a = Spear.axis(e.template)
	local along = fromCF:VectorToWorldSpace(a)
	local start = fromCF.Position
	restParams.FilterDescendantsInstances = restIgnore()
	local hit = workspace:Raycast(start + Vector3.yAxis * 0.5, Vector3.yAxis * -600, restParams)
	if not hit then
		returnToOwner(e)
		return
	end
	-- (lying flat on its blade along the ground, the way it was pointing)
	local n = hit.Normal
	local flat = along - n * along:Dot(n)
	if flat.Magnitude < 0.05 then
		flat = n:Cross(Vector3.xAxis)
		if flat.Magnitude < 0.05 then
			flat = n:Cross(Vector3.zAxis)
		end
	end
	flat = flat.Unit
	local own = CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, a, Vector3.xAxis:Cross(a))
	local rest = CFrame.fromMatrix(hit.Position + n * (e.template.Size.X / 2 + 0.03), n, flat, n:Cross(flat)) * own:Inverse()
	local water = Spear.isWater(start)
	local h = math.max(0.1, (start - rest.Position).Magnitude)
	local time = water and math.clamp(h / 5, 0.5, 6) or math.clamp(math.sqrt(2 * h / Spear.GRAVITY) * 1.3, 0.35, 1.6)
	spearModel(e, rest, { from = fromCF, time = time, water = water })
	task.delay(time, function()
		lying(e)
	end)
end

-- the spear hit something in its flight (the server's ray): a person / zombie - in them a moment; anything else - stuck
local function spearHitSomething(f, result)
	local e = spears[f.id]
	if not e then
		return
	end
	local part = result.Instance
	local dir = f.vel.Unit
	local a, half = Spear.axis(e.template)
	local tipAt = result.Position + dir * Spear.SINK
	local cf = Spear.cf(e.template, tipAt - dir * half, dir)
	local owner = f.owner
	local model = part:FindFirstAncestorOfClass("Model")
	local humanoid
	local m = model
	while m and m ~= workspace and not humanoid do
		humanoid = m:FindFirstChildOfClass("Humanoid")
		if not humanoid then
			m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model")
		end
	end
	if m == workspace then
		humanoid, m = nil, nil
	end
	local power = Spear.damageFactor(f.vel.Magnitude)
	if humanoid and not (owner.Character and m == owner.Character) and (humanoid.Health > 0 or m:GetAttribute("Ragdolled")) then
		local onHead = part.Name == "Head"
		if humanoid.Health > 0 then
			markBlow(m, f.vel, result.Position, part.Name, 10 * power)
			humanoid:TakeDamage(Spear.DAMAGE * (e.throwMul or 1) * power * (onHead and HEAD_BONUS or 1))
			if humanoid.Health > 0 and (m.Name:match("^Zombie") or game:GetService("CollectionService"):HasTag(m, "Zombie")) then
				local flat = Vector3.new(dir.X, 0, dir.Z)
				if flat.Magnitude > 0.05 then
					m:SetAttribute("StaggerDir", flat.Unit)
					m:SetAttribute("StaggerPower", power)
					m:SetAttribute("StaggerUntil", workspace:GetServerTimeNow() + STAGGER_TIME)
				end
			end
		else
			-- (a downed zombie: its body gives under it - ZombieRagdoll)
			local poke = ServerStorage:FindFirstChild("RagdollPoke")
			if poke then
				poke:Fire(m, dir, result.Position, part.Name, 10 * power)
			end
		end
		bowEvent:FireAllClients("stabbed", owner.UserId, m, part, onHead and "Head" or nil,
			part.CFrame:ToObjectSpace(CFrame.lookAt(result.Position, result.Position + dir)), false, true)
		-- (in the body - welded, it moves and falls with it. A living one: it falls out after IN_BODY s. A dead / downed
		-- one - or one that dies with it in: it stays in, picked up from there (E); out onto the ground if the body goes)
		local model2 = spearModel(e, cf, nil)
		local sp = e.part
		sp.Anchored = false
		sp.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = part, sp
		weld.Parent = sp
		e.inBody = true
		local since = os.clock()
		local function dead()
			return humanoid.Health <= 0 or m:GetAttribute("Ragdolled") == true
		end
		local stays = dead()
		-- (pickable at once, alive or dead - user 2026-11-27)
		lying(e)
		task.spawn(function()
			local last = cf
			while spears[e.id] == e and e.inBody and e.model == model2 do
				task.wait(0.1)
				if sp.Parent and weld.Parent then
					last = sp.CFrame
				end
				local gone = not part:IsDescendantOf(workspace) or not weld.Parent or not sp.Parent
				if not stays and not gone and dead() then
					stays = true -- (it died with the spear in it: it stays)
					lying(e)
				end
				if gone or (not stays and os.clock() - since >= Spear.IN_BODY) then
					dropFrom(e, last)
					break
				end
			end
		end)
		bowEvent:FireAllClients("landed", f.id, nil)
		return
	end
	-- (the ground, a tree, a rock, a wall: stuck there, point first; on something that moves, moving with it)
	spearModel(e, cf, nil)
	if not part:IsA("Terrain") and (not part.Anchored or rides(part)) then -- (rides: in a build / a raft - 2026-12-04)
		local sp = e.part
		sp.Anchored = false
		sp.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = part, sp
		weld.Parent = sp
	end
	lying(e)
	-- (its thrower's screen may yet say it went into an animal on the way - then it comes out of here and into that)
	recent[f.id] = { owner = owner, t = os.clock(), pos = result.Position, spear = f }
	task.delay(2, function()
		if recent[f.id] and recent[f.id].spear == f then
			recent[f.id] = nil
		end
	end)
	bowEvent:FireAllClients("landed", f.id, CFrame.new(result.Position)) -- (its dust where the point went in)
end

-- into an animal (its thrower's screen saw it - animals move only on screens): its damage like an arrow's by where it
-- went in; a fish is caught on it and the spear sinks with it; a dead body - it falls out beside it
spearAnimalHit = function(player, f, model, part, rel, bodyCFrame, boneName, boneRel, isCorpse)
	local e = spears[f.id]
	if not e then
		return
	end
	if e.model then
		e.model:Destroy()
		e.model = nil
	end
	local hitCF = bodyCFrame * rel
	bowEvent:FireAllClients("landed", f.id, nil)
	if isCorpse then
		dropFrom(e, hitCF)
		return
	end
	local fish = model.Name == "SKM_Fish" or model:GetAttribute("Species") == "Fish"
	if fish then
		local now = os.clock()
		if not (caughtFish[model] and now - caughtFish[model] < 5) then
			caughtFish[model] = now
			local fishName = model:GetAttribute("FishName")
			e.hasFish = true
			e.fishName = typeof(fishName) == "string" and fishName ~= "" and fishName or nil
			local mesh = model:FindFirstChild("fish") or model:FindFirstChildWhichIsA("MeshPart")
			if mesh then
				local copy = mesh:Clone()
				for _, c in ipairs(copy:GetChildren()) do
					if not (c:IsA("SurfaceAppearance") or c:IsA("Bone")) then
						c:Destroy()
					end
				end
				copy.Anchored, copy.CanCollide, copy.CanTouch, copy.CanQuery = true, false, false, false
				e.fishMesh = copy
			end
			local damageEvent = ServerStorage:FindFirstChild("AnimalDamage")
			if damageEvent then
				damageEvent:Fire(model, math.huge, player, bodyCFrame, false, nil, true)
			end
			bowEvent:FireAllClients("stabbed", player.UserId, model, part, boneName, boneRel or rel, false)
		end
		dropFrom(e, hitCF)
		return
	end
	arrowInAnimal(player, f.id, model, part, rel, bodyCFrame, Spear.damageFactor(f.vel.Magnitude) * (e.throwMul or 1), boneName, boneRel, "throw")
	-- (every screen: blood where it went in, the stab's sound, your hit marker)
	bowEvent:FireAllClients("stabbed", player.UserId, model, part, boneName, boneRel or rel, false)
	-- (in it on every screen, on that bone, until it falls out - the thrower's screen says where: "spearOut")
	e.inAnimal = { at = os.clock(), cf = hitCF }
	bowEvent:FireAllClients("spearIn", f.id, part, rel, boneName, boneRel, player.UserId)
	task.delay(Spear.IN_BODY + 3, function()
		if spears[e.id] == e and e.inAnimal then
			local cf = e.inAnimal.cf
			bowEvent:FireAllClients("spearOut", e.id)
			dropFrom(e, cf)
		end
	end)
end

-- "throw" (aim direction, token): the spear leaves the hand - flown from here like an arrow
-- "spearOut" (id, where): the thrower's screen - the spear has fallen out of that animal there
bowEvent.OnServerEvent:Connect(function(player, action, a1, a2)
	local s = state[player]
	if not s then
		return
	end
	if action == "spearTake" then
		-- (the spear out of a LIVING animal, from where it is on the taker's screen - not too far from where it went in)
		local e = spears[a1]
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not e or not e.inAnimal or not root or typeof(a2) ~= "Vector3" or not ((root.Position - a2).Magnitude <= 16) then
			return
		end
		if not ((a2 - e.inAnimal.cf.Position).Magnitude <= 15 + 45 * (os.clock() - e.inAnimal.at)) then
			return
		end
		if spearToolOf(player, e.toolName) then
			bowEvent:FireClient(player, "hint", "You already have a spear")
			return
		end
		e.inAnimal = nil
		bowEvent:FireAllClients("spearTaken", e.id)
		giveBack(e, player)
		return
	end
	if action == "spearOut" then
		local e = spears[a1]
		if not e or e.owner ~= player or not e.inAnimal or typeof(a2) ~= "CFrame" or a2.Position ~= a2.Position then
			return
		end
		local since = os.clock() - e.inAnimal.at
		local cf = a2
		-- (no further from where it went in than that animal could have run - else: there)
		if (cf.Position - e.inAnimal.cf.Position).Magnitude > 15 + 45 * since then
			cf = e.inAnimal.cf
		end
		bowEvent:FireAllClients("spearOut", e.id)
		dropFrom(e, cf)
		return
	end
	if action == "throwDraw" then
		-- (Q pressed with the spear: the charge is timed from here)
		if holdingSpear(player) then
			s.throwAt = os.clock()
		end
		return
	end
	if action ~= "throw" then
		return
	end
	local tool = holdingSpear(player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local handle = tool and tool:FindFirstChild("Handle")
	local now = os.clock()
	if not (tool and head and handle) or now - (s.lastThrow or 0) < 0.5 or player:GetAttribute("Sleeping") then
		return
	end
	if typeof(a1) ~= "Vector3" or not (a1.Magnitude >= 0.5 and a1.Magnitude < 1e4) then
		return
	end
	s.lastThrow = now
	-- (how long it was charged - from its "throwDraw"; none: a tap)
	local charge = s.throwAt and Spear.chargeAt(now - s.throwAt) or 0
	s.throwAt = nil
	local dir = a1.Unit
	local token = typeof(a2) == "number" and a2 or 0
	-- (its mesh, for the spear in the world)
	local template = handle:Clone()
	for _, c in ipairs(template:GetChildren()) do
		if not (c:IsA("SurfaceAppearance") or c:IsA("SpecialMesh")) then
			c:Destroy()
		end
	end
	template.Anchored, template.CanCollide, template.CanTouch, template.CanQuery, template.Massless = true, false, false, false, true
	template.Transparency = 0
	-- (the spear has left the hand: the tool is hidden, and taken once the throw is over on the thrower's screen)
	tool:SetAttribute("Thrown", true)
	showTool(tool, false)
	task.delay(0.9, function()
		-- (unless it has already come back - picked up / returned in that moment)
		if tool.Parent and tool.Parent ~= heldTools and tool:GetAttribute("Thrown") then
			tool.Parent = heldTools
		end
	end)
	local wet = Spear.isWater(head.Position)
	local speed = Spear.speedFor(charge) * (wet and Spear.WATER_SPEED or 1)
	local _, half = Spear.axis(template)
	local pos = head.Position + dir * Spear.START
	nextId += 1
	local fl = { id = nextId, owner = player, pos = pos, vel = dir * speed, age = 0, charge = 1, spear = true, tip = half,
		tipAt = head.Position }
	local kind = SPEARS[tool:GetAttribute("ViewModel")]
	spears[fl.id] = { id = fl.id, owner = player, tool = tool, toolName = tool.Name, template = template, throwMul = kind and kind.throw or 1 }
	table.insert(flying, fl)
	bowEvent:FireAllClients("fired", fl.id, pos, fl.vel, player.UserId, token, charge, "spear", tool.Name)
end)

-- ---- flight
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.IgnoreWater = true
RunService.Heartbeat:Connect(function(dt)
	if #flying == 0 then
		return
	end
	for i = #flying, 1, -1 do
		local f = flying[i]
		local ignore = { stuckFolder, thrownFolder, workspace:FindFirstChild("AnimalCorpses"), table.unpack(animals) }
		if f.owner.Character then
			table.insert(ignore, f.owner.Character)
		end
		params.FilterDescendantsInstances = ignore
		local vel, wet
		if f.spear then
			vel, wet = Spear.step(f.pos, f.vel, dt) -- (a spear: plain gravity; in water dragged to a stop)
		else
			vel = f.vel - Vector3.yAxis * gravityAt(f.age, f.charge) * dt
		end
		local step = (f.vel + vel) * 0.5 * dt
		-- (the ray runs from the tip, so it sticks tip-first)
		-- (from where last frame's ray ended to where the tip is now: as an arrow noses over its tip swings down a little
		-- each frame - starting at this frame's tip left a gap a flat shot could slip under the ground through)
		local tipLen = f.tip or TIP
		local from = f.tipAt or f.pos + f.vel.Unit * tipLen
		local seg = f.pos + step + vel.Unit * tipLen - from
		local result = workspace:Raycast(from, seg, params)
		local deployables = workspace:FindFirstChild("Deployables")
		while result and deployables and result.Instance.Transparency >= 0.95 and not result.Instance.CanCollide and result.Instance:IsDescendantOf(deployables) do
			table.insert(ignore, result.Instance)
			params.FilterDescendantsInstances = ignore
			result = workspace:Raycast(from, seg, params)
		end
		f.vel = vel
		f.age += dt
		if result then
			table.remove(flying, i)
			if f.spear then
				spearHitSomething(f, result)
			else
				hitSomething(f, result)
			end
		elseif f.spear and (wet and vel.Magnitude < Spear.STOP_SPEED) then
			-- (the water has stopped it: it sinks to the bottom)
			table.remove(flying, i)
			bowEvent:FireAllClients("landed", f.id, nil)
			local e = spears[f.id]
			if e then
				dropFrom(e, Spear.cf(e.template, f.pos, f.vel.Magnitude > 0.01 and f.vel or Vector3.new(0, 0, -1)))
			end
		elseif f.spear and (f.age > Spear.FLY_TIME or f.pos.Y < -500) then
			-- (off the world: back to its thrower)
			table.remove(flying, i)
			bowEvent:FireAllClients("landed", f.id, nil)
			local e = spears[f.id]
			if e then
				returnToOwner(e)
			end
		elseif f.age > FLY_TIME or f.pos.Y < -500 then
			table.remove(flying, i)
			bowEvent:FireAllClients("landed", f.id, nil)
			recent[f.id] = { owner = f.owner, t = os.clock(), pos = f.pos, charge = f.charge }
			task.delay(2, function()
				recent[f.id] = nil
			end)
		else
			f.pos += step
			f.tipAt = from + seg
		end
	end
end)

-- ---- the spear's thrust: "stab" (aim direction, [the animal, its body part, where that body was, the bone the point
-- went in at, where on that bone, where on the body]) - checked: holding the spear, not too fast, the point within reach
local CollectionService = game:GetService("CollectionService")
local function isZombie(m)
	return m.Name:match("^Zombie") ~= nil or CollectionService:HasTag(m, "Zombie")
end
-- (a fish can be caught once - caughtFish, with the thrown spear above)
-- the same for the sword's "slash" (2026-11-27): its own damage / reach / gap; a fish isn't caught on it - it's cut
-- (and the bare fists' "punch" (2026-12-06): nothing in hand, alive, not swimming; zombies / NPCs only - along the aim from
-- the head (any model the client names is ignored); blunt - never a head off; the club's thud on the body, no blood)
local FIST = { damage = 8, zombieHits = 10, blunt = true, sound = "punch" }
local NPC_SLACK = 6 -- (studs past the reach a zombie the swinger's screen hit may be here - see npcHit)
local function holdingFists(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 and not character:FindFirstChildOfClass("Tool") and not character:GetAttribute("HeldItem")
		and humanoid:GetState() ~= Enum.HumanoidStateType.Swimming then
		return character
	end
	return nil
end
local MELEE = {
	stab = { holding = holdingSpear, gap = STAB_GAP, reach = STAB_REACH, damage = STAB_DAMAGE, last = "lastStab", catches = true },
	slash = { holding = holdingSword, gap = SLASH_GAP, reach = SLASH_REACH, damage = SLASH_DAMAGE, last = "lastSlash" },
	punch = { holding = holdingFists, gap = 0.3, reach = 5, damage = FIST.damage, last = "lastPunch" },
}
bowEvent.OnServerEvent:Connect(function(player, action, dir, model, part, bodyCFrame, boneName, boneRel, hitRel, finisher)
	local W = MELEE[action]
	if not W then
		return
	end
	local s = state[player]
	local now = os.clock()
	local tool = W.holding(player)
	local own = tool and action == "slash" and SWORDS[tool:GetAttribute("ViewModel")] -- (a sword's own gap - the knife)
	if not s or now - (s[W.last] or 0) < (own and own.gap or W.gap) or not tool or player:GetAttribute("Sleeping") then
		return
	end
	local head = player.Character:FindFirstChild("Head")
	if not head or typeof(dir) ~= "Vector3" or not (dir.Magnitude >= 0.5 and dir.Magnitude < 1e4) then
		return
	end
	-- (2026-12-06, user: "make the fighting not ping based ... if someone hits late the zombie gets hit, dmg registers like
	-- 2 seconds") a zombie / NPC the swinger's screen hit is taken as that screen names it - that screen showed the hit
	-- the moment it landed (ToolViewModelClient's MeleeLocalHit) - when it's within reach of the head here, plus
	-- NPC_SLACK (both have moved on since that screen saw them), with nothing solid in between. Too far / behind a
	-- wall: the server looks along the aim itself, as before
	local npcHit
	if typeof(model) == "Instance" and model ~= workspace and typeof(part) == "Instance" and part:IsA("BasePart")
		and part:IsDescendantOf(model) and not isAnimal(model) and model:FindFirstChildOfClass("Humanoid")
		and not Players:GetPlayerFromCharacter(model) and typeof(hitRel) == "CFrame" and hitRel.Position.Magnitude < 30 then
		local at = (part.CFrame * hitRel).Position
		if (at - head.Position).Magnitude <= W.reach + NPC_SLACK then
			local lp = RaycastParams.new()
			lp.FilterType = Enum.RaycastFilterType.Exclude
			lp.IgnoreWater = true
			lp.FilterDescendantsInstances = { player.Character, model, stuckFolder, workspace:FindFirstChild("AnimalCorpses"), table.unpack(animals) }
			local wall = workspace:Raycast(head.Position, at - head.Position, lp)
			local wm = wall and wall.Instance:FindFirstAncestorOfClass("Model")
			if not wall or (wm and wm ~= workspace and wm:FindFirstChildOfClass("Humanoid")) then
				npcHit = { Instance = part, Position = at }
			end
		end
		model = nil
	end
	-- (which weapon: its damage, and how many hits bring a zombie down)
	local kit = action == "punch" and FIST or (action == "slash" and SWORDS or SPEARS)[tool:GetAttribute("ViewModel")]
	local damage = kit and kit.damage or W.damage
	local zombieHits = kit and kit.zombieHits or (action == "stab" and SPEAR_ZOMBIE_HITS) or nil
	local hitSound = kit and kit.sound or action -- (what every screen hears on the body: the axes their "chop")
	-- (the sword's combo, counted here: a slash within 2.2 s of the last one goes on the chain (the finisher's blade
	-- lands later in its swing); the finisher - x1.5, and a zombie's head off - only on a real 3rd)
	if action == "slash" then
		s.slashChain = (now - (s.lastSlash or 0) <= 2.2) and (s.slashChain or 0) + 1 or 1
		finisher = finisher == true and s.slashChain >= 3
		if finisher then
			s.slashChain = 0
		end
	else
		finisher = false
	end
	s[W.last] = now
	dir = dir.Unit
	local power = finisher and 1.5 or 1 -- (every thrust full strength - no stamina; the sword's finisher harder)
	if typeof(boneName) ~= "string" or #boneName > 64 or typeof(boneRel) ~= "CFrame" or not (boneRel.Position.Magnitude <= 30) or not goodRot(boneRel) then
		boneName, boneRel = nil, nil
	end
	if typeof(model) == "Instance" and typeof(part) == "Instance" and part:IsA("BasePart") and part:IsDescendantOf(model)
		and typeof(bodyCFrame) == "CFrame" and typeof(hitRel) == "CFrame" and hitRel.Position.Magnitude < 30 then
		local corpses = workspace:FindFirstChild("AnimalCorpses")
		local dead = corpses ~= nil and model.Parent == corpses
		local alive = model.Parent == workspace and isAnimal(model) and (model:GetAttribute("Health") or 1) > 0
		-- (the point within reach of the thruster - a little slack for lag)
		if (dead or alive) and ((bodyCFrame * hitRel).Position - head.Position).Magnitude <= W.reach + 3 then
			local fish = W.catches and alive and (model.Name == "SKM_Fish" or model:GetAttribute("Species") == "Fish")
			if fish and caughtFish[model] and now - caughtFish[model] < 5 then
				return -- (already caught this instant by someone else)
			end
			if fish then
				caughtFish[model] = now
				-- (spearfishing: run through, it's caught - on the spear (the thruster's screen shows it), then in the bag;
				-- no body left in the water - AnimalHealth's "caught")
				-- (which kind: its FishName - Clownfish, Blue Tang... - or a plain fish)
				local fishName = model:GetAttribute("FishName")
				fishName = typeof(fishName) == "string" and fishName ~= "" and fishName or nil
				local damageEvent = game:GetService("ServerStorage"):FindFirstChild("AnimalDamage")
				if damageEvent then
					damageEvent:Fire(model, math.huge, player, bodyCFrame, false, nil, true)
				end
				bowEvent:FireClient(player, "caught", model)
				-- (in the bag once it's off the spear - the thruster's screen shows it there for 1.4 s)
				task.delay(1.4, function()
					if player.Parent then
						addFish(player, 1, fishKey(fishName), fishName)
					end
				end)
			elseif alive then
				arrowInAnimal(player, 0, model, part, hitRel, bodyCFrame, power * damage / W.damage, boneName, boneRel, action)
			end
			-- (every screen: blood where it went in - on that bone of the animal there)
			bowEvent:FireAllClients("stabbed", player.UserId, model, part, boneName, boneRel or hitRel, dead, false, hitSound)
		end
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character, stuckFolder, workspace:FindFirstChild("AnimalCorpses"), table.unpack(animals) }
	local hit = npcHit or workspace:Spherecast(head.Position, 0.6, dir * W.reach, params)
	if hit and not npcHit then
		-- (nothing in the way between the head and what it hit - not through a wall it starts touching)
		local hm = hit.Instance:FindFirstAncestorOfClass("Model")
		local los = workspace:Raycast(head.Position, hit.Position - head.Position, params)
		if los and not (hm and hm ~= workspace and los.Instance:IsDescendantOf(hm)) and los.Instance ~= hit.Instance then
			hit = nil
		end
	end
	local m = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	local humanoid = m and m ~= workspace and m:FindFirstChildOfClass("Humanoid")
	if (action == "slash" or action == "punch") and hit and not humanoid then
		local mineHit = game:GetService("ServerStorage"):FindFirstChild("MineHit")
		if mineHit then
			mineHit:Fire(player, hit.Instance, action == "punch" and "Fists" or tool:GetAttribute("ViewModel"))
		end
	end
	-- (the sword's finisher on a zombie, standing or down: its head comes off - ZombieRagdoll's ZombieBehead - the body
	-- falls, the head flies and falls; blood bursts from the neck)
	-- (what this blow does to it: a zombie - its health / the weapon's hits, head or not; anyone else - the damage, more
	-- on the head)
	local onHead = hit and hit.Instance.Name == "Head"
	local dealt = humanoid and (isZombie(m) and zombieHits and humanoid.MaxHealth / zombieHits * 1.001 * power
		or damage * power * (onHead and HEAD_BONUS or 1)) or 0
	local behead = game:GetService("ServerStorage"):FindFirstChild("ZombieBehead")
	-- (the head comes off only when the finisher kills - or it is down already; a sword with beheadOnKill: any hit
	-- of it that kills)
	if not (kit and kit.blunt) and (finisher or (kit and kit.beheadOnKill and humanoid and humanoid.Health > 0)) and humanoid and isZombie(m) and not Players:GetPlayerFromCharacter(m) and m:FindFirstChild("Head")
		and not m:GetAttribute("Beheaded") and behead and humanoid.Health - dealt <= 0 then
		local headPart = m.Head
		markBlow(m, dir, headPart.Position, "Torso", 8)
		if humanoid.Health > 0 then
			humanoid.Health = 0
		end
		behead:Fire(m, dir)
		local neck = headPart.Position - headPart.CFrame.UpVector * (headPart.Size.Y / 2)
		bowEvent:FireAllClients("stabbed", player.UserId, m, headPart, "Head",
			headPart.CFrame:ToObjectSpace(CFrame.lookAt(neck, neck + dir)), false, true, "behead")
		return
	end
	if humanoid and humanoid.Health > 0 and not Players:GetPlayerFromCharacter(m) then
		markBlow(m, dir, hit.Position, hit.Instance.Name, 8 * power)
		humanoid:TakeDamage(dealt)
		-- (a zombie still standing staggers back from it - ZombieAI: StaggerUntil / StaggerDir / StaggerPower)
		if humanoid.Health > 0 and isZombie(m) then
			local flat = Vector3.new(dir.X, 0, dir.Z)
			if flat.Magnitude > 0.05 then
				m:SetAttribute("StaggerDir", flat.Unit)
				m:SetAttribute("StaggerPower", power)
				m:SetAttribute("StaggerUntil", workspace:GetServerTimeNow() + STAGGER_TIME)
			end
		end
		bowEvent:FireAllClients("stabbed", player.UserId, m, hit.Instance, onHead and "Head" or nil,
			hit.Instance.CFrame:ToObjectSpace(CFrame.lookAt(hit.Position, hit.Position + dir)), false, true, hitSound)
	elseif humanoid and m:GetAttribute("Ragdolled") and not Players:GetPlayerFromCharacter(m) then
		-- (a downed zombie: no more damage - its body gives under the blow (ZombieRagdoll), it bleeds, you hear it)
		local poke = game:GetService("ServerStorage"):FindFirstChild("RagdollPoke")
		if poke then
			poke:Fire(m, dir, hit.Position, hit.Instance.Name, 8 * power)
		end
		bowEvent:FireAllClients("stabbed", player.UserId, m, hit.Instance, hit.Instance.Name == "Head" and "Head" or nil,
			hit.Instance.CFrame:ToObjectSpace(CFrame.lookAt(hit.Position, hit.Position + dir)), false, true, hitSound)
	end
end)
