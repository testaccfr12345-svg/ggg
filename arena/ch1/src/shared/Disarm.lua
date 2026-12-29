--!optimize 2
-- THE HIT: the struggle for the gun in his hand (ReplicatedStorage.Disarm, only on the client). An extra on top of the fist fight: where it can not run he is simply beaten with the fists and his gun falls beside him.
-- He breaks away, pulls it out of his belt and points it at me. GRAB: four hands on it. TAP many times: it is out of his hand and in mine, and he is kicked down. Not enough: he shoots, the first two miss, GRAB again.
-- R.getsUp (Nuevo): then he gets up and comes with his fists, and I have the pistol. The others end there.
-- One clock moves both bodies, the gun and my eyes. The way of everything is in FistKeys (DRAW, DISARM, DISARM_LIFE), the numbers in FightRules.PISTOL.
--	Disarm.begin(F, Duel) -> true		F = the man of Duel. From here on F.held(dt, eye) moves and draws him, F.quit() ends it at once
--	Disarm.press() -> true				the red button (also BLOCK, SHOVE, or a tap on the right half of the screen while we struggle). true = it was meant for this, nobody else may use it
--	Disarm.word() -> "GRAB" | "TAP" | nil		what stands on the red button now
--	Disarm.fell(F, Duel)				he is out by the fists: his gun falls beside him and can be taken
--	Disarm.GUNS							attribute Gun of the man -> his gun (nil = USP). VARGO: Gun = "DEAGLE_GOLD"
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Rules = require(RS:WaitForChild("FightRules"))
local Keys = require(RS:WaitForChild("FistKeys"))
local Motion = require(RS:WaitForChild("GunMotion"))
local Control = require(RS:WaitForChild("Control"))
local Arms = require(RS:WaitForChild("Arms"))
local Body = require(RS:WaitForChild("FightBody"))
local Config = require(RS:WaitForChild("GunConfig"))
local Fx = require(RS:WaitForChild("GunFx"))
local GunSounds = require(RS:WaitForChild("GunSounds"))

local V3, CF, ZERO, FLAT = Vector3.new, CFrame.new, Vector3.zero, Vector3.new(1, 0, 1)
local at, smooth = Motion.at, Motion.smooth
local min, max, rad, sin, exp, clamp, random = math.min, math.max, math.rad, math.sin, math.exp, math.clamp, math.random
local player = Players.LocalPlayer
local P = Rules.PISTOL
local LEN = Arms.SIZE.Y
local Disarm = {}

Disarm.GUNS = {
	USP = { tool = "USP Compact", model = "USP_Compact", config = "USP_Compact", fx = "USP", rounds = 12, metal = "usp_slide_back", grip = "usp_grip" },
	DEAGLE = { tool = "Desert Eagle", model = "DesertEagle357", config = "DesertEagle", fx = "DEAGLE", rounds = 7, metal = "de_slide", grip = "usp_grip" },
	DEAGLE_GOLD = { tool = "Gold Desert Eagle", model = "DesertEagle357_Gold", config = "DesertEagle", fx = "DEAGLE", rounds = 7, metal = "de_slide", grip = "usp_grip" },
}

local S -- the struggle that runs: only one at a time

-- ===== the gun: one model for his hand and for mine =====
local function guns(model)
	return Disarm.GUNS[model:GetAttribute("Gun") or ""] or Disarm.GUNS.USP
end
local function make(kind)
	local folder = RS:FindFirstChild("Guns")
	local src, G = folder and folder:FindFirstChild(kind.model), Config[kind.config]
	if not (src and G and G.View) then
		return nil
	end
	local m = src:Clone()
	if not m.PrimaryPart then
		m.WorldPivot = CFrame.identity -- see PistolClient
	end
	m:ScaleTo(G.View.Scale)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		end
	end
	local pivot = m:GetPivot() -- (middle of the grip: it stays there whatever is added)
	local tip = Instance.new("Part")
	tip.Name, tip.Size, tip.Transparency, tip.Anchored, tip.CanCollide, tip.CanQuery, tip.CanTouch, tip.CastShadow = "Tip", V3(0.05, 0.05, 0.05), 1, true, false, false, false, false
	tip.CFrame = pivot * CF(G.View.Muzzle * G.View.Scale)
	tip.Parent = m
	if not m.PrimaryPart then
		m.WorldPivot = pivot
	end
	local muzzle = Instance.new("Attachment")
	muzzle.Parent = tip
	local ok, fx = pcall(Fx.other, Fx.GUNS and Fx.GUNS[kind.fx] and kind.fx or "USP", muzzle)
	return { model = m, tip = tip, fx = ok and fx or nil, kind = kind, cf = pivot, muzzle = G.View.Muzzle * G.View.Scale }
