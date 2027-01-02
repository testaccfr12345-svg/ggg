-- AnimalSyncClient (LocalScript, StarterPlayerScripts) - UPDATE 140, 2026-12-06
-- Starts ReplicatedStorage.AnimalSync on this screen (one screen runs each animal species, the others show it). Also:
--   * a Life / Swim script's species taken over by this screen: each of its scripts starts again (switched off, the
--     things it made on its animal cleared, switched on) - from where its animal is now
--   * FishBrain runs only on the screen that runs the fish (switched on = it starts again from where they are now)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local AnimalSync = require(ReplicatedStorage:WaitForChild("AnimalSync"))

local function restartLife(species)
	if not (species:match("Life$") or species:match("Swim$")) then
		return
	end
	for _, m in ipairs(CollectionService:GetTagged(AnimalSync.TAG)) do
		if m:GetAttribute("SyncSpecies") == species then
			local s = m:FindFirstChild(species)
			if s and s:IsA("Script") then
				s.Enabled = false
				AnimalSync.cleanLocal(m)
				s.Enabled = true
			end
		end
	end
end
AnimalSync.onAnyGain(restartLife)
AnimalSync.startClient()

local fishBrain = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("FishBrain", 20)
while fishBrain do
	local mine = AnimalSync.owns("Fish")
	if fishBrain.Enabled ~= mine then
		fishBrain.Enabled = mine
	end
	task.wait(0.5)
end