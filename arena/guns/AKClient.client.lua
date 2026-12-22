local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remote = ReplicatedStorage:WaitForChild("GunRemote")
local Motion = require(ReplicatedStorage:WaitForChild("GunMotion")) -- springs, hand paths, breathing, sway, arms
local Fx = require(ReplicatedStorage:WaitForChild("GunFx")) -- flash, smoke, shells, bullet marks
local Cross = require(ReplicatedStorage:WaitForChild("Crosshair"))

local CFG = {
	RPM = 600,
	Mag = 30,
	Reserve = 500,
	Spread = 0.6,
	SpreadPerShot = 0.35,
	SpreadMax = 3.5,
	SpreadMove = 0.7,
	SpreadAir = 3,
	SpreadRecover = 5,
	Range = 1000,
	Fov = 80,
	Skin = Color3.fromRGB(234, 184, 146),
	Sounds = { Shot = { "rbxassetid://92548218332516", 1.5 }, Tail = { "rbxassetid://128307833126881", 0.15 }, MagOut = { "rbxassetid://79353004725229", 0.8 }, MagIn = { "rbxassetid://89348317732309", 0.9 } },
}

local S = { cam = Motion.vec(), vk = Motion.vec(), vkApplied = nil, shake = CFrame.new(), bob = 0, bobA = 0, equipped = false, firing = false, reloading = false, ammo = CFG.Mag, reserve = CFG.Reserve, lastShot = 0, heat = 0, smokeAlive = 0, blow = nil, reloadStart = 0, tailToken = 0, played = {}, burst = 0, lastBurst = 0, drift = 0, holsterAt = nil, drawAt = -10, boltAt = -1 }

local vm = ReplicatedStorage:WaitForChild("AKM_Viewmodel"):Clone()
vm.Name = "ViewModel"
for _, d in ipairs(vm:GetDescendants()) do
	if d:IsA("AnimationController") or d.Name == "ReviewLight" then d:Destroy() end
end
local saves = vm:FindFirstChild("AnimSaves")
if saves then saves.Parent = nil end
local root = vm:WaitForChild("HumanoidRootPart")
local handle = vm:WaitForChild("Gun")
local muzzle = handle:WaitForChild("Muzzle")
local motors = { Gun = root:WaitForChild("Gun"), Mag = handle:WaitForChild("Mag"), LeftArm = handle:WaitForChild("LeftArm"), RightArm = handle:WaitForChild("RightArm") }
root.Anchored = true

local fx = Fx.new("AKM", muzzle)
local PORT = CFrame.new(0.043, 0.258, -0.462) -- the real ejection port on this model (gun space)

local sounds = {}
for name, d in pairs(CFG.Sounds) do
	local s = Instance.new("Sound")
	s.Name = "AK_" .. name
	s.SoundId = d[1]
	s.Volume = d[2]
	s.SoundGroup = Fx.Sounds
	s.Parent = SoundService
	sounds[name] = s
end
local SFX = {
	DryPistol = "rbxassetid://112461196875781",
	DryRifle = "rbxassetid://79215911493437",
	AKMagOut = "rbxassetid://79353004725229",
	AKMagIn = "rbxassetid://89348317732309",
	PistolMagOut = "rbxassetid://124552343108788",
	PistolMagIn = "rbxassetid://116536605285934",
	SlideRelease = "rbxassetid://127004958396188",
	MagFloor = "rbxassetid://83449917197051",
	ShellFloor = "rbxassetid://72854491055619",
	BoltPull = "rbxassetid://125672379880361",
	BoltRelease = "rbxassetid://83017477788592",
}
local function sfx(id, parent, vol, pitch)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol or 0.5
	s.PlaybackSpeed = pitch or 1
	s.RollOffMinDistance = 3
	s.RollOffMaxDistance = 45
	s.SoundGroup = Fx.Sounds
	s.Parent = parent or SoundService
	s:Play()
	Debris:AddItem(s, 3)
end
local function landSound(part, id, vol)
	local done = false
	part.CanTouch = true
	part.Touched:Connect(function(hit)
		if done or not part.Parent then return end
		local ch = player.Character
		if ch and hit:IsDescendantOf(ch) then return end
		if hit.Name == "Casing" then return end
		done = true
		sfx(id, part, vol, 0.92 + math.random() * 0.16)
	end)
end
S.bloom, S.clickAt = 0, 0
local dry = Instance.new("Sound")
dry.SoundId = SFX.DryRifle
dry.Volume = 0.6
dry.SoundGroup = Fx.Sounds
dry.Parent = SoundService
local function dryClick()
	if os.clock() - S.clickAt < 0.25 then return end
	S.clickAt = os.clock()
	dry.PlaybackSpeed = 0.95 + math.random() * 0.1
	dry.TimePosition = 0
	dry:Play()
end


local magVis = motors.Mag.Part1
local function bareMag() -- a magazine without the joints that hold it in the gun
	local m = magVis:Clone()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("JointInstance") or d:IsA("Constraint") or d:IsA("Attachment") then d:Destroy() end
	end
	return m
end
-- the new magazine is already in the hand while the old one still sits in the gun, so there are two
local newMag, newJoint = bareMag(), Instance.new("Motor6D")
newMag.Name, newMag.LocalTransparencyModifier, newMag.Parent = "NewMag", 1, vm
newJoint.Name, newJoint.Part0, newJoint.Part1, newJoint.C0, newJoint.Parent = "NewMag", handle, newMag, motors.Mag.C0, handle
local function showNewMag(on)
	newMag.LocalTransparencyModifier = on and 0 or 1
end
local function dropMag() -- the old magazine, hit by the new one: it flies off forward and tumbles
	local m = bareMag()
	m.Anchored = false
	m.CanCollide = true
	m.CanQuery = false
	m.CanTouch = true
	m.Massless = false
	m.LocalTransparencyModifier = 0
	m.CFrame = magVis.CFrame
	pcall(function()
		m.CollisionGroup = "GunDebris"
	end)
	m.Parent = workspace
	landSound(m, SFX.MagFloor, 0.7)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local cam = camera.CFrame
	local fling = cam.LookVector * (7.6 + math.random() * 1.2) - cam.RightVector * (0.9 + math.random() * 0.8) + Vector3.new(0, 4.7 + math.random() * 0.6, 0)
	Motion.fall(m, (root and root.AssemblyLinearVelocity or Vector3.zero) + fling, cam.RightVector * (8 + math.random() * 4) + cam.LookVector * (14 + math.random() * 5) + cam.UpVector * (math.random() * 4), 40) -- light at first, so the eye can follow it
	task.delay(5, function()
		if m.Parent then
			TweenService:Create(m, TweenInfo.new(0.8, Enum.EasingStyle.Sine), { Transparency = 1 }):Play()
			task.delay(0.85, function() m:Destroy() end)
		end
	end)
end

local TAIL_VOLUME = sounds.Tail and sounds.Tail.Volume or 0
local function play(name, pitch)
	local s = sounds[name]
	if not s then return end
	if name == "Shot" then
		Fx.bang(s, pitch or 1)
	else
		if name == "Tail" then s.Volume = Fx.echo(TAIL_VOLUME) end
		s.PlaybackSpeed = pitch or 1
		s.TimePosition = 0
		s:Play()
	end
