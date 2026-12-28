-- THE HIT: how the men of the street are (ServerScriptService.Temper). Only words and numbers, the brain is ActorAI. One sheet per man (his WHO) or per sort of man;
-- a mission can bring its own: data.temper[WHO or sort] beats what stands here, data.men[WHO].temper = "helper" gives him a sort.
--   like      takes everything it does not say itself from this sheet
--   stroll walk run      studs per second
--   say       line ids for half (he half saw or heard you) noise nothing shot light body lost quit hit; without them he uses the shouts of Barks
--   late      seconds until he turns around after a step behind him (he thinks it is somebody else)
--   warn      he talks before he fights: talk = { { id, beyond = only if you are farther, pause = after it } } (nil = the mission says the words), patience = seconds after the last one,
--             ground = only in this box his patience runs out, near = so close is too close, last = what he says when it is enough, gone = seconds without you, bye = then he says, after = he looks after you
--   fight     "helper" (anybody) "brawler" "bull" "rookie" "guard" (FightRules.MAN) or false: he never fights, he runs away
--   gap       from here on the fists take over · call = how far his friends hear him when it begins
--   flee      a mark, or the first letters of several · alarm = true: there he raises the alarm of his group
--   ignore    boxes in which you are nobody to him · blind = the same while he tells his story · keep = he never leaves this box because of a noise. Name of a box of the mission or { x0, x1, z0, z1, y0, y1 }
--   fidget    [what he does] = { { act, seconds, from, to } }: every now and then, in between
--   carry     drop = mark where he puts the box down, most = so many, then he only looks out
--   hum       { from, to, so long }: while he works (loop: do = "shovel", times = 4) he hums, attribute Hum. Every from to to seconds it breaks off and he listens so long, with ears twice as good
--   flags     a flag of the map goes on (radio off): what he says, and he turns around
--   dog       mark of a noise he knows: he looks there; twice in 40 s: he goes there, bangs on the door and says it
--   cues      [line id] = { act, len, hold, look, pose, mood, walk, turn, late, after }: what his body does with a line (data.cues of the mission wins)
return {
	street = { stroll = 3, walk = 4.5, run = 13, fight = "helper", gap = 8, call = 45, search = 20, fov = 62, fovWide = 100, near = 3 },
	-- somebody of a gang who watches a place: says it once, then he fights
	guard = { like = "street", warn = { patience = 3, near = 8, gone = 6 } },
	-- the spy's friends on the roofs: they do not talk
	helper = { like = "street", run = 15, call = 60 },
	-- works here, wants no trouble: backs off, runs, tells the others
	worker = { like = "street", fight = false, call = 0, alarm = true, run = 12 },

	-- Mission 2: shovels salt and hums. When it is quiet he listens. He has no gun, he calls the others
	GOYO = { like = "worker", call = 60, stroll = 2.6, hum = { 20, 30, 3 } },
	-- Mission 5: the hand from the film. Slow, and he comes alone
	BIGMAN = { like = "street", fight = "bull", call = 0, walk = 3.6, run = 8.5, search = 60 },
	BETO = {
		like = "street", fight = "brawler", call = 0, -- nobody hears it, that is why they put him there alone
		say = { half = { "H1" }, noise = { "H7" }, nothing = { "H8" }, light = { "H11" } },
		warn = { talk = { { "H2", beyond = 22, pause = 1.2 }, { "H3", pause = 0.7 }, { "H4" } }, patience = 5, ground = "BETO", near = 8, last = "H5", gone = 6, bye = "H6", eager = 0.8 },
		ignore = { { -400, 400, -400, -45 } }, -- the far sidewalk: you stand there every night
		keep = { -7, 7, 2, 39 },
		fidget = { sit = { { "stab", 0.65, 1.75, 2.75 } } },
		dog = { mark = "DogDoor", line = "K11" },
	},
	LOADER = {
		like = "street", fight = "bull", call = 0,
		say = { half = { "G5" }, noise = { "G5" }, light = { "G8" } },
		warn = { talk = { { "G6" } }, patience = 3, near = 8, last = "G7", gone = 6 },
		carry = { drop = "LoaderBoxes", most = 4 },
		flags = { radio1 = "G8" },
	},
	NUEVO = {
		like = "street", fight = "rookie", gap = 7, call = 0, late = 1,
		say = { half = { "C1" } },
		warn = { near = 7, last = "C7", gone = 4, bye = "C8", after = 6 }, -- the mission says the words C2 to C6
		blind = { { 3, 27, 110, 116, 6, 40 } }, -- the balcony over him while he tells his story
		cues = { R2 = { act = "draw", len = 3.4, after = true }, C3 = { act = "step_back", len = 0.7 }, C4 = { pose = "atback" }, C8 = { pose = "stand" } },
	},
}
