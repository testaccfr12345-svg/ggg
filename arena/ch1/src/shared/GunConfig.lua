-- THE HIT: the numbers of every gun (ReplicatedStorage.GunConfig, both sides).
-- Guns.<key> = { Name, Model, MagSize, Reserve, Damage = { Head, Torso, Limb }, Fade, Push, Range, FireGap, ... }. Guns.TOOLS[name of the Tool] = the same table: server and clients ask there
-- Guns.zone(part name) -> "Head" | "Torso" | "Limb", Guns.damage(G, zone, distance) -> number
local V = Vector3.new
local DEV = game:GetService("ReplicatedStorage"):GetAttribute("DevRounds") -- only in a place that was built with --dev: so many rounds with every gun
local function spare(n) -- rounds he carries beside the magazine when nobody gave him another number
	return DEV or n
end

-- One reload for both pistols (the tuner edits these keys live). Key = { time, value, kind }: no kind = keep moving through it,
-- "rest" = really stop there, "hit" = arrive fast and be stopped by contact.
-- Right wrist loads and tips the gun out, thumb drops the old magazine, the light gun floats in one hand while the left hand
-- fetches a new one, both meet, line up, push, seat; thumb frees the slide on the way back, left hand closes around the grip.
local function reloadAnim(empty)
	local slide = { { 0, 0 }, { 0.05, 0.3 }, { 0.13, 1, "hit" }, { 0.93, 1, "rest" }, { 0.985, 0, "hit" }, { 1.005, 0.06 }, { 1.03, 0, "hit" } }
	if empty then
		slide = { { 0, 1, "rest" }, { 0.93, 1, "rest" }, { 0.985, 0, "hit" }, { 1.005, 0.06 }, { 1.03, 0, "hit" } }
	end
	local events = { { 0.200, "MagRelease" }, { 0.280, "MagDrop" }, { 0.840, "MagIn" }, { 0.985, "SlideHome" }, { 1.070, "Regrip" } }
	return {
		Time = 1.3,
		New = 0.36, -- from here on the new magazine is in the left hand (still below the picture)
		gpos = { { 0.000, V(0.000, 0.000, 0.000) }, { 0.040, V(0.005, -0.012, 0.005) }, { 0.130, V(-0.006, 0.006, 0.016) }, { 0.210, V(-0.023, 0.024, 0.030) }, { 0.275, V(-0.020, 0.014, 0.034) }, { 0.360, V(-0.026, 0.040, 0.024) }, { 0.460, V(-0.018, 0.022, 0.030) }, { 0.570, V(-0.009, 0.006, 0.037) }, { 0.680, V(-0.008, -0.010, 0.031) }, { 0.765, V(-0.012, -0.018, 0.026) }, { 0.825, V(-0.019, 0.022, 0.030) }, { 0.895, V(-0.015, 0.006, 0.031) }, { 0.975, V(-0.009, 0.007, 0.018) }, { 1.090, V(0.002, -0.022, -0.003) }, { 1.200, V(0.000, 0.006, 0.001) }, { 1.300, V(0.000, 0.000, 0.000) } },
		ori = { { 0.000, V(0.000, 0.000, 0.000) }, { 0.040, V(-3.000, -3.000, 3.500) }, { 0.125, V(17.000, 16.000, 0.000) }, { 0.215, V(43.000, 41.000, -7.500) }, { 0.285, V(35.500, 43.500, -1.500) }, { 0.420, V(42.500, 47.000, -7.500) }, { 0.560, V(34.500, 40.500, -0.500) }, { 0.680, V(33.000, 45.500, -8.000) }, { 0.760, V(35.500, 46.500, -6.500) }, { 0.830, V(42.000, 43.000, -2.000) }, { 0.895, V(36.500, 42.500, -4.500) }, { 0.965, V(28.000, 31.000, -2.000) }, { 1.085, V(0.500, 1.500, 3.000) }, { 1.170, V(-3.200, -2.200, 2.200) }, { 1.300, V(0.000, 0.000, 0.000) } },
		-- the camera leans with the hands (degrees: pitch, yaw, roll)
		head = { { 0, V(0, 0, 0) }, { 0.09, V(-0.30, 0, -1.00) }, { 0.24, V(0.15, 0, -0.65) }, { 0.36, V(-0.30, 0, -0.35) }, { 0.52, V(-0.45, 0, -0.10) }, { 0.70, V(0.05, 0, -0.75) }, { 0.78, V(-0.15, 0, -0.85) }, { 0.90, V(0.25, 0, -0.60) }, { 1.03, V(0, 0, -0.10) }, { 1.13, V(0.10, 0, 0.22) }, { 1.27, V(0, 0, 0) } },
		pose = { { 0, 0 }, { 0.05, 0 }, { 0.23, 1.05 }, { 0.33, 0.97 }, { 0.60, 1.03 }, { 0.88, 1 }, { 1.11, -0.03 }, { 1.22, 0 } },
		slide = slide,
		left = { { 0, 0 }, { 0.04, 0.02 }, { 0.34, 1, "rest" }, { 0.865, 1, "rest" }, { 1.07, 0, "hit" } },
		magOut = { { 0.200, 0.000 }, { 0.280, 0.400, "hit" }, { 0.360, 0.480, "rest" }, { 0.620, 0.480, "rest" }, { 0.690, 0.410, "hit" }, { 0.725, 0.400 }, { 0.780, 0.250 }, { 0.840, 0.000, "hit" } },
		magOff = { { 0.280, V(0.000, 0.000, 0.000) }, { 0.360, V(-0.080, -1.480, -0.420) }, { 0.460, V(-0.075, -0.980, -0.160) }, { 0.560, V(-0.030, -0.330, 0.010) }, { 0.635, V(0.016, -0.045, -0.014) }, { 0.690, V(0.000, 0.000, 0.000), "rest" } },
		events = events,
		GunOnlyPos = V(-0.050, 0.040, 0.000),
		GunOnlyRot = V(-25.000, -16.000, 0.000),
		RightArmPos = V(0.07, -0.06, 0),
		RightArmRot = V(0, 15, -20),
	}
