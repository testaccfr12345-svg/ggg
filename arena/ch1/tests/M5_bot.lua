-- plays Mission 5 (client). workspace attribute Run_ = quiet roof loud wrong falls put (tests/M5_run.py says what they are), Look_ = true: takes pictures on the way.
-- It walks by path finding from mark to mark, uses things, does what his hands would do, and says who wins (BotAsk of bot_men.lua). "WRONG ..." = something is not as it has to be
local RS = game:GetService("ReplicatedStorage")
local PFS = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")
local player = T.plr()
local remote, ask = RS:WaitForChild("Mission"), RS:WaitForChild("BotAsk", 20)
local KIND = workspace:GetAttribute("Run_") or "quiet"
local REAL = workspace:GetAttribute("Bot") == "real"
local Places = require(RS:WaitForChild("Places"))
local function out(...) print(string.format("BOT %6.1f", T.now()), ...) end
local function wrong(...) out("WRONG", ...) end
local plan, mine, said, saw = 0, {}, {}, {}
local function check() if mine[coroutine.running()] ~= plan then coroutine.yield() end end
local function nap(s) local e = os.clock() + (s or 0) repeat task.wait() check() until os.clock() >= e end
local function map() return Places.map() end
local function flag(n) local m = map() return m and m:GetAttribute("F_" .. n) end
local function wait4(fn, s, what) local e = os.clock() + (s or 10) while not fn() do nap(0.05) if os.clock() > e then wrong("never came:", what) return false end end return true end
local function heard(id, s) return wait4(function() return said[id] end, s or 20, id) end
local function is(what, a, b) if a ~= b then wrong(what, "is", tostring(a), "must be", tostring(b)) end end
local function straight(p, s)
	local e, last, stuck = os.clock() + (s or 12), T.root().Position, 0
	while true do
		check()
		local at = T.root().Position
		local d = (p - at) * Vector3.new(1, 0, 1)
		if d.Magnitude < 1.1 then return true end
		player:Move(d.Unit)
		local dt = RunService.RenderStepped:Wait()
		stuck = (T.root().Position - last).Magnitude < 0.02 and stuck + dt or 0
		last = T.root().Position
		if stuck > 1.5 or os.clock() > e then return false end
	end
end
local function place(x)
	if typeof(x) == "Vector3" then return x end
	local cf = Places.mark(x)
	if cf then return cf.Position end
	local u = Places.uses()[x]
	return u and u.at
end
local function go(...)
	for _, x in { ... } do
		local to = place(x)
		local good = false
		local real = to
		for try = 1, 6 do
			if try > 1 and Places.uses()[x] then to = real + Vector3.new(math.cos(try * 1.57), 0, math.sin(try * 1.57)) * 3.2 end -- a thing on a table: he stands beside it
			local path = PFS:CreatePath({ AgentRadius = 1.2, AgentHeight = 5, AgentCanJump = false })
			local ok = pcall(function() path:ComputeAsync(T.root().Position - Vector3.new(0, 2, 0), to) end)
			check()
			good = true
			local list = ok and path.Status == Enum.PathStatus.Success and path:GetWaypoints() or {}
			for i = 2, #list do if not straight(list[i].Position) then good = false break end end
			good = good and (straight(to, 6) or ((real - T.root().Position) * Vector3.new(1, 0, 1)).Magnitude < 4)
			if good then break end
			local a = math.random() * 6.28 player:Move(Vector3.new(math.cos(a), 0, math.sin(a))) nap(0.4) -- hangs on a corner: a step aside
		end
		player:Move(Vector3.zero)
		if not good then
			local at = T.root().Position
			if ((real - at) * Vector3.new(1, 0, 1)).Magnitude > 4.6 then wrong("does not get to", tostring(x), "stands at", tostring(at)) ask:InvokeServer("put", to.X, to.Y, to.Z) nap(0.3) end
		end
	end
