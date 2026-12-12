local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remote = ReplicatedStorage:WaitForChild("GunRemote")
local gunTemplate = ReplicatedStorage:WaitForChild("Guns"):WaitForChild("AKM")

local CFG = {
	RPM = 600,
	Mag = 30,
	Reserve = 90,
	ReloadTime = 2.3,
	HipSpread = 2.2,
	AimSpread = 0.15,
	Range = 1000,
	HipOffset = CFrame.new(0.34, -0.66, -1.75) * CFrame.Angles(math.rad(1), math.rad(4), math.rad(-3)),
	AimDistance = 0.42,
	AimTime = 0.16,
	HipFov = 80,
	AimFov = 62,
	Kick = 1.6,
	KickSide = 0.5,
	CamKick = 0.55,
	Sleeve = Color3.fromRGB(62, 70, 52),
	Glove = Color3.fromRGB(32, 31, 29),
}

local state = { equipped = false, aiming = false, firing = false, reloading = false, ammo = CFG.Mag, reserve = CFG.Reserve, lastShot = 0, aimT = 0, recoil = Vector2.zero, recoilVel = Vector2.zero, swayX = 0, swayY = 0, bob = 0, lastLook = nil }

local vm = Instance.new("Model")
vm.Name = "ViewModel"
local gun = gunTemplate:Clone()
gun.Parent = vm
for _, p in ipairs(gun:GetDescendants()) do
	if p:IsA("BasePart") then
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CastShadow = false
	end
end
local handle = gun.PrimaryPart
local muzzle = handle:WaitForChild("Muzzle")
local aimAtt = handle:WaitForChild("Aim")
local leftGrip = handle:WaitForChild("LeftGrip")
local function part(name, size, color, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.Parent = vm
	return p
end
local rArm = part("RightArm", Vector3.new(0.2, 0.2, 1), CFG.Sleeve, Enum.Material.Fabric)
local lArm = part("LeftArm", Vector3.new(0.2, 0.2, 1), CFG.Sleeve, Enum.Material.Fabric)
local rHand = part("RightHand", Vector3.new(0.17, 0.19, 0.26), CFG.Glove)
local lHand = part("LeftHand", Vector3.new(0.17, 0.19, 0.26), CFG.Glove)
rArm.Shape = Enum.PartType.Cylinder
lArm.Shape = Enum.PartType.Cylinder
for _, h in ipairs({ rHand, lHand }) do
	local c = Instance.new("SpecialMesh")
	c.MeshType = Enum.MeshType.Sphere
	c.Scale = Vector3.new(1.15, 1, 1.25)
	c.Parent = h
end
vm.Parent = nil

local flashLight = Instance.new("PointLight")
flashLight.Color = Color3.fromRGB(255, 190, 110)
flashLight.Range = 10
flashLight.Brightness = 0
flashLight.Parent = muzzle
local flash = Instance.new("BillboardGui")
flash.Size = UDim2.fromScale(0.9, 0.9)
flash.LightInfluence = 0
flash.Enabled = false
flash.Adornee = muzzle
flash.Parent = handle
local flashImg = Instance.new("Frame")
flashImg.Size = UDim2.fromScale(1, 1)
flashImg.BackgroundColor3 = Color3.fromRGB(255, 200, 110)
flashImg.BorderSizePixel = 0
flashImg.Parent = flash
local fc = Instance.new("UICorner")
fc.CornerRadius = UDim.new(0.5, 0)
fc.Parent = flashImg
local fg = Instance.new("UIGradient")
fg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
fg.Parent = flashImg

local gui = Instance.new("ScreenGui")
gui.Name = "GunHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")
local ammoLabel = Instance.new("TextLabel")
ammoLabel.AnchorPoint = Vector2.new(1, 1)
ammoLabel.Position = UDim2.new(1, -24, 1, -18)
ammoLabel.Size = UDim2.fromOffset(200, 40)
ammoLabel.BackgroundTransparency = 1
ammoLabel.Font = Enum.Font.GothamBold
ammoLabel.TextSize = 30
ammoLabel.TextColor3 = Color3.new(1, 1, 1)
ammoLabel.TextXAlignment = Enum.TextXAlignment.Right
ammoLabel.Parent = gui
local dot = Instance.new("Frame")
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Position = UDim2.fromScale(0.5, 0.5)
dot.Size = UDim2.fromOffset(4, 4)
dot.BackgroundColor3 = Color3.new(1, 1, 1)
dot.BorderSizePixel = 0
dot.Parent = gui
local dc = Instance.new("UICorner")
dc.CornerRadius = UDim.new(1, 0)
dc.Parent = dot

local function refreshAmmo()
	ammoLabel.Text = (state.reloading and "RELOADING" or tostring(state.ammo)) .. "  /  " .. state.reserve
