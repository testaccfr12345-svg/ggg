local Players = game:GetService("Players")

local player = Players.LocalPlayer

local RANGE = 16
local MEMORY = 4
local PIRATES = { Captain = true, Marksman = true, Swordsman = true }

local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude

local function article(name)
	return (name:sub(1, 1):lower():match("[aeiou]") and "an " or "a ") .. name
end

local function nameOf(model)
	local other = Players:GetPlayerFromCharacter(model)
	if other then
		return other ~= player and ("Killed by " .. other.DisplayName) or nil
	end
	local n = model.Name
	local species = n:match("^SKM_([^_]+)")
	if species then
		if species == "Fish" then
			return nil
		end
		species = species:gsub("(%l)(%u)", "%1 %2")
		return "Killed by " .. article(species)
	end
	if not model:FindFirstChildOfClass("Humanoid") then
		return nil
	end
	if model:GetAttribute("Caveman") or n:find("^Cave") then
		return "Killed by " .. article(n:find("woman") and "Cavewoman" or "Caveman")
	end
	if n:find("^Zombie") then
		return "Killed by a Zombie"
	end
	if PIRATES[n] then
		return "Killed by a Pirate"
	end
	return nil
end

local function attackerNear(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	overlap.FilterDescendantsInstances = { character }
	local best, bestDist = nil, math.huge
	local seen = {}
	for _, part in ipairs(workspace:GetPartBoundsInRadius(root.Position, RANGE, overlap)) do
		local model = part:FindFirstAncestorOfClass("Model")
		for _ = 1, 4 do
			if not model or seen[model] then
				break
			end
			seen[model] = true
			local text = nameOf(model)
			if text then
				local d = (part.Position - root.Position).Magnitude
				if d < bestDist then
					best, bestDist = text, d
				end
				break
			end
			model = model.Parent and model.Parent:FindFirstAncestorOfClass("Model")
		end
	end
	return best
end

local function watch(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	player:SetAttribute("DeathCause", nil)
	local last = { text = nil, at = 0 }
	local fellAt = 0
	local health = humanoid.Health
	humanoid.StateChanged:Connect(function(old, new)
		if old == Enum.HumanoidStateType.Freefall and new == Enum.HumanoidStateType.Landed then
			fellAt = os.clock()
		end
	end)
	humanoid.HealthChanged:Connect(function(value)
		if value < health then
			local text = attackerNear(character)
			if not text and character:GetAttribute("Trapped") then
				text = "Killed by a Bear Trap"
			end
			if not text and os.clock() - fellAt < 0.5 then
				text = "Fell from too high"
			end
			if text then
				last.text, last.at = text, os.clock()
			end
		end
		health = value
	end)
	humanoid.Died:Connect(function()
		local text = last.text and os.clock() - last.at < MEMORY and last.text or attackerNear(character)
		player:SetAttribute("DeathCause", text or "You died")
	end)
end

player.CharacterAdded:Connect(watch)
if player.Character then
	task.spawn(watch, player.Character)
end
