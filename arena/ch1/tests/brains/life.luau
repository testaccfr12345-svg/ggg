-- Motion of the armed men without the engine (Lune): lune run tests/brains/life.luau [path of src/shared]
-- Every kit through every state in random order. Measures: jump of a block between two pictures, how far the hands are from the gun, boots under or over the floor, chest against hips, time of one step
local fs, luau, process, R = require("@lune/fs"), require("@lune/luau"), require("@lune/process"), require("@lune/roblox")
local A = process.args[1] or "/home/user/ggg/arena/ch1/src/shared/"
local CFrame, Vector3 = R.CFrame, R.Vector3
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
mods.GunMotion = load(A .. "GunMotion.lua")
mods.SoldierMoves = load(A .. "SoldierMoves.lua")
mods.SoldierLife = load(A .. "SoldierLife.lua")
local Life, Moves = mods.SoldierLife, mods.SoldierMoves
local V3, CF = Vector3.new, CFrame.new
local rnd = math.random
math.randomseed(7)
local bad = 0
local function fail(...) bad += 1 if bad <= 12 then print("  BAD", ...) end end
local STATES = { -- name, q, speed
	{ "calm stand", { state = "calm" }, 0 }, { "calm walk", { state = "calm" }, 3.1 }, { "ready stand", { state = "calm", ready = true }, 0 }, { "ready walk", { state = "calm", ready = true }, 3.1 },
	{ "suspicious", { state = "suspicious" }, 0 }, { "search walk", { state = "search" }, 4.5 }, { "aim", { state = "combat", aim = 1 }, 0 }, { "aim walk", { state = "combat", aim = 1 }, 4.5 },
	{ "aim aside", { state = "combat", aim = 1, side = true }, 2.8 }, { "aim back", { state = "combat", aim = 1, back = true }, 4 }, { "run", { state = "combat" }, 12.5 }, { "knee hidden", { state = "combat", crouch = 1 }, 0 }, { "knee aim", { state = "combat", crouch = 1, aim = 1 }, 0 },
	{ "reload", { state = "combat", aim = 1, load = true }, 0 }, { "knee reload", { state = "combat", crouch = 1, aim = 0, load = true }, 0 }, { "shots", { state = "combat", aim = 1, shots = true }, 0 }, { "blow", { state = "combat", strike = true }, 5 }, { "blow cut short", { state = "combat", strike = true, cut = true }, 0 },
}
for _, kit in process.args[2] and string.split(process.args[2], ",") or { "rifle", "shotgun", "uzi", "pistol" } do
	local RL = Moves.RELOADS[kit]
	local res = {}
	local spent, frames = 0, 0
	for man = 1, 6 do
		local life = Life.new(man, kit)
		local at, vel, was, wasName = CF(0, 3, 0), V3(0, 0, 0), nil, ""
		local aim, crouch, kick, shotAt = 0, 0, 0, -9
		local clock = 0
		for leg = 1, 40 do
			local s = man == 1 and STATES[(leg - 1) % #STATES + 1] or STATES[rnd(1, #STATES)]
			local name, q, speed = s[1], s[2], s[3]
			local long = RL.shells and RL.first + rnd(1, 6) * RL.shells or RL.length
			local t0, len = clock, q.load and long + 0.4 or 0.8 + rnd() * 1.6
			local tw = (q.aim or 0) > 0 and (rnd() - 0.5) * 0.7 or 0
			local r = res[name] or { jump = 0, right = 0, left = 0, low = 9, high = -9, yaw = 0, n = 0 }
			res[name] = r
			while clock - t0 < len do
				local dt = 1 / 60
				clock += dt
				local want = speed == 0 and V3(0, 0, 0) or (q.side and V3(1, 0, 0) or q.back and V3(0, 0, 1) or V3(0, 0, -1)) * speed
				vel += (want - vel) * (1 - math.exp(-14 * dt))
				at += vel * dt
				aim += ((q.aim or 0) - aim) * (1 - math.exp(-9 * dt))
				crouch += ((q.crouch or 0) - crouch) * (1 - math.exp(-8 * dt))
				kick = math.max(0, kick - dt * 14)
				if q.shots and clock - shotAt > (RL.shells and 1.1 or 0.3) then shotAt = clock kick = math.min(1.4, kick + 1) end
				local rt = q.load and clock - t0 or nil
				local blow = q.strike and clock - t0 < (q.cut and 0.5 or Moves.STRIKE.length) and clock - t0 or nil
				if rt and rt >= long then rt = nil end
				local ask = { vel = vel, turn = 0, state = q.state, aim = aim, twist = tw, pitch = 0, crouch = crouch, reload = rt, long = long, kick = kick, at = at, ready = q.ready, pump = clock - shotAt, strike = blow, mark = aim > 0.02 and V3(-math.sin(tw) * 25, 1, -math.cos(tw) * 25) or nil }
				local c0 = os.clock()
				local J = life:step(dt, ask)
				spent += os.clock() - c0
				frames += 1
				local T = at * J.root
				local now = { T, T * J.neck, T * J.rs, T * J.ls, T * J.rh, T * J.lh }
				local gun = now[3] * J.gun
				now[7] = gun
				for i, c in now do
					if c.X ~= c.X or c.Y ~= c.Y then fail(kit, name, "not a number, block", i) end
				end
				if was then
					for i = 1, 7 do
						local a = (now[i].Position - was[i].Position - vel * dt).Magnitude
						local turn = math.acos(math.clamp(now[i].UpVector:Dot(was[i].UpVector), -1, 1))
						a = math.max(a, i < 7 and turn or 0)
						if a > r.jump then r.jump, r.jumpAt = a, i .. " from " .. wasName end
					end
				end
				was = now
				-- hands: the end of each arm against the place where the hold wants it (loose while reloading, pumping)
				if not rt and not q.strike and clock - t0 > 0.7 and clock - shotAt > 0.7 then
					local g = gun:PointToObjectSpace(now[3] * V3(0, -1, 0))
					local l = gun:PointToObjectSpace(now[4] * V3(0, -1, 0))
					r.gx, r.lx = g, l
					r.right = math.max(r.right, g.Magnitude) r.left = math.max(r.left, l.Magnitude)
				end
				for i = 5, 6 do
					local c = now[i]
					local sole = c.Y - math.abs(c.UpVector.Y) - 0.5 * (math.abs(c.RightVector.Y) + math.abs(c.LookVector.Y))
					r.low, r.high = math.min(r.low, sole), math.max(r.high, sole)
				end
				local chest, hip = T.LookVector, (now[5].RightVector + now[6].RightVector)
				local a = math.atan2(-chest.X, -chest.Z) - math.atan2(hip.Z * -1, hip.X)
				r.yaw = math.max(r.yaw, math.abs((a + math.pi) % (2 * math.pi) - math.pi))
				r.n += 1
			end
			wasName = name
		end
	end
	print(string.format("== %s: %.0f us a step", kit, spent / frames * 1e6))
	for _, s in STATES do
		local r = res[s[1]]
		if r then
			print(string.format("  %-13s jump %.3f (%s)  boots %.2f..%.2f  chest/hips %.1f deg  right hand %s left %s", s[1], r.jump, tostring(r.jumpAt), r.low, r.high, math.deg(r.yaw), tostring(r.gx), tostring(r.lx)))
			if r.jump > (string.find(s[1], "blow") and 1.1 or 0.65) then fail(kit, s[1], "jumps", r.jump, r.jumpAt) end
			if r.low < -0.12 then fail(kit, s[1], "boot in the floor", r.low) end
		end
	end
end
print(bad == 0 and "OK" or bad .. " BAD")
