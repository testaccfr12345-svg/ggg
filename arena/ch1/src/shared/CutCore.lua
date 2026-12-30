-- THE HIT: a film as maths (ReplicatedStorage.CutCore): which shot, camera with a real hand, black, eyelids, the packed acting. Everything is a function of the time,
-- so it looks the same at 30 and at 60 pictures a second. No Instances in here, plain luau can run it too.
-- Core.hand(t, seed, gain) -> degrees up, side | Core.E(t, a, b) -> 0..1 soft | Core.shotAt(shots, T) -> shot, index from 0, seconds inside (nil after the end)
-- Core.black(T, rows), Core.lids(T, rows) -> 0..1 | Core.camera(shot, index, t) -> CFrame, lens of the 2.2 : 1 picture | Core.aim(pos, look, t, seed, gain) -> CFrame
-- Core.screen(lens, width, height) -> field of view for this screen, height of one bar | Core.actors(tracks, buffer) -> [shot][who] | Core.pose(track, t, list) -> 6 CFrames or nil
local Core = {}
local sin, rad, TAU = math.sin, math.rad, 2 * math.pi
local PICTURE = 2.2 -- width : height of the film

local function soft(u)
	return u * u * (3 - 2 * u)
end

-- a man holding a camera (measured: Unity "Handheld normal mild", turns only). degrees up/down and left/right
function Core.hand(t, seed, gain)
	local s = seed * 1.7
	local up = 1.26 * sin(TAU * 0.15 * t + s) + 0.72 * sin(TAU * 0.8 * t + s * 2.1) + 0.18 * sin(TAU * 1.2 * t + s * 3.3)
	local side = 0.9 * sin(TAU * 0.1 * t + s * 1.3) + 0.36 * sin(TAU * 0.75 * t + s * 0.7) + 0.144 * sin(TAU * 1.5 * t + s * 2.7)
	return up * gain, side * gain
end

-- soft from 0 to 1 between a and b
function Core.E(t, a, b)
	return soft(math.clamp((t - a) / (b - a), 0, 1))
end

-- which shot is on at film time T: shot, index from 0, seconds inside it. In a black gap the shot before stays (Core.black hides it), after the end nil
function Core.shotAt(shots, T)
	local n = #shots
	if T >= shots[n].at + shots[n].len then
		return nil
	end
	local i = 1
	while i < n and shots[i + 1].at <= T + 1e-6 do
		i += 1
	end
	return shots[i], i - 1, math.min(T - shots[i].at, shots[i].len)
end

-- how black the picture is, 0 to 1. list = Shots.black: { black from, black until, seconds of going dark before it, seconds of opening after it }
function Core.black(T, list)
	local v = 0
	for _, r in list or {} do
		if T >= r[1] - r[3] and T < r[2] + r[4] then
			local k = 1
			if T < r[1] then
				k = Core.E(T, r[1] - r[3], r[1])
			elseif T >= r[2] then
				k = r[4] > 0 and 1 - Core.E(T, r[2], r[2] + r[4]) or 0
			end
			v = math.max(v, k)
		end
	end
	return v
end

-- eyelids: how far the two black lids are closed, 0 to 1. list = Shots.lids: { starts to shut, shut, open again }
function Core.lids(T, list)
	local v = 0
	for _, r in list or {} do
		v = math.max(v, Core.E(T, r[1], r[2]) * (1 - Core.E(T, r[2], r[3])))
	end
	return v
end

-- a camera at pos that looks at a point, held by a living hand (gain 0 = a stand)
function Core.aim(pos, look, t, seed, gain)
	local up, side = Core.hand(t, seed, gain)
	local dir = CFrame.Angles(0, rad(side), 0):VectorToWorldSpace((look - pos).Unit)
	local right = dir:Cross(Vector3.yAxis)
	right = right.Magnitude > 1e-3 and right.Unit or Vector3.xAxis
	dir = CFrame.fromAxisAngle(right, rad(up)):VectorToWorldSpace(dir)
	return CFrame.fromMatrix(pos, right, right:Cross(dir), -dir)
end

-- shot = one line of Shots, index = its place in the list from 0, t = seconds inside the shot. gives CFrame, field of view of the 2.2 : 1 picture
function Core.camera(shot, index, t)
	local keys = shot.keys
	local i = 1
	while i < #keys and keys[i + 1][1] <= t + 1e-6 do
		i += 1
	end
	local a, b = keys[i], keys[i + 1]
	local pos, look, fov = a[2], a[3], a[4]
	if b then
		local u = (t - a[1]) / (b[1] - a[1])
		if #keys > 2 then -- a move with stops is soft, a slow dolly is even
			u = soft(u)
		end
		pos, look, fov = pos:Lerp(b[2], u), look:Lerp(b[3], u), fov + (b[4] - fov) * u
	end
	return Core.aim(pos, look, shot.at + t, index, shot.hand), fov
end

-- the same picture on every screen: vertical field of view for this screen, height of one black bar (share of the screen)
function Core.screen(fov, width, height)
	local aspect = width / height
	if aspect >= PICTURE * 0.95 then -- phones: the whole screen. An iPhone 11 (2.16) loses a hair at the sides, longer ones see a little more. A bar of three points would look like a fault
		return fov, 0
	end
	return math.deg(2 * math.atan(math.tan(rad(fov) / 2) * PICTURE / aspect)), (1 - aspect / PICTURE) / 2
end

-- the packed acting: bytes = buffer with the unpacked numbers
function Core.actors(tracks, bytes)
	local out = {}
	for _, tr in ipairs(tracks) do
		local shot, who, first, n, p, k3 = tr[1], tr[2], tr[3], tr[4], tr[5], tr[6] or 256 -- k3 = parts of a stud
		local num = table.create(n * 36, 0)
		for row = 1, 36 do
			local v = 0
			for i = 0, n - 1 do
				v = (v + buffer.readi16(bytes, p) + 32768) % 65536 - 32768
				num[i * 36 + row] = v
				p += 2
			end
		end
		local frames = table.create(n)
		for i = 0, n - 1 do
			local f, o = table.create(6), i * 36
			for k = 1, 6 do
				local turn = Vector3.new(num[o + 4], num[o + 5], num[o + 6]) * (math.pi / 32767)
				local a = turn.Magnitude
				local cf = CFrame.new(num[o + 1] / k3, num[o + 2] / k3, num[o + 3] / k3)
				f[k] = a > 1e-5 and cf * CFrame.fromAxisAngle(turn / a, a) or cf
				o += 6
			end
			frames[i + 1] = f
		end
		out[shot] = out[shot] or {}
		out[shot][who] = { first = first, frames = frames, rate = tr[6] and 60 or 30 } -- CutData4 has 60 pictures a second
	end
	return out
end

-- six block positions of one man at t (seconds inside the shot), nil when he is not in the picture. writes into list
function Core.pose(track, t, list)
	local f = t * (track.rate or 30) - track.first
	local n = #track.frames
	if f < -0.5 or f > n - 0.5 then
		return nil
	end
	f = math.clamp(f, 0, n - 1)
	local i = math.floor(f)
	local a, b = track.frames[i + 1], track.frames[math.min(i + 2, n)]
	for k = 1, 6 do
		list[k] = a[k]:Lerp(b[k], f - i)
	end
	return list
end

return Core
