-- THE HIT: the place itself keeps watch (ServerScriptService.Stealth): guard cameras, the alarm of a group, noises that lure, lamps that go out. SoldierAI tells it what its men notice.
--
--	Stealth.Event				signal, one word (the director gets the same through Hub.News): spotted  spotted:<WHO or camera id>  noticed:<WHO or camera id>  found:<WHO who lies there>  alarm:<group>  calm:<group>  boss:<WHO>:<phase>  beaten:<WHO>
--	Stealth.tell(word)			fires it
--	Stealth.alarm(on, group, pos)	everybody of the group knows that somebody is there and where (nil = all groups). false = it is over at once
--	Stealth.level(group) -> 0, 1, 2		0 nobody knows anything, 1 there was an alarm (they stay careful), 2 alarm now
--	Stealth.camera(id, on, seconds)	a guard camera off or on again (off for so many seconds)
--	Stealth.noise(pos, reach)		a thing makes a noise there: whoever hears it goes and looks
--	Stealth.Call				signal for the brains: group or nil, pos, "camera" when one of them saw it		(alarm)
--	Stealth.dazzle(pos, look, reach, half, seconds)		headlights go on there: men who look into them see nothing for 3 s and do not shoot
--	Stealth.flag(name, on)			the brains change the world too: the map shows it at once, the director hears "flag:<name>:on|off" and remembers it
--	Stealth.fix(lamp) -> boolean	somebody has found the switch: this lamp of Senses.lamps() burns again (fixed:<lamp id>), unless its glass is broken
--	Stealth.Lure				signal for the brains: pos, reach, "light", lamp	(a lamp went out there: the nearest one goes and turns it on again, 4 s with his back to the room. Mark Fix_<lamp id> or Fix_<zone> = where its switch is, else he stands under it)
--	Stealth.dress(model, aware)		attribute Aware 0..1 in steps of 0.05 (nil = nothing) on a man or a camera
--
-- A guard camera = Model in the map with the attribute GuardCamera = "<id>" and a child Head (part or model) that turns around its pivot, lens along -Z. Numbers: Sweep Turn Wait Start (RS.Sweep), Sees 55, Half 24 (half its view, degrees), K 0.9 (how fast it notices), Group.
-- It sees nothing where it is dark. It is off while the map has the flag broke_<id> (shot) or hack_<id> (its picture stands still). It writes on its Model: Aware, Off, Yaw (it follows somebody; nil = it swings to and fro), so the client draws the same.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Hub = require(SSS:WaitForChild("EnemyHub"))
local Senses = require(SSS:WaitForChild("Senses"))
local Maps = require(SSS:WaitForChild("Maps"))
local Sweep = require(RS:WaitForChild("Sweep"))

local V3 = Vector3.new
local now = Hub.now
local Stealth = {}
local function signal()
	local e = Instance.new("BindableEvent")
	return e, e.Event
end
local event, call, lure
event, Stealth.Event = signal()
call, Stealth.Call = signal()
lure, Stealth.Lure = signal()
function Stealth.tell(word)
	Hub.tell(word) -- the director hears it as an event of this name
	event:Fire(word)
end

Stealth.dazzle = Senses.dazzle
local burning, burningOf = {}, false -- which lamps burned when I looked last
function Stealth.flag(name, on)
	local map = Senses.map()
	if map then
		Maps.flag(map, name, on and true or nil)
		Stealth.tell("flag:" .. name .. ":" .. (on and "on" or "off"))
	end
end
function Stealth.fix(l)
	local map = Senses.map()
	if not map or l.light or map:GetAttribute("F_broke_" .. l.id) then
		return false
	end
	if l.flag and not map:GetAttribute("F_" .. l.flag) then
		Stealth.flag(l.flag, true)
	end
	if l.unless and map:GetAttribute("F_" .. l.unless) then
		Stealth.flag(l.unless, false)
	end
	if l.zone then
		for _, z in ipairs({ l.zone, l.small }) do
			if map:GetAttribute("F_dark_" .. z) then
				Stealth.flag("dark_" .. z, false)
			end
		end
	end
	burning[l] = true -- goes it out again at once, somebody comes again
	Stealth.tell("fixed:" .. l.id)
	return true
