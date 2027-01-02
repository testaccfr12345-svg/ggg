--!native
--!optimize 2
-- THE HIT: how a soldier falls when he dies (ReplicatedStorage). Only maths, no parts: SoldierAnim asks it every frame, the lab runs the same file.
--	local fall = Fall.new(parts, vel, hit, world, seed)		parts = { torso, head, ra, la, rl, ll } CFrames, hit = { part, point, dir, power }, world(from, to) -> position, normal
--	local resting = fall:step(dt)			true = nothing moves any more. fall.parts = where the blocks are, fall.landed = the moment his body hit the ground (for the thud) or false
--	fall:hit(part, point, dir, power)		one more bullet into the falling or lying body: step() has to run again
-- First a short human reaction (ACT: keyed like an animation, timing from motion capture of a real fall) pulls on the body like muscles do. The knees give, the boots stay where they are.
-- Then the muscles let go, and weight, ground, walls and joints do the rest: he lies on what is really under him.
-- The chest is one solid block. Every limb is a stick on it with its weight near the end, so a joint can never open. A leg can slide up into the body: that is the knee a block does not have.
-- Plain numbers in the hot part: several times faster than Vector3 and CFrame.
local Fall = {}
Fall.__index = Fall

local CF, V3 = CFrame.new, Vector3.new
local sin, cos, abs, min, max, exp, atan2, floor, rad = math.sin, math.cos, math.abs, math.min, math.max, math.exp, math.atan2, math.floor, math.rad
local function smooth(u)
	u = u < 0 and 0 or u > 1 and 1 or u
	return u * u * (3 - 2 * u)
end

-- ===== the body =====
local G = 42 -- studs/s2. Real would be about 30, on a small screen that looks like slow motion
local KEY = { "ra", "la", "rl", "ll", "head" }
local JX, JY = { 1.5, -1.5, 0.5, -0.5, 0 }, { 0.5, 0.5, -1, -1, 1 } -- joints on the chest
local MID = { 0.5, 0.5, 1, 1, 0.5 } -- from the joint to the middle of the block
local END = { 1.5, 1.5, 2, 2, 1.04 } -- from the joint to the far end
local HALF = { 0.5, 0.5, 0.5, 0.5, 0.54 }
local LEN = { 1.333, 1.333, 1.417, 1.417, 0.98 } -- from the joint to the weight of the stick: it swings exactly like the block would
local WE = { 1 / 0.022, 1 / 0.022, 1 / 0.12, 1 / 0.12, 1 / 0.045 } -- 1 / mass, the whole man weighs 1
local WT, WI = 1 / 0.65, 1 / 0.5 -- chest: 1 / mass, 1 / how hard it is to turn
local SLOP = 0.02
local LOOSE = 35 -- how hard a dead leg can still push. The whole man needs 42

-- ===== rows of the solver: every joint, limit and contact is a row "this speed must not get past that" =====
-- LI limb (0 = chest only), A = pull on the limb, B on the chest, C = turn of the chest, RK 1 / mass it feels, RB goal, RS push so far,
-- RT kind (-1 joint, 0 limit, 1 surface, 2 its friction), RM grip, RC the most it can push, SL place in the memory
local LI, AX, AY, AZ, BX, BY, BZ, CX, CY, CZ, RK, RB, RS, RT, RM, RC, SL = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}
local rows = 0
local outX, outY, outZ = 0, 0, 0 -- way out for a chest that is already a little inside of something

local function plane(x, y, z, c) -- a flat piece of the world: the way out of it, and where it is
	return { x = x, y = y, z = z, c = c }
end
local EDGE = plane(0, 1, 0, 0)

local LIMBS = { 3, 4, 1, 3, 1, 4, 2, 3, 2, 4 } -- pairs that can meet
local BOUNCE = { [0] = 0.10, 0.16, 0.16, 0.16, 0.16, 0.15 }
local function surface(b, n, slot, gap, grip, h) -- row n is a contact, row n + 1 its friction
	RT[n], RT[n + 1] = 1, 2
	local goal = gap > 0 and -gap / h or 0
	if b.memAt[slot] == b.beat - 1 then -- start with what was needed a moment ago
		RS[n] = b.mem[slot] * 0.85
		local v = b.memV[slot]
		if v < -6 and gap < 0.04 then -- it just hit: a body gives back very little
			goal = -v * BOUNCE[LI[n]]
			b.memV[slot] = 0
		end
	else
		RS[n] = 0
		local i = LI[n]
		local v = BX[n] * b.vx + BY[n] * b.vy + BZ[n] * b.vz + CX[n] * b.wx + CY[n] * b.wy + CZ[n] * b.wz
		b.memV[slot] = i > 0 and v + AX[n] * b.ux[i] + AY[n] * b.uy[i] + AZ[n] * b.uz[i] or v
	end
	RB[n], RB[n + 1], RS[n + 1] = goal, 0, 0
	RM[n], RC[n], SL[n] = grip, 1e9, slot
	rows = n + 1
end
-- a point of the chest (r from its middle) on a surface. gap = air under it
local function chestRow(b, pl, rx, ry, rz, gap, grip, slot, h)
	local n = rows + 1
	local x, y, z = pl.x, pl.y, pl.z
	if gap < -SLOP then -- already a little inside: it comes out gently, without getting speed from it
		local d = min((-gap - SLOP) * 0.25, 5 * h) - (outX * x + outY * y + outZ * z)
		if d > 0 then
			outX, outY, outZ = outX + x * d, outY + y * d, outZ + z * d
		end
	end
	local cx, cy, cz = ry * z - rz * y, rz * x - rx * z, rx * y - ry * x
	LI[n], BX[n], BY[n], BZ[n], CX[n], CY[n], CZ[n] = 0, x, y, z, cx, cy, cz
	RK[n] = 1 / (WT + WI * (cx * cx + cy * cy + cz * cz))
	-- friction works against the way it slides
	local wx, wy, wz = b.wx, b.wy, b.wz
	local sx, sy, sz = b.vx + wy * rz - wz * ry, b.vy + wz * rx - wx * rz, b.vz + wx * ry - wy * rx
	local k = sx * x + sy * y + sz * z
	sx, sy, sz = sx - x * k, sy - y * k, sz - z * k
	k = 1 / max(1e-3, (sx * sx + sy * sy + sz * sz) ^ 0.5)
	sx, sy, sz = sx * k, sy * k, sz * k
	cx, cy, cz = ry * sz - rz * sy, rz * sx - rx * sz, rx * sy - ry * sx
	local m = n + 1
	LI[m], BX[m], BY[m], BZ[m], CX[m], CY[m], CZ[m] = 0, sx, sy, sz, cx, cy, cz
	RK[m] = 1 / (WT + WI * (cx * cx + cy * cy + cz * cz))
	surface(b, n, slot, gap, grip, h)
end
-- a point of a limb, `far` along the stick from the joint
local function limbRow(b, i, pl, far, gap, grip, slot, h)
	local n = rows + 1
	local x, y, z = pl.x, pl.y, pl.z
	local dx, dy, dz, qx, qy, qz = b.dx[i], b.dy[i], b.dz[i], b.jx[i], b.jy[i], b.jz[i]
	local a = x * dx + y * dy + z * dz
	local q, al, we = far / b.len[i], b.al[i], WE[i]
	local m = 1 - a * a
	local loose = b.loose[i] and m > 0.06 -- (straight under him it still carries for a moment)
	if gap < -SLOP then
		local d = min((-gap - SLOP) * 0.3, 7 * h)
		b.ex[i] += x * d
		b.ey[i] += y * d
		b.ez[i] += z * d
		d = loose and 0 or d * a * a - (outX * x + outY * y + outZ * z) -- a steep leg can only come out together with the chest
		if d > 0 then
			outX, outY, outZ = outX + x * d, outY + y * d, outZ + z * d
		end
	end
	if loose then -- the knee (elbow) has given way: the ground turns the leg aside, but it does not carry him. What pushes the leg one way pushes him the other way
		local ex, ey, ez = x - a * dx, y - a * dy, z - a * dz
		local hx, hy, hz = b.vx + b.wy * qz - b.wz * qy, b.vy + b.wz * qx - b.wx * qz, b.vz + b.wx * qy - b.wy * qx
		local k = q * a
		local px, py, pz = (dx - a * x) * k, (dy - a * y) * k, (dz - a * z) * k
		LI[n], AX[n], AY[n], AZ[n], BX[n], BY[n], BZ[n], CX[n], CY[n], CZ[n] = i, q * ex, q * ey, q * ez, px, py, pz, 0, 0, 0
		RT[n], RK[n], RS[n], RM[n], RC[n], SL[n] = 1, 1 / (q * q * m * (we + WT * a * a)), 0, 0, 1e9, slot
		RB[n] = (gap > 0 and -gap / h or 0) - (1 - q) * (ex * hx + ey * hy + ez * hz) - a * (dx * hx + dy * hy + dz * hz) + px * b.vx + py * b.vy + pz * b.vz
		rows = n
		return
	end
	-- across the stick it works like a lever, along the stick it goes straight into the chest
	a *= al - q
	local ex, ey, ez = q * x + a * dx, q * y + a * dy, q * z + a * dz
	local px, py, pz = x - ex, y - ey, z - ez
	local cx, cy, cz = qy * pz - qz * py, qz * px - qx * pz, qx * py - qy * px
	LI[n], AX[n], AY[n], AZ[n], BX[n], BY[n], BZ[n], CX[n], CY[n], CZ[n] = i, ex, ey, ez, px, py, pz, cx, cy, cz
	RK[n] = 1 / (we * (ex * ex + ey * ey + ez * ez) + WT * (px * px + py * py + pz * pz) + WI * (cx * cx + cy * cy + cz * cz))
	-- friction
	local wx, wy, wz = b.wx, b.wy, b.wz
	local p = 1 - q
	local sx, sy, sz = p * (b.vx + wy * qz - wz * qy) + q * b.ux[i], p * (b.vy + wz * qx - wx * qz) + q * b.uy[i], p * (b.vz + wx * qy - wy * qx) + q * b.uz[i]
	local k = sx * x + sy * y + sz * z
	sx, sy, sz = sx - x * k, sy - y * k, sz - z * k
	k = 1 / max(1e-3, (sx * sx + sy * sy + sz * sz) ^ 0.5)
	x, y, z = sx * k, sy * k, sz * k
	a = (x * dx + y * dy + z * dz) * (al - q)
	ex, ey, ez = q * x + a * dx, q * y + a * dy, q * z + a * dz
	px, py, pz = x - ex, y - ey, z - ez
	cx, cy, cz = qy * pz - qz * py, qz * px - qx * pz, qx * py - qy * px
	m = n + 1
	LI[m], AX[m], AY[m], AZ[m], BX[m], BY[m], BZ[m], CX[m], CY[m], CZ[m] = i, ex, ey, ez, px, py, pz, cx, cy, cz
	RK[m] = 1 / max(0.01, we * (ex * ex + ey * ey + ez * ez) + WT * (px * px + py * py + pz * pz) + WI * (cx * cx + cy * cy + cz * cz)) -- a point that stands still has no direction
	surface(b, n, slot, gap, grip, h)
end
-- a joint that may not turn further: x y z = the way back
local function limitRow(b, i, x, y, z, gap, h)
	local dx, dy, dz, l = b.dx[i], b.dy[i], b.dz[i], b.len[i]
	local a = x * dx + y * dy + z * dz
	x, y, z = x - a * dx, y - a * dy, z - a * dz
	local m = (x * x + y * y + z * z) ^ 0.5
	if m < 0.05 then
		return
	end
	x, y, z = x / m, y / m, z / m
	local rx, ry, rz = b.jx[i] + dx * l, b.jy[i] + dy * l, b.jz[i] + dz * l
	local cx, cy, cz = rz * y - ry * z, rx * z - rz * x, ry * x - rx * y
	local n = rows + 1
	LI[n] = i
	AX[n], AY[n], AZ[n], BX[n], BY[n], BZ[n], CX[n], CY[n], CZ[n] = x, y, z, -x, -y, -z, cx, cy, cz
	RK[n] = 1 / (WE[i] + WT + WI * (cx * cx + cy * cy + cz * cz))
	RT[n], RM[n], RS[n], SL[n], RC[n] = 0, 0, 0, 0, b.loose[i] and LOOSE * h or 1e9
	RB[n] = gap > 0 and -gap * l / h or min(-gap * l * 0.25 / h, 5)
	rows = n
end

-- ===== legs that stand, step or sink =====
-- The boot has its own place on the ground, the block lies between the boot and the hip. While the hips come down the knee bends (the block slides up into the body),
-- then the boot slips away: along `aim`, where the leg will lie in the end. Nothing here can kick up or push him up.
local SHORT = 1.2 -- hip to boot when the knee is bent as far as a block can hide it
local function reach(k) -- how far the boot has to be from under the hip when the hip has come down by k (0 = stands, 1 = sits)
	if k <= 0.4 then
		return k > 0 and 3 * k or 0
	end
	k = (1 - min(k, 1)) / 0.6
	return 1.95 - 0.75 * k * k
end
local function height(pl, x, z) -- of a piece of ground at a place
	return (pl.c - pl.x * x - pl.z * z) / pl.y
end
local function boots(b, h)
	local bx, by, bz, turnX, turnZ = b.bx, b.by, b.bz, b.aimX, b.aimZ
	if b.mode[3] < 4 and b.mode[4] < 4 then -- not through each other: where the two legs are closest there has to be room for them
		local jx, jz = b.jx[3] - b.jx[4], b.jz[3] - b.jz[4]
		local cx, cz = bx[3] - b.px - b.jx[3] - bx[4] + b.px + b.jx[4], bz[3] - b.pz - b.jz[3] - bz[4] + b.pz + b.jz[4] -- (boots, seen from their hips)
		cx, cz = cx + jx, cz + jz
		local ex, ez = cx - jx, cz - jz
		local u = max(0.35, min(1, -(jx * ex + jz * ez) / max(1e-3, ex * ex + ez * ez)))
		local x, z = jx + ex * u, jz + ez * u
		local m = (x * x + z * z) ^ 0.5
		if m < 0.96 then
			if x * jx + z * jz < 0 then -- crossed already: back to the side of the hip
				x, z = -x, -z
				m = -m
			end
			local l = max(1e-3, abs(m))
			local d = (0.96 - m) / u * 0.5
			for i = 3, 4 do
				if b.mode[i] == 3 then
					local k = min(d * (b.mode[7 - i] == 3 and 1 or 2), 11 * h) / l * (i == 3 and 1 or -1)
					bx[i], bz[i] = bx[i] + x * k, bz[i] + z * k
				end
			end
		end
	end
	for i = 3, 4 do
		local mode = b.mode[i]
		if mode < 4 then
			local pl, own = b.ground[4 + i] or b.floor, b.ground[i] or b.floor
			if own ~= pl and height(own, bx[i], bz[i]) > height(pl, bx[i], bz[i]) + 0.2 and own.y > 0.8 then -- over an edge or stairs: the leg sticks out from the floor his hips are on
				pl = own
			end
			local last = b.level[i]
			if last ~= pl then -- another step under it: the boot glides there, it does not jump
				if last then
					b.air[i] += max(-1, min(1, height(last, bx[i], bz[i]) - height(pl, bx[i], bz[i])))
				end
				b.level[i] = pl
			end
			local nx, ny, nz = pl.x, pl.y, pl.z
			local hx, hy, hz = b.px + b.jx[i], b.py + b.jy[i], b.pz + b.jz[i]
			local high = nx * hx + ny * hy + nz * hz - pl.c -- hip over the ground
			-- from the point under the hip to the boot
			local x, y, z = bx[i] - hx + nx * high, by[i] - hy + ny * high, bz[i] - hz + nz * high
			local a = x * nx + y * ny + z * nz
			x, y, z = x - nx * a, y - ny * a, z - nz * a
			local far = x * x + y * y + z * z
			local s = (far / (far + high * high + 1e-6)) ^ 0.5 -- how flat the leg is
			local edge = 0.5 * s * b.roll[i] + b.air[i] -- a tilted boot stands on its edge
			local up = max(0.02, high - edge)
			if mode == 3 then
				local k = (2 - high) / 1.5
				local want, quick = reach(k), b.quick[i] * h * (0.3 + 1.2 * min(1, max(0, k)))
				-- where it will lie: g along the leg, o out to its own side
				local gx, gz, ox, oz = turnX[i], turnZ[i], b.outX[i], b.outZ[i]
				local gy, oy = -(gx * nx + gz * nz) / ny, -(ox * nx + oz * nz) / ny
				local on, out = x * gx + z * gz, x * ox + z * oz -- (measured flat, or on a slope the boots would run away)
				if on < want then
					on = min(want, on + quick)
				end
				out -= max(-quick, min(quick, out * (1 - exp(-(1 + 8 * max(0, k)) * h))))
				-- the knee does not bend further: past him on the outside
				local need = SHORT * SHORT - up * up - on * on
				if need > out * out then
					local side = (out < -0.15 and -1 or 1) * need ^ 0.5 - out
					out += max(-1.5 * quick, min(1.5 * quick, side))
				end
				x, y, z = gx * on + ox * out, gy * on + oy * out, gz * on + oz * out
				b.on[i] = on
			end
			local long = (x * x + y * y + z * z + up * up) ^ 0.5
			if long > 2 then -- the leg is not longer than that: the heel comes up and the boot is dragged along
				local was = max(1e-3, (x * x + y * y + z * z) ^ 0.5)
				local far = max(max(0, 4 - up * up) ^ 0.5, min(1.99, was - (8 + 1.3 * (abs(b.vx) + abs(b.vz))) * h))
				local k = far / was
				if k < 1 then
					x, y, z = x * k, y * k, z * k
				end
				k = up - (4 - far * far) ^ 0.5
				if k > 0 then
					edge += k
				end
			end
			local gx, gy, gz = hx - nx * high + x, hy - ny * high + y, hz - nz * high + z
			if mode == 3 then
				-- not into walls and steps
				for _, f in ipairs(b.fronts) do
					local d = f.x * gx + f.y * gy + f.z * gz - f.c
					if d < 0.5 and d > -1.2 and gy < f.top - 0.15 and f.x * hx + f.y * hy + f.z * hz - f.c > 0 then
						local u = gx * f.ux + gz * f.uz
						if u > f.from and u < f.to then
							gx, gz = gx + f.x * (0.5 - d), gz + f.z * (0.5 - d)
						end
					end
				end
			end
			if mode ~= 2 then
				bx[i], by[i], bz[i] = gx, gy, gz
			end
			x, y, z = gx + nx * edge - hx, gy + ny * edge - hy, gz + nz * edge - hz
			long = max(1e-3, (x * x + y * y + z * z) ^ 0.5)
			x, y, z = x / long, y / long, z / long
			b.dx[i], b.dy[i], b.dz[i] = x, y, z
			b.sh[i] = max(0, 2 - long)
			local len = LEN[i] - 0.6 * b.sh[i]
			b.len[i] = len
			x, y, z = hx + x * len, hy + y * len, hz + z * len
			local r = 1 / h
			local ex, ey, ez = (x - b.ex[i]) * r, (y - b.ey[i]) * r, (z - b.ez[i]) * r
			local m = (ex * ex + ey * ey + ez * ez) ^ 0.5
			r = m > 14 and 14 / m or 1
			b.ux[i], b.uy[i], b.uz[i] = ex * r, ey * r, ez * r
			b.ex[i], b.ey[i], b.ez[i] = x, y, z
			b.high[i] = high
		end
	end
