local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local CONFIG = {
	Icon = "rbxassetid://107416870602833",
	Arrow = "rbxassetid://111852662994343",
	Paper = "rbxassetid://138416312518547",
	Model = "MapRig",
	ItemId = "map",
	ToolName = "Map",
	Key = Enum.KeyCode.M,
	Skin = Color3.fromRGB(255, 204, 153),
	Text = Color3.fromRGB(237, 232, 220),
	Panel = Color3.fromRGB(16, 21, 19),
	Spots = {},
	You = Color3.fromRGB(172, 40, 28),
	YouText = Color3.fromRGB(150, 28, 20),
	FriendText = Color3.fromRGB(44, 28, 18),
	Halo = Color3.fromRGB(214, 178, 124),
	Friends = { Color3.fromRGB(48, 84, 112), Color3.fromRGB(186, 112, 38), Color3.fromRGB(70, 92, 44), Color3.fromRGB(104, 62, 104), Color3.fromRGB(38, 104, 98) },
}

local V3, CF = Vector3.new, CFrame.new
local sin, cos, exp, sqrt, floor, pi = math.sin, math.cos, math.exp, math.sqrt, math.floor, math.pi
local rad, min, max, atan2 = math.rad, math.min, math.max, math.atan2
local TAU = pi * 2

local S = 0.25
local BW, BH, MW, MH, SX = 0.985, 1.075, 1.73, 1.926, 1.105
local GAP = SX - BW
local R0 = 0.13
local KS = 0.082 / TAU
local WID = 2 * BW
local NB, NT = 24, 14
local LINK = 0.47 / NT
local TOP, GRIP = 1.25, -1.4
local DC, DO = GAP, 2 * SX
local STX, STY = 0.008088737, 0.021584695
local TO, TC = 1.4, 1.04
local PULL0, PULL1, GRAB, LET = 0.26, 0.87, 0.27, 0.53

local B2G = CFrame.Angles(-pi / 2, 0, 0)
local G2B = CFrame.Angles(pi / 2, 0, 0)

local function rotX(d)
	return CFrame.Angles(rad(d), 0, 0)
end
local function rotY(d)
	return CFrame.Angles(0, rad(d), 0)
end
local function rotZ(d)
	return CFrame.Angles(0, 0, rad(d))
end

local LAT = CF(-1.44957, 1.1242, -2.1713, 0.830358, -0.279925, 0.481839, -0.519779, -0.700771, 0.488658, 0.200888, -0.6562, -0.727378)
local RAT = CF(2.29971, 1.53287, -2.5172, 0.892429, 0.169855, 0.418002, -0.24114, -0.603457, 0.760076, 0.38135, -0.77911, -0.497584)
local HOLD = CF(1.46487, 2.60562, -0.837055, 0.552283, -0.765495, -0.330164, 0.686999, 0.642259, -0.339962, 0.47229, -0.0390683, 0.880603)
local RREL = HOLD:Inverse() * RAT
local LEFT0 = LAT * V3(0, -2.2, 0)
local LROT, RROT = LAT.Rotation, RAT.Rotation
local SHR, SHL = V3(1.75, -1.35, -3), V3(-1.75, -1.35, -3)
local READY, OPEN, BACK

local function lens(f)
	READY = CF(0.1, 1.9 * f, -0.34) * rotX(-3) * rotY(9) * rotZ(12)
	OPEN = CF(0, 2.02 * f, 0.1) * rotX(-9)
	BACK = CF(0.08, 1.9 * f, -0.3) * rotX(-4) * rotY(6) * rotZ(10)
end
lens(1)

local function lp(a, b, k)
	return a + (b - a) * k
end
local function sm(x)
	x = max(0, min(1, x))
	return x * x * (3 - 2 * x)
end
local function damp(t, f, k)
	return t > 0 and exp(-k * t) * sin(TAU * f * t) or 0
end
local function seg(t, t0, t1, a, b, c, d)
	local x = max(0, min(1, (t - t0) / (t1 - t0)))
	if x <= 0 or x >= 1 then
		return x
	end
	local lo, hi, m = 0, 1, 0.5
	for _ = 1, 6 do
		m = (lo + hi) / 2
		if 3 * (1 - m) * (1 - m) * m * a + 3 * (1 - m) * m * m * c + m * m * m < x then
			lo = m
		else
			hi = m
		end
	end
	m = (lo + hi) / 2
	for _ = 1, 3 do
		local n = 1 - m
		local e = 3 * n * n * m * a + 3 * n * m * m * c + m * m * m - x
		local g = 3 * n * n * a + 6 * n * m * (c - a) + 3 * m * m * (1 - c)
		m = max(0, min(1, m - e / max(g, 1e-6)))
	end
	local n = 1 - m
	return 3 * n * n * m * b + 3 * n * m * m * d + m * m * m
end

local function bend(x, z)
	local q = min(1.2, math.abs(x) / BW)
	local t = z / BH
	local y = -0.07 * q ^ 2.2 + 0.006 * sin(x * 4.1 + z * 1.6 + 0.6) + 0.005 * cos(z * 4.7 + x * 1.9) + 0.004 * cos((z - 0.864) / 0.288 * 6.283) * q ^ 4
	return y - 0.018 * max(0, -t) ^ 3 * (1 - q * q * 0.6) + 0.018 * max(0, t) ^ 4 * (1 - q * q * 0.5)