end

local GUN_NAME = "AKM"
local function refreshAmmo()
	if not S.equipped then
		if player:GetAttribute("GunName") == GUN_NAME then
			player:SetAttribute("GunName", nil)
		end
		return
	end
	player:SetAttribute("GunName", GUN_NAME)
	player:SetAttribute("Ammo", S.ammo)
	player:SetAttribute("AmmoReserve", S.reserve)
	player:SetAttribute("AmmoMax", CFG.Mag)
end

local HOLD = CFrame.new(-0.2425,0.0635,0.0678,0.9988,-0.0328,-0.0366,0.0346,0.9983,0.0475,0.0350,-0.0487,0.9982)
local ARM_SCALE = 0.702
local LARM_SCALE = 0.50
local lArm, rArm = motors.LeftArm.Part1, motors.RightArm.Part1
local RLEN = rArm.Size.Y
lArm.Size *= LARM_SCALE
rArm.Size *= ARM_SCALE
for _, a in ipairs({ lArm, rArm }) do
	a.Color = CFG.Skin
	a.Material = Enum.Material.SmoothPlastic
	local m = a:FindFirstChildOfClass("SpecialMesh") or Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.FileMesh
	m.MeshId = "rbxasset://fonts/leftarm.mesh"
	m.Scale = a.Size * Vector3.new(1, 0.5, 1)
	m.Parent = a
end

-- ===== rig facts. gun space = inside the invisible "Gun" part, view space = in front of the camera =====
local V3, ZERO, deg = Vector3.new, Vector3.zero, Motion.deg
local GC0, GC0_INV = motors.Gun.C0, motors.Gun.C0:Inverse()
local MC0, MC0_INV = motors.Mag.C0, motors.Mag.C0:Inverse()
local LC0_INV, RC0_INV = motors.LeftArm.C0:Inverse(), motors.RightArm.C0:Inverse()
local PIVOT = V3(0.45, -0.70, -0.65) -- the gun turns around this point (grip / shoulder)
local ROLLP = V3(0.29, -0.54, -0.36)
-- the hold the user picked on 2026-12-22: a little further out, turned so the left side shows, forearm from the lower left
local TILT = CFrame.new(PIVOT) * CFrame.Angles(math.rad(2), math.rad(2), 0) * CFrame.new(-0.42, 0.72, 0.5) * CFrame.new(ROLLP) * CFrame.Angles(math.rad(-1), math.rad(-5), 0) * CFrame.Angles(0, 0, math.rad(-5)) * CFrame.new(-ROLLP)
local L_HALF, R_HALF = lArm.Size.Y / 2 - 0.07, rArm.Size.Y / 2
local L_ARM = CFrame.new(-0.1916, -0.4165, -0.6440, 0.9288, 0.2885, 0.2324, -0.3586, 0.5424, 0.7598, 0.0931, -0.7890, 0.6072) -- left arm on the handguard (gun space)
local L_SHOULDER = V3(-0.90, -1.60, -0.30)
do -- same hand, but the arm points at that shoulder
	local g = TILT * HOLD * GC0
	local hand = g * (L_ARM * V3(0, L_HALF, 0))
	local dir = (hand - L_SHOULDER).Unit
	local x = g:VectorToWorldSpace(L_ARM.RightVector)
	x = (x - dir * x:Dot(dir)).Unit
	L_ARM = g:Inverse() * CFrame.fromMatrix(hand - dir * L_HALF, x, dir)
end
local R_ARM = motors.RightArm.C0 * CFrame.new(0, (RLEN - rArm.Size.Y) / 2, 0)
local L_HAND, R_HAND = L_ARM * V3(0, L_HALF, 0), R_ARM * V3(0, R_HALF, 0)
local GUN_REST = TILT * HOLD * GC0 -- the gun at the hold (view space)
local L_REST, R_REST = GUN_REST * L_ARM, GUN_REST * R_ARM
local R_SHOULDER = R_REST * V3(0, -R_HALF, 0)
local L_LOW = V3(-0.24, -1.45, -0.95) -- left hand below the picture (view space)
local boltWeld = vm:WaitForChild("P5"):FindFirstChildOfClass("Weld") -- bolt carrier with the charging handle
local BOLT_C0 = boltWeld.C0
local BOLT_BACK = 0.3

-- ===== magazine change =====
-- One person, two hands: the left hand always moves first, the gun answers a moment later, every touch pushes the gun a little,
-- and while the left hand is away the right arm alone holds a heavy rifle (it sinks and wanders).
local RELOAD = { length = 2.300, refill = 1.610, magOut = 0.590, magIn = 1.590 }
-- Every key below was read frame by frame from the clip the user picked (2026-12-22), 1.15 of this clock = one real second:
-- the new magazine comes up, touches the old one, waits, knocks it out, swings far left, hooks in at the front lug, the hand winds up, waits, slams it in, stays, leaves
local NEW_MAG, TAP, KNOCK, HOOK, LEAVE = 0.230, 0.345, 0.613, 1.150, 1.800
local HOLD_NEW = V3(0.060, -0.400, -0.700) -- left hand on the magazine (gun space): from the front, so the magazine is never covered
local LUG = V3(0, 0.10, -0.50) - MC0.Position -- front lug: hooked in there the magazine can only turn around it
local function turned(v) -- degrees around the axis v
	local a = v.Magnitude
	return a > 1e-3 and CFrame.fromAxisAngle(v / a, math.rad(a)) or CFrame.identity
end
local function hooked(tilt) -- how far its middle is from its place in the gun while it hangs on the lug, bottom swung forward by tilt degrees
	return LUG - CFrame.Angles(math.rad(tilt), 0, 0) * LUG
