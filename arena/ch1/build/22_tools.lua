-- the tools: empty, the scripts know them by name. All of them lie in ServerStorage.Tools, Loadout gives them out. In the bag from the start only on the test grounds (--dev, --map none)
local SS, SP, RS = game:GetService("ServerStorage"), game:GetService("StarterPack"), game:GetService("ReplicatedStorage")
local NAMES = { "USP Compact", "USP Compact SD", "AKM", "Mini Uzi", "Remington 870", "Desert Eagle", "Gold Desert Eagle", "Knife" }
local store = K.fresh(SS, "Folder", "Tools")
SP:ClearAllChildren()
for _, n in NAMES do
	local t = K.new("Tool", store, { Name = n, RequiresHandle = false, CanBeDropped = false })
	if _G.BUILD_FLAGS.dev or _G.BUILD_FLAGS.map == "none" then
		t:Clone().Parent = SP
	end
end
-- the knife in the hand (arena/guns/blender/knife, sizes out of grip.json)
local k = K.mesh("Knife/Knife", {
	Name = "Knife", Size = Vector3.new(0.08547, 1.16289, 0.18852),
	PivotOffset = CFrame.new(0, -0.35695, 0.00638), -- the middle of the handle, from there everything is counted
}, "Precise")
K.skin(k, "Knife")
local things = K.folder(RS, "Things")
local old = things:FindFirstChild("Knife")
if old then
	old:Destroy()
end
k.Parent = things
