-- THE HIT: a person without a gun who does one thing after the other (ServerScriptService.Acting). ActorAI (brains) and Crowd (squares) use it, Walker gives the legs.
-- me = { model hrp hum walk who stroll } + what ready() adds. A job is a coroutine, one at a time; a new one simply takes the place of the old one.
-- All times are Hub.now(): in the pause, and while somebody has him by the neck, everything stands still.
--   ready(me)      begin(me, name, fn, ...)      pause(me, s)      later(me, s, fn)      live(me, t, dt) every frame      over(me)
--   set(me, attribute, value)   act(me, name, seconds, hold)   pose(me, name)   look(me, at)      only write attributes (bible 5): the client draws them
--   turnTo(me, point or yaw, quick)   step(me, goal, o)   travel(me, where, o)   rise(me, quick)   seat(me, where, pose, atOnce)     wait inside of a job until it is done
--   place(where) -> CFrame of the feet      name(where)      trait(where, key)      point(at) -> Vector3 of what somebody looks at
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local Hub = require(SSS:WaitForChild("EnemyHub"))
local Senses = require(SSS:WaitForChild("Senses"))
local Walker = require(SSS:WaitForChild("Walker"))
local Places = require(RS:WaitForChild("Places"))

local now = Hub.now
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local Acting = {}
Acting.BASE = {} -- poses that go on (PeopleLife Life.POSES); everything else is an act on top of one
for _, n in { "stand", "stand_wide", "lean_wall", "lean_rail", "sit_chair", "sit_stool", "sit_car", "drive", "kneel", "crouch", "lie", "work_bench", "type", "hands_table", "arms_crossed", "on_phone", "read_phone", "guard", "carry_box", "carry_bag", "hands_up", "hold_wall", "warm", "atback", "feed", "balance", "pistol_low", "pistol_aim", "rifle_low", "rifle_aim", "shotgun_low", "shotgun_aim", "uzi_low", "uzi_aim",
	"carry_things", "count", "fix", "hand_up", "hands_back", "hands_belt", "hands_front", "hands_head", "hands_pocket", "hang", "hold_arm", "kneel_both", "light_low", "light_up", "rope", "sit_back", "sit_floor", "sit_lean", "sit_table", "sweep", "umbrella", "write" } do
	Acting.BASE[n] = true
end

-- ===== places
local function place(where: any) -- where somebody's feet stand there, turned to where one looks
	if typeof(where) == "Instance" then
		local part = where :: BasePart
		local low = part.CFrame * CFrame.new(0, -part.Size.Y / 2, 0)
		local look = low.LookVector * FLAT
		return look.Magnitude > 0.05 and CFrame.lookAt(low.Position, low.Position + look) or CFrame.new(low.Position)
	elseif typeof(where) == "CFrame" then
		return where
	elseif typeof(where) == "Vector3" then
		return CFrame.new(where)
	elseif type(where) == "string" then
		local p = Hub.mark(where)
		return p and place(p) or Places.mark(where)
	end
	return nil
end
Acting.place = place
function Acting.name(where)
	return typeof(where) == "Instance" and where.Name or type(where) == "string" and where or nil
end
local name = Acting.name
function Acting.trait(where, key) -- what the map (attribute of the part) or the mission (field of the mark) says about a mark
	local n = name(where)
	local p = typeof(where) == "Instance" and where or n and Hub.mark(n)
	local v = p and p:GetAttribute(key)
	if v == nil and n then
		local marks = (Senses.data() or {}).marks
		v = marks and marks[n] and marks[n][string.lower(key)]
	end
	return v
end
function Acting.point(at)
	if at == "you" then
		local y = Senses.you()
		return y and y.head
	elseif typeof(at) == "Vector3" then
		return at
	elseif type(at) == "string" then
		local m = Places.man(at)
		local head = m and m:FindFirstChild("HumanoidRootPart")
		if head then
			return head.Position + UP * 1.4
		end
		local cf = place(at)
		return cf and cf.Position + UP * 4
	end
	return nil
end

-- ===== one thing after the other
function Acting.ready(me)
	me.soon, me.wake, me.job, me.args, me.doing = {}, 0, nil, nil, nil
