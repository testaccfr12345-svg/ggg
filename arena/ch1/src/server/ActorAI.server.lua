-- THE HIT: the brain of everybody who carries no gun in his hand (server). He writes what he does as attributes (bible 5), PeopleAnim draws it.
-- Kinds for data.men (EnemyHub):
--   Street   has his own business (data.loops[WHO]), sees and hears you (Senses), talks before he fights, fights with fists (FistServer takes over at Duel), runs away, calls friends. How he is: Temper
--   Actor    a person of the story: does what the director says, nothing can hurt him (attribute Spare). Between two orders he lives: looks at who speaks, now and then at you, ducks when somebody shoots
--   Crowd    one entry = all people of a square (module Crowd)
-- Orders, Hub.order(WHO, what, where, more). where = mark (part or name), WHO, "you", Vector3. An order that makes no sense now does nothing
--   walk mark, speed | { speed, gait, lead = studs (he waits for you), act, face = false }     sit mark, pose     stand     place mark, pose (at once)     stop     loop
--   look at | false (nobody) | "free" (as he likes)     turn at     act name, seconds | { len, hold, look, mood }     pose name     hold name     mood name     hum true | false
--   ride car, seat | { seat, pose } (sits in a vehicle; out again with place)
--   follow "you" | WHO, { near, side, speed }     beside WHO, { side = 1 right -1 left, gap }     leave mark, speed (walks there and is gone)     escape Run1, { speed, near }
--   Street only: phone mark · story mark · run mark (hunts, comes there first) · attack · flee mark · calm
-- Answers: Hub.reached(model, mark) for walk, sit, leave, flee, story and every mark of an escape. The mark of an escape: attributes By = run jump vault slide balance drop, High, Stumble, Wait, Stop = seconds (he does Act there with Hold in his hand, on_phone if it says nothing, until you are close)
-- data.cues[line id] or Temper.cues: what his body does when he says this line
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Hub = require(SSS:WaitForChild("EnemyHub"))
local Senses = require(SSS:WaitForChild("Senses"))
local Stealth = require(SSS:WaitForChild("Stealth"))
local Walker = require(SSS:WaitForChild("Walker"))
local Acting = require(SSS:WaitForChild("Acting"))
local Temper = require(SSS:WaitForChild("Temper"))
local Crowd = require(SSS:WaitForChild("Crowd"))
local Places = require(RS:WaitForChild("Places"))
local Lines = require(RS:WaitForChild("Lines"))
local Drive = require(RS:WaitForChild("Drive"))

local now = Hub.now
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local BASE, place, name, trait, point = Acting.BASE, Acting.place, Acting.name, Acting.trait, Acting.point
local begin, pause, later, await = Acting.begin, Acting.pause, Acting.later, Acting.await
local set, act, pose, look, gait = Acting.set, Acting.act, Acting.pose, Acting.look, Acting.gait
local turnTo, step, rise, travel, seat = Acting.turnTo, Acting.step, Acting.rise, Acting.travel, Acting.seat
local people = {} -- a row, made new when somebody comes or goes: nobody changes it while the clock goes through it
local of = {} -- model -> me

local function rnd(a, b)
	return a + math.random() * ((b or a) - a)
end
local function flat(a, b)
	return ((a - b) * FLAT).Magnitude
