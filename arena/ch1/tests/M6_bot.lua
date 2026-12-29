-- plays Mission 6 (client). workspace attribute Run_: quiet loud falls wrong silent bags0 bags2 bags3 nodoor. Bot = puppets | real (the brains of the game, the bot shoots)
-- "WRONG ..." = something is not as it has to be: tests/M6_run.py counts them. Ways are found with the pathfinder between marks of the map: no place stands in here
local RS, Path = game:GetService("ReplicatedStorage"), game:GetService("PathfindingService")
local player = T.plr()
local remote, ask, more = RS:WaitForChild("Mission"), RS:WaitForChild("BotAsk", 20), RS:WaitForChild("M6Ask", 20)
local Places, Loot = require(RS:WaitForChild("Places")), require(RS:WaitForChild("Loot"))
local KIND, REAL = workspace:GetAttribute("Run_") or "quiet", workspace:GetAttribute("Bot") == "real"
local FACTS = { bags0 = { bags = 0 }, bags2 = { bags = 2 }, bags3 = { bags = 3 }, nodoor = { nuevoDead = true }, loud = { bags = 1 } }
T.script([[ shared.Use, shared.Held, shared.Hud = require(game.ReplicatedStorage.Use), require(game.ReplicatedStorage.Held), require(game.ReplicatedStorage.HudText) ]])
local function out(...) print(string.format("BOT %6.1f", T.now()), ...) end
local function wrong(...) out("WRONG", ...) end
local plan, mine = 0, {}
local said, did = {}, {} -- lines that were said, words of the director: "caption:pliers"
local function check() if mine[coroutine.running()] ~= plan then coroutine.yield() end end
local function nap(s) local e = os.clock() + (s or 0) repeat task.wait() check() until os.clock() >= e end
local function wait4(fn, seconds, what) local e = os.clock() + (seconds or 10) while not fn() do task.wait() check() if os.clock() > e then if what then wrong("never came:", what) end return false end end return true end
local function map() local n = workspace:GetAttribute("MapReady") return n and workspace:FindFirstChild(n) end
local function flag(n) return map() and map():GetAttribute("F_" .. n) end
local function heard(id, limit) return wait4(function() return said[id] end, limit or 30, id) end
local function lives(n) return ask:InvokeServer("alive", n) > 0 end
local function state(n) return more:InvokeServer("state", n) end
local function spot(x) return typeof(x) == "Vector3" and x or (Places.mark(x) or error("no mark " .. tostring(x))).Position end
local function line(to, limit) -- straight
	local e, stuck, last = os.clock() + (limit or 14), 0, T.root().Position
	while true do
		check()
		local d = (to - T.root().Position) * Vector3.new(1, 0, 1)
		if d.Magnitude < 1.1 then return true end
		player:Move(d.Unit)
		local dt = game:GetService("RunService").RenderStepped:Wait()
		stuck = (T.root().Position - last).Magnitude < 0.03 and stuck + dt or 0
		last = T.root().Position
		if stuck > 1.5 or os.clock() > e then player:Move(Vector3.zero) return false end
	end
end
local function go(...)
	for _, x in { ... } do
		local to = spot(x)
		local there = false
		for try = 1, 4 do
			local p = Path:CreatePath({ AgentRadius = 1.2, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 5 })
			pcall(p.ComputeAsync, p, T.root().Position - Vector3.new(0, 2.4, 0), to)
			local ok = true
			if p.Status == Enum.PathStatus.Success then
				for _, w in p:GetWaypoints() do if not line(w.Position, 8) then ok = false break end end
			else ok = line(to) end
			there = ok and math.abs(T.root().Position.Y - 3 - to.Y) < 5 and ((T.root().Position - to) * Vector3.new(1, 0, 1)).Magnitude < 3
			if there then break end
			nap(0.3)
		end
		if not there then wrong("no way to", tostring(x), "stands at", tostring(T.root().Position)) ask:InvokeServer("put", to.X, to.Y, to.Z) nap(0.3) end
	end
	player:Move(Vector3.zero)
