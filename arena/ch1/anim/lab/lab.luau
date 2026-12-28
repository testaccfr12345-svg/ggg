-- lab.luau: plays people without the engine (Lune). lab.luau MODULES SCENES OUT name name ... : every scene -> OUT/<name>.bin (floats) that look.py draws and measures
-- One picture = 6 blocks x 12 numbers (place, then rotation row by row) + 14 numbers (feet: x y z yaw air up for both, walks, foot that landed)
local fs, luau, process, R = require("@lune/fs"), require("@lune/luau"), require("@lune/process"), require("@lune/roblox")
local CFrame, Vector3 = R.CFrame, R.Vector3
local cfx = setmetatable({ lookAt = function(at, to, up)
	local look = (to - at).Unit
	local right = look:Cross(up or Vector3.new(0, 1, 0)).Unit
	return CFrame.fromMatrix(at, right, right:Cross(look), -look)
end }, { __index = CFrame })
local mods = {}
local function load(path, name)
	local rs = setmetatable({}, { __index = function(_, k)
		if k == "WaitForChild" or k == "FindFirstChild" then
			return function(_, n) return n end
		end
		return k
	end })
	local e = { CFrame = cfx, Vector3 = Vector3, Vector2 = R.Vector2, Color3 = R.Color3, Enum = R.Enum, Instance = R.Instance, typeof = typeof, task = {},
		game = { GetService = function() return rs end }, require = function(n) return mods[n] or error("no module " .. tostring(n)) end }
	return luau.load(fs.readFile(path), { debugName = name, environment = e, injectGlobals = true, codegenEnabled = true })()
end
local dir, scenes, out = process.args[1], process.args[2], process.args[3]
mods.PeopleClips = load(dir .. "/PeopleClips.lua", "PeopleClips")
mods.PeopleLife = load(dir .. "/PeopleLife.lua", "PeopleLife")
local Life = mods.PeopleLife
local S = luau.load(fs.readFile(scenes), { debugName = "scenes", environment = { CFrame = cfx, Vector3 = Vector3, Life = Life, Clips = mods.PeopleClips }, injectGlobals = true })()
local want = {}
for i = 4, #process.args do
	table.insert(want, process.args[i])
end
if #want == 0 then
	for n in S do
		table.insert(want, n)
	end
	table.sort(want)
end
local V3, CF = Vector3.new, CFrame.new
for _, name in want do
	local sc = S[name] or error("no scene " .. name)
	local fps = sc.fps or 60
	local n = math.floor(sc.secs * fps + 0.5)
	local life = Life.new(sc.who or { name = name, seed = 5 })
	local buf = buffer.create((n + 1) * 86 * 4 + 16)
	buffer.writef32(buf, 0, n)
	buffer.writef32(buf, 4, fps)
	buffer.writef32(buf, 8, 86)
	local q, st, at, us = { at = CF(0, 3, 0) }, {}, 16, 0
	if sc.init then
		sc.init(st, life)
	end
	for i = 0, n - 1 do
		local t = i / fps
		sc.step(t, q, st, life)
		local t0 = os.clock()
		local J = life:step(1 / fps, q)
		us += os.clock() - t0
		local root = q.at * J.root
		local blocks = { root, root * J.neck, root * J.rs, root * J.ls, root * J.rh, root * J.lh }
		for _, c in blocks do
			for _, v in { c:GetComponents() } do
				buffer.writef32(buf, at, v)
				at += 4
			end
		end
		local r, l = life.r, life.l
		local pr, pl = q.at * V3(r.x, r.y - 3, r.z), q.at * V3(l.x, l.y - 3, l.z)
		for _, v in { pr.X, pr.Y, pr.Z, r.yaw, r.air and 1 or 0, r.up, pl.X, pl.Y, pl.Z, l.yaw, l.air and 1 or 0, l.up, life.go and 1 or 0, J.foot == "r" and 1 or J.foot == "l" and 2 or 0 } do
			buffer.writef32(buf, at, v)
			at += 4
		end
	end
	fs.writeFile(out .. "/" .. name .. ".bin", buf)
	print(string.format("%-22s %4d pictures, %.0f us each", name, n, us / n * 1e6))
end
