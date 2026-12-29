-- THE HIT: corrections of the film LIGHT made by hand (ReplicatedStorage.ShotFix, Film puts them over Shots and the acting, which are made by film/lab). Owner, 29 Dec 2026: "check it frame by frame and fix every bug".
--   cams[shot] = keys like in Shots · pose[shot][who] = function(second, six blocks, how he stands at the end) -> is he there · arms[shot] = { who } both his arms hang, he does not reach through his own head
local V = Vector3.new
local rad = math.rad
local function soft(t, a, b)
	local q = math.clamp((t - a) / (b - a), 0, 1)
	return q * q * (3 - 2 * q)
end
-- He gets out of the car (S04). The recording was a statue that slid down in front of the door (owner, 30 Dec 2026: "catch every slightest bug"). Head first out of the dark, one boot on the street, the other, then he stands up and turns
local OUT = { -- second, middle of the chest, how far he bends forward, how far he has turned to the shop
	{ 1.72, V(1.75, 2.30, 10.1), 38, 0 },
	{ 1.98, V(1.75, 2.28, 9.35), 44, 0 },
	{ 2.28, V(1.78, 2.42, 8.25), 48, 6 },
	{ 2.60, V(1.82, 2.74, 7.45), 32, 26 },
	{ 2.92, V(1.83, 3.08, 7.16), 6, 52 },
	{ 3.12, V(1.83, 3.04, 7.16), 0, 60 },
}
local function getsOut(t, pose, last) -- last = how he stands at the end
	if t < OUT[1][1] then
		return false
	end
	local i = 1
	while i < #OUT - 1 and t > OUT[i + 1][1] do
		i += 1
	end
	local a, b, n = OUT[i], OUT[i + 1], OUT[math.min(i + 2, #OUT)]
	local m = OUT[math.max(i - 1, 1)]
	local q = math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1)
	local function through(k) -- one curve through all of them, no stop in between
		local p0, p1, p2, p3 = m[k], a[k], b[k], n[k]
		return (p1 * 2 + (p2 - p0) * q + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * (q * q) + (p1 * 3 - p0 - p2 * 3 + p3) * (q * q * q)) * 0.5
	end
	local chest = CFrame.new(through(2)) * CFrame.Angles(0, rad(through(4)), 0) * CFrame.Angles(-rad(through(3)), 0, 0)
	local whole = soft(t, 2.75, 3.15)
	local torso = chest:Lerp(last[1], whole)
	local bend = rad(through(3))
	local free = 1 - soft(t, 2.45, 3.05)
	local function limb(k, side, turn)
		return (torso * CFrame.new(1.5 * side, 0.5, 0) * CFrame.Angles(turn, 0, rad(6 * side) * free) * CFrame.new(0, -0.5, 0)):Lerp(torso * last[1]:ToObjectSpace(last[k]), whole)
	end
	local head = torso * CFrame.new(0, 1, 0) * CFrame.Angles(math.min(bend * 0.5, 0.24), 0, 0) * CFrame.new(0, 0.5, 0)
	local r, l = limb(3, 1, bend + 0.5 * free), limb(4, -1, bend + 0.15 * free) -- they hang, the right one reaches for the frame
	local function leg(k, side, from, till) -- a boot goes over the sill to its place on the street and stays there. The leg ends in the hip
		local down = soft(t, from, till)
		local foot = last[k] * V(0, -1, 0)
		local inside = V(1.75 + 0.5 * side, 1.0, 8.6)
		local at = inside:Lerp(foot, down) + V(0, 0.55 * math.sin(down * math.pi), 0)
		local hip = torso * V(0.5 * side, -1, 0)
		local up = hip - at
		up = up.Magnitude > 0.3 and up.Unit or Vector3.yAxis
		local look = torso.LookVector
		local right = look:Cross(up)
		right = right.Magnitude > 0.05 and right.Unit or torso.RightVector
		return CFrame.fromMatrix(at + up, right, up):Lerp(last[k], whole)
	end
	pose[5], pose[6] = leg(5, 1, 1.85, 2.2), leg(6, -1, 2.15, 2.5)
	pose[1], pose[2], pose[3], pose[4] = torso, head:Lerp(last[2], whole), r, l
	return true
end
return {
	pose = { S04 = { vargo = getsOut } },
	cams = {
		S03 = { -- from higher up: his arm no longer hides his face
			{ 0, V(-0.9, 5.95, -11.3), V(1.0, 3.95, -8.3), 37 },
			{ 2.7, V(-0.85, 5.9, -11.2), V(1.03, 3.98, -8.3), 36 },
			{ 4.4, V(-0.8, 5.6, -11.1), V(1.02, 4.2, -8.1), 35 },
		},
		S04 = { -- first the wheels, then the man who gets out, with his head
			{ 0, V(-0.75, 0.9, -7.378), V(-0.528, 1.5, 4), 19 },
			{ 1.5, V(-0.75, 0.9, -7.3), V(-0.45, 1.5, 4), 19 },
			{ 2.4, V(-0.75, 1.9, -7.2), V(0.6, 3, 4), 27 },
			{ 3.2, V(-0.75, 1.9, -7.2), V(0.6, 3.1, 4), 27 },
		},
		S07 = { -- the black door frame filled half of the picture
			{ 0, V(-4.7, 4.7, -19.5), V(-3.2, 4.1, -4), 27 },
			{ 4.6, V(-4.65, 4.7, -19.1), V(-3.2, 4.1, -4), 26 },
		},
		S12 = { -- the big man keeps his head, the lamp is not in his face
			{ 0, V(0.7, 8.1, -11.6), V(-3.0, 4.0, -4.6), 44 },
			{ 3.55, V(0.7, 8.05, -11.4), V(-2.9, 4.0, -4.6), 43 },
		},
		S14 = {
			{ 0, V(-4.4, 4.7, -18.5), V(-4.6, 4.45, -3.2), 18 },
			{ 1.5, V(-4.4, 4.7, -18.5), V(-4.6, 4.5, -3.2), 18 },
			{ 5.5, V(-4.4, 4.7, -18.3), V(-4.8, 4.6, -3.2), 14 },
		},
	},
	arms = { S06 = { "heavy" }, S12 = { "heavy" }, S15 = { "heavy" } },
}
