-- stands in front of every bot_<part>.lua (run.py, world.py). U = how a player uses things, with the word on his screen and the button, not past it
--   U.use(id, walk, o) -> true | false, why     walks nearer if he has to (walk(x, z) is the bot's own), looks at it, waits for the word, presses or holds. o.near = false: does not walk
--   U.grip(id, seconds) -> true | false         takes it and lets go too early (a use with Keep)
--   U.at(id) -> Vector3 | nil
local U = {}
do
	local RS, P = game:GetService("ReplicatedStorage"), T.plr()
	local Places, Loot = require(RS:WaitForChild("Places")), require(RS:WaitForChild("Loot"))
	if not _G.press then -- the living Use of the game says what it shows
		T.script([[
			local Use = require(game:GetService("ReplicatedStorage"):WaitForChild("Use"))
			local P = game:GetService("Players").LocalPlayer
			game:GetService("RunService").Heartbeat:Connect(function()
				local id, word, _, hold = Use.shown()
				P:SetAttribute("BotUse", id)
				P:SetAttribute("BotWord", word)
				P:SetAttribute("BotHold", id and (hold or 0) or nil)
			end)
		]])
	end
	function U.at(id)
		local u = Places.uses()[id]
		if u and u.at then return u.at end
		local lies = Loot.spot(nil, id)
		return lies and lies.Position + Vector3.new(0, 0.2, 0)
	end
	local function ready(id)
		local at, e = U.at(id), os.clock() + 2.5
		while P:GetAttribute("BotUse") ~= id do
			if at then T.look(at) end
			if os.clock() > e then
				return false, string.format("the word there is %s, he stands %s from it", tostring(P:GetAttribute("BotUse")), at and string.format("%.1f studs", (at - workspace.CurrentCamera.CFrame.Position).Magnitude) or "?")
			end
			task.wait()
		end
		return true
	end
	local function hud(name) P.PlayerGui:WaitForChild("HitHUD"):WaitForChild(name):Fire() end
	function U.step(id, walk)
		local at = U.at(id)
		local d = at and (at - T.root().Position) * Vector3.new(1, 0, 1)
		if d and d.Magnitude > 3.6 then local p = at - d.Unit * 2.6 walk(p.X, p.Z) end
	end
	function U.use(id, walk, o)
		if walk and not (o and o.near == false) then U.step(id, walk) end
		if _G.press then return _G.press(id) end
		local ok, why = ready(id)
		if not ok then return false, why end
		local hold = P:GetAttribute("BotHold") or 0
		hud("UsePressed")
		task.wait(hold + 0.25)
		hud("UseReleased")
		return true
	end
	function U.grip(id, seconds)
		if _G.grip then return _G.grip(id, seconds) end
		if not ready(id) then return false end
		hud("UsePressed")
		task.wait(seconds)
		hud("UseReleased")
		return true
	end
end
