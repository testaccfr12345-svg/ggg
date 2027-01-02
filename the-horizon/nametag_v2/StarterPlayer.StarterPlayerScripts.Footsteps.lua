-- Footsteps: ONE client script (LocalScript in StarterPlayer > StarterPlayerScripts) - the steps of every player's
-- character, by what each foot comes down on. (2026-11-21)
--
-- Each material has its own set of steps (2026-11-22: uglyburger0's footstep set - Roblox's own recorded steps, one
-- step per sound; the user's choice over the ElevenLabs takes in "Sounds/Footsteps"): each step plays one of them
-- picked at random, a little faster or slower each time - no two steps sound quite the same. A step plays the moment a foot comes down: the foot's swing
-- forward / back under the body is followed, so it keeps time with the walk / run animation whatever the speed. A
-- jump's landing is a heavier step. Crouching (WalkSpeed 9 or less) the steps are quieter.
-- On a material with no takes yet, Roblox's own running sound is left as it is; on one with takes it's muted.
--
-- STEP_SOUNDS: { id = the uploaded Roblox audio ("rbxassetid://0" = not uploaded yet: skipped), steps = the steps in
-- the file ({ start, stop } in seconds), vol = loudness (vol * 0.5 is used), rate = played faster / slower }

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local STEP_SOUNDS = {
	swimtread = {
		{ id = "rbxassetid://132675497664021", vol = 0.75, rate = 0.8, eq = { -4, 0, 0 }, -- Swim6 slowed
			steps = { { 0, 15 } } },
		{ id = "rbxassetid://130440246164673", vol = 0.9, rate = 0.8, eq = { -4, 0, 0 }, -- Swim7 slowed
			steps = { { 0, 15 } } },
	},
	swimstroke = {
		{ id = "rbxassetid://116490130439190", vol = 1.4, eq = { 0, 3, 6 }, -- Stroke1
			steps = { { 0.1, 1.3 } } },
		{ id = "rbxassetid://92542417919825", vol = 1.2, eq = { 0, 2, 4 }, -- Stroke2
			steps = { { 0.14, 1.45 } } },
		{ id = "rbxassetid://109022533268789", vol = 1, eq = { 0, 2, 4 }, -- Stroke3
			steps = { { 0.02, 1.1 } } },
		{ id = "rbxassetid://109092724689696", vol = 1.4, eq = { 0, 3, 5 }, -- Stroke4
			steps = { { 0.18, 1.32 } } },
	},
	swimjump = {
		{ id = "rbxassetid://77604317238276", vol = 2, eq = { 0, 0, 1 }, -- Jump1
			steps = { { 0, 1.55 } } },
		{ id = "rbxassetid://111345539537040", vol = 2.2, -- Jump2
			steps = { { 0, 1.3 } } },
		{ id = "rbxassetid://71472092339256", vol = 2.4, eq = { -4, 1, 2 }, -- Jump3
			steps = { { 0, 1.45 } } },
	},
	swimmove = {
		{ id = "rbxassetid://132675497664021", vol = 1.3, eq = { 0, 4, 7 }, -- Swim6
			steps = { { 0, 15 } } },
		{ id = "rbxassetid://130440246164673", vol = 1.1, eq = { 0, 4, 7 }, -- Swim7
			steps = { { 0, 15 } } },
	},
	rock = {
		{ id = "rbxassetid://9126746167", vol = 1.3, -- Concrete 1
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126746098", vol = 1.3, -- Concrete 2
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126745995", vol = 1.3, -- Concrete 3
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126745877", vol = 1.3, -- Concrete 4
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126745774", vol = 1.3, -- Concrete 5
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126745574", vol = 1.3, -- Concrete 6
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126745336", vol = 1.3, -- Concrete 7
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126745241", vol = 1.3, -- Concrete 8
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126745445", vol = 1.3, -- Concrete 9
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126745052", vol = 1.3, -- Concrete 10
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126745141", vol = 1.3, -- Concrete 11
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126745676", vol = 1.3, -- Concrete 12
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126744969", vol = 1.3, -- Concrete 13
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126744894", vol = 1.3, -- Concrete 14
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126744639", vol = 1.3, -- Concrete 15
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126744789", vol = 1.3, -- Concrete 16
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126744481", vol = 1.3, -- Concrete 17
			steps = { { 0, 0.58 } } },
	},
	grass = {
		{ id = "rbxassetid://9126742396", vol = 0.8, -- Grass 1
			steps = { { 0, 0.37 } } },
		{ id = "rbxassetid://9126741427", vol = 0.8, -- Grass 2
			steps = { { 0, 0.31 } } },
		{ id = "rbxassetid://9126742333", vol = 0.8, -- Grass 3
			steps = { { 0, 0.34 } } },
		{ id = "rbxassetid://9126742215", vol = 0.8, -- Grass 4
			steps = { { 0, 0.3 } } },
		{ id = "rbxassetid://9126742271", vol = 0.8, -- Grass 5
			steps = { { 0, 0.34 } } },
		{ id = "rbxassetid://9126742031", vol = 0.8, -- Grass 6
			steps = { { 0, 0.29 } } },
		{ id = "rbxassetid://9126741934", vol = 0.8, -- Grass 7
			steps = { { 0, 0.26 } } },
		{ id = "rbxassetid://9126742105", vol = 0.8, -- Grass 8
			steps = { { 0, 0.36 } } },
		{ id = "rbxassetid://9126741826", vol = 0.8, -- Grass 9
			steps = { { 0, 0.47 } } },
		{ id = "rbxassetid://9126741594", vol = 0.8, -- Grass 10
			steps = { { 0, 0.31 } } },
		{ id = "rbxassetid://9126741512", vol = 0.8, -- Grass 11
			steps = { { 0, 0.3 } } },
		{ id = "rbxassetid://9126741741", vol = 0.8, -- Grass 12
			steps = { { 0, 0.37 } } },
		{ id = "rbxassetid://9126741674", vol = 0.8, -- Grass 13
			steps = { { 0, 0.3 } } },
	},
	sand = {
		{ id = "rbxassetid://9126733118", vol = 1.85, -- Sand 1
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126733408", vol = 1.85, -- Sand 2
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126733225", vol = 1.85, -- Sand 3
			steps = { { 0, 0.77 } } },
		{ id = "rbxassetid://9126732675", vol = 1.85, -- Sand 4
			steps = { { 0, 0.77 } } },
		{ id = "rbxassetid://9126732571", vol = 1.85, -- Sand 5
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126732962", vol = 1.85, -- Sand 6
			steps = { { 0, 0.77 } } },
		{ id = "rbxassetid://9126732457", vol = 1.85, -- Sand 7
			steps = { { 0, 0.77 } } },
		{ id = "rbxassetid://9126732862", vol = 1.85, -- Sand 8
			steps = { { 0, 0.77 } } },
		{ id = "rbxassetid://9126732776", vol = 1.85, -- Sand 9
			steps = { { 0, 1.02 } } },
		{ id = "rbxassetid://9126732334", vol = 1.85, -- Sand 10
			steps = { { 0, 0.77 } } },
		{ id = "rbxassetid://9126732253", vol = 1.85, -- Sand 11
			steps = { { 0, 0.84 } } },
	},
	slate = {
		{ id = "rbxassetid://9126746167", vol = 1.3, -- Concrete 1
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126746098", vol = 1.3, -- Concrete 2
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126745995", vol = 1.3, -- Concrete 3
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126745877", vol = 1.3, -- Concrete 4
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126745774", vol = 1.3, -- Concrete 5
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126745574", vol = 1.3, -- Concrete 6
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126745336", vol = 1.3, -- Concrete 7
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126745241", vol = 1.3, -- Concrete 8
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126745445", vol = 1.3, -- Concrete 9
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126745052", vol = 1.3, -- Concrete 10
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126745141", vol = 1.3, -- Concrete 11
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126745676", vol = 1.3, -- Concrete 12
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126744969", vol = 1.3, -- Concrete 13
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126744894", vol = 1.3, -- Concrete 14
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126744639", vol = 1.3, -- Concrete 15
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126744789", vol = 1.3, -- Concrete 16
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126744481", vol = 1.3, -- Concrete 17
			steps = { { 0, 0.58 } } },
	},
	leafgrass = {
		{ id = "rbxassetid://9126742396", vol = 0.8, -- Grass 1
			steps = { { 0, 0.37 } } },
		{ id = "rbxassetid://9126741427", vol = 0.8, -- Grass 2
			steps = { { 0, 0.31 } } },
		{ id = "rbxassetid://9126742333", vol = 0.8, -- Grass 3
			steps = { { 0, 0.34 } } },
		{ id = "rbxassetid://9126742215", vol = 0.8, -- Grass 4
			steps = { { 0, 0.3 } } },
		{ id = "rbxassetid://9126742271", vol = 0.8, -- Grass 5
			steps = { { 0, 0.34 } } },
		{ id = "rbxassetid://9126742031", vol = 0.8, -- Grass 6
			steps = { { 0, 0.29 } } },
		{ id = "rbxassetid://9126741934", vol = 0.8, -- Grass 7
			steps = { { 0, 0.26 } } },
		{ id = "rbxassetid://9126742105", vol = 0.8, -- Grass 8
			steps = { { 0, 0.36 } } },
		{ id = "rbxassetid://9126741826", vol = 0.8, -- Grass 9
			steps = { { 0, 0.47 } } },
		{ id = "rbxassetid://9126741594", vol = 0.8, -- Grass 10
			steps = { { 0, 0.31 } } },
		{ id = "rbxassetid://9126741512", vol = 0.8, -- Grass 11
			steps = { { 0, 0.3 } } },
		{ id = "rbxassetid://9126741741", vol = 0.8, -- Grass 12
			steps = { { 0, 0.37 } } },
		{ id = "rbxassetid://9126741674", vol = 0.8, -- Grass 13
			steps = { { 0, 0.3 } } },
	},
	snow = {
		{ id = "rbxassetid://9126732128", vol = 1.45, -- Snow 1
			steps = { { 0, 0.89 } } },
		{ id = "rbxassetid://9126731099", vol = 1.45, -- Snow 2
			steps = { { 0, 0.89 } } },
		{ id = "rbxassetid://9126732016", vol = 1.45, -- Snow 3
			steps = { { 0, 0.66 } } },
		{ id = "rbxassetid://9126731951", vol = 1.45, -- Snow 4
			steps = { { 0, 0.75 } } },
		{ id = "rbxassetid://9126731877", vol = 1.45, -- Snow 5
			steps = { { 0, 0.76 } } },
		{ id = "rbxassetid://9126731632", vol = 1.45, -- Snow 6
			steps = { { 0, 0.59 } } },
		{ id = "rbxassetid://9126731493", vol = 1.45, -- Snow 7
			steps = { { 0, 0.74 } } },
		{ id = "rbxassetid://9126731343", vol = 1.45, -- Snow 8
			steps = { { 0, 0.66 } } },
		{ id = "rbxassetid://9126731790", vol = 1.45, -- Snow 9
			steps = { { 0, 0.89 } } },
		{ id = "rbxassetid://9126731243", vol = 1.45, -- Snow 10
			steps = { { 0, 0.76 } } },
		{ id = "rbxassetid://9126731169", vol = 1.45, -- Snow 11
			steps = { { 0, 0.89 } } },
		{ id = "rbxassetid://9126730861", vol = 1.45, -- Snow 12
			steps = { { 0, 0.59 } } },
	},
	ice = {
		{ id = "rbxassetid://9126742971", vol = 2.2, -- Glass 1
			steps = { { 0, 0.34 } } },
		{ id = "rbxassetid://9126742461", vol = 2.2, -- Glass 2
			steps = { { 0, 0.35 } } },
		{ id = "rbxassetid://9126742875", vol = 2.2, -- Glass 3
			steps = { { 0, 0.39 } } },
		{ id = "rbxassetid://9126742786", vol = 2.2, -- Glass 4
			steps = { { 0, 0.37 } } },
		{ id = "rbxassetid://9126743193", vol = 2.2, -- Glass 5
			steps = { { 0, 0.34 } } },
		{ id = "rbxassetid://9126742680", vol = 2.2, -- Glass 6
			steps = { { 0, 0.4 } } },
		{ id = "rbxassetid://9126742582", vol = 2.2, -- Glass 7
			steps = { { 0, 0.37 } } },
		{ id = "rbxassetid://9126742510", vol = 2.2, -- Glass 8
			steps = { { 0, 0.37 } } },
	},
	wood = {
		{ id = "rbxassetid://9126931624", vol = 0.75, -- Wood 1
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126931515", vol = 0.75, -- Wood 2
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126931417", vol = 0.75, -- Wood 3
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126931322", vol = 0.75, -- Wood 4
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126931699", vol = 0.75, -- Wood 5
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126931235", vol = 0.75, -- Wood 6
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126931169", vol = 0.75, -- Wood 7
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126931026", vol = 0.75, -- Wood 8
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126930953", vol = 0.75, -- Wood 9
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126930885", vol = 0.75, -- Wood 10
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126930789", vol = 0.75, -- Wood 11
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126930647", vol = 0.75, -- Wood 12
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126930516", vol = 0.75, -- Wood 13
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126930598", vol = 0.75, -- Wood 14
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126930718", vol = 0.75, -- Wood 15
			steps = { { 0, 0.77 } } },
	},
	metal = {
		{ id = "rbxassetid://9126736470", vol = 1.1, -- Metal_Solid 1
			steps = { { 0, 0.47 } } },
		{ id = "rbxassetid://9126734921", vol = 1.1, -- Metal_Solid 2
			steps = { { 0, 0.55 } } },
		{ id = "rbxassetid://9126736274", vol = 1.1, -- Metal_Solid 3
			steps = { { 0, 0.44 } } },
		{ id = "rbxassetid://9126736354", vol = 1.1, -- Metal_Solid 4
			steps = { { 0, 0.38 } } },
		{ id = "rbxassetid://9126736186", vol = 1.1, -- Metal_Solid 5
			steps = { { 0, 0.4 } } },
		{ id = "rbxassetid://9126736049", vol = 1.1, -- Metal_Solid 6
			steps = { { 0, 0.46 } } },
		{ id = "rbxassetid://9126735913", vol = 1.1, -- Metal_Solid 7
			steps = { { 0, 0.56 } } },
		{ id = "rbxassetid://9126735734", vol = 1.1, -- Metal_Solid 8
			steps = { { 0, 0.62 } } },
		{ id = "rbxassetid://9126735546", vol = 1.1, -- Metal_Solid 9
			steps = { { 0, 0.56 } } },
		{ id = "rbxassetid://9126735474", vol = 1.1, -- Metal_Solid 10
			steps = { { 0, 0.47 } } },
		{ id = "rbxassetid://9126735265", vol = 1.1, -- Metal_Solid 11
			steps = { { 0, 0.57 } } },
		{ id = "rbxassetid://9126735374", vol = 1.1, -- Metal_Solid 12
			steps = { { 0, 0.48 } } },
		{ id = "rbxassetid://9126735161", vol = 1.1, -- Metal_Solid 13
			steps = { { 0, 0.5 } } },
		{ id = "rbxassetid://9126735028", vol = 1.1, -- Metal_Solid 14
			steps = { { 0, 0.53 } } },
		{ id = "rbxassetid://9126735089", vol = 1.1, -- Metal_Solid 15
			steps = { { 0, 0.56 } } },
		{ id = "rbxassetid://9126734972", vol = 1.1, -- Metal_Solid 16
			steps = { { 0, 0.54 } } },
	},
	grate = {
		{ id = "rbxassetid://9126737728", vol = 1, -- Metal_Grate 1
			steps = { { 0, 1.01 } } },
		{ id = "rbxassetid://9126736554", vol = 1, -- Metal_Grate 2
			steps = { { 0, 0.93 } } },
		{ id = "rbxassetid://9126737597", vol = 1, -- Metal_Grate 3
			steps = { { 0, 0.91 } } },
		{ id = "rbxassetid://9126737668", vol = 1, -- Metal_Grate 4
			steps = { { 0, 0.94 } } },
		{ id = "rbxassetid://9126737506", vol = 1, -- Metal_Grate 5
			steps = { { 0, 0.84 } } },
		{ id = "rbxassetid://9126737412", vol = 1, -- Metal_Grate 6
			steps = { { 0, 0.86 } } },
		{ id = "rbxassetid://9126737315", vol = 1, -- Metal_Grate 7
			steps = { { 0, 0.92 } } },
		{ id = "rbxassetid://9126737212", vol = 1, -- Metal_Grate 8
			steps = { { 0, 0.9 } } },
		{ id = "rbxassetid://9126736947", vol = 1, -- Metal_Grate 9
			steps = { { 0, 0.88 } } },
		{ id = "rbxassetid://9126737081", vol = 1, -- Metal_Grate 10
			steps = { { 0, 0.88 } } },
		{ id = "rbxassetid://9126736863", vol = 1, -- Metal_Grate 11
			steps = { { 0, 0.84 } } },
		{ id = "rbxassetid://9126736806", vol = 1, -- Metal_Grate 12
			steps = { { 0, 0.93 } } },
		{ id = "rbxassetid://9126736642", vol = 1, -- Metal_Grate 13
			steps = { { 0, 0.84 } } },
		{ id = "rbxassetid://9126736721", vol = 1, -- Metal_Grate 14
			steps = { { 0, 0.86 } } },
	},
	dirt = {
		{ id = "rbxassetid://9126744390", vol = 1.1, -- Dirt 1
			steps = { { 0, 0.77 } } },
		{ id = "rbxassetid://9126744718", vol = 1.1, -- Dirt 2
			steps = { { 0, 0.77 } } },
		{ id = "rbxassetid://9126744263", vol = 1.1, -- Dirt 3
			steps = { { 0, 0.63 } } },
		{ id = "rbxassetid://9126744157", vol = 1.1, -- Dirt 4
			steps = { { 0, 0.6 } } },
		{ id = "rbxassetid://9126744066", vol = 1.1, -- Dirt 5
			steps = { { 0, 0.77 } } },
		{ id = "rbxassetid://9126744009", vol = 1.1, -- Dirt 6
			steps = { { 0, 0.77 } } },
		{ id = "rbxassetid://9126743796", vol = 1.1, -- Dirt 7
			steps = { { 0, 0.71 } } },
		{ id = "rbxassetid://9126743938", vol = 1.1, -- Dirt 8
			steps = { { 0, 0.66 } } },
		{ id = "rbxassetid://9126743711", vol = 1.1, -- Dirt 9
			steps = { { 0, 0.59 } } },
		{ id = "rbxassetid://9126743879", vol = 1.1, -- Dirt 10
			steps = { { 0, 0.57 } } },
		{ id = "rbxassetid://9126743613", vol = 1.1, -- Dirt 11
			steps = { { 0, 0.68 } } },
		{ id = "rbxassetid://9126743481", vol = 1.1, -- Dirt 12
			steps = { { 0, 0.63 } } },
		{ id = "rbxassetid://9126743338", vol = 1.1, -- Dirt 13
			steps = { { 0, 0.63 } } },
		{ id = "rbxassetid://9126743086", vol = 1.1, -- Dirt 14
			steps = { { 0, 1.02 } } },
	},
	mud = {
		{ id = "rbxassetid://9126734842", vol = 2.5, -- Mud 1
			steps = { { 0, 1.02 } } },
		{ id = "rbxassetid://9126734314", vol = 2.5, -- Mud 2
			steps = { { 0, 1.02 } } },
		{ id = "rbxassetid://9126734778", vol = 2.5, -- Mud 3
			steps = { { 0, 1.02 } } },
		{ id = "rbxassetid://9126734710", vol = 2.5, -- Mud 4
			steps = { { 0, 1.02 } } },
		{ id = "rbxassetid://9126734613", vol = 2.5, -- Mud 5
			steps = { { 0, 1.02 } } },
		{ id = "rbxassetid://9126734499", vol = 2.5, -- Mud 6
			steps = { { 0, 1.02 } } },
		{ id = "rbxassetid://9126734365", vol = 2.5, -- Mud 7
			steps = { { 0, 1.02 } } },
		{ id = "rbxassetid://9126734432", vol = 2.5, -- Mud 8
			steps = { { 0, 1.02 } } },
		{ id = "rbxassetid://9126734244", vol = 2.5, -- Mud 9
			steps = { { 0, 1.02 } } },
	},
	gravel = {
		{ id = "rbxassetid://9126741273", vol = 1.45, -- Gravel 1
			steps = { { 0, 0.54 } } },
		{ id = "rbxassetid://9126740393", vol = 1.45, -- Gravel 2
			steps = { { 0, 0.6 } } },
		{ id = "rbxassetid://9126741200", vol = 1.45, -- Gravel 3
			steps = { { 0, 0.6 } } },
		{ id = "rbxassetid://9126741051", vol = 1.45, -- Gravel 4
			steps = { { 0, 0.89 } } },
		{ id = "rbxassetid://9126741128", vol = 1.45, -- Gravel 5
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126740951", vol = 1.45, -- Gravel 6
			steps = { { 0, 0.89 } } },
		{ id = "rbxassetid://9126740802", vol = 1.45, -- Gravel 7
			steps = { { 0, 0.68 } } },
		{ id = "rbxassetid://9126740724", vol = 1.45, -- Gravel 8
			steps = { { 0, 0.89 } } },
		{ id = "rbxassetid://9126740524", vol = 1.45, -- Gravel 9
			steps = { { 0, 0.58 } } },
		{ id = "rbxassetid://9126740623", vol = 1.45, -- Gravel 10
			steps = { { 0, 0.89 } } },
	},
	carpet = {
		{ id = "rbxassetid://9126748130", vol = 1.7, -- Carpet 1
			steps = { { 0, 0.33 } } },
		{ id = "rbxassetid://9126747861", vol = 1.7, -- Carpet 2
			steps = { { 0, 0.36 } } },
		{ id = "rbxassetid://9126747720", vol = 1.7, -- Carpet 3
			steps = { { 0, 0.36 } } },
		{ id = "rbxassetid://9126747529", vol = 1.7, -- Carpet 4
			steps = { { 0, 0.34 } } },
		{ id = "rbxassetid://9126747412", vol = 1.7, -- Carpet 5
			steps = { { 0, 0.38 } } },
		{ id = "rbxassetid://9126747283", vol = 1.7, -- Carpet 6
			steps = { { 0, 0.37 } } },
		{ id = "rbxassetid://9126746732", vol = 1.7, -- Carpet 7
			steps = { { 0, 0.37 } } },
		{ id = "rbxassetid://9126746837", vol = 1.7, -- Carpet 8
			steps = { { 0, 0.37 } } },
		{ id = "rbxassetid://9126747132", vol = 1.7, -- Carpet 9
			steps = { { 0, 0.39 } } },
		{ id = "rbxassetid://9126746984", vol = 1.7, -- Carpet 10
			steps = { { 0, 0.48 } } },
		{ id = "rbxassetid://9126746598", vol = 1.7, -- Carpet 11
			steps = { { 0, 0.39 } } },
		{ id = "rbxassetid://9126746481", vol = 1.7, -- Carpet 12
			steps = { { 0, 0.41 } } },
		{ id = "rbxassetid://9126746371", vol = 1.7, -- Carpet 13
			steps = { { 0, 0.39 } } },
		{ id = "rbxassetid://9126746291", vol = 1.7, -- Carpet 14
			steps = { { 0, 0.37 } } },
	},
	tile = {
		{ id = "rbxassetid://9126730713", vol = 1.6, -- Tile 1
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126730782", vol = 1.6, -- Tile 2
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126731037", vol = 1.6, -- Tile 3
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126730980", vol = 1.6, -- Tile 4
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126730651", vol = 1.6, -- Tile 5
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126730563", vol = 1.6, -- Tile 6
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126730279", vol = 1.6, -- Tile 7
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126730403", vol = 1.6, -- Tile 8
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126730056", vol = 1.6, -- Tile 9
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126730172", vol = 1.6, -- Tile 10
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126729836", vol = 1.6, -- Tile 11
			steps = { { 0, 0.41 } } },
		{ id = "rbxassetid://9126730472", vol = 1.6, -- Tile 12
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126729938", vol = 1.6, -- Tile 13
			steps = { { 0, 0.52 } } },
		{ id = "rbxassetid://9126729706", vol = 1.6, -- Tile 14
			steps = { { 0, 0.52 } } },
	},
	rubber = {
		{ id = "rbxassetid://9126734172", vol = 0.8, -- Rubber 1
			steps = { { 0, 0.43 } } },
		{ id = "rbxassetid://9126733896", vol = 0.8, -- Rubber 2
			steps = { { 0, 0.43 } } },
		{ id = "rbxassetid://9126734560", vol = 0.8, -- Rubber 3
			steps = { { 0, 0.54 } } },
		{ id = "rbxassetid://9126734010", vol = 0.8, -- Rubber 4
			steps = { { 0, 0.47 } } },
		{ id = "rbxassetid://9126733324", vol = 0.8, -- Rubber 5
			steps = { { 0, 0.43 } } },
		{ id = "rbxassetid://9126733766", vol = 0.8, -- Rubber 6
			steps = { { 0, 0.51 } } },
		{ id = "rbxassetid://9126733614", vol = 0.8, -- Rubber 7
			steps = { { 0, 0.44 } } },
		{ id = "rbxassetid://9126733493", vol = 0.8, -- Rubber 8
			steps = { { 0, 0.4 } } },
	},
}
-- what each material sounds like underfoot (terrain or a part's material)
local MATERIAL_KIND = {
	[Enum.Material.Rock] = "rock",
	[Enum.Material.Basalt] = "rock",
	[Enum.Material.Granite] = "tile",
	[Enum.Material.Limestone] = "rock",
	[Enum.Material.Cobblestone] = "rock",
	[Enum.Material.Pavement] = "rock",
	[Enum.Material.Concrete] = "rock",
	[Enum.Material.Asphalt] = "rock",
	[Enum.Material.Slate] = "slate",
	[Enum.Material.Grass] = "grass",
	[Enum.Material.LeafyGrass] = "leafgrass",
	[Enum.Material.Snow] = "snow",
	[Enum.Material.Glacier] = "ice",
	[Enum.Material.Ice] = "ice",
	[Enum.Material.Sand] = "sand",
	[Enum.Material.Wood] = "wood",
	[Enum.Material.WoodPlanks] = "wood",
	-- (2026-11-22: the rest use uglyburger0's footstep set - Roblox's own recorded steps, see STEP_SOUNDS)
	[Enum.Material.Brick] = "rock",
	[Enum.Material.Sandstone] = "rock",
	[Enum.Material.CrackedLava] = "rock",
	[Enum.Material.Salt] = "sand",
	[Enum.Material.Glass] = "ice",
	[Enum.Material.Metal] = "metal",
	[Enum.Material.DiamondPlate] = "metal",
	[Enum.Material.CorrodedMetal] = "metal",
	[Enum.Material.Foil] = "grate",
	[Enum.Material.Ground] = "dirt",
	[Enum.Material.Mud] = "mud",
	[Enum.Material.Pebble] = "gravel",
	[Enum.Material.Fabric] = "carpet",
	[Enum.Material.Plastic] = "tile",
	[Enum.Material.Marble] = "tile",
	[Enum.Material.Neon] = "tile",
	[Enum.Material.SmoothPlastic] = "rubber",
	[Enum.Material.ForceField] = "rubber",
}
-- how far steps carry (studs), how loud a landing is (x a step), how quiet crouching is (x)
local RANGE = 70
local LAND_LOUD = 1.6
local CROUCH_QUIET = 0.45
-- a foot counts as coming down at each end of its swing - once it has swung at least this far (studs) since the last
-- one (small shuffles don't step); no swing to follow (a rig without legs moving): a step every STRIDE studs
local SWING_MIN = 0.6
local STRIDE = 5

local rng = Random.new()
local now = 0

-- (every step file loaded at the start, so the first step on a material isn't silent)
task.spawn(function()
	task.wait(8) -- (after the map's own loading at join - 2026-11-29)
	local preload = {}
	for _, list in pairs(STEP_SOUNDS) do
		for _, e in ipairs(list) do
			if e.id ~= "rbxassetid://0" then
				local so = Instance.new("Sound")
				so.SoundId = e.id
				table.insert(preload, so)
			end
		end
	end
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(preload)
	end)
end)

-- (2026-12-06, user: "fix all of them ... no lag ... same results") each character's own ray filter, made once - not
-- rebuilt for every ray every frame
local paramsOf = setmetatable({}, { __mode = "k" })
local function charParams(char)
	local p = paramsOf[char]
	if not p then
		p = RaycastParams.new()
		p.FilterType = Enum.RaycastFilterType.Exclude
		p.IgnoreWater = true
		p.FilterDescendantsInstances = { char }
		paramsOf[char] = p
	end
	return p
end

-- the material under a character's feet (and whether there's ground under them at all): what the humanoid stands on,
-- else a short ray down
local function groundKind(hum, root, char)
	local m = hum.FloorMaterial
	if m == Enum.Material.Air then
		local legs = hum.RigType == Enum.HumanoidRigType.R6 and 3 or hum.HipHeight
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -(root.Size.Y * 0.5 + legs + 0.6), 0), charParams(char))
		if not hit then
			return nil, false
		end
		m = hit.Material
	end
	return MATERIAL_KIND[m], true
end
-- (2026-12-03, user: "theres this walking sound ... when im driving") what it stands on, if that moves (a sailing raft,
-- a platform, another player): its speed there - riding along isn't walking
local function floorVel(hum, root, char)
	local legs = hum.RigType == Enum.HumanoidRigType.R6 and 3 or hum.HipHeight
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -(root.Size.Y * 0.5 + legs + 0.6), 0), charParams(char))
	if hit and not hit.Instance.Anchored then
		return hit.Instance:GetVelocityAtPosition(root.Position)
	end
	return Vector3.zero
