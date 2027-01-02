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
w.C0 = ak.CFrame:Inverse() * h.CFrame * CFrame.new(-0.01, 0.06, 0) * CFrame.Angles(math.rad(3), 0, math.rad(2))
w.Parent = h
gun.Name = "AKM"
gun.Parent = n
for _, d in ipairs(n:GetDescendants()) do
	if d:IsA("Script") or d:IsA("LocalScript") then d:Destroy() end
end
n.HumanoidRootPart.Anchored = true
do
 for _, j in ipairs({ n.Torso.Neck, n.Torso["Left Shoulder"], n.Torso["Right Shoulder"], n.Torso["Left Hip"], n.Torso["Right Hip"], n.HumanoidRootPart.RootJoint }) do j.C1 = CFrame.new() end
 local T=n.Torso local CF=CFrame.new
 ak:FindFirstChildOfClass("Weld").C0=CF(-0.583096504, -1.87343168, 0.0918724537, 0.808914721, -0.582031429, 0.0830438882, -0.166903317, -0.0918986499, 0.981681228, -0.56373775, -0.807956576, -0.171481162)
 T["Right Shoulder"].C0=CF(1.32261992, 0.220639229, -0.279059082, 0.766044497, 0.604022682, -0.219846413, -0.492403805, 0.331587851, -0.804728508, -0.413175881, 0.724711061, 0.551434159)
 T["Left Shoulder"].C0=CF(-1.16202736, -0.00836706161, -0.880517244, 0.939692557, -0.342020094, -2.98023224e-08, 0.171009958, 0.46984598, -0.866025567, 0.296198159, 0.813797832, 0.499999642)
 T["Left Hip"].C0=CF(-0.599619389, -1.99128425, 0, 0.996194661, 0.087155968, 0, -0.087155968, 0.996194661, 0, 0, 0, 1)
 T["Right Hip"].C0=CF(0.599619389, -1.99128449, 0, 0.996194661, -0.087155968, 0, 0.087155968, 0.996194661, 0, 0, 0, 1)
 n.HumanoidRootPart.RootJoint.C0=CF() T.Neck.C0=CF(0,1.5,0)
end
return "ok"
