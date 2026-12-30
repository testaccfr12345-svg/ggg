-- PROFILE=1 tools/build.py: stands in for RunService and measures the time of every function that runs each frame.
-- _G.PROF() prints the list (ms per frame, longest single call) and starts again
local Run = game:GetService("RunService")
local cost, frames = {}, 0
Run.Heartbeat:Connect(function() frames += 1 end)
local function timed(key, fn)
	cost[key] = cost[key] or { 0, 0, 0 }
	return function(...)
		local c, t = cost[key], os.clock()
		fn(...)
		t = os.clock() - t
		c[1] += t; c[2] = math.max(c[2], t); c[3] += 1
	end
end
_G.PROF = function(n)
	local list = {}
	for k, c in cost do table.insert(list, { k, c[1] / math.max(frames, 1) * 1000, c[2] * 1000, c[3] / math.max(frames, 1) }) end
	table.sort(list, function(a, b) return a[2] > b[2] end)
	local sum = 0
	for _, l in list do sum += l[2] end
	local out = { string.format("PROF %s frames %d sum %.2f ms", Run:IsServer() and "server" or "client", frames, sum) }
	for i = 1, math.min(n or 25, #list) do
		local l = list[i]
		table.insert(out, string.format("PROF %7.3f ms  max %7.2f  x%.2f  %s", l[2], l[3], l[4], l[1]))
	end
	print(table.concat(out, "\n"))
	for _, c in cost do c[1], c[2], c[3] = 0, 0, 0 end
	frames = 0
end
local EVENTS = { Heartbeat = true, PreRender = true, RenderStepped = true, Stepped = true, PreSimulation = true, PostSimulation = true, PreAnimation = true }
return function(name)
	return setmetatable({}, { __index = function(_, k)
		if EVENTS[k] then
			local e = Run[k]
			return { Connect = function(_, fn) return e:Connect(timed(name .. "." .. k .. ":" .. debug.info(fn, "l"), fn)) end, Once = function(_, fn) return e:Once(fn) end, Wait = function() return e:Wait() end }
		elseif k == "BindToRenderStep" then
			return function(_, id, prio, fn) Run:BindToRenderStep(id, prio, timed(name .. "." .. id, fn)) end
		end
		local v = Run[k]
		if type(v) == "function" then return function(_, ...) return v(Run, ...) end end
		return v
	end })
end
