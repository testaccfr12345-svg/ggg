local V3, CF = Vector3.new, CFrame.new
local S = {}
local function line(v, o) -- walks straight, starts and stops
	o = o or {}
	local secs = o.secs or 6
	return { secs = secs, who = o.who, step = function(t, q, st)
		st.z = st.z or 0
		local w = 0
		local a, b = o.from or 1, o.to or secs - 1.6
		if t >= a and t < b then
			w = v * math.min(1, (t - a) / 0.3)
		elseif t >= b then
			w = v * math.max(0, 1 - (t - b) / 0.35)
		end
		st.z -= w / 60
		q.at = CF(0, 3, st.z)
		q.gait, q.mood = o.gait, o.mood
	end }
end
S.stand = { secs = 12, step = function(t, q) end }
S.walk = line(3)
S.walk_w = line(2.8, { who = { name = "w", woman = true, seed = 3 } })
S.tired = line(2.3, { mood = "tired" })
S.fast = line(5)
S.run = line(12.5)
S.scared = line(12.5, { mood = "afraid" })
S.old = line(1.9, { who = { name = "o", old = true, seed = 9 } })
S.limp = line(2, { gait = "wounded_free" })
S.sneak = line(2.6, { gait = "sneaking" })
S.back = line(-2.2)
S.turn = { secs = 8, step = function(t, q)
	local a = t < 1 and 0 or t < 2 and (t - 1) * 1.57 or t < 4 and 1.57 or t < 6 and 1.57 - (t - 4) * 1.57 or -1.57
	q.at = CF(0, 3, 0) * CFrame.Angles(0, a, 0)
end }
S.sit = { secs = 9, step = function(t, q, st)
	local seat = CF(0, 1.5, 1.25)
	local z = 0
	if t > 1.5 then z = 1.25 * math.clamp((t - 1.5) / 1.1, 0, 1) end
	if t > 6 then z = 1.25 * (1 - math.clamp((t - 6) / 0.9, 0, 1)) end
	q.at = CF(0, 3, z)
	q.seat = seat
	q.pose = t > 1.5 and t < 6 and "sit_chair" or "stand"
end }
S.circle = { secs = 8, step = function(t, q, st)
	st.a = (st.a or 0) + (t > 1 and 0.9 or 0) / 60
	st.p = st.p or V3(0, 3, 0)
	local look = CFrame.Angles(0, st.a, 0)
	if t > 0.5 then st.p += look.LookVector * 3 / 60 end
	q.at = CF(st.p) * look
end }
for name, p in Life.POSES do
	S["p_" .. name] = { secs = 2.5, fps = 60, who = { name = "x", seed = 5 }, step = function(t, q)
		q.pose = t > 0.1 and name or "stand"
		if p.seat then
			local h = name == "sit_floor" and 0 or p.car and 1.2 or 1.5
			q.seat = CF(0, h, 0)
		end
		q.look = V3(0, 4.4, -12)
	end }
end
for i, mood in { "calm", "tired", "afraid", "angry", "cold", "sad" } do
	S["talk_" .. mood] = { secs = 9, who = { name = "t" .. mood, seed = 20 + i }, step = function(t, q, st)
		q.look, q.mood = V3(0.5, 4.4, -7), mood
		if t > 0.5 and t < 7.5 then
			st.talk = st.talk or { id = "L1", len = 7 }
			st.talk.t, st.talk.loud = t - 0.5, 0.5
			q.talk = st.talk
		else
			q.talk = nil
		end
	end }