end
local function place(gun, cf, shown)
	gun.cf = cf
	gun.model:PivotTo(cf)
	local home = shown and workspace.CurrentCamera or nil
	if gun.model.Parent ~= home then
		gun.model.Parent = home
	end
end
local function away(gun)
	if gun then
		if gun.fx then
			gun.fx:gone()
		end
		gun.model:Destroy()
	end
end
local IN_HAND = CF(0, -1.04, -0.10) * CFrame.Angles(-math.pi / 2, 0, 0) -- at the end of his arm, barrel the way the arm points
local function bang(gun, loud)
	if gun.fx then
		gun.fx.port = gun.cf
		gun.fx:shot()
	end
	if gun.kind.fx == "USP" then
		GunSounds.at(gun.tip, "usp_shot", loud, 14, 400)
	else
		GunSounds.at(gun.tip, "de_out_1", loud, 14, 400)
	end
end
local function metal(name, loud)
	GunSounds.at(S.gun.tip, name, loud, 6, 40)
end

-- ===== where everybody stands =====
local function unit(v, other)
	return v.Magnitude > 1e-3 and v.Unit or other
end
local function myRoot()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end
local function turn(v)
	return CFrame.fromOrientation(rad(v.X), rad(v.Y), rad(v.Z))
end
local function numbers(n, hip, tor, head) -- into the 29 numbers of FightClip
	n[1], n[2], n[3], n[4], n[5], n[6], n[7], n[8], n[9] = hip.X, hip.Y, hip.Z, rad(tor.X), rad(tor.Y), rad(tor.Z), rad(head.X), rad(head.Y), rad(head.Z)
end
local function hand(n, i, p)
	n[i], n[i + 1], n[i + 2] = p.X, p.Y, p.Z
end

-- ===== how far it is: a thin line that fills with every tap =====
local bar
local function meter(u) -- 0..1, nil = gone
	if u == nil then
		if bar then
			bar.top.Visible = false
		end
		return
	end
	if not bar then
		local Ui = require(RS:WaitForChild("Ui"))
		local canvas = Ui.canvas(Ui.gui("HitGrab", 6), "middle")
		local word = Ui.text(canvas, { name = "Word", text = (UIS.TouchEnabled and "TAP" or "CLICK") .. " FAST TO TAKE THE GUN", css = 22, caps = true, align = "center", shadow = true })
		word.gui.AnchorPoint, word.gui.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(640, 150)
		local function line(parent, color, clear, size)
			local f = Instance.new("Frame")
			f.BorderSizePixel, f.BackgroundColor3, f.BackgroundTransparency, f.Size, f.Parent = 0, color, clear, size, parent
			return f
		end
		local back = line(canvas, Color3.new(0, 0, 0), 0.45, UDim2.fromOffset(300, 8))
		back.Name, back.AnchorPoint, back.Position = "Back", Vector2.new(0.5, 0.5), UDim2.fromOffset(640, 180)
		bar = { top = canvas, fill = line(back, Ui.C.RED, 0, UDim2.fromScale(0, 1)) }
	end
	bar.top.Visible = true
	bar.fill.Size = UDim2.fromScale(u, 1)
end

-- ===== the end, in every way it can come =====
local function stop(keep) -- keep = the gun stays (it lies there, or he still has it)
	local s = S
	S = nil
	if not s then
		return
	end
	meter(nil)
	if s.touch then
		s.touch:Disconnect()
	end
	if s.token and s.token.alive then
		s.token:free({ look = s.dir, blend = 0.2 })
	end
	if not keep then
		away(s.gun)
	end
	s.F.held, s.F.quit = nil, nil
