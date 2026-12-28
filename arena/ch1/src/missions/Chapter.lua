-- THE HIT: Chapter 1 as one list (ReplicatedStorage.Missions.Chapter): what comes after what, how it is called, on which map, which guns he takes there.
-- The director, the loading picture, the page with the six missions and CONTINUE read it, nobody types a title twice.
--   Chapter.order · Chapter.get(id) -> { id, kind = "mission" | "visit" | "test", n, title, line, map, guns }
--   Chapter.after(id) -> id | nil          what comes next
--   Chapter.missions() -> the six missions in order
--   Chapter.state(id, done) -> "done" | "next" | "locked"       done = book.done: { M1 = true, H1 = true ... }
--   Chapter.way(id, done) -> id            where he really starts when he taps a card: a new mission begins with the visit before it, nobody jumps from one mission into the next
--   Chapter.owned(id) -> { names }         the guns he has when this part begins, out of all parts before it
local Chapter = { title = "PAYBACK", number = 1 }
Chapter.order = { "M1", "H1", "M2", "H2", "M3", "H3", "M4", "H4", "M5", "H5", "M6", "H6" }

-- line = one sentence on the card and under the title while it loads: something that is really there, never what will happen
local PARTS = {
	M1 = { title = "FIRST STEP", map = "Map_M1", line = "They hung a new lock on Marco's door.", guns = { "Knife", "USP Compact" } },
	M2 = { title = "HIS GUNS", map = "Map_M2", line = "Twenty-two miles to the sea, every Friday.", guns = { "USP Compact SD", "AKM" } },
	M3 = { title = "HIS EYES", map = "Map_M3", line = "Somebody writes down when your light goes out.", guns = { "AWM", "Mini Uzi" } },
	M4 = { title = "THE TRAP?", map = "Map_M4", line = "A parking garage at midnight. The booth is empty.", guns = { "Remington 870" } },
	M5 = { title = "HIS MONEY", map = "Map_M5", line = "Every Friday of this street ends up in one house.", guns = { "Desert Eagle" } },
	M6 = { title = "VARGO", map = "Map_M6", line = "The house on the hill runs on its own generator.", guns = { "M4A1", "Gold Desert Eagle" } },
}
for i = 1, 6 do -- the visits to the shop, one map for all of them
	PARTS["H" .. i] = { title = "MARCO'S SHOP", map = "Map_Hideout", kind = "visit", n = i, guns = {} }
	PARTS["M" .. i].kind, PARTS["M" .. i].n = "mission", i
end
for id, p in pairs(PARTS) do
	p.id = id
end

function Chapter.get(id)
	return PARTS[id] or { id = id, kind = "test", title = tostring(id), guns = {} }
end
function Chapter.after(id)
	local i = table.find(Chapter.order, id)
	return i and Chapter.order[i + 1] or nil
end
function Chapter.missions()
	local list = {}
	for _, id in ipairs(Chapter.order) do
		if PARTS[id].kind == "mission" then
			table.insert(list, PARTS[id])
		end
	end
	return list
end
local function before(id, kind) -- the nearest part of this kind before it
	for i = (table.find(Chapter.order, id) or 1) - 1, 1, -1 do
		if PARTS[Chapter.order[i]].kind == kind then
			return Chapter.order[i]
		end
	end
	return nil
end
function Chapter.state(id, done)
	if done[id] then
		return "done"
	end
	local m = before(id, "mission")
	return (not m or done[m]) and "next" or "locked"
end
function Chapter.way(id, done)
	local visit = before(id, "visit")
	if PARTS[id] and PARTS[id].kind == "mission" and not done[id] and visit and not done[visit] and done[before(id, "mission")] then
		return visit
	end
	return id
end
function Chapter.owned(id)
	local list = {}
	for _, other in ipairs(Chapter.order) do
		if other == id then
			break
		end
		for _, gun in ipairs(PARTS[other].guns) do
			table.insert(list, gun)
		end
	end
	return table.find(Chapter.order, id) and list or {}
end
return Chapter