end

local YR, YL = bend(BW, 0), bend(-BW, 0)
local MIDY = YR * 0.35
local function turnAt(s)
	return (-R0 + sqrt(max(0, R0 * R0 + 2 * KS * s))) / KS
end
local FULL = turnAt(WID)
local restX, restY, restA, restS = {}, {}, {}, {}
for i = 1, NB do
	local th = FULL * (i - 1) / (NB - 1)
	local s = R0 * th + KS * th * th / 2
	local x = BW - s
	local a, b = max(-BW, x - 0.004), min(BW, x + 0.004)
	restS[i], restX[i], restY[i] = s, x, bend(x, 0)
	restA[i] = atan2(bend(a, 0) - bend(b, 0), a - b)
end

local sheet = { x = {}, y = {}, a = {}, f = {}, D = -1, belly = 0, wave = 0, ph = 0, by = MIDY, rho = 0, new = true }
local function rollOut(D, belly, wave, ph)
	local flat = belly == 0 and wave == 0
	if flat and sheet.D == D and sheet.belly == 0 and sheet.wave == 0 then
		return
	end
	sheet.D, sheet.belly, sheet.wave, sheet.ph, sheet.new = D, belly, wave, ph, true
	local th, b = 0, 0
	if D - GAP <= WID then
		th = turnAt(max(0, WID - (D - GAP)))
	else
		local lo, hi = 0, 1
		for _ = 1, 22 do
			b = (lo + hi) / 2
			if WID + GAP - lp(R0, GAP, b) * cos(pi / 2 * (1 + b)) < D then
				lo = b
			else
				hi = b
			end
		end
		b = lo
	end
	local cx, cy = D / 2, MIDY
	local se = R0 * th + KS * th * th / 2
	local f = pi / 2 * (1 + b)
	local px, py = cx, cy + R0 + KS * th
	if b > 0 then
		local r = lp(R0, GAP, b)
		px, py = cx + cos(f) * r, cy + sin(f) * r
	end
	local w = sm(b)
	py += (YR - MIDY) * w
	local by = lp(py, MIDY, w)
	local lx, ly = -D / 2 + GAP, by + (YL - MIDY) * w
	local u = (WID - se) / WID
	local function lift(s)
		local x = BW - s
		return bend(x, 0) - (YL + (YR - YL) * (x + BW) / WID)
	end
	local ye = lift(se)
	local span = max(1e-6, WID - se)
	local function at(s)
		if s < se then
			local t = turnAt(s)
			local g, r = pi / 2 - (th - t), R0 + KS * t
			return cx + r * cos(g), cy + r * sin(g)
		end
		local F = max(0, min(1, (s - se) / span))
		return px + (lx - px) * F, py + (ly - py) * F + (lift(s) - ye * (1 - F)) * u * u + belly * sin(pi * F) * u + wave * sin(TAU * (1.3 * F - ph)) * 4 * F * (1 - F) * u
	end
	for i = 1, NB do
		local s = restS[i]
		local x0, y0 = at(max(0, s - 0.009))
		local x1, y1 = at(min(WID, s + 0.009))
		sheet.x[i], sheet.y[i] = at(s)
		sheet.a[i] = atan2(y1 - y0, x1 - x0) - restA[i]
		sheet.f[i] = max(0, min(1, (s - se) / span))
	end
	sheet.by = by + 0.105 * (1 - sm((D - GAP) / 0.24))
	sheet.rho = b == 0 and -pi / 2 - th or f - pi
end

local function clip(p, opening, x, j)
	if opening then
		local q = x - PULL1
		local k, e = seg(x, 0, 0.31, 0.35, 0, 0.35, 1), seg(x, 0.22, 1, 0.4, 0, 0.24, 1)
		local sq = sm((x - 0.21) / 0.09) * (1 - sm((x - 0.31) / 0.1))
		local o = seg(x, PULL0, PULL1, 0.35, 0, 0.46, 0.96)
		p.M = CF(0, -0.05 * sq + 0.075 * j * damp(q, 1.8, 5.5), 0.05 * sin(pi * sm(x / 0.36)) - 0.045 * sq + 0.026 * j * damp(q, 2.2, 6)) * HOLD:Lerp(READY, k):Lerp(OPEN, e) * rotX(2.4 * j * damp(q, 1.9, 5)) * rotY(-1.6 * j * damp(q + 0.05, 1.6, 5))
		p.D = lp(DC, DO, o) + 0.026 * j * damp(q, 3.2, 7)
		p.open = o
		p.belly = 0.06 * sin(pi * o) + 0.105 * j * damp(q, 2.5, 4.8)
		p.wave = q > 0 and 0.042 * exp(-3.6 / j * q) or 0.042 * o
		p.slide = seg(x, 0.04, 0.27, 0.4, 0, 0.4, 1)
		p.rel = seg(x, 0.02, 0.28, 0.4, 0, 0.4, 1)
		p.marks = sm((q - 0.06) / 0.26)
	elseif x > 4 then
		p.M, p.D, p.open, p.belly, p.wave, p.slide, p.rel, p.marks = HOLD, DC, 0, 0, 0, 0, 0, 0
	else
		local a = sm(x / 0.08) * (1 - sm((x - 0.08) / 0.1))
		local o, q = seg(x, 0.07, 0.5, 0.46, 0, 0.74, 0.86), x - 0.5
		local k = seg(x, 0.46, 0.96, 0.4, 0, 0.28, 1)
		p.M = CF(0, 0.05 * a + 0.022 * j * damp(q, 2.8, 9), -0.034 * j * damp(q, 2.6, 9) + 0.045 * sin(pi * sm((x - 0.48) / 0.4)) - 0.022 * j * damp(x - 0.92, 1.9, 7)) * OPEN:Lerp(BACK, seg(x, 0.04, 0.52, 0.42, 0, 0.45, 1)):Lerp(HOLD, k) * rotX(-1.6 * j * damp(q, 2.4, 8))
		p.D = lp(DO, DC, o) + 0.02 * a
		p.open = 1 - o
		p.belly = -0.02 * a + 0.07 * sin(pi * o)
		p.wave = 0.104 * (1 - o) * o
		p.slide = 1 - seg(x, 0.56, 0.86, 0.4, 0, 0.4, 1)
		p.rel = 1 - seg(x, 0.54, 0.88, 0.4, 0, 0.4, 1)
		p.marks = 1 - sm(x / 0.1)
	end