end

local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local buttons = {}
if touch then
	local function btn(name, text, pos, size)
		local b = Instance.new("TextButton")
		b.Name = name
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = pos
		b.Size = UDim2.fromOffset(size, size)
		b.BackgroundColor3 = Color3.fromRGB(16, 21, 19)
		b.BackgroundTransparency = 0.45
		b.Text = text
		b.Font = Enum.Font.GothamBold
		b.TextSize = 16
		b.TextColor3 = Color3.fromRGB(237, 232, 220)
		b.AutoButtonColor = false
		b.Parent = gui
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = b
		local s = Instance.new("UIStroke")
		s.Color = Color3.fromRGB(237, 232, 220)
		s.Transparency = 0.7
		s.Thickness = 1.5
		s.Parent = b
		buttons[name] = b
		return b
	end
	btn("Fire", "FIRE", UDim2.new(1, -110, 1, -150), 84)
	btn("Fire2", "FIRE", UDim2.new(0, 110, 0.5, -10), 70)
	btn("Aim", "AIM", UDim2.new(1, -200, 1, -210), 60)
	btn("Reload", "R", UDim2.new(1, -60, 1, -250), 52)
	for _, n in ipairs({ "Fire", "Fire2" }) do
		buttons[n].InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch then state.firing = true end
		end)
		buttons[n].InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch then state.firing = false end
		end)
	end
	buttons.Aim.Activated:Connect(function() state.aiming = not state.aiming end)
	buttons.Reload.Activated:Connect(function() reload() end)
end

function reload()
	if state.reloading or state.ammo >= CFG.Mag or state.reserve <= 0 or not state.equipped then return end
	state.reloading = true
	state.aiming = false
	refreshAmmo()
	task.delay(CFG.ReloadTime, function()
		if not state.reloading then return end
		local need = CFG.Mag - state.ammo
		local take = math.min(need, state.reserve)
		state.ammo += take
		state.reserve -= take
		state.reloading = false
		refreshAmmo()
	end)
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function tracer(from, to)
	local len = (to - from).Magnitude
	local t = Instance.new("Part")
	t.Anchored = true
	t.CanCollide = false
	t.CanQuery = false
	t.CastShadow = false
	t.Material = Enum.Material.Neon
	t.Color = Color3.fromRGB(255, 214, 140)
	t.Size = Vector3.new(0.04, 0.04, len)
	t.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -len / 2)
	t.Transparency = 0.2
	t.Parent = workspace
	TweenService:Create(t, TweenInfo.new(0.06), { Transparency = 1 }):Play()
	Debris:AddItem(t, 0.08)
end

local function impact(pos, normal)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Size = Vector3.new(0.15, 0.15, 0.02)
	p.Color = Color3.fromRGB(30, 28, 26)
	p.Material = Enum.Material.SmoothPlastic
	p.CFrame = CFrame.lookAt(pos + normal * 0.01, pos + normal)
	p.Parent = workspace
	Debris:AddItem(p, 6)
end

local function shoot()
	state.ammo -= 1
	state.lastShot = os.clock()
	refreshAmmo()
	local char = player.Character
	params.FilterDescendantsInstances = { char, vm }
	local spread = math.rad(CFG.HipSpread + (CFG.AimSpread - CFG.HipSpread) * state.aimT)
	local cf = camera.CFrame * CFrame.Angles((math.random() - 0.5) * spread, (math.random() - 0.5) * spread, 0)
	local dir = cf.LookVector * CFG.Range
	local hit = workspace:Raycast(cf.Position, dir, params)
	local endPos = hit and hit.Position or (cf.Position + dir)
	tracer(muzzle.WorldPosition, endPos)
	if hit then
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		local hum = model and model:FindFirstChildOfClass("Humanoid")
		if hum then
			remote:FireServer("hit", model, hit.Instance.Name == "Head", cf.Position, endPos)
		else
			impact(hit.Position, hit.Normal)
		end
	end
	state.recoilVel += Vector2.new(CFG.Kick, (math.random() - 0.5) * 2 * CFG.KickSide) * (1 - 0.45 * state.aimT)
	camera.CFrame *= CFrame.Angles(math.rad(CFG.CamKick * (1 - 0.3 * state.aimT)), math.rad((math.random() - 0.5) * 0.35), 0)
	flash.Enabled = true
	flashLight.Brightness = 3
	task.delay(0.04, function()
		flash.Enabled = false
		flashLight.Brightness = 0
	end)
end

