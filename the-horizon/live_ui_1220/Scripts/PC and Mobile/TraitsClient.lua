local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local use = ReplicatedStorage:WaitForChild("Traits"):WaitForChild("Use")
local PRED = { seq = 0, wait = {} }

local CONFIG = {
	Keys = { [Enum.KeyCode.G] = 1, [Enum.KeyCode.V] = 2 },
	Glow = "rbxassetid://122287453864385",
	Cream = Color3.fromRGB(237, 232, 220),
	Dark = Color3.fromRGB(16, 21, 19),
	Font = Enum.Font.PatrickHand,
	Y = 0.3,
	Hold = 1.3,
}

local LOOKS = {
	DeepBreath = { name = "Deep Breath", icon = "rbxassetid://134703443523875", color = Color3.fromHex("CFC5B4"), tint = Color3.fromRGB(214, 238, 255) },
	QuickRecovery = { name = "Quick Recovery", icon = "rbxassetid://114308483878858", color = Color3.fromHex("CFC5B4"), tint = Color3.fromRGB(222, 250, 218) },
	NightEyes = { name = "Night Eyes", icon = "rbxassetid://77761035149012", color = Color3.fromHex("CFC5B4"), tint = Color3.fromRGB(205, 222, 255) },
	PowerSwim = { name = "Power Swim", icon = "rbxassetid://84312041849462", color = Color3.fromHex("CFC5B4"), tint = Color3.fromRGB(210, 240, 245) },
	IronLungs = { name = "Iron Lungs", icon = "rbxassetid://128252861673544", color = Color3.fromHex("CFC5B4"), tint = Color3.fromRGB(200, 232, 255) },
	PrimalCry = { name = "Primal Cry", icon = "rbxassetid://101734345778856", color = Color3.fromHex("E8B0A4"), tint = Color3.fromRGB(255, 196, 150) },
	AdrenalineSurge = { name = "Adrenaline Surge", icon = "rbxassetid://83510710583566", color = Color3.fromHex("E8B0A4"), tint = Color3.fromRGB(255, 120, 105) },
}

local function new(className, props, parent)
	local object = Instance.new(className)
	for key, value in pairs(props) do
		object[key] = value
	end
	if parent then
		object.Parent = parent
	end
	return object
end

