-- THE HIT: how the soldier's body moves (ReplicatedStorage). Only maths, no parts: SoldierAnim asks it every frame, the lab (enemies/pose) runs the same file.
-- He is built of straight blocks (R6). Every pose starts with the gun, then both arms are laid from the body to their place on it, so a hand can never leave the gun.
-- Spaces: torso = middle of the chest, x right, y up, -z forward. gun = middle of the pistol grip, -z along the barrel (gun at its size in his hands). Angles in degrees.
--
-- For server and client: Moves.GUNS = the guns men carry, Moves.gunOf(model) -> the gun Model in his hand or nil, Moves.mine(model) -> true = SoldierAnim draws him now (false: PeopleAnim, he acts or sits)
local Moves = {}

local CF, V3, ZERO = CFrame.new, Vector3.new, Vector3.zero
local rad = math.rad

-- ===== keyed paths, worked out once =====
-- Same keys and the same curve as GunMotion.path, but every piece is kept as a ready cubic of plain numbers: ten men must not cost ten times the work
local Track = {}
Track.__index = Track
local function slope(keys, i, none) -- speed into and out of a key (rules of GunMotion: "rest" stops, "hit" arrives fast and is stopped)
	local k, a, b = keys[i], keys[i - 1], keys[i + 1]
	local sa = a and (k[2] - a[2]) / math.max(1e-4, k[1] - a[1])
	if k[3] == "hit" then
		return (sa or none) * 0.9, none
	elseif k[3] == "rest" or not a or not b then
		return none, none
	end
	local sb = (b[2] - k[2]) / math.max(1e-4, b[1] - k[1])
	local da, db = k[1] - a[1], b[1] - k[1]
	if math.max(da, db) > 8 * math.min(da, db) then
		da, db = db, da
	end
	local m = (sa * db + sb * da) / (da + db)
	return m, m
end
local function path(keys)
	local n, vec = #keys, type(keys[1][2]) ~= "number"
	local none = keys[1][2] * 0
	local T, C = {}, {}
	for i = 1, n do
		local a, b = keys[i], keys[i + 1] or keys[i]
		T[i] = a[1]
		local d = b[1] - a[1]
		local _, m0 = slope(keys, i, none)
		local m1 = b ~= a and slope(keys, i + 1, none) or none
		m0, m1 = m0 * d, m1 * d
		local c = { a[2], b ~= a and m0 or none, b ~= a and (b[2] - a[2]) * 3 - m0 * 2 - m1 or none, b ~= a and (a[2] - b[2]) * 2 + m0 + m1 or none }
		local o = { d > 0 and 1 / d or 0 }
		for j, v in ipairs(c) do
			if vec then
				o[j * 3 - 1], o[j * 3], o[j * 3 + 1] = v.X, v.Y, v.Z
			else
				o[j + 1] = v
			end
		end
		C[i] = o
	end
	return setmetatable({ keys = keys, T = T, C = C, n = n, vec = vec, i = 1 }, Track)
end
local function piece(self, t) -- which piece, how far in it (0..1)
	local T, n, i = self.T, self.n, self.i
	if t <= T[1] then
		return self.C[1], 0
	elseif t >= T[n] then
		return self.C[n], 0
	end
	if i >= n or t < T[i] then
		i = 1
	end
	while t > T[i + 1] do
		i += 1
	end
	self.i = i
	local c = self.C[i]
	return c, (t - T[i]) * c[1]
end
function Track:xyz(t)
	local c, u = piece(self, t)
	return c[2] + u * (c[5] + u * (c[8] + u * c[11])), c[3] + u * (c[6] + u * (c[9] + u * c[12])), c[4] + u * (c[7] + u * (c[10] + u * c[13]))
end
function Track:at(t)
	if self.vec then
		return Vector3.new(self:xyz(t))
	end
	local c, u = piece(self, t)
	return c[2] + u * (c[3] + u * (c[4] + u * c[5]))
end
Moves.path = path
local function ang(x, y, z)
	return CFrame.fromOrientation(rad(x), rad(y), rad(z))
end
local function turn(v)
	return CFrame.fromOrientation(rad(v.X), rad(v.Y), rad(v.Z))
end

-- ===== stances =====
-- The chest never turns against the legs. Head, arms and gun turn to the target, and the server turns the whole man for the rest.
-- er, el = shoulders: where the back ends of the arms come from (chest). hr, hl = where the ends of the hands sit on the gun
local IDLE = { -- low ready: stock at the chest, muzzle down to his left, wood in the left hand
	neck = CF(0, 1.5, 0) * ang(-3.6, 0, -1.8),
	gun = CF(-0.0561, -0.0894, -0.9509, 0.4067, -0.537, 0.7391, 0, 0.809, 0.5878, -0.9135, -0.2391, 0.3291),
	er = V3(1.431, 0.438, -0.111), el = V3(-1.413, 0.509, -0.138), hr = V3(0.044, -0.338, -0.291), hl = V3(-0.311, -0.253, -1.574),
}
local AIM = { -- stock on the shoulder beside the cheek. neck and gun: the target is straight ahead (-z), they turn around his neck with it
	neck = CF(0, 1.5, 0) * ang(-4, 0, -9),
	gun = CF(0.80, 0.84, -0.95),
	er = V3(1.45, 0.25, 0.30), el = V3(-1.15, -0.15, -0.30), hr = V3(0.1, -0.29, -0.36), hl = V3(-0.145, -0.252, -1.45),
}
local WORK = { -- reload: the gun comes down in front of the belly, across him, barrel up to his left, the well turned to the left hand, eyes on it. So both arms stay on their shoulders the whole time
	neck = CF(0.02, 1.47, -0.08) * ang(-22, 14, -3),
	gun = CF(0.85, -0.089, -1.248) * ang(36, 86, 0),
	er = V3(1.50, 0.50, 0), el = V3(-1.48, 0.50, 0.04), hr = V3(-0.405, -0.428, 0.383), hl = V3(-0.25, -0.25, -1.50), -- it lies in front of the right arm: in the middle of the hand the stock went through the arm
}
local LEFT, RIGHT, HEAD = rad(50), rad(22), rad(70) -- how far the arms take the gun, how far the head turns
Moves.LEFT, Moves.RIGHT = LEFT, RIGHT
Moves.GUN_SCALE = 0.902

