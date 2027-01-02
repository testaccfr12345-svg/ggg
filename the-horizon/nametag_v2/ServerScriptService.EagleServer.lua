-- EagleServer: ONE server script for every eagle (CollectionService tag "Eagle"). For each eagle it makes the "Hit"
-- BindableEvent: weapons fire it when a player hits an eagle - the eagle (and the group with it) flies off far and keeps
-- away from that player a while. Eagles never hurt anyone. Put it in ServerScriptService.
-- WIRING LATER: weapons call eagleModel.Hit:Fire(player) when a player hits an eagle.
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

for _, m in ipairs(CollectionService:GetTagged("Eagle")) do
	task.spawn(setup, m)
end
CollectionService:GetInstanceAddedSignal("Eagle"):Connect(function(m)
	task.spawn(setup, m)
end)
