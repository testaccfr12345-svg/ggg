-- M4 THE TRAP?: the car key, server half. One press = one car. First it shows the way (press 1, 2), then the trap (press 3), then it is a weapon: horn, and the headlamps blind everybody in front of that car.
-- The client (M4_Play) picks the car he would mean and tells carkey:<n>. Every answer is a flag, so the client draws it and a fall puts it back:
--   honk = "<car>.<count>" the horn and the orange blinkers · flash<n> headlamps on · used<n> how often · out<n> both lamps are shot out (it still honks and blinks) · keyAt = Hub.now() from which it answers again · pressed, pressed2
local SSS = game:GetService("ServerScriptService")
local data = require(script.Parent.M4_Data)
local K = data.key
local Key = {}
local function hub()
	return require(SSS.EnemyHub)
end
local count = 0

local function flags(G, t)
	local list = {}
	for name, v in pairs(t) do
		table.insert(list, { "flag", name, v })
	end
	G.play(list)
end
function Key.honk(G, n) -- horn and four orange flashes
	count += 1
	flags(G, { honk = n .. "." .. count })
end
function Key.fresh(G) -- a fight begins
	local t = { keyAt = 0 }
	for n in pairs(data.cars) do
		t["used" .. n], t["out" .. n], t["flash" .. n] = 0, false, false
	end
	flags(G, t)
end
local function blind(G, n)
	local used = (G.flags["used" .. n] or 0) + 1
	flags(G, { ["used" .. n] = used, ["flash" .. n] = true })
	G.run({ { "dazzle", "Beam" .. n, K.reach, K.half, K.lit }, { "wait", 0.4 }, function()
		local at = hub().mark("Beam" .. n)
		local t = hub().now()
		for _, m in ipairs(hub().men()) do -- one of them shoots at the lamps instead of at him
			if at and used >= K.uses and (m:GetAttribute("Dazzled") or 0) > t and m:GetAttribute("Kind") ~= "Heavy" then
				hub().order(m:GetAttribute("Who"), "shoot", "Beam" .. n, 5)
				break
			end
		end
	end })
	G.run({ { "wait", K.lit }, function()
		flags(G, { ["flash" .. n] = false, ["out" .. n] = used >= K.uses })
		if used >= K.uses then
			G.play({ { "sound", "prop_lamp", "Beam" .. n } })
		end
	end })
end
function Key.press(n)
	return { function(G)
		local f = G.flags
		local t = hub().now()
		if not f["key" .. n] or workspace:GetAttribute("MapReady") ~= "Map_M4" then
			return
		elseif G.beat == "taps" then
			if n == 2 then
				G.event("press3")
			end
			return
		elseif t < (f.keyAt or 0) or G.beat == "van" then
			return
		end
		local fight = G.beat == "hold" or G.beat == "rows"
		local lamps = fight and (f["used" .. n] or 0) < K.uses and not f["out" .. n]
		flags(G, { keyAt = t + (lamps and K.again or K.dark), pressed = true, pressed2 = G.beat ~= "booth" or f.pressed2 or nil })
		Key.honk(G, n)
		if lamps then
			blind(G, n)
		end
		if fight then
			G.event("horn")
		else -- whoever stands near looks at the car that honks, not at him
			local at = G.at("Beam" .. n)
			G.noise(55, at and at + Vector3.new(0, 3, 0))
		end
	end }
end
return Key