end

local Guns = {}

Guns.USP_Compact = {
	Name = "USP Compact",
	Model = "USP_Compact",
	Auto = false,
	MagSize = 12,
	Reserve = spare(36),
	Damage = { Head = 300, Torso = 34, Limb = 21 },
	Fade = { 80, 300, 0.65 },
	Push = 0.6,
	Range = 400,
	FireGap = 0.15,
	Spread = { Hip = 1.5, Aim = 0.2, Move = 0.6, Air = 2.5, PerShot = 0.8, Max = 4.5, Recover = 9 },
	Kick = {
		Pitch = 1.3, Yaw = 0.45, AimScale = 0.7,
		Back = 0.16, Rise = 10.5, Twist = 2.6, Roll = 3.4,
		Stiff = 190, Damp = 17, ViewStiff = 150, ViewDamp = 22,
	},
	SlideTime = { Back = 0.025, Forward = 0.055 },
	View = {
		Scale = 0.9,
		Hip = { Pos = V(0.34, -0.35, -1.3), Rot = V(2, 5, -4) },
		HipCF = CFrame.new(0.4732, -0.6413, -1.5983, 0.9998, 0, 0.0199, 0.0004, 0.9998, -0.019, -0.0199, 0.019, 0.9996),
		RightArmCF = CFrame.new(0.12, -0.0694, 1.2228, 0.9967, 0.0723, 0.036, 0.0413, -0.0732, -0.9965, -0.0694, 0.9947, -0.076),
		LeftArmCF = CFrame.new(-0.26, -0.5476, 0.9695, 0.839, -0.2843, 0.464, 0.3486, -0.3739, -0.8595, 0.4178, 0.8828, -0.2146),
		LeftShoulderCam = V(-0.3524, -1.6773, 0.3119),
		Aim = { Pos = V(0, -0.371, -1.05), Rot = V(0, 0, 0) },
		Sprint = { Pos = V(0.2, -0.5, -1.05), Rot = V(-24, 34, 12) },
		AimFov = 0.8,
		AimTime = 0.16,
		RightHand = V(0.030, -0.120, 0.400),
		RightInset = 0.3,
		RightShoulder = V(1.000, -1.450, -0.250),
		RightShoulderAim = V(0.75, -2.3, 0.2),
		LeftHand = V(-0.140, -0.270, 0.060),
		LeftInset = 0.22,
		LeftAway = V(-0.450, -1.300, 0.350),
		RightReloadShoulder = V(1.200, -1.400, -0.600),
		RightReloadHand = V(-0.120, -0.120, 0.300),
		LeftReloadShoulder = V(-0.700, -1.600, -0.700),
		LeftShoulder = V(-0.950, -1.500, -0.300),
		LeftRest = V(-0.6, -1.7, -0.9),
		LeftRestShoulder = V(-0.95, -3.6, -0.3),
		Muzzle = V(0, 0.325, -0.56),
		Eject = V(0.062, 0.309, -0.030), -- middle of the ejection port (studs, measured on the model)
		SlideTravel = 0.2,
		MagAxis = V(0, -0.978, 0.208),
		MagGrip = V(0, -0.36, 0.12),
	},
	-- how it is carried (GunMotion): light gun, quick hands
	Motion = {
		Life = { seed = 7, breathY = 0.0075, breathRot = V(0.0035, 0.0008, 0.0022) },
		Draw = { y = { 0, 1.95, 0.73 }, pitch = { 0.01, 2.35, 0.55 }, roll = { 0.06, 1.9, 0.56 } }, -- flicks up past the line and settles
		Join = 0.26, JoinWait = 0.05, -- left hand: how long it needs to the grip, how long it waits
		GunHz = 4.8, KnockHz = 6.4, Seat = 1, Slam = 1, Head = 1,
		-- shape of the kick (the strength is Kick above): share and speed of the wrists and of the arms, how far the hands rise, camera shiver
		Kick = { wrist = 0.53, wristHz = 6.3, wristZ = 0.36, arms = 0.52, armHz = 3.0, armZ = 0.74, lift = 0.020, shiver = V(0.30, 0, 0.35) }, -- like slow motion of a real .45 USP: up in 0.045 s, almost down at 0.13 s, then it lingers and settles
	},
	Groups = { Slide = "Slide", Magazine = "Mag" },
	Anims = {
		Draw = {
			Time = 0.42,
			pos = { { 0, V(0.06, -0.8, 0.3) }, { 0.42, V(0, 0, 0), "out" } },
			rot = { { 0, V(-42, 12, -18) }, { 0.42, V(0, 0, 0), "out" } },
		},
		ReloadTactical = reloadAnim(false),
		ReloadEmpty = reloadAnim(true),
	},
}