-- ===== the guns of men (attribute Gun) =====
-- kit = how he holds it (SoldierLife), scale = size in his hands, kick = how hard it jumps (1 = like the AK), fx = name in GunFx.GUNS, shot = sound, near far = how far it is heard, tail = echo that rolls after it (or nil)
-- tip = end of the barrel, port = where the shell comes out, mag = middle of the magazine: gun space at its size in his hands. old = model in RS.Guns that stands in as long as there is no light one in RS.MenGuns, at = its grip there
Moves.GUNS = {
	AKM = { kit = "rifle", scale = 0.902, fx = "AKM", shot = "ak_far", near = 8, far = 450, tip = V3(-0.021, 0.232, -2.845), port = CF(0.07, 0.40, -0.76), mag = V3(-0.011, -0.141, -0.782), old = "AKM", at = V3(0, 0, 0) },
	R870 = { kit = "shotgun", scale = 0.902, fx = "R870", shot = "sg_shot", tail = "tail_shotgun", near = 10, far = 420, tip = V3(0.018, 0.388, -2.637), port = CF(0.094, 0.43, -0.862), pump = V3(0.019, 0.279, -1.547), old = "Remington870", at = V3(0, 0, 0) },
	UZI = { kit = "uzi", scale = 0.95, fx = "UZI", shot = "uzi_shot", near = 7, far = 330, tip = V3(-0.008, 0.414, -1.035), port = CF(0.07, 0.58, -0.20), mag = V3(0.025, -0.10, -0.04), old = "MiniUzi", at = V3(0, 0, 0) },
	USP = { kit = "pistol", scale = 1, kick = 0.6, fx = "USP", shot = "usp_shot", tail = "tail_pistol", near = 8, far = 350, tip = V3(0, 0.425, -0.816), port = CF(0.062, 0.409, -0.32), mag = V3(0, 0.05, -0.012), old = "USP_Compact", at = V3(0, -0.10, 0.29) },
	DEAGLE = { kit = "pistol", scale = 1.12, kick = 0.95, fx = "DEAGLE", shot = "de_out_1", near = 12, far = 520, tip = V3(0, 0.339, -1.02), port = CF(0.06, 0.351, -0.274), mag = V3(0, 0.045, -0.036), old = "DesertEagle357", at = V3(-0.0075, -0.0775, 0.345) },
	DEAGLE_GOLD = { kit = "pistol", scale = 1.12, kick = 0.95, fx = "DEAGLE", shot = "de_out_1", near = 12, far = 520, tip = V3(0, 0.339, -1.02), port = CF(0.06, 0.351, -0.274), mag = V3(0, 0.045, -0.036), old = "DesertEagle357_Gold", at = V3(-0.0075, -0.0775, 0.345) },
}
function Moves.gunOf(model)
	local gun = model:FindFirstChild("Gun")
	return gun and gun:IsA("Model") and gun or nil
end
function Moves.mine(model) -- Drawn = false: his pistol is in the belt, he walks like everybody else. beaten: he gave up, his hands are empty
	return model:GetAttribute("Gun") ~= nil and model:GetAttribute("Act") == nil and model:GetAttribute("Seat") == nil and model:GetAttribute("Drawn") ~= false and model:GetAttribute("State") ~= "beaten"
end
-- Jacket and legs are equally thick blocks, so a leg that goes up into him came out at his belly and his back. SoldierAnim makes the Torso part once this much bigger than it is (Torso.Size *= Moves.JACKET); the joints stay where they are.
-- A constant look, no movement: set it before the first frame, never twice
Moves.JACKET = V3(1.03, 1, 1.12)
local function mix(a, b, k)
	if k <= 0 then
		return a
	elseif k >= 1 then
		return b
	end
	local o = {}
	for n, v in pairs(a) do
		o[n] = v:Lerp(b[n], k)
	end
	return o
end
-- one arm: a block of two studs, its end at the hand, its back toward `from`. In plain numbers, it is asked twice a frame for every soldier
local function arm(from, hand)
	local x, y, z = hand.X, hand.Y, hand.Z
	local dx, dy, dz = x - from.X, y - from.Y, z - from.Z
	local n = math.sqrt(dx * dx + dy * dy + dz * dz)
	if n > 0.01 then
		dx, dy, dz = dx / n, dy / n, dz / n
	else
		dx, dy, dz = 0, -1, 0
	end
	-- its right side stays as close as it can to the right side of the body
	local rx, ry, rz = 1 - dx * dx, -dy * dx, -dz * dx
	n = math.sqrt(rx * rx + ry * ry + rz * rz)
	if n < 0.2 then
		rx, ry, rz = -dx * dz, -dy * dz, 1 - dz * dz
		n = math.sqrt(rx * rx + ry * ry + rz * rz)
	end
	rx, ry, rz = rx / n, ry / n, rz / n
	return CF(x - dx, y - dy, z - dz, rx, -dx, dy * rz - dz * ry, ry, -dy, dz * rx - dx * rz, rz, -dz, dx * ry - dy * rx)
end
local HIP_R = CF(0.5996, -1.9913, 0, 0.9962, -0.0872, 0, 0.0872, 0.9962, 0, 0, 0, 1)
local HIP_L = CF(-0.5996, -1.9913, 0, 0.9962, 0.0872, 0, -0.0872, 0.9962, 0, 0, 0, 1)
-- on one knee (space of his feet, the ground is 3 below): the right leg goes back to the toes behind him, the left boot stands in front and the leg goes up into him
local KNEEL_SINK = 1.25
local KNEEL_R = CF(0.62, -1.946, 0.839) * CFrame.Angles(0, -0.12, 0) * CFrame.Angles(-0.803, 0, 0)
local KNEEL_L = CF(-0.62, -1.96, -0.38) * CFrame.Angles(0.09, 0.12, 0)