end
local function crouch(on) if (player:GetAttribute("Crouch") == true) ~= on then T.crouch(on) ask:InvokeServer("crouch", on) end end
local function has(n) return flag(n) or player.Backpack:FindFirstChild(n) or T.char():FindFirstChild(n) end
local function usable(id) -- the rules of Props.client: may he see this word now?
	local u = Places.uses()[id]
	local lies = not u and Loot.list()[id]
	if lies then return map():GetAttribute("D_" .. lies.who) ~= nil, "nobody lies there" end
	if not u then return false, "no such use" end
	if map():GetAttribute("T_" .. id) then return false, "taken" end
	if u.beats and not table.find(u.beats, workspace:GetAttribute("Beat")) then return false, "not in this beat" end
	if not u.again and not u.toggle and u.flag and u.flag ~= "" and flag(u.flag) then return false, "done already" end
	for w in string.gmatch(u.need or "", "[^,]+") do
		local no = string.sub(w, 1, 1) == "!"
		if (has(no and string.sub(w, 2) or w) and true or false) == no then return false, "needs " .. w end
	end
	return true, u
end
local function use(id, no)
	local ok, u = usable(id)
	if no then if ok then wrong("a word that should not be there:", id) end return end
	if not wait4(function() ok, u = usable(id) return ok end, 6) then wrong("cannot use", id, tostring(u)) return end
	local at = type(u) == "table" and u.at or Loot.spot(nil, id).Position
	local d = (at - T.root().Position)
	if d.Magnitude > math.max(5.5, type(u) == "table" and (u.reach or 6) - 1 or 0) then
		local floor = Vector3.new(at.X, T.root().Position.Y - 3, at.Z)
		local p = floor - ((d * Vector3.new(1, 0, 1)).Unit * 3)
		if not line(p) then go(p) end
	end
	player:Move(Vector3.zero)
	local far = (at - T.root().Position).Magnitude
	if far > (type(u) == "table" and u.reach or 7) + 2.5 then wrong("too far for", id, string.format("%.1f", far)) end
	local hud = player.PlayerGui:FindFirstChild("HitHUD")
	T.look(at) local e = os.clock() + 14 -- (a paper shows no word while a timed answer stands on the screen) the real word has to stand on the screen, the real button is pressed
	while shared.Use.shown() ~= id and os.clock() < e do T.look(at) task.wait() check() end
	if shared.Use.shown() ~= id then wrong("no word on the screen for", id, "there is", tostring(shared.Use.shown()), "at", string.format("%.1f", far)) remote:FireServer("use", id) nap(0.4) return end
	out("PRESS", id, tostring(select(2, shared.Use.shown())))
	hud.UsePressed:Fire() nap((type(u) == "table" and u.hold or 0) + 0.15) hud.UseReleased:Fire() nap(0.6)
	if type(u) == "table" and (u.paper or u.photo) and not wait4(shared.Held.up, 2.5) then wrong("nothing in his hand:", id) end
	e = os.clock() + 12
	while shared.Held.up() and os.clock() < e do nap(1.6) shared.Held.close() end -- reads, turns the page, puts it away
	if shared.Held.up() then wrong("does not go out of his hand:", id) shared.Held.close(true) end
end
local function tell(id) remote:FireServer("event", id) nap(0.1) end
local function fall(n, how) if lives(n) then out(n, "falls") ask:InvokeServer("fall", n, how or "choke") nap(0.2) end end
local function hurt() out("I FALL at", workspace:GetAttribute("Beat")) ask:InvokeServer("hurt") nap(30) wrong("no new try came") end
local function set(n, x) if lives(n) then ask:InvokeServer("state", n, x) end end
local function fight(list, dmg, gap) -- real men: he shoots whom he sees, else he waits for him. true = all are down
	local e = os.clock() + 90
	local ray = RaycastParams.new()
	while os.clock() < e do
		check()
		local any
		for _, n in list do
			local m = Places.man(n)
			if m and not m:GetAttribute("Dead") and m:GetAttribute("State") ~= "beaten" then
				any = m
				ray.FilterDescendantsInstances = { player.Character, workspace.Enemies }
				local eye, to = T.root().Position + Vector3.new(0, 1.4, 0), m:GetPivot().Position + Vector3.new(0, 1, 0)
				if not workspace:Raycast(eye, to - eye, ray) then more:InvokeServer("hit", n, dmg or 34) nap(gap or 0.45) end
			end
		end
		if not any then return true end
		nap(0.15)
	end
	return false
