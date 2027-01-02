local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local SOUND = {
	chop = { "rbxassetid://9120811299", "rbxassetid://9120807255", "rbxassetid://9120807653" },
	fist = "rbxassetid://9113502506",
	snap = "rbxassetid://9120259118",
	crack = "rbxassetid://9120258937",
	thud = "rbxassetid://9120842734",
	body = "rbxassetid://1911987235",
	fall = "rbxassetid://1911995155",
}
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local COLOR = {
	dust = Color3.fromRGB(150, 122, 92),
	chip = Color3.fromRGB(122, 88, 56),
	light = Color3.fromRGB(206, 168, 118),
	bark = Color3.fromRGB(70, 52, 38),
	paint = Color3.fromRGB(196, 28, 28),
	spark = Color3.fromRGB(255, 214, 130),
}
local RANGE = 220
local OWN_WINDOW = 0.6
local MARK_HIT = 1.1
local FALL = { bounce = 0.55, lie = 3, fade = 1.5, kick = 3, crash = 3.2, lag = 0.35 }
local SHAKE = { time = 0.4, speed = 38, fade = 8, fist = 0.07, tool = 0.16, mark = 0.28 }

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("TreeFx")
local rng = Random.new()

local localHit = ReplicatedStorage:FindFirstChild("TreeLocalHit")
if not localHit then
	localHit = Instance.new("BindableEvent")
	localHit.Name = "TreeLocalHit"
	localHit.Parent = ReplicatedStorage
end

local fxFolder = Instance.new("Folder")
fxFolder.Name = "TreeFx"
fxFolder.Parent = workspace

local function kp(t, v)
	return NumberSequenceKeypoint.new(t, v)
end

local function hold(t)
	return NumberSequence.new({ kp(0, 0), kp(t, 0), kp(1, 1) })
end

local FRONT = Enum.NormalId.Front
local FX = {
	dust = {
		Texture = SMOKE,
		Color = ColorSequence.new(COLOR.dust),
		LightInfluence = 1,
		Size = NumberSequence.new({ kp(0, 0.5), kp(1, 1.5) }),
		Transparency = NumberSequence.new({ kp(0, 0.6), kp(0.5, 0.85), kp(1, 1) }),
		Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(55, 55),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-40, 40),
		Drag = 3,
		Acceleration = Vector3.new(0, 0.8, 0),
		EmissionDirection = FRONT,
	},
	spark = {
		Texture = SPARKLE,
		Color = ColorSequence.new(COLOR.spark),
		LightEmission = 1,
		LightInfluence = 0,
		Size = NumberSequence.new({ kp(0, 0.55), kp(1, 0) }),
		Transparency = NumberSequence.new({ kp(0, 0), kp(1, 1) }),
		Lifetime = NumberRange.new(0.18, 0.34),
		Speed = NumberRange.new(10, 20),
		SpreadAngle = Vector2.new(75, 75),
		Rotation = NumberRange.new(0, 360),
		Drag = 4,
		EmissionDirection = FRONT,
	},
	leaves = {
		Color = ColorSequence.new(Color3.fromRGB(175, 175, 175)),
		LightInfluence = 1,
		Size = NumberSequence.new(0.9),
		Transparency = hold(0.75),
		Lifetime = NumberRange.new(2.2, 3.6),
		Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-70, 70),
		Drag = 1,
		Acceleration = Vector3.new(0, -5.5, 0),
		Shape = Enum.ParticleEmitterShape.Box,
	},
}

local kept = { pool = {}, plays = {}, fades = {} }

local function sound(id, pos, volume, speed, from, cut)
	local ready = kept.pool[id]
	local s
	if ready then
		ready.turn = ready.turn % #ready.list + 1
		s = ready.list[ready.turn]
		s.Parent.WorldPosition = pos
		if kept.fades[s] then
			kept.fades[s]:Cancel()
		end
	else
		local at = Instance.new("Attachment")
		at.WorldPosition = pos
		at.Parent = workspace.Terrain
		s = Instance.new("Sound")
		s.SoundId = id
		s.RollOffMinDistance = 12
		s.RollOffMaxDistance = 180
		s.Parent = at
		Debris:AddItem(at, 5)
	end
	s.Volume = volume
	s.PlaybackSpeed = speed
	s.TimePosition = from or 0
	s:Play()
	if cut then
		local mine = (kept.plays[s] or 0) + 1
		kept.plays[s] = mine
		task.delay(cut, function()
			if s.Parent and kept.plays[s] == mine then
				kept.fades[s] = TweenService:Create(s, TweenInfo.new(0.15), { Volume = 0 })
				kept.fades[s]:Play()
			end
		end)
	end
