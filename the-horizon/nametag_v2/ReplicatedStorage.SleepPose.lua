local SleepPose = {}

SleepPose.DOWN = 3.05
SleepPose.UP = 2.5
SleepPose.WAKE = 1.6
SleepPose.SKIP = 5
SleepPose.SETTLE = 1.4

local V = Vector3.new
local ZERO = { rh = Vector3.zero, lh = Vector3.zero, rs = Vector3.zero, ls = Vector3.zero, neck = Vector3.zero, root = Vector3.zero }

local function facing(pos, look, up)
	return CFrame.fromMatrix(pos, look:Cross(up).Unit, up)
end

local BASE = {
	stand = { cf = facing(V(3.7, 3, 0.9), V(1, 0, 0), V(0, 1, 0)), j = ZERO },
	sit = {
		cf = facing(V(1.65, 3.55, 0.9), V(1, 0, 0), V(0, 1, 0)),
		j = { rh = V(1.35, 0.08, 0.1), lh = V(1.35, 0.08, 0.1), rs = V(-0.3, 0.12, 0), ls = V(-0.3, 0.12, 0), neck = V(0.15, 0, 0), root = Vector3.zero },
	},
	lean = {
		cf = facing(V(1.35, 3.45, 1.1), V(1, 0.25, 0), V(-0.25, 1, 0.35).Unit),
		j = { rh = V(1.3, 0.05, 0.1), lh = V(1.45, 0.05, 0.1), rs = V(1.0, 0, -1.0), ls = V(-0.2, 0.15, 0), neck = V(0.1, 0, 0.1), root = Vector3.zero },
	},
	side = {
		cf = facing(V(0.35, 3.3, 1.95), V(1, 0, 0), V(0, 0, 1)),
		j = { rh = V(0.75, 0, 0), lh = V(0.95, 0, 0), rs = V(1.5, 0, -1.55), ls = V(0.35, 0, 0), neck = V(0.1, 0, 0.15), root = Vector3.zero },
	},
	back = {
		cf = facing(V(0, 2.6, 1.95), V(0, 1, 0), V(0, 0, 1)),
		j = { rh = V(0, 0.06, 0.25), lh = V(0, 0.06, 0.25), rs = V(0.08, 0.1, 0), ls = V(0.08, 0.1, 0), neck = V(0.22, 0, 0), root = Vector3.zero },
	},
}
SleepPose.BASE = BASE

local MAT = {
	stand = { cf = facing(V(0, 3.1, -1.2), V(0, 0, -1), V(0, 1, 0)), j = ZERO },
	crouch = {
		cf = facing(V(0, 2.91, -1.14), V(0, -0.342, -0.94), V(0, 0.94, -0.342)),
		j = { rh = V(1.13, 0.08, 0.1), lh = V(1.13, 0.08, 0.1), rs = V(0.7, 0.1, 0), ls = V(0.55, 0.1, 0), neck = V(0.15, 0, 0), root = Vector3.zero },
	},
	sit = {
		cf = facing(V(0, 1.66, -0.5), V(0, 0, -1), V(0, 1, 0)),
		j = { rh = V(1.57, 0.06, 0.1), lh = V(1.57, 0.06, 0.1), rs = V(-0.35, 0.15, 0), ls = V(-0.35, 0.15, 0), neck = V(0.1, 0, 0), root = Vector3.zero },
	},
	recline = {
		cf = facing(V(0, 1.27, 0.27), V(0, 0.766, -0.643), V(0, 0.643, 0.766)),
		j = { rh = V(0.7, 0.06, 0.15), lh = V(0.7, 0.06, 0.15), rs = V(-0.87, 0.2, 0), ls = V(-0.87, 0.2, 0), neck = V(0.3, 0, 0), root = Vector3.zero },
	},
	back = {
		cf = facing(V(0, 0.6, 0.5), V(0, 1, 0), V(0, 0, 1)),
		j = { rh = V(0, 0.06, 0.25), lh = V(0, 0.06, 0.25), rs = V(0.08, 0.1, 0), ls = V(0.08, 0.1, 0), neck = V(0.05, 0, 0), root = Vector3.zero },
	},
}
SleepPose.MAT = MAT

