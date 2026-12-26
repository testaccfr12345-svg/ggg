-- ShieldBlock (ModuleScript, ServerStorage) - 2026-11-27: is an attack on a player stopped by their shield?
-- The animal / zombie server scripts ask it just before an attack lands:
--     if Shield.blocked(character, push, model) then return end
-- push = the attack's way (from the attacker toward the player - the "push" / "dir" those scripts already have, or the
-- way the player's own client sends with its report). The rule itself is ReplicatedStorage.ShieldRule (the same one the
-- clients use): the shield raised for long enough, standing, the attack from in front. When it's taken, every screen
-- is told (ReplicatedStorage.ShieldEvent "blocked": ShieldClient - the thud, and for the blocker a jolt and a shove
-- back, harder from a bigger attacker).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rule = require(ReplicatedStorage:WaitForChild("ShieldRule"))

local M = {}
-- (one thud on the screens per player at most every 0.2 s - every animal's report could flood them, 2026-11-30)
local lastThud = setmetatable({}, { __mode = "k" })
M.isUp = Rule.isUp

function M.blocked(character, dir, attacker)
	if not Rule.faces(character, dir) then
		return false
	end
	-- (how hard: by the attacker's size - a goat 0.4 ... an elephant 1.5)
	local size = 5
	if typeof(attacker) == "Instance" and attacker:IsA("Model") then
		local ok, ext = pcall(function()
			return attacker:GetExtentsSize()
		end)
		if ok then
			size = math.max(ext.X, ext.Y, ext.Z)
		end
	end
	local ev = ReplicatedStorage:FindFirstChild("ShieldEvent")
	if ev and not (lastThud[character] and os.clock() - lastThud[character] < 0.2) then
		lastThud[character] = os.clock()
		ev:FireAllClients("blocked", character, Vector3.new(dir.X, 0, dir.Z).Unit, math.clamp(size / 8, 0.3, 1.5))
	end
	return true
end

return M