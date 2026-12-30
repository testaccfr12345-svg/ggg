-- THE HIT: which sound belongs to which thing he does (ReplicatedStorage.Foley, client). One place for all of them: a use or a flag that is not in here has its sound in the map (attribute Sound) or in its mission.
-- tests/sounds.py checks that every name in here exists. Lists: { name, loud, seconds later, speed, take }
--   Foley.used(id, verb, where)      the hand has touched it (Props, in the frame it happens)
--   Foley.work(id)                   noises while the finger is held: { part of the time 0..1, name, loud } (HandJobs), nil = those of the job
--   Foley.verb(id, word)             another way of the hands for this one, nil = by its word
--   Foley.flag(name, on, where)      a thing of the map has changed (Props)
--   Foley.ride(on)                   he gets into a car or out of it
--   Foley.bullet(kind, part, at)     what a bullet hits · Foley.shell(at, big) an empty shell lands · Foley.near(from, to) a bullet that is not mine passes my head · Foley.drops(part, long) a gun falls
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Late = require(RS:WaitForChild("Late"))
Late.wait({ "Mix" }, 0)
local Foley = {}

local function play(where, s)
	if not Late.has("Mix", "at") then
		return
	end
	local function go()
		pcall(Late.get("Mix").at, where, s[1], { loud = s[2], speed = s[4], take = s[5] })
	end
	if s[3] then
		task.delay(s[3], go)
	else
		go()
	end
end
local function all(where, list)
	if type(list[1]) == "string" then
		play(where, list)
		return
	end
	for _, s in ipairs(list) do
		play(where, s)
	end
end
local function here(t, id) -- of this mission, else of all
	local m = workspace:GetAttribute("Mission")
	local own = m and t[string.sub(m, 1, 1) == "H" and "H" or m]
	return own and own[id] or t.all[id]
end

-- ===== he has used it =====
local PAPER, TAPE, HOOK = { "paper", 0.7, nil, nil, 3 }, { "tape_peel", 1, nil, nil, 2 }, { "hand_wood", 0.6 }
local USED = {
	all = {},
	M1 = { light = { "shop_cord", 1 }, radio1 = { "radio_click", 1, nil, nil, 2 }, radio2 = { "radio_click", 1, nil, nil, 2 }, knife = { "knife_wood_out", 1.3 }, ammo = { "take_thing", 1 }, touch = { "hand_wood", 0.5 } },
	M2 = {
		receiver = { "handset_up", 1 }, climb = { { "cloth_struggle", 1 }, { "hand_metal", 1, 0.2 }, { "land_soft", 0.7, 0.7 } }, put_down = { "phone_put", 1 },
		envelope = PAPER,
	},
	M3 = { case = { "case_open", 1 }, phone = { "phone_key", 1 }, posts = PAPER },
	M4 = { van = { { "slam_boom", 0.8 }, { "shoe_scuff", 0.8 } }, folder = PAPER, window = { "hand_metal", 0.8 }, strap = { "cloth_grab", 0.8 } },
	M5 = {
		nail = { "hand_metal", 0.5 }, pipe = { { "hand_metal", 1 }, { "cloth_struggle", 1, 0.15 }, { "hand_metal", 0.8, 0.6 } }, pipedown = { { "hand_metal", 1 }, { "cloth_struggle", 1, 0.15 } }, press = { "switch_big", 0.8 },
		envelope = { "envelope_down", 1 }, load = { { "bag_drop", 1 }, { "bag_zip", 0.7, 0.5 } }, calendar = PAPER, boxes = { "prop_box", 0.7 },
	},
	M6 = { cards = PAPER, table = { "hand_wood", 0.5 }, phone = { "phone_key", 1 }, hand = { "cloth_grab", 0.6 } },
	H = {
		tape = TAPE, wrench = TAPE, nut = { "coin_down", 0.7, nil, 1.15, 2 }, seat = { { "stool", 0.5 }, { "cloth_struggle", 0.7, 0.2 } }, cot = { { "cloth_struggle", 1 }, { "wood_creak", 1, 0.5 } }, lamp = { "switch_click", 1 },
		light = { "cord_click", 1 }, cans = { { "prop_can", 0.35 }, { "prop_can", 0.3, 0.4, 1.15 } }, canTake = { "prop_can", 0.3 }, canDoor = { "prop_can", 0.35 }, case = { "case_click", 0.8 }, frame = HOOK, cap = { "cloth_grab", 0.8 },
		order = PAPER, news = PAPER, calendar = PAPER, notebook = { PAPER, { "hand_wood", 0.4, 0.25 } }, front = { PAPER, { "hand_wood", 0.4, 0.25 } }, photo4pin = { PAPER, { "hand_wood", 0.4, 0.25 } }, clock = { "key_turn", 0.8 }, slat = { "hand_metal", 0.3 },
		nail3 = HOOK, nail4 = HOOK, nail5 = HOOK, nail6 = HOOK, wrenchWall = { "hand_metal", 1 }, pay_shoe = { "envelope_down", 1 }, pay_laundry = { "envelope_down", 1 }, pay_sal = { "envelope_down", 1 }, envelope = { "envelope_down", 1 },
		bag = { "bag_down", 0.7, nil, nil, 2 }, bagDown = { "bag_down", 0.8, nil, nil, 2 }, food = { "bag_down", 0.8, nil, nil, 2 }, write = { "pen", 1 }, gun_KNIFE = { "knife_in", 1 },
	},
}
function Foley.used(id, verb, where)
	local s = here(USED, id)
	if not s and verb == "HANG" and string.sub(id, 1, 4) == "gun_" then -- his guns on their wall: wood, then the metal rests
		s = { { "hand_wood", 0.7 }, { "hand_metal", 0.8, 0.12 } }
	end
	if s then
		all(where, s)
	end
