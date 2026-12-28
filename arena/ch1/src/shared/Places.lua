-- THE HIT: where everything is (ReplicatedStorage.Places). The same answer on server and client, so nobody types a place twice.
-- A place comes from the map that stands in the world (folders Marks, Areas, Uses, Paths: invisible parts, the name counts) or from the data of the part that runs. The data wins.
--   Places.whole(name, seconds, over) -> Model | nil      client: yields until all of the map has come over (name = nil: the one that stands now). over() = true: give up
--   Places.map() -> Model | nil         the map · Places.mission() -> table of the part that runs · Places.data() -> its data, never nil
--   Places.mark(name) -> CFrame | nil   where the feet stand there, turned to where one looks. Part: its LOWER side is the ground, it looks along -Z. Data: { x, y, z, look x, look z }
--                                       also the name of a checkpoint, "Target3" (data.targets[3]) and "PlayerStart"
--   Places.marks(prefix) -> { names }   Run1, Run2 .. Run10 in this order
--   Places.boxes() -> { [name] = { box, ... } }   Areas. Several parts, or several boxes in the data, may have one name
--   Places.inside(box, root) -> boolean root = middle of the player's body (Vector3)
--   Places.uses() -> { [id] = { at, part, verb, label, hold, need, ... } }   form: see Props.client
--   Places.path(name) -> { Vector3, ... }, info   way of a vehicle: data.drives[name] = { marks = { names }, speed, stop }, or parts 1, 2, 3 .. in the folder Paths.<name>, or marks <name>1, <name>2 ..
--   Places.man(who) -> Model | nil      a man who stands or lies in the world · Places.thing(name) -> Instance | nil  something of the map by its name
local RS = game:GetService("ReplicatedStorage")
local Places = {}

function Places.map()
	local name = workspace:GetAttribute("MapReady")
	return name and workspace:FindFirstChild(name) or nil
end
function Places.whole(name, seconds, over)
	local limit, most, since = os.clock() + (seconds or 40), 0, os.clock()
	repeat
		local map = Places.map()
		if map and (name == nil or map.Name == name) then
			local n, all = #map:GetDescendants(), map:GetAttribute("Count") or 0
			if n > most then
				most, since = n, os.clock()
			end
			if n >= all or most > all * 0.9 and os.clock() - since > 2 then -- a script may have taken something out of it already: then the number is never reached
				return map
			end
		end
		task.wait()
	until os.clock() > limit or over and over()
	return Places.map()
end
function Places.mission()
	local id = workspace:GetAttribute("Mission")
	local box = id and RS:FindFirstChild("Missions")
	local m = box and box:FindFirstChild(id)
	return m and require(m) or nil
end
local NONE = {}
function Places.data()
	local m = Places.mission()
	return m and m.data or NONE
end

local function flat(at, look) -- upright, whatever the part leans
	look *= Vector3.new(1, 0, 1)
	return look.Magnitude > 0.01 and CFrame.lookAt(at, at + look) or CFrame.new(at)
end
local function ofPart(p)
	return flat((p.CFrame * CFrame.new(0, -p.Size.Y / 2, 0)).Position, p.CFrame.LookVector)
end
local function ofList(at, look) -- { x, y, z } and { x, y, z } or { x, z }
	local from = Vector3.new(at[1], at[2], at[3])
	return look and flat(from, Vector3.new(look[1], 0, look[3] or look[2]) - from) or CFrame.new(from)
end
local function folder(name)
	local map = Places.map()
	return map and map:FindFirstChild(name)
end
function Places.mark(name)
	local D = Places.data()
	local m = D.marks and D.marks[name]
	if m then
		return ofList(m, m[4] and { m[4], m[5] })
	end
	for _, c in ipairs(D.checkpoints or NONE) do
		if c.name == name and c.at then
			return ofList(c.at, c.look)
		end
	end
	local box = folder("Marks")
	local p = box and box:FindFirstChild(name)
	if not p and name == "PlayerStart" then
		p = Places.map() and Places.map():FindFirstChild("PlayerStart")
	end
	if p then
		return ofPart(p)
	end
	local n = D.targets and tonumber(string.match(name, "^Target(%d+)$"))
	return n and D.targets[n] and ofList(D.targets[n]) or nil