end

for _, id in ipairs({ SOUND.fist, SOUND.snap, SOUND.body, SOUND.chop[1], SOUND.chop[2], SOUND.chop[3] }) do
	local list = {}
	for i = 1, 2 do
		local at = Instance.new("Attachment")
		at.Name = "TreeSound"
		at.Parent = workspace.Terrain
		local s = Instance.new("Sound")
		s.SoundId = id
		s.RollOffMinDistance = 12
		s.RollOffMaxDistance = 180
		s.Parent = at
		list[i] = s
	end
	kept.pool[id] = { list = list, turn = 0 }
end

task.spawn(function()
	local list = {}
	for _, id in ipairs({ SOUND.crack, SOUND.thud, SOUND.fall }) do
		local s = Instance.new("Sound")
		s.SoundId = id
		table.insert(list, s)
	end
	pcall(function()
		ContentProvider:PreloadAsync(list)
	end)
end)

local function burst(cf, size, count, props, texture)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	p.Parent = fxFolder
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	for k, v in pairs(props) do
		e[k] = v
	end
	if texture then
		e.Texture = texture
	end
	e.Parent = p
	e:Emit(count)
	Debris:AddItem(p, 5)
	return p
end

local function splinters(at, out, count, speed, color)
	local character = player.Character
	for _ = 1, count do
		local p = Instance.new("Part")
		p.Size = Vector3.new(rng:NextNumber(0.06, 0.14), rng:NextNumber(0.03, 0.06), rng:NextNumber(0.15, 0.5))
		p.Material = Enum.Material.Wood
		p.Color = color or COLOR.chip:Lerp(COLOR.light, rng:NextNumber())
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		if character then
			for _, c in ipairs(character:GetChildren()) do
				if c:IsA("BasePart") then
					local n = Instance.new("NoCollisionConstraint")
					n.Part0 = p
					n.Part1 = c
					n.Parent = p
				end
			end
		end
		p.CFrame = CFrame.new(at) * CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28))
		p.Parent = fxFolder
		local spread = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.3, 1), rng:NextNumber(-1, 1)) * 0.7
		p.AssemblyLinearVelocity = (out + spread) * rng:NextNumber(speed * 0.5, speed)
		p.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-25, 25), rng:NextNumber(-25, 25), rng:NextNumber(-25, 25))
		local stay = rng:NextNumber(0.7, 1.1)
		task.delay(stay, function()
			if p.Parent then
				TweenService:Create(p, TweenInfo.new(0.4), { Transparency = 1 }):Play()
			end
		end)
		Debris:AddItem(p, stay + 0.5)
	end
end

local function near(position)
	local camera = workspace.CurrentCamera
	return camera and (camera.CFrame.Position - position).Magnitude < RANGE
end

local leafImages = ReplicatedStorage:FindFirstChild("TreeLeaves")
local function leaves(tree, count)
	local done = 0
	for _, p in ipairs(tree:GetChildren()) do
		local key = leafImages and p:IsA("MeshPart") and p.MeshId:match("%d+")
		local image = key and leafImages:FindFirstChild(key)
		if image and done < 2 then
			done += 1
			burst(CFrame.new(p.Position), p.Size * 0.5, count, FX.leaves, image.Value)
		end
	end
end

local falling = {}
local shaking = {}

local function shake(tree, normal, degrees)
	local push = Vector3.new(-normal.X, 0, -normal.Z)
	if falling[tree] or push.Magnitude < 0.05 then
		return
	end
	local s = shaking[tree]
	if not s then
		local parts, pivot = {}, nil
		for _, p in ipairs(tree:GetChildren()) do
			if p:IsA("BasePart") then
				table.insert(parts, { p, p.CFrame })
				if not pivot and p.CanCollide then
					pivot = p:GetPivot().Position
				end
			end
		end
		if #parts == 0 then
			return
		end
		s = { parts = parts, pivot = pivot or parts[1][1]:GetPivot().Position }
		shaking[tree] = s
	end
	s.axis = Vector3.yAxis:Cross(push.Unit)
	s.size = math.rad(degrees)
	s.t0 = os.clock()
