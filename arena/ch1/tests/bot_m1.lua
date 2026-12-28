-- runs: quiet loud rush wrong falls papers late bottles patient nopistol
-- pieces: :lockup ROPE:quiet PISTOL:keys KEYS:
-- plays Mission 1 (client), the plans of the old lab bot (know/mission1.md 1). workspace attribute Run_ = quiet loud rush wrong falls papers late bottles patient nopistol
-- MissionClient talks with the director; the bot walks, uses, looks, and says who wins (BotAsk of bot_men.lua). "WRONG ..." = something is not as it has to be
local RS = game:GetService("ReplicatedStorage")
local player = T.plr()
local remote, ask = RS:WaitForChild("Mission"), RS:WaitForChild("BotAsk", 20)
local data = require(RS:WaitForChild("Missions"):WaitForChild("M1_Data"))
local KIND = workspace:GetAttribute("Run_") or "quiet"
local function out(...) print(string.format("BOT %6.1f", T.now()), ...) end
local sawText, sawLine = {}, {}
_G.ground = function(x, z) -- only for the simulated world: Map_M1 has it in stone
	if x >= 13 and x <= 27 then if z >= 62 and z < 70 then return (z - 62) / 2 elseif z >= 70 and z <= 116 then return 4 end end
	if x >= 3 and x <= 13 and z >= 110 and z <= 116 then return 4 end
	if x >= 3 and x <= 10 and z > 116 and z < 124 then return (124 - z) / 2 end
	return 0
end
local plan, mine = 0, {} -- new number with every beat: the old plan stands still for ever
local function check() if mine[coroutine.running()] ~= plan then coroutine.yield() end end
local function nap(s) local e = os.clock() + (s or 0) repeat local dt = task.wait() check() if os.clock() >= e then return dt end until false end
local function walk(speed, ...)
	if (speed <= 6) ~= (player:GetAttribute("Crouch") == true) then T.crouch(speed <= 6) ask:InvokeServer("crouch", speed <= 6) end
	_G.speed = speed
	for _, p in { ... } do
		local e, stuck, last, tries, side, till = os.clock() + 40, 0, T.root().Position, 0, nil, 0
		while true do
			check()
			local at = T.root().Position
			local d = (Vector3.new(p[1], 0, p[2]) - at) * Vector3.new(1, 0, 1)
			if d.Magnitude < 1.2 then break end
			player:Move(os.clock() < till and side or d.Unit)
			local dt = game:GetService("RunService").RenderStepped:Wait()
			stuck = (T.root().Position - last).Magnitude < 0.05 and stuck + dt or 0
			last = T.root().Position
			if stuck > 0.4 and tries < 8 then -- a crate, a table, a man in his way: some steps to the side, right and left by turns, every time further
				tries, stuck = tries + 1, 0
				side, till = (Vector3.new(-d.Z, 0, d.X).Unit * (tries % 2 == 1 and 1 or -1) - d.Unit * 0.35).Unit, os.clock() + 0.3 + 0.22 * tries
			end
			if stuck > 4 or os.clock() > e then out("WRONG stuck at", tostring(at), "on the way to", p[1], p[2]) ask:InvokeServer("put", p[1], _G.ground(p[1], p[2]), p[2]) nap(0.3) break end
		end
	end
	player:Move(Vector3.zero)
end
local function use(id)
	local ok, why = U.use(id, function(x, z) walk(12, { x, z }) end)
	check()
	out("USE", id) if not ok then out("WRONG no word on the screen for", id, why) remote:FireServer("use", id) end end