UserInputService.InputBegan:Connect(function(i, gp)
	if not state.equipped then return end
	if i.UserInputType == Enum.UserInputType.MouseButton1 and not gp then state.firing = true end
	if i.UserInputType == Enum.UserInputType.MouseButton2 then state.aiming = true end
	if i.KeyCode == Enum.KeyCode.R then reload() end
end)
UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 then state.firing = false end
	if i.UserInputType == Enum.UserInputType.MouseButton2 then state.aiming = false end
end)

local function placeArm(arm, hand, handCF, shoulder)
	hand.CFrame = handCF
	local from = shoulder
	local to = handCF.Position
	local len = (to - from).Magnitude
	arm.Size = Vector3.new(len, 0.24, 0.24)
	arm.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -len / 2) * CFrame.Angles(0, math.rad(90), 0)
end

RunService:BindToRenderStep("GunViewModel", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if not state.equipped then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if state.firing and not state.reloading and state.ammo > 0 and os.clock() - state.lastShot >= 60 / CFG.RPM then
		shoot()
	elseif state.firing and state.ammo <= 0 and not state.reloading then
		reload()
	end
	local target = (state.aiming and not state.reloading) and 1 or 0
	state.aimT += (target - state.aimT) * math.min(1, dt / CFG.AimTime * 2.2)
	local k = 1 - math.exp(-dt * 18)
	state.recoil += state.recoilVel * k
	state.recoilVel *= (1 - k)
	state.recoil *= math.exp(-dt * 10)
	local look = camera.CFrame.LookVector
	if state.lastLook then
		local d = camera.CFrame:VectorToObjectSpace(state.lastLook)
		state.swayX += (math.clamp(d.X * 6, -0.12, 0.12) - state.swayX) * math.min(1, dt * 10)
		state.swayY += (math.clamp(d.Y * 6, -0.12, 0.12) - state.swayY) * math.min(1, dt * 10)
	end
	state.lastLook = look
	local speed = hum and hum.MoveDirection.Magnitude * hum.WalkSpeed or 0
	state.bob += dt * speed * 0.55
	local bobAmt = math.min(speed / 16, 1) * (1 - 0.8 * state.aimT)
	local bobCF = CFrame.new(math.sin(state.bob) * 0.03 * bobAmt, -math.abs(math.cos(state.bob)) * 0.03 * bobAmt, 0)
	local aimRel = handle.CFrame:ToObjectSpace(aimAtt.WorldCFrame)
	local hip = CFG.HipOffset
	local ads = CFrame.new(0, 0, -CFG.AimDistance) * CFrame.new(-aimRel.Position)
	local base = hip:Lerp(ads, state.aimT)
	local reloadCF = state.reloading and CFrame.Angles(math.rad(-18), math.rad(8), math.rad(-25)) * CFrame.new(0.05, -0.15, 0) or CFrame.new()
	local swayCF = CFrame.Angles(state.swayY, state.swayX, state.swayX * 0.6)
	local recoilCF = CFrame.new(0, 0, state.recoil.X * 0.06) * CFrame.Angles(math.rad(state.recoil.X * 2.2), math.rad(state.recoil.Y), 0)
	local gunCF = camera.CFrame * swayCF * base * bobCF * recoilCF * reloadCF
	gun:PivotTo(gunCF)
	camera.FieldOfView = CFG.HipFov + (CFG.AimFov - CFG.HipFov) * state.aimT
	local camCF = camera.CFrame
	placeArm(rArm, rHand, handle.CFrame * CFrame.new(0, -0.05, 0.05) * CFrame.Angles(math.rad(-10), 0, 0), camCF:PointToWorldSpace(Vector3.new(0.85, -2.4, -0.4)))
	placeArm(lArm, lHand, leftGrip.WorldCFrame, camCF:PointToWorldSpace(Vector3.new(-0.85, -2.5, -0.5)))
	dot.Visible = state.aimT < 0.5
end)

local function equip(on)
	state.equipped = on
	gui.Enabled = on
	vm.Parent = on and camera or nil
	if not on then
		state.firing = false
		state.aiming = false
		camera.FieldOfView = CFG.HipFov
	end
	refreshAmmo()
end

local function hookTool(tool)
	if tool:IsA("Tool") and tool.Name == "AKM" then
		tool.Equipped:Connect(function() equip(true) end)
		tool.Unequipped:Connect(function() equip(false) end)
	end
end
local function hookChar(char)
	state.ammo, state.reserve, state.reloading = CFG.Mag, CFG.Reserve, false
	char.ChildAdded:Connect(hookTool)
	for _, c in ipairs(char:GetChildren()) do hookTool(c) end
	if char:FindFirstChild("AKM") then equip(true) end
end
player.CharacterAdded:Connect(hookChar)
if player.Character then hookChar(player.Character) end
player.CameraMode = Enum.CameraMode.LockFirstPerson
local bp = player:WaitForChild("Backpack")
bp.ChildAdded:Connect(function() end)
