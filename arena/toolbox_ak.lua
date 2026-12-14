local RS = game:GetService("ReplicatedStorage")
local n = workspace:FindFirstChild("Gun NPC Killer") or game.ServerStorage:FindFirstChild("Gun NPC Killer")
n.Parent = workspace
n:PivotTo(CFrame.new(6, 4, -12) * CFrame.Angles(0, math.pi, 0))
local ak = n["AK-47"]
ak.Transparency = 1
local old = n:FindFirstChild("AKM")
if old then old:Destroy() end
local gun = RS.Guns.AKM:Clone()
for _, s in ipairs(gun:GetDescendants()) do
	if s:IsA("Script") or s:IsA("LocalScript") or s:IsA("Sound") or s:IsA("ParticleEmitter") or s:IsA("JointInstance") or s:IsA("WeldConstraint") then s:Destroy() end
end
gun:ScaleTo(1.3)
local h = gun.PrimaryPart
gun:PivotTo(ak.CFrame * CFrame.new(0, 0, 0.966) * h.CFrame:ToObjectSpace(gun:GetPivot()))
for _, p in ipairs(gun:GetDescendants()) do
	if p:IsA("BasePart") then
		p.Anchored = false
		p.CanCollide = false
		p.Massless = true
		if p ~= h then
			local wc = Instance.new("WeldConstraint")
			wc.Part0 = h
			wc.Part1 = p
			wc.Parent = p
		end
	end
end
local w = Instance.new("Weld")
w.Part0 = ak
w.Part1 = h
w.C0 = ak.CFrame:Inverse() * h.CFrame
w.Parent = h
gun.Name = "AKM"
gun.Parent = n
return "ok"
