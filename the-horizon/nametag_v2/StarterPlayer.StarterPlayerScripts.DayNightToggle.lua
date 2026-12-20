-- DayNightToggle (for testing): press T to switch between day and night on this client. The animals that sleep at
-- night (cows, camels, capybaras, cockroaches...) read Lighting.ClockTime; night is 20:00 to 5:30.
-- Put it in StarterPlayer > StarterPlayerScripts as a LocalScript. Remove it when the real day/night cycle is in.
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local DAY = 14
local NIGHT = 0

UserInputService.InputBegan:Connect(function(input, processed)
	-- (Studio only: in a live game a player could make it night on their screen - sleeping animals, easy hunting -
	-- 2026-11-30)
	if processed or input.KeyCode ~= Enum.KeyCode.T or not game:GetService("RunService"):IsStudio() then
		return
	end
	local h = Lighting.ClockTime
	local night = h >= 20 or h < 5.5
	TweenService:Create(Lighting, TweenInfo.new(1.5, Enum.EasingStyle.Sine), { ClockTime = night and DAY or NIGHT }):Play()
end)
