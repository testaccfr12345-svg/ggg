-- THE HIT: USP Compact in my hand, plain and with the silencer (StarterPlayerScripts). How all guns are built: GunMotion, GunKit
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local Guns = require(ReplicatedStorage:WaitForChild("GunConfig"))
local remote = ReplicatedStorage:WaitForChild("GunRemote")
local Motion = require(ReplicatedStorage:WaitForChild("GunMotion")) -- springs, hand paths, breathing, sway, arms
local Fx = require(ReplicatedStorage:WaitForChild("GunFx")) -- flash, smoke, shells, bullet marks
local Cross = require(ReplicatedStorage:WaitForChild("Crosshair"))
local Sounds = require(ReplicatedStorage:WaitForChild("GunSounds")) -- everything you hear
local Kit = require(ReplicatedStorage:WaitForChild("GunKit")) -- trigger, rounds, buttons, the way of a bullet
local Control = require(ReplicatedStorage:WaitForChild("Control"))
local clock = Kit.now -- stands still in the pause

local TOOL_NAMES = { ["USP Compact"] = false, ["USP Compact SD"] = true } -- true = found with the SIG SRD silencer
local G = Guns.USP_Compact
local V = G.View
local K = G.Kick
local SC = V.Scale
local V3, ZERO, deg = Vector3.new, Vector3.zero, Motion.deg
local SKIN = Color3.fromRGB(234, 184, 146)
local ARM = Vector3.new(0.348, 2.157, 0.361)
local LEN = ARM.Y

local function rad(v)
	return CFrame.Angles(math.rad(v.X), math.rad(v.Y), math.rad(v.Z))
end

local folder = Instance.new("Folder")
folder.Name = "PistolView"

local function makeArm(name)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = ARM
	p.Color = SKIN
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.FileMesh
	m.MeshId = "rbxasset://fonts/leftarm.mesh"
	m.Scale = Vector3.new(ARM.X, ARM.Y / 2, ARM.Z)
	m.Parent = p
	p.Parent = folder
	return p
end
local armR, armL = makeArm("RightArm"), makeArm("LeftArm")

local gun = ReplicatedStorage:WaitForChild("Guns"):WaitForChild(G.Model):Clone()
if not gun.PrimaryPart then
	gun.WorldPivot = CFrame.identity -- the stored model lies in gun space. Real Roblox made another pivot out of the parts: the gun lay backwards in his hand (29 Dec 2026)
end
gun:ScaleTo(SC)
gun.Parent = folder
local pivot = gun:GetPivot()
local parts, rel, group = {}, {}, {}
for _, p in ipairs(gun:GetDescendants()) do
	if p:IsA("BasePart") then
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		table.insert(parts, p)
		rel[p] = pivot:ToObjectSpace(p.CFrame)
		group[p] = p.Name == G.Groups.Slide and "slide" or (p.Name == "Magazine" and "mag") or (p.Name == "Hammer" and "hammer") or nil
	end
end
local magPart = gun:FindFirstChild("Magazine", true)
local slidePart
for _, p in ipairs(parts) do
	if group[p] == "slide" and (not slidePart or p.Size.Magnitude > slidePart.Size.Magnitude) then
		slidePart = p
	end
end

local clickAt = 0
local function dryClick()
	if clock() - clickAt < 0.25 then
		return
	end
	clickAt = clock()
	Sounds.play("dry_pistol")
end


local muzzleAtt = Instance.new("Attachment")
local muzzlePart = Instance.new("Part")
muzzlePart.Name = "Muzzle"
muzzlePart.Size = Vector3.new(0.05, 0.05, 0.05)
muzzlePart.Transparency = 1
muzzlePart.Anchored = true
muzzlePart.CanCollide = false
muzzlePart.CanQuery = false
muzzlePart.CanTouch = false
muzzlePart.Parent = folder
muzzleAtt.Parent = muzzlePart

-- SIG SRD silencer (from the gun kit), screwed onto the muzzle; the muzzle effects move to its front end
local silencer
do
	local src = ReplicatedStorage:FindFirstChild("Suppressors")
	src = src and src:FindFirstChild("SIG SRD")
	local part = src and src:FindFirstChildWhichIsA("BasePart", true)
	if part then
		silencer = part:Clone()
		silencer.Name = "Silencer"
		silencer.Anchored = true
		silencer.CanCollide = false
		silencer.CanQuery = false
		silencer.CanTouch = false
		silencer.CastShadow = false
		silencer.Size *= SC
		local m = silencer:FindFirstChildOfClass("SpecialMesh")
		if m then m.Scale *= SC end
		silencer.Transparency = 1
		silencer.Parent = folder
	end
end
local SIL_INSET = 0.045 -- muzzle point is 0.032 ahead of the barrel/slide face; can overlaps the barrel 0.013 (no gap)
local function setSilencer(on)
	if silencer then
		silencer.Transparency = on and 0 or 1
		muzzleAtt.Position = on and Vector3.new(0, 0, -(silencer.Size.Z - SIL_INSET)) or Vector3.zero
	end
