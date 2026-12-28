-- secs 24
-- n men (8) in a fight: what do they cost? run.py reads it out of the profiler of the engine (os.clock is no real time there): run.py cost [n=8] [kind=Heavy] --fps 60 --all. n = 0 = the same yard without anybody
W.mute = true
for i = -2, 2 do Y.box("Low", i * 12 - 3, i * 12 + 3, -31, -29.6, 0, 3.2) Y.box("Tall", i * 12 + 4, i * 12 + 7, -49, -46, 0, 8) end
Y.open(false)
Y.god = true
Y.player(0, 2, 0, -40)
local kinds = { "Soldier", "Gunman", "Uzi", "Heavy", "Soldier", "Gunman", "Uzi", "Soldier" }
for i = 1, W.n or 8 do Y.man("P" .. i, W.kind or kinds[i], (i - 4.5) * 7, -40, 0, 2) end
task.wait(W.secs or 24)
print(string.format("men %d, bullets %d, rays %d", W.n or 8, Y.Senses.count.shots, Y.Senses.count.rays or -1))
Y.over()
