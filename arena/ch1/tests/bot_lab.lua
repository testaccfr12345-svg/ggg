-- runs: walk falls pause quit lost again hard idle
-- pieces: :back Back:ride End:
-- plays the part LAB (client). workspace attribute Run_ = "walk" (start to the menu after LAB2) | "falls" (a fall at every checkpoint) | "pause" | "quit" (quit and CONTINUE at every checkpoint) | "lost" (the clock runs out: back to an earlier checkpoint) | "again" (AGAIN on the end screen) | "hard" (at every checkpoint a fall, then quit and CONTINUE, then on; a pause in the fight) | "idle" (does nothing for a long time: what he has to do comes again)
-- MissionClient does the talking with the director, the bot walks, uses and looks. "WRONG ..." = something is not as it has to be: tests/run.py counts them
local RS = game:GetService("ReplicatedStorage")
local player = T.plr()
local remote, ask = RS:WaitForChild("Mission"), RS:WaitForChild("BotAsk", 20)
local KIND = workspace:GetAttribute("Run_") or "walk"
local function out(...) print(string.format("BOT %6.1f", T.now()), ...) end
local function wrong(...) out("WRONG", ...) end
local plan, mine = 0, {} -- a new beat or a new try: the old plan stops for ever
local saw, told, count, ends = {}, {}, {}, 0
local function check() if mine[coroutine.running()] ~= plan then coroutine.yield() end end
local function nap(s) local e = os.clock() + s repeat task.wait() check() until os.clock() >= e end
local function map() local n = workspace:GetAttribute("MapReady") return n and workspace:FindFirstChild(n) end
local function flag(name) local m = map() return m and m:GetAttribute("F_" .. name) end
local function wait4(fn, seconds, what) local e = os.clock() + (seconds or 10) while not fn() do task.wait() check() if os.clock() > e then wrong("never came:", what) return false end end return true end
local function is(what, a, b) if a ~= b then wrong(what, "is", tostring(a), "must be", tostring(b)) end end
local function walk(...) for _, p in { ... } do local e = os.clock() + 25 while true do check() local d = (Vector3.new(p[1], 0, p[2]) - T.root().Position) * Vector3.new(1, 0, 1) if d.Magnitude < 1.3 then break end player:Move(d.Unit) game:GetService("RunService").RenderStepped:Wait() if os.clock() > e then wrong("does not get to", p[1], p[2], "stands at", tostring(T.root().Position)) break end end end player:Move(Vector3.zero) end
local function use(id, no) -- no = there must be no word for it now
	local ok, why = U.use(id, not no and function(x, z) walk({ x, z }) end or nil)
	check()
	if ok == (no == true) then wrong(no and "a word that should not be there:" or "no word on the screen for", id, why or "") end
	out("USE", id, tostring(ok)) nap(0.3) end
local function tell(id) remote:FireServer("event", id) nap(0.15) end
local function fall(who, how) out(who, "falls") ask:InvokeServer("fall", who, how) nap(0.2) end
local function hurt() ask:InvokeServer("safe", false) out("I FALL at", workspace:GetAttribute("Beat")) ask:InvokeServer("hurt") nap(30) wrong("no new try came") end
local function look(at) T.look(at, 0.3) end

