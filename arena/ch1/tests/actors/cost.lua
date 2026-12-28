-- secs 45
-- what it costs: 14 people of a square and 6 people of a story, half of them walking. Milliseconds of the server per frame, without the engine's own walking
A.box("ground", -80, 80, -80, 80, -2, 0)
local Acting, Senses, Walker, Crowd = require(SSS.Acting), require(SSS.Senses), require(SSS.Walker), require(SSS.Crowd)
local spent, calls = { live = 0, perceive = 0, step = 0 }, 0
local function clocked(t, k, name)
	local old = t[k]
	t[k] = function(...)
		local a = os.clock()
		local r = table.pack(old(...))
		spent[name] += os.clock() - a
		return table.unpack(r, 1, r.n)
	end
end
clocked(Acting, "live", "live") clocked(Senses, "perceive", "perceive") clocked(Walker, "step", "step")
A.player(Vector3.new(0, 0, -30), Vector3.new(0, 0, 0))
for i = 1, 5 do A.mark("CoStand" .. i, i * 4 - 10, 0, 20, 0, 0) A.mark("CoPhone" .. i, i * 4 - 10, 0, 26, 0, 0) end
for i = 1, 3 do local c = string.char(64 + i) A.mark("CoPair" .. c .. 1, i * 9 - 20, 0, 34, i * 9 - 17, 34) A.mark("CoPair" .. c .. 2, i * 9 - 17, 0, 34, i * 9 - 20, 34) end
for i = 1, 2 do local c = string.char(64 + i) for k, p in { { -30, 0 }, { 30, 0 }, { 30, 40 }, { -30, 40 } } do A.mark("CoWalk" .. c .. k, p[1] + i * 3, 0, p[2] + i * 3) end end
A.mark("CoExit1", 70, 0, 0) A.mark("CoExit2", -70, 0, 0)
A.man("CO", "Crowd", 0, 0, 20, 0, 0, { marks = "Co" })
for i = 1, 6 do A.man("P" .. i, i <= 3 and "Actor" or "Street", i * 5 - 18, 0, -10, 0, -60, { sees = 20 }) end
task.wait(3)
local frames
local con = RunService.Heartbeat:Connect(function() frames = (frames or 0) + 1 end)
local function measure(what, seconds)
	frames = 0
	for k in spent do spent[k] = 0 end
	task.wait(seconds)
	A.say(string.format("%s: jobs and legs %.3f ms a frame (legs %.3f), senses %.3f ms a frame, %d frames", what, spent.live / frames * 1000, spent.step / frames * 1000, spent.perceive / frames * 1000, frames))
	return (spent.live + spent.perceive) / frames * 1000
end
local calm = measure("calm square", 12)
for i = 1, 3 do A.order("P" .. i, "follow", "you", { near = 5 + i }) end
local busy = measure("three follow you", 6)
Crowd.loud(Vector3.new(0, 3, 30), 160)
task.wait(1)
Crowd.loud(Vector3.new(0, 3, 30), 160)
local wild = measure("everybody runs", 5)
con:Disconnect()
A.check(calm < 1 and busy < 1.5 and wild < 3, "cheap enough", calm, busy, wild)
A.over()