end

function Stealth.dress(model, aware)
	local a = math.floor(math.clamp(aware, 0, 1) * 20 + 0.5) / 20
	a = a > 0 and a or nil
	if model:GetAttribute("Aware") ~= a then
		model:SetAttribute("Aware", a)
	end
end

-- ===== alarm =====
local groups = {} -- name -> { level, pos, quiet = seconds nobody of them hunts }
local HUNTS = { alert = true, combat = true, search = true, warn = true }
local function of(group)
	group = group or "all"
	local g = groups[group]
	if not g then
		g = { level = 0, quiet = 0 }
		groups[group] = g
	end
	return g
end
function Stealth.level(group)
	return math.max(of(group).level, of("all").level)
end
function Stealth.alarm(on, group, pos, by)
	local g = of(group)
	if on then
		pos = pos or g.pos
		if not pos then
			local y = Senses.you()
			pos = y and y.at
		end
		local new = g.level ~= 2
		g.level, g.pos, g.quiet = 2, pos, 0
		if new then
			Stealth.tell("alarm:" .. (group or "all"))
		end
		call:Fire(group, pos, new and by or nil)
	else
		for name, x in pairs(groups) do
			if (group == nil or name == group) and x.level > 0 then
				x.level = 0
				Stealth.tell("calm:" .. name)
			end
		end
		call:Fire(group, nil)
	end
end
local function hunted(group)
	for m in pairs(Senses.men) do
		if (group == "all" or m:GetAttribute("Group") == group) and HUNTS[m:GetAttribute("State")] then
			return true
		end
	end
	return false
end

function Stealth.noise(pos, reach)
	Hub.noise(pos, reach)
end

-- ===== cameras =====
local cams, camsOf = {}, false
local function headOf(model)
	local h = model:FindFirstChild("Head")
	if h and h:IsA("Model") then
		return h, h:GetPivot()
	elseif h and h:IsA("BasePart") then
		return h, h:GetPivot()
	end
	return nil, model:GetPivot()
end
local function readCams(map)
	camsOf, cams = map, {}
	for _, d in ipairs(map and map:GetDescendants() or {}) do
		local id = d:IsA("Model") and d:GetAttribute("GuardCamera")
		if id then
			local _, rest = headOf(d)
			local half = d:GetAttribute("Half") or 24
			cams[tostring(id)] = {
				id = tostring(id), model = d, rest = rest, n = Sweep.numbers(d), aware = 0, group = d:GetAttribute("Group"),
				C = { sight = d:GetAttribute("Sees") or 55, k = d:GetAttribute("K") or 0.9, near = 0, needs = 0.3 },
				o = { cos = math.cos(math.rad(half)), tall = math.tan(math.rad(math.min(half + 22, 60))) }, seenAt = -99, yaw = 0,
			}
			CollectionService:AddTag(d, "Watcher")
		end
	end
end
function Stealth.camera(id, on, seconds)
	local c = cams[tostring(id)]
	if c then
		c.sleep = on == false and now() + (seconds or 1e9) or nil
	end
end
function Stealth.cameras()
	return cams