local function tell(id) out("TELL", id) remote:FireServer("event", id) end
local function state(n, s) out(n, "is", s) ask:InvokeServer("state", n, s) end
local function lives(n) return ask:InvokeServer("alive", n) > 0 end
local function fall(n, how) if lives(n) then out(n, "falls by", how) ask:InvokeServer("fall", n, how) end end
local function shoot(n) ask:InvokeServer("shot") out("SHOT") if n then nap(0.4) fall(n, "shot") end end
local function heard(id, limit) local e = os.clock() + (limit or 40) while not sawLine[id] and not sawText[id] and os.clock() < e do nap() end if not sawLine[id] and not sawText[id] then out("WRONG never came:", id) end end
local function born(n) while not lives(n) do nap(0.2) end end
local function struggle() -- fists 11.3: shot at 2.0, he is down at 3.1, the pistol is in the hand at 3.8 (one run without ShotAt: the mission has to notice the gun)
	out("STRUGGLE") nap(2) if KIND ~= "late" then ask:InvokeServer("shot") end out("the shot in the struggle") nap(1.1) fall("NUEVO", "shot") nap(0.7) ask:InvokeServer("gun", 11)
end
local function hurt() ask:InvokeServer("safe", false) out("I FALL") ask:InvokeServer("hurt") end

-- ===== pieces =====
local W, R_ = 12, 20
local P = {}
function P.door_read() nap(1.5) heard("U03") nap(0.6) tell("look:alley") heard("U05") nap(1) walk(W, { 10, -46 }, { 6, -44 }) end
function P.call_quiet() heard("U07", 14) walk(W, { 6, -14 }, { 1.5, 0 }) walk(6, { 0.6, 11 }, { -0.2, 17.8 }) heard("K3") nap(1) fall("BETO", "choke") end
function P.call_fight() walk(W, { 4, -14 }, { 0, 6 }) state("BETO", "warn") nap(5) state("BETO", "combat") nap(24) fall("BETO", "fists") end
function P.knife() walk(W, { -1, 13 }) use("knife") heard("U11") walk(W, { -4, 20 }) use("S2") nap(4) walk(W, { 0.4, 37.4 }) use("rope") nap(2.6) walk(W, { 0.5, 43 }) end
function P.lockup() heard("U17") walk(W, { 7, 58 }) walk(6, { 6.4, 62 }, { 3.8, 70 }) heard("G1", 8) fall("LOADER", "knife") heard("U14") use("S3") nap(6) use("radio1") walk(W, { 7, 58 }, { 18, 58 }, { 20, 72 }) end
function P.above_quiet() walk(W, { 20, 112 }) heard("R5") heard("U17b") walk(6, { 6.5, 113 }, { 6.5, 125 }, { 22, 136 }, { 30, 140 }) nap(0.4) fall("NUEVO", "knife") nap(1.2) use("pistol") end
function P.nuevo_talk() walk(W, { 20, 112 }, { 6.5, 113 }, { 6.5, 125 }, { 16, 131 }, { 22, 136 }) state("NUEVO", "warn") heard("C6") nap(8) state("NUEVO", "combat") nap(30) heard("C7w", 1) struggle() end
function P.quiet_read() nap(4) if workspace:GetAttribute("From") then walk(W, { 22, 136 }, { 30, 139 }) end use("thread") nap(14) tell("away:thread") walk(W, { 21.8, 140 }) end
function P.yard_shoot() born("TITO") nap(6) shoot("FLACO") nap(9) shoot("RAFA") nap(10) shoot("TITO") nap(4) walk(W, { 43, 141 }) use("keys") end
function P.keys_memo() heard("U20") walk(W, { 27.5, 137 }, { 16, 131 }, { 6.5, 125 }, { 6.5, 113 }, { 20, 111 }, { 20, 72 }) nap(4) fall("MEMO", "knife") walk(W, { 20, 60 }, { 8, 48 }, { 1, 44 }, { 0.6, 37 }, { 0.6, 2 }, { 0.6, -4 }) end
function P.home() walk(W, { 6, -44 }, { 17, -55 }) use("lock") nap(1) use("shutter") nap(2.4) walk(W, { 18, -66 }) use("light") nap(2) walk(W, { 17, -69 }) use("WO") nap(8) tell("away:WO") end