end

local anim = { opening = false, want = false, x = 10, t = 0, ph = 0, raise = 0, old = nil, oldX = 0, j = 0.34, oldJ = 0.34, back = false }
local now, was = {}, {}
local function pose(t, x, oldX)
	clip(now, anim.opening, x, anim.j)
	if anim.old ~= nil and x < 0.2 and oldX < 4 then
		clip(was, anim.old, oldX, anim.oldJ)
		local k = 1 - sm(x / 0.2)
		now.M *= CFrame.identity:Lerp((anim.old and OPEN or HOLD):Inverse() * was.M, k)
		now.D += (was.D - (anim.old and DO or DC)) * k
		now.belly += was.belly * k
		now.wave += was.wave * k
	end
	now.M = CF(0.002 * sin(t * 1.1), 0, 0.005 * sin(t * 1.6)) * now.M * rotY(0.12 * sin(t * 1.3))
	now.belly += 0.003 * sin(t * 1.7) * now.open
	now.wave += 0.0015 * now.open
	return now
end

local function hand(grip, shoulder, ref, over)
	local y = (shoulder - grip).Unit
	local x = y:Cross(V3(0, 0, 1)).Unit
	local z = x:Cross(y)
	local best, pick
	for k = 0, 3 do
		local a = k * pi / 2
		local ax = x * cos(a) + z * sin(a)
		local az = ax:Cross(y)
		local d = ax:Dot(ref.RightVector) + y:Dot(ref.UpVector) - az:Dot(ref.LookVector)
		if not best or d > best then
			best, pick = d, CFrame.fromMatrix(V3(0, 0, 0), ax, y, az)
		end
	end
	return grip - y * over, pick
end
local function armAt(at, rot)
	return CF(at) * rot * CF(0, 2.2, 0)
end
local function glide(t0, p0, t1, p1, t2, p2, t)
	if t <= t0 then
		return p0
	elseif t >= t2 then
		return p2
	end
	local v = (p2 - p0) / (t2 - t0)
	local a, b, h, m0, m1
	if t < t1 then
		a, b, h, m0, m1 = p0, p1, t1 - t0, V3(0, 0, 0), v
		t = (t - t0) / h
	else
		a, b, h, m0, m1 = p1, p2, t2 - t1, v, V3(0, 0, 0)
		t = (t - t1) / h
	end
	local q, c = t * t, t * t * t
	return a * (2 * c - 3 * q + 1) + m0 * h * (c - 2 * q + t) + b * (3 * q - 2 * c) + m1 * h * (c - q)
end

local sim = { a = { 0, 0 }, v = { 0, 0 }, g = {}, gv = {}, X = {}, cord = nil, turn = V3(0, 0, 0), TR = CFrame.identity, TL = CFrame.identity }
local function tilt(i, D)
	local side = i == 1 and 1 or -1
	local a = max(-0.1, min(0.045, sim.a[i] * side)) * side * sm(now.open * 4)
	local p = V3(side * D / 2, 0, GRIP)
	return a == 0 and CFrame.identity or CF(p) * CFrame.Angles(0, a, 0) * CF(-p)
end
local function hang(h)
	local TL = sim.TL
	local MT = now.M * TL
	local at = MT * V3(-now.D / 2, sheet.by, TOP)
	local c = sim.cord
	local push = V3(0, 0, 0)
	if c then
		c.push = c.push:Lerp((at - c.at) * (0.07 / h) + sim.turn, 1 - exp(-15 * h))
		push = c.push / (1 + c.push.Magnitude / 0.9)
	end
	local g = MT:VectorToObjectSpace(V3(0, 0, -1) - push)
	local k = max(0.35, -g.Z)
	local x, y = max(0.06, min(0.9, -g.X / k)), max(-0.26, min(0.45, g.Y / k))
	if not c then
		c = { push = push, x = x, y = y, u = x, w = y, vx = 0, vy = 0, vu = 0, vw = 0 }
		sim.cord = c
	end
	c.at = at
	c.vx += ((x - c.x) * 78 - c.vx * 4.6) * h
	c.vy += ((y - c.y) * 78 - c.vy * 4.6) * h
	c.x += c.vx * h
	c.y += c.vy * h
	c.vu += ((c.x - c.u) * 190 - c.vu * 11) * h
	c.vw += ((c.y - c.w) * 190 - c.vw * 11) * h
	c.u += c.vu * h
	c.w += c.vw * h
	if c.x < 0.04 then
		c.x, c.vx = 0.04, max(0, c.vx)
	end
	if c.u < 0.04 then
		c.u, c.vu = 0.04, max(0, c.vu)
	end