end

-- ===== pieces =====
local P = {}
function P.hill()
	if KIND == "wrong" then use("rifle", true) use("van", true) end
	if FACTS[KIND] and FACTS[KIND].bags == 0 then nap(3) if lives("M6_6") then wrong("somebody goes home without a bag") end else heard("M6_6_01", 40) heard("M6_6_02", 20) end
	heard("M6_ROSA_03", 30)
	if KIND ~= "wrong" then wait4(function() return usable("van") end, 10, "the photo") use("van") end -- wrong: he does not take it, she gives it to him
	heard("M6_ROSA_01", 40) heard("M6_ELENA_01", 20)
	wait4(function() return flag("briefed") end, 20, "briefed")
	if not map():GetAttribute("T_photo5") then wrong("no photo 5") end
	use("rifle")
end
local function sniped(n) -- waits for the clap
	local c = did.cover or 0
	did["thunder"] = nil
	wait4(function() return did.thunder end, 14, "lightning") nap(1.45)
	if REAL then local h = more:InvokeServer("hit", n, 120) out("SHOT", n, tostring(h)) else local q = ask:InvokeServer("shot") fall(n, "shot") end nap(0.3)
end
function P.roof()
	go("Sniper") heard("M6_ELENA_06")
	for i = 1, 4 do sniped("M6_" .. i) if flag("hillHeard") then wrong("a shot under the thunder was heard") end end
end
function P.roof_loud()
	go("Sniper") nap(1) more:InvokeServer("shot") nap(1) if not flag("hillHeard") then wrong("nobody heard the shot") end
	for i = 1, 4 do nap(3) if REAL then more:InvokeServer("hit", "M6_" .. i, 120) else fall("M6_" .. i, "shot") end end
end
function P.down() go("CutTop", "CutLow", "Ditch", "UnderRoad") if FACTS[KIND] and FACTS[KIND].bags == 0 then if lives("home") then wrong("men go home without bags") end elseif not lives("home") then wrong("nobody goes home over the bridge") end go("GARDEN") use("cellar", true) use("chain") nap(1.2) end
function P.kitchen() -- from the gate to the kitchen door
	crouch(true) go("GardenHide2") heard("M6_10_07", 40) crouch(false)
	fall("M6_5") fall("M6_6G") go("NUEVO")
	heard("M6_YOU_01", 25) nap(1) go("KITCHEN")
end
function P.locked()
	go("GardenHide2") heard("M6_16_02", 60) use("kitchen", true) fall("M6_5") fall("M6_16") nap(1) use("key") nap(0.5) go("NUEVO") use("kitchen") nap(1) go("KITCHEN")
end
function P.switch() if KIND ~= "loud" then use("S1") end use("cellar") nap(1) go("SWITCH") use("switch") nap(20) wrong("still in the cellar") end
function P.marble(n)
	if REAL then -- up, one look, back down on the stairs of the cellar until the big man goes to look for himself, then crouched over the marble. After three falls: with the gun
		if (n or 1) > 3 then return P.marble_loud() end
		crouch(true) go("HALLM") local a = map().Areas:FindFirstChild("CELLARUP") go((a.CFrame * CFrame.new(-a.Size.X * 0.1, -a.Size.Y / 2 + 7, 0)).Position)
		wait4(function() return flag("heavyGone") or flag("loudHouse") end, 60, "the big man leaves") if flag("loudHouse") then return P.marble_loud() end nap(3)
		local function lit() -- a light looks this way
			for _, n in { "M6_7", "M6_8", "M6_9S" } do
				local m = Places.man(n)
				local d = m and (T.root().Position - m:GetPivot().Position)
				if d and d.Magnitude < 42 and d.Unit:Dot(m:GetPivot().LookVector) > 0.55 then return true end
			end
		end
		go("HALLM") local e = os.clock() + 25 while lit() and os.clock() < e do nap(0.1) end
		local p = Path:CreatePath({ AgentRadius = 1.2, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 4 })
		p:ComputeAsync(T.root().Position - Vector3.new(0, 2.4, 0), spot("CARDS"))
		for _, w in p:GetWaypoints() do line(w.Position, 8) local e2 = os.clock() + 4 while lit() and os.clock() < e2 and not flag("loudHouse") do player:Move(Vector3.zero) nap(0.1) end if flag("loudHouse") then return P.marble_loud() end end
		go("CARDS") return
	end
	crouch(true) go("HALLM") heard("M6_10_03", 45) wait4(function() return flag("heavyGone") end, 8, "the big man leaves") nap(4) go("CARDS") end