end
for name, a in Life.ACTS do
	if a.name ~= name then continue end
	local len = math.min(a.len, 5)
	S["a_" .. name] = { secs = len + 1.4, fps = 60, who = { name = "x", seed = 5 }, step = function(t, q, st)
		q.look = V3(1.5, 4.4, -9)
		if t >= 0.4 then
			q.act, q.actT = name, t - 0.4
			if a.lasts then q.actLen = len end
			if a.pose == nil and t - 0.4 > (a.lasts and len or a.len) then q.act = nil end
		end
		if name == "rub_knee" then q.pose, q.seat = "sit_chair", CF(0, 1.6, 0) end
		if name == "pull_bolt" then q.hold = "rifle" end
		if name == "scoop" then q.pose = "shovel" end
		if name == "turn_page" or name == "shut_book" then q.pose = "read" end
		if name == "stand_up" then q.pose = t < 0.4 and "sit_chair" or "stand" end
		if name == "get_up" then q.pose = t < 0.4 and "lie" or "stand" end
		if name == "ring" or name == "hang_up" then q.hold = "phone" end
		if name == "lower_gun" then q.hold = "pistol" q.pose = t < 0.4 and "pistol_aim" or "stand" end
		if name == "put_away" then q.hold = t < 0.95 and "pistol" or nil q.pose = t < 0.4 and "pistol_low" or "stand" end
		if name == "raise_gun" or name == "reload" then q.hold = "rifle" q.pose = "rifle_low" end
		if name == "draw_pistol" then q.hold = t > 0.75 and "pistol" or nil q.pose = t > 1.4 and "pistol_low" or "stand" end
		if name == "hang_up" and t < 0.4 then q.pose = "on_phone" elseif name == "hang_up" then q.pose = nil end
		if name == "take" or name == "put" then q.hold = "box" q.pose = (name == "take") == (t > 0.75) and "carry_box" or "stand" end
		if a.name == "stumble" or a.name == "slip" or a.name == "jump" or a.name == "land" or a.name == "vault" or a.name == "slide" then
			st.z = (st.z or 0) - 9 / 60
			local y = 3
			if a.flies and t > 0.4 and t < 0.4 + a.len then local u = (t - 0.4) / a.len y = 3 + 3.2 * 4 * u * (1 - u) * 0.7 end
			q.at = CF(0, y, st.z)
		end
	end }
end
for _, h in { "phone", "light", "pistol", "rifle", "shotgun", "uzi", "box", "bag", "knife", "book", "cup", "laptop" } do
	S["h_" .. h] = { secs = 5, who = { name = "h", seed = 8 }, step = function(t, q, st)
		q.hold = h
		q.look = V3(0, 4.4, -12)
		st.z = st.z or 0
		local w = t > 2 and t < 4 and 3 or 0
		st.z -= w / 60
		q.at = CF(0, 3, st.z)
	end }
end
S.aim = { secs = 8, who = { name = "aim", seed = 8 }, step = function(t, q, st)
	q.hold, q.pose = "pistol", t > 1 and "pistol_aim" or "pistol_low"
	local a = t < 3 and 0 or t < 5 and (t - 3) * 1.1 or 2.2
	q.aimAt = V3(-math.sin(a) * 15, 4.4 + math.sin(t) * 2, -math.cos(a) * 15)
	q.look = q.aimAt
end }
for _, g in { "pistol", "rifle", "shotgun", "uzi" } do
	S["r_" .. g] = { secs = 4.5, who = { name = "aim", seed = 8 }, step = function(t, q, st)
		q.hold, q.pose = g, g .. "_low"
		q.reload = t > 0.5 and t < 3.3 and (t - 0.5) / 2.8 or nil
	end }
end
local function stair(x, z, y) -- 8 steps of 0.55 x 1.15 up, a landing, then down again
	local d = -z - 4
	if d < 0 then return 0 end
	local up = math.min(8, math.floor(d / 1.15) + 1)
	local e = d - 8 * 1.15 - 5
	if e > 0 then up = math.max(0, 8 - math.floor(e / 1.15) - 1) end
	return up * 0.55
end
local function slope(z)
	local d = -z - 4 + 0.6
	local up = math.clamp(d / 1.15, 0, 8)
	local e = d - 8 * 1.15 - 5
	if e > 0 then up = math.clamp(8 - e / 1.15, 0, 8) end
	return up * 0.55
end
S.stairs = { secs = 13, step = function(t, q, st)
	st.z = st.z or 0
	local w = t > 0.8 and st.z > -27 and 2.7 or 0
	st.w = (st.w or 0) + math.clamp(w - (st.w or 0), -0.15, 0.12)
	st.z -= st.w / 60
	q.at = CF(0, 3 + slope(st.z), st.z)
	q.ground = stair
end }
for _, g in { "pistol", "rifle", "shotgun", "uzi" } do
	S["aim_" .. g] = { secs = 6, who = { name = "aim", seed = 8 }, step = function(t, q, st)
		q.hold, q.pose = g, t > 1 and t < 5 and g .. "_aim" or g .. "_low"
		q.aimAt = V3(0, 4.4, -15)
		q.look = q.aimAt
	end }
end
S.talkphone = { secs = 8, who = { name = "MARCO", seed = 3 }, step = function(t, q, st) -- he talks into his phone: that hand stays at his ear
	q.at, q.mood = CF(0, 3, 0), "calm"
	if t > 0.5 then
		q.pose, q.hold, q.act, q.actT, q.actLen = "on_phone", "phone", "talk", t - 0.5, 6.5
	end
end }
return S
