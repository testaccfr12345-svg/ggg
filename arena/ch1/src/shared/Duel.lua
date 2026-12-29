--!optimize 2
-- THE HIT: the fist fight (ReplicatedStorage.Duel, only on the client). The heads of the men who fight with bare hands, every contact both ways, walls, the second man, my breath and my guard.
-- It is a solo game: the fight runs here without any delay, the server only keeps the books (FistServer). A man fights as long as his attribute Duel is true. AKM_Fists shows my hands and calls this.
--	Duel.step(dt, eye) -> dt		once a frame, before my hands are drawn. Gives back the time that passed for hands and bodies: a hard blow holds it for a moment
--	Duel.on(fn)						fn(name, model, a, b): start · hit (punch, "clean" | "guard") · hard · hitYou (kind, "clean" | "guard" | "floor") · parry · slip · miss · slam (kind) · mood (name) · stagger · down · up · tell (his blow begins: name, seconds)
--									hint (word) · wall (he has something hard behind him) · reach (he goes for his pistol) · grab pull bang given free (Disarm) · over ("fists" | "shot" | "beaten" | "lost")
--	Duel.busy() -> true				somebody fights me · Duel.target() -> F, gap		the man my next blow goes to (F.model, F.body)
--	Duel.start(punch) -> slower		my fist flies off (costs breath, he decides about his guard) · Duel.land(punch, eye) -> "clean" | "guard" | "miss" | "wall", F, point		it arrives now
--	Duel.spot(punch, eye) -> point, depth	where it will touch him in the world · Duel.guard(on) · Duel.slip(side) -> true · Duel.may(punch) · Duel.shift(way) moves me, never into a wall
--	Duel.over(F, how) · Duel.shove(dir, way, F) · Duel.send(...) for Disarm · Duel.off(fn) · Duel.clear() a new start · Duel.men() · Duel.of(model) -> F
--	Duel.me							stamina, guard, slipAt, hurt, rocked, gassed, counter (all on the clock Duel.now())
--	Duel.strike(model, { damage, poise, take, dir, kind = "blade" }) -> "clean" | "guard" | "miss"		for the knife · Duel.leave(model) a takedown takes him: my hands off, now
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Rules = require(RS:WaitForChild("FightRules"))
local Keys = require(RS:WaitForChild("FistKeys"))
local Body = require(RS:WaitForChild("FightBody"))
local Clip = require(RS:WaitForChild("FightClip"))
local Grabbed = require(RS:WaitForChild("Grabbed"))
local Control = require(RS:WaitForChild("Control"))
local GunHit = require(RS:WaitForChild("GunHit"))
local GunFx = require(RS:WaitForChild("GunFx"))
local Bruise = require(RS:WaitForChild("Bruise"))
local MoveSounds = require(RS:WaitForChild("MoveSounds"))

local V3, CF, FLAT, UP = Vector3.new, CFrame.new, Vector3.new(1, 0, 1), Vector3.yAxis
local min, max, abs, exp, rad, cos, sin, clamp, random = math.min, math.max, math.abs, math.exp, math.rad, math.cos, math.sin, math.clamp, math.random
local player = Players.LocalPlayer
local Duel = {}

local men = {} -- the ones who fight now, in the order they came
local by = {} -- model -> F
local bodies = {} -- the ones who lie there: { body, model }
local known = {} -- model -> what stays of him when the fight is broken off
local listeners = {}
local now = 0 -- the clock of the fight
local hold -- a hard blow holds the time: { t, len }
local token -- the one who may attack
local char, root, hum
Duel.bigs = 0 -- so many big blows were announced to him (AKM_Fists sets it when he has learned it long ago)

local me = { stamina = Rules.STAMINA.full, gassed = -9, guard = false, guardAt = -9, guardOff = -9, noParry = -9, parryOK = true, slipAt = -9, side = 0, slips = 0, hurt = -9, rocked = -9, counter = -9, last = -9, chain = 0, sloppy = false, wind = false, head = 0.5, shoved = nil, floor = -9, bounced = -9 }
Duel.me = me

local function rnd(a, b)
	return a + random() * (b - a)
end
local function flat(v)
	return v * FLAT
end
local function unit(v, other)
	return v.Magnitude > 1e-3 and v.Unit or other or V3(0, 0, -1)
end
local function send(...)
	local r = RS:FindFirstChild("FistRemote")
	if r then
		r:FireServer(...)
	end
end
Duel.send = send
function Duel.on(fn) -- fn hears everything that happens
	table.insert(listeners, fn)
end
function Duel.off(fn)
	local i = table.find(listeners, fn)
	if i then
		table.remove(listeners, i)
	end
end
local TOLD = { reach = true, grab = true, pull = true, bang = true, given = true, stagger = true, down = true, slam = true, hard = true, hitYou = true } -- what the mission may hear (once per fight each)
local function tell(name, F, a, b)
	for _, fn in ipairs(listeners) do
		fn(name, F and F.model, a, b)
	end
	if F and TOLD[name] and not F.told[name] then
		F.told[name] = true
		send("tell", F.model, name)
	end
end
Duel.tell = tell
function Duel.now()
	return now
end

-- ===== sound and drops: always in the picture of the contact =====
local mix
local function sound(name, where, loud, speed)
	if mix == nil then
		mix = RS:FindFirstChild("Mix") and require(RS.Mix) or false
	end
	if mix then
		mix.at(where, name, { loud = loud, speed = speed, now = true })
	else
		MoveSounds.play(name, where, loud)
	end
end
Duel.sound = sound
local fx
local function spray() -- two emitters for everybody: water off his face, damp air. No blood, ever
	local a = Instance.new("Attachment")
	a.Name, a.Parent = "FistFx", workspace.Terrain
	local Ids = RS:FindFirstChild("Ids") and require(RS.Ids) or {}
	local function make(props)
		local e = Instance.new("ParticleEmitter")
		for k, v in pairs(props) do
			e[k] = v
		end
		e.Rate, e.Enabled, e.LightEmission, e.LightInfluence, e.Parent = 0, false, 0, 1, a
		return e
	end
	local function seq(...)
		local t, k = { ... }, {}
		for i = 1, #t, 2 do
			k[#k + 1] = NumberSequenceKeypoint.new(t[i], t[i + 1])
		end
		return NumberSequence.new(k)
	end
	local grey = ColorSequence.new(Color3.fromRGB(196, 204, 214))
	return { at = a, drops = make({
		Texture = Ids.Drop or "rbxasset://textures/particles/smoke_main.dds", Color = grey, Lifetime = NumberRange.new(0.18, 0.34), Speed = NumberRange.new(4, 11), SpreadAngle = Vector2.new(46, 46), Acceleration = V3(0, -48, 0), Drag = 1.5,
		Size = seq(0, 0.07, 1, 0.045), Transparency = seq(0, 0.25, 0.7, 0.45, 1, 1), Orientation = Enum.ParticleOrientation.VelocityParallel,
	}), mist = make({
		Texture = "rbxasset://textures/particles/smoke_main.dds", Color = grey, Lifetime = NumberRange.new(0.16, 0.30), Speed = NumberRange.new(1, 3.5), SpreadAngle = Vector2.new(70, 70), Drag = 7, Rotation = NumberRange.new(0, 360),
		Size = seq(0, 0.22, 1, 0.75), Transparency = seq(0, 0.72, 0.4, 0.86, 1, 1),
	}), red = make({ -- a few red drops, gone at once
		Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.fromRGB(120, 10, 12)), Lifetime = NumberRange.new(0.18, 0.34), Speed = NumberRange.new(3, 8), SpreadAngle = Vector2.new(55, 55),
		Size = seq(0, 0.16, 1, 0.05), Transparency = seq(0, 0.05, 0.7, 0.3, 1, 1), Acceleration = Vector3.new(0, -24, 0),
	}) }
