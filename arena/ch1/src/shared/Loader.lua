--STUB (owner: job UI-HUD). Client. Loading picture with title and thin line; the picture stays black until the world stands
local L = {}
function L.run(o) end -- o = { title, line, short }. Yields until everything in sight is loaded, never longer than 20 s
function L.away() end
return L
