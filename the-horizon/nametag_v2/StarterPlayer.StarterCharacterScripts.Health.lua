-- (UPDATE 283) replaces Roblox's built-in Health script (it heals 1 health a second): the user wanted healing way
-- slower - 1 health every 10 seconds
local character = script.Parent
local humanoid = character:WaitForChild("Humanoid")

local REGEN_PER_SECOND = 0.1

while true do
	while humanoid.Health > 0 and humanoid.Health < humanoid.MaxHealth do
		local dt = task.wait(1)
		if humanoid.Health > 0 then
			humanoid.Health = math.min(humanoid.Health + REGEN_PER_SECOND * dt, humanoid.MaxHealth)
		end
	end
	humanoid.HealthChanged:Wait()
end
