-- plays Mission 3 (client): tests/M3_run.py. workspace attribute Run_ = quiet | loud | falls | nothing
-- It does what a player does: presses the words at the things (U of bot_kit.luau), looks through the glass, shoots when the ring is closed, runs and jumps by itself, holds with the button HOLD.
-- workspace attribute Snaps = true: pictures (T.snap) at the moments worth looking at
local RS, RunService = game:GetService("ReplicatedStorage"), game:GetService("RunService")
local player = T.plr()
local remote, ask = RS:WaitForChild("Mission"), RS:WaitForChild("BotAsk", 20)
local KIND = workspace:GetAttribute("Run_") or "quiet"
local function out(...) print(string.format("BOT %6.1f", T.now()), ...) end
local function wrong(...) out("WRONG", ...) end
local plan, mine, count, said, texts = 0, {}, {}, {}, {}
local function check() if mine[coroutine.running()] ~= plan then coroutine.yield() end end
local function nap(s) local e = os.clock() + (s or 0) repeat task.wait() check() until os.clock() >= e end
local function hud0(name) player.PlayerGui.HitHUD[name]:Fire() end
local function snap(name) if workspace:GetAttribute("Snaps") then T.snap(name) end end
local function map() local n = workspace:GetAttribute("MapReady") return n and workspace:FindFirstChild(n) end
local function flag(name) local m = map() return m and m:GetAttribute("F_" .. name) or false end
local function is(what, a, b) if a ~= b then wrong(what, "is", tostring(a), "must be", tostring(b)) end end
local function till(fn, seconds, what) local e = os.clock() + (seconds or 10) while not fn() do task.wait() check() if os.clock() > e then if what then wrong("never came:", what) end return false end end return true end
local function push(id) out("USE", id) remote:FireServer("use", id) nap(0.3) end -- past the word on his screen: for what may not work now
local walkTo -- below
local function use(id, near) -- as a player: the word stands there, he presses or holds
	local ok, why = U.use(id, function(x, z) walkTo(Vector3.new(x, 0, z), 1.2) end, near and { near = false } or nil) check()
	out("USE", id, ok and "" or "no word: " .. tostring(why)) if not ok then wrong("no word for", id, why) remote:FireServer("use", id) end nap(0.3) end
local function tell(id) remote:FireServer("event", id) end
local function mark(name) local p = map().Marks:FindFirstChild(name) return p and p.Position end
local function hurt() out("I FALL in", workspace:GetAttribute("Beat")) ask:InvokeServer("hurt") nap(30) wrong("no new try came") end
local function man(who) for _, f in { "Enemies", "Crowd" } do for _, m in workspace:FindFirstChild(f) and workspace[f]:GetChildren() or {} do if m:GetAttribute("Who") == who then return m end end end end
local function head(who) local m = man(who) return m and m:FindFirstChild("Head") and m.Head.Position end
local function probe(who) local at = head(who) if not at then return out("PROBE no", who) end local eye = workspace.CurrentCamera.CFrame.Position local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = { player.Character, workspace.CurrentCamera } local h = workspace:Raycast(eye, at - eye, rp) out("PROBE", who, "eye", tostring(eye), "at", tostring(at), "hit", h and h.Instance:GetFullName() or "-", h and tostring(h.Position) or "", "off", math.floor(math.deg(math.acos(math.clamp(workspace.CurrentCamera.CFrame.LookVector:Dot((at - eye).Unit), -1, 1))))) end
local function gui() return player.PlayerGui:FindFirstChild("M3") end
local function press(name) local e = gui() and gui():FindFirstChild(name) if e then e:Fire() else wrong("no button", name) end end
local function aim(at, s) T.look(at, s or 0.3) end
local function watch(who, s) -- keeps him in the middle, as a thumb would
	local e = os.clock() + s
	while os.clock() < e do local at = head(who) if not at then local p = who == "MarcoFrame" and Vector3.new(-33.3, 3.6, -68.1) at = p end if not at then wrong("nobody to look at:", who) return end T.look(at) RunService.RenderStepped:Wait() check() end
