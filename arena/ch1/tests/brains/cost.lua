-- secs 24
-- 8 men in a fight: what do they cost? Three runs, the differences are the answer (processor time of a whole frame, run.py takes it from the bench mode of the engine):
--   run.py cost --fps 60 --secs 14          run.py cost draw=false ...  (nobody draws them = the client is missing)          run.py cost n=0 ...  (nobody there)          calls=true = which words of the engine cost most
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
