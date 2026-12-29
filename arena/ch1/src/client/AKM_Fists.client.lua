--!optimize 2
-- THE HIT: my bare hands (StarterPlayerScripts). The guard one always sees, and in a fight: jab, cross, hook, body blow, heavy, shove, guard, parry, slip, no breath left, down and up again.
-- The keys are in FistKeys, the numbers in FightRules, who hits whom is decided in Duel. Drawn with the one pair of arms (Arms).
-- Buttons: HIT = FireDown / FireUp of the HUD, left mouse, R2 (held = heavy) · BLOCK = SecondDown / SecondUp, right mouse, L2 (tapped in time = parry, with the stick sideways = slip) · SHOVE = ShovePressed, F, R1
-- Player attributes written here (client only): MainWord = "HIT" while somebody can be hit with bare hands · FistFight = true while BLOCK and SHOVE do something · BlockNow = true while a blow is on its way
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local Motion = require(RS:WaitForChild("GunMotion"))
local Control = require(RS:WaitForChild("Control"))
local Arms = require(RS:WaitForChild("Arms")) -- Arms.rest: where my hands are, every other move starts and ends exactly there
local Rules = require(RS:WaitForChild("FightRules"))
local Keys = require(RS:WaitForChild("FistKeys"))
local Duel = require(RS:WaitForChild("Duel"))
local Disarm = require(RS:WaitForChild("Disarm"))

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local V3, ZERO, FLAT = Vector3.new, Vector3.zero, Vector3.new(1, 0, 1)
local at, smooth = Motion.at, Motion.smooth
local sin, cos, exp, abs, min, max, clamp, rad = math.sin, math.cos, math.exp, math.abs, math.min, math.max, math.clamp, math.rad
local HALF, REACH = Arms.SIZE.Y / 2, Arms.SIZE.Y / 2 * 2.4 -- half an arm, from the fist to the elbow it turns around
local PUNCH, HOLD = Keys.PUNCH, Keys.HOLD
local me = Duel.me

-- ===== the guard everybody knows: each hand its own rest, breath and timing, never two twins =====
local function hand(name, x, seed, first)
	local g = Keys.GUARD[name]
	return {
		name = name, x = x, p = g.p, d = g.d.Unit, r = g.r, first = first, lastP = g.p, lastD = g.d.Unit, lastR = g.r,
		life = Motion.life({ seed = seed, breathY = 0.011, breathRot = ZERO, driftRot = ZERO, drift = V3(0.006, 0.006, 0.006), lag = 0.13, lagMax = 0.05, lagPos = 0.9, strafeRoll = 0, carryRot = ZERO }),
		draw = Motion.draw(V3(x * 0.05, -1.05, 0.16), ZERO, { y = { 0, 2.0, 0.68 }, x = { 0.03, 1.8, 0.8 }, z = { 0.05, 1.7, 0.66 } }),
	}
end
local R, L = hand("R", 1, 11, 0), hand("L", -1, 23, 0.045)
R.lift, L.lift = V3(0.06, 0.12, -0.14), V3(-0.04, 0.14, -0.16) -- somebody can be grabbed: the hands come up a little, without a word
local HANDS = { R, L }
local LOWER_T, LAG = 0.19, 0.035

local S = { away = 1, calm = 1, bob = 0, bobA = 0, crouch = 0, hideAt = nil, shown = false, ready = Motion.num(), near = 1, wall = 1, block = 0, low = 0, gassed = 0, clock = 0, chain = 0, breath = -9, presses = {}, knocks = {}, shakes = {}, quiet = 0, dark = 0 }
local function raise(t)
	S.hideAt = nil
	if not S.shown then -- they are out of the picture: a fresh start from below, whatever the clock did in between
		R.draw:hide()
		L.draw:hide()
	end
	R.draw:up(t + R.first)
	L.draw:up(t + L.first)
end
local function lower(t)
	if not S.shown then -- out of the picture already: nothing to put down
		S.hideAt = t - 1
		return
	end
	S.hideAt = t
	R.draw:down(t, LOWER_T)
	L.draw:down(t + LAG, LOWER_T)
end
raise(os.clock())
local function rest() -- nothing is going on any more
	S.punch, S.want, S.pressed, S.load, S.chain, S.parry = nil, nil, false, nil, 0, nil
	Duel.guard(false)
	S.blockHeld = false
end
player.CharacterAdded:Connect(function()
	rest()
	R.draw:hide()
	L.draw:hide()
	if player:GetAttribute("Holding") then
		S.hideAt = os.clock() - 1
	else
		raise(os.clock())
	end
end)
player:GetAttributeChangedSignal("Holding"):Connect(function()
	if player:GetAttribute("Holding") then
		rest()
		lower(os.clock())
	elseif Control.free("arms") then
		raise(os.clock())
	end
end)
Control.onChange(function(thing, who)
	if thing == "act" and who ~= "play" then -- somebody else has the buttons: fists and guard are let go
		rest()
	elseif thing == "arms" and who == "play" and S.hideAt then -- a takedown is over. With bare hands they are simply there again, a gun that was put away comes back first
		task.delay(0.12, function()
			if Control.free("arms") and not player:GetAttribute("Holding") then
				raise(os.clock())
			end
		end)
	end
end)
local function bare() -- my hands are free and mine
	return S.hideAt == nil and not player:GetAttribute("Holding") and Control.free("arms") and Control.free("act") and not player:GetAttribute("Down")
