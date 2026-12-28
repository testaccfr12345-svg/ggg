-- secs 150
-- W.who = Vargo | Bodyguard. The bot has a rifle that never misses what it can see (dmg every 0.45 s). With the bodyguard it stands in the dark for 30 s and only shoots at every second glow of his watch, then it lights a lamp every six seconds
W.who = W.who or "Vargo"
Y.box("WallN", -26, 26, -31, -30, 0, 12) Y.box("WallS", -26, 26, 20, 21, 0, 12) Y.box("WallW", -27, -26, -31, 21, 0, 12) Y.box("WallE", 26, 27, -31, 21, 0, 12)
Y.box("Desk", -5, 5, -21, -18.6, 0, 3.2) Y.box("Shelf", -20, -14, -12, -10.6, 0, 8) Y.box("Sofa", 12, 19, -10, -7.6, 0, 3.2) Y.box("Pillar", -2, 0, 2, 4, 0, 9)
for i, l in { { -19, -24 }, { 19, -24 }, { -19, 10 }, { 19, 10 } } do Y.lamp("S" .. i, l[1], l[2], 9, { flag = "lamp" .. i, y = 7 }) end
Y.mark("VDesk", 0, -24, 0, 10) Y.mark("VShelf", -17, -14, 0, 10) Y.mark("VSofa", 15, -13, 0, 10) Y.mark("VBalcony", 0, -8, 0, 10) Y.mark("Chair", 0, -16, 0, 10)
Y.mark("Fix_S1", -24, -28, -24, -30)
Y.area("ROOM", -26, 26, -30, 20)
Y.open(true)
Y.god = true
Y.player(-8, 14, 0, -20)
local boss = W.who == "Vargo"
local m = boss and Y.man("VARGO", "Boss", 0, -24, 0, 10, { places = { "VDesk", "VShelf", "VSofa" }, last = "VBalcony", area = "ROOM", group = "V" })
	or Y.man("BODYGUARD", "Bodyguard", 0, -24, 0, 10, { lamps = { "S1", "S2", "S3", "S4" }, area = "ROOM", group = "V" })
Y.track(m, 0.5)
local hum = m:FindFirstChildOfClass("Humanoid")
Y.say("life", hum.Health, hum.MaxHealth)
local S, C = Y.Senses, Y.Senses.count
local flag = Y.Stealth.flag
m:GetAttributeChangedSignal("TapAt"):Connect(function() Y.say("TAP", m:GetAttribute("Tap")) end)
m:GetAttributeChangedSignal("Tell"):Connect(function() Y.say("TELL", m:GetAttribute("Tell")) end)
m:GetAttributeChangedSignal("ReloadAt"):Connect(function() Y.say("LOADS", m:GetAttribute("ReloadLen")) end)
local n0 = 0
task.spawn(function() while m.Parent do if C.shots + C.pins ~= n0 then n0 = C.shots + C.pins Y.say("bullets", n0, "hits", C.hits) end task.wait(0.4) end end)
Y.Hub.order("V", "attack")
task.wait(1)
Y.check(Y.st(m) == "combat" or Y.st(m) == "alert", "he fights", Y.st(m))
local dmg = W.dmg or 26
local litAt, glow, told = 30, 0, false
m:GetAttributeChangedSignal("Tell"):Connect(function() if m:GetAttribute("Tell") then glow += 1 told = glow % 2 == 0 end end)
local root = m.HumanoidRootPart
local spot = { { -8, 14 }, { 10, 12 }, { -12, 2 }, { 12, 0 } }
local si, moveAt = 1, 0
local worstLit = 0
while Y.now() < 140 and Y.st(m) ~= "beaten" and hum.Health > 0 and not m:GetAttribute("Dead") do
	local me = Y.char().HumanoidRootPart
	local sees = S.clear(me.Position + V(0, 1.4, 0), root.Position + V(0, m:GetAttribute("Crouch") and -0.6 or 1, 0))
	local visible = sees and (boss or m:GetAttribute("Tell") and told or S.lit(root.Position) > 0.5)
	if visible and Y.now() > 3 then
		m:SetAttribute("HitFrom", me.Position)
		hum:TakeDamage(dmg)
		task.wait(0.45)
	end
	if not boss then
		local s = S.lit(root.Position)
		if s > 0.5 and flag then worstLit += 1 end
		if Y.now() - litAt > 6 then
			litAt = Y.now()
			for i = 1, 4 do if not map:GetAttribute("F_lamp" .. i) then flag("lamp" .. i, true) Y.say("lamp", i, "on") break end end
		end
	end
	if Y.now() > moveAt then moveAt = Y.now() + 5 si = si % #spot + 1 Y.walk({ spot[si] }, 12) end
	task.wait()
end
Y.say("end state", Y.st(m), "health", hum.Health, "phase", m:GetAttribute("Phase"), "life", m:GetAttribute("Life"), "hits on you", Y.hits, "damage", Y.damage, "falls", #Y.falls)
if boss then
	Y.check(Y.st(m) == "beaten" and m:GetAttribute("Disarmed") == true and hum.Health > 0, "he gives up and lives")
	Y.check(Y.news["boss:VARGO:2"] and Y.news["boss:VARGO:3"] and Y.news["beaten:VARGO"], "all phases were told")
	Y.Hub.order("VARGO", "sit", "Chair")
	Y.wait(function() return m:GetAttribute("Seat") == "Chair" end, 20, "he sits down when he is told")
	hum:TakeDamage(1000) task.wait(0.2)
	Y.check(hum.Health > 0, "nobody shoots him any more", hum.Health)
else
	Y.check(glow >= 5, "he comes again and again", glow)
	Y.check(Y.hits >= 2, "and hits who does not look", Y.hits)
	Y.check(Y.news["boss:BODYGUARD:light"], "all lamps burn: no dark left")
	Y.check(hum.Health <= 0, "he falls")
end
Y.over()