-- Desert Eagle .357 (Mark XIX): heavy, slow, big kick. Same pistol system as the USP (DeagleClient). Gold copy = Vargo's gun (same stats).
Guns.DesertEagle = {
	Name = "Desert Eagle",
	Model = "DesertEagle357",
	Auto = false,
	MagSize = 9,
	Reserve = spare(27),
	Damage = { Head = 400, Torso = 70, Limb = 45 },
	Fade = { 120, 450, 0.7 },
	Push = 1.6,
	Range = 450,
	FireGap = 0.3,
	Spread = { Hip = 1.8, Aim = 0.25, Move = 0.8, Air = 3, PerShot = 1.6, Max = 6, Recover = 6 },
	Kick = {
		Pitch = 2.8, Yaw = 0.7, AimScale = 0.7,
		Back = 0.32, Rise = 20, Twist = 4.5, Roll = 6,
		Stiff = 150, Damp = 14, ViewStiff = 110, ViewDamp = 17,
	},
	SlideTime = { Back = 0.032, Forward = 0.070 },
	View = {
		Scale = 0.9,
		Hip = { Pos = V(0.34, -0.35, -1.3), Rot = V(2, 5, -4) },
		HipCF = CFrame.new(0.4732, -0.5613, -1.5983, 0.9998, 0, 0.0199, 0.0004, 0.9998, -0.019, -0.0199, 0.019, 0.9996),
		RightArmCF = CFrame.new(0.12, -0.1694, 1.2528, 0.9967, 0.0723, 0.036, 0.0413, -0.0732, -0.9965, -0.0694, 0.9947, -0.076),
		LeftArmCF = CFrame.new(-0.26, -0.5476, 0.9695, 0.839, -0.2843, 0.464, 0.3486, -0.3739, -0.8595, 0.4178, 0.8828, -0.2146),
		LeftShoulderCam = V(-0.3524, -1.6773, 0.3119),
		Aim = { Pos = V(0, -0.371, -1.05), Rot = V(0, 0, 0) },
		Sprint = { Pos = V(0.2, -0.5, -1.05), Rot = V(-24, 34, 12) },
		AimFov = 0.8,
		AimTime = 0.16,
		RightHand = V(0.02, -0.1, 0.42),
		RightInset = 0.3,
		RightShoulder = V(1.000, -1.450, -0.250),
		RightShoulderAim = V(0.75, -2.3, 0.2),
		LeftHand = V(-0.14, -0.24, 0.16),
		LeftInset = 0.22,
		LeftAway = V(-0.450, -1.300, 0.350),
		RightReloadShoulder = V(1.200, -1.400, -0.600),
		RightReloadHand = V(-0.120, -0.120, 0.300),
		LeftReloadShoulder = V(-0.700, -1.600, -0.700),
		LeftShoulder = V(-0.950, -1.500, -0.300),
		LeftRest = V(-0.6, -1.7, -0.9),
		LeftRestShoulder = V(-0.95, -3.6, -0.3),
		Muzzle = V(-0.0075, 0.225, -0.565),
		Eject = V(0.046, 0.236, 0.100), -- middle of the opening when the slide is back
		SlideTravel = 0.22,
		MagAxis = V(0, -0.978, 0.208),
		MagGrip = V(-0.0075, -0.3, 0.3),
	},
	-- how it is carried (GunMotion): two kilos, everything takes a bit longer to start and to stop
	Motion = {
		Life = { seed = 13, breathY = 0.0085, breathRot = V(0.0045, 0.0010, 0.0028), lagHz = 1.75, lagZ = 0.68, inertia = 0.0032, sagRot = V(-0.030, -0.008, 0.022), sag = V(0, -0.018, 0.005) },
		Draw = { y = { 0, 1.95, 0.80 }, pitch = { 0.02, 2.1, 0.62 }, roll = { 0.08, 1.7, 0.58 } }, -- less swing up than a light gun, then a short sag
		Join = 0.28, JoinWait = 0.06,
		GunHz = 4.2, KnockHz = 5.4, Seat = 1.2, Slam = 1.6, Head = 1.25,
		-- fitted to slow motion of a real .50: up in 0.045 s, half way down at 0.1 s, held until 0.17 s, home at 0.3 s, small dip
		Kick = { wrist = 0.49, wristHz = 5.6, wristZ = 0.36, arms = 0.70, armHz = 1.75, armZ = 0.64, lift = 0.075, shiver = V(0.90, 0, 1.10) },
		-- what the weight adds to the reload (time, move / turn): pops up when the old magazine is gone, sags under the new one, drops low at the end
		AddPos = { { 0.27, V(0, 0, 0) }, { 0.36, V(0, 0.018, -0.004) }, { 0.48, V(0, 0, 0) }, { 0.60, V(0.004, -0.014, 0.004) }, { 0.70, V(0.002, -0.012, 0.003) }, { 0.78, V(-0.004, -0.020, 0) }, { 0.85, V(-0.003, 0.008, 0) }, { 0.95, V(0, 0, 0) }, { 1.09, V(0.003, -0.020, -0.004) }, { 1.20, V(0, -0.004, 0) }, { 1.30, V(0, 0, 0) } },
		AddRot = { { 0.27, V(0, 0, 0) }, { 0.36, V(3.5, 0, -1.5) }, { 0.48, V(0, 0, 0) }, { 0.70, V(-2, 0, 1) }, { 0.78, V(-3, 0.5, 1.5) }, { 0.85, V(2.5, -1, -4) }, { 0.95, V(0, 0, 0) }, { 1.09, V(-1.5, 0, 1.5) }, { 1.20, V(0, 0, 0) }, { 1.30, V(0, 0, 0) } },
	},
	Groups = { Slide = "Slide", Magazine = "Mag" },
	Anims = {
		Draw = {
			Time = 0.42,
			pos = { { 0, V(0.06, -0.8, 0.3) }, { 0.42, V(0, 0, 0), "out" } },
			rot = { { 0, V(-42, 12, -18) }, { 0.42, V(0, 0, 0), "out" } },
		},
		ReloadTactical = reloadAnim(false),
		ReloadEmpty = reloadAnim(true),
	},
}