end

-- ===== he holds the finger down =====
local GREASE = { { 0.05, "rag", 1 }, { 0.35, "rag", 1 }, { 0.65, "rag", 1 } }
local OILLAMP = { { 0.1, "film_ratchet", 0.7 }, { 0.5, "film_ratchet", 0.7 }, { 0.93, "switch_click", 1 } }
local WORK = {
	all = {},
	M6 = { lamp1 = OILLAMP, lamp2 = OILLAMP, lamp3 = OILLAMP, lamp4 = OILLAMP },
	H = {
		greaseL = GREASE, greaseR = GREASE, bolt = { { 0.05, "film_ratchet", 1 }, { 0.22, "film_ratchet", 1 }, { 0.39, "film_ratchet", 1 }, { 0.56, "film_ratchet", 1 }, { 0.73, "film_ratchet", 1 }, { 0.92, "wrench_slip", 0.7 } },
		vise = { { 0.05, "vise_turn", 1 }, { 0.45, "vise_turn", 1 }, { 0.9, "phone_crush", 1 } }, tape = { { 0.05, "tape_peel", 0.9 } }, wrench = { { 0.05, "tape_peel", 0.9 } },
		pictures = { { 0.04, "paper", 0.6 }, { 0.14, "hand_wood", 0.4 }, { 0.3, "paper", 0.6 }, { 0.4, "hand_wood", 0.4 }, { 0.56, "paper", 0.6 }, { 0.66, "hand_wood", 0.4 }, { 0.82, "paper", 0.6 }, { 0.92, "hand_wood", 0.4 } },
	},
}
function Foley.work(id)
	return here(WORK, id)
end
function Foley.cut(id, seconds) -- not everything is a rope. true = it had its own sound
	local long = seconds or 1
	if id == "fence" then -- wire after wire
		all(nil, { { "fence_cut", 1 }, { "fence_cut", 1, long * 0.36 }, { "fence_cut", 1, long * 0.72 } })
	elseif id == "chain" then
		all(nil, { { "hand_metal", 0.8 }, { "chain", 0.8, 0.15, nil, 1 }, { "cutters", 1.1, long * 0.8, nil, 3 } })
	else
		return false
	end
	return true
end
function Foley.verb(id)
	return workspace:GetAttribute("Mission") == "M2" and string.find(id, "^charge%d") and "PLANT" or nil
end

-- ===== the map has changed: { when it is set, when it is taken away } =====
local RELAY = { { "relay", 1 }, { "relay", 1 } }
local LAMP = { { "lamp_flicker", 0.8 }, { "relay", 0.8 } }
local FLAG = {
	all = { dark_house = { { "power_out", 0.9 }, { "power_on", 0.9 } } },
	M4 = { flash2 = { { "car_key", 1, nil, nil, 1 } }, flash5 = { { "car_key", 1, nil, nil, 1 } }, flash8 = { { "car_key", 1, nil, nil, 1 } }, flash11 = { { "car_key", 1, nil, nil, 1 } }, grille_torn = { { "crash", 1 } }, stair_gate = { { "gate_open", 1 } }, fan_off = { { "generator_die", 0.7 } } },
	M6 = { lamp1 = LAMP, lamp2 = LAMP, lamp3 = LAMP, lamp4 = LAMP },
	M5 = { safe = { { "safe_door", 1, 1.1, nil, 1 }, { "safe_door", 1, nil, nil, 2 } } },
	M3 = { capDown = { { "cloth_grab", 0.5 } } },
	H = { lampHers = LAMP, salLight = LAMP, salClosed = { { "stool", 0.6 } } },
}
local state, waits, playing = {}, {}, os.clock() -- a new part sets many flags at once: nobody hears that
workspace:GetAttributeChangedSignal("Mission"):Connect(function()
	table.clear(state)
end)
workspace:GetAttributeChangedSignal("Phase"):Connect(function()
	playing = os.clock()
end)
function Foley.flag(name, on, where)
	local s = here(FLAG, name) or string.find(name, "^dark_") and RELAY
	if not s then
		return
	end
	waits[name] = on
	task.delay(0.08, function() -- set and taken away in one breath (a checkpoint): only what it is in the end counts
		if waits[name] ~= on or (state[name] or false) == on then
			return
		end
		state[name] = on
		if workspace:GetAttribute("Phase") == "play" and os.clock() - playing > 1.5 and s[on and 1 or 2] then
			all(name ~= "dark_house" and where or nil, s[on and 1 or 2]) -- the whole house: everywhere
		end
	end)
