-- TestZoneLiveRemove (Script, ServerScriptService) - 2026-12-06 (user: "fix all of them ... no lag at all ... same
-- results"; asked about the test zone: "Remove in live only").
-- The open Baseplate area around (0, 0, 0) is a test zone: test copies of the animals and NPCs, the Animation Editor
-- rigs and their KeyframeSequences (~90,000 instances) - every phone loaded all of it. Everything in it carries the tag
-- "TestZone" (set in Studio). In a real server it's deleted the moment the server starts, before anyone joins, so no
-- phone ever downloads it; in Studio (Edit, Play, Team Test) nothing happens - it all stays exactly as it is.
-- To keep something in the live game: remove its "TestZone" tag (Tag Editor / Properties > Tags).
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
if RunService:IsStudio() then
	return
end
for _, inst in ipairs(CollectionService:GetTagged("TestZone")) do
	inst:Destroy()
end