end

-- ===== which blow is it =====
local function stick() -- where he pushes the stick, seen from his eyes: right +, ahead +
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if not h then
		return 0, 0
	end
	local look, m = camera.CFrame.LookVector * FLAT, h.MoveDirection
	look = look.Magnitude > 0.01 and look.Unit or V3(0, 0, -1)
	return m.X * -look.Z + m.Z * look.X, m:Dot(look)
end
local CHAIN = { "jab", "cross", "hookL" }
local function pick()
	local now = S.clock
	local F = Duel.target()
	local x, z = stick()
	if now - S.lastEnd > Rules.CHAIN.reset or S.chain >= 3 then
		S.chain = 0
	end
	S.chain += 1
	if F and F.body.mode == "fight" then
		local t = F.body.w.torso.Position
		local eye = camera.CFrame
		local far = max(1, ((t - eye.Position) * FLAT).Magnitude)
		if eye.Position.Y + eye.LookVector.Y / max(0.2, (eye.LookVector * FLAT).Magnitude) * far < t.Y - 0.3 then -- he looks at his belly
			return S.chain % 2 == 1 and "bodyL" or "bodyR"
		end
	end
	local slipped = Duel.now() - me.slipAt
	if slipped < 0.8 and me.side ~= 0 and S.slipUsed ~= me.slipAt then
		S.slipUsed = me.slipAt
		return me.side > 0 and "hookR" or "hookL"
	elseif abs(x) > Rules.AIM.side and S.chain ~= 2 then
		return x > 0 and "hookR" or "hookL"
	elseif z < -Rules.AIM.back then
		return "jab"
	end
	return CHAIN[S.chain]
end
S.lastEnd = -9
local function take(h, T) -- the hand gets a new job: from where it is
	h.offP, h.offD, h.offR, h.offT, h.offL = h.lastP, h.lastD, h.lastR, 0, T or 0.09
end
local function start(name)
	local K = PUNCH[name]
	local F, gap = Duel.target()
	local P = Rules.PUNCH[name]
	local slow = Duel.start(name, S.chain)
	S.punch = { name = name, K = K, t = 0, slow = slow, side = K.side, step = 0, wait = name ~= "shove" and name ~= "heavy", F = F }
	if F and gap < P.reach + P.step + 1.2 and (name == "shove" or abs(gap) > 0) then -- I walk into it
		S.punch.step = clamp(gap - P.best, 0, P.step)
	end
	take(R) -- both start from where they are: the other one may still be on its way back
	take(L)
	Duel.sound("fight_swing", nil, name == "heavy" and 1 or 0.8, name == "heavy" and 0.85 or nil)
end
local function ready() -- may the next one start?
	local p = S.punch
	if not Duel.may() or S.clock < S.breath then
		return false
	end
	return p == nil or p.t >= p.K.next
end
local function down()
	if Disarm.press() or not bare() then -- four hands on his pistol: the button is for that
		return
	end
	local t = S.clock
	if t - (S.downAt or -9) >= 0.35 then
		me.sloppy = false
	end
	S.pressed, S.downAt = true, t
	table.insert(S.presses, t)
	while S.presses[1] and t - S.presses[1] > Rules.CHAIN.mashTime do
		table.remove(S.presses, 1)
	end
	if #S.presses >= Rules.CHAIN.mash then -- wild hammering: weaker, dearer, and it does not land where it should
		me.sloppy = true
	end
	S.want = t
end
local function up()
	S.pressed = false
end
local function shove()
	if Disarm.press() then
		return
	elseif bare() and ready() and not S.load then
		S.want = nil
		S.chain = 0
		start("shove")
	end
end
local function block(on)
	S.blockHeld = on
	if on then
		if Disarm.press() or not bare() then
			S.blockHeld = false
			return
		end
		local x = stick()
		if Duel.busy() and abs(x) > 0.6 then
			Duel.slip(x > 0 and 1 or -1)
		end
	end
end

-- ===== buttons =====
UIS.InputBegan:Connect(function(i, typed)
	if typed then
		return
	end
	local t, k = i.UserInputType, i.KeyCode
	if t == Enum.UserInputType.MouseButton1 or k == Enum.KeyCode.ButtonR2 then
		down()
	elseif t == Enum.UserInputType.MouseButton2 or k == Enum.KeyCode.ButtonL2 then
		block(true)
	elseif (k == Enum.KeyCode.F or k == Enum.KeyCode.ButtonR1) and Duel.busy() then
		shove()
	end
end)
UIS.InputEnded:Connect(function(i)
	local t, k = i.UserInputType, i.KeyCode
	if t == Enum.UserInputType.MouseButton1 or k == Enum.KeyCode.ButtonR2 then
		up()
	elseif t == Enum.UserInputType.MouseButton2 or k == Enum.KeyCode.ButtonL2 then
		block(false)
	end
end)
task.spawn(function() -- the HUD may come later, and its new buttons later still
	local hud = player:WaitForChild("PlayerGui"):WaitForChild("HitHUD", 1e6)
	local WORD = { FireDown = down, FireUp = up, SecondDown = function() block(true) end, SecondUp = function() block(false) end, ShovePressed = shove }
	local function hook(e)
		if e:IsA("BindableEvent") and WORD[e.Name] then
			e.Event:Connect(WORD[e.Name])
		end
	end
	hud.ChildAdded:Connect(hook)
	for _, e in ipairs(hud:GetChildren()) do
		hook(e)
	end
end)

