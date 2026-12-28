-- secs 60
-- where does the engine lead him? One man runs round the rows and crates of the yard, every way is written down
Y.box("RowA", -14, -8, -12, 22, 0, 8) Y.box("RowB", 6, 12, -12, 22, 0, 8) Y.box("Crate1", -4, 0, 24, 28, 0, 5) Y.box("Crate2", 1, 4, -20, -17, 0, 3.2)
Y.box("WallL", -30, -4, -32, -31, 0, 9) Y.box("WallR", 5, 30, -32, -31, 0, 9)
for i, m in { { -21, 23 }, { 0, -26 }, { 15, 20 }, { 1, 2 }, { -27, -40 }, { 21, 24 }, { -10, -14 } } do Y.mark("P" .. i, m[1], m[2], m[1], m[2] - 5) end
Y.open(false) Y.player(-190, 190, -190, 230)
local m = Y.man("RUN", W.kind or "Soldier", -21, 23, 0, 0, { group = "R" })
local E = Y.Senses.men[m]
local bad = 0
for i = 2, 7 do
	local there = nil
	local t0 = Y.now()
	local cf = Y.Senses.mark("P" .. i)
	Y.Senses.go(E, cf.Position + V(0, 3, 0), W.speed or 12.5, function(ok) there = ok end)
	task.wait(0.15)
	if E.way then local s = {} for _, p in E.way.points do table.insert(s, string.format("%.1f,%.1f", p.X, p.Z)) end Y.say("way to P" .. i, table.concat(s, "  ")) end
	local last, slow = m.HumanoidRootPart.Position, 0
	while there == nil and Y.now() - t0 < 12 do
		task.wait(0.25)
		local p = m.HumanoidRootPart.Position
		if (p - last).Magnitude < 0.6 then slow += 1 Y.say("  hangs at", string.format("%.1f %.1f", p.X, p.Z), "point", E.way and E.way.i, "of", E.way and #E.way.points, "tries", E.way and E.way.tries) end
		last = p
	end
	local d = ((m.HumanoidRootPart.Position - cf.Position) * V(1, 0, 1)).Magnitude
	Y.check(there and slow < 3 and d < 2, "P" .. i, "after", string.format("%.1f s, %.1f away, hung %d times", Y.now() - t0, d, slow))
end
Y.over()
