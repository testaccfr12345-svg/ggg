-- THE HIT, Mission 3 HIS EYES: the beats. case > three > bell > caps > seen > run > hold > book
-- Words: M3_Words (script). Men, uses, numbers: M3_Data. Talks: M3_Scenes. What his hands and eyes do (binoculars, bell, photo, strap, HOLD): M3_Play.client with M3_Kit, M3_Glass, M3_Bell, M3_Grip.
-- The client sees the flags of the map (F_..) and answers with events: glass:<WHO> he kept somebody in the middle · breath · bell:heard bell:twelve bell:thirteen · hit:<WHO> · strap:done · looked · lost
-- Flags that count later (field keep: they become facts): bellMiss = Vargo's men heard a shot, or the red cap could count thirteen · letGo = he put the gun away
local data = require(script.Parent.M3_Data)
local Scenes = require(script.Parent.M3_Scenes)
local W = require(script.Parent.M3_Words)
local SSS, SS = game:GetService("ServerScriptService"), game:GetService("ServerStorage")

local FAR = { "M3_1", "M3_2", "M3_3" }
local LOFT = { "M3_4", "M3_5", "M3_6", "M3_7" }
local S = {} -- what has happened since this beat or the case began. What has to survive a fall stands in the flags
local function hub()
	return require(SSS.EnemyHub)
end
local function set(name, v)
	return { "flag", name, v == nil or v }
end
local function tell(name) -- an event of the whole mission: its list goes on when the beat changes
	return function(G)
		G.event(name)
	end
end
local function where(name) -- feet of a mark
	local p = hub().mark(name)
	return p and p.Position - Vector3.new(0, 0.5, 0)
end
local function man(who)
	local m = hub().first(who)
	return m, m and m:FindFirstChild("HumanoidRootPart")
end
local function cap(off) -- the red cap on his head (part Hat of the man): under it there is only hair
	local m = man("SPY")
	local hat = m and m:FindFirstChild("Hat", true)
	for _, p in hat and { hat, table.unpack(hat:GetDescendants()) } or {} do
		if p:IsA("BasePart") then
			p.Transparency = off and 1 or 0
		end
	end
end
local function standing(G) -- how many of the three are still on their roofs
	local n = 0
	for _, who in ipairs(FAR) do
		n += G.alive(who)
	end
	return n
end
local function there(name) -- a gun that is not in the game yet costs only itself: the bell has a shot of its own then
	return SS.Tools:FindFirstChild(name) ~= nil
end
local function give(name)
	return function(G)
		if there(name) then
			G.play({ { "give", name } })
		end
	end
end
local function clear(...)
	local names = { ... }
	return function()
		for _, who in ipairs(names) do
			hub().clear(who, hub().bodies())
		end
	end
end
local function drop(who) -- his client saw the bullet meet him
	return { again = true, function()
		local m, root = man(who)
		local h = m and m:FindFirstChildOfClass("Humanoid")
		if h then
			m:SetAttribute("HitFrom", root.Position + Vector3.new(0, 0, 20))
			h:TakeDamage(1e4)
		end
	end }
end

