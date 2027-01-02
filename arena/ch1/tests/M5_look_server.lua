-- pictures of Mission 5 (server half): workspace attribute Tour = "way" (start to store) | "big" (film, lamp, bag) | "van"
local tour = workspace:GetAttribute("Tour") or "way"
workspace:SetAttribute("Start", ({ way = "M5:NAIL", big = "M5:COUNT", van = "M5:BAG1", lamp = "M5:LAMP" })[tour])
local ask = Instance.new("RemoteFunction")
ask.Name = "LookAsk"
ask.OnServerInvoke = function(_, what, a)
	if what == "put" then
		local m = workspace.Map_M5.Marks[a]
		T.char():PivotTo(m.CFrame + Vector3.new(0, 2.8, 0))
	elseif what == "flag" then
		T.script('require(game.ServerScriptService.Maps).flag(workspace.Map_M5, "' .. a .. '", true)')
	end
	return true
end
ask.Parent = game:GetService("ReplicatedStorage")