end
function Places.marks(prefix)
	local names, seen = {}, {}
	local function add(name)
		local n = tonumber(string.match(name, "^" .. prefix .. "(%d+)$"))
		if n and not seen[n] then
			seen[n] = true
			table.insert(names, n)
		end
	end
	for name in pairs(Places.data().marks or NONE) do
		add(name)
	end
	local box = folder("Marks")
	for _, p in ipairs(box and box:GetChildren() or NONE) do
		add(p.Name)
	end
	table.sort(names)
	for i, n in ipairs(names) do
		names[i] = prefix .. n
	end
	return names
end

-- a box of the data is { x0, x1, z0, z1, y0, y1 } and asks for the middle of the body, a part asks for his feet: a flat plate on the floor works as well as a whole room
local function boxOf(b)
	local y0, y1 = b[5] or -1e4, b[6] or 1e4
	return { cf = CFrame.new((b[1] + b[2]) / 2, (y0 + y1) / 2, (b[3] + b[4]) / 2), half = Vector3.new((b[2] - b[1]) / 2, (y1 - y0) / 2, (b[4] - b[3]) / 2), low = 0 }
end
function Places.boxes()
	local all = {}
	local box = folder("Areas")
	for _, p in ipairs(box and box:GetChildren() or NONE) do
		if p:IsA("BasePart") then
			all[p.Name] = all[p.Name] or {}
			table.insert(all[p.Name], { cf = p.CFrame, half = p.Size / 2 + Vector3.new(0, 0.5, 0), low = 2 })
		end
	end
	for name, b in pairs(Places.data().boxes or NONE) do
		local list = {}
		for _, one in ipairs(type(b[1]) == "table" and b or { b }) do
			table.insert(list, boxOf(one))
		end
		all[name] = list
	end
	return all
end
function Places.inside(box, root)
	local p = box.cf:PointToObjectSpace(root - Vector3.new(0, box.low, 0))
	return math.abs(p.X) <= box.half.X and math.abs(p.Z) <= box.half.Z and math.abs(p.Y) <= box.half.Y
end

function Places.uses()
	local all = {}
	local box = folder("Uses")
	for _, p in ipairs(box and box:GetChildren() or NONE) do
		if p:IsA("BasePart") then
			local u = { part = p, at = p.Position }
			for k, v in pairs(p:GetAttributes()) do -- Verb, Hold ... are written with a big letter on the part, small in the data
				u[string.lower(k)] = v
			end
			all[p.Name] = u
		end
	end
	for id, d in pairs(Places.data().uses or NONE) do
		local u = all[id] or {}
		for k, v in pairs(d) do
			u[string.lower(k)] = k == "at" and type(v) == "table" and Vector3.new(v[1], v[2], v[3]) or v
		end
		all[id] = u
	end
	return all
end

function Places.path(name)
	local info = Places.data().drives and Places.data().drives[name] or {}
	local points = {}
	local names = info.marks
	local box = folder("Paths")
	local own = box and box:FindFirstChild(name)
	if not names and own then
		local parts = {}
		for _, p in ipairs(own:GetChildren()) do
			if tonumber(p.Name) then
				table.insert(parts, p)
			end
		end
		table.sort(parts, function(a, b)
			return tonumber(a.Name) < tonumber(b.Name)
		end)
		for _, p in ipairs(parts) do
			table.insert(points, ofPart(p).Position)
		end
		local all = table.clone(info)
		for k, v in pairs(own:GetAttributes()) do -- Speed, Stop, Loop on the folder
			k = string.lower(k)
			all[k] = all[k] == nil and v or all[k]
		end
		info = all
	else
		for _, m in ipairs(names or Places.marks(name)) do
			local cf = Places.mark(m)
			if cf then
				table.insert(points, cf.Position)
			end
		end
	end
	return points, info
end

function Places.man(who)
	for _, box in ipairs({ "Enemies", "Crowd" }) do
		local f = workspace:FindFirstChild(box)
		for _, m in ipairs(f and f:GetChildren() or NONE) do
			if m:GetAttribute("Who") == who then
				return m
			end
		end
	end
	return nil
end
function Places.thing(name)
	local map = Places.map()
	return map and (map:FindFirstChild(name) or map:FindFirstChild(name, true)) or nil
end
return Places