-- ===== reload (seconds, for a reload of 2.6 s) =====
-- like the player's: the left hand fetches a new magazine from the belt, knocks the old one out with it, rocks it in, goes back to the wood;
-- then the right hand pulls the bolt and the gun comes up again
local R = { length = 2.6, grab = 0.50, knock = 0.905, click = 1.42, bolt = 1.93, release = 2.03 }
Moves.RELOAD = R
local MAG = V3(-0.011, -0.141, -0.782) -- middle of the magazine in the gun
local PALM = V3(-0.02, -0.42, -0.07) -- the hand holds it at the lower end
local BOLT = V3(-0.25, 0.80, -1.00) -- right hand on the charging handle, from behind over the top of the gun: so the arm never goes through it
local OVER, BACK = V3(-0.62, 0.25, -0.35), V3(-0.62, 0.15, 0.10) -- on the way there and back it stays behind the gun
local PATH = {
	work = path({ { 0, 0 }, { 0.32, 1, "rest" }, { 2.02, 1, "rest" }, { 2.50, 0, "rest" } }), -- how much of the reload stance
	-- small moves of the gun (torso axes) and turns, on top of the stance: it answers to every touch
	gunP = path({ { 0, ZERO }, { 0.30, V3(0, -0.02, 0.02) }, { 0.76, ZERO }, { 0.84, V3(0.02, 0.02, 0) }, { 0.895, V3(0.02, 0.01, -0.03) }, { 0.95, V3(0, 0.09, 0.06) }, { 1.08, V3(0, 0.02, 0.01) }, { 1.34, ZERO }, { 1.44, V3(0, 0.08, 0.02) }, { 1.56, V3(0, -0.01, 0) }, { 1.86, V3(0, 0, -0.02) }, { 2.00, V3(0.03, -0.02, 0.10) }, { 2.07, V3(0, 0.02, -0.04) }, { 2.25, ZERO }, { 2.6, ZERO } }),
	gunR = path({ { 0, ZERO }, { 0.50, V3(-2, 0, 0) }, { 0.84, V3(1, 1, -2) }, { 0.895, V3(-3, 2, -3) }, { 0.95, V3(8, -2, 5) }, { 1.10, V3(1, 0, 0) }, { 1.34, ZERO }, { 1.44, V3(6, 0, 3) }, { 1.58, V3(-1, 0, 0) }, { 1.86, V3(-3, 0, 2) }, { 2.00, V3(-7, 3, 5) }, { 2.08, V3(3, -1, -2) }, { 2.25, ZERO }, { 2.6, ZERO } }),
	-- the head: down to the pouch, to the gun, up to the target before the gun is
	head = path({ { 0, ZERO }, { 0.24, V3(-6, 10, 0) }, { 0.52, V3(-9, 14, 0) }, { 0.80, V3(0, 2, 0) }, { 0.95, V3(4, -2, 0) }, { 1.42, V3(-4, 0, 0) }, { 1.70, V3(0, -8, 0) }, { 2.02, V3(2, -6, 0) }, { 2.30, V3(9, -2, 0) }, { 2.6, ZERO } }),
	body = path({ { 0, ZERO }, { 0.40, V3(-5, 3, -4) }, { 0.60, V3(-4, 3, -3) }, { 0.88, V3(0, -3, 0) }, { 0.97, V3(3, 5, 1) }, { 1.20, V3(0, 0, 0) }, { 1.44, V3(2, 1, 0) }, { 1.86, V3(-1, -5, 1) }, { 2.00, V3(1, 7, 2) }, { 2.20, ZERO }, { 2.6, ZERO } }), -- chest: bends to the belt, whips with the knock, pulls with the bolt
	-- left hand: 1 = on the gun, 0 = at the belt (torso space)
	on = path({ { 0, 1 }, { 0.10, 1, "rest" }, { 0.28, 0, "rest" }, { 0.55, 0, "rest" }, { 0.74, 1, "rest" } }),
	belt = path({ { 0, V3(-0.95, -0.35, -1.00) }, { 0.24, V3(-1.08, -0.72, -0.86) }, { 0.42, V3(-1.20, -1.06, -0.52), "rest" }, { 0.52, V3(-1.20, -1.08, -0.50), "rest" }, { 0.74, V3(-0.80, -0.55, -1.10) } }),
	elbow = path({ { 0, 0 }, { 0.12, 0 }, { 0.36, 1, "rest" }, { 0.49, 1, "rest" }, { 0.76, 0, "rest" } }), -- at the belt the arm hangs straight down
	under = path({ { 0.49, 0 }, { 0.76, 1, "rest" }, { 1.56, 1, "rest" }, { 1.80, 0, "rest" } }), -- so long it works at the gun
	leave = path({ { 0, WORK.hl }, { 0.10, WORK.hl }, { 0.28, V3(-0.60, -0.95, -1.35) } }),
	-- new magazine: way from its place in the gun, how it is turned (tilt, yaw, roll)
	magP = path({ { 0.50, V3(-0.55, -0.90, 0.40) }, { 0.66, V3(-0.50, -0.42, 0.42) }, { 0.77, V3(-0.44, -0.08, 0.37) }, { 0.84, V3(-0.42, -0.05, 0.32), "hit" }, { 0.89, V3(-0.42, -0.055, 0.29) }, { 0.93, V3(-0.47, -0.02, -0.04) }, { 0.99, V3(-0.68, -0.08, -0.42) }, { 1.07, V3(-0.74, -0.26, -0.48) }, { 1.17, V3(-0.42, -0.50, -0.30) }, { 1.27, V3(-0.04, -0.42, -0.17) }, { 1.355, V3(0, -0.15, -0.17), "hit" }, { 1.385, V3(0, -0.13, -0.13) }, { R.click, ZERO, "hit" } }),
	magR = path({ { 0.50, V3(0, 0, -40) }, { 0.77, V3(2, 0, -78) }, { 0.84, V3(2, 0, -83) }, { 0.89, V3(4, 2, -82) }, { 0.93, V3(2, 14, -76) }, { 0.99, V3(14, 16, -50) }, { 1.07, V3(24, 6, -28) }, { 1.17, V3(24, 2, -10) }, { 1.27, V3(22, 0, 0) }, { 1.355, V3(17, 0, 0), "hit" }, { 1.385, V3(13, 0, 0) }, { R.click, ZERO, "hit" } }),
	back = path({ { R.click, MAG + PALM }, { 1.47, MAG + PALM + V3(0, 0.03, 0) }, { 1.55, MAG + PALM, "rest" }, { 1.66, V3(-0.36, -0.72, -1.22) }, { 1.80, WORK.hl, "hit" } }),
	old = path({ { 0.84, 0 }, { 0.885, 3 }, { R.knock, 15 } }), -- the old one gives, then it is thrown out
	right = path({ { 0, WORK.hr }, { 1.58, WORK.hr, "rest" }, { 1.70, OVER }, { 1.83, BOLT, "hit" }, { 1.89, BOLT, "rest" }, { 2.00, BOLT + V3(0, 0.02, 0.42), "hit" }, { 2.05, BOLT + V3(-0.08, 0.04, 0.46) }, { 2.19, BACK }, { 2.36, WORK.hr, "hit" } }),
	rightElbow = path({ { 1.58, 0 }, { 1.84, 1, "rest" }, { 2.06, 1, "rest" }, { 2.36, 0, "rest" } }),
}
local HANG = V3(-1.40, 0.95, 0.02) -- back end of the left arm while it hangs
local RIBS = V3(-1.48, 0.55, 0.04) -- back end of the left arm while it works at the gun: on his shoulder, the hand is never far above it
local PULL = V3(1.50, 0.52, 0.06) -- back end of the right arm at the bolt

-- both hands while he reloads. In: seconds, gun, where hands and backs of the arms would be. Out: where they are now, the new magazine in his hand, how far the old one gave way
function Moves.hands(t, gun, hr, hl, er, el)
	local newMag, oldTilt
	if t > 1.58 and t < 2.36 then
		local k = math.clamp((t - 2.14) / 0.22, 0, 1)
		hr = (gun * PATH.right:at(t)):Lerp(hr, k * k * (3 - 2 * k)) -- back to where the hold has it by then
		er = er:Lerp(PULL, PATH.rightElbow:at(t))
	end
	if t >= R.click then
		if t < 1.80 then
			hl = gun * PATH.back:at(t)
		end
	elseif t > 0.10 then
		local on = PATH.on:at(t)
		local rot = turn(PATH.magR:at(math.max(t, R.grab)))
		if t < R.grab then -- it leaves the gun from wherever it holds it
			local k = math.clamp((t - 0.10) / 0.18, 0, 1)
			hl = PATH.belt:at(t):Lerp(hl:Lerp(gun * PATH.leave:at(t), k * k * (3 - 2 * k)), on)
		else
			hl = PATH.belt:at(t):Lerp(gun * (CF(MAG + PATH.magP:at(t)) * rot * PALM), on)
		end
		local front = math.clamp((hl.X + 1.25) / 0.35, 0, 1) -- in front of his chest the hand keeps this far away from it, else the arm sinks into the jacket
		hl += V3(0, 0, math.min(0, -1.02 - hl.Z) * front * front * (3 - 2 * front))
		el = el:Lerp(HANG, PATH.elbow:at(t))
		if t >= R.grab then
			newMag = CF(hl) * gun.Rotation * rot * CF(-PALM)
		end
	end
	oldTilt = t < R.knock and PATH.old:at(t) or nil
	if t > 0.49 and t < 1.80 then
		el = el:Lerp(RIBS, PATH.under:at(t))
	end
	return hr, hl, er, el, newMag, oldTilt
end

-- ===== the other guns: the same clockwork, other hands =====
-- One table per kit. length = seconds it is written for (the server may stretch it), work(t, long) = how much of the reload stance, gunP gunR head body(t) = small moves on top,
-- right(t) = 1 while the right hand is somewhere else, hands(...) as Moves.hands, steps = { second, sound or "mag" (the old one drops) }, throw = how the old one flies (gun axes)
local function zero()
	return ZERO
end
local function none()
	return 0
end
local BELT = V3(-1.16, -1.02, -0.50) -- the left hand at his belt
local function handsOf(P, palm, mag, grab, click, leave, home_) -- pistol and Uzi: magazine from the belt into the grip, straight up. palm = place of the hand under the magazine
	return function(t, gun, hr, hl, er, el)
		local newMag
		if t > P.away[1] and t < P.away[2] then
			local on = P.on:at(t) -- 1 = at the gun, 0 = at the belt
			local at = gun * (CF(mag + P.mag:at(math.max(t, grab))) * palm)
			if t >= click then -- it is in: the hand slaps it, then takes the slide, then its place again
				at = gun * P.after:at(t)
			elseif t < grab then
				local k = math.clamp((t - P.away[1]) / 0.16, 0, 1)
				at = hl:Lerp(gun * leave, k * k * (3 - 2 * k))
			end
			local back = math.clamp((t - home_) / math.max(P.away[2] - home_, 0.01), 0, 1)
			hl = BELT:Lerp(at, on):Lerp(hl, back * back * (3 - 2 * back))
			el = el:Lerp(HANG, P.elbow:at(t))
			if t >= grab and t < click then
				newMag = CF(hl) * gun.Rotation * CF(-palm)
			end
		end
		return hr, hl, er, el, newMag, nil
	end