end
local PATH = {}
do
	-- the left hand lets go and drops out of the picture
	PATH.reach = Motion.path({
		{ 0, L_HAND }, { 0.040, L_HAND + V3(-0.030, -0.030, 0.040) }, { 0.085, V3(-0.190, -0.420, -0.880) }, { 0.130, V3(-0.300, -0.900, -0.620) }, { NEW_MAG, CFrame.new(MC0.Position + V3(0.075, -0.326, 0.303)) * turned(V3(23.7, 76.9, -42.9)) * MC0.Rotation * (MC0_INV * (HOLD_NEW + V3(-0.100, 0.225, 0.100))), "rest" },
	})
	-- the NEW magazine: way from its place in the gun, and how it is turned (degrees around an axis)
	PATH.magP = Motion.path({
		{ 0.230, V3(0.075, -0.326, 0.303), "rest" }, { 0.255, V3(0.008, -0.147, 0.274) }, { 0.281, V3(-0.024, -0.066, 0.260) }, { 0.307, V3(-0.040, -0.027, 0.252) }, { 0.345, V3(-0.059, 0.012, 0.241) }, { 0.422, V3(-0.062, 0.021, 0.229) }, { 0.517, V3(-0.060, 0.014, 0.210) },
		{ 0.575, V3(-0.062, 0.038, 0.206) }, { 0.595, V3(-0.054, -0.007, 0.089) }, { 0.613, V3(-0.041, -0.071, -0.012) }, { 0.632, V3(-0.069, -0.151, -0.133) }, { 0.652, V3(-0.096, -0.226, -0.246) }, { 0.670, V3(-0.193, -0.235, -0.367) }, { 0.690, V3(-0.285, -0.272, -0.456) },
		{ 0.728, V3(-0.385, -0.412, -0.609) }, { 0.767, V3(-0.452, -0.639, -0.716) }, { 0.805, V3(-0.491, -0.791, -0.799) }, { 0.882, V3(-0.434, -0.900, -0.786) }, { 0.958, V3(-0.291, -0.724, -0.788) }, { 0.997, V3(-0.199, -0.625, -0.740) }, { 1.035, V3(-0.112, -0.475, -0.614) },
		{ 1.073, V3(-0.013, -0.299, -0.473) }, { 1.112, V3(-0.017, -0.160, -0.277) }, { 1.150, hooked(24), "hit" }, { 1.227, hooked(25) }, { 1.303, hooked(35) }, { 1.380, hooked(43) }, { 1.483, hooked(42), "rest" },
		{ 1.515, hooked(38) }, { 1.533, hooked(28) }, { 1.552, hooked(16) }, { 1.572, hooked(6) }, { 1.590, ZERO, "hit" },
	})
	PATH.magV = Motion.path({
		{ 0.230, V3(23.7, 76.9, -42.9) }, { 0.255, V3(23.7, 76.9, -42.9) }, { 0.281, V3(23.7, 76.9, -42.9) }, { 0.307, V3(23.7, 76.9, -42.9) }, { 0.345, V3(23.7, 76.9, -42.9) }, { 0.422, V3(22.5, 73.7, -41.5) }, { 0.517, V3(22.5, 69.1, -39.5) },
		{ 0.575, V3(21.5, 60.2, -45.2) }, { 0.595, V3(15.1, 54.4, -50.9) }, { 0.613, V3(10.8, 45.6, -53.8) }, { 0.632, V3(4.2, 38.6, -52.8) }, { 0.652, V3(-1.8, 32.3, -47.2) }, { 0.670, V3(-5.9, 34.1, -38.5) }, { 0.690, V3(-11.8, 38.4, -32.4) },
		{ 0.728, V3(-23.6, 43.0, -23.2) }, { 0.767, V3(-34.2, 45.7, -9.6) }, { 0.805, V3(-41.0, 49.1, -4.1) }, { 0.882, V3(-55.7, 54.0, -19.5) }, { 0.958, V3(-37.0, 47.2, -31.3) }, { 0.997, V3(-21.3, 44.4, -21.7) }, { 1.035, V3(-6.5, 37.8, -13.6) },
		{ 1.073, V3(6.6, 27.4, -8.3) }, { 1.112, V3(14.3, 17.6, -1.9) }, { 1.150, V3(24, 0, 0), "hit" }, { 1.227, V3(25, 0, 0) }, { 1.303, V3(35, 0, 0) }, { 1.380, V3(43, 0, 0) }, { 1.483, V3(42, 0, 0), "rest" },
		{ 1.515, V3(38, 0, 0) }, { 1.533, V3(28, 0, 0) }, { 1.552, V3(16, 0, 0) }, { 1.572, V3(6, 0, 0) }, { 1.590, ZERO, "hit" },
	})
	PATH.slip = Motion.path({ { NEW_MAG, V3(-0.100, 0.225, 0.100) }, { 0.565, V3(-0.100, 0.225, 0.100), "rest" }, { 0.690, ZERO, "rest" } }) -- he holds it higher until it is out
	-- the OLD magazine: gives a little under the push, then its bottom is thrown up over the front lug
	PATH.oldR = Motion.path({ { TAP, 0 }, { 0.400, 1.2 }, { 0.540, 2.4 }, { 0.575, 4 }, { 0.595, 15 }, { KNOCK, 38 } })
	-- after the click: palm stays on it, then back to the handguard
	PATH.back = Motion.path({
		{ 1.590, HOLD_NEW }, { 1.630, HOLD_NEW + V3(0, 0.012, 0.010) }, { 1.700, HOLD_NEW + V3(0, -0.010, -0.002) }, { LEAVE, HOLD_NEW + V3(0, -0.002, 0), "rest" },
		{ 1.845, V3(-0.060, -0.370, -0.860) }, { 1.890, V3(-0.170, -0.240, -0.970) }, { 1.935, V3(-0.150, -0.120, -1.060) }, { 1.978, L_HAND, "hit" },
	})
	-- the gun: move (view axes) and turn (degrees around the grip)
	PATH.gunP = Motion.path({
		{ 0.000, V3(0.000, 0.000, 0.000) }, { 0.057, V3(-0.021, -0.001, 0.037) }, { 0.115, V3(-0.147, 0.087, 0.136) }, { 0.172, V3(-0.254, 0.135, 0.282) }, { 0.230, V3(-0.266, 0.131, 0.245) }, { 0.307, V3(-0.254, 0.120, 0.231) }, { 0.422, V3(-0.255, 0.120, 0.236) },
		{ 0.517, V3(-0.272, 0.135, 0.252) }, { 0.575, V3(-0.275, 0.136, 0.256) }, { 0.621, V3(-0.268, 0.142, 0.237) }, { 0.690, V3(-0.261, 0.142, 0.254) }, { 0.767, V3(-0.254, 0.151, 0.251) }, { 0.843, V3(-0.244, 0.114, 0.230) }, { 0.920, V3(-0.239, 0.120, 0.270) },
		{ 0.997, V3(-0.241, 0.106, 0.223) }, { 1.073, V3(-0.250, 0.096, 0.195) }, { 1.150, V3(-0.257, 0.101, 0.212) }, { 1.227, V3(-0.247, 0.096, 0.199) }, { 1.303, V3(-0.237, 0.090, 0.132) }, { 1.380, V3(-0.244, 0.100, 0.150) }, { 1.475, V3(-0.249, 0.107, 0.197) },
		{ 1.529, V3(-0.232, 0.092, 0.176) }, { 1.572, V3(-0.191, 0.087, 0.170) }, { 1.633, V3(-0.222, 0.103, 0.164) }, { 1.725, V3(-0.230, 0.120, 0.204) }, { 1.800, V3(-0.227, 0.109, 0.223) }, { 1.851, V3(-0.221, 0.111, 0.211) }, { 1.897, V3(-0.134, 0.064, 0.104) },
		{ 1.955, V3(-0.020, 0.013, -0.060) }, { 2.024, V3(-0.005, 0.005, -0.070) }, { 2.104, V3(-0.001, -0.019, -0.003) }, { 2.185, V3(0.002, -0.007, 0.011) }, { 2.300, V3(0.000, 0.000, 0.000) },
	})
	PATH.gunR = Motion.path({
		{ 0.000, V3(0.0, 0.0, 0.0) }, { 0.057, V3(-0.5, -0.3, -1.3) }, { 0.115, V3(6.9, -1.8, -9.7) }, { 0.172, V3(7.6, -2.7, -14.8) }, { 0.230, V3(12.4, -3.9, -19.5) }, { 0.307, V3(11.9, -3.4, -19.3) }, { 0.422, V3(12.2, -3.2, -19.3) },
		{ 0.517, V3(12.3, -5.7, -17.6) }, { 0.575, V3(12.3, -5.8, -17.4) }, { 0.621, V3(14.0, -7.1, -16.3) }, { 0.690, V3(14.6, -6.1, -16.8) }, { 0.767, V3(15.3, -6.2, -16.3) }, { 0.843, V3(14.7, -4.7, -15.1) }, { 0.920, V3(9.9, -2.8, -13.9) },
		{ 0.997, V3(13.0, -1.5, -19.6) }, { 1.073, V3(12.6, -0.1, -25.6) }, { 1.150, V3(14.2, -0.7, -23.7) }, { 1.227, V3(16.6, -0.2, -22.7) }, { 1.303, V3(17.8, -0.1, -28.5) }, { 1.380, V3(16.8, -0.7, -23.7) }, { 1.475, V3(15.3, -1.1, -18.4) },
		{ 1.529, V3(15.6, -1.5, -15.7) }, { 1.572, V3(14.4, 3.0, -15.9) }, { 1.633, V3(16.6, -1.8, -17.9) }, { 1.725, V3(14.6, -0.6, -13.7) }, { 1.800, V3(14.9, -1.9, -7.6) }, { 1.851, V3(14.6, -0.9, -4.4) }, { 1.897, V3(8.9, -0.8, 2.3) },
		{ 1.955, V3(1.8, 0.2, -3.1) }, { 2.024, V3(0.3, 0.5, -0.8) }, { 2.104, V3(-1.1, -0.8, 2.3) }, { 2.185, V3(-0.4, 0.0, 0.3) }, { 2.300, V3(0.0, 0.0, 0.0) },
	})
	-- the head: leans in at once, follows the pull, dips with the push (degrees: pitch, yaw, roll)
	PATH.head = Motion.path({
		{ 0, ZERO }, { 0.08, V3(-0.40, 0, -1.10) }, { 0.20, V3(-0.35, 0, -0.90) }, { TAP, V3(-0.70, 0, -1.10) }, { 0.57, V3(-0.95, 0, -1.30) }, { 0.66, V3(-0.35, 0, -0.60) }, { 0.82, V3(-0.50, 0, -0.45) }, { 1.02, V3(-0.70, 0, -0.60) },
		{ HOOK, V3(-0.60, 0, -0.95) }, { 1.36, V3(-1.05, 0, -1.10) }, { 1.50, V3(-1.15, 0, -1.00) }, { 1.65, V3(-0.45, 0, -0.85) }, { 1.80, V3(-0.50, 0, -0.78) }, { 1.94, V3(-0.30, 0, -0.10) }, { 2.10, V3(0.16, 0, 0.30) }, { 2.30, ZERO },
	})
	PATH.touch = Motion.path({ { 0, 1 }, { 0.05, 0.8 }, { 0.12, 0, "rest" }, { 0.24, 0, "rest" }, { TAP, 1, "rest" }, { 0.58, 1, "rest" }, { 0.65, 0.3 }, { 0.75, 0.1 }, { 1.00, 0.2 }, { 1.10, 0.8 }, { HOOK, 1, "rest" }, { LEAVE, 1, "rest" }, { 1.89, 0.5 }, { 1.978, 1, "rest" } }) -- 1 = the left hand rides on the gun, 0 = it belongs to the body
	PATH.help = Motion.path({ { 0, 1 }, { 0.09, 0.1 }, { 0.16, 0, "rest" }, { 0.30, 0, "rest" }, { 0.42, 0.3 }, { 0.58, 0.35 }, { 0.65, 0, "rest" }, { 1.06, 0, "rest" }, { 1.22, 0.45 }, { 1.48, 0.35 }, { 1.60, 0.85 }, { LEAVE, 0.5 }, { 1.88, 0.2 }, { 1.978, 1, "rest" } }) -- how much of the weight the left hand carries
	PATH.elbowL = Motion.path({ { 0.08, ZERO }, { 0.24, V3(0.550, -0.050, 0.450), "rest" }, { 0.58, V3(0.550, -0.050, 0.450), "rest" }, { 0.72, V3(-0.16, 0.14, 0) }, { 0.98, V3(-0.30, 0.36, 0) }, { HOOK, V3(-0.38, 0.50, 0) }, { 1.50, V3(-0.38, 0.50, 0) }, { 1.65, V3(-0.24, 0.28, 0) }, { LEAVE, V3(-0.18, 0.18, 0) }, { 1.978, ZERO, "rest" } }) -- the elbow goes out to the left while he feeds it in
