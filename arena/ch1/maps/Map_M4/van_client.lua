-- test bot (client): the van comes backwards through the barrier, its doors open, then the other one takes the player away. Cameras: look_client with Cams = CamVan1,CamVan1,CamVan2 .. ,free
local map = workspace:WaitForChild("Map_M4", 20)
T.script([[
local Drive = require(game.ReplicatedStorage.Drive)
local map = workspace.Map_M4
local _, s = Drive.go("RosaVan", "van_in", { sound = false, lamps = false, point = function(n) print("BOT point", n, os.clock()) end, done = function()
	print("BOT van stands", map.Moving.RosaVan:GetPivot())
	Drive.door("RosaVan", "RL", 108, 0.4) Drive.door("RosaVan", "RR", 108, 0.4)
end })
print("BOT van_in seconds", s, "out", Drive.time("van_out"), os.clock())
task.wait(2.0) map:SetAttribute("F_barrier", true) task.wait(2.9) map:SetAttribute("F_grille", nil) map:SetAttribute("F_grille_torn", true)
task.wait(s - 2.9) Drive.hide("RosaVan")
Drive.go("RosaVanOut", "van_out", { sound = false, away = false })
Drive.ride("RosaVanOut", "StandBack", { stand = true, limit = 60 })
]])
