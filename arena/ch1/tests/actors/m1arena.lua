-- the alley of Mission 1 in grey: walls, things, steps, marks (numbers of flow/geo.py). For tests without the real map: `-- use m1arena` in a test
A.box('street', -72, 82, -63, -45, -2, 0) A.box('road', -72, 82, -45, -15, -2, -0.6) A.box('ground', -72, 82, -15, 172, -2, 0)
A.box("far houses W", -60, 10, -63, -60, 0, 30)
A.box("Marco's shutter", 10, 30, -61, -60, 0, 30)
A.box("far houses E", 30, 60, -63, -60, 0, 30)
A.box("house R1 (Sal's diner)", -57, -7, 0, 60, 0, 30)
A.box("house L1", 7, 57, 0, 40, 0, 40)
A.box("lock-up front right", -10, 5, 60, 61, 0, 30)
A.box("lock-up front left", 11, 13, 60, 61, 0, 30)
A.box("lock-up over the door", 5, 11, 60, 61, 7.4, 30)
A.box("lock-up side W", -10, -5, 61, 78, 0, 30)
A.box("lock-up side E", 12, 13, 61, 78, 0, 30)
A.box("house behind the lock-up", -10, 13, 78, 110, 0, 30)
A.box("house M", 27, 47, 50, 110, 0, 30)
A.box("arch 1 post S", 26.4, 27.6, 40, 41.6, 0, 30)
A.box("arch 1 post N", 26.4, 27.6, 48.4, 50, 0, 30)
A.box("house L2", 57, 77, 40, 110, 0, 20)
A.box("arch 2 post W", 47, 48.5, 109.4, 110.6, 0, 30)
A.box("arch 2 post E", 55.5, 57, 109.4, 110.6, 0, 30)
A.box("yard south E", 57, 67, 109, 110, 0, 20)
A.box("yard west", -15, 3, 110, 160, 0, 20)
A.box("yard north", 3, 63, 160, 162, 0, 40)
A.box("platform", 13, 27, 70, 110, 0, 4)
A.box("balcony", 3, 27, 110, 116, 0, 4)
A.box("rope gate fence W", -7, -3.5, 39.4, 39.8, 0, 8.4)
A.box("rope gate fence E", 3.5, 7, 39.4, 39.8, 0, 8.4)
A.box("yard fence S", 62.8, 63.2, 110, 132, 0, 8.4)
A.box("yard fence N", 62.8, 63.2, 148, 160, 0, 8.4)
A.box("covered car street W", -21.3, -6.7, -22.6, -16.6, -0.6, 4.1)
A.box("covered car street E", 42.7, 57.3, -43.4, -37.4, -0.6, 4.1)
A.box("sedan street", 26.7, 41.3, -22.5, -16.3, -0.6, 3.7)
A.box("dumpster 1", 2.8, 6.4, 6.8, 13.2, 0, 4.2)
A.box("boxes", 4.6, 6.6, 14.2, 18.6, 0, 2.4)
A.box("knife crate", -2.8, -1.0, 15.2, 17.0, 0, 2.2)
A.box("bin", -6.6, -3.8, 23.2, 25, 0, 3.0)
A.box("skip", -6.6, -0.8, 47.2, 59.5, 0, 4.1)
A.box("utility box", 24.2, 27, 51, 52.4, 0, 3.7)
A.box("bench", -1, 8, 76, 78, 0, 3.4)
A.box("box pile", 9, 12, 62.4, 66, 0, 4.1)
A.box("tool chest", -5, -2.4, 69, 73, 0, 4.2)
A.box("shelf", 10.4, 12, 67.5, 77.5, 0, 7)
A.box("balcony wall", 10, 27, 115.5, 116, 4, 7.6)
A.box("dumpster 4", 52.8, 56.4, 58.8, 65.2, 0, 4.2)
A.box("truck", 36.8, 57.7, 117.2, 124.8, 0, 11.2)
A.box("covered car yard", 45.5, 60.1, 126.4, 132.4, 0, 4.7)
A.box("barrier S1", 24.4, 29.6, 132.2, 133.8, 0, 3.7)
A.box("barrier S2", 29.8, 35, 131.4, 133, 0, 3.7)
A.box("barrier E", 43.2, 44.8, 136, 141.2, 0, 3.7)
A.box("barrier W", 23.2, 24.8, 139.4, 144.6, 0, 3.7)
A.box("bottle crates", 14.3, 17.9, 139.3, 142.2, 0, 3.4)
A.box("dumpster 3", 5.2, 8.8, 142.8, 149.2, 0, 4.2)
A.box("fire", 37, 39, 148, 150, 0, 2.9)
A.box("roof post W", 30.1, 30.7, 146.7, 147.3, 0, 9.6)
A.box("roof post E", 45.3, 45.9, 146.7, 147.3, 0, 9.6)
A.box("cable drum", 47.6, 51.2, 149.6, 153.2, 0, 3.6)
A.box("brick pallet", 21, 25, 151.4, 155.4, 0, 3.6)
A.box("drums", 58.2, 61.8, 114, 118.4, 0, 2.9)
A.box("seat crate", -5.7, -3.9, 15.4, 17.2, 0, 1.5)
local function ramp(name, x0, x1, z0, z1, y0, y1) -- stairs are walked as slopes
	local p = A.box(name, x0, x1, z0, z1, 0, 0.4)
	local a, c = Vector3.new((x0 + x1) / 2, y0, z0), Vector3.new((x0 + x1) / 2, y1, z1)
	p.Size = Vector3.new(x1 - x0, 1, (c - a).Magnitude)
	p.CFrame = CFrame.lookAt((a + c) / 2, c) * CFrame.new(0, -0.5, 0)
end
ramp("steps up", 13, 27, 62, 70, 0, 4) ramp("steps down", 3, 10, 124, 116, 0, 4)
workspace:SetAttribute("Mission", "M1")
local D = require(RS.Missions.M1_Data)
for n, m in D.marks do A.mark(n, m[1], m[2], m[3], m[4], m[5]) end
local M = {}
function M.spawn(who) -- as the director does it
	local d = D.men[who]
	return A.man(who, d.kind, d.at[1], d.at[2], d.at[3], d.look[1], d.look[3], { Group = d.group or who, sees = d.sees, k = d.k, hearWalk = d.hearWalk, hearRun = d.hearRun, health = d.health, fight = d.fight })
end
function M.talk(m, list, state) -- the director's word talk: false = he was disturbed
	for _, x in list do
		local stop = Clock.now() + (type(x) == "number" and x or require(RS.Lines).get(x).stay)
		if type(x) == "string" then
			m:SetAttribute("Talk", x) m:SetAttribute("TalkAt", Clock.now())
			A.say("LINE", m:GetAttribute("Who"), x, require(RS.Lines).get(x).text)
		end
		while Clock.now() < stop do
			if state and m:GetAttribute("State") ~= state or m:GetAttribute("Dead") then A.say("TALK CUT", m:GetAttribute("Who"), x) return false end
			task.wait()
		end
	end
	return true
end
