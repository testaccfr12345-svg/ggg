local Players = game:GetService("Players")
local ScriptContext = game:GetService("ScriptContext")
local LogService = game:GetService("LogService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local report = { entries = {}, index = {}, spikes = 0, frames = {}, started = os.clock() }

local function add(kind, source, message, trace)
	message = tostring(message or "")
	source = tostring(source or "server")
	local key = kind .. "|" .. source .. "|" .. message
	local e = report.index[key]
	if e then
		e.count += 1
		e.last = os.time()
		return
	end
	e = { kind = kind, side = "server", source = source, message = message, trace = tostring(trace or ""), count = 1, first = os.time(), last = os.time() }
	report.index[key] = e
	table.insert(report.entries, e)
	if #report.entries > 60 then
		local old = table.remove(report.entries, 1)
		report.index[old.kind .. "|" .. old.source .. "|" .. old.message] = nil
	end
end

for _, item in ipairs(LogService:GetLogHistory()) do
	if item.messageType == Enum.MessageType.MessageError then
		add("error", "server", item.message, "")
	elseif item.messageType == Enum.MessageType.MessageWarning then
		add("warning", "server", item.message, "")
	end
end

ScriptContext.Error:Connect(function(message, trace, script)
	add("error", script and script:GetFullName() or "server", message, trace)
end)

LogService.MessageOut:Connect(function(message, messageType)
	if messageType == Enum.MessageType.MessageWarning then
		add("warning", "server", message, "")
	end
end)

RunService.Heartbeat:Connect(function(dt)
	table.insert(report.frames, dt)
	if #report.frames > 120 then
		table.remove(report.frames, 1)
	end
	if dt > 0.25 and os.clock() - report.started > 20 then
		report.spikes += 1
	end
end)

local function isOwner(player)
	if game.CreatorType == Enum.CreatorType.Group then
		local ok, rank = pcall(player.GetRankInGroup, player, game.CreatorId)
		return ok and rank >= 254
	end
	return player.UserId == game.CreatorId
end

local function health()
	local total = 0
	for _, dt in ipairs(report.frames) do
		total += dt
	end
	local npcs = 0
	local kinds = {}
	local function scan(parent, depth)
		for _, child in ipairs(parent:GetChildren()) do
			if child:IsA("Model") then
				if not Players:GetPlayerFromCharacter(child) and (child:FindFirstChildOfClass("Humanoid") or child:GetAttribute("AnimalId") ~= nil) then
					npcs += 1
					kinds[child.Name] = (kinds[child.Name] or 0) + 1
				end
			elseif child:IsA("Folder") and depth < 2 then
				scan(child, depth + 1)
			end
		end
	end
	scan(workspace, 0)
	local kindList = {}
	for k, v in pairs(kinds) do
		table.insert(kindList, k .. " " .. v)
	end
	table.sort(kindList)
	return {
		kinds = table.concat(kindList, ", ", 1, math.min(#kindList, 12)),
		fps = #report.frames > 0 and math.floor(#report.frames / total + 0.5) or 0,
		players = #Players:GetPlayers(),
		npcs = npcs,
		spikes = report.spikes,
		uptime = math.floor(os.clock() - report.started),
	}
end

local remote = Instance.new("RemoteFunction")
remote.Name = "HorizonErrorReport"
remote.OnServerInvoke = function(player, command)
	if not isOwner(player) then
		return nil
	end
	if command == "clear" then
		report.entries = {}
		report.index = {}
		report.spikes = 0
		return true
	end
	local list = {}
	for _, e in ipairs(report.entries) do
		table.insert(list, { kind = e.kind, side = e.side, source = e.source, message = e.message, trace = e.trace, count = e.count, first = e.first, last = e.last })
	end
	return { entries = list, health = health(), version = game.PlaceVersion }
end
remote.Parent = ReplicatedStorage
