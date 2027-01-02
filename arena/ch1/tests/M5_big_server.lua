-- the big man alone, with his real brain (server): workspace attribute How = still | gun | dark | throw. Prints twice a second what he does
workspace:SetAttribute("Start", "M5:LAMP")
workspace:SetAttribute("Trace", true)
task.wait(2)
T.script([==[
local Hub = require(game.ServerScriptService.EnemyHub)
local Senses = require(game.ServerScriptService.Senses)
local t0 = os.clock()
while os.clock() - t0 < 80 do
	task.wait(0.5)
	local m, y = Hub.first("BIGMAN"), Senses.you()
	local p = game.Players:GetPlayers()[1]
	local h = p and p.Character and p.Character:FindFirstChild("Humanoid")
	if m then
		local r = m.HumanoidRootPart.Position
		print(string.format("BIG %5.1f %s state %s duel %s life %s at %.1f %.1f gap %.1f lit %.2f him %.2f hp %.0f act %s hold %s", os.clock() - t0, tostring(workspace:GetAttribute("Beat")), tostring(m:GetAttribute("State")), tostring(m:GetAttribute("Duel")), tostring(m:GetAttribute("Life")), r.X, r.Z, y and ((y.at - r) * Vector3.new(1, 0, 1)).Magnitude or -1, y and y.lit or -1, Senses.lit(r), h and h.Health or -1, tostring(m:GetAttribute("Act")), tostring(m:GetAttribute("Hold"))))
	else
		print("BIG", tostring(workspace:GetAttribute("Beat")), "is down or not there, hp", h and h.Health)
	end
end
]==])