end
local PIS = {
	away = { 0.10, 1.62 },
	work = path({ { 0, 0 }, { 0.26, 1, "rest" }, { 1.34, 1, "rest" }, { 1.74, 0, "rest" } }),
	on = path({ { 0, 1 }, { 0.10, 1, "rest" }, { 0.34, 0, "rest" }, { 0.52, 0, "rest" }, { 0.82, 1, "rest" } }),
	elbow = path({ { 0.10, 0 }, { 0.36, 1, "rest" }, { 0.50, 1, "rest" }, { 0.84, 0, "rest" } }),
	mag = path({ { 0.52, V3(-0.10, -1.05, 0.25) }, { 0.74, V3(-0.03, -0.70, 0.08) }, { 0.86, V3(0, -0.46, 0.02), "hit" }, { 0.90, V3(0, -0.42, 0.02) }, { 0.985, ZERO, "hit" } }),
	after = path({ { 0.985, V3(0, -0.52, 0.02) }, { 1.03, V3(0, -0.46, 0.02), "rest" }, { 1.16, V3(-0.26, 0.10, 0.18) }, { 1.24, V3(-0.12, 0.56, 0.14), "hit" }, { 1.29, V3(-0.12, 0.56, 0.16), "rest" }, { 1.37, V3(-0.12, 0.56, 0.44), "hit" }, { 1.44, V3(-0.26, 0.42, 0.50) }, { 1.62, V3(-0.30, -0.30, 0.12) } }), -- under the grip, over the slide, pulls it back
	gunP = path({ { 0, ZERO }, { 0.26, V3(0, 0.01, 0) }, { 0.90, ZERO }, { 0.99, V3(0, 0.09, 0), "hit" }, { 1.10, V3(0, -0.01, 0) }, { 1.29, ZERO }, { 1.37, V3(0, 0, 0.08), "hit" }, { 1.42, V3(0, 0.01, -0.05) }, { 1.55, ZERO }, { 1.8, ZERO } }),
	gunR = path({ { 0, ZERO }, { 0.24, V3(3, 0, 6) }, { 0.32, V3(-5, 0, -3) }, { 0.50, ZERO }, { 0.90, ZERO }, { 0.99, V3(7, 0, 3), "hit" }, { 1.12, V3(-1, 0, 0) }, { 1.29, ZERO }, { 1.37, V3(-6, 2, 2), "hit" }, { 1.42, V3(4, -1, -1) }, { 1.55, ZERO }, { 1.8, ZERO } }),
	head = path({ { 0, ZERO }, { 0.24, V3(-10, 6, 0) }, { 0.55, V3(-13, 10, 0) }, { 0.90, V3(-9, 3, 0) }, { 1.15, V3(-4, 0, 0) }, { 1.40, V3(2, 0, 0) }, { 1.8, ZERO } }),
	body = path({ { 0, ZERO }, { 0.36, V3(-4, 0, -3) }, { 0.60, V3(-3, 0, -2) }, { 0.90, ZERO }, { 0.99, V3(2, 0, 0) }, { 1.20, ZERO }, { 1.37, V3(1, 0, 1) }, { 1.55, ZERO }, { 1.8, ZERO } }),
}
local UZ = {
	away = { 0.12, 1.72 },
	work = path({ { 0, 0 }, { 0.30, 1, "rest" }, { 1.42, 1, "rest" }, { 1.88, 0, "rest" } }),
	on = path({ { 0, 1 }, { 0.12, 1, "rest" }, { 0.40, 0, "rest" }, { 0.60, 0, "rest" }, { 0.94, 1, "rest" } }),
	elbow = path({ { 0.12, 0 }, { 0.42, 1, "rest" }, { 0.58, 1, "rest" }, { 0.96, 0, "rest" } }),
	mag = path({ { 0.60, V3(-0.12, -1.20, 0.25) }, { 0.84, V3(-0.04, -0.98, 0.08) }, { 0.97, V3(0, -0.78, 0.02), "hit" }, { 1.02, V3(0, -0.72, 0.02) }, { 1.13, ZERO, "hit" } }),
	after = path({ { 1.13, V3(0.02, -0.62, 0) }, { 1.24, V3(0.02, -0.84, 0.02) }, { 1.33, V3(0.02, -0.60, 0), "hit" }, { 1.38, V3(0.02, -0.60, 0), "rest" }, { 1.72, V3(-0.16, -0.20, -0.55) } }), -- slaps it once
	gunP = path({ { 0, ZERO }, { 1.06, ZERO }, { 1.14, V3(0, 0.08, 0), "hit" }, { 1.24, V3(0, 0.01, 0) }, { 1.33, V3(0, 0.06, 0), "hit" }, { 1.46, ZERO }, { 2.0, ZERO } }),
	gunR = path({ { 0, ZERO }, { 0.28, V3(4, 0, 8) }, { 0.38, V3(-4, 0, -2) }, { 0.55, ZERO }, { 1.06, ZERO }, { 1.14, V3(6, 0, 3), "hit" }, { 1.24, V3(-1, 0, 0) }, { 1.33, V3(4, 0, 2), "hit" }, { 1.46, ZERO }, { 2.0, ZERO } }),
	head = path({ { 0, ZERO }, { 0.26, V3(-9, 6, 0) }, { 0.62, V3(-12, 10, 0) }, { 1.02, V3(-8, 3, 0) }, { 1.35, V3(0, 0, 0) }, { 2.0, ZERO } }),
	body = PIS.body,
}
-- 870, shell by shell: the gun lies across his belly with the loading port down, the left hand goes from the belt to the port and pushes with the thumb
local FIRST, SHELL = 0.45, 0.62
local LOAD = V3(0.02, -0.10, -0.86) -- where the hand pushes a shell in (gun space)
local SG = {
	round = path({ { 0, 0 }, { 0.05, 0, "rest" }, { 0.27, 1, "rest" }, { 0.45, 1, "rest" }, { 0.62, 0, "rest" } }), -- one shell: 0 = at the belt, 1 = at the port
	push = path({ { 0.24, V3(0, -0.16, 0.20) }, { 0.33, V3(0, -0.10, 0.12), "hit" }, { 0.44, V3(0, -0.02, -0.14), "hit" }, { 0.62, V3(0, -0.30, 0.10) } }),
	knock = path({ { 0, 0 }, { 0.32, 0 }, { 0.42, 1, "hit" }, { 0.50, 0 }, { 0.62, 0 } }),
}
local function shellAt(t, long) -- which moment of the shell he has in his hand now, or nil
	local u = t - FIRST
	return u > 0 and t < long - 0.04 and u % SHELL or nil