local function tween(object, time, props, style, direction)
	local t = TweenService:Create(object, TweenInfo.new(time, style or Enum.EasingStyle.Sine, direction or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local old = playerGui:FindFirstChild("HorizonTraitFX")
if old then
	old:Destroy()
end
local gui = new("ScreenGui", { Name = "HorizonTraitFX", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 16 }, playerGui)

local playing = nil

local function play(look)
	if playing then
		playing:Destroy()
	end
	local holder = new("Frame", {
		Name = "Toast",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, CONFIG.Y),
		Size = UDim2.fromOffset(240, 140),
		BackgroundTransparency = 1,
	}, gui)
	playing = holder
	local scale = new("UIScale", { Scale = 0.4 }, holder)
	local ring = new("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 40),
		Size = UDim2.fromOffset(60, 60),
		BackgroundTransparency = 1,
		Image = CONFIG.Glow,
		ImageColor3 = look.tint,
		ImageTransparency = 0.2,
	}, holder)
	local glow = new("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 40),
		Size = UDim2.fromOffset(120, 120),
		BackgroundTransparency = 1,
		Image = CONFIG.Glow,
		ImageColor3 = look.color,
		ImageTransparency = 1,
	}, holder)
	local icon = new("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 40),
		Size = UDim2.fromOffset(64, 64),
		BackgroundTransparency = 1,
		Image = look.icon,
		ImageColor3 = look.color,
		ImageTransparency = 1,
		Rotation = -12,
	}, holder)
	local label = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 92),
		Size = UDim2.fromOffset(240, 34),
		BackgroundTransparency = 1,
		Font = CONFIG.Font,
		Text = look.name,
		TextSize = 30,
		TextColor3 = CONFIG.Cream,
		TextTransparency = 1,
	}, holder)
	local stroke = new("UIStroke", { Color = CONFIG.Dark, Thickness = 1.5, Transparency = 1 }, label)

	tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(ring, 0.7, { Size = UDim2.fromOffset(230, 230), ImageTransparency = 1 }, Enum.EasingStyle.Quad)
	tween(glow, 0.3, { ImageTransparency = 0.45 })
	tween(icon, 0.35, { ImageTransparency = 0, Rotation = 0 }, Enum.EasingStyle.Back)
	label.Position = UDim2.new(0.5, 0, 0, 104)
	task.delay(0.12, function()
		tween(label, 0.3, { TextTransparency = 0, Position = UDim2.new(0.5, 0, 0, 92) })
		tween(stroke, 0.3, { Transparency = 0.3 })
	end)
	task.delay(0.35, function()
		if playing == holder then
			tween(glow, 0.9, { ImageTransparency = 0.7, Size = UDim2.fromOffset(104, 104) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		end
	end)

	local camera = workspace.CurrentCamera
	local tint = new("ColorCorrectionEffect", { Name = "TraitTint", TintColor = look.tint, Brightness = 0.06, Contrast = 0.08, Saturation = 0.1 }, camera)
	tween(tint, 1, { TintColor = Color3.new(1, 1, 1), Brightness = 0, Contrast = 0, Saturation = 0 }, Enum.EasingStyle.Quad)
	task.delay(1.05, function()
		tint:Destroy()
	end)

	task.delay(0.35 + CONFIG.Hold, function()
		if playing ~= holder then
			return
		end
		tween(holder, 0.4, { Position = UDim2.fromScale(0.5, CONFIG.Y - 0.04) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(icon, 0.4, { ImageTransparency = 1 })
		tween(glow, 0.4, { ImageTransparency = 1 })
		tween(label, 0.4, { TextTransparency = 1 })
		tween(stroke, 0.4, { Transparency = 1 })
		task.delay(0.45, function()
			if playing == holder then
				playing = nil
			end
			holder:Destroy()
		end)
	end)
end

local function watch(character)
	for attribute, look in pairs(LOOKS) do
		local was = character:GetAttribute(attribute) == true
		character:GetAttributeChangedSignal(attribute):Connect(function()
			local on = character:GetAttribute(attribute) == true
			if on and not was then
				play(look)
			end
			was = on
		end)
	end
	character:GetAttributeChangedSignal("PowerSwim"):Connect(function()
		local root = character:FindFirstChild("HumanoidRootPart")
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if character:GetAttribute("PowerSwim") ~= true or not root or not humanoid then
			return
		end
		local camera = workspace.CurrentCamera
		local look = camera.CFrame.LookVector
		local dir = Vector3.new(look.X, math.min(look.Y, 0.25), look.Z).Unit
		local sound = new("Sound", { SoundId = "rbxassetid://9114455247", Volume = 0.8, RollOffMaxDistance = 80 }, root)
		sound:Play()
		local at = new("Attachment", { Position = Vector3.new(0, -0.5, 1.2) }, root)
		local bubbles = new("ParticleEmitter", {
			Texture = "rbxassetid://113954557556806",
			Rate = 0,
			Lifetime = NumberRange.new(0.6, 1.4),
			Speed = NumberRange.new(2, 7),
			SpreadAngle = Vector2.new(45, 45),
			EmissionDirection = Enum.NormalId.Back,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.08, 0.04), NumberSequenceKeypoint.new(1, 0.22, 0.08) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.7, 0.35), NumberSequenceKeypoint.new(1, 1) }),
			Color = ColorSequence.new(Color3.fromRGB(230, 250, 255)),
			LightEmission = 0.3,
			Acceleration = Vector3.new(0, 5, 0),
			Drag = 2,
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-90, 90),
		}, at)
		local function wet()
			local p = at.WorldPosition + Vector3.new(0, 1.5, 0)
			local m = workspace.Terrain:ReadVoxels(Region3.new(p, p):ExpandToGrid(4), 4)
			return m[1][1][1] == Enum.Material.Water
		end
		if wet() then
			bubbles:Emit(35)
		end
		local fov = camera.FieldOfView
		tween(camera, 0.12, { FieldOfView = fov + 8 }, Enum.EasingStyle.Quad)
		task.delay(0.12, function()
			tween(camera, 0.6, { FieldOfView = fov })
		end)
		local start = os.clock()
		local push
		push = RunService.PreSimulation:Connect(function()
			local k = (os.clock() - start) / 0.85
			if k >= 1 or root.Parent ~= character or humanoid:GetState() ~= Enum.HumanoidStateType.Swimming then
				push:Disconnect()
				bubbles.Rate = 0
				task.delay(2.5, function()
					at:Destroy()
					sound:Destroy()
				end)
				return
			end
			bubbles.Rate = wet() and 110 * (1 - k) or 0
			root.AssemblyLinearVelocity = dir * (95 - 71 * k * k)
		end)
	end)