end
local function wet() -- rain on him, or only sweat
	local r = workspace:GetAttribute("Rain")
	return typeof(r) == "number" and r or 0.4
end
local function burst(point, dir, drops, mist)
	fx = fx or spray()
	local d = unit(dir + UP * 0.35)
	local x = unit(d:Cross(UP), Vector3.xAxis)
	fx.at.WorldCFrame = CFrame.fromMatrix(point, x, d) -- they fly along +Y of it
	fx.drops:Emit(math.ceil(drops * (0.35 + 0.65 * wet())))
	fx.mist:Emit(mist)
end
Duel.burst = burst
local struck
local function touched(part, point, dir) -- the things of the world hear that something hit them
	struck = struck or RS:FindFirstChild("Struck")
	if struck and part then
		struck:Fire(part, "slam", point, dir)
	end
end
local face
local function look(F, eyes, mouth) -- his face
	if face == nil then
		face = RS:FindFirstChild("Face") and require(RS.Face) or false
	end
	if face and F.look ~= eyes then
		F.look = eyes
		pcall(face.set, F.model, eyes, mouth)
	end
end

-- ===== the time: a hard blow breaks it off at once, then it runs on again softly. Nobody ever stands still =====
local LOW, FIRST = 0.12, 0.016 -- slowest, and so long everything flies on after the contact: his head has started already
local function area(h, q) -- game seconds that are over q real seconds after the contact
	if q <= FIRST then
		return max(q, 0)
	end
	local T = h.len
	local u = min(1, (q - FIRST) / T)
	return FIRST + LOW * u * T + (1 - LOW) * T * (u ^ 3 - u ^ 4 / 2) + max(0, q - FIRST - T)
end
function Duel.hold(seconds) -- so much time is lost in all
	if seconds > 0 and not (hold and hold.len - hold.t > 2 * seconds / (1 - LOW)) then
		hold = { t = 0, len = 2 * seconds / (1 - LOW) }
	end
end
local function flow(dt)
	if not hold then
		return dt
	end
	local a = area(hold, hold.t)
	hold.t += dt
	local b = area(hold, hold.t)
	if hold.t > hold.len + FIRST then
		hold = nil
	end
	return b - a
end

-- ===== me =====
local function mine()
	char = player.Character
	root, hum = char and char:FindFirstChild("HumanoidRootPart"), char and char:FindFirstChildOfClass("Humanoid")
	return root ~= nil and hum ~= nil and hum.Health > 0
end
local owed = {} -- what the server has not taken off yet
local seen
local function health() -- I know it before the server does
	if seen and hum.Health < seen - 0.01 then
		local d = seen - hum.Health
		while owed[1] and d > 0.01 do
			d -= owed[1][1]
			table.remove(owed, 1)
		end
	end
	seen = hum.Health
	local left = seen
	for i = #owed, 1, -1 do
		if now - owed[i][2] > 1 then
			table.remove(owed, i)
		else
			left -= owed[i][1]
		end
	end
	return left
end
local solid = Body.rays
local function filter()
	local list = { workspace.CurrentCamera }
	for _, n in ipairs({ "Enemies", "Crowd", "Loose", "StageCast" }) do
		local f = workspace:FindFirstChild(n)
		if f then
			table.insert(list, f)
		end
	end
	if player.Character then
		table.insert(list, player.Character)
	end
	solid.FilterDescendantsInstances = list
end
function Duel.shift(way) -- moves me over the ground, stops at walls
	if not root or way.Magnitude < 1e-4 then
		return false
	end
	local from = root.Position - V3(0, 3, 0)
	local hit = Body.solid(from, way + way.Unit * 0.35)
	if hit then
		local free = max(0, hit.Distance - 0.35)
		way = way.Unit * min(free, way.Magnitude)
	end
	if way.Magnitude > 1e-4 then
		root.CFrame += way
	end
	return hit ~= nil
end
function Duel.guard(on)
	if on and not me.guard then
		me.guard, me.guardAt, me.parryOK = true, now, now >= me.noParry
	elseif not on and me.guard then
		me.guard, me.noParry = false, now + Rules.DEFENCE.parryAgain
	end
end
local S = Rules.DEFENCE.slip
function Duel.slip(side)
	if now - me.slipAt < S.out + S.hold + S.back + S.again or now < me.hurt or me.stamina < 4 then
		return false
	end
	me.sameSide = side == me.side and (me.sameSide or 0) + 1 or 1
	me.slipAt, me.side = now, side
	me.stamina -= Rules.STAMINA.slip
	sound("shoe_scuff", nil, 0.5)
	return true
end
local function winded() -- out of breath
	if me.stamina <= 0 and now >= me.gassed then
		me.stamina, me.gassed = 0, now + Rules.STAMINA.gassed
		tell("gassed")
	end
end
function Duel.may() -- can I throw one right now?
	return now >= me.hurt and now >= me.bounced and now - me.floor > 3.4
end

-- ===== who stands where =====
local function gapTo(F)
	return flat(F.body.pos - root.Position).Magnitude
end
local function sees(F) -- nothing solid between my eyes and his chest
	local from = root.Position + V3(0, 1.3, 0)
	local to = F.body.pos + V3(0, F.body.y + 3.4, 0)
	return workspace:Raycast(from, to - from, solid) == nil
end
local function angle(look, to)
	return math.deg(math.acos(clamp(unit(flat(look)):Dot(unit(flat(to))), -1, 1)))
end
function Duel.target() -- the nearest one in front of me who still stands
	local best, far
	if not root then
		return nil
	end
	local eye = workspace.CurrentCamera.CFrame
	for _, F in ipairs(men) do
		if F.body.mode == "fight" and not F.gone then
			local d = gapTo(F)
			local score = d + angle(eye.LookVector, F.body.pos - root.Position) * 0.08
			if not best or score < far then
				best, far = F, score
			end
		end
	end
	return best, best and gapTo(best)
end
function Duel.busy()
	return #men > 0
end
function Duel.men()
	return men
end

-- ===== what happens to him =====
local function row(F) -- the mood of this moment out of his table
	local share = F.life / F.R.life
	local m = F.R.moods[1][2]
	for _, x in ipairs(F.R.moods) do
		if share <= x[1] then
			m = x[2]
		end
	end
	return m
end
local function mood(F, name)
	if F.mood == name then
		return
	end
	local first = F.mood == nil
	F.mood, F.M = name, Rules.MOOD[name]
	F.body:style(F.M.style)
	F.body.pace = F.M.pace
	F.body.stance = F.R.stance or 1
	look(F, (name == "angry" or name == "cold") and "narrow" or name == "scared" and "worry" or "open")
	if not first then -- one sees it: he stops, breathes, and it goes on differently
		F.nextAt = max(F.nextAt, now + 0.5)
		tell("mood", F, name)
	end
end
local function breaks(F, a, b) -- he gets out of it, backwards
	F.away = now + rnd(a, b)
	F.nextAt = F.away + rnd(0.1, 0.5)
	F.want = nil
	table.clear(F.clean)