end
T.script([[ -- is a paper up?
	local H = require(game:GetService("ReplicatedStorage"):WaitForChild("Held"))
	game:GetService("RunService").Heartbeat:Connect(function() game:GetService("Players").LocalPlayer:SetAttribute("BotHeld", H.up() and true or nil) end)
]])
local function use(id) -- with the word on his screen and the button, as a player. A thing that has no word is WRONG, then the director gets it all the same
	local at = place(id)
	if at and ((at - T.root().Position) * Vector3.new(1, 0, 1)).Magnitude > 4.5 then go(id) end
	local ok, why = U.use(id)
	check()
	out("USE", id, ok and "" or "past the screen")
	if not ok then wrong("no word for", id, "need", tostring((Places.uses()[id] or {}).need), "beat", workspace:GetAttribute("Beat"), why) remote:FireServer("use", id) end
	nap(0.3)
end
local HANDS = { m5tap = "tap", m5lift = "lift", m5eight = "eight", m5close = "closed", m5put = "putdown", m5bag = "bagup", m5throw = nil }
local function hand(id, event) -- a word of this mission that belongs to no use of the map
	local ok, why = U.use(id)
	check()
	out("HAND", id, ok and "" or "past the screen")
	if not ok then wrong("no word for", id, why) remote:FireServer("event", event or HANDS[id]) end
	nap(0.6) -- his hand needs a moment
end
local function putAway() -- he reads it, then it goes away
	nap(1.2)
	for _ = 1, 5 do
		if not player:GetAttribute("BotHeld") then break end
		T.script([[ require(game:GetService("ReplicatedStorage"):WaitForChild("Held")).close() ]]) nap(1)
	end
	if player:GetAttribute("BotHeld") then wrong("the paper does not go away") end
end
local function tell(id) out("TELL", id) remote:FireServer("event", id) nap(0.15) end
local function lives(n) return ask:InvokeServer("alive", n) > 0 end
local function fall(n, how) if lives(n) then out(n, "falls by", how or "shot") ask:InvokeServer("fall", n, how or "shot") nap(0.1) else out(n, "is not there") end end
local function state(n, s) out(n, "is", s) ask:InvokeServer("state", n, s) end
local function shot() out("SHOT") ask:InvokeServer("shot") nap(0.1) end
local function hurt(n) out(n and "HIT" or "I FALL", workspace:GetAttribute("Beat")) ask:InvokeServer("hurt", n) end
local function born(n) wait4(function() return lives(n) end, 15, n .. " comes") end
local function pic(name) if workspace:GetAttribute("Look_") then T.snap(name) nap(0.2) end end

local function pick() -- the bag on the floor: he goes there and looks at it
	local _, x, y, z = string.match(flag("bagfloor"), "(%S+) (%S+) (%S+) (%S+)")
	local at = Vector3.new(x, y, z)
	go(at)
	local d = (T.root().Position - at) * Vector3.new(1, 0, 1)
	if d.Magnitude < 1.5 then straight(at + (d.Magnitude > 0.1 and d.Unit or Vector3.zAxis) * 3, 2) player:Move(Vector3.zero) end
	T.look(at + Vector3.new(0, 0.8, 0)) nap(0.2) T.look(at + Vector3.new(0, 0.8, 0))
	hand("m5bag")
end

-- ===== pieces =====
local P = {}
function P.yard() go("Gate") if not said.M5_ELENA_17 then heard("M5_ELENA_01") nap(1) hand("m5tap") heard("M5_ELENA_17") end nap(0.5) fall("M5_1", "choke") go("CoverPorch") go("wipe") use("wipe") heard("M5_YOU_02", 25) nap(1.5) end
function P.door() go("lock") use("lock") wait4(function() return flag("picked") end, 200, "the lock") heard("M5_ELENA_18") hand("m5lift") wait4(function() return flag("backdoor") end, 3, "the door opens") nap(1) go("InsideDoor") end
function P.roof() heard("M5_ELENA_19") go("PipeFoot") use("pipe") wait4(function() return T.root().Position.Y > 19 end, 4, "up on the roof") go("SkylightEdge") use("skylight") nap(1.3) go("SkylightDrop") end
function P.shelf(n)
	heard("M5_COUNTER_F_02", 25) use("machine")
	heard("M5_ELENA_04", 30) go("friday") if not flag("eighton") then use("friday") putAway() end wait4(function() return flag("eighton") end, 5, "TAKE") hand("m5eight")
	heard(n == 2 and "M5_ELENA_05" or "M5_ELENA_20", 20) heard("M5_COUNTER_F_03", 25) nap(1)
	go("corridordoor") if not flag("door_corr") then use("corridordoor") nap(1.6) end go("EYES") -- the guard who opens it may be down already
