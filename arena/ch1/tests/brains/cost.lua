-- secs 40
-- 8 men in a fight: what do they cost? Server: the time of SoldierAI, Senses and Stealth in a frame (Senses.count.ms). The client side is measured by a probe around ArmedMen (run.py puts it in)
W.mute = true
for i = -2, 2 do Y.box("Low", i * 12 - 3, i * 12 + 3, -31, -29.6, 0, 3.2) Y.box("Tall", i * 12 + 4, i * 12 + 7, -49, -46, 0, 8) end
Y.open(false)
Y.god = true
Y.player(0, 2, 0, -40)
local kinds = { "Soldier", "Gunman", "Uzi", "Heavy", "Soldier", "Gunman", "Uzi", "Soldier" }
for i = 1, W.n or 8 do Y.man("P" .. i, W.kind or kinds[i], (i - 4.5) * 7, -40, 0, 2) end
task.wait(2)
Y.Senses.count.list = {}
task.wait(W.secs or 25)
local l = Y.Senses.count.list
table.sort(l)
local sum = 0 for _, x in l do sum += x end
print(string.format("RESULT server, %d men: middle %.2f ms a frame, half of them under %.2f, 9 of 10 under %.2f, worst %.2f (%d frames)", W.n or 8, sum / math.max(#l, 1), l[math.max(1, #l // 2)] or -1, l[math.max(1, math.floor(#l * 0.9))] or -1, l[#l] or -1, #l))
Y.over()