end

local fxPlain, fxQuiet = Fx.new("USP", muzzleAtt), Fx.new("USPSD", muzzleAtt)

local S = { known = {},
	equipped = false, tool = nil, ammo = G.MagSize, reserve = G.Reserve, last = 0, heat = 0,
	anim = nil, animT = 0, events = {}, reloading = false, slideLock = false, slideAt = -1,
	vk = Motion.vec(), cam = Motion.vec(), shake = CFrame.new(), vkApplied = nil, bob = 0, bobA = 0, crouch = 0, holsterAt = nil, drawAt = -10,
}

-- ===== rig facts. gun space = the model pivot, view space = in front of the camera =====
local HALF = LEN / 2
local function handEnd(cf) -- which end of an arm block holds the gun
	return (cf * V3(0, HALF, 0)).Magnitude < (cf * V3(0, -HALF, 0)).Magnitude and HALF or -HALF
end
local HIP = V.HipCF
local R_ARM, L_ARM = V.RightArmCF, V.LeftArmCF
local R_HALF, L_HALF = handEnd(R_ARM), handEnd(L_ARM)
local R_HAND, L_HAND = R_ARM * V3(0, R_HALF, 0), L_ARM * V3(0, L_HALF, 0) -- where the hands touch the gun
local L_LOW = V3(-0.30, -1.50, -0.85) -- left hand below the picture
local M = G.Motion
local K_HZ, K_Z = math.sqrt(K.Stiff) / (2 * math.pi), K.Damp / (2 * math.sqrt(K.Stiff))
local life = Motion.life(M.Life)
local Q = M.Kick
local KICK_PLAIN = { posHz = Q.wristHz, posZ = Q.wristZ, rotHz = Q.wristHz, rotZ = Q.wristZ, armHz = Q.armHz, armZ = Q.armZ }
local KICK_QUIET = { posHz = Q.wristHz * 0.75, posZ = 0.48, rotHz = Q.wristHz * 0.72, rotZ = 0.46, armHz = Q.armHz * 0.82, armZ = Q.armZ }
local kick = Motion.kick(KICK_PLAIN)
local KICK_FAR = 1 / Motion.push(1, K_HZ, K_Z) -- how far the tuned recoil goes for its strength
local knock = Motion.kick({ posHz = M.KnockHz, posZ = 0.42, rotHz = M.KnockHz * 0.9, rotZ = 0.42 })
local draw = Motion.draw(V3(0.1, -0.80, 0.22), deg(-44, 10, -20), M.Draw)
local grip = Motion.glide(0) -- left hand: 0 = below the picture, 1 = on the gun
local handover = Motion.blend(3.8)
local head = Motion.head() -- the camera leans with the work and feels the knocks
local gunP, gunR, pose = Motion.vec(), Motion.vec(), Motion.num()
local function wob(a) -- small random part, so no two are the same
	return (math.random() - 0.5) * 2 * a
end
local function sample(track, t, zero)
	if not track or #track == 0 then
		return zero
	end
	return Motion.at(track, t)
end

local GUN_NAME = "USP Compact"
local function refreshAmmo()
	if S.equipped then
		GUN_NAME = S.sd and "USP Compact SD" or "USP Compact"
	end
	Kit.show(S, GUN_NAME, G.MagSize)
end

local HEARD = { usp_slide_back = 0.130, usp_mag_out = 0.200, usp_mag_touch = 0.690, usp_mag_in = 0.840, usp_slide = 0.985, usp_grip = 1.070 } -- what touches when in the reload
local function play(name, onDone)
	local a = G.Anims[name]
	S.anim, S.animT, S.animDone = a, 0, onDone
	S.events = {}
	for _, e in ipairs(a.events or {}) do
		table.insert(S.events, { e[1], e[2] })
	end
	for sound, at in pairs(HEARD) do
		if sound ~= "usp_slide_back" or name == "ReloadTactical" then -- empty: the slide is back already
			table.insert(S.events, { Sounds.before(sound, at), sound })
		end
	end
end

local function dropMag(at, dir)
	if not magPart then
		return
	end
	local m = magPart:Clone()
	m.Anchored = false
	m.CanCollide = true
	m.CanQuery = false
	m.CanTouch = true
	m.LocalTransparencyModifier = 0
	m.CFrame = at
	pcall(function()
		m.CollisionGroup = "GunDebris"
	end)
	m.Parent = Kit.loose()
	Sounds.lands(m, "mag_floor_pistol")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	Motion.fall(m, (root and root.AssemblyLinearVelocity or Vector3.zero) + (dir and dir.Unit or -camera.CFrame.UpVector) * 7, camera.CFrame.RightVector * -1.5)
	task.delay(5, function()
		if m.Parent then
			game:GetService("TweenService"):Create(m, TweenInfo.new(0.8, Enum.EasingStyle.Sine), { Transparency = 1 }):Play()
			task.delay(0.85, function()
				m:Destroy()
			end)
		end
	end)