end
function P.eyes()
	heard("M5_ELENA_22", 45) go("box") use("box") heard("M5_ELENA_06") heard("M5_ELENA_35", 40) nap(1)
	local a, b = place("EYES"), place("M5_4_2") go(a:Lerp(b, 0.45)) heard("M5_ELENA_23") nap(2.5) go(a:Lerp(b, 0.66)) wait4(function() return flag("silent") end, 6, "her silence")
	heard("M5_ELENA_25", 40) is("she speaks again", flag("silent") or false, false) go("pressdoor") if not flag("door_press") then use("pressdoor") nap(1.6) end go("CorridorIn")
end
function P.press() heard("M5_ELENA_27") go("Press") use("press") is("quiet", flag("silent"), true) heard("M5_5_01") nap(2) fall("M5_5", "knife") heard("M5_ELENA_08", 14) heard("M5_ELENA_28") use("sheet") putAway() go("SAFE") end
function P.safe() heard("M5_ELENA_29") go("SafeKneel") use("safenote") putAway() heard("M5_ELENA_13") use("dial") heard("M5_ELENA_14", 200) use("dial") heard("M5_YOU_19", 200) nap(1) use("dial") heard("M5_YOU_09", 200) wait4(function() return flag("safe") end, 6, "the safe opens") nap(1)
	use("gun") putAway() use("book") putAway() heard("M5_ELENA_15", 20) wait4(function() return flag("bookread") end, 6, "the envelope can be touched") nap(0.2) use("envelope") wait4(function() return flag("closeon") end, 12, "CLOSE") hand("m5close") end
function P.count(n) return function() wait4(function() return flag("rings") end, 15, "the phone rings") nap(5) go("PhoneStand") use("phone") heard("M5_YOU_06", 30) wait4(function() return flag("counted") end, 8, "counted") nap(0.5) go("bag1") use("bag1") is("bag in the hand", flag("carry"), 1)
	if n and not flag("extra") then born("extra") nap(2) fall("M5_12") nap(1) fall("M5_13") nap(1) end go("LAMP") end end
function P.big() wait4(function() return lives("BIGMAN") end, 60, "BIGMAN") heard("M5_ELENA_10", 15) nap(0.6) hand("m5tap") nap(3) hand("m5throw", "throw") wait4(function() return flag("bagfloor") end, 5, "he lets go of the bag") pick() is("bag again", flag("carry"), 1) fall("BIGMAN", "beaten") heard("M5_ELENA_32", 15) end
local function carry() if flag("bagfloor") then pick() end go("CoverStairsTop") if not flag("yarddoor") then go("bar") use("bar") nap(1.4) end go("CoverStairsFoot") hand("m5throw", "handover") end
function P.bags() wait4(function() return flag("alarm") end, 14, "the alarm") nap(1.5) fall("M5_6") fall("M5_7") nap(0.5) carry() heard("M5_ELENA_34", 14) end
function P.bag2() go("CoverStairsTop") go("SAFE") go("bag2") use("bag2") go("LAMP") born("M5_8") born("M5_9") hurt(20) nap(0.4) is("the hit knocks it out of his hand", flag("carry") or false, false) nap(2) fall("M5_8") nap(1) fall("M5_9") nap(1) remote:FireServer("use", "m4") nap(0.5) if game:GetService("ReplicatedStorage"):WaitForChild("GunConfig") and _G.M4 then is("M4A1", player.Backpack:FindFirstChild("M4A1") ~= nil or T.char():FindFirstChild("M4A1") ~= nil, true) end carry() heard("M5_ELENA_11", 10) end
function P.bag3(put) return function() go("CoverStairsTop") go("SAFE") go("bag3") use("bag3") go("LAMP") go("CoverPress1") heard("M5_10_01", 12) wait4(function() return flag("deal") end, 5, "PUT DOWN")
	if put then hand("m5put") is("bag down", flag("carry") or false, false) nap(3) go("CoverStairsTop") go("CoverStairsFoot") go("van") use("van") else nap(6) is("the offer is over", flag("deal") or false, false) fall("M5_10") nap(2) fall("M5_11") nap(1) carry() heard("M5_ROSA_06") end end end
