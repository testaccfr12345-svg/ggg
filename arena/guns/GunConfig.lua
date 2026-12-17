local V = Vector3.new

local R_POS = V(-0.4, 0.44, 0.22)
local R_ROT = V(25, 62, -12)
local R_FAR = V(0, -1.5, -0.6)

local function reloadAnim(empty)
	local events = { { 0.26, "MagDrop" }, { 1.12, "MagIn" } }
	if empty then
		table.insert(events, { 1.22, "SlideRelease" })
	end
	return {
		Time = 1.85,
		pos = { { 0, V(0, 0, 0) }, { 0.28, R_POS, "out" }, { 0.62, R_POS + V(0.01, -0.012, 0) }, { 1.1, R_POS + V(0.015, -0.02, 0) }, { 1.15, R_POS + V(0.015, 0.02, 0), "out" }, { 1.3, R_POS + V(0.01, -0.01, 0) }, { 1.82, V(0, 0, 0), "smooth" } },
		ori = { { 0, V(0, 0, 0) }, { 0.28, R_ROT, "out" }, { 0.62, R_ROT + V(-2, 1, 2) }, { 1.1, R_ROT + V(-3, 2, 3) }, { 1.16, R_ROT + V(2, 2, 3), "out" }, { 1.32, R_ROT }, { 1.82, V(0, 0, 0), "smooth" } },
		rik = { { 0, 0 }, { 0.22, 1 }, { 1.4, 1 }, { 1.8, 0, "smooth" } },
		away = { { 0, 0 }, { 0.24, 1, "in" }, { 0.5, 1 }, { 0.51, 0 } },
		left = { { 0.5, 0 }, { 0.51, 1 }, { 1.2, 1 }, { 1.6, 0, "smooth" } },
		magShow = { { 0, 1 }, { 0.26, 0 }, { 0.5, 1 } },
		magOut = { { 0.26, 0 }, { 0.27, 0.45 }, { 0.98, 0.45 }, { 1.12, 0, "in" } },
		magOff = { { 0.26, V(0, 0, 0) }, { 0.27, R_FAR }, { 0.51, R_FAR }, { 0.98, V(0, 0, 0), "out" } },
		events = events,
	}
end

local Guns = {}

Guns.USP_Compact = {
	Name = "USP Compact",
	Model = "USP_Compact",
	Auto = false,
	MagSize = 12,
	Reserve = 36,
	Damage = 25,
	HeadDamage = 60,
	Range = 400,
	FireGap = 0.15,
	Spread = { Hip = 1.5, Aim = 0.2, Move = 1.2, Air = 2.5, PerShot = 0.8, Max = 4.5, Recover = 9 },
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
		RightHand = V(0.03, -0.12, 0.4),
		RightInset = 0.3,
		RightShoulder = V(1.0, -1.45, -0.25),
		RightShoulderAim = V(0.75, -2.3, 0.2),
		LeftHand = V(-0.14, -0.27, 0.06),
		LeftInset = 0.22,
		LeftAway = V(-0.45, -1.3, 0.35),
		RightReloadShoulder = V(1.45, -1.05, -0.7),
		RightReloadHand = V(-0.12, -0.12, 0.3),
		LeftReloadShoulder = V(-0.7, -1.6, -0.7),
		LeftShoulder = V(-0.95, -1.5, -0.3),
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

Guns.AKM = {
	Name = "AKM",
	Model = "AKM",
	Damage = 30,
	HeadDamage = 90,
	Range = 1000,
	FireGap = 0.1,
}

return Guns