end

local function onEvent(name)
	if not S.both and (name == "Regrip" or name == "usp_grip") then
		return -- the left hand went back to its bag
	end
	if HEARD[name] then
		Sounds.play(name, name == "usp_slide_back" and 0.56 or 1) -- softer than in the first draw
		return
	end
	if name == "MagIn" then
		Kit.fill(S, G.MagSize)
		refreshAmmo()
		knock:hit(V3(wob(0.002), 0.020, 0.003) * M.Seat, deg(-1.9, 0.6 + wob(0.4), -1.1 + wob(0.6)) * M.Seat) -- palm drives it home from below
		head:hit(0.42 * M.Head, 0, -0.26 * M.Head)
	elseif name == "MagDrop" then
		S.dropMag = true
	elseif name == "MagRelease" then
		knock:hit(V3(-0.002, 0.004, 0.005), deg(1.6, -0.5, -1.5 + wob(0.3))) -- thumb on the button, the wrist flicks
		head:hit(0.14 * M.Head, 0, -0.10 * M.Head)
	elseif name == "SlideHome" then
		knock:hit(V3(0, -0.002, -0.010) * M.Slam, deg(-1.6, wob(0.2), 0.4 + wob(0.3)) * M.Slam) -- the slide slams home and drags the muzzle down
		head:hit(-0.30 * M.Head, 0, 0.16 * M.Head)
	elseif name == "Regrip" then
		knock:hit(V3(0.004, 0.003, 0.002), deg(0.3, 0.5, 0.5)) -- left palm closes around the right hand
		head:hit(0.10 * M.Head, 0, 0.06 * M.Head)
	elseif name == "SlideRelease" then
		S.slideLock = false
		S.slideAt = clock() - G.SlideTime.Back
	end
end

local DRAW_T, HOLSTER_T, FIST_LEAD = 0.5, 0.24, 0.12
local function drawing()
	return S.holsterAt ~= nil or clock() - (S.drawAt or -10) < DRAW_T * 0.8
end
local function holsterDone()
	S.holsterAt = nil
	S.anim = nil
	local ch = player.Character
	if not (ch and ch:FindFirstChildOfClass("Tool")) then
		player:SetAttribute("Holding", nil)
	end
end
-- first draw
local clip = Motion.clip()
local function dropClip(fast) -- something more important happens: the gun comes back to the hold, the hand to the gun
	S.blind = nil
	if clip.def then
		if clip.def.hand then handover:cut() end
		clip:stop()
		S.rush = fast and clock() + 0.25 or 0
	end
end
local function reload()
	if not Kit.may() or not S.equipped or drawing() or S.reloading or S.anim or S.ammo >= G.MagSize or S.reserve <= 0 then
		return
	end
	local empty = S.ammo == 0
	if not empty and math.min(G.MagSize, S.reserve) <= S.ammo - 1 then
		return
	end
	dropClip()
	S.reloading = true
	if Kit.oneHand() == "busy" then
		S.blind = true
		return
	end
	S.vary = V3(wob(1.4), wob(1.6), wob(1.8)) -- nobody holds it the same way twice
	S.slideLock = false
	play(empty and "ReloadEmpty" or "ReloadTactical", function()
		S.reloading = false
	end)
end
-- hold offset, View and reload keys (the tuner of the test build writes them)
local TUNE = { hpos = Vector3.new(0.000, 0.000, 0.000), hrot = Vector3.new(0.000, 0.000, 0.000) }
TUNE.V, TUNE.anims, TUNE.sample = V, G.Anims, sample
TUNE.start = function()
	if S.ammo >= G.MagSize then S.ammo = G.MagSize - 1 end
	reload()
end
--@tune PistolTune

local function spreadNow(hum) -- degrees, from the middle to the edge of the spread
	local moving = hum and hum.MoveDirection.Magnitude > 0.1
	local air = hum and hum.FloorMaterial == Enum.Material.Air
	return G.Spread.Hip + S.heat + (moving and G.Spread.Move or 0) + (air and G.Spread.Air or 0)
