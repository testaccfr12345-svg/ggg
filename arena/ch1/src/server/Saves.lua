-- THE HIT: settings and progress (ServerScriptService.Saves). The game never waits for it, and without it everything still works, it is only forgotten.
-- One book per player: { v, settings = {}, seen = { [hint] = true }, best = { [part] = { time, seen } }, secrets = { ["M1:S1"] = true }, photos = { ["M1:S5"] = true }, done = { [part] = true },
--   guns = { [tool] = { mag, reserve } } what he owns and what is in it, carry = { tools } what he takes along (nil = everything), facts = { [name] = value } choices that count later,
--   part = where CONTINUE goes, point = the last checkpoint of that part }. Every id carries the name of its part.
-- open(player) data(player) changed(player, field ...) flush(player) close(player) closeAll() better(a, b) · Saves.loaded = function(player, data)
local Saves = {}
local RunService, DataStoreService = game:GetService("RunService"), game:GetService("DataStoreService")

local NAME, VERSION = "TheHit_v1", 1
local AGAIN = { 0.5, 1, 2 } -- s between the tries of one call
local EVERY = 10 -- s between two writes, calm enough that Roblox never has to queue them
local GROWS = { "seen", "secrets", "photos", "done" } -- sets that never lose anything
local LAST = { "settings", "guns", "carry", "facts", "part", "point" } -- the newest one counts
local books = {} -- player -> { data, loaded, dirty, busy, wrote, key }

local function fresh()
	return { v = VERSION, settings = {}, best = {}, guns = {}, facts = {}, seen = {}, secrets = {}, photos = {}, done = {} }
end
local store
local ok = pcall(function() -- never in the Studio (tests must not touch real saves), never when the place is not published
	if not RunService:IsStudio() or workspace:GetAttribute("SaveTest") then
		store = DataStoreService:GetDataStore(NAME)
	end
end)
Saves.memoryOnly = not ok or store == nil
function Saves.stand(s) -- tests: another store with GetAsync and UpdateAsync
	store, Saves.memoryOnly = s, s == nil
end

local function try(fn)
	for i = 1, #AGAIN + 1 do
		local good, result = pcall(fn)
		if good then
			return true, result
		elseif AGAIN[i] then
			task.wait(AGAIN[i])
		else
			return false, result
		end
	end
	return false
end

function Saves.better(a, b) -- the best of two results: in every number the smaller one (time, how many saw him)
	local out = table.clone(a or b)
	for k, x in pairs(b) do
		out[k] = math.min(out[k] or x, x)
	end
	return out
end
-- old = what is stored, new = what this server knows, touched = fields that were changed here (nil = all of them). Best results and everything found can only grow. Pure: Roblox may call it several times
local function join(old, new, touched)
	if type(old) ~= "table" or old.v ~= VERSION then
		return new
	end
	local out = fresh()
	for _, field in ipairs(LAST) do
		if touched == nil or touched[field] then
			out[field] = new[field]
		else
			out[field] = old[field] == nil and new[field] or old[field]
		end
	end
	for _, from in ipairs({ old, new }) do
		for _, field in ipairs(GROWS) do
			for id in pairs(from[field] or {}) do
				out[field][id] = true
			end
		end
		for id, b in pairs(from.best or {}) do
			out.best[id] = Saves.better(out.best[id], b)
		end
	end
	return out
end
Saves.join = join

local function plain(v) -- only what a store can keep. One odd value out of a mission would cost him the whole book
	local t = type(v)
	if t == "table" then
		local out, list = {}, #v > 0
		for k, x in pairs(v) do
			if type(k) == (list and "number" or "string") then
				out[k] = plain(x)
			end
		end
		return out
	elseif t == "number" and (v ~= v or math.abs(v) == math.huge) or t == "string" and not utf8.len(v) or t ~= "number" and t ~= "string" and t ~= "boolean" then
		return nil
	end
	return v
end
local function write(book)
	if book.busy or not book.loaded or not book.dirty or Saves.memoryOnly then -- not loaded = we do not know what is stored: never write over it
		return
	end
	book.busy, book.dirty = true, false
	local good = try(function()
		store:UpdateAsync(book.key, function(old)
			return plain(join(old, book.data)), { book.id }
		end)
	end)
	book.busy, book.wrote = false, os.clock()
	if not good then
		book.dirty = true
		warn("Saves: could not write, trying again later")
	end
end
local function read(book)
	local good, old = try(function()
		return (store:GetAsync(book.key))
	end)
	if good then
		book.loaded = true
		local now = table.clone(join(old, book.data, book.touched)) -- what he changed before the answer came stays, everything else comes out of the store. A clone: for a new player it is his own book
		table.clear(book.data) -- the same table: others hold it already
		for k, v in pairs(now) do
			book.data[k] = v
		end
		if workspace:GetAttribute("AllOpen") then -- files for tests: every join is a new game from the first mission, only his settings stay (owner, 29 Dec 2026)
			for k, v in pairs(fresh()) do
				if k ~= "settings" and k ~= "seen" then
					book.data[k] = v
				end
			end
			book.data.part, book.data.point, book.data.carry = nil, nil, nil
		end
	end
	return good
end

function Saves.open(player) -- returns at once with an empty book; loaded(player) comes when the real one is there
	if books[player] then
		return books[player].data
	end
	local book = { key = "User_" .. player.UserId, id = player.UserId, data = fresh(), loaded = Saves.memoryOnly, dirty = false, busy = false, wrote = -EVERY, touched = {} }
	books[player] = book
	task.spawn(function()
		local pause = 2
		while books[player] == book and not book.loaded do
			if not read(book) then
				task.wait(pause)
				pause = math.min(pause * 2, 30)
			end
		end
		if books[player] == book and Saves.loaded then
			Saves.loaded(player, book.data)
		end
		while books[player] == book do
			if book.dirty and os.clock() - book.wrote >= EVERY then
				write(book)
			end
			task.wait(1)
		end
	end)
	return book.data
end
function Saves.data(player)
	return books[player] and books[player].data
end
function Saves.ready(player) -- the stored book is there
	return books[player] ~= nil and books[player].loaded
end
function Saves.changed(player, ...) -- these fields of data(player) are new: they are written within 10 s
	local book = books[player]
	if book then
		book.dirty = true
		for _, field in ipairs({ ... }) do
			book.touched[field] = true
		end
	end
end
function Saves.flush(player) -- now, not in 10 s (a part is over)
	if books[player] then
		task.spawn(write, books[player])
	end
end
local closing = 0
function Saves.close(player) -- he leaves (PlayerRemoving)
	local book = books[player]
	books[player] = nil
	if not book then
		return
	end
	closing += 1
	local limit = os.clock() + 6
	while book.busy and os.clock() < limit do
		task.wait(0.1)
	end
	write(book)
	closing -= 1
end
function Saves.closeAll() -- game:BindToClose. Roblox gives 30 s when a server ends, this takes 8 at most
	for player in pairs(table.clone(books)) do
		task.spawn(Saves.close, player)
	end
	local limit = os.clock() + 8
	while closing > 0 and os.clock() < limit do
		task.wait(0.1)
	end
end

return Saves