Guns.AKM = {
	Name = "AKM",
	Model = "AKM",
	MagSize = 30,
	Reserve = spare(90),
	Damage = { Head = 300, Torso = 40, Limb = 26 },
	Fade = { 250, 1000, 0.8 },
	Push = 1,
	Range = 1000,
	FireGap = 0.1,
}

Guns.MiniUzi = {
	Name = "Mini Uzi",
	Model = "MiniUzi",
	MagSize = 32,
	Reserve = spare(96),
	Damage = { Head = 300, Torso = 27, Limb = 17 },
	Fade = { 60, 220, 0.55 },
	Push = 0.5,
	Range = 250,
	FireGap = 0.063,
}

Guns.R870 = {
	Name = "Remington 870",
	Model = "Remington870",
	MagSize = 6,
	Reserve = spare(24),
	Damage = { Head = 45, Torso = 17, Limb = 11 }, -- one of 8 pellets
	Pellets = 8,
	Fade = { 22, 90, 0.25 },
	Push = 3.2,
	Range = 300,
	FireGap = 0.45,
}

-- The rifle for the roofs: one in the chest is enough, also when he stands behind another man (Pierce = how many men one bullet goes through)
Guns.AWM = {
	Name = "AWM",
	Model = "AWM",
	MagSize = 5,
	Reserve = spare(15),
	Damage = { Head = 500, Torso = 160, Limb = 70 },
	Fade = { 900, 2000, 0.9 },
	Push = 3.0,
	Range = 2000,
	FireGap = 0.6, -- really about 1.6 s: the bolt
	Pierce = 2,
}