end
local function shoot()
	S.ammo -= 1
	S.last = clock()
	refreshAmmo()
	remote:FireServer("shot", camera.CFrame.LookVector)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local spread = spreadNow(hum)
	S.heat = math.min(G.Spread.Max, S.heat + G.Spread.PerShot)
	local cam = Kit.bend(S.aim or camera.CFrame) -- the middle of what the player sees
	local r = math.rad(spread) * math.sqrt(math.random())
	local a = math.random() * math.pi * 2
	local dir = (cam * CFrame.Angles(math.sin(a) * r, math.cos(a) * r, 0)).LookVector
	Kit.shot(G, cam.Position, dir)
	local fx = S.sd and fxQuiet or fxPlain
	fx:shot()
	Sounds.shot(S.sd and "usp_sd" or "usp_shot")
	if not S.sd then
		task.delay(0.05, function()
			Sounds.echo("tail_pistol")
		end)
	end
	local side = math.random() < 0.5 and -1 or 1
	-- the tuned strength, in the shape of a real shot: wrists snap up, the arms rise later and hold it for a moment, then all of it sinks back
	local back, rise, twist, roll = K.Back * 28 * KICK_FAR, K.Rise * 28 * KICK_FAR, side * K.Twist * 20 * KICK_FAR, side * K.Roll * 20 * KICK_FAR
	if S.sd then -- the can in front makes it heavy: a push more than a flip
		back, rise, twist, roll = back * 1.15, rise * 0.72, twist * 0.7, roll * 0.7
	end
	kick.c = S.sd and KICK_QUIET or KICK_PLAIN
	kick:hit(V3(0, 0, back * Q.wrist), deg(rise * Q.wrist, twist, 0), V3(0, Q.lift, back * Q.arms), deg(rise * Q.arms, -twist * 0.3, roll))
	head:shot(Q.shiver.X, 0, side * Q.shiver.Z)
	S.vk.v += Vector3.new(K.Pitch * 12.0, side * K.Yaw * 12.0, 0)
	S.slideAt = clock()
	if S.ammo <= 0 then
		S.slideLock = true
	end
end

local function canFire()
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return Kit.may() and (S.sunk or 0) < 0.3 and S.equipped and h and h.Health > 0 and not drawing() and not S.reloading and not S.anim and clock() - S.last >= G.FireGap
end

local function trigger()
	if not canFire() then
		return
	end
	dropClip(true)
	if S.ammo > 0 then
		shoot()
	else
		dryClick()
		knock:hit(V3(0, -0.003, 0.003), deg(-0.5, wob(0.2), 0.5))
		if S.reserve > 0 then
			reload()
		end
	end
end

Kit.buttons({
	out = function() return S.equipped end,
	down = trigger,
	reload = reload,
})

local function dress()
	setSilencer(S.sd)
end
local function level() -- take the rest of the shake off the view, the aim stays where the player left it
	if not TUNE.viewCF then
		camera.CFrame *= S.shake:Inverse()
	end
	S.shake = CFrame.new()
	S.cam.p, S.cam.v = ZERO, ZERO
	S.vk.p, S.vk.v, S.vkApplied = ZERO, ZERO, nil
	head:reset()
end
-- a pistol that was just picked up: the left hand takes the slide from above, pulls it back and lets it fly
local SLIDE_AT, TRAVEL = V3(-0.20, 0.30, 0.29), V.SlideTravel * SC
local function way(from) -- the left hand: from there to the slide and to the grip
	return Motion.path({ from, { 0.20, SLIDE_AT + V3(-0.17, -0.10, 0.02) }, { 0.32, SLIDE_AT, "hit" }, { 0.40, SLIDE_AT + V3(0, -0.004, -0.004), "rest" }, { 0.49, SLIDE_AT + V3(0, 0.004, TRAVEL), "hit" }, { 0.54, SLIDE_AT + V3(-0.02, 0.02, TRAVEL + 0.05) }, { 0.70, SLIDE_AT + V3(-0.19, -0.17, 0.06) }, { 0.86, L_HAND, "hit" } })
