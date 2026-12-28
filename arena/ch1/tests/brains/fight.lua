-- secs 75
-- W.kind (Soldier), W.n men (1), W.dist (32), W.move = stand | side | cover, W.open = nothing for them to hide behind. The player cannot die: every 100 points of damage are one fall, so one run gives many
W.kind, W.n, W.dist, W.move = W.kind or "Soldier", W.n or 1, W.dist or 32, W.move or "stand"
W.mute = W.mute == nil and W.n > 1
if not W.open then
	Y.box("Low", -14, -8, -31, -29.6, 0, 3.2) Y.box("Low", 7, 12, -35, -33.6, 0, 3.2) Y.box("Tall", -3, 3, -49, -47, 0, 8) Y.box("Low", -22, -15, -53, -51.6, 0, 3.2) Y.box("Tall", 17, 20, -57, -54, 0, 8)
end
Y.box("Mine", -3.2, 3.2, -1.6, -0.4, 0, 3.2) Y.box("MineTall", 12, 18, -1.6, -0.4, 0, 8)
Y.open(false)
Y.god = true
Y.player(W.move == "stand" and -9 or 0, 2, 0, -40)
local list = {}
for i = 1, W.n do
	list[i] = Y.man("P" .. i, W.kind, (i - (W.n + 1) / 2) * 9, 2 - W.dist, 0, 2)
	if i == 1 or W.trackall then Y.track(list[i]) end
end
local born, seen, first = Y.now(), nil, nil
local C = Y.Senses.count
C.shots, C.pins, C.hits = 0, 0, 0 -- (several fights in one run)
task.spawn(function()
	while not Y.dead do
		for _, m in list do if not seen and (Y.st(m) == "alert" or Y.st(m) == "combat") then seen = Y.now() - born end end
		if not first and C.shots > 0 then first = Y.now() - born Y.lifeAt = Y.now() Y.life = 100 table.clear(Y.falls) end
		task.wait()
	end
end)
if W.move == "side" then
	task.spawn(function() while not Y.dead do Y.walk({ { 11, 2 }, { -11, 2 } }, W.speed or 12) end end)
elseif W.move == "cover" then -- as people play: some seconds behind the low wall, then up for a shot
	task.spawn(function() while not Y.dead do Y.crouch(true) task.wait(1.8) Y.crouch(false) task.wait(1.4) end end)
end
local s0, h0, p0, t0 = 0, 0, 0, 0
while Y.now() < (W.secs or 70) do
	task.wait(1)
	if W.mute == false and math.floor(Y.now()) % 10 == 0 then Y.say("shots", C.shots, "pins", C.pins, "hits", C.hits) end
end
local sum = 0
table.sort(Y.falls)
for _, f in Y.falls do sum += f end
-- each entry is the time since the last fall
print(string.format("RESULT %s n %d dist %d %s: seen after %.2f s, first bullet %.2f s, hits per 100 bullets %.0f (%d of %d, %d into cover), %d falls, one every %.1f s (fastest %.1f), damage a second %.1f", W.kind, W.n, W.dist, W.move, seen or -1, first or -1, 100 * C.hits / math.max(C.shots, 1), C.hits, C.shots, C.pins, #Y.falls, sum / math.max(#Y.falls, 1), Y.falls[1] or -1, Y.damage / math.max(Y.now() - born - (first or 0), 1)))
Y.over()
