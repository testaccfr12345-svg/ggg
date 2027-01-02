local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local SOUND = {
	pick = { { "rbxassetid://9118627392", 0.06 }, { "rbxassetid://9118630414", 0.08 }, { "rbxassetid://9118630389", 0.08 } },
	body = { "rbxassetid://9118629156", 0.06 },
	dull = { "rbxassetid://9118630748", 0.12 },
	tink = { "rbxassetid://9116640818", 0.14 },
	crumble = "rbxassetid://9118691819",
	smash = "rbxassetid://102757491685632",
	drop = "rbxassetid://9118588165",
}
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local KINDS = { "stone boulder", "metal boulder", "coal boulder" }
local LOOK = {
	{ dust = Color3.fromRGB(158, 156, 150), chip = Color3.fromRGB(132, 130, 126), light = Color3.fromRGB(176, 174, 168) },
	{ dust = Color3.fromRGB(172, 142, 138), chip = Color3.fromRGB(176, 118, 116), light = Color3.fromRGB(206, 160, 156) },
	{ dust = Color3.fromRGB(58, 58, 60), chip = Color3.fromRGB(26, 26, 28), light = Color3.fromRGB(54, 54, 58) },
}
local TOOL_KIND = { PickaxeSwingAnim1 = "pick", MetalPickaxeSwingAnim1 = "pick" }
local GLINT = Color3.fromRGB(255, 238, 180)
local RANGE = 220
local OWN_WINDOW = 0.6
local SPARK_HIT = 0.9
local SHAKE = { time = 0.3, speed = 45, fade = 10, fist = 0.02, tool = 0.05, pick = 0.08, spark = 0.13 }

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("OreFx")
local rng = Random.new()

local localHit = ReplicatedStorage:FindFirstChild("TreeLocalHit")
if not localHit then
	localHit = Instance.new("BindableEvent")
	localHit.Name = "TreeLocalHit"
	localHit.Parent = ReplicatedStorage
end

local fxFolder = Instance.new("Folder")
fxFolder.Name = "OreFx"
fxFolder.Parent = workspace

local function kp(t, v)
	return NumberSequenceKeypoint.new(t, v)
end

