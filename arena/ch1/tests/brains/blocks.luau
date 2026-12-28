-- Films of the armed men without the engine: lune run tests/brains/blocks.luau SCENE KIT OUT.json, then blocks.py OUT.json OUT.png (blocks only, but every frame)
-- SCENE: walk ready aim knee reload blow run turn die
local fs, luau, process, R = require("@lune/fs"), require("@lune/luau"), require("@lune/process"), require("@lune/roblox")
local A = "/home/user/ggg/arena/ch1/src/shared/"
local CFrame, Vector3 = R.CFrame, R.Vector3
local scene, kit, out, extra = process.args[1], process.args[2] or "rifle", process.args[3], process.args[4]
local cfx = setmetatable({ lookAt = function(at, to, up)
	local look = (to - at).Unit
	local right = look:Cross(up or Vector3.new(0, 1, 0)).Unit
	return CFrame.fromMatrix(at, right, right:Cross(look), -look)
end }, { __index = CFrame })
local mods = {}
local function load(path)
	local e = { CFrame = cfx, Vector3 = Vector3, Vector2 = R.Vector2, Color3 = R.Color3, Enum = R.Enum, Instance = R.Instance, RaycastParams = { new = function() return {} end }, workspace = { Gravity = 196.2 }, task = {},
		game = { GetService = function() return setmetatable({}, { __index = function(_, k) if k == "WaitForChild" then return function(_, n) return n end end return { Connect = function() end } end }) end },
		require = function(n) return mods[n] end }
	return luau.load(fs.readFile(path), { debugName = path, environment = e, injectGlobals = true })()
end
for _, n in { "GunMotion", "SoldierMoves", "SoldierLife", "SoldierFall" } do mods[n] = load(A .. n .. ".lua") end
local Life, Moves, Fall = mods.SoldierLife, mods.SoldierMoves, mods.SoldierFall
local V3, CF = Vector3.new, CFrame.new
local GUN = { rifle = "AKM", shotgun = "R870", uzi = "UZI", pistol = "USP" }
local G = Moves.GUNS[GUN[kit]]
local RL = Moves.RELOADS[kit]
math.randomseed(5)
local life = Life.new(tonumber(extra) or 4, kit)
local at, vel, yaw = CF(0, 3, 0), V3(0, 0, 0), 0
local aim, crouch, kick, shotAt, clock, turnRate = 0, 0, 0, -9, 0, 0
local frames = {}
local function put(c) local t = { c:GetComponents() } for i, x in t do t[i] = math.round(x * 1000) / 1000 end return t end
local function note(T, J, label)
	local rs = T * J.rs
	table.insert(frames, { t = math.round(clock * 1000) / 1000, label = label, torso = put(T), head = put(T * J.neck), ra = put(rs), la = put(T * J.ls), rl = put(T * J.rh), ll = put(T * J.lh), gun = put(rs * J.gun), mag = J.newMag and put(T * J.newMag) or nil })
end
local function run(seconds, q, speed, o)
	o = o or {}
	local t0 = clock
	while clock - t0 < seconds do
		local dt = 1 / 60
		clock += dt
		local tr = o.turn and math.rad(o.turn) or 0
		yaw += tr * dt
		local dir = CFrame.Angles(0, yaw, 0)
		local want = dir * ((o.dir or V3(0, 0, -1)) * (speed or 0))
		vel += (want - vel) * (1 - math.exp(-14 * dt))
		at = CF(at.Position + vel * dt) * dir
		aim += ((q.aim or 0) - aim) * (1 - math.exp(-9 * dt))
		crouch += ((q.crouch or 0) - crouch) * (1 - math.exp(-8 * dt))
		kick = math.max(0, kick - dt * 14)
		if o.shots and clock - shotAt > o.shots then shotAt = clock kick = math.min(1.4, kick + (G.kick or 1)) end
		local tw = math.rad(o.twist or 0)
		local long = o.long or RL.length
		local J = life:step(dt, { vel = at:VectorToObjectSpace(vel), turn = tr, state = q.state or "calm", aim = aim, twist = tw, pitch = math.rad(o.pitch or 0), crouch = crouch, reload = o.reload and clock - t0 < long and clock - t0 or nil, long = long, kick = kick, at = at, ready = q.ready, pump = clock - shotAt,
			strike = o.strike and clock - t0 < Moves.STRIKE.length and clock - t0 or nil, mark = aim > 0.02 and V3(-math.sin(tw) * 25, o.high or 0, -math.cos(tw) * 25) or nil })
		note(at * J.root, J, o.label or scene)
		if o.flinch and not o.hit and clock - t0 > 0.3 then o.hit = true life:flinch(o.flinch, V3(0, 0, 1), 1) end
	end
