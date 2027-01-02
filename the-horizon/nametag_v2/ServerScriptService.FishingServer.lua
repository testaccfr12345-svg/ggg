-- FishingServer (Script, ServerScriptService) - 2026-12-01 (user: "I added a fishing rod - when I shoot it at the water
-- this UI shows ... make it clean").
-- The server side of the Fishing Rod (StarterPack."Fishing Rod", attribute IsFishingRod):
--   "cast" (point)   - checks the rod is held, the point is water and in reach; tells everyone (they draw the line);
--                       a fish bites after a while - BITE_MIN..BITE_MAX s after the bobber lands
--   "bite"           - the server picks what's on the hook (a kind of the fish swimming in the world, or a plain one)
--                       and tells the caster how hard it fights; the caster's screen runs the catch (HorizonFishingUI)
--   "result" (caught)- a catch is only taken MIN_FIGHT s or more after the bite (the bar can't be filled faster), once;
--                       the fish goes in the bag through BowServer's ServerStorage.GiveFish, like a speared one
--   "reel"           - the line comes in (a click while waiting, the rod put away, dying, leaving)
-- ReplicatedStorage.FishingEvent (RemoteEvent) carries all of it; to the other players it's only for drawing.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local FISH_ITEM = require(ReplicatedStorage:WaitForChild("Inventory"):WaitForChild("Items")).FISH_ITEM

local REACH = 60 -- (studs from the head to where the bobber lands)
local FLIGHT_MAX = 1.6 -- (s: the bobber's flight, at most - the bite timer starts when it's down)
local BITE_MIN, BITE_MAX = 6, 25 -- (s waiting for a bite)
local MIN_FIGHT = 1.2
local MAX_FIGHT = 90
local CAST_GAP = 0.8 -- (s between casts)
local MAX_LINE = 85
local PLAIN_WEIGHT = 0.5 -- (a plain "Raw Fish" half the time; the rest split between the named kinds)

local event = ReplicatedStorage:FindFirstChild("FishingEvent")
if not event then
	event = Instance.new("RemoteEvent")
	event.Name = "FishingEvent"
	event.Parent = ReplicatedStorage
end

local sessions = {} -- [player] = { point, castAt, biteAt, state, name, bitAt, token }
local lastCast = {}

local function heldRod(player)
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if tool and tool:GetAttribute("IsFishingRod") then
		return tool
	end
	return nil
end

-- (is there water at this point - the terrain cell it's in, or the one just under it)
local function isWater(point)
	local terrain = workspace.Terrain
	local min = Vector3.new(math.floor(point.X / 4) * 4, math.floor((point.Y - 2) / 4) * 4, math.floor(point.Z / 4) * 4)
	local region = Region3.new(min, min + Vector3.new(4, 8, 4)):ExpandToGrid(4)
	local ok, materials, occupancy = pcall(function()
		return terrain:ReadVoxels(region, 4)
	end)
	if not ok then
		return false
	end
	local size = materials.Size
	for x = 1, size.X do
		for y = 1, size.Y do
			for z = 1, size.Z do
				if materials[x][y][z] == Enum.Material.Water and occupancy[x][y][z] > 0 then
					return true
				end
			end
		end
	end
	return false
end

-- (what's biting: the kinds of fish swimming in the world - the FishName on SKM_Fish models)
local function pickFish()
	if math.random() < PLAIN_WEIGHT then
		return nil
	end
	local names, seen = {}, {}
	for _, m in ipairs(workspace:GetChildren()) do
		local name = m.Name == "SKM_Fish" and m:GetAttribute("FishName")
		if type(name) == "string" and name ~= "" and not seen[name] then
			seen[name] = true
			table.insert(names, name)
		end
	end
	if #names == 0 then
		return nil
	end
	return names[math.random(#names)]
end

local function endSession(player, why)
	local s = sessions[player]
	if not s then
		return
	end
	sessions[player] = nil
	event:FireAllClients("reel", player, why)
end

event.OnServerEvent:Connect(function(player, action, arg)
	local now = os.clock()
	if action == "cast" then
		if typeof(arg) ~= "Vector3" or arg.X ~= arg.X or arg.Y ~= arg.Y or arg.Z ~= arg.Z then
			return
		end
		if sessions[player] or (lastCast[player] and now - lastCast[player] < CAST_GAP) then
			return
		end
		local character = player.Character
		local head = character and character:FindFirstChild("Head")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not (heldRod(player) and head and humanoid and humanoid.Health > 0) or humanoid:GetState() == Enum.HumanoidStateType.Swimming then
			return
		end
		if (arg - head.Position).Magnitude > REACH + 8 then
			return
		end
		local api = ServerStorage:FindFirstChild("InventoryApi")
		for _, id in pairs(FISH_ITEM) do
			local ok, room = pcall(function()
				return api and api:Invoke("room", player, id)
			end)
			if ok and type(room) == "number" and room < 1 then
				event:FireClient(player, "cast", player, arg, false)
				return
			end
		end
		lastCast[player] = now
		local water = isWater(arg)
		event:FireAllClients("cast", player, arg, water)
		if not water then
			return -- (on land: the caster's screen winds it back in)
		end
		local token = {}
		local s = { point = arg, castAt = now, state = "wait", token = token }
		sessions[player] = s
		task.delay(FLIGHT_MAX + BITE_MIN + math.random() * (BITE_MAX - BITE_MIN), function()
			if sessions[player] ~= s or s.token ~= token then
				return
			end
			if humanoid:GetState() == Enum.HumanoidStateType.Swimming then
				endSession(player, "swim")
				return
			end
			if (head.Position - s.point).Magnitude > MAX_LINE then
				endSession(player, "far")
				return
			end
			s.state = "bite"
			s.bitAt = os.clock()
			s.name = pickFish()
			-- (named fish fight harder than plain ones)
			local difficulty = s.name and (1.15 + math.random() * 0.35) or (0.8 + math.random() * 0.3)
			event:FireClient(player, "bite", difficulty, s.name or "Raw Fish")
			event:FireAllClients("bit", player)
			task.delay(MAX_FIGHT, function()
				if sessions[player] == s then
					endSession(player, "timeout")
				end
			end)
		end)
	elseif action == "result" then
		local s = sessions[player]
		if not s or s.state ~= "bite" then
			return
		end
		sessions[player] = nil
		local head = player.Character and player.Character:FindFirstChild("Head")
		local caught = arg == true and now - s.bitAt >= MIN_FIGHT and heldRod(player) ~= nil and head ~= nil and (head.Position - s.point).Magnitude <= MAX_LINE
		if caught then
			local give = ServerStorage:FindFirstChild("GiveFish")
			if give then
				pcall(function()
					give:Invoke(player, s.name)
				end)
			end
			event:FireAllClients("caught", player, s.name or "Raw Fish")
		else
			event:FireAllClients("reel", player, "lost")
		end
	elseif action == "reel" then
		endSession(player, arg == "swim" and "swim" or "reel")
	end
end)

-- (the rod put away / dying / leaving: the line comes in)
local function watch(player, character)
	character.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") and child:GetAttribute("IsFishingRod") then
			endSession(player, "away")
		end
	end)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid then
		humanoid.Died:Connect(function()
			endSession(player, "away")
		end)
	end
end
local function onPlayer(player)
	player.CharacterAdded:Connect(function(character)
		endSession(player, "away")
		watch(player, character)
	end)
	if player.Character then
		task.spawn(watch, player, player.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayer(player)
end
Players.PlayerRemoving:Connect(function(player)
	endSession(player, "away")
	lastCast[player] = nil
end)
