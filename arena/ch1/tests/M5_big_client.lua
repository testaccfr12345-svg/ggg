-- the hands against the big man. workspace attribute How (server sets it): still = stands and does nothing · gun = shoots at him whenever the light is on him · dark = taps, sneaks away · throw = throws the bag, then shoots
local RS = game:GetService("ReplicatedStorage")
local remote = RS:WaitForChild("Mission")
local how = workspace:GetAttribute("How") or "still"
T.untilTrue(function() return workspace:GetAttribute("Beat") == "bigman" end, 20, "bigman")
T.script([[ -- GunHit reads a field a RaycastResult does not have (CHANGES): until that is mended the hits go in as tables
	local G = require(game:GetService("ReplicatedStorage"):WaitForChild("GunHit"))
	local send = G.send
	G.send = function(gun, model, hum, hits, from, dir)
		local list = {}
		for i, h in hits do list[i] = typeof(h) == "RaycastResult" and { Instance = h.Instance, Position = h.Position, Normal = h.Normal, Material = h.Material, Distance = h.Distance } or h end
		return send(gun, model, hum, list, from, dir)
	end
]])
task.wait(2)
local map = workspace.Map_M5
local function big() return workspace.Enemies:FindFirstChild("BIGMAN") end
if how ~= "still" then remote:FireServer("event", "tap") end
if how == "dark" then T.crouch(true) T.go(Vector3.new(-13, 6, -56), 12) task.wait(40) return end
if how == "throw" then task.wait(3) remote:FireServer("event", "throw") end
T.untilTrue(function() return T.char():FindFirstChild("Desert Eagle") end, 6, "the Eagle in the hand")
local e = os.clock() + 60
while os.clock() < e and big() and workspace:GetAttribute("Beat") == "bigman" do
	local m = big()
	T.look(m.Torso.Position, 0.12)
	if (m.Torso.Position - T.root().Position).Magnitude < 26 then T.fire(0.05) end
	task.wait(0.55)
end
print("BOT fired it out, beat", workspace:GetAttribute("Beat"))
