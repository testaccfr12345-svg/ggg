-- secs 8
Y.open(false) Y.god = true Y.player(0, 2, 0, -40)
local m = Y.man("P1", "Soldier", 0, -28, 0, 2)
local E = Y.Senses.men[m]
for i = 1, 12 do task.wait(0.4)
	print(string.format("%.1f st %s up %s hiding %s quiet %s hush %s fireAfter %.2f burst %s nextBurst %.2f run %s vis %s ammo %s yaw %.1f reloading %s token %s", Y.now(), E.state, tostring(E.up), tostring(E.hiding), tostring(E.quiet), tostring(E.hush), E.fireAfter - Y.Hub.now(), tostring(E.burst), E.nextBurst - Y.Hub.now(), tostring(E.running), tostring(E.visible), tostring(E.ammo), math.deg(Y.Senses.yawTo(E, E.aimAt or m.HumanoidRootPart.Position)), tostring(E.reloading), tostring(E.waitsAt)))
end
Y.over()