-- ===== what a blow does to my head and hands =====
local function kick(t, fast, slow)
	if t <= 0 then
		return 0
	end
	local top = math.log(slow / fast) * fast * slow / (slow - fast)
	return (exp(-t / slow) - exp(-t / fast)) / (exp(-top / slow) - exp(-top / fast))
end
local function knock(v, back, hands, x) -- view in degrees, head and hands in studs, x = the side the hands fly to
	table.insert(S.knocks, { t = 0, view = v, back = back, hands = hands, x = x or 0 })
	if #S.knocks > 5 then
		table.remove(S.knocks, 1)
	end
end
local hurt -- the red arc: HurtFlash draws it
local function arc(F, strength)
	if not hurt then
		hurt = RS:FindFirstChild("HurtHere")
		if not hurt then
			hurt = Instance.new("BindableEvent")
			hurt.Name, hurt.Parent = "HurtHere", RS
		end
	end
	if F then
		hurt:Fire(F.body.w.head.Position, strength)
	end
end
local mix
local function deaf(seconds)
	mix = mix == nil and (RS:FindFirstChild("Mix") and require(RS.Mix) or false) or mix
	if mix and seconds > 0 then
		mix.deaf(seconds, 10)
	end
end
local STRONG = { straight = 0.35, wide = 0.6, big = 1, body = 0.45, shove = 0.3, wall = 0.6 }
Duel.on(function(name, model, a, b)
	local F = model and Duel.of(model)
	if name == "hit" and b == "clean" or name == "slam" then
		local k = Rules.KNOCK[name == "slam" and "slam" or a]
		table.insert(S.shakes, { t = 0, v = V3(k[1], k[2], k[3]) * (b == "clean" and 1.6 or 1) })
	elseif name == "hitYou" then
		local side = me.left and -1 or 1
		if b == "guard" then
			local h = Rules.HURT.guard
			local big = a == "big" and 1.8 or a == "wide" and 1.3 or 1
			knock(V3(h.view[1], h.view[2] * side, h.view[3] * side) * big, h.head * big, h.hands * big, 0)
		else
			local h = Rules.HURT[a] or Rules.HURT.shove
			knock(V3(h.view[1], h.view[2] * side, h.view[3] * side), h.head, h.hands, side)
			arc(F, STRONG[a] or 0.4)
			deaf(h.deaf)
			S.load, S.want = nil, nil
			if S.punch then -- the running blow is lost
				take(R, 0.14)
				take(L, 0.14)
				S.punch = nil
			end
			if b == "floor" then
				S.fall()
			end
		end
	elseif name == "parry" then
		S.parry = { t = 0, left = b } -- his left comes from my right
		take(b and R or L, 0.03)
		table.insert(S.shakes, { t = 0, v = V3(0.2, b and 0.5 or -0.5, 0.2) })
	elseif name == "gassed" then
		Duel.sound("breath", nil, 0.6)
	end
end)

-- ===== one line of help, once in his life, never two at the same time and never in the middle of a blow =====
local HINT = {
	slip = { "HOLD BLOCK AND STEP ASIDE", "HOLD RIGHT MOUSE AND STEP ASIDE", "HOLD L2 AND STEP ASIDE" },
	heavy = { "HOLD HIT", "HOLD LEFT MOUSE", "HOLD R2" },
	shove = { "SHOVE HIM", "PRESS F TO SHOVE HIM", "PRESS R1 TO SHOVE HIM" },
	calm = { "BLOCK FIRST, THEN HIT", "BLOCK FIRST, THEN HIT", "BLOCK FIRST, THEN HIT" },
}
local settings, text
local function book()
	settings = settings == nil and (RS:FindFirstChild("Settings") and require(RS.Settings) or false) or settings
	return settings and settings.seen and settings or nil
end
local function hint(id, learned) -- learned = he can do it now: never again
	local b = book()
	local seen = b and b.seen("fist_" .. id) or S["seen_" .. id]
	if seen or not learned and S.clock - (S.hintAt or -9) < 6 then
		return
	end
	if not learned then
		S.hintAt = S.clock
		text = text == nil and (RS:FindFirstChild("HudText") and require(RS.HudText) or false) or text
		if text and text.toast then
			local last = UIS:GetLastInputType()
			text.toast(HINT[id][last == Enum.UserInputType.Touch and 1 or last == Enum.UserInputType.Gamepad1 and 3 or 2])
		end
	end
	if learned or id ~= "slip" then
		S["seen_" .. id] = true
		if b and b.see then
			b.see("fist_" .. id)
		end
	end
end
Duel.on(function(name, _, a)
	if name == "start" then
		local b = book()
		if b and b.seen("fist_slip") then
			Duel.bigs = Rules.FIRST.times
		end
	elseif name == "hint" then
		hint(a)
	elseif name == "slip" then
		hint("slip", true)
	elseif name == "stagger" then
		hint("heavy")
	elseif name == "wall" then
		hint("shove")
	elseif name == "hitYou" and me.sloppy then
		S.wild = (S.wild or 0) + 1
		if S.wild >= 3 then
			hint("calm")
		end
	end
end)