end

local eyes = { k = 0, ambient = Color3.fromRGB(135, 145, 160), outdoor = Color3.fromRGB(150, 160, 175), tint = Color3.fromRGB(226, 236, 255) }
RunService.RenderStepped:Connect(function(dt)
	local character = player.Character
	local target = 0
	if character and character:GetAttribute("NightEyes") == true then
		local h = Lighting.ClockTime
		target = math.clamp(h < 12 and 6.5 - h or h - 17.5, 0, 1)
	end
	if target == 0 and eyes.k == 0 then
		return
	end
	eyes.k = target > eyes.k and math.min(target, eyes.k + dt / 0.8) or math.max(target, eyes.k - dt / 1.2)
	if not eyes.saved then
		eyes.saved = { Lighting.Ambient, Lighting.OutdoorAmbient }
		eyes.grade = new("ColorCorrectionEffect", { Name = "NightEyes" }, workspace.CurrentCamera)
	end
	if eyes.k == 0 then
		Lighting.Ambient, Lighting.OutdoorAmbient = eyes.saved[1], eyes.saved[2]
		eyes.grade:Destroy()
		eyes.saved, eyes.grade = nil, nil
		return
	end
	Lighting.Ambient = eyes.saved[1]:Lerp(eyes.ambient, eyes.k)
	Lighting.OutdoorAmbient = eyes.saved[2]:Lerp(eyes.outdoor, eyes.k)
	eyes.grade.Parent = workspace.CurrentCamera
	eyes.grade.Brightness = 0.04 * eyes.k
	eyes.grade.Saturation = -0.3 * eyes.k
	eyes.grade.TintColor = Color3.new(1, 1, 1):Lerp(eyes.tint, eyes.k)
end)

local IRON_SWIM = { [16] = 21, [24] = 31 }
local SPEED_BASE = { [3] = 16, [5] = 24, [16] = 16, [24] = 24, [21] = 16, [31] = 24, [32] = 16, [48] = 24, [42] = 16, [62] = 24 }
RunService.Heartbeat:Connect(function()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local fast = character:GetAttribute("IronLungs") == true and humanoid:GetState() == Enum.HumanoidStateType.Swimming
	local base = SPEED_BASE[math.floor(humanoid.WalkSpeed + 0.5)]
	local speed = base and (fast and IRON_SWIM[base] or base) * (character:GetAttribute("AdrenalineSurge") == true and 2 or 1)
	if base and character:GetAttribute("PrimalCry") == true then
		speed = base == 24 and 5 or 3
	end
	if speed and speed ~= humanoid.WalkSpeed then
		humanoid.WalkSpeed = speed
	end
end)

