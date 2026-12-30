-- THE HIT: what the six visits share. A visit plays the scenes of the script step by step: its lines, its pauses, and where the script has a `hand` it waits for the player.
--   C.part(n, { start, place, beats, after }) -> the part · C.open(G, n, time) flags of the visit · C.scene(G, id, o) · C.hand(G, use, o) · C.van(G, scene) · C.leave(G)
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local W = require(script.Parent.H_Words)
local data = require(script.Parent.H_Data)
local Chapter = require(script.Parent.Chapter)

local C = {}
local GUN = { Knife = "KNIFE", ["USP Compact"] = "USP", ["USP Compact SD"] = "USPSD", AKM = "AKM", AWM = "AWM", ["Mini Uzi"] = "UZI", ["Remington 870"] = "R870", ["Desert Eagle"] = "DEAGLE", M4A1 = "M4A1", ["Gold Desert Eagle"] = "DEAGLEGOLD" }

function C.places()
	return require(RS.Places)
end
function C.book()
	return require(game:GetService("ServerScriptService").Saves).data(Players:GetPlayers()[1])
end
function C.found(key) -- "M6:photo6": found in an earlier part
	local book = C.book()
	return (book.photos and book.photos[key] or book.secrets and book.secrets[key]) and true or false
end
function C.photo1()
	return C.found("M1:photo1") or C.found("M1:S5")
end
local MARK = { cart = "CartPush", cot = "CotYou", van = "VanDoor", calendar = "Calendar", order = "BoardYou", news = "BoardYou", gun_USP = "WrenchWall", pictures = "PicturesYou", clock = "ClockYou",
	canDoor = "BackDoorYou", greaseL = "HingeL", greaseR = "HingeR", salDoor = "SalDoorOut", wrench = "LadderFoot", seat = "SeatYou", nail3 = "PhotoWall", case = "CotYou" }
local function live(G)
	local since, beat = G.since, G.beat
	return function()
		return G.since == since and G.beat == beat
	end
end
function C.flags(G, list, value)
	for _, name in ipairs(list) do
		G.play({ { "flag", name, value == nil or value } })
	end
end
local function owned(G) -- { { name, KEY } } of the guns he has in this visit
	local list = {}
	for _, name in ipairs(Chapter.owned((string.match(G.beat or "", "^(H%d)")) or "H6")) do
		if GUN[name] then
			table.insert(list, { name, GUN[name] })
		end
	end
	return list
end

-- the start of a visit: its flags, what stayed from the days before, the guns on the wall, the hour. Runs under black
function C.open(G, n, time)
	G.play({ { "fade", "out", 0 }, { "peace", "on", pace = 9 }, { "flag", "time", time } })
	C.flags(G, require(RS.Look.Map_Hideout).visits["H" .. n])
	for k, v in string.gmatch(workspace:GetAttribute("TestFacts") or "", "(%w+)=(%w+)") do -- tests/H_run.py only, like the attribute Start: never in the finished place
		G.play({ { "fact", k, tonumber(v) or v == "true" } })
	end
	local carried = { { 2, "cartIn", "orderHung", "newsHung", "calendarHung", "tape1", "photo2" }, { 3, "tape2", "pictures1", "pictures2", "pictures3", "pictures4" }, { 4, "tape3", "notebookPinned", "photo3" },
		{ 5, "tape4", "newsElena", "capOnHook" }, { 6, "tape5", "dentedYours", "dentedHers" } }
	for _, row in ipairs(carried) do
		if n >= row[1] then
			C.flags(G, { table.unpack(row, 2) })
		end
	end
	if n >= 5 then
		C.flags(G, { G.facts.roof and "pinRoof" or "pinDoor" })
	end
	if C.photo1() then
		C.flags(G, { "photo1" })
	end
	local wall = "," .. (G.facts.wall or "KNIFE") .. ","
	for _, name in ipairs(Chapter.owned("H" .. n)) do
		local key = GUN[name]
		if key then
			C.flags(G, { "own_" .. key })
			if string.find(wall, "," .. key .. ",", 1, true) then
				C.flags(G, { "gun_" .. key })
			end
		end
	end
end
function C.leave(G) -- what hangs stays on the wall, what does not goes with him into the van
	local hung, carry = {}, {}
	for _, g in ipairs(owned(G)) do
		if G.flags["gun_" .. g[2]] then
			table.insert(hung, g[2])
		else
			table.insert(carry, g[1])
		end
	end
	G.play({ { "fact", "wall", table.concat(hung, ",") } })
	if #carry > 0 then
		G.play({ { "carry", carry } })
	end
end

-- one thing for his hands: its word comes on, the objective and a mark, and it waits. o = { obj =, done = fn(G), mark = false }
function C.hand(G, id, o)
	o = o or {}
	local ok, key = live(G), "u_" .. id
	local function done()
		return G.my[key] or o.done and o.done(G)
	end
	G.my[key] = nil
	if o.done and o.done(G) then
		return true
	end
	G.play({ { "flag", "on_" .. id } })
	if o.obj then
		G.play({ { "objective", o.obj } })
	end
	if MARK[id] then
		G.play({ { "mark", MARK[id] } })
	end
	local hint = G.time + 45
	while ok() and not done() do
		if not G.wait(0.15) then
			return false
		end
		if G.time > hint then
			hint = G.time + 60
			G.play({ { "hint" } })
		end
	end
	if ok() then
		G.play({ { "flag", "on_" .. id, false } })
	end
	return ok()
end
local function near(G, mark) -- farther than 14 studs away the next line waits for him
	local ok, at = live(G), C.places().mark(mark)
	if at and ((G.pos - at.Position) * Vector3.new(1, 0, 1)).Magnitude > 14 then
		G.play({ { "mark", mark } })
	end
	while ok() and at and ((G.pos - at.Position) * Vector3.new(1, 0, 1)).Magnitude > 14 do
		if not G.wait(0.2) then
			return
		end
	end
