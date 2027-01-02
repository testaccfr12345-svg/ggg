-- THE HIT: who stands in his phone (ReplicatedStorage.Contacts, client). A message does not come onto the screen: the phone buzzes, PHONE on the HUD shows how many are new. He takes it out, sees his contacts and opens one (the owner, 29 Dec 2026).
-- Contacts.bind(threads)              the threads of the part that runs ({ [who] = { { from, words }, .. } }, MissionClient fills them). Older parts stay readable
-- Contacts.news(who)                  something new from him: buzz, number on the button
-- Contacts.toggle() · open() · close()      the button
-- Contacts.rename(name)               UNKNOWN has a name now
-- player attribute PhoneNew = how many he has not read
local Players = game:GetService("Players")
local RS = script.Parent
local Held = require(RS:WaitForChild("Held"))
local HudText = require(RS:WaitForChild("HudText"))
local player = Players.LocalPlayer

local MOST = 14 -- bubbles in one talk
local WHO = "UNKNOWN" -- nobody knows yet who writes at night
local HERS = { M5 = true, H5 = true, M6 = true, H6 = true } -- parts in which he knows her name
local OLD = { -- what stood in it before the first night
	MARCO = { { "MARCO", "Did you eat?" }, { "YOU", "yes" }, { "MARCO", "Liar. Come by the shop." }, { "YOU", "where are you" }, { "YOU", "Marco?" } },
	SAL = { { "SAL", "Soup is on the stove. No charge." }, { "YOU", "not tonight" }, { "SAL", "It stays warm." } },
}
local Contacts = {}
local books, order = {}, {} -- [part] = its threads
local new, last = {}, { SAL = 1, MARCO = 2 } -- [name] = not read · when he wrote last
local count, name = 10, nil
local taught = false -- he knows the button
local ASK = "YOUR PHONE|A message came.|Phone"

local function key(who)
	return who == WHO and (name or HERS[workspace:GetAttribute("Mission")] and "ELENA") or who
end
local function thread(who)
	local all = table.clone(OLD[who] or {})
	for _, id in order do
		for from, list in books[id] do
			if key(from) == who then
				for _, m in list do
					table.insert(all, { m[1] == "YOU" and "YOU" or who, m[2] })
				end
			end
		end
	end
	return #all > MOST and table.move(all, #all - MOST + 1, #all, 1, {}) or all
end
local function sum()
	local n = 0
	for _ in new do -- people who wrote, not every line of a talk: a 9+ after one minute only frightens
		n += 1
	end
	player:SetAttribute("PhoneNew", n)
end
local function list() -- the newest one on top
	local seen, rows = {}, {}
	local function add(who)
		if not seen[who] then
			seen[who] = true
			local t = thread(who)
			local m = t[#t]
			if m then
				table.insert(rows, { who = who, last = (m[1] == "YOU" and "You: " or "") .. m[2], new = new[who] or 0, at = last[who] or 3 })
			end
		end
	end
	for who in OLD do
		add(who)
	end
	for _, id in order do
		for from in books[id] do
			add(key(from))
		end
	end
	table.sort(rows, function(a, b)
		return a.at > b.at
	end)
	return rows
end
local book = { list = list, thread = thread, seen = function(who)
	new[who] = nil
	sum()
end }

function Contacts.bind(threads)
	local id = workspace:GetAttribute("Mission") or "M1"
	if not books[id] then
		table.insert(order, id)
	end
	books[id] = threads
end
function Contacts.news(who)
	who = key(who)
	count += 1
	last[who] = count
	if Held.reads() == who then -- he looks at it right now
		Held.fresh()
		HudText.buzz()
		return
	end
	new[who] = (new[who] or 0) + 1
	sum()
	HudText.buzz()
	Held.fresh()
	if not taught and HudText.goal() == nil and workspace:GetAttribute("Phase") == "play" then
		HudText.objective(ASK)
	end
end
function Contacts.open()
	taught = true
	if HudText.goal() == "YOUR PHONE" then
		HudText.objective(false)
	end
	Held.book(book)
end
function Contacts.close()
	Held.close()
end
function Contacts.toggle()
	if Held.up() == "phone" then
		Held.close()
	elseif not Held.up() then
		Contacts.open()
	end
end
function Contacts.rename(to)
	name = to
end
return Contacts