local surge = { k = 0, t = 0, tint = Color3.fromRGB(255, 160, 145), edge = Color3.fromRGB(150, 0, 0) }
RunService.RenderStepped:Connect(function(dt)
	local character = player.Character
	local on = character and character:GetAttribute("AdrenalineSurge") == true
	if not on and surge.k == 0 then
		return
	end
	if not surge.grade then
		surge.t = 0
		surge.heart = new("Sound", { Name = "SurgeHeart", SoundId = "rbxassetid://176554627", Volume = 0.8, PlaybackSpeed = 1.25 }, gui)
		local hit = new("Sound", { Name = "SurgeHit", SoundId = "rbxassetid://9125484367", Volume = 1 }, gui)
		hit:Play()
		task.delay(0.2, function()
			tween(hit, 0.6, { Volume = 0 })
		end)
		task.delay(1, function()
			hit:Destroy()
		end)
		surge.grade = new("ColorCorrectionEffect", { Name = "AdrenalineSurge" }, workspace.CurrentCamera)
		surge.frame = new("ImageLabel", { Name = "AdrenalineSurge", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = "rbxassetid://114253340374061", ImageColor3 = surge.edge, ImageTransparency = 1, ZIndex = 0 }, gui)
	end
	surge.k = on and math.min(1, surge.k + dt / 0.2) or math.max(0, surge.k - dt / 1.2)
	if surge.k == 0 then
		surge.grade:Destroy()
		surge.frame:Destroy()
		surge.heart:Destroy()
		surge.grade, surge.frame, surge.heart = nil, nil, nil
		return
	end
	local last = surge.t
	surge.t += dt
	local ph = (surge.t - 0.35) % 0.5
	if on and surge.t >= 0.35 and (last < 0.35 or ph < (last - 0.35) % 0.5) then
		surge.heart.TimePosition = 0
		surge.heart:Play()
		ph = 0
	end
	local beat = surge.t < 0.35 and 0 or math.min(1, math.exp(-ph * 12) + (ph >= 0.27 and 0.6 * math.exp(-(ph - 0.27) * 12) or 0))
	local flash = math.max(0, 1 - surge.t / 0.5)
	surge.grade.Parent = workspace.CurrentCamera
	surge.grade.TintColor = Color3.new(1, 1, 1):Lerp(surge.tint, surge.k)
	surge.grade.Contrast = (0.18 + 0.08 * beat) * surge.k
	surge.grade.Saturation = 0.2 * surge.k
	surge.grade.Brightness = (0.12 * flash - 0.03) * surge.k
	surge.frame.ImageTransparency = 1 - surge.k * math.min(1, 0.6 + 0.35 * beat + 0.4 * flash)
end)

local Relocate = require(ReplicatedStorage:WaitForChild("AnimalRelocate"))
local CRY_CHANCE = { Lion = 0.35, Tiger = 0.35, Bear = 0.35, Hippo = 0.3, Croc = 0.3, Buffalo = 0.45, Elephant = 0.55, Wolf = 0.65, Boar = 0.6, Chimp = 0.6, Panda = 0.7, Cow = 0.8, Goat = 0.85, Pig = 0.85, Camel = 0.85, Giraffe = 0.9 }
local CRY_RANGE = 45
local CRY_FEAR = 8

local function cryScare(owner, from)
	local rolls = {}
	for _, m in ipairs(workspace:GetChildren()) do
		if m:IsA("Model") and m.Name:sub(1, 4) == "SKM_" and not m:GetAttribute("Dying") then
			local body
			for _, p in ipairs(m:GetChildren()) do
				if p:IsA("BasePart") and p:FindFirstChildWhichIsA("Bone", true) then
					body = p
					break
				end
			end
			if body and (body.Position - from).Magnitude <= CRY_RANGE then
				local kind = Relocate.kindOf(m.Name)
				if rolls[kind] == nil then
					local chance = 1
					for key, c in pairs(CRY_CHANCE) do
						if kind:find(key) then
							chance = c
							break
						end
					end
					rolls[kind] = math.random() < chance
				end
				if rolls[kind] then
					Relocate.scare(m, from, CRY_FEAR, owner)
					Relocate.spook(m, body.Position, from, os.clock())
				end
			end
		end
	end
end

local CRY = {
	voice = { Masculine = "rbxassetid://101686577144338", Feminine = "rbxassetid://94362464058312" },
	wind = 0.3,
	snap = 0.12,
	hold = 2.05,
	out = 0.45,
}
local cries = {}
local cryShake = { trauma = 0 }
task.spawn(function()
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync({ CRY.voice.Masculine, CRY.voice.Feminine })
	end)
end)

local function cryBetween(a, b)
	local d = a:Dot(b)
	if d > 0.99999 then
		return CFrame.identity
	elseif d < -0.99999 then
		return CFrame.fromAxisAngle(Vector3.xAxis, math.pi)
	end
	return CFrame.fromAxisAngle(a:Cross(b).Unit, math.acos(d))
