-- TEMP gun tuner: one layout for every gun. Remove before release.
-- A gun adds an entry to DEFS (tabs -> steps -> MOVE/TURN/TIME). The panel never changes.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local SIZES = { { "S", 0.1 }, { "M", 0.5 }, { "L", 1 } }
local AX = { { "X", "L/R", Color3.fromRGB(192, 57, 43) }, { "Y", "U/D", Color3.fromRGB(39, 174, 96) }, { "Z", "F/B", Color3.fromRGB(74, 144, 226) } }

-- display = real value * scale, so S/M/L (0.1 / 0.5 / 1) are sensible for every value
local POS, ANG, TIME = 10, 1, 100

local function vec(get, set, scale)
	return { kind = "vec", get = get, set = set, scale = scale }
end
local function rows(list)
	return { kind = "rows", rows = list }
end
-- the panel shows 3 rows: split a long list into steps of 3
local function chunk(name, list)
	local out = {}
	for i = 1, #list, 3 do
		local part = {}
		for j = i, math.min(i + 2, #list) do table.insert(part, list[j]) end
		table.insert(out, { name = name .. (#list > 3 and (" " .. math.ceil(i / 3)) or ""), TIME = rows(part) })
	end
	return out
end
local function tfield(tbl, key, scale)
	return vec(function() return tbl[key] end, function(v) tbl[key] = v end, scale)
end
local function keyTime(track, k)
	return function(v)
		local lo = track[k - 1] and track[k - 1][1] + 0.02 or 0
		local hi = track[k + 1] and track[k + 1][1] - 0.02 or 99
		track[k][1] = math.clamp(v, lo, hi)
	end
end
-- "AT THIS MOMENT": edits a key at the current timeline time (adds one if there is none there), so the change only applies around that moment
local function autoKey(track, t, v, ease)
	-- one key per moment: drop any key on this moment, then put the new one exactly here (no near-duplicates that fight each other)
	for i = #track, 1, -1 do
		if math.abs(track[i][1] - t) < 0.001 then table.remove(track, i) end
	end
	local i = 1
	while track[i] and track[i][1] < t do i += 1 end
	table.insert(track, i, { t, v, ease })
end
local function nowOf(T)
	if not T.freeze then
		T.freeze = T.t or 0 -- editing pauses the reload where it is
		T.start()
	end
	return T.freeze
end
-- screen = true: the keys live in the gun's own axes, but X/Y/Z on the panel are the screen (right / up / in-out)
local function moment(T, track, len, scale, screen)
	return vec(function()
		local v = T.offAt(track, T.freeze or T.t or 0, len())
		return (screen and T.gunRot) and T.gunRot * v or v
	end, function(v)
		local t = nowOf(T)
		autoKey(track, t, (screen and T.gunRot) and T.gunRot:Inverse() * v or v)
	end, scale)
end
local FINE, TURN = 50, 0.2 -- S/M/L = 0.002/0.01/0.02 studs, 0.5/2.5/5 degrees

local DEFS = {}
DEFS.R870 = {
	tool = "Remington 870",
	ready = function() return _G.SGTune end,
	build = function(T)
		local function field(f, scale)
			return vec(function() return T[f] end, function(v) T[f] = v end, scale)
		end
		local names = { "AT POUCH", "UNDER GUN", "INTO HOLE", "PUSHED IN", "HOLDS", "DROPS AWAY" }
		local hand = {}
		for k = 1, 6 do
			local s = { name = names[k], at = function() return T.keys[k][1] end }
			s.MOVE = vec(function() return T.keys[k][2] end, function(v) T.keys[k][2] = v end, POS)
			if k > 1 then
				local list = { { "AT TIME", function() return T.keys[k][1] end, function(v)
					T.keys[k][1] = math.clamp(v, T.keys[k - 1][1] + 0.02, T.keys[k + 1][1] - 0.02)
				end, TIME } }
				if k == 6 then
					table.insert(list, { "LOOP END", function() return T.keys[7][1] end, function(v)
						T.keys[7][1] = math.clamp(v, T.keys[6][1] + 0.02, 3)
					end, TIME })
				end
				s.TIME = rows(list)
			end
			hand[k] = s
		end
		local function num(name, f, scale, lo)
			return { name, function() return T[f] end, function(v) T[f] = math.max(lo or 0, v) end, scale }
		end
		return {
			title = "R870",
			tabs = {
				{ name = "L HAND", steps = hand },
				{ name = "R HAND", steps = { { name = "RIGHT ARM", MOVE = field("rpos", POS), TURN = field("rrot", ANG) } } },
				{ name = "SHELL", steps = { { name = "IN HAND", MOVE = field("shell", POS) }, { name = "PUSH IN", MOVE = field("push", POS) }, { name = "AT HOLE", MOVE = field("inC", POS) }, { name = "IN TUBE", MOVE = field("deepC", POS) } } },
				{ name = "GUN", steps = { { name = "DURING RELOAD", MOVE = field("move", POS), TURN = field("rot", ANG) } } },
				{ name = "LIFTER", steps = { { name = "OPEN ANGLE", TURN = rows({ num("OPEN", "lift", ANG) }) } } },
				{ name = "HOLD", steps = { { name = "GUN ON SCREEN", MOVE = field("hpos", POS), TURN = field("hrot", ANG) }, { name = "LEFT HAND IDLE", MOVE = field("lpos", POS) } } },
				{ name = "TIMING", steps = { { name = "TIMING", TIME = rows({ num("SPEED", "speed", 10, 0.05), num("SHELL IN", "insertT", TIME), num("SHELL HIDE", "goneT", TIME) }) } } },
			},
			reload = function() T.start() end,
			getT = function() return T.freeze or T.t or 0 end,
			setT = function(t)
				T.freeze = math.clamp(t, 0, T.keys[#T.keys][1] - 0.01)
				T.start()
			end,
			play = function() T.freeze = nil end,
			paused = function() return T.freeze ~= nil end,
			loopEnd = function() return T.keys[#T.keys][1] end,
			ticks = function()
				local out = {}
				for _, k in ipairs(T.keys) do table.insert(out, k[1]) end
				return out
			end,
			look = function(cf) T.viewCF = cf end,
			looking = function() return T.viewCF end,
			dump = function()
				local function v3(v) return { v.X, v.Y, v.Z } end
				local keys = {}
				for i, k in ipairs(T.keys) do keys[i] = { k[1], v3(k[2]) } end
				return { gun = "R870", keys = keys, shell = v3(T.shell), push = v3(T.push), rot = v3(T.rot), move = v3(T.move), rpos = v3(T.rpos), rrot = v3(T.rrot), speed = T.speed, insertT = T.insertT, goneT = T.goneT, lift = T.lift, inC = v3(T.inC), deepC = v3(T.deepC), hpos = v3(T.hpos), hrot = v3(T.hrot), lpos = v3(T.lpos) }
			end,
		}
	end,
}

DEFS.MiniUzi = {
	tool = "Mini Uzi",
	ready = function() return _G.UziTune end,
	build = function(T)
		local function field(f, scale)
			return vec(function() return T[f] end, function(v) T[f] = v end, scale)
		end
		local names = { "REACH", "WRAP FINGERS", "ON THE MAG", "THUMB PRESS", "RELEASE", "SLOW PULL", "CLEAR", "DROP", "AT POUCH", "GRAB NEW", "COMES UP", "SLOW DOWN", "FIND WELL", "SLIDE IN", "PUSH HOME", "TUG", "BACK", "LET GO" }
		local function len() return T.rl.done end
		local hand = { { name = "HAND AT THIS MOMENT", MOVE = moment(T, T.trk.hand, len, 10) } }
		for k = 2, #T.keys - 1 do
			hand[k] = {
				name = names[k - 1] or ("KEY " .. k),
				at = function() return T.keys[k][1] end,
				MOVE = vec(function() return T.keys[k][2] end, function(v) T.keys[k][2] = v end, 50),
				TIME = rows({ { "AT TIME", function() return T.keys[k][1] end, function(v)
					T.keys[k][1] = math.clamp(v, T.keys[k - 1][1] + 0.02, T.keys[k + 1][1] - 0.02)
				end, TIME } }),
			}
		end
		local function ev(label, f)
			return { label, function() return T.rl[f] end, function(v) T.rl[f] = math.max(0, v) end, TIME }
		end
		local UP, UA = 50, 0.2 -- steps: S/M/L = 0.002/0.01/0.02 studs and 0.5/2.5/5 degrees
		return {
			title = "MINI UZI",
			tabs = {
				{ name = "GUN", steps = { { name = "GUN ONLY (hand stays)", MOVE = field("goff", UP), TURN = field("rot", UA) } } },
				{ name = "HOLD", steps = { { name = "GUN + ARM TOGETHER", MOVE = field("grip", UP), TURN = field("rot", UA) } } },
				{ name = "R HAND", steps = { { name = "ARM", MOVE = field("sh", UP), TURN = field("arot", UA) }, { name = "HAND ON GRIP", MOVE = field("hand", UP) }, { name = "ARM DURING RELOAD", MOVE = field("shRl", 10) } } },
				{ name = "L HAND", steps = hand },
				{ name = "RLD GUN", steps = { { name = "GUN AT THIS MOMENT", MOVE = moment(T, T.trk.gun, len, UP), TURN = moment(T, T.trk.gunR, len, UA) }, { name = "GUN WHOLE RELOAD", MOVE = field("magP", UP), TURN = field("magR", UA) } } },
				{ name = "MAG", steps = { { name = "MAG AT THIS MOMENT", MOVE = moment(T, T.trk.mag, len, 10), TURN = moment(T, T.trk.magR, len, UA) } } },
				{ name = "TIMING", steps = (function()
					local st = chunk("EVENTS", { ev("MAG OUT", "magOut"), ev("MAG DROPS", "drop"), ev("NEW MAG", "newMag"), ev("MAG IN", "magIn"), ev("SLAP", "slap"), ev("DONE", "done") })
					table.insert(st, { name = "SPEED", TIME = rows({ { "SPEED", function() return T.speed end, function(v) T.speed = math.max(0.1, v) end, 10 } }) })
					return st
				end)() },
			},
			reload = function() T.start() end,
			getT = function() return T.freeze or T.t or 0 end,
			setT = function(t)
				T.freeze = math.clamp(t, 0, T.keys[#T.keys][1] - 0.01)
				T.start()
			end,
			play = function() T.freeze = nil end,
			paused = function() return T.freeze ~= nil end,
			loopEnd = function() return T.keys[#T.keys][1] end,
			ticks = function()
				local out = {}
				for _, k in ipairs(T.keys) do table.insert(out, k[1]) end
				return out
			end,
			look = function(cf) T.viewCF = cf end,
			looking = function() return T.viewCF end,
			dump = function()
				local function v3(v) return { v.X, v.Y, v.Z } end
				local keys = {}
				for i, k in ipairs(T.keys) do keys[i] = { k[1], v3(k[2]) } end
				return { gun = "MiniUzi", keys = keys, rl = T.rl, speed = T.speed, magOff = v3(T.magOff), magRot = v3(T.magRot), magP = v3(T.magP), magR = v3(T.magR), grip = v3(T.grip), rot = v3(T.rot), sh = v3(T.sh), arot = v3(T.arot), goff = v3(T.goff), hand = v3(T.hand) }
			end,
		}
	end,
}

DEFS.AKM = {
	tool = "AKM",
	ready = function() return _G.AKTune end,
	build = function(T)
		local function field(f, scale) return tfield(T, f, scale) end
		local function len() return T.rl.length end
		local function num(tbl, label, f) return { label, function() return tbl[f] end, function(v) tbl[f] = math.max(0, v) end, TIME } end
		local timing = chunk("EVENTS", { num(T.rl, "MAG OUT", "magOut"), num(T.rl, "MAG IN", "magIn"), num(T.rl, "REFILL", "refill") })
		for _, st in ipairs(chunk("EMPTY BOLT", { num(T.bolt, "PULL", "pull"), num(T.bolt, "RELEASE", "release"), num(T.bolt, "SLAM", "slam") })) do table.insert(timing, st) end
		table.insert(timing, { name = "SPEED", TIME = rows({ { "SPEED", function() return T.speed end, function(v) T.speed = math.max(0.1, v) end, 10 } }) })
		return {
			title = "AKM",
			tabs = {
				{ name = "HOLD", steps = { { name = "GUN ON SCREEN", MOVE = field("hpos", FINE), TURN = field("hrot", TURN) } } },
				{ name = "RLD GUN", steps = { { name = "GUN AT THIS MOMENT", MOVE = moment(T, T.trk.gun, len, 10), TURN = moment(T, T.trk.gunR, len, TURN) } } },
				{ name = "L HAND", steps = { { name = "L HAND AT THIS MOMENT", MOVE = moment(T, T.trk.hand, len, 10, true) } } },
				{ name = "MAG", steps = { { name = "MAG AT THIS MOMENT", MOVE = moment(T, T.trk.mag, len, 10, true) } } },
				{ name = "R HAND", steps = { { name = "R HAND AT THIS MOMENT", MOVE = moment(T, T.trk.rhand, len, 10, true) } } },
				{ name = "TIMING", steps = timing },
			},
			reload = function() T.start() end,
			getT = function() return T.freeze or T.t or 0 end,
			setT = function(t)
				T.freeze = math.clamp(t, 0, T.rl.length - 0.01)
				T.start()
			end,
			play = function() T.freeze = nil end,
			paused = function() return T.freeze ~= nil end,
			loopEnd = function() return T.rl.length end,
			ticks = function() return { T.rl.magOut, T.rl.magIn, T.rl.refill } end,
			look = function(cf) T.viewCF = cf end,
			looking = function() return T.viewCF end,
			dump = function()
				local function v3(v) return { v.X, v.Y, v.Z } end
				return { gun = "AKM", hpos = v3(T.hpos), hrot = v3(T.hrot), speed = T.speed, magOut = T.rl.magOut, magIn = T.rl.magIn, refill = T.rl.refill, pull = T.bolt.pull, release = T.bolt.release, slam = T.bolt.slam }
			end,
		}
	end,
}

DEFS.USP = {
	tool = { "USP Compact", "USP Compact SD" },
	ready = function() return _G.PistolTune end,
	build = function(T)
		local V, A, E = T.V, T.anims.ReloadTactical, T.anims.ReloadEmpty
		-- both reloads share the same keys: every edit goes into both
		local function both(track, k, slot)
			return function() return A[track][k][slot] end, function(v)
				A[track][k][slot] = v
				if E[track][k] then E[track][k][slot] = v end
			end
		end
		local function bothVec(track, k, scale)
			local g, st = both(track, k, 2)
			return vec(g, st, scale)
		end
		local function bothTime(track, k)
			local set = keyTime(A[track], k)
			return function(v)
				set(v)
				if E[track][k] then E[track][k][1] = A[track][k][1] end
			end
		end
		local function bothField(key, scale)
			return vec(function() return A[key] end, function(v) A[key] = v E[key] = v end, scale)
		end
		local function pmoment(track, scale, screen)
			return vec(function()
				local v = T.sample(A[track], T.freeze or T.t or 0, Vector3.zero)
				return (screen and T.gunRot) and T.gunRot * v or v
			end, function(v)
				local t = nowOf(T)
				if screen and T.gunRot then v = T.gunRot:Inverse() * v end
				autoKey(A[track], t, v, "smooth")
				autoKey(E[track], t, v, "smooth")
			end, scale)
		end
		local gun = { { name = "GUN AT THIS MOMENT", MOVE = pmoment("gpos", 10), TURN = pmoment("ori", TURN) } }
		for k = 1, #A.gpos do
			gun[k + 1] = {
				name = "KEY " .. k,
				at = function() return A.gpos[k][1] end,
				MOVE = bothVec("gpos", k, FINE),
				TURN = A.ori[k] and bothVec("ori", k, TURN) or nil,
				TIME = rows({ { "MOVE TIME", function() return A.gpos[k][1] end, bothTime("gpos", k), TIME }, A.ori[k] and { "TURN TIME", function() return A.ori[k][1] end, bothTime("ori", k), TIME } or nil }),
			}
		end
		local mag = { { name = "MAG AT THIS MOMENT", MOVE = pmoment("magOff", 10, true) } }
		for k = 1, #A.magOff do
			table.insert(mag, {
				name = "MAG POS " .. k,
				at = function() return A.magOff[k][1] end,
				MOVE = bothVec("magOff", k, FINE),
				TIME = rows({ { "AT TIME", function() return A.magOff[k][1] end, bothTime("magOff", k), TIME } }),
			})
		end
		for k = 1, #A.magOut do
			local g, st = both("magOut", k, 2)
			table.insert(mag, {
				name = "MAG SLIDE " .. k,
				at = function() return A.magOut[k][1] end,
				TIME = rows({ { "OUT", g, st, 100 }, { "AT TIME", function() return A.magOut[k][1] end, bothTime("magOut", k), TIME } }),
			})
		end
		local evs = {}
		for i, e in ipairs(A.events) do
			table.insert(evs, { string.upper(e[2]):sub(1, 9), function() return A.events[i][1] end, function(v)
				A.events[i][1] = math.max(0, v)
				if E.events[i] then E.events[i][1] = A.events[i][1] end
			end, TIME })
		end
		table.insert(evs, { "LENGTH", function() return A.Time end, function(v) A.Time = math.max(0.3, v) E.Time = A.Time end, TIME })
		return {
			title = "USP",
			tabs = {
				{ name = "HOLD", steps = { { name = "GUN ON SCREEN", MOVE = tfield(T, "hpos", FINE), TURN = tfield(T, "hrot", TURN) } } },
				{ name = "R HAND", steps = { { name = "HAND ON GUN", MOVE = tfield(V, "RightHand", FINE) }, { name = "SHOULDER", MOVE = tfield(V, "RightShoulder", FINE) } } },
				{ name = "L HAND", steps = { { name = "HAND ON GUN", MOVE = tfield(V, "LeftHand", FINE) }, { name = "SHOULDER", MOVE = tfield(V, "LeftShoulder", FINE) } } },
				{ name = "RLD GUN", steps = gun },
				{ name = "RLD ARMS", steps = {
					{ name = "R HAND (RELOAD)", MOVE = tfield(V, "RightReloadHand", FINE) },
					{ name = "R SHOULDER (RELOAD)", MOVE = tfield(V, "RightReloadShoulder", FINE) },
					{ name = "L SHOULDER (RELOAD)", MOVE = tfield(V, "LeftReloadShoulder", FINE) },
					{ name = "L HAND AWAY", MOVE = tfield(V, "LeftAway", FINE) },
					{ name = "GUN ONLY", MOVE = bothField("GunOnlyPos", FINE), TURN = bothField("GunOnlyRot", TURN) },
				} },
				{ name = "MAG", steps = mag },
				{ name = "TIMING", steps = chunk("EVENTS", evs) },
			},
			reload = function() T.start() end,
			getT = function() return T.freeze or T.t or 0 end,
			setT = function(t)
				T.freeze = math.clamp(t, 0, A.Time - 0.01)
				T.start()
			end,
			play = function() T.freeze = nil end,
			paused = function() return T.freeze ~= nil end,
			loopEnd = function() return A.Time end,
			ticks = function()
				local out = {}
				for _, k in ipairs(A.gpos) do table.insert(out, k[1]) end
				return out
			end,
			look = function(cf) T.viewCF = cf end,
			looking = function() return T.viewCF end,
			dump = function()
				local function v3(v) return { v.X, v.Y, v.Z } end
				return { gun = "USP", hpos = v3(T.hpos), hrot = v3(T.hrot) }
			end,
		}
	end,
}

DEFS.Deagle = {
	tool = { "Desert Eagle", "Gold Desert Eagle" },
	ready = function() return _G.DeagleTune end,
	build = function(T)
		local g = DEFS.USP.build(T)
		g.title = "DEAGLE"
		return g
	end,
}

-- the panel follows the gun in your hand
local function equippedDef()
	local ch = player.Character
	local tool = ch and ch:FindFirstChildOfClass("Tool")
	if not tool then return nil end
	for key, d in pairs(DEFS) do
		local match = d.tool == tool.Name or (type(d.tool) == "table" and table.find(d.tool, tool.Name) ~= nil)
		if match and d.ready() then return key, d end
	end
	return nil
end
local G, GKEY
while not G do
	local key, d = equippedDef()
	if d then
		G, GKEY = d.build(d.ready()), key
	else
		task.wait(0.3)
	end
end

-- HOLD ONLY: when on, nothing starts a reload, so you can tune the idle viewmodel
local holdOnly = false
do
	local rawSetT, rawReload = G.setT, G.reload
	G.setT = function(t)
		if not holdOnly then rawSetT(t) end
	end
	G.reload = function()
		if not holdOnly then rawReload() end
	end
end

-- ===== state =====
local tabI, stepI, mode, sizeI = 1, 1, "MOVE", 1
local undo, first = {}, {}
local function tab() return G.tabs[tabI] end
local function step() return tab().steps[stepI] end
local function curMode() return step()[mode] end
local function fixMode()
	if not curMode() then
		for _, m in ipairs({ "MOVE", "TURN", "TIME" }) do
			if step()[m] then mode = m return end
		end
	end
end
local function rowList()
	local m = curMode()
	if not m then return {} end
	if m.kind == "rows" then
		local out = {}
		for i, r in ipairs(m.rows) do
			out[i] = { name = r[1], color = Color3.fromRGB(70, 76, 92), get = r[2], set = r[3], scale = r[4] }
		end
		return out
	end
	local out = {}
	for i, a in ipairs(AX) do
		local ax = a[1]
		out[i] = {
			name = a[1] .. "  " .. a[2], color = a[3], scale = m.scale,
			get = function() return m.get()[ax] end,
			set = function(v)
				local o = m.get()
				m.set(Vector3.new(ax == "X" and v or o.X, ax == "Y" and v or o.Y, ax == "Z" and v or o.Z))
			end,
		}
	end
	return out
end
local function keyOf(i) return tabI .. "/" .. stepI .. "/" .. mode .. "/" .. i end

-- ===== ui helpers =====
local DARK, MID, GOLD, BLUE, GREEN, RED = Color3.fromRGB(18, 20, 26), Color3.fromRGB(58, 65, 80), Color3.fromRGB(255, 216, 74), Color3.fromRGB(74, 144, 226), Color3.fromRGB(39, 174, 96), Color3.fromRGB(192, 57, 43)
local PW, PH = 300, 352

local gui = Instance.new("ScreenGui")
gui.Name = "GunTuner"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Parent = player:WaitForChild("PlayerGui")

-- everything is laid out in design units and multiplied by K (fits the screen height)
while camera.ViewportSize.Y < 50 do task.wait() end
local K = math.clamp((camera.ViewportSize.Y - 24) / PH, 0.6, 1.5) * 0.84 -- user: 16% smaller
local function corner(o, r) Instance.new("UICorner", o).CornerRadius = UDim.new(0, (r or 8) * K) end
local function isPress(i) return i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 end

local function mk(class, parent, x, y, w, h, color, text, size)
	local o = Instance.new(class)
	o.Position = UDim2.fromOffset(x * K, y * K)
	o.Size = UDim2.fromOffset(w * K, h * K)
	o.BackgroundColor3 = color or MID
	o.BorderSizePixel = 0
	if text then
		o.Text = text
		o.Font = Enum.Font.GothamBold
		o.TextSize = math.floor((size or 13) * K)
		o.TextColor3 = Color3.new(1, 1, 1)
	end
	if class == "TextButton" then o.AutoButtonColor = false end
	o.Parent = parent
	corner(o)
	return o
end
-- instant on touch; optional hold-to-repeat that always stops when the finger lifts
local function press(b, cb, repeatHold, onStart)
	b.InputBegan:Connect(function(i)
		if not isPress(i) then return end
		if onStart then onStart() end
		local base = b.BackgroundColor3
		b.BackgroundColor3 = base:Lerp(Color3.new(1, 1, 1), 0.25)
		cb()
		local live = true
		local c
		c = UIS.InputEnded:Connect(function(e)
			if e == i or e.UserInputType == Enum.UserInputType.MouseButton1 then
				live = false
				b.BackgroundColor3 = base
				c:Disconnect()
			end
		end)
		if repeatHold then
			task.delay(0.5, function()
				while live do
					cb()
					task.wait(0.06)
				end
			end)
		end
	end)
end

-- ===== panel =====
local panel = mk("Frame", gui, 8, 8, PW, PH, DARK)
panel.BackgroundTransparency = 0.1
panel.Active = true
local stroke = Instance.new("UIStroke", panel)
stroke.Color = Color3.fromRGB(58, 63, 76)
stroke.Thickness = 2

local head = mk("TextButton", panel, 0, 0, PW, 32, RED, "", 13)
local title = mk("TextLabel", head, 10, 0, 140, 32, RED, "≡  TUNE · " .. G.title, 12)
title.BackgroundTransparency = 1
title.TextXAlignment = Enum.TextXAlignment.Left
local hideB = mk("TextButton", head, PW - 70, 5, 62, 22, Color3.new(1, 1, 1), "HIDE", 12)
hideB.TextColor3 = RED
local holdB = mk("TextButton", head, PW - 150, 5, 74, 22, MID, "HOLD OFF", 11)
press(holdB, function()
	holdOnly = not holdOnly
	if holdOnly then G.play() end
end)

-- tabs
local tabBtns = {}
local tw = (PW - 16 - 4 * (#G.tabs - 1)) / #G.tabs
for i, t in ipairs(G.tabs) do
	local b = mk("TextButton", panel, 8 + (i - 1) * (tw + 4), 38, tw, 28, MID, t.name, 9)
	tabBtns[i] = b
	press(b, function()
		tabI, stepI = i, 1
		fixMode()
		if t.name == "HOLD" then G.play() end
		if tab().steps[1].at then G.setT(tab().steps[1].at()) end
	end)
end

-- step row
local prevB = mk("TextButton", panel, 8, 72, 40, 30, MID, "◀", 16)
local nextB = mk("TextButton", panel, PW - 48, 72, 40, 30, MID, "▶", 16)
local stepL = mk("TextLabel", panel, 52, 72, PW - 104, 30, Color3.fromRGB(35, 39, 51), "", 12)
local function goStep(d)
	local n = #tab().steps
	stepI = (stepI - 1 + d) % n + 1
	fixMode()
	if step().at then G.setT(step().at()) end
end
press(prevB, function() goStep(-1) end)
press(nextB, function() goStep(1) end)

-- mode + size row
local modeBtns, sizeBtns = {}, {}
for i, m in ipairs({ "MOVE", "TURN", "TIME" }) do
	local b = mk("TextButton", panel, 8 + (i - 1) * 50, 108, 47, 28, MID, m, 11)
	modeBtns[m] = b
	press(b, function()
		if step()[m] then mode = m end
	end)
end
mk("TextLabel", panel, 160, 108, 30, 28, DARK, "STEP", 9).BackgroundTransparency = 1
for i, s in ipairs(SIZES) do
	local b = mk("TextButton", panel, 190 + (i - 1) * 35, 108, 32, 28, MID, s[1], 13)
	sizeBtns[i] = b
	press(b, function() sizeI = i end)
end

-- value rows
local rowsUI = {}
for i = 1, 3 do
	local y = 142 + (i - 1) * 40
	local r = {}
	r.name = mk("TextLabel", panel, 8, y, 64, 36, MID, "", 11)
	r.minus = mk("TextButton", panel, 76, y, 50, 36, MID, "−", 22)
	r.val = mk("TextLabel", panel, 130, y, 108, 36, Color3.fromRGB(14, 16, 22), "", 15)
	r.plus = mk("TextButton", panel, 242, y, 50, 36, MID, "+", 22)
	local function nudge(sign)
		return function()
			local row = rowList()[i]
			if not row then return end
			row.set(row.get() + sign * SIZES[sizeI][2] / row.scale)
		end
	end
	local function remember()
		local row = rowList()[i]
		if not row then return end
		local k = keyOf(i)
		if first[k] == nil then first[k] = { row.set, row.get() } end
		table.insert(undo, { row.set, row.get() })
	end
	press(r.minus, nudge(-1), true, remember)
	press(r.plus, nudge(1), true, remember)
	rowsUI[i] = r
end

-- timeline
local bar = mk("TextButton", panel, 16, 268, PW - 32, 10, Color3.fromRGB(43, 48, 59), "", 1)
local fill = mk("Frame", bar, 0, 0, 0, 10, GOLD)
local knob = mk("Frame", bar, 0, -5, 20, 20, Color3.new(1, 1, 1))
knob.AnchorPoint = Vector2.new(0.5, 0)
corner(knob, 10)
local tickPool = {}
do
	local scrub
	local function at(x)
		local f = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		G.setT(f * G.loopEnd())
	end
	bar.InputBegan:Connect(function(i)
		if isPress(i) then
			scrub = i
			at(i.Position.X)
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if scrub and (i == scrub or i.UserInputType == Enum.UserInputType.MouseMovement) then at(i.Position.X) end
	end)
	UIS.InputEnded:Connect(function(i)
		if i == scrub or i.UserInputType == Enum.UserInputType.MouseButton1 then scrub = nil end
	end)
end

-- controls
-- ◀◀ ▶▶ step tiny frames (240 per second): S = 1, M = 4, L = 12, and always land on a frame
local FRAME, FRAMES = 1 / 240, { 1, 4, 12 } -- tiny steps: S = 1/240 s
local function nudgeT(d)
	return function()
		local f = math.floor(G.getT() / FRAME + 0.5) + d * FRAMES[sizeI]
		G.setT(math.max(0, f * FRAME))
	end
end
local cw = (PW - 16 - 16) / 5
local ctl = {}
for i, spec in ipairs({ { "◀◀", nudgeT(-1), true }, { "II", function()
	if G.paused() then G.play() else G.setT(G.getT()) end
end }, { "▶▶", nudgeT(1), true }, { "LOOK", nil }, { "▶ RLD", function() G.play() G.reload() end } }) do
	local b = mk("TextButton", panel, 8 + (i - 1) * (cw + 4), 286, cw, 28, i == 5 and GREEN or MID, spec[1], 12)
	if spec[2] then press(b, spec[2], spec[3]) end
	ctl[i] = b
end
local view = { yaw = 0, pitch = 0, dist = 1.3 }
local function toggleLook()
	if G.looking() then
		G.look(nil)
		camera.CameraType = Enum.CameraType.Custom
	else
		view.yaw, view.pitch, view.dist = 0, 0, 1.3
		G.look(camera.CFrame)
		camera.CameraType = Enum.CameraType.Scriptable
	end
end
press(ctl[4], toggleLook)

local aw = (PW - 16 - 12) / 3
local undoB = mk("TextButton", panel, 8, 318, aw, 28, MID, "UNDO", 12)
local resetB = mk("TextButton", panel, 8 + aw + 6, 318, aw, 28, MID, "RESET", 12)
local saveB = mk("TextButton", panel, 8 + 2 * (aw + 6), 318, aw, 28, GREEN, "SAVE", 12)
press(undoB, function()
	local u = table.remove(undo)
	if u then u[1](u[2]) end
end)
press(resetB, function()
	for i = 1, 3 do
		local f = first[keyOf(i)]
		if f then
			table.insert(undo, { f[1], rowList()[i] and rowList()[i].get() })
			f[1](f[2])
		end
	end
end)
local savedAt = -10
press(saveB, function()
	_G.GunTuneSaved = G.dump()
	print("TUNESAVE " .. HttpService:JSONEncode(_G.GunTuneSaved))
	savedAt = os.clock()
end)

-- ===== hidden mode =====
local pill = mk("TextButton", gui, 8, 8, 96, 36, RED, "TUNE", 14)
pill.Visible = false
local mini = Instance.new("Frame")
mini.BackgroundTransparency = 1
mini.Position = UDim2.new(0, 8, 1, -52 * K)
mini.Size = UDim2.fromOffset(4 * 56 * K, 44 * K)
mini.Visible = false
mini.Parent = gui
local miniB = {}
for i, spec in ipairs({ { "◀◀", nudgeT(-1), true }, { "II", function()
	if G.paused() then G.play() else G.setT(G.getT()) end
end }, { "▶▶", nudgeT(1), true }, { "▶", function() G.play() G.reload() end } }) do
	local b = mk("TextButton", mini, (i - 1) * 56, 0, 52, 44, i == 4 and GREEN or MID, spec[1], 15)
	b.BackgroundTransparency = 0.1
	press(b, spec[2], spec[3])
	miniB[i] = b
end
local function setHidden(h)
	panel.Visible = not h
	pill.Visible = h
	mini.Visible = h
end
press(hideB, function() setHidden(true) end)
press(pill, function() setHidden(false) end)

local lookBar = mk("Frame", gui, 0, 8, 360, 34, DARK)
lookBar.AnchorPoint = Vector2.new(0.5, 0)
lookBar.Position = UDim2.new(0.5, 0, 0, 8 * K)
lookBar.BackgroundTransparency = 0.15
lookBar.Visible = false
local lookTxt = mk("TextLabel", lookBar, 10, 0, 280, 34, DARK, "FREE VIEW · drag = orbit · pinch = zoom", 12)
lookTxt.BackgroundTransparency = 1
lookTxt.TextXAlignment = Enum.TextXAlignment.Left
local exitB = mk("TextButton", lookBar, 292, 4, 62, 26, BLUE, "EXIT", 12)
press(exitB, toggleLook)

-- drag the panel by its red bar
do
	local active, start, startPos
	head.InputBegan:Connect(function(i)
		if isPress(i) then active, start, startPos = i, i.Position, panel.Position end
	end)
	UIS.InputChanged:Connect(function(i)
		if active and (i == active or i.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = i.Position - start
			panel.Position = UDim2.fromOffset(startPos.X.Offset + d.X, startPos.Y.Offset + d.Y)
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if i == active or i.UserInputType == Enum.UserInputType.MouseButton1 then active = nil end
	end)
end

-- ===== refresh =====
local function fmt(v)
	return string.format("%.1f", v)
end
RunService.RenderStepped:Connect(function()
	local looking = G.looking() ~= nil
	lookBar.Visible = looking
	if not panel.Visible then
		miniB[2].Text = G.paused() and "▶" or "II"
		return
	end
	for i, b in ipairs(tabBtns) do
		b.BackgroundColor3 = i == tabI and GOLD or MID
		b.TextColor3 = i == tabI and Color3.new(0.07, 0.07, 0.07) or Color3.fromRGB(170, 170, 187)
	end
	local s = step()
	local n = #tab().steps
	stepL.Text = (n > 1 and ("STEP " .. stepI .. "/" .. n .. "  ") or "") .. s.name .. (s.at and string.format("  · %.2fs", s.at()) or "")
	prevB.Visible, nextB.Visible = n > 1, n > 1
	for m, b in pairs(modeBtns) do
		local has = s[m] ~= nil
		b.BackgroundColor3 = (m == mode and has) and BLUE or MID
		b.TextColor3 = has and Color3.new(1, 1, 1) or Color3.fromRGB(90, 96, 110)
	end
	for i, b in ipairs(sizeBtns) do
		b.BackgroundColor3 = i == sizeI and GOLD or MID
		b.TextColor3 = i == sizeI and Color3.new(0.07, 0.07, 0.07) or Color3.new(1, 1, 1)
	end
	local list = rowList()
	for i, r in ipairs(rowsUI) do
		local row = list[i]
		local on = row ~= nil
		r.name.Visible, r.minus.Visible, r.val.Visible, r.plus.Visible = on, on, on, on
		if on then
			r.name.Text = row.name
			r.name.BackgroundColor3 = row.color
			r.val.Text = fmt(row.get() * row.scale)
		end
	end
	local L = G.loopEnd()
	local f = math.clamp(G.getT() / L, 0, 1)
	fill.Size = UDim2.new(f, 0, 1, 0)
	knob.Position = UDim2.new(f, 0, 0, -5 * K)
	local ticks = G.ticks()
	for i, tt in ipairs(ticks) do
		local tk = tickPool[i]
		if not tk then
			tk = mk("Frame", bar, 0, -3, 3, 16, BLUE)
			tk.ZIndex = 0
			tickPool[i] = tk
		end
		tk.Visible = true
		tk.Position = UDim2.new(tt / L, -K, 0, -3 * K)
	end
	for i = #ticks + 1, #tickPool do tickPool[i].Visible = false end
	ctl[2].Text = G.paused() and "▶" or "II"
	ctl[2].BackgroundColor3 = G.paused() and GOLD or MID
	ctl[4].BackgroundColor3 = looking and BLUE or MID
	saveB.Text = os.clock() - savedAt < 1.2 and "SAVED!" or "SAVE"
	holdB.Text = holdOnly and "HOLD ON" or "HOLD OFF"
	holdB.BackgroundColor3 = holdOnly and GOLD or MID
	holdB.TextColor3 = holdOnly and Color3.new(0.07, 0.07, 0.07) or Color3.new(1, 1, 1)
end)

-- ===== free view (drag = orbit, pinch / wheel = zoom) =====
local drag = {}
UIS.InputBegan:Connect(function(i, gp)
	if gp or not G.looking() then return end
	if isPress(i) then drag[i] = i.Position end
end)
UIS.InputChanged:Connect(function(i)
	if not G.looking() then return end
	if i.UserInputType == Enum.UserInputType.MouseWheel then
		view.dist = math.clamp(view.dist - i.Position.Z * 0.15, 0.3, 6)
		return
	end
	local key = i.UserInputType == Enum.UserInputType.MouseMovement and next(drag) or i
	local last = key and drag[key]
	if last then
		local cnt = 0
		for _ in drag do cnt += 1 end
		if cnt == 1 then
			local d = i.Position - last
			view.yaw -= d.X * 0.008
			view.pitch = math.clamp(view.pitch - d.Y * 0.008, -1.55, 1.55)
		end
		drag[key] = i.Position
	end
end)
UIS.InputEnded:Connect(function(i)
	drag[i] = nil
	if i.UserInputType == Enum.UserInputType.MouseButton1 then table.clear(drag) end
end)
UIS.TouchPinch:Connect(function(_, sc, _, state)
	if G.looking() and state == Enum.UserInputState.Change then
		view.dist = math.clamp(view.dist / math.max(0.5, math.min(2, 1 + (sc - 1) * 0.08)), 0.3, 6)
	end
end)
RunService:BindToRenderStep("GunTunerView", Enum.RenderPriority.Last.Value, function()
	local v = G.looking()
	if v then
		local focus = v * Vector3.new(0.2, -0.55, -1.0)
		camera.CFrame = CFrame.new(focus) * v.Rotation * CFrame.Angles(0, view.yaw, 0) * CFrame.Angles(view.pitch, 0, 0) * CFrame.new(0, 0, view.dist)
	end
end)

-- bright test lighting while the tuner exists
task.spawn(function()
	while gui.Parent do
		if workspace:GetAttribute("MapReady") then return end -- a map brings its own light
		Lighting.Brightness = 3
		Lighting.ClockTime = 13
		Lighting.Ambient = Color3.fromRGB(170, 170, 170)
		Lighting.OutdoorAmbient = Color3.fromRGB(190, 190, 190)
		Lighting.ExposureCompensation = 0.3
		Lighting.FogEnd = 100000
		Lighting.FogStart = 100000
		for _, e in ipairs(Lighting:GetChildren()) do
			if e:IsA("Atmosphere") then e.Density = 0 end
			if e:IsA("ColorCorrectionEffect") then
				e.Brightness = 0.05
				e.Contrast = 0
			end
		end
		task.wait(1)
	end
end)

-- switched to another tuned gun: restart the tuner for it
task.spawn(function()
	while gui.Parent do
		task.wait(0.3)
		local key = equippedDef()
		if key and key ~= GKEY then
			if G.looking() then
				G.look(nil)
				camera.CameraType = Enum.CameraType.Custom
			end
			local c = script:Clone()
			c.Parent = script.Parent
			gui:Destroy()
			script:Destroy()
			return
		end
	end
end)
