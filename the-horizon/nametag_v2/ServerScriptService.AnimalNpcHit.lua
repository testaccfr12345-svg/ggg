-- AnimalNpcHit (ServerScriptService) - an animal's strike on a zombie / caveman (2026-12-03). The animals run on every
-- player's computer; the one nearest the animal reports its hits on zombies / cavemen (ReplicatedStorage.NpcThreats)
-- through ReplicatedStorage.AnimalHitNpc: (animal model, the zombie / caveman model, damage). Checked here: a real
-- zombie / caveman (tag "Zombie") still alive; the animal a model in the world that isn't a player or a zombie; the
-- reporter close to it; the damage capped; not too often per animal / per player.
-- (2026-12-03) a 4th value, knock = seconds down (the strikes that knock a player down), and the animal's position
-- (on the reporter's screen - the server's copy of an animal doesn't move): ServerStorage.ZombieKnock (ZombieRagdoll)
-- knocks it down along the blow for that long.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MAX_DAMAGE = 40 -- (the most one strike takes off)
local REPORTER_RANGE = 250 -- (the reporter's character within this of the zombie)
local ANIMAL_EVERY = 0.6 -- (s between two hits from one animal)
local PLAYER_EVERY = 0.12 -- (s between two reports from one player)

local remote = ReplicatedStorage:FindFirstChild("AnimalHitNpc")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "AnimalHitNpc"
	remote.Parent = ReplicatedStorage
end

local lastAnimal = setmetatable({}, { __mode = "k" })
local lastPlayer = {}
Players.PlayerRemoving:Connect(function(p)
	lastPlayer[p] = nil
end)

remote.OnServerEvent:Connect(function(player, animal, npc, damage, knock, from)
	local now = os.clock()
	if lastPlayer[player] and now - lastPlayer[player] < PLAYER_EVERY then
		return
	end
	lastPlayer[player] = now
	if typeof(animal) ~= "Instance" or typeof(npc) ~= "Instance" or type(damage) ~= "number" or damage ~= damage then
		return
	end
	if not (npc:IsA("Model") and CollectionService:HasTag(npc, "Zombie")) then
		return
	end
	if not (animal:IsA("Model") and animal:IsDescendantOf(workspace)) or CollectionService:HasTag(animal, "Zombie")
		or Players:GetPlayerFromCharacter(animal) then
		return
	end
	if lastAnimal[animal] and now - lastAnimal[animal] < ANIMAL_EVERY then
		return
	end
	local hum = npc:FindFirstChildOfClass("Humanoid")
	local root = npc:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 or npc:GetAttribute("ZState") == "dead" then
		return
	end
	local mine = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not mine or (mine.Position - root.Position).Magnitude > REPORTER_RANGE then
		return
	end
	lastAnimal[animal] = now
	hum:TakeDamage(math.clamp(damage, 0, MAX_DAMAGE))
	if type(knock) == "number" and knock == knock and knock > 0 and hum.Health > 0 then
		local ev = game:GetService("ServerStorage"):FindFirstChild("ZombieKnock")
		if ev then
			local dir = Vector3.zero
			if typeof(from) == "Vector3" and from == from and (from - root.Position).Magnitude < 40 then
				dir = root.Position - from
			end
			knock = math.clamp(knock, 0.6, 3)
			ev:Fire(npc, dir, 10 + knock * 4, knock)
		end
	end
end)