end
local DRAW_T, HOLSTER_T, FIST_LEAD = 0.5, 0.24, 0.07
local draw = Motion.draw(V3(0.1, -0.72, 0.22), deg(-44, 10, -20))
local function drawing()
	return S.holsterAt ~= nil or os.clock() - (S.drawAt or -10) < DRAW_T * 0.8
end
-- the body behind the gun: breathing, lag, inertia / recoil / knocks from hands and magazines
local life = Motion.life({ seed = 3 })
local kick = Motion.kick({ posHz = 5.2, posZ = 0.75, rotHz = 5.6, rotZ = 0.30, armHz = 2.7, armZ = 0.68 }) -- the push lands after 2 frames, the muzzle is up after 4, both sink back at their own pace
local knock = Motion.kick({ posHz = 6.0, posZ = 0.42, rotHz = 5.4, rotZ = 0.42 })
local head = Motion.head() -- the camera leans with the work and feels the knocks
local wall = Motion.wall({ pivot = PIVOT, front = V3(0.24, -0.37, -2.23), pos = V3(0.12, -0.50, 0.72), rot = deg(56, 14, -22), level = V3(0.02, -0.12, 1.05), workPos = V3(0.08, -0.08, 0.38), workRot = deg(21, 44, -10) })
local gunP, gunR, elbowP = Motion.vec(), Motion.vec(), Motion.vec()
local clip = Motion.clip() -- first draw
local handover, magover = Motion.blend(3.6), Motion.blend(4.5)
local function dropClip(fast) -- something more important happens: the gun comes back to the hold, the hand to the gun
	if clip.def then
		if clip.def.hand then handover:cut() end
		clip:stop()
		S.rush = fast and os.clock() + 0.25 or 0
	end
end
local function wob(a) -- small random turn in degrees, so no two are the same
	return (math.random() - 0.5) * 2 * a
end
local function holsterDone()
	S.holsterAt = nil
	S.poseT = nil
	local ch = player.Character
	if not (ch and ch:FindFirstChildOfClass("Tool")) then
		player:SetAttribute("Holding", nil)
	end
end
local function reload()
	if S.reloading or S.ammo >= CFG.Mag or S.reserve <= 0 or not S.equipped or drawing() then return end
	if S.ammo > 0 and math.min(CFG.Mag, S.reserve) <= S.ammo - 1 then return end
	dropClip()
	S.chambered = S.ammo > 0
	S.empty = S.ammo <= 0
	S.poseEmpty, S.poseT, S.reloadT = S.empty, nil, 0
	S.vary = V3(wob(1.3), wob(1.1), wob(2.0)) -- nobody holds it the same way twice
	S.reloading = true
	S.firing = false
	S.reloadStart = os.clock()
	S.played = {}
	S.knocked = false
	refreshAmmo()