end

local tracked = {}

local function track(char)
	if tracked[char] then
		return
	end
	local me = { char = char, pool = {}, lastZ = nil, dir = 0, extreme = nil, travelled = 0, lastPos = nil, wasAir = false }
	tracked[char] = me
	char.AncestryChanged:Connect(function(_, parent)
		if not parent then
			tracked[char] = nil
		end
	end)
end

-- ready Sounds for a material's steps: one Sound per sound file on each character, made the first time the
-- character is on that material and kept (2026-11-22 fix: one shared Sound whose SoundId was switched every step had
-- to load again each time - most steps were skipped while it loaded)
local function warm(me, root, kind)
	local list = STEP_SOUNDS[kind]
	if not list or me.pool[kind] then
		return
	end
	local pool = {}
	for _, e in ipairs(list) do
		if e.id ~= "rbxassetid://0" then
			local so = Instance.new("Sound")
			so.Name = "Step_" .. kind
			so.SoundId = e.id
			so.RollOffMode = Enum.RollOffMode.LinearSquare
			so.RollOffMinDistance = 6
			so.RollOffMaxDistance = RANGE
			-- (the tone: an equalizer on the step - { low, mid, high } dB, bands split at 400 Hz / 4 kHz)
			if e.eq then
				local eq = Instance.new("EqualizerSoundEffect")
				eq.Name = "StepEq"
				eq.LowGain, eq.MidGain, eq.HighGain = e.eq[1], e.eq[2], e.eq[3]
				eq.Parent = so
			end
			so.Parent = root
			table.insert(pool, { snd = so, e = e, busyUntil = 0 })
		end
	end
	me.pool[kind] = pool
