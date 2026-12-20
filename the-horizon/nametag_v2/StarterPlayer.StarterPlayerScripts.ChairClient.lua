local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldSound = require(ReplicatedStorage:WaitForChild("WorldSound"))
local player = Players.LocalPlayer

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local seat = prompt.Name == "SitPrompt" and prompt.Parent
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if seat and seat:IsA("Seat") and not seat.Occupant and humanoid and not humanoid.Sit then
		WorldSound.play(seat, WorldSound.IDS.chair, 0.7, 1, 35)
	end
end)

local function watch(character)
	local humanoid = character:WaitForChild("Humanoid")
	local last = nil
	humanoid.Seated:Connect(function(active, seat)
		if active and seat and seat.Name == "ChairSeat" then
			last = seat
		elseif not active and last then
			WorldSound.play(last, WorldSound.IDS.chair, 0.55, 1.1, 35)
			last = nil
		end
	end)
end
if player.Character then
	task.spawn(watch, player.Character)
end
player.CharacterAdded:Connect(watch)