-- Breakable barrels on this screen (UPDATE 281): a hit rocks the barrel away from the hitter on its bottom edge, with a
-- knock, a puff of wood dust and a few splinters; the break throws every piece of it apart - staves fall outward
-- like petals, hoops drop and spin, the lid planks pop up - with dust, chips and the wood break sound; the pieces
-- settle, then fade.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local HIT_SOUND = { "rbxassetid://96692119738238", "rbxassetid://122286403919136" }
local BREAK_SOUND = { "rbxassetid://99962205337025", "rbxassetid://105826822095859" }
local DUST = Color3.fromRGB(150, 122, 92)
local CHIP = Color3.fromRGB(122, 88, 56)
local RADIUS = 1.3
local STAY = 4
local FADE = 1

local remote = ReplicatedStorage:WaitForChild("BarrelEvent")
local template = ReplicatedStorage:WaitForChild("Barrels"):WaitForChild("Breakable")
local rng = Random.new()

local fxFolder = Instance.new("Folder")
fxFolder.Name = "BarrelFx"
fxFolder.Parent = Workspace

task.spawn(function()
	local list = {}
	for _, id in ipairs({ HIT_SOUND[1], HIT_SOUND[2], BREAK_SOUND[1], BREAK_SOUND[2] }) do
		local s = Instance.new("Sound")
		s.SoundId = id
		table.insert(list, s)
	end
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(list)
	end)
end)

local function sound(id, pos, volume, speed)
	local at = Instance.new("Attachment")
	at.WorldPosition = pos
	at.Parent = Workspace.Terrain
	local s = Instance.new("Sound")
	s.SoundId = id[rng:NextInteger(1, #id)]
	s.Volume = volume
	s.PlaybackSpeed = speed
	s.RollOffMinDistance = 12
	s.RollOffMaxDistance = 160
	s.Parent = at
	s:Play()
	Debris:AddItem(at, 4)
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

local function fadeLater(p, stay)
	task.delay(stay, function()
		if p.Parent then
			TweenService:Create(p, TweenInfo.new(FADE), { Transparency = 1 }):Play()
		end
	end)
	Debris:AddItem(p, stay + FADE + 0.2)
end

-- (the pieces never block or push this screen's own character - it walks straight through them)
local function passThrough(p)
	local character = game:GetService("Players").LocalPlayer.Character
	if character then
		for _, c in character:GetDescendants() do
			if c:IsA("BasePart") and not c:FindFirstAncestorWhichIsA("Accessory") and (c.Parent == character or c.CanCollide) then
				local n = Instance.new("NoCollisionConstraint")
				n.Part0 = p
				n.Part1 = c
				n.Parent = p
			end
		end
	end
end

local function chips(at, out, count, speed)
	for _ = 1, count do
		local p = Instance.new("Part")
		p.Size = Vector3.new(rng:NextNumber(0.08, 0.16), rng:NextNumber(0.04, 0.08), rng:NextNumber(0.3, 0.8))
		p.Material = Enum.Material.Wood
		p.Color = CHIP:Lerp(Color3.fromRGB(170, 132, 90), rng:NextNumber())
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CanQuery = false
		p.CanTouch = false
		p.CollisionGroup = "BarrelBits"
		passThrough(p)
		p.CFrame = CFrame.new(at) * CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28))
		p.Parent = fxFolder
		local spread = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * 0.6
		p.AssemblyLinearVelocity = (out + spread) * rng:NextNumber(speed * 0.5, speed) + Vector3.new(0, rng:NextNumber(4, 9), 0)
		p.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-20, 20), rng:NextNumber(-20, 20), rng:NextNumber(-20, 20))
		fadeLater(p, rng:NextNumber(1.2, 2))
	end
end

-- (the rock: a damped swing, tipping on the bottom edge on the side it leans to)
local rocking = {}
local function rock(model, dir, strength)
	local r = rocking[model]
	rocking[model] = { base = r and r.base or model:GetPivot(), dir = dir, t0 = os.clock(), size = math.rad(strength) }
end

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	for model, r in rocking do
		local t = now - r.t0
		if not model.Parent or t > 0.6 then
			if model.Parent then
				model:PivotTo(r.base)
			end
			rocking[model] = nil
		else
			local a = r.size * math.exp(-t * 7) * math.sin(t * 34)
			local axis = Vector3.yAxis:Cross(r.dir)
			local length = r.base.UpVector
			local along = r.dir:Dot(length) * 1.85
			local edge = r.base.Position + length * 1.85 - Vector3.new(0, RADIUS, 0) + length * (a >= 0 and along or -along)
			model:PivotTo(CFrame.new(edge) * CFrame.fromAxisAngle(axis, a) * CFrame.new(-edge) * r.base)
		end
	end
end)

