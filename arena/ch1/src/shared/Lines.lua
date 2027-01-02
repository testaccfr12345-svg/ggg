-- THE HIT: every word of the chapter in one place (ReplicatedStorage.Lines), both sides. The words stand in Missions.<ID>_Words (made out of the script) or in the field `lines` of <ID>_Data.
--   Lines.get(id) -> { id, who, text, stay, mood, fx, shout, quiet, name } | nil     a spoken line. The part that runs is asked first, "M2:C4" asks for that one
--       who = who says it (WHO, "YOU"), name = what stands before the words (data.names = { BETO = "MAN" } as long as nobody has said his name), fx = "radio" | "phone" | "head" | nil. The writer's fx shout and whisper become shout = true and quiet = true
--       stay = seconds until the next one: length of the voice + GAP. No voice yet: what the writer gave, else 0.6 + letters / 14
--   Lines.phone(id) -> { id, who, text, stay, gap } | nil      a message on his phone. gap = seconds until the next one of the same burst
--   Lines.word(kind, id) -> anything | nil     captions, hints, papers, choices, objectives ... of the part that runs
--   Lines.all(kind) -> table               all of them, never nil
--   Lines.papers() -> { ids }              what he can find and read in the part that runs
--   Lines.voice(id) -> entry of VoiceData | nil
local RS = game:GetService("ReplicatedStorage")
local Missions = RS:WaitForChild("Missions")
local Voices = require(RS:WaitForChild("VoiceData"))
local Lines = {}
local GAP = 0.25 -- air between two lines

local books = {} -- name of the part -> its tables with words, the part's own module is not asked: only data
local function book(id)
	local b = books[id]
	if not b then
		b = {}
		for _, name in ipairs({ id .. "_Words", id .. "_Data", string.match(id, "^H%d$") and "H_Words" or nil }) do -- the six visits share one script
			local m = Missions:FindFirstChild(name)
			if m then
				table.insert(b, require(m))
			end
		end
		books[id] = b
	end
	return b
end
local names -- every part that has words
local function all()
	if not names then
		names = {}
		local seen = {}
		for _, m in ipairs(Missions:GetChildren()) do
			local id = string.match(m.Name, "^(.+)_Words$") or string.match(m.Name, "^(.+)_Data$")
			if id and not seen[id] then
				seen[id] = true
				table.insert(names, id)
			end
		end
		table.sort(names)
	end
	return names
end
local function find(kind, id) -- entry, name of the part
	local part, own = string.match(tostring(id), "^([%w_]+):(.+)$")
	if part and Missions:FindFirstChild(part .. "_Words") or part and Missions:FindFirstChild(part .. "_Data") then
		id = own
	else
		part = workspace:GetAttribute("Mission")
	end
	for _, b in ipairs(part and book(part) or {}) do
		if b[kind] and b[kind][id] ~= nil then
			return b[kind][id], part
		end
	end
	if own and part ~= nil then
		return nil
	end
	for _, other in ipairs(all()) do
		for _, b in ipairs(other ~= part and book(other) or {}) do
			if b[kind] and b[kind][id] ~= nil then
				return b[kind][id], other
			end
		end
	end
	return nil
end

local function letters(text)
	return utf8.len(text) or #text
end
function Lines.voice(id, part)
	part = part or workspace:GetAttribute("Mission")
	return part and (Voices[part .. ":" .. id] or Voices[part .. "_" .. id]) or Voices[id]
end
local function called(part, who)
	for _, b in ipairs(book(part)) do
		if b.names and b.names[who] then
			return b.names[who]
		end
	end
	return nil
end
local made = {} -- table of the writer -> what we give out
function Lines.get(id)
	local l, part = find("lines", id)
	if not l then
		return nil
	end
	if not made[l] then
		id = string.match(tostring(id), "([^:]+)$")
		local v, text = Lines.voice(id, part), l.text or l.words or l[2] or ""
		local who, fx = l.who or l[1], (l.fx == "radio" or l.fx == "phone" or l.fx == "head") and l.fx or nil -- room, shout, whisper, dry: he stands here, the voice comes from him
		made[l] = { id = id, part = part, who = who, text = text, mood = l.mood, fx = fx, shout = l.shout or l.mood == "shout" or l.fx == "shout" or nil, quiet = l.quiet or l.fx == "whisper" or nil, name = l.name or part and called(part, who) or who,
			stay = v and v.len + (l.gap or GAP) or l.stay or math.max(1.2, 0.6 + letters(text) / 14) }
	end
	return made[l]
end
function Lines.phone(id)
	local l = find("phone", id)
	if not l then
		return nil
	end
	if not made[l] then
		local text = l.text or l.words or l[2] or ""
		local n = letters(text)
		made[l] = { id = id, who = l.who or l[1], text = text, stay = l.stay or math.max(2.6, 1.2 + n / 14), gap = l.gap or math.max(1.5, 0.6 + n / 18) }
	end
	return made[l]
end
function Lines.word(kind, id)
	return (find(kind, id))
end
function Lines.all(kind)
	local out, part = {}, workspace:GetAttribute("Mission")
	for _, b in ipairs(part and book(part) or {}) do
		for id, x in pairs(b[kind] or {}) do
			out[id] = out[id] == nil and x or out[id]
		end
	end
	return out
end
function Lines.papers() -- ids of the papers one has to find: S1, S2 .. or, without such names, all that are no photo
	local some, all = {}, {}
	for id, p in pairs(Lines.all("papers")) do
		if string.match(id, "^S%d+$") then
			table.insert(some, id)
		elseif type(p) == "table" and p.kind ~= "photo" then
			table.insert(all, id)
		end
	end
	return #some > 0 and some or all
end
return Lines
