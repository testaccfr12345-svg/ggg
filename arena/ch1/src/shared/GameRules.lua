-- THE HIT: switches in one place (ReplicatedStorage.GameRules). Everybody reads them, nobody writes them. For a milder game change them here
return {
	Choke = "full", -- "full", "mild" (he only sleeps) or "off" (no prompt)
	KnifeKill = "full", -- the same three. "off" = GRAB, also with the knife in the hand
	GUN_KILLS = true, -- the shot in the struggle for the pistol. false = it goes past, he gives up and lives
	Blood = true, -- the quick red puff when a bullet hits. Nothing ever stays
	FistBlood = false, -- a tiny red puff on a heavy blow
	FilmTouch = true, -- the film: a finger lifts the pendant (S13)
	FilmFire = 1, -- the film: how much of the fire one sees, 0 to 1
	FilmLook = true, -- the film: the player may look around a little
	Thunder = true,
}
