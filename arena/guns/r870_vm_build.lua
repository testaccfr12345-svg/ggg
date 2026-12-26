-- Builds ReplicatedStorage.R870_Viewmodel (run in edit). Uses the AKM viewmodel rig (root, Gun, arms)
-- and the Remington 870 kit parts (arena/guns/models/Remington870.lua). P4 (pump + action bars + bolt) moves on Motor6D "Pump".
local RS = game:GetService("ReplicatedStorage")
local DATA = {
	{ id = "rbxassetid://3634546575", sc = { 0.05, 0.05, 0.05 }, c = "2c2b2c", cf = { -0.0125, 0.1375, 1.05, 1, 0, 0, 0, 1, 0, 0, 0, 1 }, s = { 0.25, 0.4, 1.35 }, n = "P1" },
	{ id = "rbxassetid://3271288457", sc = { 0.015, 0.0135, 0.015 }, c = "232223", cf = { -0.0125, -0.1875, 0.72498, -1, 0, 0, 0, 0, -1, 0, -1, 0 }, s = { 0.2, 0.45, 0.55 }, n = "P2" },
	{ id = "rbxassetid://3262179732", sc = { 0.0165, 0.0165, 0.0165 }, c = "272627", cf = { 0.0125, -0.0375, 1.69996, -1, 0, 0, 0, 0, -1, 0, -1, 0 }, s = { 0.15, 0.8, 0.6 }, n = "P3" },
	{ id = "rbxassetid://3634560345", sc = { 0.05, 0.05, 0.05 }, c = "1a1a1a", cf = { 0.0125, 0.2125, -0.97495, 1, 0, 0, 0, 1, 0, 0, 0, 1 }, s = { 0.25, 0.35, 1.95 }, n = "P4" },
	{ id = "rbxassetid://3634543992", sc = { 0.05, 0.05, 0.05 }, c = "2c2b2c", cf = { 0.0125, 0.2125, -0.77496, 1, 0, 0, 0, 1, 0, 0, 0, 1 }, s = { 0.2, 0.5, 2.65 }, n = "P5" },
}
local K = 0.545
local GRIP = Vector3.new(-0.0125, -0.1875, 0.725)
local MUZZLE = Vector3.new(0.0125, 0.33, -2.1)
local PORT = Vector3.new(0.13, 0.3, -0.12)
local LOAD = Vector3.new(0.0125, -0.05, -0.3)
local PUMP = Vector3.new(0.0125, 0.06, -1.5)

local old = RS:FindFirstChild("R870_Viewmodel")
if old then old:Destroy() end
local vm = RS.AKM_Viewmodel:Clone()
vm.Name = "R870_Viewmodel"
local g = vm.Gun
local R = g.CFrame:ToObjectSpace(vm.P18.CFrame).Rotation
for _, p in ipairs(vm:GetChildren()) do
	if p:IsA("BasePart") and (p.Name:match("^P%d+$") or p.Name == "Mag") then
		p:Destroy()
	end
end
if g:FindFirstChild("Mag") then g.Mag:Destroy() end
local saves = vm:FindFirstChild("AnimSaves")
if saves then saves:Destroy() end
for _, n in ipairs({ "Anchor", "LeftGrip" }) do
	if g:FindFirstChild(n) then g[n]:Destroy() end
end
local function toGun(v)
	return R * ((v - GRIP) * K)
end
for _, e in ipairs(DATA) do
	local p = Instance.new("Part")
	p.Name = e.n == "P4" and "Pump" or "S" .. e.n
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
	m.Scale = Vector3.new(e.sc[1], e.sc[2], e.sc[3]) * K
	m.Parent = p
	local d = CFrame.new(table.unpack(e.cf))
	local cf = CFrame.new(toGun(d.Position)) * R * d.Rotation
	p.CFrame = g.CFrame * cf
	if e.n == "P4" then
		local mo = Instance.new("Motor6D")
		mo.Name = "Pump"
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
g.MuzzleTip.Position = toGun(MUZZLE) + R * Vector3.new(0, 0, -0.55)
g.Bolt.Position = toGun(PORT)
local a = Instance.new("Attachment")
a.Name = "LoadPort"
a.Position = toGun(LOAD)
a.Parent = g
local b = Instance.new("Attachment")
b.Name = "PumpGrip"
b.Position = toGun(PUMP)
b.Parent = g
vm.Parent = RS
return "R870_Viewmodel parts=" .. #vm:GetChildren()
