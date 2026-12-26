-- Builds ReplicatedStorage.Things.Knife (run once in edit mode, after the upload of arena/guns/blender/knife: M_KnifeTac.fbx and the four pictures).
-- Fill in the five numbers. Until this has run, KnifeModel shows five plain blocks instead, everything else works the same.
local MODEL, COLOR, NORMAL, ROUGH, METAL = 129446141017812, 105567530582848, 130962887144932, 111324418391155, 108882342054498 -- the tactical knife: arena/guns/blender/knife
assert(MODEL * COLOR * NORMAL * ROUGH * METAL ~= 0, "knife_build: numbers of the upload are missing")

local RS = game:GetService("ReplicatedStorage")
local loaded = game:GetService("InsertService"):LoadAsset(MODEL)
local mesh = loaded:FindFirstChildWhichIsA("MeshPart", true)
assert(mesh, "knife_build: no MeshPart in the upload")
for _, d in ipairs(mesh:GetChildren()) do
	d:Destroy()
end
mesh.Name = "Knife"
local want = Vector3.new(0.08547, 1.16289, 0.18852) -- studs, scale 1 = in my hand (grip.json)
assert((mesh.Size.Unit - want.Unit).Magnitude < 0.02, "knife_build: the upload came in with turned axes, " .. tostring(mesh.Size)) -- else it would be squashed
mesh.Size = want
mesh.PivotOffset = CFrame.new(0, -0.35695, 0.00638) -- the middle of the handle, from there everything is counted
mesh.Color, mesh.Material = Color3.new(1, 1, 1), Enum.Material.SmoothPlastic
mesh.Anchored, mesh.CanCollide, mesh.CanQuery, mesh.CanTouch, mesh.CastShadow = true, false, false, false, false
local look = Instance.new("SurfaceAppearance")
look.ColorMap, look.NormalMap = "rbxassetid://" .. COLOR, "rbxassetid://" .. NORMAL
look.RoughnessMap, look.MetalnessMap = "rbxassetid://" .. ROUGH, "rbxassetid://" .. METAL
look.Parent = mesh
local things = RS:FindFirstChild("Things") or Instance.new("Folder")
things.Name, things.Parent = "Things", RS
local old = things:FindFirstChild("Knife")
if old then
	old:Destroy()
end
mesh.Parent = things
loaded:Destroy()
print("Things.Knife ready", mesh.Size)
