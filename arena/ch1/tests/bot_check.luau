-- world.py check M2: is everything a mission names really there: words of the director, lines, messages, marks, boxes, uses, men, ways, scenes. Functions in the lists can not be read, only what stands there as a table
-- ID, ACTS, SHOWS (sets of words) come from world.py
local M = require(Missions:FindFirstChild(ID))
local Lines, Places, Loot = require(RSs.Lines), require(RSs.Places), require(RSs.Loot)
local D, n = M.data or {}, 0
local said = {}
local function bad(where, ...) local w = {} for i = 1, select("#", ...) do w[i] = tostring((select(i, ...))) end local t = where .. ": " .. table.concat(w, " ") if not said[t] then said[t] = true n += 1 rawprint(ID .. " " .. t) end end
workspace:SetAttribute("Mission", ID)
local marks, boxes, uses, things, paths, home = {}, {}, {}, {}, {}, M.map
for _, map in SS.Maps:GetChildren() do -- every map of the part stands there once, everything counts together
	map.Parent = workspace
	workspace:SetAttribute("MapReady", map.Name)
	marks[map.Name] = {}
	for _, f in { "Marks" } do for _, p in map:FindFirstChild(f) and map[f]:GetChildren() or {} do marks[p.Name] = true marks[map.Name][p.Name] = true end end
	if map:FindFirstChild("PlayerStart") then marks.PlayerStart = true end
	for name in D.marks or {} do marks[name] = true end
	for _, c in D.checkpoints or {} do if Places.mark(c.name) then marks[c.name] = true end end
	for name in Places.boxes() do boxes[name] = true end
	for id, u in Places.uses() do uses[id] = uses[id] or u.at ~= nil end
	for _, x in map:GetDescendants() do things[x.Name] = true end
	for name in D.drives or {} do paths[name] = paths[name] or #Places.path(name) > 1 end
	for _, f in map:FindFirstChild("Paths") and map.Paths:GetChildren() or {} do paths[f.Name] = true end
	map.Parent = SS.Maps
end
for id in Loot.list() do uses[id] = true end
for id in D.threads or {} do uses[id] = uses[id] or false end
local men, groups = D.men or {}, {}
for who, man in men do
	groups[man.group or who] = true
	if not man.at and not marks[man.mark or who] then bad("data.men." .. who, "no mark", man.mark or who) end
	if not man.kind then bad("data.men." .. who, "no kind, he becomes a Soldier") end