end

local function cryArm(m, arm, attName, target)
	local rest = m.C0 * m.C1:Inverse()
	local att = arm:FindFirstChild(attName)
	local grip = att and att.Position or Vector3.new(0, -1, 0)
	local pivot = m.C0.Position
	local g = rest:VectorToWorldSpace(grip - m.C1.Position)
	local rel = CFrame.new(pivot) * cryBetween(g.Unit, (target - pivot).Unit) * CFrame.new(-pivot) * rest
	return m.C0:Inverse() * rel * m.C1
end

local function cryBase(st, m)
	if st.wrote[m] and m.Transform == st.wrote[m] then
		return st.base[m] or CFrame.identity
	end
	st.base[m] = m.Transform
	return m.Transform
end

local function cryWrite(st, m, value)
	m.Transform = value
	st.wrote[m] = value
end

local function cryVoice(owner, character)
	local head = character:FindFirstChild("Head")
	if head then
		local voice = new("Sound", {
			SoundId = owner:GetAttribute("Voice") == "Feminine" and CRY.voice.Feminine or CRY.voice.Masculine,
			Volume = 2.4,
			RollOffMinDistance = 14,
			RollOffMaxDistance = 170,
		}, head)
		voice:Play()
		task.delay(3.5, function()
			voice:Destroy()
		end)
	end
end

local function cryBurst(owner, character, root)
	local at = new("Attachment", { Position = Vector3.new(0, -2.9, 0) }, root)
	local dust = new("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Rate = 0,
		Lifetime = NumberRange.new(0.8, 1.4),
		Speed = NumberRange.new(20, 34),
		Drag = 5,
		SpreadAngle = Vector2.new(88, 88),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -3, 0),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 5.5) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(Color3.fromRGB(160, 145, 120)),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-60, 60),
	}, at)
	dust:Emit(40)
	local wave = new("Part", {
		Name = "PrimalCryWave",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Shape = Enum.PartType.Ball,
		Material = Enum.Material.ForceField,
		Color = Color3.fromRGB(255, 214, 170),
		Size = Vector3.one * 3,
		CFrame = root.CFrame * CFrame.new(0, 1.2, -1),
	}, workspace)
	tween(wave, 0.5, { Size = Vector3.one * 40, Transparency = 1 }, Enum.EasingStyle.Quad)
	task.delay(0.55, function()
		wave:Destroy()
	end)
	task.delay(1.6, function()
		at:Destroy()
	end)
	local mine = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if mine then
		local near = math.clamp(1 - (mine.Position - root.Position).Magnitude / 45, 0, 1)
		cryShake.trauma = math.max(cryShake.trauma, character == player.Character and 0.85 or near * 0.5)
	end
	if character == player.Character then
		local camera = workspace.CurrentCamera
		local fov = cryShake.fov or camera.FieldOfView
		cryShake.fov = fov
		tween(camera, 0.1, { FieldOfView = fov + 10 }, Enum.EasingStyle.Quad)
		task.delay(0.1, function()
			tween(camera, 1.8, { FieldOfView = fov })
		end)
		task.delay(1.95, function()
			cryShake.fov = nil
		end)
	end
	cryScare(owner, root.Position)
end