end
Moves.RELOADS = {
	rifle = {
		length = R.length, throw = V3(0, -3, -7), steps = { { R.knock, "mag" }, { R.knock - 0.053, "ak_knock" }, { R.click - 0.106, "ak_slam" }, { R.release - 0.14, "ak_bolt_back" }, { R.release - 0.004, "ak_bolt_fwd" } },
		work = function(t) return PATH.work:at(t) end, gunP = function(t) return PATH.gunP:at(t) end, gunR = function(t) return PATH.gunR:at(t) end,
		head = function(t) return PATH.head:at(t) end, body = function(t) return PATH.body:at(t) end, right = function(t) return PATH.rightElbow:at(t) end,
		hands = function(t, gun, hr, hl, er, el) return Moves.hands(t, gun, hr, hl, er, el) end,
	},
	pistol = {
		length = 1.8, throw = V3(0, -3.5, 0), steps = { { 0.27, "mag" }, { 0.26, "usp_mag_out" }, { 0.86, "usp_mag_in" }, { 1.30, "usp_slide_back" } },
		work = function(t) return PIS.work:at(t) end, gunP = function(t) return PIS.gunP:at(t) end, gunR = function(t) return PIS.gunR:at(t) end,
		head = function(t) return PIS.head:at(t) end, body = function(t) return PIS.body:at(t) end, right = none,
		hands = handsOf(PIS, V3(0, -0.52, 0.02), V3(0, 0.05, -0.012), 0.52, 0.985, V3(-0.42, -0.62, 0.10), 1.44),
	},
	uzi = {
		length = 2.0, throw = V3(0, -3.5, 0), steps = { { 0.32, "mag" }, { 0.27, "uzi_mag_out" }, { 1.01, "uzi_mag_in" }, { 1.32, "uzi_slap" } },
		work = function(t) return UZ.work:at(t) end, gunP = function(t) return UZ.gunP:at(t) end, gunR = function(t) return UZ.gunR:at(t) end,
		head = function(t) return UZ.head:at(t) end, body = function(t) return UZ.body:at(t) end, right = none,
		hands = handsOf(UZ, V3(0, -0.52, 0.02), V3(0.025, -0.10, -0.04), 0.60, 1.13, V3(-0.40, -0.70, -0.10), 1.40),
	},
	shotgun = {
		length = 1e9, first = FIRST, shells = SHELL, throw = ZERO, steps = { { 0.31, "sg_shell_a", every = true } }, -- steps with `every` come once per shell
		work = function(t, long)
			local a, b = math.clamp(t / 0.32, 0, 1), math.clamp((long - t) / 0.34, 0, 1)
			return a * a * (3 - 2 * a) * b * b * (3 - 2 * b)
		end,
		gunP = function(t, long)
			local u = shellAt(t, long)
			return u and V3(0, 0.05, -0.03) * SG.knock:at(u) or ZERO
		end,
		gunR = function(t, long)
			local u = shellAt(t, long)
			return u and V3(3.5, 0, 2) * SG.knock:at(u) or ZERO
		end,
		head = function(t, long)
			local u = shellAt(t, long)
			return u and V3(-4 - 5 * SG.round:at(u), 6 - 4 * SG.round:at(u), 0) or ZERO -- now and then up to you: that is in his eyes (SoldierLife)
		end,
		body = zero, right = none,
		hands = function(t, gun, hr, hl, er, el, long)
			local a = math.clamp((t - 0.12) / 0.30, 0, 1)
			local b = math.clamp((long - 0.02 - t) / 0.24, 0, 1)
			local away = a * a * (3 - 2 * a) * b * b * (3 - 2 * b)
			local u = shellAt(t, long)
			local on = u and SG.round:at(u) or 0
			local at = BELT:Lerp(gun * (LOAD + SG.push:at(math.clamp(u or 0.24, 0.24, 0.62))), on)
			return hr, hl:Lerp(at, away), er, el:Lerp(HANG, away * (1 - on) * 0.8), nil, nil
		end,
	},
}
-- A blow out of the dark (the bodyguard), the same clockwork: the gun goes up beside his ear and stays there for the 0.8 s in which his watch glows, then down, and he is away. contact = the moment it lands
do
	local S = {
		work = path({ { 0, 0 }, { 0.24, 1, "rest" }, { 0.98, 1, "rest" }, { 1.36, 0, "rest" } }),
		gunP = path({ { 0, ZERO }, { 0.24, ZERO, "rest" }, { 0.66, V3(0.03, 0.05, 0.10), "rest" }, { 0.76, V3(0.05, 0.10, 0.18), "rest" }, { 0.86, V3(-0.55, -0.95, -1.05), "hit" }, { 0.94, V3(-0.68, -1.12, -0.95), "rest" }, { 1.36, ZERO, "rest" } }),
		gunR = path({ { 0, ZERO }, { 0.66, V3(4, 0, 0), "rest" }, { 0.76, V3(10, 0, 0), "rest" }, { 0.86, V3(-86, 10, 0), "hit" }, { 0.94, V3(-98, 12, 0), "rest" }, { 1.36, ZERO, "rest" } }),
		head = path({ { 0, ZERO }, { 0.24, V3(5, 0, 0), "rest" }, { 0.76, V3(6, 4, 0), "rest" }, { 0.88, V3(-7, -4, 0), "hit" }, { 1.36, ZERO, "rest" } }),
		body = path({ { 0, ZERO }, { 0.24, V3(3, -9, 0), "rest" }, { 0.76, V3(4, -13, 0), "rest" }, { 0.86, V3(-13, 12, 0), "hit" }, { 0.94, V3(-15, 13, 0), "rest" }, { 1.36, ZERO, "rest" } }),
		off = path({ { 0, 0 }, { 0.22, 1, "rest" }, { 1.0, 1, "rest" }, { 1.32, 0, "rest" } }), -- the left hand lets go of the gun
		left = path({ { 0, V3(-0.95, -0.20, -1.25) }, { 0.24, V3(-0.85, 0.05, -1.45), "rest" }, { 0.70, V3(-0.75, 0.30, -1.62), "rest" }, { 0.86, V3(-0.95, 0.10, -1.35), "hit" }, { 1.32, V3(-0.95, -0.30, -1.20), "rest" } }),
	}
	Moves.STRIKE = {
		length = 1.36, contact = 0.86, strike = true, throw = ZERO, steps = {},
		work = function(t) return S.work:at(t) end, gunP = function(t) return S.gunP:at(t) end, gunR = function(t) return S.gunR:at(t) end,
		head = function(t) return S.head:at(t) end, body = function(t) return S.body:at(t) end, right = none,
		hands = function(t, gun, hr, hl, er, el)
			return hr, hl:Lerp(S.left:at(t), S.off:at(t)), er, el, nil, nil
		end,
	}
end
Moves.PUMP = { { 0.24, "sg_pump_back" }, { 0.43, "sg_pump_fwd" } } -- after a shot of the 870: sound at this second
local STROKE = path({ { 0, 0 }, { 0.30, 0, "rest" }, { 0.40, 1, "hit" }, { 0.46, 1, "rest" }, { 0.56, 0, "hit" } })
function Moves.pump(t) -- 0 = in front, 1 = all the way back
	return t < 0.58 and t > 0.28 and STROKE:at(t) or 0
end