end
local function drape()
	local c, X, TL = sim.cord, sim.X, sim.TL
	local ox, oy = -now.D / 2 + STX - 0.088, sheet.by + STY - 0.028
	local p = V3(0, 0, TOP - 0.16)
	for i = 0, NT do
		X[i + 1] = TL * V3(ox + p.X - 0.03 * sm(i * LINK / 0.08), oy + p.Y, p.Z)
		local t = i / NT
		p += V3(-lp(c.x, c.u, t), lp(c.y, c.w, t), -1).Unit * LINK
	end
end

local function settle(h)
	local M, D = now.M, now.D
	local axis = M.RightVector
	for i = 1, 2 do
		local g = M * V3(i == 1 and D / 2 or -D / 2, 0, GRIP)
		local v = sim.g[i] and (g - sim.g[i]) / h or V3(0, 0, 0)
		local ac = sim.gv[i] and max(-60, min(60, (v - sim.gv[i]):Dot(axis) / h)) or 0
		if sim.g[i] then
			sim.gv[i] = v
		end
		sim.g[i] = g
		local w = i == 1 and 24 or 21
		sim.v[i] += (-w * w * sim.a[i] - 0.68 * w * sim.v[i] - ac * 1.05 * anim.j) * h
		sim.a[i] += sim.v[i] * h
	end
	sim.TR, sim.TL = tilt(1, D), tilt(2, D)
	rollOut(D, now.belly, now.wave, anim.ph)
	hang(h)
end

local function new(className, props, parent)
	local o = Instance.new(className)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local view = { shown = false, bones = {}, order = {}, marks = {}, face = {}, pull = {} }
local Look
local function small(cf)
	return cf.Rotation + cf.Position * S
end
local function ghost(part)
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow, part.Massless = true, false, false, false, false, true
end
local function frameOf(a, b)
	local x = a.Unit
	local y = (b - x * b:Dot(x)).Unit
	return CFrame.fromMatrix(V3(0, 0, 0), x, y, x:Cross(y))
end

local function buildMap()
	local source = script:FindFirstChild(CONFIG.Model) or ReplicatedStorage:FindFirstChild(CONFIG.Model)
	if not source then
		return
	end
	local mesh
	local list = source:GetDescendants()
	table.insert(list, source)
	for _, d in ipairs(list) do
		if d:IsA("MeshPart") and d:FindFirstChildWhichIsA("Bone", true) then
			mesh = d
		end
	end
	if not mesh then
		return
	end
	mesh = mesh:Clone()
	ghost(mesh)
	local look = false
	for _, d in ipairs(mesh:GetDescendants()) do
		if d:IsA("SurfaceAppearance") then
			look = true
		elseif d:IsA("JointInstance") or d:IsA("Constraint") then
			d:Destroy()
		end
	end
	if not look then
		mesh.TextureID = CONFIG.Paper
	end
	local size = mesh.Size
	mesh.Size = size * (2.894 * S / max(size.X, size.Y, size.Z))
	local found, all = {}, {}
	for _, d in ipairs(mesh:GetDescendants()) do
		if d:IsA("Bone") then
			d.Transform = CFrame.identity
			found[d.Name] = d
			table.insert(all, d)
		end
	end
	local function rest(bone)
		local cf = bone.CFrame
		local up = bone.Parent
		while up and up ~= mesh do
			if up:IsA("Bone") then
				cf = up.CFrame * cf
			end
			up = up.Parent
		end
		return cf
	end
	local names, home = { "RS", "LS" }, { V3(SX, MIDY, 0), V3(-SX, MIDY, 0) }
	for i = 1, NB do
		table.insert(names, "S" .. (i - 1))
		table.insert(home, V3(restX[i], restY[i], 0))
	end
	for i = 0, NT do
		table.insert(names, "T" .. i)
		table.insert(home, V3(-1.175374985 - 0.012 * sin(i / NT * 3), -0.028276422 - 0.01 * i / NT, 1.09 - 0.47 * i / NT))
	end
	for _, name in ipairs(names) do
		if not found[name] then
			return
		end
	end
	local k = 2 * SX * S / (rest(found.RS).Position - rest(found.LS).Position).Magnitude
	for _, bone in ipairs(all) do
		bone.CFrame = bone.CFrame.Rotation + bone.CFrame.Position * k
	end
	local g = {}
	for i, p in ipairs(home) do
		g[i] = B2G * p * S
	end
	local r, l, t = rest(found.RS).Position, rest(found.LS).Position, rest(found.T0).Position
	local turn = frameOf(r - l, t - l) * frameOf(g[1] - g[2], g[3 + NB] - g[2]):Inverse()
	local fit = CF(r - turn * g[1]) * turn
	local back = fit:Inverse()
	view.bones = {}
	for i, name in ipairs(names) do
		local cf = rest(found[name])
		view.bones[i] = { bone = found[name], pre = cf:Inverse() * fit * B2G, post = CF(home[i] * -S) * G2B * back * cf }
	end
	view.back = back
	view.map = mesh
	return mesh
