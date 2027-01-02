-- THE HIT: the queue in front of all downloads (client, ReplicatedStorage.Fetch). A phone gets things in the order he needs them, not 700 at once: the buttons, the words and
-- what stands next to him come first. Without it the first real phone had no icons, no pictures and no sound for minutes (29 Dec 2026).
--   Fetch.job(list, rank) -> job      list = instances with pictures, meshes or sounds, rank 1 comes before rank 2. Does not yield, starts at once
--   job.done, job.all                 things that are through, also those that failed · job:stop() nobody needs the rest of it any more
--   Fetch.wait(job, seconds) -> boolean      yields until all of it is through
--   Fetch.report() -> { ok, failed, open, lost = { address = why } }     for the test line
local ContentProvider = game:GetService("ContentProvider")

local WORKERS, PACK = 8, 2 -- so many calls at the same time, so many things in one call
local AGAIN = 6 -- s, then what did not come is asked for one more time
local SLOW = 25 -- s for one call, then the next one begins and this one goes on beside it: one thing that hangs must not hold up the rest. It only counts as done when it is really here

local Fetch = { news = os.clock() } -- news = when the last thing came
local Job = {}
Job.__index = Job
local jobs, busy, number = {}, 0, 0
local state = {} -- address -> true (here) or the name of what went wrong

local function heard(id, status)
	local name = typeof(status) == "EnumItem" and status.Name or tostring(status)
	if name == "Success" then
		state[id] = true
	elseif name ~= "Loading" and name ~= "None" and state[id] ~= true then
		state[id] = name
	end
end
local function load(list, done) -- done(good) when it is really through, yields only until the next pack may begin
	local through = false
	task.spawn(function()
		local wrong = false
		local ok, err = pcall(ContentProvider.PreloadAsync, ContentProvider, list, function(id, status)
			heard(id, status)
			wrong = wrong or state[id] ~= true
		end)
		if not ok then
			wrong = true
			warn("Fetch: " .. tostring(err))
		end
		through = true
		done(not wrong)
	end)
	local stop = os.clock() + SLOW
	while not through and os.clock() < stop do
		task.wait()
	end
end
local function take() -- the next pack: the lowest rank, in it the oldest job
	local best
	for _, job in jobs do
		if job.at <= job.all and (not best or job.rank < best.rank or job.rank == best.rank and job.n < best.n) then
			best = job
		end
	end
	if not best then
		return nil
	end
	local list = table.move(best.list, best.at, math.min(best.at + PACK - 1, best.all), 1, {})
	best.at += #list
	return best, list
end
local function work()
	busy += 1
	while true do
		local job, list = take()
		if not job then
			break
		end
		load(list, function(good)
			if not good and not job.second then
				table.move(list, 1, #list, #job.lost + 1, job.lost)
			end
			job.done += #list
			Fetch.news = os.clock()
			if job.done >= job.all then
				local i = table.find(jobs, job)
				if i then
					table.remove(jobs, i)
				end
				if #job.lost > 0 and not job.stopped then
					task.delay(AGAIN, function()
						if not job.stopped then
							Fetch.job(job.lost, 9, true)
						end
					end)
				end
			end
		end)
	end
	busy -= 1
end

function Job:stop()
	self.stopped = true
	self.at = self.all + 1
	local i = table.find(jobs, self)
	if i then
		table.remove(jobs, i)
	end
end
function Fetch.job(list, rank, second)
	number += 1
	local job = setmetatable({ list = list, rank = rank or 5, n = number, at = 1, done = 0, all = #list, lost = {}, second = second }, Job)
	if job.all > 0 then
		table.insert(jobs, job)
		for _ = busy + 1, WORKERS do
			task.spawn(work)
		end
	end
	return job
end
function Fetch.wait(job, seconds)
	local stop = os.clock() + seconds
	while job.done < job.all and not job.stopped and os.clock() < stop do
		task.wait()
	end
	return job.done >= job.all
end
function Fetch.report()
	local r = { ok = 0, failed = 0, open = 0, lost = {} }
	for id, how in state do
		if how == true then
			r.ok += 1
		else
			r.failed += 1
			r.lost[id] = how
		end
	end
	for _, job in jobs do
		r.open += job.all - job.done
	end
	return r
end
return Fetch