end
local FIRST = {
	to = 1.08,
	hand = way({ 0, L_HAND + V3(-0.10, -0.30, 0.10) }),
	part = Motion.path({ { 0, 0 }, { 0.40, 0, "rest" }, { 0.49, 1, "hit" }, { 0.525, 1, "rest" }, { 0.565, 0, "hit" } }),
	pos = Motion.path({ { 0, ZERO }, { 0.30, V3(-0.050, 0.030, 0.050) }, { 0.40, V3(-0.055, 0.035, 0.045) }, { 0.49, V3(-0.050, 0.022, 0.085) }, { 0.60, V3(-0.045, 0.030, 0) }, { 0.86, V3(-0.002, -0.010, 0.004) }, { 1.08, ZERO } }),
	rot = Motion.path({ { 0, ZERO }, { 0.30, V3(7, 9, 24) }, { 0.40, V3(8, 10, 28) }, { 0.49, V3(4, 9, 31) }, { 0.60, V3(8, 8, 23) }, { 0.86, V3(-1.4, 0, -2.2) }, { 1.08, ZERO } }),
	head = Motion.path({ { 0, ZERO }, { 0.36, V3(-0.55, -0.2, -0.7) }, { 0.49, V3(-0.30, -0.3, -1.0) }, { 0.62, V3(-0.55, -0.2, -0.7) }, { 0.90, V3(0.15, 0, 0.15) }, { 1.08, ZERO } }),
	events = {
		{ 0.32, function()
			knock:hit(V3(0.003, -0.006, 0.002), deg(-0.8, 0.4, 0.8)) -- the hand closes around the slide
			head:hit(0.10, 0, 0.08)
		end },
		{ 0.49, function()
			knock:hit(V3(0.002, 0.002, 0.009), deg(1.4, wob(0.3), -0.8 + wob(0.3))) -- back stop
			head:hit(0.20, 0, -0.18)
		end },
		{ 0.525, function()
			onEvent("SlideHome")
		end },
		{ Sounds.before("usp_slide_back", 0.49), function() Sounds.play("usp_slide_back") end },
		{ Sounds.before("usp_slide", 0.565), function() Sounds.play("usp_slide") end },
		{ 0.86, function()
			onEvent("Regrip")
		end },
	},
}
table.sort(FIRST.events, function(a, b) return a[1] < b[1] end)
local GIVEN = table.clone(FIRST) -- the same, both hands are at the gun already
GIVEN.hand = way({ 0, L_HAND, "rest" })
-- the left arm holds somebody: he does it below the picture, the gun against his belt
local BELT, BELT_TURN = V3(0.05, -1.05, 0.30), V3(-30, 8, -14)
local BLIND = {
	to = 1.55,
	pos = Motion.path({ { 0, ZERO }, { 0.30, BELT, "rest" }, { 1.12, BELT, "rest" }, { 1.50, ZERO } }),
	rot = Motion.path({ { 0, ZERO }, { 0.30, BELT_TURN, "rest" }, { 1.12, BELT_TURN, "rest" }, { 1.50, ZERO } }),
	head = Motion.path({ { 0, ZERO }, { 0.40, V3(-0.7, 0.3, 0.5) }, { 1.05, V3(-0.5, 0.2, 0.3) }, { 1.55, ZERO } }),
	events = {
		{ Sounds.before("usp_mag_out", 0.34), function() Sounds.play("usp_mag_out") end },
		{ 0.36, function() onEvent("MagDrop") end },
		{ Sounds.before("usp_mag_in", 0.94), function() Sounds.play("usp_mag_in") end },
		{ 0.95, function() onEvent("MagIn") end },
		{ 1.08, function()
			if S.slideLock then
				onEvent("SlideRelease")
				Sounds.play("usp_slide")
			end
		end },
	},
}
local function restPose() -- everything back in place while nobody can see it
	level()
	clip:stop()
	S.anim = nil
	gunP.p, gunP.v, gunR.p, gunR.v, pose.p, pose.v = ZERO, ZERO, ZERO, ZERO, 0, 0
	kick:reset()
	knock:reset()
	life:reset()
	handover:reset()
	draw:hide()
	grip:set(0)
end
local function reach() -- the left hand comes to the gun, unless it carries something
	S.both = not Kit.oneHand()
	if S.both then
		grip:to(1, M.Join, M.JoinWait) -- counts from the moment the gun starts to rise
	end
end
local function comeUp(given) -- from below, dressed as the tool that is held now. given = out of a struggle: it lies in both hands already
	restPose()
	S.gripped = given == true
	dress()
	if given then
		draw:there()
		grip:set(1)
		S.both, S.rising = true, false
	else
		draw:up(S.drawAt)
		S.rising = true
		reach()
	end
	local name = S.tool and S.tool.Name or ""
	if S.both and not S.known[name] and S.ammo > 0 then
		clip:play(given and GIVEN or FIRST, given and clock() + 0.3 or S.drawAt + 0.14)
		S.gripped = true -- the clip has its own touch
	end
	S.known[name] = true
end
local function equip(on, tool)
	if on == S.equipped then
		return
	end
	S.equipped = on
	S.tool = on and tool or nil
	if on then
		S.sd = TOOL_NAMES[tool.Name] == true
	end
	local now = clock()
	if on then
		local lead = player:GetAttribute("Holding") and 0 or FIST_LEAD
		player:SetAttribute("Holding", true)
		local given = player:GetAttribute("Handover") == true
		local down = S.holsterAt and now - S.holsterAt < HOLSTER_T
		if down and tool == S.lastTool and not S.anim then
			-- same gun again while it is still going down: turn around from here
			S.drawAt, S.holsterAt, S.gripped = now, nil, false
			handover:cut()
			draw:up(now)
			S.rising = true
			reach()
		elseif down then
			S.drawAt, S.next = S.holsterAt + HOLSTER_T, true -- the other version of it, or a reload was cut: this one goes down first
		else
			S.drawAt, S.holsterAt = given and now - DRAW_T or math.max(now + lead, player:GetAttribute("GunHolsterUntil") or 0), nil
			comeUp(given)
		end
		S.lastTool = tool
		refreshAmmo()
		folder.Parent = camera
	else
		if S.next then
			S.next = nil -- away again before the next one came up: the old one just keeps going down
		else
			S.holsterAt = now
			dropClip()
			Sounds.play("holster_pistol")
			draw:down(now, HOLSTER_T, (S.anim and (S.sd and 1.6 or 1.32) or 1) + (S.near or 0) * 0.8) -- a gun that is up at a wall has a longer way down
			grip:to(0, 0.22)
		end
		player:SetAttribute("GunHolsterUntil", now + HOLSTER_T)
		for i = #S.events, 1, -1 do -- a reload that is cut short keeps its pose while the gun goes down; only a magazine that is already loose still falls out
			if S.events[i][2] ~= "MagDrop" then table.remove(S.events, i) end
		end
		refreshAmmo()
	end
	S.reloading = false