end

local function buildArms(character)
	if view.model then
		if view.map then
			view.map.Parent = nil
		end
		for _, mark in pairs(view.marks) do
			mark.part.Parent = nil
		end
		view.model:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = "HorizonMapView"
	local kits = ReplicatedStorage:FindFirstChild("ToolViewModels")
	local kit = kits and kits:FindFirstChild("TorchHoldAnim1")
	view.arms = {}
	for _, side in ipairs({ "Left", "Right" }) do
		local name = side .. " Arm"
		local arm = kit and kit:FindFirstChild(name, true)
		if arm then
			arm = arm:Clone()
			for _, d in ipairs(arm:GetChildren()) do
				if not d:IsA("SpecialMesh") then
					d:Destroy()
				end
			end
		else
			arm = new("Part", { Size = V3(0.55, 4.4, 0.55), Color = CONFIG.Skin }, nil)
			new("SpecialMesh", { MeshType = Enum.MeshType.FileMesh, MeshId = side == "Left" and "rbxassetid://488154609" or "rbxassetid://488154808", Scale = V3(0.006, 0.022, 0.006) }, arm)
		end
		arm.Name = name
		arm.Transparency = 0
		arm.Material = Enum.Material.SmoothPlastic
		local mesh = arm:FindFirstChildWhichIsA("SpecialMesh")
		if mesh then
			local k = 0.7 / arm.Size.X
			mesh.Scale = V3(mesh.Scale.X * k, mesh.Scale.Y, mesh.Scale.Z * k)
		end
		arm.Size = V3(0.7, 4.4, 0.7)
		arm.Parent = model
		view.arms[side] = arm
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			ghost(d)
			d.LocalTransparencyModifier = 0
			d.Size *= S
		elseif d:IsA("SpecialMesh") then
			d.Scale *= S
			d.Offset *= S
		end
	end
	view.owner = character
	view.model = model
	if view.map then
		view.map.Parent = model
	end
end

local FACE = 1520 / MW
local friends = {}
local function askFriend(other)
	if other == player or friends[other.UserId] ~= nil then
		return
	end
	friends[other.UserId] = false
	task.spawn(function()
		local ok, yes = pcall(function()
			return player:IsFriendsWithAsync(other.UserId)
		end)
		if not ok then
			ok, yes = pcall(function()
				return player:IsFriendsWith(other.UserId)
			end)
		end
		friends[other.UserId] = ok and yes == true
	end)
end

local function buildMark(own, text, color)
	local part = new("Part", { Name = "Mark", Transparency = 1, Size = V3(480 / FACE * S, 240 / FACE * S, 0.002) }, nil)
	ghost(part)
	local gui = new("SurfaceGui", { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(480, 240), LightInfluence = 1, Adornee = part }, part)
	local size = own and 74 or 58
	local mark = { part = part, images = {}, own = own }
	for i = 1, 2 do
		mark.images[i] = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(240, 70), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Image = CONFIG.Arrow, ImageRectOffset = Vector2.new((i - 1) * 256, 0), ImageRectSize = Vector2.new(256, 256), ImageColor3 = i == 1 and Color3.new(1, 1, 1) or color, ZIndex = i }, gui)
	end
	mark.label = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(240, own and 120 or 114), Size = UDim2.fromOffset(470, 90), BackgroundTransparency = 1, Font = Enum.Font.PatrickHand, Text = text, TextSize = own and 68 or 62, TextColor3 = own and CONFIG.YouText or CONFIG.FriendText, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3 }, gui)
	mark.stroke = new("UIStroke", { Color = CONFIG.Halo, Thickness = 4, Transparency = 0.35, LineJoinMode = Enum.LineJoinMode.Round }, mark.label)
	return mark
end

local function toMap(x, z)
	local a, b = CONFIG.Spots[1], CONFIG.Spots[2]
	if not a or not b then
		return nil
	end
	local wx, wz = b.World.X - a.World.X, b.World.Y - a.World.Y
	local mx, mz = (b.Map.X - a.Map.X) * MW, (b.Map.Y - a.Map.Y) * MH
	local d = wx * wx + wz * wz
	local re, im = (mx * wx + mz * wz) / d, (mz * wx - mx * wz) / d
	local dx, dz = x - a.World.X, z - a.World.Y
	return a.Map.X * MW + re * dx - im * dz, a.Map.Y * MH + im * dx + re * dz, re, im
end

local function spotOf(other)
	local at = other:GetAttribute("MapPos")
	if typeof(at) == "Vector3" then
		return at, nil
	end
	local character = other.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		return root.Position, root.CFrame.LookVector
	end
	return nil
end