local FRONT = Enum.NormalId.Front
local FX = {
	dust = {
		Texture = SMOKE,
		LightInfluence = 1,
		Size = NumberSequence.new({ kp(0, 0.5), kp(1, 1.6) }),
		Transparency = NumberSequence.new({ kp(0, 0.55), kp(0.5, 0.85), kp(1, 1) }),
		Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(55, 55),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-40, 40),
		Drag = 3,
		Acceleration = Vector3.new(0, 0.6, 0),
		EmissionDirection = FRONT,
	},
	cloud = {
		Texture = SMOKE,
		LightInfluence = 1,
		Size = NumberSequence.new({ kp(0, 1.4), kp(1, 4.2) }),
		Transparency = NumberSequence.new({ kp(0, 0.5), kp(0.4, 0.8), kp(1, 1) }),
		Lifetime = NumberRange.new(0.9, 1.6),
		Speed = NumberRange.new(2, 7),
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-30, 30),
		Drag = 2.5,
		Acceleration = Vector3.new(0, 0.8, 0),
		Shape = Enum.ParticleEmitterShape.Box,
	},
	spark = {
		Texture = SPARKLE,
		Color = ColorSequence.new(GLINT),
		LightEmission = 1,
		LightInfluence = 0,
		Size = NumberSequence.new({ kp(0, 0.3), kp(1, 0) }),
		Transparency = NumberSequence.new({ kp(0, 0), kp(1, 1) }),
		Lifetime = NumberRange.new(0.18, 0.36),
		Speed = NumberRange.new(10, 22),
		SpreadAngle = Vector2.new(75, 75),
		Rotation = NumberRange.new(0, 360),
		Drag = 4,
		Acceleration = Vector3.new(0, -18, 0),
		EmissionDirection = FRONT,
	},
	twinkle = {
		Texture = SPARKLE,
		Color = ColorSequence.new(GLINT),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 1.5,
		Rate = 5,
		Size = NumberSequence.new({ kp(0, 0), kp(0.3, 0.32), kp(1, 0) }),
		Transparency = NumberSequence.new({ kp(0, 0), kp(0.7, 0), kp(1, 1) }),
		Lifetime = NumberRange.new(0.35, 0.6),
		Speed = NumberRange.new(0, 0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-150, 150),
		ZOffset = 0.5,
		LockedToPart = true,
	},
	flecks = {
		Texture = SPARKLE,
		Color = ColorSequence.new(GLINT),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 1.2,
		Rate = 3,
		Size = NumberSequence.new({ kp(0, 0.1), kp(1, 0) }),
		Transparency = NumberSequence.new({ kp(0, 0), kp(1, 1) }),
		Lifetime = NumberRange.new(0.3, 0.55),
		Speed = NumberRange.new(1.5, 3.5),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 1,
		Acceleration = Vector3.new(0, -6, 0),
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

for _, take in ipairs({ SOUND.pick[1], SOUND.pick[2], SOUND.pick[3], SOUND.body, SOUND.dull, SOUND.tink }) do
	local list = {}
	for i = 1, 2 do
		local at = Instance.new("Attachment")
		at.Name = "OreSound"
		at.Parent = workspace.Terrain
		local s = Instance.new("Sound")
		s.SoundId = take[1]
		s.RollOffMinDistance = 12
		s.RollOffMaxDistance = 180
		s.Parent = at
		list[i] = s
	end
	kept.pool[take[1]] = { list = list, turn = 0 }
end

task.spawn(function()
	local list = {}
	for _, id in ipairs({ SOUND.crumble, SOUND.smash, SOUND.drop }) do
		local s = Instance.new("Sound")
		s.SoundId = id
		table.insert(list, s)
	end
	pcall(function()
		ContentProvider:PreloadAsync(list)
	end)
end)

local function near(position)
	local camera = workspace.CurrentCamera
	return camera and (camera.CFrame.Position - position).Magnitude < RANGE
end

local function nodeOf(part)
	local a = part.Parent
	while a and a ~= workspace do
		if a:IsA("Model") then
			local n = a.Name:lower()
			for index, name in ipairs(KINDS) do
				if n:sub(1, #name) == name then
					return a, index
				end
			end
		end
		a = a.Parent
	end
	return nil
end

local function burst(cf, size, count, props, color)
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
	if color then
		e.Color = ColorSequence.new(color)
	end
	e.Rate = 0
	e.Parent = p
	e:Emit(count)
	Debris:AddItem(p, 5)
	return p
end

local function loose(p, others)
	local character = player.Character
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
	for _, c in ipairs(others or {}) do
		local n = Instance.new("NoCollisionConstraint")
		n.Part0 = p
		n.Part1 = c
		n.Parent = p
	end
end

local function chips(at, out, count, speed, look)
	for _ = 1, count do
		local p = Instance.new("Part")
		p.Size = Vector3.new(rng:NextNumber(0.07, 0.2), rng:NextNumber(0.06, 0.14), rng:NextNumber(0.08, 0.22))
		p.Material = Enum.Material.Slate
		p.Color = look.chip:Lerp(look.light, rng:NextNumber())
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		loose(p)
		p.CFrame = CFrame.new(at) * CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28))
		p.Parent = fxFolder
		local spread = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.2, 1.1), rng:NextNumber(-1, 1)) * 0.75
		p.AssemblyLinearVelocity = (out + spread) * rng:NextNumber(speed * 0.5, speed)
		p.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-25, 25), rng:NextNumber(-25, 25), rng:NextNumber(-25, 25))
		local stay = rng:NextNumber(0.8, 1.3)
		task.delay(stay, function()
			if p.Parent then
				TweenService:Create(p, TweenInfo.new(0.4), { Transparency = 1 }):Play()
			end
		end)
		Debris:AddItem(p, stay + 0.5)
	end
end

local function meshesOf(node)
	local list = {}
	for _, d in ipairs(node:GetDescendants()) do
		if d:IsA("MeshPart") then
			table.insert(list, d)
		end
	end
	return list
end

local drops = {}

local function rubble(node, centre, size, count, least, most, speed, shell)
	local sources = meshesOf(node)
	if #sources == 0 then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { node, fxFolder, player.Character }
	params.RespectCanCollide = true
	for _ = 1, count do
		local source = sources[rng:NextInteger(1, #sources)]
		local p = source:Clone()
		p.Name = "Rubble"
		p.Size = source.Size * rng:NextNumber(least, most)
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.LocalTransparencyModifier = 0
		local turn = rng:NextNumber(0, 6.28)
		local side = Vector3.new(math.cos(turn), 0, math.sin(turn))
		local from = centre + side * (math.min(size.X, size.Z) * rng:NextNumber(shell and 0.38 or 0, 0.46)) + Vector3.new(0, size.Y * rng:NextNumber(-0.2, 0.4), 0)
		local spin = CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28))
		p.CFrame = CFrame.new(from) * spin
		p.Parent = fxFolder
		local lift = math.min(p.Size.X, p.Size.Y, p.Size.Z) * 0.45
		local under = workspace:Raycast(from + Vector3.new(0, 2, 0), Vector3.new(0, -40, 0), params)
		table.insert(drops, {
			part = p,
			at = from,
			turn = spin,
			speed = side * rng:NextNumber(speed * 0.4, speed) + Vector3.new(0, rng:NextNumber(speed * 0.5, speed * 1.3), 0),
			axis = rng:NextUnitVector(),
			rate = rng:NextNumber(4, 10),
			lift = lift,
			floor = (under and under.Position.Y or from.Y - 3) + lift,
			params = params,
		})
		local stay = rng:NextNumber(2, 2.9)
		task.delay(stay, function()
			if p.Parent then
				TweenService:Create(p, TweenInfo.new(0.6), { Transparency = 1 }):Play()
			end
		end)
		Debris:AddItem(p, stay + 0.7)
	end
