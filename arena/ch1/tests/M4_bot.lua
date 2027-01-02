-- plays Mission 4 (client): tests/M4_run.py. workspace attribute Run_ = quiet | loud | falls | wrong | fight, Start_ = checkpoint
-- It walks on real ways, looks at things and presses the word that really stands there, presses the car key with its own button. Men fall when it says so (server), only in `fight` it shoots for real.
local RS, RunService, Path = game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("PathfindingService")
local player = T.plr()
local remote, ask = RS:WaitForChild("Mission"), RS:WaitForChild("M4Ask", 20)
local KIND, START, SNAPS = workspace:GetAttribute("Run_") or "quiet", workspace:GetAttribute("Start_"), workspace:GetAttribute("Snaps")
T.script([[ shared.Use = require(game.ReplicatedStorage.Use) shared.Hud = require(game.ReplicatedStorage.HudText) shared.Control = require(game.ReplicatedStorage.Control) shared.Loop = require(game.ReplicatedStorage.StreetLoop) shared.Places = require(game.ReplicatedStorage.Places) shared.Loot = require(game.ReplicatedStorage.Loot) shared.Menus = require(game.ReplicatedStorage.Menus) ]])
local function out(...) print(string.format("BOT %6.1f", T.now()), ...) end
local function wrong(...) out("WRONG", ...) end
local plan, mine, count, said, texts, caps = 0, {}, {}, {}, {}, {}
local function check() if mine[coroutine.running()] ~= plan then coroutine.yield() end end
local function nap(s) local e = os.clock() + (s or 0) repeat task.wait() check() until os.clock() >= e end
local function snap(name) if SNAPS and string.find(SNAPS, "," .. name .. ",", 1, true) then T.snap(name) nap(0.1) end end
local function map() local n = workspace:GetAttribute("MapReady") return n and workspace:FindFirstChild(n) end
local function flag(name) local m = map() local v = m and m:GetAttribute("F_" .. name) return v ~= nil and v end
local function is(what, a, b) if a ~= b then wrong(what, "is", tostring(a), "must be", tostring(b)) end end
local function till(fn, seconds, what) local e = os.clock() + (seconds or 10) while not fn() do task.wait() check() if os.clock() > e then if what then wrong("never came:", what) end return false end end return true end
local function mark(name) local cf = shared.Places.mark(name) return cf and cf.Position or error("no mark " .. name) end
local function hurt() out("I FALL in", workspace:GetAttribute("Beat")) snap("fall") ask:InvokeServer("hurt") nap(30) wrong("no new try came") end
local function aim(at, s) T.look(at, s or 0.25) end
local function walk(p, near, limit) -- straight
	local e, last, stuck = os.clock() + (limit or 8), T.root().Position, 0
	while true do
		local at = T.root().Position
		local d = (p - at) * Vector3.new(1, 0, 1)
		if d.Magnitude < (near or 1.3) then player:Move(Vector3.zero) return true end
		local eye = workspace.CurrentCamera.CFrame.Position
		workspace.CurrentCamera.CFrame = CFrame.lookAt(eye, eye + d.Unit)
		player:Move(d.Unit)
		local dt = RunService.RenderStepped:Wait() check()
		stuck = (T.root().Position - last).Magnitude < 0.03 and stuck + dt or 0 last = T.root().Position
		if stuck > 1 and stuck < 1.1 then T.jump() end
		if stuck > 2.5 or os.clock() > e then player:Move(Vector3.zero) return false end
	end