local function cryStep(owner, character)
	local stamp = character:GetAttribute("PrimalCryAt")
	if owner == player and PRED.cry and typeof(stamp) == "number" and math.abs(stamp - PRED.cry) < 2 then
		stamp = PRED.cry
	end
	local torso = character:FindFirstChild("Torso")
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local t = typeof(stamp) == "number" and workspace:GetServerTimeNow() - stamp or nil
	if not (torso and root and humanoid) or not t or t < 0 or t > CRY.wind + CRY.hold + CRY.out or humanoid.Health <= 0 then
		cries[character] = nil
		return
	end
	local st = cries[character]
	if not st or st.at ~= stamp then
		st = { at = stamp, wrote = {}, base = {} }
		cries[character] = st
	end
	if not st.voiced then
		st.voiced = true
		if t < 0.3 then
			cryVoice(owner, character)
		end
	end
	if not st.burst and t >= CRY.wind then
		st.burst = true
		if t - CRY.wind < 0.3 then
			cryBurst(owner, character, root)
		end
	end
	local wind, roar = 0, 0
	if t < CRY.wind then
		local k = t / CRY.wind
		wind = k * k * (3 - 2 * k)
	elseif t < CRY.wind + CRY.snap then
		local k = (t - CRY.wind) / CRY.snap
		wind, roar = 1 - k, 1 - (1 - k) ^ 3
	elseif t < CRY.wind + CRY.hold then
		roar = 1
	else
		local k = (t - CRY.wind - CRY.hold) / CRY.out
		roar = 1 - k * k * (3 - 2 * k)
	end
	local shiver = t < CRY.wind + CRY.hold and roar or 0
	local n = os.clock() * 17
	local lean = math.rad(-10 * wind + 13 * roar + 1.5 * shiver * math.noise(n, 1.3))
	local bend = CFrame.new(0, -1, 0) * CFrame.Angles(lean, 0, 0) * CFrame.new(0, 1, 0)
	local rootJoint = root:FindFirstChild("RootJoint")
	if rootJoint then
		cryWrite(st, rootJoint, cryBase(st, rootJoint) * rootJoint.C1:Inverse() * bend * rootJoint.C1)
	end
	for _, name in ipairs({ "Left Hip", "Right Hip" }) do
		local hip = torso:FindFirstChild(name)
		if hip then
			local rel = hip.C0 * cryBase(st, hip) * hip.C1:Inverse()
			cryWrite(st, hip, hip.C0:Inverse() * bend:Inverse() * rel * hip.C1)
		end
	end
	local neck = torso:FindFirstChild("Neck")
	if neck then
		local rel = neck.C0 * cryBase(st, neck) * neck.C1:Inverse()
		local pivot = neck.C0.Position
		local nod = math.rad(-14 * wind + 32 * roar + 3 * shiver * math.noise(n, 4.1))
		local turn = math.rad(4 * shiver * math.noise(n, 7.7))
		rel = CFrame.new(pivot) * CFrame.Angles(nod, turn, 0) * CFrame.new(-pivot) * rel
		cryWrite(st, neck, neck.C0:Inverse() * rel * neck.C1)
	end
	local amount = math.max(wind, roar)
	for _, side in ipairs({ 1, -1 }) do
		local name = side == 1 and "Right" or "Left"
		local arm = character:FindFirstChild(name .. " Arm")
		local m = torso:FindFirstChild(name .. " Shoulder")
		if arm and m and amount > 0 then
			local target = Vector3.new(0.5 * side, -0.75, -1.35) * wind + Vector3.new(2.45 * side, -0.85 + 0.15 * shiver * math.noise(n, side * 3), 0.6) * roar
			target /= wind + roar
			cryWrite(st, m, cryBase(st, m):Lerp(cryArm(m, arm, name .. "GripAttachment", target), amount))
		end
	end
end

RunService.PreSimulation:Connect(function()
	for _, other in ipairs(Players:GetPlayers()) do
		local character = other.Character
		if character and (cries[character] or character:GetAttribute("PrimalCryAt")) then
			cryStep(other, character)
		end
	end
	for character in pairs(cries) do
		if not character.Parent then
			cries[character] = nil
		end
	end
end)

RunService:BindToRenderStep("PrimalCryShake", Enum.RenderPriority.Camera.Value + 2, function(dt)
	if cryShake.trauma <= 0 then
		return
	end
	local s = cryShake.trauma * cryShake.trauma
	local n = os.clock() * 26
	local camera = workspace.CurrentCamera
	camera.CFrame = camera.CFrame * CFrame.Angles(math.noise(n, 0.5) * s * 0.035, math.noise(1.5, n) * s * 0.035, math.noise(n, n) * s * 0.02)
	cryShake.trauma = math.max(0, cryShake.trauma - dt * 0.5)
end)

