-- plays Mission 2 (client): tests/M2_run.py. workspace attribute Run_ = quiet | loud | falls | wrong, Start_ = checkpoint
-- sneak and fight have no god mode and nobody is taken away by command: sneak has to reach the locker unseen, fight shoots its way
-- It walks on real ways, looks at things and presses the word that really stands there. Men fall when it says so (server).
local RS, RunService, Path = game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("PathfindingService")
local player = T.plr()
local remote, ask = RS:WaitForChild("Mission"), RS:WaitForChild("M2Ask", 20)
local KIND, START, SNAPS = workspace:GetAttribute("Run_") or "quiet", workspace:GetAttribute("Start_"), workspace:GetAttribute("Snaps")
T.script([[ shared.Use = require(game.ReplicatedStorage.Use) shared.Hud = require(game.ReplicatedStorage.HudText) shared.Control = require(game.ReplicatedStorage.Control) shared.Loop = require(game.ReplicatedStorage.StreetLoop) shared.Places = require(game.ReplicatedStorage.Places) shared.Loot = require(game.ReplicatedStorage.Loot) shared.Menus = require(game.ReplicatedStorage.Menus) shared.Held = require(game.ReplicatedStorage.Held) ]])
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
		for i, w in list do if i > 1 and not walk(w.Position, i == #list and (near or 1.3) or 1.4, KIND == "sneak" and 16 or 6) then good = false break end end
		if good or walk(p, near or 1.3, KIND == "sneak" and 16 or 5) then return true end
	end
	wrong("no way from", tostring(T.root().Position), "to", tostring(p)) T.char():PivotTo(CFrame.new(p + Vector3.new(0, 3, 0))) nap(0.3) return false
end
local function press(id, limit, quiet) -- looks at it, waits for its word, presses it, holds if it has to
	local u = map().Uses:FindFirstChild(id)
	local at = u and u.Position or id == "shift" and Vector3.new(26, 8.4, -44.3)
	local e = os.clock() + (limit or 4)
	repeat if at then aim(at, 0.1) end nap(0.05) until shared.Use.shown() == id or os.clock() > e
	local now, word, _, hold = shared.Use.shown()
	if now ~= id then if not quiet then local eye = workspace.CurrentCamera.CFrame.Position local r = at and workspace:Raycast(eye, (at - eye) * 1.05) wrong("act", tostring(shared.Control.owner("act")), "wall", r and r.Instance:GetFullName(), "dist", at and (at - eye).Magnitude)
		wrong("the word of", id, "does not stand there, but", tostring(now), "at", tostring(T.root().Position)) out("DIAG held", tostring(shared.Held.up())) for _, m in workspace.Enemies:GetChildren() do if not m:GetAttribute("Dead") and not m:GetAttribute("Killed") then out("DIAG man", m.Name, tostring(m:GetAttribute("Who")), tostring(m:GetAttribute("State"))) end end remote:FireServer("use", id) end return false end
	out("PRESS", id, word) snap("use_" .. id)
	local hud = player.PlayerGui.HitHUD
	hud.UsePressed:Fire() nap((tonumber(hold) or 0) + 0.15) hud.UseReleased:Fire() nap(0.3)
	return true
end

local function alive(who) return ask:InvokeServer("alive", who) end
local function down(...) for _, who in { ... } do if alive(who) > 0 then out(who, "falls") ask:InvokeServer("fall", who, "choke") nap(0.2) end end end
local function men() out("MEN", table.concat(ask:InvokeServer("men"), " ")) end
local function shut() for i = 1, 6 do if shared.Held.up() then shared.Held.close() end nap(0.4) end end
local function beat() return workspace:GetAttribute("Beat") end
local V = Vector3.new
local function at(x, y, z) go(V(x, y, z)) end
local function reach(b, s) till(function() return beat() == b end, s or 30, "beat " .. b) end
local function held(id, secs, limit) -- takes it and keeps his hand there
	local u = map().Uses:FindFirstChild(id) local e = os.clock() + (limit or 4)
	repeat aim(u.Position, 0.1) nap(0.05) until shared.Use.shown() == id or os.clock() > e
	if shared.Use.shown() ~= id then wrong("no word on", id, tostring(shared.Use.shown())) return false end
	out("HOLD", id) local hud = player.PlayerGui.HitHUD hud.UsePressed:Fire() nap(secs) hud.UseReleased:Fire() nap(0.3) return true
end
local function loudly() return KIND == "loud" or KIND == "fight" end
local function fell(n, key) return KIND == "falls" and (count[key] or 0) == n end
local P = {}

-- ===== sneak: what he sees is printed, one look that becomes "he knows" is WRONG at the locker

local seenAny, worst = {}, {}
local function look() local t = {} for _, m in ask:InvokeServer("watch") do t[m.who] = m end return t end
local function V3s(v) return string.format("(%.0f,%.0f,%.0f)", v.X, v.Y, v.Z) end
local function watcher()
	task.spawn(function()
		while true do
			task.wait(0.25)
			local me = T.root() and T.root().Position
			for who, m in look() do
				if m.aware > (worst[who] or 0) + 0.15 or (m.state == "combat" or m.aware >= 1) and not seenAny[who] then
					worst[who] = m.aware
					if m.state == "combat" or m.aware >= 1 then seenAny[who] = true out("NOTICED", who, m.state, "man", V3s(m.at), "me", V3s(me), "beat", tostring(beat())) else out("aware", who, string.format("%.2f", m.aware), "man", V3s(m.at), "me", V3s(me)) end
				end
			end
		end
	end)
end
local function waitMen(fn, seconds, what) local e = os.clock() + seconds while os.clock() < e do local m = look() if fn(m) then return true end nap(0.25) end wrong("waited in vain:", what) local m = look() for who, v in m do out("  man", who, v.state, V3s(v.at)) end ask:InvokeServer("done") return false end
local function unseen() local n = 0 for _ in seenAny do n += 1 end is("nobody noticed him", n, 0) is("not loud", flag("loud"), false) end
local function flatd(a, b) return ((a - b) * V(1, 0, 1)).Magnitude end
local S = {}
function S.salt()
	T.crouch(true) watcher()
	waitMen(function(m) local a = m.M2_1.at return a.Z < 57 or a.X > 27 end, 60, "the torch of the yard goes away")
	at(-4.5, 0, 96) at(-21, 0, 93) at(-24.4, 0, 80) -- along the boards, then the long way round the man with the shovel
	waitMen(function(m) local a, g = m.M2_1.at, m.M2_1.state return g == "calm" and (a.X > 26 or a.Z > 80) end, 90, "the torch is away from the ramp")
	at(-24.6, 0, 62) at(-25.3, 0, 49) reach("lamp", 30) end
function S.lamp()
	T.crouch(true) at(-24.6, 0, 62)
	-- the torch of the yard has just begun its long stand at the north end: that is the time
	waitMen(function(m) return m.M2_1.at.Z < 75 end, 60, "the torch is on its way round")
	waitMen(function(m) return m.M2_1.at.Z > 82 end, 90, "the torch stands at the north end")
	go("RampSwitch") press("switch") is("ramp dark", flag("dark_ramp"), true)
	at(-23, 0, 58) at(-16, 0, 65) at(-8, 0, 66.5) -- ready at the foot of the ramp before the man moves
	waitMen(function(m) return m.M2_2.at.X < -14.5 and m.M2_1.at.Z > 70 end, 40, "he goes to mend the lamp of the door, the torch is away")
	out("MEND ramp", tostring(os.clock())) at(-6, 4, 49.5) press("rampdoor") nap(1.2) walk(V(-8.4, 4, 40.8), 0.6) reach("hall", 20) end
function S.hall()
	T.crouch(true) walk(V(-8.4, 4, 40.8), 0.6) aim(V(2, 8, 0), 0.1) nap(0.3) snap("hall")
	-- the easy lane is the middle one, while the two at the west end still talk: no time to stand about. The cord takes its lamp
	walk(V(-2, 4, 30), 2, 12) walk(V(-2, 4, 12), 2, 8)
	local head = map():FindFirstChild("CamLane3", true):FindFirstChild("Head", true)
	local rest = head:GetPivot().LookVector
	till(function() return head:GetPivot().LookVector.X > rest.X + 0.2 end, 14) out("camera turned away", string.format("%.2f %.2f", rest.X, head:GetPivot().LookVector.X))
	walk(V(-0.4, 4, -0.6), 0.9, 14) press("cord2", 3) is("lane 2 dark", flag("dark_lane2"), true)
	at(-3, 4, -28)
	waitMen(function(m) return m.M2_6.at.X < 16.5 end, 40, "the man on the stairs turns his back")
	at(8, 4, -32)
	at(12.8, 4, -34.5) press("crate") is("crate", flag("crate"), true) reach("locker", 20) end
function S.locker()
	T.crouch(true) walk(V(18, 4, -34.2), 0.8) press("lockerW", 3) nap(0.8) at(23, 4, -35.5) nap(1) snap("lockerin")
	unseen() out("SNEAK reached the locker, noticed", tostring(next(seenAny)), "falls", tostring(workspace:GetAttribute("Falls")))
	out("DONE") ask:InvokeServer("done") nap(5) end
function P.fence()
	ask:InvokeServer("god", KIND ~= "sneak" and KIND ~= "fight") T.crouch(false) nap(1)
	if flag("fence") then at(0, 0, 103) return end
	if (count.fence or 0) > 1 then at(-1.8, 0, 109.8) press("fence") at(0, 0, 103) return reach("salt", 10) end
	till(function() return said.M2_ROSA_03 end, 30, "Rosa talks") nap(1)
	press("sticker") nap(0.5) press("vandooropen") nap(2) snap("fence")
	at(-1.8, 0, 109.8) if fell(1, "fence") then hurt() end
	press("fence") is("fence", flag("fence"), true) nap(1) at(0, 0, 103) reach("salt", 10) end
function P.salt()
	nap(0.5) down("GOYO", "M2_1") snap("yard") at(-4.5, 0, 96) at(-4.5, 0, 70) go("RampWait") reach("lamp", 15) end
function P.lamp()
	if not flag("dark_ramp") then go("RampSwitch") end
	if fell(1, "lamp") then nap(3) hurt() end
	nap(2) press("switch") is("ramp dark", flag("dark_ramp"), true) nap(1) down("M2_2") at(-8.4, 4, 49.5) press("rampdoor") nap(1) go("HALLIN") reach("hall", 10) end
function P.hall(n)
	nap(1) snap("hall")
	if KIND == "fight" then return P.hallfight() end
	if KIND == "loud" then nap(14) T.equip("USP Compact") nap(1.5) T.look(V(0, 10, 0), 0.2) nap(0.3) T.fire(0.2) nap(0.8) T.fire(0.2) nap(0.5) out("SHOT", tostring(player:GetAttribute("Ammo")), tostring(player:GetAttribute("ShotAt")), tostring(player:GetAttribute("ShotQuiet")), tostring(T.char():FindFirstChildOfClass("Tool"))) till(function() return flag("loud") end, 6, "loud") nap(11) men() is("two from the truck", alive("gate"), 2) snap("loudhall") end
	down("M2_6", "M2_3", "M2_4", "M2_5", "M2_7", "M2_8")
	if KIND == "wrong" then at(24.4, 4, 1) press("cord3") at(18, 4, -34) press("lockerW") go("LOCKER") nap(3) is("still hall", beat(), "hall") end
	at(-22.8, 4, 3) press("cord1") nap(1) is("lane 1 dark", flag("dark_lane1"), true)
	if KIND == "quiet" then at(0, 4, -2) press("cord2") end
	nap(2) at(12.8, 4, -34) press("crate") is("crate", flag("crate"), true) reach("locker", 15) end
function P.locker()
	if fell(1, "locker") then nap(5) hurt() end
	if not flag("lockerW") and T.root().Position.X < 20.5 then at(18, 4, -34) press("lockerW") nap(1) end
	at(29, 4, -37) press("pistol") nap(1) is("quiet gun", flag("quietGun"), true) nap(1)
	down("M2_6", "M2_7", "M2_8") at(24, 4, -38.5) nap(3) press("boots", 10) nap(1) shut() nap(1)
	at(26, 4, -41.5) press("shift", 8) nap(1) shut() nap(1)
	down("M2_6") at(24.2, 4, -32) press("lockerS") nap(1) go("OFFICE") reach("office", 25) end
function P.office()
	local my = plan
	task.spawn(function() mine[coroutine.running()] = my for _, e in { { "M2_CONTA_03", "c2" }, { "M2_CONTA_10", "c3" }, { "M2_CONTA_17", "c4" }, { "M2_CONTA_22", "c5" }, { "M2_CONTA_23", "c6" } } do till(function() return said[e[1]] end, 150) nap(1) local c = workspace.Enemies:FindFirstChild("CONTA", true) for _, m in workspace.Enemies:GetChildren() do if m:GetAttribute("Who") == "CONTA" then c = m end end if c and c:FindFirstChild("Head") then aim(c.Head.Position - V(0, 0.8, 0), 0.1) nap(0.3) end snap(e[2]) end end)
	nap(1) if fell(1, "office") then nap(2) hurt() end
	if not flag("office") then walk(V(15.5, 18, -35)) press("office") is("door", flag("office"), true) nap(2) end
	walk(V(15.5, 18, -35), 1) walk(V(19.5, 18, -35), 0.8) nap(1.5) do local m = workspace:FindFirstChild("CONTA", true) if m and m:FindFirstChild("Head") then aim(m.Head.Position - V(0, 0.8, 0), 0.1) nap(0.4) end end snap("c1") walk(V(23, 18, -35), 1) nap(0.5) walk(V(25, 18, -33), 0.8) walk(V(31.4, 18, -33), 0.8) walk(V(31.4, 18, -38), 0.8) out("IN OFFICE", tostring(T.root().Position))
	if KIND == "wrong" then press("put_down", 2, true) press("receiver", 2, true) end
	if KIND ~= "wrong" then is("loud", flag("loud"), loudly()) end down("M2_7", "M2_8")
	till(function() return said[flag("loud") and "M2_CONTA_02" or "M2_CONTA_01"] end, 20, "Conta") nap(3) for _, m in workspace.Enemies:GetChildren() do if m:GetAttribute("Who") == "CONTA" and m:FindFirstChild("Head") then aim(m.Head.Position - V(0, 0.8, 0), 0.1) nap(0.4) end end snap("office")
	press("put_down") is("phone down", flag("put_down"), true)
	till(function() return said.M2_CONTA_07 end, 60, "the salt") nap(5)
	if KIND == "wrong" then held("receiver", 1.5) nap(2) end
	if KIND == "quiet" or KIND == "falls" then
		held("receiver", 36, 6) till(function() return flag("heldRing") end, 30, "six rings")
	else
		local u = map().Uses.receiver aim(u.Position) nap(0.3) till(function() aim(u.Position, 0.05) return shared.Use.shown() == "receiver" end, 5, "word receiver")
		player.PlayerGui.HitHUD.UsePressed:Fire() till(function() return said.M2_CONTA_13 end, 40, "five") nap(3) player.PlayerGui.HitHUD.UseReleased:Fire() out("LET GO") end
	till(function() return said.M2_CONTA_22 end, 90, "the case") nap(2) snap("case")
	walk(V(30.6, 18, -37), 0.8) press("list") nap(1) shut() nap(1)
	walk(V(30.6, 18, -36), 0.8) press("envelope") is("key", flag("cageKey"), true) walk(V(31.4, 18, -33), 0.8) walk(V(25, 18, -33), 0.8) reach("cage", 60) end
function P.cage(n)
	nap(1) if T.root().Position.X > 17 and T.root().Position.Z < -30 then walk(V(23, 18, -35), 1) walk(V(15.5, 18, -35), 1) walk(mark("OFFICE"), 1.5) end go("CAGE") if fell(1, "cage") then hurt() end
	if not flag("cage") then press("cage") is("cage open", flag("cage"), true) nap(1.5) end
	at(21.6, 18, 27) if KIND == "wrong" then held("charge1", 0.5) is("too short", flag("charge1"), false) end press("charge1") is("charge1", flag("charge1"), true) snap("charge")
	at(27.5, 18, 28) press("charge2")
	at(30, 18, 23.5) press("ak") nap(0.5)
	at(24.5, 18, 30.5) press("charge3") reach("night", 15) end
function P.night()
	go("Lookout") if KIND == "falls" and (count.night or 0) == 1 then nap(3) hurt() end
	till(function() return flag("power_all") end, 40, "the switch") snap("night") nap(2) men() down("M2_7", "M2_8")
	at(0, 4, -36) at(0, 4, -50) reach("quay", 30) end
function P.quay()
	nap(3) snap("quay")
	if KIND == "falls" then
		if count.quay == 1 then nap(5) hurt() end
		if count.quay == 2 then out("wait for clock zero") nap(100) wrong("the clock never ran out") end
	end
	if KIND == "fight" then return P.quayfight() end
	if KIND == "loud" then nap(20) men() down("M2_9", "M2_10", "M2_11") end
	if KIND == "quiet" then nap(62) men() snap("run") end
	at(30, 4, -56) at(56, 4, -60) press("climb") reach("van", 10) end
function P.van()
	nap(2) snap("vandoor") press("pulldoor", 6) till(function() return flag("gunsGone") end, 12, "guns gone")
	till(function() return workspace:FindFirstChild("M2_Film") end, 10, "the film")
	local t0 = os.clock() for i, t in { 1.8, 4.6, 6.8, 12.2, 15.6, 18.6 } do nap(t - (os.clock() - t0)) snap("film" .. i) end
	nap(30) wrong("no end screen") end

-- ===== fight: no god. Real shots, he breaks away behind something when two see him or it hurts, comes out when he is whole again
local ray = RaycastParams.new() ray.FilterType = Enum.RaycastFilterType.Exclude
local function hp() local h = T.char() and T.char():FindFirstChildOfClass("Humanoid") return h and h.Health or 0 end
local function foes(from) -- armed men who live: { head, how far, seen from there }
	ray.FilterDescendantsInstances = { T.char(), workspace.Enemies, workspace.CurrentCamera }
	local list = {}
	for _, m in T.men() do
		local h = m:FindFirstChild("Head")
		if h and m:GetAttribute("Gun") and not m:GetAttribute("Dead") and not m:GetAttribute("Killed") and not m:GetAttribute("Spare") then
			table.insert(list, { head = h, d = (h.Position - from).Magnitude, seen = not workspace:Raycast(from, h.Position - from, ray) })
		end
	end
	table.sort(list, function(a, b) return a.d < b.d end)
	return list
end
local function cover() -- the nearest spot where nobody sees his chest, on the floor he stands on
	local me = T.root().Position
	for r = 3, 18, 3 do
		for i = 0, 11 do
			local p = me + V(math.cos(i * math.pi / 6) * r, 0, math.sin(i * math.pi / 6) * r)
			ray.FilterDescendantsInstances = { T.char(), workspace.Enemies, workspace.CurrentCamera }
			if not workspace:Raycast(me, p - me, ray) and workspace:Raycast(p, V(0, -5, 0), ray) then
				local hidden = true
				for _, f in foes(p + V(0, -0.5, 0)) do if f.seen and f.d < 90 then hidden = false break end end
				if hidden then return p end
			end
		end
	end
end
local function fight(done, limit, home)
	local e = os.clock() + limit
	local gun = player.Backpack:FindFirstChild("AKM") and "AKM" or "USP Compact"
	T.equip(gun) nap(0.4)
	while os.clock() < e and not done() do
		local eye = workspace.CurrentCamera.CFrame.Position
		local list, seen = foes(eye), {}
		for _, f in list do if f.seen and f.d < 100 then table.insert(seen, f) end end
		if hp() < 55 or #seen >= 3 then
			local c = cover()
			if c then T.crouch(false) walk(c, 1, 3) end
			T.crouch(true)
			local till_ = os.clock() + 14 while hp() < 92 and os.clock() < till_ do local near = foes(workspace.CurrentCamera.CFrame.Position)[1] if near and near.seen then break end nap(0.25) end
		end
		eye = workspace.CurrentCamera.CFrame.Position
		local t for _, f in foes(eye) do if f.seen and f.d < 100 then t = f break end end
		if t then
			aim(t.head.Position - V(0, 0.3, 0) + V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * t.d / 45, 0.18)
			for _ = 1, 3 do if gun == "AKM" then T.fire(0.12) else T.fire(0.05) end nap(0.14) end
			if os.clock() - (said.log or 0) > 4 then said.log = os.clock() out("SHOOT at", math.floor(t.d), "hp", math.floor(hp()), "seen", #seen, "left", #list, "ammo", tostring(player:GetAttribute("Ammo"))) end
		elseif list[1] and not home then
			T.crouch(true) go(list[1].head.Position - V(0, 2, 0), 14) nap(0.1)
		else
			if list[1] then aim(list[1].head.Position, 0.2) end
			T.crouch(false) nap(0.4)
		end
		if (player:GetAttribute("Ammo") or 1) == 0 then T.reload() nap(2.6) end
	end
	T.crouch(false)
	out("FIGHT over, hp", math.floor(hp()), "falls", tostring(workspace:GetAttribute("Falls")), "left", #foes(workspace.CurrentCamera.CFrame.Position))
end
function P.hallfight()
	T.crouch(true) nap(14) T.equip("USP Compact") nap(1.5) ask:InvokeServer("god", false) aim(V(0, 10, 0), 0.2) nap(0.3) T.fire(0.2) nap(0.8) T.fire(0.2) nap(0.5) out("SHOT", tostring(player:GetAttribute("Ammo")), tostring(player:GetAttribute("ShotAt")))
	till(function() return flag("loud") end, 6, "loud") snap("loudhall")
	fight(function() local n = 0 for _, w in { "M2_3", "M2_4", "M2_5", "M2_6", "M2_7", "M2_8" } do n += alive(w) end return n == 0 end, 150, true)
	ask:InvokeServer("god", true)
	at(12.8, 4, -34) press("crate") is("crate", flag("crate"), true) reach("locker", 15) end
function P.quayfight()
	ask:InvokeServer("god", false) nap(1)
	T.crouch(true)
	local t0 = os.clock()
	fight(function() return os.clock() - t0 > 55 end, 75, true)
	out("to the van, hp", math.floor(hp())) at(30, 4, -56) at(56, 4, -60) ask:InvokeServer("god", true) press("climb") reach("van", 10) end

local function on(what, a, b)
	if what == "phase" then
		out("PHASE", a, b and (b.id or b.cp) or "", "beat", tostring(workspace:GetAttribute("Beat")))
		if a == "down" or a == "menu" then plan += 1 player:Move(Vector3.zero) end
		if a == "down" and KIND == "sneak" then wrong("he fell while sneaking") task.spawn(ask.InvokeServer, ask, "done") end
		if a == "down" then T.crouch(false) _G.fellAt = os.clock() elseif a == "play" and _G.fellAt then out(string.format("AGAIN after %.1f s", os.clock() - _G.fellAt)) _G.fellAt = nil end
		if a == "end" then
			plan += 1
			local s = {} for _, p in b.people do table.insert(s, p.who .. (p.seen and " saw" or "") .. (p.alive and " lives" or " down")) end
			out(string.format("END %s %d:%02d falls %d seen %d papers %d of %d next %s |", b.title, b.time // 60, b.time % 60, b.falls, b.seen, b.papers[1], b.papers[2], b.after and b.after.id or "-"), table.concat(s, ", "))
			local book = ask:InvokeServer("book") is("done", book.done.M2, true) is("photo2", book.photos["M2:photo2"], true)
			out("HURT", tostring(workspace:GetAttribute("BotHurt"))) out("DONE") nap = task.wait ask:InvokeServer("done")
		end
	elseif what == "beat" then
		out("BEAT", a, b and "again" or "") plan += 1 count[a] = (count[a] or 0) + 1
		local my, f = plan, P[a]
		player:Move(Vector3.zero) said, caps = {}, {}
		task.spawn(function() mine[coroutine.running()] = my nap(0.2) till(function() return workspace:GetAttribute("Phase") == "play" end, 20, "play") if KIND == "sneak" and S[a] then f = S[a] end if f then f(count[a]) end end)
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
out("PLAY M2", KIND, START or "")
