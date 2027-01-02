local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local UIS = game:GetService("UserInputService")
local kit = RS:WaitForChild("VideoKit")
local Clips = require(kit:WaitForChild("Clips"))
local BearClips = require(kit:WaitForChild("BearClips"))
local Rig = require(kit:WaitForChild("Rig"))
local makeScenes = require(kit:WaitForChild("Scenes"))
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local V, C, A, R = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local AWAY = C(0, -400, 0)
local stage = Instance.new("Folder")
stage.Name = "Stage"
stage.Parent = workspace
local E = {}
local used = {}

local function noise(x, z) return math.noise(x * 0.045, z * 0.045, 3.7) end
local function height(x, z)
	if z > 0 then return math.max(-15, -0.35 * z) end
	local u = math.min(1, -z / 40)
	local flat = (math.abs(x) < 16 and z < -40 and z > -70) and 0 or 1
	return 9 * u * u * (3 - 2 * u) + noise(x, z) * 2.2 * u * u * flat
end
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = { workspace.Terrain }
ray.IgnoreWater = true
local cache = {}
function E.ground(x, z)
	local k = math.floor(x * 20 + 0.5) * 100000 + math.floor(z * 20 + 0.5)
	local y = cache[k]
	if not y then
		local r = workspace:Raycast(V(x, 40, z), V(0, -80, 0), ray)
		y = r and r.Position.Y or height(x, z)
		cache[k] = y
	end
	return y
end

local function freeze(m)
	local l = m:GetDescendants()
	table.insert(l, m)
	for _, d in ipairs(l) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
end

local function world()
	local T = workspace.Terrain
	T:Clear()
	local M = Enum.Material
	T.WaterColor = Color3.fromRGB(18, 96, 112)
	T.WaterReflectance = 1
	T.WaterTransparency = 0.45
	T.WaterWaveSize = 0.15
	T.WaterWaveSpeed = 10
	pcall(function() T:SetMaterialColor(M.Sand, Color3.fromRGB(196, 170, 122)) end)
	pcall(function() T:SetMaterialColor(M.Grass, Color3.fromRGB(86, 112, 52)) end)
	local lo, hi = V(-184, -28, -152), V(184, 24, 72)
	for x0 = lo.X, hi.X - 1, 92 do
		local reg = Region3.new(V(x0, lo.Y, lo.Z), V(x0 + 92, hi.Y, hi.Z))
		local nx, ny, nz = 23, (hi.Y - lo.Y) / 4, (hi.Z - lo.Z) / 4
		local mat, occ = {}, {}
		for i = 1, nx do
			mat[i], occ[i] = {}, {}
			for j = 1, ny do
				mat[i][j], occ[i][j] = {}, {}
				local cy = lo.Y + (j - 0.5) * 4
				for k = 1, nz do
					local wx, wz = x0 + (i - 0.5) * 4, lo.Z + (k - 0.5) * 4
					local h = height(wx, wz)
					local o = math.clamp((h - cy) / 4 + 0.5, 0, 1)
					if o > 0 then
						mat[i][j][k], occ[i][j][k] = h > 6.4 and M.Grass or M.Sand, o
					elseif cy < 0 then
						mat[i][j][k], occ[i][j][k] = M.Water, math.clamp(-cy / 4 + 0.5, 0, 1)
					else
						mat[i][j][k], occ[i][j][k] = M.Air, 0
					end
				end
			end
		end
		T:WriteVoxels(reg, 4, mat, occ)
		task.wait()
	end
	for x0 = -600, 599, 300 do
		T:FillBlock(C(x0 + 150, -14, 336), V(300, 28, 528), M.Water)
		task.wait()
	end
	T:FillBlock(C(-392, -14, -40), V(416, 28, 224), M.Water)
	T:FillBlock(C(392, -14, -40), V(416, 28, 224), M.Water)
	T:FillBall(V(30, -34, 470), 74, M.Sand)
	T:FillBall(V(34, -30, 484), 76, M.Grass)
	T:FillBall(V(-24, -40, 500), 70, M.Grass)
	T:FillBall(V(62, -10, 520), 62, M.Rock)
	local bed = Instance.new("Part")
	bed.Anchored = true
	bed.Size = V(2000, 2, 1400)
	bed.CFrame = C(0, -31, 400)
	bed.Color = Color3.fromRGB(36, 70, 72)
	bed.Material = M.Sand
	bed.Parent = stage
	table.clear(cache)
end

