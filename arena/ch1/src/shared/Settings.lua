-- THE HIT: what the player has set, and his book: what he has done so far (client, ReplicatedStorage.Settings). The only one on this side who talks to the remote Save.
--   Settings.get(name) · Settings.set(name, value): works at once and is stored by itself · Settings.changed(name, fn) -> function that ends it. fn(value) is called now and at every change
--     graphics "auto" | 1 | 2 | 3 (low, medium, high) · look 1..10 · sound 0..10 · voices 0..10 · subs "off" | "small" | "normal" | "large" · shake 0..10 · aim true | false
--     crouch "hold" | "tap" (only the finger) · names true | false (who speaks, in the subtitles)
--   Settings.seen(id) -> boolean · Settings.see(id)          hints that come once in a lifetime
--   Settings.book() -> what the server told last { best, secrets, photos, done, guns, facts, part, point }, empty until it has · Settings.booked(fn) -> function that ends it: fn(book) now and with every news
--   Settings.ask()                                            the server tells his book again (a menu opens)
-- Who reads a setting asks here (Mix, AimHelp, HudText, HitHUD). Only look speed, camera shake and graphics are handed on from here.
local RS = game:GetService("ReplicatedStorage")
local Settings = {}

local LOOK = { 0.4, 0.55, 0.7, 0.85, 1, 1.2, 1.4, 1.65, 1.9, 2.2 } -- step -> how fast the view turns, 5 = like Roblox
local WAIT = 0.8 -- s after the last change until it goes to the server: a finger on an arrow is one message, not ten

local function steps(from, to)
	return function(v)
		return type(v) == "number" and v >= from and v <= to and v % 1 == 0
	end
end
local function oneOf(...)
	local list = { ... }
	return function(v)
		return table.find(list, v) ~= nil
	end
end
local RULES = { -- name = { at the start, may it be this }
	graphics = { "auto", oneOf("auto", 1, 2, 3) },
	look = { 5, steps(1, 10) },
	sound = { 8, steps(0, 10) },
	voices = { 9, steps(0, 10) },
	subs = { "normal", oneOf("off", "small", "normal", "large") },
	shake = { 10, steps(0, 10) },
	aim = { true, oneOf(true, false) },
	crouch = { "hold", oneOf("hold", "tap") },
	names = { true, oneOf(true, false) },
}
local value, mine, listeners = {}, {}, {} -- mine = changed since the game began: a book that comes later does not take it back
for name, rule in RULES do
	value[name], listeners[name] = rule[1], {}
end
local book, readers = {}, {}
local seen, told = {}, {}

local save -- the remote, as soon as the server has made it
local waiting = false
local function store()
	if not waiting then
		waiting = true
		task.delay(WAIT, function()
			waiting = false
			if save then
				save:FireServer("settings", value)
			end
		end)
	end
end
local function join(list, fn)
	table.insert(list, fn)
	return function()
		local i = table.find(list, fn)
		if i then
			table.remove(list, i)
		end
	end
end
local function put(name, v)
	if value[name] ~= v then
		value[name] = v
		for _, fn in table.clone(listeners[name]) do
			task.spawn(fn, v)
		end
	end
end

function Settings.get(name)
	return value[name]
end
function Settings.set(name, v)
	local rule = RULES[name]
	if rule and rule[2](v) and value[name] ~= v then
		mine[name] = true
		put(name, v)
		store()
	end
end
function Settings.changed(name, fn)
	local over = join(listeners[name] or error("Settings: nobody knows " .. tostring(name), 2), fn)
	task.spawn(fn, value[name])
	return over
end
function Settings.seen(id)
	return seen[id] == true
end
function Settings.see(id)
	if not seen[id] then
		seen[id] = true
		if save then
			save:FireServer("seen", id)
		else
			table.insert(told, id)
		end
	end
end
function Settings.book()
	return book
end
function Settings.booked(fn)
	local over = join(readers, fn)
	task.spawn(fn, book)
	return over
end
function Settings.ask()
	if save then
		save:FireServer("hello")
	end
end

task.spawn(function()
	local remote = RS:WaitForChild("Save", 60)
	if not remote then
		return -- a place without the director: everything works, nothing is stored
	end
	remote.OnClientEvent:Connect(function(what, t)
		if what ~= "book" or type(t) ~= "table" then
			return
		end
		book = t
		for name, v in type(t.settings) == "table" and t.settings or {} do
			if RULES[name] and not mine[name] and RULES[name][2](v) then
				put(name, v)
			end
		end
		for id in type(t.seen) == "table" and t.seen or {} do
			seen[id] = true
		end
		for _, fn in table.clone(readers) do
			task.spawn(fn, book)
		end
	end)
	save = remote
	remote:FireServer("hello")
	for _, id in told do
		remote:FireServer("seen", id)
	end
end)

-- the two that are only a number somewhere else, and the graphics
local function hand(name, fn)
	task.spawn(function()
		local m = RS:WaitForChild(name, 60)
		local ok, got = pcall(function()
			return m and require(m)
		end)
		if ok and got then
			fn(got)
		end
	end)
end
hand("Control", function(Control)
	Settings.changed("look", function(n)
		Control.lookSpeed = LOOK[n]
	end)
	Settings.changed("shake", function(n)
		Control.shake = n / 10
	end)
end)
hand("Graphics", function(Graphics)
	Settings.changed("graphics", function(v)
		if Graphics.mode() ~= v then
			Graphics.set(v)
		end
	end)
end)

return Settings