local function snapReflex(character)
	character:GetAttributeChangedSignal("SnapReflex"):Connect(function()
		local root = character:FindFirstChild("HumanoidRootPart")
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local camera = workspace.CurrentCamera
		if character:GetAttribute("SnapReflex") ~= true or not root or not humanoid or not camera then
			return
		end
		local right = camera.CFrame.RightVector * Vector3.new(1, 0, 1)
		right = right.Magnitude > 0.05 and right.Unit or Vector3.xAxis
		local rel = camera.CFrame:VectorToObjectSpace(humanoid.MoveDirection)
		local side = rel.X < -0.3 and -1 or (rel.X > 0.3 and 1 or (math.random() < 0.5 and -1 or 1))
		local dir = right * side
		local sound = new("Sound", { SoundId = "rbxassetid://101128276867864", Volume = 1.2, PlaybackSpeed = 1.15, TimePosition = 0.12 }, root)
		sound:Play()
		task.delay(1.5, function()
			sound:Destroy()
		end)
		local fov = camera.FieldOfView
		tween(camera, 0.08, { FieldOfView = fov + 6 }, Enum.EasingStyle.Quad)
		task.delay(0.08, function()
			tween(camera, 0.35, { FieldOfView = fov })
		end)
		local t0 = os.clock()
		local push
		push = RunService.PreSimulation:Connect(function()
			local k = (os.clock() - t0) / 0.22
			if k >= 1 or not root.Parent then
				push:Disconnect()
				return
			end
			local v = root.AssemblyLinearVelocity
			local speed = 52 * (1 - k * k)
			root.AssemblyLinearVelocity = Vector3.new(dir.X * speed, v.Y, dir.Z * speed)
		end)
	end)
end
player.CharacterAdded:Connect(snapReflex)
if player.Character then
	snapReflex(player.Character)
end

local function surgeFx(character)
	character:GetAttributeChangedSignal("AdrenalineSurge"):Connect(function()
		local root = character:FindFirstChild("HumanoidRootPart")
		if character:GetAttribute("AdrenalineSurge") ~= true or not root or root:FindFirstChild("SurgeFx") then
			return
		end
		local red = ColorSequence.new(Color3.fromRGB(255, 60, 40), Color3.fromRGB(150, 0, 0))
		local at = new("Attachment", { Name = "SurgeFx" }, root)
		local streaks = new("ParticleEmitter", { Texture = "rbxassetid://72619922944578", Color = red, LightEmission = 0.3, Brightness = 4, Rate = 0,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.6, 0.2), NumberSequenceKeypoint.new(1, 1) }),
			Squash = NumberSequence.new(2.5), Orientation = Enum.ParticleOrientation.VelocityParallel,
			Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(26, 42), Drag = 5, SpreadAngle = Vector2.new(180, 180) }, at)
		local glow = new("ParticleEmitter", { Texture = "rbxassetid://72619922944578", Color = red, LightEmission = 0.5, Brightness = 3, Rate = 0,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.5), NumberSequenceKeypoint.new(1, 9) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(0.35, 0.5), Speed = NumberRange.new(0, 0) }, at)
		local sparks = new("ParticleEmitter", { Texture = "rbxassetid://72619922944578", Color = red, LightEmission = 0.6, Brightness = 4, Rate = 0,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0) }),
			Lifetime = NumberRange.new(0.7, 1.2), Speed = NumberRange.new(12, 24), Drag = 3, Acceleration = Vector3.new(0, -14, 0), SpreadAngle = Vector2.new(180, 180) }, at)
		local aura = new("ParticleEmitter", { Name = "SurgeAura", Texture = "rbxassetid://72619922944578", Color = red, LightEmission = 0.5, Brightness = 4, Rate = 24,
			Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(1, 2.5), Acceleration = Vector3.new(0, 7, 0), SpreadAngle = Vector2.new(35, 35) }, root)
		local light = new("PointLight", { Color = Color3.fromRGB(255, 40, 25), Brightness = 8, Range = 16 }, at)
		streaks:Emit(80)
		glow:Emit(3)
		sparks:Emit(40)
		tween(light, 0.5, { Brightness = 1, Range = 8 })
		repeat
			task.wait(0.25)
		until character:GetAttribute("AdrenalineSurge") ~= true or not at.Parent
		aura.Enabled = false
		tween(light, 1, { Brightness = 0 })
		task.delay(1.5, function()
			at:Destroy()
			aura:Destroy()
		end)
	end)