end

-- ===== one small step of time =====
local function move(b, h)
	local px, py, pz, vx, vy, vz, wx, wy, wz = b.px, b.py, b.pz, b.vx, b.vy, b.vz, b.wx, b.wy, b.wz
	local xx, xy, xz, yx, yy, yz, zx, zy, zz = b.xx, b.xy, b.xz, b.yx, b.yy, b.yz, b.zx, b.zy, b.zz
	local ex, ey, ez, ux, uy, uz = b.ex, b.ey, b.ez, b.ux, b.uy, b.uz
	local dx, dy, dz, jx, jy, jz, al, len, mode, sh = b.dx, b.dy, b.dz, b.jx, b.jy, b.jz, b.al, b.len, b.mode, b.sh
	b.beat += 1
	outX, outY, outZ = 0, 0, 0

	-- weight
	local g = G * h
	vy -= g
	for i = 1, 5 do
		uy[i] -= g
	end

	-- what his legs still carry: they push from the boot into the hip, as hard as they can and never upward. One weak leg lets that side go first
	for i = 3, 4 do
		local f = b.prop[i] * h
		if f > 0 and mode[i] < 4 then
			local ax, ay, az, rx, ry, rz = -dx[i], -dy[i], -dz[i], jx[i], jy[i], jz[i]
			local cx, cy, cz = ry * az - rz * ay, rz * ax - rx * az, rx * ay - ry * ax
			local v = ax * vx + ay * vy + az * vz + cx * wx + cy * wy + cz * wz
			local p = min(f, -v / (WT + WI * (cx * cx + cy * cy + cz * cz)))
			if p > 0 then
				local k = p * WT
				vx, vy, vz = vx + ax * k, vy + ay * k, vz + az * k
				k = p * WI
				wx, wy, wz = wx + cx * k, wy + cy * k, wz + cz * k
			end
		end
	end

	-- muscles of the chest: the animation turns him and carries him along
	local f = b.turnPull * h
	if f > 0 then
		local x, y, z = b.gx - wx, b.gy - wy, b.gz - wz
		local m = (x * x + y * y + z * z) ^ 0.5
		local k = m > f and f / m or 1
		wx, wy, wz = wx + x * k, wy + y * k, wz + z * k
	end
	f = b.goPull * h
	if f > 0 then
		local x, z = b.goX - vx, b.goZ - vz
		local m = (x * x + z * z) ^ 0.5
		local k = m > f and f / m or 1
		vx, vz = vx + x * k, vz + z * k
	end

	-- muscles of the limbs, and the joints
	do
		local tx, ty, tz, pull, gain, react, lift = b.tx, b.ty, b.tz, b.pull, b.gain, b.react, b.lift
		for i = 1, 5 do
			local l, we = len[i], WE[i]
			local ax, ay, az, qx, qy, qz = dx[i], dy[i], dz[i], jx[i], jy[i], jz[i]
			local own = mode[i] > 3
			local a = own and pull[i] * h or 0
			if a > 0 then
				local rx, ry, rz = qx + ax * l, qy + ay * l, qz + az * l
				local k = gain[i] * l
				-- speed it wants against the chest, only across the stick
				local x = (tx[i] - ax) * k - ux[i] + vx + wy * rz - wz * ry
				local y = (ty[i] - ay) * k - uy[i] + vy + wz * rx - wx * rz
				local z = (tz[i] - az) * k - uz[i] + vz + wx * ry - wy * rx
				local s = x * ax + y * ay + z * az
				x, y, z = x - s * ax, y - s * ay, z - s * az
				if y > 0 then
					y *= lift[i]
				end
				local ra = react[i]
				if ra > 0 then
					local ka = we + WT * ra
					local rr = rx * rx + ry * ry + rz * rz
					local kb = ka + WI * ra * rr
					s = (rx * x + ry * y + rz * z) * (1 / ka - 1 / kb) / rr
					x, y, z = (x / kb + rx * s) * we, (y / kb + ry * s) * we, (z / kb + rz * s) * we
				end
				local m = (x * x + y * y + z * z) ^ 0.5
				if m > a then
					k = a / m
					x, y, z = x * k, y * k, z * k
				end
				ux[i] += x
				uy[i] += y
				uz[i] += z
				if ra > 0 then -- what pulls the limb pulls the chest the other way
					k = ra / we
					x, y, z = x * k, y * k, z * k
					vx, vy, vz = vx - x * WT, vy - y * WT, vz - z * WT
					wx, wy, wz = wx - WI * (ry * z - rz * y), wy - WI * (rz * x - rx * z), wz - WI * (rx * y - ry * x)
				end
			end
			-- along the stick limb and chest move together
			local cx, cy, cz = qz * ay - qy * az, qx * az - qz * ax, qy * ax - qx * ay
			local wp = WT + WI * (cx * cx + cy * cy + cz * cz)
			al[i] = wp / (we + wp)
			LI[i] = i
			AX[i], AY[i], AZ[i], BX[i], BY[i], BZ[i], CX[i], CY[i], CZ[i] = ax, ay, az, -ax, -ay, -az, cx, cy, cz
			RK[i], RB[i], RT[i], RS[i] = own and 1 / (we + wp) or 0, 0, -1, 0
		end
	end
	rows = 5

	-- how far the joints go
	for i = 1, 5 do
		local ax, ay, az = dx[i], dy[i], dz[i]
		local lx, ly, lz = xx * ax + xy * ay + xz * az, yx * ax + yy * ay + yz * az, zx * ax + zy * ay + zz * az
		if i == 5 then
			local m = (lx * lx * 2.4 + lz * lz * 1.7) ^ 0.5
			if m > 0.8 or ly < 0.4 then
				local a, c = -lx * 2.4, -lz * 1.7
				limitRow(b, i, xx * a + zx * c, xy * a + zy * c, xz * a + zz * c, (1 - m) * 0.7, h)
			end
		elseif i < 3 then
			local s = i == 1 and 1 or -1
			lx *= s
			local gap = lx + 0.05 + 0.25 * max(0, -lz, ly) + (b.under == i and 0.6 * abs(lz) or 0)
			if gap < 0.12 then -- not into the chest
				limitRow(b, i, xx * s, xy * s, xz * s, gap, h)
			end
			gap = 0.72 - 0.35 * max(0, lx) - 0.45 * max(0, ly) - lz + (b.under == i and 0.2 or 0)
			if gap < 0.12 then -- not behind the back
				limitRow(b, i, -zx, -zy, -zz, gap, h)
			end
		elseif mode[i] > 3 then
			local s = i == 3 and 1 or -1
			lx *= s
			if lz < 0 and ly > 0.1 then -- knee at the chest
				limitRow(b, i, -yx, -yy, -yz, 0.2 - ly, h)
			elseif lz > -0.1 then -- backwards
				local c, a = b.backC, b.backS
				local gap = -(lz * c + ly * a)
				if gap < 0.12 then
					limitRow(b, i, -zx * c - yx * a, -zy * c - yy * a, -zz * c - yz * a, gap, h)
				end
			end
			if lx > 0.6 then
				limitRow(b, i, -xx * s, -xy * s, -xz * s, 0.74 - lx, h)
			elseif lx < -0.4 then
				limitRow(b, i, xx * s, xy * s, xz * s, lx + 0.62, h)
			end
		end
	end

	-- what touches the world
	local near = 0.02 + ((vx * vx + vy * vy + vz * vz) ^ 0.5 + (wx * wx + wy * wy + wz * wz) ^ 0.5 * 1.3) * h
	local ground, grip, roll, low, block, bed = b.ground, b.grip, b.roll, b.low, b.block, b.bed -- low = lies on something, block = a wall or step is in its way, bed = his own arm under him
	local corners, touch, wall = 0, false, false
	for k = 1, 4 do -- the four long edges of the chest, each has its own piece of ground
		local pl = ground[k]
		if pl then
			local nx, ny, nz = pl.x, pl.y, pl.z
			local sx, sy = k % 2 == 1 and 1 or -1, k < 3 and 1 or -1
			local gap = nx * px + ny * py + nz * pz - pl.c + sx * (nx * xx + ny * xy + nz * xz) + sy * (nx * yx + ny * yy + nz * yz) - bed[k]
			local side = 0.5 * (nx * zx + ny * zy + nz * zz)
			for s = -1, 1, 2 do
				if gap + side * s < near then
					local a = 0.5 * s
					chestRow(b, pl, xx * sx + yx * sy + zx * a, xy * sx + yy * sy + zy * a, xz * sx + yz * sy + zz * a, gap + side * s, grip[6], s < 0 and k or k + 4, h)
					if gap + side * s < 0.06 then
						corners += 1
					end
				end
			end
		end
	end
	local fronts = b.fronts
	for w = 1, #fronts do -- walls, crates, steps
		local f = fronts[w]
		local nx, ny, nz = f.x, f.y, f.z
		local at = nx * px + ny * py + nz * pz - f.c
		if at < 1.6 + near and at > -1.5 then
			local a, c, d = nx * xx + ny * xy + nz * xz, nx * yx + ny * yy + nz * yz, 0.5 * (nx * zx + ny * zy + nz * zz)
			for s = 0, 7 do
				local sx, sy, sz = s % 2 == 0 and 1 or -1, s % 4 < 2 and 1 or -1, s < 4 and 1 or -1
				local gap = at + a * sx + c * sy + d * sz
				wall = wall or sy > 0 and gap < 0.35 and f.top > py + 0.4 -- his shoulders are at it
				if gap < near and gap > -1.2 then
					sz *= 0.5
					local rx, ry, rz = xx * sx + yx * sy + zx * sz, xy * sx + yy * sy + zy * sz, xz * sx + yz * sy + zz * sz
					local u = (px + rx) * f.ux + (pz + rz) * f.uz
					if py + ry < f.top - 0.08 and u > f.from and u < f.to then
						chestRow(b, f, rx, ry, rz, gap, b.sat and 0.8 or 0.35, 52 + w * 8 + s, h)
					end
				end
			end
		end
	end
	for i = 1, 5 do
		local ax, ay, az = dx[i], dy[i], dz[i]
		local qx, qy, qz = jx[i] + px, jy[i] + py, jz[i] + pz
		local own = 0.03 + (abs(ux[i]) + abs(uy[i]) + abs(uz[i])) * 1.4 * h
		local half = HALF[i] * roll[i]
		local pl = ground[4 + i]
		local free = mode[i] > 3 -- (the others have their boots on the ground)
		local tip = END[i] - sh[i]
		low[i], block[i] = i == 5 or not free, false
		if pl and free then
			local nx, ny, nz = pl.x, pl.y, pl.z
			local a = nx * ax + ny * ay + nz * az
			local gap = nx * qx + ny * qy + nz * qz - pl.c - half * max(0, 1 - a * a) ^ 0.5 + a * tip
			if gap < own then
				limbRow(b, i, pl, tip, gap, grip[i], 24 + i, h)
				low[i] = true
			end
		end
		for w = 1, #fronts do
			local f = fronts[w]
			local nx, ny, nz = f.x, f.y, f.z
			local at = nx * qx + ny * qy + nz * qz - f.c
			if at < 2.6 + own and at > -2 then
				local a = nx * ax + ny * ay + nz * az
				at -= half * max(0, 1 - a * a) ^ 0.5
				local gap = at + a * tip
				if free and gap < own and gap > -1.4 and qy + ay * (tip - 0.3) - 0.42 < f.top then
					local u = (qx + ax * tip) * f.ux + (qz + az * tip) * f.uz
					if u > f.from and u < f.to then
						limbRow(b, i, f, tip, gap, 0.15, 130 + w * 8 + i, h)
						block[i] = gap < 0.06 and f or block[i] -- (a wall does not carry it: it slides down)
						if i > 2 and a < -0.4 and gap < 0 then -- the knee bends
							sh[i] = min(0.9, sh[i] - gap * 0.6)
							len[i] = LEN[i] - 0.6 * sh[i]
						end
					end
				end
				gap = i < 3 and at - 0.5 * max(0, a) or at -- its other end, at the chest
				if gap < near and gap > -1.2 and qy - 0.42 < f.top then
					local u = qx * f.ux + qz * f.uz
					if u > f.from and u < f.to then
						chestRow(b, f, jx[i], jy[i], jz[i], gap, 0.35, 210 + w * 8 + i, h)
					end
				end
			end
		end
		if i < 5 then
			pl = ground[i]
			if pl then -- shoulder or hip itself
				local nx, ny, nz = pl.x, pl.y, pl.z
				local a = nx * ax + ny * ay + nz * az
				local gap = nx * qx + ny * qy + nz * qz - pl.c - half * max(0, 1 - a * a) ^ 0.5 - (i < 3 and 0.5 * max(0, a) or 0)
				if gap < near and (corners < 2 and b.bedK == 0 or gap < (b.bedK > 0 and -0.16 or -0.04)) then
					chestRow(b, pl, jx[i], jy[i], jz[i], gap, grip[6], 34 + i, h)
					touch = touch or gap < 0.06
				end
			end
			pl = ground[9 + i]
			if free and pl and pl ~= ground[4 + i] then -- the middle of it
				local nx, ny, nz = pl.x, pl.y, pl.z
				local a = nx * ax + ny * ay + nz * az
				local far = tip * 0.45
				local gap = nx * qx + ny * qy + nz * qz - pl.c - half * max(0, 1 - a * a) ^ 0.5 + a * far
				if gap < own and gap > -0.6 then
					limbRow(b, i, pl, far, gap, grip[i], 38 + i, h)
				end
			end
		end
	end
	for w = 1, #fronts do -- the upper edge of a front
		local f = fronts[w]
		local top = f.top
		if top < 1e8 and abs(top - py) < 2.6 then
			local ux, uz = f.ux, f.uz
			-- a point of the edge, and the way out: up and away from the front
			local ex, ez = f.px + f.x * (f.c - f.x * f.px - f.y * top - f.z * f.pz), f.pz + f.z * (f.c - f.x * f.px - f.y * top - f.z * f.pz)
			local ox, oy, oz = f.x, f.y + 1, f.z
			local cx, cy, cz = px - ex, py - top, pz - ez
			if abs(cx * f.x + cz * f.z) < 1.7 then -- the chest: two points of the edge against the side of the chest that looks at it
				local mid = cx * ux + cz * uz
				local base = ex * ux + ez * uz
				local tx, ty, tz = xx * ox + xy * oy + xz * oz, yx * ox + yy * oy + yz * oz, zx * ox + zy * oy + zz * oz
				for s = -1, 1, 2 do
					local at = mid + s * 0.7
					if base + at > f.from and base + at < f.to then
						local x, y, z = ex + ux * at - px, top - py, ez + uz * at - pz
						local lx, ly, lz = xx * x + xy * y + xz * z, yx * x + yy * y + yz * z, zx * x + zy * y + zz * z
						if abs(lx) < 1.05 and abs(ly) < 1.05 and abs(lz) < 0.7 then
							-- out through the nearest side that is open
							local gx, gy, gz = tx * lx < 0 and abs(lx) - 1 or -9, ty * ly < 0 and abs(ly) - 1 or -9, tz * lz < 0 and abs(lz) - 0.5 or -9
							local gap = max(gx, gy, gz)
							if gap > -0.6 and gap < near then
								if gap == gz then
									local k = lz < 0 and 1 or -1
									EDGE.x, EDGE.y, EDGE.z = zx * k, zy * k, zz * k
								elseif gap == gx then
									local k = lx < 0 and 1 or -1
									EDGE.x, EDGE.y, EDGE.z = xx * k, xy * k, xz * k
								else
									local k = ly < 0 and 1 or -1
									EDGE.x, EDGE.y, EDGE.z = yx * k, yy * k, yz * k
								end
								chestRow(b, EDGE, x, y, z, gap, min(grip[6], b.over and 0.15 or 0.7), 290 + w * 2 + (s > 0 and 1 or 0), h)
								touch = true
							end
						end
					end
				end
			end
			for i = 1, 5 do -- a limb across it: the place where the two lines are closest
				local ax, ay, az = dx[i], dy[i], dz[i]
				local qx, qy, qz = cx + jx[i], cy + jy[i], cz + jz[i]
				-- its middle, seen along the edge: too far away to touch it?
				local far = END[i] * 0.5
				local mx, my = (qx + ax * far) * uz - (qz + az * far) * ux, qy + ay * far
				far += 0.7 + near
				local c, d, g = ax * ux + az * uz, ax * qx + ay * qy + az * qz, ux * qx + uz * qz
				local k = 1 - c * c
				if k > 0.05 and mode[i] > 3 and mx * mx + my * my < far * far then
					local s = (c * g - d) / k
					if s > 0.1 and s < END[i] - sh[i] then
						local t = g + s * c
						local x, y, z = qx + ax * s - ux * t, qy + ay * s, qz + az * s - uz * t
						local m = (x * x + y * y + z * z) ^ 0.5
						local at = ex * ux + ez * uz + t
						if m > 0.02 and m < 1.2 and at > f.from and at < f.to then
							if x * ox + y * oy + z * oz < 0 then
								m = -m
							end
							local gap = m - HALF[i]
							if gap < 0.05 + near then
								EDGE.x, EDGE.y, EDGE.z = x / m, y / m, z / m
								limbRow(b, i, EDGE, s, gap, grip[i], 310 + w * 5 + i, h)
								low[i] = low[i] or y > 0.5 * abs(m)
							end
						end
					end
				end
			end
		end
	end
	b.touch, b.atWall = touch or corners > 0, wall

	-- solve
	do
		local LI, AX, AY, AZ, BX, BY, BZ, CX, CY, CZ, RK, RB, RS, RT, RM, RC, WE = LI, AX, AY, AZ, BX, BY, BZ, CX, CY, CZ, RK, RB, RS, RT, RM, RC, WE
		local rows = rows
		for n = 6, rows do
			local s = RS[n]
			if s ~= 0 then
				local i = LI[n]
				if i > 0 then
					local k = s * WE[i]
					ux[i] += AX[n] * k
					uy[i] += AY[n] * k
					uz[i] += AZ[n] * k
				end
				local k = s * WT
				vx, vy, vz = vx + BX[n] * k, vy + BY[n] * k, vz + BZ[n] * k
				k = s * WI
				wx, wy, wz = wx + CX[n] * k, wy + CY[n] * k, wz + CZ[n] * k
			end
		end
		for _ = 1, #fronts > 0 and 3 or 2 do
			local hold = 0 -- what the friction of this contact can take
			for n = 1, rows do
				local kind, old = RT[n], RS[n]
				if (kind < 2 or hold > 0 or old ~= 0) and RK[n] > 0 then
					local i = LI[n]
					local bx, by, bz, cx, cy, cz = BX[n], BY[n], BZ[n], CX[n], CY[n], CZ[n]
					local s = RB[n] - bx * vx - by * vy - bz * vz - cx * wx - cy * wy - cz * wz
					if i > 0 then
						local ax, ay, az, x, y, z = AX[n], AY[n], AZ[n], ux[i], uy[i], uz[i]
						local new = old + (s - ax * x - ay * y - az * z) * RK[n]
						if kind >= 2 then
							new = new > hold and hold or new < -hold and -hold or new
						elseif kind >= 0 and new < 0 then
							new = 0
						elseif kind >= 0 and new > RC[n] then
							new = RC[n]
						end
						s = new - old
						local k = s * WE[i]
						ux[i], uy[i], uz[i] = x + ax * k, y + ay * k, z + az * k
						RS[n] = new
						if kind == 1 then
							hold = new * RM[n]
						end
					else
						local new = old + s * RK[n]
						if kind >= 2 then
							new = new > hold and hold or new < -hold and -hold or new
						elseif new < 0 then
							new = 0
						end
						s = new - old
						RS[n] = new
						if kind == 1 then
							hold = new * RM[n]
						end
					end
					local k = s * WT
					vx, vy, vz = vx + bx * k, vy + by * k, vz + bz * k
					k = s * WI
					wx, wy, wz = wx + cx * k, wy + cy * k, wz + cz * k
				end
			end
		end
		local at, mem, beat, up = b.memAt, b.mem, b.beat, 0
		for n = 6, rows do
			if RT[n] == 1 then
				local s = SL[n]
				at[s], mem[s] = beat, RS[n]
				up += RS[n] * (LI[n] > 0 and AY[n] + BY[n] or BY[n])
			end
		end
		b.carried = 0.6 * b.carried + 0.4 * min(1, up / g) -- how much of his weight lies on something
	end

	-- legs and arms do not go through each other: they are pushed apart where they are closest.
	-- What one limb gets the other one loses, the body takes the difference: nothing may push him from outside, or he crawls away
	for n = 1, 5 do
		local i, k = LIMBS[n * 2 - 1], LIMBS[n * 2]
		if mode[i] < 4 then
			i, k = k, i
		end
		if mode[i] > 3 then
			local ax, ay, az, cx, cy, cz = dx[i], dy[i], dz[i], dx[k], dy[k], dz[k]
			local ox, oy, oz = jx[i] - jx[k], jy[i] - jy[k], jz[i] - jz[k]
			local endI, endK, wide = END[i] - sh[i] - 0.15, END[k] - sh[k] - 0.15, n == 1 and 0.92 or 0.86
			local c = ax * cx + ay * cy + az * cz
			local d, e = ax * ox + ay * oy + az * oz, cx * ox + cy * oy + cz * oz
			local q = 1 - c * c
			local s = q > 0.03 and max(0.2, min(endI, (c * e - d) / q)) or endI * 0.8
			local t = max(0.2, min(endK, e + s * c))
			s = max(0.2, min(endI, t * c - d))
			local x, y, z = ox + ax * s - cx * t, oy + ay * s - cy * t, oz + az * s - cz * t
			local m = x * x + y * y + z * z
			if m < wide * wide and s + t > 0.5 then
				m = m ^ 0.5
				if m < 0.05 then
					x, y, z, m = xx, xy, xz, 1
				end
				x, y, z = x / m, y / m, z / m
				s, t = s / len[i], t / len[k]
				local u = min((wide - m) * 0.25 / h, 4) - s * (ux[i] * x + uy[i] * y + uz[i] * z) + t * (ux[k] * x + uy[k] * y + uz[k] * z) + (s - t) * (vx * x + vy * y + vz * z)
				if u > 0 then
					local free = mode[k] > 3 and WE[k] or 0 -- a leg he still stands on does not give way
					u /= s * s * WE[i] + t * t * free + (t - s) * (t - s) * WT
					local g = u * s * WE[i]
					ux[i], uy[i], uz[i] = ux[i] + x * g, uy[i] + y * g, uz[i] + z * g
					g = u * t * free
					ux[k], uy[k], uz[k] = ux[k] - x * g, uy[k] - y * g, uz[k] - z * g
					if free > 0 then -- (a boot that slides out from under him takes the arm along, not the whole man)
						g = u * (t - s) * WT
						vx, vy, vz = vx + x * g, vy + y * g, vz + z * g
					end
				end
			end
		end
	end

	-- loss of speed: joints and clothes, more and more once he lies. Only when something carries him, or he would float
	local held = max(0, min(1, 2.5 * b.carried - 0.75))
	local k, free = exp((held * (0.2 - b.drag) - 0.2) * h), exp((held * (0.2 - b.loss) - 0.2) * h)
	local stop = held * b.stop * h -- what is slow stops, what is fast goes on: a drag alone would let him sink in slow motion
	local s = (vx * vx + vy * vy + vz * vz) ^ 0.5
	s = s > stop and (1 - stop / s) * k or 0
	vx, vy, vz = vx * s, vy * s, vz * s
	s = (wx * wx + wy * wy + wz * wz) ^ 0.5
	s = s > stop and (1 - stop / s) * k or 0
	wx, wy, wz = wx * s, wy * s, wz * s

	-- go
	px, py, pz = px + vx * h + outX, py + vy * h + outY, pz + vz * h + outZ
	local qw, qx, qy, qz = b.qw, b.qx, b.qy, b.qz
	f = 0.5 * h
	qw, qx, qy, qz = qw - f * (wx * qx + wy * qy + wz * qz), qx + f * (wx * qw + wy * qz - wz * qy), qy + f * (wy * qw + wz * qx - wx * qz), qz + f * (wz * qw + wx * qy - wy * qx)
	f = 1 / (qw * qw + qx * qx + qy * qy + qz * qz) ^ 0.5
	qw, qx, qy, qz = qw * f, qx * f, qy * f, qz * f
	xx, xy, xz = 1 - 2 * (qy * qy + qz * qz), 2 * (qx * qy + qw * qz), 2 * (qx * qz - qw * qy)
	yx, yy, yz = 2 * (qx * qy - qw * qz), 1 - 2 * (qx * qx + qz * qz), 2 * (qy * qz + qw * qx)
	zx, zy, zz = 2 * (qx * qz + qw * qy), 2 * (qy * qz - qw * qx), 1 - 2 * (qx * qx + qy * qy)
	b.qw, b.qx, b.qy, b.qz = qw, qx, qy, qz
	b.px, b.py, b.pz, b.vx, b.vy, b.vz, b.wx, b.wy, b.wz = px, py, pz, vx, vy, vz, wx, wy, wz
	b.xx, b.xy, b.xz, b.yx, b.yy, b.yz, b.zx, b.zy, b.zz = xx, xy, xz, yx, yy, yz, zx, zy, zz
	local lx, ly, lz = b.lx, b.ly, b.lz
	for i = 1, 5 do
		local a, c, d = lx[i], ly[i], lz[i]
		local ox, oy, oz = xx * a + yx * c + zx * d, xy * a + yy * c + zy * d, xz * a + yz * c + zz * d
		jx[i], jy[i], jz[i] = ox, oy, oz
		if mode[i] > 3 then
			ox, oy, oz = ox + px, oy + py, oz + pz
			if i < 5 and low[i] and b.fold[i] > 0 then -- it stands under him: the knee (the elbow) folds, a dead limb carries nobody
				sh[i] = min(i < 3 and 0.55 or 0.95, sh[i] + b.fold[i] * h)
				len[i] = LEN[i] - 0.6 * sh[i]
			elseif sh[i] > 0 and not block[i] then -- and stretches again
				sh[i] = max(0, sh[i] - 3.5 * h)
				len[i] = LEN[i] - 0.6 * sh[i]
			end
			local vex, vey, vez = ux[i], uy[i], uz[i]
			s = (vex * vex + vey * vey + vez * vez) ^ 0.5
			s = low[i] and (s > stop and (1 - stop / s) * k or 0) or s > 0.6 * stop and (1 - 0.6 * stop / s) * free or 0 -- one that is still in the air falls as fast as ever
			vex, vey, vez = vex * s, min(vey * s, vy + b.cap), vez * s
			ux[i], uy[i], uz[i] = vex, vey, vez
			local x, y, z = ex[i] + vex * h - ox, ey[i] + vey * h - oy, ez[i] + vez * h - oz
			a = 1 / (x * x + y * y + z * z) ^ 0.5
			x, y, z = x * a, y * a, z * a
			dx[i], dy[i], dz[i] = x, y, z
			a = len[i]
			ex[i], ey[i], ez[i] = ox + x * a, oy + y * a, oz + z * a
		end
	end
	if mode[3] < 4 or mode[4] < 4 then
		boots(b, h)
	end
