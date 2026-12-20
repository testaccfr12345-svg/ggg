local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SleepPose = require(ReplicatedStorage:WaitForChild("SleepPose"))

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

local function respawnPoint(player)
	local folder = workspace:FindFirstChild("Deployables")
	for _, m in ipairs(folder and folder:GetChildren() or {}) do
		if m:IsA("Model") and m:GetAttribute("RespawnFor") == player.UserId then
			return m
		end
	end
	return nil
end

local function markBed(player)
	local point = respawnPoint(player)
	player:SetAttribute("HasBed", point ~= nil)
	player:SetAttribute("RespawnKind", point and point:GetAttribute("Deployable") or nil)
end

local function spawn(player, atBed)
	if not player.Parent then
		return
	end
	local now = os.clock()
	if lastSpawn[player] and now - lastSpawn[player] < RESPAWN_GAP then
		return
	end
	lastSpawn[player] = now
	deadToken[player] = nil
	local point = atBed and respawnPoint(player)
	local at = point and point:GetPivot() * SleepPose.key(1, "stand", SleepPose.kind(point)).cf
	if at then
		pcall(function()
			player:RequestStreamAroundAsync(at.Position, 3)
		end)
	end
	local ok = pcall(function()
		player:LoadCharacter()
	end)
	if not ok then
		lastSpawn[player] = nil
	elseif at and player.Character then
		player.Character:PivotTo(at)
		local hook = game:GetService("ServerStorage"):FindFirstChild("SleepRespawn")
		if hook then
			hook:Fire(player, point, os.clock() - now)
		end
	end
end

local function watchCharacter(player, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	humanoid.Died:Connect(function()
		markBed(player)
		local token = {}
		deadToken[player] = token
		task.delay(FALLBACK_RESPAWN, function()
			if deadToken[player] == token and player.Character == character and isDead(player) then
				spawn(player, true)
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
		spawn(player, true)
	end
end)

task.spawn(function()
	workspace:WaitForChild("Deployables").ChildRemoved:Connect(function(m)
		local id = m:GetAttribute("RespawnFor")
		local owner = id and Players:GetPlayerByUserId(id)
		if owner then
			markBed(owner)
		end
	end)
end)

Players.PlayerAdded:Connect(onPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(function(player)
	lastSpawn[player] = nil
	deadToken[player] = nil
end)