end
local function hookSurgeFx(other)
	other.CharacterAdded:Connect(surgeFx)
	if other.Character then
		surgeFx(other.Character)
	end
end
Players.PlayerAdded:Connect(hookSurgeFx)
for _, other in ipairs(Players:GetPlayers()) do
	hookSurgeFx(other)
end

player.CharacterAdded:Connect(watch)
if player.Character then
	watch(player.Character)
end

PRED.TRAITS = {
	deep_breath = { "DeepBreath", 35 },
	quick_recovery = { "QuickRecovery", 60, function(c, h)
		return h.Health < h.MaxHealth
	end },
	night_eye = { "NightEyes", 90 },
	power_swim = { "PowerSwim", 15, function(c, h)
		return h:GetState() == Enum.HumanoidStateType.Swimming
	end },
	iron_lunge = { "IronLungs", 120 },
	snap_reflex = { "SnapReflex", 8, function(c)
		return not c:GetAttribute("Ragdolled")
	end, 3 },
	primal_cry = { "PrimalCry", 60, function(c, h)
		return not c:GetAttribute("Ragdolled") and h:GetState() ~= Enum.HumanoidStateType.Swimming
	end },
	adrenaline_surge = { "AdrenalineSurge", 120 },
}

function PRED.undo(slot, rec)
	PRED.wait[slot] = nil
	local key = "Trait" .. slot
	rec.character:SetAttribute(rec.attr, nil)
	if rec.attr == "PrimalCry" then
		PRED.cry = nil
		rec.character:SetAttribute("PrimalCryAt", rec.cryAt)
	end
	player:SetAttribute(key .. "Ready", rec.ready)
	player:SetAttribute(key .. "Cooldown", rec.cool)
	player:SetAttribute(key .. "Uses", rec.uses)
end

function PRED.use(slot)
	PRED.seq += 1
	local seq = PRED.seq
	use:FireServer(slot, seq)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local key = "Trait" .. slot
	local id = player:GetAttribute(key)
	local t = type(id) == "string" and PRED.TRAITS[id]
	if not t or not humanoid or humanoid.Health <= 0 or PRED.wait[slot] or slot > (player:GetAttribute("TraitSlots") or 1)
		or player:GetAttribute("Sleeping") or character:GetAttribute("Fainted") or character:GetAttribute(t[1])
		or (tonumber(player:GetAttribute(key .. "Ready")) or 0) > workspace:GetServerTimeNow() or (t[3] and not t[3](character, humanoid)) then
		return
	end
	local rec = { seq = seq, character = character, attr = t[1], ready = player:GetAttribute(key .. "Ready"), cool = player:GetAttribute(key .. "Cooldown"), uses = player:GetAttribute(key .. "Uses"), cryAt = character:GetAttribute("PrimalCryAt") }
	PRED.wait[slot] = rec
	if t[1] == "PrimalCry" then
		PRED.cry = workspace:GetServerTimeNow()
		character:SetAttribute("PrimalCryAt", PRED.cry)
	end
	character:SetAttribute(t[1], true)
	local left = t[4] and (tonumber(rec.uses) or t[4]) - 1
	if left and left > 0 then
		player:SetAttribute(key .. "Uses", left)
	else
		player:SetAttribute(key .. "Uses", nil)
		player:SetAttribute(key .. "Cooldown", t[2])
		player:SetAttribute(key .. "Ready", workspace:GetServerTimeNow() + t[2])
	end
	task.delay(2 + 4 * player:GetNetworkPing(), function()
		if PRED.wait[slot] == rec then
			PRED.undo(slot, rec)
		end
	end)
end
shared.TraitUse = PRED.use

use.OnClientEvent:Connect(function(verb, slot, seq)
	local rec = PRED.wait[slot]
	if not rec or rec.seq ~= seq then
		return
	end
	if verb == "deny" then
		PRED.undo(slot, rec)
	else
		PRED.wait[slot] = nil
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	local slot = CONFIG.Keys[input.KeyCode]
	if processed or not slot or UserInputService:GetFocusedTextBox() then
		return
	end
	PRED.use(slot)
end)