-- ===== down, and up again: once in a fight =====
function S.fall()
	local side = me.left and 1 or -1
	local from, t = camera.CFrame, 0
	local look = from.LookVector * FLAT
	look = look.Magnitude > 0.01 and look.Unit or V3(0, 0, -1)
	local token
	local DROP = { { 0, 0 }, { 0.12, -0.35 }, { 0.34, -2.75, "hit" }, { 0.44, -2.6 }, { 0.56, -2.72, "rest" }, { 1.55, -2.66 }, { 1.85, -2.45 }, { 2.2, -1.2 }, { 2.6, 0, "rest" } }
	local ROLL = { { 0, 0 }, { 0.1, 7 }, { 0.34, 27, "hit" }, { 0.5, 22, "rest" }, { 1.5, 19 }, { 1.95, 9 }, { 2.35, -3 }, { 2.6, 0, "rest" } }
	local PITCH = { { 0, 0 }, { 0.1, 9 }, { 0.34, 6, "hit" }, { 0.55, -8 }, { 1.0, 7, "rest" }, { 1.5, 8 }, { 1.95, -9 }, { 2.6, 0, "rest" } }
	local BACK = { { 0, 0 }, { 0.34, 1.0, "hit" }, { 1.6, 0.95 }, { 2.6, 0, "rest" } }
	local grounded = false
	token = Control.take("takedown", { "camera", "look", "move", "act", "arms", "hud" }, { tag = "floor", longest = 4, cam = function(dt)
		t += dt
		if t >= 0.33 and not grounded then
			grounded = true
			Duel.sound("fight_fall", nil, 1)
			knock(V3(-2, 0, 3 * side), 0, 0, 0)
		end
		local F = Duel.men()[1]
		local eye = Control.eye(look)
		if F then -- he keeps him in sight
			local to = (F.body.w.head.Position - eye.Position) * FLAT
			look = look:Lerp(to.Magnitude > 0.5 and to.Unit or look, 1 - exp(-3 * dt)).Unit
			eye = Control.eye(look)
		end
		local cf = eye * CFrame.new(0.5 * side * smooth(t / 0.34) * (1 - smooth((t - 1.6) / 0.9)), at(DROP, t), at(BACK, t)) * CFrame.Angles(rad(at(PITCH, t)), 0, rad(at(ROLL, t) * -side))
		local sway = 0.5 * sin(t * 1.9) * (1 - smooth((t - 1.6) / 0.8)) * smooth((t - 0.5) / 0.4)
		cf *= CFrame.Angles(rad(sway), 0, rad(sway * 0.8))
		-- one hand on the ground beside me, the other one in front of my face
		local on = smooth((t - 0.10) / 0.20) * (1 - smooth((t - 2.05) / 0.4))
		local ground = eye.Position.Y - 4.45
		local spot = V3(eye.Position.X, ground, eye.Position.Z) + eye.RightVector * (1.35 * side) + look * 1.55
		local a = Arms.block(cf:PointToObjectSpace(spot), cf:PointToObjectSpace(spot + V3(0, 1.3, 0) - look * 1.9 + eye.RightVector * (0.25 * side)), 1, 0)
		local g, o = side > 0 and R or L, side > 0 and L or R
		local gone = Arms.block(g.p + V3(0, -1.6 * (1 - on), 0.2), g.p + V3(0, -1.6 * (1 - on), 0.2) + g.d * 2, 1, g.r)
		local other = o.p + V3(0.1 * side, 0.18 * on, 0.05)
		local first, second = cf * (on > 0.02 and gone:Lerp(a, on) or gone), cf * Arms.block(other, other + o.d * 2, 1, o.r)
		Arms.pose("takedown", side > 0 and first or second, side > 0 and second or first)
		if t >= 2.6 and token then
			token:free({ look = look, blend = 0 })
		end
		return cf
	end })
end

-- ===== out of breath: the edges get dark (phones are muted) =====
local shade
local function dark(k)
	if k < 0.01 and not shade then
		return
	elseif not shade then
		shade = Instance.new("ScreenGui")
		shade.Name, shade.IgnoreGuiInset, shade.ResetOnSpawn, shade.DisplayOrder, shade.Parent = "FistBreath", true, false, 2, player:WaitForChild("PlayerGui")
		for _, e in ipairs({ { 1, 0.42, 0, 0, 90 }, { 1, 0.42, 0, 0.58, -90 }, { 0.34, 1, 0, 0, 0 }, { 0.34, 1, 0.66, 0, 180 } }) do
			local f, g = Instance.new("Frame"), Instance.new("UIGradient")
			f.BorderSizePixel, f.BackgroundColor3, f.Size, f.Position = 0, Color3.new(0, 0, 0), UDim2.fromScale(e[1], e[2]), UDim2.fromScale(e[3], e[4])
			g.Rotation, g.Transparency = e[5], NumberSequence.new(0, 1)
			g.Parent, f.Parent = f, shade
		end
	end
	if abs(k - (S.darkShown or -1)) > 0.004 then
		S.darkShown = k
		shade.Enabled = k > 0.01
		for _, f in ipairs(shade:GetChildren()) do
			f.BackgroundTransparency = 1 - k
		end
	end