Guns.M4A1 = {
	Name = "M4A1",
	Model = "M4A1",
	MagSize = 30,
	Reserve = spare(90),
	Damage = { Head = 300, Torso = 34, Limb = 22 },
	Fade = { 220, 900, 0.8 },
	Push = 0.8,
	Range = 900,
	FireGap = 0.075,
}

-- Marco's knife. A slash and a stab. From behind the stab counts as head (KnifeClient)
Guns.Knife = { Name = "Knife", Damage = { Head = 60, Torso = 34, Limb = 24 }, Fade = { 50, 60, 1 }, Push = 0.5, Range = 9, FireGap = 0.30, Blade = true }
Guns.KnifeStab = { Name = "KnifeStab", Damage = { Head = 300, Torso = 80, Limb = 45 }, Fade = { 50, 60, 1 }, Push = 0.9, Range = 9, FireGap = 0.30, Blade = true }

Guns.TOOLS = {
	["USP Compact"] = Guns.USP_Compact, ["USP Compact SD"] = Guns.USP_Compact, AKM = Guns.AKM, ["Mini Uzi"] = Guns.MiniUzi, ["Remington 870"] = Guns.R870,
	["Desert Eagle"] = Guns.DesertEagle, ["Gold Desert Eagle"] = Guns.DesertEagle, AWM = Guns.AWM, M4A1 = Guns.M4A1, Knife = Guns.Knife,
}

-- What a bullet does to somebody with 100 health. One in the head kills with every gun (shotgun: three pellets).
-- AKM: 3 in the chest. M4A1: 3. USP: 3. Desert Eagle: 2. Uzi: 4. Shotgun: one shot from close up. AWM: 1. Arms and legs take about a third less.
-- Fade = full until the first distance, then weaker down to the last number at the second distance
local ZONE = { Head = "Head", HeadHitbox = "Head", Torso = "Torso", HumanoidRootPart = "Torso", UpperTorso = "Torso", LowerTorso = "Torso" }
function Guns.zone(part)
	return ZONE[part] or "Limb"
end
function Guns.damage(G, zone, dist)
	local f = G.Fade
	return G.Damage[zone] * (1 - (1 - f[3]) * math.clamp((dist - f[1]) / (f[2] - f[1]), 0, 1))
end

return Guns
