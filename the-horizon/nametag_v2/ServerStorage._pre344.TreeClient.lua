local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local HIT_SOUND = "rbxassetid://9125573400"
local CRACK_SOUND = "rbxassetid://113707111457378"
local LAND_SOUND = "rbxassetid://130151189806765"
local DUST = Color3.fromRGB(150, 122, 92)
local CHIP = Color3.fromRGB(122, 88, 56)
local RANGE = 220
local OWN_WINDOW = 0.6
local MARK_HIT = 1.1
local FALL = { bounce = 0.55, lie = 3, fade = 1.5, kick = 3 }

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

local function sound(id, pos, volume, speed)
	local at = Instance.new("Attachment")
	at.WorldPosition = pos
	at.Parent = workspace.Terrain
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = speed
	s.RollOffMinDistance = 12
	s.RollOffMaxDistance = 180
	s.Parent = at
	s:Play()
	Debris:AddItem(at, 5)
end

local function dust(cf, size, count)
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
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(DUST)
	e.LightInfluence = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 2.2) })
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.75),
		NumberSequenceKeypoint.new(0.5, 0.88),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = NumberRange.new(0.5, 0.9)
	e.Speed = NumberRange.new(1, 3)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-40, 40)
	e.Drag = 2.5
	e.Acceleration = Vector3.new(0, 0.8, 0)
	e.Shape = Enum.ParticleEmitterShape.Box
	e.Rate = 0
	e.Parent = p
	e:Emit(count)
	Debris:AddItem(p, 3)
end

local function chips(at, out, count, speed)
	local character = player.Character
	for _ = 1, count do
		local p = Instance.new("Part")
		p.Size = Vector3.new(rng:NextNumber(0.06, 0.12), rng:NextNumber(0.03, 0.06), rng:NextNumber(0.2, 0.5))
		p.Material = Enum.Material.Wood
		p.Color = CHIP:Lerp(Color3.fromRGB(190, 152, 104), rng:NextNumber())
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

local function hitFx(position, normal, kind, marked)
	if not near(position) then
		return
	end
	local tool = kind ~= "fist"
	dust(CFrame.new(position + normal * 0.3), Vector3.new(0.5, 0.5, 0.5), marked and 4 or tool and 3 or 2)
	if tool then
		chips(position + normal * 0.25, normal, marked and 6 or 4, 9)
	end
	if marked then
		sound(HIT_SOUND, position, 1, rng:NextNumber(0.98, 1.06))
	elseif tool then
		sound(HIT_SOUND, position, 0.85, rng:NextNumber(0.82, 0.9))
	else
		sound(HIT_SOUND, position, 0.4, rng:NextNumber(0.66, 0.72))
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
	return part.CanCollide and (n:find("bark") ~= nil or n:find("wood") ~= nil) and n:find("snow") == nil
end

local lastOwn = 0
localHit.Event:Connect(function(part, position, normal, viewModel)
	if typeof(part) ~= "Instance" or not part:IsA("BasePart") or not isBark(part) then
		return
	end
	local tree = part.Parent
	if not (tree and tree:IsA("Model") and isTree(tree)) or tree:GetAttribute("TreeHealth") == 0 then
		return
	end
	local marked = false
	local folder = tree:FindFirstChild("TreeMark")
	local x = folder and folder:FindFirstChild("X")
	if x and (x.Position - position).Magnitude <= MARK_HIT then
		marked = true
	end
	lastOwn = os.clock()
	hitFx(position, normal.Unit, viewModel == "Fists" and "fist" or "tool", marked)
end)

local falling = {}

local function landFx(f)
	local turn = CFrame.new(f.pivot) * CFrame.fromAxisAngle(f.axis, f.angle)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { f.tree, player.Character, fxFolder }
	params.RespectCanCollide = true
	local top = turn * Vector3.new(0, f.height * 0.8, 0)
	sound(LAND_SOUND, top, 1, rng:NextNumber(0.6, 0.66))
	for _, k in ipairs({ 0.3, 0.55, 0.8, 1 }) do
		local p = turn * Vector3.new(0, f.height * k, 0)
		local hit = workspace:Raycast(p + Vector3.new(0, 3, 0), Vector3.new(0, -30, 0), params)
		if hit then
			dust(CFrame.new(hit.Position + Vector3.new(0, 0.4, 0)), Vector3.new(3, 0.6, 3), 5)
		end
	end
end

remote.OnClientEvent:Connect(function(what, a, b, c, d, e, g)
	if what == "hit" then
		if typeof(b) ~= "Vector3" or typeof(c) ~= "Vector3" then
			return
		end
		if a == player.UserId and os.clock() - lastOwn < OWN_WINDOW then
			lastOwn = 0
			return
		end
		hitFx(b, c, d, e)
	elseif what == "fall" then
		local tree = a
		if typeof(tree) ~= "Instance" or not tree.Parent or falling[tree] then
			return
		end
		local parts = {}
		for _, p in ipairs(tree:GetDescendants()) do
			if p:IsA("BasePart") then
				table.insert(parts, { p, p.CFrame, p.Transparency })
			end
		end
		falling[tree] = { tree = tree, parts = parts, pivot = b, axis = c, angle = d, time = e, height = g, t0 = os.clock() }
		if near(b) then
			sound(CRACK_SOUND, b + Vector3.new(0, 3, 0), 1, rng:NextNumber(0.68, 0.74))
		end
	end
end)

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for tree, f in pairs(falling) do
		local t = now - f.t0
		if not tree.Parent or t > f.time + FALL.bounce + FALL.lie + FALL.fade + 1 then
			falling[tree] = nil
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
