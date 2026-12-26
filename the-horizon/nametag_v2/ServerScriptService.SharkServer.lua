-- SharkServer: ONE server script for every shark (CollectionService tag "Shark"). For each shark it makes the "Strike"
-- RemoteEvent (a swimmer's own client reports the shark's test bite landing on them; the server checks it and does the
-- damage - no knock-down) and the "Hit" BindableEvent (weapons fire it when a player hits the shark: it bolts).
-- Put it in ServerScriptService.
-- WIRING LATER: weapons call sharkModel.Hit:Fire(player) when a player hits a shark.
local Players = game:GetService("Players")
-- (the shield - 2026-11-27: an attack it meets doesn't land - ShieldBlock; the client sends the attack's way)
local ShieldModule = game:GetService("ServerStorage"):WaitForChild("ShieldBlock", 10)
local Shield = ShieldModule and require(ShieldModule) or { blocked = function() return false end }
local CollectionService = game:GetService("CollectionService")

-- the test bite: this much off their health; at most one per BITE_COOLDOWN s per player per shark; only within RANGE
-- studs of where the shark was put (its water)
local BITE_DAMAGE = 40
local BITE_COOLDOWN = 3
local RANGE = 300

local function setup(model)
	if not model:IsA("Model") or model:FindFirstChild("Strike") then
		return
	end
	local body = model:FindFirstChildWhichIsA("MeshPart")
	while not body and model.Parent do
		task.wait(0.5)
		body = model:FindFirstChildWhichIsA("MeshPart")
	end
	if not body then
		return
	end
	local home = body.Position
	local strike = Instance.new("RemoteEvent")
	strike.Name = "Strike"
	strike.Parent = model
	local hit = Instance.new("BindableEvent")
	hit.Name = "Hit"
	hit.Parent = model
	local lastBite = {}

	-- (one report per player at most every 0.2 s: a blocked one tells every screen - spamming it flooded them, 2026-11-29)
	local lastReport = setmetatable({}, { __mode = "k" })
	strike.OnServerEvent:Connect(function(player, kind, dir, way)
		if lastReport[player] and os.clock() - lastReport[player] < 0.2 then
			return
		end
		lastReport[player] = os.clock()
		if (model:GetAttribute("Health") or 1) <= 0 or model:GetAttribute("Dying") then return end -- (dead: hurts nobody - its last bite can arrive just after the kill)
		if kind ~= "bite" then
			return
		end
		-- (a client can only report a bite on its own character, alive, near the shark's water)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not humanoid or not root or humanoid.Health <= 0 then
			return
		end
		if Vector3.new(root.Position.X - home.X, 0, root.Position.Z - home.Z).Magnitude > RANGE then
			return
		end
		local now = os.clock()
		if lastBite[player] and now - lastBite[player] < BITE_COOLDOWN then
			return
		end
		if Shield.blocked(character, dir, model) then
			lastBite[player] = now
			return -- (the shield took it)
		end
		lastBite[player] = now
		humanoid:TakeDamage(BITE_DAMAGE)
	end)

	hit.Event:Connect(function(player)
		if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
			return
		end
		model:SetAttribute("HitBy", player.UserId)
		model:SetAttribute("HitAt", workspace:GetServerTimeNow())
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastBite[player] = nil
	end)
	if model:GetAttribute("TestAggro") == nil then
		model:SetAttribute("TestAggro", false)
	end
end

for _, m in ipairs(CollectionService:GetTagged("Shark")) do
	task.spawn(setup, m)
end
CollectionService:GetInstanceAddedSignal("Shark"):Connect(function(m)
	task.spawn(setup, m)
end)