function P.marble_loud() go("HALLM") nap(1) if not REAL then nap(0.5) set(lives("M6_7") and "M6_7" or "M6_10", "combat") nap(9) -- the pair may have died in the garden if not lives("M6_11") then wrong("the men of the upper floor do not come") end end
	if REAL then more:InvokeServer("shot") fight({ "M6_7", "M6_8", "M6_9S", "M6_10", "M6_11", "M6_12", "M6_13" }) else for _, n in { "M6_7", "M6_8", "M6_9S", "M6_10", "M6_11", "M6_12", "M6_13" } do fall(n, "shot") end end
	if not flag("loudHouse") then wrong("nobody came down") end go("CARDS") end
function P.cards()
	crouch(true) go("M6_12") if not flag("loudHouse") then heard(FACTS[KIND] and (FACTS[KIND].bags or 1) >= 2 and "M6_11_03" or "M6_12_02", 20) end
	for _, n in { "M6_13", "M6_12", "M6_11" } do fall(n) end crouch(false)
	use("cards") heard("M6_ELENA_08", 8) nap(2.6)
	use("photo6") wait4(function() return map():GetAttribute("T_photo6") end, 3, "photo 6") nap(0.5)
	go("FloorC5") use("longdoor") nap(1.2) if not flag("buzzed") then wrong("no message at the third door") end go("LAMPS") nap(10) wrong("still at the door") end
function P.lamps()
	go("LAMPS") nap(4) if not lives("BODYGUARD") then wrong("nobody waits in the dark") end use("studydoor", true)
	for i = 1, 4 do go("Lamp" .. i) use("lamp" .. i) if i == 2 and not REAL then more:InvokeServer("flag", "lamp1", false) nap(0.4) end end
	if REAL then
		local tries = 0
		while lives("BODYGUARD") and tries < 14 do tries += 1 for i = 1, 4 do if not flag("lamp" .. i) then go("Lamp" .. i) use("lamp" .. i) end end
			local e = os.clock() + 6 while os.clock() < e and lives("BODYGUARD") do local _, at = state("BODYGUARD") if at and (at - T.root().Position).Magnitude < 40 then more:InvokeServer("hit", "BODYGUARD", 30) end nap(0.5) end end
	else fall("BODYGUARD", "shot") go("Lamp1") use("lamp1") end
	wait4(function() return flag("guardDown") end, 5, "guardDown") for i = 1, 4 do if not flag("lamp" .. i) then go("Lamp" .. i) use("lamp" .. i) end end
	go("Lamp4") use("studydoor") nap(1.2) go("STUDY") nap(10) wrong("still in the long room") end
function P.study()
	go("STUDY") if not flag("vargo2") then heard("M6_VARGO_01") end nap(4) wait4(function() return did["boss:VARGO:VARGO"] end, 8, "his line of life")
	if REAL then
		local ph, life = 1
		while state("VARGO") ~= "beaten" do
			check() local _, at, l, p = state("VARGO") if not at then break end if p ~= ph then ph = p out("PHASE OF VARGO", p, l) end
			if p == 3 then local me = T.root().Position if me.Z < spot("VargoHome1").Z then line(spot("VargoHome1"), 5) line(spot("BALCONY"), 5) end end
			ray = ray or RaycastParams.new() ray.FilterDescendantsInstances = { player.Character, workspace.Enemies }
			local eye = T.root().Position + Vector3.new(0, 1.4, 0) local d = at + Vector3.new(0, 1, 0) - eye
			if not workspace:Raycast(eye, d, ray) then more:InvokeServer("hit", "VARGO", 25) else for _, n in { "M6_14", "M6_15" } do if lives(n) then more:InvokeServer("hit", n, 40) end end end
			nap(0.8)
		end
	else
		if not flag("vargo2") then nap(3) more:InvokeServer("tell", "boss:VARGO:2") end
		if KIND == "bags3" then heard("M6_VARGO_16", 20) if lives("lights") then wrong("somebody came with a light") end elseif not flag("vargo3") then wait4(function() return lives("lights") end, 8, "two men with lights") heard("M6_VARGO_17", 15) end
		nap(1) if not flag("vargo3") then more:InvokeServer("tell", "boss:VARGO:3") end wait4(function() return flag("balconyOpen") end, 4, "the balcony") nap(1.5)
		go("BALCONY") ask:InvokeServer("state", "VARGO", "beaten") more:InvokeServer("tell", "beaten:VARGO")
	end
	nap(10) wrong("he does not give up")
