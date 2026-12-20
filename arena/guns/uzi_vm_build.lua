-- Builds ReplicatedStorage.Uzi_Viewmodel (run in edit). Uses the AKM viewmodel rig (root, Gun, arms)
-- and the Mini Uzi kit parts (arena/guns/models/MiniUzi.lua).
-- P4 = magazine (Motor6D "Mag", slides down out of the grip), P1 = top cover cocking knob (Motor6D "Charge", slides back).
local RS = game:GetService("ReplicatedStorage")
local DATA = {
	{ n = "P1", id = "rbxassetid://5095316879", sc = 0.0165, c = "424143", cf = { -0.0125, 0.48747, -0.16 }, s = { 0.15, 0.075, 0.345 } },
	{ n = "P2", id = "rbxassetid://4951531299", sc = 3.5, c = "454447", cf = { -0.0125, 0.11248, 0.31249 }, s = { 0.3, 0.125, 0.1 } },
	{ n = "P3", id = "rbxassetid://5095309205", sc = 0.015, c = "555457", cf = { 0, 0.39747, 0.075 }, s = { 0.18, 0.15, 0.45 } },
	{ n = "P4", id = "rbxassetid://4951514570", sc = 3.5, c = "4a494b", cf = { 0.0125, -0.13747, 0.21252 }, s = { 0.1, 0.825, 0.15 } },
	{ n = "P5", id = "rbxassetid://4951522273", sc = 3.5, c = "454447", cf = { -0.0125, 0.16249, 0.0375 }, s = { 0.3, 0.125, 0.1 } },
	{ n = "P6", id = "rbxassetid://5095271850", sc = 0.03, c = "3c3c3d", cf = { -0.0125, 0.17497, 0 }, s = { 0.1, 0.75, 1.525 } },
	{ n = "P7", id = "rbxassetid://5095292878", sc = 0.0225, c = "3c3c3d", cf = { 0.05, 0.27497, 0.18749 }, s = { 0.125, 0.3, 1.15 } },
	{ n = "P8", id = "rbxassetid://5095284863", sc = 0.0165, c = "2f2f30", cf = { -0.0125, 0.28748, -0.31 }, s = { 0.15, 0.125, 0.345 } },
	{ n = "P9", id = "rbxassetid://5095296898", sc = 0.015, c = "2f2f30", cf = { 0.125, -3e-05, -0.3875 }, s = { 0.075, 0.4, 0.1 } },
}
local K = 0.7
local GRIP = Vector3.new(-0.0125, -0.15, 0.25) -- right hand on the pistol grip = Gun origin
local MUZZLE = Vector3.new(-0.0125, 0.33, -0.80)
local PORT = Vector3.new(0.059, 0.364, 0.164) -- ejection port: the lighter window on the right side, right above the mag
local SUPPORT = Vector3.new(-0.0125, 0.06, -0.47) -- left hand under the front of the receiver

local old = RS:FindFirstChild("Uzi_Viewmodel")
if old then old:Destroy() end
local vm = RS.AKM_Viewmodel:Clone()
vm.Name = "Uzi_Viewmodel"
local g = vm.Gun
local R = g.CFrame:ToObjectSpace(vm.P18.CFrame).Rotation
for _, p in ipairs(vm:GetChildren()) do
	if p:IsA("BasePart") and (p.Name:match("^P%d+$") or p.Name == "Mag") then
		p:Destroy()
	end
end
if g:FindFirstChild("Mag") then g.Mag:Destroy() end
for _, n in ipairs({ "AnimSaves", "AnimationController" }) do
	local o = vm:FindFirstChild(n)
	if o then o:Destroy() end
end
for _, n in ipairs({ "Anchor", "LeftGrip" }) do
	if g:FindFirstChild(n) then g[n]:Destroy() end
end
local function toGun(v)
	return R * ((v - GRIP) * K)
end
for _, e in ipairs(DATA) do
	local p = Instance.new("Part")
	p.Name = e.n == "P4" and "Mag" or (e.n == "P1" and "Knob" or "U" .. e.n)
	p.Size = Vector3.new(e.s[1], e.s[2], e.s[3]) * K
	p.Color = Color3.fromHex(e.c)
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.FileMesh
	m.MeshId = e.id
	m.Scale = Vector3.new(e.sc, e.sc, e.sc) * K
	m.Parent = p
	local cf = CFrame.new(toGun(Vector3.new(e.cf[1], e.cf[2], e.cf[3]))) * R
	p.CFrame = g.CFrame * cf
	if e.n == "P4" or e.n == "P1" then
		local mo = Instance.new("Motor6D")
		mo.Name = e.n == "P4" and "Mag" or "Charge"
		mo.Part0 = g
		mo.Part1 = p
		mo.C0 = cf
		mo.Parent = g
	else
		local w = Instance.new("Weld")
		w.Part0 = g
		w.Part1 = p
		w.C0 = cf
		w.Parent = p
	end
	p.Parent = vm
end
g.Muzzle.Position = toGun(MUZZLE)
g.MuzzleTip.Position = toGun(MUZZLE) + R * Vector3.new(0, 0, -0.4)
g.Bolt.Position = toGun(PORT)
local a = g:FindFirstChild("Support") or Instance.new("Attachment")
a.Name = "Support"
a.Position = toGun(SUPPORT)
a.Parent = g
-- open mag well: the kit grip mesh is closed at the bottom, so a dark plate at the grip floor reads as the opening (hidden inside the mag when it is seated)
local function addMagWell(model)
	local gun, mag = model.Gun, model.Mag
	local old = model:FindFirstChild("MagWell")
	if old then old:Destroy() end
	local kit = gun.CFrame * gun.Charge.C0.Rotation
	local r = kit:ToObjectSpace(mag.CFrame)
	local w = Instance.new("Part")
	w.Name = "MagWell"
	w.Size = Vector3.new(mag.Size.X * 0.86, 0.004, mag.Size.Z * 0.88)
	w.Color = Color3.fromRGB(10, 10, 11)
	w.Material = Enum.Material.SmoothPlastic
	w.CanCollide, w.CanTouch, w.CanQuery, w.CastShadow, w.Massless, w.Anchored = false, false, false, false, true, false
	w.CFrame = kit * CFrame.new(r.X, -0.036, r.Z)
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1, weld.C0 = gun, w, gun.CFrame:ToObjectSpace(w.CFrame)
	weld.Parent = w
	w.Parent = model
end
addMagWell(vm)
vm.Parent = RS
return "Uzi_Viewmodel parts=" .. #vm:GetChildren()
