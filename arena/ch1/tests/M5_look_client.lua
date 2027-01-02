-- pictures of Mission 5 (client half): stands at the marks, looks where he would look, T.snap says which picture is which
local RS = game:GetService("ReplicatedStorage")
local remote, ask = RS:WaitForChild("Mission"), RS:WaitForChild("LookAsk", 20)
local tour = workspace:GetAttribute("Tour") or "way"
T.untilTrue(function() return workspace:GetAttribute("Phase") == "play" and workspace:FindFirstChild("Map_M5") end, 20, "play")
T.script([[ local H = require(game:GetService("ReplicatedStorage"):WaitForChild("HudText")) H.choice = function() task.wait(0.6) return 2 end ]])
local M = workspace.Map_M5.Marks
local function at(mark, look, name, up)
	ask:InvokeServer("put", mark)
	task.wait(0.15)
	T.look(M[look].Position + Vector3.new(0, up or 4, 0), 0)
	task.wait(0.85)
	T.look(M[look].Position + Vector3.new(0, up or 4, 0), 0)
	T.snap(name)
end
if tour == "way" then
	task.wait(1.2) T.snap("nail")
	at("Gate", "InsideDoor", "yard", 3) at("CoverPorch", "PipeFoot", "porch", 6)
	at("InsideDoor", "M5_2", "counting") at("EYES", "M5_4_2", "corridor", 3) at("CorridorIn", "BigLamp", "press") at("BAG1", "SafeKneel", "store", 3)
elseif tour == "big" then
	task.wait(1) remote:FireServer("event", "x")
	ask:InvokeServer("flag", "safe") task.wait(1.5) T.snap("bags")
	task.wait(1) remote:FireServer("use", "phone") task.wait(12) remote:FireServer("use", "bag1") task.wait(0.5) T.snap("bag")
	ask:InvokeServer("put", "LAMP")
	T.untilTrue(function() return workspace:GetAttribute("Beat") == "bigman" end, 30, "bigman")
	for i = 1, 6 do task.wait(0.95) T.snap("film" .. i) end
elseif tour == "lamp" then
	task.wait(1) ask:InvokeServer("put", "BigYou") remote:FireServer("event", "tap")
	for i = 1, 8 do local m = workspace.Enemies:FindFirstChild("BIGMAN") if m then T.look(m:GetPivot().Position + Vector3.new(0, 1, 0), 0) end task.wait(0.46) T.snap("lamp" .. i) end
elseif tour == "van" then
	task.wait(0.5) remote:FireServer("event", "handover") task.wait(8) remote:FireServer("use", "van")
	T.untilTrue(function() return workspace:GetAttribute("Beat") == "run" end, 30, "run") task.wait(2.5) T.snap("van1") task.wait(9) T.snap("van2") task.wait(5) T.snap("van3")
end
