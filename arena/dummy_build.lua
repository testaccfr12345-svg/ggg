local od = workspace:FindFirstChild("Dummy") if od then od:Destroy() end
local st = workspace:FindFirstChild("SkinTest") if st then st:Destroy() end
local hdm = RS:FindFirstChild("HumanData") if hdm then hdm:Destroy() end
local otp = SS:FindFirstChild("DummyTemplate") if otp then otp:Destroy() end
if not RS:FindFirstChild("DummyAim") then local ae = Instance.new("RemoteEvent") ae.Name = "DummyAim" ae.Parent = RS end
local d = Instance.new("Model")
d.Name = "DummyTemplate"
local base = CFrame.new(0, 3, -40)
local SKIN, SHIRT, PANTS = Color3.fromRGB(198, 140, 104), Color3.fromRGB(58, 66, 60), Color3.fromRGB(50, 60, 80)
local function bp(n, s, off, col, collide)
	local p = Instance.new("Part") p.Name = n p.Size = s p.CFrame = base * off p.Color = col p.CanCollide = collide p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth p.Parent = d return p
end
local hrp = bp("HumanoidRootPart", Vector3.new(2, 2, 1), CFrame.new(), SKIN, false)
hrp.Transparency = 1 hrp.CanQuery = false
local torso = bp("Torso", Vector3.new(2, 2, 1), CFrame.new(), SHIRT, true)
local head = bp("Head", Vector3.new(2, 1, 1), CFrame.new(0, 1.5, 0), SKIN, true)
local hm = Instance.new("SpecialMesh") hm.MeshType = Enum.MeshType.Head hm.Scale = Vector3.new(1.25, 1.25, 1.25) hm.Parent = head
local la = bp("Left Arm", Vector3.new(1, 2, 1), CFrame.new(-1.5, 0, 0), SKIN, false)
local ra = bp("Right Arm", Vector3.new(1, 2, 1), CFrame.new(1.5, 0, 0), SKIN, false)
local ll = bp("Left Leg", Vector3.new(1, 2, 1), CFrame.new(-0.5, -2, 0), PANTS, false)
local rl = bp("Right Leg", Vector3.new(1, 2, 1), CFrame.new(0.5, -2, 0), PANTS, false)
local function motor(n, p0, p1, c0, c1)
	local m = Instance.new("Motor6D") m.Name = n m.Part0 = p0 m.Part1 = p1 m.C0 = c0 m.C1 = c1 m.Parent = p0
end
motor("RootJoint", hrp, torso, CFrame.new(), CFrame.new())
motor("Neck", torso, head, CFrame.new(0, 1, 0), CFrame.new(0, -0.5, 0))
motor("Left Shoulder", torso, la, CFrame.new(-1.5, 0.5, 0), CFrame.new(0, 0.5, 0))
motor("Right Shoulder", torso, ra, CFrame.new(1.5, 0.5, 0), CFrame.new(0, 0.5, 0))
motor("Left Hip", torso, ll, CFrame.new(-0.5, -1, 0), CFrame.new(0, 1, 0))
motor("Right Hip", torso, rl, CFrame.new(0.5, -1, 0), CFrame.new(0, 1, 0))
local h = Instance.new("Humanoid")
h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
h.BreakJointsOnDeath = false
h.RequiresNeck = false
h.WalkSpeed = 6
h.Parent = d
d.PrimaryPart = hrp
d.Parent = SS
local function script(class, name, parent, src)
	local o = parent:FindFirstChild(name) if o then o:Destroy() end
	local s = Instance.new(class) s.Name = name s.Source = src s.Parent = parent
end
script("Script", "DummyServer", game.ServerScriptService, [==[__DUMMYSERVER__]==])
script("LocalScript", "DummyClient", sps, [==[__DUMMYCLIENT__]==])
