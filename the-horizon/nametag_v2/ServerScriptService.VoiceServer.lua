-- VoiceServer (Script, ServerScriptService) - 2026-11-25
-- Each player picks a voice when they join (VoiceChoiceClient: Masculine = J, Feminine = K). The server keeps the
-- choice (Player attribute "Voice") and plays that voice's sounds from the character's head, so others hear them:
--   hurt   - when health drops
--   death  - when the character dies
--   breath - after sprinting for a while, once the player stops
--   attack - when a punch / tool swing starts (the client asks; rate-limited here)
-- Remote: ReplicatedStorage.VoiceEvent  ("choose", "Masculine" | "Feminine")  /  ("attack")

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- the sound ids per voice (hurt / death / breathing / attack grunts)
local VOICES = {
	Masculine = {
		hurt = { 105226320181235, 118763064791428, 77424003528408 },
		death = { 119924474732554, 71294767984493 },
		breath = { 128386924980144 },
		attack = { 91844618077637, 118402994526866 },
	},
	Feminine = {
		hurt = { 107673382227155, 132607813152999, 105283472105680 },
		death = { 128568538393466, 90698120697948 },
		breath = { 130034043830008 },
		attack = { 125926253058600, 121004590845402 },
	},
}
local VOLUME = { hurt = 0.8, death = 0.9, breath = 0.55, attack = 0.7 }
-- how long each kind is kept before it's removed (s): the clips are 0.7-1 / 2 / 4 / 0.5 s long, plus room for the
-- slightly slower playback
local LIFETIME = { hurt = 1.6, death = 3, breath = 5, attack = 1.2 }
local HEAR_DISTANCE = 70 -- studs: how far other players hear it
local HURT_GAP = 0.45 -- s between hurt sounds
local ATTACK_GAP = 0.45 -- s between attack grunts
local SPRINT_FOR = 6 -- s of sprinting before the out-of-breath sound
local BREATH_GAP = 14 -- s between breathing sounds
local SPRINT_SPEED = 20 -- WalkSpeed at or above this counts as sprinting (the sprint sets 24)

local voiceEvent = ReplicatedStorage:FindFirstChild("VoiceEvent")
if not voiceEvent then
	voiceEvent = Instance.new("RemoteEvent")
	voiceEvent.Name = "VoiceEvent"
	voiceEvent.Parent = ReplicatedStorage
end

local state = {} -- [player] = { lastHurt, lastAttack, sprintTime, nextBreath, last = {kind = id} }

local function play(player, kind)
	local voice = VOICES[player:GetAttribute("Voice")]
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not (voice and head) then
		return
	end
	local list = voice[kind]
	local s = state[player]
	-- (a different one from last time when there's a choice)
	local id = list[math.random(#list)]
	if #list > 1 and s and s.last[kind] == id then
		id = list[(table.find(list, id) % #list) + 1]
	end
	if s then
		s.last[kind] = id
	end
	local sound = Instance.new("Sound")
	sound.Name = "Voice_" .. kind
	sound.SoundId = "rbxassetid://" .. id
	sound.Volume = VOLUME[kind]
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 8
	sound.RollOffMaxDistance = HEAR_DISTANCE
	sound.PlaybackSpeed = 0.96 + math.random() * 0.08
	sound.Parent = head
	sound:Play()
	-- (removed after its full length - not on Ended: on the server a sound that hasn't loaded "ends" at once, which
	-- deleted it about 0.1 s into playing on everyone's screen - 2026-11-25)
	task.delay(LIFETIME[kind], function()
		sound:Destroy()
	end)
end

local function onCharacter(player, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	local lastHealth = humanoid.Health
	local lastMax, maxAt = humanoid.MaxHealth, 0
	humanoid.HealthChanged:Connect(function(health)
		local s = state[player]
		if humanoid.MaxHealth ~= lastMax then
			lastMax, maxAt = humanoid.MaxHealth, os.clock()
		end
		if s and health > 0 and health < lastHealth - 0.5 and os.clock() - s.lastHurt >= HURT_GAP and os.clock() - maxAt > 0.2 then
			s.lastHurt = os.clock()
			play(player, "hurt")
		end
		lastHealth = health
	end)
	humanoid.Died:Connect(function()
		play(player, "death")
	end)
	local s = state[player]
	if s then
		s.sprintTime = 0
	end
end

local function onPlayer(player)
	state[player] = { lastHurt = 0, lastAttack = 0, sprintTime = 0, nextBreath = 0, last = {} }
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(function(player)
	state[player] = nil
end)

voiceEvent.OnServerEvent:Connect(function(player, action, value)
	local s = state[player]
	if not s then
		return
	end
	if action == "choose" then
		if VOICES[value] and player:GetAttribute("Voice") == nil then
			player:SetAttribute("Voice", value)
		end
	elseif action == "attack" then
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 and os.clock() - s.lastAttack >= ATTACK_GAP then
			s.lastAttack = os.clock()
			play(player, "attack")
		end
	end
end)

-- out of breath: sprinting (WalkSpeed from the sprint, really moving) for SPRINT_FOR s, then stopping
local STEP = 0.25
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < STEP then
		return
	end
	local step = acc
	acc = 0
	local now = os.clock()
	for player, s in pairs(state) do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid and root and humanoid.Health > 0 then
			local v = root.AssemblyLinearVelocity
			local running = humanoid.WalkSpeed >= SPRINT_SPEED and Vector3.new(v.X, 0, v.Z).Magnitude > 17
			if running then
				s.sprintTime += step
			else
				if s.sprintTime >= SPRINT_FOR and now >= s.nextBreath then
					s.nextBreath = now + BREATH_GAP
					play(player, "breath")
				end
				s.sprintTime = 0
			end
		end
	end
end)