local function bark(m)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("MeshPart") and string.find(p.Name, "Bark") then return p end
	end
	return m:FindFirstChildWhichIsA("BasePart", true)
end
local function plant(name, x, z, yaw, scale, y)
	local m = kit:FindFirstChild(name):Clone()
	freeze(m)
	if scale then m:ScaleTo(scale) end
	local b = bark(m)
	m.PrimaryPart = b
	local at = C(x, (y or E.ground(x, z)) - 0.6 + b.Size.Y / 2, z) * A(0, R(yaw), 0)
	m:PivotTo(at * b.CFrame:ToObjectSpace(m:GetPivot()))
	m.Parent = stage
	return m
end

local JN = { Neck = "Head", RootJoint = "Torso", ["Right Shoulder"] = "Right Arm", ["Left Shoulder"] = "Left Arm", ["Right Hip"] = "Right Leg", ["Left Hip"] = "Left Leg" }
local LIMB = { L_Leg = "Left Leg", R_Leg = "Right Leg", L_Arm = "Left Arm", R_Arm = "Right Arm", Body = "Torso", Hat = "Head", t = "Head" }
local ARM = CFrame.new(0, -1, 0, 1, 0, 0, 0, 0, 1, 0, -1, 0)
local HOLD = {
	sword = { "Cutlass", ARM * CFrame.new(0, -1.2531, -0.8722, -0.9975, -0.0713, -0.0016, -0.0575, 0.7903, 0.61, -0.0422, 0.6085, -0.7924):Inverse() },
	captain = { "Captain Cutlass", ARM * CFrame.new(0, -1.4397, -0.505, -0.9963, -0.0856, 0.0059, -0.0771, 0.9228, 0.3775, -0.0377, 0.3757, -0.926):Inverse() },
	bow = { "Bow", CFrame.new(-0.1007, -0.4668, -0.0615, 0.9997, -0.0064, 0.0252, -0.0248, 0.0634, 0.9977, -0.0079, -0.998, 0.0633) },
	hammer = { "Building Hammer", CFrame.new(-0.0017, -0.8825, -0.4363, 1, 0, 0, 0, 0, 1, 0, -1, 0) },
	spear = { "Stone Spear", CFrame.new(0, -1, 0) * A(R(-45), 0, 0) },
}
local function actor(name, tag)
	local m = kit:FindFirstChild(name):Clone()
	local o = { c0 = {}, c1 = {}, parts = {}, loose = {}, tools = {} }
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("Motor6D") and JN[d.Name] then
			o.c0[JN[d.Name]] = d.C0
			o.c1[JN[d.Name]] = d.C1:Inverse()
		end
	end
	for _, d in ipairs(m:GetChildren()) do
		if d:IsA("BasePart") then
			local l = LIMB[d.Name]
			if l and m:FindFirstChild(l) then
				table.insert(o.loose, { d, l, m[l].CFrame:ToObjectSpace(d.CFrame) })
			else
				o.parts[d.Name] = d
			end
		end
	end
	freeze(m)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("Motor6D") then d:Destroy() end
	end
	local h = m:FindFirstChildOfClass("Humanoid")
	if h then
		h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		pcall(function() h.EvaluateStateMachine = false end)
	end
	m.Name = tag
	m.Parent = stage
	function o.pose(root, layers, adj, tool)
		used[o] = true
		o.away = false
		local P = Rig.solve(o, Clips, root, layers, adj)
		local ps, cs = {}, {}
		for n, p in pairs(o.parts) do
			if P[n] then
				table.insert(ps, p)
				table.insert(cs, P[n])
			end
		end
		for _, l in ipairs(o.loose) do
			table.insert(ps, l[1])
			table.insert(cs, P[l[2]] * l[3])
		end
		if tool == "sword" and name == "Captain" then tool = "captain" end
		if tool and not o.tools[tool] then
			local t = kit:FindFirstChild(HOLD[tool][1]):Clone()
			freeze(t)
			t.Parent = m
			o.tools[tool] = t
		end
		for n, t in pairs(o.tools) do
			table.insert(ps, t)
			table.insert(cs, n == tool and P["Right Arm"] * HOLD[n][2] or AWAY)
		end
		workspace:BulkMoveTo(ps, cs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	function o.hide()
		if o.away then return end
		o.away = true
		m:PivotTo(AWAY)
		for _, t in pairs(o.tools) do t.CFrame = AWAY end
	end
	return o
end

local function prop(m)
	freeze(m)
	m.Parent = stage
	local o = {}
	function o.at(cf)
		used[o] = true
		o.away = false
		m:PivotTo(cf)
	end
	function o.hide()
		if o.away then return end
		o.away = true
		m:PivotTo(AWAY)
	end
	return o
end

local things = {}
local function build()
	world()
	for _, t in ipairs({ { "JunglePalm3", -30, -25, 40 }, { "JunglePalm3", -17, -37, 160, 0.8 }, { "JunglePalm3", 27, -31, 250, 0.9 }, { "JunglePalm3", 44, -23, 100 }, { "JunglePalm3", 78, -30, 20, 0.85 }, { "JunglePalm3", 48, -40, 300, 0.75 }, { "JunglePalm3", -62, -28, 200 }, { "JunglePalm3", 96, -24, 140, 0.9 }, { "JungleTree2", -46, -66, 0 }, { "JungleTree2", -20, -92, 80 }, { "JungleTree2", 24, -96, 190 }, { "JungleTree2", 52, -70, 260 }, { "JungleTree2", 88, -76, 30 }, { "JungleTree2", 0, -120, 120 }, { "JungleTree2", -84, -70, 300 }, { "JungleTree2", 120, -60, 210 } }) do
		plant(t[1], t[2], t[3], t[4], t[5])
	end
	local bushes = { "bush a", "bush b", "bush c" }
	for i, p in ipairs({ { -9, -38 }, { 13, -40 }, { -13, -47 }, { 17, -52 }, { -18, -58 }, { 19, -64 }, { -8, -74 }, { 11, -78 }, { -24, -34 }, { 33, -40 }, { 40, -52 }, { 56, -38 }, { 70, -42 }, { -40, -44 }, { 50, -30 }, { 74, -34 }, { 66, -52 }, { -34, -56 }, { 28, -72 }, { -3, -88 } }) do
		local m = kit:FindFirstChild(bushes[(i - 1) % 3 + 1]):Clone()
		freeze(m)
		m.Parent = stage
		local b = m:FindFirstChildWhichIsA("MeshPart", true)
		m:PivotTo(C(p[1], E.ground(p[1], p[2]) + b.Size.Y / 2 - 0.5, p[2]) * A(0, i * 1.7, 0) * b.CFrame:ToObjectSpace(m:GetPivot()))
	end
	for i, p in ipairs({ { -38, 468, 1 }, { 4, 440, 0.9 }, { 40, 452, 1.1 }, { 66, 470, 1 }, { 20, 470, 1.2 } }) do
		local r = workspace:Raycast(V(p[1], 90, p[2]), V(0, -140, 0), ray)
		if r then plant("JunglePalm3", p[1], p[2], i * 70, p[3], r.Position.Y) end
	end
	local rock = kit:FindFirstChild("stone boulder"):Clone()
	freeze(rock)
	for i, q in ipairs({ { 17, -9 }, { -26, -13 }, { 52, -13 } }) do
		local b = rock:FindFirstChildWhichIsA("MeshPart", true):Clone()
		b.CFrame = C(q[1], E.ground(q[1], q[2]) + 1.2, q[2]) * A(0, i * 2, 0)
		b.Parent = stage
	end
	E.man = actor("Caveman", "You")
	E.friend = actor("Cavewoman", "Friend")
	E.Captain = actor("Captain", "Captain")
	E.Swordsman = actor("Swordsman", "Sword1")
	E.Swordsman2 = actor("Swordsman", "Sword2")
	E.Marksman = actor("Marksman", "Marks1")
	E.Marksman2 = actor("Marksman", "Marks2")
	for _, n in ipairs({ "man", "friend", "Captain", "Swordsman", "Swordsman2", "Marksman", "Marksman2" }) do table.insert(things, E[n]) end

	local bm = kit:FindFirstChild("SKM_Bear_Animations"):Clone()
	local wild = bm:FindFirstChild("BearWild")
	if wild then wild:Destroy() end
	local broot, bmesh = bm:FindFirstChild("RootPart"), bm:FindFirstChild("BearGrizzly")
	local bones = {}
	for _, d in ipairs(bm:GetDescendants()) do
		if d:IsA("Bone") then bones[d.Name] = d elseif d:IsA("Motor6D") then d:Destroy() end
	end
	freeze(bm)
	bm.Parent = stage
	local off = broot.CFrame:ToObjectSpace(bmesh.CFrame)
	local bear = {}
	function E.bear(cf, clip, t)
		used[bear] = true
		bear.away = false
		broot.CFrame = cf
		bmesh.CFrame = cf * off
		local c = BearClips[clip]
		for n, d in pairs(c.data) do
			local b = bones[n]
			if b then b.Transform = Rig.sample(d, c.loop, t) end
		end
	end
	function bear.hide()
		if bear.away then return end
		bear.away = true
		broot.CFrame = AWAY
		bmesh.CFrame = AWAY
	end
	table.insert(things, bear)

	local boat = kit:FindFirstChild("Boat"):Clone()
	local br = boat:FindFirstChild("RootPart")
	for _, d in ipairs(boat:GetDescendants()) do
		if d:IsA("Motor6D") then d:Destroy() end
	end
	local flip = br.CFrame:ToObjectSpace(boat:GetPivot())
	local bp = prop(boat)
	E.boat = function(cf) bp.at(cf * flip) end
	table.insert(things, bp)

	local nut = Instance.new("Part")
	nut.Shape = Enum.PartType.Ball
	nut.Size = V(1.15, 1.15, 1.15)
	nut.Color = Color3.fromRGB(92, 62, 36)
	nut.Material = Enum.Material.Wood
	local nm = Instance.new("Model")
	nut.Parent = nm
	nm.PrimaryPart = nut
	local np = prop(nm)
	E.coconut = np.at
	table.insert(things, np)

	local ar = kit:FindFirstChild("Stone Arrow"):Clone()
	local am = Instance.new("Model")
	ar.Parent = am
	am.PrimaryPart = ar
	local ap = prop(am)
	local AC0 = CFrame.new(-1.8425, -0.5173, -0.2204, 0, 0.7071, -0.7071, 0, 0.7071, 0.7071, 1, 0, 0)
	local AC1 = CFrame.new(0, 0, 0, -0.3556, 0.7251, -0.5897, -0.6244, -0.6538, -0.4274, -0.6955, 0.2162, 0.6852):Inverse()
	local lastRot = CFrame.new()
	function E.arrow(root, clip, t)
		local c = Clips[clip]
		local cf = root * AC0 * Rig.sample(c.j["Stone Arrow"], c.loop, t) * AC1
		lastRot = root.Rotation:Inverse() * cf.Rotation
		ap.at(cf)
	end
	function E.arrowFly(cf) ap.at(C(cf.Position) * cf.Rotation * lastRot) end
	table.insert(things, ap)

	local MAP = { floor = { "Wooden Platform", 106.07 }, wall = { "Wooden Wall", 74.02 }, wall2 = { "Wooden Wall", 74.02 }, window = { "Wooden Window Wall", 26.02 }, door = { "Wooden Door Wall", 10.02 }, roof = { "Wooden Ceiling", -6, 10 } }
	local ps = {}
	for k, q in pairs(MAP) do
		local m = kit:FindFirstChild(q[1]):Clone()
		local rel = C(q[2], -(q[3] or 0), -384):ToObjectSpace(m:GetPivot())
		local p = prop(m)
		ps[k] = { p, rel }
		table.insert(things, p)
	end
	function E.piece(k, cf) ps[k][1].at(cf * ps[k][2]) end

	local palm = plant("JunglePalm3", 9, -17, 30)
	local pb = bark(palm)
	local foot = C(pb.Position.X, pb.Position.Y - pb.Size.Y / 2, pb.Position.Z)
	local prel = foot:ToObjectSpace(palm:GetPivot())
	function E.palm(a) palm:PivotTo(foot * A(0, 0, a) * prel) end
end

local dustPart = Instance.new("Part")
dustPart.Anchored = true
dustPart.CanCollide = false
dustPart.CanQuery = false
dustPart.Transparency = 1
dustPart.Size = V(1, 0.2, 1)
dustPart.Parent = stage
local dust = Instance.new("ParticleEmitter")
dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
dust.Rate = 0
dust.Lifetime = NumberRange.new(0.5, 0.95)
dust.Speed = NumberRange.new(2, 5)
dust.SpreadAngle = Vector2.new(70, 70)
dust.Rotation = NumberRange.new(0, 360)
dust.RotSpeed = NumberRange.new(-60, 60)
dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 3) })
dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
dust.Color = ColorSequence.new(Color3.fromRGB(214, 192, 150))
dust.LightInfluence = 1
dust.Parent = dustPart
function E.dust(p, n)
	dustPart.CFrame = C(p)
	dust:Emit(n)