end

local glints = {}

local function sparkMoved(node)
	local at = node:GetAttribute("SparkAt")
	local g = glints[node]
	if typeof(at) ~= "Vector3" or not node:IsDescendantOf(workspace) then
		if g then
			g.part:Destroy()
			glints[node] = nil
		end
		return
	end
	if not g then
		local p = Instance.new("Part")
		p.Name = "Spark"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Transparency = 1
		p.Size = Vector3.new(0.2, 0.2, 0.2)
		local twinkle = Instance.new("ParticleEmitter")
		for k, v in pairs(FX.twinkle) do
			twinkle[k] = v
		end
		twinkle.Parent = p
		local flecks = Instance.new("ParticleEmitter")
		for k, v in pairs(FX.flecks) do
			flecks[k] = v
		end
		flecks.Parent = p
		local light = Instance.new("PointLight")
		light.Color = GLINT
		light.Range = 3.5
		light.Brightness = 0.3
		light.Shadows = false
		light.Parent = p
		p.Parent = fxFolder
		g = { part = p, twinkle = twinkle }
		glints[node] = g
	end
	g.part.CFrame = CFrame.new(at)
	g.twinkle:Emit(2)
end

local function watch(node)
	node:GetAttributeChangedSignal("SparkAt"):Connect(function()
		sparkMoved(node)
	end)
	node.AncestryChanged:Connect(function()
		sparkMoved(node)
	end)
	sparkMoved(node)
end

CollectionService:GetInstanceAddedSignal("OreNode"):Connect(watch)
for _, node in ipairs(CollectionService:GetTagged("OreNode")) do
	watch(node)
end

local shaking = {}

local function shake(node, normal, amount)
	local s = shaking[node]
	if not s then
		local parts = {}
		for _, d in ipairs(node:GetDescendants()) do
			if d:IsA("BasePart") then
				table.insert(parts, d)
			end
		end
		s = { parts = parts, last = Vector3.zero }
		shaking[node] = s
	end
	s.dir = -normal
	s.size = amount
	s.t0 = os.clock()
end