end
-- ===== eyes: what is around him, by rays =====
-- 1-4 ground under the four long edges of the chest, 5-9 under the ends of the limbs and the head, 10-13 under the middle of the limbs,
-- 14-15 ahead of the upper and the lower half of the chest, 16-20 along a limb and past its end, 21-22 beside his shoulders
local PROBES, RAYS = 22, 8
local ORDER = { 7, 8, 1, 3, 14, 15, 9, 5, 6, 2, 4, 21, 22, 19, 18, 16, 17, 20, 12, 13, 10, 11 }
-- between these two places the ground can have a step (stairs, a crate, the end of a platform)
local PAIRS = { { 1, 3 }, { 2, 4 }, { 1, 2 }, { 3, 4 }, { 1, 5 }, { 2, 6 }, { 3, 7 }, { 4, 8 }, { 1, 9 } }
local function ray(b, fx, fy, fz, tx, ty, tz)
	b.rays -= 1
	local at, n = b.world(V3(fx, fy, fz), V3(tx, ty, tz))
	if not at then
		return false
	end
	local x, y, z = at.X, at.Y, at.Z
	local nx, ny, nz = n.X, n.Y, n.Z
	local pl = plane(nx, ny, nz, nx * x + ny * y + nz * z)
	pl.px, pl.py, pl.pz = x, y, z
	return pl
end
local function level(pl, x, z) -- height of a piece of ground at a place
	return pl and (pl.c - pl.x * x - pl.z * z) / pl.y or -1e3
end
-- how high is a front: from above, a little behind it. Nothing there: it is higher than him
local function roof(b, f)
	f.open = b.rays < 1 -- no ray left in this frame, ask in the next one
	if not f.open then
		local x, z = f.px - f.x * 0.12, f.pz - f.z * 0.12
		local up = ray(b, x, f.py + 3.2, z, x, f.py - 0.1, z) -- (from inside a wall a ray sees nothing)
		f.top = up and up.py > f.py - 0.05 and up.py or 1e9
	end