end
function C.text(G, id)
	G.play({ { "text", id, hand = true, wait = true } })
end
-- a scene of the script as it is written. o.hands = one entry per `hand` of the scene, in order: { use, obj =, before =, done =, after = fn(G) } or false (not today). o.with[id of a line] = fn(G) before it, o.near = mark, o.from = first entry
function C.scene(G, id, o)
	o = o or {}
	local ok, n = live(G), 0
	for i, e in ipairs(W.scenes[id].order) do
		if not ok() then
			return false
		end
		local skip = i < (o.from or 1)
		if e.hand then
			n += 1
			local h = o.hands and o.hands[n]
			if h and not skip then
				if h.before then
					h.before(G)
				end
				if not C.hand(G, h[1], h) then
					return false
				end
				if h.after then
					h.after(G)
				end
			end
			skip = skip or h == false
		end
		if skip then
			continue
		end
		if e.text then
			C.text(G, e.text)
		end
		if e.line then
			local w = o.with and o.with[e.line]
			if w then
				w(G)
			end
			if o.near then
				near(G, o.near)
			end
			G.play({ { "talk", W.lines[e.line].who, { e.line } } })
		elseif e.choice then
			G.chose[e.choice] = nil
			G.play({ { "choice", e.choice, wait = true } })
			local pick = e.options[math.max(1, G.chose[e.choice] or 1)] or e.options[1]
			if pick.flag then
				G.play({ { "fact", pick.flag }, { "flag", pick.flag } })
			end
			for _, t in ipairs(pick.texts or {}) do
				C.text(G, t)
			end
			G.chose[e.choice] = G.chose[e.choice] or 1
		elseif e.wait then
			G.wait(e.wait)
		end
	end
	return ok()
end
function C.man(G, who, mark, pose)
	G.play({ { "spawn", who } })
	if mark then
		G.wait(0.2)
		G.play({ { "order", who, "place", mark, pose } })
	end
end
function C.honk(G) -- the van at the curb, engine running, two honks
	G.play({ { "flag", "van" } })
	C.man(G, "ROSA", "VanSeat", "drive")
	G.play({ { "sound", "car_horn", "VanDoor" }, { "wait", 0.7 }, { "sound", "car_horn", "VanDoor" } })
end
-- LIFT, GET IN, the ride as far as the script has it, black
function C.van(G, id, o)
	o = o or {}
	C.honk(G)
	if not C.hand(G, "shutter", { obj = 5, done = function() return G.flags.shutter end }) then
		return false
	end
	local hand = { "van", obj = 5, after = function()
		G.play({ { "flag", "riding" }, { "objective", false } }) -- he sits: no pointer to what is left in the shop
		C.leave(G)
		G.play({ { "ride", "on", car = "Van", seat = "SeatPassenger" } })
	end }
	if not C.scene(G, id, { hands = { hand }, with = o.with }) then
		return false
	end
	G.play({ { "fade", "out", 1 }, { "wait", 1 }, { "ride", "off", at = "VanDoor" }, { "flag", "riding", false } })
	return true
end

-- ===== the lane: a gun is in his hand only at the line, five cans =====
local function lane(G)
	if G.my.lane == nil and not G.near("LaneShoot", 3.5) then
		return
	end
	if not G.my.lane and G.near("LaneShoot", 3.5) then
		local list = {}
		for _, g in ipairs(owned(G)) do
			if not G.flags["gun_" .. g[2]] and g[1] ~= "Knife" then
				table.insert(list, g[1])
			end
		end
		if #list > 0 then
			G.my.lane = list
			G.play({ { "peace", "off" } })
			for _, name in ipairs(list) do
				G.play({ { "give", name } })
			end
		end
	elseif G.my.lane and not G.near("LaneShoot", 6) then
		for _, name in ipairs(G.my.lane) do
			G.play({ { "take", name } })
		end
		G.my.lane = nil
		G.play({ { "peace", "on", pace = 9 } })
	end
end
local function cans(G)
	for i = 1, 5 do
		G.play({ { "flag", "broke_can" .. i, false } })
	end
	G.play({ { "count", "cans", false } })
end

function C.part(n, p)
	local on = {
		["use:cans"] = { cans },
		["look:square"] = { once = true, { "caption", "square" } }, ["look:hook"] = { once = true, { "caption", "hook" } },
		["look:ladder"] = { once = true, { "caption", "ladder" } }, ["look:box"] = { once = true, { "caption", "box" } },
		["away:photo3"] = { function(G) G.my.turned = true end },
	}
	for id in pairs(data.uses) do
		on["use:" .. id] = { function(G) G.my["u_" .. id] = true end }
	end
	for i = 1, 5 do
		on["broke:can" .. i] = { function(G)
			G.play({ { "count", "cans", "+1", 5, "CANS" } })
			if (G.counts.cans or 0) >= 5 then
				G.wait(4)
				cans(G)
			end
		end }
	end
	for _, key in pairs(GUN) do -- each gun shows its caption the first time it hangs
		on["use:gun_" .. key] = { function(G)
			local fact = "hung_" .. key
			if not G.facts[fact] then
				G.play({ { "fact", fact }, { "caption", key == "DEAGLEGOLD" and "gun_gold" or "gun_" .. string.lower(key) } })
			end
		end }
	end
	local beats = {}
	for name, run in pairs(p.beats) do
		beats[name] = { enter = { run } }
	end
	return { id = "H" .. n, version = 1, map = "Map_Hideout", place = p.place, start = p.start, data = data, on = on, beats = beats, papers = {}, tick = lane, after = p.after }
end
return C