end
function P.friday()
	use("hand", true) use("phone", true) nap(4)
	wait4(function() return flag("nutOut") end, 60, "the chain") use("phone", true) nap(KIND == "quiet" and 5 or 1) use("hand")
	wait4(function() return flag("rings") end, 150, "the phone") nap(5) use("phone") nap(90) wrong("no end")
end
local QUIET = { hill = P.hill, roof = P.roof, door = function() P.down() P.kitchen() end, switch = P.switch, marble = function(n) P.marble(n) end, cards = P.cards, lamps = P.lamps, study = P.study, friday = P.friday }
local function with(t) local r = table.clone(QUIET) for k, v in t do r[k] = v end return r end
local function first(a, b) return function(n) if n == 1 then a() hurt() else b(n) end end end
local RUNS = {
	quiet = QUIET, bags0 = QUIET, bags2 = QUIET, bags3 = QUIET, silent = QUIET,
	nodoor = with({ door = function() P.down() P.locked() end }),
	loud = with({ roof = P.roof_loud, marble = P.marble_loud, door = function() P.down()
		if REAL then more:InvokeServer("shot") fight({ "M6_5" }) nap(3) fight({ "M6_7", "M6_8" }) else set("M6_5", "combat") nap(6) if not lives("pair") then wrong("nobody comes out of the house") end fall("M6_5", "shot") fall("M6_7", "shot") fall("M6_8", "shot") end
		go("NUEVO") heard("M6_YOU_01", 30) nap(1) go("KITCHEN") end }),
	falls = with({ -- once at every checkpoint, in the study in every phase
		roof = first(function() go("Sniper") sniped("M6_1") end, P.roof),
		door = function(n) if n == 1 then P.down() nap(3) hurt() elseif n == 2 then if ((T.root().Position - spot("GARDEN")) * Vector3.new(1, 0, 1)).Magnitude > 6 then wrong("not at the gate after the fall") end go("GardenHide2") fall("M6_5") go("NUEVO") heard("M6_YOU_01", 25) nap(1) go("KITCHEN") end end,
		switch = first(function() nap(3) end, function() use("cellar") nap(1) go("SWITCH") use("switch") nap(25) wrong("still in the cellar") end),
		marble = first(function() go("HALLM") nap(3) set("M6_7", "combat") nap(1) end, function() if flag("loudHouse") then wrong("still loud after the fall") end P.marble() end),
		cards = first(function() nap(3) set("M6_11", "combat") nap(1) end, P.cards),
		lamps = first(function() nap(4) go("Lamp1") use("lamp1") nap(0.5) end, function() if flag("lamp1") then wrong("lamp 1 still burns") end P.lamps() end),
		study = function(n) if n == 1 then nap(6) hurt() elseif n == 2 then nap(6) more:InvokeServer("tell", "boss:VARGO:2") nap(2) hurt() elseif n == 3 then if not flag("vargo2") then wrong("phase 2 is lost") end heard("M6_VARGO_17", 15) more:InvokeServer("tell", "boss:VARGO:3") nap(2) hurt()
			else if not flag("vargo3") then wrong("phase 3 is lost") end P.study() end end,
	}),
	wrong = with({ -- everything in the wrong order
		door = function() go("CutTop", "CutLow", "Ditch", "UnderRoad", "GARDEN") nap(1) use("chain") go("NUEVO") heard("M6_YOU_01", 30) go("KITCHEN") end, -- walks through the call and past everybody
		switch = function() go("KITCHEN") use("S1") use("cellar") nap(1) go("SWITCH") go("KITCHEN") go("SWITCH") use("switch") nap(25) wrong("still in the cellar") end,
		marble = function() go("HALLM") nap(1) use("table") use("service") nap(1) go("DownServants") go("CARDS") nap(3) wrong("not upstairs") end, -- the back stairs at once
		cards = function() go("FloorC4") go("RoomFar" and "FloorC2") go("M6_13") go("M6_12") for _, n in { "M6_13", "M6_12", "M6_11" } do fall(n) end go("S2") use("S2") go("M6_12") use("cards") nap(0.4) use("photo6") nap(0.5) go("FloorC5") use("longdoor") nap(1) go("LAMPS") nap(10) wrong("still at the door") end,
		lamps = function() go("LAMPS") nap(4) use("studydoor", true) fall("BODYGUARD", "shot") nap(0.5) use("studydoor", true) for _, i in { 4, 2, 3, 1 } do go("Lamp" .. i) use("lamp" .. i) end go("Lamp4") use("studydoor") nap(1) go("STUDY") nap(10) wrong("still in the long room") end,
	}),
}
if KIND ~= "silent" then -- he taps. silent: the word on the screen runs out
	T.script([[ local H = require(game.ReplicatedStorage.HudText) H.choice = function() task.wait(0.6) return 1 end ]])