-- ===== the pose of a living soldier =====
-- s: aim 0..1, twist = how far the target is to his left, pitch = up / down to the target (both radians), kick = recoil, breath (radians), reload = seconds (of 2.6) or nil,
--    swing = legs (radians), open = feet apart (radians), bob = studs, kneel 0..1 = down on one knee
-- returns the C0 of every joint, newMag = magazine in the left hand (torso space) or nil, oldTilt = how far the old one gave way (degrees)
function Moves.pose(s)
	local st = mix(IDLE, AIM, s.aim)
	local t = s.reload
	local work = t and PATH.work:at(t) or 0
	if work > 0 then
		st = mix(st, WORK, work)
	end
	local k = s.kick or 0
	-- the chest stays straight over the legs, it only leans a little with him. Head, gun and arms do the looking
	local look = s.pitch * (1 - 0.75 * work)
	local body = t and PATH.body:at(t) or ZERO
	local lean = CFrame.Angles(look * 0.10 - k * 0.04, 0, 0)
	local root = lean * turn(V3(body.X, body.Y * 0.3, body.Z))
	-- the gun turns to the target around his neck and up and down around the shoulders. Not aiming it stays in front of the chest
	local side = lean:Inverse() * CFrame.Angles(0, math.clamp(s.twist, -RIGHT, LEFT) * s.aim * (1 - work), 0)
	local reach = 0.505 + 0.495 * s.aim
	local lift = CF(0, 0.55, 0) * side * CFrame.Angles(look * reach + k * 0.09 + s.breath, 0, 0) * CF(0, 0, k * 0.12 + math.max(0, look) * 0.34 * s.aim) * CF(0, -0.55, 0)
	local gun = lift * st.gun
	lift *= side:Inverse() -- for the shoulders: only up and down
	local half, more = lift:Lerp(CFrame.identity, 0.5), lift:Lerp(CFrame.identity, 0.3) -- the shoulders give a part of it
	if t then
		local g = PATH.gunR:at(t)
		gun = CF(PATH.gunP:at(t)) * gun * turn(g)
	end
	local hr, hl, er, el = gun * st.hr, gun * st.hl, half * st.er, more * st.el
	local newMag, oldTilt
	if t then
		hr, hl, er, el, newMag, oldTilt = Moves.hands(t, gun, hr, hl, er, el)
	end
	local rs, ls = arm(er, hr), arm(el, hl)
	local kn = s.kneel or 0
	local down = CF(0, -(s.bob or 0), 0)
	local sunk = CF(0, -KNEEL_SINK * kn, 0) * down * root
	local seat = sunk:Inverse() * down -- the legs stay on the ground when the body goes down
	local legR = HIP_R * CF(0, 1, 0) * CFrame.Angles(s.swing or 0, 0, s.open or 0) * CF(0, -1, 0)
	local legL = HIP_L * CF(0, 1, 0) * CFrame.Angles(-(s.swing or 0), 0, -(s.open or 0)) * CF(0, -1, 0)
	if kn > 0 then
		legR, legL = legR:Lerp(KNEEL_R, kn), legL:Lerp(KNEEL_L, kn)
	end
	local head = t and PATH.head:at(t) or ZERO
	return {
		root = sunk,
		neck = CF(st.neck.Position) * lean:Inverse() * CFrame.Angles(0, math.clamp(s.twist, -HEAD, HEAD) * (1 - 0.7 * work), 0) * st.neck.Rotation * CFrame.Angles(look * 0.92 + s.breath * 0.5, 0, 0) * turn(head),
		rs = rs, ls = ls, gun = rs:Inverse() * gun,
		rh = seat * legR,
		lh = seat * legL,
		newMag = newMag, oldTilt = oldTilt,
	}
end
function Moves.magInGun(oldTilt) -- the magazine in the gun (gun space), rocked out by some degrees
	return CF(MAG) * CFrame.Angles(rad(oldTilt or 0), 0, 0)
end
Moves.MAG = MAG
-- the building stones, for SoldierLife (the living, walking, breathing man)
Moves.IDLE, Moves.AIM, Moves.WORK, Moves.PATH = IDLE, AIM, WORK, PATH
Moves.HEAD = HEAD
Moves.BOLT, Moves.PULL, Moves.OVER, Moves.BACK = BOLT, PULL, OVER, BACK
Moves.arm, Moves.turn = arm, turn