end
local function pick(t)
	return t and t[math.random(#t)]
end
local function within(list, at) -- is this place in one of these boxes
	for _, b in list or {} do
		if type(b) == "string" then
			for _, one in Places.boxes()[b] or {} do
				if Places.inside(one, at) then
					return true
				end
			end
		elseif at.X > b[1] and at.X < b[2] and at.Z > b[3] and at.Z < b[4] and at.Y > (b[5] or -1e4) and at.Y < (b[6] or 1e4) then
			return true
		end
	end
	return false
end
local function other(who)
	for _, o in people do
		if o.who == who and o.model.Parent then
			return o
		end
	end
	return nil
end

-- ===== what he says
local function say(me, what, always) -- a line id, or several to choose from. Small remarks: never two within 4 seconds
	local id = type(what) == "table" and pick(what) or what
	if not id or not always and now() < me.quiet then
		return 0
	end
	local l = Lines.get(id)
	local stay = l and l.stay or 1.6
	me.quiet, me.speaks = now() + stay + 4, now() + stay
	me.model:SetAttribute("Talk", id)
	me.model:SetAttribute("TalkAt", now())
	Hub.say(me.model, id)
	return stay
end
local function shout(me, group, always) -- his own words for this, or one of the shouts everybody has
	local own = me.sheet.say and me.sheet.say[group]
	if own then
		return say(me, own, always)
	elseif always or now() > me.quiet then
		me.quiet = now() + 4
		me.model:SetAttribute("BarkGroup", group)
		me.model:SetAttribute("BarkAt", now())
		return 1.4
	end
	return 0
end
local function state(me, s)
	if me.state ~= s then
		me.state, me.stateAt = s, now()
		if s ~= "calm" then -- nobody hums any more
			set(me, "Hum", nil)
			me.C.ear = nil
		end
		me.model:SetAttribute("State", s)
		Hub.state(me.model, s)
	end
end

-- ===== things in his hands that stay in the world
local function box(cf, v)
	local things = RS:FindFirstChild("Things")
	local from = things and (things:FindFirstChild("Box") or things:FindFirstChild("CardboardBox"))
	local b
	if from then
		b = from:Clone()
		b:PivotTo(cf)
	else
		b = Instance.new("Part")
		b.Size, b.Material, b.Color, b.CFrame = Vector3.new(1.62, 1.25, 1.35), Enum.Material.Cardboard, Color3.fromRGB(150, 116, 78), cf
	end
	b.Name = "Box"
	for _, p in b:IsA("BasePart") and { b } or b:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = v == nil
			p.AssemblyLinearVelocity = v or Vector3.zero
		end
	end
	local loose = workspace:FindFirstChild("Loose")
	if not loose then
		loose = Instance.new("Folder")
		loose.Name, loose.Parent = "Loose", workspace
	end
	b.Parent = loose
end
local function empty(me, falls) -- his hands are free now. falls = he lets go of it
	if me.box then
		me.box = false
		if falls then
			box(me.hrp.CFrame * CFrame.new(0, -0.3, -1.4), me.hrp.CFrame.LookVector * 2)
			me.deaf = now() + 0.5 -- that was himself
			Hub.noise(me.hrp.Position, 26)
		end
	end
	me.call = false
	set(me, "Hold", "none")
end

local function back(me, studs, seconds) -- one step back, when there is room
	local w = me.walk
	if not me.seat and not w.mode and not w.fixed and w.speed < 0.1 then
		local cf = CFrame.new(me.hrp.Position - UP * 3) * CFrame.Angles(0, w.yaw, 0) * CFrame.new(0, 0, studs)
		local y = Walker.floor(cf.Position)
		if y and math.abs(y - cf.Position.Y) < 0.3 and Senses.room(cf.Position + UP * 3) and Senses.clear(me.hrp.Position, cf.Position + UP * 3) then
			w:glide(cf, seconds)
		end
	end
end

-- ===== his own business
local function idle(me, seconds, what) -- so long, with the small things he does meanwhile
	local stop = now() + seconds
	local list = me.sheet.fidget and me.sheet.fidget[what]
	while now() < stop do
		local f = pick(list)
		if not f then
			pause(me, stop - now())
			break
		end
		pause(me, math.min(rnd(f[3], f[4]), math.max(0, stop - now())))
		if now() < stop - f[2] then
			act(me, f[1], f[2])
			pause(me, f[2])
		end
	end
end
local DO = {}
function DO.sit(me, e, seconds)
	local cf = place(e.mark)
	seat(me, e.mark, e.pose or me.sheet.sit, me.fresh and cf and flat(cf.Position, me.hrp.Position) < 1.5) -- born on his chair
	idle(me, seconds, "sit")
end
function DO.bang(me, e)
	travel(me, e.mark, { speed = me.stroll })
	act(me, "bang", 1.2)
	pause(me, 0.35)
	say(me, e.line, true)
	pause(me, 0.85)
end
function DO.draw(me, e, seconds)
	travel(me, e.mark, { speed = me.stroll })
	pose(me, "stand")
	local at = seconds * rnd(0.2, 0.6)
	idle(me, at, "draw")
	act(me, "draw", 3.4)
	idle(me, seconds - at, "draw")
end
function DO.prices(me, e, seconds)
	travel(me, e.mark, { speed = me.stroll })
	pose(me, "work_bench")
	local stop = now() + seconds
	while now() + 2.6 <= stop + 0.5 do
		act(me, "prices", 2.6)
		pause(me, 2.8)
	end
	pause(me, math.max(0, stop - now()))
	pose(me, "stand")
end
local function hark(me) -- the hum breaks off, he stands still and listens: whoever takes a step now is heard
	local H = me.sheet.hum
	set(me, "Hum", nil)
	pose(me, "stand")
	me.C.ear = 2
	pause(me, H[3])
	me.C.ear = nil
	pose(me, "sweep")
	me.harkAt = now() + rnd(H[1], H[2])
end
function DO.shovel(me, e) -- a few strokes, then the next place
	travel(me, e.mark, { speed = me.stroll })
	pose(me, "sweep")
	set(me, "Hold", "shovel")
	local hums = me.sheet.hum
	me.harkAt = me.harkAt or hums and now() + rnd(hums[1], hums[2])
	for _ = 1, e.times or 4 do
		if hums then
			if now() > me.harkAt then
				hark(me)
			end
			set(me, "Hum", true)
		end
		pause(me, rnd(2.4, 3))
	end
	pose(me, "stand")
end
function DO.carry(me, e, seconds)
	local c = me.sheet.carry or {}
	local drop = c.drop and place(c.drop)
	me.boxes = me.boxes or 0
	if drop and me.boxes < (c.most or 4) then
		act(me, "take", 0.8)
		pause(me, 0.35)
		me.box = true
		set(me, "Hold", "box")
		pose(me, "carry_box")
		pause(me, 0.45)
		travel(me, c.drop, { speed = 2.8 })
		act(me, "put", 0.8)
		pause(me, 0.35)
		empty(me)
		pose(me, "stand")
		local n = me.boxes -- two beside each other, two on top
		box(drop * CFrame.new(n % 2 == 0 and 0 or 1.5, 0.63 + (n > 1 and 1.26 or 0), -1.35) * CFrame.Angles(0, math.rad(rnd(-5, 5)), 0))
		me.boxes += 1
		pause(me, 0.45)
	end
	travel(me, e.mark, { speed = me.stroll })
	pause(me, seconds)
end
function DO.search(me, e, seconds) -- looks around there
	travel(me, e.mark, { speed = e.speed or me.C.walk })
	local cf = place(e.mark) or me.hrp.CFrame
	local stop = now() + seconds
	while now() < stop do
		look(me, (cf * CFrame.Angles(0, math.rad(rnd(-60, 60)), 0) * CFrame.new(0, 3, -20)).Position)
		pause(me, math.min(rnd(0.8, 1.6), math.max(0.05, stop - now())))
	end
	look(me, nil)
end
local function any(me, e, seconds) -- every base pose or act by its name
	travel(me, e.mark, { speed = e.speed or me.stroll })
	local what = e["do"]
	if BASE[what] or not e.len and seconds > 4 then
		pose(me, what)
		if e.hold then
			set(me, "Hold", e.hold)
		end
		idle(me, seconds, what)
		if e.hold then
			set(me, "Hold", "none")
		end
		pose(me, "stand")
	else
		act(me, what, e.len or seconds, e.hold)
		pause(me, seconds)
	end
end
local function loop(me)
	local list = Senses.loop(me.who)
	if not list or #list == 0 then -- no business of his own: he stands where he was born
		travel(me, me.born, { speed = me.stroll })
		pose(me, me.man.pose or "stand")
		return
	end
	while true do
		for _, e in list do
			local what = e["do"]
			local seconds = rnd(e.from or 4, e.to or e.from or 8)
			if e.line and what ~= "bang" then
				later(me, rnd(0.4, 1), function()
					if me.state == "calm" then
						say(me, e.line)
					end
				end)
			end
			(DO[what] or any)(me, e, seconds)
			me.fresh = false
		end
		pause(me, 0.1)
	end
end

local function own(me) -- back to what he did before somebody disturbed him
	local b = me.base
	if b then
		begin(me, b[1], b[2], table.unpack(b, 3))
	end
end
local function calm(me)
	me.aware, me.heardAt = 0, -100
	set(me, "Aim", nil)
	look(me, nil)
	set(me, "Mood", me.mood)
	if me.model:GetAttribute("Pose") ~= "carry_box" and not me.seat then
		pose(me, "stand")
	end
	state(me, "calm")
	own(me)
end

-- ===== something is wrong
local fight, search, warned, curious, flee
local function friends(me, at) -- those of his group hear him
	local far = me.sheet.call or 0
	if far <= 0 or me.called then
		return
	end
	me.called = true
	me.deaf = now() + 0.5
	Hub.noise(me.hrp.Position, far) -- men with guns come and look, too
	for _, o in people do
		if o ~= me and o.street and o.alive and not o.held and not o.over and (o.state == "calm" or o.state == "curious") and o.group == me.group and (o.hrp.Position - me.hrp.Position).Magnitude < far * 1.5 then
			later(o, rnd(0.4, 1), function()
				if o.state == "calm" or o.state == "curious" then
					o.lastKnown = at
					begin(o, "search", search, at, true)
				end
			end)
		end
	end
end
local function sees(me) -- he knows about you now
	Stealth.tell("noticed:" .. me.who)
	if me.sheet.fight == false then
		begin(me, "flee", flee)
	elseif me.sheet.warn and not me.angry then
		begin(me, "warn", warned)
	else
		begin(me, "fight", fight)
	end
end

function curious(me, at, why) -- why = "half" (steps, something moved there), "noise", "light"
	state(me, "curious")
	empty(me, true)
	local since = now()
	me.newsAt = since
	pause(me, 0.12)
	look(me, at)
	if why == "half" then
		local late = me.sheet.late
		if late then -- he thinks it is somebody else and does not turn yet
			look(me, nil)
			if not me.visible then
				shout(me, "half")
				pause(me, late)
			end
			look(me, me.lastKnown or at)
		end
		rise(me)
		pause(me, 0.3)
		turnTo(me, me.lastKnown or at)
		if not late then
			shout(me, me.sheet.say and me.sheet.say.half and "half" or "suspicious")
		end
		-- three seconds without anything new, and it was nothing
		while now() - me.newsAt < 3 do
			look(me, me.lastKnown or at)
			if me.aware >= 1 and not me.visible and now() - since > 1.2 then -- he is sure that somebody is there: he goes and looks
				why = "go"
				at = me.lastKnown or at
				break
			end
			pause(me, 0.1)
		end
	else
		pause(me, 1)
		rise(me)
		turnTo(me, at)
		shout(me, why)
	end
	if why ~= "half" then
		local keep = me.sheet.keep
		local way = (me.hrp.Position - at) * FLAT
		local goal = at + (way.Magnitude > 0.1 and way.Unit or Vector3.zAxis) * 5
		if keep and type(keep[1]) == "number" then
			goal = Vector3.new(math.clamp(goal.X, keep[1] + 2, keep[2] - 2), goal.Y, math.clamp(goal.Z, keep[3], keep[4]))
		end
		goal = way.Magnitude > 7 and Walker.free(goal, me.hrp.Position)
		if goal then
			step(me, goal, { speed = me.C.walk, most = 90 })
		end
		for i = 1, 3 do
			look(me, (CFrame.new(me.hrp.Position, Vector3.new(at.X, me.hrp.Position.Y, at.Z)) * CFrame.Angles(0, math.rad(({ -45, 40, 0 })[i]), 0) * CFrame.new(0, 1, -16)).Position)
			pause(me, 1)
		end
		shout(me, me.sheet.say and me.sheet.say.nothing and "nothing" or "calm")
		pause(me, 0.4)
	end
	calm(me)
end

function warned(me)
	local W = me.sheet.warn
	state(me, "warn")
	empty(me, true)
	look(me, "you")
	rise(me, true)
	pose(me, "stand")
	local y = Senses.you()
	if y then
		turnTo(me, y.at, true)
	end
	local talk, i, nextAt, wait, gone = W.talk, 1, now() + 0.15, W.patience, 0
	while true do
		pause(me, 0.1)
		y = Senses.you()
		local gap = y and flat(y.at, me.hrp.Position) or 1e3
		local quiet = now() >= me.speaks
		gone = (me.visible or y and gap < 6) and 0 or gone + 0.1
		if y and gap < W.near and math.abs(y.at.Y - me.hrp.Position.Y) < 3 and Senses.clear(Senses.eye(me), y.chest) or wait and wait <= 0 then
			say(me, W.last, true)
			begin(me, "fight", fight)
		elseif gone > W.gone or y and within(me.sheet.ignore, y.at) then
			if W.bye then
				say(me, W.bye, true)
			end
			if W.after then -- he looks after you. The talk is over: whoever waits for the state warn stops here
				state(me, "curious")
				look(me, me.lastKnown)
				pause(me, W.after)
			end
			me.wary *= W.eager or 1
			calm(me)
		elseif talk and quiet and now() >= nextAt then
			local l = talk[i]
			if l then
				i += 1
				if not (l.beyond and gap <= l.beyond) then
					nextAt = now() + say(me, l[1], true) + (l.pause or 0.5)
				end
			elseif wait and (not W.ground or y and within({ W.ground }, y.at)) then
				wait -= 0.1
			end
		end
	end
end

local function held(me, on) -- he can not be pushed by you while somebody else moves him
	for _, n in { "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg", "HumanoidRootPart" } do
		local p = me.model:FindFirstChild(n)
		if p and me.walk.was then -- he is in the air: it counts when he lands
			me.walk.was[n] = on and "Held" or Walker.GROUP
		elseif p then
			p.CollisionGroup = on and "Held" or Walker.GROUP
		end
	end
end
local function duel(me, began) -- fists: from here on FistServer and the client have him. began = your fist met him before he came to you, they have him already
	local w = me.walk
	local at = me.seat and me.seat.front or (w.mode == "glide" or w.mode == "leap" or w.mode == "line") and CFrame.new(w.to - UP * 3) * CFrame.Angles(0, w.yaw, 0)
	me.duel, me.job, me.doing = true, nil, nil
	table.clear(me.soon)
	if at then -- he sat there or was just getting up: he stands in front of it now
		w:put(at)
		me.seat = nil
		set(me, "Seat", nil)
	end
	w:stop()
	w.speed = 0
	me.hum:Move(Vector3.zero)
	me.hrp.Anchored = true
	held(me, true)
	set(me, "NoGrab", true)
	if began then
		empty(me, true)
		look(me, "you")
		pose(me, "stand")
		set(me, "Mood", "angry")
		me.state, me.stateAt, me.angry = "combat", now(), true
		friends(me, me.hrp.Position)
	else
		me.model:SetAttribute("Duel", true)
	end
end
function fight(me)
	state(me, "combat")
	empty(me, true)
	set(me, "Mood", "angry")
	look(me, "you")
	me.angry = true
	friends(me, me.lastKnown or me.hrp.Position)
	rise(me, true)
	pose(me, "stand")
	local lost, sent, goal, jam = now(), -9, nil, -9 -- jam: there was no way to you
	while true do
		local y = Senses.you()
		local here = me.hrp.Position
		if me.visible or me.hearing then
			lost = now()
		end
		if y and flat(y.at, here) < (me.sheet.gap or 8) and math.abs(y.at.Y - here.Y) < 2.5 and Senses.clear(here + UP, y.chest) then
			duel(me)
			coroutine.yield()
		elseif now() - lost > 6 or not y then
			begin(me, "search", search, me.lastKnown or here)
		end
		-- after him. A new way only when he is somewhere else
		local at = (me.visible and y.at or me.lastKnown or y.at) - UP * 3
		if now() - jam > 1.5 and (not goal or (at - goal).Magnitude > 2.5 and now() - sent > 0.35 or not me.walk.mode and now() - sent > 1) then
			goal, sent = at, now()
			gait(me, me.C.run)
			me.moving, me.moveGoal = true, at
			me.walk:go(at, { speed = me.C.run, through = true, slack = 2, done = function(ok)
				jam = ok and jam or now()
			end })
		end
		pause(me, 0.1)
	end
end

function search(me, at, alarmed) -- walks the places near the last one and looks
	state(me, "search")
	empty(me, true)
	set(me, "Mood", me.mood)
	me.aware = 0
	me.angry = true
	rise(me, true)
	pose(me, "stand")
	if alarmed then
		friends(me, at)
	end
	local stop = now() + me.sheet.search
	local base = Walker.floor(at) and Vector3.new(at.X, Walker.floor(at), at.Z) or me.hrp.Position - UP * 3
	look(me, base + UP * 4)
	shout(me, "lost")
	step(me, base, { speed = alarmed and me.C.run or me.C.walk, slack = 3, most = 200 })
	while now() < stop do
		local a = rnd(0, 6.28)
		local goal = base + Vector3.new(math.cos(a), 0, math.sin(a)) * rnd(6, 14)
		local y = Walker.floor(goal)
		if y and math.abs(y - base.Y) < 1.5 and Senses.room(Vector3.new(goal.X, y + 3, goal.Z)) then
			step(me, Vector3.new(goal.X, y, goal.Z), { speed = me.C.walk, most = 34 }) -- not around three houses to get behind a wall
			for _ = 1, 2 do
				look(me, (me.hrp.CFrame * CFrame.Angles(0, math.rad(rnd(-65, 65)), 0) * CFrame.new(0, 1, -15)).Position)
				pause(me, rnd(0.7, 1.4))
			end
		else
			pause(me, 0.1)
		end
	end
	shout(me, "quit")
	me.wary = 1.5 -- from now on he watches out
	me.called = false
	calm(me)
end

local function door(me) -- the best way out: far from you, and not past you
	local list = {}
	local f = me.sheet.flee or me.man.flee
	if type(f) == "string" then
		if place(f) then
			list = { f }
		else
			list = Places.marks(f)
		end
	end
	local y = Senses.you()
	local best, score
	for _, n in list do
		local cf = place(n)
		if cf then
			local away = y and flat(cf.Position, y.at) or 0
			local past = y and ((cf.Position - me.hrp.Position) * FLAT):Dot((y.at - me.hrp.Position) * FLAT) > 0 and flat(y.at, me.hrp.Position) < flat(cf.Position, me.hrp.Position) and 40 or 0
			local s = away - flat(cf.Position, me.hrp.Position) * 0.5 - past
			if not score or s > score then
				best, score = n, s
			end
		end
	end
	return best
end
function flee(me, where)
	state(me, "combat")
	empty(me, true)
	set(me, "Mood", "afraid")
	look(me, "you")
	friends(me, me.lastKnown or me.hrp.Position)
	rise(me, true)
	where = where or door(me)
	if not where then -- nowhere to go: he makes himself small
		act(me, "step_back", 0.7)
		back(me, 1.5, 0.7)
		pause(me, 0.75)
		pose(me, "crouch")
		set(me, "NoGrab", nil)
		return
	end
	act(me, "step_back", 0.5)
	back(me, 1.2, 0.5)
	pause(me, 0.5)
	look(me, false)
	if travel(me, where, { speed = me.C.run, shy = false, face = false }) then
		Hub.reached(me.model, name(where) or "there")
	end
	if me.sheet.alarm then
		Stealth.alarm(true, me.group, me.lastKnown)
	end
	pose(me, "crouch")
	look(me, "you")
end

-- ===== orders
local ORDER = {}
local function base(me, what, fn, ...) -- this is his business from now on. While he hunts it has to wait
	if me.free then -- he does not run over the roofs any more: you can not walk through him now
		me.free = nil
		held(me, false)
	end
	me.base = { what, fn, ... }
	if me.state == "calm" or me.state == "phone" then
		own(me)
	end
end
local function numbersOf(more) -- "walk", mark, 4.5 and "walk", mark, { speed = 4.5 } are the same
	return type(more) == "table" and table.clone(more) or { speed = tonumber(more) }
end
function ORDER.loop(me)
	if me.call then -- he hangs up first
		me.call = false
		later(me, 0.6, function()
			set(me, "Hold", "none")
		end)
		act(me, "hang_up", 0.6)
		pose(me, "stand")
	end
	me.base = { "loop", loop }
	if me.state == "calm" or me.state == "phone" then
		begin(me, "loop", function()
			pause(me, 0.6)
			look(me, nil)
			me.quietBox = nil
			state(me, "calm")
			loop(me)
		end)
	end
end
function ORDER.walk(me, where, more)
	local o = numbersOf(more)
	o.speed = o.speed or me.stroll
	local told = false
	base(me, "walk", function()
		if o.act then
			pose(me, o.act)
		end
		local lead = o.lead
		if lead then -- he shows you the way: too far behind, and he stops and looks back
			o.pace = function()
				local y = Senses.you()
				local gap = y and flat(y.at, me.hrp.Position) or 0
				me.waits = gap > lead or me.waits and gap > lead * 0.6
				if me.waits and me.gaze ~= "you" then
					look(me, "you")
					act(me, "look_back", 1.6)
				elseif not me.waits and me.gaze == "you" then
					look(me, nil)
				end
				return me.waits and 0 or o.speed
			end
		end
		travel(me, where, o)
		if o.act then
			pose(me, "stand")
		end
		if not told then
			told = true
			Hub.reached(me.model, name(where) or "there")
		end
	end)
end
function ORDER.sit(me, where, how)
	local told = false
	base(me, "sit", function()
		seat(me, where, how)
		if not told then
			told = true
			Hub.reached(me.model, name(where) or "there")
		end
	end)
end
function ORDER.stand(me)
	base(me, "stand", function()
		rise(me)
		pose(me, "stand")
	end)
end
function ORDER.stop(me)
	base(me, "stand", function() end)
end
function ORDER.place(me, where, how)
	local cf = place(where)
	if cf then
		me.job, me.seat = nil, nil
		me.base = nil
		me.walk:put(cf)
		set(me, "Seat", nil)
		set(me, "Car", nil)
		if how and string.sub(how, 1, 3) == "sit" then
			seat(me, where, how, true)
		else
			pose(me, how or "stand")
		end
	end
end
function ORDER.ride(me, car, more) -- sits in a vehicle. Where it drives the client carries him along: attributes Car and Seat
	local o = type(more) == "table" and more or { seat = more }
	local model = typeof(car) == "Instance" and car or Places.thing(car)
	if model and model:IsA("Model") then
		local name_ = o.seat or "SeatFL"
		local cf = model:GetPivot() * Drive.seat(model, name_)
		me.job, me.base = nil, nil
		me.walk:put(CFrame.new(cf.Position - UP * 1.5) * cf.Rotation) -- a seat is 1.5 over his feet
		me.walk:fix()
		me.seat = { cf = CFrame.new(cf.Position - UP * 1.5) * cf.Rotation, front = CFrame.new(cf.Position - UP * 1.5) * cf.Rotation * CFrame.new(-4.5, 0, 0) }
		set(me, "Car", model.Name)
		set(me, "Seat", name_)
		pose(me, o.pose or "sit_car")
	end
end
function ORDER.look(me, at)
	if at == "free" then
		at = nil
	end
	look(me, at)
end
function ORDER.turn(me, at)
	if me.seat then -- on a chair only his head can
		look(me, at)
		return
	end
	base(me, "turn", function()
		look(me, at)
		pause(me, 0.22) -- eyes and head go first
		local p = point(me, me.gaze)
		if p then
			turnTo(me, p)
		end
	end)
end
function ORDER.act(me, what, more)
	local o = type(more) == "table" and more or { len = tonumber(more) }
	what = name(what) or what
	if o.look ~= nil then
		look(me, o.look)
	end
	if o.mood then
		me.mood = o.mood
		set(me, "Mood", o.mood)
	end
	if BASE[what] then
		pose(me, what)
		if o.hold then
			set(me, "Hold", o.hold)
		end
	else
		act(me, what, o.len or 1.2, o.hold)
		if what == "step_back" then
			back(me, 1.3, o.len or 0.7)
		end
	end
end
function ORDER.pose(me, what)
	pose(me, name(what) or what or "stand")
end
function ORDER.hold(me, what)
	set(me, "Hold", name(what) or what or "none")
end
function ORDER.hum(me, on) -- GOYO on his way home
	set(me, "Hum", on ~= false and on ~= "off" or nil)
end
function ORDER.mood(me, what)
	me.mood = name(what) or what or "calm"
	set(me, "Mood", me.mood)
end
function ORDER.leave(me, where, more)
	local o = numbersOf(more)
	o.speed, o.face = o.speed or me.stroll, false
	base(me, "leave", function()
		travel(me, where, o)
		Hub.reached(me.model, name(where) or "there")
		me.leaving = true -- taken away by the clock, not from inside of his own job
	end)
end

function ORDER.follow(me, whom, more)
	local o = type(more) == "table" and more or {}
	local near = o.near or 6
	base(me, "follow", function()
		rise(me)
		local goal, sent, jam = nil, -9, -9
		while true do
			local y = whom == "you" and Senses.you()
			local o2 = whom ~= "you" and other(whom)
			local at, v = y and y.at or o2 and o2.hrp.Position, y and y.vel or o2 and o2.hrp.AssemblyLinearVelocity
			if at then
				local way = (me.hrp.Position - at) * FLAT
				local gap = way.Magnitude
				local fast = (v * FLAT).Magnitude
				if gap > near + 2.5 or fast > 2 and gap > near + 0.5 then
					if me.gaze == whom then
						look(me, nil)
					end
					local to = at - UP * 3 + (gap > 0.5 and way.Unit or Vector3.zAxis) * near
					if o.side and fast > 1 then
						to += Vector3.new(-v.Z, 0, v.X).Unit * o.side
					end
					if now() - jam > 1.5 and (not goal or (to - goal).Magnitude > 2 and now() - sent > 0.3 or not me.walk.mode and now() - sent > 0.5) then
						goal, sent = to, now()
						me.walk:go(Walker.free(to, me.hrp.Position) or to, { slack = 0.4, pace = function()
							local y2 = whom == "you" and Senses.you()
							local far = flat(y2 and y2.at or at, me.hrp.Position) - near
							return math.clamp((y2 and y2.speed or fast) * 0.9 + far * 0.6, 2.4, o.speed or me.C.run)
						end, done = function(ok)
							jam = ok and jam or now()
						end })
					end
					gait(me, math.max(2.6, me.walk.speed))
				elseif gap < 2.6 and not me.walk.mode then -- you walk into him: he makes room
					local a, b = me.hrp.CFrame.RightVector * 2.4, me.hrp.CFrame.RightVector * -2.4
					local to = Senses.room(me.hrp.Position + a) and a or Senses.room(me.hrp.Position + b) and b
					if to then
						act(me, "step_back", 0.6)
						me.walk:go(me.hrp.Position + to - UP * 3, { speed = 3.4, shy = false })
					end
				elseif not me.walk.mode and me.gaze == nil then
					look(me, whom)
				end
			end
			pause(me, 0.12)
		end
	end)
end
function ORDER.beside(me, whom, more) -- two people walk and talk
	local o = type(more) == "table" and more or {}
	local side, gap = o.side or 1, o.gap or 2.9
	base(me, "beside", function()
		rise(me)
		local narrow = 0
		while true do
			local a = other(whom)
			if not a then
				return
			end
			me.walk:with(a.walk)
			a.walk:with(me.walk)
			local w = a.walk
			local dir = Vector3.new(-math.sin(w.yaw), 0, -math.cos(w.yaw))
			local right = Vector3.new(-dir.Z, 0, dir.X)
			local at = a.hrp.Position
			local slot = at + right * side * gap - dir * 0.2
			if w.speed > 0.4 then -- too narrow for two, here or a few steps ahead: one behind the other
				local wide = right * side * (gap + 1.6)
				if Senses.ray(at, wide) or Senses.ray(at + dir * 4, wide) or Senses.ray(at + dir * 8, wide) or Senses.ray(slot, dir * 8) then
					narrow = now() + 0.8
				end
				if now() < narrow then
					slot = at - dir * 3.4
				end
			end
			local off = (slot - me.hrp.Position) * FLAT
			if off.Magnitude > 9 or off.Magnitude > 2 and Senses.ray(me.hrp.Position, off) then -- lost each other: he finds his own way
				if me.walk.mode ~= "go" or me.walk.o.path then
					gait(me, 6)
					me.walk:go(slot - UP * 3, { speed = math.clamp(w.speed * 1.8, 4.5, me.C.run), slack = 1.5 })
				end
			elseif w.speed > 0.4 or off.Magnitude > 1.4 then
				local ahead = off:Dot(dir)
				gait(me, math.max(2.6, w.speed))
				me.walk:go(slot + dir * 3 - UP * 3, { path = { me.hrp.Position - UP * 3, slot + dir * (w.speed > 0.4 and 3 or 0.1) - UP * 3 }, through = w.speed > 0.4, speed = math.clamp(w.speed + ahead * 1.3 + (w.speed > 0.4 and 0 or 2), 0.6, me.C.run) })
			elseif not me.walk.mode and me.gaze == nil and w.speed < 0.1 then
				local p = at - me.hrp.Position
				if math.abs(p.Unit:Dot(me.hrp.CFrame.LookVector)) < 0.8 and not a.walk.mode then
					me.walk:turn(at)
				end
			end
			pause(me, 0.15)
		end
	end)
end

local WAITS, FAR, SAFE = 45, 34, 28 -- studs you are behind along the way: more than WAITS, and he waits at the next mark where he can. Less than FAR, and he stops for nothing. At SAFE he puts the phone away: a second later he runs
function ORDER.escape(me, where, more)
	local o = type(more) == "table" and more or { speed = tonumber(more) }
	local prefix, n = string.match(name(where) or "", "^(.-)(%d+)$")
	local list, far = {}, { 0 }
	n = tonumber(n)
	while n and place(prefix .. n) do
		local k = prefix .. n
		table.insert(list, { name = k, at = place(k).Position, cf = place(k), by = trait(k, "By") or "run", high = trait(k, "High"), stumble = trait(k, "Stumble"), wait = trait(k, "Wait"), stop = trait(k, "Stop"), act = trait(k, "Act"), hold = trait(k, "Hold") })
		n += 1
	end
	if #list < 2 then
		return
	end
	for i = 2, #list do
		far[i] = far[i - 1] + (list[i].at - list[i - 1].at).Magnitude
	end
	local legs = {} -- the ways on the floor, looked up before he needs them: he never stops to think
	task.spawn(function()
		for i = 1, #list - 1 do
			if list[i].by == "run" or list[i].by == "balance" then
				legs[i] = Walker.path(list[i].at, list[i + 1].at)
			end
		end
	end)
	local mine, yours, slow = 1, 1, 0
	local function along(at, from, to) -- how far somebody is on this way, and how far beside it
		local best, off, seg
		for i = math.max(1, from), math.min(#list - 1, to) do
			local a, d = list[i].at, list[i + 1].at - list[i].at
			local u = math.clamp((at - a):Dot(d) / d:Dot(d), 0, 1)
			local miss = (a + d * u - at).Magnitude
			if not off or miss < off then
				best, off, seg = far[i] + d.Magnitude * u, miss, i
			end
		end
		return best, off, seg
	end
	local function gap()
		local y = Senses.you()
		if not y then
			return 1e3
		end
		local s, off, seg = along(y.feet, yours - 1, yours + 2)
		if off > 22 then -- he was put back, or took a short cut
			s, off, seg = along(y.feet, 1, #list)
		end
		yours = seg
		return along(me.hrp.Position - UP * 3, mine, mine) - s
	end
	local keep, top = o.near or 24, o.speed or 20 -- you run 20: at this distance he is as fast as you
	local function close() -- you are at his heels: 0 from 24 studs on, 1 from 14 down
		return math.clamp((24 - gap()) / 10, 0, 1)
	end
	local function pace(plank)
		local g = gap()
		local v = math.clamp(top + (keep - g) * 0.4, top * 0.6, top * 1.35)
		v += math.max(0, top * 1.7 - v) * close() -- fear: more the nearer you are
		if plank then -- carefully, but not with you right behind him
			v = math.clamp(8 + (keep - g) * 0.7, 8, 17) + 11 * close()
		end
		return v * (now() < slow and 0.4 or 1)
	end
	base(me, "escape", function()
		set(me, "Mood", "afraid")
		me.mood = "afraid"
		set(me, "NoGrab", true)
		rise(me, true)
		look(me, false)
		pose(me, "stand")
		me.free = true
		held(me, true) -- you can not push him off a roof
		if flat(me.hrp.Position, list[1].at) > 1 then
			step(me, list[1].at, { through = true, pace = function()
				return pace()
			end, speed = top, shy = false })
		end
		for i = 1, #list do
			local a, b = list[i], list[i + 1]
			mine = math.min(i, #list - 1)
			Hub.reached(me.model, a.name)
			set(me, "Gap", math.floor(gap() + 0.5))
			if not b then
				break
			end
			if a.wait and gap() > WAITS + 12 then -- you are far behind: he looks back and gets his breath
				step(me, a.at, { speed = 5, shy = false })
				look(me, "you")
				local y = Senses.you()
				turnTo(me, y and y.at or list[math.max(1, i - 1)].at, true)
				act(me, "look_back", 2)
				while gap() > WAITS + 7 do -- you come: from standing to running takes him a second
					pause(me, 0.2)
				end
				look(me, false)
				turnTo(me, b.at, true)
			end
			if a.stop and gap() > FAR + 14 then -- he has something to do there (phones), as long as you let him
				step(me, a.at, { speed = 5, shy = false })
				turnTo(me, a.at + a.cf.LookVector * 20, true)
				set(me, "Hold", a.hold or "none")
				if BASE[a.act or "on_phone"] then
					pose(me, a.act or "on_phone")
				else
					act(me, a.act, a.stop)
				end
				local over = now() + a.stop
				while now() < over and gap() > SAFE + 14 do
					pause(me, 0.1)
				end
				pose(me, "stand")
				set(me, "Hold", "none")
				turnTo(me, b.at, true)
			end
			if a.stumble and gap() > 30 then
				slow = now() + 0.9
				act(me, "stumble", 1)
			end
			gait(me, top)
			if a.by == "run" or a.by == "balance" then
				-- how he comes to the next mark: straight on he runs through it, before a plank he stops (with you close behind him he only slows down), round a corner he is slower. A roof has an edge
				local c = list[i + 2]
				local turn = c and ((b.at - a.at) * FLAT).Unit:Dot(((c.at - b.at) * FLAT).Unit) or 1
				local rope = b.by == "balance"
				local halt = not c or rope and gap() > keep or not rope and b.by ~= "run" and turn < 0.7 and close() < 0.5 or b.wait and gap() > WAITS + 12 or b.stop and gap() > FAR + 14
				local out = gap() < 14 and (rope and 12 or 24 * math.clamp(0.3 + 0.7 * turn, 0.62, 1)) or rope and 8 or 24 * math.clamp(0.3 + 0.7 * turn, 0.3, 1) -- a player loses nothing in a corner: with him at his heels he risks more
				out += math.max(0, (rope and 20 or 31) - out) * close()
				local plank = a.by == "balance"
				local low = math.min(a.at.Y, b.at.Y) - 4
				local o2 = { path = plank and { me.hrp.Position - UP * 3, b.at } or legs[i] and table.clone(legs[i]), through = not halt, slack = halt and c and 0.35 or nil, tight = plank, quick = true, speed = top, shy = false, keen = close }
				o2.pace = function(_, rest)
					if me.hrp.Position.Y - 3 < low then -- he slipped off: the story goes on at the next mark
						local done = o2.done
						later(me, 0, function()
							me.walk:put(CFrame.lookAt(b.at, b.at + ((b.at - a.at) * FLAT).Unit))
							done(true)
						end)
						low = -1e9
					end
					return math.min(pace(plank), halt and 1e3 or math.sqrt(out * out + 52 * rest))
				end
				if plank then
					pose(me, "balance")
				end
				step(me, b.at, o2)
				pose(me, "stand")
				if halt and c then
					turnTo(me, c.at, true)
				end
			else
				local down = a.at.Y - b.at.Y
				if a.by == "slide" then -- by one hand along the cable
					pose(me, "hang")
					await(me, function(done)
						me.walk:line(b.at, 22 + 18 * close(), done)
					end)
					pose(me, "stand")
					act(me, "land", 0.35)
				else
					local how = a.by == "vault" and { speed = 14 + 14 * close(), rise = math.max(0.7, (a.high or 3) - 1.6) } or a.by == "drop" and { speed = 9 + 14 * close(), rise = 0.25 } or { speed = math.max(17 + 11 * close(), me.walk.speed), rise = 1.1 }
					await(me, function(done)
						local T = me.walk:leap(b.at, how, done)
						act(me, a.by == "vault" and "vault" or "jump", T)
					end)
					act(me, "land", down > 7 and 0.7 or 0.35)
				end
			end
		end
		me.walk.speed = math.min(me.walk.speed, 5) -- one step more, he stays on that mark
		look(me, "you")
		turnTo(me, list[#list].cf.Position + list[#list].cf.LookVector * 40, true)
		look(me, nil)
		me.free = nil
		held(me, false)
	end)
end

function ORDER.phone(me, where) -- it rings, he looks at it, gets up, turns his back to the street and walks to the place where he always talks
	if me.state ~= "calm" then
		return
	end
	me.base = { "loop", loop }
	begin(me, "phone", function()
		me.phone = now() + 2.8 -- looks at the light in his hand: he sees nothing else
		empty(me)
		me.call = true
		act(me, "ring", 1.7, "phone")
		pause(me, 0.7)
		rise(me)
		pause(me, math.max(0, 1.7 - 0.7 - 0.9))
		pose(me, "on_phone")
		state(me, "phone")
		look(me, false)
		travel(me, where, { speed = 3.4 })
		local yaw = me.walk.yaw
		while true do -- never still, never more than 20 degrees from there
			pause(me, rnd(2.6, 5.5))
			turnTo(me, yaw + math.rad(rnd(-20, 20)))
		end
	end)
end
function ORDER.story(me, where) -- he goes there and tells it to nobody. Until his loop goes on he does not notice you up there
	if me.state ~= "calm" then
		return
	end
	me.base = { "loop", loop }
	begin(me, "story", function()
		me.quietBox = me.sheet.blind
		travel(me, where, { speed = me.C.walk })
		pose(me, "stand")
		Hub.reached(me.model, name(where))
	end)
end
function ORDER.attack(me)
	me.angry = true
	begin(me, "fight", fight)
end
function ORDER.run(me, where) -- something happened there: he drops everything and comes
	if me.state == "combat" then
		return
	end
	me.angry = true
	begin(me, "run", function()
		state(me, "combat")
		empty(me, true)
		look(me, false)
		set(me, "Mood", "angry")
		rise(me, true)
		pose(me, "stand")
		local cf = place(where)
		if cf then
			step(me, cf.Position, { speed = me.C.run, slack = 1 })
		end
		local y = Senses.you()
		if y then
			me.lastKnown = y.at -- they heard where it was
		end
		fight(me)
	end)
end
function ORDER.flee(me, where)
	begin(me, "flee", flee, name(where) or where)
end
function ORDER.alarm(me) -- the whole place is awake
	local y = Senses.you()
	begin(me, "search", search, y and y.at or me.lastKnown or me.hrp.Position)
end
function ORDER.calm(me)
	me.angry, me.called = false, false
	calm(me)
end
local STREET = { phone = true, story = true, attack = true, run = true, flee = true, calm = true, alarm = true }

-- ===== his body goes with his words
local function cue(me, id)
	if me.cued == id and now() - me.saidAt < 0.4 then -- the director writes it down once more when I said it myself
		return
	end
	me.cued = id
	local data = Senses.data()
	local c = data and data.cues and data.cues[id] or me.sheet.cues and me.sheet.cues[id]
	local l = Lines.get(id)
	local stay = l and l.stay or 1.6
	-- who stands near listens and looks at him, he looks at the one who spoke before, or at you
	if not me.street then
		local y = Senses.you()
		local with = me.partner
		if with and (now() - with.saidAt > 12 or not with.alive or (with.hrp.Position - me.hrp.Position).Magnitude > 16) then
			with = nil
		end
		me.glance = { with and with.who or y and (y.at - me.hrp.Position).Magnitude < 18 and "you" or nil, now(), now() + stay + 0.5 }
		for _, o in people do
			if o ~= me and not o.street and (o.hrp.Position - me.hrp.Position).Magnitude < 16 then
				o.partner = me
				o.glance = { me.who, now() + rnd(0.15, 0.45), now() + stay + rnd(0.3, 0.8) }
			end
		end
	end
	me.saidAt = now()
	if not c then
		return
	end
	later(me, (c.after and stay or 0) + (c.late or 0), function()
		if me.over or me.duel or me.model:GetAttribute("Talk") ~= id then
			return
		end
		if c.mood then
			me.mood = c.mood
			set(me, "Mood", c.mood)
		end
		if c.look ~= nil then
			look(me, c.look)
		end
		if c.pose then
			pose(me, c.pose)
		end
		if c.hold then
			set(me, "Hold", c.hold)
		end
		if c.act then
			act(me, c.act, c.len or 1.2)
			if c.act == "step_back" then
				back(me, 1.3, c.len or 0.7)
			end
		end
		if c.walk then
			ORDER.walk(me, c.walk, c.speed)
		elseif c.sit then
			ORDER.sit(me, c.sit, c.pose)
		elseif c.turn then
			ORDER.turn(me, c.turn)
		end
	end)
end

-- ===== ten thoughts a second
local function nerves(me, dt) -- a man of the street
	local y, t = Senses.you(), now()
	local s = me.state
	if (s == "calm" or s == "curious") and y and (within(me.sheet.ignore, y.at) or within(me.quietBox, y.at)) then
		me.visible, me.hearing = false, false
		me.aware = math.max(0, me.aware - dt * 0.3)
	else
		local before = me.aware
		me.eager = me.wary * (s == "phone" and 0.5 or 1)
		Senses.perceive(me, dt)
		if me.aware > before or me.hearing then
			me.newsAt = t
		end
	end
	Stealth.dress(me.model, (s == "calm" or s == "phone" or s == "curious") and me.aware or 0)
	if s == "calm" or s == "phone" or s == "curious" or s == "search" then
		if me.visible and (me.aware >= 1 or s == "search" and me.aware > 0.3) then
			if s ~= "curious" or t >= me.speaks or flat(y.at, me.hrp.Position) < 9 then -- he finishes his sentence first
				sees(me)
			end
		elseif s ~= "search" and me.heardKind == "shot" and t - me.heardAt < 0.25 then
			if me.sheet.fight == false then
				begin(me, "flee", flee)
			else
				shout(me, "shot")
				begin(me, "search", search, me.heard, true)
			end
		elseif s ~= "search" and s ~= "curious" and me.aware > 0.3 then
			begin(me, "curious", curious, me.lastKnown or me.hrp.Position + me.hrp.CFrame.LookVector * 10, "half")
		elseif s ~= "search" then
			local _, at = Senses.body(me)
			if at then
				Stealth.tell("found:" .. me.who)
				shout(me, "body", true)
				begin(me, "search", search, at, true)
			end
		end
	end
end
local function eyes(me) -- where he looks, and when his feet have to follow
	local t = now()
	local g = me.glance
	if g and t > g[3] then
		me.glance, g = nil, nil
	end
	local at = me.gaze
	if at == nil and g and t >= g[2] then
		at = g[1]
	end
	if at == nil and not me.street and t > me.peekAt then -- somebody stands beside him: people look up now and then
		local y = Senses.you()
		if y and (y.at - me.hrp.Position).Magnitude < 9 and Senses.clear(Senses.eye(me), y.head) then
			me.glance = { "you", t, t + rnd(1.4, 2.8) }
		end
		me.peekAt = t + rnd(4, 9)
	end
	set(me, "LookAt", at or nil)
	local p = at and point(me, at)
	me.aimAt = p -- his eyes go with his head
	if p and not me.seat and not me.walk.mode and not me.walk.fixed and flat(p, me.hrp.Position) > 0.8 then
		local d = (p - me.hrp.Position) * FLAT
		local off = math.abs((math.atan2(-d.X, -d.Z) - me.walk.yaw + math.pi) % (2 * math.pi) - math.pi)
		local calmly = me.state == "calm" or me.state == "phone"
		if off > math.rad(calmly and (g and 100 or 68) or 32) and me.doing ~= "phone" then
			me.walk:turn(p, nil, not calmly)
		end
	end
	set(me, "NoGrab", (not me.street or me.seat ~= nil or me.box or me.walk.mode == "glide" or me.walk.speed > 9 or me.duel) and true or nil)
end

-- ===== birth and end
local function row(m, me)
	of[m] = me
	local new = {}
	for _, o in of do
		table.insert(new, o)
	end
	people = new
end
local function fallen(me, how)
	if me.over then
		return
	end
	me.over = true
	Acting.over(me)
	Senses.forget(me)
	Stealth.dress(me.model, 0)
	me.walk:gone()
	row(me.model, nil)
	local m = me.model
	if m:GetAttribute("Duel") then -- a bullet in the middle of the fight: FistServer closes its book and leaves him lying
		if m:GetAttribute("Killed") == nil then
			m:SetAttribute("Killed", how or "shot")
		end
		m:SetAttribute("Duel", nil)
	end
	if how == "beaten" then -- he gave up and lives: he sits there, FightBody has him
		return
	end
	if me.box then
		empty(me, true)
	end
	me.hum.PlatformStand = true
	me.hrp.Anchored = true
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
			p.CollisionGroup = "Held" -- nobody slides off a body
		end
	end
	m:SetAttribute("Dead", true) -- the client lets him fall
end
Hub.Died:Connect(function(m, how)
	local me = of[m]
	if me then
		fallen(me, how)
	end
end)

local function sheetOf(sort, depth)
	local data = Senses.data()
	local s = data and data.temper and data.temper[sort] or Temper[sort]
	local all = {}
	if s and s.like and (depth or 0) < 5 then
		all = sheetOf(s.like, (depth or 0) + 1)
	end
	for k, v in s or {} do
		all[k] = v
	end
	return all
end
local function born(kind, part)
	local who = part:GetAttribute("Who") or part.Name
	local man = (Senses.data() and Senses.data().men or {})[who] or part:GetAttributes() -- without a mission (test ground) the part says it all
	local street = kind == "Street"
	local sort = man.temper or (Temper[who] or Senses.data() and Senses.data().temper and Senses.data().temper[who]) and who or "street"
	local sheet = sheetOf(sort)
	local function number(k, or_)
		local v = part:GetAttribute(k)
		return type(v) == "number" and v or or_
	end
	local cf = place(part)
	local m = Walker.body(man.body or part:GetAttribute("body") or who, cf, Senses.folder, number("health", 100))
	m.Name = who
	m:SetAttribute("Kind", kind)
	m:SetAttribute("State", "calm")
	m:SetAttribute("Pose", man.pose or "stand")
	m:SetAttribute("Hold", man.hold or "none")
	m:SetAttribute("Mood", man.mood or "calm")
	m:SetAttribute("Voice", man.voice or who)
	local C = {
		sight = number("sees", 60), k = number("k", 0.6), hearWalk = number("hearWalk", 14), hearRun = number("hearRun", 28), hearLoud = 160, hearQuiet = 12,
		fov = sheet.fov, fovWide = sheet.fovWide, near = sheet.near, stroll = number("stroll", sheet.stroll), walk = number("walk", sheet.walk), run = number("run", sheet.run),
	}
	local me = Senses.new(m, part, C)
	me.who, me.kind, me.street, me.group, me.man, me.sheet = who, kind, street, part:GetAttribute("Group") or who, man, sheet
	me.walk, me.born, me.fresh, me.stroll = Walker.new(m), cf, true, C.stroll
	me.quiet, me.speaks, me.peekAt, me.saidAt, me.newsAt, me.wary, me.dazed = 0, 0, now() + rnd(1, 5), -99, 0, 1, 0
	me.mood, me.thinkIn = man.mood or "calm", rnd(0, 0.1)
	Acting.ready(me)
	row(m, me)
	if street then
		CollectionService:AddTag(m, "Watcher")
		if sheet.fight then
			m:SetAttribute("Man", sheet.fight) -- so the first fist that meets him begins the fight
		end
	else
		m:SetAttribute("Spare", true)
		m:SetAttribute("NoGrab", true)
		Senses.men[m] = nil -- nobody is on his guard because of him, and he has no part in the alarm of a group
	end

	local last = me.hum.Health
	me.hum.HealthChanged:Connect(function(hp)
		if not street then -- a person of the story: whatever hit him, nothing happened
			if hp < me.hum.MaxHealth then
				me.hum.Health = me.hum.MaxHealth
			end
			return
		end
		local less = hp < last
		last = hp
		if not less or hp <= 0 or me.over or me.duel or me.held or m:GetAttribute("Killed") then
			return
		end
		local from = m:GetAttribute("HitFrom")
		if typeof(from) == "Vector3" then
			me.lastKnown = from
		end
		me.aware, me.angry = 1.2, true
		shout(me, "hit")
		if me.sheet.fight == false then
			begin(me, "flee", flee)
		elseif me.state ~= "combat" then
			begin(me, "fight", fight)
		end
	end)
	me.hum.Died:Connect(function()
		Hub.gone(m, m:GetAttribute("Killed"))
	end)
	m:GetAttributeChangedSignal("TalkAt"):Connect(function()
		if not me.over then
			cue(me, m:GetAttribute("Talk"))
		end
	end)
	m:GetAttributeChangedSignal("Duel"):Connect(function()
		if me.over or not street then
			return
		elseif m:GetAttribute("Duel") and not me.duel then
			duel(me, true)
		elseif me.duel and not m:GetAttribute("Duel") then -- the fists let him go
			me.duel = false
			if m:GetAttribute("State") == "beaten" then
				return
			end
			held(me, false)
			if not me.held then
				me.walk:hold(false)
				begin(me, "search", search, me.lastKnown or me.hrp.Position)
			end
		end
	end)

	Hub.add(m, part, function(on) -- the world stands still, or somebody has him by the neck
		if on then
			me.held = true
			me.grabbed = me.grabbed or Hub.held(m)
			me.walk:hold(true)
			me.hrp.Anchored = true
			if me.grabbed then
				me.job = nil
				empty(me, true)
				set(me, "Aim", nil)
			end
		elseif me.held and not me.over then
			me.held = false
			if me.duel then -- the client moves him: he stays fixed
				return
			end
			me.walk:hold(false)
			if me.grabbed then -- he got loose, and knows very well who that was
				me.grabbed = false
				me.seat = nil
				local y = Senses.you()
				me.aware, me.angry, me.lastKnown = 1.2, true, y and y.at or me.hrp.Position
				me.dazed = m:GetAttribute("Stun") or 0
				later(me, math.max(0, me.dazed - now()), function()
					if me.sheet.fight == false then
						begin(me, "flee", flee)
					else
						begin(me, "fight", fight)
					end
				end)
			end
		end
	end, function(what, where, more)
		local f = ORDER[what]
		if f and not me.over and not me.duel and (street or not STREET[what]) then
			f(me, where, more)
		end
	end)
	m.Destroying:Once(function()
		if not me.over then
			me.over = true
			Acting.over(me)
			Senses.forget(me)
			me.walk:gone()
			row(m, nil)
		end
	end)
	if street then
		me.base = { "loop", loop }
		own(me)
	end
	return m
end
Hub.register("Street", function(part)
	return born("Street", part)
end)
Hub.register("Actor", function(part)
	return born("Actor", part)
end)
Hub.register("Crowd", Crowd.make)

-- ===== noises
local function heard(pos, reach, why)
	for _, me in people do
		if me.street and me.alive and not me.held and not me.over and not me.duel and now() > (me.deaf or 0) and (me.state == "calm" or me.state == "curious" or me.state == "phone") and Senses.hears(me, pos, reach) then
			local dog = me.sheet.dog
			local at = dog and place(dog.mark)
			if at and flat(at.Position, pos) < 7 then -- the dog again
				local t = now()
				local again = t - (me.dogAt or -99) < 40
				me.dogAt = t
				begin(me, "dog", function()
					look(me, pos)
					if again then
						DO.bang(me, { mark = dog.mark, line = dog.line })
						pause(me, 10)
					else
						pause(me, 3.5)
					end
					look(me, nil)
					own(me)
				end)
			else
				begin(me, "curious", curious, pos, why)
			end
		end
	end
end
Hub.Noise:Connect(function(pos, reach)
	heard(pos, reach, "noise")
	Crowd.loud(pos, reach)
end)
Stealth.Lure:Connect(function(pos, reach, why)
	if pos and why == "light" then
		heard(pos, math.min(reach, 26), "light")
	end
end)
Stealth.Call:Connect(function(group, pos)
	for _, me in people do
		if pos and me.street and me.alive and not me.held and not me.over and me.group == group and (me.state == "calm" or me.state == "curious") and me.sheet.fight ~= false then
			begin(me, "search", search, pos)
		end
	end
end)
local function flags(map) -- the radio beside him goes off
	map.AttributeChanged:Connect(function(k)
		local f = string.match(k, "^F_(.+)$")
		local v = f and map:GetAttribute(k)
		for _, me in people do
			local id = v and me.sheet.flags and me.sheet.flags[f]
			if id and me.state == "calm" and not me.held and not me.over then
				local u = Places.uses()[f]
				begin(me, "curious", function()
					state(me, "curious")
					empty(me, true)
					pause(me, 0.4)
					look(me, u and u.at or me.hrp.Position - me.hrp.CFrame.LookVector * 8)
					turnTo(me, u and u.at or me.hrp.Position - me.hrp.CFrame.LookVector * 8)
					say(me, id, true)
					pause(me, 3)
					calm(me)
				end)
			end
		end
	end)
end
local function newMap()
	local map = Senses.map()
	if map then
		flags(map)
	end
end
workspace:GetAttributeChangedSignal("MapReady"):Connect(newMap)
newMap()

-- ===== the clock of all this
local function live(me, t, dt, y, bang)
	if not me.duel then
		Acting.live(me, t, dt)
	end
	if bang and not me.street and not me.walk.mode and (y.at - me.hrp.Position).Magnitude < 45 then -- nobody stays calm beside a gun
		act(me, "duck", 0.8)
	end
	me.thinkIn -= dt
	if me.thinkIn <= 0 and not me.over and not me.duel and not me.held and t >= me.dazed then
		local d = 0.1 - me.thinkIn
		me.thinkIn = 0.1
		if me.street then
			nerves(me, d)
		end
		if not me.over and not me.duel then
			eyes(me)
		end
	end
	if me.leaving then
		me.model:Destroy()
	end
end
local shotAt
RunService.Heartbeat:Connect(function(dt)
	if #people == 0 or Hub.paused then
		return
	end
	local t = now()
	local y = Senses.you()
	local bang = y and shotAt ~= nil and y.shotAt ~= shotAt and not y.plr:GetAttribute("ShotQuiet")
	shotAt = y and y.shotAt or shotAt
	for _, me in people do
		if not me.held and not me.over then
			local ok, err = xpcall(live, debug.traceback, me, t, dt, y, bang) -- one broken man may not stop the others
			if not ok and me.sick ~= err then
				me.sick = err
				warn("ActorAI " .. me.who .. ": " .. tostring(err))
			end
		end
	end
end)