end

local function hookHUD()
	local hud = player:WaitForChild("PlayerGui"):WaitForChild("HitHUD", 60)
	if not hud then return end
	hud:WaitForChild("FireDown").Event:Connect(function()
		if S.equipped then S.firing, S.tap = true, true end
	end)
	hud:WaitForChild("FireUp").Event:Connect(function()
		S.firing = false
	end)
	hud:WaitForChild("ReloadPressed").Event:Connect(function()
		if S.equipped then reload() end
	end)
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function scheduleTail()
	S.tailToken += 1
	local my = S.tailToken
	task.delay(60 / CFG.RPM + 0.03, function()
		if my == S.tailToken and not S.firing then
			play("Tail", 0.97 + math.random() * 0.06)
		end
	end)
end

local function spreadNow(hum) -- degrees, from one side of the spread to the other
	local moving = hum and hum.MoveDirection.Magnitude > 0.1
	local air = hum and hum.FloorMaterial == Enum.Material.Air
	return CFG.Spread + S.bloom + (moving and CFG.SpreadMove or 0) + (air and CFG.SpreadAir or 0)
end
local function shoot()
	S.ammo -= 1
	S.lastShot = os.clock()
	refreshAmmo()
	remote:FireServer("shot")
	local char = player.Character
	params.FilterDescendantsInstances = { char, vm }
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local spread = math.rad(spreadNow(hum))
	S.bloom = math.min(S.bloom + CFG.SpreadPerShot, CFG.SpreadMax)
	local cf = camera.CFrame * S.shake * CFrame.Angles((math.random() - 0.5) * spread, (math.random() - 0.5) * spread, 0)
	local dir = cf.LookVector * CFG.Range
	local hit = workspace:Raycast(cf.Position, dir, params)
	local endPos = hit and hit.Position or (cf.Position + dir)
	if hit then
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		local hum = model and model:FindFirstChildOfClass("Humanoid")
		if hum then
			remote:FireServer("hit", model, hit.Instance.Name == "Head" or hit.Instance.Name == "HeadHitbox", cf.Position, endPos, hit.Instance, hit.Normal)
			if hum.Health > 0 then
				Fx.blood(hit.Position, cf.LookVector, hit.Instance.Name == "Head", model)
			end
		else
			Fx.hit(hit)
		end
	end
	play("Shot", 0.96 + math.random() * 0.08)
	fx:shot()
	S.burst = (os.clock() - S.lastBurst < 0.16) and math.min(S.burst + 1, 12) or 0
	S.lastBurst = os.clock()
	local first = S.burst == 0 and 1.25 or 1
	S.drift = math.clamp(S.drift + (math.random() - 0.45) * 0.5, -1, 1)
	S.boltAt = os.clock()
	-- the stock slams into the shoulder; the muzzle jumps a little, pulls to the right and never lands on the same spot twice
	local size = (S.burst == 0 and 1.2 or 1) * (0.82 + 0.36 * math.random())
	local side = math.clamp(S.drift * 0.5 + (math.random() - 0.42) * 1.1, -1, 1)
	kick:hit(V3(wob(0.002), 0.004, 0.102 * size), V3(0.046 * size, -0.020 * side, 0), V3(-0.008 * side, 0.010, 0.042 * size), V3(0.044 * size, -0.024 * side, -0.044 * side))
	head:shot(0.30 * size, 0.10 * side, -0.34 * side)
	S.cam.v += Vector3.new(math.rad(24.5 * (S.burst == 0 and 1.11 or 1)), math.rad(wob(6.7)), 0)
	S.vk.v += Vector3.new(18 * first, S.drift * 6.75 + (math.random() - 0.5) * 5.4, 0)
	camera.CFrame *= CFrame.Angles(math.rad(0.26 + S.burst * 0.0135), math.rad(S.drift * 0.15 + (math.random() - 0.5) * 0.13), 0)
	scheduleTail()
end

UserInputService.InputBegan:Connect(function(i, gp)
	if not S.equipped then return end
	if i.UserInputType == Enum.UserInputType.MouseButton1 and not gp then S.firing, S.tap = true, true end
	if i.KeyCode == Enum.KeyCode.R and not gp then reload() end
end)
UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 then S.firing = false end
end)

local function bobAmp(v)
	if v <= 12 then
		return v / 12
	end
	return math.max(0.7, 1 - (v - 12) / 8 * 0.3)
end
local function stepRate(v)
	local st = v <= 6 and 1.4 * v / 6 or (v <= 12 and 1.4 + (v - 6) / 12 or 1.9 + (v - 12) * 0.1)
	return st * math.pi
end
local BOLT_AT = 1.900 -- empty gun: from here the hand goes from the new magazine straight to the bolt (BOLT times count from here)
local BOLT = { T = 1.050, pull = 0.335, release = 0.470, slam = 0.510 }
RELOAD.lengthEmpty = BOLT_AT + BOLT.T
-- TEMP tuner hooks (GunTuner): live hold + offsets on top of the baked reload. Remove with the GunTuner before release.
local TUNE = {
	hpos = Vector3.new(0.000, 0.000, 0.000), hrot = Vector3.new(0.000, 0.000, 0.000), -- whole gun on screen
	speed = 1.15,
}
TUNE.rl, TUNE.bolt = RELOAD, BOLT
TUNE.start = function()
	if S.ammo >= CFG.Mag then S.ammo = CFG.Mag - 1 end
	reload()
end
TUNE.trk = { gun = { }, gunR = { }, hand = { }, mag = { }, rhand = { } } -- BAKE: keys set in the tuner at a moment of the reload
local function offAt(track, t, len) -- TEMP tuner keys: smooth between keys, zero at the start and the end
	local pt, pv = 0, Vector3.zero
	for _, k in ipairs(track) do
		if t <= k[1] then
			local u = math.clamp((t - pt) / math.max(1e-4, k[1] - pt), 0, 1)
			return pv:Lerp(k[2], u * u * (3 - 2 * u))
		end
		pt, pv = k[1], k[2]
	end
	local u = math.clamp((t - pt) / math.max(1e-4, len - pt), 0, 1)
	return pv:Lerp(Vector3.zero, u * u * (3 - 2 * u))