end
local fast, want = false, nil -- his thumbs: where he runs and looks, right before Control's camera in every picture
RunService:BindToRenderStep("BotLegs", 199, function()
	if want then
		local eye = workspace.CurrentCamera.CFrame.Position
		workspace.CurrentCamera.CFrame = CFrame.lookAt(eye, eye + want)
		if fast and player:GetAttribute("Sprint") ~= true then T.sprint(true) end
		player:Move(want)
	end
end)
local function flat(p) return (p - T.root().Position) * Vector3.new(1, 0, 1) end
local function rest() want = nil player:Move(Vector3.zero) end
local function go(p, near, limit) -- runs there, eyes ahead
	local e, last, stuck = os.clock() + (limit or 12), T.root().Position, 0
	while true do
		local d = flat(p)
		if d.Magnitude < (near or 1.6) then return true end
		want = d.Unit
		local dt = RunService.RenderStepped:Wait() check()
		stuck = (T.root().Position - last).Magnitude < 0.03 and stuck + dt or 0 last = T.root().Position
		if stuck > 0.4 then T.jump() end
		if stuck > 3 or os.clock() > e then wrong("stuck at", tostring(T.root().Position), "on the way to", tostring(p)) rest() return false end
	end
end
walkTo = function(p, near) go(p, near) rest() end
local function leap(to) -- from the edge, at full speed
	local e, up = os.clock() + 3, false
	while os.clock() < e do
		local d = flat(to)
		if d.Magnitude < 1.8 and T.hum().FloorMaterial ~= Enum.Material.Air then break end
		want = d.Magnitude > 0.5 and d.Unit or want
		if not up then up = true T.jump() end
		RunService.RenderStepped:Wait() check()
		if T.root().Position.Y < to.Y - 4 then break end
	end
end

local P = {}
function P.case()
	if KIND == "nothing" then for _, id in { "rifle", "cable", "grab", "pull" } do push(id) end is("nothing happens", workspace:GetAttribute("Beat"), "case") till(function() return texts.M3_U02 end, 40, "help with the case") else nap(3) end
	go(Vector3.new(-13, 40, 6)) rest() aim(Vector3.new(-12.5, 43.5, 1)) snap("case") use("posts") nap(1) hud0("UsePressed") nap(0.05) hud0("UseReleased") nap(0.6) use("case") is("open", flag("case"), true) nap(0.5) use("glass") end
function P.three()
	local g = player.PlayerGui.ScopeGlass.Glass till(function() return g.Visible end, 5, "the glass") nap(0.5)
	if KIND == "nothing" then return end -- 20 s: led to the hotel. The other two: help, then led there
	aim(mark("M3_1") + Vector3.new(0, 4, 0), 0.6) watch("M3_1", 2) snap("bank") aim(mark("M3_3") + Vector3.new(0, 4, 0), 0.8) watch("M3_3", 2.2) snap("theater") aim(mark("M3_2") + Vector3.new(0, 4, 0), 0.8) watch("M3_2", 2) snap("hotel") watch("M3_2", 6) snap("wave") end
local shots = { quiet = true }
local function hud(name) player.PlayerGui.HitHUD[name]:Fire() end
local function ring() local r = player.PlayerGui.ScopeGlass.Glass.Bell return r.Visible and r.AbsoluteSize.X or 999 end
local function scoped() return player.PlayerGui.ScopeGlass.Glass.Visible end
local function shot(who, on) -- on = waits for the ring
	if not head(who) then return end
	till(scoped, 5, "the eye at the glass") aim(head(who), 0.5)
	if on then till(function() if head(who) then T.look(head(who)) end return ring() > 80 and ring() < 500 end, 9, "a ring") till(function() if head(who) then T.look(head(who)) end return ring() < 60 end, 3, "the ring closes") end
	if head(who) then T.look(head(who)) end
	snap("shot_" .. who) hud("FireDown") out("SHOT at", who) nap(0.08) hud("FireUp") nap(1.4)
	is(who .. " is down", ask:InvokeServer("alive", who), 0) end
function P.bell()
	if not flag("rifle") then nap(1) use("rifle") end
	till(scoped, 8, "the rifle at his eye") nap(1.2) snap("tower")
	if KIND == "loud" then nap(4.2) shot("M3_2") nap(1) is("heard", flag("bellMiss"), true) snap("fight") nap(3) out("health in the open", ask:InvokeServer("health")) hud("AimPressed") T.crouch(true) nap(3) out("health behind the wall", ask:InvokeServer("health")) nap(30) return end
	if KIND == "nothing" then till(function() return flag("bellMiss") end, 80, "the thirteenth stroke") is("help", texts.M3_U06, true) nap(4) end
	till(function() return ring() < 300 end, 8, "the first ring") nap(0.95) snap("ring") tell("breath")
	for _, who in { "M3_2", "M3_1", "M3_3" } do shot(who, true) end
	is("nobody heard it", flag("heard"), false) end