local function drawMarks(space, camera, alpha)
	local tone = 0
	for id, mark in pairs(view.marks) do
		if not mark.who.Parent then
			mark.part:Destroy()
			view.marks[id] = nil
		end
	end
	for _, other in ipairs(Players:GetPlayers()) do
		local own = other == player
		askFriend(other)
		if own or friends[other.UserId] then
			if not own then
				tone += 1
			end
			local mark = view.marks[other.UserId]
			if not mark then
				mark = buildMark(own, own and "Me" or other.DisplayName, own and CONFIG.You or CONFIG.Friends[(tone - 1) % #CONFIG.Friends + 1])
				mark.who = other
				view.marks[other.UserId] = mark
			end
			local at, dir = spotOf(other)
			local u, v, re, im
			if at and alpha > 0.01 then
				u, v, re, im = toMap(at.X, at.Z)
			end
			if not u then
				mark.part.Parent = nil
			else
				if own then
					dir = camera.CFrame.LookVector
				end
				if dir and dir.X * dir.X + dir.Z * dir.Z > 1e-4 then
					mark.turn = math.deg(atan2(re * dir.X - im * dir.Z, -(im * dir.X + re * dir.Z)))
				end
				u, v = max(0.13, min(MW - 0.13, u)), max(0.13, min(MH - 0.2, v))
				local x, z = u - MW / 2, MH / 2 - v
				local g = max(0, min(NB - 1.001, turnAt(BW - x) / FULL * (NB - 1)))
				local i = floor(g) + 1
				local e = 0.01
				local bx, bz = (bend(x + e, z) - bend(x - e, z)) / (2 * e), (bend(x, z + e) - bend(x, z - e)) / (2 * e)
				local out = V3(bx, -1, bz).Unit
				local right = V3(1, bx, 0).Unit
				local up = out:Cross(right).Unit
				local flat = CFrame.fromMatrix(V3(x, bend(x, z), z) + out * (own and 0.03 or 0.026), out:Cross(up) * -1, up, out)
				local bent = (view.face[i] * CF(-restX[i], -restY[i], 0)):Lerp(view.face[i + 1] * CF(-restX[i + 1], -restY[i + 1], 0), g - i + 1)
				mark.part.CFrame = camera.CFrame * small(space * bent * flat * CF(0, -50 / FACE, 0)) * CFrame.Angles(0, pi, 0)
				mark.part.Parent = view.model
				for _, image in ipairs(mark.images) do
					image.Rotation = mark.turn or 0
					image.ImageTransparency = 1 - alpha
				end
				mark.label.TextTransparency = 1 - alpha
				mark.stroke.Transparency = 1 - 0.65 * alpha
			end
		end
	end
end

local function toggle()
	if view.shown and not view.leaving then
		anim.want = not anim.want
	end
end

local function reset()
	anim.opening, anim.want, anim.x, anim.t, anim.ph, anim.raise, anim.old = false, false, 10, 0, 0, 0, nil
	sim.cord, sim.g, sim.gv, sim.a, sim.v = nil, {}, {}, { 0, 0 }, { 0, 0 }
	sheet.D = -1
	anim.back, view.look, view.shift, view.last, sim.turn = false, nil, nil, nil, V3(0, 0, 0)
	view.motion = Look and Look.newMotion and Look.newMotion() or nil
	view.pull = {}
end

local function heldMap(character)
	local tool = character and character:FindFirstChildOfClass("Tool")
	if tool then
		return tool.Name == CONFIG.ToolName, tool
	end
	return character ~= nil and character:GetAttribute("HeldItem") == CONFIG.ItemId, nil
end

local function hideTool(tool, value)
	for _, d in ipairs(tool:GetDescendants()) do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = value
		end
	end
end

local function place(shift)
	local M, D = now.M, now.D
	local space = shift * B2G * M
	view.map.CFrame = view.camera.CFrame * small(space * G2B) * view.back
	local fresh = sheet.new or view.TR ~= sim.TR or view.TL ~= sim.TL or #view.face == 0
	view.TR, view.TL, sheet.new = sim.TR, sim.TL, false
	local function set(i, cf)
		local b = view.bones[i]
		b.bone.Transform = b.pre * small(cf) * b.post
	end
	if fresh then
		set(1, sim.TR * CF(D / 2, MIDY, 0) * CFrame.Angles(0, 0, sheet.rho))
		set(2, sim.TL * CF(-D / 2, sheet.by, 0))
		local r, l = sim.TR.Rotation, sim.TL.Rotation
		for i = 1, NB do
			local p, f = V3(sheet.x[i], sheet.y[i], 0), sheet.f[i]
			local cf = CF((sim.TR * p):Lerp(sim.TL * p, f)) * r:Lerp(l, f) * CFrame.Angles(0, 0, sheet.a[i])
			view.face[i] = cf
			set(2 + i, cf)
		end
	end
	drape()
	local X = sim.X
	local q = sim.TL.Rotation
	local last = q * V3(0, 0, -1)
	for i = 1, NT + 1 do
		local d = (X[min(NT + 1, i + 1)] - X[max(1, i - 1)]).Unit
		local axis = last:Cross(d)
		local s = axis.Magnitude
		if s > 1e-5 then
			q = CFrame.fromAxisAngle(axis / s, atan2(s, last:Dot(d))) * q
		end
		last = d
		set(2 + NB + i, CF(X[i]) * q)
	end
	local grip = M * sim.TR * V3(D / 2 + lp(0.27, 0.13, sm(now.open)), MIDY, lp(-0.9, GRIP, now.slide))
	local held = M * RREL
	local at, rot = hand(grip, SHR, RROT, 0.33)
	local right = armAt((held * V3(0, -2.2, 0)):Lerp(at, now.rel), held.Rotation:Lerp(rot, now.rel))
	at, rot = hand(M * sim.TL * V3(-D / 2 - lp(0.27, 0.13, sm(now.open)), sheet.by, GRIP), SHL, LROT, 0.33)
	local x = anim.x
	if anim.opening and x < GRAB then
		at = glide(0, LEFT0, 0.15, READY * V3(-0.74, -0.26, -1.3), GRAB, at, x)
		local _, r = hand(at, SHL, LROT, 0)
		rot = LROT:Lerp(r, seg(x, 0, GRAB, 0.42, 0, 0.36, 1))
	elseif not anim.opening and x > LET then
		if x >= 0.92 then
			at, rot = LEFT0, LROT
		else
			at = glide(LET, at, LET + 0.13, HOLD:Lerp(BACK, 0.6) * V3(-0.8, -0.3, -1.25), 0.92, LEFT0, x)
			local _, r = hand(at, SHL, LROT, 0)
			rot = r:Lerp(LROT, seg(x, LET, 0.92, 0.42, 0, 0.36, 1))
		end
	end
	local arms = { [view.arms.Right] = shift * B2G * right, [view.arms.Left] = shift * B2G * armAt(at, rot) }
	for part, cf in pairs(arms) do
		part.CFrame = view.camera.CFrame * small(cf)
	end
	return space
end

local wetAt = -1
local function canShow(character, camera)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local head = character and character:FindFirstChild("Head")
	if not humanoid or not head or humanoid.Health <= 0 or camera.CameraSubject ~= humanoid or player:GetAttribute("Sleeping") then
		return false
	end
	if humanoid:GetState() == Enum.HumanoidStateType.Swimming then
		wetAt = os.clock()
	end
	if os.clock() - wetAt < 0.35 then
		return false
	end
	local eye = camera.CFrame.Position
	return (eye - camera.Focus.Position).Magnitude < 1 or (eye - head.Position).Magnitude < 1
end

local function lift(r)
	local k = 1 - r * r * r * (r * (r * 6 - 15) + 10)
	return CF(0, -1.5 * k, 0.4 * k) * CFrame.Angles(-0.4 * k, 0, 0)
end
local function others(camera, cf)
	local parts, cfs = {}, {}
	local at = camera.CFrame * cf * camera.CFrame:Inverse()
	for _, m in ipairs(camera:GetChildren()) do
		if m ~= view.model and m:IsA("Model") and m:FindFirstChild("Right Arm") then
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") then
					table.insert(parts, d)
					table.insert(cfs, at * d.CFrame)
				end
			end
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end
local function hide()
	view.shown, view.leaving = false, false
	view.model.Parent = nil
	reset()
end

local AWAY = CF(0, -60, 0)
local function step(dt)
	dt = min(dt, 0.1)
	local camera = workspace.CurrentCamera
	local character = player.Character
	local held, tool = heldMap(character)
	local can = (held or view.shown or view.rise) and camera ~= nil and canShow(character, camera)
	local show = held and can
	if show and not view.map then
		show = buildMap() ~= nil
	end
	local leaving = not held and can and view.shown and view.owner == character
	if not held and view.tool then
		hideTool(view.tool, 0)
		view.tool = nil
	end
	if not show and not leaving then
		if view.shown then
			hide()
		end
		if view.tool then
			hideTool(view.tool, 0)
			view.tool = nil
		end
		if view.rise then
			view.rise = can and view.rise + dt / 0.45 or 1
			if view.rise < 1 then
				others(camera, small(lift(view.rise)))
			else
				view.rise = nil
			end
		end
		return
	end
	view.rise = nil
	view.leaving = leaving
	if leaving then
		anim.want = false
		if anim.opening and anim.x < PULL1 then
			anim.back = true
		end
	end
	if not Look and not view.asked then
		view.asked = true
		local module = ReplicatedStorage:FindFirstChild("ViewModelLook")
		if module then
			local ok, result = pcall(require, module)
			Look = ok and type(result) == "table" and result or nil
		end
	end
	if view.owner ~= character then
		buildArms(character)
	end
	if not view.shown then
		view.shown = true
		reset()
	end
	view.camera = camera
	if view.model.Parent ~= camera then
		view.model.Parent = camera
	end
	if held and tool then
		view.tool = tool
		hideTool(tool, 1)
	end
	others(camera, AWAY)
	lens(max(0.68, min(1, 0.70020754 / math.tan(rad(camera.FieldOfView) / 2))))
	if anim.want ~= anim.opening and not anim.back and anim.x >= (leaving and PULL1 or anim.opening and TO or TC) then
		anim.old, anim.oldX, anim.oldJ = anim.opening, anim.x, anim.j
		anim.j = anim.j < 0.3 and math.random() < 0.5 and 0.34 or 0.14 + 0.09 * math.random()
		anim.opening, anim.x, anim.ph = anim.want, 0, 0
	end
	local rx, ry = 0, 0
	if view.look then
		rx, ry = view.look:ToObjectSpace(camera.CFrame):ToEulerAnglesYXZ()
		rx, ry = max(-9, min(9, rx / dt)), max(-9, min(9, ry / dt))
	end
	local move = view.shift and view.last and (view.shift.Position - view.last.Position) / dt or V3(0, 0, 0)
	view.look, view.last = camera.CFrame, view.shift
	sim.turn = V3(-0.2 * ry + 0.06 * rx + 0.22 * move.X, -0.09 * rx - 0.1 * ry - 0.22 * move.Z, 0.12 * move.Y)
	local n = max(1, min(6, math.ceil(dt * 120 - 0.01)))
	local h = dt / n
	for _ = 1, n do
		local go = h * (view.leaving and 1.5 or 1)
		anim.t += h
		if anim.back then
			anim.x -= h * 1.6
			if anim.x <= 0 then
				anim.back, anim.opening, anim.x, anim.old = false, false, 10, nil
			end
		else
			anim.x += go
		end
		anim.oldX += go
		anim.ph += h * (anim.opening and 0.35 + 3.4 * (1 - sm((anim.x - TO) / 1.5)) or -2.65)
		pose(anim.t, anim.x, anim.oldX)
		settle(h)
	end
	local shift = CFrame.identity
	if view.motion then
		local ok, cf = pcall(Look.motion, view.motion, dt, camera, character, 1 - 0.6 * now.open)
		shift = ok and cf or shift
	end
	if not leaving then
		anim.raise = min(1, anim.raise + dt / 0.45)
	elseif not anim.opening and anim.x >= 0.86 then
		anim.raise = max(0, anim.raise - dt / 0.3)
		if anim.raise <= 0 then
			hide()
			view.rise = 0
			others(camera, small(lift(0)))
			return
		end
	end
	if anim.raise < 1 then
		shift *= lift(anim.raise)
	end
	if Look and Look.wallPull then
		local at = B2G * now.M.Position
		local ok, cf = pcall(Look.wallPull, view.pull, camera.CFrame, at.Unit * (at.Magnitude + 0.5), S, max(0.8, -at.Z - 0.4), at)
		shift = ok and cf * shift or shift
	end
	view.shift = shift
	drawMarks(place(shift), camera, now.marks)
end

local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local gui = new("ScreenGui", { Name = "HorizonMapButton", ResetOnSpawn = false, DisplayOrder = 13, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = touch }, playerGui)
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)
local button = new("TextButton", { Name = "Map", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(48, 48), BackgroundColor3 = CONFIG.Panel, BackgroundTransparency = 0.5, BorderSizePixel = 0, Visible = false }, gui)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, button)
local stroke = new("UIStroke", { Color = CONFIG.Text, Transparency = 0.75, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
pcall(function()
	stroke.BorderStrokePosition = Enum.BorderStrokePosition.Inner
end)
new("ImageLabel", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1, Image = CONFIG.Icon, ImageColor3 = Color3.new(1, 1, 1) }, button)
local label = new("TextLabel", { Name = "Label", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 27), Size = UDim2.new(1, 0, 0, 11), BackgroundTransparency = 1, Font = Enum.Font.PatrickHand, Text = "Open", TextSize = 15, TextColor3 = CONFIG.Text }, button)