local RUNS = {
	quiet = { door = P.door_read, call = P.call_quiet, knife = P.knife, lockup = P.lockup, above = P.above_quiet, quiet = P.quiet_read, yard = P.yard_shoot, keys = P.keys_memo, home = P.home }, -- everything from behind, every word
	loud = { door = P.door_read, call = P.call_fight, knife = P.knife, -- face to face, gangway, Memo runs
		lockup = function() heard("U17") walk(W, { 7, 58 }, { 7, 63 }) state("LOADER", "warn") nap(3) state("LOADER", "combat") nap(20) fall("LOADER", "fists") heard("U14") walk(W, { 8, 54 }, { 20, 45 }, { 51, 45 }, { 50, 58 }) end,
		gangway = function() walk(W, { 52, 108 }, { 52, 113.5 }, { 33, 117 }, { 30, 128 }) heard("R1", 5) state("NUEVO", "warn") heard("C6") nap(14) heard("C7w", 1) nap(25) struggle() end,
		quiet = function() nap(3) use("thread") nap(8) tell("away:thread") walk(W, { 21.8, 140 }) end, yard = P.yard_shoot,
		keys = function() heard("U20") walk(W, { 27.5, 137 }, { 33, 128 }, { 33, 117 }, { 52, 113.5 }, { 51, 45 }, { 24, 45 }) shoot() state("MEMO", "combat") nap(6) ask:InvokeServer("flee", "MEMO") walk(W, { 6, 46 }, { 1, 44 }, { 0.6, 37 }, { 0.6, 2 }, { 0.6, -4 }) end, home = P.home },
	rush = { door = function() nap(1.5) walk(R_, { 6, -43 }) end, call = function() walk(R_, { 0, 0 }, { -1.5, 13 }) state("BETO", "warn") use("knife") state("BETO", "combat") walk(R_, { 0.4, 37 }) use("rope") nap(2.6) walk(R_, { 0.5, 43 }) end, -- reads nothing, leaves everybody alive that he can
		knife = function() out("WRONG beat knife") end, lockup = function() walk(R_, { 8, 50 }, { 20, 58 }, { 20, 72 }) end,
		above = function() walk(R_, { 20, 112 }, { 6.5, 113 }, { 6.5, 125 }, { 27, 137 }) state("NUEVO", "combat") nap(28) struggle() end,
		quiet = function() walk(R_, { 21.8, 140 }) end, yard = function() born("TITO") nap(5) shoot("TITO") nap(3) walk(R_, { 43, 141 }) use("keys") end,
		keys = function() walk(R_, { 16, 131 }, { 6.5, 125 }, { 6.5, 113 }, { 20, 111 }, { 20, 60 }, { 8, 48 }, { 1, 44 }, { 0.6, 37 }, { 0.6, 2 }, { 0.6, -4 }) end,
		home = function() walk(R_, { 17, -55 }) use("lock") nap(1) use("shutter") nap(2.2) walk(R_, { 18, -66 }) use("light") use("WO") nap(3) tell("away:WO") end },
	wrong = { door = function() heard("U03b") walk(W, { 13, -46 }, { 6, -44 }) end, -- never turns round, rope without the knife, changes the way twice, leaves the pistol, goes home without the keys, waits
		call = function() nap(48) heard("K6", 2) walk(W, { 8, -30 }) walk(W, { 10.5, -4 }) walk(6, { 0, 10 }, { -1, 13 }) fall("BETO", "choke") end,
		knife = function() walk(W, { 0.4, 37 }) tell("noblade") heard("U13") walk(W, { -1, 13 }) use("knife") nap(1) walk(W, { 0.4, 37 }) use("rope") nap(2.6) walk(W, { 0.5, 43 }) end,
		lockup = function() walk(W, { 18, 58 }, { 20, 73 }) end,
		above = function(n) if n == 1 then nap(3) walk(W, { 20, 60 }, { 20, 45 }, { 51, 45 }, { 51, 58 }) else walk(W, { 20, 112 }) nap(8) walk(W, { 6.5, 113 }, { 6.5, 125 }, { 30, 139 }) fall("NUEVO", "choke") walk(W, { 6.5, 125 }, { 6.5, 113 }, { 20, 111 }) end end,
		gangway = function() nap(3) walk(W, { 51, 45 }, { 20, 45 }, { 20, 60 }, { 20, 74 }) end,
		quiet = function() out("WRONG beat quiet") end,
		yard = function() walk(W, { 20, 60 }, { 8, 48 }, { 1, 44 }, { 0.6, 37 }) if not sawText.U32 then heard("U32") end walk(W, { 20, 60 }, { 20, 112 }, { 6.5, 113 }, { 6.5, 125 }, { 28, 139 }) use("pistol") nap(1) shoot("TITO") nap(5) shoot("FLACO") nap(5) shoot("RAFA") nap(30) walk(W, { 43, 141 }) use("keys") end,
		keys = function() nap(70) fall("MEMO", "shot") walk(W, { 16, 131 }, { 6.5, 125 }, { 6.5, 113 }, { 20, 111 }, { 20, 60 }, { 8, 48 }, { 1, 44 }, { 0.6, 37 }, { 0.6, -4 }) end, home = P.home },
}
-- a fall in every beat that can hurt him
local function once(before, after) return function(n) if n == 1 then before() hurt() else after() end end end
RUNS.falls = { door = P.door_read, call = once(function() walk(W, { 4, -14 }, { 0, 6 }) state("BETO", "warn") nap(1) state("BETO", "combat") nap(4) end, function() nap(9) walk(W, { 1.5, 4 }) walk(6, { -3, 14.6 }) heard("K1") fall("BETO", "choke") end),
	knife = P.knife, lockup = once(function() heard("U17") walk(W, { 7, 58 }, { 7, 63 }) state("LOADER", "warn") nap(1) state("LOADER", "combat") nap(3) end, function() walk(W, { 7, 58 }) walk(6, { 3.8, 70 }) fall("LOADER", "knife") nap(5) walk(W, { 7, 58 }, { 18, 58 }, { 20, 72 }) end),
	above = function(n) if n == 1 then walk(W, { 20, 112 }) heard("R5") walk(W, { 6.5, 113 }, { 6.5, 125 }, { 22, 136 }) state("NUEVO", "warn") heard("C4") state("NUEVO", "combat") nap(3) hurt()
		elseif n == 2 then walk(W, { 20, 112 }) nap(8) walk(W, { 6.5, 113 }, { 6.5, 125 }, { 22, 136 }) state("NUEVO", "warn") heard("C6", 6) state("NUEVO", "combat") nap(10) hurt()
		else walk(W, { 20, 112 }, { 6.5, 113 }, { 6.5, 125 }, { 22, 136 }) state("NUEVO", "combat") nap(20) struggle() end end,
	quiet = function() walk(W, { 21.8, 140 }) end,
	yard = function(n) born("TITO") nap(4) if n <= 2 then if n == 2 then shoot("FLACO") end nap(2) hurt() else shoot("FLACO") nap(5) shoot("RAFA") nap(5) shoot("TITO") nap(4) walk(W, { 20, 112 }, { 6.5, 113 }, { 6.5, 125 }, { 28, 139 }, { 43, 141 }) use("keys") end end,
	keys = once(function() heard("U20") walk(W, { 27.5, 137 }, { 16, 131 }, { 6.5, 125 }, { 6.5, 113 }, { 20, 111 }, { 20, 70 }) state("MEMO", "combat") nap(3) end, P.keys_memo), home = P.home }
