local RS = game:GetService("ReplicatedStorage")
local old = RS:FindFirstChild("AKM_Viewmodel") if old then old:Destroy() end
local r = workspace.AKM_Viewmodel
r.Parent = RS
return #r.AnimSaves:GetChildren()
