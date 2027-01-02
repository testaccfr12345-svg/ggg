local M = {}

M.SCOOP_TIME = 1.1
M.SCOOP_DIP = 0.4
M.SCOOP_FILL = 0.6
M.THROW_TIME = 0.95
M.RELEASE = 0.42
M.GRIP = 1.45
M.LUG = Vector3.new(0.71, 0, 0)
M.RIM = Vector3.new(0.5, 0, 0.48)
M.HIP = Vector3.new(0, -1, 0)
M.FADE = 0.25
M.REST3P = { -0.35, -1.3, 0, 0, 0 }

M.FP_SCALE = 1.5
M.FP_SHOULDER = Vector3.new(1.75, -2.9, 0.4)
M.FP_REST = Vector3.new(0.15, -1.0, -3.0)
M.FP_REST_TIP = -14
M.FP_KEYS = {
	scoop = {
		{ 0, M.FP_REST, M.FP_REST_TIP, 0 },
		{ 0.38, Vector3.new(0.15, -2.2, -3.4), 70, 1 },
		{ 0.62, Vector3.new(0.15, -2.0, -2.9), 10, 1 },
		{ 0.85, Vector3.new(0.15, -1.2, -3.0), -20, 0.3 },
		{ 1.1, M.FP_REST, M.FP_REST_TIP, 0 },
	},
	throw = {
		{ 0, M.FP_REST, M.FP_REST_TIP, 0 },
		{ 0.28, Vector3.new(0.15, -1.7, -2.6), -35, 0 },
		{ 0.42, Vector3.new(0.15, -1.25, -3.7), 72, 1 },
		{ 0.56, Vector3.new(0.15, -1.3, -3.8), 82, 1 },
		{ 0.95, M.FP_REST, M.FP_REST_TIP, 0 },
	},
}