end
local lying = {} -- guns that lie on the ground: { gun, F }
local function down(gun, from, F, Duel, loaded) -- it falls and stays there
	local ground = workspace:Raycast(from.Position + V3(0, 0.5, 0), V3(0, -9, 0), Body.rays)
	local y = ground and ground.Position.Y or from.Position.Y - 3
	local side = from.RightVector * FLAT
	local spot = V3(from.Position.X, y + 0.09, from.Position.Z) + unit(side, V3(1, 0, 0)) * 0.7
	local flat = CF(spot) * CFrame.Angles(0, random() * 6.28, rad(90))
	local h = max(0.2, from.Position.Y - spot.Y)
	local T, t = math.sqrt(2 * h / 42), 0
	task.spawn(function()
		while t < T + 0.12 and gun.model.Parent do
			t += task.wait()
			local u = min(1, t / T)
			local p = from.Position:Lerp(spot, u)
			local hop = t > T and 0.05 * sin((t - T) / 0.12 * math.pi) or 0
			place(gun, CF(p.X, from.Position.Y - h * u * u + hop, p.Z) * from.Rotation:Lerp(flat.Rotation, u), true)
			if t >= T and not gun.thud then
				gun.thud = true
				Duel.sound("hand_metal", spot, 1.2)
			end
		end
	end)
	if loaded then -- it can be taken
		local Use = RS:FindFirstChild("Use") and require(RS.Use)
		local handle
		local function mine(done)
			if handle and handle.remove then
				handle:remove()
			end
			away(gun)
			Duel.send("gun", F.model, gun.kind.tool, loaded)
			if done then
				done()
			end
		end
		if Use and Use.add then
			handle = Use.add("fistgun", { at = spot, verb = "TAKE", label = "PISTOL", reach = 6, cone = 50, rank = 11, press = function()
				local job = RS:FindFirstChild("HandJob")
				if not (job and job:Invoke("TAKE", { at = spot, done = mine })) then
					mine()
				end
			end })
		end
	end
	table.insert(lying, gun)
	F.model.Destroying:Once(function()
		if gun.model.Parent then
			away(gun)
		end
	end)
end
function Disarm.fell(F, Duel)
	local kind = guns(F.model)
	local gun = S and S.F == F and S.gun or make(kind)
	if S and S.F == F then
		stop(true)
	end
	if gun then
		local w = F.body.w.torso * CF(0.6, -0.9, 0.55)
		place(gun, w, true)
		down(gun, w, F, Duel, max(P.least, (F.rounds or kind.rounds)))
	end
end

-- ===== he shoots =====
local function fire()
	local F, Duel = S.F, S.Duel
	S.shots += 1
	S.rounds -= 1
	bang(S.gun, 1)
	S.kick = 0
	local hits = S.shots > P.miss and random() < P.hit
	local eye = workspace.CurrentCamera.CFrame
	if hits then -- (Vitals tells HurtFlash)
		Duel.send("shot", F.model, P.damage)
	else -- past my ear: something behind me gets it
		Duel.send("shot", F.model, 0)
		local from = S.gun.cf * S.gun.muzzle
		local past = eye.Position + eye.RightVector * (S.shots % 2 == 1 and -0.9 or 0.8) + V3(0, 0.15, 0)
		local hit = workspace:Raycast(past, unit(past - from, eye.LookVector * -1) * 120, Body.rays)
		if hit then
			Fx.hit(hit)
		end
	end
	Duel.tell("shoots", F, S.rounds)
end