end
-- fronts: walls, sides of crates, steps. The level does not move, so what he has seen once he knows for good:
-- the plane, how high it is, how far it is known to go to both sides (lo, hi) and where it ends (from, to)
local function remember(b, pl)
	if not pl or pl.y > 0.5 or pl.y < -0.6 then
		return
	end
	local list = b.fronts
	for _, f in ipairs(list) do
		if abs(f.c - pl.c) < 0.06 and f.x * pl.x + f.y * pl.y + f.z * pl.z > 0.995 then
			local u = pl.px * f.ux + pl.pz * f.uz
			if u < f.lo then
				f.lo, f.from = u, f.endLo and max(f.endLo, u - 1.6) or min(f.from, u - 1.6)
			elseif u > f.hi then
				f.hi, f.to = u, f.endHi and min(f.endHi, u + 1.6) or max(f.to, u + 1.6)
			end
			return f
		end
	end
	local m = 1 / (pl.x * pl.x + pl.z * pl.z) ^ 0.5
	pl.ux, pl.uz = pl.z * m, -pl.x * m
	local u = pl.px * pl.ux + pl.pz * pl.uz
	pl.lo, pl.hi, pl.from, pl.to, pl.endLo, pl.endHi = u, u, u - 1.6, u + 1.6, false, false
	pl.top = 1e9
	roof(b, pl)
	if #list >= 8 then -- forget the one that is farthest away
		local far, k = -1, 1
		for i, f in ipairs(list) do
			local d = abs(f.x * b.px + f.y * b.py + f.z * b.pz - f.c)
			if d > far then
				far, k = d, i
			end
		end
		list[k] = pl
	else
		list[#list + 1] = pl
	end
	return pl
end
local function look(b, rays)
	local n, sx, sy, sz, ground = b.turn, b.seenX, b.seenY, b.seenZ, b.ground
	local px, py, pz = b.px, b.py, b.pz
	local fronts = b.fronts
	b.rays = rays
	for _ = 1, PROBES do
		if b.rays < (b.even and 1 or 4) then
			break
		end
		n = n % PROBES + 1
		local k = ORDER[n]
		local x, y, z
		if k < 5 then
			local a, c = k % 2 == 1 and 0.75 or -0.75, k < 3 and 0.75 or -0.75
			x, y, z = px + b.xx * a + b.yx * c, py + b.xy * a + b.yy * c, pz + b.xz * a + b.yz * c
		elseif k > 20 then
			local o = k == 21 and 2.1 or -2.1
			x, y, z = px + b.xx * o + b.yx * 0.6, py + b.xy * o + b.yy * 0.6, pz + b.xz * o + b.yz * 0.6
		elseif k < 14 or k > 15 then
			local i = k < 10 and k - 4 or k < 14 and k - 9 or k - 15
			local a = k > 9 and k < 14 and (END[i] - b.sh[i]) * 0.45 or END[i] - b.sh[i] - 0.4
			x, y, z = px + b.jx[i] + b.dx[i] * a, py + b.jy[i] + b.dy[i] * a, pz + b.jz[i] + b.dz[i] * a
		else
			local a = k == 14 and 0.6 or -0.6
			x, y, z = px + b.yx * a, py + b.yy * a, pz + b.yz * a
		end
		local mx, my, mz = x - sx[k], y - sy[k], z - sz[k]
		-- only when it moved: a body at rest asks nothing, on open flat ground (even) it asks rarely
		if mx * mx + my * my + mz * mz > (k > 13 and (k > 15 and 0.16 or 0.36) or b.even and 0.9 or 0.02) then
			if k < 14 then
				-- from a little above. What is much higher than he is no ground but a wall, then look again from below it
				local pl = ray(b, x, y + 1.3, z, x, y - 7, z)
				if pl and level(pl, x, z) > y + 0.75 then
					pl = ray(b, x, y + 0.45, z, x, y - 7, z)
				end
				if not pl or pl.y > 0.35 then
					local flat = b.first
					if not flat then
						b.first = pl
					elseif pl and abs(pl.c - flat.c) < 0.02 and pl.y * flat.y + pl.x * flat.x + pl.z * flat.z > 0.9999 then
						pl = flat -- the same floor: the same piece, then nothing has to be asked twice
					else
						b.even = false
					end
					ground[k] = pl
				end
			elseif k > 20 then
				remember(b, ray(b, px + b.yx * 0.6, py + b.yy * 0.6, pz + b.yz * 0.6, x, y, z))
			elseif k > 15 then
				local i = k - 15
				-- to where the end of it will be in a moment
				local pl = ray(b, px, py, pz, x + b.dx[i] * 1.2 + b.ux[i] * 0.06, y + b.dy[i] * 1.2 + b.uy[i] * 0.06, z + b.dz[i] * 1.2 + b.uz[i] * 0.06)
				if pl and pl.y > 0.5 and level(pl, x, z) > y + 0.3 and pl.py < py - 0.2 and not b.even then
					local h = pl.py - 0.1 -- the limb goes in from above: where is the front of that thing?
					pl = ray(b, px, h, pz, pl.px + b.dx[i] * 0.5, h, pl.pz + b.dz[i] * 0.5)
				elseif pl and pl.y > 0.5 and pl.py > y + 0.3 then
					b.even = false
				end
				remember(b, pl)
			else
				local rx, ry, rz = x - px, y - py, z - pz
				local dx, dz = b.vx + b.wy * rz - b.wz * ry, b.vz + b.wx * ry - b.wy * rx
				local m = (dx * dx + dz * dz) ^ 0.5
				if m > 0.4 then
					remember(b, ray(b, x, y, z, x + dx / m * 2.8, y, z + dz / m * 2.8))
				end
			end
			sx[k], sy[k], sz[k] = x, y, z
		end
	end
	b.turn = n
	-- how far does this front go? Ask where he gets close to a part of it that he has not seen yet
	for _, f in ipairs(fronts) do
		if f.open and b.rays > 0 then
			roof(b, f)
		end
		local off = f.x * px + f.y * py + f.z * pz - f.c
		for k = 5, abs(off) < 4.4 and 11 or 0 do
			if b.rays < 1 then
				break
			end
			local x, y, z
			if k < 10 then
				local i = k - 4
				local a = END[i] - b.sh[i] - 0.45
				x, y, z = px + b.jx[i] + b.dx[i] * a, py + b.jy[i] + b.dy[i] * a, pz + b.jz[i] + b.dz[i] * a
			else
				local a = k == 10 and 0.9 or -0.9
				x, y, z = px + b.yx * a, py + b.yy * a, pz + b.yz * a
			end
			local u = x * f.ux + z * f.uz
			local up = u > f.hi + 0.5
			if (up and (not f.endHi or u < f.endHi - 0.4) or u < f.lo - 0.5 and (not f.endLo or u > f.endLo + 0.4)) and y - 0.6 < f.top then
				local gap = f.x * x + f.y * y + f.z * z - f.c
				if gap < 1.4 and gap > -1.4 then
					y = min(y, f.top - 0.1)
					local a = 0.3 - gap
					x, z = x + f.x * a, z + f.z * a
					local pl = ray(b, x, y, z, x - f.x, y - f.y, z - f.z)
					if pl and abs(pl.c - f.c) < 0.08 and pl.x * f.x + pl.z * f.z > 0.9 then
						if up then
							f.hi = u
							f.to = f.endHi and min(f.endHi, u + 1.6) or u + 1.6
						else
							f.lo = u
							f.from = f.endLo and max(f.endLo, u - 1.6) or u - 1.6
						end
					elseif up then
						f.endHi = u
						f.to = (f.hi + u) / 2
					else
						f.endLo = u
						f.from = (f.lo + u) / 2
					end
				end
			end
		end
	end
	if b.even then
		return
	end
	-- a step between two places: from the low side straight at the high side, just under its top
	local high, low = b.stepHigh, b.stepLow
	for _ = 1, #PAIRS do
		if b.rays < 2 then
			return
		end
		local e = b.stepTurn % #PAIRS + 1
		b.stepTurn = e
		local i, k = PAIRS[e][1], PAIRS[e][2]
		local A, B = ground[i], ground[k]
		if A ~= high[e] or B ~= low[e] then
			high[e], low[e] = A, B
			local ax, az, bx, bz = sx[i], sz[i], sx[k], sz[k]
			if (A or B) and ax < 1e8 and bx < 1e8 then
				local cx, cz = (ax + bx) / 2, (az + bz) / 2
				local d = level(A, cx, cz) - level(B, cx, cz)
				if abs(d) > 0.15 then
					local top = d > 0 and A or B
					if d < 0 then
						ax, az, bx, bz = bx, bz, ax, az
					end
					local y = level(top, ax, az) - 0.08
					remember(b, ray(b, bx, y, bz, ax, y, az))
				end
			end
		end
	end
end


-- ===== animation =====
-- keyed curve { seconds, value, seconds, value ... }, smooth through every key
local function curve(k)
	local t, v, m, n = {}, {}, {}, #k / 2
	for i = 1, n do
		t[i], v[i] = k[i * 2 - 1], k[i * 2]
	end
	for i = 1, n do
		if i == 1 or i == n then
			m[i] = 0
		else
			local da, db = t[i] - t[i - 1], t[i + 1] - t[i]
			m[i] = ((v[i] - v[i - 1]) / da * db + (v[i + 1] - v[i]) / db * da) / (da + db)
		end
	end
	return { t = t, v = v, m = m, n = n }
end
local function at(c, x)
	local t, n = c.t, c.n
	if x <= t[1] then
		return c.v[1]
	elseif x >= t[n] then
		return c.v[n]
	end
	local i = 2
	while x > t[i] do
		i += 1
	end
	local a, d = t[i - 1], t[i] - t[i - 1]
	local u = (x - a) / d
	local w = 1 - u
	local v, m = c.v, c.m
	return v[i - 1] * w * w * (1 + 2 * u) + m[i - 1] * d * u * w * w + v[i] * u * u * (3 - 2 * u) - m[i] * d * u * u * w
end

-- How far a man has tipped over (degrees), seconds after his legs are gone: measured on a real fall (CMU 90_18, feet lost, on the back) and made as fast as this gravity.
-- It gets faster all the time: the seat lands at about 50 degrees, then the back slams, then the head
local TIP = curve({ 0, 0, 0.05, 4, 0.10, 13, 0.15, 25, 0.20, 38, 0.25, 51, 0.30, 66, 0.35, 81, 0.41, 90 })

-- What the bullet does to a man, degrees, seconds after the hit.
-- chest: kick = tips along the shot, curl = bends forward (or arches back), twist = the shoulder that is hit goes back, side = sinks to the side of the wound
-- give = the first knee goes, gap = the other one that much later, step = tries to catch himself (studs), push = speed from the shot, slump = speed the way he falls
-- tip = how fast he tips over (1 = like the real one, less = sinks upright first), kneel = seconds the knees hold him once they hit the ground
-- where he falls: along = with the shot, aside = to the side of the wound, ahead = the way he looks, wild = how much that changes (radians). arms, head = sets below, folds = where the legs lie in the end
local ACT = {
	-- the legs are just gone: sits down hard, back and head come after
	drop = { give = 0.05, gap = 0.04, push = 2.8, slump = 0.4, tip = 0.72, along = 1, aside = 0.25, ahead = 0, rest = 0.65, arms = { "open", "limp", "open" }, head = "whip",
		kick = { 0, 0, 0.035, 10, 0.08, 15, 0.18, 12, 0.32, 4, 0.42, 0 }, curl = { 0, 0, 0.1, 5, 0.25, 11, 0.42, 0 }, twist = { 0, 0, 0.035, 14, 0.09, 25, 0.24, 31 }, side = { 0, 0, 0.06, 4, 0.2, 9, 0.45, 9, 0.6, 0 } },
	-- knocked back: hips first, bent over the wound, one step that does not hold him, sits into nothing and goes over
	stagger = { give = 0.17, gap = 0.05, step = 1.25, push = 5.4, slump = 1.2, tip = 0.74, along = 1, aside = 0.4, ahead = 0, rest = 0.45, arms = { "limp", "clutch", "open" }, head = "whip",
		kick = { 0, 0, 0.035, 11, 0.08, 15, 0.16, 8, 0.28, 0 }, curl = { 0, 0, 0.05, 2, 0.12, 12, 0.22, 22, 0.34, 20, 0.48, 4, 0.6, 0 }, twist = { 0, 0, 0.035, 15, 0.09, 26, 0.22, 32 }, side = { 0, 0, 0.06, 4, 0.2, 9, 0.5, 8, 0.66, 0 } },
	-- the same, but upright: back over his heels, one shoulder first
	heels = { give = 0.13, gap = 0.07, step = 0.8, push = 4.8, slump = 2.2, tip = 0.84, along = 1, aside = 0.6, ahead = 0, rest = 0.42, arms = { "open", "reach" }, head = "whip",
		kick = { 0, 0, 0.035, 11, 0.08, 17, 0.18, 14, 0.3, 5, 0.42, 0 }, curl = { 0, 0, 0.1, 4, 0.25, 9, 0.45, 0 }, twist = { 0, 0, 0.035, 17, 0.09, 31, 0.22, 38 }, side = { 0, 0, 0.06, 5, 0.2, 12, 0.5, 10, 0.66, 0 } },
	-- the wind goes out of him: folds over the wound, knees, over to the side
	fold = { give = 0.08, gap = 0.05, push = 1.9, slump = 1.2, tip = 0.58, kneel = 0.06, along = -0.25, aside = 0.8, ahead = 0.55, rest = 0.8, arms = { "clutch" }, head = "whip",
		kick = { 0, 0, 0.035, 8, 0.08, 8, 0.18, 2, 0.3, 0 }, curl = { 0, 0, 0.04, 4, 0.1, 16, 0.2, 33, 0.32, 42, 0.44, 32, 0.6, 0 }, twist = { 0, 0, 0.04, 9, 0.12, 15, 0.3, 24 }, side = { 0, 0, 0.1, 5, 0.25, 12, 0.5, 0 } },
	-- down on his knees, upright for a blink, then he goes over
	knees = { give = 0.06, gap = 0.02, push = 1.7, slump = 1.7, tip = 0.48, kneel = 0.09, along = -0.3, aside = 0.5, ahead = 0.8, rest = 0.8, arms = { "limp", "clutch" }, head = "whip",
		kick = { 0, 0, 0.035, 10, 0.08, 13, 0.18, 6, 0.32, 0 }, curl = { 0, 0, 0.1, 2, 0.26, 10, 0.42, 14, 0.6, 0 }, twist = { 0, 0, 0.035, 11, 0.1, 18, 0.35, 24 }, side = { 0, 0, 0.1, 3, 0.3, 9, 0.55, 0 } },
	-- hit far out: torn around by the shoulder, falls out of the turn
	spin = { give = 0.14, gap = 0.05, step = 0.8, push = 3.2, slump = 1.2, tip = 0.8, along = 0.85, aside = 0.5, ahead = 0, rest = 0.5, arms = { "open", "trail" }, head = "whip",
		kick = { 0, 0, 0.035, 9, 0.08, 14, 0.18, 15, 0.32, 10, 0.46, 0 }, curl = { 0, 0, 0.1, 4, 0.3, 9, 0.45, 0 }, twist = { 0, 0, 0.035, 20, 0.09, 42, 0.18, 66, 0.3, 88, 0.42, 96 }, side = { 0, 0, 0.1, 5, 0.3, 8, 0.45, 0 } },
	-- low in the body: hips knocked back, folds up around it, hands at the belly, down on knees and face
	belly = { give = 0.10, gap = 0.04, push = 2.6, slump = 0.8, tip = 0.54, kneel = 0.06, along = -0.45, aside = 0.6, ahead = 0.7, rest = 0.8, arms = { "clutch" }, head = "whip",
		kick = { 0, 0, 0.035, 4, 0.1, 0 }, curl = { 0, 0, 0.035, 12, 0.1, 34, 0.2, 52, 0.32, 56, 0.45, 40, 0.62, 0 }, twist = { 0, 0, 0.05, 6, 0.2, 14, 0.4, 20 }, side = { 0, 0, 0.12, 5, 0.3, 12, 0.55, 0 } },
	-- from behind: the chest is thrown forward, the head stays behind, knees, on his face
	face = { give = 0.07, gap = 0.04, push = 3.8, slump = 0.5, tip = 0.68, kneel = 0.03, along = 1, aside = 0.2, ahead = 0, rest = 0.65, wild = 0.45, arms = { "trail" }, head = "jerk",
		kick = { 0, 0, 0.035, 8, 0.08, 11, 0.2, 7, 0.36, 0 }, curl = { 0, 0, 0.035, -14, 0.1, -20, 0.2, -10, 0.34, 0 }, twist = { 0, 0, 0.035, 11, 0.1, 20, 0.3, 24 }, side = { 0, 0, 0.1, 4, 0.3, 8, 0.45, 0 } },
	faceStep = { give = 0.16, gap = 0.04, step = 1.0, push = 4.6, slump = 0.8, tip = 0.8, along = 1, aside = 0.35, ahead = 0, rest = 0.45, wild = 0.45, arms = { "trail", "open" }, head = "jerk",
		kick = { 0, 0, 0.035, 9, 0.08, 15, 0.2, 18, 0.32, 14, 0.44, 5, 0.54, 0 }, curl = { 0, 0, 0.035, -14, 0.1, -20, 0.22, -8, 0.36, 0 }, twist = { 0, 0, 0.035, 13, 0.1, 25, 0.3, 30 }, side = { 0, 0, 0.1, 4, 0.3, 9, 0.48, 0 } },
	-- from behind: the knees first, he hangs there upright for a blink, then over one side on his face
	faceKnees = { give = 0.05, gap = 0.03, push = 3.2, slump = 1.4, tip = 0.46, kneel = 0.13, along = 0.7, aside = 0.8, ahead = 0, wild = 0.3, rest = 0.7, arms = { "trail", "limp" }, head = "jerk",
		kick = { 0, 0, 0.035, 7, 0.08, 10, 0.2, 5, 0.34, 0 }, curl = { 0, 0, 0.035, -13, 0.1, -18, 0.22, -12, 0.4, -2, 0.55, 0 }, twist = { 0, 0, 0.035, 10, 0.1, 17, 0.3, 22 }, side = { 0, 0, 0.1, 4, 0.3, 11, 0.5, 9, 0.68, 0 } },
	-- in the side: folds around it, away from the shot, down over the outer leg
	ribs = { give = 0.10, gap = 0.06, step = 0.55, push = 3.0, slump = 0.8, tip = 0.74, along = 1, aside = 0, ahead = 0.25, rest = 0.6, arms = { "clutch", "reach" }, head = "temple",
		kick = { 0, 0, 0.035, -7, 0.09, 2, 0.18, 9, 0.36, 0 }, curl = { 0, 0, 0.06, 8, 0.2, 18, 0.45, 0 }, twist = { 0, 0, 0.05, 8, 0.2, 16, 0.4, 20 }, side = { 0, 0, 0.3, 0 } },
	-- the leg is shot away under him
	leg = { give = 0, gap = 0.15, push = 1.0, slump = 3.0, tip = 0.62, along = 0.35, aside = 1, ahead = 0.2, rest = 0.65, wild = 0.5, arms = { "reach" }, head = "whip",
		kick = { 0, 0, 0.04, -4, 0.12, -7, 0.3, 0 }, curl = { 0, 0, 0.05, 9, 0.16, 20, 0.32, 16, 0.5, 0 }, twist = { 0, 0, 0.08, 9, 0.25, 18 }, side = { 0, 0, 0.04, 7, 0.12, 17, 0.25, 20, 0.45, 0 } },
	-- the same, but the other leg throws him over on his back
	legBack = { give = 0, gap = 0.13, push = 2.0, slump = 2.2, tip = 0.74, along = 1, aside = 0.45, ahead = 0, rest = 0.6, wild = 0.35, arms = { "reach", "open" }, head = "whip",
		kick = { 0, 0, 0.04, -3, 0.12, -2, 0.3, 0 }, curl = { 0, 0, 0.05, 8, 0.16, 15, 0.34, 8, 0.5, 0 }, twist = { 0, 0, 0.08, 6, 0.25, 12 }, side = { 0, 0, 0.04, 6, 0.12, 15, 0.26, 17, 0.45, 6, 0.6, 0 } },
	-- or that knee goes down first, he reaches for the ground and folds over it
	legKnee = { give = 0, gap = 0.08, push = 0.8, slump = 1.6, tip = 0.54, kneel = 0.07, along = -0.25, aside = 0.6, ahead = 0.9, rest = 0.7, wild = 0.4, arms = { "reach", "limp" }, head = "whip",
		kick = { 0, 0, 0.04, -4, 0.12, -6, 0.3, 0 }, curl = { 0, 0, 0.05, 10, 0.16, 24, 0.3, 28, 0.46, 14, 0.6, 0 }, twist = { 0, 0, 0.08, 8, 0.25, 15 }, side = { 0, 0, 0.04, 7, 0.12, 15, 0.26, 15, 0.45, 5, 0.6, 0 } },
	-- strings cut: nothing holds anything any more, he drops where he stands
	cut = { give = 0.015, gap = 0.03, push = 1.5, slump = 0.5, tip = 0.72, along = 1, aside = 0.3, ahead = 0, arms = { "limp" }, head = "front", rest = 0.38, limp = true,
		kick = { 0, 0, 0.04, 6, 0.12, 8, 0.3, 0 }, curl = { 0, 0, 0.1, 6, 0.24, 14, 0.42, 0 }, twist = { 0, 0, 0.08, 8, 0.3, 16 }, side = { 0, 0, 0.1, 6, 0.24, 9, 0.42, 0 } },
	-- the same, but the knees go forward: he folds up over them
	cutKnees = { give = 0.015, gap = 0.02, push = 1.0, slump = 1.2, tip = 0.57, along = -0.2, aside = 0.65, ahead = 0.8, arms = { "limp" }, head = "front", rest = 0.45, limp = true,
		kick = { 0, 0, 0.04, 6, 0.12, 7, 0.25, 0 }, curl = { 0, 0, 0.1, 8, 0.24, 24, 0.4, 16, 0.55, 0 }, twist = { 0, 0, 0.08, 7, 0.3, 14 }, side = { 0, 0, 0.1, 5, 0.26, 10, 0.5, 0 } },
	-- close shotgun: off his feet
	thrown = { give = 0, gap = 0, push = 8.6, up = 3.4, slump = 0, tip = 0.95, along = 1, aside = 0.12, ahead = 0, rest = 0, arms = { "open", "fly" }, head = "whip", flies = true,
		kick = { 0, 0, 0.035, 13, 0.08, 17, 0.2, 8, 0.32, 0 }, curl = { 0, 0, 0.04, 8, 0.12, 20, 0.26, 14, 0.4, 0 }, twist = { 0, 0, 0.05, 12, 0.15, 20, 0.35, 24 }, side = { 0, 0, 0.2, 5, 0.4, 0 } },
	-- shot on the run: the legs tangle, he goes down over them and slides
	run = { give = 0.02, gap = 0.05, push = 1.4, slump = 0, tip = 0.72, along = 0, aside = 0.2, ahead = 0, arms = { "reach", "limp" }, head = "whip", rest = 0.35, runs = true,
		kick = { 0, 0, 0.035, 6, 0.09, 8, 0.25, 0 }, curl = { 0, 0, 0.06, 5, 0.18, 12, 0.36, 0 }, twist = { 0, 0, 0.04, 15, 0.14, 34, 0.35, 48 }, side = { 0, 0, 0.12, 6, 0.3, 8, 0.45, 0 } },
	-- one shoulder is stopped, the rest runs on: he turns over it and lands on his back
	runTurn = { give = 0.06, gap = 0.06, push = 2.2, slump = 0, tip = 0.80, along = 0, aside = 0.35, ahead = 0, arms = { "open", "reach" }, head = "whip", rest = 0.3, runs = true,
		kick = { 0, 0, 0.035, 9, 0.09, 13, 0.25, 5, 0.4, 0 }, curl = { 0, 0, 0.08, 4, 0.2, 8, 0.36, 0 }, twist = { 0, 0, 0.04, 24, 0.14, 66, 0.26, 108, 0.4, 134 }, side = { 0, 0, 0.12, 5, 0.3, 7, 0.45, 0 } },
	-- on his knees first, slides on them, then on his face
	runKnees = { give = 0.02, gap = 0.02, push = 1.6, slump = 0, tip = 0.56, kneel = 0.10, along = 0, aside = 0.25, ahead = 0, arms = { "limp", "clutch", "reach" }, head = "whip", rest = 0.35, runs = true,
		kick = { 0, 0, 0.035, 8, 0.09, 11, 0.22, 6, 0.38, 0 }, curl = { 0, 0, 0.1, 2, 0.28, 12, 0.46, 0 }, twist = { 0, 0, 0.04, 12, 0.14, 26, 0.35, 34 }, side = { 0, 0, 0.12, 5, 0.3, 9, 0.5, 0 } },
	-- he was down behind cover already: only the body goes over. To the side ...
	low = { give = 0, gap = 0, push = 2.2, slump = 0.8, tip = 0.9, along = 0.75, aside = 0.85, ahead = 0, arms = { "open", "limp" }, head = "whip", low = true,
		kick = { 0, 0, 0.035, 12, 0.09, 19, 0.2, 14, 0.4, 0 }, curl = { 0, 0, 0.1, 5, 0.25, 9, 0.45, 0 }, twist = { 0, 0, 0.035, 12, 0.1, 21, 0.3, 26 }, side = { 0, 0, 0.08, 5, 0.25, 9, 0.45, 0 } },
	-- ... straight back, sits for a blink ...
	lowBack = { give = 0, gap = 0, push = 3.0, slump = 1.4, tip = 0.92, along = 1, aside = 0.1, ahead = 0, arms = { "limp", "open" }, head = "whip", low = true,
		kick = { 0, 0, 0.035, 13, 0.09, 20, 0.2, 15, 0.4, 0 }, curl = { 0, 0, 0.1, 6, 0.22, 14, 0.4, 6, 0.5, 0 }, twist = { 0, 0, 0.035, 11, 0.1, 18, 0.3, 22 }, side = { 0, 0, 0.08, 4, 0.25, 7, 0.5, 6, 0.65, 0 } },
	-- ... or he folds up where he kneels
	lowFold = { give = 0, gap = 0, push = 1.0, slump = 0.8, tip = 0.76, along = -0.2, aside = 0.9, ahead = 0.45, arms = { "clutch", "limp" }, head = "whip", low = true,
		kick = { 0, 0, 0.035, 10, 0.09, 12, 0.2, 5, 0.35, 0 }, curl = { 0, 0, 0.05, 3, 0.14, 18, 0.28, 32, 0.42, 20, 0.58, 0 }, twist = { 0, 0, 0.035, 9, 0.1, 15, 0.3, 20 }, side = { 0, 0, 0.08, 4, 0.25, 11, 0.5, 0 } },
}
-- arms: a = side of the wound, b = the other one, F = forward, O = out. They let go of the gun, then they hang on him: nobody dies with his hands in the air
local ARMS = {
	open = { aF = { 0, 60, 0.05, 56, 0.14, 36, 0.28, 12, 0.5, 20 }, aO = { 0, 8, 0.07, 24, 0.18, 34, 0.32, 26, 0.5, 30 }, bF = { 0, 60, 0.07, 62, 0.2, 44, 0.34, 24, 0.5, 26 }, bO = { 0, -4, 0.12, 8, 0.28, 15, 0.5, 22 } },
	clutch = { aF = { 0, 60, 0.07, 57, 0.18, 46, 0.34, 40, 0.6, 36 }, aO = { 0, 0, 0.12, -10, 0.24, -16, 0.44, -10, 0.6, 2 }, bF = { 0, 60, 0.09, 55, 0.22, 49, 0.38, 44, 0.6, 40 }, bO = { 0, 0, 0.14, -8, 0.26, -14, 0.46, -6, 0.6, 6 } },
	trail = { aF = { 0, 60, 0.06, 40, 0.16, 4, 0.28, -16, 0.42, 14, 0.6, 46 }, aO = { 0, 6, 0.1, 32, 0.22, 42, 0.45, 38 }, bF = { 0, 60, 0.08, 56, 0.2, 36, 0.32, 18, 0.46, 26, 0.65, 54 }, bO = { 0, -4, 0.14, 4, 0.28, 13, 0.5, 24 } },
	limp = { aF = { 0, 60, 0.1, 50, 0.2, 30, 0.34, 8, 0.5, 10 }, aO = { 0, 6, 0.15, 14, 0.4, 24 }, bF = { 0, 60, 0.12, 48, 0.24, 26, 0.38, 4, 0.55, 8 }, bO = { 0, 0, 0.15, 10, 0.4, 18 } },
	reach = { aF = { 0, 60, 0.08, 50, 0.2, 38, 0.45, 46 }, aO = { 0, 6, 0.1, 26, 0.22, 46, 0.45, 50 }, bF = { 0, 60, 0.1, 60, 0.25, 42, 0.5, 40 }, bO = { 0, 0, 0.12, 18, 0.3, 36, 0.6, 32 } },
	fly = { aF = { 0, 60, 0.05, 82, 0.16, 86, 0.36, 66 }, aO = { 0, 6, 0.1, 22, 0.3, 36 }, bF = { 0, 60, 0.06, 80, 0.18, 76, 0.4, 54 }, bO = { 0, -4, 0.1, 12, 0.3, 28 } },
}
-- head against the chest: nod = down, turn and tilt = to the side of the wound. It is heavy: it stays behind first and comes down last
local HEAD = {
	whip = { nod = { 0, 0, 0.035, 20, 0.09, 24, 0.18, 8, 0.3, 20, 0.4, 26, 0.54, -4 }, turn = { 0, 0, 0.1, -10, 0.4, 12 }, tilt = { 0, 0, 0.2, 9, 0.5, 13 } },
	jerk = { nod = { 0, 0, 0.035, -26, 0.1, -34, 0.22, -14, 0.36, 8, 0.5, -6 }, turn = { 0, 0, 0.2, 10, 0.5, 30 }, tilt = { 0, 0, 0.3, 10 } },
	front = { nod = { 0, 0, 0.033, -46, 0.09, -38, 0.2, -6, 0.32, 24, 0.5, 0 }, turn = { 0, 0, 0.05, 10, 0.3, 22 }, tilt = { 0, 0, 0.05, 10, 0.3, 22 } },
	rear = { nod = { 0, 0, 0.033, 48, 0.1, 44, 0.25, 28, 0.42, 6 }, turn = { 0, 0, 0.05, 8, 0.3, 34 }, tilt = { 0, 0, 0.05, 8, 0.3, 16 } },
	temple = { nod = { 0, 0, 0.04, 6, 0.25, 20, 0.5, 4 }, turn = { 0, 0, 0.05, -16, 0.3, -22 }, tilt = { 0, 0, 0.033, -40, 0.1, -34, 0.28, -12 } },
}
for _, set in ipairs({ ACT, ARMS, HEAD }) do
	for _, e in pairs(set) do
		for k, v in pairs(e) do
			if type(v) == "table" and k ~= "arms" then
				e[k] = curve(v)
			end
		end
	end
end

-- how he lies in the end, degrees: arms { side of the wound, other } 0 = along the body .. 180 = over the head, under = that arm is under him.
-- legs { ... } 0 = straight on, more = out, less = across: mostly both to one side, bent at the hips. The head is turned to that side.
-- Never both arms straight out and the legs wide: that looks like a doll
local LIE = {
	arms = { { 14, 82 }, { 74, 16 }, { 24, 42 }, { 10, 28 }, { 36, 12 }, { 18, 112 }, { 118, 22 }, { 16, 136 }, { 140, 20 }, { 30, 62 }, { 12, 50, under = 1 }, { 56, 10, under = 2 }, { 20, 98, under = 1 }, { 110, 24, under = 2 }, { 20, 34, under = 1 } },
	legs = { { 30, -24 }, { -22, 30 }, { 18, -10 }, { -10, 20 }, { 38, -16 }, { 14, -4 }, { 2, 10 }, { 42, -30 }, { -28, 40 }, { 26, 4 }, { 4, 30 }, { 16, 12 }, { 36, 6 } },
	up = { 8, -80, 78, -10, 40, -44 },
	down = { 80, -80, 66, -70 },
}

local function toDir(s, f, o) -- arm or leg: s = 1 right, -1 left, degrees forward and out. Gives right, up, back
	f, o = rad(f), rad(o)
	return s * sin(o), -cos(f) * cos(o), -sin(f) * cos(o)
end

local function over(b, k) -- how high one of the four long edges of the chest is over its ground
	local pl = b.ground[k]
	if not pl then
		return 9
	end
	local a, c = k % 2 == 1 and 1 or -1, k < 3 and 1 or -1
	return pl.x * (b.px + b.xx * a + b.yx * c) + pl.y * (b.py + b.xy * a + b.yy * c) + pl.z * (b.pz + b.xz * a + b.yz * c) - pl.c - 0.5 * abs(pl.x * b.zx + pl.y * b.zy + pl.z * b.zz)
end
-- where the muscles pull in this frame
local function act(b, dt)
	local t, s, A = b.t, b.side, b.act
	local soft = smooth((t - b.hold) / (b.limp - b.hold)) -- 0 = still has himself under control, 1 = nothing left
	local pull, gain, react, lift, grip, tx, ty, tz, mode = b.pull, b.gain, b.react, b.lift, b.grip, b.tx, b.ty, b.tz, b.mode
	local xx, xy, xz, yx, yy, yz, zx, zy, zz = b.xx, b.xy, b.xz, b.yx, b.yy, b.yz, b.zx, b.zy, b.zz

	-- the joints go from where they were (arms at the gun, hips turned under the chest) to their own place
	if t - dt < 0.3 then
		local arm, leg = 1 - smooth(t / 0.24), 1 - smooth(t / 0.3)
		for i = 1, 5 do
			local k = (i == 3 or i == 4) and leg or arm
			b.lx[i], b.ly[i], b.lz[i] = JX[i] + b.ox[i] * k, JY[i] + b.oy[i] * k, b.oz[i] * k
		end
	end

	-- the knees hit the ground: they hold him for a blink
	local low = min(b.high[3], b.high[4])
	if A.kneel and not b.knelt and mode[3] == 3 and mode[4] == 3 and low < 1.15 then
		b.knelt = t
	end
	local kneels = b.knelt and t < b.knelt + A.kneel * b.slow
	if t > b.give - 0.03 then
		b.clock += dt * b.tip * (kneels and 0.45 or 1)
	end
	local clock = b.clock

	local function aim(i, x, y, z) -- a direction seen from the chest
		tx[i], ty[i], tz[i] = xx * x + yx * y + zx * z, xy * x + yy * y + zy * z, xz * x + yz * y + zz * z
	end
	b.turnPull = 0
	if b.slide then -- the wall (a crate) ends right beside him: he tips over around the corner instead
		local f = b.slide
		local u = b.px * f.ux + b.pz * f.uz
		if f.endHi and f.endHi - u < 0.6 or f.endLo and u - f.endLo < 0.6 then
			b.slide = false
		end
	end
	if soft < 1 then
		local ahead = (t + 0.02) * b.pace
		local amp, more = b.amp, smooth(t / 0.3)
		local kick, curl, twist, side = at(A.kick, ahead) * amp[1], at(A.curl, ahead) * amp[2], at(A.twist, ahead) * amp[3], at(A.side, ahead) * amp[4]
		-- nobody bends over backwards on straight legs: he tips as far as his hips have come down
		local sunk = max(0, min(1, (b.stood - low) / max(0.3, b.stood - 0.5)))
		local lean = min(at(TIP, clock + 0.015), b.act.low and 90 or 14 + 80 * sunk ^ 0.5)
		if b.slide then -- his back finds the wall: he goes down along it instead of over
			lean, kick, side, curl, twist = min(lean, 14), min(kick, 8), side * 0.4, 0, twist * 0.4
		end
		-- turned around his own axis: by the shot, and until he lies flat the way he falls
		local tw = rad(twist) * b.spin + b.square * smooth(clock / 0.3)
		local c, d = cos(tw), sin(tw)
		local fx, fz = b.fx * c + b.fz * d, b.fz * c - b.fx * d -- where the chest looks then
		-- tipped over: x z = where his head goes
		local le, ki, si, cu = rad(lean), rad(kick), rad(side) * s, rad(curl)
		local x, z = ki * b.wayX + le * b.overX - si * fz + cu * fx, ki * b.wayZ + le * b.overZ + si * fx + cu * fz
		x, z = z, -x -- the axis he tips around
		local a = (x * x + z * z) ^ 0.5
		if a > 1.6 then
			x, z, a = x * 1.6 / a, z * 1.6 / a, 1.6
		end
		c, d = cos(a / 2), a > 1e-4 and sin(a / 2) / a or 0.5
		x, z = x * d, z * d
		local e, f = cos(tw / 2), sin(tw / 2)
		-- tilt * twist * how he stood
		local qw, qx, qy, qz = c * e, x * e - z * f, c * f, z * e + x * f
		local aw, ax, ay, az = b.sw, b.sxq, b.syq, b.szq
		qw, qx, qy, qz = qw * aw - qx * ax - qy * ay - qz * az, qw * ax + qx * aw + qy * az - qz * ay, qw * ay - qx * az + qy * aw + qz * ax, qw * az + qx * ay - qy * ax + qz * aw
		-- the way from now to there
		aw, ax, ay, az = b.qw, -b.qx, -b.qy, -b.qz
		qw, qx, qy, qz = qw * aw - qx * ax - qy * ay - qz * az, qw * ax + qx * aw + qy * az - qz * ay, qw * ay - qx * az + qy * aw + qz * ax, qw * az + qx * ay - qy * ax + qz * aw
		if qw < 0 then
			qw, qx, qy, qz = -qw, -qx, -qy, -qz
		end
		local m = (qx * qx + qy * qy + qz * qz) ^ 0.5
		local g = m > 1e-5 and 2 * atan2(m, qw) / m * (1 - exp(-34 * dt)) / dt or 0
		if t < b.hold then
			b.gx, b.gy, b.gz = qx * g, qy * g, qz * g
			-- the shot is hard, then the muscles lead him, and once the ground has him they hardly count
			b.turnPull = t < 0.05 and 1100 or (520 - 340 * smooth(clock / 0.12)) * (b.touch and 0.4 or 1)
		end

		-- head and arms: thrown by the shot, then they only follow
		local H, R = b.headSet, b.armSet
		local free = smooth(clock / 0.1)
		local n, l = rad(at(H.nod, ahead) * amp[5] + b.more[1] * more), rad(at(H.tilt, ahead) * amp[6] + b.more[2] * more) * s
		aim(5, sin(l), cos(l) * cos(n), -sin(n))
		pull[5], gain[5], react[5] = (480 - 330 * free) * (1 - soft) + 14, 28 - 8 * free, 1
		-- the head turns onto a cheek while he drops, not when he already lies on it
		local to = b.faces < 0 and b.lieUp or b.lieDown
		local turn = at(H.turn, ahead) + b.more[3] * more
		b.face = -rad(turn + (to - turn) * smooth(b.faces < 0 and (b.down - 0.02) / 0.22 or (clock - 0.12) / 0.2)) * s
		local k = smooth((clock - 0.12) / 0.2)
		for i = 1, 2 do
			local o = i == 1 and 1 or -1
			local near = o == s
			local F, O = at(near and R.aF or R.bF, ahead) * amp[near and 7 or 8] + b.more[near and 4 or 5] * more, at(near and R.aO or R.bO, ahead) + b.more[near and 6 or 7] * more
			local lie, fwd = b.lie[i] * (1 - max(0, o * xy)), 4 -- on his side an arm that goes out would point to the sky
			if b.slide then -- they drop beside his hips and stay there
				lie, fwd = 0.6 * b.lie[i], 8 + 1.5 * b.lie[i]
			elseif b.under == i then -- this one comes under him
				lie, fwd = -26, b.faces < 0 and -44 or 44
			end
			aim(i, toDir(o, F + (fwd - F) * k, O + (lie - O) * k))
			pull[i], gain[i], react[i] = (t < 0.03 and 150 or 330 - 220 * free) * (1 - soft) + 14, i == 1 and 19 or 17, 1
		end
	end
	local weak = 1 - smooth((b.down - 0.3) / 0.3) -- once he lies he stays as he is
	-- a dead back holds nobody upright, and nobody lies on the edge of his side: from here he goes over the shortest way until he lies
	if t > b.hold then
		local sits = b.slide and b.atWall and yy > 0.5 -- he stays sitting at the wall
		b.sat = sits
		if weak > 0 and t - b.calm < 1.7 and zy * b.faces < 0.85 and not sits then
			local way = b.faces
			-- his long axis goes flat, away from his legs
			local x, z = yx + b.overX * 0.25 - (b.dx[3] + b.dx[4]) * 0.2, yz + b.overZ * 0.25 - (b.dz[3] + b.dz[4]) * 0.2
			local m = 1 / max(0.01, (x * x + z * z) ^ 0.5)
			x, z = x * m, z * m
			-- the turn that brings his up to x z, his back to the sky (or the ground), his right to where it then has to be
			local ax, ay, az = yy * z - zz * way, yz * x - yx * z, zx * way - yy * x
			local rx, rz = -z * way, x * way
			ax, ay, az = ax + xy * rz, ay + xz * rx - xx * rz, az - xy * rx
			m = (ax * ax + ay * ay + az * az) ^ 0.5
			if m > 0.02 then
				ax, ay, az = ax / m, ay / m, az / m
				local more = min(3.5 + 5 * (1 - yy * yy) ^ 0.5, m * 9) - b.wx * ax - b.wy * ay - b.wz * az
				if more > 0 then
					b.gx, b.gy, b.gz, b.turnPull = b.wx + ax * more, b.wy + ay * more, b.wz + az * more, 200 * weak
				end
			end
		end
	end

	-- his way over the ground: the shot pushes him back over his boots, then he sinks the way he falls
	b.goPull = 0
	if t < b.give + 0.03 and not b.flies then
		local go, keep = b.push * (1 - 0.45 * smooth(t / 0.2)), 1 - 0.3 * smooth(t / 0.25)
		b.goX, b.goZ, b.goPull = b.runX * keep + b.wayX * go, b.runZ * keep + b.wayZ * go, 130
	elseif mode[3] < 4 or mode[4] < 4 then
		local v = b.slump - b.vx * b.overX - b.vz * b.overZ
		if v > 0 then
			b.goX, b.goZ, b.goPull = b.vx + b.overX * v, b.vz + b.overZ * v, 28
		elseif b.act.runs then -- the boots drag behind him
			b.goX, b.goZ, b.goPull = 0, 0, 14
		end
	end
	if b.slide and not b.atWall and t < 0.6 then -- his back finds the wall
		b.goX, b.goZ, b.goPull = b.wallX * 5, b.wallZ * 5, 80
	end

	-- turned hard on his feet: the boots turn with him, or his legs would be wrung like a cloth
	if mode[3] < 4 and mode[4] < 4 then
		local yaw = atan2(b.fz * -zx - b.fx * -zz, b.fx * -zx + b.fz * -zz)
		local want = yaw > 0.55 and yaw - 0.55 or yaw < -0.55 and yaw + 0.55 or 0
		local d = max(-16 * dt, min(16 * dt, want - b.feet))
		if d ~= 0 and yy > 0.3 then
			b.feet += d
			local x, z, c, n = (b.bx[3] + b.bx[4]) / 2, (b.bz[3] + b.bz[4]) / 2, cos(d), sin(d)
			for i = 3, 4 do
				local u, v = b.bx[i] - x, b.bz[i] - z
				if mode[i] ~= 2 then
					b.bx[i], b.bz[i] = x + u * c + v * n, z + v * c - u * n
				end
			end
		end
	end
	-- legs
	for i = 3, 4 do
		local m = mode[i]
		b.prop[i] = 0
		if m < 4 then
			local going = t - b.goes[i]
			local u = m == 2 and (t - b.stepAt) / b.stepLong or 0
			if m == 2 and u > 0 then -- the step
				local k = smooth(min(1, u))
				local c = 0.2 * sin(3.1416 * k)
				b.bx[i], b.by[i], b.bz[i] = b.fromX + (b.stepX - b.fromX) * k + b.outX[i] * c, b.fromY + (b.stepY - b.fromY) * k, b.fromZ + (b.stepZ - b.fromZ) * k + b.outZ[i] * c
				b.air[i] = 0.34 * sin(3.1416 * min(1, u))
				if u >= 1 then
					m = 1
				end
			else
				local a, to = b.air[i], b.hung[i] * (1 - smooth(t / 0.13)) -- a boot that was in the air comes down
				b.air[i] = a > to and max(to, a - 7 * dt) or min(to, a + 12 * dt)
			end
			if m < 3 and (going >= 0 or b.sh[i] > 0.95) then
				m = 3
			end
			-- what it still carries: all, a little, nothing
			local other = 7 - i
			local alone = mode[other] == 2 or mode[other] > 3 or b.air[other] > 0.1
			local k = b.air[i] > 0.1 and 0 or (alone and 0.92 or 0.56)
			if going > 0 then -- the knee buckles: slowly at first, then nothing holds it any more
				local r = b.rest * (1 - 0.88 * smooth((going - 0.06) / 0.26))
				k *= r + (1 - r) * (1 - smooth(going / 0.06))
			end
			if kneels then
				k = 1.7
			end
			b.prop[i] = 0.78 * G * k
			b.quick[i] = (b.act.low and 10 or 15) * smooth((going + 0.03) / 0.12)
			local high = b.high[i]
			if m == 3 and (high < 0.75 and (clock > 0.1 or b.act.low and t > 0.18) and (b.on[i] > 0.9 or going > 0.5) or high > 2.35 or b.down > 0.16 or going > 1) then
				m = 4 -- the knee is on the ground, or nothing is under him: from here it is dead weight. (A boot that is still under him slides out first)
			end
			mode[i] = m
			pull[i] = 0
		end
	end
	-- legs only go far back while he is on his knees
	local back = rad(26 + (b.kneels and 80 or 10) * max(0, yy))
	b.backC, b.backS = cos(back), sin(back)

	-- on the ground
	if b.touch and t > b.give then
		if not b.landed and (abs(zy) > 0.45 or b.carried > 0.5) then
			b.landed = t
			-- his seat is down: the boots bounce up a little and fall back
			for i = 3, 4 do
				b.uy[i] += (b.faces < 0 and 0.42 or 0.2) * min(10, b.fast) * (0.6 + 0.4 * abs(b.dx[i]))
			end
		end
		b.down += (abs(zy) > 0.7 or b.most < 1.5) and dt or t > b.limp and dt * 0.5 or 0
	end
	if b.carried > 0.3 then
		b.lands = t
	elseif t - b.lands > 0.12 and mode[3] > 3 and mode[4] > 3 then -- in the air (again): everything starts anew when he lands
		b.calm, b.down = t, 0
	end
	local down = b.down
	local lies = down > 0.03
	if soft >= 1 or lies then
		local up = zy < -0.5 or zy < 0.5 and b.faces < 0
		local tone = b.shot and 0 or 1 - smooth((down - 0.05) / 0.4)
		local hold = 0.9 + 0.5 * smooth((down - 0.1) / 0.25) -- first he slides a little, then clothes and ground hold him
		hold = b.sat and 1.4 or hold
		grip[5], grip[6] = hold, hold
		for i = 1, 4 do
			if i < 3 or mode[i] == 4 then
				local o = i % 2 == 1 and 1 or -1
				if b.sat then
					aim(i, toDir(o, i < 3 and 8 + 1.5 * b.lie[i] or 80, i < 3 and 0.6 * b.lie[i] or 10 + 0.4 * b.lie[i]))
				elseif b.under == i then
					aim(i, toDir(o, up and -44 or 44, -26))
				else
					aim(i, toDir(o, 4, b.lie[i] * (i < 3 and 1 - max(0, o * xy) or 1)))
				end
				-- the muscles are dead: this only leads the limb sideways while it drops, it does not carry it. One that still points up has to come down
				local k = b.dy[i] > 0.2 and not b.sat and 1 or tone
				if b.low[i] and not b.sat then -- it lies on the ground already: a dead arm does not sweep around there by itself
					k *= smooth((tx[i] * b.dx[i] + ty[i] * b.dy[i] + tz[i] * b.dz[i] - 0.45) / 0.45)
				end
				pull[i], gain[i], react[i], lift[i], grip[i] = 14 + 90 * k, 8 * k, 1, 0.12, lies and hold or 0.12
				if b.sat and i < 3 and down < 0.7 then -- the arms slide down the wall beside him
					pull[i], gain[i], grip[i] = 170, 13, 0.15
				end
			end
		end
		if b.sat then -- chin on the chest, a little to one side
			aim(5, 0.25 * s, 0.75, -0.6)
		else
			aim(5, 0, 1, up and 0.1 or -0.15)
		end
		pull[5], gain[5], react[5], lift[5] = 14 + 30 * tone, 5 * tone, 1, 0.2
		b.face = b.sat and -0.2 * s or -rad(up and b.lieUp or b.lieDown) * s
	else
		grip[1], grip[2] = 0.12, 0.12
	end
	-- his own arm under him: that side of the chest lies higher
	local U = b.under
	if U then
		local o = U == 1 and 1 or -1
		local x, z = b.lx[U] + (xx * b.dx[U] + xy * b.dy[U] + xz * b.dz[U]) * 1.4, b.lz[U] + (zx * b.dx[U] + zy * b.dy[U] + zz * b.dz[U]) * 1.4
		local there = o * x < 1.35 and (zy < 0 and z or -z) > 0.32 and abs(zy) > 0.5
		if there or not b.landed or t < b.landed + 0.12 then -- (while he comes down it is on its way there)
			b.bedK = min(b.room, b.bedK + 9 * dt)
		else
			b.bedK = max(0, b.bedK - 5 * dt)
		end
		b.bed[U], b.bed[U + 2], b.bed[3 - U] = 0.78 * b.bedK, 0.62 * b.bedK, 0.16 * b.bedK -- (all in one plane, or he would rock)
	end
	for i = 1, 4 do
		b.loose[i] = b.under == i and b.bedK > 0.3 or weak > 0 and (i < 3 and soft > 0.5 or i > 2 and mode[i] > 3) -- (the arm under him does not carry him, `bed` does)
	end
	-- a dead arm or leg is no post to stand on: it folds at the elbow, at the knee, and turns flat
	for i = 1, 4 do
		b.fold[i] = 0
		local pl = b.ground[4 + i]
		if pl and t > b.give and weak > 0 and b.under ~= i and (i < 3 and soft > 0.5 or mode[i] == 4) and not b.sat then
			local x, y, z = b.dx[i], b.dy[i], b.dz[i]
			local a = -(x * pl.x + y * pl.y + z * pl.z)
			if a > 0.3 then
				local e = END[i] - b.sh[i]
				if pl.x * (b.px + b.jx[i] + x * e) + pl.y * (b.py + b.jy[i] + y * e) + pl.z * (b.pz + b.jz[i] + z * e) - pl.c < 0.7 then
					b.fold[i] = 5 * a * weak
					-- flat, to where the joint lets it go: legs forward (or back), arms out
					local o = i % 2 == 1 and 1 or -1
					local cx, cy, cz
					if i < 3 then
						cx, cy, cz = xx * o * 0.3 + tx[i] * 1.5, xy * o * 0.3 + ty[i] * 1.5, xz * o * 0.3 + tz[i] * 1.5
					else
						local k = x * zx + y * zy + z * zz > 0.1 and 1 or -1
						cx, cy, cz = zx * k - yx + xx * o * 0.2, zy * k - yy + xy * o * 0.2, zz * k - yz + xz * o * 0.2
					end
					x, y, z = x + cx, y + cy, z + cz
					local c = x * pl.x + y * pl.y + z * pl.z
					x, y, z = x - pl.x * c, y - pl.y * c, z - pl.z * c
					local m = 1 / max(0.05, (x * x + y * y + z * z) ^ 0.5)
					tx[i], ty[i], tz[i] = x * m, y * m, z * m
					pull[i], gain[i], react[i], lift[i], grip[i] = (i < 3 and 260 or 320) * a * weak, 12, 1, 1, 0.03
				end
			end
		end
	end
	-- nothing in a dead man can drive him on: over the ground he only gets slower, unless it goes downhill
	if b.landed and not b.over and b.carried > 0.3 then
		local g = b.ground[1] or b.ground[4]
		local v = (b.vx * b.vx + b.vz * b.vz) ^ 0.5
		b.glide = max(1.2, min(b.glide, v + 0.8) + ((g and 60 * max(0, (1 - g.y * g.y) ^ 0.5 - 0.1) or 60) - 3) * dt)
		if v > b.glide then
			local k = b.glide / v
			b.vx, b.vz = b.vx * k, b.vz * k
		end
	else
		b.glide = 99
	end
	if b.slide and not (b.sat == false and t > 1.2) then
		grip[6] = 1.8 -- the seat of his trousers stays where it lands
	end
	-- most of him hangs over an edge: nothing holds him there, he slips off
	local on = 0
	for k = 1, 4 do
		if b.ground[k] and over(b, k) < 1.2 then
			on += 1
		end
	end
	b.over = on < 3 and t > b.give + 0.25 and not b.sat
	b.cap = b.landed and not b.over and 4.5 or 99 -- dead legs do not kick
	local late = smooth((t - b.calm - (b.over and 2 or 1.2)) / 0.4)
	b.drag = 0.2 + 1.5 * smooth(down / 0.12) + 6 * smooth((down - 0.2) / 0.7) + 6 * late
	b.loss = 0.3 + 4 * smooth((down - 0.35) / 0.4) + 6 * late -- what hangs over an edge swings out
	b.stop = 14 * smooth((down - 0.1) / 0.4) + 20 * late
	if b.over and late < 1 then
		b.drag, b.loss, b.stop = 0.2 + 12 * late, 0.3 + 6 * late, 20 * late
		for i = 1, 6 do
			grip[i] = min(grip[i], 0.12)
		end
	end
end
-- ===== the blocks you see =====
local function show(b, dt)
	local px, py, pz = b.px, b.py, b.pz
	local xx, xy, xz, yx, yy, yz = b.xx, b.xy, b.xz, b.yx, b.yy, b.yz
	local parts = b.parts
	parts.torso = CF(px, py, pz, xx, yx, b.zx, xy, yy, b.zy, xz, yz, b.zz)
	for i = 1, 5 do
		local ax, ay, az, x, y, z = b.dx[i], b.dy[i], b.dz[i], b.sx[i], b.sy[i], b.sz[i]
		local k = x * ax + y * ay + z * az
		x, y, z = x - ax * k, y - ay * k, z - az * k
		k = 1 / max(1e-4, (x * x + y * y + z * z) ^ 0.5)
		x, y, z = x * k, y * k, z * k
		local ux, uy, uz = ay * z - az * y, az * x - ax * z, ax * y - ay * x
		-- back to how the limb belongs to the chest
		local o = i == 5 and 1 or -1
		local c = 1 + o * (yx * ax + yy * ay + yz * az)
		local turn, own = 0, 1
		local pl = b.ground[4 + i]
		local p, q, lay = 0, 0, 0
		if pl then -- a block that lies on something belongs to the ground, not to the chest
			local nx, ny, nz = pl.x, pl.y, pl.z
			p, q = nx * x + ny * y + nz * z, nx * ux + ny * uy + nz * uz
			lay = (p * p + q * q) ^ 0.5
			local e = END[i]
			local high = nx * (px + b.jx[i] + ax * e) + ny * (py + b.jy[i] + ay * e) + nz * (pz + b.jz[i] + az * e) - pl.c
			if b.t > b.give then
				own = 1 - lay * max(0, min(1, 1.9 - high))
			end
		end
		if c > 0.25 then
			local a = (xx * ax + xy * ay + xz * az) / c
			local nx, ny, nz = xx - a * (ax + o * yx), xy - a * (ay + o * yy), xz - a * (az + o * yz)
			turn = atan2(nx * ux + ny * uy + nz * uz, nx * x + ny * y + nz * z)
			if i == 5 then
				turn = (turn + b.face + 3.1416) % 6.2832 - 3.1416
				if own < 1 then -- it lies on the back of the head or on a cheek, not on an edge
					local a = atan2(q, p)
					turn = turn * own + (a - floor((a - turn) / 1.5708 + 0.5) * 1.5708) * (1 - own)
				end
				turn *= 1 - exp(-(b.down > 0 and 9 or 18) * dt)
			else
				turn = own * ((turn > 0.5 and turn - 0.5 or turn < -0.5 and turn + 0.5 or 0) * (1 - exp(-10 * dt)) + turn * (1 - exp(-1.5 * dt)))
			end
		end
		-- it tips over until it lies on one of its sides
		local thick = 1
		if lay > 0.05 then
			local a = atan2(q, p)
			if i < 5 then
				turn += (1 - own) * (a - floor(a / 1.5708 + 0.5) * 1.5708) * (1 - exp(-16 * dt))
			end
			a -= turn
			thick = abs(cos(a)) + abs(sin(a))
			if i == 5 then
				thick = max(1, thick - 0.1) -- a head is round, not a box
			end
		end
		b.roll[i] = thick
		if turn ~= 0 then
			c, k = cos(turn), sin(turn)
			x, y, z = x * c + ux * k, y * c + uy * k, z * c + uz * k
			ux, uy, uz = ay * z - az * y, az * x - ax * z, ax * y - ay * x
		end
		b.sx[i], b.sy[i], b.sz[i] = x, y, z
		c = MID[i] - b.sh[i]
		local mx, my, mz = px + b.jx[i] + ax * c, py + b.jy[i] + ay * c, pz + b.jz[i] + az * c
		if i == 5 then -- right, up, back
			parts.head = CF(mx, my, mz, x, ax, -ux, y, ay, -uy, z, az, -uz)
		else
			parts[KEY[i]] = CF(mx, my, mz, x, -ax, ux, y, -ay, uy, z, -az, uz)
		end
	end
end


-- ===== start =====
local function flat(x, z)
	local m = (x * x + z * z) ^ 0.5
	if m < 1e-3 then
		return 0, -1, 0
	end
	return x / m, z / m, m
end
local function turned(x, z, a) -- turned by a around up
	local c, s = cos(a), sin(a)
	return x * c + z * s, z * c - x * s
end
local function between(x, z, u, v) -- the turn around up that brings x z to u v
	return atan2(z * u - x * v, x * u + z * v)
end
local LIMB = { head = 5, ra = 1, la = 2, rl = 3, ll = 4 }
function Fall.new(parts, vel, hit, world, seed)
	local r = (floor(seed or 1) * 48271 + 11) % 2147483647
	local function dice()
		r = r * 16807 % 2147483647
		return r / 2147483647
	end
	for _ = 1, 4 do
		dice()
	end
	local function about(x) -- between -x and x
		return (dice() * 2 - 1) * x
	end
	local b = setmetatable({ parts = {}, world = world, t = 0, down = 0, quiet = 0, still = false, turn = 0, beat = 0, touch = false, most = 9, even = true, first = false, landed = false,
		memAt = table.create(360, -1), mem = table.create(360, 0), memV = table.create(360, 0), amp = {}, more = {},
		ground = {}, seenX = {}, seenY = {}, seenZ = {}, ex = {}, ey = {}, ez = {}, ux = {}, uy = {}, uz = {}, dx = {}, dy = {}, dz = {}, sh = { 0, 0, 0, 0, 0 }, len = { LEN[1], LEN[2], LEN[3], LEN[4], LEN[5] },
		sx = {}, sy = {}, sz = {}, jx = {}, jy = {}, jz = {}, lx = {}, ly = {}, lz = {}, ox = {}, oy = {}, oz = {}, al = {}, roll = { 1, 1, 1, 1, 1 },
		tx = {}, ty = {}, tz = {}, pull = { 0, 0, 0, 0, 0 }, gain = { 0, 0, 0, 0, 0 }, react = { 1, 1, 1, 1, 1 }, lift = { 1, 1, 1, 1, 1 }, low = {}, block = {}, loose = {}, grip = { 0.12, 0.12, 0.3, 0.3, 0.5, 0.9 },
		mode = { 4, 4, 1, 1, 4 }, prop = { 0, 0, 0, 0 }, bx = {}, by = {}, bz = {}, air = {}, hung = {}, level = {}, aimX = {}, aimZ = {}, outX = {}, outZ = {}, high = {}, on = { 9, 9, 9, 9 }, quick = { 0, 0, 15, 15 }, goes = {}, bed = { 0, 0, 0, 0 }, bedK = 0,
		turnPull = 0, goPull = 0, gx = 0, gy = 0, gz = 0, goX = 0, goZ = 0, drag = 0.2, loss = 0.3, stop = 0, backC = 1, backS = 0, face = 0, faces = 0, lie = {}, fronts = {}, stepHigh = {}, stepLow = {}, stepTurn = 0, rays = 0, was = {}, calm = 0, lands = 0, carried = 1, fresh = false, atWall = false, sat = false, slide = false, wallX = 0, wallZ = 0, shot = false, knelt = false, under = false, clock = 0, fast = 0, feet = 0, over = false, cap = 99, fold = { 0, 0, 0, 0 }, glide = 99, sore = 0, soreAt = 0 }, Fall)
	for i = 1, PROBES do
		b.seenX[i], b.seenY[i], b.seenZ[i] = 1e9, 0, 0
	end
	for i = 1, 13 do
		b.ground[i] = false
	end

	-- the chest
	local T = parts.torso
	local x, y, z, xx, yx, zx, xy, yy, zy, xz, yz, zz = T:GetComponents()
	b.px, b.py, b.pz, b.xx, b.xy, b.xz, b.yx, b.yy, b.yz, b.zx, b.zy, b.zz = x, y, z, xx, xy, xz, yx, yy, yz, zx, zy, zz
	local q = xx + yy + zz
	local qw, qx, qy, qz
	if q > 0 then
		q = (q + 1) ^ 0.5 * 2
		qw, qx, qy, qz = q / 4, (yz - zy) / q, (zx - xz) / q, (xy - yx) / q
	elseif xx > yy and xx > zz then
		q = (1 + xx - yy - zz) ^ 0.5 * 2
		qw, qx, qy, qz = (yz - zy) / q, q / 4, (yx + xy) / q, (zx + xz) / q
	elseif yy > zz then
		q = (1 + yy - xx - zz) ^ 0.5 * 2
		qw, qx, qy, qz = (zx - xz) / q, (yx + xy) / q, q / 4, (zy + yz) / q
	else
		q = (1 + zz - xx - yy) ^ 0.5 * 2
		qw, qx, qy, qz = (xy - yx) / q, (zx + xz) / q, (zy + yz) / q, q / 4
	end
	b.qw, b.qx, b.qy, b.qz, b.sw, b.sxq, b.syq, b.szq = qw, qx, qy, qz, qw, qx, qy, qz
	b.wx, b.wy, b.wz, b.vx, b.vy, b.vz = 0, 0, 0, vel.X, vel.Y, vel.Z

	-- the limbs. Where the long axis of the block passes the joint, there it hangs for now: from there it glides to its own place
	local soleY = 0
	for i = 1, 5 do
		local cx, cy, cz, ax, ux, _, ay, uy, _, az, uz, _ = parts[KEY[i]]:GetComponents()
		local o = i == 5 and 1 or -1
		ux, uy, uz = ux * o, uy * o, uz * o
		local mid = MID[i]
		if i == 3 or i == 4 then -- a bent knee: the block is pushed up along itself
			local hx, hy, hz = x + xx * JX[i] + yx * JY[i], y + xy * JX[i] + yy * JY[i], z + xz * JX[i] + yz * JY[i]
			mid = max(-0.15, min(1, (cx - hx) * ux + (cy - hy) * uy + (cz - hz) * uz))
			b.sh[i] = 1 - mid
			b.len[i] = LEN[i] - 0.6 * b.sh[i]
			b.bx[i], b.by[i], b.bz[i] = cx + ux, cy + uy - 0.5 * max(0, 1 - uy * uy) ^ 0.5, cz + uz
			soleY += b.by[i] / 2
		end
		local jx, jy, jz = cx - ux * mid - x, cy - uy * mid - y, cz - uz * mid - z
		b.dx[i], b.dy[i], b.dz[i], b.sx[i], b.sy[i], b.sz[i], b.jx[i], b.jy[i], b.jz[i] = ux, uy, uz, ax, ay, az, jx, jy, jz
		local l = b.len[i]
		b.ex[i], b.ey[i], b.ez[i] = x + jx + ux * l, y + jy + uy * l, z + jz + uz * l
		b.ux[i], b.uy[i], b.uz[i] = vel.X, vel.Y, vel.Z
		b.ox[i], b.oy[i], b.oz[i] = xx * jx + xy * jy + xz * jz - JX[i], yx * jx + yy * jy + yz * jz - JY[i], zx * jx + zy * jy + zz * jz
		b.lx[i], b.ly[i], b.lz[i] = JX[i] + b.ox[i], JY[i] + b.oy[i], b.oz[i]
		b.tx[i], b.ty[i], b.tz[i], b.al[i] = ux, uy, uz, 0
	end
	local cx, cz = flat(-zx, -zz) -- where the chest looks
	b.fx, b.fz = cx, cz
	local rx, rz = -cz, cx
	b.runX, b.runZ = vel.X, vel.Z
	local _, _, speed = flat(vel.X, vel.Z)
	look(b, 3)
	b.floor = b.ground[7] or b.ground[8] or b.ground[1] or plane(0, 1, 0, soleY)
	local fl = b.ground[7] or b.ground[8] or b.ground[1]
	local tall = fl and fl.x * x + fl.y * y + fl.z * z - fl.c or 9 -- middle of the chest over the ground: 2.7 to 3 when he stands
	for i = 3, 4 do
		local pl = b.ground[4 + i] or b.floor
		local up = pl.x * b.bx[i] + pl.y * b.by[i] + pl.z * b.bz[i] - pl.c
		b.bx[i], b.by[i], b.bz[i] = b.bx[i] - pl.x * up, b.by[i] - pl.y * up, b.bz[i] - pl.z * up -- on the ground, and how high over it the boot is
		b.hung[i] = max(0, up)
		b.air[i] = b.hung[i]
		b.level[i] = pl
		b.high[i] = pl.x * (x + b.jx[i]) + pl.y * (y + b.jy[i]) + pl.z * (z + b.jz[i]) - pl.c
	end

	-- the shot: which way it pushes, how it turns him, which side of him it hits
	local dir, power, part = hit.dir, hit.power or 1, hit.part or "torso"
	local wx, wz, level = flat(dir.X, dir.Z)
	if level < 0.25 then
		wx, wz = -cx, -cz
	end
	b.wayX, b.wayZ = wx, wz
	local along, across = wx * cx + wz * cz, wx * rx + wz * rz -- 1 = from behind, -1 = from the front
	local p = hit.point and hit.point - T.Position or V3(0, 0, 0)
	local hx, hy = xx * p.X + xy * p.Y + xz * p.Z, yx * p.X + yy * p.Y + yz * p.Z
	local lever = p.Z * wx - p.X * wz -- how far beside his middle it goes past: + turns him to the left
	local isLeg, isArm = part == "rl" or part == "ll", part == "ra" or part == "la"
	local s = dice() < 0.5 and -1 or 1
	if part == "ra" or part == "rl" then
		s = 1
	elseif part == "la" or part == "ll" then
		s = -1
	elseif abs(across) > 0.8 then
		s = across < 0 and 1 or -1
	elseif abs(hx) > 0.12 then
		s = hx > 0 and 1 or -1
	end
	b.side = s
	b.spin = abs(lever) > 0.1 and (lever > 0 and 1 or -1) or dice() < 0.5 and -1 or 1

	-- what he does
	local d = dice()
	local A, lay
	local front, back = along < -0.45, along > 0.45
	if part == "head" then
		A = d < (back and 0.25 or 0.62) and ACT.cut or ACT.cutKnees
		lay = back and "rear" or front and "front" or "temple"
	elseif power > 2.2 and not isLeg then
		A = ACT.thrown
	elseif speed > 9.5 then
		A = d < 0.4 and ACT.run or d < 0.7 and ACT.runKnees or ACT.runTurn
	elseif isLeg then
		A = front and d < 0.35 and ACT.legBack or d < 0.7 and ACT.leg or ACT.legKnee
	elseif back then
		A = d < 0.4 and ACT.face or d < 0.7 and ACT.faceKnees or ACT.faceStep
	elseif not front then
		A = d < 0.75 and ACT.ribs or ACT.heels
	elseif part == "torso" and hy < -0.3 then
		A = d < 0.6 and ACT.belly or d < 0.8 and ACT.drop or ACT.knees
	elseif abs(lever) > 0.45 or isArm then
		A = d < 0.40 and ACT.spin or d < 0.65 and ACT.heels or d < 0.85 and ACT.stagger or ACT.drop
	else
		A = d < 0.28 and ACT.drop or d < 0.50 and ACT.stagger or d < 0.62 and ACT.heels or d < 0.80 and ACT.fold or d < 0.93 and ACT.knees or ACT.spin
	end
	if tall < 2.25 and A ~= ACT.thrown then -- he is down behind cover: the legs lie already
		A = part == "head" and (d < 0.5 and ACT.lowFold or ACT.low) or back and ACT.lowFold or d < 0.4 and ACT.low or d < 0.75 and ACT.lowBack or ACT.lowFold
	end
	b.act, b.flies = A, A.flies or false
	for k, e in pairs(ACT) do
		if e == A then
			b.style = k
		end
	end
	b.armSet = ARMS[A.arms[1 + floor(dice() * #A.arms)]]
	b.headSet = HEAD[lay or A.head]

	-- never twice the same
	b.pace = 1 + about(0.12)
	b.slow = 1 + about(0.3)
	b.tip = A.tip * (1 + about(0.12))
	for c = 1, 8 do
		b.amp[c] = 1 + about(0.2)
	end
	if part == "torso" and A ~= ACT.spin then -- the farther beside his middle it goes, the more it turns him
		b.amp[3] *= min(1.15, 0.3 + 1.1 * abs(lever))
	end
	b.more = { about(8), about(9), about(10), about(12), about(12), about(12), about(10) }
	b.push = A.push * (A.flies and min(1.12, (power / 3) ^ 0.5) or power ^ 0.7) * (1 + about(0.18))
	if not A.runs then -- he walks that way already: the shot does not make him fly
		b.push = max(b.push * 0.35, b.push - 0.7 * max(0, vel.X * wx + vel.Z * wz))
	end
	b.slump = A.slump * (1 + about(0.3))
	b.rest = A.rest or 0.2

	-- where he falls. He lands on his back or on his belly: what is missing he turns on the way down
	local ox, oz = A.along * wx + A.aside * s * rx + A.ahead * cx, A.along * wz + A.aside * s * rz + A.ahead * cz
	if A.runs then
		ox, oz = ox + vel.X / speed, oz + vel.Z / speed
	elseif speed > 2 then -- he is on his way somewhere: that counts
		ox, oz = ox + vel.X * 0.09, oz + vel.Z * 0.09
	end
	ox, oz = flat(ox, oz)
	ox, oz = turned(ox, oz, about(A.wild or 0.25))
	local whirl = rad(A.twist.v[A.twist.n]) * b.amp[3] * b.spin -- what the shot turns him
	local fx, fz = turned(cx, cz, whirl)
	local see = ox * fx + oz * fz -- > 0: he falls the way he looks
	b.faces = see + about(0.12) > 0 and 1 or -1
	local rest = between(fx, fz, ox * b.faces, oz * b.faces)
	b.square = max(-1, min(1, rest * (0.75 + 0.25 * dice())))
	fx, fz = turned(fx, fz, b.square)
	ox, oz = fx * b.faces, fz * b.faces
	b.overX, b.overZ = ox, oz

	-- how he will lie
	local a, l = LIE.arms[1 + floor(dice() * #LIE.arms)], LIE.legs[1 + floor(dice() * #LIE.legs)]
	local first, second = s > 0 and 1 or 2, s > 0 and 2 or 1
	b.lie[first], b.lie[second], b.lie[first + 2], b.lie[second + 2] = a[1] + about(9), a[2] + about(9), l[1] + about(5), l[2] + about(5)
	b.room = min(1, 1.1 * (tall - 1)) -- when he crouches there is less room for an arm under him: it may not push him up
	if a.under and not b.flies and b.room > 0.35 then
		b.under = a.under == 1 and first or second
	end
	b.lieUp, b.lieDown = LIE.up[1 + floor(dice() * #LIE.up)], LIE.down[1 + floor(dice() * #LIE.down)]
	-- the legs point away from where he falls: his boots stay, the rest of him goes
	local hands = -b.faces -- his right, seen from above, once he lies
	local qx2, qz2 = oz * hands, -ox * hands
	for i = 3, 4 do
		local o = i == 3 and 1 or -1
		local mx, mz = b.bx[i] - x - b.jx[i], b.bz[i] - z - b.jz[i] -- the boot from under the hip
		if mx * ox + mz * oz > 0.75 and b.lie[i] < 40 then -- it stands on the side where he falls: it has to get out of his way
			b.lie[i] = 44 + about(5)
		end
		local w = rad(b.lie[i])
		b.aimX[i], b.aimZ[i] = -ox * cos(w) + qx2 * o * sin(w), -oz * cos(w) + qz2 * o * sin(w)
		b.outX[i], b.outZ[i] = ox * sin(w) + qx2 * o * cos(w), oz * sin(w) + qz2 * o * cos(w)
	end
	b.kneels = b.faces > 0

	-- the knees: which one goes first
	local near, other = s > 0 and 3 or 4, s > 0 and 4 or 3 -- leg on the side of the wound, the other one
	local give = A.give / b.pace + about(0.025) * min(1, A.give * 8)
	b.give = max(0, give)
	local step = A.step and A.step > 0.15 and tall > 2.3
	local one = near -- this one goes first
	if step then
		-- the leg that is behind on the way he is pushed, or the one on the side of the wound
		local m = (b.bx[near] - b.bx[other]) * wx + (b.bz[near] - b.bz[other]) * wz
		one = (abs(m) > 0.5 and m > 0 or abs(m) <= 0.5 and dice() < 0.25) and other or near
		local o = one == 3 and 1 or -1
		b.mode[one] = 2
		b.stepAt, b.stepLong = 0.015, max(0.10, min(0.17, b.give - 0.02))
		local far = A.step * (0.8 + 0.5 * dice()) * power ^ 0.3
		b.fromX, b.fromY, b.fromZ = b.bx[one], b.by[one], b.bz[one]
		b.stepX, b.stepZ = x + b.jx[one] + wx * far + rx * o * 0.12 + vel.X * 0.22, z + b.jz[one] + wz * far + rz * o * 0.12 + vel.Z * 0.22
	elseif not isLeg and dice() < 0.4 then
		one = other
	end
	b.goes[one] = b.give
	b.goes[7 - one] = b.give + A.gap * (0.6 + 0.9 * dice())
	b.stood = min(b.high[3], b.high[4])
	b.hold = b.give + 0.30 / b.tip
	b.limp = b.hold + (A.limp and 0.12 or 0.2)
	if b.flies then
		b.hold, b.limp = 0.36, 0.6
	elseif A.low then
		b.hold, b.limp = 0.36 / b.tip, 0.36 / b.tip + 0.2
	end
	if hit.limp then -- he lies there already (a takedown): no reaction, no muscles, only weight from the first frame on
		b.give, b.hold, b.limp, b.push, b.slump, b.goes[3], b.goes[4], b.under, b.down, step = 0, 0, 0.02, 0, 0, 0, 0, false, 0.12, false
		b.mode[3], b.mode[4], power = 1, 1, 0
	end

	-- the bullet itself: the first frame already shows it
	local up = (A.up or 0) * (tall < 2.25 and 0.4 or 1)
	b.vx, b.vy, b.vz = b.vx + wx * b.push, b.vy + up, b.vz + wz * b.push
	local share = b.flies and 0.55 or 0
	for i = 1, 5 do
		b.ux[i] += wx * b.push * share
		b.uy[i] += up * share
		b.uz[i] += wz * b.push * share
	end
	local i = LIMB[part]
	if i and not hit.limp then
		local k = (i == 5 and 16 or 13) * power ^ 0.5
		b.ux[i] += dir.X * k
		b.uy[i] += dir.Y * k
		b.uz[i] += dir.Z * k
	end
	if not hit.limp and (not i or isArm) then
		local k = min(1.5, power ^ 0.5) * (isArm and 0.6 or 1)
		b.wx, b.wy, b.wz = wz * 4 * k, b.spin * min(1, 0.35 + abs(lever)) * 9 * k, -wx * 4 * k
	end

	-- what is there where he will fall and where his legs will go: steps, crates, walls, seen from just over the ground
	b.rays = 5
	local low = y - min(tall, 3) + 0.45
	if remember(b, ray(b, x, low, z, x + ox * 4, low, z + oz * 4)) then
		b.even = false
	end
	remember(b, ray(b, x, low, z, x - ox * 3, low, z - oz * 3))
	remember(b, ray(b, x, low, z, x - oz * 3, low, z + ox * 3))
	if b.rays > 0 then -- (never more than 8 rays in one frame: what is left he sees in the next one)
		remember(b, ray(b, x, low, z, x + oz * 3, low, z - ox * 3))
	end
	for _, f in ipairs(b.fronts) do
		local gap = f.x * x + f.y * y + f.z * z - f.c
		if b.faces < 0 and f.x * ox + f.z * oz < -0.75 and f.top > y - 0.9 and gap < 2.6 and not A.limp and dice() < 0.65 then
			b.slide, b.wallX, b.wallZ = f, -f.x, -f.z
			b.hold, b.limp = max(b.hold, 0.5), max(b.limp, 0.75)
			b.lie[1], b.lie[2], b.under = 12 + about(8), 12 + about(8), false
		end
		if f.x * ox + f.z * oz < -0.5 and f.top > y - 1.5 and gap < 5 then -- no room over his head
			b.lie[1], b.lie[2] = min(b.lie[1], 50 + about(14)), min(b.lie[2], 50 + about(14))
		end
		if step and f.top > low then -- he does not step into a wall
			local m = f.x * b.stepX + f.z * b.stepZ - f.c
			if m < 0.55 then
				b.stepX, b.stepZ = b.stepX + f.x * (0.55 - m), b.stepZ + f.z * (0.55 - m)
			end
		end
	end
	if step then -- the ground there: stairs, an edge
		local pl = b.rays > 0 and ray(b, b.stepX, low + 1, b.stepZ, b.stepX, low - 1.6, b.stepZ)
		b.stepY = pl and pl.py or b.fromY - 0.4
	end
	look(b, b.rays)
	b.fresh = true
	show(b, 0)
	return b
end

-- ===== every frame =====
function Fall:step(dt)
	if self.still then
		return true
	end
	dt = min(dt, 0.1)
	self.t += dt
	if self.fresh then
		self.fresh = false -- he has just looked, in the same frame
	else
		look(self, RAYS)
	end
	act(self, dt)
	local b = self
	local n = max(1, min(8, floor(dt * (b.down > 0.12 and b.most < 2.5 and 60 or 120) + 0.8)))
	b.fast = max(0, -b.vy, b.fast - 30 * dt)
	for _ = 1, n do
		move(b, dt / n)
	end
	show(b, dt)
	local most = max(abs(b.vx) + abs(b.vy) + abs(b.vz), abs(b.wx) + abs(b.wy) + abs(b.wz))
	for i = 1, 5 do
		most = max(most, abs(b.ux[i]) + abs(b.uy[i]) + abs(b.uz[i]))
	end
	b.most = most
	-- at rest: nothing went anywhere for a tenth of a second
	b.quiet += dt
	if b.quiet > 0.1 and b.t > 0.4 then
		b.quiet = 0
		local was, far = b.was, 0
		local function moved(k, v)
			far = max(far, abs(v - (was[k] or 1e9)))
			was[k] = v
		end
		moved(1, b.px)
		moved(2, b.py)
		moved(3, b.pz)
		for i = 1, 5 do
			moved(i * 3 + 1, b.ex[i])
			moved(i * 3 + 2, b.ey[i])
			moved(i * 3 + 3, b.ez[i])
		end
		b.still = b.py < b.floor.c - 300 or far < 0.012 + 0.05 * smooth((b.t - b.calm - 0.5) / 0.6) + (b.t - b.calm > 1.8 and 0.1 or 0)
	end
	return b.still
end

-- somebody shoots the body: it jolts where it was hit and falls back. Dead weight: even a shotgun does not make it dance
function Fall:hit(part, point, dir, power)
	local b, k = self, min(1.35, (power or 1) ^ 0.4)
	local lies = b.down > 0.1
	b.still, b.quiet, b.calm = false, 0, b.t
	if lies then
		b.down, b.shot = 0.12, true
	else -- that was enough: the knees go now
		local early = max(0, b.give - b.t - 0.02)
		if early > 0 then
			b.give -= early
			b.goes[3], b.goes[4], b.hold, b.limp = b.goes[3] - early, b.goes[4] - early, b.hold - early, b.limp - early
		end
		k *= 1.15
	end
	-- a whole magazine shakes him, but it does not push him through the room
	b.sore = b.sore * exp((b.soreAt - b.t) * 1.5) + 1
	b.soreAt = b.t
	local push = max(0.1, min(1, 1.15 - (b.vx * dir.X + b.vz * dir.Z) / 4)) / (0.7 + 0.3 * b.sore)
	local up = lies and k * (0.55 + 0.45 / (0.6 + 0.4 * b.sore)) or 0 -- the ground throws back what goes into it
	dir = V3(dir.X * push, dir.Y, dir.Z * push)
	local i = LIMB[part]
	if i then
		b.ux[i] += dir.X * 3.4 * k
		b.uy[i] += (lies and 0 or dir.Y * 3.4 * k) + 4.6 * up
		b.uz[i] += dir.Z * 3.4 * k
	end
	local a = i and 0.35 or 1
	local x, y, z = dir.X * 2.2 * k * a, (lies and 0 or dir.Y * 2.2 * k * a) + 3.2 * up * a, dir.Z * 2.2 * k * a
	local rx, ry, rz = point.X - b.px, point.Y - b.py, point.Z - b.pz
	local turn = lies and 0.9 or 1.4
	b.vx, b.vy, b.vz = b.vx + x, b.vy + y, b.vz + z
	b.wx, b.wy, b.wz = b.wx + (ry * z - rz * y) * turn, b.wy + (rz * x - rx * z) * turn, b.wz + (rx * y - ry * x) * turn
end

return Fall