end
TUNE.offAt = offAt
_G.AKTune = TUNE
local BOLT_EV = { -- what is heard and felt when the bolt is pulled
	{ BOLT_AT + BOLT.pull, function()
		sfx(SFX.BoltPull, nil, 0.8, 0.97 + math.random() * 0.06)
		head:hit(0.25, 0, -0.25)
	end },
	{ BOLT_AT + BOLT.release, function()
		sfx(SFX.BoltRelease, nil, 0.85, 0.97 + math.random() * 0.06)
	end },
	{ BOLT_AT + BOLT.slam, function()
		knock:hit(V3(0.002, -0.005, -0.024), deg(-1.4, wob(0.4), -1.7 + wob(0.5))) -- the carrier slams shut and throws the gun forward
		head:hit(-0.38, 0, 0.22)
		head:shot(-0.18, 0, 0.55)
	end },
}
local function reloadEvents(t)
	local function once(key, at)
		if t >= at and not S.played[key] then
			S.played[key] = true
			return true
		end
		return false
	end
	S.knocked = t >= KNOCK
	showNewMag(t >= NEW_MAG and not S.knocked)
	if once("tap", TAP) then -- steel on steel: the new magazine lands on the catch
		knock:hit(V3(0.003, 0.004, -0.008), deg(-0.9, 0.7 + wob(0.2), 0.8))
		head:hit(0.14, 0, 0.10)
	end
	if once("out", RELOAD.magOut) then
		play("MagOut", 0.97 + math.random() * 0.06)
		knock:hit(V3(0.002, 0.010, 0.014), deg(2.2, wob(0.4), -2.0 + wob(0.4))) -- the catch gives, the whole gun jumps with the flick
		head:hit(0.42, 0, -0.26)
	end
	if once("knock", KNOCK) then
		dropMag()
	end
	if once("hook", HOOK) then
		knock:hit(V3(0.002, 0.008, 0.009), deg(1.0, -0.5, 0.8))
		head:hit(0.12, 0, 0.08)
	end
	if once("in", RELOAD.magIn) then
		play("MagIn", 0.97 + math.random() * 0.06)
		knock:hit(V3(-0.006, -0.010, 0.014), deg(2.3 + wob(0.4), 0.6, 2.0 + wob(0.5))) -- the swing ends in the click: grip goes down and back, front up, springs back in 0.1 s
		head:hit(0.55, 0, -0.36)
		head:shot(0.10, 0, 0.22)
	end
	if once("refill", RELOAD.refill) then
		local take = math.min(CFG.Mag, S.reserve)
		S.ammo = (S.chambered and 1 or 0) + take
		S.reserve -= take
	end
	if once("home", S.empty and BOLT_AT + 0.89 or 1.978) then
		knock:hit(V3(0.002, 0.006, 0.002), deg(0.6, 0, 0.6)) -- palm lands on the handguard
		head:hit(0.12, 0, 0.08)
	end
	if S.empty then
		for i, e in ipairs(BOLT_EV) do
			if once(i, e[1]) then e[2]() end
		end
	end
end

local BOLT_P = handle:FindFirstChild("Bolt") and handle.Bolt.Position or V3(0.07, 0.145, -0.587)
do
	-- empty gun, from 1.86 on (same clock): the hand drops off the magazine, dives under the gun behind the magazine, hooks the
	-- charging handle on the far side, rips it back, lets it fly, and comes back the same way to the handguard
	local B = BOLT_AT
	local BP = BOLT_P + V3(0.170, -0.075, 0.070) -- hand block beside the gun, not inside it and never in front of the magazine
	PATH.bolt = Motion.path({
		{ LEAVE, HOLD_NEW + V3(0, -0.002, 0) }, { 1.93, V3(-0.105, -0.360, -0.430) }, { 2.02, V3(0.040, -0.520, -0.270) }, { 2.11, V3(0.230, -0.360, -0.330) }, { B + 0.31, BP, "hit" }, { B + BOLT.pull, BP + V3(0, 0.004, 0.006), "rest" },
		{ B + 0.455, BP + V3(0, 0.002, 0.225), "hit" }, { B + 0.48, BP + V3(0.004, -0.004, 0.235) }, { B + 0.57, V3(0.200, -0.300, -0.250) }, { B + 0.66, V3(0.010, -0.480, -0.360) }, { B + 0.75, V3(-0.170, -0.300, -0.740) }, { B + 0.84, V3(-0.060, -0.090, -1.090) }, { B + 0.89, L_HAND, "hit" },
	})
	PATH.elbow = Motion.path({ { LEAVE, ZERO }, { 2.06, V3(0.40, -0.10, 0.10) }, { B + 0.31, V3(0.62, -0.05, 0.16), "rest" }, { B + 0.48, V3(0.62, -0.05, 0.24), "rest" }, { B + 0.66, V3(0.30, -0.10, 0.08) }, { B + 0.89, ZERO, "rest" } }) -- the elbow swings under the gun with the hand
	PATH.carrier = Motion.path({ { LEAVE, 0 }, { B + BOLT.pull, 0, "rest" }, { B + 0.455, 1, "hit" }, { B + BOLT.release, 1, "rest" }, { B + BOLT.slam, 0, "hit" } })
	local boltP = {
		{ LEAVE, V3(-0.031, 0.074, 0.026) }, { 1.95, V3(-0.031, 0.056, 0.028) }, { 2.12, V3(-0.040, 0.064, 0.030) }, { B + BOLT.pull, V3(-0.044, 0.068, 0.020) }, { B + 0.44, V3(-0.038, 0.048, 0.060) }, { B + 0.53, V3(-0.040, 0.060, -0.010) },
		{ B + 0.64, V3(-0.032, 0.046, -0.034) }, { B + 0.80, V3(-0.010, 0.012, -0.086) }, { B + 0.87, V3(-0.002, -0.004, -0.078) }, { B + 0.98, V3(0.003, -0.018, 0.018) }, { B + 1.05, V3(0, 0.003, 0.002) },
	}
	local boltR = {
		{ LEAVE, V3(5.2, 2.9, -17.0) }, { 1.95, V3(4.9, 3.0, -18.0) }, { 2.10, V3(6.6, 3.4, -26.0) }, { B + BOLT.pull, V3(7.6, 3.8, -28.5) }, { B + 0.44, V3(5.6, 2.8, -32.5) }, { B + 0.53, V3(6.8, 3.6, -27.0) },
		{ B + 0.66, V3(4.8, 2.7, -18.0) }, { B + 0.80, V3(1.6, 1.0, -5.5) }, { B + 0.97, V3(-1.6, -0.6, 2.2) }, { B + 1.05, V3(0.4, 0.1, -0.4) },
	}
	PATH.firstP, PATH.firstR = Motion.path(boltP), Motion.path(boltR)
	-- in the reload the gun comes from the place where the magazine went in
	PATH.gunP2, PATH.gunR2 = Motion.path(table.clone(boltP)), Motion.path(table.clone(boltR))
	PATH.gunP2.keys[1], PATH.gunR2.keys[1] = { LEAVE, PATH.gunP:at(LEAVE) }, { LEAVE, PATH.gunR:at(LEAVE) }
	PATH.gunP2.keys[2], PATH.gunR2.keys[2] = { 1.95, PATH.gunP2.keys[1][2]:Lerp(boltP[3][2], 0.55) }, { 1.95, PATH.gunR2.keys[1][2]:Lerp(boltR[3][2], 0.55) }
	PATH.head2 = Motion.path({
		{ LEAVE, V3(-0.50, 0, -0.78) }, { 2.04, V3(-0.75, -0.20, -1.30) }, { B + BOLT.pull, V3(-0.55, -0.45, -1.60) }, { B + 0.44, V3(-0.10, -0.60, -1.30) }, { B + 0.55, V3(-0.75, -0.35, -1.20) }, { B + 0.70, V3(-0.35, -0.10, -0.50) }, { B + 0.92, V3(0.16, 0, 0.30) }, { B + 1.05, ZERO },
	})
	PATH.touch2 = Motion.path({ { LEAVE, 1 }, { 1.98, 0.4 }, { 2.14, 0.8 }, { B + 0.31, 1, "rest" }, { B + 0.48, 1, "rest" }, { B + 0.68, 0.4 }, { B + 0.88, 1, "rest" } })
	PATH.help2 = Motion.path({ { LEAVE, 0.5 }, { 1.96, 0, "rest" }, { B + 0.31, 0.1 }, { B + 0.40, 0.35 }, { B + 0.50, 0, "rest" }, { B + 0.72, 0.1 }, { B + 0.89, 1, "rest" } })