local function burst(pivot, dir)
	local clone = template:Clone()
	clone:PivotTo(pivot)
	local length = pivot.UpVector
	local centre = pivot.Position + length * 1.85
	local bits = {}
	for _, p in clone:GetDescendants() do
		if p:IsA("BasePart") then
			local name = string.lower(p.Name)
			local off = p.Position - centre
			local side = off - length * off:Dot(length)
			local lift = side.Magnitude > 0.05 and math.max(0, side.Unit.Y) or 0
			local ends = length * (off:Dot(length) >= 0 and 1 or -1)
			local out = Vector3.new(side.X, 0, side.Z)
			out = out.Magnitude > 0.05 and out.Unit or Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit
			local push = math.max(0, out:Dot(dir)) * 4
			p.Anchored = false
			p.CanCollide = true
			p.CanQuery = false
			p.CanTouch = false
			p.CollisionGroup = "BarrelBits"
			passThrough(p)
			p.CustomPhysicalProperties = PhysicalProperties.new(0.6, 0.6, 0.15)
			if string.find(name, "stave") then
				p.AssemblyLinearVelocity = out * (rng:NextNumber(3, 6) * (1 - lift * 0.5) + push) + Vector3.new(0, rng:NextNumber(2, 4) + lift * 5, 0)
				p.AssemblyAngularVelocity = length * rng:NextNumber(-6, 6) + Vector3.new(0, rng:NextNumber(-2, 2), 0)
			elseif string.find(name, "hoop") then
				p.AssemblyLinearVelocity = out * rng:NextNumber(1, 3) + dir * 2 + Vector3.new(0, rng:NextNumber(2, 5), 0)
				p.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-3, 3), rng:NextNumber(-8, 8), rng:NextNumber(-3, 3))
			elseif string.find(name, "lid") then
				p.AssemblyLinearVelocity = ends * rng:NextNumber(5, 8) + dir * 2 + Vector3.new(0, rng:NextNumber(4, 7), 0)
				p.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-9, 9), rng:NextNumber(-6, 6), rng:NextNumber(-9, 9))
			else
				p.AssemblyLinearVelocity = ends * rng:NextNumber(2, 4) + Vector3.new(0, rng:NextNumber(2, 4), 0)
				p.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(-4, 4), rng:NextNumber(-4, 4))
			end
			p.Parent = fxFolder
			table.insert(bits, p)
			fadeLater(p, STAY + rng:NextNumber(0, 0.6))
		end
	end
	clone:Destroy()
	-- (a piece that starts inside something next to the barrel is pushed out of it - never faster than it was thrown)
	local t0 = os.clock()
	local clamp
	clamp = RunService.Heartbeat:Connect(function()
		if os.clock() - t0 > 0.5 then
			clamp:Disconnect()
			return
		end
		for _, p in bits do
			local v = p.AssemblyLinearVelocity
			if v.Magnitude > 18 then
				p.AssemblyLinearVelocity = v.Unit * 18
			end
		end
	end)
	dust(CFrame.new(centre - Vector3.new(0, 0.9, 0)), Vector3.new(3.4, 0.6, 3.4), 10)
	chips(centre, dir, 10, 10)
	sound(BREAK_SOUND, centre, 0.9, rng:NextNumber(0.95, 1.05))
end

local function hitFx(a, dir, left)
	local base = rocking[a] and rocking[a].base or a:GetPivot()
	local at = base.Position + base.UpVector * 1.85 + Vector3.new(0, 0.6, 0) - dir * 1.3
	rock(a, dir, 4 + 5 * (1 - math.clamp(tonumber(left) or 1, 0, 1)))
	dust(CFrame.new(at), Vector3.new(0.6, 0.8, 0.6), 2)
	chips(at, -dir, 3, 6)
	sound(HIT_SOUND, at, 0.7, rng:NextNumber(0.94, 1.06))
end

-- (UPDATE 284: your own hit shows the moment it lands - ToolViewModelClient's BarrelLocalHit; the server's copy of it
-- is then skipped here. A break shown here that the server didn't make: the barrel comes back after a moment)
local HIT = { Fists = 10, AxeChopAnim1 = 25, MetalAxeChopAnim1 = 34 }
local OTHER_HIT = 17
local pending = {}
local broken = {}
local lastLocal = 0
local localHit = Instance.new("BindableEvent")
localHit.Name = "BarrelLocalHit"
localHit.Parent = ReplicatedStorage
localHit.Event:Connect(function(barrel, viewModel)
	local now = os.clock()
	local hp = barrel.Parent and barrel:GetAttribute("HP")
	if not hp or hp <= 0 or broken[barrel] or now - lastLocal < 0.25 then
		return
	end
	local player = game:GetService("Players").LocalPlayer
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local pivot = barrel:GetPivot()
	local dir = root and (pivot.Position + pivot.UpVector * 1.865 - root.Position) * Vector3.new(1, 0, 1)
	dir = dir and dir.Magnitude > 0.05 and dir.Unit or pivot.LookVector
	lastLocal = now
	local list = pending[barrel] or {}
	pending[barrel] = list
	while list[1] and now - list[1].t > 3 do
		table.remove(list, 1)
	end
	for _, e in list do
		hp -= e.dmg
	end
	local dmg = HIT[viewModel] or OTHER_HIT
	table.insert(list, { t = now, dmg = dmg })
	if hp - dmg > 0 then
		hitFx(barrel, dir, (hp - dmg) / 100)
		return
	end
	broken[barrel] = { t = now, pivot = rocking[barrel] and rocking[barrel].base or pivot }
	burst(broken[barrel].pivot, dir)
	for _, p in barrel:GetDescendants() do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = 1
		end
	end
	task.delay(2.5, function()
		broken[barrel] = nil
		pending[barrel] = nil
		if barrel.Parent then
			for _, p in barrel:GetDescendants() do
				if p:IsA("BasePart") then
					p.LocalTransparencyModifier = 0
				end
			end
		end
	end)
end)

remote.OnClientEvent:Connect(function(kind, a, dir, left)
	if typeof(dir) ~= "Vector3" then
		return
	end
	if kind == "hit" and typeof(a) == "Instance" and a:IsA("Model") and a.Parent then
		local list = pending[a]
		if broken[a] then
			return
		elseif list and list[1] then
			table.remove(list, 1)
			return
		end
		hitFx(a, dir, left)
	elseif kind == "break" and typeof(a) == "CFrame" then
		for _, b in broken do
			if (b.pivot.Position - a.Position).Magnitude < 1 then
				return
			end
		end
		burst(a, dir)
	end
end)
