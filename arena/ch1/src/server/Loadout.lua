-- THE HIT: what the player carries (ServerScriptService.Loadout). Items are Tools out of ServerStorage.Tools, fists are "no tool".
--   give(plr, name, mag, reserve) more(plr, name, rounds) take(plr, name) set(plr, { { name, mag, reserve } }) find(plr, name) have(plr)
--   Loadout.full(name) -> { mag, reserve }      a full gun with the real rounds of the game
--   Loadout.found(plr, gun) -> name, rounds     what one finds on a man with this gun: only for a gun he owns
-- Attributes on the tool: Load Vector3(mag, reserve, number), More Vector2(rounds, number), written here. Left Vector2(mag, reserve), written by the gun on the client
local SS = game:GetService("ServerStorage")
local Loadout = {}
local FULL = { ["USP Compact"] = { 12, 36 }, ["USP Compact SD"] = { 12, 36 }, AKM = { 30, 90 }, ["Mini Uzi"] = { 32, 96 }, ["Remington 870"] = { 6, 24 }, ["Desert Eagle"] = { 9, 27 },
	["Gold Desert Eagle"] = { 9, 27 }, AWM = { 5, 15 }, M4A1 = { 30, 90 } }
local ROUNDS = { ["USP Compact"] = 8, ["USP Compact SD"] = 8, AKM = 20, ["Mini Uzi"] = 20, ["Remington 870"] = 4, ["Desert Eagle"] = 5, ["Gold Desert Eagle"] = 5, AWM = 3, M4A1 = 20 }
local GUN = { USP = { "USP Compact", "USP Compact SD" }, UZI = { "Mini Uzi" }, R870 = { "Remington 870" }, DEAGLE = { "Desert Eagle" }, DEAGLE_GOLD = { "Gold Desert Eagle", "Desert Eagle" } } -- how the brains call them
local count = 0
local function each(plr, fn)
	for _, box in ipairs({ plr:FindFirstChild("Backpack") or false, plr.Character or false }) do
		for _, t in ipairs(box and box:GetChildren() or {}) do
			if t:IsA("Tool") then
				fn(t)
			end
		end
	end
end
function Loadout.full(name)
	return FULL[name] or { -1, -1 }
end
function Loadout.find(plr, name)
	local found
	each(plr, function(t)
		found = t.Name == name and t or found
	end)
	return found
end
-- mag, reserve = rounds in it and with it (nil = the gun's own numbers). Load has a new third number every time, so the client always hears it,
-- also when the server sets the same rounds again after a retry
function Loadout.give(plr, name, mag, reserve)
	local t = Loadout.find(plr, name)
	if not t then
		local box = SS:FindFirstChild("Tools")
		local from = box and box:FindFirstChild(name)
		if not from then -- a gun that is not in the game yet costs only itself
			warn("Loadout: there is no tool " .. tostring(name))
			return nil
		end
		t = from:Clone()
	end
	count += 1
	t:SetAttribute("Load", Vector3.new(mag or -1, reserve or -1, count))
	t.Parent = t.Parent or plr:FindFirstChild("Backpack")
	return t
end
function Loadout.more(plr, name, rounds) -- found rounds. The client knows how many he has, so he only hears "that many more"
	local t = Loadout.find(plr, name)
	if t then
		count += 1
		t:SetAttribute("More", Vector2.new(rounds, count))
	end
	return t ~= nil
end
function Loadout.found(plr, gun)
	for _, name in ipairs(GUN[gun] or { gun }) do
		if ROUNDS[name] and Loadout.find(plr, name) then
			return name, ROUNDS[name]
		end
	end
	return nil
end
function Loadout.take(plr, name)
	local t = Loadout.find(plr, name)
	if t then
		local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
		if hum and t.Parent == plr.Character then
			hum:UnequipTools() -- first out of the hand, or the client never hears that it is gone
		end
		t.Name = "Gone" -- nobody may find it again in the time the gun needs to go down
		task.delay(0.4, t.Destroy, t)
	end
end
function Loadout.have(plr) -- { { name, mag, reserve }, ... }
	local list = {}
	each(plr, function(t)
		if t.Name ~= "Gone" then
			local l = t:GetAttribute("Load") or Vector3.new(-1, -1, 0)
			table.insert(list, { t.Name, l.X, l.Y })
		end
	end)
	return list
end
function Loadout.note(list, left, least) -- the client knows how much is really left: { [name] = { mag, reserve } }, least = the same, never under it
	for _, e in ipairs(list) do
		local a, b = type(left) == "table" and left[e[1]], least and least[e[1]]
		if type(a) == "table" and tonumber(a[1]) and tonumber(a[2]) then
			e[2], e[3] = a[1], a[2]
		end
		if b then
			e[2], e[3] = math.max(e[2], b[1]), math.max(e[3], b[2])
		end
	end
end
function Loadout.set(plr, list) -- exactly this. What he has already stays the same tool, so nothing has to be hooked again
	local keep = {}
	for _, e in ipairs(list) do
		keep[e[1]] = true
	end
	each(plr, function(t)
		if not keep[t.Name] and t.Name ~= "Gone" then
			Loadout.take(plr, t.Name)
		end
	end)
	for _, e in ipairs(list) do
		Loadout.give(plr, e[1], e[2], e[3])
	end
end
return Loadout