end
local function stopBlow(F)
	if F.body.act and not F.body.act.off then
		F.body:cancel()
	end
	F.blow = nil
end
local struggles
local function disarm() -- the man with the pistol: loaded when the first one comes
	if struggles == nil then
		struggles = RS:FindFirstChild("Disarm") and require(RS.Disarm) or false
	end
	return struggles
end
local function release(F, how) -- not mine any more
	if F.quit then
		F.quit()
	end
	local i = table.find(men, F)
	if i then
		table.remove(men, i)
	end
	by[F.model] = nil
	token = token ~= F and token or nil
	if how ~= "lies" then
		known[F.model] = { life = F.life, fell = F.fell, reached = F.empty, empty = F.empty, at = now } -- he still has it: next time he goes for it again
		F.body:stop()
		Grabbed.give(F.model, "duel")
	end
end
local function lies(F) -- he stays there, and he is still mine: nobody else has to draw him
	Grabbed.take(F.model, "fall")
	release(F, "lies")
	table.insert(bodies, { body = F.body, model = F.model })
	F.body.breathes = true
end
function Duel.finish(F, how, part, point, dir, power, vel) -- the last one
	if F.gone then
		return
	end
	F.gone = true
	stopBlow(F)
	look(F, "shut")
	if F.R.how == "pistol" and not (how == "fists" and F.empty) then
		local D = disarm()
		if D then
			D.fell(F, Duel)
		end
	end
	F.body:fall(part, point, dir, power, vel)
	local p = F.body.pos
	lies(F) -- (first: the answer of the server finds him given back already)
	send("over", F.model, how, CF(p.X, F.body.y + 3, p.Z) * CFrame.Angles(0, F.body.yaw, 0))
	tell("over", F, how)
end
function Duel.over(F, how) -- it ended in another way than by my fists (Disarm): his body is as he lies or sits now
	if F.gone then
		return
	end
	F.gone = true
	F.held = nil
	if F.body.mode ~= "falls" and F.body.mode ~= "lies" then
		F.body:rest()
	end
	local p = F.body.pos
	lies(F) -- (first: the answer of the server finds him given back already)
	send("over", F.model, how, CF(p.X, F.body.y + 3, p.Z) * CFrame.Angles(0, F.body.yaw, 0))
	tell("over", F, how)
end
function Duel.shove(dir, way, F) -- somebody pushes me away
	me.shoved = { dir = dir, way = way, t = 0, F = F }
end
local function stumble(F)
	F.poise = F.R.poise
	stopBlow(F)
	F.stun = now + Rules.BALANCE.stagger
	F.nextAt = F.stun + 0.4
	F.body:stagger(Rules.BALANCE.stagger)
	while #F.clean > 2 do
		table.remove(F.clean, 1)
	end
	tell("stagger", F)
end
local PART = { Head = "head", Torso = "torso" }
local function take(F, damage, poise) -- life and balance, and what follows from it. true = that was the last one
	F.life -= damage
	F.poise -= poise
	F.poiseAt = now
	local floor = F.R.ends * F.R.life
	if F.R.how == "pistol" then
		if Rules.SWITCH.STRUGGLE and not F.reached and F.life <= floor then
			F.life = floor
			F.reach = true -- he breaks away and goes for it (think)
			return false
		end
		floor = F.R.plain * F.R.life -- the simple way: he is beaten with the fists, the pistol falls beside him
	end
	mood(F, row(F))
	if F.R.falls and Rules.SWITCH.KNOCKDOWN and not F.fell and F.life <= F.R.falls * F.R.life then
		F.fell = true
		return false, true
	end
	return F.life <= floor
end
-- he is pushed: does he meet something on the way? Then that is what he meets, when he gets there
local function thrown(F, dir, way, tau)
	F.body:push(dir, way, tau)
	local hit = Body.solid(F.body.pos + V3(0, F.body.y, 0), dir * (way + 0.4))
	if hit and hit.Distance < way * 0.96 then
		F.slamAt = now - tau * math.log(1 - hit.Distance / way)
		F.slam = { part = hit.Instance, point = hit.Position, dir = dir }
	end
end
local function slamKind(part) -- attribute Slam on the thing or on its model, else a wall
	local x = part
	while x and x ~= workspace do
		local k = x:GetAttribute("Slam")
		if k and Rules.SLAM[k] then
			return k
		end
		x = x.Parent
	end
	local m = part.Material
	return (m == Enum.Material.Metal or m == Enum.Material.CorrodedMetal or m == Enum.Material.DiamondPlate) and "metal" or "wall"
end
local SLAMS = { wall = { "slam_wall", 1 }, metal = { "slam_boom", 1 }, shelf = { "prop_wood", 1 }, fence = { "fight_fence", 1 }, trip = { "prop_can", 1 } }
local function slams(F)
	local s = F.slam
	F.slam, F.slamAt = nil, nil
	if F.body.mode ~= "fight" then
		return
	end
	local kind = slamKind(s.part)
	local W = Rules.SLAM[kind]
	F.body:slam()
	sound(SLAMS[kind][1], s.point, SLAMS[kind][2])
	burst(s.point, -s.dir, 16, 4)
	touched(s.part, s.point, s.dir)
	Duel.hold(0.05)
	F.stun = max(F.stun, now + (W.stun or 0.6))
	F.nextAt = max(F.nextAt, F.stun + 0.3)
	if W.back then -- a fence throws him back at me
		F.body:push(-s.dir, W.back, 0.12)
		F.open = now + 0.8
	end
	tell("slam", F, kind)
	local last, falls = take(F, W.damage, W.poise or 0)
	if last then
		Duel.finish(F, "fists", "torso", s.point, -s.dir, 0.3)
	elseif falls or W.falls then
		F.body:fall("rl", F.body.w.torso.Position, s.dir, 0.35, s.dir * 5)
		F.down = now
		tell("down", F)
	elseif F.poise <= 0 then
		stumble(F)
	end
end

-- ===== my blow =====
local GUARD = Rules.GUARD
local function open(F) -- he can not defend himself
	return now < F.stun or now < F.open
end
local function decide(F, name) -- so long after my fist started he makes up his mind: his arms need the rest of the time to come up
	local P = Rules.PUNCH[name]
	local winding = F.body:striking() ~= nil and F.blow and not F.blow.landed
	local free = open(F)
	if name == "heavy" and not free and not winding and random() < GUARD.heavySeen then
		F.body:push(F.body.pos - root.Position, 1.6, 0.11)
		return false
	elseif name == "shove" then
		return false
	end
	local p = free and 0 or winding and GUARD.winding or GUARD[F.hands][P.zone == "Head" and 1 or 2]
	if not free and me.chain >= 3 then
		p = max(p, GUARD.lastOfChain)
	end
	if now < F.away and now >= F.stun then
		p = GUARD.away
	end
	if random() >= p then
		return false
	end
	F.body:cover(P.zone == "Head", 0.34)
	return true
end
function Duel.start(name, chain) -- my fist flies off. nil = that one does not come after all
	if not name then
		for _, F in ipairs(men) do
			F.asked, F.answer = nil, nil
		end
		return 1
	end
	local P = Rules.PUNCH[name]
	me.stamina -= P.cost * (me.sloppy and Rules.CHAIN.sloppyCost or 1)
	me.last, me.chain = now, chain or 1
	winded()
	local F, gap = Duel.target()
	if F and gap < P.reach + P.step + 0.8 then
		F.asked, F.askedAt, F.answer = name, now + GUARD.decide, nil
	end
	return now < me.gassed and Rules.STAMINA.gassedSlow or 1
