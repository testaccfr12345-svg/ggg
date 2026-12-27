local V, C, A, R = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local PI = math.pi
local function cl(x) return math.max(0, math.min(1, x)) end
local function out(x) return 1 - (1 - cl(x)) ^ 3 end
local function smooth(x) x = cl(x) return x * x * (3 - 2 * x) end
local function mix(a, b, k) return a + (b - a) * k end
return function(E)
	local g = E.ground
	local function stand(x, z, yaw, lift) return C(x, g(x, z) + 3 + (lift or 0), z) * A(0, R(yaw or 0), 0) end
	local function look(p, q, fov, roll) E.cam(CFrame.lookAt(p, q) * A(0, 0, R(roll or 0)), fov) end
	local function headYaw(d) return { Head = A(0, 0, R(d)) } end
	local function breathe(t, k) return A(R(1.5 * math.sin(t * 2.4 + (k or 0))), 0, 0) end
	local S = {}

	S[1] = { name = "beach", dur = 3.6, clock = 17.1, step = function(t)
		local k = smooth(t / 3.4)
		local p = V(3, 4.6, 5):Lerp(V(9, 12.5, 44), k)
		look(p, V(-3, mix(6, 11, k), -40), 64, mix(3, 0, k))
		E.boat(C(-19, 1.1 + 0.15 * math.sin(t * 1.6), 13) * A(0, R(25), R(1.2 * math.sin(t * 1.3))))
		E.man.pose(stand(-1.8, -11, 178), { { "Stand", t, 0.35 } }, headYaw(14))
		E.friend.pose(stand(1.9, -11.5, 184), { { "Stand", t + 0.7, 0.35 } }, headYaw(-12))
	end }

	S[2] = { name = "friends", dur = 4.4, clock = 16.2, step = function(t)
		if t < 1.35 then
			local mz = -7
			local y = g(0, mz)
			local w = 0.05 * math.sin(t * 3)
			local arms = { ["Right Arm"] = A(R(-62), 0, 0), ["Left Arm"] = A(R(-55), 0, 0), ["Right Leg"] = A(R(-9), 0, 0), ["Left Leg"] = A(R(-12), 0, 0), Head = A(0, 0, R(8 * math.sin(t * 5))) }
			E.man.pose(C(-2.2, y + 0.62 + w, mz) * A(R(90 - 9), 0, 0) * A(0, 0, R(9)), {}, arms)
			E.friend.pose(C(2.2, y + 0.62 - w, mz + 0.5) * A(R(90 - 9), 0, 0) * A(0, 0, R(-11)), {}, arms)
			E.cam(C(0, y + 21.5 - t * 1.6, mz) * A(R(-90), 0, 0) * A(0, 0, R(176 + t * 7)), 52)
		else
			local s = t - 1.35
			local z = -10
			local hop = 1.1 * math.max(0, math.sin(cl(s / 0.32) * PI))
			local turn = 52 * (smooth((s - 0.4) / 0.18) - smooth((s - 1.15) / 0.2))
			local shr = out((s - 1.3) / 0.22)
			local down = 24 * (smooth((s - 0.3) / 0.15) - smooth((s - 1.0) / 0.2))
			local function arms(k)
				local a = R(-(46 + 6 * math.sin(s * 9)) * k)
				return { ["Right Arm"] = A(a, 0, R(24 * k)), ["Left Arm"] = A(a, 0, R(-24 * k)) }
			end
			local m, f = arms(shr), arms(out((s - 1.42) / 0.22))
			m.Head, f.Head = A(0, 0, R(turn)) * A(R(down * 0.2 - 4 * shr), 0, 0), A(0, 0, R(-turn)) * A(R(down * 0.2 - 4 * shr), 0, 0)
			E.man.pose(stand(-2.15, z, 180, hop), { { "Stand", s, 0.25 } }, m)
			E.friend.pose(stand(2.15, z, 180, hop * 0.85), { { "Stand", s + 0.5, 0.25 } }, f)
			look(V(0, g(0, z) + 4.6, z + 18.4 - s * 0.6), V(0, g(0, z) + 2.5, z), 56)
		end
	end }

	S[3] = { name = "feet", dur = 2.8, clock = 15.6, step = function(t)
		local z = -10
		local up = out((t - 0.35) / 0.25) - out((t - 2.3) / 0.25)
		local wig = 13 * math.sin(t * 15) * up
		E.man.pose(stand(0, z, 180), {}, { ["Right Leg"] = A(0, 0, R(34 * up + wig * 0.5)) * A(R(-6 * up), 0, 0), Torso = A(R(-3 * up), 0, 0), Head = A(R(30), 0, 0) })
		look(V(1.9, g(0, z) + 1.9, z + 8.8 - t * 0.35), V(0.05, g(0, z) + 0.75, z), 44, 3)
	end }

	local PX, PZ = 9, -17
	S[4] = { name = "tree", dur = 3.8, clock = 15.2, step = function(t)
		local y = g(PX, PZ)
		local gap, first, sway = 0.46, 0.32, 0
		local n = math.floor((t - first) / gap)
		for i = math.max(0, n - 3), n do
			local s = t - first - i * gap
			if s >= 0 and i < 4 then sway += 1.5 * math.exp(-s * 6) * math.sin(s * 30) end
		end
		E.palm(R(-sway))
		local i = math.floor((t - first + 0.16) / gap)
		local ph = (i >= 0 and i < 4) and (t - first + 0.16 - i * gap) or -1
		local pull = ph >= 0 and smooth(ph / 0.08) - smooth((ph - 0.09) / 0.06) or 0
		local jab = ph >= 0 and out((ph - 0.08) / 0.08) - smooth((ph - 0.2) / 0.2) or 0
		local right = i % 2 == 0
		local tw = (right and 1 or -1) * (30 * jab - 14 * pull)
		local guard = 1 - smooth((t - 2.12) / 0.12)
		local function arm(on, sg)
			local p = on and jab or 0
			local w = on and pull or 0
			return CFrame.new(sg * (0.55 * p - 0.35 * w), 0, 0) * A(R(5 * (1 - p)), 0, sg * R((62 + 30 * p + 8 * w) * guard))
		end
		local hit = t - 2.12
		local dip = hit > 0 and math.exp(-hit * 4) * math.sin(math.min(hit * 14, PI)) or 0
		local daze = hit > 0.3 and out((hit - 0.3) / 0.3) or 0
		E.man.pose(stand(PX + 3.15, PZ, 90, -0.5 * dip), { { "Stand", t } }, {
			Torso = A(R(8 * guard + 14 * dip), 0, R(tw * guard)),
			["Right Arm"] = arm(right, 1), ["Left Arm"] = arm(not right, -1),
			["Right Leg"] = A(0, 0, R(-14 * guard)), ["Left Leg"] = A(0, 0, R(-16 * guard)),
			Head = A(R(34 * dip + 6 * daze), 0, R(-tw * guard * 0.8 - 48 * daze + 7 * daze * math.sin(hit * 8))),
		})
		local cy
		if t < 1.62 then cy = nil elseif hit < 0 then cy = mix(y + 17, y + 6.05, ((t - 1.62) / 0.5) ^ 2) else cy = math.max(g(PX + 4, PZ) + 0.4, y + 6.05 + 9 * hit - 26 * hit * hit) end
		if cy then
			local side = math.max(0, hit) * 3.6
			E.coconut(C(PX + 3.15 + math.min(side, 3), cy, PZ + math.min(side, 3.4) * 0.6) * A(t * 9, t * 5, 0))
		end
		look(V(PX + 6.6, y + 4.6, PZ + 12.4 - t * 0.4), V(PX + 2.0, y + 3.7, PZ), 56)
		E.shake(hit > 0 and 0.35 * math.exp(-hit * 9) or 0, t)
	end }

	S[5] = { name = "bear", dur = 2.8, clock = 17.4, step = function(t)
		local cz = -14
		local stop = 1.5
		local z = mix(-78, cz - 11.5, cl(t / stop))
		local x = mix(5, 0, cl(t / stop))
		if t < stop then E.bear(C(x, g(x, z), z) * A(0, R(180 + 5), 0), "Run", t * 1.15) else E.bear(C(x, g(x, z), z) * A(0, R(180), 0), "Rear", (t - stop) * 1.5) end
		if t < stop and math.floor(t * 12) ~= math.floor((t - 1 / 60) * 12) then E.dust(V(x, g(x, z) + 0.5, z - 3), 3) end
		local k = smooth((t - stop) / 0.4)
		look(V(0.5, g(0, cz) + 4.4, cz + 1.2 * k), V(x * 0.6, g(x, z) + mix(3.4, 5.6, k), z), 62, 1.6 * math.sin(t * 13))
		E.shake(0.10 + 0.22 * cl(t / stop), t)
	end }

	S[6] = { name = "runaway", dur = 3.8, clock = 17.4, step = function(t)
		local z = -10
		local go = t - 0.45
		local turn = smooth(go / 0.16)
		local fx = go > 0.1 and math.min(95, 4 * (go - 0.1) + 13 * (go - 0.1) ^ 1.6) or 0
		local fz = z - 2.3 - fx * 0.03
		local run = cl((go - 0.05) / 0.15)
		E.friend.pose(stand(fx, fz, 90 + 180 * turn), { { "Stand", t, 1 - run }, { "Run", math.max(0, go) * 1.35, run } }, run < 1 and { ["Right Arm"] = A(0, 0, R(60 * (1 - run))), ["Left Arm"] = A(0, 0, R(-60 * (1 - run))) } or {})
		if go > 0.1 and math.floor(t * 14) ~= math.floor((t - 1 / 60) * 14) then E.dust(V(fx - 1, g(fx, fz) + 0.4, fz), 5) end
		local see = smooth((t - 0.95) / 0.2) - smooth((t - 2.05) / 0.22)
		local sad = smooth((t - 2.2) / 0.25)
		E.man.pose(stand(0, z + 1.95, 90), { { "Stand", t, 0.7 * (1 - sad) } }, {
			Torso = A(0, 0, R(-62 * see)),
			Head = A(0, 0, R(-68 * see)) * A(R(8 * sad), 0, 0),
			["Right Arm"] = A(R(-52 * sad), 0, R(30 * sad)),
			["Left Arm"] = A(R(-52 * sad), 0, R(-30 * sad)),
		})
		look(V(-17.6 + t * 0.35, g(-13, z) + 5.6, z - 0.2), V(4, g(4, z) + 2.4, z - 0.2), 56)
		E.shake(0.05, t)
	end }

	S[7] = { name = "bow", dur = 3, clock = 16.4, step = function(t)
		local x, z = 0, -15
		local rel = 1.25
		local layers = t < rel and { { "BowDraw", math.min(t * 1.0, 1.16) } } or { { "BowShot", t - rel } }
		local cf = stand(x, z, -90)
		E.man.pose(cf, layers, { ["Right Leg"] = A(0, 0, R(-10)), ["Left Leg"] = A(0, 0, R(-12)) }, "bow")
		if t < rel then
			E.arrow(cf, "BowDraw", math.min(t, 1.16))
		else
			local s = t - rel
			E.arrowFly(cf * C(-0.2, 1.35, -3 - s * 130))
		end
		look(V(8.6 - t * 0.2, g(x, z) + 4.5, z + 7.6), V(1.1, g(x, z) + 3.7, z), 54)
		E.shake(t > rel and 0.2 * math.exp(-(t - rel) * 10) or 0, t)
	end }

	local BX, BZ = 0, -54
	local PIECES = { { "floor", 0.3, 0 }, { "wall", 0.52, 0 }, { "window", 0.66, 90 }, { "wall2", 0.80, 270 }, { "door", 0.94, 180 }, { "roof", 1.12, 0 } }
	local function base(t)
		local y = g(BX, BZ) - 0.7
		local sh = 0
		for _, p in ipairs(PIECES) do
			local s = (t - p[2]) / 0.15
			if s > 0 then
				local k = cl(s)
				E.piece(p[1], C(BX, y + 9 * (1 - k * k), BZ) * A(0, R(p[3]), 0))
				if t - p[2] - 0.15 > 0 then sh = math.max(sh, 0.3 * math.exp(-(t - p[2] - 0.15) * 14)) end
			end
		end
		return sh
	end
	S[8] = { name = "build", dur = 3.2, clock = 15.8, step = function(t)
		local sh = base(t)
		local mx, mz = BX + 5.4, BZ + 10.4
		E.man.pose(stand(mx, mz, 28), { { "HammerIdle", t }, { "HammerSwing", (t * 1.7) % 1.17 } }, { ["Right Leg"] = A(0, 0, R(8)), ["Left Leg"] = A(0, 0, R(10)) }, "hammer")
		look(V(BX + 11, g(BX, BZ) + 10, BZ + 37 - t * 0.6), V(BX + 0.8, g(BX, BZ) + 5.2, BZ), 57)
		E.shake(sh, t)
	end }

	S[9] = { name = "king", dur = 4.2, clock = 17.0, step = function(t)
		base(9)
		local top = g(BX, BZ) - 0.7 + 12.06
		local up = out((t - 0.55) / 0.22)
		local cf = C(BX + 1.2, top + 3, BZ + 3.6) * A(0, R(180 - 8), 0)
		E.man.pose(cf, {}, {
			Torso = A(R(-7), 0, 0) * breathe(t),
			Head = A(R(-9 - 5 * up), 0, 0),
			["Right Leg"] = A(R(-13), 0, 0), ["Left Leg"] = A(R(-13), 0, 0),
			["Left Arm"] = A(R(-38), 0, R(12)),
			["Right Arm"] = A(R(-mix(20, 158, up) + 5 * math.sin(t * 9) * up), 0, R(8)),
		}, "spear")
		look(V(BX + 5.6, top - 2.4, BZ + 17.5 - t * 0.7), V(BX + 1.2, top + 3.1, BZ + 3.6), 56, -2)
	end }

	local CREW = { { "Captain", 0, 0, 1 }, { "Swordsman", -3, 3.6, 1.06 }, { "Marksman", 3, 4.2, 1.02 }, { "Swordsman2", 0.9, 8.4, 1.08 }, { "Marksman2", -5.6, 9.4, 1.05 } }
	S[10] = { name = "pirates", dur = 3, clock = 17.7, step = function(t)
		local cz = -33
		for i, c in ipairs(CREW) do
			local z = 1.5 + c[3] - 15.5 * c[4] * t
			z = math.max(z, cz + 6 + c[3] * 0.9)
			local x = c[2] * mix(1, 0.8, cl(t / 2))
			local ph = t * 1.12 + i * 0.13
			local sw = t > 1.25 + i * 0.12 and (t - 1.25 - i * 0.12) * 1.3 or nil
			local layers = { { "Run", ph }, { "SwordIdle", ph, 0.55 } }
			if sw then table.insert(layers, { "SwordRight", sw, cl(sw * 6) }) end
			E[c[1]].pose(stand(x, z, 0), layers, sw and {} or { ["Right Arm"] = A(0, 0, R(72 + 14 * math.sin(ph * 11))) }, "sword")
			if math.floor(t * 9 + i * 0.3) ~= math.floor((t - 1 / 60) * 9 + i * 0.3) then E.dust(V(x, g(x, z) + 0.4, z + 1), 2) end
		end
		E.boat(C(-7, 1.1, 24) * A(0, R(200), R(1.4 * math.sin(t * 1.4))))
		look(V(0.7, g(0, cz) + 3.9, cz - t * 0.9), V(0, g(0, cz + 14) + 3.6, cz + 14), 62, 1.5 * math.sin(t * 11))
		E.shake(0.12, t)
	end }

	S[11] = { name = "raft", dur = 5, clock = 16.9, step = function(t)
		local deck = 1.6
		local bob = 0.22 * math.sin(t * 1.9)
		if t < 1.45 then
			local by = 1.1
			E.boat(C(0, by + bob * 0.4, 18))
			for i, a in ipairs({ E.man, E.friend }) do
				local s = t - (i - 1) * 0.12
				local z = mix(-13, 13 + (i - 1) * 2, cl(s / 1.3))
				local j = cl((s - 0.62) / 0.5)
				local gy = g(0, math.min(z, 1))
				local y = z > 5 and by + deck or gy
				if j > 0 then y = mix(g(0, -1.5), by + deck, j) + 4.6 * math.sin(j * PI) end
				local x = i == 1 and -1.7 or 1.8
				local air = math.sin(j * PI)
				a.pose(C(x, y + 3, z) * A(0, R(180), 0), { { "Run", s * 1.25 } }, air > 0 and { ["Right Arm"] = A(0, 0, R(75 * air)), ["Left Arm"] = A(0, 0, R(-75 * air)) } or {})
			end
			look(V(1.2, g(0, -24) + 5.6, -25 + t * 2.4), V(0, 4.6, 14), 58)
			E.shake(0.05, t)
		else
			local s = t - 1.45
			local bz = 40 + s * 26
			local cf = C(0, 1.1 + bob, bz) * A(R(1.6 * math.sin(t * 1.9 + 1)), 0, R(1.8 * math.sin(t * 1.4)))
			E.boat(cf)
			E.man.pose(cf * C(0.2, deck + 3, -6.2) * A(0, R(180), 0), { { "Stand", t, 0.3 } }, { ["Right Arm"] = A(0, 0, R(48)), ["Left Arm"] = A(0, 0, R(-14)) })
			E.friend.pose(cf * C(3.2, deck + 3, 5.5) * A(0, R(180), 0), { { "Stand", t, 0.3 } }, { ["Right Arm"] = A(R(-8), 0, R(92 + 5 * math.sin(t * 6))) })
			look(V(9 - s * 1.2, 12.5 + s * 0.7, bz - 33), V(0.5, 7.5, bz + 26), 60, 1.2 * math.sin(t * 1.3))
		end
	end }

	S[12] = { name = "walk", dur = 5.6, clock = 17.2, step = function(t)
		local ox = 62
		local z = -24 + t * 2.9
		local w = t * 1.05
		local nod = 7 * math.sin(t * 6)
		E.man.pose(stand(ox - 2, z, 180), { { "Walk", w } }, { Head = A(0, 0, R(16 * smooth((t - 0.6) / 0.3) - 16 * smooth((t - 2.1) / 0.3))) * A(R(nod * 0.4), 0, 0) })
		E.friend.pose(stand(ox + 2, z - 0.4, 180), { { "Walk", w + 0.5 } }, { Head = A(0, 0, R(-18 * smooth((t - 0.8) / 0.3) + 18 * smooth((t - 2.3) / 0.3))) * A(R(-nod * 0.4), 0, 0) })
		look(V(ox + 0.5, g(ox, z) + 4.4, -24 + 18.5 + t * 2.5), V(ox, g(ox, z) + 2.5, z), 56)
	end }
	return S
end