end

local moveParts, moveCFs = {}, {}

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
local HAND_V = HIP * R_HAND -- right hand at the hold (view space): the point the body turns the gun around
local wall = Motion.wall({ pivot = HAND_V, front = V3(0.49, -0.37, -2.07), pos = V3(0.02, -0.20, 1.04), rot = deg(62, 7, -9), level = V3(0.02, -0.08, 1.22), workPos = V3(0.02, 0.02, 0.66), workRot = deg(44, 30, -6) })
local wallLong = Motion.wall({ pivot = HAND_V, front = V3(0.51, -0.38, -2.91), pos = V3(0.02, -0.30, 1.04), rot = deg(76, 5, -10), level = V3(0.02, -0.08, 1.50), workPos = V3(0.02, 0.02, 0.66), workRot = deg(44, 30, -6) }) -- with the silencer
local sink = Motion.sink({ pivot = HAND_V, pos = V3(-0.02, -0.14, 0.05), rot = deg(-31, 10, 7) }) -- somebody stands there who is not to be shot
local KICK_AT = V3(0, 0, 0.08)
local L_REST = HIP * L_ARM
local L_ELBOW = L_REST * V3(0, -L_HALF * 1.3, 0)
local VK_HZ, VK_Z = math.sqrt(K.ViewStiff) / (2 * math.pi), K.ViewDamp / (2 * math.sqrt(K.ViewStiff))
local hammer = gun:FindFirstChild("Hammer", true)
local function timeOf(a, name)
	for _, e in ipairs(a.events) do
		if e[2] == name then return e[1] end
	end
	return a.Time
end
local hammerAt = hammer and (rel[hammer] * V3(0, -hammer.Size.Y * 0.526, 0)) or ZERO