end
local function go(p, near) -- a real way there
	p = type(p) == "string" and mark(p) or p
	for try = 1, 3 do
		local way = Path:CreatePath({ AgentRadius = 1.2, AgentHeight = 5, AgentCanJump = false })
		local ok = pcall(function() way:ComputeAsync(T.root().Position, p + Vector3.new(0, 1, 0)) end)
		local list = ok and way:GetWaypoints() or {}
		local good = #list > 0
		for i, w in list do if i > 1 and not walk(w.Position, i == #list and (near or 1.3) or 1.4, 6) then good = false break end end
		if good or walk(p, near or 1.3, 5) then return true end
	end
	wrong("no way from", tostring(T.root().Position), "to", tostring(p)) T.char():PivotTo(CFrame.new(p + Vector3.new(0, 3, 0))) nap(0.3) return false
end
local function press(id, limit, quiet) -- looks at it, waits for its word, presses it, holds if it has to
	local u = map().Uses:FindFirstChild(id)
	local at = u and u.Position or id == "shotgun2" and Vector3.new(-18, 0.6, 40) or id == "shotgun" and shared.Loot.spot(nil, "shotgun").Position
	local e = os.clock() + (limit or 4)
	repeat if at then aim(at, 0.1) end nap(0.05) until shared.Use.shown() == id or os.clock() > e
	local now, word, _, hold = shared.Use.shown()
	if now ~= id then if not quiet then local eye = workspace.CurrentCamera.CFrame.Position local r = at and workspace:Raycast(eye, (at - eye) * 1.05) wrong("act", tostring(shared.Control.owner("act")), "wall", r and r.Instance:GetFullName(), "dist", at and (at - eye).Magnitude)
		wrong("the word of", id, "does not stand there, but", tostring(now), "at", tostring(T.root().Position)) remote:FireServer("use", id) end return false end
	out("PRESS", id, word) snap("use_" .. id)
	local hud = player.PlayerGui.HitHUD
	hud.UsePressed:Fire() nap((tonumber(hold) or 0) > 0 and hold + 0.8 or 0.15) hud.UseReleased:Fire() nap(0.3)
	return true
end
local function key(quiet) local g = player.PlayerGui:FindFirstChild("M4") local b = g and g:FindFirstChild("PressKey") if not b then if not quiet then wrong("no button PRESS in", workspace:GetAttribute("Beat")) end return false end
	local h = flag("honk") b:Fire() nap(0.35) if not quiet and flag("honk") == h then wrong("the key did nothing in", workspace:GetAttribute("Beat")) end out("KEY", tostring(flag("honk"))) return flag("honk") ~= h end
local function choose() T.script("shared.pick = true") local hud = player.PlayerGui:FindFirstChild("HudText") or player.PlayerGui game:GetService("RunService").Heartbeat:Wait() return hud end
local function alive(who) return ask:InvokeServer("alive", who) end
local function down(who) if alive(who) > 0 then out(who, "falls") ask:InvokeServer("fall", who, "shot") nap(0.1) end end
local function men() out("MEN", table.concat(ask:InvokeServer("men"), " ")) end
local function hide(name, look) go(name) T.crouch(true) aim(look or mark("StairFoot") + Vector3.new(0, 4, 0)) end
local function stand() T.crouch(false) end

local P = {}
function P.booth()
	ask:InvokeServer("god", KIND ~= "fight") stand()
	nap(1.5) snap("start") nap(3) snap("drop") till(function() return texts.M4_U01 end, 14, "text U01")
	if KIND == "wrong" then go("SmallGate") press("gate", 3, true) nap(0.5) is("gate stays shut", flag("small_gate"), false) end
	go("KeyBoard", 0.6) aim(map().Uses.key2.Position) nap(1) snap("board") is("torch", flag("torch"), true)
	if KIND == "quiet" or KIND == "falls" then for _, k in { "key5", "key8", "key11" } do press(k) is(k, flag(k), true) end elseif KIND == "loud" then press("key8") end
	press("key2") is("key2", flag("key2"), true) nap(1)
	if KIND ~= "wrong" then aim(mark("CamRamp"), 0.4) nap(0.4) key() nap(0.4) snap("honk1") nap(4.8) end
	go("SmallGate") press("gate") is("gate", flag("small_gate"), true) nap(1) snap("ramp")
	go(Vector3.new(-18, 0, 3)) nap(3) wrong("beat car did not begin") end
function P.car(n)
	nap(0.5) is("early", flag("early"), KIND == "quiet" or KIND == "falls") if flag("early") then is("two men", alive("six"), 2) men() end
	if T.root().Position.Z < -60 then go("SmallGate") go(Vector3.new(-18, 0, 4)) end -- after a fall he starts on top again: the long way down is planned from the gate
	aim(mark("CapUse") + Vector3.new(0, 2, 0)) nap(3) key() nap(0.3) snap("honk2")
	if KIND == "falls" and n == 1 then nap(3) hurt() end
	if flag("early") then
		is("her car is dark", flag("car_light"), false) T.crouch(true) go(Vector3.new(-31, 0, 22)) go(Vector3.new(-30, 0, 38)) go("Corner6") snap("corner") till(function() return said.M4_2_15 end, 45, "the talk of the two") nap(3) men()
		press("wait", 5) nap(3) is("light in her car", flag("car_light"), true) is("two are still there", alive("six"), 2) snap("light")
		if KIND == "quiet" then down("M4_1") nap(1) end stand() end
	go(Vector3.new(-13, 0, 91.5)) press("ticket") nap(1.5) snap("ticket") pcall(function() player.PlayerGui.HitHUD.UsePressed:Fire() end) nap(1)
	go("CapUse", 1) snap("cap") press("cap") nap(3) wrong("beat taps did not begin") end
function P.taps(n)
	is("no way to walk", shared.Control.speed(12) < 0.1, true) nap(4) snap("fan") till(function() return flag("tap") == 1 end, 12, "first tap") snap("tap") till(function() return flag("stair_door") end, 9, "the stair door") nap(1.6) snap("hat")
	till(function() return flag("press") end, 12, "PRESS") nap(0.6) if KIND == "wrong" then nap(14) wrong("nobody began without him") end
	key(true) for i = 1, 4 do nap(i == 1 and 0.02 or 0.4) snap("flash" .. i) nap(0.1) end nap(3) wrong("the fight did not begin") end
local HIDE = { "Hide1", "Hide8" }
function P.hold(n)
	nap(1.6) is("free again", shared.Control.speed(12) > 0.1, true) snap("hold0") men() if (KIND == "falls" or KIND == "wrong") and n == 1 then nap(5) hurt() end
	if KIND == "fight" then return P.shoot(90) end
	hide("Hide1", mark("Near2") + Vector3.new(0, 3, 0)) nap(2) key() nap(0.6) snap("blind") is("headlamps", flag("flash2") or flag("flash5") or flag("flash8") or flag("flash11"), true) nap(3.2) snap("fight") key(true) nap(9)
	is("again after 12 s", key(true), true) nap(4) men()
	if KIND == "loud" then for _, who in { "M4_1", "M4_2", "M4_3", "M4_4", "M4_5", "M4_6" } do ask:InvokeServer("shot") down(who) nap(4) end nap(8) wrong("all are down, it does not go on") end
	down("M4_3") nap(12) down("M4_5") nap(68) wrong("80 s are over") end
function P.rows(n)
	snap("rows0") if (KIND == "falls" or KIND == "wrong") and n == 1 then nap(12) hurt() end
	if KIND == "fight" then return P.shoot(100) end
	hide("Hide2") nap(6) men() till(function() return flag("dark_row2") end, 30, "row 2") nap(1) snap("row2") till(function() return alive("M4_11") > 0 end, 20, "the big man") nap(5) men() snap("heavy") key(true) nap(0.6) snap("heavy_blind") nap(3)
	if KIND ~= "wrong" then down("M4_11") nap(1.4) stand() nap(0.5) go(shared.Loot.spot(nil, "shotgun").Position, 2.5) press("shotgun", 5) is("his shotgun", flag("shotgun"), true) hide("Hide2") end
	till(function() return flag("dark_row4") end, 60, "row 4") nap(1) snap("dark") key(true) nap(0.4) snap("dark_flash") nap(40) wrong("the van does not come") end
function P.van(n)
	nap(0.6) for i = 1, 5 do snap("van" .. i) nap(1) end till(function() return flag("kick") end, 14, "KICK") nap(0.3) snap("van_stands") if (KIND == "falls" or KIND == "wrong") and n == 1 then nap(1) hurt() end
	is("van stands there", (map().Moving.RosaVan:GetPivot().Position - Vector3.new(-21, 0, 3)).Magnitude < 6, true)
	if flag("gunLies") then go("GunLies", 2.5) snap("gunlies") press("shotgun2") is("his shotgun", flag("shotgun"), true) end
	go("VanJump", 2) snap("kick") press("van") nap(1.4) snap("gap") press("van") nap(1.6) snap("away") nap(12) wrong("the ride does not begin") end
local function bullets(name, what, n) -- hits it n times, as his gun would tell it
	local car = map().Moving:FindFirstChild(name) if not car then wrong("no car", name) return end
	for i = 1, n do aim(car[what].Position, 0.05) shared.Loop.bullet(car[what], car[what].Position + Vector3.new(i / 50, 0, 0)) nap(0.12) end end
function P.ride(n)
	nap(1) is("rides", player:GetAttribute("Riding"), true) snap("ride0") if KIND == "wrong" and n == 1 then nap(60) wrong("three bad hits did not bring him back") end
	if KIND == "falls" and n == 1 then nap(5) hurt() end
	till(function() return said.M4_ROSA_04 end, 14, "Tires") aim(Vector3.new(-3, 3, 40)) nap(1) snap("car1") if KIND == "fight" then nap(90) end bullets("Car1", "Radiator", 8) is("car 1 is out", flag("broke_Car1"), true) snap("steam")
	if flag("letGo") then till(function() return said.M4_ROSA_17 end, 45, "He has four") is("no second car", flag("loop_Car2"), false)
	else till(function() return said.M4_ROSA_16 end, 45, "Another one") nap(9) snap("car2") bullets("Car2", "TireL", 1) bullets("Car2", "TireR", 1) is("car 2 is out", flag("broke_Car2"), true) end
	nap(40) wrong("the bridge does not come") end
function P.bridge(n)
	is("rides", player:GetAttribute("Riding"), true) if (KIND == "falls" or KIND == "wrong") and n == 1 then nap(4) hurt() end
	aim(Vector3.new(0, 3, 40)) till(function() return said.M4_ROSA_19 end, 20, "Grab the strap") snap("strap") if KIND ~= "wrong" then press("strap", 3) is("he holds", flag("strap"), true) end aim(Vector3.new(0, 3, 40))
	till(function() return said.M4_ROSA_20 end, 14, "Now") nap(1) snap("ram") if KIND == "wrong" then nap(16) end bullets("Black", "Radiator", 9) is("the black car is out", flag("broke_Black"), true) nap(4) snap("dial") nap(8) wrong("signal did not begin") end
function P.signal(n)
	nap(2.5) press("doors") nap(4.5) snap("capfloor") press("capfloor", 8) nap(4) snap("phone") nap(14) snap("van_talk") is("words", said[KIND == "loud" and "M4_ROSA_25" or flag("toldHer") and "M4_ROSA_26" or "M4_ROSA_24"], true) nap(30) wrong("the church did not begin") end
function P.church(n)
	nap(1) snap("church0")
	go("YouPorch") nap(1) go("Enter") nap(0.5) snap("church1") go("Row6", 3)
	till(function() return said.M4_ELENA_01 end, 50, "she speaks") snap("back") till(function() return said.M4_ELENA_02 end, 12, "Elena") nap(0.6) snap("elena") till(function() return said.M4_YOU_03 end, 14, "light again") snap("box") till(function() return said.M4_ELENA_08 end, 40, "envelopes") nap(2) snap("sits")
	till(function() return said.M4_ELENA_16 end, 80, "dark") nap(1) snap("dark2") till(function() return caps.coin end, 60, "COIN") nap(1) till(function() return said.M4_ELENA_19 end, 20, "you came back") snap("coins") till(function() return said.M4_ROSA_05 end, 20, "Rosa") nap(0.8) snap("rosa") nap(3.4) snap("folder") till(function() return caps.folder end, 20, "TAKE") nap(20) wrong("the last picture did not begin") end
function P.three() nap(1.6) snap("three1") till(function() return flag("three") == 2 end, 20, "OPEN") nap(1.4) snap("three2") nap(3.2) snap("three3") nap(2.4) snap("three4") nap(20) wrong("no end") end

-- real shooting: stays low, comes up when nobody shoots at him, turns to the nearest one he can see
local ray = RaycastParams.new() ray.FilterType = Enum.RaycastFilterType.Exclude
function P.shoot(limit)
	T.equip("AKM") local e, last = os.clock() + limit, 0 T.crouch(true)
	while os.clock() < e do
		local eye = workspace.CurrentCamera.CFrame.Position local best, d
		ray.FilterDescendantsInstances = { T.char(), workspace.Enemies, workspace.CurrentCamera }
		for _, m in T.men() do local h = m:FindFirstChild("Torso") if h and m:GetAttribute("Gun") and not m:GetAttribute("Dead") and not workspace:Raycast(eye, h.Position - eye, ray) then local x = (h.Position - eye).Magnitude if not d or x < d then best, d = h, x end end end
		if best then aim(best.Position + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * d / 22, 0.28) T.fire(0.3) nap(0.35) if os.clock() - last > 12.5 then last = os.clock() key(true) end
		else nap(0.2) end
		if player:GetAttribute("Ammo") == 0 then T.reload() nap(2.8) end
	end
end

local function on(what, a, b)
	if what == "phase" then
		out("PHASE", a, b and (b.id or b.cp) or "", "beat", tostring(workspace:GetAttribute("Beat")))
		if a == "down" or a == "menu" then plan += 1 player:Move(Vector3.zero) end
		if a == "down" then T.crouch(false) _G.fellAt = os.clock() elseif a == "play" and _G.fellAt then out(string.format("AGAIN after %.1f s", os.clock() - _G.fellAt)) _G.fellAt = nil end
		if a == "end" then
			plan += 1
			local s = {} for _, p in b.people do table.insert(s, p.who .. (p.seen and " saw" or "") .. (p.alive and " lives" or " down")) end
			out(string.format("END %s %d:%02d falls %d seen %d papers %d of %d next %s |", b.title, b.time // 60, b.time % 60, b.falls, b.seen, b.papers[1], b.papers[2], b.after and b.after.id or "-"), table.concat(s, ", "))
			local book = ask:InvokeServer("book") is("done", book.done.M4, true) is("photo 4", book.photos["M4:photo4"], true) is("elena", book.facts.elena, true) is("the shotgun is his", book.guns["Remington 870"] ~= nil, true) is("ticket", START ~= nil or book.secrets["M4:ticket"], true)
			out("HURT", tostring(workspace:GetAttribute("BotHurt"))) out("DONE") nap = task.wait ask:InvokeServer("done")
		end
	elseif what == "beat" then
		out("BEAT", a, b and "again" or "") plan += 1 count[a] = (count[a] or 0) + 1
		local my, f = plan, P[a]
		player:Move(Vector3.zero) said, caps = {}, {}
		task.spawn(function() mine[coroutine.running()] = my nap(0.2) if a == "ride" or a == "church" or a == "three" then local want = a == "church" and "Map_Church" or "Map_M4b" till(function() return workspace:GetAttribute("MapReady") == want and workspace:GetAttribute("Phase") == "play" and (a ~= "ride" or player:GetAttribute("Riding")) end, 30, "the map " .. want) nap(0.3) end if f then f(count[a]) end end)
	elseif what == "cp" then out("SAVED", a) elseif what == "secret" then out("FOUND", a, b)
	elseif what == "say" then said[b] = true out("SAYS", typeof(a) == "Instance" and (a:GetAttribute("Who") or a.Name) or "-", b)
	elseif what == "do" then
		if a[1] == "text" then for i = 2, #a do texts[a[i]] = true end elseif a[1] == "caption" then caps[a[2]] = true end
		if a[1] == "scene" then out("SCENE", a[2]) local id = a[2] if KIND == "wrong" then task.delay(2.5, function() shared.Hud.Skipped:Fire() out("SKIP", id) end) end end
		local w = {} for _, v in ipairs(a) do table.insert(w, tostring(v)) end out("DO", table.concat(w, " "))
	end
end
remote.OnClientEvent:Connect(on)
T.script([[ local V = require(game.ReplicatedStorage.Voice) local old = V.play V.play = function(id, ...) shared.voiced = shared.voiced or {} table.insert(shared.voiced, id) return old(id, ...) end ]])
RunService.Heartbeat:Connect(function() local v = shared.voiced if v and #v > 0 then for _, id in v do if not said[id] then said[id] = true out("VOICE", id) end end table.clear(v) end end)
T.untilTrue(function() return workspace:GetAttribute("Phase") end, 20, "the director")
out("PLAY M4", KIND, START or "")
