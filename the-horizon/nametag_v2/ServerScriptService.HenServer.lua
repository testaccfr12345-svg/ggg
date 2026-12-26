-- HenServer: ONE server script for every hen (CollectionService tag "Hen"). For each hen it makes the "Hit"
-- BindableEvent: weapons fire it when a player hits a hen - the hen (and its flock mates nearby) runs off squawking on
-- every client. Hens never hurt anyone. Put it in ServerScriptService.
-- WIRING LATER: weapons call henModel.Hit:Fire(player) when a player hits a hen.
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

for _, m in ipairs(CollectionService:GetTagged("Hen")) do
	task.spawn(setup, m)
end
CollectionService:GetInstanceAddedSignal("Hen"):Connect(function(m)
	task.spawn(setup, m)
end)
