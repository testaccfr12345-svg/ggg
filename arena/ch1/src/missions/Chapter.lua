-- THE HIT: Chapter 1 as one list (ReplicatedStorage.Missions.Chapter): what comes after what, how it is called, on which map, which guns he takes there.
-- The director, the loading picture, the page with the six missions and CONTINUE read it, nobody types a title twice.
--   Chapter.order · Chapter.get(id) -> { id, kind = "mission" | "visit" | "test", n, title, day, line, map, guns }
--   Chapter.after(id) -> id | nil          what comes next
--   Chapter.missions() -> the six missions in order
--   Chapter.state(id, done) -> "done" | "next" | "locked" | "open" (only in a file made with build.py --open)       done = book.done: { M1 = true, H1 = true ... }
--   Chapter.way(id, done) -> id            where he really starts when he taps a card: a new mission begins with the visit before it, nobody jumps from one mission into the next
--   Chapter.owned(id) -> { names }         the guns he has when this part begins, out of all parts before it
local Chapter = { title = "PAYBACK", number = 1 }
Chapter.order = { "M1", "H1", "M2", "H2", "M3", "H3", "M4", "H4", "M5", "H5", "M6", "H6" }

-- line = one sentence on the card and under the title while it loads: something that is really there, never what will happen (law: STORY_FINAL). day = when it is, for whoever shows it
local PARTS = {
	M1 = { title = "FIRST STEP", map = "Map_M1", day = "Friday the 21st", line = "They hung a new lock on Marco's door.", guns = { "Knife", "USP Compact" } },
	M2 = { title = "HIS GUNS", map = "Map_M2", day = "Saturday night", line = "Twelve crates. One man counts them.", guns = { "USP Compact SD", "AKM" } },
	M3 = { title = "HIS EYES", map = "Map_M3", day = "Sunday", line = "Five red caps. One of them was Marco's.", guns = { "AWM", "Mini Uzi" } },
	M4 = { title = "THE TRAP?", map = "Map_M4", day = "Sunday night", line = "Level two. No signal below the ramp.", guns = { "Remington 870" } },
	M5 = { title = "HIS MONEY", map = "Map_M5", day = "Thursday the 27th", line = "A white front. The name is still under the paint.", guns = { "Desert Eagle", "M4A1" } },
	M6 = { title = "VARGO", map = "Map_M6", day = "Friday the 28th", line = "One switch in the cellar. Four lamps upstairs.", guns = { "Gold Desert Eagle" } },
}
for i, day in ipairs({ "Saturday morning", "Sunday, 04:00", "Sunday evening", "Monday", "Friday the 28th", "Saturday the 29th" }) do -- the visits to the shop, one map for all of them
	PARTS["H" .. i] = { title = "MARCO'S SHOP", map = "Map_Hideout", kind = "visit", n = i, day = day, line = day, guns = {} }
	PARTS["M" .. i].kind, PARTS["M" .. i].n = "mission", i
end
for id, p in pairs(PARTS) do -- title and line as the script has them (captions card, card_h1 .. of the _Words modules), what stands above is only for a part without a script
	p.id = id
	local box = script.Parent:FindFirstChild((p.kind == "visit" and "H" or id) .. "_Words")
	local ok, W = pcall(function()
		return box and require(box)
	end)
	local card = ok and type(W) == "table" and W.captions and W.captions[p.kind == "visit" and "card_h" .. p.n or "card"]
	if card then
		p.title, p.line = card.title or p.title, card.line or p.line
	end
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
	return (not m or done[m]) and "next" or workspace:GetAttribute("AllOpen") and "open" or "locked"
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
