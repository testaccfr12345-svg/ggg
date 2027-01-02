-- secs 240
-- use docks_map
-- Mission 2, the hall: the real walls, racks, lamps and marks of the map. Three men with torches on their rounds, the camera of lane 3. A careful bot goes from the door through one lane to the crate with the new nails (W.lane = 1, 2, 3)
Y.base = 4
W.lane = W.lane or 1
Y.layout(docks_map, function(x, z) return z < 50 and z > -50 end)
Y.camera("lane3cam", 27, 12.4, -28.3, 25, 12, { Sweep = 26, Turn = 12, Wait = 2, Sees = 58, Half = 24, K = 0.9, Group = "hall" })
Y.data.fix = { lane1 = "LampWork1", lane2 = "LampWork2", lane3 = "LampWork3", stairs = "LampWorkStairs" }
local function round(...) local l = {} for _, m in { ... } do table.insert(l, { mark = m[1], from = m[2], to = m[3] }) end return l end
Y.data.loops = {
	M2_3 = round({ "M2_3_1", 1, 2 }, { "M2_3_2", 0, 0 }, { "M2_3_3", 2, 3 }, { "M2_3_4", 1, 1.5 }),
	M2_5 = round({ "M2_5_1", 5, 5 }, { "M2_5_2", 0, 0 }, { "M2_5_3", 2, 3 }, { "M2_5_4", 0, 0 }, { "M2_5_5", 2, 3 }),
	M2_4 = round({ "M2_4_1", 1, 1 }, { "M2_4_2", 5, 5 }, { "M2_4_3", 1, 1 }, { "M2_4_2", 0, 0 }),
}
Y.open(true)
Y.player(-10, 42.3, -10, 20)
local men = {}
for _, n in { "M2_3", "M2_4", "M2_5" } do
	local m = docks_map.marks[n .. "_1"]
	men[n] = Y.man(n, "Soldier", m[1], m[3], m[4], m[5], { group = "hall", light = true, k = 0.6 })
	Y.track(men[n], 1)
end
local worst, loud = {}, nil
task.spawn(function()
	while not Y.dead do
		for n, m in men do worst[n] = math.max(worst[n] or 0, m:GetAttribute("Aware") or 0) if not loud and (Y.st(m) == "alert" or Y.st(m) == "combat") then loud = n end end
		worst.cam = math.max(worst.cam or 0, map.Cam_lane3cam:GetAttribute("Aware") or 0)
		task.wait()
	end
end)
Y.god = true
local WAYS = { { { -10, 38 }, { -16, 36 }, { -24, 33 }, { -26, 20 }, { -26, 4 }, { -26, -18 }, { -14, -24 }, { 2, -25 }, { 15, -30 } }, { { -4, 38 }, { -2, 30 }, { -4.5, 14 }, { -4.5, -18 }, { 2, -25 }, { 15, -30 } }, { { 4, 38 }, { 20, 34 }, { 20, 14 }, { 19, -8 }, { 18, -22 }, { 15, -30 } } }
for i, p in WAYS[W.lane] do
	local ok = Y.sneak({ p }, 50)
	Y.say(string.format("point %d (%g, %g) %s, noticed 3: %.2f 4: %.2f 5: %.2f camera: %.2f %s", i, p[1], p[2], ok and "there" or "NOT SAFE for 50 s", worst.M2_3 or 0, worst.M2_4 or 0, worst.M2_5 or 0, worst.cam or 0, loud and "SEEN by " .. loud or ""))
	if loud then break end
end
print(string.format("RESULT lane %d: %s after %.0f s, noticed at most %.2f %.2f %.2f, camera %.2f", W.lane, loud and "seen by " .. loud or "through unseen", Y.now(), worst.M2_3 or 0, worst.M2_4 or 0, worst.M2_5 or 0, worst.cam or 0))
Y.over()
