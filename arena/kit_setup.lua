local model = game:GetService("InsertService"):LoadAsset(4561104325)
local kit = model:GetChildren()[1]
local akm = kit:FindFirstChild("AKM", true)
local holder = akm.Parent
akm.Parent = nil
kit.ATTACHMENTS:Destroy()
kit.WEAPONS:ClearAllChildren()
local f1 = Instance.new("Model") f1.Name = "ASSAULT RIFLES" f1.Parent = kit.WEAPONS
local f2 = Instance.new("Model") f2.Name = "AK VARIANTS" f2.Parent = f1
akm.Parent = f2
for _, d in ipairs(kit:GetDescendants()) do if d:IsA("LuaSourceContainer") then d:Destroy() end end
kit.Parent = game.ServerStorage
model:Destroy()
game.Name = "Arena Game"
return #kit:GetDescendants()