function P.run() wait4(function() return player:GetAttribute("Riding") end, 12, "the ride") heard("M5_YOU_23", 40) is("photo in his hand", flag("photo"), true) wait4(function() return workspace:GetAttribute("Phase") == "end" end, 60, "the end") end

local R = {}
local function base() return { nail = function() P.yard() P.door() end, shelf = function() P.shelf(1) end, eyes = P.eyes, press = P.press, safe = P.safe, count = P.count(), bigman = P.big, bags = P.bags, bag2 = P.bag2, bag3 = P.bag3(false), run = P.run } end
R.quiet = base()
R.roof = base() R.roof.nail = function() P.yard() P.roof() end R.roof.shelf = function() P.shelf(2) end
R.put = base() R.put.bag3 = P.bag3(true)
R.loud = base()
R.loud.nail = function() go("Gate") nap(1) state("M5_1", "suspicious") nap(1) state("M5_1", "combat") nap(2) shot() born("extra") nap(2) fall("M5_1") fall("M5_12") fall("M5_13") go("CoverPorch") go("wipe") use("wipe") P.door() end
R.loud.shelf = function() nap(1) state("M5_2", "combat") nap(2) shot() fall("M5_2") nap(1) heard("M5_ELENA_04", 30) go("friday") if not flag("eighton") then use("friday") putAway() end wait4(function() return flag("eighton") end, 6, "TAKE") hand("m5eight") heard("M5_COUNTER_F_03", 40) go("corridordoor") if not flag("door_corr") then use("corridordoor") nap(1) end go("EYES") end
R.loud.eyes = function() state("M5_3", "combat") nap(1) state("M5_4", "combat") nap(2) fall("M5_3") fall("M5_4") nap(1) go("box") use("box") heard("M5_ELENA_06") nap(2) local a, b = place("EYES"), place("M5_4_2") go(a:Lerp(b, 0.5)) heard("M5_ELENA_23") nap(3) go(a:Lerp(b, 0.7)) heard("M5_ELENA_25", 12) go("pressdoor") if not flag("door_press") then use("pressdoor") nap(1.6) end go("CorridorIn") end
R.loud.press = function() go("Press") use("press") nap(2) state("M5_5", "combat") nap(3) fall("M5_5") heard("M5_ELENA_28", 20) go("SAFE") end
R.loud.count = P.count(true) -- (HudText gives the first answer: "Two fourteen.")
R.loud.bigman = function() wait4(function() return lives("BIGMAN") end, 60, "BIGMAN") heard("M5_ELENA_31", 20) nap(2) shot() hurt(30) nap(0.5) is("bag down", flag("carry") or false, false) fall("BIGMAN", "beaten") heard("M5_ELENA_32", 15) end
R.loud.bags = function() nap(6) carry() end
R.wrong = base() -- everything in another order, answers nobody, never picks up, leaves with one bag
R.wrong.nail = function() go("CoverPorch") go("wipe") use("wipe") go("lock") use("lock") wait4(function() return flag("picked") end, 200, "the lock") hand("m5lift") nap(1.2) go("InsideDoor") end
R.wrong.shelf = function() nap(9) go("corridordoor") if not flag("door_corr") then use("corridordoor") end nap(1) go("EYES") end
R.wrong.eyes = function() go("M5_4_2") if not flag("door_press") then use("pressdoor") nap(1.6) end go("CorridorIn") end
R.wrong.press = function() go("Press") use("press") go("SAFE") end
R.wrong.safe = function() heard("M5_ELENA_28", 20) go("SafeKneel") for i = 1, 3 do use("dial") wait4(function() return flag("dialed") == i end, 200, "dial " .. i) nap(0.3) end wait4(function() return flag("safe") end, 12, "safe") nap(1) use("book") putAway() heard("M5_ELENA_15", 20) wait4(function() return flag("bookread") end, 6, "the envelope can be touched") nap(0.2) use("envelope") wait4(function() return flag("closeon") end, 12, "CLOSE") hand("m5close") end
R.wrong.count = function() wait4(function() return flag("wrongCount") end, 40, "six rings") use("gun") putAway() born("extra") nap(1) fall("M5_12") fall("M5_13") go("bag1") use("bag1") go("LAMP") end
R.wrong.bigman = function() wait4(function() return lives("BIGMAN") end, 60, "BIGMAN") heard("M5_ELENA_31", 20) fall("BIGMAN", "shot") end
R.wrong.bag2 = function() go("CoverStairsFoot") nap(1) go("van") use("van") end
R.falls = {}
for name, fn in base() do -- once down in every beat, then as always
	R.falls[name] = name == "run" and fn or function(n) if n == 1 then nap(name == "bigman" and 14 or 3) hurt() nap(30) wrong("no new try in", name) else fn() end end