end
local HEAD, BELLY = 0.60, 0.52
-- where my fist meets him: on the front of his face, a hook on the side of it, the belly, or his forearms in front of it
local TOUCH = { jab = V3(-0.10, -0.06, 1), cross = V3(0.16, -0.10, 1), hookL = V3(-0.75, -0.10, 0.72), hookR = V3(0.75, -0.10, 0.72), heavy = V3(0.45, 0.22, 0.9), bodyL = V3(-0.30, -0.35, 1), bodyR = V3(0.30, -0.35, 1), shove = V3(0, 0.35, 1) }
function Duel.spot(name, eye, F)
	F = F or Duel.target()
	if not F then
		return nil
	end
	local P, w = Rules.PUNCH[name], F.body.w
	local head = P.zone == "Head"
	local part = head and w.head or w.torso
	local to = unit(flat(eye.Position - part.Position))
	local right = V3(to.Z, 0, -to.X) -- to my right
	local t = TOUCH[name]
	if F.answer == true then -- his arms are there: the nearer fist
		local a, b = w.ra * V3(0, -0.55, 0), w.la * V3(0, -0.55, 0)
		local p = (a - eye.Position):Dot(-to) < (b - eye.Position):Dot(-to) and a or b
		return p + to * 0.5, F
	elseif head then
		local d = unit(V3(right.X * t.X + to.X * t.Z, t.Y, right.Z * t.X + to.Z * t.Z))
		return part.Position + d * (HEAD * F.body.size), F
	end
	local out = part:VectorToObjectSpace(to)
	return part.Position + right * t.X + UP * t.Y + to * ((abs(out.Z) > 0.5 and BELLY or 1.02) * F.body.size), F
