-- secs 90
-- what a voice has of its own: he mumbles alone at his post and breaks off, says that the camera saw somebody, complains about headlights. (The words themselves: Barks.lua, Voice.bark)
local Barks = require(game:GetService("ReplicatedStorage"):WaitForChild("Barks"))
Y.box("Wall", 6, 14, 9, 10, 0, 9) -- he hides behind it
Y.camera("cam1", -20, 8, 30, -20, 40, { Sweep = 1 })
Y.lamp("L", -20, 40, 10)
Y.open(true)
Y.god = true
Y.player(10, 14, 0, 30) Y.crouch(true)
local a = Y.man("ONE", "Soldier", 0, 0, 0, -30, { voice = "V1", group = "G", still = true })
local said, at = {}, {}
a:GetAttributeChangedSignal("BarkAt"):Connect(function()
	local g = a:GetAttribute("BarkGroup")
	table.insert(said, g) at[g] = Y.now()
	Y.say("SAYS", g)
end)
Y.wait(function() return at.mumble end, 30, "he mumbles")
local n = #said
task.wait(0.6)
Y.Hub.noise(V(-6, 0, -12), 40)
Y.wait(function() return #said > n end, 3, "he breaks off")
Y.check(said[#said] ~= "mumble", "with something else", said[#said])
Y.wait(function() return Y.st(a) == "calm" end, 40, "calm again")
table.clear(at)
Y.player(-20, 41, -20, 30) Y.crouch(false) -- into the light under the camera
Y.wait(function() return at.camera end, 12, "he says that the camera saw somebody")
Y.player(10, 14, 0, 30) Y.crouch(true)
Barks.only[workspace:GetAttribute("Mission")] = { V1 = { car = { "Who's driving?" } } }
Y.Stealth.alarm(false)
task.wait(2)
local p = a.HumanoidRootPart
Y.Stealth.dazzle(p.Position + p.CFrame.LookVector * 20, -p.CFrame.LookVector, 60, 30, 3)
Y.wait(function() return at.car end, 2, "he complains about the headlights")
Y.over()