end
local function mark(where, name) if type(name) == "string" and not marks[name] and not men[name] and not string.match(name, "^Target%d") then bad(where, "no mark", name) end end
local function who(where, name) if name ~= nil and not men[name] and not groups[name] and name ~= "you" and name ~= "YOU" and name ~= "radio" and name ~= "phone" and name ~= "head" then bad(where, "nobody is called", name) end end
local function line(where, id) if type(id) == "string" and not Lines.get(id) then bad(where, "no line", id) end end
local TOOL = { Knife = 1, ["USP Compact"] = 1, ["USP Compact SD"] = 1, AKM = 1, ["Mini Uzi"] = 1, ["Remington 870"] = 1, ["Desert Eagle"] = 1, ["Gold Desert Eagle"] = 1, AWM = 1, M4A1 = 1 }
local scenes = Missions:FindFirstChild(ID .. "_Scenes") and require(Missions[ID .. "_Scenes"]) or {}
scenes = scenes.scenes or scenes
local W = {}
function W.spawn(at, a) for i = 2, #a do if not men[a[i]] then bad(at, "data.men has no", a[i]) end end end
local GOES = { walk = 1, turn = 1, sit = 1, leave = 1, place = 1, escape = 1, run = 1, story = 1, phone = 1, arriveLoud = 1, arriveQuiet = 1 } -- orders whose third word is a mark
function W.order(at, a) who(at, a[2]) if GOES[a[3]] then mark(at, a[4]) end end W.clear = function(at, a) who(at, a[2]) end W.act = W.clear
function W.walk(at, a) who(at, a[2]) mark(at, a[3]) end
function W.look(at, a) who(at, a[2]) if type(a[3]) == "string" and a[3] ~= "you" then mark(at, a[3]) end end
function W.talk(at, a) who(at, a[2]) for _, id in a[3] or {} do line(at, id) end end W.chatter = W.talk
function W.line(at, a) line(at, a[2]) if a[3] and a[3] ~= "radio" and a[3] ~= "phone" and a[3] ~= "head" and not things[a[3]] then mark(at, a[3]) end end
function W.text(at, a) for i = 2, #a do if not Lines.phone(a[i]) then bad(at, "no message", a[i]) end end end
function W.objective(at, a) if a[2] and not (Lines.word("objectives", a[2]) or Lines.word("objectives", tostring(a[2])) or type(a[2]) == "string") then bad(at, "no objective", a[2]) end end
for word, kind in { caption = "captions", hint = "hints" } do W[word] = function(at, a) if a[2] and not Lines.word(kind, a[2]) then bad(at, "no " .. word, a[2]) end end end
function W.choice(at, a) if type(a[3]) ~= "table" and not a.list and not Lines.word("choices", a[2]) then bad(at, "no choice", a[2]) end end
function W.place(at, a) mark(at, a[2]) end W.checkpoint, W.noise = W.place, W.place
function W.fail(at, a) if a[2] then mark(at, a[2]) end end
function W.go(at, a) if not M.beats[a[2]] then bad(at, "no beat", a[2]) end end
function W.give(at, a) if not TOOL[a[2]] then bad(at, "no tool", a[2]) end end W.take, W.ammo = W.give, W.give
function W.drive(at, a) if not things[a[2]] then bad(at, "no car", a[2]) end if a[3] and not paths[a[3]] then bad(at, "no way", a[3]) end end W.vehicle = W.drive
function W.ride(at, a) if a.car and not things[a.car] then bad(at, "no car", a.car) end if a.seat and not things[a.seat] then mark(at, a.seat) end mark(at, a.at) end
function W.map(at, a) if not SS.Maps:FindFirstChild(tostring(a[2])) then bad(at, "no map", a[2]) elseif a[3] and not marks[a[2]][a[3]] and not (D.marks or {})[a[3]] then bad(at, a[2], "has no mark", a[3]) end end
function W.scene(at, a) if not scenes[a[2]] and a[2] ~= "intro" and a[2] ~= "home" then bad(at, "no scene", a[2]) end end
function W.reinforce(at, a) for _, m in type(a[3]) == "table" and a[3] or { a[3] } do mark(at, m) end end
W["next"] = function(at, a) if a[2] and not Missions:FindFirstChild(a[2]) then bad(at, "no part", a[2]) end end
local function list(at, l)
	if type(l) ~= "table" then return end
	for i, a in ipairs(l) do
		if type(a) == "table" then
			local w = a[1]
			local spot = at .. " line " .. i .. " " .. tostring(w)
			if type(w) ~= "string" or not ACTS[w] and not SHOWS[w] then bad(spot, "nobody knows this word") elseif W[w] then W[w](spot, a) end
		elseif type(a) ~= "function" then bad(at .. " line " .. i, "is a " .. type(a)) end
	end
end
local E = {}
function E.enter(at, x) if not boxes[x] then bad(at, "no box", x) end end E.leave = E.enter
function E.use(at, x) if uses[x] == nil and not things[x] then bad(at, "no use", x) end end E.hold, E.free = E.use, E.use
function E.down(at, x) who(at, x) end E.seen, E.rounds, E.found, E.noticed = E.down, E.down, E.down, nil
function E.dead(at, x) if not groups[x] then bad(at, "no group", x) end end
function E.reached(at, x) local a, b = string.match(x, "^([^:]+):(.+)$") if a then who(at, a) mark(at, b) else bad(at, "is reached:WHO:mark") end end
function E.look(at, x) if not (D.looks or {})[x] then bad(at, "data.looks has no", x) end end
function E.car(at, x) if not things[string.match(x, "^[^:]+")] then bad(at, "no car", x) end end
E["after"] = function(at, x) if not tonumber(x) then bad(at, "after: needs seconds") end end
local function events(at, on)
	for name, l in on or {} do
		local e = string.gsub(name, "^event:", "")
		local kind, rest = string.match(e, "^(%w+):(.+)$")
		if kind and E[kind] then E[kind](at .. ' ["' .. name .. '"]', rest) end
		list(at .. ' ["' .. name .. '"]', l)
	end
end
if not M.beats[M.start] then bad("start", "no beat", M.start) end
if M.place then mark("place", M.place) end
for name, B in M.beats do list(name .. " enter", B.enter) events(name, B.on) end
events("every beat", M.on)
for name, l in D.looks or {} do if l.mark then mark("data.looks." .. name, l.mark) end end
for i, t in D.targets or {} do if type(t) == "string" then mark("data.targets " .. i, t) end end
for name, p in M.points or {} do if not M.beats[p.beat] then bad("points." .. name, "no beat", p.beat) end mark("points." .. name, p.cp or name) for _, w in p.alive or {} do who("points." .. name, w) end end
for _, c in D.checkpoints or {} do mark("data.checkpoints", c.name) end
local beats = 0 for _ in M.beats do beats += 1 end
rawprint(string.format("%s %s: %d beats, %d things that are not there", n == 0 and "OK " or "BAD", ID, beats, n))
