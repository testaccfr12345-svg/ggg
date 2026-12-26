-- NpcThreats (ReplicatedStorage, ModuleScript) - the zombies and cavemen, for the animals (2026-12-03, user: "make prey
-- run from zombies, and cavemen etc.; animals attack cavemen etc."). Every model with the CollectionService tag "Zombie"
-- (zombies, and the cavemen - attribute Caveman) that's alive. The animals' scripts treat each one like a player walking
-- / running at its own speed (never crouching): prey run from them, an animal that goes for players goes for them too.
--
-- Hits: every player's computer runs its own copy of the animals, and a hit on a player is only reported by that
-- player's own computer - a zombie has none, so a hit on a zombie / caveman is reported by the computer of the player
-- nearest the animal (M.reporter) through ReplicatedStorage.AnimalHitNpc; ServerScriptService.AnimalNpcHit checks it
-- and takes the health off.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local M = {}

local cache, cacheAt = {}, -1
-- the living zombies / cavemen: { model, character (= model), root, humanoid, caveman, npc = true }
function M.list()
	local now = os.clock()
	-- (2026-12-06, lag pass: was now == cacheAt - os.clock() is never the same twice, so every animal rebuilt the list on
	-- every call; now it's built at most every 30 ms and shared)
	if now - cacheAt < 0.03 then
		return cache
	end
	cacheAt = now
	cache = {}
	for _, model in ipairs(CollectionService:GetTagged("Zombie")) do
		if model:IsA("Model") and model.Parent then
			local root = model:FindFirstChild("HumanoidRootPart")
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			if root and humanoid and humanoid.Health > 0 and model:GetAttribute("ZState") ~= "dead" then
				table.insert(cache, {
					model = model, character = model, root = root, humanoid = humanoid,
					caveman = model:GetAttribute("Caveman") == true, npc = true,
				})
			end
		end
	end
	return cache
end

-- the ones within `range` studs (flat) of pos, nearest first, each with .dist
function M.near(pos, range)
	local out = {}
	for _, e in ipairs(M.list()) do
		local d = Vector3.new(e.root.Position.X - pos.X, 0, e.root.Position.Z - pos.Z).Magnitude
		if d < range then
			table.insert(out, { model = e.model, character = e.character, root = e.root, humanoid = e.humanoid,
				caveman = e.caveman, npc = true, dist = d })
		end
	end
	table.sort(out, function(a, b)
		return a.dist < b.dist
	end)
	return out
end

-- is this model a zombie / caveman?
function M.isNpc(model)
	return typeof(model) == "Instance" and CollectionService:HasTag(model, "Zombie")
end

-- is this computer the one that reports hits on zombies / cavemen for an animal at pos? (the living player nearest it)
function M.reporter(pos)
	local me = Players.LocalPlayer
	if not me then
		return false
	end
	local best, bestD = nil, math.huge
	for _, p in ipairs(Players:GetPlayers()) do
		local char = p.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then
			local d = (root.Position - pos).Magnitude
			if d < bestD or (d == bestD and best and p.UserId < best.UserId) then
				best, bestD = p, d
			end
		end
	end
	return best == me
end

-- an animal's strike landed on a zombie / caveman: `damage` off its health (the server caps it) - only sent from the
-- reporter's computer (pos = where the animal is); knock = seconds it's knocked down for (a strike that knocks a player
-- down - nil for none, 2026-12-03)
local remote
function M.hit(animal, npcModel, damage, pos, knock)
	if not M.isNpc(npcModel) then
		return
	end
	if pos and not M.reporter(pos) then
		return
	end
	remote = remote or ReplicatedStorage:FindFirstChild("AnimalHitNpc")
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(animal, npcModel, damage, knock, pos)
	end
end

return M