end

-- ===== every frame =====
local function bobAmp(v)
	if v <= 12 then
		return v / 12
	end
	return max(0.7, 1 - (v - 12) / 8 * 0.3)
end
local function stepRate(v)
	local st = v <= 6 and 1.4 * v / 6 or (v <= 12 and 1.4 + (v - 6) / 12 or 1.9 + (v - 12) * 0.1)
	return st * math.pi
end
local solid = RaycastParams.new()
solid.FilterType, solid.IgnoreWater, solid.RespectCanCollide = Enum.RaycastFilterType.Exclude, true, true
local cp, cr = ZERO, ZERO
local SLIP = Rules.DEFENCE.slip
local out = { scale = { R = 1, L = 1 } }
local function hold(h, name, w) -- mixes a held pose in
	if w > 0.001 then
		local q = HOLD[name][h.name]
		h.np = h.np:Lerp(q.p, w)
		h.nd = h.nd:Lerp(q.d, w).Unit
	end
end
local function steps(dt, real, cam) -- the clocks of my blow, and what follows when it arrives
	local p = S.punch
	S.clock += dt
	-- a press that waits
	if S.want and S.clock - S.want > Rules.CHAIN.buffer and not S.pressed then
		S.want = nil
	end
	local still = S.pressed and S.clock - S.downAt or 0
	if S.want and not S.load and ready() and bare() then
		local age = S.want
		S.want = nil
		S.chain = S.clock - S.lastEnd > Rules.CHAIN.reset and 0 or S.chain
		start(pick())
		p = S.punch
		S.downAt = max(S.downAt or 0, age)
	end
	if p and p.wait then -- the finger is still down: the fist stays drawn back, and after a moment the right one loads up
		if not S.pressed then
			p.wait = false
		elseif still >= Rules.CHAIN.load then
			take(R)
			take(L)
			me.stamina += Rules.PUNCH[p.name].cost -- that one does not fly
			S.punch, p, S.load = nil, nil, 0
			S.chain = 0
			Duel.start(nil)
		end
	end
	if S.load then
		if not bare() or S.clock < me.hurt then
			S.load = nil
			take(R)
			take(L)
		else
			S.load += dt
			if S.load >= Keys.LOAD.finish and (not S.pressed or still > Rules.CHAIN.loadMax + Rules.CHAIN.load) then
				S.load = nil
				S.pressed = false
				start("heavy")
				p = S.punch
			elseif not S.pressed and S.load < Rules.CHAIN.hold - Rules.CHAIN.load then -- let go too early: an ordinary one
				S.load = nil
				start("cross")
				p = S.punch
				p.wait, p.t = false, 0.06
			end
		end
	end
	if not p then
		return
	end
	local K = p.K
	local stop = 0.07 -- so far he draws it back while the finger is down
	local before = p.t
	local t = before + dt / p.slow
	if p.wait and t > stop then
		t = stop
	end
	local c = K.contact
	if p.step > 0 and before < c then -- I walk into it, evenly
		local F = p.F
		local a, b = clamp((before - 0.03) / (c - 0.03), 0, 1), clamp((t - 0.03) / (c - 0.03), 0, 1)
		if F and b > a then
			local d = (F.body.pos - cam.Position) * FLAT
			Duel.shift((d.Magnitude > 0.1 and d.Unit or cam.LookVector * FLAT) * (p.step * (b - a)))
		end
	end
	if before < c and t >= c then -- the picture of the contact is exactly the contact
		p.hits = true
		t = c
	end
	p.t = t
	if t >= K.finish then
		S.lastEnd = S.clock
		take(R, 0.05)
		take(L, 0.05)
		S.punch = nil
	elseif t >= K.next and not p.counted then
		p.counted = true
		S.lastEnd = S.clock
		if S.chain >= 3 then -- three, then he needs a breath
			S.breath = S.clock + Rules.CHAIN.breath
		end
	end
end
local function push(p, cam, base) -- how much bigger and farther away the hand is shown: on the screen nothing changes, in the world the fist lies on his skin
	local K = p.K
	local t, c = p.t, K.contact
	local w = t < c and smooth((t - 0.40 * c) / (0.60 * c)) or smooth(1 - (t - c - 0.03) / (K.finish - c - 0.15))
	local key = at(K.p, c)
	local goal = p.point
	if t <= c + 1e-4 then
		goal = Duel.spot(p.name, cam, p.F and Duel.of(p.F.model) or nil)
		local _, gap = Duel.target()
		if goal and gap and gap > Rules.PUNCH[p.name].reach + 0.35 then
			goal = nil
		end
		if not goal then -- nobody there: is it a wall?
			solid.FilterDescendantsInstances = { player.Character, camera, workspace:FindFirstChild("Enemies") or camera }
			local hit = workspace:Raycast(cam.Position, cam.LookVector * 3, solid)
			goal = hit and hit.Position
		end
		p.point = goal
	end
	if not goal then
		return 1, ZERO, 0
	end
	local q = base:PointToObjectSpace(goal)
	local far = max(0.6, -q.Z)
	local k = clamp(far / abs(key.Z), 0.45, 2.4)
	local A = Rules.AIM
	local miss = q / k - key
	local shift = V3(clamp(miss.X, -A.x, A.x), clamp(miss.Y, -A.down, A.up), 0)
	if me.sloppy then
		shift += V3(0.09 * sin(S.clock * 31), 0.08 * cos(S.clock * 23), 0)
	end
	return 1 + (k - 1) * w, shift * w, w