end
-- a gun that was just picked up: the hand comes from below straight to the bolt and pulls it
local FIRST = { from = 1.94, to = BOLT_AT + BOLT.T, pos = PATH.firstP, rot = PATH.firstR, head = PATH.head2, hand = PATH.bolt, part = PATH.carrier, touch = PATH.touch2, help = PATH.help2, elbow = PATH.elbow, events = BOLT_EV }
local function magPose(t)
	return CFrame.new(MC0.Position + PATH.magP:at(t)) * turned(PATH.magV:at(t)) * MC0.Rotation
end
local function oldPose(t)
	local tilt = PATH.oldR:at(t)
	return CFrame.new(MC0.Position + hooked(tilt)) * CFrame.Angles(math.rad(tilt), 0, 0) * MC0.Rotation
end
-- everything the reload wants at time t: gun move, gun turn, left hand (gun space), magazine in the hand (gun space or nil), touch, help, head, bolt, elbow
local function reloadAt(t, empty)
	local hand, mag
	if t < NEW_MAG then
		hand = PATH.reach:at(t)
	elseif t < RELOAD.magIn then
		mag = magPose(t)
		hand = mag * (MC0_INV * (HOLD_NEW + PATH.slip:at(t)))
	elseif empty and t > LEAVE then
		return PATH.gunP2:at(t), PATH.gunR2:at(t), PATH.bolt:at(t), nil, PATH.touch2:at(t), PATH.help2:at(t), PATH.head2:at(t), PATH.carrier:at(t), PATH.elbow:at(t)
	else
		hand = PATH.back:at(t)
	end
	return PATH.gunP:at(t), PATH.gunR:at(t), hand, mag, PATH.touch:at(t), PATH.help:at(t), PATH.head:at(t), 0, PATH.elbowL:at(t)
end

local lastBolt = 0
local function setBolt(b) -- 0 = closed, 1 = all the way back
	if math.abs(b - lastBolt) > 1e-3 then
		lastBolt = b
		boltWeld.C0 = BOLT_C0 * CFrame.new(0, 0, b * BOLT_BACK)
	end
end
local grip = Motion.glide(0) -- left hand: 0 = below the picture, 1 = on the gun

local function level() -- take the rest of the shake off the view, the aim stays where the player left it
	if not TUNE.viewCF then
		camera.CFrame *= S.shake:Inverse()
	end
	S.shake = CFrame.new()
	S.cam.p, S.cam.v = ZERO, ZERO
	S.vk.p, S.vk.v, S.vkApplied = ZERO, ZERO, nil
	head:reset()
end

