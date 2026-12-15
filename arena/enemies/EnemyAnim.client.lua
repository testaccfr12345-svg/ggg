local RunService = game:GetService("RunService")

local camera = workspace.CurrentCamera
local V = Vector3.new

local GUARD = {
	RS = V(70, 30, 0), LS = V(75, -30, 0), RH = V(-8, 0, 0), LH = V(10, 0, 0), Neck = V(0, 12, 0), Root = V(-4, -12, 0),
}
local POSES = {
	calm = { RS = V(0, 0, 3), LS = V(0, 0, -3), RH = V(), LH = V(), Neck = V(), Root = V() },
	guard = GUARD,
	notice = { RS = V(65, 26, 0), LS = V(70, -26, 0), RH = V(-6, 0, 0), LH = V(8, 0, 0), Neck = V(6, 0, 0), Root = V(6, 0, 0) },
	windR = { RS = V(45, 10, 14), LS = GUARD.LS, RH = V(-10, 0, 0), LH = V(12, 0, 0), Neck = V(0, 24, 0), Root = V(2, -24, 0) },
	punchR = { RS = V(92, 14, 0), LS = V(70, -34, 0), RH = V(-14, 0, 0), LH = V(14, 0, 0), Neck = V(0, -22, 0), Root = V(-8, 22, 0) },
	windL = { RS = GUARD.RS, LS = V(45, -10, -14), RH = V(-10, 0, 0), LH = V(12, 0, 0), Neck = V(0, -24, 0), Root = V(2, 24, 0) },
	punchL = { RS = V(70, 34, 0), LS = V(92, -14, 0), RH = V(-14, 0, 0), LH = V(14, 0, 0), Neck = V(0, 22, 0), Root = V(-8, -22, 0) },
	block = { RS = V(105, 42, 0), LS = V(105, -42, 0), RH = V(-8, 0, 0), LH = V(10, 0, 0), Neck = V(-12, 0, 0), Root = V(-8, 0, 0) },
	hit = { RS = V(50, 20, 0), LS = V(50, -20, 0), RH = V(-4, 0, 0), LH = V(6, 0, 0), Neck = V(20, 0, 0), Root = V(14, 0, 0) },
}
local SPEED = { punchR = 32, punchL = 32, hit = 30, windR = 12, windL = 12, block = 20, notice = 18 }
local JOINTS = {
	RS = { "Torso", "Right Shoulder" }, LS = { "Torso", "Left Shoulder" }, RH = { "Torso", "Right Hip" },
	LH = { "Torso", "Left Hip" }, Neck = { "Torso", "Neck" }, Root = { "HumanoidRootPart", "RootJoint" },
}

local rigs = {}

local function setup(m)
	if rigs[m] then return end
	local r = { model = m, j = {}, base = {}, cur = {}, ph = 0, t = math.random() * 10, root = m:WaitForChild("HumanoidRootPart", 5), head = m:FindFirstChild("Head") }
	if not r.root then return end
	for k, path in pairs(JOINTS) do
		local part = m:WaitForChild(path[1], 5)
		local j = part and part:WaitForChild(path[2], 5)
		if not j then return end
		r.j[k], r.base[k], r.cur[k] = j, j.C0, V()
	end
	rigs[m] = r
end

local function track(folder)
	for _, m in ipairs(folder:GetChildren()) do task.spawn(setup, m) end
	folder.ChildAdded:Connect(function(m) task.spawn(setup, m) end)
	folder.ChildRemoved:Connect(function(m) rigs[m] = nil end)
end
task.spawn(function() track(workspace:WaitForChild("Enemies")) end)

local function rad(v)
	return CFrame.fromEulerAnglesYXZ(math.rad(v.X), math.rad(v.Y), math.rad(v.Z))
end

RunService.RenderStepped:Connect(function(dt)
	for m, r in pairs(rigs) do
		if not m.Parent then
			rigs[m] = nil
			continue
		end
		local mode = m:GetAttribute("Mode") or "calm"
		if mode == "dead" then continue end
		local act = m:GetAttribute("Act") or ""
		r.t += dt
		local pose = POSES[act] or (mode == "fight" and POSES.guard or POSES.calm)
		local k = SPEED[act] or 12
		local a = 1 - math.exp(-k * dt)

		local v = r.root.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		local moving = speed > 1.5
		r.ph += dt * speed * 0.9
		local run = math.clamp((speed - 9) / 6, 0, 1)
		local amp = moving and (28 + 24 * run) or 0
		local s = math.sin(r.ph)
		local armSwing = mode == "fight" and 0.15 or 0.7

		local pitch = 0
		if mode == "fight" and r.head then
			local d = camera.CFrame.Position - r.head.Position
			pitch = math.clamp(math.deg(math.atan2(d.Y, Vector3.new(d.X, 0, d.Z).Magnitude)), -30, 30)
		end

		local add = {
			RS = V(-s * amp * armSwing, 0, 0), LS = V(s * amp * armSwing, 0, 0),
			RH = V(s * amp, 0, 0), LH = V(-s * amp, 0, 0),
			Neck = V(pitch * 0.7, 0, 0), Root = V(-8 * run, 0, 0),
		}
		if not moving and mode == "calm" then
			local b = math.sin(r.t * 1.6)
			add.RS += V(b * 2, 0, 0)
			add.LS += V(-b * 2, 0, 0)
			add.Neck += V(0, math.sin(r.t * 0.35) * 25, 0)
		end
		local bounce = (mode == "fight" and not moving) and math.sin(r.t * 5.5) * 0.06 or 0

		for name, j in pairs(r.j) do
			local target = pose[name] + add[name]
			local c = r.cur[name]:Lerp(target, a)
			r.cur[name] = c
			local base = r.base[name]
			local pos = name == "Root" and base.Position + V(0, bounce, 0) or base.Position
			j.C0 = CFrame.new(pos) * rad(c) * base.Rotation
		end
	end
end)
