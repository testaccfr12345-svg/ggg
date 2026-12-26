-- SwingSync3P (ServerScriptService, Script) - 2026-12-03
-- Relays when each player's swing / punch / throw / bow draw or shot began (server time) to everyone else, so their copy
-- of that third-person swing (which reaches them a network trip late) is skipped ahead and lands when it did on the
-- swinger's first-person view
-- (Tool3P: SWING_SYNC). Only a time is passed on - checked to be a number close to now, at most 6 a second per player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local remote = ReplicatedStorage:WaitForChild("Tool3P"):WaitForChild("SwingSync")
local MIN_GAP = 0.15
local last = {}

remote.OnServerEvent:Connect(function(player, at)
	if type(at) ~= "number" or at ~= at then
		return
	end
	local now = workspace:GetServerTimeNow()
	if math.abs(now - at) > 1 then
		return
	end
	local clock = os.clock()
	if last[player] and clock - last[player] < MIN_GAP then
		return
	end
	last[player] = clock
	at = math.min(at, now)
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			remote:FireClient(other, player, at)
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	last[player] = nil
end)