-- ===== falls =====
-- He falls toward `dir` (degrees from his front, 0 = on his face, 90 = to his right, 180 = on his back). Keys (seconds, value):
--   way = studs along dir, high = middle of the chest above the ground, tilt = how far he tips over, twist = turn around his own long axis,
--   sway = tips to the side, head (nod, turn, tilt), ra / la = arms (forward, 0, out), rl / ll = legs (forward, 0, out). The ground pushes him up by itself.
local FALLS = {
	-- shot from the front: thrown back, a step that does not hold, sits into nothing, flat on the back, head last
	back = { dir = 180, length = 1.35,
		way = { { 0, 0 }, { 0.07, 0.12 }, { 0.24, 0.50 }, { 0.44, 1.05 }, { 0.72, 1.95 }, { 1.0, 2.05, "rest" } },
		high = { { 0, 3 }, { 0.07, 2.98 }, { 0.24, 2.78 }, { 0.44, 2.10 }, { 0.62, 1.12 }, { 0.72, 0.30 }, { 1.2, 0.30 } },
		tilt = { { 0, 0 }, { 0.07, 8 }, { 0.24, 17 }, { 0.44, 36 }, { 0.62, 68 }, { 0.72, 92, "hit" }, { 0.80, 86 }, { 0.90, 90, "hit" }, { 1.2, 90 } },
		twist = { { 0, 0 }, { 0.2, 6 }, { 0.56, 15 }, { 0.72, 9 }, { 0.90, 0, "hit" } },
		sway = { { 0, 0 }, { 0.24, 4 }, { 0.5, 6 }, { 0.72, 0 } },
		head = { { 0, ZERO }, { 0.06, V3(-18, 0, 0) }, { 0.18, V3(16, 6, 0) }, { 0.45, V3(-22, 8, 4) }, { 0.70, V3(-24, 8, 4) }, { 0.79, V3(6, 12, 4), "hit" }, { 0.87, V3(-4, 16, 5) }, { 1.0, V3(2, 20, 6) }, { 1.3, V3(2, 22, 7), "rest" } },
		ra = { { 0, V3(60, 0, 10) }, { 0.10, V3(80, 0, 14) }, { 0.32, V3(52, 0, 36) }, { 0.60, V3(66, 0, 56) }, { 0.80, V3(0, 0, 70), "hit" }, { 0.88, V3(9, 0, 68) }, { 0.98, V3(0, 0, 70), "hit" }, { 1.3, V3(0, 0, 70) } },
		la = { { 0, V3(60, 0, -10) }, { 0.12, V3(74, 0, -8) }, { 0.34, V3(40, 0, -30) }, { 0.62, V3(58, 0, -30) }, { 0.86, V3(0, 0, -34), "hit" }, { 0.94, V3(7, 0, -33) }, { 1.03, V3(0, 0, -34), "hit" }, { 1.3, V3(0, 0, -34) } },
		rl = { { 0, ZERO }, { 0.12, V3(8, 0, 2) }, { 0.26, V3(-14, 0, 3) }, { 0.46, V3(36, 0, 5) }, { 0.70, V3(44, 0, 6) }, { 0.90, V3(0, 0, 9), "hit" }, { 0.97, V3(6, 0, 9) }, { 1.06, V3(0, 0, 9), "hit" }, { 1.3, V3(0, 0, 9) } },
		ll = { { 0, ZERO }, { 0.12, V3(16, 0, -2) }, { 0.26, V3(30, 0, -3) }, { 0.46, V3(50, 0, -5) }, { 0.72, V3(34, 0, -10) }, { 0.86, V3(0, 0, -16), "hit" }, { 1.3, V3(0, 0, -16) } } },
	-- shot from behind: arched forward, down on the knees, hangs there for a moment, then on his face
	front = { dir = 0, length = 1.55,
		way = { { 0, 0 }, { 0.08, 0.14 }, { 0.32, 0.42 }, { 0.50, 0.50 }, { 0.72, 0.95 }, { 0.98, 1.95 }, { 1.2, 2.02, "rest" } },
		high = { { 0, 3 }, { 0.08, 2.98 }, { 0.32, 1.95, "hit" }, { 0.50, 1.95 }, { 0.72, 1.70 }, { 0.98, 0.30 }, { 1.4, 0.30 } },
		tilt = { { 0, 0 }, { 0.08, -7 }, { 0.32, 2 }, { 0.40, 9 }, { 0.54, 12 }, { 0.74, 38 }, { 0.98, 91, "hit" }, { 1.06, 86 }, { 1.15, 90, "hit" }, { 1.4, 90 } },
		twist = { { 0, 0 }, { 0.5, -5 }, { 0.84, -14 }, { 0.98, -8 }, { 1.12, 0, "hit" } },
		sway = { { 0, 0 }, { 0.36, 4 }, { 0.6, 7 }, { 0.98, 0 } },
		head = { { 0, ZERO }, { 0.07, V3(20, 0, 0) }, { 0.24, V3(-10, 0, 0) }, { 0.38, V3(-34, 4, 4), "hit" }, { 0.52, V3(-28, 6, 6) }, { 0.92, V3(14, 20, 6) }, { 1.03, V3(2, 40, 0), "hit" }, { 1.4, V3(2, 46, 0) } },
		ra = { { 0, V3(50, 0, 10) }, { 0.10, V3(24, 0, 22) }, { 0.32, V3(6, 0, 16) }, { 0.42, V3(20, 0, 10) }, { 0.58, V3(16, 0, 10) }, { 0.86, V3(46, 0, 62) }, { 1.00, V3(0, 0, 112), "hit" }, { 1.08, V3(-6, 0, 110) }, { 1.18, V3(0, 0, 112), "hit" }, { 1.4, V3(0, 0, 112) } },
		la = { { 0, V3(50, 0, -10) }, { 0.12, V3(20, 0, -20) }, { 0.34, V3(2, 0, -12) }, { 0.46, V3(17, 0, -8) }, { 0.60, V3(14, 0, -8) }, { 0.88, V3(24, 0, -26) }, { 1.04, V3(0, 0, -30), "hit" }, { 1.4, V3(0, 0, -30) } },
		rl = { { 0, ZERO }, { 0.12, V3(-20, 0, 2) }, { 0.32, V3(-92, 0, 6), "hit" }, { 0.54, V3(-101, 0, 6) }, { 0.74, V3(-126, 0, 7) }, { 0.86, V3(-60, 0, 7) }, { 0.98, V3(-12, 0, 7) }, { 1.10, V3(0, 0, 7), "hit" }, { 1.4, V3(0, 0, 7) } },
		ll = { { 0, ZERO }, { 0.14, V3(-14, 0, -2) }, { 0.35, V3(-92, 0, -8), "hit" }, { 0.54, V3(-101, 0, -8) }, { 0.74, V3(-126, 0, -9) }, { 0.88, V3(-52, 0, -10) }, { 1.00, V3(-16, 0, -12) }, { 1.14, V3(0, 0, -13), "hit" }, { 1.4, V3(0, 0, -13) } } },
	-- shot in the side: spun around, one leg gives, on the side, rolls on the back
	side = { dir = 90, length = 1.45,
		way = { { 0, 0 }, { 0.07, 0.14 }, { 0.26, 0.55 }, { 0.48, 1.20 }, { 0.70, 1.95 }, { 1.0, 2.15 }, { 1.2, 2.18, "rest" } },
		high = { { 0, 3 }, { 0.07, 2.98 }, { 0.26, 2.72 }, { 0.48, 1.95 }, { 0.70, 0.60 }, { 0.95, 0.35 }, { 1.4, 0.30 } },
		tilt = { { 0, 0 }, { 0.07, 7 }, { 0.26, 17 }, { 0.48, 44 }, { 0.70, 90, "hit" }, { 0.78, 85 }, { 0.88, 90, "hit" }, { 1.4, 90 } },
		twist = { { 0, 0 }, { 0.09, 12 }, { 0.30, 30 }, { 0.70, 42 }, { 0.84, 56 }, { 1.06, 91, "hit" }, { 1.14, 87 }, { 1.24, 90, "rest" } },
		sway = { { 0, 0 }, { 0.26, -5 }, { 0.5, -6 }, { 0.72, 0 } },
		head = { { 0, ZERO }, { 0.06, V3(4, -8, -20) }, { 0.20, V3(0, 6, 14) }, { 0.50, V3(-8, 4, 16) }, { 0.72, V3(-4, 0, 18) }, { 0.80, V3(0, 0, -8), "hit" }, { 1.02, V3(-6, 0, -4) }, { 1.12, V3(4, -14, -4), "hit" }, { 1.4, V3(3, -20, -5) } },
		ra = { { 0, V3(55, 0, 10) }, { 0.10, V3(70, 0, 30) }, { 0.34, V3(48, 0, 50) }, { 0.66, V3(84, 0, 30) }, { 0.90, V3(60, 0, 34) }, { 1.10, V3(0, 0, 58), "hit" }, { 1.4, V3(0, 0, 58) } },
		la = { { 0, V3(55, 0, -10) }, { 0.12, V3(34, 0, -40) }, { 0.34, V3(10, 0, -62) }, { 0.60, V3(30, 0, -48) }, { 0.78, V3(44, 0, -14) }, { 1.00, V3(30, 0, -26) }, { 1.16, V3(0, 0, -44), "hit" }, { 1.24, V3(8, 0, -43) }, { 1.32, V3(0, 0, -44), "hit" } },
		rl = { { 0, ZERO }, { 0.14, V3(-6, 0, 2) }, { 0.32, V3(-26, 0, 2) }, { 0.56, V3(-44, 0, 4) }, { 0.74, V3(-24, 0, 4) }, { 1.10, V3(0, 0, 8), "hit" }, { 1.4, V3(0, 0, 8) } },
		ll = { { 0, ZERO }, { 0.14, V3(12, 0, -4) }, { 0.32, V3(22, 0, -16) }, { 0.56, V3(26, 0, -24) }, { 0.76, V3(18, 0, -6) }, { 1.00, V3(16, 0, -8) }, { 1.18, V3(0, 0, -14), "hit" }, { 1.4, V3(0, 0, -14) } } },
	-- hit in the head: the strings are cut. Straight down, over the folded legs, back and to the side
	drop = { dir = 152, length = 1.15,
		way = { { 0, 0 }, { 0.10, 0.06 }, { 0.30, 0.28 }, { 0.58, 1.10 }, { 0.8, 1.22, "rest" } },
		high = { { 0, 3 }, { 0.05, 3.0 }, { 0.30, 1.95 }, { 0.44, 1.45 }, { 0.58, 0.30 }, { 1.1, 0.30 } },
		tilt = { { 0, 0 }, { 0.05, 5 }, { 0.30, 22 }, { 0.44, 52 }, { 0.58, 93, "hit" }, { 0.65, 86 }, { 0.74, 90, "hit" }, { 1.1, 90 } },
		twist = { { 0, 0 }, { 0.3, 14 }, { 0.46, 42 }, { 0.60, 37 }, { 0.75, 28, "hit" } },
		sway = { { 0, 0 }, { 0.3, -9 }, { 0.58, 0 } },
		head = { { 0, ZERO }, { 0.045, V3(38, 6, 4), "hit" }, { 0.16, V3(16, 10, 8) }, { 0.34, V3(-20, 12, 14) }, { 0.56, V3(-16, 10, 12) }, { 0.64, V3(8, 14, 6), "hit" }, { 0.72, V3(-3, 22, 6) }, { 0.84, V3(2, 27, 5), "rest" } },
		ra = { { 0, V3(60, 0, 10) }, { 0.08, V3(58, 0, 12) }, { 0.30, V3(14, 0, 22) }, { 0.50, V3(36, 0, 46) }, { 0.66, V3(0, 0, 82), "hit" }, { 0.73, V3(8, 0, 80) }, { 0.82, V3(0, 0, 82), "hit" } },
		la = { { 0, V3(60, 0, -10) }, { 0.10, V3(54, 0, -8) }, { 0.32, V3(8, 0, -14) }, { 0.52, V3(26, 0, -22) }, { 0.70, V3(0, 0, -26), "hit" }, { 1.0, V3(0, 0, -26) } },
		rl = { { 0, ZERO }, { 0.12, V3(12, 0, 4) }, { 0.30, V3(66, 0, 10) }, { 0.46, V3(76, 0, 14) }, { 0.62, V3(40, 0, 16) }, { 0.78, V3(0, 0, 18), "hit" }, { 1.0, V3(0, 0, 18) } },
		ll = { { 0, ZERO }, { 0.12, V3(18, 0, -4) }, { 0.30, V3(74, 0, -8) }, { 0.46, V3(80, 0, -10) }, { 0.58, V3(54, 0, -9) }, { 0.71, V3(0, 0, -7), "hit" }, { 1.0, V3(0, 0, -7) } } },
	-- shot from the front, does not fly: sits down hard, stays like that for a breath, then sinks back
	sit = { dir = 180, length = 1.75,
		way = { { 0, 0 }, { 0.07, 0.10 }, { 0.30, 0.45 }, { 0.42, 0.62, "hit" }, { 0.70, 0.72 }, { 0.92, 1.10 }, { 1.16, 1.75 }, { 1.4, 1.80, "rest" } },
		high = { { 0, 3 }, { 0.07, 2.97 }, { 0.24, 2.40 }, { 0.42, 1.05, "hit" }, { 0.70, 1.0 }, { 0.92, 0.9 }, { 1.16, 0.30 }, { 1.6, 0.30 } },
		tilt = { { 0, 0 }, { 0.07, 6 }, { 0.26, 8 }, { 0.42, 16 }, { 0.52, 4 }, { 0.70, 8 }, { 0.92, 34 }, { 1.16, 92, "hit" }, { 1.24, 86 }, { 1.33, 90, "hit" }, { 1.6, 90 } },
		twist = { { 0, 0 }, { 0.4, -5 }, { 1.02, -16 }, { 1.16, -9 }, { 1.32, 0, "hit" } },
		sway = { { 0, 0 }, { 0.42, -3 }, { 0.70, -9 }, { 0.92, -9 }, { 1.16, 0 } },
		head = { { 0, ZERO }, { 0.06, V3(-20, 0, 0) }, { 0.20, V3(10, 0, 0) }, { 0.44, V3(-26, -4, -4), "hit" }, { 0.56, V3(-14, -6, -4) }, { 0.80, V3(-30, -8, -8) }, { 1.12, V3(-22, -8, -6) }, { 1.22, V3(6, -10, -4), "hit" }, { 1.30, V3(-3, -14, -4) }, { 1.44, V3(3, -26, -6), "rest" } },
		ra = { { 0, V3(60, 0, 10) }, { 0.12, V3(72, 0, 12) }, { 0.34, V3(24, 0, 26) }, { 0.46, V3(-8, 0, 28), "hit" }, { 0.70, V3(-10, 0, 26) }, { 0.98, V3(26, 0, 40) }, { 1.24, V3(0, 0, 48), "hit" }, { 1.6, V3(0, 0, 48) } },
		la = { { 0, V3(60, 0, -10) }, { 0.12, V3(66, 0, -4) }, { 0.36, V3(56, 0, 14) }, { 0.52, V3(48, 0, 22) }, { 0.86, V3(44, 0, 20) }, { 1.10, V3(50, 0, 6) }, { 1.30, V3(0, 0, -20), "hit" }, { 1.6, V3(0, 0, -20) } },
		rl = { { 0, ZERO }, { 0.14, V3(20, 0, 2) }, { 0.28, V3(56, 0, 5) }, { 0.42, V3(96, 0, 8), "hit" }, { 0.52, V3(88, 0, 8) }, { 0.70, V3(92, 0, 9) }, { 0.92, V3(66, 0, 10) }, { 1.16, V3(6, 0, 11) }, { 1.24, V3(0, 0, 11), "hit" }, { 1.6, V3(0, 0, 11) } },
		ll = { { 0, ZERO }, { 0.14, V3(26, 0, -2) }, { 0.28, V3(60, 0, -6) }, { 0.45, V3(94, 0, -14), "hit" }, { 0.55, V3(88, 0, -14) }, { 0.70, V3(92, 0, -15) }, { 0.92, V3(64, 0, -15) }, { 1.14, V3(10, 0, -16) }, { 1.28, V3(0, 0, -17), "hit" }, { 1.6, V3(0, 0, -17) } } },
}
Moves.FALLS = {}
for name, f in pairs(FALLS) do
	Moves.FALLS[name] = f.length
	for k, v in pairs(f) do
		if type(v) == "table" then
			f[k] = path(v)
		end
	end
