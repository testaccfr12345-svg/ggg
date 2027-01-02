-- plays the three small games with a thumb out of numbers (run by run.py rules). Rules = src/shared/PuzzleRules.lua, put in front of this file
local bad, told = 0, {}
local function check(ok, what)
	if not ok then
		bad += 1
		told[what] = (told[what] or 0) + 1
	end
end
local function sum(list)
	local s, m = 0, 0
	for _, x in list do
		s += x
		m = math.max(m, x)
	end
	return s / #list, m
end
local function noise(a)
	return (math.random() - 0.5) * 2 * a
end
local DT = 1 / 60

-- ===== HACK: looks for a second or two, then draws the way with a thumb that shakes
local function plan(h) -- the shortest way, as he sees it
	local from, list, i = { [h.from] = 0 }, { h.from }, 1
	while list[i] do
		local f = list[i]
		if f == h.to then
			break
		end
		local c, r = h:where(f)
		for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local c2, r2 = c + d[1], r + d[2]
			if c2 >= 1 and c2 <= h.w and r2 >= 1 and r2 <= h.h then
				local g = h:at(c2, r2)
				if not h.dark[g] and not from[g] then
					from[g] = f
					list[#list + 1] = g
				end
			end
		end
		i += 1
	end
	local way, f = {}, h.to
	while f ~= 0 and f do
		table.insert(way, 1, f)
		f = from[f]
	end
	return way
end
for level = 1, 3 do
	local times, tries, ways, lights = {}, {}, {}, {}
	for game = 1, 1500 do
		local h = Rules.hack(level)
		check(h.long ~= nil and h.dark[h.from] == nil and h.dark[h.to] == nil, "hack " .. level .. ": no way through")
		ways[#ways + 1] = h.long
		local t, n = 0, 0
		local clumsy = math.random() < 0.25 -- one of four gets it wrong the first time
		while not h.done and t < 200 do
			n += 1
			local look = 1.2 + math.random() * 2.2 + level * 0.5
			local gone = false
			while look > 0 do
				look -= DT
				t += DT
				local e = h:step(DT)
				gone = gone or e == "late"
			end
			if not gone and not h.locked then
				local way = plan(h)
				local x, y = -0.2, select(2, h:where(h.from)) - 0.5
				h:down(x, y)
				local broke
				for i, f in way do
					local c, r = h:where(f)
					local gx, gy = c - 0.5 + noise(0.2), r - 0.5 + noise(0.2)
					if clumsy and n == 1 and i == math.ceil(#way / 2) then -- goes straight on into the dark
						for g in h.dark do
							local c2, r2 = h:where(g)
							gx, gy = c2 - 0.5, r2 - 0.5
						end
					end
					local steps = math.max(1, math.floor(0.12 / DT + math.random(0, 4)))
					for s = 1, steps do
						local e = h:move(x + (gx - x) * s / steps, y + (gy - y) * s / steps)
						t += DT
						local e2 = h:step(DT)
						if e == "dark" or e2 == "late" then
							broke = true
							break
						end
						if e == "done" then
							break
						end
					end
					x, y = gx, gy
					if broke or h.done then
						break
					end
				end
				if not h.done and not broke then
					h:up()
				end
			end
			while h.locked do
				t += DT
				h:step(DT)
			end
		end
		check(h.done, "hack " .. level .. ": not possible in 200 s")
		times[#times + 1] = t
		tries[#tries + 1] = n
	end
	local a, m = sum(times)
	print(string.format("HACK  level %d: shortest way %.1f fields, solved in %.1f s (longest %.1f), tries %.2f", level, (sum(ways)), a, m, (sum(tries))))
end
do -- keys, the same boards
	local h = Rules.hack(3)
	h:key(1, 0)
	local way = plan(h)
	if #h.line == 0 then -- the field beside the first one was dark
		while h.locked do h:step(DT) end
	end
	h:up()
	for _ = 1, 70 do h:step(DT) end
	h.line = { h.from }
	h.touched = true
	for i = 2, #way do
		local a, b = { h:where(way[i - 1]) }, { h:where(way[i]) }
		h:key(b[1] - a[1], b[2] - a[2])
	end
	check(h.done, "hack: keys do not get there")
	-- back over himself
	local g = Rules.hack(1)
	local w = plan(g)
	g:down(-0.1, select(2, g:where(g.from)) - 0.5)
	for i = 1, 3 do
		local c, r = g:where(w[i])
		g:move(c - 0.5, r - 0.5)
	end
	check(#g.line == 3, "hack: three fields, line has " .. #g.line)
	local c, r = g:where(w[1])
	g:move(c - 0.5, r - 0.5)
	check(#g.line == 1, "hack: back to the first field, line has " .. #g.line)
	g:move(select(1, g:where(w[2])) - 0.5, select(2, g:where(w[2])) - 0.5)
	g:up()
	for _ = 1, 30 do g:step(DT) end
	check(#g.line == 2, "hack: the line waits for the finger")
	c, r = g:where(w[2])
	g:down(c - 0.4, r - 0.6)
	c, r = g:where(w[3])
	g:move(c - 0.5, r - 0.5)
	check(#g.line == 3, "hack: goes on where he stopped, line has " .. #g.line)
	g:up()
	for _ = 1, 70 do g:step(DT) end
	check(#g.line == 0 and not g.touched, "hack: finger up for more than a second")
end

-- ===== PICK: the thumb goes up at an even speed and stops a reaction time after the click
for level = 1, 3 do
	local times, slips = {}, {}
	for game = 1, 1500 do
		local p = Rules.pick(level)
		local t, want, stop, rest = 0, 0, nil, 0
		local react, speed = 0.16 + math.random() * 0.14, 0.42 + math.random() * 0.25
		local careful = 1
		while not p.done and t < 200 do
			t += DT
			if rest > 0 then
				rest -= DT
				want = 0
			elseif stop then
				if t >= stop then
					speed = 0
				end
				want += speed * DT * careful
			else
				want += speed * DT * careful
			end
			p:want(want + noise(0.004))
			local e = p:step(DT)
			if e == "click" then
				stop = t + react * 0.6 -- he sees it coming
			elseif e == "set" or e == "slip" or e == "fell" then
				stop, want, rest = nil, 0, (e == "set" and 0.35 or 0.5) + p.busy
				speed = 0.42 + math.random() * 0.25
				if e ~= "set" then
					careful = math.max(0.35, careful * 0.75)
				end
			end
		end
		check(p.done, "pick " .. level .. ": not possible in 200 s")
		times[#times + 1] = t
		slips[#slips + 1] = p.slips
	end
	local a, m = sum(times)
	print(string.format("PICK  level %d: open in %.1f s (longest %.1f), slips %.2f", level, a, m, (sum(slips))))
end

-- ===== DIAL: turns with a thumb, listens, goes slower when it trembles, stops
for level = 1, 3 do
	for _, known in { false, true } do
		local times, slips = {}, {}
		for game = 1, 800 do
			local d = Rules.dial(level, nil, known and { 9, 17, 30 } or nil)
			local t, v, gone, was, peak = 0, 0, 0, 1, 0
			local quick = 34 + math.random() * 26
			while not d.done and t < 300 do
				t += DT
				local n = d.near
				if d.n ~= was then
					was, gone, peak = d.n, 0, 0
				end
				gone += v * DT
				local goal = gone > 110 and 26 or quick -- once around and nothing heard: slower
				if n > 0.04 then
					goal = math.max(4, 16 * (1 - n))
				end
				if known and d.n ~= 2 then -- he knows the number: quick until it is near
					local far = (d.way == 1 and d.pos - d.list[d.n] or d.list[d.n] - d.pos) % 100
					goal = far > 14 and quick * 1.4 or 14
				end
				peak = math.max(peak * 0.995, n)
				if n > 0.93 then
					goal, peak = 0, 1
				elseif peak > 0.6 and n < peak * 0.55 then -- too far: slowly back until it trembles again
					goal = -5
				end
				v += (goal - v) * (1 - math.exp(-12 * DT))
				if math.abs(v) < 0.6 then v = 0 end
				d:turn(v * d.way * DT)
				d.ticks, d.deep = 0, false
				d:step(DT)
			end
			check(d.done, "dial " .. level .. ": not possible in 300 s")
			times[#times + 1] = t
			slips[#slips + 1] = d.slips
		end
		local a, m = sum(times)
		print(string.format("DIAL  level %d%s: open in %.1f s (longest %.1f), slips %.2f", level, known and ", numbers 9 17 30" or "", a, m, (sum(slips))))
	end
end
do -- goes on where he stopped; too fast; the wrong way round
	local d = Rules.dial(1, nil, { 9, 17, 30 })
	for _ = 1, 91 * 4 do d:turn(0.25) d:step(DT) end
	check(math.abs(d.pos - 9) < 0.01, "dial: 91 to the right is not 9 but " .. d.pos)
	for _ = 1, 60 do d:step(DT) end
	check(d.n == 2 and d.way == -1, "dial: 9 did not fall")
	local e = Rules.dial(1, nil, nil, d:state())
	check(e.n == 2 and e.pos == d.pos and e.list[3] == 30, "dial: does not remember")
	e:turn(-8)
	for _ = 1, 60 do e:step(DT) end
	check(e.n == 3, "dial: 17 after 8 to the left did not fall")
	local slip = false
	for _ = 1, 30 do e:turn(4) slip = slip or e:step(DT) == "slip" end
	check(slip, "dial: nobody can turn it too fast")
	for _ = 1, 120 do e:step(DT) end
	local f = Rules.dial(1, nil, { 60, 20, 40 })
	for _ = 1, 60 * 4 do f:turn(-0.25) f:step(DT) end -- the wrong way round
	for _ = 1, 90 do f:step(DT) end
	check(math.abs(f.pos - 60) < 0.01 and f.n == 1, "dial: 60 fell from the wrong side")
end
for what, n in told do
	print("WRONG " .. what .. (n > 1 and " (" .. n .. " times)" or ""))
end
do -- one number of three in this turn: it goes on from where the last one was
	local d = Rules.dial(1, nil, nil, { list = { 9, 17, 30 }, n = 2, pos = 9, angle = -9, last = 2 })
	check(d.way == -1 and not d.done, "dial: only the second number, to the left")
	local e
	for _ = 1, 8 do
		d:turn(-1)
		e = d:step(1 / 60)
	end
	for _ = 1, 90 do
		e = d:step(1 / 60) or e
	end
	check(e == "done" and d.done and d.n == 3, "dial: over after the second one, " .. tostring(e))
end
print(bad == 0 and "RULES OK" or "RULES: " .. bad .. " WRONG")