-- ===== four hands on it =====
local function grab()
	local F, Duel, root = S.F, S.Duel, myRoot()
	if not root then
		return false
	end
	local B = F.body
	local d = unit((B.pos - root.Position) * FLAT, S.dir)
	local token = Control.take("takedown", { "camera", "look", "move", "act", "arms" }, { tag = "gun", longest = 20, cam = function()
		return S and S.view or workspace.CurrentCamera.CFrame
	end, lost = function()
		if S and S.token then
			S.lost = true
		end
	end })
	if not token then
		return false
	end
	S.token, S.dir, S.phase, S.t, S.wait, S.twist = token, d, "grab", 0, 0, false
	S.kills = Rules.SWITCH.GUN_KILLS and not F.R.getsUp
	S.K = S.kills and Keys.DISARM or Keys.DISARM_LIFE
	S.pull, S.phi, S.jerk = 0, nil, 0 -- how much of it is mine · where the swaying is · the last tap
	S.heard = {}
	S.view = workspace.CurrentCamera.CFrame
	S.from = S.view
	S.old = { gun = S.gun.cf, R = Arms.rest.R, L = Arms.rest.L }
	local gap = ((B.pos - root.Position) * FLAT).Magnitude
	-- what is behind him: there he sits down in the end. It needs its room: then I am the one who steps back
	local hit = Body.solid(B.pos + V3(0, B.y, 0), d * 4)
	S.step = max(0, gap - P.start) -- I go to him, or he gives way
	S.wall = hit and (B.pos * FLAT):Dot(d) + hit.Distance + 0.75 or nil
	if hit then
		S.step = min(S.step, gap + hit.Distance + 0.75 - P.room[1] + 0.1)
	end
	S.moved, S.his = 0, B.pos * FLAT
	B:blend(0.2)
	Duel.sound("cloth_grab", nil, 0.7)
	Duel.tell("grab", F)
	return true
end
local function twisted()
	S.twist, S.run = true, (S.K.press - S.t) / P.dash * 2.4 -- the clock runs there in a tenth of a second
end
function Disarm.word()
	if not S then
		return nil
	elseif S.phase == "grab" then
		return S.t >= P.mash.from and not S.twist and (UIS.TouchEnabled and "TAP" or "CLICK") or nil
	end
	return S.can and not S.asked and "GRAB" or nil
end
function Disarm.press()
	if not S then
		return false
	elseif S.phase == "grab" then
		local t = os.clock()
		if S.t >= P.mash.from and not S.twist and t - (S.tapAt or 0) > 0.045 then -- (one tap can come two ways: the button and the screen)
			local last = UIS:GetLastInputType()
			S.tapAt = t
			local need = UIS.TouchEnabled and P.mash.touch or last == Enum.UserInputType.Gamepad1 and P.mash.pad or P.mash.pc
			S.pull = min(1, S.pull + 1 / max(3, need - P.mash.easier * (S.F.tries or 0)))
			S.jerk, S.taps = 1, (S.taps or 0) + 1
			if S.taps % 3 == 1 then
				S.Duel.sound("cloth_struggle", nil, 0.5)
			end
		end
		return true
	elseif S.can then
		if S.phase == "draw" and S.t < P.out then -- the gun is still behind his back: I jump at it as it comes round
			S.asked = true
			return true
		end
		return grab()
	end
	return S.phase ~= "away"
end
local function touches() -- the whole right half of the screen is the button while we struggle
	return UIS.InputBegan:Connect(function(i)
		if S and S.phase == "grab" then
			local t = i.UserInputType
			local right = t == Enum.UserInputType.Touch and i.Position.X > workspace.CurrentCamera.ViewportSize.X * 0.45
			if right or t == Enum.UserInputType.MouseButton1 or i.KeyCode == Enum.KeyCode.E or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.ButtonX then
				Disarm.press()
			end
		end
	end)
end
local mixer
local function deaf(seconds, down_)
	mixer = mixer == nil and (RS:FindFirstChild("Mix") and require(RS.Mix) or false) or mixer
	if mixer and mixer.deaf then
		mixer.deaf(seconds, down_)
	end
end
local function once(name, t, fn) -- something that happens at this moment of the clock
	if S and S.t >= t and not S.heard[name] then
		S.heard[name] = true
		fn()
	end
