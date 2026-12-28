-- M3 HIS EYES: the talks of the mission as lists for the director. Nothing in here is a film: he can always look around, nearly always walk.
-- The words and pauses come out of the script (M3_Words.scenes), here stands only what the people do meanwhile: acts[line id or number of the entry] = words of the director before that entry.
--   Scenes.list(id, { from, to, acts, done = other name | false }) -> list     from, to = line id or number (both included), default: all of it. Ends with the event done:<id>
--   Scenes.answer(id, n, o) -> list     he has chosen answer n: its lines, then what stands after the choice (o as above)
local W = require(script.Parent.M3_Words)
local Scenes = {}
local CALLS = { MARCO = "head" } -- he is not here, only his words are

local function order(id)
	return W.scenes[id].order
end
local function at(id, line) -- number of the entry
	if type(line) == "number" then
		return line
	end
	for i, e in ipairs(order(id)) do
		if e.line == line then
			return i
		end
	end
	error("M3_Scenes: " .. id .. " has no line " .. tostring(line))
end
function Scenes.say(line) -- one line, said by whoever it belongs to
	local l = W.lines[line]
	return { "talk", l.fx == "radio" and "radio" or CALLS[l.who] or l.who, { line } }
end
function Scenes.list(id, o)
	o = o or {}
	local list, acts = {}, {}
	for k, v in pairs(o.acts or {}) do
		acts[at(id, k)] = v
	end
	for i = o.from and at(id, o.from) or 1, o.to and at(id, o.to) or #order(id) do
		local e = order(id)[i]
		for _, a in ipairs(acts[i] or {}) do
			table.insert(list, a)
		end
		if e.wait then
			table.insert(list, { "wait", e.wait })
		elseif e.line then
			table.insert(list, Scenes.say(e.line))
		end
	end
	if o.done ~= false then
		local name = "done:" .. (o.done or id)
		table.insert(list, function(G)
			G.event(name)
		end)
	end
	return list
end
function Scenes.answer(id, n, o)
	local first
	for i, e in ipairs(order(id)) do
		first = first or e.choice and i
	end
	local list = {}
	for _, line in ipairs(order(id)[first].options[n]["goto"]) do
		table.insert(list, Scenes.say(line))
	end
	o = table.clone(o or {})
	o.from = first + 1
	return table.move(Scenes.list(id, o), 1, 1e3, #list + 1, list)
end
return Scenes
