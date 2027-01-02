-- SpearThrow (ModuleScript, ReplicatedStorage) - 2026-11-26
-- The thrown spear (Q with the Stone Spear): its numbers and its flight - the same on the server (BowServer: the real
-- flight, hits, the spear lying where it lands) and on every screen (BowClient: the flight you see; ToolViewModelClient:
-- the throw itself).
--
-- Built from how spears / javelins really fly (2026-11-26 research):
--   * a hand-thrown spear leaves the hand at ~15-20 m/s (an elite javelin ~30) and is still useful past 20 m; most of
--     the speed comes in the last moment of the throw (the arm whips through)
--   * it flies a plain ballistic curve, the point always turning back along the flight (its weight is forward) with a
--     small shiver that dies away
--   * under water a throw is almost useless: water drags ~1000x harder than air - the spear slows at once and goes only
--     a few lengths, then sinks
local M = {}

M.SPEED = 75 -- studs/s: the damage's reference speed (a full-strength hit at this speed)
-- the charge, like the bow's draw (2026-11-26): hold Q - from CHARGE_START s after pressing it builds up over CHARGE_FULL
-- s; the throw leaves at SPEED_MIN (a tap) .. SPEED_MAX (full) studs/s - timed on the server too
M.CHARGE_START, M.CHARGE_FULL = 0.55, 1.0 -- (from when the arm is drawn back - ToolViewModelClient's windup)
M.SPEED_MIN, M.SPEED_MAX = 35, 85
function M.chargeAt(held)
	return math.clamp((held - M.CHARGE_START) / M.CHARGE_FULL, 0, 1)
end
function M.speedFor(charge)
	return M.SPEED_MIN + (M.SPEED_MAX - M.SPEED_MIN) * charge
end
M.GRAVITY = 55 -- studs/s^2 (a full gravity from the start: a real arc - long throws aim up)
M.WATER_SPEED = 0.6 -- x the speed, thrown with the arm under water
M.WATER_DRAG = 4 -- 1/s: in water the speed falls e^(-4 t) - from a throw underwater it goes ~11 studs
M.WATER_GRAVITY = 8 -- studs/s^2 it sinks in water
M.STOP_SPEED = 5 -- studs/s: in water, slower than this it stops flying and sinks to the bottom
M.DAMAGE = 45 -- full speed (x M.damageFactor); the head x1.5 on people / zombies, animals by where it went in
M.FLY_TIME = 12 -- s at most in the air
M.IN_BODY = 4 -- s it stays in a living animal / zombie / person, then falls out (at once if that one dies)
M.RETURN_TIME = 120 -- s lying where nobody picks it up: back to its thrower's inventory
M.SINK = 0.6 -- studs the point goes into what it hits
M.START = 1.5 -- studs: the spear's middle ahead of the head when it leaves the hand
M.KEY = Enum.KeyCode.Q

-- (terrain water at a point)
function M.isWater(p)
	local ok, m = pcall(function()
		return workspace.Terrain:ReadVoxels(Region3.new(p - Vector3.new(0.5, 0.5, 0.5), p + Vector3.new(0.5, 0.5, 0.5)):ExpandToGrid(4), 4)
	end)
	return ok and m[1] ~= nil and m[1][1] ~= nil and m[1][1][1] == Enum.Material.Water
end

-- one step of the flight: the new velocity (air: gravity; water: drag + a slow sink) and whether it's in water
function M.step(pos, vel, dt)
	if M.isWater(pos) then
		return vel * math.exp(-M.WATER_DRAG * dt) - Vector3.yAxis * M.WATER_GRAVITY * dt, true
	end
	return vel - Vector3.yAxis * M.GRAVITY * dt, false
end

-- the spear mesh (the Stone Spear's Handle): its point is along +(0, Size.Y, Size.Z) in its own space (measured: the stone
-- head is widest 2 studs out, the point at +4.3); half its length
-- (a spear whose mesh runs along one axis - the Iron Spear, 2026-11-27 - says so: attribute SpearAxis, its point's way
-- in its own space; its half length is its size along that)
function M.axis(part)
	local own = part:GetAttribute("SpearAxis")
	if typeof(own) == "Vector3" and own.Magnitude > 0 then
		local u = own.Unit
		return u, Vector3.new(math.abs(u.X) * part.Size.X, math.abs(u.Y) * part.Size.Y, math.abs(u.Z) * part.Size.Z).Magnitude / 2
	end
	local a = Vector3.new(0, part.Size.Y, part.Size.Z)
	return a.Unit, a.Magnitude / 2
end

-- the spear part's CFrame with its middle at `center`, its point along `dir` (the blade's flat side kept upright)
function M.cf(part, center, dir)
	local a = M.axis(part)
	local d = dir.Unit
	local right = d:Cross(Vector3.yAxis)
	if right.Magnitude < 0.05 then
		right = d:Cross(Vector3.xAxis)
	end
	right = right.Unit
	local up = right:Cross(d)
	local world = CFrame.fromMatrix(center, right, d, up)
	local own = CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, a, Vector3.xAxis:Cross(a))
	return world * own:Inverse()
end

-- the shiver in flight (screens only): the point nodding a few degrees, ~2.4 a second, dying away over the first second -
-- the direction to draw it along
function M.wobble(dir, age)
	local k = math.exp(-age * 2.2)
	local w = age * math.pi * 2 * 2.4
	local turn = CFrame.Angles(math.rad(2.4) * math.sin(w) * k, math.rad(1.4) * math.cos(w * 1.3) * k, 0)
	return (CFrame.lookAt(Vector3.zero, dir) * turn).LookVector
end

-- how hard it hits: by its speed at the hit (slowed in water = weaker)
function M.damageFactor(speed)
	return math.clamp(speed / M.SPEED, 0.35, 1.15)
end

return M