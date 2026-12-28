-- THE HIT: the people of a square (ServerScriptService.Crowd). For the director the whole square is one entry of data.men:
--   SQUARE = { kind = "Crowd", at = { x, y, z }, marks = "Sq", people = 14, hears = 70 }
-- { "spawn", "SQUARE" } fills it, { "clear", "SQUARE" } empties it, after a fall it comes back by itself. Orders: scare [mark] (they run), leave (they go home), uneasy [mark].
-- Where they stand: marks of the map or of the data with this prefix: SqStand1.. SqPhone1.. SqSit1.. SqPairA1 SqPairA2 SqWalkA1.. (a round) SqExit1.. SqHide1..
-- Who stands there: attributes of the mark, or data.crowd.SQUARE[mark] = { body = "CIV_F2", who = "PIGEONS", pose = "feed", act, hold, mood }
-- That table may also name marks without the prefix (CAP_WAIT, SWEEPER ..): somebody stands there too. More fields for them: sits = true, way = { marks of his round }, with = the mark of the one he talks to
-- Answer: Hub.reached(square, "empty") when everybody has gone.
-- These people live with Vargo for years. Nobody screams, nobody asks. The first shot far away: all talking stops at once, eyes go down, they take their way home, fast, not running.
-- The second one, or one close by: they run. Who sees somebody run runs too, so it goes through the square like a wave. Nobody can hurt them (Spare).
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local Hub = require(SSS:WaitForChild("EnemyHub"))
local Senses = require(SSS:WaitForChild("Senses"))
local Walker = require(SSS:WaitForChild("Walker"))
local Acting = require(SSS:WaitForChild("Acting"))
local Places = require(game:GetService("ReplicatedStorage"):WaitForChild("Places"))

local now = Hub.now
local begin, pause, act, pose, set, look = Acting.begin, Acting.pause, Acting.act, Acting.pose, Acting.set, Acting.look
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local MOST = 14
local BODIES = { "CIV_M1", "CIV_F1", "CIV_M2", "CIV_F2", "CIV_M3", "CIV_F3", "CIV_M4", "CIV_F4" }

local Crowd = {}
local squares = {} -- container -> S
local list = {} -- all of them in a row, made new when one comes or goes

local function rnd(a, b)
	return a + math.random() * (b - a)
end
local function folder()
	local f = workspace:FindFirstChild("Crowd")
	if not f then
		f = Instance.new("Folder")
		f.Name, f.Parent = "Crowd", workspace
	end
	return f
end

-- ===== what they do as long as nothing happens
local function chat(a, b) -- two people without a voice of their own: one talks, the other one listens, sometimes both look at the square
	begin(b, "listens", function() end)
	begin(a, "talks", function()
		look(a, b)
		look(b, a)
		pause(a, rnd(0, 2))
		local first, second = a, b
		while true do
			local len = rnd(1.8, 5.5)
			act(first, "talk", len)
			act(second, "listen", len)
			pause(a, len + rnd(0.1, 0.5))
			local what = math.random()
			if what < 0.18 then -- nothing to say for a while
				local side = (math.random() < 0.5 and -1 or 1) * rnd(3, 8)
				local at = a.hrp.Position + a.hrp.CFrame.RightVector * side + a.hrp.CFrame.LookVector * 12 + UP
				look(math.random() < 0.5 and a or b, at)
				pause(a, rnd(1.5, 4))
				look(a, b)
				look(b, a)
			elseif what < 0.85 then
				first, second = second, first
			end
		end
	end)