local function putButton()
	local cx, cy
	local touchGui = playerGui:FindFirstChild("TouchGui")
	local frame = touchGui and touchGui:FindFirstChild("TouchControlFrame")
	local jump = frame and frame:FindFirstChild("JumpButton")
	if jump and jump.AbsoluteSize.X > 0 then
		local p = jump.AbsolutePosition - gui.AbsolutePosition
		cx, cy = p.X + jump.AbsoluteSize.X / 2, p.Y + jump.AbsoluteSize.Y / 2
	else
		local v = gui.AbsoluteSize
		local tiny = min(v.X, v.Y) <= 500
		local size = tiny and 70 or 120
		cx, cy = v.X + (tiny and -95 or -170) + size / 2, v.Y + (tiny and -90 or -210) + size / 2
	end
	button.Position = UDim2.fromOffset(cx + 26.5, cy - 131)
end

local function menuOpen()
	local inventory = playerGui:FindFirstChild("HorizonInventoryUI")
	local unlock = inventory and inventory:FindFirstChild("MouseUnlock")
	return unlock ~= nil and unlock.Visible and inventory.Enabled
end

local press = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local finger
button.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		finger = input
		TweenService:Create(button, press, { BackgroundTransparency = 0.46 }):Play()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input == finger then
		finger = nil
		TweenService:Create(button, press, { BackgroundTransparency = 0.5 }):Play()
	end
end)
button.Activated:Connect(toggle)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == CONFIG.Key and not menuOpen() and not UserInputService:GetFocusedTextBox() then
		toggle()
	end
end)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(putButton)
task.defer(putButton)

RunService:BindToRenderStep("HorizonMap", Enum.RenderPriority.Camera.Value + 4, function(dt)
	step(dt)
	local show = touch and view.shown and not view.leaving and not menuOpen()
	if show and not button.Visible then
		putButton()
	end
	if button.Visible ~= show then
		button.Visible = show
	end
	local text = anim.want and "Close" or "Open"
	if label.Text ~= text then
		label.Text = text
	end
end)
