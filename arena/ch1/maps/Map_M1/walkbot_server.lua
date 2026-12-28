-- the gate, the car and the shop as they are at the end of the mission
T.script([[
	local Maps = require(game.ServerScriptService:WaitForChild("Maps"))
	repeat task.wait() until workspace:GetAttribute("MapReady")
	local map = workspace:FindFirstChild(workspace:GetAttribute("MapReady"))
	for _, f in { "rope", "car", "lock", "shutter", "light" } do Maps.flag(map, f, true) end
]])
