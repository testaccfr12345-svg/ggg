local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FALLBACK_RESPAWN = 300
local RESPAWN_GAP = 2

Players.CharacterAutoLoads = false

local folder = ReplicatedStorage:FindFirstChild("DeathRemotes")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "DeathRemotes"
	folder.Parent = ReplicatedStorage
end
local respawnRemote = folder:FindFirstChild("Respawn")
if not respawnRemote then
	respawnRemote = Instance.new("RemoteEvent")
	respawnRemote.Name = "Respawn"
	respawnRemote.Parent = folder
end

local lastSpawn = {}
local deadToken = {}

local function isDead(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return not (character and character.Parent and humanoid and humanoid.Health > 0)
end

local function spawn(player)
	if not player.Parent then
		return
	end
	local now = os.clock()
	if lastSpawn[player] and now - lastSpawn[player] < RESPAWN_GAP then
		return
	end
	lastSpawn[player] = now
	deadToken[player] = nil
	local ok = pcall(function()
		player:LoadCharacter()
	end)
	if not ok then
		lastSpawn[player] = nil
	end
end

local function watchCharacter(player, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	humanoid.Died:Connect(function()
		local token = {}
		deadToken[player] = token
		task.delay(FALLBACK_RESPAWN, function()
			if deadToken[player] == token and player.Character == character and isDead(player) then
				spawn(player)
			end
		end)
	end)
end

local function onPlayer(player)
	player.CharacterAdded:Connect(function(character)
		watchCharacter(player, character)
	end)
	if player.Character then
		task.spawn(watchCharacter, player, player.Character)
	else
		spawn(player)
	end
end

respawnRemote.OnServerEvent:Connect(function(player)
	if isDead(player) then
		spawn(player)
	end
end)

Players.PlayerAdded:Connect(onPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(function(player)
	lastSpawn[player] = nil
	deadToken[player] = nil
end)