-- ===== the marks of the run, read from the map: they may move without a word in here
local way -- { names in order, call = he telephones from there on, last = the roof before the unfinished house }
local function marks()
	way = {}
	while where("Run" .. #way + 1) do
		local name = "Run" .. #way + 1
		local p = hub().mark(name)
		table.insert(way, name)
		way.call = p:GetAttribute("Call") and name or way.call
		way.last = p:GetAttribute("By") == "jump" and way[#way - 1] or way.last
		way.sets = way.sets or {}
		way.sets[name] = p:GetAttribute("Sets") -- something happens in front of him there: a door is pulled shut, he throws a sheet of tin over
	end
end
local function ahead(name, far) -- the first mark of his way that lies more than `far` behind this place
	local at, best, d = where(name), 1, 1e9
	for i, r in ipairs(way) do
		local x = (where(r) - at).Magnitude
		if x < d then
			best, d = i, x
		end
	end
	for i = best, #way do
		if (where(way[i]) - at).Magnitude > far then
			return way[i]
		end
	end
	return way[#way]
end

-- ===== LAUNDRY: the case
local case = {
	enter = {
		function()
			S = { found = {} }
			local a, b = where("M3_3"), where("M3_3b")
			for _, l in ipairs(a and b and data.loops.M3_3 or {}) do
				l.speed = (a - b).Magnitude / 9 -- nine seconds each way, however long the map makes his roof
			end
		end,
		{ "checkpoint", "CASE", now = true }, { "peace", "on", pace = 12 }, { "objective", 1 }, { "music", "PLACE" },
		{ "spawn", "M3_1", "M3_2", "M3_3", "SQUARE", "SPY" }, { "act", "SPY", "write", 900, { hold = "book" } },
		{ "wait", 1 }, { "text", "M3_U01", wait = true }, tell("post"),
	},
	on = {
		["use:putdown"] = { set("casedown") },
		["use:case"] = { set("case") },
		["use:glass"] = { set("glass"), { "caption", "glass" }, { "text", "M3_U03" }, { "go", "three" } },
		["after:15"] = { function(G)
			if not G.flags.case then
				G.run({ { "hint" } })
			end
		end },
		["after:25"] = { function(G)
			if not G.flags.case then
				G.run({ { "text", "M3_U02" } })
			end
		end },
		["after:55"] = { { "hint" }, { "mark", "CASE", 8 } },
	},
}

-- ===== three men on the roofs
local function found(who)
	return { function()
		S.found[who] = true
	end }
end
local function missing()
	for _, who in ipairs(FAR) do
		if not S.found[who] then
			return who
		end
	end
	return nil
end
local three = {
	enter = { { "objective", 2 } },
	tick = function(G)
		local t, who = G.time, missing()
		if not S.wave and S.posted and (S.found.M3_2 or t > 20) then -- Hotel looks back at him. At the latest after 20 s the glass is led there
			S.wave = true
			G.run({ set("lead", not S.found.M3_2 and "M3_2"), { "wait", S.found.M3_2 and 0.2 or 1.6 }, tell("wave") })
		elseif S.waved and who and not S.shade and t > S.waved + 15 then
			S.shade = true
			G.event("shade")
		elseif S.shaded and who and not S.told and t > S.shaded + 25 then
			S.told = t
			G.run({ { "text", "M3_U04" } })
		elseif S.told and who and t > S.told + 20 then -- the glass is led to whoever is still missing
			S.told = t
			G.run({ { "mark", who, 5 }, set("lead", who), { "wait", 4 }, set("lead", false) })
		elseif S.waved and not who and not S.noon and (not S.shade or S.shaded) then
			S.noon = true
			G.event("noon")
		end
	end,
	on = {
		["after:8"] = { function(G)
			if not next(S.found) then
				G.run({ { "hint" } })
			end
		end },
		["after:30"] = { function(G)
			if missing() then
				G.run({ { "hint" } })
			end
		end },
		["glass:M3_1"] = found("M3_1"), ["glass:M3_2"] = found("M3_2"), ["glass:M3_3"] = found("M3_3"),
		["done:wave"] = { set("lead", false), { "choice", "wave", wait = true } },
		["chose:wave:1"] = Scenes.answer("wave", 1, { acts = { [4] = { { "look", "M3_2", false } } }, done = "waved" }),
		["chose:wave:2"] = Scenes.answer("wave", 2, { acts = { [4] = { { "look", "M3_2", false } } }, done = "waved" }),
		["done:waved"] = { function(G)
			S.waved = G.time
		end },
		["done:shade"] = { function(G)
			S.shaded = G.time
		end },
		["done:noon"] = { { "go", "bell" } },
	},
}

-- ===== the bell. The strokes run on the client: only there a shot and a stroke are the same moment
local function over(G, seconds) -- the rifle goes down
	if not S.leaves then
		S.leaves = true
		G.run({ { "wait", seconds }, { "go", "caps" } })
	end
end
local bell = {
	enter = {
		function()
			S.leaves, S.heard = nil, nil
		end,
		{ "checkpoint", "BELL", now = true }, set("lead", false), { "objective", 5 }, { "music", "SILENCE" },
	},
	tick = function(G)
		if G.flags.rifle and standing(G) == 0 then
			over(G, 1.8)
		end
	end,
	on = {
		["use:rifle"] = {
			set("rifle"), give("AWM"), function(G)
				if there("AWM") then
					G.run({ { "peace", "off" } })
				end
			end,
			{ "checkpoint", "BELL", now = true, least = { AWM = { 5, 15 } } }, { "caption", "rifle" }, { "hint" },
		},
		["after:30"] = { function(G)
			if not G.flags.rifle then
				G.run({ { "mark", "CASE", 8 } })
			end
		end },
		["breath"] = { tell("still") },
		["bell:heard"] = { function(G)
			S.heard = true
			G.run({ set("bellMiss"), set("heard"), { "hint" } })
			for _, who in ipairs({ "M3_2", "M3_1", "M3_3" }) do -- one line in all: the first who still stands
				if G.alive(who) > 0 then
					G.event("heard:" .. who)
					break
				end
			end
			for _, who in ipairs(FAR) do
				hub().order(who, "attack")
			end
			over(G, 12)
		end },
		["bell:twelve"] = { { "text", "M3_U06" } },
		["bell:thirteen"] = { set("bellMiss"), set("thirteen") }, -- she rings on until all three are down. The red cap has counted, too
		["bell:creak"] = { again = true, { "cover", 1.3 } }, -- while it sounds nobody hears a shot
		["hit:M3_1"] = drop("M3_1"), ["hit:M3_2"] = drop("M3_2"), ["hit:M3_3"] = drop("M3_3"),
	},
}

-- ===== the square: who wears Marco's cap
local function people(fn) -- everybody of the square
	for _, m in ipairs(workspace:FindFirstChild("Crowd") and workspace.Crowd:GetChildren() or {}) do
		if m:IsA("Model") then
			fn(m)
		end
	end
end
local caps = {
	enter = {
		function(G)
			S.cap = nil
			if there("AWM") then
				G.play({ { "take", "AWM" } })
			end
			for _, who in ipairs(FAR) do -- who still stands up there has lost him
				hub().order(who, "calm")
			end
		end,
		{ "peace", "off" }, function(G) -- (no "peace" and no "safe" here: they hold his "act", the binoculars need it and hold it themselves) the rifle goes down: one blink, then he stands where the wall is low and the whole square lies below him
			if not G.near("BELL", 4) then
				G.play({ { "blink", 0.45 }, { "wait", 0.15 }, { "place", "BELL", cut = true } })
			end
		end, { "objective", 3 }, { "music", "PLACE" },
		function(G)
			if G.flags.heard then -- nobody talks any more, they go home with their eyes on the ground. One red cap stands still
				hub().order("SQUARE", "uneasy", "BELL")
				G.run({ { "text", "M3_U07" }, { "look", "SPY", "you" }, set("lead", "SPY"), { "wait", 3.2 }, Scenes.say("M3_YOU_04"), { "wait", 0.6 }, { "go", "seen" } })
			elseif G.flags.thirteen then -- everybody looks up at the tower, he looks at you
				local up = where("BellHands") + Vector3.new(0, 4, 0)
				people(function(m)
					m:SetAttribute("LookAt", up)
				end)
				G.run({ { "look", "SPY", "you" }, { "wait", 1.4 }, set("lead", "SPY"), { "wait", 2 }, Scenes.say("M3_YOU_04"), { "wait", 0.6 }, { "go", "seen" } })
			else
				G.event("five")
			end
		end,
	},
	on = {
		["glass:MarcoFrame"] = { tell("frame") },
		["glass:ELENA"] = { { "act", "ELENA", "read_phone", 3, { hold = "phone" } }, { "text", "M3_U09" } },
		["glass:SPY"] = { function(G)
			if S.cap or G.flags.bellMiss then
				return
			end
			S.cap = true -- he turns a page: the peak comes into the sun
			G.play({ set("lead", false), { "act", "SPY", "turn_page", 1.2 }, { "wait", 0.7 }, set("print") })
			G.play(Scenes.list("thumb", { acts = { [2] = { { "act", "SPY", "shut_book", 0.6 }, { "look", "SPY", "M3_1" } }, [3] = { { "look", "SPY", "M3_2" } }, [4] = { { "look", "SPY", "M3_3" } }, [5] = { { "look", "SPY", "you" } } }, done = false }))
			G.play({ { "go", "seen" } })
		end },
		["after:15"] = { function(G) -- out of the church, to the frame on the stall. When something was heard she stays inside
			if not G.flags.bellMiss then
				G.play({ { "spawn", "ELENA" }, { "order", "ELENA", "hold", "phone" }, { "walk", "ELENA", "ELENA", 4.4 } })
			end
		end },
		["after:40"] = { { "text", "M3_U08" } },
		["after:65"] = { { "hint" }, { "mark", "SPY", 6 } },
		["after:90"] = { function(G) -- it is past twelve and nobody brings his money: he looks up by himself
			if not S.cap then
				S.cap = true
				G.play({ { "look", "SPY", "you" }, set("lead", "SPY"), { "wait", 1.6 }, set("print"), Scenes.say("M3_YOU_04"), { "wait", 1.2 }, { "go", "seen" } })
			end
		end },
	},
}

-- ===== he takes your picture
local seen = {
	enter = {
		{ "safe", "on" }, set("lead", "SPY"), { "look", "SPY", "you" }, { "music", "SILENCE" }, { "wait", 0.6 }, { "act", "SPY", "lift_phone", 1.8, { hold = "phone", look = "you" } }, { "wait", 1.2 },
		set("photo"), { "wait", 0.7 }, set("awningdoor"), { "order", "SPY", "walk", "SpyIn", { speed = 12, face = false } }, { "wait", 1.1 }, { "go", "run" },
	},
}

-- ===== over the roofs
local run
local function chase(G) -- up the stairs of the next house and out of its door, or a good piece ahead of you after the cable
	local spy = function(...)
		hub().order("SPY", ...)
	end
	spy("hold", G.flags.half and "none" or "phone")
	if G.flags.half then
		local from = ahead("CABLE", 24)
		spy("place", from)
		spy("escape", from, { speed = 23, near = 30 })
		return
	end
	spy("place", "SpyBorn")
	local stop = G.time + W.scenes.m3_loft.order[1].wait
	local n = 0
	while G.time < stop and (G.pos - where("SpyOut")).Magnitude > 40 do -- you are quick: he comes at once
		n += 1
		if n % 4 == 0 then
			G.run({ { "sound", "step_concrete", "SpyBorn" } })
		end
		if not G.wait(0.1) then
			return
		end
	end
	G.play({ set("spydoor"), { "wait", 0.15 } })
	spy("place", "SpyOut")
	spy("escape", "Run1", { speed = 23, near = 30 })
	G.event("loft")
	G.play({ { "wait", 1.4 }, { "order", "M3_5", "look", "you" }, { "wait", 1.6 }, { "order", "M3_5", "attack" }, { "wait", 0.6 }, { "order", "M3_4", "attack" } })
end
local function things(G) -- the flags of the marks he passes
	for name, flag in pairs(way.sets) do
		G.play({ set(flag, false) })
		run.on["reached:SPY:" .. name] = { set(flag) }
	end
end
local function roof(n) -- the last one he stood on: there he climbs up again
	return { again = true, function()
		S.roof = n
	end }
end
run = {
	enter = {
		clear("M3_1", "M3_2", "M3_3", "SQUARE", "ELENA"), { "peace", "off" }, { "body", "LongBreath" }, { "safe", "off" }, set("lead", false), set("eastopen"), { "objective", 4 }, { "music", "PULSE fast" },
		{ "checkpoint", "RUN", now = true, least = { ["USP Compact"] = { 12, 12 }, ["USP Compact SD"] = { 12, 12 } } },
		{ "spawn", "M3_4", "M3_5" }, function(G)
			if G.flags.bellMiss then
				G.play({ { "spawn", "M3_6", "M3_7" } })
			end
		end,
		{ "hint" }, function(G)
			S.roof = G.flags.half and 6 or 0
			S.falls, S.call, S.here = nil, nil, nil
			marks()
			things(G)
			chase(G)
		end,
	},
	tick = function(G) -- his talk on the phone and his call depend on where he is, the marks belong to the map
		local _, root = man("SPY")
		if not root then
			return
		end
		local function by(name)
			return name and (where(name) - root.Position) * Vector3.new(1, 0, 1)
		end
		local a, b = by(way.call), by(way.last)
		if a and a.Magnitude < 5 and not S.call and not G.flags.half then
			S.call = true
			G.event("call")
		elseif b and b.Magnitude < 5 and not S.here then
			S.here = true
			G.event("here")
		end
	end,
	on = {
		["use:cable"] = { again = true, set("strap"), { "caption", "strap" }, { "hint" } },
		["strap:done"] = { again = true, { "hint" }, set("strap", false), set("half"), { "checkpoint", "CABLE", now = true, least = { ["USP Compact"] = { 12, 12 }, ["USP Compact SD"] = { 12, 12 } } } },
		["enter:FALL"] = { again = true, function(G)
			if S.falls then
				return
			end
			S.falls = true
			G.play({ { "safe", "on" }, set("strap", false), { "place", (S.roof or 0) > 0 and "Back" .. S.roof or "RUN" }, { "wait", 0.4 }, { "safe", "off" } })
			S.falls = nil
		end },
		["enter:SHELL"] = { { "go", "hold" } },
	},
}
for n = 1, 20 do -- as many as the map has
	run.on["enter:R" .. n] = roof(n)
end

-- ===== the unfinished house: hold him
local redcap = { -- what the two do while they talk. The numbers and pauses are the script's
	["M3_SPY_10"] = { { "look", "SPY", "you" }, { "act", "SPY", "look_past", 1.2 } },
}
redcap[Scenes.at("redcap", "M3_SPY_10") - 1] = { set("capDown"), function()
	cap(true)
end, { "look", "SPY", "CapFalls" } } -- the pause in which the cap sails down: both look after it
local after = {
	["M3_SPY_12"] = { { "look", "SPY", false } },
	["M3_YOU_06"] = { { "look", "SPY", "CapFalls" } },
	["M3_SPY_13"] = { { "act", "SPY", "touch_head", 1.2 } },
	["M3_SPY_14"] = { { "order", "SPY", "walk", "SpySit", { speed = 3, face = true } }, { "act", "SPY", "hold_cup", 5 } },
	["M3_SPY_15"] = { { "order", "SPY", "pose", "sit_floor" }, { "look", "SPY", false } },
	["M3_SPY_16"] = { { "act", "SPY", "let_cup_go", 3 } },
	["M3_SPY_17"] = { { "look", "SPY", "you" }, { "act", "SPY", "nod", 0.8 } },
	["M3_SPY_18"] = { { "act", "SPY", "show_hands", 1.4 } },
	["M3_SPY_32"] = { { "look", "SPY", "you" }, { "act", "SPY", "touch_pocket", 1.6 } },
	["M3_SPY_33"] = { { "order", "SPY", "pose", "stand" }, { "order", "SPY", "walk", "SpyDoor", 4 } },
}
after[Scenes.at("redcap", "M3_YOU_09") - 1] = { { "look", "SPY", "you" } } -- your phone buzzes, he reads it upside down
local GUN = Scenes.at("redcap", "gun")
local LEAVES = { { "order", "SPY", "leave", "SpyGone", 6 } } -- while his steps are heard on the stairs
local hold = {
	enter = { { "body", "LongBreath", "off" },
		{ "safe", "on" }, function(G)
			G.play({ set("strap", false), set("half"), set("edge"), set("edgeGone") })
			S.uzi, S.done, S.pulled, S.turned = nil, nil, nil, nil
			if #hub().men("SPY") == 0 then
				G.play({ { "spawn", "SPY" } })
			end
		end,
		clear(table.unpack(LOFT)),
		{ "checkpoint", "SHELL", now = true, least = { ["USP Compact"] = { 12, 12 }, ["USP Compact SD"] = { 12, 12 } } }, { "safe", "off" }, { "music", "SILENCE" }, { "objective", 4 },
		function()
			cap(false)
			hub().order("SPY", "hold", "none")
			hub().order("SPY", "place", "SpyHang", "hang")
			hub().order("SPY", "look", "you")
			local _, root = man("SPY")
			if root then
				root.Anchored = true -- he hangs, there is nothing under his feet. PULL lets him go
			end
		end,
	},
	tick = function(G)
		if S.uzi and not S.done and G.alive("UZI") > 0 and G.time > S.uzi then -- he is at the edge and sees who hangs there: black
			S.done = true
			G.run({ set("lost") })
		end
	end,
	on = {
		["use:grab"] = { set("grab"), { "hint" }, { "wait", 1.2 }, function(G)
			G.play(Scenes.list("redcap", { from = "M3_SPY_09", to = "M3_SPY_10", acts = redcap, done = false }))
			G.play({ set("stairdoor"), { "spawn", "UZI" }, { "wait", 0.35 } })
			local to = where("UziEdge") or where("Hold")
			local d = (where("UZI") - to).Magnitude
			S.uzi = G.time + data.edge + 0.4
			hub().order("UZI", "walk", where("UziEdge") and "UziEdge" or "Hold", { speed = d / data.edge })
		end },
		["shot"] = { again = true, function(G) -- missed: now he turns to you, and that takes him longer than the edge
			if S.uzi and not S.turned and G.wait(0.3) and G.alive("UZI") > 0 then
				S.turned = true
				S.uzi += 5
				hub().order("UZI", "attack")
			end
		end },
		["down:UZI"] = { function(G)
			S.done = true
			if S.pulled then
				return
			end
			G.play({ { "wait", 0.5 }, set("canPull") })
			G.play({ Scenes.say("M3_SPY_11") })
		end },
		["use:pull"] = { again = true, function(G)
			if not G.flags.canPull or S.pulled then
				return
			end
			S.pulled = true
			local _, root = man("SPY")
			if root then
				root.Anchored = false
			end
			G.play({ { "safe", "on" }, set("pulled"), { "blink", 0.4 }, { "place", "Pulled", cut = true }, { "order", "SPY", "place", "SpyUp" }, { "order", "SPY", "pose", "lie" }, set("bookLies"), { "wait", 0.8 }, { "peace", "on", pace = 9 } })
			G.play(Scenes.list("redcap", { from = Scenes.at("redcap", "pull") + 1, to = GUN - 1, acts = after, done = false }))
			G.play({ { "choice", "gun", wait = true } })
		end },
		["chose:gun:1"] = Scenes.answer("redcap", 1, { acts = { [GUN + 1] = LEAVES }, done = "gone" }),
		["chose:gun:2"] = Scenes.answer("redcap", 2, { acts = { [GUN + 1] = LEAVES }, done = "gone" }),
		["done:gone"] = { { "go", "book" } },
	},
}
table.insert(hold.on["chose:gun:2"], 1, set("letGo"))

-- ===== his notebook, and the one answer
local function asks(G) -- her first question. Once, when he has read it or did not want to
	if S.asked then
		return
	end
	S.asked = true
	G.run({ { "text", "M3_U11", wait = true }, { "choice", "answer", wait = true } })
end
local book = {
	enter = {
		{ "safe", "on" }, clear("SPY", "UZI"), { "peace", "off" }, { "objective", 6 }, { "music", "PLACE" }, set("canPull", false), set("bookLies"),
		function()
			S.asked, S.sent, S.reads = nil, nil, nil
		end,
		{ "checkpoint", "END", now = true },
	},
	tick = function(G)
		if not S.asked and G.time > (S.reads and 40 or 25) then
			asks(G)
		elseif S.sent and G.time > S.sent + 8 then
			G.event("looked")
		end
	end,
	on = {
		["use:uzi"] = { { "give", "Mini Uzi" }, { "caption", "uzi" }, set("uzi") },
		["after:15"] = { function(G) -- hint times of READ_THROUGH: when a hint shows by itself the first time
			if not S.reads then
				G.run({ { "hint" } })
			end
		end },
		["use:book"] = { { "objective", false }, { "secret", "book" }, function()
			S.reads = true
		end },
		["away:book"] = { { "wait", 2.4 }, asks },
		["chose:answer:1"] = { { "text", "M3_Y01" }, { "wait", 1.8 }, { "text", "M3_U12" }, set("capDown", false), set("sent"), function(G)
			S.sent = G.time
		end },
		["looked"] = { { "wait", 1.6 }, function(G)
			if not G.has("Mini Uzi") then -- he left it lying: Rosa brings it along, he has it from the next mission on
				G.play({ { "give", "Mini Uzi" } })
			end
		end, { "finish" } },
	},
}

local on = { -- in every beat: what somebody says goes on while the next beat begins
	["use:posts"] = { once = true, { "secret", "posts" } },
	["post"] = Scenes.list("post", { acts = {
		["M3_2_01"] = { { "look", "M3_2", "you" } }, ["M3_2_02"] = { { "look", "M3_2", false } }, ["M3_2_03"] = { { "act", "M3_2", "read_phone", 2.5 } },
	} }),
	["done:post"] = { function()
		S.posted = true
	end },
	["wave"] = Scenes.list("wave", { to = "M3_2_06", acts = {
		["M3_2_05"] = { { "look", "M3_2", "you" }, { "act", "M3_2", "shade_eyes", 2 } }, ["M3_2_06"] = { { "act", "M3_2", "lift_hand", 3 } },
	} }),
	["shade"] = Scenes.list("shade", { acts = { ["M3_2_09"] = { { "look", "M3_2", "M3_1" } }, ["M3_2_10"] = { { "look", "M3_2", "M3_3" } } } }),
	["noon"] = Scenes.list("noon", { acts = { ["M3_1_05"] = { { "act", "M3_1", "look_watch", 1.6 } }, ["M3_2_12"] = { { "look", "M3_2", "you" } } } }),
	["still"] = Scenes.list("still", { from = "M3_MARCO_01" }),
	["five"] = Scenes.list("five"),
	["done:five"] = { { "hint" } },
	["frame"] = Scenes.list("frame", { acts = { [2] = { set("near", "MarcoFrame") }} }),
	["lost"] = { { "fail" } }, -- too far behind him, or he let go: black, and once more from the checkpoint
	["done:frame"] = { set("near", false) },
	["loft"] = Scenes.list("loft", { from = 2 }), -- the first pause are his steps in the stairs
	["call"] = Scenes.list("call", { acts = { ["M3_SPY_03"] = { { "order", "SPY", "hold", "phone" } }, ["M3_SPY_07"] = { { "order", "SPY", "hold", "none" } } } }),
	["here"] = Scenes.list("here"),
}
for _, who in ipairs(FAR) do
	for i, e in ipairs(W.scenes.m3_heard.order) do
		if e.line and W.lines[e.line].who == who then
			on["heard:" .. who] = Scenes.list("heard", { from = i, to = i, done = false })
		end
	end
end

local HAS = { { "Knife", -1, -1 }, { "USP Compact", 12, 36 } }
return {
	id = "M3", version = 1, place = "CASE", start = "case", data = data, on = on,
	people = { "M3_1", "M3_2", "M3_3", "M3_4", "M3_5", "UZI" }, papers = { "posts", "book" }, keep = { "bellMiss", "letGo" },
	points = { -- workspace attribute Start = "M3:BELL": right there (tests)
		BELL = { have = { { "Knife", -1, -1 }, { "USP Compact", 12, 36 }, { "AWM", 5, 15 } }, beat = "bell", flags = { casedown = true, case = true, glass = true, rifle = true }, alive = { "M3_1", "M3_2", "M3_3", "SQUARE", "SPY", "ELENA" } },
		RUN = { have = HAS, beat = "run", flags = { casedown = true, case = true, glass = true, rifle = true, eastopen = true }, alive = { "SPY" } },
		CABLE = { have = HAS, beat = "run", flags = { casedown = true, case = true, glass = true, rifle = true, eastopen = true, half = true }, alive = { "SPY" } },
		SHELL = { have = HAS, beat = "hold", flags = { casedown = true, case = true, glass = true, rifle = true, eastopen = true, half = true }, alive = { "SPY" } },
		END = { have = HAS, beat = "book", flags = { casedown = true, case = true, glass = true, rifle = true, eastopen = true, half = true, edge = true, bookLies = true }, alive = {} },
	},
	beats = { case = case, three = three, bell = bell, caps = caps, seen = seen, run = run, hold = hold, book = book },
}
