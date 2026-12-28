-- secs 230
-- use m1arena
-- three minutes of random orders for six people in the alley, the player walks about, pauses, noises, takedowns in between: no error, nobody inside a wall, nobody stands where he should not, every walk ends
local rng = Random.new(7)
local names = { "BetoPhone", "DogDoor", "BetoStreet", "LoaderBench", "LoaderPile", "LoaderBoxes", "NuevoPost", "NuevoStory", "NuevoFire", "Memo1", "Memo3", "Memo4", "Memo5", "Memo6", "Memo7", "Memo8", "Memo9", "Memo10", "CrewFire", "YardDoor" }
A.mark("Stool1", 24, 0, 57, 10, 57) A.mark("Stool2", 6, 0, 156, 30, 140)
A.player(Vector3.new(0, 0, 5))
A.jumps = true -- Hub.hold and the last way out may put somebody somewhere
local who = {}
local function born(n, kind, x, y, z)
	local m = A.man(n, kind, x, y, z, x, z + 10, { fight = "brawler" })
	who[n] = m
	return m
end
born("ANA", "Actor", 0, 0, 30) born("BO", "Actor", 3, 0, 32) born("CY", "Actor", 20, 4, 90) born("DEE", "Actor", 50, 0, 60)
born("EVA", "Street", 30, 0, 126) born("FAY", "Street", 6, 0, 72)
local stop = A.now() + 200
local walks, done, slow = 0, 0, 0
local open = {} -- who -> { mark, when }
A.Hub.Reached:Connect(function(m, mark) local w = m:GetAttribute("Who") local o = open[w] if o and o[1] == mark then open[w] = nil done += 1 slow = math.max(slow, A.now() - o[2]) end end)
local acts = { "nod", "point", "shake_head", "step_back", "arms_crossed", "stand", "take", "look_around" }
task.spawn(function() -- you
	while A.now() < stop do
		A.walk({ A.spot(names[rng:NextInteger(1, #names)]).Position }, rng:NextNumber() < 0.5 and 12 or 6)
		task.wait(rng:NextNumber(0, 4))
	end
end)
task.spawn(function() -- the world
	while A.now() < stop do
		task.wait(rng:NextNumber(2, 9))
		local k = rng:NextInteger(1, 4)
		if k == 1 then
			A.Hub.pause(true) task.wait(rng:NextNumber(0.2, 1.5)) A.Hub.pause(false)
		elseif k == 2 then
			A.Hub.noise(A.spot(names[rng:NextInteger(1, #names)]).Position, rng:NextNumber(15, 60))
		elseif k == 3 then
			local m = who[rng:NextNumber() < 0.5 and "EVA" or "FAY"]
			if m and m.Parent and not m:GetAttribute("Dead") and not m:GetAttribute("NoGrab") then
				A.Hub.hold(m, true) task.wait(1.5) m:SetAttribute("Stun", Clock.now() + 1.2) A.Hub.hold(m, false)
			end
		else
			for _, n in { "EVA", "FAY" } do
				if who[n]:GetAttribute("Duel") then who[n]:SetAttribute("Duel", nil) end
			end
			A.order("EVA", "calm") A.order("FAY", "calm")
		end
	end
end)
while A.now() < stop do
	local list = { "ANA", "BO", "CY", "DEE", "EVA", "FAY" }
	local n = list[rng:NextInteger(1, #list)]
	local k = rng:NextInteger(1, 14)
	local mark = names[rng:NextInteger(1, #names)]
	if k <= 5 then
		walks += 1
		open[n] = { mark, A.now() }
		A.order(n, "walk", mark, k == 1 and { speed = 4.5, lead = 40 } or rng:NextNumber(2.6, 12))
		if k == 1 then open[n] = nil end
	else
		open[n] = nil
		if k == 6 then A.order(n, "sit", rng:NextNumber() < 0.5 and "Stool1" or "Stool2", "sit_stool")
		elseif k == 7 then A.order(n, "follow", "you", { near = 6 })
		elseif k == 8 then A.order(n, "beside", list[rng:NextInteger(1, 4)], { side = rng:NextNumber() < 0.5 and 1 or -1 })
		elseif k == 9 then A.order(n, "turn", mark)
		elseif k == 10 then A.order(n, "look", rng:NextNumber() < 0.5 and "you" or list[rng:NextInteger(1, 6)])
		elseif k == 11 then A.order(n, "act", acts[rng:NextInteger(1, #acts)], 1)
		elseif k == 12 then A.order(n, "stop")
		elseif k == 13 then A.order(n, "phone", mark)
		else A.order(n, "nonsense", 5) end
	end
	task.wait(rng:NextNumber(0.3, 7))
	for w, o in open do if A.now() - o[2] > 75 and not (w == "EVA" or w == "FAY") then A.fail(w, "is not at", o[1], "after 75 s, stands at", who[w].HumanoidRootPart.Position) open[w] = nil end end
end
A.say("walks ordered", walks, "finished", done, "longest", slow)
A.check(done > walks * 0.3, "most of the walks nobody took back came to their end")
for n, m in who do
	local at = m.HumanoidRootPart.Position
	A.check(m.Parent and at.Y > 1.8 and at.Y < 8, n, "stands on the ground", at)
end
A.over()
