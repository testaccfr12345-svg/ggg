-- the corridor with the real brains (server): starts at EYES, prints twice a second where the two men are and what they know
workspace:SetAttribute("Start", workspace:GetAttribute("At") or "M5:EYES")
workspace:SetAttribute("Trace", true)
task.wait(1.5)
T.script([==[
local Hub = require(game.ServerScriptService.EnemyHub)
local Senses = require(game.ServerScriptService.Senses)
local t0 = os.clock()
while os.clock() - t0 < 100 do
	task.wait(0.5)
	local y = Senses.you()
	local row = {}
	for _, who in { "M5_1", "M5_2", "M5_3", "M5_4", "M5_5", "M5_6", "M5_7", "M5_8", "M5_9", "M5_10", "M5_11" } do
		local m = Hub.first(who)
		if m then
			local r = m.HumanoidRootPart
			table.insert(row, string.format("%s %s %.0f %.0f look %.1f %.1f aware %s", who, m:GetAttribute("State"), r.Position.X, r.Position.Z, r.CFrame.LookVector.X, r.CFrame.LookVector.Z, tostring(m:GetAttribute("Aware"))))
		end
	end
	local p = game.Players:GetPlayers()[1]
	print(string.format("MEN %5.1f %s you %.0f %.0f lit %.2f unseen %s hp %.0f |", os.clock() - t0, tostring(workspace:GetAttribute("Beat")), y and y.at.X or 0, y and y.at.Z or 0, y and y.lit or -1, tostring(p and p:GetAttribute("Unseen")), y and y.hum.Health or -1), table.concat(row, " | "))
end
]==])