end

local function playStep(me, root, kind, loud, rate)
	warm(me, root, kind)
	local pool = me.pool[kind]
	if not pool or #pool == 0 then
		return
	end
	-- (a loaded one that isn't still playing - not the same one twice in a row when there's a choice)
	local free = {}
	for _, q in ipairs(pool) do
		if now >= q.busyUntil and q.snd.IsLoaded and q.snd.Parent == root and (q ~= me.lastStep or #pool == 1) then
			table.insert(free, q)
		end
	end
	if #free == 0 then
		return
	end
	local p = free[rng:NextInteger(1, #free)]
	me.lastStep = p
	local e, so = p.e, p.snd
	local st = e.steps[rng:NextInteger(1, #e.steps)]
	so.PlaybackSpeed = (e.rate or 1) * (rate or 1) * rng:NextNumber(0.92, 1.08)
	so.Volume = math.min(10, (e.vol or 1) * loud * rng:NextNumber(0.85, 1) * 0.5)
	so.TimePosition = st[1]
	local length = (st[2] - st[1]) / so.PlaybackSpeed
	p.busyUntil = now + length
	p.token = (p.token or 0) + 1
	local token = p.token
	so:Play()
	task.delay(length, function()
		if p.token == token then
			so:Stop()
		end
	end)
end

-- Roblox's own running sound (or its "Swimming" / "Splash" sound): muted where we have our own, back on otherwise
local function setDefaultRunning(root, mute, name)
	local run = root:FindFirstChild(name or "Running")
	if not run or not run:IsA("Sound") then
		return
	end
	if mute then
		if run.Volume > 0 then
			run:SetAttribute("StepVolume", run.Volume)
			run.Volume = 0
		end
	else
		local v = run:GetAttribute("StepVolume")
		if v and run.Volume == 0 then
			run.Volume = v
		end
	end
end

-- ============================================================================================
-- WATER (2026-11-22): swimming (Humanoid state Swimming). Moving (W A S D): the swimming loop (strokes + water, dry),
-- faded in, louder and a little faster the faster you swim; floating still: the treading loop; both fade in / out.
-- Dropping in from the air: a splash, bigger the faster you hit the water. Kinds in STEP_SOUNDS: swimmove, swimtread,
-- swimjump (+ swimstroke: single strokes on each hand's reach - only used when there's no swimmove loop). Roblox's own
-- "Swimming" / "Splash" sounds muted while ours are there.
-- ============================================================================================
local SWIM = { MOVING = 2, REACH = 1, GAP = 0.3, FALLBACK = 0.75, FADE = { swimtread = 3, swimmove = 6 } }

function SWIM.has(kind)
	local list = STEP_SOUNDS[kind]
	if not list then
		return false
	end
	for _, e in ipairs(list) do
		if e.id ~= "rbxassetid://0" then
			return true
		end
	end
	return false
end

-- a water loop (swimtread / swimmove): one looped Sound per character per kind, faded toward on / off (level 0-1)
function SWIM.loop(me, root, kind, level, dt, rate)
	me.loops = me.loops or {}
	local L = me.loops[kind]
	if not L then
		if level <= 0 or not SWIM.has(kind) then
			return
		end
		local usable = {}
		for _, e in ipairs(STEP_SOUNDS[kind]) do
			if e.id ~= "rbxassetid://0" then
				table.insert(usable, e)
			end
		end
		local e = usable[rng:NextInteger(1, #usable)]
		local so = Instance.new("Sound")
		so.Name = "Step_" .. kind
		so.SoundId = e.id
		so.Looped = true
		so.Volume = 0
		so.RollOffMode = Enum.RollOffMode.LinearSquare
		so.RollOffMinDistance = 6
		so.RollOffMaxDistance = RANGE
		if e.eq then
			local eq = Instance.new("EqualizerSoundEffect")
			eq.LowGain, eq.MidGain, eq.HighGain = e.eq[1], e.eq[2], e.eq[3]
			eq.Parent = so
		end
		so.Parent = root
		L = { snd = so, e = e }
		me.loops[kind] = L
	end
	local so = L.snd
	local target = math.min(10, (L.e.vol or 1) * 0.5 * level)
	so.Volume += (target - so.Volume) * math.min(1, dt * SWIM.FADE[kind])
	so.PlaybackSpeed = (L.e.rate or 1) * (rate or 1)
	if target > 0 and not so.IsPlaying and so.IsLoaded then
		so.TimePosition = rng:NextNumber(0, math.max(0, so.TimeLength - 1))
		so:Play()
	elseif target == 0 and so.IsPlaying and so.Volume < 0.01 then
		so:Stop()
	end
end

-- once a frame while swimming
function SWIM.update(me, root, char, dt)
	setDefaultRunning(root, SWIM.has("swimmove") or SWIM.has("swimstroke") or SWIM.has("swimtread"), "Swimming")
	setDefaultRunning(root, SWIM.has("swimjump"), "Splash")
	local vel = root.AssemblyLinearVelocity
	-- (dropping in from the air: a splash)
	if not me.inWater then
		me.inWater = true
		local vy = me.lastVY or 0
		-- (only a real drop: wading in from the shore is no splash)
		if vy < -6 then
			playStep(me, root, "swimjump", math.clamp(-vy / 35, 0.5, 1.5))
		end
		me.arms, me.nextStroke = {}, now + 0.3
	end
	me.wasAir, me.lastVY = false, vel.Y
	local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local moving = speed > SWIM.MOVING
	local k = math.clamp(speed / 16, 0, 1)
	SWIM.loop(me, root, "swimtread", moving and 0 or 1, dt)
	SWIM.loop(me, root, "swimmove", moving and (0.6 + 0.4 * k) or 0, dt, 0.92 + 0.18 * k)
	if not moving or SWIM.has("swimmove") then
		me.arms = {}
		return
	end
	warm(me, root, "swimstroke")
	-- each hand: how far forward of the shoulders it is - a stroke as it reaches the front and turns back
	local stroke, found = false, false
	for _, side in ipairs({ "Right", "Left" }) do
		local arm = char:FindFirstChild(side .. "Hand") or char:FindFirstChild(side .. " Arm")
		if arm then
			found = true
			local hand = arm.Position - arm.CFrame.UpVector * (arm.Size.Y * 0.5)
			local z = root.CFrame:PointToObjectSpace(hand).Z
			local a = me.arms[side] or {}
			me.arms[side] = a
			if a.z then
				local d = z - a.z
				local dir = d > 0.004 and 1 or (d < -0.004 and -1 or 0)
				if dir == 1 and a.dir == -1 then
					-- (was reaching forward, now pulling back: the hand is in at the front)
					if not a.back or a.back - a.z >= SWIM.REACH then
						stroke = true
					end
				elseif dir == -1 and a.dir == 1 then
					a.back = a.z
				end
				if dir ~= 0 then
					a.dir = dir
				end
			end
			a.z = z
		end
	end
	if not found and now >= (me.nextStroke or 0) then
		stroke = true
	end
	if stroke and now >= (me.nextStroke or 0) then
		me.nextStroke = now + (found and SWIM.GAP or SWIM.FALLBACK)
		playStep(me, root, "swimstroke", 1)
	end
end

local function update(me, dt)
	local char = me.char
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then
		-- (died swimming: the swimming sounds fade out with it, not left going - 2026-11-29)
		if me.loops and root then
			for kind in pairs(me.loops) do
				SWIM.loop(me, root, kind, 0, dt)
			end
		end
		return
	end
	-- (its parts streamed out and back in - new parts: its Sounds were on the old ones, made again on these - 2026-11-29)
	if me.root ~= root then
		me.root, me.pool, me.loops = root, {}, nil
	end
	local camera = workspace.CurrentCamera
	if camera and (camera.CFrame.Position - root.Position).Magnitude > RANGE + 10 then
		return
	end
	-- (the water's Sounds made early, so the first splash / stroke has loaded)
	warm(me, root, "swimjump")
	local state = hum:GetState()
	if state == Enum.HumanoidStateType.Swimming then
		SWIM.update(me, root, char, dt)
		return
	end
	if me.inWater then
		me.inWater = false
	end
	if me.loops then
		for kind in pairs(me.loops) do
			SWIM.loop(me, root, kind, 0, dt)
		end
	end
	-- (seated - the raft's helm, any seat: no steps; it was counting the raft's speed under it as walking - 2026-12-03)
	local owner = Players:GetPlayerFromCharacter(char)
	local asleep = owner and owner:GetAttribute("Sleeping")
	if asleep then
		setDefaultRunning(root, true)
	end
	if state == Enum.HumanoidStateType.Seated or hum.Sit or asleep then
		me.lastZ, me.extreme, me.travelled, me.wasAir = nil, nil, 0, false
		return
	end
	me.lastVY = root.AssemblyLinearVelocity.Y
	local kind, onGround = groundKind(hum, root, char)
	local inAir = state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping or not onGround
	if inAir then
		kind = nil
	end
	local has = kind and STEP_SOUNDS[kind] and #STEP_SOUNDS[kind] > 0
	setDefaultRunning(root, has)
	if has then
		-- (its Sounds made as soon as it stands on the material, so they've loaded by the first step)
		warm(me, root, kind)
	end
	local quiet = hum.WalkSpeed <= 9 and CROUCH_QUIET or 1
	-- (a jump's landing)
	if me.wasAir and not inAir and has then
		playStep(me, root, kind, LAND_LOUD * quiet)
		me.extreme, me.travelled = nil, 0
		-- (the landing is both feet: no other step right after it)
		me.quietUntil = now + 0.25
	end
	me.wasAir = inAir
	if inAir or not has then
		me.lastZ, me.extreme = nil, nil
		return
	end
	-- (its speed over what it stands on: standing still on a sailing raft is no walking)
	local vel = root.AssemblyLinearVelocity - floorVel(hum, root, char)
	local flat = Vector3.new(vel.X, 0, vel.Z)
	if flat.Magnitude < 1.5 or hum.MoveDirection.Magnitude < 0.1 and flat.Magnitude < 3 then
		me.lastZ, me.extreme, me.travelled = nil, nil, 0
		return
	end
	-- the foot's swing: how far forward / back of the hips it is (a foot comes down at each end of its swing)
	local leg = char:FindFirstChild("RightFoot") or char:FindFirstChild("Right Leg")
	local stepped = false
	if leg then
		local foot = leg.Position - leg.CFrame.UpVector * (leg.Size.Y * 0.5)
		local z = root.CFrame:PointToObjectSpace(foot).Z
		if me.lastZ then
			local d = z - me.lastZ
			local dir = d > 0.002 and 1 or (d < -0.002 and -1 or 0)
			if dir ~= 0 and me.dir ~= 0 and dir ~= me.dir then
				-- (the swing turned round: a foot is down - if it swung far enough since the last one)
				if not me.extreme or math.abs(me.lastZ - me.extreme) >= SWING_MIN then
					stepped = true
					me.extreme = me.lastZ
				end
			end
			if dir ~= 0 then
				me.dir = dir
			end
		end
		me.lastZ = z
	end
	-- (no swing to follow - legs that don't move: a step every STRIDE studs travelled)
	me.travelled += flat.Magnitude * dt
	if stepped then
		me.travelled = 0
	elseif me.travelled >= STRIDE * (me.extreme and 1.8 or 1) then
		stepped = true
		me.travelled = 0
	end
	if stepped and now >= (me.quietUntil or 0) then
		playStep(me, root, kind, quiet)
	end
end

local function watchPlayer(player)
	if player.Character then
		track(player.Character)
	end
	player.CharacterAdded:Connect(track)
end
for _, p in ipairs(Players:GetPlayers()) do
	watchPlayer(p)
end
Players.PlayerAdded:Connect(watchPlayer)
-- (2026-11-22: the zombies step too - ZombieAI tags them "Zombie"; shambling about they're as quiet as a crouch)
local CollectionService = game:GetService("CollectionService")
for _, m in ipairs(CollectionService:GetTagged("Zombie")) do
	track(m)
end
CollectionService:GetInstanceAddedSignal("Zombie"):Connect(track)

-- ---- the animals (2026-11-22): every animal with legs steps too, with the same sounds, by what its foot comes down on.
-- Its feet are found in its skeleton (the lowest bones, one per paw / hoof), and a step plays as each foot comes down:
-- the end of its swing forward, the way the players' steps are timed. So the steps keep time with each animal's own
-- walk / run, whatever the speed. Big animals step louder and deeper, small ones quieter and lighter. Nothing plays
-- standing still, flying, swimming, or with the foot in water.
local ANIMAL = {
	-- (no feet: never steps)
	NO_FEET = { "Orca", "Whale", "Shark", "Dolphin", "Fish", "Octopus", "Snake", "Starfish" },
	-- (low bones that aren't feet)
	NOT_FOOT = { "Trunk", "Tail", "Wing", "Tentacle", "Ear", "Jaw", "Head", "Neck", "Root", "Deformation" },
	-- (the joint a paw's toes hang from: the toes of one paw are grouped by it)
	LIMB = { "Ankle", "Wrist", "Knee", "Elbow", "Foot", "Hand", "Hip", "Shoulder" },
	-- the body moving under MOVING studs a second counts as standing; a foot's swing must be SWING x the animal's
	-- height to count; GAP s at least between two steps of one animal
	MOVING = 0.15, SWING = 0.08, GAP = 0.07,
}
local animals = {}
local footRay = RaycastParams.new()
footRay.FilterType = Enum.RaycastFilterType.Exclude
footRay.IgnoreWater = false

function ANIMAL.consider(m)
	if not m:IsA("Model") or animals[m] then
		return
	end
	local name = m.Name
	if name:sub(1, 4) ~= "SKM_" and not CollectionService:HasTag(m, "Chimp") then
		return
	end
	for _, w in ipairs(ANIMAL.NO_FEET) do
		if name:find(w) then
			return
		end
	end
	animals[m] = { model = m, pool = {}, nextTry = 0, lastStepAt = -1 }
	m.AncestryChanged:Connect(function(_, parent)
		if not parent then
			animals[m] = nil
		end
	end)
end

-- its feet: on the part with the most bones, the lowest bones (its bottom 12% standing); the toes of one paw are told
-- apart from another paw by the leg they hang from (its ankle / wrist, or the bone a few joints up in a rig without
-- such names) - the lowest bone of each leg is a foot
function ANIMAL.setup(me)
	local body, best = nil, 0
	for _, d in ipairs(me.model:GetDescendants()) do
		if d:IsA("BasePart") then
			local n = 0
			for _, b in ipairs(d:GetDescendants()) do
				if b:IsA("Bone") then
					n += 1
				end
			end
			if n > best then
				body, best = d, n
			end
		end
	end
	if not body or best < 4 then
		return false
	end
	local lo, hi = math.huge, -math.huge
	local cands = {}
	for _, b in ipairs(body:GetDescendants()) do
		if b:IsA("Bone") then
			local y = b.WorldPosition.Y
			lo, hi = math.min(lo, y), math.max(hi, y)
			local foot = true
			for _, w in ipairs(ANIMAL.NOT_FOOT) do
				if b.Name:find(w) then
					foot = false
					break
				end
			end
			if foot then
				table.insert(cands, { bone = b, y = y })
			end
		end
	end
	local h = hi - lo
	if h <= 0 then
		return false
	end
	local legs, feet = {}, {}
	for _, c in ipairs(cands) do
		if c.y <= lo + h * 0.12 + 0.05 then
			-- (the highest ankle / knee / wrist ... it hangs from, low down; else the bone 4 joints up)
			local leg, named = c.bone, nil
			local up = c.bone
			for i = 0, 8 do
				if i > 0 then
					up = up.Parent
					if not up or not up:IsA("Bone") or up.WorldPosition.Y > lo + h * 0.35 or up.Name:sub(-2) == "_M" then
						break
					end
					if i <= 4 then
						leg = up
					end
				end
				for _, w in ipairs(ANIMAL.LIMB) do
					if up.Name:find(w) then
						named = up
						break
					end
				end
			end
			leg = named or leg
			local f = legs[leg]
			if not f then
				f = { armed = true, named = named ~= nil }
				legs[leg] = f
				table.insert(feet, f)
			end
			if not f.y or c.y < f.y then
				f.bone, f.y = c.bone, c.y
			end
		end
	end
	-- (a rig without joint names: toes of one foot that hang from different bones - one foot if they're close together)
	for i = #feet, 1, -1 do
		for j = 1, i - 1 do
			local a, b = feet[i].bone.WorldPosition, feet[j].bone.WorldPosition
			if not feet[i].named and not feet[j].named and Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude < h * 0.08 then
				if feet[i].y < feet[j].y then
					feet[j].bone, feet[j].y = feet[i].bone, feet[i].y
				end
				table.remove(feet, i)
				break
			end
		end
	end
	if #feet == 0 or #feet > 8 then
		return false
	end
	me.body, me.feet, me.h = body, feet, h
	-- (an R6 player is about 4.5 studs from hips to feet: the same size steps as a player; four feet, a bit softer each)
	me.loud = math.clamp(h / 4.5, 0.06, 2.2) * (#feet > 2 and 0.8 or 1)
	me.rate = math.clamp((4.5 / h) ^ 0.25, 0.75, 1.35)
	return true
end

function ANIMAL.step(me, at)
	if now - me.lastStepAt < ANIMAL.GAP then
		return
	end
	footRay.FilterDescendantsInstances = { me.model }
	local hit = workspace:Raycast(at + Vector3.new(0, 2, 0), Vector3.new(0, -(2 + math.max(1.5, me.h * 0.25)), 0), footRay)
	if not hit or hit.Material == Enum.Material.Water then
		return
	end
	local kind = MATERIAL_KIND[hit.Material]
	if not kind or not STEP_SOUNDS[kind] then
		return
	end
	me.lastStepAt = now
	playStep(me, me.body, kind, me.loud, me.rate)
end

function ANIMAL.update(me, dt)
	if not me.body then
		if now < me.nextTry then
			return
		end
		-- (set up only once it's near the camera - every animal on the island in the first frame was a stall at join; one
		-- that can't be set up is tried again much later, not every 2 s - 2026-11-29)
		local camera = workspace.CurrentCamera
		local any = me.model:FindFirstChildWhichIsA("BasePart")
		if camera and any and (camera.CFrame.Position - any.Position).Magnitude > RANGE + 40 then
			me.nextTry = now + 1 + math.random()
			return
		end
		me.nextTry = now + 2
		if not ANIMAL.setup(me) then
			me.nextTry = now + 30
			return
		end
	end
	local body = me.body
	if not body.Parent then
		me.body = nil
		me.pool = {}
		return
	end
	local p = body.Position
	local camera = workspace.CurrentCamera
	if camera and (camera.CFrame.Position - p).Magnitude > RANGE + 10 then
		me.lastP = nil
		return
	end
	-- (an animal far off is moved only every few frames: its speed is taken over the time since it last moved)
	me.acc = (me.acc or 0) + dt
	if me.lastP and p == me.lastP and me.acc < 0.5 then
		return
	end
	local vel = me.lastP and (p - me.lastP) / me.acc or Vector3.zero
	me.lastP, me.acc = p, 0
	-- (standing, or jumped somewhere - streamed in, put back: no steps, start over)
	if vel.Magnitude < ANIMAL.MOVING or vel.Magnitude > 80 then
		for _, f in ipairs(me.feet) do
			f.armed, f.hi = true, nil
		end
		return
	end
	-- each foot's swing along the way it's going (body space): the furthest forward it gets is where it comes down
	local flatVel = Vector3.new(vel.X, 0, vel.Z)
	if flatVel.Magnitude < ANIMAL.MOVING then
		return
	end
	local dir = body.CFrame:VectorToObjectSpace(flatVel).Unit
	me.dir = me.dir and (me.dir * 0.7 + dir * 0.3).Unit or dir
	local swing = math.max(0.03, me.h * ANIMAL.SWING)
	for _, f in ipairs(me.feet) do
		local fp = f.bone.TransformedWorldCFrame.Position
		local q = body.CFrame:PointToObjectSpace(fp):Dot(me.dir)
		if f.armed then
			f.hi = math.max(f.hi or q, q)
			if q < f.hi - swing then
				f.armed, f.lo = false, q
				ANIMAL.step(me, fp)
			end
		else
			f.lo = math.min(f.lo, q)
			if q > f.lo + swing then
				f.armed, f.hi = true, q
			end
		end
	end
end

for _, m in ipairs(workspace:GetChildren()) do
	ANIMAL.consider(m)
end
workspace.ChildAdded:Connect(ANIMAL.consider)
CollectionService:GetInstanceAddedSignal("Chimp"):Connect(ANIMAL.consider)

RunService.PreRender:Connect(function(dt)
	now += dt
	for _, me in pairs(tracked) do
		local ok, err = pcall(update, me, dt)
		if not ok then
			warn("Footsteps: " .. tostring(err))
		end
	end
	for _, me in pairs(animals) do
		local ok, err = pcall(ANIMAL.update, me, dt)
		if not ok then
			warn("Footsteps (animal): " .. tostring(err))
		end
	end
end)
