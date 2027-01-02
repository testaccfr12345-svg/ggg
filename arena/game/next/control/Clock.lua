-- THE HIT: the one clock of the world (ReplicatedStorage.Clock). It stands still while the game is paused or the app is away, and it is the same on server and client.
-- Everything that starts at a moment uses it: ActAt, ReloadAt, doors, cars, brains. Only EnemyHub writes the two attributes
local Clock = {}
function Clock.now()
	return (workspace:GetAttribute("PausedAt") or workspace:GetServerTimeNow()) - (workspace:GetAttribute("Lost") or 0)
end
return Clock