RunService:BindToRenderStep("GunViewModel", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if not S.equipped and not S.holsterAt then return end
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		if vm.Parent then
			level()
			vm.Parent = nil
		end
		return
	end
	local now = os.clock()
	local holstered = S.holsterAt ~= nil and now - S.holsterAt >= HOLSTER_T
	if holstered or (not S.holsterAt and now < S.drawAt) then
		if holstered then
			level()
			holsterDone()
		end
		vm.Parent = nil
		return
	end
	if vm.Parent ~= camera then
		vm.Parent = camera
	end
	if not TUNE.viewCF then camera.CFrame = camera.CFrame * S.shake:Inverse() end
	S.bloom = math.max(0, S.bloom - CFG.SpreadRecover * dt)
	if (S.firing or S.tap) and S.equipped and not drawing() and not S.reloading and S.ammo > 0 and now - S.lastShot >= 60 / CFG.RPM then
		dropClip(true)
		shoot()
	elseif S.firing and S.ammo <= 0 and not S.reloading and now - S.lastShot > 0.2 then
		if S.tap and S.equipped and not drawing() then dryClick() knock:hit(V3(0, -0.003, 0.003), deg(-0.5, wob(0.2), 0.5)) end
		reload()
	end
	S.tap = false
	Motion.spring(S.cam, ZERO, S.holsterAt and 4.5 or 2.36, S.holsterAt and 1 or 0.6, dt)
	Motion.spring(S.vk, ZERO, 1.95, 1, dt)

	-- walking: the small up and down the user approved
	local rootP = ch:FindFirstChild("HumanoidRootPart")
	local rv = rootP and rootP.AssemblyLinearVelocity or ZERO
	local planar = V3(rv.X, 0, rv.Z).Magnitude
	local moving = (hum.MoveDirection.Magnitude > 0.1 or planar > 1) and hum.FloorMaterial ~= Enum.Material.Air
	S.bobA += ((moving and not S.reloading and bobAmp(planar) or 0) - S.bobA) * (1 - math.exp(-dt * 8))
	S.bob += dt * stepRate(planar)
	local bob = V3(math.sin(S.bob) * 0.0009 * S.bobA, (math.cos(2 * S.bob) - 1) * 0.0022 * S.bobA, 0)

	-- what the hands are doing
	local gp, gr, hand, mag, touch, help = ZERO, ZERO, L_HAND, nil, 1, 1
	local lean, bolt, elbow = ZERO, 0, ZERO
	local since = now - S.boltAt
	if since < 0.075 then -- the bolt flies back and forward with every shot
		bolt = since < 0.025 and since / 0.025 or 1 - (since - 0.025) / 0.05
	end
	local t = S.poseT -- reload cut short: the hands run out of speed where they are while the gun goes down
	if t and S.holsterAt then
		t += dt * math.max(0, 1 - (now - S.holsterAt) / 0.16)
		S.poseT = t
	end
	if S.reloading then
		t = (now - S.reloadStart) * TUNE.speed
		if TUNE.freeze then
			t = TUNE.freeze
			S.reloadStart = now - t / TUNE.speed
		end
		TUNE.t, S.reloadT = t, t
		reloadEvents(t)
		if t >= (S.empty and RELOAD.lengthEmpty or RELOAD.length) then
			S.reloading = false
			S.empty = false
			t = nil
			refreshAmmo()
		end
	end
	if t then
		gp, gr, hand, mag, touch, help, lean, bolt, elbow = reloadAt(t, S.poseEmpty)
		local K, L = TUNE.trk, RELOAD.length
		gp, gr = gp + offAt(K.gun, t, L), gr + offAt(K.gunR, t, L)
		hand += offAt(K.hand, t, L)
		if not TUNE.freeze then
			local stop = S.poseEmpty and RELOAD.lengthEmpty or L
			gr += S.vary * (Motion.smooth(t / 0.4) * (1 - Motion.smooth((t - stop + 0.80) / 0.35)))
		end
		mag = mag and mag + offAt(K.mag, t, L)
	end
	local c, ct = clip:step(now)
	if c then
		gp, gr, lean = c.pos:at(ct), c.rot:at(ct), c.head:at(ct)
		if c.hand then
			hand, bolt, touch, help, elbow = c.hand:at(ct), c.part:at(ct), c.touch:at(ct), c.help:at(ct), c.elbow:at(ct)
		end
	end
	local rush = now < (S.rush or 0) and 1.8 or 1
	Motion.spring(gunP, gp, 4.8 * rush, 0.8, dt)
	Motion.spring(gunR, gr, 4.4 * rush, 0.74, dt)
	Motion.spring(elbowP, elbow, 7, 1, dt)

	-- the gun: hold > hands > draw > body > recoil and knocks
	local cam = TUNE.viewCF or camera.CFrame
	local quiet = TUNE.freeze ~= nil or TUNE.viewCF ~= nil
	local lp, lr = life:step(dt, camera.CFrame, rootP, hum, help, quiet)
	local dp, dr = draw:step(now, dt)
	local ref = Motion.around(PIVOT, TUNE.hpos, deg(TUNE.hrot.X, TUNE.hrot.Y, TUNE.hrot.Z)) * TILT * CFrame.new(gunP.p) * HOLD * GC0 * Motion.euler(gunR.p * math.rad(1))
	TUNE.gunRot = ref.Rotation -- TEMP tuner: lets it edit reload keys in screen axes
	local away, near = wall:step(dt, cam, ch, now - S.lastShot < 0.45, S.reloading)
	S.near = near
	local base = Motion.around(PIVOT, dp, dr) * away * ref
	local kp, kr = kick:step(dt)
	local np, nr = knock:step(dt)
	local gun = Motion.around(PIVOT, lp + bob, lr) * base * GC0_INV * Motion.around(PIVOT, kp + np, kr + nr) * GC0
	root.CFrame = cam * gun * GC0_INV
	fx:place(cam * gun * PORT, rv)
	setBolt(bolt)

	-- the left hand and the magazine: on the gun they ride with it, away from the gun they belong to the body
	local held = base:Lerp(gun, math.clamp(touch, 0, 1))
	local handV = held * hand
	local up = grip:step(dt)
	if up < 1 then
		handV = L_LOW:Lerp(handV, up) + V3(-0.07, 0.05, 0.02) * math.sin(math.pi * math.clamp(up, 0, 1))
	end
	if up >= 1 and not S.grabbed and not S.holsterAt then
		S.grabbed = true
		knock:hit(V3(0.002, -0.011, 0.003), deg(-0.9, 0, 0.9)) -- the weight drops into the left palm
		head:hit(0.12, 0, 0.08)
	end
	handV = handover:step(CFrame.new(handV), dt).Position
	local lArmV = Motion.arm(L_REST, L_HALF, L_SHOULDER, lp * 0.35 + elbowP.p, handV)
	local rArmV = Motion.arm(R_REST, R_HALF, R_SHOULDER, lp * 0.35, gun * (R_HAND + (t and offAt(TUNE.trk.rhand, t, RELOAD.length) or ZERO)))
	local inv = gun:Inverse()
	motors.LeftArm.Transform = LC0_INV * inv * lArmV
	motors.RightArm.Transform = RC0_INV * inv * rArmV
	local inGun = gun * MC0
	if mag and not S.knocked then -- two magazines: the old one gives under the push, the new one is in the hand
		inGun = gun * oldPose(math.max(t, TAP))
		newJoint.Transform = MC0_INV * inv * held * mag
	end
	motors.Mag.Transform = magover:step(MC0_INV * inv * (mag and S.knocked and held * mag or inGun), dt)

	local vkNow, vkLast = S.vk.p, S.vkApplied or ZERO
	S.vkApplied = vkNow
	local shake = S.cam.p + head:step(lean, dt, S.holsterAt)
	S.shake = CFrame.Angles(shake.X, shake.Y, 0) -- taken off again next frame; the roll goes away by itself (the camera script rebuilds it level)
	if not TUNE.viewCF then
		camera.CFrame *= CFrame.Angles(math.rad(vkNow.X - vkLast.X), math.rad(vkNow.Y - vkLast.Y), 0)
		Cross.show("lines", spreadNow(hum) / 2, (S.reloading or drawing()) and 0.35 or 1 - 0.6 * near) -- fades back while it cannot shoot
		camera.CFrame *= S.shake * CFrame.Angles(0, 0, shake.Z)
	end
end)

local function restPose() -- everything back in place while nobody can see it
	level()
	S.poseT, S.knocked = nil, false
	showNewMag(false)
	setBolt(0)
	gunP.p, gunP.v, gunR.p, gunR.v, elbowP.p, elbowP.v = ZERO, ZERO, ZERO, ZERO, ZERO, ZERO
	kick:reset()
	wall:reset()
	knock:reset()
	life:reset()
	handover:reset()
	magover:reset()
	draw:hide()
	grip:set(0)
end
local function equip(on)
	if on == S.equipped then return end
	S.equipped = on
	local now = os.clock()
	if on then
		local lead = player:GetAttribute("Holding") and 0 or FIST_LEAD
		player:SetAttribute("Holding", true)
		if S.holsterAt and now - S.holsterAt < HOLSTER_T then
			-- same gun again while it is still going down: turn around from here
			S.drawAt = now
			handover:cut()
			if S.poseT then
				magover:cut()
				S.poseT, S.knocked = nil, false
				showNewMag(false)
			end
		else
			restPose()
			S.drawAt = math.max(now + lead, player:GetAttribute("GunHolsterUntil") or 0)
		end
		S.holsterAt = nil
		S.grabbed = false
		draw:up(S.drawAt)
		grip:to(1, 0.30, 0.06) -- counts from the moment the gun starts to rise
		if not S.known and S.ammo > 0 then
			clip:play(FIRST, S.drawAt + 0.16)
		end
		S.known = true
		vm.Parent = camera
	else
		S.holsterAt = now
		dropClip()
		player:SetAttribute("GunHolsterUntil", now + HOLSTER_T)
		draw:down(now, HOLSTER_T, (S.reloading and 1.12 or 1) + (S.near or 0) * 0.8) -- a gun that is up at a wall has a longer way down
		grip:to(0, 0.22)
		S.poseT = S.reloading and S.reloadT or nil
		S.firing = false
		S.reloading = false
		S.empty = false
	end
	refreshAmmo()
end

local function hookTool(tool)
	if tool:IsA("Tool") and tool.Name == "AKM" and not tool:GetAttribute("AKHooked") then
		tool:SetAttribute("AKHooked", true)
		tool.Equipped:Connect(function() equip(true) end)
		tool.Unequipped:Connect(function() equip(false) end)
	end
end
local function hookChar(char)
	if S.equipped or S.holsterAt then
		equip(false)
		level()
		holsterDone()
		vm.Parent = nil
	end
	S.ammo, S.reserve, S.reloading = CFG.Mag, CFG.Reserve, false
	refreshAmmo()
	char.ChildAdded:Connect(hookTool)
	for _, c in ipairs(char:GetChildren()) do hookTool(c) end
	if char:FindFirstChild("AKM") then equip(true) end
end
player.CharacterAdded:Connect(hookChar)
if player.Character then hookChar(player.Character) end
task.spawn(hookHUD)
