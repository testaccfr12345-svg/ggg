-- THE HIT: every sound as numbers (ReplicatedStorage.SoundData). Made by audio/tools/build.py, do not type in here. What the names are: audio/SOUNDS.md
local D = {}

D.id = { -- asset number of every file, 0 = not there: silent. After an upload: tools/assets.py, then build.py --tables
	HitMoves = 990000000534, -- 60.4 s, mono: foley of a gym bag, coats, shoes, a blade on wood and metal
	HitThings = 990000000535, -- 43.8 s, mono: doors, glass, metal, wood, boxes, bottles
	HitSteps = 137459509372459, -- 76.8 s, mono: footsteps
}

-- short and single sounds: at = where every take begins in its file, long = how long it is, contact = second in it when things touch, wobble = how much the speed may differ. near, far in studs, 0 = made for your own hands
D.pack = {
	fight_hit = { file = "HitMoves", volume = 1.072, near = 8, far = 60, contact = 0.02, wobble = 0.05, at = { 0, 0.65, 1.3, 1.95, 2.6 }, long = { 0.5, 0.498, 0.5, 0.472, 0.5 } },
	fight_high = { file = "HitMoves", volume = 1.155, near = 8, far = 60, contact = 0.02, wobble = 0.05, at = { 3.25, 3.8, 4.35, 4.9 }, long = { 0.38, 0.38, 0.38, 0.38 } },
	fight_block = { file = "HitMoves", volume = 1.259, near = 8, far = 50, contact = 0.02, wobble = 0.05, at = { 5.45, 6, 6.55 }, long = { 0.36, 0.36, 0.36 } },
	fight_swing = { file = "HitMoves", volume = 0.716, near = 6, far = 25, contact = 0.18, wobble = 0.05, at = { 7.1, 7.75, 8.4, 8.95, 9.6 }, long = { 0.5, 0.481, 0.399, 0.492, 0.387 } },
	fight_fence = { file = "HitMoves", volume = 1.012, near = 8, far = 70, contact = 0.03, wobble = 0.05, at = { 10.15, 11.85, 13.5 }, long = { 1.55, 1.495, 1.237 } },
	slam_wall = { file = "HitMoves", volume = 1.012, near = 8, far = 60, contact = 0.03, wobble = 0.05, at = { 14.9, 15.75, 16.6 }, long = { 0.7, 0.7, 0.615 } },
	slam_boom = { file = "HitMoves", volume = 0.961, near = 10, far = 80, contact = 0.03, wobble = 0.05, at = { 17.4, 19.15 }, long = { 1.594, 1.505 } },
	fight_fall = { file = "HitMoves", volume = 1.168, near = 8, far = 50, contact = 0.05, wobble = 0.05, at = { 20.85, 21.5, 22.5, 23.3 }, long = { 0.486, 0.85, 0.623, 0.564 } },
	hand_metal = { file = "HitMoves", volume = 0.432, near = 6, far = 35, contact = 0.03, wobble = 0.05, at = { 24.05, 24.65, 25.25 }, long = { 0.45, 0.45, 0.45 } },
	breath = { file = "HitMoves", volume = 0.114, near = 4, far = 12, contact = 0, wobble = 0.03, at = { 25.85, 27.2, 28.95, 30.1 }, long = { 1.152, 1.563, 0.951, 1.6 } },
	splash = { file = "HitMoves", volume = 1.023, near = 8, far = 50, contact = 0.05, wobble = 0.05, at = { 31.85, 32.9, 33.9 }, long = { 0.9, 0.827, 0.858 } },
	cloth_grab = { file = "HitMoves", volume = 0.606, near = 6, far = 25, contact = 0.1, wobble = 0.05, at = { 34.95, 35.6, 36.05, 36.5 }, long = { 0.49, 0.262, 0.268, 0.445 } },
	cloth_struggle = { file = "HitMoves", volume = 0.46, near = 6, far = 25, contact = 0, wobble = 0.05, at = { 37.1, 38.85 }, long = { 1.566, 1.576 } },
	leather_creak = { file = "HitMoves", volume = 0.305, near = 6, far = 20, contact = 0, wobble = 0.05, at = { 40.6, 42.05 }, long = { 1.293, 1.3 } },
	shoe_scuff = { file = "HitMoves", volume = 0.606, near = 6, far = 30, contact = 0.05, wobble = 0.05, at = { 43.5, 44, 44.5, 44.85 }, long = { 0.329, 0.317, 0.195, 0.407 } },
	knife_out = { file = "HitMoves", volume = 0.589, near = 6, far = 25, contact = 0.12, wobble = 0.05, at = { 45.45, 45.95, 46.4 }, long = { 0.313, 0.257, 0.374 } },
	knife_in = { file = "HitMoves", volume = 0.504, near = 6, far = 25, contact = 0.1, wobble = 0.05, at = { 46.95, 47.3 }, long = { 0.198, 0.305 } },
	knife_grip = { file = "HitMoves", volume = 0.236, near = 6, far = 20, contact = 0.05, wobble = 0.05, at = { 47.8, 48.4 }, long = { 0.416, 0.45 } },
	knife_pull = { file = "HitMoves", volume = 0.299, near = 6, far = 25, contact = 0.12, wobble = 0.05, at = { 49 }, long = { 0.426 } },
	knife_swish = { file = "HitMoves", volume = 0.359, near = 6, far = 25, contact = 0.12, wobble = 0.05, at = { 49.6, 50.2, 50.7 }, long = { 0.421, 0.338, 0.445 } },
	knife_metal = { file = "HitMoves", volume = 0.592, near = 8, far = 60, contact = 0.03, wobble = 0.05, at = { 51.3, 51.9 }, long = { 0.436, 0.456 } },
	knife_stone = { file = "HitMoves", volume = 0.813, near = 6, far = 45, contact = 0.08, wobble = 0.05, at = { 52.55, 53.5 }, long = { 0.796, 0.8 } },
	knife_wood = { file = "HitMoves", volume = 0.799, near = 14, far = 130, contact = 0.03, wobble = 0.05, at = { 54.45, 54.95, 55.5, 56.05 }, long = { 0.332, 0.369, 0.373, 0.357 } },
	knife_wood_out = { file = "HitMoves", volume = 0.737, near = 6, far = 30, contact = 0.1, wobble = 0.05, at = { 56.6, 57.15 }, long = { 0.37, 0.387 } },
	knife_body = { file = "HitMoves", volume = 1.012, near = 8, far = 45, contact = 0.02, wobble = 0.05, at = { 57.7, 58.25 }, long = { 0.4, 0.4 } },
	rope_cut = { file = "HitMoves", volume = 1.023, near = 8, far = 40, contact = 0.1, wobble = 0, at = { 58.8 }, long = { 1.447 } },
	prop_bottle = { file = "HitThings", volume = 1.029, near = 8, far = 60, contact = 0.03, wobble = 0.05, at = { 0, 0.8, 1.85, 2.5 }, long = { 0.607, 0.876, 0.472, 0.298 } },
	prop_bottle_break = { file = "HitThings", volume = 0.933, near = 8, far = 90, contact = 0.03, wobble = 0.05, at = { 2.95, 4.05, 5.15, 6 }, long = { 0.95, 0.906, 0.671, 0.903 } },
	prop_glass = { file = "HitThings", volume = 1.155, near = 12, far = 130, contact = 0.03, wobble = 0.05, at = { 7.1, 8.35, 9.5, 10.75 }, long = { 1.1, 0.969, 1.081, 0.859 } },
	prop_shards = { file = "HitThings", volume = 0.599, near = 6, far = 30, contact = 0.02, wobble = 0.05, at = { 11.8, 12.45, 12.95, 13.55 }, long = { 0.488, 0.302, 0.44, 0.561 } },
	prop_lamp = { file = "HitThings", volume = 1.035, near = 10, far = 100, contact = 0.03, wobble = 0.05, at = { 14.3, 15.35, 16.5 }, long = { 0.892, 1, 0.84 } },
	prop_can = { file = "HitThings", volume = 1.155, near = 8, far = 90, contact = 0.03, wobble = 0.05, at = { 17.5, 18.3, 19.05, 19.9 }, long = { 0.631, 0.58, 0.7, 0.586 } },
	prop_dumpster = { file = "HitThings", volume = 1, near = 10, far = 110, contact = 0.03, wobble = 0.05, at = { 20.65, 21.85, 23 }, long = { 1.05, 0.975, 1.036 } },
	prop_drum = { file = "HitThings", volume = 0.966, near = 8, far = 90, contact = 0.03, wobble = 0.05, at = { 24.2, 25.2, 26.25 }, long = { 0.835, 0.886, 0.831 } },
	hit_metal = { file = "HitThings", volume = 1.035, near = 8, far = 90, contact = 0.02, wobble = 0.05, at = { 27.25, 28.05, 28.85, 29.65, 30.45 }, long = { 0.65, 0.65, 0.65, 0.65, 0.65 } },
	sheet_clang = { file = "HitThings", volume = 0.989, near = 10, far = 100, contact = 0.04, wobble = 0.05, at = { 31.25, 32.7 }, long = { 1.278, 0.561 } },
	prop_box = { file = "HitThings", volume = 0.912, near = 8, far = 50, contact = 0.03, wobble = 0.05, at = { 33.45, 34, 34.8, 35.45 }, long = { 0.369, 0.633, 0.495, 0.639 } },
	prop_wood = { file = "HitThings", volume = 1.023, near = 8, far = 70, contact = 0.03, wobble = 0.05, at = { 36.25, 37.3, 38.1, 39.1 }, long = { 0.862, 0.63, 0.803, 0.888 } },
	prop_door = { file = "HitThings", volume = 1.012, near = 10, far = 90, contact = 0.1, wobble = 0.02, at = { 40.15, 41.45, 42.5 }, long = { 1.123, 0.86, 1.24 } },
	step_concrete = { file = "HitSteps", volume = 0.5, near = 7, far = 70, contact = 0.02, wobble = 0.05, at = { 0, 0.8, 1.6, 2.4, 3.2, 4, 4.8, 5.6 }, long = { 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6 } },
	step_tile = { file = "HitSteps", volume = 0.42, near = 7, far = 70, contact = 0.02, wobble = 0.05, at = { 6.4, 7.2, 8, 8.8, 9.6, 10.4, 11.2, 12 }, long = { 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6 } },
	step_wood = { file = "HitSteps", volume = 0.45, near = 7, far = 70, contact = 0.02, wobble = 0.05, at = { 12.8, 13.6, 14.4, 15.2, 16, 16.8, 17.6, 18.4 }, long = { 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6 } },
	step_metal = { file = "HitSteps", volume = 0.42, near = 7, far = 70, contact = 0.02, wobble = 0.05, at = { 19.2, 20, 20.8, 21.6, 22.4, 23.2, 24, 24.8 }, long = { 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6 } },
	step_gravel = { file = "HitSteps", volume = 0.4, near = 7, far = 70, contact = 0.02, wobble = 0.05, at = { 25.6, 26.4, 27.2, 28, 28.8, 29.6, 30.4, 31.2 }, long = { 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6 } },
	step_water = { file = "HitSteps", volume = 0.42, near = 7, far = 70, contact = 0.02, wobble = 0.05, at = { 32, 32.8, 33.6, 34.4, 35.2, 36, 36.8, 37.6 }, long = { 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6 } },
	step_grass = { file = "HitSteps", volume = 0.62, near = 7, far = 70, contact = 0.02, wobble = 0.05, at = { 38.4, 39.2, 40, 40.8, 41.6, 42.4, 43.2, 44 }, long = { 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6 } },
	step_dirt = { file = "HitSteps", volume = 0.65, near = 7, far = 70, contact = 0.02, wobble = 0.05, at = { 44.8, 45.6, 46.4, 47.2, 48, 48.8, 49.6, 50.4 }, long = { 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6 } },
	step_sand = { file = "HitSteps", volume = 0.62, near = 7, far = 70, contact = 0.02, wobble = 0.05, at = { 51.2, 52, 52.8, 53.6, 54.4, 55.2, 56, 56.8 }, long = { 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6 } },
	step_snow = { file = "HitSteps", volume = 0.48, near = 7, far = 70, contact = 0.02, wobble = 0.05, at = { 57.6, 58.4, 59.2, 60, 60.8, 61.6, 62.4, 63.2 }, long = { 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6 } },
	step_carpet = { file = "HitSteps", volume = 0.7, near = 7, far = 70, contact = 0.02, wobble = 0.05, at = { 64, 64.8, 65.6, 66.4, 67.2, 68, 68.8, 69.6 }, long = { 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6 } },
	step_gear = { file = "HitSteps", volume = 0.6, near = 7, far = 70, contact = 0.02, wobble = 0.05, at = { 70.4, 71.2, 72, 72.8, 73.6, 74.4, 75.2, 76 }, long = { 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6 } },
}

-- loops: from, to = LoopRegion in the file. Without near and far: in your head
D.loop = {
}

-- the intro film: a line of Cues.lua > what sounds. Volume = loud of the line x k
D.film = {
	knife_fold = { pack = "knife_grip", take = { 1 }, speed = 1, k = 0.93 },
	boot_heavy = { pack = "step_concrete", take = { 1, 2, 3, 4, 5, 6, 7, 8 }, speed = 0.92, k = 1.78 },
	boot_heel = { pack = "step_concrete", take = { 1, 2, 3, 4, 5, 6, 7, 8 }, speed = 0.97, k = 1.78 },
	boot_giant = { pack = "step_concrete", take = { 1, 2, 3, 4, 5, 6, 7, 8 }, speed = 0.82, k = 1.78 },
	breath_out = { pack = "breath", take = { 2 }, speed = 1, k = 0.9 },
	steps_wet = { pack = "step_water", take = { 1, 2, 3, 4, 5, 6, 7, 8 }, speed = 1, k = 1.41 },
}
D.filmLong = { -- names of loops: Mix.make(name) gives the Sound
}

return D
