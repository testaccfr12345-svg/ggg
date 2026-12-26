-- PigeonServer: ONE server script for every pigeon (CollectionService tag "Pigeon"). For each pigeon it makes the "Hit"
-- BindableEvent: weapons fire it when a player hits a pigeon - the pigeon's whole flock flies up and far away on every
-- client. Pigeons never hurt anyone. Put it in ServerScriptService.
-- WIRING LATER: weapons call pigeonModel.Hit:Fire(player) when a player hits a pigeon.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local function setup(model)
	if not model:IsA("Model") or model:FindFirstChild("Hit") then
		return
	end
	local hit = Instance.new("BindableEvent")
	hit.Name = "Hit"
	hit.Parent = model
	hit.Event:Connect(function(player)
		if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
			return
		end
		model:SetAttribute("HitBy", player.UserId)
		model:SetAttribute("HitAt", workspace:GetServerTimeNow())
	end)
	if model:GetAttribute("TestAggro") == nil then
		model:SetAttribute("TestAggro", false)
	end
end

for _, m in ipairs(CollectionService:GetTagged("Pigeon")) do
	task.spawn(setup, m)
end
CollectionService:GetInstanceAddedSignal("Pigeon"):Connect(function(m)
	task.spawn(setup, m)
end)