end
local HALF = { torso = V3(1, 1, 0.5), limb = V3(0.5, 1, 0.5), head = V3(0.36, 0.5, 0.36) } -- the head is round, it may sink in a little
local function lowest(cf, h) -- lowest corner of a block
	return cf.Y - math.abs(cf.RightVector.Y) * h.X - math.abs(cf.UpVector.Y) * h.Y - math.abs(cf.LookVector.Y) * h.Z
end
-- name = which fall, t = seconds since the hit, side = 1 or -1 (mirrored left / right)
-- returns the C0 of every joint; the middle of the HumanoidRootPart is 3 studs above the ground, he looks to -z
function Moves.fall(name, t, side)
	local f = FALLS[name]
	local dir = rad(f.dir) * side
	local u = V3(math.sin(dir), 0, -math.cos(dir)) -- where his head goes
	local tilt, sway = rad(f.tilt:at(t)), rad(f.sway:at(t)) * side
	local axis = Vector3.yAxis:Cross(u)
	local rot = CFrame.fromAxisAngle(u, sway) * CFrame.fromAxisAngle(axis, tilt) * CFrame.Angles(0, rad(f.twist:at(t)) * side, 0)
	local function limb(key, x, y, drop, other)
		local v = f[side > 0 and key or other]:at(t)
		return CF(x, y, 0) * CFrame.fromOrientation(rad(v.X), 0, rad(v.Z) * side) * CF(0, -drop, 0)
	end
	local rs, ls = limb("ra", 1.5, 0.5, 0.5, "la"), limb("la", -1.5, 0.5, 0.5, "ra")
	local rh, lh = limb("rl", 0.5, -1, 1, "ll"), limb("ll", -0.5, -1, 1, "rl")
	local h = f.head:at(t)
	local neck = CF(0, 1, 0) * CFrame.fromOrientation(rad(h.X), rad(h.Y) * side, rad(h.Z) * side) * CF(0, 0.5, 0)
	local way, high = f.way:at(t), f.high:at(t)
	local torso = CF(u * way + V3(0, high, 0)) * rot
	local low = lowest(torso, HALF.torso)
	for _, l in ipairs({ rs, ls, rh, lh }) do
		low = math.min(low, lowest(torso * l, HALF.limb))
	end
	low = math.min(low, lowest(torso * neck, HALF.head))
	if low < 0 then -- the ground holds him
		torso = torso + V3(0, -low, 0)
	end
	return { root = CF(0, -3, 0) * torso, neck = neck, rs = rs, ls = ls, rh = rh, lh = lh }, u, way
end

return Moves