end

local function still(tree)
	local s = shaking[tree]
	if s then
		for _, p in ipairs(s.parts) do
			if p[1].Parent then
				p[1].CFrame = p[2]
			end
		end
		shaking[tree] = nil
	end
end

local function hitFx(tree, position, normal, kind, streak, markAt)
	local marked = streak > 0 and typeof(markAt) == "Vector3"
	local at = marked and markAt or position
	if not near(at) then
		return
	end
	local tool = kind ~= "fist"
	local cf = CFrame.lookAt(at + normal * 0.15, at + normal * 1.15)
	burst(cf, Vector3.new(0.4, 0.4, 0.2), marked and 3 or tool and 2 or 1, FX.dust)
	splinters(at + normal * 0.25, normal, marked and 10 or tool and 7 or 2, tool and 10 or 6)
	splinters(at + normal * 0.2, normal, marked and 4 or tool and 3 or 1, 6, COLOR.bark)
	if marked then
		local glow = burst(cf, Vector3.new(0.2, 0.2, 0.1), 14, FX.spark)
		local light = Instance.new("PointLight")
		light.Color = COLOR.spark
		light.Range = 9
		light.Brightness = 3
		light.Shadows = false
		light.Parent = glow
		TweenService:Create(light, TweenInfo.new(0.22), { Brightness = 0 }):Play()
		splinters(at + normal * 0.2, normal, 8, 12, COLOR.paint)
		local step = math.min(streak - 1, 6) * 0.05
		if tool then
			sound(SOUND.body, at, 1.6, 1 + step + rng:NextNumber(-0.02, 0.02), 0.38, 0.5)
		end
		sound(tool and SOUND.chop[rng:NextInteger(1, #SOUND.chop)] or SOUND.fist, at, tool and 0.5 or 1, (tool and 1 or 0.85) + step + rng:NextNumber(-0.02, 0.02), 0, 0.45)
		sound(SOUND.snap, at, 0.7, 1 + step * 2, 0, 0.5)
	elseif tool then
		sound(SOUND.body, at, 1.6, rng:NextNumber(0.94, 1.06), 0.38, 0.5)
		sound(SOUND.chop[rng:NextInteger(1, #SOUND.chop)], at, 0.5, rng:NextNumber(0.94, 1.06), 0, 0.45)
	else
		sound(SOUND.fist, at, 0.35, rng:NextNumber(0.8, 0.9), 0, 0.4)
	end
	if typeof(tree) == "Instance" and tree.Parent then
		shake(tree, normal, marked and SHAKE.mark or tool and SHAKE.tool or SHAKE.fist)
		leaves(tree, marked and 5 or tool and 2 or 1)
	end
end

local function isTree(model)
	local bark = false
	for _, c in ipairs(model:GetChildren()) do
		if c:IsA("BasePart") then
			if c.Name:sub(1, #model.Name) ~= model.Name then
				return false
			end
			if c.Name:lower():find("bark") then
				bark = true
			end
		end
	end
	return bark
end

local function isBark(part)
	local n = part.Name:sub(#part.Parent.Name + 1):lower()
	return (part.CanCollide or part:GetAttribute("Soft") == true) and (n:find("bark") ~= nil or n:find("wood") ~= nil) and n:find("snow") == nil
end

local skinTemplate = ReplicatedStorage:FindFirstChild("TreeXSkin")
local skinOff = skinTemplate == nil
local skinLoaded = skinOff
if skinTemplate then
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync({ skinTemplate })
		end)
		skinLoaded = true
	end)
end

local function buildSkin(folder)
	local data, at, n = folder:GetAttribute("Skin"), folder:GetAttribute("At"), folder:GetAttribute("SkinGrid")
	if typeof(data) ~= "string" or typeof(at) ~= "Vector3" or typeof(n) ~= "number" then
		return nil
	end
	local points, sum = {}, Vector3.zero
	for x, y, z in data:gmatch("(-?%d+),(-?%d+),(-?%d+)") do
		local p = Vector3.new(tonumber(x), tonumber(y), tonumber(z)) / 500
		table.insert(points, p)
		sum += p
	end
	if #points ~= (n + 1) ^ 2 then
		return nil
	end
	local centre = sum / #points
	local function point(i, j)
		return points[math.clamp(j, 0, n) * (n + 1) + math.clamp(i, 0, n) + 1]
	end
	local mesh = AssetService:CreateEditableMesh()
	local verts, uvs, normals = {}, {}, {}
	for j = 0, n do
		for i = 0, n do
			local k = j * (n + 1) + i + 1
			local normal = (point(i, j + 1) - point(i, j - 1)):Cross(point(i + 1, j) - point(i - 1, j))
			verts[k] = mesh:AddVertex(points[k] - centre)
			uvs[k] = mesh:AddUV(Vector2.new(i / n, j / n))
			normals[k] = mesh:AddNormal(normal.Magnitude > 1e-6 and normal.Unit or Vector3.yAxis)
		end
	end
	for j = 0, n - 1 do
		for i = 0, n - 1 do
			local a, b = j * (n + 1) + i + 1, j * (n + 1) + i + 2
			local c, d = a + n + 1, b + n + 1
			for _, t in ipairs({ { a, c, b }, { b, c, d } }) do
				local face = mesh:AddTriangle(verts[t[1]], verts[t[2]], verts[t[3]])
				mesh:SetFaceUVs(face, { uvs[t[1]], uvs[t[2]], uvs[t[3]] })
				mesh:SetFaceNormals(face, { normals[t[1]], normals[t[2]], normals[t[3]] })
			end
		end
	end
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box })
	part.Name = "Skin"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.CFrame = CFrame.new(at + centre)
	skinTemplate:Clone().Parent = part
	folder.Destroying:Once(function()
		mesh:Destroy()
	end)
	return part
end

local function marked(folder)
	local shown = false
	local function hide(p)
		if not shown and p:IsA("BasePart") and p.Name == "Paint" then
			p.Transparency = 1
		end
	end
	for _, p in ipairs(folder:GetChildren()) do
		hide(p)
	end
	local added = folder.ChildAdded:Connect(hide)
	local ok, part = false, nil
	if not skinOff then
		ok, part = pcall(buildSkin, folder)
		if not ok then
			skinOff = true
			part = nil
		end
	end
	if part and folder.Parent then
		part.Transparency = 1
		part.Parent = folder
		local t0 = os.clock()
		repeat
			task.wait(0.1)
		until skinLoaded or os.clock() - t0 > 5
		TweenService:Create(part, TweenInfo.new(0.2), { Transparency = 0 }):Play()
		return
	end
	if part then
		part:Destroy()
	end
	shown = true
	added:Disconnect()
	for _, p in ipairs(folder:GetChildren()) do
		if p:IsA("BasePart") and p.Name == "Paint" then
			TweenService:Create(p, TweenInfo.new(0.2), { Transparency = 0 }):Play()
		end
	end
end

CollectionService:GetInstanceAddedSignal("TreeMark"):Connect(function(folder)
	task.spawn(marked, folder)
end)
for _, folder in ipairs(CollectionService:GetTagged("TreeMark")) do
	task.spawn(marked, folder)
end

local lastOwn = 0
local ownStreak = setmetatable({}, { __mode = "k" })
localHit.Event:Connect(function(part, position, normal, viewModel)
	if typeof(part) ~= "Instance" or not part:IsA("BasePart") or not isBark(part) then
		return
	end
	local tree = part.Parent
	if not (tree and tree:IsA("Model") and isTree(tree)) or tree:GetAttribute("TreeHealth") == 0 then
		return
	end
	local at = tree:GetAttribute("MarkAt")
	local marked = typeof(at) == "Vector3" and (at - position).Magnitude <= MARK_HIT
	local streak = marked and (ownStreak[tree] or 0) + 1 or 0
	ownStreak[tree] = streak
	lastOwn = os.clock()
	hitFx(tree, position, normal.Unit, viewModel == "Fists" and "fist" or "tool", streak, at)
end)

local function landFx(f)
	local turn = CFrame.new(f.pivot) * CFrame.fromAxisAngle(f.axis, f.angle)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { f.tree, fxFolder }
	params.RespectCanCollide = true
	for _, k in ipairs({ 0.3, 0.55, 0.8, 1 }) do
		local p = turn * Vector3.new(0, f.height * k, 0)
		local hit = workspace:Raycast(p + Vector3.new(0, 3, 0), Vector3.new(0, -30, 0), params)
		if hit then
			burst(CFrame.lookAt(hit.Position + Vector3.new(0, 0.3, 0), hit.Position + Vector3.new(0, 1.3, 0)), Vector3.new(3, 3, 0.4), 4, FX.dust)
		end
	end
	leaves(f.tree, 12)
end

remote.OnClientEvent:Connect(function(what, a, b, c, d, e, g, h)
	if what == "hit" then
		if typeof(c) ~= "Vector3" or typeof(d) ~= "Vector3" or typeof(g) ~= "number" then
			return
		end
		if a == player.UserId and os.clock() - lastOwn < OWN_WINDOW then
			lastOwn = 0
			return
		end
		hitFx(b, c, d, e, g, h)
	elseif what == "fall" then
		local tree = a
		if typeof(tree) ~= "Instance" or not tree.Parent or falling[tree] then
			return
		end
		still(tree)
		local copy = Instance.new("Model")
		copy.Name = tree.Name
		local parts = {}
		for _, p in ipairs(tree:GetChildren()) do
			if p:IsA("BasePart") then
				local twin = p:Clone()
				twin.Anchored = true
				twin.CanCollide = false
				twin.CanQuery = false
				twin.CanTouch = false
				twin.LocalTransparencyModifier = 1
				twin.Parent = copy
				table.insert(parts, { twin, twin.CFrame, twin.Transparency })
			end
		end
		if #parts == 0 then
			copy:Destroy()
			return
		end
		copy.Parent = fxFolder
		local function show()
			for _, p in ipairs(parts) do
				p[1].LocalTransparencyModifier = 0
			end
		end
		local gone
		gone = tree.AncestryChanged:Connect(function()
			if not tree:IsDescendantOf(workspace) then
				gone:Disconnect()
				show()
			end
		end)
		task.delay(0.5, show)
		falling[copy] = { tree = copy, parts = parts, pivot = b, axis = c, angle = d, time = e, height = g, t0 = os.clock() }
		if near(b) then
			sound(SOUND.crack, b + Vector3.new(0, 3, 0), 0.6, rng:NextNumber(0.86, 0.94), 0.3)
			sound(SOUND.fall, b + Vector3.new(0, g * 0.5, 0), 1.3, 1, math.max(0, FALL.crash - e + FALL.lag))
			local ground = CFrame.new(b) * CFrame.fromAxisAngle(c, d) * Vector3.new(0, g * 0.5, 0)
			task.delay(math.max(0, e - FALL.lag), function()
				sound(SOUND.thud, ground, 0.9, rng:NextNumber(0.72, 0.8), 0.3, 1.2)
			end)
			leaves(tree, 6)
		end
	end
end)

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for tree, s in pairs(shaking) do
		local t = now - s.t0
		if t >= SHAKE.time or not tree.Parent then
			still(tree)
		else
			local turn = CFrame.new(s.pivot) * CFrame.fromAxisAngle(s.axis, s.size * math.exp(-SHAKE.fade * t) * math.sin(SHAKE.speed * t)) * CFrame.new(-s.pivot)
			for _, p in ipairs(s.parts) do
				if p[1].Parent then
					p[1].CFrame = turn * p[2]
				end
			end
		end
	end
	for tree, f in pairs(falling) do
		local t = now - f.t0
		if not tree.Parent or t > f.time + FALL.bounce + FALL.lie + FALL.fade + 1 then
			falling[tree] = nil
			tree:Destroy()
			continue
		end
		local angle
		if t < f.time then
			angle = f.angle * (t / f.time) ^ 2.3
		else
			if not f.landed then
				f.landed = true
				if near(f.pivot) then
					landFx(f)
				end
			end
			local u = math.min((t - f.time) / FALL.bounce, 1)
			angle = f.angle - math.min(math.rad(FALL.kick), f.angle * 0.06) * math.sin(math.pi * u) * (1 - u)
		end
		local fade = math.clamp((t - f.time - FALL.bounce - FALL.lie) / FALL.fade, 0, 1)
		local turn = CFrame.new(f.pivot) * CFrame.fromAxisAngle(f.axis, angle) * CFrame.new(-f.pivot)
		for _, p in ipairs(f.parts) do
			if p[1].Parent then
				p[1].CFrame = turn * p[2]
				if fade > 0 then
					p[1].Transparency = p[3] + (1 - p[3]) * fade
				end
			end
		end
	end
end)
