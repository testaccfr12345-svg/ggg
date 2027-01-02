-- stands in front of every bot_<part>.lua (run.py, world.py). U = how a player uses things, with the word on his screen and the button, not past it
--   U.use(id, walk, o) -> true | false, why     walks nearer if he has to (walk(x, z) is the bot's own), looks at it, waits for the word, presses or holds. o.near = false: does not walk
--   U.grip(id, seconds) -> true | false         takes it and lets go too early (a use with Keep)
--   U.at(id) -> Vector3 | nil
--   U.play(ID)            tells the director to begin: from the start, or from the checkpoint in the workspace attribute From (field points of the part)
--   U.enough(beat)        true: the run ends here (attribute Until). Then the bot does nothing more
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
			local Puzzle = require(game:GetService("ReplicatedStorage"):WaitForChild("Puzzle")) -- a bot is no player of small games: it leaves them, and says itself what would have come
			local since
			game:GetService("RunService").Heartbeat:Connect(function()
				if not Puzzle.open() then
					since = nil
				elseif not since then
					since = os.clock()
				elseif os.clock() - since > 1.5 then
					since = os.clock() + 2
					Puzzle.leave()
				end
			end)
		]])
	end
	function U.play(ID)
		local remote, from = RS:WaitForChild("Mission"), workspace:GetAttribute("From")
		if from then RS:WaitForChild("BotAsk"):InvokeServer("from", ID, from) end
		remote:FireServer("play", ID, from ~= nil)
	end
	function U.enough(beat)
		if workspace:GetAttribute("Until") ~= beat then return false end
		_G.DONE = true
		print("BOT DONE until", beat)
		RS.BotAsk:InvokeServer("done")
		return true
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
		task.wait(hold > 0 and hold + 0.8 or 0.25)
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