function P.caps()
	nap(1) if flag("bellMiss") then return end
	aim(Vector3.new(0, 0, -80), 0.6) nap(1.5) snap("square")
	for _, who in { "PIGEONS", "CAP_WAIT", "WALKER", "MarcoFrame" } do watch(who, 1.4) snap(who) end till(function() return man("ELENA") end, 20, "ELENA") nap(3) for _ = 1, 8 do if not texts.M3_U09 then out("ELENA at", tostring(head("ELENA")), workspace.Enemies.ELENA:GetAttribute("Who"), T.root().Position) watch("ELENA", 2.5) probe("ELENA") do local C = require(RS.Control) out("SCOPE", tostring(require(RS.Scope).active()), "move", tostring(C.owner("move")), "act", tostring(C.owner("act")), "arms", tostring(C.owner("arms")), "hud", tostring(C.owner("hud")), "cam", tostring(C.owner("camera")), "gui", tostring(gui() ~= nil), workspace:GetAttribute("Beat")) end nap(0.3) end end snap("ELENA") watch("MarcoFrame", 2) nap(3) is("words of ELENA", texts.M3_U09, true) watch("SPY", 1.2) snap("SPY") nap(1.4) watch("SPY", 1) end
function P.seen() nap(2.4) snap("photo") end
local function hold(on) press(on and "M3HoldDown" or "M3HoldUp") end
local function strap(letgo) rest()
	use("cable", true) till(function() return gui() and gui():FindFirstChild("M3HoldDown") end, 4, "HOLD at the strap") hold(true)
	if letgo then nap(1.4) hold(false) till(function() return not flag("strap") end, 6, "he fell off the strap") nap(1.5) out("climbed up at", tostring(T.root().Position)) return false end
	nap(1.2) snap("strap") till(function() return flag("half") end, 8, "the other side") nap(0.2) if KIND == "falls" and not count.cable then count.cable = 1 nap(1) hurt() end return true end
function P.run(n)
	fast = true out("I stand at", tostring(T.root().Position))
	local from = 1
	if flag("half") then for i = 1, 40 do local p = map().Marks:FindFirstChild("Run" .. i) if p and p:GetAttribute("By") == "slide" then from = i + 1 end end
	else snap("roofs") go(Vector3.new(23.6, 40, 17), 1.5) leap(Vector3.new(36, 37, 17)) end
	local i = from
	while true do
		local p, last = map().Marks:FindFirstChild("Run" .. i), map().Marks:FindFirstChild("Run" .. i - 1)
		if not p then break end
		if workspace:GetAttribute("Where") then out("to Run" .. i, tostring(T.root().Position)) end
		local by = i > from and last and last:GetAttribute("By")
		if by == "jump" or by == "vault" then leap(p.Position) elseif by == "slide" then
			if KIND == "falls" and count.strap == nil then count.strap = 1 strap(true) i = 13 else strap() end
		else go(p.Position, 1.6) end
		if T.root().Position.Y < p.Position.Y - 6 then out("fell before Run" .. i) count.fell = (count.fell or 0) + 1 rest() if count.fell > 6 then wrong("falls again and again before Run" .. i) return end i = math.max(from + 1, i - 1) local q = mark("Run" .. i - 1) ask:InvokeServer("put", q.X, q.Y, q.Z) nap(0.5) else
			if i == 5 or i == 9 or i == 21 or i == 28 or i == 34 or i == 43 or i == 49 then local s = man("SPY") if s then out("Run" .. i, "he is", math.floor((s:GetPivot().Position - T.root().Position).Magnitude), "ahead") snap("run" .. i) end end
			i += 1 end
	end
	nap(5) wrong("the shell did not begin") end
