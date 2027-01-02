-- ShieldRule (ReplicatedStorage, ModuleScript) - a stub since 2026-12-03: the shield was taken out of the game (user:
-- "remove the shield tool from the game, just keep the model and its animations on the rigs"). The shark / orca / whale
-- brains still ask it whether the player's shield faces them; nobody can raise one now, so the answer is always no.
-- The old module: Fish Script\_backups_shield\removed_2026-12-03\ShieldRule.txt.
local M = {}

function M.isUp()
	return false
end

function M.faces()
	return false
end

function M.check()
	return false, nil
end

return M