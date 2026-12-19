-- TEMP preview: TurboFusion Remington 870 viewmodel motion (Phantom Forces style), tool "TF 870". Not for release.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local CF, ANG, RAD = CFrame.new, CFrame.Angles, math.rad
local ARM_C0 = { CF(-1.5, 0, 0) * ANG(RAD(90), 0, 0), CF(1.5, 0, 0) * ANG(RAD(90), 0, 0) }
local GRIP_C0 = CF(0, -1, 0, 1, 0, -0, 0, 0, 1, 0, -1, -0)
local IDLE = {
	L = CF(-0.9, 2, -1.6) * ANG(RAD(-26), 0, RAD(-30)),
	R = CF(0, 0.1, -0.3) * ANG(0, 0, RAD(25)),
	G = ANG(0, RAD(25), 0),
}
local SFX = { ShellIn = "rbxassetid://115301073608375", PumpBack = "rbxassetid://92722797422899", PumpFwd = "rbxassetid://85197641273374", Shot = "rbxassetid://79686886534175" }
local function sfx(id, vol)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol or 0.9
	s.Parent = SoundService
	s:Play()
	game:GetService("Debris"):AddItem(s, 3)
end

local model = Instance.new("Model")
model.Name = "TFView"
local gunSrc = RS:WaitForChild("TFPreviewGun")
local gun = gunSrc:Clone()
local handle = gun:WaitForChild("Handle")
local offsets = {}
for _, p in ipairs(gun:GetDescendants()) do
	if p:IsA("BasePart") then
		offsets[p] = handle.CFrame:ToObjectSpace(p.CFrame)
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
	end
end
gun.Parent = model
local function arm(name)
	local a = Instance.new("Part")
	a.Name = name
	a.Size = Vector3.new(1, 2, 1)
	a.Color = Color3.fromRGB(234, 184, 146)
	a.Material = Enum.Material.SmoothPlastic
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.CastShadow = false
	a.Parent = model
	return a
end
local LArm, RArm = arm("LArm"), arm("RArm")

local J = { L = { cur = IDLE.L }, R = { cur = IDLE.R }, G = { cur = IDLE.G } }
local function tween(j, target, dur)
	local s = J[j]
	s.from, s.to, s.t0, s.dur = s.cur, target, os.clock(), dur
end
local function step(dt)
	for _, s in pairs(J) do
		if s.to then
			local u = math.clamp((os.clock() - s.t0) / s.dur, 0, 1)
			s.cur = s.from:Lerp(s.to, math.sin(u * math.pi / 2))
			if u >= 1 then s.to = nil end
		end
	end
end

local equipped, busy = false, false
local function reload()
	if busy or not equipped then return end
	busy = true
	task.spawn(function()
		tween("L", CF(0.58, 1.63, -1.4) * ANG(RAD(90), 0, RAD(-60)), 0.2)
		tween("R", CF(0.3, 0.2, -0.51) * ANG(RAD(-12), 0, RAD(25)), 0.2)
		tween("G", ANG(0, RAD(20), RAD(10)), 0.1)
		task.wait(0.2)
		for _ = 1, 4 do
			tween("G", ANG(RAD(-10), RAD(20), RAD(10)), 0.2)
			tween("L", CF(0, 0.5, 0) * ANG(RAD(95), 0, RAD(-25)), 0.2)
			task.wait(0.25)
			tween("L", CF(0.55, 0.6, -2.4) * ANG(RAD(-20), RAD(20), RAD(-60)), 0.2)
			tween("R", CF(0.6, 0.2, -0.61) * ANG(RAD(-12), RAD(20), RAD(25)), 0.2)
			task.wait(0.2)
			tween("L", CF(0.58, 1.63, -1.4) * ANG(RAD(-22), RAD(20), RAD(-60)), 0.15)
			tween("R", CF(0.6, 0.2, -0.61) * ANG(RAD(-15), RAD(20), RAD(25)), 0.2)
			sfx(SFX.ShellIn, 0.85)
			task.wait(0.2)
		end
		tween("L", CF(0.2, 1.9, -0.45) * ANG(RAD(-23), 0.1, RAD(-40)), 0.1)
		task.wait(0.4)
		tween("L", CF(-0.2, 1.7, -0.45) * ANG(RAD(-23), 0.1, RAD(-40)), 0.1)
		sfx(SFX.PumpBack)
		task.wait(0.3)
		tween("L", CF(0.2, 1.9, -0.45) * ANG(RAD(-23), 0.1, RAD(-40)), 0.1)
		sfx(SFX.PumpFwd)
		task.wait(0.3)
		tween("L", IDLE.L, 0.3)
		tween("R", IDLE.R, 0.3)
		tween("G", IDLE.G, 0.3)
		task.wait(0.3)
		busy = false
		task.wait(1.2)
		if equipped then reload() end
	end)
end

RunService:BindToRenderStep("TFPreview", Enum.RenderPriority.Camera.Value + 2, function(dt)
	if not equipped then
		model.Parent = nil
		return
	end
	model.Parent = camera
	step(dt)
	local H = camera.CFrame * CF(0, 0, -0.5) * CF(0, -1, 0)
	local l = H * ARM_C0[1] * J.L.cur:Inverse()
	local r = H * ARM_C0[2] * J.R.cur:Inverse()
	LArm.CFrame = l
	RArm.CFrame = r
	local h = r * GRIP_C0 * J.G.cur:Inverse()
	for p, o in pairs(offsets) do
		p.CFrame = h * o
	end
end)

local function hook(tool)
	if tool:IsA("Tool") and tool.Name == "TF 870" then
		tool.Equipped:Connect(function()
			equipped = true
			player:SetAttribute("Holding", true)
			player:SetAttribute("GunName", "TF 870")
			player:SetAttribute("Ammo", 2)
			player:SetAttribute("AmmoReserve", 500)
			player:SetAttribute("AmmoMax", 6)
			task.delay(1, reload)
		end)
		tool.Unequipped:Connect(function()
			equipped = false
			busy = false
			player:SetAttribute("Holding", nil)
		end)
	end
end
local function hookChar(c)
	c.ChildAdded:Connect(hook)
	for _, t in ipairs(c:GetChildren()) do hook(t) end
end
player.CharacterAdded:Connect(hookChar)
if player.Character then hookChar(player.Character) end
task.spawn(function()
	local hud = player:WaitForChild("PlayerGui"):WaitForChild("HitHUD", 30)
	if hud then
		hud:WaitForChild("ReloadPressed").Event:Connect(reload)
		hud:WaitForChild("FireDown").Event:Connect(function()
			if equipped and not busy then sfx(SFX.Shot, 1.4) end
		end)
	end
end)
UIS.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.R then reload() end
end)