local TRACKS = {
	down = { { 0, "from" }, { 0.95, "sit" }, { 1.25, "lean" }, { 2.25, "side" }, { 3.05, "back" } },
	up = { { 0, "back" }, { 0.7, "side" }, { 1.65, "sit" }, { 2.5, "stand" } },
}
local MAT_TRACKS = {
	down = { { 0, "from" }, { 0.9, "crouch" }, { 1.65, "sit" }, { 2.35, "recline" }, { 3.05, "back" } },
	up = { { 0, "back" }, { 0.6, "recline" }, { 1.15, "sit" }, { 1.85, "crouch" }, { 2.5, "stand" } },
}

local function flip(v)
	return V(-v.X, v.Y, v.Z)
end

local function mirror(key)
	local cf = key.cf
	local j = key.j
	return {
		cf = CFrame.fromMatrix(flip(cf.Position), -flip(cf.RightVector), flip(cf.UpVector), flip(-cf.LookVector)),
		j = { rh = j.lh, lh = j.rh, rs = j.ls, ls = j.rs, neck = V(j.neck.X, -j.neck.Y, -j.neck.Z), root = V(j.root.X, -j.root.Y, -j.root.Z) },
	}
end

local function sides(base)
	local set = { [1] = base, [-1] = {} }
	for name, key in pairs(base) do
		set[-1][name] = mirror(key)
	end
	return set
end
local KINDS = {
	Bed = { sides = sides(BASE), tracks = TRACKS },
	SleepingMat = { sides = sides(MAT), tracks = MAT_TRACKS },
}

function SleepPose.kind(model)
	local name = model and model:GetAttribute("Deployable")
	return KINDS[name] and name or "Bed"
end

function SleepPose.key(side, name, kind)
	return (KINDS[kind] or KINDS.Bed).sides[side == -1 and -1 or 1][name]
end

local function smooth(u)
	return u * u * (3 - 2 * u)
end

local function blend(a, b, u)
	local j = {}
	for k, v in pairs(a.j) do
		j[k] = v:Lerp(b.j[k], u)
	end
	return { cf = a.cf:Lerp(b.cf, u), j = j }
end

function SleepPose.sample(phase, t, side, from, kind)
	local set = KINDS[kind] or KINDS.Bed
	local keys = set.sides[side == -1 and -1 or 1]
	local track = set.tracks[phase]
	if track then
		for i = 2, #track do
			local a, b = track[i - 1], track[i]
			if t < b[1] or i == #track then
				local ka = a[2] == "from" and { cf = from or keys.stand.cf, j = ZERO } or keys[a[2]]
				return blend(ka, keys[b[2]], smooth(math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1)))
			end
		end
	end
	local k = keys.back
	local br = math.sin(t * math.pi * 2 / 4.6)
	local j = table.clone(k.j)
	j.root = k.j.root + V(0.012 * br, 0, 0)
	j.neck = k.j.neck - V(0.015 * br, 0, 0)
	j.rs = k.j.rs + V(0, 0.012 * br, 0)
	j.ls = k.j.ls + V(0, 0.012 * br, 0)
	return { cf = k.cf, j = j }
end

local NAMES = { rh = "Right Hip", lh = "Left Hip", rs = "Right Shoulder", ls = "Left Shoulder", neck = "Neck", root = "RootJoint" }
SleepPose.NAMES = NAMES

function SleepPose.transform(name, v)
	if name == "rh" or name == "rs" then
		return CFrame.Angles(-v.Y, -v.Z, v.X)
	elseif name == "lh" or name == "ls" then
		return CFrame.Angles(-v.Y, v.Z, -v.X)
	end
	return CFrame.Angles(v.X, v.Z, v.Y)
end

function SleepPose.motors(character)
	local torso = character:FindFirstChild("Torso")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not torso or not root then
		return nil
	end
	local m = {}
	for k, n in pairs(NAMES) do
		local motor = (k == "root" and root or torso):FindFirstChild(n)
		if not motor or not motor:IsA("Motor6D") then
			return nil
		end
		m[k] = motor
	end
	return m
end

function SleepPose.apply(motors, pose)
	for k, motor in pairs(motors) do
		motor.Transform = SleepPose.transform(k, pose.j[k])
	end
end

return SleepPose