end
-- a door that only knows how it opens
Foley.SHUT = { door_steel = "door_steel_shut", door_open = "door_shut", gate_creak = "gate_creak", gate_open = "gate_creak", shutter_up = "shutter_down", prop_door = "door_steel_shut", door_slide = "door_slide", locker_open = "locker", drawer = "drawer", gate_roll = "gate_roll", car_doors = "van_door" }
function Foley.locked(where)
	play(where, { "door_locked", 0.9 })
end

function Foley.ride(on)
	local m = workspace:GetAttribute("Mission")
	if m == "M4" then -- he jumps on it and off it, that is in the mission
		return
	end
	if on then
		all(nil, { { "van_door", 0.7, nil, nil, 3 }, { "cloth_struggle", 0.8, 0.3 }, { "van_start", 0.6, 0.9 } })
	else
		all(nil, { { "car_doors", 0.7, nil, nil, 1 }, { "van_door", 0.7, 0.9, nil, 4 } })
	end
end

-- ===== bullets =====
local HITS = { metal = { "hit_metal", 0.75 }, stone = { "plaster_hit", 0.55 }, wood = { "knife_wood", 0.9, nil, 1.1 }, dirt = { "shoe_scuff", 0.9, nil, 0.8 }, soft = { "fight_block", 0.45, nil, 1.2 } }
local hitAt, shellAt, nearAt = -9, -9, -9
function Foley.bullet(kind, part, at)
	local now = os.clock()
	local s = HITS[kind]
	if not s or now - hitAt < 0.11 then -- an automatic gun: every second bullet is enough, the shot itself is louder
		return
	end
	hitAt = now
	if kind == "metal" then
		local p = part
		for _ = 1, 3 do
			if not p or p == workspace then
				break
			end
			if string.find(p.Name, "Dumpster") then
				s = { "prop_dumpster", 0.8 }
				break
			end
			p = p.Parent
		end
	end
	play(at, s)
end
function Foley.shell(at, big)
	local now = os.clock()
	if now - shellAt < 0.28 then
		return
	end
	shellAt = now
	play(at, { "shell_fall", big and 0.7 or 0.55, nil, big and 0.75 or 1 })
end
function Foley.near(from, to)
	local now = os.clock()
	local eye = workspace.CurrentCamera.CFrame.Position
	local way = to - from
	local long = way.Magnitude
	if now - nearAt < 0.35 or long < 12 then
		return
	end
	local t = (eye - from):Dot(way) / (long * long)
	if t < 0.15 or t > 0.98 then -- it has not come as far as me
		return
	end
	local spot = from + way * t
	local miss = (spot - eye).Magnitude
	if miss > 7 or miss < 0.4 then
		return
	end
	nearAt = now
	play(spot, { "bullet_near", 0.85 - miss * 0.07 })
end
function Foley.drops(gun, long) -- heard when its fall is stopped by something, however it lies
	task.spawn(function()
		local part = gun:IsA("Model") and gun.PrimaryPart or gun:FindFirstChildWhichIsA("BasePart", true)
		local till, before, hits = os.clock() + 4, 0, 0
		while part and part.Parent and os.clock() < till and hits < 2 do
			local v = part.AssemblyLinearVelocity.Y
			if before < -5 and v > before * 0.4 then
				hits += 1
				play(part.Position, { long and "rifle_fall" or "pistol_fall", hits == 1 and 1 or 0.45 })
				task.wait(0.25)
				v = 0
			end
			before = v
			RunService.Heartbeat:Wait()
		end
	end)
end
function Foley.body(torso) -- a man hits the ground
	all(torso, { { "fight_fall", 1 }, { "cloth_struggle", 0.6, 0.08 } })
end
return Foley
