-- THE HIT: the one map that stands in the world (ServerScriptService.Maps). It writes no light, that is the client's job (RS.Look).
--   Maps.load(name) -> map            clone of ServerStorage.Maps.<name>, the one before goes. Attribute Count on it = how many things it has, then workspace.MapReady = name. The same name again: it stays
--   Maps.clear()                      no map, the empty ground is back (menu)
--   Maps.flag(map, name, value)       attribute F_<name> on the map for the clients (Props, Graphics), and here: what stops a man or a bullet from now on
--   Maps.flags(map, all)              exactly these flags (after a fall) · Maps.taken(map, { [id] = true }) T_<id> · Maps.fallen(map, { [WHO] = how }) D_<WHO>
--   Maps.park(model, cframe)          a vehicle stands somewhere else now. Everything goes home with Maps.home()
-- Things that move with a flag stand anywhere in the map and carry the attribute Flag ("vault", or "!alarm" = as long as it is not set). What they look like is in Props.client; here only what is solid:
--   Kind door slide shutter swing drop hide: solid until the flag comes · Kind show: solid from then on · no Kind but On = "solid" | "open": an invisible part, collides while the flag is set | until it is set
--   Thin = true: never solid (a rope) · bottle glass carglass crate with an Id: away with the flag broke_<Id>
local SS = game:GetService("ServerStorage")
local Maps = {}
local current, movers, moved = nil, {}, {} -- movers: flag -> list of { parts = { { part, collide, query } }, solid when set }
local GROUND = { "Baseplate", "EnemyTestYard" }
local GOES = { door = true, slide = true, shutter = true, swing = true, drop = true, hide = true, gate = true }
local BREAKS = { bottle = true, glass = true, carglass = true, crate = true } -- with an Id: gone for men and bullets once they are broken

local function box(name)
	local f = workspace:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = workspace
	end
	return f
end
local function ground(on) -- the empty test ground stands in the way of every map
	for _, name in ipairs(GROUND) do
		local x = (on and SS or workspace):FindFirstChild(name)
		if x then
			x.Parent = on and workspace or SS
		end
	end
end
local function solid(list, set)
	for _, e in ipairs(list) do
		local on = e.whenSet == set
		for _, p in ipairs(e.parts) do
			p[1].CanCollide = on and p[2]
			p[1].CanQuery = on and p[3] -- counts only while it does not collide
		end
	end
end
local function find(map)
	movers = {}
	for _, x in ipairs(map:GetDescendants()) do
		local flag = x:GetAttribute("Flag")
		local kind, on = x:GetAttribute("Kind"), x:GetAttribute("On")
		if BREAKS[kind] and not flag and x:GetAttribute("Id") then
			flag, kind = "broke_" .. x:GetAttribute("Id"), "hide"
		end
		if type(flag) == "string" and flag ~= "" and not x:GetAttribute("Thin") and (GOES[kind] or kind == "show" or on == "solid" or on == "open") then
			local not_ = string.sub(flag, 1, 1) == "!"
			local whenSet = kind == "show" or not GOES[kind] and on == "solid"
			local e = { parts = {}, whenSet = whenSet ~= not_ }
			local function add(p)
				if p:IsA("BasePart") and (p.CanCollide or p.CanQuery) then
					table.insert(e.parts, { p, p.CanCollide, p.CanQuery })
				end
			end
			add(x)
			for _, p in ipairs(x:GetDescendants()) do
				add(p)
			end
			flag = not_ and string.sub(flag, 2) or flag
			movers[flag] = movers[flag] or {}
			table.insert(movers[flag], e)
		end
	end
	for _, list in pairs(movers) do
		solid(list, false)
	end
end

function Maps.load(name)
	box("Loose")
	box("Enemies")
	if current and current.Name == name and current.Parent then
		return current
	end
	local from = SS:WaitForChild("Maps"):FindFirstChild(name)
	if not from then
		error("Maps: there is no map " .. tostring(name), 2)
	end
	workspace:SetAttribute("MapReady", nil)
	if current then
		current:Destroy()
	end
	table.clear(moved)
	ground(false)
	current = from:Clone()
	find(current)
	current:SetAttribute("Count", #current:GetDescendants())
	current.Parent = workspace
	workspace:SetAttribute("MapReady", name)
	return current
end
function Maps.clear()
	workspace:SetAttribute("MapReady", nil)
	if current then
		current:Destroy()
	end
	current, movers = nil, {}
	table.clear(moved)
	ground(true)
end
function Maps.now()
	return current
end

local function good(name)
	return type(name) == "string" and string.match(name, "^[%w_]+$") ~= nil and #name < 90
end
function Maps.flag(map, name, value)
	if not good(name) then -- the engine refuses such a name and would stop the mission
		warn("Maps: no flag can be called '" .. tostring(name) .. "', only letters, digits and _")
		return
	end
	local kind = type(value)
	map:SetAttribute("F_" .. name, (kind == "boolean" or kind == "number" or kind == "string") and value or nil)
	if movers[name] then
		solid(movers[name], value ~= nil and value ~= false)
	end
end
local function exactly(map, head, all, set)
	for key in pairs(map:GetAttributes()) do
		local name = string.match(key, "^" .. head .. "(.+)$")
		if name and (all[name] == nil or all[name] == false) then
			set(name, nil)
		end
	end
	for name, value in pairs(all) do
		if value ~= false then
			set(name, value)
		end
	end
end
function Maps.flags(map, all)
	exactly(map, "F_", all, function(name, value)
		Maps.flag(map, name, value)
	end)
end
function Maps.taken(map, all)
	exactly(map, "T_", all, function(name, value)
		if good(name) then
			map:SetAttribute("T_" .. name, value and true or nil)
		end
	end)
end
function Maps.fallen(map, all)
	exactly(map, "D_", all, function(name, value)
		if good(name) then
			map:SetAttribute("D_" .. name, value and tostring(value) or nil)
		end
	end)
end
function Maps.park(model, cf)
	moved[model] = moved[model] or model:GetPivot()
	model:PivotTo(cf)
end
function Maps.home()
	for model, cf in pairs(moved) do
		if model.Parent then
			model:PivotTo(cf)
		end
	end
	table.clear(moved)
end
return Maps
