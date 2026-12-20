-- HeadLookServer (Script, ServerScriptService) - 2026-12-06
-- Passes on where each player's head looks (HeadLook) so everyone sees it: two numbers checked, clamped and rate-limited,
-- then put on the character as attributes. Looks only - nothing in the game depends on them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MAX_YAW = math.rad(70)
local MAX_UP = math.rad(60)
local MAX_DOWN = math.rad(55)
local MIN_GAP = 0.08

local remote = ReplicatedStorage:FindFirstChild("HeadLook")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "HeadLook"
	remote.Parent = ReplicatedStorage
end

local lastAt = {}

remote.OnServerEvent:Connect(function(player, pitch, yaw)
	if type(pitch) ~= "number" or type(yaw) ~= "number" or pitch ~= pitch or yaw ~= yaw then
		return
	end
	local now = os.clock()
	if lastAt[player] and now - lastAt[player] < MIN_GAP then
		return
	end
	lastAt[player] = now
	local character = player.Character
	if not character then
		return
	end
	character:SetAttribute("HeadPitch", math.round(math.clamp(pitch, -MAX_DOWN, MAX_UP) * 100) / 100)
	character:SetAttribute("HeadYaw", math.round(math.clamp(yaw, -MAX_YAW, MAX_YAW) * 100) / 100)
end)

Players.PlayerRemoving:Connect(function(player)
	lastAt[player] = nil
end)
