-- ShieldBlock (ServerStorage, ModuleScript) - a stub since 2026-12-03: the shield was taken out of the game (user: "remove
-- the shield tool from the game, just keep the model and its animations on the rigs"). The animal / zombie servers still
-- ask it whether a raised shield took a hit; nobody can raise one now, so the answer is always no. The old module:
-- Fish Script\_backups_shield\removed_2026-12-03\ShieldBlock.txt.
local M = {}

function M.isUp()
	return false
end

function M.blocked()
	return false
end

return M