end
R.falls.shelf = function(n) if n == 1 then nap(3) hurt() nap(30) else said.M5_ELENA_04, said.M5_COUNTER_F_03 = nil, nil P.shelf(1) end end
R.falls.nail = function(n) if n == 1 then nap(2) hurt() nap(30) end said.M5_ELENA_18 = nil P.yard() P.door() end
R.falls.eyes = function(n) if n == 1 then nap(3) hurt() nap(30) elseif n == 2 then for _, id in { "M5_ELENA_22", "M5_ELENA_07", "M5_ELENA_23", "M5_ELENA_25" } do said[id] = nil end P.eyes() -- the third time the box is solved and she has told it all: he goes
	else is("the box stays solved", flag("hacked"), true) go("M5_4_2") if not flag("door_press") then use("pressdoor") nap(1.6) end go("CorridorIn") end end
R.falls.press = function(n) if n == 1 then nap(2) hurt() nap(30) else P.press() end end
R.falls.bigman = function(n) if n == 1 then nap(16) hurt() nap(30) else is("the bag is back", flag("carry"), 1) nap(3) if n == 2 then hurt() nap(30) end fall("BIGMAN", "beaten") heard("M5_ELENA_32", 15) end end
R.falls.bags = function(n) if n == 1 then nap(10) hurt() nap(30) else said.M5_ELENA_34 = said.M5_ELENA_34 P.bags() end end
R.falls.bag2 = function(n) if n == 1 then go("CoverStairsTop") go("SAFE") go("bag2") use("bag2") go("LAMP") nap(2) hurt() nap(30) else is("one bag in the van", flag("bagin"), 1) is("no bag in the hand", flag("carry") or false, false) P.bag2() end end
R.falls.bag3 = function(n) if n == 1 then go("CoverStairsTop") go("SAFE") go("bag3") use("bag3") nap(1) hurt() nap(30) else P.bag3(false)() end end
-- the small games and the answers: also when their real windows are there, a bot does not play them. shared.pick = { [first answer] = number }
T.script([[
	local RS = game:GetService("ReplicatedStorage")
	local P, H = require(RS:WaitForChild("Puzzle")), require(RS:WaitForChild("HudText"))
	for _, n in { "hack", "pick", "dial" } do P[n] = function() task.wait(1) return true end end
	H.choice = function(list) task.wait(1) return (shared.pick or {})[list[1] ] or 1 end
]])
shared.pick = { ["Eight."] = KIND == "roof" and 2 or 1, ["Two fourteen."] = KIND == "loud" and 3 or 2 }
local mineR, count = R[KIND] or R.quiet, {}
local PASS = { shelf = "nail", press = "eyes", count = "count" }