RUNS.papers = table.clone(RUNS.quiet) -- all five papers
RUNS.papers.door = function() heard("U03") use("S1") nap(5) tell("look:alley") heard("U05") walk(W, { 6, -44 }) end
RUNS.papers.lockup = function() heard("U17") walk(W, { -3, 48 }) use("S5") nap(4) P.lockup() end
RUNS.papers.quiet = function() walk(W, { 37, 116 }) use("S4") nap(4) P.quiet_read() end
RUNS.late = table.clone(RUNS.quiet) -- nobody but Nuevo and Tito's men: the two others come at the first shot
RUNS.late.call = function() heard("K6", 70) walk(W, { 10.5, -4 }) walk(6, { 0, 10 }, { -1, 13 }) use("knife") walk(6, { 0.4, 37 }) use("rope") nap(2.6) walk(W, { 0.5, 43 }) end
RUNS.late.lockup = function() heard("U17") walk(W, { 18, 58 }, { 20, 72 }) end
RUNS.late.above = P.nuevo_talk
RUNS.late.yard = function() nap(8) fall("LOADER", "shot") fall("BETO", "shot") P.yard_shoot() end
RUNS.bottles = table.clone(RUNS.quiet) -- shoots at the bottles in the quiet version
RUNS.bottles.quiet = function() nap(6) shoot() walk(W, { 21.8, 140 }) end
RUNS.patient = table.clone(RUNS.quiet) -- stands behind Beto until the call is over, twice
RUNS.patient.call = function() heard("U07", 14) walk(W, { 6, -14 }, { 1.5, 0 }) walk(6, { -1.2, 11 }, { -3, 14.6 }) heard("K6", 90) nap(0.5) fall("BETO", "choke") end
RUNS.nopistol = table.clone(RUNS.wrong) -- falls in the yard after he has left the pistol lying
RUNS.nopistol.yard = function(n) if n == 1 then born("TITO") nap(3) hurt() else RUNS.wrong.yard() end end

