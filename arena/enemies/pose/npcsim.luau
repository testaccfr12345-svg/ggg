-- npcsim.luau IN.json OUT.json : runs the real SoldierMoves.lua (and GunMotion.lua) and writes the place of every block for a list of moments
local fs, process, luau, serde, R = require("@lune/fs"), require("@lune/process"), require("@lune/luau"), require("@lune/serde"), require("@lune/roblox")
local G = "/home/user/ggg/arena/"
local CFrame, Vector3 = R.CFrame, R.Vector3
local cfx = setmetatable({ lookAt = function(at, to, up)
	local look = (to - at).Unit
	up = up or Vector3.new(0, 1, 0)
	local right = look:Cross(up).Unit
	return CFrame.fromMatrix(at, right, right:Cross(look), -look)
end }, { __index = CFrame })
local sig = { Connect = function() end }
local function load(path, extra)
	local e = { CFrame = cfx, Vector3 = Vector3, Vector2 = R.Vector2, Color3 = R.Color3, Enum = R.Enum, RaycastParams = { new = function() return {} end }, workspace = { Gravity = 196.2 }, Instance = R.Instance,
		game = { GetService = function() return setmetatable({}, { __index = function(_, k) if k == "WaitForChild" then return function(_, n) return n end end return sig end }) end }, task = {} }
	for k, v in extra or {} do e[k] = v end
	return luau.load(fs.readFile(path), { debugName = path, environment = e, injectGlobals = true })()
end
local Motion = load(G .. "guns/GunMotion.lua")
local script = { Parent = { WaitForChild = function(_, n) return n end } }
local Moves = load(G .. "enemies/SoldierMoves.lua", { script = script, require = function() return Motion end })
local IN = serde.decode("json", fs.readFile(process.args[1]))
local out = {}
local function L(cf) return { cf:GetComponents() } end
for _, q in IN do
	local J, u, way
	if q.fall then J, u, way = Moves.fall(q.fall, q.t, q.side or 1) else J = Moves.pose({ aim = q.aim or 0, twist = math.rad(q.twist or 0), pitch = math.rad(q.pitch or 0), kick = q.kick or 0, breath = q.breath or 0, reload = q.reload, swing = math.rad(q.swing or 0), bob = q.bob or 0 }) end
	local hrp = CFrame.new(0, 3, 0)
	local T = hrp * J.root
	local ra = T * J.rs
	local o = { torso = L(T), head = L(T * J.neck), ra = L(ra), la = L(T * J.ls), rl = L(T * J.rh), ll = L(T * J.lh) }
	if J.gun then o.gun = L(ra * J.gun) if J.newMag then o.newMag = L(T * J.newMag) end if J.oldTilt then o.oldMag = L(ra * J.gun * Moves.magInGun(J.oldTilt)) elseif q.reload and q.reload < Moves.RELOAD.click then o.noMag = true end end
	table.insert(out, o)
end
fs.writeFile(process.args[2], serde.encode("json", { frames = out, falls = Moves.FALLS, reload = Moves.RELOAD, lerp = 0 }))