local function hitFx(node, position, normal, kind, streak, sparkAt, index)
	local sparked = streak > 0 and typeof(sparkAt) == "Vector3"
	local at = sparked and sparkAt or position
	if not near(at) then
		return
	end
	local look = LOOK[index] or LOOK[1]
	local pick = kind == "pick"
	local cf = CFrame.lookAt(at + normal * 0.15, at + normal * 1.15)
	burst(cf, Vector3.new(0.4, 0.4, 0.2), sparked and 3 or pick and 2 or 1, FX.dust, look.dust)
	chips(at + normal * 0.2, normal, sparked and 9 or pick and 6 or kind == "tool" and 3 or 1, pick and 11 or 7, look)
	if sparked then
		local glow = burst(cf, Vector3.new(0.2, 0.2, 0.1), 10, FX.spark)
		local light = Instance.new("PointLight")
		light.Color = GLINT
		light.Range = 5
		light.Brightness = 1
		light.Shadows = false
		light.Parent = glow
		TweenService:Create(light, TweenInfo.new(0.22), { Brightness = 0 }):Play()
		local step = math.min(streak - 1, 6) * 0.06
		sound(SOUND.tink[1], at, 0.9, 1 + step, SOUND.tink[2], 0.6)
	end
	local take = SOUND.pick[rng:NextInteger(1, #SOUND.pick)]
	if pick then
		sound(SOUND.body[1], at, 1, rng:NextNumber(0.95, 1.05), SOUND.body[2], 0.45)
		sound(take[1], at, 0.7, rng:NextNumber(0.95, 1.05), take[2], 0.5)
	elseif kind == "tool" then
		sound(SOUND.dull[1], at, 0.8, rng:NextNumber(0.95, 1.05), SOUND.dull[2], 0.5)
		sound(take[1], at, 0.3, rng:NextNumber(0.9, 1), take[2], 0.4)
	else
		sound(SOUND.dull[1], at, 0.45, rng:NextNumber(0.8, 0.9), SOUND.dull[2], 0.4)
	end
	if typeof(node) == "Instance" and node.Parent then
		shake(node, normal, sparked and SHAKE.spark or pick and SHAKE.pick or kind == "tool" and SHAKE.tool or SHAKE.fist)
	end
end

local function stageFx(node, index)
	local box, size = node:GetBoundingBox()
	local centre = box.Position
	if not near(centre) then
		return
	end
	local look = LOOK[index] or LOOK[1]
	burst(CFrame.new(centre), size * 0.8, 9, FX.cloud, look.dust)
	rubble(node, centre, size, 5, 0.1, 0.18, 7, true)
	chips(centre + Vector3.new(0, size.Y * 0.3, 0), Vector3.yAxis, 10, 9, look)
	sound(SOUND.crumble, centre, 1, rng:NextNumber(0.9, 1.05))
end

local function breakFx(node, centre, size, index)
	shaking[node] = nil
	if not near(centre) then
		return
	end
	local look = LOOK[index] or LOOK[1]
	rubble(node, centre, size, 12, 0.18, 0.32, 11, false)
	for _, d in ipairs(node:GetDescendants()) do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
		end
	end
	burst(CFrame.new(centre), size * 0.9, 16, FX.cloud, look.dust)
	chips(centre, Vector3.yAxis, 14, 13, look)
	sound(SOUND.smash, centre, 1, rng:NextNumber(0.95, 1.05))
	sound(SOUND.drop, centre, 0.8, rng:NextNumber(0.85, 0.95))
	local take = SOUND.pick[1]
	sound(take[1], centre, 1, 0.8, take[2], 0.6)
end

local lastOwn = 0
local ownStreak = setmetatable({}, { __mode = "k" })
localHit.Event:Connect(function(part, position, normal, viewModel)
	if viewModel == "Fists" or typeof(part) ~= "Instance" or not part:IsA("BasePart") or typeof(position) ~= "Vector3" or typeof(normal) ~= "Vector3" then
		return
	end
	local node, index = nodeOf(part)
	if not node or node:GetAttribute("OreHealth") == 0 or not (normal.Magnitude > 0.5) then
		return
	end
	local at = node:GetAttribute("SparkAt")
	local sparked = typeof(at) == "Vector3" and (at - position).Magnitude <= SPARK_HIT
	local streak = sparked and (ownStreak[node] or 0) + 1 or 0
	ownStreak[node] = streak
	lastOwn = os.clock()
	hitFx(node, position, normal.Unit, TOOL_KIND[viewModel] or "tool", streak, at, index)
end)

remote.OnClientEvent:Connect(function(what, a, b, c, d, e, g, h, i)
	if what == "hit" then
		if typeof(b) ~= "Instance" or typeof(c) ~= "Vector3" or typeof(d) ~= "Vector3" or typeof(g) ~= "number" then
			return
		end
		if a == player.UserId and os.clock() - lastOwn < OWN_WINDOW then
			lastOwn = 0
			return
		end
		hitFx(b, c, d, e, g, h, i)
	elseif what == "stage" then
		if typeof(a) == "Instance" and a.Parent then
			stageFx(a, b)
		end
	elseif what == "break" then
		if typeof(a) == "Instance" and a.Parent and typeof(b) == "Vector3" and typeof(c) == "Vector3" then
			breakFx(a, b, c, d)
		end
	end
end)

RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	dt = math.min(dt, 0.05)
	for node, s in pairs(shaking) do
		local t = now - s.t0
		local over = t >= SHAKE.time or not node.Parent
		local offset = over and Vector3.zero or s.dir * (s.size * math.exp(-SHAKE.fade * t) * math.sin(SHAKE.speed * t))
		local delta = offset - s.last
		for _, p in ipairs(s.parts) do
			if p.Parent then
				p.CFrame += delta
			end
		end
		s.last = offset
		if over then
			shaking[node] = nil
		end
	end
	for i = #drops, 1, -1 do
		local d = drops[i]
		if not d.part.Parent then
			table.remove(drops, i)
		elseif not d.still then
			d.speed -= Vector3.new(0, workspace.Gravity * dt, 0)
			d.at += d.speed * dt
			d.turn = CFrame.fromAxisAngle(d.axis, d.rate * dt) * d.turn
			if d.at.Y <= d.floor and d.speed.Y < 0 then
				local under = workspace:Raycast(d.at + Vector3.new(0, 3, 0), Vector3.new(0, -8, 0), d.params)
				if under then
					d.floor = under.Position.Y + d.lift
				end
				d.at = Vector3.new(d.at.X, d.floor, d.at.Z)
				if d.speed.Y < -9 then
					d.speed = Vector3.new(d.speed.X * 0.45, -d.speed.Y * 0.28, d.speed.Z * 0.45)
					d.rate *= 0.5
				else
					d.still = true
				end
			end
			d.part.CFrame = CFrame.new(d.at) * d.turn
		end
	end
end)
