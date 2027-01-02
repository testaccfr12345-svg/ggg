-- builds a stand-in soldier like the one on the server, 12 studs in front of the player, looking at him
local RS = game:GetService("ReplicatedStorage")
local remote = Instance.new("RemoteEvent") remote.Name = "EnemyRemote" remote.Parent = RS
local folder = Instance.new("Folder") folder.Name = "Enemies" folder.Parent = workspace
local m = Instance.new("Model") m.Name = "Soldier"
local function part(name, size, parent) local p = Instance.new("Part") p.Name = name p.Size = size p.Anchored = false p.CanCollide = true p.Transparency = 0 p.LocalTransparencyModifier = 0 p.Parent = parent or m return p end
local hrp = part("HumanoidRootPart", Vector3.new(2, 2, 1)) hrp.Anchored = true hrp.Transparency = 1
hrp.CFrame = CFrame.new(0, 0, -12) * CFrame.Angles(0, math.pi, 0)
hrp.AssemblyLinearVelocity = Vector3.zero
local torso = part("Torso", Vector3.new(2, 2, 1))
local function joint(name, a, b, c0, parent) local j = Instance.new("Motor6D") j.Name = name j.Part0 = a j.Part1 = b j.C0 = c0 j.C1 = CFrame.new() j.Parent = parent return j end
joint("RootJoint", hrp, torso, CFrame.new(), hrp)
joint("Neck", torso, part("Head", Vector3.new(1.2, 1.2, 1.2)), CFrame.new(0, 1.5, 0), torso)
local ra = part("Right Arm", Vector3.new(1, 2, 1))
joint("Right Shoulder", torso, ra, CFrame.new(1.5, 0, 0), torso)
joint("Left Shoulder", torso, part("Left Arm", Vector3.new(1, 2, 1)), CFrame.new(-1.5, 0, 0), torso)
joint("Right Hip", torso, part("Right Leg", Vector3.new(1, 2, 1)), CFrame.new(0.6, -2, 0), torso)
joint("Left Hip", torso, part("Left Leg", Vector3.new(1, 2, 1)), CFrame.new(-0.6, -2, 0), torso)
local h = Instance.new("Humanoid") h.Health = 100 h.Parent = m
local ak = Instance.new("Model") ak.Name = "AKM"
local handle = part("Handle", Vector3.new(0.18, 0.18, 0.18), ak) handle.Transparency = 1
ak.PrimaryPart = handle
local w = Instance.new("Weld") w.Part0 = ra w.Part1 = handle w.C0 = CFrame.new(0, -1, 0) w.C1 = CFrame.new() w.Parent = handle
local function fix(name, size, at) local p = part(name, size, ak) p.CFrame = handle.CFrame * CFrame.new(at) local k = Instance.new("WeldConstraint") k.Part0 = handle k.Part1 = p k.Parent = p return p end -- like in the place: a WeldConstraint inside each part
fix("P6", Vector3.new(0.113, 0.9, 0.72), Vector3.new(-0.011, -0.141, -0.782))
fix("P15", Vector3.new(0.11, 0.35, 1.7), Vector3.new(-0.02, 0.3, -1.9))
fix("P4", Vector3.new(0.17, 0.5, 1.3), Vector3.new(-0.02, 0.2, 0.62))
ak.Parent = m
m:SetAttribute("Aim", false)
m.Parent = folder
return m
