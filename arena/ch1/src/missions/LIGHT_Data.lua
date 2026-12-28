-- THE HIT: the words of the intro film LIGHT. Times: ReplicatedStorage.Subs. longest = seconds the voice may take at most, how = for the voice actor
return {
	lines = {
		L_01 = { who = "MARCO", text = "Light.", mood = "tired", longest = 0.9, how = "low, into the engine, not to anybody" },
		L_02 = { who = "MARCO", text = "Hold it still.", mood = "calm", longest = 1.5, how = "quiet, patient, he likes him. It comes back later as a memory" },
		L_03 = { who = "MARCO", text = "Lights off, little brother.", mood = "afraid", longest = 2.1, how = "almost a whisper, fast, he hides that he is afraid" },
		L_04 = { who = "VARGO", text = "It's Friday, Marco.", mood = "cold", nameless = true, longest = 1.6, how = "friendly, slow, no threat in the voice" },
		L_05 = { who = "MARCO", text = "I know what day it is.", mood = "tired", longest = 1.8, how = "flat, looks at his hands" },
		L_06 = { who = "MARCO", text = "No more Fridays.", mood = "calm", longest = 1.5, how = "quiet and sure" },
		L_07 = { who = "VARGO", text = "Old building.", mood = "cold", nameless = true, longest = 1.2, how = "he looks at the ceiling, thinks aloud" },
		L_08 = { who = "VARGO", text = "Old wires.", mood = "cold", nameless = true, longest = 1.3, how = "slower. This is the threat" },
		L_09 = { who = "MARCO", text = "Get us some food.", mood = "tired", longest = 1.5, how = "without looking up, too normal" },
		L_10 = { who = "MARCO", text = "Take your time.", mood = "sad", longest = 1.4, how = "soft. He says goodbye and only he knows it" },
		L_11 = { who = "MARCO", text = "Hold it still.", mood = "calm", ghost = true, same = "L_02", longest = 1.6, how = "the same take as L_02, far away and dull: a memory" },
	},
	phone = { who = "UNKNOWN", clock = "22:41", later = "22:46", one = "I know who killed Marco.", two = "I can help you get him." }, -- the first two messages. The first part begins with the same two
	captions = {
		L_C1 = "THREE FRIDAYS LATER",
	},
}
