-- the whole ride in short, by flags on the map as the director sets them
local map
T.untilTrue(function() map = workspace:FindFirstChild("Map_M4b") return map and workspace:GetAttribute("MapReady") end, 20, "map")
local function flag(n, v) map:SetAttribute("F_" .. n, v) end
T.wait(2)
flag("loop", "go") flag("loop_Car1", "near") flag("loop_fire", false)
T.wait(9) flag("loop_Car2", "side")
T.wait(14) flag("loop_road", "bridge") flag("loop_Black", "come") flag("loop_Car1", "leave")
