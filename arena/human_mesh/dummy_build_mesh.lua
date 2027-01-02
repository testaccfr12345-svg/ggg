local od = workspace:FindFirstChild("Dummy") if od then od:Destroy() end
local hdm = RS:FindFirstChild("HumanData") if hdm then hdm:Destroy() end
hdm = Instance.new("ModuleScript")
hdm.Name = "HumanData"
hdm.Source = [==[__HUMANDATA__]==]
hdm.Parent = RS
local otp = SS:FindFirstChild("DummyTemplate") if otp then otp:Destroy() end
local d = Instance.new("Model")
d.Name = "DummyTemplate"
local base = CFrame.new(0, 3, -40)
local function bp(n, s, off, collide)
	local p = Instance.new("Part") p.Name = n p.Size = s p.CFrame = base * off p.Transparency = 1 p.CanQuery = false p.CanCollide = collide p.CanTouch = false p.Parent = d return p
end
local hrp = bp("HumanoidRootPart", Vector3.new(2, 2, 1), CFrame.new(), false)
local torso = bp("Torso", Vector3.new(2, 2, 1), CFrame.new(), true)
local head = bp("Head", Vector3.new(1, 1, 1), CFrame.new(0, 1.5, 0), true)
local la = bp("Left Arm", Vector3.new(1, 2, 1), CFrame.new(-1.5, 0, 0), false)
local ra = bp("Right Arm", Vector3.new(1, 2, 1), CFrame.new(1.5, 0, 0), false)
local ll = bp("Left Leg", Vector3.new(1, 2, 1), CFrame.new(-0.5, -2, 0), false)
local rl = bp("Right Leg", Vector3.new(1, 2, 1), CFrame.new(0.5, -2, 0), false)
local function motor(n, p0, p1, c0)
	local m = Instance.new("Motor6D") m.Name = n m.Part0 = p0 m.Part1 = p1 m.C0 = c0 m.Parent = p0
end
motor("RootJoint", hrp, torso, CFrame.new())
motor("Neck", torso, head, CFrame.new(0, 1.5, 0))
motor("Left Shoulder", torso, la, CFrame.new(-1.5, 0, 0))
motor("Right Shoulder", torso, ra, CFrame.new(1.5, 0, 0))
motor("Left Hip", torso, ll, CFrame.new(-0.5, -2, 0))
motor("Right Hip", torso, rl, CFrame.new(0.5, -2, 0))
for _, hb in ipairs(require(hdm).hit) do
	local p = Instance.new("Part")
	p.Name = hb.name p.Size = hb.size p.CFrame = base * CFrame.new(hb.pos) p.Transparency = 1 p.CanCollide = false p.CanTouch = false p.CanQuery = true p.Massless = true
	local w = Instance.new("WeldConstraint") w.Part0 = hrp w.Part1 = p w.Parent = p
	p.Parent = d
end
local h = Instance.new("Humanoid")
h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
h.BreakJointsOnDeath = false
h.RequiresNeck = false
h.WalkSpeed = 4.5
h.Parent = d
d.PrimaryPart = hrp
d.Parent = SS
local function script(class, name, parent, src)
	local o = parent:FindFirstChild(name) if o then o:Destroy() end
	local s = Instance.new(class) s.Name = name s.Source = src s.Parent = parent
end
script("Script", "DummyServer", game.ServerScriptService, [==[__DUMMYSERVER__]==])
script("LocalScript", "DummyClient", sps, [==[__DUMMYCLIENT__]==])
