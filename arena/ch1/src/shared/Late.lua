-- THE HIT: a module of another system that may come late, be missing or broken (ReplicatedStorage.Late). Whoever asks here is never held up and never falls with it.
--   Late.get("Mix") -> at once something with all its functions: they do nothing until the real module is there, then they are the real ones
--   Late.has("Mix", "music") -> boolean      it is there and has this function
--   Late.wait({ "HudText", "Held" }, seconds)      yields until all of them have started, at most so long
local RS = game:GetService("ReplicatedStorage")
local Late = {}
local real, proxies, failed = {}, {}, {}
local function none() end

function Late.get(name)
	if proxies[name] then
		return proxies[name]
	end
	proxies[name] = setmetatable({}, { __index = function(_, key)
		local m = real[name]
		if m then
			return m[key]
		end
		return none
	end, __newindex = function(_, key, value)
		if real[name] then
			real[name][key] = value
		end
	end })
	task.spawn(function()
		local m = RS:FindFirstChild(name) or RS:WaitForChild(name, 60)
		local ok, got = pcall(function()
			return m and require(m)
		end)
		if ok and type(got) == "table" then
			real[name] = got
		else
			failed[name] = true
			if not ok then
				warn("Late: " .. name .. " does not start: " .. tostring(got))
			end
		end
	end)
	return proxies[name]
end
function Late.has(name, key)
	Late.get(name)
	return real[name] ~= nil and type(real[name][key]) == "function"
end
function Late.wait(names, seconds)
	for _, name in ipairs(names) do
		Late.get(name)
	end
	local limit = os.clock() + seconds
	for _, name in ipairs(names) do
		while not real[name] and not failed[name] and os.clock() < limit do
			task.wait()
		end
	end
end
return Late