local P = {}
function P.yard()
	wait4(function() return flag("told") end, 60, "the talk in the yard")
	is("TOM stands at TomWalk", (Vector3.new(-6, 0, 34) - workspace.Enemies.TOM:GetPivot().Position).Magnitude < 6, true)
	look(Vector3.new(8, 6, 21)) wait4(function() return flag("sawSign") end, 5, "look:sign")
	walk({ -20, 32 }, { 0, 34 }, { 20, 32 }, { 6, 30 }) wait4(function() return told["count:sides:2"] end, 3, "two boxes with one name")
	walk({ -8, 40 }) ; game:GetService("ReplicatedStorage"):WaitForChild("Struck"):Fire(map().Props.Sheet, "step", Vector3.new(-8, 0.1, 40))
	local dog = map().Moving.DogDoor.Leaf local shut, moved, e = dog.CFrame, 0, os.clock() + 2.5
	RS.Struck:Fire(map().Props.ParkedCar.Body, "bullet", Vector3.new(-26, 2, 43), -Vector3.zAxis) -- its alarm wakes the dog too
	repeat task.wait() check() moved = math.max(moved, (dog.CFrame.LookVector - shut.LookVector).Magnitude) until os.clock() > e is("the dog shakes its door", moved > 0.003, true)
	local fan, cam, can = map().Moving.Fan:FindFirstChild("Blade"), map().Props.Camera.Head, map().Props.Can
	local was = fan.CFrame T.look(Vector3.new(-30, 6, 30), 0.2) nap(0.3) local chain, sign = map().Props.Chain, map().Props.LooseSign local c0, tilt, e0 = chain.CFrame, 0, os.clock() + 5.5
	repeat task.wait() check() tilt = math.max(tilt, math.abs(sign.CFrame.RightVector.Y)) until os.clock() > e0 is("the chain swings", (chain.CFrame.UpVector - c0.UpVector).Magnitude > 0.001, true) is("the sign knocks", tilt > 0.01, true)
	walk({ -8, 34 }) is("the fan turns", (fan.CFrame.UpVector - was.UpVector).Magnitude > 0.01, true) nap(0.6) is("the camera looks at him", (workspace.CurrentCamera.CFrame.Position - cam.CFrame.Position).Unit:Dot(cam.CFrame.LookVector) > 0.985, true)
	RS.Struck:Fire(can, "bullet", can.Position, -Vector3.xAxis) nap(2.5) is("the can lies on the ground", can.Position.Y < 0.6, true)
	local crate = map().Props.Crate is("the crate is whole", crate.CanCollide, true) RS.Struck:Fire(crate, "bullet", crate.Position + Vector3.new(0, 0, 1.2), -Vector3.zAxis) wait4(function() return flag("broke_crate1") and not crate.CanCollide end, 3, "the crate falls to pieces") is("nothing is left of it", crate.LocalTransparencyModifier, 1)
	walk({ 0, 25 }) end
function P.room()
	is("door shut", map().Moving.Door.Leaf.CanCollide, true)
	walk({ 0, 24 }) use("door1") nap(1.2) is("door open", map().Moving.Door.Leaf.CanCollide, false)
	is("door turned", math.abs(map().Moving.Door.Leaf.Position.X) > 1.5, true) is("its handle went along", (map().Moving.Door.Handle.Bar.Position - map().Moving.Door.Leaf.Position).Magnitude < 2.6, true)
	walk({ 0, 14 }, { 6, 12 }) use("shutter1", true) -- the key is missing: no word
	use("key") wait4(function() return player.Backpack:FindFirstChild("Knife") end, 3, "the knife") nap(0.3) is("the key is gone", map().Props.Key.LocalTransparencyModifier, 1)
	use("box") nap(0.5) use("box") wait4(function() return told["count:boxes:2"] end, 3, "a box twice")
	U.step("valve", function(x, z) walk({ x, z }) end) if U.grip("valve", 0.4) then nap(0.3) is("let go", flag("valve1"), nil) use("valve") is("held on", flag("valve1"), true) is("held to the end", flag("valve2"), true) end
	if not map():GetAttribute("T_S1") then use("S1") end walk({ -8, 17 }) ; -- found is found, also after a new try
	 use("lever") use("cut") nap(1) is("rope fell", map().Moving.Rope.Position.Y < 2, true)
	RS.Struck:Fire(map().Lights.Lamp.Glass, "bullet", Vector3.new(-10, 9, 5), Vector3.xAxis) wait4(function() return flag("broke_lamp1") end, 3, "the broken lamp")
	RS.Struck:Fire(map().Props.Bottle, "bullet", Vector3.new(7, 3, 8.6), Vector3.xAxis) RS.Struck:Fire(map().Props.Glass, "bullet", Vector3.new(-30, 6, 21), Vector3.zAxis)
	RS.Struck:Fire(map().Props.Bin.Can, "slam", Vector3.new(-14, 2, 26), Vector3.xAxis) RS.Struck:Fire(map().Props.Camera.Head, "bullet", Vector3.new(24, 8, -9), Vector3.zAxis)
	use("terminal") if not _G.press then nap(3) tell("hack:t1") end wait4(function() return flag("solved") end, 200, "hack, pick and dial")
	walk({ 15, -4 }) use("shutter1") wait4(function() return flag("shutter1") end, 3, "the shutter") nap(1.5) walk({ 15, -16 }) end