local WANT = { quiet = { bags = 3, saidOne = false }, roof = { bags = 3, saidOne = true }, loud = { bags = 3 }, wrong = { bags = 1 }, falls = { bags = 3 }, put = { bags = 2 } }
local function on(what, a, b)
	if what == "phase" then
		out("PHASE", a, b and (b.id or b.cp) or "")
		if a == "down" or a == "loading" or a == "menu" then plan += 1 player:Move(Vector3.zero) end
		if a == "end" then
			plan += 1
			local s = {} for _, p in b.people do table.insert(s, p.who .. (p.seen and " saw" or "") .. (p.alive and " lives" or " down")) end
			out(string.format("END time %d:%02d falls %d seen %d papers %d of %d next %s |", b.time // 60, b.time % 60, b.falls, b.seen, b.papers[1], b.papers[2], b.after and b.after.id or "-"), table.concat(s, ", "))
			local book = ask:InvokeServer("book")
			out("FACTS bags", tostring(book.facts.bags), "saidOne", tostring(book.facts.saidOne), "photo5", tostring(book.facts.photo5), "roof", tostring(book.facts.roof))
			if book.facts.bags ~= WANT[KIND].bags then wrong("bags are", tostring(book.facts.bags)) end
			if WANT[KIND].saidOne ~= nil and (book.facts.saidOne or false) ~= WANT[KIND].saidOne then wrong("saidOne is", tostring(book.facts.saidOne)) end
			_G.DONE = true out("DONE") ask:InvokeServer("done")
		end
	elseif what == "beat" then
		out("BEAT", a, b and "again" or "") plan += 1 count[a] = (count[a] or 0) + 1
		local my, f = plan, mineR[a]
		if not f then wrong("no plan for beat", a) return end
		task.spawn(function() mine[coroutine.running()] = my nap(0.2) f(count[a]) end)
	elseif what == "cp" then out("SAVED", a) elseif what == "secret" then out("FOUND", a, b)
	elseif what == "say" then said[b] = true out("SAYS", typeof(a) == "Instance" and a.Name or "-", b)
	elseif what == "do" then
		local w = {} for _, v in ipairs(a) do table.insert(w, tostring(v)) end out("DO", table.concat(w, " "))
	end
end
if REAL then -- against real men he defends himself like a slow player: 1.5 s after he sees one who fights, that one is down. loud: whoever he sees
	task.spawn(function()
		local ray = RaycastParams.new()
		while task.wait(1.5) do
			local you, me = game.Players.LocalPlayer.Character, workspace:GetAttribute("Phase") == "play" and workspace:FindFirstChild("Enemies")
			local best, near = nil, 70
			for _, m in me and you and you:FindFirstChild("HumanoidRootPart") and me:GetChildren() or {} do
				local who, h, state = m:GetAttribute("Who"), m:FindFirstChildOfClass("Humanoid"), m:GetAttribute("State")
				if who and string.match(who, "^M5_%d+$") and h and h.Health > 0 and state ~= "beaten" and (KIND == "loud" or state == "combat") then
					local eye, to = you.HumanoidRootPart.Position + Vector3.new(0, 1.4, 0), m:GetPivot().Position + Vector3.new(0, 1, 0)
					ray.FilterDescendantsInstances = { you, me }
					if (to - eye).Magnitude < near and not workspace:Raycast(eye, to - eye, ray) then best, near = who, (to - eye).Magnitude end
				end
			end
			if best then out("DEFENDS", best, math.floor(near)) ask:InvokeServer("fall", best, "shot") end
		end
	end)
end
remote.OnClientEvent:Connect(on)
T.untilTrue(function() return workspace:GetAttribute("Phase") end, 20, "the director")
if not workspace:GetAttribute("Start") then
	task.wait(0.5)
	out("PLAY M5", KIND)
	remote:FireServer("play", "M5")
elseif workspace:GetAttribute("Beat") and next(count) == nil then on("beat", workspace:GetAttribute("Beat")) end -- it began before the bot