end
local function struggle(dt)
	local F, Duel, K = S.F, S.Duel, S.K
	local B = F.body
	local root = myRoot()
	-- ===== the clock =====
	local before = S.t
	if S.twist and S.t < K.press then
		S.t = min(K.press, S.t + dt * S.run)
	elseif S.t < K.press then
		if S.phi then -- it goes to and fro between us, every tap pulls it a bit
			S.phi += dt * (5 + 6 * S.jerk)
			S.t = K.loop0 + (K.loop1 - K.loop0) * (0.5 + 0.5 * math.cos(S.phi))
		else
			S.t += dt
			if S.t >= K.loop1 then
				S.t, S.phi = K.loop1, 0
			end
		end
		if S.t >= P.mash.from then
			S.wait += dt
			if S.pull >= 1 and (S.phi or S.t >= K.loop0) then
				twisted()
			else
				S.pull = max(0, S.pull - dt * P.mash.leak / P.mash.touch)
				if S.wait > P.mash.limit then
					S.phase = "off"
				end
			end
		end
	else
		S.t += dt
	end
	S.jerk *= exp(-9 * dt)
	meter(not S.twist and S.phase == "grab" and S.t >= P.mash.from and S.pull or nil)
	local t = S.t
	-- ===== places =====
	if S.moved < 1 and root then
		local a = S.moved
		S.moved = min(1, a + dt / P.dash)
		Duel.shift(S.dir * (S.step * (smooth(S.moved) - smooth(a))))
		S.spot = root.Position * FLAT
	end
	local ground = B.y
	local eye = V3(S.spot.X, S.spot.Y, S.spot.Z) + S.dir * -0.5
	local start = CFrame.lookAt(V3(eye.X, ground + 4.5, eye.Z), V3(eye.X, ground + 4.5, eye.Z) + S.dir)
	local view = start * CF(at(K.cam, t)) * turn(at(K.turn, t))
	if S.moved < 1 or t < 0.3 then
		view = S.from:Lerp(view, smooth(min(1, t / 0.26)))
	end
	local pulls = S.jerk * (1 - S.jerk) * 4 -- a tap: up and gone again
	view *= CFrame.Angles(rad(-1.1) * pulls, rad((S.taps or 0) % 2 == 0 and 0.8 or -0.8) * pulls, rad(-1.2) * pulls)
	S.view = view
	-- ===== the gun, as my eyes see it =====
	local g = at(K.gunTurn, t)
	local near = 3 * clamp(S.wait / P.mash.limit - S.pull, 0, 1) -- he wins: it turns to me
	if near > 0 and t > K.loop0 - 0.02 and t < K.press then
		local yaw = max(183, g.Y - P.closer * near)
		g = V3(g.X, yaw + (g.Y - yaw) * smooth((t - 1.62) / 0.13), g.Z)
	end
	local shake = (t > K.loop0 - 0.1 and t < K.press) and 1 or 0
	local clock = os.clock()
	local tremble = V3(sin(clock * 56) * 0.012, sin(clock * 81 + 1) * 0.012, sin(clock * 47 + 2) * 0.008) * shake
	local real = workspace.CurrentCamera.CFrame -- what is on the screen now: hands and gun belong to this picture
	local gun = real * CF(at(K.gun, t) + tremble + V3(0.03, -0.02, 0.10) * pulls) * turn(g)
	local came = smooth(t / 0.2)
	if came < 1 then
		gun = S.old.gun:Lerp(gun, came)
	end
	place(S.gun, gun, true)
	-- ===== my hands =====
	local function mine(name, p, back, roll)
		if came < 1 and S.old[name] then
			local o = S.old[name]
			p, back = o[1]:Lerp(p, came), o[2]:Lerp(back, came)
		end
		return real * Arms.block(p, back, 1, roll)
	end
	local seen = real:ToObjectSpace(gun)
	local on = at(K.leftOn, t)
	local left = at(K.leftFree, t > 1.9 and t or 0):Lerp(seen * K.leftPoint, on)
	local l = mine("L", left, left + at(K.leftDir, t).Unit * LEN, 18)
	on = at(K.rightOn, t)
	local rest = S.old.R and S.old.R[1] or V3(0.5, -0.6, -1.6)
	local right = rest:Lerp(seen * at(K.rightHold, t), on)
	local r = mine("R", right, right + at(K.rightDir, t).Unit * LEN, -18)
	Arms.pose("takedown", r, l)
	-- ===== him =====
	local dist = at(K.dist, t)
	if S.wall and t > 2 then -- his back finds what is behind him
		local last = K.dist[#K.dist][2]
		dist = 4.52 + (dist - 4.52) * clamp((S.wall - S.spot:Dot(S.dir) - 0.62 - 4.52) / (last - 4.52), 0.2, 2)
	end
	dist = (S.his - S.spot):Dot(S.dir) + (dist - (S.his - S.spot):Dot(S.dir)) * smooth(S.moved) -- (from where he stood)
	local base0 = S.spot + S.dir * dist
	local yaw = math.atan2(S.dir.X, S.dir.Z)
	B.pos, B.yaw, B.lead, B.vel = V3(base0.X, 0, base0.Z), yaw, ZERO, ZERO
	local n, a = B.n, B.a
	local high = at(K.high, t)
	numbers(n, V3(0, high, 0), at(K.tor, t), at(K.look, t))
	local sr, sl = at(K.hisSoleR, t), at(K.hisSoleL, t)
	a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29] = sr.X, 0, sr.Z, sl.X, 0, sl.Z, -0.35, 0.1
	B.dip = 0
	B:feet(dt, 1)
	n[2] = high
	local base = B:base()
	-- both his hands reach what they hold: he comes so much nearer
	local chest = CFrame.fromOrientation(n[4], n[5], n[6]) * CF(0, 1, 0)
	local hips = V3(n[1], n[2], n[3])
	local function where(point, k, free) -- in his space, from his hips
		return at(free, t):Lerp(base:PointToObjectSpace(gun * point) / B.size - hips, k)
	end
	local gripOn, otherOn = at(K.hisGripOn, t), at(K.hisOtherOn, t)
	for _ = 1, 2 do
		local need = max(gripOn > 0.5 and (where(K.hisGripPoint, 1, K.hisGripFree) - chest * V3(1.5, 0.52, 0)).Magnitude - 2 or 0, otherOn > 0.5 and (where(K.hisOtherPoint, 1, K.hisOtherFree) - chest * V3(-1.5, 0.52, 0)).Magnitude - 2 or 0)
		if need > 0 then
			base += S.dir * -min(need * B.size, 0.9)
		end
	end
	S.nearer = S.nearer and S.nearer + ((B:base().Position - base.Position).Magnitude - S.nearer) * (1 - exp(-20 * dt)) or 0
	base = B:base() + S.dir * -S.nearer
	hand(n, 10, where(K.hisGripPoint, gripOn, K.hisGripFree))
	hand(n, 13, where(K.hisOtherPoint, otherOn, K.hisOtherFree))
	if S.fallen then
		B:down(dt)
	else
		B:step(dt, real.Position) -- (only the clock of the blend)
		B:put(base, n, true)
	end
	-- ===== what one hears, and what follows =====
	once("slap", K.grab, function()
		metal(S.gun.kind.metal, 0.9)
		Duel.hold(0.02)
	end)
	once("both", K.slide, function()
		Duel.sound("hand_metal", S.gun.tip, 0.8)
		Duel.sound("cloth_struggle", nil, 0.8)
	end)
	once("tear", 0.66, function()
		Duel.sound("cloth_grab", nil, 0.9)
	end)
	once("soles", 1.0, function()
		Duel.sound("shoe_scuff", nil, 0.7)
	end)
	once("pull", K.yank, function()
		Duel.sound("breath", B.parts.head, 0.9)
		Duel.sound("cloth_struggle", nil, 0.7)
		Duel.tell("pull", F)
	end)
	once("bang", K.bang, function()
		bang(S.gun, 1)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows, light.Parent = Color3.fromRGB(255, 200, 120), 9, 6, false, S.gun.tip
		task.delay(0.05, function()
			light:Destroy()
		end)
		S.rounds -= 1
		deaf(1.4, 24)
		Duel.hold(0.10)
		Duel.send("shot", F.model, 0)
		Duel.tell("bang", F)
		if S.kills then
			S.dead = true
			B:shut(9)
		end
	end)
	once("slack", 2.3, function()
		Duel.sound("cloth_grab", nil, 0.5)
	end)
	if S.dead and not S.wall and t >= 2.53 and not S.fallen then -- nothing behind him: he goes down on the ground
		S.fallen = true
		B:fall("torso", B.w.torso.Position, S.dir, 0.4, S.dir * 0.8)
	end
	if K.kick then
		once("kick", K.kick, function()
			Duel.sound("fight_hit", B.w.torso.Position, 1)
			Duel.hold(0.05)
			Duel.tell("free", F)
		end)
		if F.R.getsUp and t >= K.kick + 0.12 and not S.fallen then -- away from me, down on his back
			S.fallen = true
			B:fall("torso", B.w.torso.Position, S.dir, 0.5, S.dir * 9)
		end
	end
	once("sits", K.sit or K.floor, function()
		if S.wall or not S.dead then
			Duel.sound("fight_fall", B.w.torso.Position, 0.8)
		end
	end)
	once("give", K.hold - 0.55, function()
		Duel.send("gun", F.model, S.gun.kind.tool, clamp(S.rounds, P.least, P.given))
		player:SetAttribute("Handover", true)
	end)
	if t >= K.finish then -- the real one is in my hand in the next picture
		local pack = player:FindFirstChild("Backpack")
		S.tail = (S.tail or 0) + dt
		if pack and pack:FindFirstChild(S.gun.kind.tool) or S.tail > 1.5 then
			local token = S.token
			S.token = nil
			token:free({ look = S.dir, blend = 0.25, tool = S.gun.kind.tool })
			local gun_, dead = S.gun, S.dead
			stop(true)
			task.defer(away, gun_)
			task.delay(0.5, function()
				player:SetAttribute("Handover", nil)
			end)
			Duel.tell("given", F)
			if F.R.getsUp then -- he is not done: think() lets him get up, and he comes with his fists
				F.empty, F.life, F.poise = true, F.R.getsUp * F.R.life, F.R.poise
				F.stun, F.away, F.blow, F.want = 0, 0, nil, nil
			else
				Duel.over(F, dead and "shot" or "beaten")
			end
		end
		return
	end
	if before < K.press and S.phase == "off" then -- the third time it does not work: it goes off at me, and he tears himself loose
		F.tries = (F.tries or 0) + 1
		local token = S.token
		S.token = nil
		bang(S.gun, 1)
		S.rounds -= 1
		Duel.send("shot", F.model, P.shotYou)
		deaf(0.7, 16)
		token:free({ look = S.dir, blend = 0.12 })
		Duel.shove(S.dir * -1, 2.5, F)
		B:blend(0.2)
		S.phase, S.t, S.next, S.shots, S.low, S.can = "shoots", 0, 1.1, 1, nil, false
		meter(nil)
		B.pos = V3(base.X, 0, base.Z)
	end