Kit.step("PistolView", function(dt)
	local real = math.min(dt, 0.5) -- the draw keeps up with the clock, the rest takes long frames in small steps
	dt = math.min(dt, 1 / 20)
	S.heat = math.max(0, S.heat - G.Spread.Recover * dt)
	Motion.spring(S.vk, ZERO, VK_HZ, VK_Z, dt)
	Motion.spring(S.cam, ZERO, S.holsterAt and 4.5 or 2.4, S.holsterAt and 1 or 0.6, dt)
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local now = clock()
	local gone = (not S.equipped and not S.holsterAt) or not hum or not root or hum.Health <= 0 or (S.holsterAt ~= nil and now - S.holsterAt >= HOLSTER_T)
	if gone or (not S.holsterAt and now < S.drawAt) then
		if folder.Parent then
			level()
			folder.Parent = nil
		end
		if gone and S.holsterAt then
			holsterDone()
			if S.next and S.equipped then
				S.next = nil
				comeUp()
			end
		end
		return
	end
	folder.Parent = camera
	if S.rising then
		S.rising = false
		Sounds.play("draw_pistol")
	end
	local mine = Control.free("camera")
	if not mine then S.shake = CFrame.new() end -- a ride or a film sets the picture anew every frame, nothing of me is left in it
	local view = Motion.eye(camera) * S.shake:Inverse()
	if not TUNE.viewCF then camera.CFrame *= S.shake:Inverse() end
	local low, sunk = sink:step(dt, Kit.spare() and not S.reloading)
	S.sunk = sunk
	local kickNow = S.vk.p
	local kickLast = S.vkApplied or ZERO
	S.vkApplied = kickNow
	if not TUNE.viewCF and mine then
		local climb = CFrame.Angles(math.rad(kickNow.X - kickLast.X), math.rad(kickNow.Y - kickLast.Y), 0)
		camera.CFrame *= climb
		view *= climb
	end
	local cam = TUNE.viewCF or view

	-- walking: the small up and down the user approved
	local vel = root.AssemblyLinearVelocity
	local planar = V3(vel.X, 0, vel.Z).Magnitude
	local moving = hum.FloorMaterial ~= Enum.Material.Air and planar > 1
	S.bobA += ((moving and bobAmp(planar) or 0) - S.bobA) * (1 - math.exp(-dt * 8))
	S.bob += dt * stepRate(planar)
	S.crouch += ((player:GetAttribute("Crouch") and 1 or 0) - S.crouch) * (1 - math.exp(-dt * 8))
	local bob = V3(math.sin(S.bob) * 0.002 * S.bobA, (math.cos(2 * S.bob) - 1) * 0.5 * 0.01 * S.bobA - 0.05 * S.crouch, 0)

	-- what the hands want at this moment of the reload
	local gp, gr, pw, left, out, off, show, slide, lean = ZERO, ZERO, 0, 0, 0, ZERO, 1, nil, ZERO
	local a, t = S.anim, 0
	if a then
		S.animT += S.holsterAt and dt * math.max(0, 1 - (now - S.holsterAt) / 0.16) or dt
		if TUNE.freeze then S.animT = TUNE.freeze end
		t = S.animT
		TUNE.t = t
		gp, gr, pw = sample(a.gpos, t, ZERO) + sample(M.AddPos, t, ZERO), sample(a.ori, t, ZERO) + sample(M.AddRot, t, ZERO), sample(a.pose, t, 0)
		if S.vary and not TUNE.freeze then gr += S.vary * (Motion.smooth(t / 0.3) * (1 - Motion.smooth((t - 0.85) / 0.2))) end
		left, slide, lean = sample(a.left, t, 0), sample(a.slide, t, 0), sample(a.head, t, ZERO) * M.Head
		out, off, show = sample(a.magOut, t, 0), sample(a.magOff, t, ZERO), t < timeOf(a, "MagDrop") and 1 or t < a.New and 0 or 1
		for i = #S.events, 1, -1 do
			if t >= S.events[i][1] then
				onEvent(S.events[i][2])
				table.remove(S.events, i)
			end
		end
		if t >= a.Time and not S.holsterAt then
			local done = S.animDone
			S.anim = nil
			if done then
				done()
			end
		end
	end
	if S.blind and not clip.def then
		if S.blind == true then
			S.blind = "runs"
			clip:play(BLIND, now)
		else
			S.blind, S.reloading = nil, false
		end
	end
	local c, ct = clip:step(now)
	if c then
		gp, gr, lean = c.pos:at(ct), c.rot:at(ct), c.head:at(ct)
		slide = c.part and c.part:at(ct) or slide
	end
	local both = c ~= nil and c.hand ~= nil or a ~= nil and t < timeOf(a, "SlideHome") + 0.02 or not Kit.oneHand()
	if both ~= S.both and not S.holsterAt then
		S.both, S.gripped = both, a ~= nil
		grip:to(both and 1 or 0, 0.3)
	end
	local rush = now < (S.rush or 0) and 1.8 or 1
	Motion.spring(gunP, gp, M.GunHz * rush, 0.80, dt)
	Motion.spring(gunR, gr, M.GunHz * 0.92 * rush, 0.74, dt)
	Motion.spring(pose, pw, M.GunHz, 0.82, dt)

	-- hold > hands: the gun turns in the right hand, the right arm makes room
	local ra = G.Anims.ReloadTactical
	local w = pose.p
	local hand = CFrame.new(TUNE.hpos) * HIP * rad(TUNE.hrot) * CFrame.new(gunP.p)
	local ref = hand * CFrame.new(R_HAND) * Motion.euler(gunR.p * math.rad(1)) * CFrame.new(-R_HAND)
	ref = (ref + hand:VectorToWorldSpace(ra.GunOnlyPos * w)) * Motion.euler(ra.GunOnlyRot * (w * math.rad(1)))
	TUNE.gunRot = ref.Rotation -- the tuner of the test build: lets it edit reload keys in screen axes
	local at = hand * R_HAND
	local spin = hand.Rotation * Motion.euler(ra.RightArmRot * (w * math.rad(1))) * hand.Rotation:Inverse()
	local armRef = CFrame.new(at) * spin * CFrame.new(-at) * (hand * R_ARM) + hand:VectorToWorldSpace(ra.RightArmPos * w)

	-- draw > body > recoil and knocks
	local quiet = TUNE.freeze ~= nil or TUNE.viewCF ~= nil
	local up = grip:step(real)
	local lp, lr = life:step(dt, view, root, hum, (1 - math.clamp(left, 0, 1)) * math.clamp(up, 0, 1), quiet)
	local dp, dr = draw:step(now, real)
	local away, near, wp, wr = (S.sd and wallLong or wall):step(dt, cam, ch, now - S.last < 0.45, S.reloading or S.anim ~= nil)
	S.near = near
	local base = Motion.around(HAND_V, dp, dr) * away * low * ref
	local held = ref:Inverse() * (armRef * V3(0, R_HALF, 0)) -- where the right hand sits on the gun right now
	armRef = Motion.around(HAND_V, dp + wp, dr * 0.2 + wr * 0.25) * armRef -- drawing: the wrist bends, the forearm comes up from below
	local kp, kr = kick:step(dt)
	local np, nr = knock:step(dt)
	local gunV = Motion.around(HAND_V, lp + bob, lr) * base * Motion.around(KICK_AT, kp, kr) * Motion.around(R_HAND, np, nr)
	local gunCF = cam * gunV

	-- slide and hammer
	local back = 0
	if slide then
		back = slide
	elseif S.slideLock then
		back = 1
	else
		local e = now - S.slideAt
		local sb, sf = G.SlideTime.Back, G.SlideTime.Forward
		if e < sb then
			local u = 1 - e / sb
			back = 1 - u * u
		elseif e < sb + sf then
			local u = (e - sb) / sf
			back = 1 - u * u
		end
	end
	local slideCF = CFrame.new(0, 0, V.SlideTravel * SC * back)
	local magCF = CFrame.new(V.MagAxis * (out * SC) + off * SC)
	local inWell = 1 - math.clamp((out - 0.3) / 0.12, 0, 1) -- in the grip it rides with the gun, out of it with the hand
	local magV = base:Lerp(gunV, a and inWell or 1) * magCF

	table.clear(moveParts)
	table.clear(moveCFs)
	for _, p in ipairs(parts) do
		local g = group[p]
		local cf = gunCF * rel[p]
		if g == "slide" then
			cf = gunCF * slideCF * rel[p]
		elseif g == "mag" then
			cf = cam * magV * rel[p]
			p.LocalTransparencyModifier = show < 0.5 and 1 or 0
		elseif g == "hammer" and back > 0.02 then -- the slide pushes the hammer down on its way back
			cf = gunCF * CFrame.new(hammerAt) * CFrame.Angles(math.rad(-38 * math.min(1, back * 1.6)), 0, 0) * CFrame.new(-hammerAt) * rel[p]
		end
		table.insert(moveParts, p)
		table.insert(moveCFs, cf)
	end
	workspace:BulkMoveTo(moveParts, moveCFs, Enum.BulkMoveMode.FireCFrameChanged)
	muzzlePart.CFrame = gunCF * CFrame.new(V.Muzzle * SC)
	if silencer and silencer.Transparency < 1 then
		silencer.CFrame = muzzlePart.CFrame * CFrame.new(0, 0, -(silencer.Size.Z / 2 - SIL_INSET))
	end
	local shown = S.sd and fxQuiet or fxPlain
	shown:place(gunCF * CFrame.new(V.Eject), vel)
	Cross.show("lines", spreadNow(hum), (S.reloading or S.anim or drawing()) and 0.35 or (1 - 0.6 * near) * (1 - sunk)) -- fades back while it cannot shoot
	if S.dropMag then
		S.dropMag = nil
		dropMag(cam * magV * rel[magPart], (cam * magV):VectorToWorldSpace(V.MagAxis))
	end

	-- right arm: the hand stays on the grip, the elbow stays with the body, so the forearm gives a little with every kick
	armR.CFrame = cam * Motion.arm(armRef, R_HALF, armRef * V3(0, -R_HALF * 1.5, 0), lp * 0.35, gunV * held)

	-- left arm: gun > pouch > new magazine > gun
	local l = math.clamp(left, 0, 1)
	local handL = gunV * (c and c.hand and c.hand:at(ct) or L_HAND)
	if l > 0 then
		local tm = math.max(t, ra.New)
		local carry = t >= ra.New and magV or base * CFrame.new(V.MagAxis * (sample(ra.magOut, tm, 0) * SC) + sample(ra.magOff, tm, ZERO) * SC)
		handL = handL:Lerp(carry * (V.MagGrip * SC), left) + (t < 0.6 and V.LeftAway * 0.3 or V3(-0.05, -0.05, 0.06)) * math.sin(math.pi * l)
	end
	if up < 1 then
		handL = L_LOW:Lerp(handL, up) + V3(-0.08, 0.02, 0) * math.sin(math.pi * math.clamp(up, 0, 1))
	elseif not S.gripped and not S.holsterAt then
		S.gripped = true
		onEvent("Regrip")
	end
	handL = handover:step(CFrame.new(handL), dt).Position
	local elbow = (V.LeftReloadShoulder - L_ELBOW) * Motion.smooth(l) + lp * 0.35
	armL.CFrame = cam * Motion.arm(L_REST, L_HALF * (1 - (V.LeftInset / HALF) * Motion.smooth(l)), L_ELBOW, elbow, handL)

	local shake = S.cam.p * Motion.shake + head:step(lean, dt, S.holsterAt)
	S.shake = CFrame.Angles(shake.X, shake.Y, 0) -- taken off again next frame; the roll goes away by itself (the camera script rebuilds it level)
	if not TUNE.viewCF then
		S.aim = camera.CFrame * S.shake -- the middle of what the player sees, bullets go there
		camera.CFrame *= S.shake * CFrame.Angles(0, 0, shake.Z)
	end
end)

Kit.carry(S, {
	names = TOOL_NAMES, mag = G.MagSize, reserve = G.Reserve, show = refreshAmmo,
	stop = function() -- the server gave it other rounds
		S.slideLock = false
		if S.reloading or S.anim then
			dropClip()
			S.reloading, S.anim, S.dropMag = false, nil, nil
			table.clear(S.events)
			handover:cut()
		end
	end,
	up = function(tool)
		S.slideLock = S.ammo <= 0
		equip(true, tool)
	end,
	down = function() equip(false) end,
	gone = function()
		if S.equipped or S.holsterAt then
			equip(false)
			S.next = nil
			level()
			holsterDone()
			folder.Parent = nil
		end
		S.slideLock = false
		refreshAmmo()
	end,
})