end
function Acting.begin(me, what, fn, ...)
	local before = me.job
	me.job, me.doing, me.wake, me.args = coroutine.create(fn), what, 0, table.pack(me, ...)
	me.walk:stop()
	if before and coroutine.running() == before then
		coroutine.yield() -- the one who called this is over
	end
end
local function pause(me, s)
	me.wake = now() + s
	coroutine.yield()
end
Acting.pause = pause
function Acting.later(me, s, fn)
	table.insert(me.soon, { now() + s, fn })
end
function Acting.over(me)
	me.job, me.args, me.doing = nil, nil, nil
	table.clear(me.soon)
end
function Acting.live(me, t, dt)
	me.walk:step(dt)
	for i = #me.soon, 1, -1 do
		local s = me.soon[i]
		if s and t >= s[1] then
			table.remove(me.soon, i)
			s[2]()
		end
	end
	local co = me.job
	if co and t >= me.wake then
		local a = me.args
		me.args = nil
		local ok, err
		if a then
			ok, err = coroutine.resume(co, table.unpack(a, 1, a.n))
		else
			ok, err = coroutine.resume(co)
		end
		if not ok then
			warn("people: " .. tostring(me.who) .. " (" .. tostring(me.doing) .. "): " .. tostring(err) .. "\n" .. debug.traceback(co))
		end
		if me.job == co and coroutine.status(co) == "dead" then
			me.job, me.doing = nil, nil
		end
	end
end
local function await(me, start) -- start(done) begins something of his legs
	local w = me.walk
	while w.mode == "glide" or w.mode == "leap" or w.mode == "line" do -- nobody stops in the air
		pause(me, 0.03)
	end
	local co, over, good = me.job, false, false
	start(function(ok)
		over, good = true, ok
		if me.job == co then
			me.wake = 0
		end
	end)
	while not over do
		me.wake = 1e12
		coroutine.yield()
	end
	return good
end
Acting.await = await

-- ===== what one sees of him
local function set(me, k, v)
	if me.model:GetAttribute(k) ~= v then
		me.model:SetAttribute(k, v)
	end
end
Acting.set = set
local function act(me, what, len, hold)
	if hold ~= nil then
		set(me, "Hold", hold)
	end
	me.model:SetAttribute("Act", what)
	me.model:SetAttribute("ActLen", len or 1)
	me.model:SetAttribute("ActAt", now()) -- the last one: who listens to it knows the other two already
end
Acting.act = act
local function pose(me, what)
	set(me, "Pose", what)
end
local function finished(me, what) -- sit_down and stand_up leave him in a pose of their own: that ends here, from now on Pose says it
	if me.model:GetAttribute("Act") == what then
		me.model:SetAttribute("Act", nil)
	end
end
Acting.pose = pose
function Acting.look(me, at) -- where eyes and head go: "you", WHO, a mark, a point, another person (table). nil = as he likes, false = straight ahead
	if typeof(at) == "Instance" then
		at = at.Name
	elseif type(at) == "table" then
		at = at.hrp.Position + UP * 1.4
	end
	me.gaze, me.glance = at, nil
	set(me, "LookAt", at or nil)
end
function Acting.gait(me, speed)
	local mood = me.model:GetAttribute("Mood")
	set(me, "Gait", speed > 9 and (mood == "afraid" and "run_scared" or "run") or speed > 3.9 and "fast" or mood == "tired" and "tired" or "calm")
end

-- ===== legs
function Acting.turnTo(me, to, quick)
	return await(me, function(done)
		me.walk:turn(to, done, quick)
	end)
end
function Acting.step(me, goal, o) -- the bare walk
	if o.gait then
		set(me, "Gait", o.gait)
	else
		Acting.gait(me, o.speed or 3)
	end
	me.moving, me.moveGoal = true, goal + UP * 3
	local ok = await(me, function(done)
		o.done = done
		me.walk:go(goal, o)
	end)
	me.moving = false
	return ok
end
function Acting.rise(me, quick)
	local s = me.seat
	if not s then
		return
	end
	local len = quick and 0.6 or 0.9
	await(me, function(done)
		me.seat = nil
		act(me, "stand_up", len)
		pose(me, "stand")
		me.walk:glide(s.front, len, done)
	end)
	finished(me, "stand_up")
	set(me, "Seat", nil)