function P.hold(n)
	fast = false rest() nap(1) snap("hangs") use("grab") till(function() return gui() and gui():FindFirstChild("M3HoldDown") end, 4, "HOLD")
	if KIND == "falls" and n == 2 or KIND == "nothing" and n == 1 then local r = workspace:GetAttribute("Run") nap(9) wrong("he never lost him") return end
	hold(true) nap(3) snap("hold") aim(mark("CapFalls"), 0.3) nap(0.4) snap("down") is("holds", gui():FindFirstChild("M3HoldDown") ~= nil, true)
	till(function() return man("UZI") end, 25, "the man with the Uzi")
	if KIND == "nothing" and n == 2 then nap(14) wrong("the Uzi man was at the edge and nothing happened") return end
	nap(1.5) aim(head("UZI"), 0.6) snap("uzi") out("Uzi walks at", tostring(head("UZI"))) nap(1.5) for _ = 1, 6 do if ask:InvokeServer("alive", "UZI") == 0 or not head("UZI") then break end aim(head("UZI") - Vector3.new(0, 1.4, 0), 0.15) probe("UZI") do local c = workspace.CurrentCamera.CFrame local rp = RaycastParams.new() rp.FilterDescendantsInstances = { player.Character, workspace.CurrentCamera } local h = workspace:Raycast(c.Position, c.LookVector * 100, rp) local m = man("UZI") local hm = m and m:FindFirstChildOfClass("Humanoid") local a = "" for k, v in pairs(m and m:GetAttributes() or {}) do a ..= k .. "=" .. tostring(v) .. " " end out("LOOK hits", h and h.Instance:GetFullName() or "-", "health", hm and hm.Health, m and tostring(m:FindFirstChildOfClass("ForceField")), "peace", player:GetAttribute("Peace"), "safe", player:GetAttribute("Safe"), a) end out("ammo", tostring(T.char():FindFirstChildOfClass("Tool") and T.char():FindFirstChildOfClass("Tool"):GetAttribute("Left")), ask:InvokeServer("alive", "UZI")) T.fire(0.05) nap(0.35) end
	if ask:InvokeServer("alive", "UZI") > 0 then wrong("the pistol did not bring him down, tool", tostring(T.char():FindFirstChildOfClass("Tool"))) ask:InvokeServer("fall", "UZI", "shot") end
	till(function() return flag("canPull") end, 6, "PULL") use("pull", true) is("pulled", flag("pulled"), true) nap(1.2) is("HOLD is gone", gui():FindFirstChild("M3HoldDown"), nil) snap("floor") nap(12) snap("talk") if KIND == "quiet" then till(function() return player.PlayerGui:FindFirstChild("Answer2", true) end, 90, "the choice") snap("choice") nap(1) tell("chose:gun:2") end end
function P.book(n)
	if KIND == "nothing" then return end
	nap(1) use("uzi") use("book") nap(2) snap("book") till(function() return flag("sent") end, 90, "the answer") aim(mark("CapFalls"), 0.4) end

local again = { bell = true, run = true, hold = true } -- in the last beat nobody can hurt him
local R = table.clone(P)
if KIND == "falls" then for name in again do R[name] = function(n) if n == 1 then if name == "bell" then use("rifle") nap(3) elseif name == "run" then nap(6) else nap(1.5) end hurt() else P[name](n) end end end end
require(RS.Scope).Spotted.Event:Connect(function(w) out("SPOTTED", w) end)
local function on(what, a, b)
	if what == "phase" then
		out("PHASE", a, b and (b.id or b.cp) or "")
		if a == "down" or a == "loading" or a == "menu" then plan += 1 rest() end
		if a == "end" then
			plan += 1
			local s = {} for _, p in b.people do table.insert(s, p.who .. (p.seen and " saw" or "") .. (p.alive and " lives" or " down")) end
			out(string.format("END %s %d:%02d falls %d seen %d papers %d of %d next %s |", b.title, b.time // 60, b.time % 60, b.falls, b.seen, b.papers[1], b.papers[2], b.after and b.after.id or "-"), table.concat(s, ", "))
			local book = ask:InvokeServer("book") is("fact bellMiss", book.facts.bellMiss == true, KIND == "loud" or KIND == "nothing") is("done", book.done.M3, true) is("the Uzi is his", book.guns["Mini Uzi"] ~= nil, true)
			is("fact letGo", book.facts.letGo == true, KIND == "quiet") out("facts", book.facts.bellMiss and "bellMiss" or "", book.facts.letGo and "letGo" or "")
			out("DONE") ask:InvokeServer("done")
		end
	elseif what == "beat" then
		out("BEAT", a, b and "again" or "") plan += 1 count[a] = (count[a] or 0) + 1
		local my, f = plan, R[a]
		rest()
		task.spawn(function() mine[coroutine.running()] = my nap(0.2) f(count[a]) end)
	elseif what == "cp" then out("SAVED", a) elseif what == "secret" then out("FOUND", a, b)
	elseif what == "say" then said[b] = true out("SAYS", typeof(a) == "Instance" and (a:GetAttribute("Who") or a.Name) or "-", b)
	elseif what == "do" then
		if a[1] == "text" then for i = 2, #a do texts[a[i]] = true end end
		local w = {} for _, v in ipairs(a) do table.insert(w, tostring(v)) end out("DO", table.concat(w, " "))
	end
end
remote.OnClientEvent:Connect(on)
T.untilTrue(function() return workspace:GetAttribute("Phase") end, 20, "the director")
if not workspace:GetAttribute("Start") then task.wait(0.5) out("PLAY M3", KIND) remote:FireServer("play", "M3") end
if workspace:GetAttribute("Where") then task.spawn(function() while task.wait(1) do local s = man("SPY") out("AT", tostring(T.root().Position), T.hum().WalkSpeed, s and tostring(s:GetPivot().Position)) end end) end