end

-- ===== he breaks away, draws, points it at me =====
local D = Keys.DRAW
local function draws(dt, eye)
	local F, Duel = S.F, S.Duel
	local B, root = F.body, myRoot()
	S.t += dt
	local t = S.t
	local to = (B.pos - root.Position) * FLAT
	local gap = to.Magnitude
	S.dir = unit(to, S.dir)
	if S.phase == "away" then
		B.eyes = nil
		B:go(S.goal, 7.5)
		B:step(dt, eye)
		if gap >= P.room[1] and t > 0.35 or t > 1.5 or B.mode ~= "fight" then
			S.phase, S.t = "draw", 0
			B:go(nil)
			B:blend(0.2)
			B.mode = "held"
			Duel.tell("reach", F)
		end
		return
	end
	-- he stands where he is and turns with me
	local yaw = math.atan2(S.dir.X, S.dir.Z)
	local turn_ = (yaw - B.yaw + math.pi) % (2 * math.pi) - math.pi
	B.yaw += turn_ * (1 - exp(-7 * dt))
	B.vel, B.lead = ZERO, ZERO
	local q = S.phase == "draw" and t or 1.45
	local n = B.n
	numbers(n, at(D.hip, q), at(D.tor, q), at(D.head, q))
	hand(n, 10, at(D.fr, q))
	hand(n, 13, at(D.fl, q))
	local sink = 0
	if S.phase == "shoots" then
		-- the shot goes through his arms, and after every second one the gun gets heavy
		S.kick = S.kick and S.kick + dt
		local k = S.kick and (exp(-S.kick / 0.09) - exp(-S.kick / 0.015)) * 1.6 or 0
		n[11] += 0.34 * k
		n[12] += 0.16 * k
		n[14] += 0.30 * k
		n[4] += rad(3) * k
		if S.low then
			S.low += dt
			sink = smooth(S.low / 0.18) * (1 - smooth((S.low - P.dropFor + 0.2) / 0.25))
			if S.low > P.dropFor + 0.05 then
				S.low = nil
			end
		end
		n[11] -= 0.95 * sink
		n[14] -= 0.90 * sink
		n[12] += 0.35 * sink
		n[4] -= rad(6) * sink
	end
	B:feet(dt, 0)
	n[4] += 0.02 * sin(os.clock() * 5) -- he breathes hard
	B:step(dt, eye)
	B:put(B:base(), n, true)
	local out = S.phase ~= "draw" or t >= D.out
	place(S.gun, B.w.ra * CF(0, -(B.size - 1), 0) * IN_HAND, out)
	if S.phase == "draw" then
		if t >= 0.3 and not S.cloth then
			S.cloth = true
			Duel.sound("cloth_grab", B.parts.torso, 0.7)
		elseif t >= D.out and not S.click then
			S.click = true
			metal(S.gun.kind.grip, 1)
		end
		if t >= P.fire then
			S.phase, S.t, S.next = "shoots", 0, 0
		end
	elseif S.rounds <= 0 then -- empty: he looks at it, lets it go and comes with his fists
		S.empty = (S.empty or 0) + dt
		n[7] -= 0.5 * smooth(S.empty / 0.3)
		if S.empty > 1 then
			local gun, cf = S.gun, S.gun.cf
			stop(true)
			F.empty = true
			Duel.send("tell", F.model, "empty")
			down(gun, cf, F, Duel)
			B.mode = "fight"
			B:blend(0.25)
			F.nextAt = Duel.now() + 0.8
		end
		return
	elseif not S.low then
		S.next -= dt
		if S.next <= 0 then
			fire()
			S.next = P.every
			if S.shots % P.drop == 0 then
				S.low = 0
				S.next = P.every + P.dropFor * 0.6
			end
		end
	end
	-- can I reach it?
	local open = S.phase == "draw" and t >= P.press[1] and t <= P.press[2] or S.phase == "shoots"
	local look = workspace.CurrentCamera.CFrame.LookVector * FLAT
	if S.asked and t >= P.out then
		S.asked = nil
		grab()
		return
	end
	S.can = open and gap <= P.gap and look.Magnitude > 0.1 and look.Unit:Dot(S.dir) > P.look and Control.free("act") and Control.free("arms")
