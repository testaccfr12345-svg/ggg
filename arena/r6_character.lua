local P=game:GetService("Players")
local SP=game:GetService("StarterPlayer")
local old=SP:FindFirstChild("StarterCharacter") if old then old:Destroy() end
local m=P:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R6)
m.Name="StarterCharacter"
for _,d in m:GetDescendants() do if d:IsA("Script") or d:IsA("LocalScript") then d:Destroy() end end
m.Parent=SP
local n={} for _,c in m:GetChildren() do table.insert(n,c.Name) end
return table.concat(n,",")
