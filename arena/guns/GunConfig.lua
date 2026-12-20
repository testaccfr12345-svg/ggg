local V = Vector3.new

local R_POS = V(-0.02, 0.02, 0.03)
local R_ROT = V(40, 42, -4)
local R_FAR = V(0, -1.5, -0.6)

local function reloadAnim(empty)
	local events = { { 0.200, "MagRelease" }, { 0.280, "MagDrop" }, { 0.840, "MagIn" } }
	local home = { { 0.94, 1 }, { 1.0, 0, "in" }, { 1.025, 0.07, "out" }, { 1.05, 0, "in" } }
	local slide = { { 0, 0 }, { 0.14, 1, "out" } }
	if empty then
		slide = { { 0, 1 } }
	end
	for _, k in ipairs(home) do
		table.insert(slide, k)
	end
	table.insert(events, { 1.000, "SlideHome" })
	return {
		Time = 1.3,
		gpos = { { 0.000, V(0.000, 0.000, 0.000) }, { 0.040, V(0.004, -0.008, 0.004) }, { 0.240, V(-0.020, 0.020, 0.030), "smooth" }, { 0.600, V(-0.016, 0.014, 0.030), "smooth" }, { 0.800, V(-0.014, 0.000, 0.030), "smooth" }, { 0.870, V(-0.016, 0.016, 0.030), "out" }, { 1.150, V(0.000, 0.000, 0.000), "smooth" } },
		ori = { { 0.000, V(0.000, 0.000, 0.000) }, { 0.040, V(-2.000, -2.000, 2.000) }, { 0.260, V(40.000, 42.000, -4.000), "smooth" }, { 0.600, V(38.000, 44.000, -3.000), "smooth" }, { 0.800, V(36.000, 45.000, -6.000), "smooth" }, { 0.880, V(39.000, 44.000, -4.000), "out" }, { 1.190, V(0.000, 0.000, 0.000), "smooth" } },
		slide = slide,
		pose = { { 0, 0 }, { 0.04, 0 }, { 0.26, 1 }, { 0.87, 1 }, { 1.2, 0 } },
		away = { { 0, 0 }, { 0.16, 1, "in" }, { 0.38, 1 }, { 0.39, 0 } },
		left = { { 0.38, 0 }, { 0.39, 1 }, { 0.86, 1 }, { 1.06, 0 } },
		magShow = { { 0, 1 }, { 0.28, 0 }, { 0.38, 1 } },
		magOut = { { 0.200, 0.000 }, { 0.280, 0.350, "in" }, { 0.290, 0.450 }, { 0.680, 0.450 }, { 0.760, 0.400 }, { 0.840, 0.000, "in" } },
		magOff = { { 0.280, V(0.000, 0.000, 0.000) }, { 0.290, V(0.000, -1.500, -0.600) }, { 0.390, V(0.000, -1.500, -0.600) }, { 0.560, V(0.000, -0.244, 0.052), "out" }, { 0.680, V(0.000, 0.000, 0.000), "smooth" } },
		events = events,
		GunOnlyPos = V(-0.050, 0.040, 0.000),
		GunOnlyRot = V(-25.000, -16.000, 0.000),
		RightArmPos = V(0.07, -0.06, 0),
		RightArmRot = V(0, 15, -20),
		events = events,
	}
end

local Guns = {}

Guns.USP_Compact = {
	Name = "USP Compact",
	Model = "USP_Compact",
	Auto = false,
	MagSize = 12,
	Reserve = 500,
	Damage = 25,
	HeadDamage = 60,
	Range = 400,
	FireGap = 0.15,
	Spread = { Hip = 1.5, Aim = 0.2, Move = 0.6, Air = 2.5, PerShot = 0.8, Max = 4.5, Recover = 9 },
	Kick = {
		Pitch = 1.3, Yaw = 0.45, AimScale = 0.7,
		Back = 0.11, Rise = 7.5, Twist = 1.8, Roll = 2.2,
		Stiff = 190, Damp = 17, ViewStiff = 150, ViewDamp = 22,
	},
	SlideTime = { Back = 0.035, Forward = 0.07 },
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
		Eject = V(0.12, 0.36, 0.02),
		SlideTravel = 0.2,
		MagAxis = V(0, -0.978, 0.208),
		MagGrip = V(0, -0.36, 0.12),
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
	Reserve = 500,
	Damage = 55,
	HeadDamage = 130,
	Range = 450,
	FireGap = 0.3,
	Spread = { Hip = 1.8, Aim = 0.25, Move = 0.8, Air = 3, PerShot = 1.6, Max = 6, Recover = 6 },
	Kick = {
		Pitch = 2.8, Yaw = 0.7, AimScale = 0.7,
		Back = 0.2, Rise = 13, Twist = 3, Roll = 3.6,
		Stiff = 150, Damp = 14, ViewStiff = 110, ViewDamp = 17,
	},
	SlideTime = { Back = 0.045, Forward = 0.09 },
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
		Eject = V(0.1, 0.27, -0.02),
		SlideTravel = 0.22,
		MagAxis = V(0, -0.978, 0.208),
		MagGrip = V(-0.0075, -0.3, 0.3),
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
	Damage = 30,
	HeadDamage = 90,
	Range = 1000,
	FireGap = 0.1,
}

Guns.MiniUzi = {
	Name = "Mini Uzi",
	Model = "MiniUzi",
	Damage = 14,
	HeadDamage = 28,
	Range = 250,
	FireGap = 0.063,
}

Guns.R870 = {
	Name = "Remington 870",
	Model = "Remington870",
	Damage = 12,
	HeadDamage = 22,
	Pellets = 8,
	Falloff = { Full = 25, Zero = 100, Floor = 0.3 },
	Range = 300,
	FireGap = 0.45,
}

return Guns