function P.back()
	nap(3.4) is("after:3", flag("late"), true)
	fall("GUARD", "shot") wait4(function() return ask:InvokeServer("alive", "wave") == 2 end, 5, "the reinforcement")
	nap(0.6) fall("W1", "shot") fall("W2", "shot") wait4(function() return flag("wave") end, 4, "dead:wave") is("the alarm is off", flag("alarm") or false, false)
	walk({ 0, -20 }, { -8, -40 }, { -8, -50 }, { 0, -50 }) use("bag1") use("bag2") use("bag3") nap(3) end
function P.ride()
	is("the bag is on his back, also after a fall", player:GetAttribute("Bag"), workspace:GetAttribute("From") ~= "End" and true or nil)
	wait4(function() return player:GetAttribute("Riding") end, 12, "the ride") local from = T.root().Position wait4(function() return flag("half") end, 12, "the third point") is("the van drives with me", (T.root().Position - from).Magnitude > 25, true)
	wait4(function() return flag("arrived") end, 25, "the end of the way") nap(0.3) local at = T.root().Position is("stands beside the van, " .. tostring(at), (at - Vector3.new(24, 3, -44)).Magnitude < 4, true) end
function P.church() wait4(function() return player:GetAttribute("Bag") == nil end, 3, "the bag is off") wait4(function() return workspace:GetAttribute("Phase") == "end" end, 90, "the end screen") end
function P.one() is("what he decided", flag("paid"), true) is("the pistol came along", player.Backpack:FindFirstChild("USP Compact") ~= nil or T.char():FindFirstChild("USP Compact") ~= nil, true) is("the knife did not", player.Backpack:FindFirstChild("Knife") == nil, true) walk({ 0, 4 }, { 0, -12 }) end

local function again(fn) return function(n) if n == 1 then nap(2.5) hurt() else fn() end end end
local R = table.clone(P)
if KIND == "falls" then
	R.yard, R.back = again(function() if _G.token and not flag("told") then nap(3) is("the peace is there again after the fall", _G.token("talk"), true) end P.yard() end), again(P.back)
	R.room = function(n) if n == 1 then nap(3) hurt() elseif n == 2 then walk({ 0, 24 }) use("door1") nap(1) walk({ 0, 14 }, { 6, 12 }) use("key") nap(1) RS.Struck:Fire(map().Lights.Lamp.Glass, "bullet", Vector3.new(-10, 9, 5), Vector3.xAxis) nap(1) hurt()
		else is("the lamp burns again", flag("broke_lamp1"), nil) is("the key lies there again", map().Props.Key.LocalTransparencyModifier, 0) is("the door is shut again", map().Moving.Door.Leaf.CanCollide, true) is("no knife", player.Backpack:FindFirstChild("Knife"), nil) P.room() end end
	R.ride = function(n) if n == 1 then nap(1) out("I DIE past Vitals") ask:InvokeServer("kill") nap(1) ask:InvokeServer("hurt") P.ride() else P.ride() end end
elseif KIND == "lost" then
	R.back = function(n) if n == 1 then nap(50) wrong("the clock did not run out") else P.back() end end
	R.room = function(n) if n == 2 then is("too late: the door is shut again", flag("door1"), nil) is("no clock at the old checkpoint", flag("late"), nil) end P.room() end
elseif KIND == "idle" then
	R.room = function() local from = T.now() wait4(function() return told.recall end, 60, "the objective once more") local first = T.now() - from is("after 45 s, it came after " .. math.floor(first), first > 40 and first < 52, true) is("not yet with the mark", told.recall, "-")
		told.recall = nil wait4(function() return told.recall end, 60, "and again") is("45 s later with the mark", told.recall ~= "-" and T.now() - from > 85, true) P.room() end
elseif KIND == "pause" then
	R.back = function() local t = workspace:GetServerTimeNow() nap(1) remote:FireServer("pause", true) nap(6) is("nothing happens in the pause", flag("late"), nil) remote:FireServer("pause", false) P.back() end