M.FRAMES3P = {
	scoop = {
		{ -0.35, -1.3, 0, 0, 0 },
		{ -0.337, -1.314, 0.5, 1.3, 0.02 },
		{ -0.251, -1.353, 2, 4.9, 0.08 },
		{ -0.147, -1.461, 4.3, 10.3, 0.17 },
		{ -0.08, -1.584, 7.1, 17, 0.28 },
		{ 0.045, -1.665, 10.2, 24.5, 0.41 },
		{ 0.124, -1.751, 13.5, 32.4, 0.54 },
		{ 0.151, -1.834, 16.7, 40.1, 0.67 },
		{ 0.222, -1.861, 19.7, 47.2, 0.79 },
		{ 0.231, -1.926, 22.1, 53.1, 0.89 },
		{ 0.275, -1.923, 24, 57.5, 0.96 },
		{ 0.248, -1.948, 24.9, 59.8, 1 },
		{ 0.252, -1.946, 24.6, 59.7, 1 },
		{ 0.263, -1.975, 22.5, 58.1, 1 },
		{ 0.28, -1.941, 19.1, 55.5, 1 },
		{ 0.3, -1.95, 15, 52.5, 1 },
		{ 0.32, -1.959, 10.9, 49.5, 1 },
		{ 0.337, -1.925, 7.5, 46.9, 1 },
		{ 0.348, -1.954, 5.4, 45.3, 1 },
		{ 0.345, -1.946, 4.9, 44.7, 0.99 },
		{ 0.341, -1.907, 3.9, 41.5, 0.93 },
		{ 0.297, -1.838, 2.2, 35.8, 0.8 },
		{ 0.181, -1.754, 0.1, 28.9, 0.66 },
		{ -0.036, -1.619, -2, 21.9, 0.51 },
		{ -0.083, -1.548, -3.8, 16, 0.38 },
		{ -0.142, -1.506, -4.9, 12.5, 0.31 },
		{ -0.202, -1.449, -4.9, 11.8, 0.3 },
		{ -0.216, -1.445, -4.5, 10.8, 0.27 },
		{ -0.239, -1.437, -3.7, 8.9, 0.22 },
		{ -0.268, -1.377, -2.7, 6.6, 0.16 },
		{ -0.297, -1.318, -1.8, 4.2, 0.11 },
		{ -0.324, -1.309, -0.9, 2.1, 0.05 },
		{ -0.343, -1.302, -0.2, 0.6, 0.01 },
		{ -0.35, -1.3, 0, 0, 0 },
	},
	throw = {
		{ -0.35, -1.3, 0, 0, 0 },
		{ -0.364, -1.296, -1.2, -0.3, 0 },
		{ -0.4, -1.286, -4.3, -1.1, 0 },
		{ -0.452, -1.271, -8.7, -2.3, 0 },
		{ -0.413, -1.304, -13.9, -3.7, 0 },
		{ -0.424, -1.286, -19.2, -5.1, 0 },
		{ -0.381, -1.32, -24.1, -6.4, 0 },
		{ -0.424, -1.307, -27.8, -7.4, 0 },
		{ -0.398, -1.301, -29.8, -7.9, 0 },
		{ -0.45, -1.294, -26.4, -7, 0.06 },
		{ -0.408, -1.41, -8.9, -2.2, 0.32 },
		{ -0.092, -1.74, 13.9, 4.2, 0.68 },
		{ 0.1, -1.906, 31.4, 9, 0.94 },
		{ 0.2, -1.95, 35.1, 10.1, 1 },
		{ 0.2, -2, 36.3, 10.5, 1 },
		{ 0.2, -2, 38, 11.2, 1 },
		{ 0.2, -2.05, 39.5, 11.8, 1 },
		{ 0.2, -2.049, 40, 12, 1 },
		{ 0.184, -2.029, 38.8, 11.6, 0.97 },
		{ 0.199, -1.985, 36.3, 10.9, 0.91 },
		{ 0.199, -1.922, 32.7, 9.8, 0.82 },
		{ 0.088, -1.844, 28.2, 8.5, 0.71 },
		{ 0.121, -1.808, 23.3, 7, 0.58 },
		{ 0, -1.719, 18.2, 5.5, 0.46 },
		{ -0.119, -1.581, 13.2, 4, 0.33 },
		{ -0.182, -1.5, 8.6, 2.6, 0.21 },
		{ -0.285, -1.382, 4.7, 1.4, 0.12 },
		{ -0.325, -1.332, 1.8, 0.5, 0.05 },
		{ -0.347, -1.304, 0.2, 0.1, 0.01 },
		{ -0.35, -1.3, 0, 0, 0 },
	},
}

