-- THE HIT: corrections of the film LIGHT made by hand (ReplicatedStorage.ShotFix, Film puts them over Shots and the acting, which are made by film/lab). Owner, 29 Dec 2026: "check it frame by frame and fix every bug".
--   cams[shot] = keys like in Shots · arms[shot] = { who } both his arms hang, he does not reach through his own head
local V = Vector3.new
return {
	cams = {
		S03 = { -- from higher up: his arm no longer hides his face
			{ 0, V(-0.9, 5.95, -11.3), V(1.0, 3.95, -8.3), 37 },
			{ 2.7, V(-0.85, 5.9, -11.2), V(1.03, 3.98, -8.3), 36 },
			{ 4.4, V(-0.8, 5.6, -11.1), V(1.02, 4.2, -8.1), 35 },
		},
		S04 = { -- first the wheels, then the man who gets out, with his head
			{ 0, V(-0.75, 0.9, -7.378), V(-0.528, 1.5, 4), 19 },
			{ 1.5, V(-0.75, 0.9, -7.3), V(-0.45, 1.5, 4), 19 },
			{ 2.4, V(-0.75, 1.9, -7.2), V(0.6, 3, 4), 27 },
			{ 3.2, V(-0.75, 1.9, -7.2), V(0.6, 3.1, 4), 27 },
		},
		S07 = { -- the black door frame filled half of the picture
			{ 0, V(-4.7, 4.7, -19.5), V(-3.2, 4.1, -4), 27 },
			{ 4.6, V(-4.65, 4.7, -19.1), V(-3.2, 4.1, -4), 26 },
		},
		S12 = { -- the big man keeps his head, the lamp is not in his face
			{ 0, V(0.7, 8.1, -11.6), V(-3.0, 4.0, -4.6), 44 },
			{ 3.55, V(0.7, 8.05, -11.4), V(-2.9, 4.0, -4.6), 43 },
		},
		S14 = {
			{ 0, V(-4.4, 4.7, -18.5), V(-4.6, 4.45, -3.2), 18 },
			{ 1.5, V(-4.4, 4.7, -18.5), V(-4.6, 4.5, -3.2), 18 },
			{ 5.5, V(-4.4, 4.7, -18.3), V(-4.8, 4.6, -3.2), 14 },
		},
	},
	arms = { S06 = { "heavy" }, S12 = { "heavy" }, S15 = { "heavy" } },
}