end

local want, fov, shake, shakeT = C(), 60, 0, 0
function E.cam(cf, f) want, fov, shake = cf, f, 0 end
function E.shake(k, t) shake, shakeT = k, t end

local function light()
	for _, c in ipairs(Lighting:GetChildren()) do c:Destroy() end
	Lighting.Ambient = Color3.fromRGB(78, 76, 82)
	Lighting.OutdoorAmbient = Color3.fromRGB(104, 100, 108)
	Lighting.Brightness = 3
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.GlobalShadows = true
	Lighting.GeographicLatitude = 20
	local s = Instance.new("Sky")
	s.SunAngularSize = 13
	s.Parent = Lighting
	local a = Instance.new("Atmosphere")
	a.Density = 0.3
	a.Offset = 0.2
	a.Color = Color3.fromRGB(214, 196, 176)
	a.Decay = Color3.fromRGB(146, 112, 88)
	a.Glare = 0.25
	a.Haze = 1.2
	a.Parent = Lighting
	local b = Instance.new("BloomEffect")
	b.Intensity = 0.5
	b.Size = 24
	b.Threshold = 1.6
	b.Parent = Lighting
	local r = Instance.new("SunRaysEffect")
	r.Intensity = 0.06
	r.Spread = 0.5
	r.Parent = Lighting
	local c = Instance.new("ColorCorrectionEffect")
	c.Contrast = 0.08
	c.Saturation = 0.14
	c.TintColor = Color3.fromRGB(255, 246, 232)
	c.Parent = Lighting