end

function Disarm.begin(F, Duel)
	if S or not Rules.SWITCH.STRUGGLE then
		return false
	end
	local root = myRoot()
	local kind = guns(F.model)
	local gun = root and make(kind)
	if not gun then
		return false
	end
	local B = F.body
	local dir = unit((B.pos - root.Position) * FLAT, V3(0, 0, -1))
	-- backwards, toward something he can have at his back
	local best, far = dir, P.wall
	for _, a in ipairs({ 0, 25, -25, 50, -50 }) do
		local d = CFrame.Angles(0, rad(a), 0) * dir
		local hit = Body.solid(B.pos + V3(0, B.y, 0), d * P.wall)
		if hit and hit.Distance < far - 1 and hit.Distance > 1.2 then
			best, far = d, hit.Distance
		end
	end
	local gap = ((B.pos - root.Position) * FLAT).Magnitude
	S = { F = F, Duel = Duel, gun = gun, phase = "away", t = 0, dir = dir, shots = 0, rounds = kind.rounds, goal = B.pos + best * min(far - 0.9, max(0.3, (P.room[1] + P.room[2]) / 2 - gap)) }
	S.touch = touches()
	F.rounds = nil
	F.held = function(dt, eye)
		if not S or S.F ~= F then
			F.held = nil
		elseif S.lost then -- somebody more important took my hands: no struggle any more
			local dead = S.dead
			S.token = nil
			F.rounds = S.rounds
			if dead then
				stop()
				Duel.over(F, "shot")
			else
				stop()
				B.mode = "fight"
				B:blend(0.2)
				F.reached, F.since = nil, Duel.now() -- he still has it: he tries again
			end
		elseif S.phase == "grab" or S.phase == "off" then
			struggle(dt)
		else
			draws(dt, eye.Position)
		end
	end
	F.quit = function()
		if S and S.F == F then
			stop()
		end
	end
	return true
end
return Disarm
