-- THE HIT: what armed men shout (ReplicatedStorage.Barks). Only words, no code. Voice.bark(model, group) picks one in the voice of that man, never the same twice.
-- A mission may have its own set (data.barks, as Mission 1): then that one counts for the groups it has.
-- Who talks here: tired men who are paid by the night. Nobody was a soldier, so nobody says "contact" or "flank him". They take a shape in the dark for a colleague first, and they are more afraid of Vargo than of you.
-- Never a voice for pain. {name} = who fell; for a man without a name the lines with {name} are left out.
return {
	suspicious = { "That you?", "Hold on.", "Who's walking there?" }, -- he half saw or heard somebody
	noise = { "What fell?", "I'll look.", "Go see what that is." }, -- a thing made a noise
	light = { "Who turned that off?", "Light's dead.", "I can't see a thing." }, -- a lamp went out
	calm = { "Nobody.", "Nothing there.", "Go back." }, -- it was nothing
	shots = { "Who's shooting?", "That was outside.", "Get up, get up!" }, -- hears a shot and has seen nobody
	spot = { "There! By the wall!", "That's him!", "¡Ahí está!" }, -- sees you
	alarm = { "He's in here! Everybody!", "Call the others!", "Close the gate!" }, -- calls the rest of them
	around = { "Go around him!", "I'm going around.", "Through the back!" }, -- one goes to your side
	pin = { "Keep him there!", "Stay on that corner!", "If he gets out, it's us." }, -- shoots at the corner you are behind
	push = { "I'm going in.", "Stay behind me.", "Move." }, -- the big man, the bodyguard: he comes
	empty = { "Empty!", "Loading!", "Cover me!" },
	hit = { "He got me.", "I'm hit!" }, -- words, no cry
	down = { "{name}? {name}!", "{name}'s down!", "He got {name}!", "Get up. Hey. Get up." }, -- a friend falls in his sight
	body = { "Somebody's lying here!", "Hey. Hey! Get up.", "Who did this?" }, -- finds one who lies there
	lost = { "Where is he?", "I can't see him.", "Shut up. Listen." },
	search = { "Check the back.", "He's one guy.", "Come out, man." },
	quit = { "He's gone.", "We don't tell him about this.", "Leave it. Go back." }, -- gives up after a real search
	alone = { "Somebody answer me!" }, -- the last one
	flee = { "I'm out. I'm out!", "Not for him." }, -- he runs away
	won = { "He's down.", "Check him." }, -- you fell
}