local R, count = RUNS[KIND], {}
local function on(what, a, b)
	if what == "phase" then
		out("PHASE", a, b and (b.id or b.cp) or "")
		if a == "play" and workspace:GetAttribute("Bot") == "real" then task.spawn(function() ask:InvokeServer("safe", true) end) end
		if a == "down" or a == "loading" or a == "menu" then plan += 1 player:Move(Vector3.zero) end
		if a == "end" then
			plan += 1
			local s = {} for _, p in b.people do table.insert(s, p.who .. (p.seen and " saw" or " never") .. (p.alive and " alive" or "")) end
			out(string.format("END time %d:%02d falls %d seen %d papers %d of %d next %s |", b.time // 60, b.time % 60, b.falls, b.seen, b.papers[1], b.papers[2], b.after and b.after.id or "-"), table.concat(s, ", "))
			local book = ask:InvokeServer("book") out("BOOK done", tostring(book.done.M1), "part", tostring(book.part), "point", tostring(book.id), "memoRan", tostring(book.facts.memoRan), "best", tostring(book.best.M1 and book.best.M1.time < 9999))
			_G.DONE = true out("DONE") ask:InvokeServer("done")
		end
	elseif what == "beat" then
		out("BEAT", a, b and "again" or "") plan += 1 count[a] = (count[a] or 0) + 1
		if U.enough(a) then return end
		local my, f = plan, R[a]
		if not f then out("WRONG no plan for beat", a) return end
		task.spawn(function() mine[coroutine.running()] = my nap(0.1) f(count[a]) end)
	elseif what == "cp" then out("SAVED", a) elseif what == "secret" then out("FOUND", a, b)
	elseif what == "say" then sawLine[b] = true out("SAYS", typeof(a) == "Instance" and a.Name or "-", b)
	elseif what == "do" then
		if a[1] == "scene" then task.delay(3, function() out("SKIP") if T.script then T.script([[require(game:GetService("ReplicatedStorage").Stage).stop()]]) end end) end -- 125 s of film: its own tests play it
		if a[1] == "text" then
			local s = 0
			for i = 2, #a do local id = a[i] task.delay(s, function() sawText[id] = true out("PHONE", id, data.phone[id].text) end) s += data.phone[id].gap end
		else
			if a[1] == "line" then sawLine[a[2]] = true end
			local w = {} for _, v in ipairs(a) do table.insert(w, tostring(v)) end out("DO", table.concat(w, " "))
		end
	end
end
remote.OnClientEvent:Connect(on)
T.untilTrue(function() return workspace:GetAttribute("Phase") end, 20, "the director")
if not workspace:GetAttribute("Start") then
	task.wait(0.5)
	local go = workspace:GetAttribute("Continue") -- he comes back: CONTINUE in the menu, no name of a part
	out(go and "CONTINUE" or "PLAY M1", KIND)
	if go then remote:FireServer("play", nil, true) else U.play("M1") end
end