end

RunService:BindToRenderStep("AKM_Fists", Enum.RenderPriority.Camera.Value + 3, function(dt)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local now = os.clock()
	if not (hum and root and hum.Health > 0) then
		S.shown = false
		dark(0)
		return
	end
	local mine = Control.free("arms")
	-- the head goes first: his blows are aimed at where my eyes really are
	local slipping = Duel.now() - me.slipAt
	local sl = slipping < SLIP.out + SLIP.hold + SLIP.back and smooth(slipping / SLIP.out) * (1 - smooth((slipping - SLIP.out - SLIP.hold) / SLIP.back)) or 0
	if Control.free("camera") and (sl > 0.001 or cp.Magnitude > 0.0005) then
		camera.CFrame *= CFrame.new(cp * Rules.SWITCH.CAM_MOVE + V3(SLIP.view * sl * me.side, -SLIP.down * sl, 0))
	end
	local cam = camera.CFrame
	if slipping > 0.03 and slipping < 0.30 and me.side ~= 0 then -- the feet go along
		local r = cam.RightVector * FLAT
		Duel.shift(r.Unit * (me.side * SLIP.step * dt / 0.27))
	end
	local busy = Duel.busy()
	Duel.guard(S.blockHeld and mine and bare() and not S.load and (S.punch == nil or S.punch.t < S.punch.K.contact * 0.45 or S.punch.t > S.punch.K.contact + 0.06) and slipping > 0.42)
	if me.guard and S.punch and S.punch.t < S.punch.K.contact * 0.45 then -- guard instead of the blow
		take(R)
		take(L)
		S.punch = nil
	end
	local x = busy and S.blockHeld and stick() or 0
	if abs(x) > 0.6 and not S.sideways and S.blockHeld and bare() then
		Duel.slip(x > 0 and 1 or -1)
	end
	S.sideways = abs(x) > 0.6
	local game_ = Duel.step(dt, cam)
	steps(game_, dt, cam)
	local p = S.punch

	-- walking in a fight is slower, running away is always possible
	if busy and bare() then
		local _, z = stick()
		local V = Rules.SPEED
		local v = z > 0.4 and V.walk or z < -0.4 and V.back or V.side
		v *= me.guard and V.blocking or S.load and V.loading or p and V.punching or 1
		v *= Duel.now() < me.rocked and V.rocked or 1
		Control.pace = not player:GetAttribute("Sprint") and v or nil
		S.paced = true
	elseif S.paced then
		S.paced, Control.pace = false, nil
	end
	-- the red button says HIT, BLOCK and SHOVE are there
	S.quiet -= dt
	if S.quiet <= 0 then
		S.quiet = 0.12
		local free = bare()
		local word = Disarm.word() or free and (busy or Arms.ready == 0 and Duel.near(cam) ~= nil) and "HIT" or nil
		if word ~= S.word then
			local was = player:GetAttribute("MainWord")
			if word or was == S.word then -- (somebody else may have written his own word meanwhile)
				player:SetAttribute("MainWord", word)
			end
			S.word = word
		end
		player:SetAttribute("FistFight", free and busy or nil)
	end
	-- the view follows him softly, so that thumbs can fight: only sideways, up and down stays mine
	local LOCK = Rules.LOCK
	if busy and Rules.SWITCH.LOCK and Control.free("look") and Control.free("camera") then
		local F, gap = Duel.target()
		local look = cam.LookVector
		local moved = S.look and math.deg(math.acos(clamp(S.look:Dot(look), -1, 1))) or 0
		S.idle = moved - (S.turned or 0) > 0.3 and 0 or (S.idle or 0) + dt
		S.look, S.turned = look, 0
		if F and gap < LOCK.gap and S.idle > LOCK.quiet then
			local to = (F.body.w.head.Position:Lerp(F.body.w.torso.Position, 0.4) - cam.Position) * FLAT
			local a = math.deg(math.atan2(look.X * to.Z - look.Z * to.X, look.X * to.X + look.Z * to.Z)) -- + = he is on my right
			if abs(a) < LOCK.angle then
				local last = UIS:GetLastInputType()
				local mouse = last == Enum.UserInputType.MouseMovement or last == Enum.UserInputType.MouseButton1 or last == Enum.UserInputType.Keyboard
				local rate = mouse and LOCK.mouse or last == Enum.UserInputType.Touch and LOCK.touch or LOCK.pad
				local turn = a * (1 - exp(-rate * (p and LOCK.inPunch or 1) * dt))
				local most = (mouse and LOCK.mostMouse or LOCK.most) * dt
				turn = clamp(turn, -most, most)
				Control.turn(-turn, 0)
				S.turned = abs(turn)
			end
		end
	else
		S.look = nil
	end

	if S.hideAt and now - S.hideAt > LOWER_T + LAG or not mine then
		S.shown = false
		cp, cr = ZERO, ZERO
		Control.lean("Fists", nil)
		dark(0)
		if mine then
			return
		end
	else
		S.shown = true
	end

	-- ===== the body around the hands: breath, steps, crouch =====
	local near = mine and Arms.near or 1
	S.near = min(near, S.near + (near - S.near) * (1 - exp(-dt * 16))) -- right behind his back: smaller and nearer, on the screen it is the same. Nearer at once, back slowly
	local lift = Motion.spring(S.ready, mine and Arms.ready or 0, 2.4, 0.8, dt)
	local vel = root.AssemblyLinearVelocity
	local planar = V3(vel.X, 0, vel.Z).Magnitude
	local moving = hum.FloorMaterial ~= Enum.Material.Air and planar > 1
	S.bobA += ((moving and bobAmp(planar) or 0) - S.bobA) * (1 - exp(-dt * 8))
	S.bob += dt * stepRate(planar)
	S.crouch += ((player:GetAttribute("Crouch") and 1 or 0) - S.crouch) * (1 - exp(-dt * 8))
	local up_ = me.guard and Duel.now() >= me.guardOff
	S.block += ((up_ and 1 or 0) - S.block) * (1 - exp(-(up_ and 28 or 14) * dt))
	local F = Duel.target()
	local coming = F and F.blow and not F.blow.landed and Rules.ATTACK[F.blow.name].hits[1][3] == "body"
	S.low += ((up_ and coming and 1 or 0) - S.low) * (1 - exp(-28 * dt))
	local out_ = Duel.now() < me.gassed
	S.gassed += ((out_ and 1 or 0) - S.gassed) * (1 - exp(-6 * dt))
	if out_ and now > (S.pant or 0) then
		S.pant = now + 0.62
		Duel.sound("breath", nil, 0.6)
	end
	S.dark += ((out_ and 0.25 or 0) - S.dark) * (1 - exp(-(out_ and 6 or 5) * dt))
	dark(S.dark)
	if player:GetAttribute("BlockNow") ~= (F ~= nil and F.blow ~= nil and not F.blow.landed or nil) then
		player:SetAttribute("BlockNow", F ~= nil and F.blow ~= nil and not F.blow.landed or nil)
	end

	-- ===== knocks =====
	local view, back, throw, side = ZERO, 0, 0, 0
	for i = #S.knocks, 1, -1 do
		local k = S.knocks[i]
		k.t += dt
		local a, b = kick(k.t, 0.012, 0.13), kick(k.t, 0.02, 0.24)
		view += k.view * a
		back += k.back * b
		throw += k.hands * b
		side += k.x * k.hands * b
		if k.t > 1.4 then
			table.remove(S.knocks, i)
		end
	end
	for i = #S.shakes, 1, -1 do
		local k = S.shakes[i]
		k.t += dt
		view += k.v * (exp(-8 * k.t) * cos(30 * k.t))
		if k.t > 0.6 then
			table.remove(S.shakes, i)
		end
	end
	if Duel.now() < me.rocked then -- after a big one the picture sways
		local q = 0.4 * smooth((me.rocked - Duel.now()) / 0.5)
		view += V3(q * sin(now * 6.9), q * 0.7 * cos(now * 5.3), q * sin(now * 6.1 + 1))
	end
	view += V3(-1.2 * sl, -2.0 * sl * me.side, -SLIP.roll * sl * me.side)

	-- ===== the two hands =====
	for _, h in ipairs(HANDS) do
		h.np, h.nd, h.nr = h.p, h.d, h.r
		hold(h, "gassed", S.gassed * (1 - S.block))
		hold(h, "slip", sl)
		hold(h, "block", S.block)
		hold(h, "blockLow", S.low)
	end
	-- the hands are only in the picture when there is something for them: a fight, a blow, somebody in reach. Else they hang below it (user, 2026-12-30: "i dont want it showing too much and always")
	if busy or p or S.load or S.blockHeld or S.parry or S.word or lift > 0.02 then
		S.needed = now
	end
	local need = now - (S.needed or -9) < 1.4
	S.away += ((need and 0 or 1) - S.away) * (1 - exp(-(need and (p or S.load or S.blockHeld) and 26 or need and 11 or 5) * dt))
	if S.away > 0.985 and not need then
		S.away = 1
	end
	S.calm += (((p or S.load or S.block > 0.3 or S.parry) and 0 or 1) - S.calm) * (1 - exp(-16 * dt)) -- between two blows they lie lower and farther away
	local under = V3(0, -0.13, -0.10) * S.calm + V3(0, -0.95, 0.20) * S.away
	local kR, kL = 1, 1
	local busyHand = 0
	local onHim, hitter = 0, nil -- how much the fist belongs to the place it hits, and which one
	local keys, t = nil, 0
	if p then
		keys, t = p.K, p.t
	elseif S.load then
		keys, t = Keys.LOAD, min(S.load, Keys.LOAD.finish)
	end
	cp = (keys and at(keys.cp, t) or ZERO) + V3(0, 0, back)
	cr = (keys and at(keys.cr, t) or ZERO) * Rules.SWITCH.CAM_TURN + view
	local lean = cr.Magnitude > 0.005 and cr or nil
	Control.lean("Fists", lean)
	local own = cr * (0.85 * Control.shake)
	local base = lean and cam * CFrame.Angles(rad(own.X), rad(own.Y), rad(own.Z)) or cam -- the hands go along with the view, nearly
	if keys then
		busyHand = 1
		local a, d, r = at(keys.p, t), at(keys.d, t).Unit, at(keys.r, t)
		local k, shift = 1, ZERO
		if p and t > 0 then
			k, shift, onHim = push(p, cam, base)
		elseif S.load then
			local shiver = 0.004 * smooth((S.load - 0.2) / 0.3)
			shift = V3(sin(now * 61), sin(now * 53 + 1), 0) * shiver
		end
		hitter = p and (keys.side == "B" and "B" or keys.side) or nil
		if shift ~= ZERO then -- only the fist goes where he is, the shoulder stays mine
			d = (d * REACH - shift * 0.75).Unit
		end
		if keys.side == "B" then
			R.np, R.nd, R.nr = a + shift, d, r
			L.np, L.nd, L.nr = V3(-a.X, a.Y + 0.03, a.Z) + shift, V3(-d.X, d.Y, d.Z), -r
			kR, kL = k, k
		else
			local h, o = keys.side == "R" and R or L, keys.side == "R" and L or R
			h.np, h.nd, h.nr = a + shift, d, r
			o.np += at(keys.op, t)
			if h == R then
				kR = k
			else
				kL = k
			end
		end
	end
	local y = S.parry
	if y then -- a short slap from outside, against his hand
		y.t += dt
		local K = Keys.PARRY
		local q = K.contact + y.t -- it began in the moment of the contact
		if q >= K.finish then
			take(y.left and R or L, 0.05)
			S.parry = nil
		else
			local h, m = y.left and R or L, y.left and -1 or 1
			local a, d = at(K.p, q), at(K.d, q).Unit
			h.np, h.nd, h.nr = V3(a.X * m, a.Y, a.Z), V3(d.X * m, d.Y, d.Z), at(K.r, q) * m
		end
	end
	-- a wall right in front of me: smaller and nearer, the picture is the same
	local room = 1
	if busy or p or S.near < 1 then
		solid.FilterDescendantsInstances = { c, camera, workspace:FindFirstChild("Enemies") or c }
		local hit = workspace:Raycast(cam.Position, cam.LookVector * 3, solid)
		room = hit and clamp((hit.Distance - 0.12) / 1.75, 0.35, 1) or 1
	end
	S.wall += (room - S.wall) * (1 - exp(-dt * (room < S.wall and 60 or 14)))
	-- his blow lands on my forearms: they lie where his fist is
	local guardK = 1
	if S.block > 0.5 and F and F.blow and F.body.act and not F.body.act.off then
		local act = F.body.act
		local q = act.t - act.T[act.i]
		guardK = 1 + (Rules.CONTACT.guard / 1.34 - 1) * (q < 0 and smooth((q + 0.10) / 0.10) or 1 - smooth(q / 0.16)) * S.block
	end
	local alive = 1 - 0.8 * busyHand
	local result = {}
	for i, h in ipairs(HANDS) do
		local ph = S.bob - (i - 1) * 0.35 -- the left hand follows the step a moment later
		local step = V3(sin(ph) * 0.0025, (cos(2 * ph) - 1) * 0.5 * 0.013, 0) * S.bobA
		local q = h.life:step(dt, cam, root, hum, 1) * alive
		local d = h.draw:step(now, dt)
		if h.offP then -- it comes from another job
			h.offT += dt
			local u = 1 - smooth(h.offT / h.offL)
			if u <= 0 then
				h.offP = nil
			else
				h.np = h.np:Lerp(h.offP, u)
				h.nd = h.nd:Lerp(h.offD, u).Unit
				h.nr += (h.offR - h.nr) * u
			end
		end
		h.lastP, h.lastD, h.lastR = h.np, h.nd, h.nr
		local hx = h.x
		local off = q + step * alive + d + V3(0, -0.06 * S.crouch, 0) + h.lift * lift + V3(hx * throw * 0.5 + side * -0.25, -throw * 0.55, throw * 0.5) + under
		if S.gassed > 0.01 then -- he pants: the shoulders go up and down
			off += V3(0, 0.05 * S.gassed * sin(now * 10.1 + i), 0)
		end
		if hitter == h.name or hitter == "B" then -- the fist that lands does not breathe: it lands
			off *= 1 - onHim
		end
		local fist = h.np + off
		local elbow = h.np + h.nd * REACH + V3(d.X, d.Y * 0.35, d.Z) + q * 0.3 + h.lift * (0.5 * lift)
		local dir = (elbow - fist).Unit
		local right = (Vector3.xAxis - dir * dir.X).Unit
		local k = (h == R and kR or kL) * guardK
		local n = (h == R and kR ~= 1 or h == L and kL ~= 1 or guardK > 1.02) and k or min(S.near, S.wall) * k
		local arm = CFrame.fromMatrix((fist + dir * HALF) * n, right, dir) * CFrame.Angles(0, rad(h.nr), 0)
		out.scale[h.name] = n
		result[i] = base * arm
		Arms.rest[h.name] = { fist, fist + dir * Arms.SIZE.Y, h.nr }
	end
	if mine and not (S.hideAt and now - S.hideAt > LOWER_T + LAG) and S.away < 1 then
		Arms.pose("play", result[1], result[2], out)
	end
	-- it lands: now, with everything where one sees it
	if p and p.hits then
		p.hits = nil
		p.landed = Duel.land(p.name, cam)
		if p.landed == "miss" then
			p.point = nil
		end
	end
end)