end
local function camera(c, t, dt)
	local m = c.model
	local map = camsOf
	local off = map:GetAttribute("F_broke_" .. c.id) or map:GetAttribute("F_hack_" .. c.id) or c.sleep and t < c.sleep
	off = off and true or nil
	if m:GetAttribute("Off") ~= off then
		m:SetAttribute("Off", off)
	end
	if off then
		if c.aware > 0 then
			c.aware, c.told = 0, false
			Stealth.dress(m, 0)
			m:SetAttribute("Yaw", nil)
		end
		return
	end
	local from = c.rest.Position
	local yaw = c.follow or Sweep.yaw(c.n, t)
	local look = (c.rest * CFrame.Angles(0, math.rad(yaw), 0)).LookVector * V3(1, 0, 1)
	look = look.Magnitude > 0.01 and look.Unit or V3(0, 0, -1)
	local y = Senses.you()
	local rate = y and Senses.notice(from, look, c.C, c.o)
	if rate then
		c.aware, c.seenAt, c.at = math.min(1, c.aware + rate * dt), t, y.at
	elseif t - c.seenAt > 1.2 then
		c.aware = math.max(0, c.aware - 0.35 * dt)
	end
	if c.aware >= 0.3 and c.at then -- it stops and looks at what moves there
		local d = c.rest:PointToObjectSpace(c.at)
		local want = math.clamp(math.deg(math.atan2(-d.X, -d.Z)), -c.n.sweep - 12, c.n.sweep + 12)
		c.follow = yaw + math.clamp(want - yaw, -40 * dt, 40 * dt)
		if not c.noticed then
			c.noticed = true
			Stealth.tell("noticed:" .. c.id)
		end
		local send = math.floor(c.follow * 2 + 0.5) / 2
		if m:GetAttribute("Yaw") ~= send then
			m:SetAttribute("Yaw", send)
		end
	elseif c.follow and c.aware <= 0.02 then -- nobody there any more: it takes up its round again
		local want = Sweep.yaw(c.n, t)
		c.follow += math.clamp(want - c.follow, -40 * dt, 40 * dt)
		if math.abs(want - c.follow) < 1.5 then
			c.follow, c.noticed = nil, false
			m:SetAttribute("Yaw", nil)
		else
			m:SetAttribute("Yaw", math.floor(c.follow * 2 + 0.5) / 2)
		end
	end
	if c.aware >= 1 and (not c.told or t - c.told > 6) then -- it goes on calling as long as it sees him
		if not c.told then
			Stealth.tell("spotted")
			Stealth.tell("spotted:" .. c.id)
		end
		c.told = t
		Stealth.alarm(true, c.group, c.at, "camera")
	elseif c.told and c.aware < 0.2 then
		c.told = nil
	end
	Stealth.dress(m, c.aware)
end

-- ===== lamps that go out =====
local function watchLamps()
	local lamps, map = Senses.lamps()
	if map ~= burningOf then
		burningOf, burning = map, {}
		for _, l in ipairs(lamps) do
			burning[l] = map and Senses.burns(l, map) or false
		end
		return
	end
	local out = {}
	for _, l in ipairs(lamps) do
		local on = Senses.burns(l, map)
		if burning[l] and not on then
			table.insert(out, l)
		end
		burning[l] = on
	end
	if #out > 0 and #out < 3 then -- one lamp: somebody goes and looks. Three at once: the power is gone, and that is no place to look at
		for _, l in ipairs(out) do
			lure:Fire(l.at, 45, "light", l)
		end
	elseif #out >= 3 then
		lure:Fire(nil, 0, "power")
	end
end

-- ===== the clock of all this =====
local acc, slow = 0, 0
RunService.Heartbeat:Connect(function(dt)
	if Hub.paused then
		return
	end
	acc += dt
	if acc < 0.1 then
		return
	end
	debug.profilebegin("Men cameras")
	local stepped = acc
	acc = 0
	local map = Senses.map()
	if map ~= camsOf then
		readCams(map)
	end
	local t = now()
	for _, c in pairs(cams) do
		camera(c, t, stepped)
	end
	slow += stepped
	if slow > 0.4 then
		watchLamps()
		for name, g in pairs(groups) do
			if g.level == 2 then
				g.quiet = hunted(name) and 0 or g.quiet + slow
				if g.quiet > 2 then -- they have given up
					g.level = 1
					Stealth.tell("calm:" .. name)
				end
			end
		end
		slow = 0
	end
	debug.profileend()
end)
table.insert(Hub.clearing, function() -- a new try: nobody remembers an alarm
	table.clear(groups)
	for _, c in pairs(cams) do
		c.aware, c.told, c.noticed, c.follow, c.seenAt, c.sleep = 0, nil, false, nil, -99, nil
		Stealth.dress(c.model, 0)
		c.model:SetAttribute("Yaw", nil)
	end
	burningOf = false
end)

return Stealth
