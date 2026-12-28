-- decides from measured frame times which graphics level fits this phone. Pure numbers, no Roblox in here, so it runs in the lab
local Judge = {}
Judge.__index = Judge

Judge.GOOD = 0.0178 -- s per frame: a steady 60
Judge.OK = 0.0225 -- s: 45 per second, below that a level is too heavy
Judge.POOR = 0.036 -- s: 28 per second, only then the emergency step under Low
Judge.WINDOW = 4 -- s of play that are judged together

-- mean without the slowest 5 %. Not the median: with vsync 20 ms of work show up as 16.7, 16.7, 33.3 and the median would say 16.7
function Judge.mean(list)
	local t = table.clone(list)
	table.sort(t)
	local n = math.max(1, math.floor(#t * 0.95))
	local sum = 0
	for i = 1, n do
		sum += t[i]
	end
	return sum / n
end

-- behind the loading screen. measure(level) switches to the level and gives back a list of frame times.
-- gives back the level, its time per frame, and true when something holds the phone at 30
function Judge.pick(measure)
	local high = Judge.mean(measure(3))
	if high <= Judge.GOOD then
		return 3, high
	end
	local medium = Judge.mean(measure(2))
	if medium <= Judge.OK then
		return 2, medium
	end
	local low = Judge.mean(measure(1))
	if low > high * 0.94 and high < 0.0345 then -- nothing helped: something holds the phone at 30 (battery saver), not our picture
		return 2, low, true
	end
	return 1, low
end

function Judge.new(level, held)
	return setmetatable({ level = level, held = held, list = {}, time = 0, slow = 0, rough = 0, wait = 0 }, Judge)
end

-- do not judge the next seconds: a level was switched, a scene began, the app came back
function Judge:rest(seconds)
	self.wait = math.max(self.wait, seconds)
	table.clear(self.list)
	self.time = 0
end

-- one frame of play. Gives back the new level when it is time to step down, else nil. Never goes up by itself: that would flap
function Judge:frame(dt)
	if self.wait > 0 then
		self.wait -= dt
		return nil
	elseif dt > 0.5 then -- the app was away
		self:rest(1)
		return nil
	end
	table.insert(self.list, dt)
	self.time += dt
	if self.time < Judge.WINDOW then
		return nil
	end
	local mean, late = Judge.mean(self.list), 0
	for _, d in self.list do
		late += d > 0.04 and 1 or 0
	end
	local limit = self.held and 0.042 or self.level > 1 and Judge.OK or Judge.POOR
	self.slow = mean > limit and self.slow + 1 or 0
	self.rough = late / #self.list > 0.06 and self.rough + 1 or 0
	table.clear(self.list)
	self.time = 0
	if self.level > 0 and (self.slow >= 2 or self.rough >= 3 and self.level > 1) then
		-- the last step down changed nothing and it stands at 30: something holds the phone there, not our picture. Stay
		if self.level == 2 and self.from and self.from < 0.0345 and mean > 0.031 and mean > self.from * 0.94 and mean < 0.0345 then
			self.held, self.slow, self.rough = true, 0, 0
			return nil
		end
		self.from = mean
		self.level -= 1
		self.slow, self.rough = 0, 0
		self:rest(2)
		return self.level
	end
	return nil
end

return Judge