end

local R, count = RUNS[KIND], {}
local function on(what, a, b)
	if what == "phase" then
		out("PHASE", a, b and (b.id or b.cp) or "")
		if a == "down" or a == "loading" or a == "menu" then plan += 1 player:Move(Vector3.zero) end
		if a == "menu" and _G.LAST == "friday" then
			local book = ask:InvokeServer("book")
			local got = {} for k in book.photos do table.insert(got, k) end for k in book.secrets do table.insert(got, k) end table.sort(got)
			if not book.done.M6 then wrong("M6 is not done in his book") end if not book.photos["M6:photo5"] or not book.photos["M6:photo6"] then wrong("photos are missing") end
			if book.part ~= "H6" then wrong("the next part is", tostring(book.part)) end
			local lines = 0 for _ in said do lines += 1 end
			if KIND == "silent" and not said.M6_ELENA_07 then wrong("she does not answer herself") elseif KIND ~= "silent" and said.M6_ELENA_07 then wrong("she answers although he tapped") end
			out(string.format("END at %d:%02d, %d falls, %d lines said, book: %s", T.now() // 60, T.now() % 60, _G.falls or 0, lines, table.concat(got, " "))) out("DONE") task.delay(1.5, function() more:InvokeServer("stop") end)
		elseif a == "down" then _G.falls = (_G.falls or 0) + 1 end
	elseif what == "beat" then
		out("BEAT", a, b and "again" or "") plan += 1 count[a] = (count[a] or 0) + 1 _G.LAST = a T.crouch(false) ask:InvokeServer("crouch", false)
		local my, f = plan, R[a]
		if not f then wrong("no plan for beat", a) return end
		task.spawn(function() mine[coroutine.running()] = my task.wait(0.1) if b then nap(1.6) end f(count[a]) end)
	elseif what == "cp" then out("SAVED", a) elseif what == "secret" then out("FOUND", a, b)
	elseif what == "say" then said[b] = true out("SAYS", typeof(a) == "Instance" and a.Name or "-", b)
	elseif what == "do" then
		local w = {} for _, v in ipairs(a) do table.insert(w, tostring(v)) end
		did[table.concat(w, ":")] = true did[a[1]] = true
		if a[1] == "line" then said[a[2]] = true end
		if a[1] ~= "sound" then out("DO", table.concat(w, " ")) end
	end
end
remote.OnClientEvent:Connect(on)
T.untilTrue(function() return workspace:GetAttribute("Phase") end, 20, "the director")
task.wait(0.5)
if FACTS[KIND] then more:InvokeServer("facts", FACTS[KIND]) end
out("PLAY M6", KIND, REAL and "real" or "puppets")
local from = workspace:GetAttribute("From")
if from then more:InvokeServer("point", from) end
remote:FireServer("play", "M6", from ~= nil)
