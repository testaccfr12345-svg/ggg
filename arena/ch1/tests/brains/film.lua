-- secs 12
-- for films: run.py film scene=walk + film scene=meet + film scene=knee + film scene=die --watch 8 --size 640x300      (scene=torch at night). The camera stands where the scene says it, --cam moves it
W.mute = true
local kinds = { "Soldier", "Gunman", "Uzi", "Heavy" }
if W.scene == "walk" then -- four men walk past the camera, turn round, walk back. The first with a flashlight
	for i = 1, 4 do Y.mark("L" .. i, -13, -i * 3.4, 20, -i * 3.4) Y.mark("R" .. i, 13, -i * 3.4, -20, -i * 3.4) end
	for i, k in kinds do Y.data.loops["W" .. i] = { { mark = "R" .. i, from = 1, to = 1.2 }, { mark = "L" .. i, from = 1, to = 1.2 } } end
	Y.open(false) Y.cam(V(0, 6.5, 13), V(0, 1.9, -8), 40) Y.player(0, -185, 0, -200)
	for i, k in kinds do Y.man("W" .. i, k, -13, -i * 3.4, 20, -i * 3.4, { group = "W" .. i, light = i == 2 and true or nil }) end
elseif W.scene == "knee" then -- one kind fights behind a low wall, the player stands in front
	Y.box("Low", -4, 4, -1.4, 0, 0, 3.2) Y.box("Low2", 9, 15, -4, -2.6, 0, 3.2)
	Y.open(false) Y.cam(V(8, 4.6, 7), V(0, 2.2, -2.5), 46) Y.god = true Y.player(2, 32, 0, 0)
	local m = Y.man("K1", W.kind or "Soldier", 0, -9, 0, 30)
	task.wait(0.2) Y.Hub.order("K1", "attack")
elseif W.scene == "die" then -- one after the other, shot from the front, from the side, from behind, while walking
	Y.open(false) Y.cam(V(0, 5, 17), V(0, 1.6, 0), 40) Y.player(0, -185, 0, -200)
	local list = {}
	for i = 1, 6 do list[i] = Y.man("D" .. i, W.kind or kinds[(i - 1) % 4 + 1], -12.5 + i * 3.6, 0, -12.5 + i * 3.6, 30, { group = "D" .. i }) end
	task.wait(1)
	Y.mark("Far", -2, 12, -2, 30)
	Y.Hub.order("D3", "walk", "Far", 3.1)
	for i, from in { { 0, 1 }, { 1, 0.2 }, { 0.2, 1 }, { 0, -1 }, { -1, 0.5 }, { 0.3, 1 } } do
		task.wait(0.9)
		local m = list[i]
		m:SetAttribute("HitFrom", m.HumanoidRootPart.Position + V(from[1], 0, from[2]) * 20)
		m.Humanoid:TakeDamage(1000)
	end
elseif W.scene == "meet" then -- he sees you, raises the gun, shoots, is hit twice, falls
	Y.open(false) Y.cam(V(6.5, 4.4, 7.5), V(-0.4, 2.5, -0.5), 46) Y.god = true Y.player(2, 34, 0, 0)
	local m = Y.man("K1", W.kind or "Soldier", 0, 0, 14, 20)
	Y.wait(function() return Y.st(m) == "combat" end, 8, "he has seen me")
	task.wait(2.2)
	m:SetAttribute("HitFrom", V(2, 3, 34)) m.Humanoid:TakeDamage(20) task.wait(0.5) m.Humanoid:TakeDamage(20) task.wait(0.4)
	m.Humanoid:TakeDamage(1000)
elseif W.scene == "big" then -- the big man (1.12) beside a usual one: do gun, hands, boots fit?
	local h = game:GetService("ReplicatedStorage"):FindFirstChild("People") h = h and h:FindFirstChild("HEAVY")
	if h and h:GetScale() == 1 then h:ScaleTo(1.12) end
	Y.open(false) Y.cam(V(0, 4, 13), V(0, 2.9, 0), 34) Y.god = true Y.player(1, 34, 0, 0)
	Y.man("BIG", "Heavy", -2.6, 0, 4, 20, { post = 1 }) Y.man("USUAL", "Soldier", 2.6, 0, 8, 20, { post = 1 })
	task.wait(0.3) Y.Hub.order("BIG", "attack") Y.Hub.order("USUAL", "attack")
elseif W.scene == "torch" then -- night: men with flashlights and a camera
	for i, m in { { "A", -14, 0, -14, 20 }, { "B", 10, -6, 0, 20 }, { "C", -4, 12, -4, 30 } } do Y.mark(m[1], m[2], m[3], m[4], m[5]) end
	Y.data.loops = { T1 = { { mark = "A", from = 1, to = 1 }, { mark = "B", from = 1, to = 1 }, { mark = "C", from = 1, to = 1 } } }
	Y.box("Wall", -18, 18, -13, -12, 0, 10) Y.box("Crate", 4, 8, 2, 6, 0, 4)
	Y.camera("cam1", 9, 8, -11.6, 0, 10, { Sweep = 40, Turn = 20 })
	W.watch = true Y.lamp("L", 12, 8, 9)
	Y.open(true) Y.cam(V(2, 7, 24), V(-2, 3, 0), 60) Y.player(-2, 26, 0, 0)
	Y.man("T1", W.kind or "Soldier", -14, 0, -14, 20, { light = true, k = 0.01 })
end
Y.wait(function() return Y.now() > (W.secs or 11) end, 60)
Y.over()
