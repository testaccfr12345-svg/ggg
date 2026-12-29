-- played by test_stage.py inside the running game (client): every way a scene can end, and that nothing stays behind
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local lp = Players.LocalPlayer
local Stage = require(RS:WaitForChild("Stage"))
local Shell = require(RS:WaitForChild("SceneShell"))
local Control = require(RS:WaitForChild("Control"))
local bad, done = 0, 0
local function check(ok, what)
	done += 1
	if not ok then
		bad += 1
	end
	print((ok and "TEST ok    " or "TEST WRONG ") .. what)
end
local function count()
	local n = 0
	for _, i in workspace:GetDescendants() do
		if i:IsA("BasePart") or i:IsA("Light") or i:IsA("Attachment") or i:IsA("ParticleEmitter") or i:IsA("Beam") then
			n += 1
		end
	end
	return n
end
local function settled(what, before)
	task.wait(0.8)
	local folder = workspace:FindFirstChild("StageCast")
	check((not folder or #folder:GetChildren() == 0) and not workspace:FindFirstChild("FilmMen") and not workspace:FindFirstChild("FilmStage"), what .. ": nobody and nothing of it is left")
	check(Shell.now() == nil, what .. ": no scene is open")
	for _, thing in { "camera", "look", "move", "act", "hud" } do
		if not Control.free(thing) then
			check(false, what .. ": " .. thing .. " is still taken by " .. tostring(Control.owner(thing)))
		end
	end
	local gui = lp.PlayerGui:FindFirstChild("SceneFrame")
	check(not gui or not gui.Enabled or not gui.Black.Visible, what .. ": the picture is open")
	local n = count()
	check(math.abs(n - before) <= 6, string.format("%s: %d things before, %d after", what, before, n))
end
while time() < 3 do -- the other map is really gone by then
	task.wait()
end
local function play(id, o)
	local r = {}
	task.spawn(function()
		r.how = Stage.play(id, o)
		r.at = time()
	end)
	return r
end
local function till(r, secs)
	local t = time()
	while not r.how and time() - t < secs do
		task.wait()
	end
	return r.how
end
local LIST = {
	function() -- to the end, three kinds
		for _, id in { "labscene", "labeyes", "labfree" } do
			local before = count()
			local long, rows = Stage.length(id)
			local t = time()
			local r = play(id)
			till(r, long + 5)
			check(r.how == "end", string.format("%s ends by itself: %s after %.1f s, planned %.1f, %d words", id, tostring(r.how), time() - t, long, #rows))
			settled(id, before)
		end
	end,
	function() -- thrown away in the middle, at different moments
		for _, after in { 0, 0.05, 1.3, 4.2 } do
			local before = count()
			local r = play("labscene")
			if after > 0 then
				task.wait(after)
			end
			Stage.stop()
			till(r, 2)
			check(r.how == "stop", "thrown away after " .. after .. " s: " .. tostring(r.how))
			settled("thrown away " .. after, before)
		end
		local before = count()
		local one = play("labscene")
		task.wait(0.7)
		local two = play("labfree") -- a second one begins: the first goes, cleanly
		till(one, 1)
		check(one.how == "stop" and two.how == nil, "a second scene ends the first: " .. tostring(one.how))
		task.wait(0.4)
		Stage.stop()
		till(two, 1)
		check(two.how == "stop", "the free one can be thrown away too: " .. tostring(two.how))
		settled("two scenes", before)
	end,
	function() -- the pause lies over it, then it goes on
		for _, id in { "labscene", "labfree" } do
			local before = count()
			local r = play(id)
			task.wait(1)
			local _, t0 = Stage.now()
			local menu = Control.take("menu", { "look", "move", "act", "hud" }, { over = true })
			workspace:SetAttribute("PausedAt", 1)
			task.wait(1)
			local _, t1 = Stage.now()
			workspace:SetAttribute("PausedAt", nil)
			menu:free()
			check(t0 and t1 and t1 - t0 < 0.08, string.format("%s stands still in the pause: %.2f then %.2f", id, t0 or -1, t1 or -1))
			task.wait(0.5)
			local _, t2 = Stage.now()
			check(t2 and t2 > (t1 or 0) + 0.3, string.format("%s goes on after it: %.2f", id, t2 or -1))
			Stage.stop()
			till(r, 1)
			settled("pause " .. id, before)
		end
	end,
	function() -- two taps: the keys come from outside (test_stage.py), the first at 0.8 s, the second at 1.4 s after the word KEYS
		local before = count()
		local r = play("labscene")
		print("TEST keys now")
		till(r, 5)
		check(r.how == "skip", "two keys skip it: " .. tostring(r.how))
		settled("skip", before)
	end,
	function() -- the intro film: a piece to its end, thrown away in the fire, in the room and in picture 5, and the last seconds into the game
		Stage.warm("intro")
		task.wait(0.5)
		local before
		for _, c in { { "intro", 0, 3.2, nil, "end" }, { "intro", 74, nil, 2.4, "stop" }, { "intro", 107, nil, 1.6, "stop" }, { "home", nil, nil, 2, "stop" }, { "intro", 118, nil, nil, "end" } } do
			local id, from, to, after, want = c[1], c[2], c[3], c[4], c[5]
			local r = play(id, { from = from, to = to })
			task.wait(after or 0.1)
			local n = 0
			for _, name in { "FilmMen", "FilmStage" } do
				n += workspace:FindFirstChild(name) and #workspace[name]:GetDescendants() or 0
			end
			if after then
				Stage.stop()
			end
			till(r, 20)
			check(r.how == want, string.format("%s from %s: %s, %d things of its own", id, tostring(from), tostring(r.how), n))
			if want == "end" and from == 118 then
				local cf = workspace.CurrentCamera.CFrame
				check(true, "the first look of the game: " .. tostring(cf.Position) .. " looks " .. tostring(cf.LookVector))
			end
			task.wait(1)
			before = before or count()
			settled(id .. " " .. tostring(from), before)
		end
	end,
}
for i, f in LIST do
	if WHICH == 0 or WHICH == i then
		f()
	end
end
print("TEST done", done, "wrong", bad)
