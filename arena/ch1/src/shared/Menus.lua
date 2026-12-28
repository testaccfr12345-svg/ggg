--STUB (owner: job UI-HUD). Client. Full screens on the 1280 x 720 canvas
local Menus = {}
function Menus.main() end -- back to the main menu
function Menus.select() end -- the six missions on the PAYBACK page
function Menus.pause(on) end
function Menus.settings(from) end
function Menus.finish(info) end -- result of a mission, table of phase("end"). NEXT asks the director for the next part
function Menus.card(id) end -- chapter end
function Menus.open() return false end
return Menus