end
local FIGHT, CALM = { state = "combat", aim = 1 }, { state = "calm" }
if scene == "walk" then run(1, CALM, 0) frames = {} run(4, CALM, 3.1)
elseif scene == "ready" then run(1, { state = "calm", ready = true }, 0) frames = {} run(4, { state = "calm", ready = true }, 3.1)
elseif scene == "aim" then run(1, CALM, 0, { label = "calm" }) run(1.2, FIGHT, 0, { label = "aim up", shots = nil }) run(1, FIGHT, 0, { shots = RL.shells and 1.1 or kit == "pistol" and 0.3 or 0.1, label = "shots" }) run(1.2, FIGHT, 2.8, { dir = V3(1, 0, 0), label = "aside", shots = 0.3 }) run(1, FIGHT, 4, { dir = V3(0, 0, 1), label = "back" })
elseif scene == "knee" then run(1, FIGHT, 0) frames = {} run(1.2, { state = "combat", aim = 1, crouch = 1 }, 0, { label = "knee, aims" }) run(0.8, { state = "combat", aim = 1, crouch = 1 }, 0, { shots = 0.15, label = "shots" }) run(1, { state = "combat", crouch = 1 }, 0, { label = "hides" }) run(1, FIGHT, 0, { label = "up" })
elseif scene == "reload" then run(1, FIGHT, 0) frames = {} run(RL.shells and RL.first + 3 * RL.shells + 0.4 or RL.length + 0.3, FIGHT, 0, { reload = true, long = RL.shells and RL.first + 3 * RL.shells or nil })
elseif scene == "blow" then run(1, { state = "combat" }, 0) frames = {} run(0.5, { state = "combat" }, 8, { label = "comes" }) run(1.4, { state = "combat", aim = 1 }, 5, { strike = true, label = "blow" }) run(0.8, { state = "combat" }, 12, { dir = V3(0, 0, 1), label = "away" })
elseif scene == "run" then run(1, FIGHT, 0) frames = {} run(1.6, { state = "combat" }, 12.5) run(1, FIGHT, 0, { label = "stops" })
elseif scene == "turn" then run(1, CALM, 0) frames = {} run(1.5, CALM, 0, { turn = 100 }) run(2, CALM, 3.1, { turn = 60 })
elseif scene == "die" then -- shot while he aims: extra2 = part, from the front, the side, behind
	local cases = { { "Torso", V3(0, 3.3, 0), V3(0, 0, 1), 1 }, { "Head", V3(0, 4.5, 0), V3(0.2, 0, 1), 1 }, { "Left Leg", V3(-0.5, 1.2, 0), V3(1, 0, 0.3), 1 }, { "Torso", V3(0.4, 3.4, 0), V3(-1, 0, 0), 1.6 }, { "Torso", V3(0, 3, 0), V3(0, 0, -1), 1 } }
	local SHORT = { Torso = "torso", Head = "head", ["Right Arm"] = "ra", ["Left Arm"] = "la", ["Right Leg"] = "rl", ["Left Leg"] = "ll" }
	local c = cases[tonumber(process.args[5]) or 1]
	if process.args[6] == "walk" then run(1.2, CALM, 3.1) else run(1.2, FIGHT, 0) end
	local f = frames[#frames]
	frames = { f }
	local parts = {}
	for _, k in { "torso", "head", "ra", "la", "rl", "ll" } do parts[k] = CF(table.unpack(f[k])) end
	local base = at.Position
	local function world(from, to) if to.Y < 0 and from.Y >= 0 then local k = from.Y / (from.Y - to.Y) return from:Lerp(to, k), V3(0, 1, 0) end return nil, nil end
	local d = c[3].Unit
	local fall = Fall.new(parts, vel, { part = SHORT[c[1]], point = V3(base.X, 0, base.Z) + c[2] - d * 0.5, dir = d, power = c[4] }, world, tonumber(extra) or 4)
	for i = 1, 200 do
		clock += 1 / 60
		local rest = fall:step(1 / 60)
		local p = fall.parts
		table.insert(frames, { t = math.round(clock * 1000) / 1000, label = rest and "still" or c[1], torso = put(p.torso), head = put(p.head), ra = put(p.ra), la = put(p.la), rl = put(p.rl), ll = put(p.ll) })
		if rest then break end
	end
end
local rows = {}
local function num(t) return "[" .. table.concat(t, ",") .. "]" end
for _, f in frames do
	local s = { string.format('"t":%g,"label":"%s"', f.t, f.label) }
	for _, k in { "torso", "head", "ra", "la", "rl", "ll", "gun", "mag" } do if f[k] then table.insert(s, string.format('"%s":%s', k, num(f[k]))) end end
	table.insert(rows, "{" .. table.concat(s, ",") .. "}")
end
fs.writeFile(out, string.format('{"scene":"%s","kit":"%s","frames":[\n%s\n]}', scene, kit, table.concat(rows, ",\n")))
print(scene, kit, #frames, "frames")
