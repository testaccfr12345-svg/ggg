-- server: every door open, as the mission would have it at the end
T.untilTrue(function() return workspace:GetAttribute("MapReady") == "Map_M6" end, 40, "the map")
T.script([[ local Maps = require(game.ServerScriptService.Maps) local m = workspace.Map_M6
for _, f in { "hillDone", "gateCut", "kitchenOpen", "cellarOpen", "dark_house", "serviceOpen", "boltOpen", "longOpen", "studyOpen", "closetOpen", "balconyOpen" } do Maps.flag(m, f, true) end workspace:SetAttribute("AllOpen", true) ]])
