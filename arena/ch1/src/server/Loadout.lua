-- THE HIT: what the player carries (ServerScriptService.Loadout). Items are Tools out of ServerStorage.Tools, fists are "no tool".
local SS = game:GetService("ServerStorage")
local Loadout = {}
local count = 0
local function each(plr, fn)
	for _, box in ipairs({ plr:FindFirstChild("Backpack"), plr.Character }) do
		for _, t in ipairs(box:GetChildren()) do
			if t:IsA("Tool") then
				fn(t)
			end
		end
	end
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
	local t = Loadout.find(plr, name) or SS:WaitForChild("Tools"):WaitForChild(name):Clone()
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
		local l = t:GetAttribute("Load") or Vector3.new(-1, -1, 0)
		table.insert(list, { t.Name, l.X, l.Y })
	end)
	return list
end
function Loadout.note(list, left, least) -- the client knows how much is really left: { [name] = { mag, reserve } }, least = the same, never under it
	for _, e in ipairs(list) do
		local a, b = typeof(left) == "table" and left[e[1]], least and least[e[1]]
		if a then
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
		if not keep[t.Name] then
			Loadout.take(plr, t.Name)
		end
	end)
	for _, e in ipairs(list) do
		Loadout.give(plr, e[1], e[2], e[3])
	end
end
return Loadout