end
local SMALL = { stand = { "look_around", "read_phone", "check_watch", "rub_neck", "sigh", "look_around" }, sit_chair = { "look_around", "nod_slow", "rub_face", "look_around" }, on_phone = { "talk", "listen", "nod" }, read_phone = { "look_around", "nod_slow" }, feed = { "look_around" }, sweep = { "wipe_face", "look_around" } }
local WAYS = { -- not everybody stands or walks there like the next one
	stand = { "stand", "hands_pocket", "arms_crossed", "stand", "hands_back", "hold_arm", "hands_belt" },
	walk = { "stand", "hands_pocket", "stand", "stand", "hands_back" },
}
local function alone(me, what)
	local small = SMALL[what] or SMALL.stand
	while true do
		pause(me, rnd(3, 9))
		local a = small[math.random(#small)]
		act(me, a, (a == "talk" or a == "listen") and rnd(2, 6) or a == "read_phone" and rnd(3, 5) or 1.6)
	end
end
local function round(me) -- walks his way again and again, not in step: he stops where he wants
	local n = me.way
	local i, legs = me.at, {}
	while true do
		local from = i
		i = i % #n + 1
		local cf = Acting.place(n[i])
		local stops = #n < 3 or math.random() < 0.3
		if cf then -- the way from mark to mark is looked up once
			local ok = Acting.step(me, cf.Position, { speed = me.stroll, side = 0.8, through = not stops, slack = stops and 0.4 or nil, path = legs[from] and table.clone(legs[from]) })
			legs[from] = legs[from] or ok and me.walk.pts or nil
		end
		if stops then
			if cf and math.random() < 0.7 then
				Acting.turnTo(me, cf.Position + cf.LookVector * 30)
			end
			act(me, math.random() < 0.5 and "look_around" or "read_phone", rnd(1.6, 3))
			pause(me, rnd(1.6, 5))
		elseif not cf then
			pause(me, 1)
		end
	end
end
local function usual(me)
	me.mind = "calm"
	set(me, "Mood", me.mood)
	look(me, nil)
	if me.with then
		if me.leads then
			chat(me, me.with)
		end
	elseif me.way then
		begin(me, "round", round)
	else
		begin(me, "alone", alone, me.model:GetAttribute("Pose"))
	end
end

-- ===== it gets loud
local function exit(S, me, from)
	local best, score, door
	local here = me.hrp.Position
	for _, n in S.exits do
		local at = Acting.place(n).Position
		local d = ((at - here) * FLAT).Magnitude
		local s = d - ((at - from) * FLAT).Magnitude * 0.7 + rnd(0, 8) + (S.load[n] or 0) * 5 -- not everybody through the same door
		if ((at - here) * FLAT).Unit:Dot(((from - here) * FLAT + Vector3.new(0.01, 0, 0)).Unit) > 0.6 then
			s += 45 -- nobody runs to where it comes from
		end
		if not score or s < score then
			best, score, door = at, s, n
		end
	end
	if door then
		S.load[door] = (S.load[door] or 0) + 1
	end
	return best
end
local function gone(S, me)
	me.mind = "gone" -- the clock takes him away
	me.done = true
end
local function run(S, me, from, wait)
	if me.mind == "runs" or me.mind == "gone" or me.mind == "hides" then
		return
	end
	me.mind = "runs"
	S.runs = true
	begin(me, "runs", function()
		pause(me, wait or rnd(0.1, 0.5))
		set(me, "Mood", "afraid")
		look(me, from)
		act(me, "duck", 0.5)
		pause(me, rnd(0.15, 0.4))
		Acting.rise(me, true)
		pose(me, "stand")
		set(me, "Hold", "none")
		look(me, false)
		local hide = me.hide
		if hide and not S.taken[hide] then
			S.taken[hide] = true
			me.mind = "hides"
			Acting.step(me, Acting.place(hide).Position, { speed = 11, slack = 0.8, most = 90 }) -- there, or as near as she gets: down
			pose(me, "crouch")
			look(me, from)
			return
		end
		local at = exit(S, me, from)
		if me.with and not me.with.out then
			me.with.out = at
		end
		at = me.out or at
		if at then
			Acting.step(me, at, { speed = me.quick, slack = 0.8, through = true })
			gone(S, me)
		else
			pose(me, "crouch")
		end
	end)
end
local function goes(S, me, from, wait) -- eyes down and home
	if me.mind ~= "calm" then
		return
	end
	me.mind = "goes"
	begin(me, "goes", function()
		pause(me, wait)
		set(me, "Mood", "afraid")
		if from then
			look(me, from + UP * 3)
			pause(me, rnd(0.5, 1.4))
		end
		Acting.rise(me)
		pose(me, "stand")
		set(me, "Hold", "none")
		if me.with and not me.leads then
			pause(me, 0.35) -- they go together, one a little later
		end
		local at = me.out or exit(S, me, from or me.hrp.Position)
		if me.with and not me.with.out then
			me.with.out = at
		end
		if at then
			local way = (at - me.hrp.Position) * FLAT
			look(me, me.hrp.Position + (way.Magnitude > 1 and way.Unit or me.hrp.CFrame.LookVector) * 9 - UP * 3) -- on the ground before his feet
			Acting.step(me, at, { speed = me.stroll * 1.7, slack = 0.8, through = true, side = me.with and (me.leads and 0.9 or -0.9) or 0.5 })
			gone(S, me)
		end
	end)
end
local function bang(S, from, near) -- near = so close that nobody thinks about it
	local t = now()
	local again = t - (S.bangAt or -99) < 25 and t - (S.bangAt or -99) > 0.4
	S.bangAt, S.from = t, from
	for _, me in S.people do
		local d = (me.hrp.Position - from).Magnitude
		if near or again or d < 28 then
			run(S, me, from, rnd(0.1, 0.35) + d / 250)
		else
			goes(S, me, from, rnd(0.15, 0.7) + d / 250)
		end
	end
end

-- ===== the square is filled
local function person(S, mark, i, how)
	local cf = Acting.place(mark)
	local more = S.data[mark] or {}
	local function say(k)
		local v = more[string.lower(k)]
		return v == nil and Acting.trait(mark, k) or v
	end
	local body = say("Body") or BODIES[(i * 3 + S.seed) % #BODIES + 1]
	local m = Walker.body(body, cf, folder())
	m.Name = body
	m:SetAttribute("Kind", "Crowd")
	m:SetAttribute("State", "calm")
	m:SetAttribute("Spare", true)
	m:SetAttribute("NoGrab", true)
	m:SetAttribute("Who", say("Who"))
	m:SetAttribute("Pose", say("Pose") or say("Act") or WAYS[how] and WAYS[how][(i * 3 + S.seed) % #WAYS[how] + 1] or how)
	m:SetAttribute("Hold", say("Hold") or (how == "on_phone" or how == "read_phone") and "phone" or "none")
	m:SetAttribute("Mood", say("Mood") or "calm")
	local me = { model = m, hrp = m:FindFirstChild("HumanoidRootPart"), hum = m:FindFirstChildOfClass("Humanoid"), walk = Walker.new(m), who = say("Who") or body, mark = mark,
		mood = say("Mood") or "calm", mind = "calm", stroll = rnd(2.6, 3.3), quick = rnd(11, 14.5), thinkIn = rnd(0, 0.3), peekAt = now() + rnd(1, 6) }
	Acting.ready(me)
	me.hum.HealthChanged:Connect(function()
		if me.hum.Health < me.hum.MaxHealth then
			me.hum.Health = me.hum.MaxHealth
		end
	end)
	table.insert(S.people, me)
	return me
end
local function fill(S, most)
	local P = S.prefix
	local pairs_, walks, sits, phones, stands = {}, {}, {}, {}, {}
	for c = 65, 90 do
		local two = Places.marks(P .. "Pair" .. string.char(c))
		if #two >= 2 then
			table.insert(pairs_, two)
		end
		local way = Places.marks(P .. "Walk" .. string.char(c))
		if #way >= 2 then
			table.insert(walks, { way = way, at = 1 })
			if #way >= 6 then -- a long round has room for two
				table.insert(walks, { way = way, at = 1 + #way // 2 })
			end
		end
	end
	for _, n in Places.marks(P .. "Sit") do
		table.insert(sits, n)
	end
	for _, n in Places.marks(P .. "Phone") do
		table.insert(phones, n)
	end
	for _, n in Places.marks(P .. "Stand") do
		table.insert(stands, n)
	end
	local groups = { { pairs_, 2 }, { walks, 1 }, { sits, 1 }, { phones, 1 }, { stands, 1 } } -- in turn one of each kind, so that a small crowd is a mixed one, too
	local n, any = 0, true
	local own, by = {}, {} -- first the ones who have a mark with a name
	for mark in S.data do
		if string.sub(mark, 1, #P) ~= P and Acting.place(mark) then
			table.insert(own, mark)
		end
	end
	table.sort(own)
	for _, mark in own do
		if n < most then
			n += 1
			local x = S.data[mark]
			local me = person(S, mark, n, x.sits and "sit_chair" or x.way and "walk" or "stand")
			by[mark] = me
			if x.sits then
				Acting.seat(me, mark, me.model:GetAttribute("Pose"), true)
			end
			if x.way then
				me.way, me.at = x.way, 1
			end
			local o = x.with and by[x.with]
			if o and not o.with then
				o.with, me.with, o.leads = me, o, true
			end
		end
	end
	while any and n < most do
		any = false
		for g, x in groups do
			local one = x[1][1]
			if one and n + x[2] <= most then
				any = true
				table.remove(x[1], 1)
				n += x[2]
				if g == 1 then
					local a, b = person(S, one[1], n, "stand"), person(S, one[2], n + 4, "stand")
					a.with, b.with, a.leads = b, a, true
				elseif g == 2 then
					local me = person(S, one.way[one.at], n, "walk")
					me.way, me.at = one.way, one.at
				elseif g == 3 then
					local me = person(S, one, n, "sit_chair")
					Acting.seat(me, one, me.model:GetAttribute("Pose"), true)
				else
					person(S, one, n, g == 4 and (n % 2 == 0 and "on_phone" or "read_phone") or "stand")
				end
			end
		end
	end
	-- two chairs at one table: they sit there together
	for i, a in S.people do
		for j = i + 1, #S.people do
			local b = S.people[j]
			if a.seat and b.seat and not a.with and not b.with and (a.hrp.Position - b.hrp.Position).Magnitude < 6 and a.hrp.CFrame.LookVector:Dot(b.hrp.CFrame.LookVector) < -0.4 then
				a.with, b.with, a.leads = b, a, true
			end
		end
	end
	for _, h in Places.marks(P .. "Hide") do -- who stands next to it takes it
		local best, d
		for _, me in S.people do
			local x = (me.hrp.Position - Acting.place(h).Position).Magnitude
			if not me.hide and x < 16 and (not d or x < d) then
				best, d = me, x
			end
		end
		if best then
			best.hide = h
		end
	end
	for _, me in S.people do
		usual(me)
	end
end
local function empty(S)
	for _, me in S.people do
		Acting.over(me)
		me.walk:gone()
		me.model:Destroy()
	end
	table.clear(S.people)
end
local function line() -- a new row, nobody changes it while somebody goes through it
	local new = {}
	for _, S in squares do
		table.insert(new, S)
	end
	list = new
end
function Crowd.make(part)
	local who = part:GetAttribute("Who") or part.Name
	local data = Senses.data() or {}
	local man = (data.men or {})[who] or {}
	local top = Instance.new("Folder")
	top.Name = who
	top:SetAttribute("State", "calm")
	local prefix = man.marks or part:GetAttribute("marks") or who
	local S = { top = top, who = who, prefix = prefix, people = {}, data = (data.crowd or {})[who] or {}, exits = {}, load = {}, taken = {}, seed = math.random(0, 7), hears = man.hears or part:GetAttribute("hears") or 70, thinkIn = 0 }
	top.Parent = folder()
	for _, n in Places.marks(prefix .. "Exit") do
		table.insert(S.exits, n)
	end
	squares[top] = S
	line()
	Hub.add(top, part, function(on)
		S.held = on
		for _, me in S.people do
			me.walk:hold(on)
		end
	end, function(what, where)
		local cf = where and Acting.place(where)
		local from = cf and cf.Position + UP * 3 or S.from
		if what == "scare" then
			bang(S, from or part.Position, true)
		elseif what == "uneasy" then
			for _, me in S.people do
				goes(S, me, from, rnd(0.1, 1.2))
			end
		elseif what == "leave" then
			for _, me in S.people do
				goes(S, me, nil, rnd(0, 12))
			end
		end
	end)
	top.Destroying:Once(function()
		squares[top] = nil
		line()
		empty(S)
	end)
	fill(S, math.min(man.people or part:GetAttribute("people") or MOST, MOST))
	return top
end
function Crowd.loud(pos, reach) -- a noise of the world. A bottle: who is near looks there. Something really loud: a shot for them
	for _, S in list do
		if not S.held then
			local d = 1e9
			for _, me in S.people do
				d = math.min(d, (me.hrp.Position - pos).Magnitude)
			end
			if reach >= 60 and d < math.max(reach, S.hears) then
				bang(S, pos, false)
			else
				for _, me in S.people do
					if me.mind == "calm" and (me.hrp.Position - pos).Magnitude < reach then
						me.glance = { pos, now() + rnd(0.15, 0.5), now() + rnd(1.4, 2.6) }
					end
				end
			end
		end
	end
end

Hub.Alarm:Connect(function(m, s) -- men begin to shoot at each other near them
	if s == "combat" and m:GetAttribute("Gun") then
		local root = m:FindFirstChild("HumanoidRootPart")
		task.delay(rnd(0.8, 1.6), function()
			if root and root.Parent and not Hub.paused then
				Crowd.loud(root.Position, 60)
			end
		end)
	end
end)

-- ===== the clock
local function peek(me, y, t) -- people look up when you pass, and then away: better not to have seen anybody
	local g = me.glance
	if g then
		if t > g[3] then
			me.glance = nil
			if g[4] then
				me.glance = { me.hrp.Position + me.hrp.CFrame.LookVector * 5 - UP * 2.5, t, t + rnd(0.8, 1.6) }
			else
				set(me, "LookAt", me.gaze or nil)
			end
		elseif t >= g[2] then
			set(me, "LookAt", g[1])
		end
	elseif y and t > me.peekAt and (y.at - me.hrp.Position).Magnitude < 9 then
		me.peekAt = t + rnd(5, 11)
		me.glance = { "you", t, t + rnd(0.7, 1.4), true }
	end
end
local shotAt
local function think(S, y, t, shot)
	if shot then
		local d = 1e9
		for _, me in S.people do
			d = math.min(d, (me.hrp.Position - y.at).Magnitude)
		end
		if d < S.hears then
			bang(S, y.at, false)
		end
	end
	local gun = y and y.char:FindFirstChildOfClass("Tool")
	local left = 0
	for i = #S.people, 1, -1 do
		local me = S.people[i]
		if me.done then
			table.remove(S.people, i)
			Acting.over(me)
			me.walk:gone()
			me.model:Destroy()
		else
			left += 1
			if me.mind == "calm" then
				peek(me, y, t)
				if gun and (y.at - me.hrp.Position).Magnitude < 14 and math.abs(y.at.Y - me.hrp.Position.Y) < 6 and Senses.clear(me.hrp.Position + UP * 1.4, y.chest) then
					goes(S, me, y.at, rnd(0.2, 0.6)) -- a man with a gun in his hand: they have seen nothing and go
				end
			end
			if S.runs and (me.mind == "calm" or me.mind == "goes") then
				for _, o in S.people do
					if o.mind == "runs" and o.walk.speed > 6 and (o.hrp.Position - me.hrp.Position).Magnitude < 13 then
						run(S, me, S.from or o.hrp.Position, rnd(0.2, 0.6))
						break
					end
				end
			end
		end
	end
	if left == 0 and not S.told then
		S.told = true
		Hub.reached(S.top, "empty")
	end
end
RunService.Heartbeat:Connect(function(dt)
	if #list == 0 or Hub.paused then
		return
	end
	local t = now()
	local y = Senses.you()
	local shot = y and shotAt ~= nil and y.shotAt ~= shotAt and not y.plr:GetAttribute("ShotQuiet")
	shotAt = y and y.shotAt or shotAt
	for _, S in list do
		if not S.held then
			for _, me in S.people do
				if me.job or me.walk.mode or not me.hrp.Anchored then
					Acting.live(me, t, dt)
				end
			end
			S.thinkIn -= dt
			if S.thinkIn <= 0 or shot then
				S.thinkIn = 0.2
				think(S, y, t, shot)
			end
		end
	end
end)

return Crowd
