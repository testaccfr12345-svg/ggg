-- THE HIT: the one place that knows every enemy (ServerScriptService.EnemyHub). The brains (SoldierAI, RookieAI) register here, the mission talks only to this.
local Hub = { paused = false }

Hub.now = require(game:GetService("ReplicatedStorage"):WaitForChild("Clock")).now -- the clock of the world, it stands still in the pause

local kinds = {} -- name -> function(spawn part) that returns the model
local all = {} -- model -> { hold = function(on), part = spawn part }
local fallen = {} -- model -> spawn part: they stay where they lie
local function is(model, name) -- name = one man, a group, or nil for everybody
	return name == nil or model:GetAttribute("Who") == name or model:GetAttribute("Group") == name
end
local flash = -99
function Hub.thunder() -- far lightning now, 1.3 s later the clap
	flash = Hub.now()
end
function Hub.deaf() -- under the thunder nobody hears steps
	local t = Hub.now() - flash
	return t > 1.3 and t < 3.9
end
local function signal()
	local e = Instance.new("BindableEvent")
	return e, e.Event
end
local died, alarm, reached, said, noise
died, Hub.Died = signal() -- model, how ("shot", "choke", "knife", "fists")
alarm, Hub.Alarm = signal() -- model, new state of his brain
reached, Hub.Reached = signal() -- model, name of the mark he was sent to
said, Hub.Said = signal() -- model, words
noise, Hub.Noise = signal() -- position, how far it is heard

function Hub.register(kind, spawn)
	kinds[kind] = spawn
end
function Hub.add(model, part, hold, order) -- a brain has made somebody. hold(on) = stop / go on, order(what, where, more) = the mission tells him what to do
	if not all[model] then
		model.Destroying:Once(function() -- taken away: nobody keeps him in a list
			all[model], fallen[model] = nil, nil
		end)
	end
	all[model] = { part = part, hold = hold, order = order }
	model:SetAttribute("Group", part:GetAttribute("Group"))
	model:SetAttribute("Who", part:GetAttribute("Who"))
	if Hub.paused then -- born in the pause: he waits like everybody else
		hold(true)
	end
end
function Hub.spawn(part)
	local f = kinds[part:GetAttribute("Enemy")]
	return f and f(part)
end
function Hub.state(model, s)
	alarm:Fire(model, s)
end
function Hub.reached(model, mark)
	reached:Fire(model, mark)
end
function Hub.say(model, words) -- a shout of his brain
	said:Fire(model, words)
end
function Hub.noise(pos, reach)
	noise:Fire(pos, reach)
end
function Hub.gone(model, how) -- dead or out cold
	if all[model] then
		fallen[model] = all[model].part
		all[model] = nil
		died:Fire(model, how or "shot")
	end
end
function Hub.alive(name)
	local n = 0
	for m in pairs(all) do
		if m.Parent and is(m, name) then
			n += 1
		end
	end
	return n
end
local HUNTS = { alert = true, warn = true, combat = true, search = true }
function Hub.calm() -- nobody hunts him
	for m in pairs(all) do
		if HUNTS[m:GetAttribute("State")] then
			return false
		end
	end
	return true
end
function Hub.first(name) -- this man, or somebody of this group, if he still lives
	for m in pairs(all) do
		if m.Parent and is(m, name) then
			return m
		end
	end
	return nil
end
function Hub.held(model)
	return all[model] ~= nil and all[model].held == true
end
function Hub.order(name, what, where, more)
	for m, e in pairs(all) do
		if e.order and m.Parent and is(m, name) then
			e.order(what, where, more)
		end
	end
end
function Hub.bodies() -- who lies there now, as a set
	local set = {}
	for m in pairs(fallen) do
		set[m] = m.Parent ~= nil or nil
	end
	return set
end
function Hub.parts() -- where the ones that still live came from (for a checkpoint)
	local list = {}
	for m, e in pairs(all) do
		if m.Parent then
			table.insert(list, e.part)
		end
	end
	return list
end
function Hub.hold(model, on) -- a takedown has him: his brain stops
	local e = all[model]
	if e then
		e.held = on
		e.hold(on or Hub.paused)
	end
	return e ~= nil
end
function Hub.pause(on)
	if on == Hub.paused then
		return
	end
	Hub.paused = on
	local t = workspace:GetServerTimeNow()
	if on then
		workspace:SetAttribute("PausedAt", t)
	else
		workspace:SetAttribute("Lost", (workspace:GetAttribute("Lost") or 0) + t - workspace:GetAttribute("PausedAt"))
		workspace:SetAttribute("PausedAt", nil)
	end
	for _, e in pairs(all) do
		e.hold(on or e.held == true)
	end
end
Hub.clearing = {} -- functions of the brains: forget noises, plans and all bodies that are not in this set
function Hub.clear(name, keep) -- keep = bodies that lay there at the checkpoint
	for m in pairs(all) do
		if is(m, name) then
			all[m] = nil
			m:Destroy()
		end
	end
	if name == nil then
		for m in pairs(fallen) do
			if not (keep and keep[m]) then
				fallen[m] = nil
				m:Destroy()
			end
		end
		for _, f in ipairs(Hub.clearing) do
			f(fallen)
		end
	end
end

return Hub
