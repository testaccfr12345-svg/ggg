-- THE HIT, the end of the chapter: Elena sees the necklace, Rosa asks for the gold gun, and then she points it at him. She drove Vargo that night. She drives off with Elena, he runs after the van. Black, Chapter 2.
local C = require(script.Parent.H_Common)

local function ending(G)
	local since, beat = G.since, G.beat
	local function ok()
		return G.since == since and G.beat == beat
	end
	C.open(G, 6, "h6_dawn")
	C.flags(G, { "herThings", "lampHers", "lamp", "salLight", "van", "shutter" })
	G.play({ { "peace", "on", pace = 0.01 }, { "rain", 0.35, seconds = 0 }, { "checkpoint", "END" }, { "place", "EndYou", cut = true }, { "music", "PLACE" }, { "caption", "day_h6" }, { "scene", "h6_end1", wait = true } })
	if not ok() then
		return
	end
	G.play({ { "choice", "give", wait = true } })
	if not ok() then
		return
	end
	G.play({ { "take", "Gold Desert Eagle" }, { "music", "SILENCE" }, { "scene", "h6_end2", wait = true } })
	if not ok() then
		return
	end
	-- the van leaves with both of them, and he may run after it: it is faster
	G.play({ { "spawn", "ROSA" }, { "wait", 0.1 }, { "order", "ROSA", "ride", "Van", { seat = "SeatDriver", pose = "drive" } } })
	G.play({ { "peace", "off" }, { "objective", 7 }, { "vehicle", "Van", "van_out" }, { "music", "PULSE" }, { "sound", "car_leave", "VanDoor" }, { "wait", 0.9 } })
	G.run({ { "talk", "YOU", { "H6_YOU_08" } } })
	G.run({ { "sound", "bang_door", "Van" }, { "wait", 1.1 }, { "sound", "bang_door", "Van" }, { "wait", 0.8 }, { "sound", "bang_door", "Van" } }) -- Elena beats on the back doors
	G.play({ { "wait", 4.6 }, { "objective", false }, { "fade", "out", 0.15, wait = true }, { "peace", "on", pace = 0.01 }, { "clear", "friends" }, { "music", "SILENCE" }, { "wait", 1.8 }, { "card", "chapter2" }, { "wait", 4.5 }, { "fact", "chapterDone" }, { "finish" } })
end
return C.part(6, { place = "EndYou", start = "H6_end", after = "H6", beats = { H6_end = ending } })
