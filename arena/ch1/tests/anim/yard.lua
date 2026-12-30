-- secs 45
-- use m1arena
-- the three of the yard with their real brains, you behind the crates, then on the run
A.player(Vector3.new(36, 0, 141), Vector3.new(66, 0, 140))
for _, n in { "TITO", "FLACO", "RAFA" } do local d = D.men[n] A.man(n, d.kind, d.at[1], d.at[2], d.at[3], d.look[1], d.look[3], { Group = "yard", sees = d.sees, k = d.k, hearWalk = d.hearWalk, hearRun = d.hearRun, health = d.health }) end
task.wait(1)
for _, n in { "TITO", "FLACO", "RAFA" } do A.order(n, "attack") end
task.wait(12)
A.walk({ Vector3.new(28, 0, 139), Vector3.new(22, 0, 136), Vector3.new(12, 0, 129) }, 12)
task.wait(12)
A.walk({ Vector3.new(22, 0, 136), Vector3.new(30, 0, 141) }, 12)
task.wait(14)
A.over()
