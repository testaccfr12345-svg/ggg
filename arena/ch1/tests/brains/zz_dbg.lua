-- secs 20
Y.box("Wall", -2, 2, -30, -10, 0, 8)
for n, m in { A1 = { -10, -10, -10, -20 }, Exit = { -40, -30, -50, -30 } } do Y.mark(n, m[1], m[2], m[3], m[4]) end
Y.open(false) Y.player(-60, 60, 0, 60)
local a = Y.man("LOOPER", "Gunman", -10, -10, -10, -20, { group = "A" })
task.wait(1) Y.Hub.order("LOOPER", "place", "Exit") task.wait(0.3)
local E = Y.Senses.men[a]
local b = Y.man("LIES", "Soldier", -10, -14, -10, -30, { group = "B" }) b.Humanoid.Health = 0
for i = 1, 12 do task.wait(0.2) print(string.format("%.2f %s look %s align %s aim %s at %s", Y.now(), E.state, tostring(E.hrp.CFrame.LookVector), tostring(E.align.Enabled and E.align.CFrame.LookVector), tostring(E.aimAt), tostring(E.hrp.Position))) end
Y.over()