end
local around = OverlapParams.new()
around.FilterType, around.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
local function front(cf) -- where he stands before he sits down: in front of it, or beside it when there is a table
	local list = { workspace:FindFirstChild("Enemies") or workspace.CurrentCamera, workspace:FindFirstChild("Crowd") }
	around.FilterDescendantsInstances = list
	for _, p in workspace:GetPartBoundsInBox(cf * CFrame.new(0, 1.3, 0.2), Vector3.new(0.8, 2.2, 0.8), around) do
		table.insert(list, p) -- the chair itself is not in his way
	end
	around.FilterDescendantsInstances = list
	for _, v in { { 0, -1.2 }, { 1.7, 0 }, { -1.7, 0 }, { 1.7, 0.7 }, { -1.7, 0.7 }, { 1.7, -1.2 }, { -1.7, -1.2 }, { 0, -2 }, { 2.2, 1.2 }, { -2.2, 1.2 } } do
		local at = cf * CFrame.new(v[1], 0, v[2])
		if Walker.floor(at.Position) and #workspace:GetPartBoundsInBox(at * CFrame.new(0, 2.5, 0), Vector3.new(2.2, 3.6, 2.2), around) == 0 then -- he turns there, so as wide as deep
			return at
		end
	end
	return cf * CFrame.new(0, 0, -1.2)
end
local function hidden(me, goal) -- you can not see how he disappears here and stands there
	local y = Senses.you()
	return not y or (y.at - me.hrp.Position).Magnitude > 200 and (y.at - goal).Magnitude > 200 or not Senses.clear(y.head, me.hrp.Position + UP * 1.2) and not Senses.clear(y.head, goal + UP * 4)
end
function Acting.travel(me, where, o) -- he always gets there: a story can not wait for somebody who finds no way
	local cf = place(where)
	if not cf then
		return false
	end
	Acting.rise(me)
	local d = cf.Position - me.hrp.Position + UP * 3
	if (d * FLAT).Magnitude > 0.25 or math.abs(d.Y) > 2.5 then
		local ok
		for _ = 1, 3 do
			ok = Acting.step(me, cf.Position, table.clone(o))
			local left = cf.Position - me.hrp.Position + UP * 3
			local gap = (left * FLAT).Magnitude
			if not ok and math.abs(left.Y) < 1.5 and (gap < 1.6 or gap < 2.5 and Senses.clear(me.hrp.Position, cf.Position + UP * 3)) then -- the mark is close to a wall: the last step goes sideways
				await(me, function(done)
					me.walk:glide(cf, 0.3 + gap * 0.25, done)
				end)
				ok = true
			end
			if ok then
				break
			end
			pause(me, 0.6)
		end
		if not ok then
			local stop = now() + 12
			while now() < stop and not hidden(me, cf.Position) do
				pause(me, 0.4)
			end
			warn(string.format("people: %s finds no way from %s to %s", tostring(me.who), tostring(me.hrp.Position), name(where) or tostring(cf.Position)))
			me.walk:put(cf)
		end
	end
	if o.face ~= false then
		Acting.turnTo(me, cf.Position + cf.LookVector * 50)
	end
	return true
end
function Acting.seat(me, where, how, atOnce) -- the mark is the middle of the seat, on the floor under it
	local cf = place(where)
	if not cf then
		return
	end
	local from = Acting.trait(where, "From")
	local stand = from and place(from) or front(cf)
	stand = CFrame.new(stand.Position) * cf.Rotation
	how = how or Acting.trait(where, "Pose") or "sit_stool"
	if me.seat and (me.seat.cf.Position - cf.Position).Magnitude < 0.5 then
		pose(me, how)
		return
	elseif atOnce then
		me.walk:put(cf)
		me.walk:fix()
		me.seat = { cf = cf, front = stand }
	else
		Acting.travel(me, stand, { speed = me.stroll })
		await(me, function(done)
			me.seat = { cf = cf, front = stand }
			act(me, "sit_down", 1.1)
			set(me, "Seat", name(where))
			me.walk:glide(cf, 1.1, done, true)
		end)
	end
	set(me, "Seat", name(where))
	pose(me, how)
	finished(me, "sit_down")
end

return Acting