end
local TAKES = { bodyL = "body", bodyR = "body" }
local function clean(F, name, P, dir, point, factor)
	local kind = TAKES[name] or name
	local T = Keys.TAKE[kind]
	local head = P.zone == "Head"
	F.body:take(kind, dir, 1)
	if head then
		F.body:shut(0.1)
		Bruise.hit(F.model, name, name == "heavy" or factor > 1.3)
		if GunFx.BLOOD then
			fx = fx or spray()
			fx.at.WorldPosition = point
			fx.red:Emit(name == "jab" and 3 or 7)
		end
	end
	if name == "heavy" or name == "shove" then
		thrown(F, dir, T.way, 0.2)
	else
		F.body:push(dir, T.way, 0.13)
	end
	local strong = name == "heavy" or factor > 1.3
	burst(point, name == "hookL" and dir + V3(-dir.Z, 0, dir.X) or name == "hookR" and dir - V3(-dir.Z, 0, dir.X) or dir, head and (strong and 22 or 13) or 6, head and 3 or 4)
	-- hit in the first part of his wind-up: he loses it. A jab is not enough, and wild ones do not stop anybody
	local blow, left = F.body:striking()
	if blow and F.blow and not F.blow.landed and name ~= "jab" and not me.sloppy and left > F.blow.tell * 0.4 then
		stopBlow(F)
		F.nextAt = now + rnd(0.35, 0.8)
	end
	if not F.body:striking() then
		F.stun = max(F.stun, now + P.stun * (me.sloppy and Rules.FACTOR.sloppyStun or 1))
	end
	if P.lowers then -- his arms come down to where it hurts: now his head is open
		F.hands, F.handsAt = "low", now + P.lowers
		F.body:hands("low")
	end
	local n = F.clean
	while n[1] and now - n[1] > Rules.BREAK.within do
		table.remove(n, 1)
	end
	table.insert(n, now)
	tell("hit", F, name, "clean")
	if P.damage >= 9 then
		tell("hard", F)
	end
	local last, falls = take(F, P.damage * factor, P.poise)
	if last then
		Duel.finish(F, "fists", PART[P.zone], point, dir, name == "heavy" and 0.55 or 0.4, dir * (name == "heavy" and 8 or 4))
	elseif falls then
		stopBlow(F)
		F.body:fall(PART[P.zone], point, dir, 0.35, dir * 4)
		F.down = now
		tell("down", F)
	elseif F.poise <= 0 then
		stumble(F)
	elseif me.sloppy and #n >= Rules.WILD.clean and F == token and not F.blow then -- somebody who only hammers: he covers up and pays it back, and wild blows do not stop him
		table.clear(n)
		F.hands, F.handsAt = "high", now + Rules.WILD.cover
		F.body:hands("high")
		F.stun, F.away = min(F.stun, now + 0.08), now
		F.want, F.wantAt, F.quick, F.nextAt = Rules.WILD.answers[random(#Rules.WILD.answers)], now, true, now + 0.1
	elseif #n >= (now < F.stun - 0.4 and Rules.BREAK.cleanStunned or Rules.BREAK.clean) and now > F.away then
		F.stun = min(F.stun, now + 0.25)
		breaks(F, Rules.BREAK.away[1], Rules.BREAK.away[2])
	end
end
local function guarded(F, name, P, dir, point, factor)
	local heavy = name == "heavy"
	F.body:take(TAKES[name] or name, dir, heavy and 0.6 or 0.25)
	F.body:push(dir, Keys.TAKE[TAKES[name] or name].way * 0.4, 0.13)
	F.body:blocked(name == "cross" or name == "hookR" or name == "bodyR")
	burst(point, dir, 5, 1)
	me.bounced = now + Rules.CHAIN.bounce
	tell("hit", F, name, "guard")
	local last = take(F, P.damage * factor * (heavy and Rules.FACTOR.guardHeavy or Rules.FACTOR.guard), P.poise * (heavy and 1 or Rules.FACTOR.guardPoise))
	if last then
		Duel.finish(F, "fists", "torso", point, dir, 0.35)
	elseif F.poise <= 0 then
		stumble(F)
	elseif not F.blow and random() < (me.sloppy and GUARD.answerWild or GUARD.answer) and F == token then -- he answers at once: that is what hammering costs
		F.want, F.quick, F.nextAt = ({ "jab", "one_two", "power", "body3" })[random(4)], true, now + 0.05
	end
end
local ANSWER = { jab = 1, cross = 1, hookL = 1, hookR = 1, heavy = 1.1, shove = 0.9, bodyL = 1, bodyR = 1 }
local function others(eye, reach, wide) -- somebody who is not in a fist fight: a man with a gun, one who has not noticed me
	local folder = workspace:FindFirstChild("Enemies")
	local best, far
	for _, m in ipairs(folder and folder:GetChildren() or {}) do
		local r, h = m:FindFirstChild("HumanoidRootPart"), m:FindFirstChildOfClass("Humanoid")
		if r and h and h.Health > 0 and not by[m] and not Grabbed.who(m) and not m:GetAttribute("Spare") and not m:GetAttribute("Dead") then
			local d = flat(r.Position - root.Position)
			if d.Magnitude < min(reach, far or 99) and abs(r.Position.Y - root.Position.Y) < 2.5 and angle(eye.LookVector, d) < wide and workspace:Raycast(eye.Position, r.Position + V3(0, 0.8, 0) - eye.Position, solid) == nil then
				best, far = m, d.Magnitude
			end
		end
	end
	return best
end
function Duel.near(eye) -- is there somebody I could hit? (the red button)
	return mine() and others(eye, 7, 50) or nil
end
function Duel.land(name, eye)
	local P = Rules.PUNCH[name]
	local wide = (name == "hookL" or name == "hookR") and Rules.AIM.hookAngle or Rules.AIM.angle
	local F, gap = Duel.target()
	me.head = me.head * 0.8 + (P.zone == "Head" and 0.2 or 0)
	local factor = (me.sloppy and (F and F.R.sloppy or Rules.FACTOR.sloppy) or 1) * (now < me.gassed and Rules.FACTOR.gassed or 1)
	if F and gap <= P.reach and angle(eye.LookVector, F.body.pos - root.Position) <= wide and abs(F.body.y + 3 - root.Position.Y) < 3 and sees(F) then
		if F.answer == nil then
			F.answer = decide(F, name)
		end
		local stops = F.answer
		local point = Duel.spot(name, eye, F)
		local dir = unit(flat(F.body.pos - root.Position))
		if now < me.counter or now < F.open and F.missed then
			factor *= Rules.FACTOR.counter
		end
		F.asked, F.answer = nil, nil
		if stops then
			sound("fight_block", point, 0.7)
			guarded(F, name, P, dir, point, factor)
			Duel.hold(Rules.STOP[name] * 0.5)
			return "guard", F, point
		end
		local heavy = name == "heavy"
		sound(P.zone == "Head" and "fight_high" or "fight_hit", point, ANSWER[name], heavy and 0.85 or 1)
		clean(F, name, P, dir, point, factor)
		Duel.hold(Rules.STOP[name] * (factor > 1.3 and 1.3 or 1))
		return "clean", F, point
	end
	local m = others(eye, P.reach + 0.3, wide + 8)
	if m then
		local r = m.HumanoidRootPart
		local dir = unit(flat(r.Position - root.Position))
		local part = m:FindFirstChild(P.zone == "Head" and "Head" or "Torso") or r
		local point = part.Position - dir * 0.55
		local behind = dir:Dot(r.CFrame.LookVector) > 0.3
		sound(P.zone == "Head" and "fight_high" or "fight_hit", point, ANSWER[name])
		burst(point, dir, 9, 3)
		Duel.hold(Rules.STOP[name])
		if m:GetAttribute("Man") then -- he fights with his hands: from now on he does. What this one was worth he feels at once
			local k = known[m] or {}
			k.owed = (k.owed or 0) + P.damage * factor * (behind and Rules.FACTOR.behind or Rules.FACTOR.talk)
			k.kind, k.dir, k.at = TAKES[name] or name, dir, now
			known[m] = k
			send("strike", m, 0, behind)
		else
			if GunHit.fist then
				GunHit.fist(m, part.Name, point, dir, name == "heavy" and 0.6 or 0.35, false)
			end
			send("strike", m, P.damage * factor * Rules.FACTOR.armed, behind)
		end
		return "clean", nil, point
	end
	local hit = workspace:Raycast(eye.Position, eye.LookVector * 3, solid)
	if hit then
		sound("fight_block", hit.Position, 0.6)
		burst(hit.Position, hit.Normal, 3, 2)
		if struck or RS:FindFirstChild("Struck") then
			struck = struck or RS.Struck
			struck:Fire(hit.Instance, "fist", hit.Position, eye.LookVector)
		end
		return "wall", nil, hit.Position
	end
	return "miss"
end
function Duel.strike(model, o) -- the knife in a fist fight: same guard, same body
	local F = by[model]
	if not F or F.gone or F.body.mode ~= "fight" then
		return "miss"
	end
	local dir = unit(flat(o.dir or F.body.pos - root.Position))
	local point = F.body.w.torso.Position - dir * 0.6
	if not open(F) and random() < GUARD[F.hands][1] * 0.6 then
		F.body:cover(true, 0.3)
		F.body:blocked(random() < 0.5)
		return "guard"
	end
	F.body:take(o.take or "cross", dir, 1)
	F.body:push(dir, 0.6, 0.13)
	F.stun = max(F.stun, now + 0.3)
	if take(F, o.damage or 30, o.poise or 30) then
		Duel.finish(F, o.how or "knife", "torso", point, dir, 0.35)
	end
	return "clean"
end

-- ===== his blow =====
local function parryTime()
	local d = Rules.DEFENCE.parry
	return game:GetService("UserInputService").TouchEnabled and d.touch or d.pc
end
local function crouched()
	return player:GetAttribute("Crouch") == true
end
local function hurts(F, amount, kind)
	if amount <= 0 then
		return
	end
	amount *= F.R.hard * F.M.damage * (1 - Rules.YOU.help.damage * F.help) * (#men > 1 and Rules.TWO.damage or 1)
	if health() - amount < 1 and not me.wind and Rules.SWITCH.SECOND then -- down, but not out. Once in a fight
		me.wind = true
		me.floor, me.stamina, me.gassed = now, Rules.YOU.windStamina, -9
		Duel.guard(false)
		send("floor")
		table.clear(owed)
		for _, x in ipairs(men) do
			stopBlow(x)
			x.want = nil
			x.nextAt = max(x.nextAt, now + Rules.YOU.windTime + 1.4)
		end
		tell("hitYou", F, kind, "floor")
		return true
	end
	table.insert(owed, { amount, now })
	send("hurt", F.model, amount, F.body.w.head.Position)
end
local HIS = { straight = { "fight_hit", 0.9 }, wide = { "fight_hit", 1 }, big = { "fight_hit", 1.2 }, body = { "fight_hit", 0.9 }, shove = { "cloth_grab", 1 } }
local function arrives(F, i, eye)
	local act = F.body.act
	local h = act.A.hits[i]
	local amount, kind, left = h[2], h[3], h[4] == "l"
	local K = Rules.KIND[kind]
	local fist = F.body.w[left and "la" or "ra"] * V3(0, -F.body.size, 0)
	F.blow.landed = true
	-- he aimed at the place where my eyes were a moment ago
	local meant = act.eye
	local off = eye.Position - meant
	local far = K.duck and off.Magnitude or flat(off).Magnitude
	local slipped = now - me.slipAt
	if K.slip and slipped >= S.from and slipped <= S.to then
		me.counter = now + Rules.DEFENCE.counter
		me.slips += 1
		tell("slip", F, act.name)
		return
	elseif far > (K.duck and Rules.CONTACT.miss or Rules.CONTACT.near) or (fist - act.points[i]).Magnitude > 1.1 or not sees(F) then
		tell("miss", F, act.name)
		return
	end
	F.missed = false
	local R = Rules.STAMINA
	if K.open then
		me.guardOff = now + K.open
	elseif me.guard and now - me.guardAt >= Rules.DEFENCE.raise * 0.5 and now >= me.guardOff then
		if K.parry and me.parryOK and now - me.guardAt <= parryTime() then
			me.counter = now + Rules.DEFENCE.counter
			me.stamina = min(R.full, me.stamina - R.parry)
			F.poise -= Rules.BALANCE.parried
			F.poiseAt = now
			F.body:thrown(left)
			F.body:push(F.body.pos - root.Position, 0.5, 0.12)
			stopBlow(F)
			F.stun, F.open, F.missed = now + Rules.DEFENCE.open, now + Rules.DEFENCE.open, true
			F.nextAt = F.stun + 0.3
			sound("fight_block", fist, 1.1, 1.12)
			burst(fist, F.body:ahead(), 7, 1)
			Duel.hold(0.05)
			tell("parry", F, act.name, left)
			if F.poise <= 0 then
				stumble(F)
			end
			return
		end
		me.stamina -= amount * R.blocked
		if kind == "big" then
			me.guardOff = now + Rules.HURT.big.guardOff
		end
		sound("fight_block", nil, kind == "big" and 1.3 or 1)
		Duel.hold(kind == "big" and 0.05 or kind == "wide" and 0.03 or 0.015)
		me.left = left
		tell("hitYou", F, kind, "guard")
		hurts(F, amount * K.through, kind)
		winded()
		return
	end
	-- it is through
	me.left = left
	local s = HIS[kind]
	sound(s[1], nil, s[2], kind == "big" and 0.88 or 1)
	me.hurt = now + (amount < 10 and 0.30 or amount < 16 and 0.45 or 0.80)
	me.rocked = now + Rules.HURT[kind].rocked
	me.chain = 0
	me.stamina = max(0, me.stamina - (Rules.HURT[kind].stamina or 0))
	Duel.hold(kind == "big" and 0.07 or kind == "wide" and 0.045 or kind == "straight" and 0.02 or 0.03)
	if kind == "shove" then -- away from him, and maybe into something
		me.shoved = { dir = F.body:ahead(), way = act.A.push or 3, t = 0, F = F }
	end
	local floor = hurts(F, amount, kind)
	if not floor then
		tell("hitYou", F, kind, "clean")
	end
end
local function shoved(dt) -- he pushed me: I fly back, a wall ends it
	local s = me.shoved
	local a = s.way * (exp(-s.t / 0.09) - exp(-(s.t + dt) / 0.09))
	s.t += dt
	local wall = Duel.shift(s.dir * a)
	if wall and s.t < 0.3 then
		local hit = Body.solid(root.Position - V3(0, 3, 0), s.dir * 1.2)
		local kind = hit and slamKind(hit.Instance) or "wall"
		me.shoved = nil
		me.hurt = max(me.hurt, now + Rules.SLAM_YOU.still)
		sound(SLAMS[kind][1], nil, 1)
		if hit then
			touched(hit.Instance, hit.Position, s.dir)
		end
		hurts(s.F, Rules.SLAM_YOU[kind] or 7, "wall")
		tell("hitYou", s.F, "wall", "clean")
	elseif s.t > 0.5 then
		me.shoved = nil
	end
end

-- ===== his head =====
local function choose(F) -- which blow comes next
	local likes = F.M.likes
	if me.guard and now - me.guardAt > Rules.TURTLE.after then
		likes = Rules.TURTLE.likes
	elseif me.low and now - me.low > Rules.LOW.after then
		likes = Rules.LOW.likes
	end
	local sum = 0
	for name, w in pairs(likes) do
		if Rules.ATTACK[name] then
			sum += w + ((me.sameSide or 0) >= Rules.READ.sameSide and (name == "swing3" or name == "uppercut") and Rules.READ.more or 0)
		end
	end
	local x = random() * sum
	for name, w in pairs(likes) do
		if Rules.ATTACK[name] then
			x -= w + ((me.sameSide or 0) >= Rules.READ.sameSide and (name == "swing3" or name == "uppercut") and Rules.READ.more or 0)
			if x <= 0 then
				return name
			end
		end
	end
	return "jab"
end
local function begins(F) -- the blow starts
	local name = F.want
	local A = Rules.ATTACK[name]
	local stretch = F.R.tell * (F.quick and GUARD.answerFast or 1) * (1 + Rules.YOU.help.tell * F.help)
	if F.slow then -- one of the first big ones of his life: announced longer
		F.slow = nil
		stretch *= Rules.FIRST.tell
	end
	local act = F.body:strike(name, stretch)
	F.blow = { name = name, tell = act.T[1], at = now }
	F.want, F.quick, F.missed = nil, nil, true
	F.breathAt = A.hits[1][3] ~= "straight" and act.T[1] - 0.25 or nil
	tell("tell", F, name, act.T[1])
end
local function ends(F) -- it is over: for a moment he is open
	local A = Rules.ATTACK[F.blow.name]
	F.open = now + A.open[F.missed and 1 or 2]
	F.nextAt = F.open + rnd(F.M.gap[1], F.M.gap[2])
	F.blow = nil
	if random() < Rules.BREAK.afterOwn then
		F.away = F.open + rnd(Rules.BREAK.afterOwnAway[1], Rules.BREAK.afterOwnAway[2])
		F.nextAt = max(F.nextAt, F.away + 0.1)
	end
	if #men > 1 and random() < 0.6 then -- the other one's turn
		token = nil
	end
end
local W = Rules.WALK
local function steer(F, first, eye)
	local B = F.body
	local to = flat(B.pos - root.Position)
	local gap = to.Magnitude
	local d = unit(to, B:ahead() * -1)
	if now < F.stun then
		if B.reel then -- a few steps back without order
			B:go(B.pos + d * 1.2 + V3(-d.Z, 0, d.X) * (0.7 * sin(now * 5)), 2.6)
		else
			B:go(nil)
		end
		return
	end
	local ring = F.M.ring
	if gap > W.chaseFrom and not (now < F.away) then -- you ran: he comes after you
		B:go(root.Position + d * 6, clamp((gap - 6) * 4, 5, W.chase))
		return
	elseif now - me.floor < Rules.YOU.windTime + 0.6 then -- you are on the ground: he stands there and waits. Nobody hits a man who lies
		B:go(gap < 4.4 and B.pos + d * 1.5 or nil, 2.4)
		return
	elseif not first then -- the second one: farther away, never beside his friend, always moving a little
		local a = men[1] == F and men[2] or men[1]
		local other = unit(flat(a.body.pos - root.Position))
		local side = other.X * d.Z - other.Z * d.X > 0 and 1 or -1
		local want = rad(Rules.TWO.apart + 5) * side
		local now_ = math.atan2(other.X * d.Z - other.Z * d.X, other:Dot(d))
		local turn = clamp(want - now_, -0.5, 0.5)
		if abs(now_) > rad(Rules.TWO.apart) and gap > ring and gap < ring + 3 then
			turn = 0
		end
		local c, s = cos(turn), sin(turn)
		local p = V3(d.X * c - d.Z * s, 0, d.X * s + d.Z * c)
		B:go(root.Position + p * (ring + Rules.TWO.back + 0.8), turn ~= 0 and 5 or 2.2)
		return
	elseif now < F.away then
		if gap < Rules.BREAK.gap - (F.slow and 0.8 or 0) then
			B:go(B.pos + d * 2 + V3(-d.Z, 0, d.X) * (F.side * 0.7), Rules.BREAK.speed)
		else
			B:go(nil)
		end
		return
	elseif F.want then
		B:go(root.Position + d * max(3.4, Rules.ATTACK[F.want].from - 0.7), 7)
		return
	end
	-- something hard close behind him: now a shove is worth it
	F.wallT = (F.wallT or 0) - F.dt
	if F.wallT <= 0 then
		F.wallT = 0.25
		local hit = Body.solid(B.pos + V3(0, B.y, 0), d * 3.4)
		F.wall = gap < 5 and hit ~= nil and hit.Distance < 3
		if F.wall then
			tell("wall", F)
		end
	end
	-- a few steps, then he stands and looks, then the next few
	if now > F.walkAt then
		F.walks = not F.walks
		local w = F.walks and W.go or W.stand
		F.walkAt = now + rnd(w[1], w[2])
		if F.walks and random() < W.turnBack then
			F.side = -F.side
		end
	end
	if abs(gap - ring) > 1.3 then
		B:go(root.Position + d * ring + V3(-d.Z, 0, d.X) * (F.side * 0.8), gap > ring and 5 or 3.2)
	elseif F.walks then
		local c, s = cos(0.32 * F.side), sin(0.32 * F.side)
		B:go(root.Position + V3(d.X * c - d.Z * s, 0, d.X * s + d.Z * c) * ring, F.R.circle)
	else
		B:go(nil)
	end
end
local function think(F, eye)
	local B = F.body
	if B.mode ~= "fight" then
		if B.mode == "lies" then -- he went down once: a moment, then he gets up, and now he means it
			F.upAt = F.upAt or now + rnd(Rules.DOWN.rest[1], Rules.DOWN.rest[2]) + (F.empty and 0.6 or 0) -- (I have his gun: time to see it)
			if now >= F.upAt then
				F.upAt = nil
				sound("cloth_grab", B.w.torso.Position, 0.5)
				B:rise(root.Position)
			end
		end
		F.stun, F.rising = 0, true
		return
	elseif F.rising then
		F.rising = nil
		F.poise = F.R.poise
		F.nextAt, F.away, F.open = now + 0.35, now, now
		tell("up", F)
	end
	-- my guard question: he answers it a moment after my fist started
	if F.asked and now >= F.askedAt and F.answer == nil then
		F.answer = decide(F, F.asked)
		if now - F.askedAt > 0.5 then
			F.asked, F.answer = nil, nil
		end
	end
	if now - F.poiseAt > Rules.BALANCE.wait then
		F.poise = min(F.R.poise, F.poise + Rules.BALANCE.back * F.dt)
	end
	B.tired = clamp((F.life / F.R.life < 0.5 and 0.7 or 0.2) + (now < F.stun and 0.3 or 0), 0, 1)
	-- his hands: open, high, low
	if now > F.handsAt then
		local g = F.M.guard
		local o, h, l = g[1], g[2] * (0.5 + me.head), g[3] * (0.5 + 1.6 * (1 - me.head))
		local x = random() * (o + h + l)
		F.hands = x < o and "open" or x < o + h and "high" or "low"
		F.handsAt = now + rnd(GUARD.change[1], GUARD.change[2])
		B:hands(F.hands)
	end
	local gap = gapTo(F)
	local quiet = player:GetAttribute("Down") or player:GetAttribute("Safe") or not (Control.free("act") or Control.owner("act") == "pickup") or now - me.floor < Rules.YOU.windTime + 1.2
	-- a blow is on its way
	if F.blow then
		local act = B.act
		if quiet and act and not act.off and act.t < act.T[1] then
			stopBlow(F)
		elseif not act or act.off then
			F.blow = nil
		else
			local kind = act.A.hits[act.i][3]
			local K, C = Rules.KIND[kind], Rules.CONTACT
			local low = kind == "body" or kind == "shove"
			B:aim(eye.Position, me.guard and now >= me.guardOff and C.guard or low and C.belly or C.face, low and (kind == "shove" and 1.35 or C.bellyDown) or C.faceDown, K.commit < 0.2 and K.commit or 0.14, K.commit)
			if F.breathAt and act.t >= F.breathAt then -- he draws breath for a big one: one can hear it coming
				F.breathAt = nil
				sound("breath", B.parts.head, 0.8)
			end
			if act.t > act.T[#act.T] + 0.12 then
				ends(F)
			end
		end
	end
	local first = token == F
	-- the one with the pistol goes for it: beaten far enough, it takes too long, I stay away, or I have a knife
	if F.R.how == "pistol" and not F.reached and Rules.SWITCH.STRUGGLE then
		F.farFor = gap > Rules.PISTOL.far and (F.farFor or 0) + F.dt or 0
		if (F.reach or now - F.since > Rules.PISTOL.after or F.farFor > Rules.PISTOL.farFor or now - F.since > 0.8 and player:GetAttribute("MainWord") == "KNIFE") and not F.blow and now >= F.stun and not quiet then
			F.reached, F.reach, F.want = true, nil, nil
			local D = disarm()
			if D and D.begin(F, Duel) then
				return
			end
		end
	end
	steer(F, first, eye)
	if F.blow or now < F.stun or now < F.open or quiet then
		return
	elseif first and now >= F.nextAt and now >= F.away then
		if not F.want then
			F.want, F.wantAt = table.remove(F.first, 1) or choose(F), now
			if F.want == "haymaker" and F.R.teaches and me.slips == 0 and Duel.bigs < Rules.FIRST.times then -- the player does not know it yet: he steps back first, meanwhile the words stand there
				Duel.bigs += 1
				F.slow = true
				F.away, F.nextAt, F.wantAt = now + Rules.FIRST.away, now + Rules.FIRST.away, now + Rules.FIRST.away
				tell("hint", F, "slip")
				return
			end
		end
		-- nobody hits me out of nowhere: he comes into my picture first, or the other one has his turn
		if angle(eye.LookVector, B.pos - root.Position) > Rules.TWO.seen then
			F.unseen = (F.unseen or 0) + F.dt
			if #men > 1 and F.unseen > 0.4 then
				token, F.want, F.unseen = nil, nil, 0
				F.nextAt = now + 0.6
				return
			elseif F.unseen < Rules.TWO.behind then
				return
			end
		end
		F.unseen = 0
		if gap <= Rules.ATTACK[F.want].from and sees(F) then
			begins(F)
		elseif now - (F.wantAt or now) > 1.6 then -- he can not get there: something else
			F.want, F.nextAt = nil, now + 0.2
		end
	end
end

-- ===== one comes, one goes =====
local function add(model)
	if by[model] or not model.Parent or model:GetAttribute("Dead") or model:GetAttribute("Duel") ~= true then
		return
	end
	local body = Body.new(model)
	if not body or not Grabbed.take(model, "duel") then
		return
	end
	local R = Rules.MAN[model:GetAttribute("Man") or ""] or Rules.MAN.brawler
	local k = known[model]
	known[model] = nil
	local life = k and k.life or R.life
	if k and k.life then
		life = min(R.life, life + max(0, now - k.at - 60) * 5)
	end
	local F = { model = model, body = body, R = R, life = life, poise = R.poise, poiseAt = -9, stun = -9, open = -9, away = -9, nextAt = now + W.start, handsAt = 0, hands = "open", walkAt = 0, walks = false, side = random() < 0.5 and 1 or -1,
		clean = {}, first = (k and k.life) and {} or table.clone(R.first or {}), told = {}, since = now, fell = k and k.fell, reached = k and k.reached, empty = k and k.empty, help = min(Rules.YOU.help.most, workspace:GetAttribute("Falls") or 0), dt = 0, missed = true }
	if #men == 0 then
		me.stamina, me.wind, me.gassed, me.hurt, me.head, me.sameSide = Rules.STAMINA.full, false, -9, -9, 0.5, 0
	end
	table.insert(men, F)
	by[model] = F
	mood(F, row(F))
	tell("start", F)
	if k and k.owed and now - k.at < 1.5 then -- I hit him first
		body:take(k.kind, k.dir, 1)
		body:push(k.dir, Keys.TAKE[k.kind].way, 0.13)
		F.stun = now + 0.5
		F.nextAt = now + 1
		take(F, k.owed, 30)
	end
end
local function watch(model)
	if not model:IsA("Model") then
		return
	end
	model:GetAttributeChangedSignal("Duel"):Connect(function()
		if model:GetAttribute("Duel") then
			filter()
			add(model)
		elseif by[model] then -- the server took him back: a takedown, the end of the mission
			release(by[model])
		end
	end)
	if model:GetAttribute("Duel") then
		add(model)
	end
end
task.spawn(function()
	local folder = workspace:WaitForChild("Enemies", 1e6)
	if folder then
		folder.ChildAdded:Connect(watch)
		for _, m in ipairs(folder:GetChildren()) do
			watch(m)
		end
	end
	Clip.warm() -- the recorded moves are unpacked long before somebody needs them, one per frame
end)
function Duel.leave(model)
	if by[model] then
		release(by[model])
	end
end
function Duel.of(model)
	return by[model]
end
function Duel.bodies() -- the ones who lie there and are still drawn here
	return bodies
end
function Duel.clear() -- a new start of the mission: nobody lies here any more, nobody remembers
	for i = #men, 1, -1 do
		release(men[i])
	end
	table.clear(bodies)
	table.clear(known)
	me.wind, me.shoved, hold = false, nil, nil
end
player.CharacterAdded:Connect(function()
	table.clear(owed)
	seen = nil
	me.shoved, me.wind, me.guard = nil, false, false
	task.defer(filter)
end)
GunHit.Felt:Connect(function(model, part, point, dir, power, kills)
	local short = part == "Head" and "head" or part == "Torso" and "torso" or part == "Right Arm" and "ra" or part == "Left Arm" and "la" or part == "Right Leg" and "rl" or part == "Left Leg" and "ll" or "torso"
	local F = by[model]
	if F and kills and not F.gone then -- a bullet ends it, also in the middle of a blow
		F.gone = true
		stopBlow(F)
		look(F, "shut")
		F.body:fall(short, point, dir, power)
		tell("over", F, "shot")
		lies(F)
		F.body.breathes = nil
	elseif F and not F.gone and F.body.mode == "fight" then
		F.body:take(part == "Head" and "heavy" or "cross", dir, part == "Head" and 0.6 or 0.9)
		F.stun = max(F.stun, now + 0.35)
	elseif not F then
		for _, b in ipairs(bodies) do
			if b.model == model then
				b.body:shot(short, point, dir, power)
				b.body.breathes = nil
			end
		end
	end
end)

-- ===== every frame =====
local sent, number, looked = 0, 0, 0
function Duel.step(dt, eye)
	if not mine() then
		return 0
	end
	if #men == 0 and #bodies == 0 then
		now += dt
		me.stamina = min(Rules.STAMINA.full, me.stamina + Rules.STAMINA.back * dt)
		return dt
	end
	if dt > 0.25 or Control.still() then -- the app was away, or the pause: that time never happened
		return 0
	end
	local real = dt
	dt = flow(dt)
	now += dt
	looked += real
	if looked > 1 then
		looked = 0
		filter()
	end
	-- my breath
	local R = Rules.STAMINA
	if me.guard then
		me.stamina = max(0, me.stamina - R.guard * dt)
		winded()
	elseif now - me.last > R.wait and now >= me.gassed then
		me.stamina = min(R.full, me.stamina + R.back * dt)
	elseif now < me.gassed then
		me.stamina = R.full * 0.35 * (1 - (me.gassed - now) / R.gassed)
	end
	me.low = crouched() and (me.low or now) or nil
	if me.shoved then
		shoved(dt)
	end
	-- whose turn is it
	if token and (token.gone or token.body.mode ~= "fight" or not by[token.model]) then
		token = nil
	end
	if #men > 1 and token and now < token.stun and now - (token.waits or now) > Rules.TWO.wait then
		token = nil
	end
	if not token then
		for _, F in ipairs(men) do
			if F.body.mode == "fight" and now >= F.stun and not F.gone then
				local look = angle(eye.LookVector, F.body.pos - root.Position)
				F.turnOf = gapTo(F) + (look > Rules.TWO.seen and 12 or 0) -- the nearest one in my picture
				if not token or F.turnOf < token.turnOf then
					token = F
				end
			end
		end
		if token then
			token.nextAt = max(token.nextAt, now + 0.35)
		end
	end
	for i = #men, 1, -1 do
		local F = men[i]
		F.dt = dt
		F.waits = now < F.stun and (F.waits or now) or nil
		if not F.model.Parent then
			release(F)
		elseif F.held then -- both hands on his gun (Disarm)
			F.held(dt, eye)
		else
			think(F, eye)
			if F.slamAt and now >= F.slamAt then
				slams(F)
			end
			if by[F.model] then
				F.body:step(dt, eye.Position)
				if F.body.eyes == nil and F.look == "shut" then
					look(F, F.mood == "angry" and "narrow" or "open")
				elseif F.body.eyes and F.look ~= "shut" then
					look(F, "shut")
				end
				if F.body.landed and F.blow then
					arrives(F, F.body.landed, eye)
				end
				-- no head comes closer to my eyes than this: he gives way, or I do when he has a wall behind him
				if F.body.mode == "rises" then -- I step back while he gets up
					local d = flat(root.Position - F.body.stands)
					if d.Magnitude < 3.6 then
						Duel.shift(unit(d, flat(root.Position - F.body.pos)) * min(3.6 - d.Magnitude, 5 * dt))
					end
				elseif F.body.mode == "fight" then
					local d = flat(F.body.w.head.Position - eye.Position)
					local near = Rules.NEAR - d.Magnitude
					if near > 0 then
						local way = unit(d, F.body:ahead() * -1)
						local step = min(near, 11 * dt)
						if F.body:move(way * step) and not me.shoved then
							Duel.shift(way * -step)
						end
					end
				end
			end
			-- you are gone: his brain looks for you again
			if by[F.model] and not F.blow and F.body.mode == "fight" then
				local line = gapTo(F) < 6 or sees(F)
				F.blind = line and gapTo(F) < 26 and 0 or (F.blind or 0) + dt
				if F.blind > 2.5 then
					send("lost", F.model, F.body.hrp.CFrame)
					tell("over", F, "lost")
					release(F)
				end
			end
		end
	end
	for i = #bodies, 1, -1 do
		local b = bodies[i]
		if not b.model.Parent then
			table.remove(bodies, i)
		elseif b.body.mode == "falls" or (b.body.w.torso.Position - eye.Position).Magnitude < 70 then
			local f = b.body:down(dt)
			if f and not b.thud and f.landed then -- his body on the ground, together with the picture
				b.thud = true
				sound("fight_fall", b.body.w.torso.Position, 1)
			end
		end
	end
	-- the server has to know where he stands: twice a second
	sent += real
	if sent > 0.5 then
		sent = 0
		local r = RS:FindFirstChild("FistPlace")
		if r then
			for _, F in ipairs(men) do
				number += 1
				r:FireServer(F.model, number, CF(F.body.pos.X, F.body.y + 3, F.body.pos.Z) * CFrame.Angles(0, F.body.yaw, 0))
			end
		end
	end
	return dt
end

return Duel
