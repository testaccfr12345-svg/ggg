-- Not part of the game, only to try GRAB and KNIFE on today's map: two soldiers with their backs to the way you come (run once in edit mode, needs ServerStorage.Maps.Map_M1).
-- Run it again with REMOVE = true to take them out. The first one stands under Beto's lamp in the alley, the second one at the workbench in the lock-up.
local REMOVE = false
local map = game:GetService("ServerStorage"):WaitForChild("Maps"):WaitForChild("Map_M1")
local old = map:FindFirstChild("TrySoldiers")
if old then
	old:Destroy()
end
if not REMOVE then
	local f = Instance.new("Folder")
	f.Name = "TrySoldiers"
	for i, s in ipairs({ { -0.6, 21.8, -0.6, 34 }, { 3.5, 74, 3.5, 78 } }) do
		local p = Instance.new("Part")
		p.Name, p.Size, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = "Try" .. i, Vector3.new(2, 1, 2), true, false, false, false, 1
		p.CFrame = CFrame.lookAt(Vector3.new(s[1], 0.5, s[2]), Vector3.new(s[3], 0.5, s[4]))
		p:SetAttribute("Enemy", "Soldier")
		p:SetAttribute("Respawn", 25) -- a new one after 25 seconds, to try it again and again
		p.Parent = f
	end
	f.Parent = map
end
print("TrySoldiers", REMOVE and "removed" or "in the map")