end

local gui = Instance.new("ScreenGui")
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
local black = Instance.new("TextButton")
black.AutoButtonColor = false
black.Size = UDim2.fromScale(1, 1)
black.BackgroundColor3 = Color3.new(0, 0, 0)
black.BorderSizePixel = 0
black.TextColor3 = Color3.new(1, 1, 1)
black.Font = Enum.Font.GothamBold
black.TextSize = 24
black.TextWrapped = true
black.Text = "Loading..."
black.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")
pcall(function() player.PlayerGui.ScreenOrientation = Enum.ScreenOrientation.Portrait end)
task.spawn(function()
	for _ = 1, 12 do
		pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)
		pcall(function() StarterGui:SetCore("TopbarEnabled", false) end)
		pcall(function() game:GetService("GuiService").TouchControlsEnabled = false end)
		task.wait(0.5)
	end
end)

local function park(ch)
	local r = ch:WaitForChild("HumanoidRootPart", 10)
	if r then
		r.Anchored = true
		ch:PivotTo(C(0, 900, -400))
	end
end
if player.Character then task.spawn(park, player.Character) end
player.CharacterAdded:Connect(park)

light()
build()
local S = makeScenes(E)
workspace:SetAttribute("VideoReady", true)

local function show(i, t)
	table.clear(used)
	local s = S[i]
	if Lighting.ClockTime ~= s.clock then Lighting.ClockTime = s.clock end
	E.palm(0)
	s.step(t)
	for _, o in ipairs(things) do
		if not used[o] then o.hide() end
	end
	local q = want
	if shake > 0 then q = q * C(shake * math.sin(shakeT * 61), shake * math.cos(shakeT * 53), 0) * A(0, 0, R(shake * 2 * math.sin(shakeT * 47))) end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = fov
	camera.CFrame = q
end

local mode, i, t0 = "wait", 1, 0
black.Text = "1. Start screen record\n\n2. Tap here"
black.Activated:Connect(function()
	if mode ~= "wait" then return end
	mode = "count"
	black.Text = ""
	task.delay(2, function()
		i, t0 = 1, os.clock()
		mode = "play"
	end)
end)
local GAP = 0.3
RunService:BindToRenderStep("VideoDirector", Enum.RenderPriority.Last.Value, function()
	local fs = workspace:GetAttribute("VideoScene")
	if fs then
		black.Visible = false
		show(fs, workspace:GetAttribute("VideoTime") or 0)
		return
	end
	if mode == "play" then
		local t = os.clock() - t0
		if t >= S[i].dur + GAP then
			t0 += S[i].dur + GAP
			t = os.clock() - t0
			i += 1
			if i > #S then
				mode, i = "wait", 1
				black.Visible = true
				black.Text = "Done!\n\nStop the recording and send it.\n\nTap to play again"
				return
			end
		end
		black.Visible = t >= S[i].dur
		show(i, math.min(t, S[i].dur))
	else
		black.Visible = true
		show(1, 0)
	end
end)
