-- plays one visit H1..H6 (client). workspace attribute Visit, Run_: right | wrong. It does what the flags on_<use> ask for, the way a player would: walks there and presses the word on the screen.
-- wrong: before every step it looks for words that should not be there, toggles the guns, the back door, the lane, the phone's photos. "WRONG ..." = counted by tests/H_run.py
local RS, Path = game:GetService("ReplicatedStorage"), game:GetService("PathfindingService")
local player = T.plr()
local remote = RS:WaitForChild("Mission")
local Places = require(RS:WaitForChild("Places"))
local ID, KIND = workspace:GetAttribute("Visit"), workspace:GetAttribute("Run_")
T.script([[ shared.Use, shared.Held, shared.Hud = require(game.ReplicatedStorage.Use), require(game.ReplicatedStorage.Held), require(game.ReplicatedStorage.HudText) ]])
local function out(...) print(string.format("BOT %6.1f", T.now()), ...) end
local function wrong(...) out("WRONG", ...) end
local function check() end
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
		if not there then out("MOVED: no way to", tostring(x), "stands at", tostring(T.root().Position)) T.root().CFrame = CFrame.new(to + Vector3.new(0, 3, 0)) nap(0.3) end
	end
	player:Move(Vector3.zero)
end
local function down()
	local e = os.clock() + 12
	while shared.Held.up() and os.clock() < e do nap(1.2) shared.Held.close() end
	if shared.Held.up() then wrong("does not go out of his hand") shared.Held.close(true) end
end
local function press(id, soft)
	local u = Places.uses()[id]
	if not u then wrong("no such use", id) return false end
	local at = u.at
	local best, far = nil, (u.reach or 6) - 2 -- the mark a player would stand on
	for _, n in { "BoardYou", "PicturesYou", "BenchYou", "CotYou", "ClockYou", "Lamp", "Hook", "GunWall", "WrenchWall", "Calendar", "PhotoWall", "BackDoorYou", "VanDoor", "HingeL", "HingeR", "ElenaBench", "ElenaVise", "StoolMarco", "SignYou", "LadderFoot", "ShutterIn", "CartPush", "CounterYou", "SalDoorOut", "LaneShoot", "SeatYou", "CurbYou" } do
		local m = Places.mark(n)
		local d = m and ((m.Position - at) * Vector3.new(1, 0, 1)).Magnitude
		if d and d < far and (n ~= "SignYou" or at.Y > 4) then best, far = n, d end
	end
	if id == "shutter" then best = Vector3.new(18.1, 0, T.root().Position.Z < -61 and -63.5 or -57.5) end
	if (at - T.root().Position).Magnitude > (u.reach or 6) - 1 or id == "shutter" then
		if best then go(best) else
			local d = (at - T.root().Position) * Vector3.new(1, 0, 1)
			go(Vector3.new(at.X, T.root().Position.Y - 3, at.Z) - d.Unit * 3)
		end
	end
	player:Move(Vector3.zero)
	T.look(at) local e = os.clock() + 2.5
	while shared.Use.shown() ~= id and os.clock() < e do T.look(at) task.wait() check() end
	if shared.Use.shown() ~= id then
		if soft then return false end
		wrong("no word on the screen for", id, "there is", tostring(shared.Use.shown()), "far", string.format("%.1f", (at - T.root().Position).Magnitude), "at", tostring(T.root().Position))
		remote:FireServer("use", id) nap(0.4) return false
	end
	out("PRESS", id)
	local hud = player.PlayerGui:FindFirstChild("HitHUD")
	hud.UsePressed:Fire() nap((u.hold or 0) + 0.2) hud.UseReleased:Fire() nap(0.5)
	return true
end
local meddled = {}
local function meddle(beat, want) -- the wrong order: what a player might try instead
	for _, id in { "cot", "van", "cart", "shutter", "phone", "calendar", "light", "bag", "pictures" } do
		if id ~= want and not flag("on_" .. id) and shared.Use.shown() == id then wrong("a word that should not be there:", id) end
	end
	if meddled[beat] or want == "nut" or want == "bolt" or beat == "H6_nut" then return end
	meddled[beat] = true
	for _, id in { "cot", "van", "light" } do if id ~= want and not flag("on_" .. id) then remote:FireServer("event", "nothing_" .. id) end end
	for _, id in { "gun_USP", "gun_KNIFE" } do if flag("own_" .. string.sub(id, 5)) then press(id, true) nap(0.3) if beat ~= "H1_cart" then press(id, true) end end end
	if beat == "H2_salt" or beat == "H1_honk" then press("backdoor", true) local m = spot("LaneShoot") go("BackDoorYou", "LaneShoot") nap(1) for i = 1, 5 do remote:FireServer("event", "broke:can" .. i) nap(0.2) end nap(1) go("BackDoorYou") end
	for _, id in { "photo2", "readNews" } do local u = Places.uses()[id] if u and (u.at - T.root().Position).Magnitude < 9 and press(id, true) then down() end end
end
task.spawn(function()
	local e = os.clock() + 60
	while not workspace:GetAttribute("BotReady") and os.clock() < e do task.wait(0.2) end
	remote:FireServer("play", ID)
	out("PLAY", ID, KIND)
	local seen, last, lastBeat, afterGo, since = false, os.clock(), nil, false, os.clock()
	while true do
		task.wait(0.25)
		local now, beat, phase = workspace:GetAttribute("Mission"), workspace:GetAttribute("Beat"), workspace:GetAttribute("Phase")
		if now == ID and phase == "play" then seen = true end
		if beat ~= lastBeat then lastBeat, since = beat, os.clock() out("BEAT", tostring(beat)) end
		if seen and now ~= ID then break end
		if phase == "end" and not afterGo then
			out("END page")
			afterGo, since = true, os.clock()
			nap(1) remote:FireServer("next") nap(3)
		elseif os.clock() - since > 200 then
			wrong("stuck in", tostring(beat), tostring(phase), "held", tostring(shared.Held.up())) break
		elseif phase == "play" and map() then
			local choice = player.PlayerGui:FindFirstChild("HitHUD")
			if shared.Held.up() then
				if not flag("on_cot") then down() end
			end
			local want
			local stand = ({ H4_stool = "BenchYou", H4_front = "BenchYou", H2_broom = "CurbYou", H5_names = "BenchYou", H5_counter = "CounterYou" })[beat]
			if stand and os.clock() - since > 8 and flag(beat == "H4_stool" and "capOnHook" or "shutter") then go(stand) end
			for k, v in map() and map():GetAttributes() or {} do
				local id = string.match(k, "^F_on_(.+)$")
				if id and v == true and id ~= "drawer" and id ~= "slat" and (not want or id < want) then want = id end
			end
			if beat == "after" then
				if not want then out("AFTER done") break end
			end
			if want and want ~= "turn" then
				if KIND == "wrong" then meddle(beat, want) end
				if flag("on_" .. want) then
					since = os.clock()
					if not press(want) then nap(1) end
					if shared.Held.up() then down() end
					nap(0.3)
				end
			elseif want == "turn" then down() end
		end
	end
	out("DONE")
end)
