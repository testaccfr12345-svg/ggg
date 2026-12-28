-- THE HIT: settings and progress (ServerScriptService.Saves). The game never waits for it, and without it everything still works, it is only forgotten.
local Saves = {}
local RunService, DataStoreService = game:GetService("RunService"), game:GetService("DataStoreService")

local NAME, VERSION = "TheHit_v1", 1
local AGAIN = { 0.5, 1, 2 } -- s between the tries of one call
local EVERY = 10 -- s between two writes, calm enough that Roblox never has to queue them
local books = {} -- player -> { data, loaded, dirty, busy, wrote, key }

local function fresh()
	return { v = VERSION, settings = {}, best = {}, secrets = {} }
end
local store
local ok = pcall(function() -- never in the Studio (tests must not touch real saves), never when the place is not published
	if not RunService:IsStudio() or workspace:GetAttribute("SaveTest") then
		store = DataStoreService:GetDataStore(NAME)
	end
end)
Saves.memoryOnly = not ok or store == nil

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
-- old = what is stored, new = what this server knows. Best results and found secrets can only grow. Pure: Roblox may call it several times
local function join(old, new, mine)
	if type(old) ~= "table" or old.v ~= VERSION then
		return new
	end
	local out = { v = VERSION, best = {}, secrets = {}, settings = mine and new.settings or old.settings, point = mine and new.point or old.point }
	for _, from in ipairs({ old, new }) do
		for id in pairs(from.secrets or {}) do
			out.secrets[id] = true
		end
		for id, b in pairs(from.best or {}) do
			out.best[id] = Saves.better(out.best[id], b)
		end
	end
	return out
end
Saves.join = join

local function write(book)
	if book.busy or not book.loaded or not book.dirty or Saves.memoryOnly then -- not loaded = we do not know what is stored: never write over it
		return
	end
	book.busy, book.dirty = true, false
	local good = try(function()
		store:UpdateAsync(book.key, function(old)
			return join(old, book.data, true)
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
		return store:GetAsync(book.key)
	end)
	if good then
		book.loaded = true
		book.data = join(old, book.data, book.dirty) -- what he changed before the answer came stays
	end
	return good
end

function Saves.open(player) -- returns at once with an empty book; loaded(player) comes when the real one is there
	local book = { key = "User_" .. player.UserId, data = fresh(), loaded = Saves.memoryOnly, dirty = false, busy = false, wrote = -EVERY }
	books[player] = book
	task.spawn(function()
		while books[player] == book and not book.loaded do
			if not read(book) then
				task.wait(15)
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
function Saves.changed(player) -- something in data(player) is new: it is written within 10 s
	if books[player] then
		books[player].dirty = true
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