end
local quits = {}
local function quit(at) quits[at] = true out("QUIT at", at) remote:FireServer("quit") task.wait(1.5) is("menu", workspace:GetAttribute("Phase"), "menu") is("no map", workspace:GetAttribute("MapReady"), nil) out("CONTINUE") remote:FireServer("play", "LAB", true) end
if KIND == "hard" then
	local function thrice(name, first) local fn = P[name] return function(n) if n == 1 then nap(2.5) local go = first or hurt go() elseif n == 2 then nap(2.2) plan += 1 task.defer(quit, name) else fn(n) end end end
	for _, name in { "yard", "room", "back", "church" } do R[name] = thrice(name) end
	R.ride = thrice("ride", function() out("I DIE past Vitals") ask:InvokeServer("kill") nap(1) hurt() end)
	P.back = function() nap(1) remote:FireServer("pause", true) nap(5) is("nothing happens in the pause", flag("late"), nil) remote:FireServer("pause", false) nap(3.4) is("after:3", flag("late"), true)
		fall("GUARD", "shot") wait4(function() return ask:InvokeServer("alive", "wave") == 2 end, 5, "the reinforcement") nap(0.6) fall("W1", "shot") fall("W2", "shot") wait4(function() return flag("wave") end, 4, "dead:wave")
		walk({ 0, -20 }, { -8, -40 }, { -8, -50 }, { 0, -50 }) use("bag1") use("bag2") use("bag3") nap(3) end
	R.back = thrice("back")
end

local function on(what, a, b)
	if what == "phase" then
		out("PHASE", a, b and (b.id or b.cp) or "")
		if a == "play" and workspace:GetAttribute("Bot") == "real" then task.spawn(function() ask:InvokeServer("safe", true) end) end
		if a == "down" or a == "loading" or a == "menu" then plan += 1 player:Move(Vector3.zero) end
		if a == "play" and b.moved and KIND ~= "quit" then plan += 1 local my, name = plan, b.beat task.spawn(function() mine[coroutine.running()] = my nap(0.2) R[name](count[name]) end) end -- another map in the middle of a beat: its plan begins here
		if a == "end" then
			ends += 1 plan += 1
			local s = {} for _, p in b.people do table.insert(s, p.who .. (p.seen and " saw" or "") .. (p.alive and " lives" or " down")) end
			out(string.format("END %s %.0f s, falls %d, seen %d, papers %d of %d, after %s |", b.title, b.time, b.falls, b.seen, b.papers[1], b.papers[2], b.after and b.after.id or "-"), table.concat(s, ", "))
			if not workspace:GetAttribute("From") then
				is("papers", b.papers[1], 1)
				local book = ask:InvokeServer("book") is("done", book.done.LAB, true) is("fact", book.facts.paid, true) is("kept flag", book.facts.solved, true) is("side seen", book.facts.sawSide, true) is("said nothing", book.facts.saidNothing, true) is("secret with its part", book.secrets["LAB:S1"], true) is("photo with its part", book.photos["LAB:P1"], true)
			end
			if KIND == "again" and ends == 1 then task.delay(1, function() out("AGAIN") remote:FireServer("restart", workspace:GetAttribute("Run")) end) return end
			task.delay(1, function() out("NEXT") remote:FireServer("next") end)
		elseif a == "menu" and ends > 0 then _G.DONE = true out("DONE") ask:InvokeServer("done") end
	elseif what == "beat" then
		out("BEAT", a, b and "again" or "") plan += 1 count[a] = (count[a] or 0) + 1
		if U.enough(a) then return end
		if KIND == "quit" and not quits[a] and a ~= "one" then plan += 1 local my = plan task.delay(2.2, function() if plan == my then quit(a) end end) return end
		local my, f = plan, R[a]
		task.spawn(function() mine[coroutine.running()] = my nap(0.2) f(count[a]) end)
	elseif what == "say" then saw[b] = true out("SAYS", typeof(a) == "Instance" and a.Name or "-", b)
	elseif what == "do" then saw[a[1]] = true if a[1] == "count" then told["count:" .. a[2] .. ":" .. tostring(a[3])] = true elseif a[1] == "recall" then told.recall = tostring(a[2] or "-") end
		local w = {} for _, v in ipairs(a) do table.insert(w, tostring(v)) end out("DO", table.concat(w, " "))
		for k in pairs(a) do if type(k) ~= "number" then wrong("mixed table", k) end end
	elseif what == "cp" then out("SAVED", a) elseif what == "secret" then out("FOUND", a, b) end
end
remote.OnClientEvent:Connect(on)
T.untilTrue(function() return workspace:GetAttribute("Phase") end, 20, "the director")
task.wait(0.5)
out("PLAY LAB", KIND, workspace:GetAttribute("From") or "")
U.play("LAB")
