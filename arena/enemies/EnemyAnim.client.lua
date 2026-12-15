local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local camera = workspace.CurrentCamera
local V = Vector3.new
local SWING = "rbxassetid://130364919729356"
local BLOOD = Color3.fromRGB(105, 8, 8)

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
	hitHead = { RS = V(55, 22, 0), LS = V(58, -22, 0), RH = V(-4, 0, 0), LH = V(6, 0, 0), Neck = V(30, 0, 0), Root = V(10, 0, 0) },
	hitBody = { RS = V(40, 18, 0), LS = V(45, -18, 0), RH = V(-6, 0, 0), LH = V(8, 0, 0), Neck = V(-12, 8, 0), Root = V(9, -26, 0) },
	hitSpinL = { RS = V(45, 10, 10), LS = V(40, -10, -10), RH = V(-6, 0, 0), LH = V(8, 0, 0), Neck = V(10, -12, 0), Root = V(6, 35, 0) },
	hitSpinR = { RS = V(40, 10, 10), LS = V(45, -10, -10), RH = V(-6, 0, 0), LH = V(8, 0, 0), Neck = V(10, 12, 0), Root = V(6, -35, 0) },
	stumble = { RS = V(30, 0, 35), LS = V(30, 0, -35), RH = V(-15, 0, 0), LH = V(15, 0, 0), Neck = V(22, 0, 0), Root = V(18, 0, 0) },
	dodge = { RS = V(70, 34, 0), LS = V(74, -34, 0), RH = V(10, 0, 0), LH = V(-10, 0, 0), Neck = V(-6, 0, 0), Root = V(12, 0, 0) },
}
local SPEED = { punchR = 32, punchL = 32, hitHead = 30, hitBody = 30, hitSpinL = 26, hitSpinR = 26, stumble = 18, dodge = 22, windR = 12, windL = 12, block = 20, notice = 18 }
local JOINTS = {
	RS = { "Torso", "Right Shoulder" }, LS = { "Torso", "Left Shoulder" }, RH = { "Torso", "Right Hip" },
	LH = { "Torso", "Left Hip" }, Neck = { "Torso", "Neck" }, Root = { "HumanoidRootPart", "RootJoint" },
}

local rigs = {}

local function blood(part)
	if not part then return end
	local to = camera.CFrame.Position - part.Position
	local out = V(to.X, 0, to.Z).Magnitude > 0.01 and V(to.X, 0, to.Z).Unit or V(0, 0, 1)
	local origin = part.Position + out * 0.55 + V(0, 0.2, 0)
	for _ = 1, 5 do
		local d = Instance.new("Part")
		d.Shape = Enum.PartType.Ball
		local sz = 0.08 + math.random() * 0.07
		d.Size = V(sz, sz, sz)
		d.Color = BLOOD
		d.Material = Enum.Material.SmoothPlastic
		d.CanCollide = false
		d.CanQuery = false
		d.CanTouch = false
		d.CastShadow = false
		d.Massless = true
		d.CFrame = CFrame.new(origin + V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 0.3)
		d.AssemblyLinearVelocity = (-out * (2 + math.random() * 4)) + V((math.random() - 0.5) * 6, 3 + math.random() * 4, (math.random() - 0.5) * 6)
		d.Parent = workspace
		TweenService:Create(d, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
		task.delay(0.5, function() d:Destroy() end)
	end
end

local function bubble(r, line)
	if not r.head then return end
	local g = r.bubble
	if not g then
		g = Instance.new("BillboardGui")
		g.Name = "Talk"
		g.Size = UDim2.fromOffset(320, 40)
		g.StudsOffset = V(0, 2.7, 0)
		g.MaxDistance = 70
		g.LightInfluence = 0
		local f = Instance.new("Frame")
		f.Name = "Bar"
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromOffset(0, 30)
		f.AutomaticSize = Enum.AutomaticSize.X
		f.BackgroundColor3 = Color3.fromRGB(14, 14, 16)
		f.BackgroundTransparency = 0.12
		f.BorderSizePixel = 0
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 10)
		pad.PaddingRight = UDim.new(0, 10)
		pad.Parent = f
		local t = Instance.new("TextLabel")
		t.Name = "Line"
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(0, 1)
		t.AutomaticSize = Enum.AutomaticSize.X
		t.Font = Enum.Font.GothamBold
		t.TextSize = 17
		t.TextColor3 = Color3.new(1, 1, 1)
		t.RichText = true
		t.Parent = f
		f.Parent = g
		g.Adornee = r.head
		g.Parent = r.head
		r.bubble = g
	end
	local name = r.model:GetAttribute("Name") or "Rookie"
	g.Bar.Line.Text = '<font color="#FFD23C">' .. name .. ':</font> ' .. line
	g.Enabled = true
	r.sayUntil = os.clock() + 2.2
end

local function setup(m)
	if rigs[m] then return end
	local r = { model = m, j = {}, base = {}, cur = {}, ph = 0, t = math.random() * 10, root = m:WaitForChild("HumanoidRootPart", 5), head = m:FindFirstChild("Head"), freeze = 0, flash = 0, colors = {}, sayUntil = 0 }
	if not r.root then return end
	for k, path in pairs(JOINTS) do
		local part = m:WaitForChild(path[1], 5)
		local j = part and part:WaitForChild(path[2], 5)
		if not j then return end
		r.j[k], r.base[k], r.cur[k] = j, j.C0, V()
	end
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then r.colors[p] = p.Color end
	end
	m:GetAttributeChangedSignal("HitAt"):Connect(function()
		r.freeze = os.clock() + 0.07
		r.flash = os.clock() + 0.1
		for p, c in pairs(r.colors) do p.Color = c:Lerp(Color3.new(0, 0, 0), 0.4) end
		local act = m:GetAttribute("Act")
		blood((act == "hitHead") and m:FindFirstChild("Head") or m:FindFirstChild("Torso"))
	end)
	m:GetAttributeChangedSignal("SayAt"):Connect(function()
		local line = m:GetAttribute("Say")
		if line then bubble(r, line) end
	end)
	m:GetAttributeChangedSignal("Act"):Connect(function()
		local act = m:GetAttribute("Act") or ""
		if act:sub(1, 5) == "punch" and r.head then
			local snd = Instance.new("Sound")
			snd.SoundId = SWING
			snd.Volume = 0.5
			snd.PlaybackSpeed = 0.85 + math.random() * 0.1
			snd.RollOffMaxDistance = 40
			snd.Parent = r.head
			snd:Play()
			task.delay(2, function() snd:Destroy() end)
		end
	end)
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
		local clock = os.clock()
		if r.flash > 0 and clock > r.flash then
			r.flash = 0
			for p, c in pairs(r.colors) do if p.Parent then p.Color = c end end
		end
		if r.bubble and r.bubble.Enabled and clock > r.sayUntil then r.bubble.Enabled = false end
		local mode = m:GetAttribute("Mode") or "calm"
		if mode == "dead" or clock < r.freeze then continue end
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
