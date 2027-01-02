-- Made by tools/script2words.py from story/script_barks.json. Change the words there, not here.
local W = {}
W.id, W.title = "CHAT", "SHOUTS"
W.lines = {
	["B_GUNMAN_A_70"] = { who = "GUNMAN_A", text = "What does he write down?", mood = "low, tired, a little curious", fx = "dry", gap = 0.6 },
	["B_GUNMAN_A_71"] = { who = "GUNMAN_A", text = "...I wasn't asleep.", mood = "quiet, worried, too late", fx = "dry", gap = 0.5 },
	["B_GUNMAN_B_69"] = { who = "GUNMAN_B", text = "Why's the wall half blue?", mood = "low, curious, tired of waiting", fx = "dry", gap = 0.5 },
	["B_GUNMAN_B_70"] = { who = "GUNMAN_B", text = "Why not?", mood = "low, neutral, still looking at it", fx = "dry", gap = 0.6 },
	["B_GUNMAN_B_71"] = { who = "GUNMAN_B", text = "They took Nuevo back.", mood = "low, neutral, glad to have news", fx = "dry", gap = 0.4 },
	["B_GUNMAN_B_72"] = { who = "GUNMAN_B", text = "He's up at the house. Kitchen door.", mood = "low, quick, a little sorry for him", fx = "dry", gap = 0.5 },
	["B_GUNMAN_C_73"] = { who = "GUNMAN_C", text = "The one with the notebook was here.", mood = "flat, low, not pleased", fx = "dry", gap = 0.5 },
	["B_GUNMAN_C_74"] = { who = "GUNMAN_C", text = "Who sleeps.", mood = "flat, dry, slow", fx = "dry", gap = 0.6 },
	["B_SOLDIER_A_73"] = { who = "SOLDIER_A", text = "Fridays. He puts it in a cup and looks at his hands.", mood = "clipped, low, tired", fx = "dry", gap = 0.6 },
	["B_SOLDIER_A_74"] = { who = "SOLDIER_A", text = "He looks at me. That is worse.", mood = "low, slow, for once not hard", fx = "dry", gap = 0.5 },
	["B_SOLDIER_A_75"] = { who = "SOLDIER_A", text = "The one who lost his pistol?", mood = "clipped, cold, does not turn", fx = "dry", gap = 0.5 },
	["B_SOLDIER_A_76"] = { who = "SOLDIER_A", text = "Good. A door he can hold.", mood = "clipped, dry, cold", fx = "dry", gap = 0.5 },
	["B_SOLDIER_B_72"] = { who = "SOLDIER_B", text = "From where?", mood = "flat, tired, not interested", fx = "dry", gap = 0.4 },
	["B_SOLDIER_B_73"] = { who = "SOLDIER_B", text = "That man did my brakes.", mood = "low, slow, heavy", fx = "dry", gap = 0.6 },
	["B_SOLDIER_B_74"] = { who = "SOLDIER_B", text = "The man never finished.", mood = "low, tired, does not look", fx = "dry", gap = 0.5 },
	["B_SOLDIER_B_75"] = { who = "SOLDIER_B", text = "Old wires.", mood = "low, dry, everybody knows it", fx = "dry", gap = 0.5 },
	["B_SOLDIER_B_76"] = { who = "SOLDIER_B", text = "I don't know. He buttons his shirt for it.", mood = "whispered, slow, uneasy", fx = "dry", gap = 0.6 },
	["B_SOLDIER_B_77"] = { who = "SOLDIER_B", text = "And tonight he shook my hand.", mood = "whispered, tired, sad", fx = "dry", gap = 0.6 },
	["B_SOLDIER_C_73"] = { who = "SOLDIER_C", text = "I got a drill today. Forty.", mood = "quick, low, a little proud", fx = "dry", gap = 0.4 },
	["B_SOLDIER_C_74"] = { who = "SOLDIER_C", text = "That garage. The burnt one.", mood = "quick, neutral, thinks nothing of it", fx = "dry", gap = 0.6 },
	["B_SOLDIER_C_75"] = { who = "SOLDIER_C", text = "...It's a good drill.", mood = "quiet, ashamed, half a question", fx = "dry", gap = 0.5 },
	["B_SOLDIER_C_76"] = { who = "SOLDIER_C", text = "Who calls him on Fridays? Who?", mood = "whispered, quick, nervous", fx = "dry", gap = 0.5 },
	["B_SOLDIER_C_77"] = { who = "SOLDIER_C", text = "For a phone? A phone?", mood = "whispered, surprised, quick", fx = "dry", gap = 0.6 },
	["B_SOLDIER_C_78"] = { who = "SOLDIER_C", text = "...Vargo?", mood = "whispered, shocked, almost no voice", fx = "dry", gap = 0.5 },
	["B_BODYGUARD_66"] = { who = "BODYGUARD", text = "Is it you who collects from the diner?", mood = "cold, polite, passes the time", fx = "dry", gap = 0.5 },
	["B_BODYGUARD_67"] = { who = "BODYGUARD", text = "And the shoe man?", mood = "cold, exact, next question", fx = "dry", gap = 0.6 },
}
W.phone = {}
W.objectives = {}
W.captions = {}
W.hints = {}
W.papers = {}
W.scenes = {
	["chat_notebook"] = { kind = "ambient", cast = { "GUNMAN_C", "GUNMAN_A" }, order = { { wait = 1.2, act = "M2_1 comes round the last heap with his small torch and stops at the edge of the lamplight." }, { line = "B_GUNMAN_C_73", act = "He stands under his lamp, hands in his pockets, and says it to the ground." }, { line = "B_GUNMAN_A_70", act = "He knocks the salt off his boot against the ramp." }, { line = "B_GUNMAN_C_74", act = "He looks the other man in the face for the first time." }, { line = "B_GUNMAN_A_71", act = "He stands up straight, then he walks back into the fog." }, { wait = 1.5, act = "M2_2 looks up at his lamp and stays under it." } } },
	["chat_drill"] = { kind = "ambient", cast = { "SOLDIER_C", "SOLDIER_B" }, order = { { wait = 1, act = "Two torches meet at the end of the racks." }, { line = "B_SOLDIER_C_73", act = "He shows the length of it between his hands, the rifle under his arm." }, { line = "B_SOLDIER_B_72", act = "He goes on looking down the lane." }, { line = "B_SOLDIER_C_74", act = "He lets his hands fall." }, { wait = 1.4, act = "Somewhere salt runs out of a crate." }, { line = "B_SOLDIER_B_73", act = "Now he looks at him." }, { wait = 1.2, act = "The younger one turns his torch on his own boots." }, { line = "B_SOLDIER_C_75", act = "He says it to the floor; the older one has walked on." } } },
	["chat_round"] = { kind = "ambient", cast = { "BODYGUARD", "SOLDIER_A" }, order = { { wait = 1, act = "Two men with rifles stand in the open gate and look at the water." }, { line = "B_BODYGUARD_66", act = "He asks it without turning his head." }, { line = "B_SOLDIER_A_73", act = "He shows with two fingers how small the cup is." }, { line = "B_BODYGUARD_67", act = "Now he turns to him." }, { wait = 1.4, act = "Water against the stone." }, { line = "B_SOLDIER_A_74", act = "He pulls his collar up and looks at the truck." } } },
	["chat_blue"] = { kind = "ambient", cast = { "GUNMAN_B", "SOLDIER_B" }, order = { { line = "B_GUNMAN_B_69", act = "He lays his hand where the colour stops." }, { line = "B_SOLDIER_B_74", act = "He leans on the other wall and looks at his watch." }, { line = "B_GUNMAN_B_70", act = "He looks at his fingers, there is no colour on them." }, { line = "B_SOLDIER_B_75", act = "He pushes himself off the wall." }, { wait = 2, act = "On your radio there is nothing, not even the hiss." } } },
	["chat_nuevo"] = { kind = "ambient", cast = { "GUNMAN_B", "SOLDIER_A" }, order = { { wait = 0.8, act = "Two men stand at the locked front door, one has his ear at the wood." }, { line = "B_GUNMAN_B_71", act = "He says it to the other man's back." }, { line = "B_SOLDIER_A_75", act = "He tries the lock." }, { line = "B_GUNMAN_B_72", act = "He shows with his chin which house." }, { line = "B_SOLDIER_A_76", act = "He takes his hand off the lock and goes back to work." } } },
	["chat_button"] = { kind = "ambient", cast = { "SOLDIER_C", "SOLDIER_B" }, order = { { wait = 1, act = "Two flashlights stop at the plate that is laid for one." }, { line = "B_SOLDIER_C_76", act = "He holds his light on the empty chair." }, { line = "B_SOLDIER_B_76", act = "His own hand goes up to his collar while he says it." }, { line = "B_SOLDIER_C_77", act = "He turns his light on the older man." }, { wait = 1.4, act = "The tall clock ticks." }, { line = "B_SOLDIER_B_77", act = "He looks at the palm of that hand." }, { line = "B_SOLDIER_C_78", act = "He gets no answer; the older one walks on, his light on the stairs." } } },
}
return W