local function ease(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function sampleKeys(keys, t)
	local i = 1
	while i < #keys - 1 and keys[i + 1][1] <= t do
		i += 1
	end
	local a, b = keys[i], keys[i + 1]
	local k = ease((t - a[1]) / (b[1] - a[1]))
	return a[2]:Lerp(b[2], k), a[3] + (b[3] - a[3]) * k, a[4] + (b[4] - a[4]) * k
end

function M.frame3P(action, t)
	local frames = M.FRAMES3P[action]
	if not frames or #frames == 0 or t < 0 then
		return nil
	end
	local f = t * 30
	local i = math.floor(f)
	if i >= #frames - 1 then
		return nil
	end
	local a, b, k = frames[i + 1], frames[i + 2], f - i
	local row = {}
	for n = 1, 5 do
		row[n] = a[n] + (b[n] - a[n]) * k
	end
	return row
end

function M.duration(action)
	return action == "scoop" and M.SCOOP_TIME or action == "throw" and M.THROW_TIME or 0
end

function M.bucketCF(G, tip, s)
	return CFrame.new(G) * CFrame.Angles(math.rad(-tip), 0, 0) * CFrame.new(0, -M.GRIP * s, 0)
end

function M.handLocal(side, rim, s)
	local p = M.LUG:Lerp(M.RIM, rim)
	return Vector3.new(p.X * side, M.GRIP, p.Z) * s
end

local function armAt(hand, shoulder)
	local up = (hand - shoulder).Unit
	local right = up:Cross(Vector3.zAxis)
	if right.Magnitude < 0.1 then
		right = up:Cross(Vector3.xAxis)
	end
	right = right.Unit
	local rot = CFrame.fromMatrix(Vector3.zero, right, up, right:Cross(up)) * CFrame.Angles(0, 0, math.pi)
	return rot + (hand - rot * Vector3.new(0, -2.2, 0))
end

function M.setup(vm)
	local J = vm.joints
	local r = {
		clock = 0,
		raise = 0,
		G = M.FP_REST,
		tip = M.FP_REST_TIP,
		rim = 0,
		joint = J["MainHolder>Bucket"],
		content = {},
	}
	for _, d in ipairs(vm.model:GetDescendants()) do
		if d:IsA("BasePart") and (d.Name == "sand" or d.Name == "water") then
			r.content[d] = d.Name
			vm.shown[d] = nil
		elseif d:IsA("BasePart") and d.Name == "Bucket" then
			r.part = d
		end
	end
	if not (r.joint and r.part and J["MainHolder>Left Arm"] and J["MainHolder>Right Arm"]) then
		return nil
	end
	r.rel = r.part:GetAttribute("BucketRel") or CFrame.new(0, 0.852, 0)
	r.rel = r.rel.Rotation + r.rel.Position * M.FP_SCALE
	return r
end

function M.step(vm, dt, f, visible, kind)
	local r = vm.bucket
	if not r then
		return
	end
	f = type(f) == "table" and f or {}
	r.clock += dt
	r.raise = math.min(1, r.raise + dt / 0.35)
	local now = os.clock()
	local G, tip, rim = M.FP_REST, M.FP_REST_TIP, 0
	local keys = f.action and M.FP_KEYS[f.action]
	local t = now - (f.since or now)
	local active = keys ~= nil and t < keys[#keys][1]
	if active then
		G, tip, rim = sampleKeys(keys, t)
	end
	local follow = active and 1 or math.min(1, dt * 10)
	r.G = r.G:Lerp(G, follow)
	r.tip += (tip - r.tip) * follow
	r.rim += (rim - r.rim) * follow
	G = r.G + Vector3.new(math.sin(r.clock * 1.1) * 0.01, math.sin(r.clock * 1.7) * 0.015, 0)
	G += Vector3.new(0, -1.6, 0.3) * (1 - ease(r.raise))

	local s = M.FP_SCALE
	local cf = M.bucketCF(G, r.tip, s)
	local J = vm.joints
	local hm = J["HumanoidRootPart>MainHolder"]
	hm.Transform = CFrame.identity
	local holder = vm.offset * hm.C0 * hm.C1:Inverse()
	local function set(key, parent, child)
		local m = J[key]
		if m then
			m.Transform = (parent * m.C0):Inverse() * child * m.C1
		end
	end
	local SR = M.FP_SHOULDER
	local SL = Vector3.new(M.FP_REST.X * 2 - SR.X, SR.Y, SR.Z)
	local right = cf * (M.handLocal(1, r.rim, s) + Vector3.new(0.12, 0.1, 0))
	local left = cf * (M.handLocal(-1, r.rim, s) + Vector3.new(-0.12, 0.1, 0))
	set("MainHolder>Right Arm", holder, armAt(right, SR))
	set("MainHolder>Left Arm", holder, armAt(left, SL))
	set("MainHolder>Bucket", holder, cf * r.rel)
	vm.raw, vm.fadeFrom = nil, nil

	local show = kind
	if active and f.action == "throw" and t >= M.RELEASE then
		show = "empty"
	elseif active and f.action == "scoop" and t >= M.SCOOP_FILL and f.kind then
		show = f.kind
	end
	for part, name in pairs(r.content) do
		part.LocalTransparencyModifier = (visible and show == name) and 0 or 1
	end
	shared.BucketVMPart = visible and r.part or nil
end

local function between(a, b)
	local d = a:Dot(b)
	if d > 0.99999 then
		return CFrame.identity
	elseif d < -0.99999 then
		return CFrame.fromAxisAngle(Vector3.xAxis, math.pi)
	end
	return CFrame.fromAxisAngle(a:Cross(b).Unit, math.acos(d))
end

local function armTransform(m, arm, attName, target)
	local C0, C1 = m.C0, m.C1
	local restArm = C0 * C1:Inverse()
	local att = arm:FindFirstChild(attName)
	local gripLocal = att and att.Position or Vector3.new(0, -1, 0)
	local pivot = C0.Position
	local g = restArm:VectorToWorldSpace(gripLocal - C1.Position)
	local q = between(g.Unit, (target - pivot).Unit)
	local armRel = CFrame.new(pivot) * q * CFrame.new(-pivot) * restArm
	return C0:Inverse() * armRel * C1
end

local function base(st, m)
	local wrote = st.wrote[m]
	if wrote and m.Transform == wrote then
		return st.base[m] or CFrame.identity
	end
	st.base[m] = m.Transform
	return m.Transform
end

local function write(st, m, value)
	m.Transform = value
	st.wrote[m] = value
end

function M.apply3P(character, tool, act, now, dt, st)
	st.wrote = st.wrote or {}
	st.base = st.base or {}
	st.w = st.w or 0
	local torso = character:FindFirstChild("Torso")
	local hrp = character:FindFirstChild("HumanoidRootPart")
	local hum = character:FindFirstChildOfClass("Humanoid")
	local rightArm = character:FindFirstChild("Right Arm")
	local leftArm = character:FindFirstChild("Left Arm")
	if not (torso and hrp and hum and rightArm and leftArm) then
		return
	end
	local rs, ls = torso:FindFirstChild("Right Shoulder"), torso:FindFirstChild("Left Shoulder")
	local rh, lh = torso:FindFirstChild("Right Hip"), torso:FindFirstChild("Left Hip")
	local root = hrp:FindFirstChild("RootJoint")
	local weld = rightArm:FindFirstChild("RightGrip")
	local state = hum:GetState()
	local off = tool == nil
		or hum.Health <= 0
		or state == Enum.HumanoidStateType.Swimming
		or state == Enum.HumanoidStateType.Seated
		or state == Enum.HumanoidStateType.Dead
	st.w = math.clamp(st.w + (off and -dt or dt) / M.FADE, 0, 1)
	if weld ~= st.weld then
		st.weld = weld
		st.c0 = weld and weld.C0
	end
	if st.w <= 0 or not (rs and ls and root) then
		if weld and st.c0 then
			weld.C0 = st.c0
		end
		return
	end
	local w = ease(st.w)

	local row = act and M.frame3P(act.action, now - act.t0)
	row = row or M.REST3P
	local G = Vector3.new(0, row[1], row[2])
	local tip, lean, rim = row[3], row[4], row[5]
	local v = hrp.AssemblyLinearVelocity
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	st.ph = (st.ph or 0) + dt * speed * 0.55
	local sway = (row == M.REST3P) and math.min(1, speed / 16) or 0
	G += Vector3.new(0, math.abs(math.sin(st.ph)) * 0.06 * sway, 0)
	tip += math.sin(st.ph) * 4 * sway

	local cf = M.bucketCF(G, tip, 1)
	local rT = armTransform(rs, rightArm, "RightGripAttachment", cf * M.handLocal(1, rim, 1))
	local lT = armTransform(ls, leftArm, "LeftGripAttachment", cf * M.handLocal(-1, rim, 1))
	local rFinal = base(st, rs):Lerp(rT, w)
	write(st, rs, rFinal)
	write(st, ls, base(st, ls):Lerp(lT, w))

	local bend = CFrame.new(M.HIP) * CFrame.Angles(math.rad(-lean * w), 0, 0) * CFrame.new(-M.HIP)
	local rootBase = base(st, root)
	write(st, root, rootBase * (root.C1:Inverse() * bend * root.C1))
	for _, hip in ipairs({ rh, lh }) do
		if hip then
			write(st, hip, (hip.C0:Inverse() * bend:Inverse() * hip.C0) * base(st, hip))
		end
	end

	if weld and st.c0 and tool and tool:FindFirstChild("Handle") then
		local rel = tool:GetAttribute("BucketRel") or CFrame.new(0, 0.852, 0)
		local armRel = rs.C0 * rFinal * rs.C1:Inverse()
		local handle = cf * rel
		weld.C0 = st.c0:Lerp(armRel:Inverse() * handle * weld.C1, w)
	end
end

return M
