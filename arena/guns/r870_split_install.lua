-- Swap the 870 body (SP5) for the split mesh (rbxassetid://116487049478073): Body + real Lifter on Motor6D "Lifter". Run in edit.
local RS = game:GetService("ReplicatedStorage")
local S = 0.05 * 0.545
local BODY_C = Vector3.new(0, 0, 0)
local BODY_S = Vector3.new(3.5362370014190674, 10.13066577911377, 56.38875961303711)
local LIFT_C = Vector3.new(0.0006340146064758301, -1.018778383731842, 14.340776443481445)
local LIFT_S = Vector3.new(2.0084110498428345, 2.6993530988693237, 13.183650970458984)
local HINGE = Vector3.new(0, 0.2, 20.6)
local vm = RS.R870_Viewmodel
local g = vm.Gun
local old = vm:FindFirstChild("SP5")
local oldC0 = old:FindFirstChildOfClass("Weld").C0
local src = game.ServerStorage:FindFirstChild("R870Split") or game:GetService("InsertService"):LoadAsset(116487049478073)
local function prep(p, size)
	p.Size = size
	p.Color = old.Color
	p.Material = old.Material
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	return p
end
local body = prep(src:FindFirstChild("R870Body", true):Clone(), BODY_S * S)
local lifter = prep(src:FindFirstChild("R870Lifter", true):Clone(), LIFT_S * S)
body.Name = "SP5"
lifter.Name = "Lifter"
for _, x in ipairs({ old, g:FindFirstChild("Lifter"), vm:FindFirstChild("Lifter") }) do
	if x then x:Destroy() end
end
body.CFrame = g.CFrame * oldC0 * CFrame.new(BODY_C * S)
local w = Instance.new("Weld")
w.Part0 = g
w.Part1 = body
w.C0 = oldC0 * CFrame.new(BODY_C * S)
w.Parent = body
body.Parent = vm
local m = Instance.new("Motor6D")
m.Name = "Lifter"
m.Part0 = g
m.Part1 = lifter
m.C0 = oldC0 * CFrame.new(HINGE * S)
m.C1 = CFrame.new((HINGE - LIFT_C) * S)
lifter.CFrame = g.CFrame * m.C0 * m.C1:Inverse()
m.Parent = g
lifter.Parent = vm
if src.Parent == game.ServerStorage then src:Destroy() end
return "ok body=" .. tostring(body.Size) .. " lifter=" .. tostring(lifter.Size)
