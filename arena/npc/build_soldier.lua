-- Builds the cartel Soldier NPC (edit mode): normal R6 rig, our shirt + pants, a Roblox hair, a Roblox face.
-- Template goes to ServerStorage.NPCs.Soldier, a preview copy stands in workspace.NPCPreview.
local Players = game:GetService("Players")
local IS = game:GetService("InsertService")
local SKIN = Color3.fromRGB(160, 112, 78)
local LOOK = {
	shirt = "rbxassetid://90972835906291", -- our baroque cartel shirt (open collar, tank top, gold chain, short sleeves)
	pants = "rbxassetid://107876928493412", -- our dark jeans, gold buckle belt, work boots
	hair = 9243992729, -- Roblox "Short and Sleek - Black"
	face = 255828374, -- Roblox "Serious Scarred Ninja" (old NPC face, user pick)
}
local desc = Instance.new("HumanoidDescription")
for _, k in ipairs({ "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" }) do desc[k] = SKIN end
local m = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R6)
m.Name = "Soldier"
for _, d in ipairs(m:GetDescendants()) do
	if d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") or d:IsA("Accessory") then d:Destroy() end
	if d:IsA("Decal") and d.Name == "face" then d:Destroy() end
end
local shirt = Instance.new("Shirt") shirt.ShirtTemplate = LOOK.shirt shirt.Parent = m
local pants = Instance.new("Pants") pants.PantsTemplate = LOOK.pants pants.Parent = m
local hm = IS:LoadAsset(LOOK.hair)
local acc = hm:FindFirstChildWhichIsA("Accessory", true)
if acc then m.Humanoid:AddAccessory(acc) end
hm:Destroy()
local fm = IS:LoadAsset(LOOK.face)
local face = fm:FindFirstChildWhichIsA("Decal", true)
if face then face.Name = "face" face.Face = Enum.NormalId.Front face.Parent = m.Head end
fm:Destroy()
m.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
local SS = game:GetService("ServerStorage")
local folder = SS:FindFirstChild("NPCs") or Instance.new("Folder", SS) folder.Name = "NPCs"
local old = folder:FindFirstChild("Soldier") if old then old:Destroy() end
m.Parent = folder
local pv = workspace:FindFirstChild("NPCPreview") or Instance.new("Folder", workspace) pv.Name = "NPCPreview"
local o2 = pv:FindFirstChild("Soldier") if o2 then o2:Destroy() end
local c = m:Clone() c:PivotTo(CFrame.new(0, 3, -12) * CFrame.Angles(0, math.rad(180), 0)) c.Parent = pv
for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = p.Name == "HumanoidRootPart" end end
return "built: face=" .. tostring(face ~= nil) .. " hair=" .. tostring(acc ~= nil)
