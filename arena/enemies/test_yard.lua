-- TEST ONLY: a small yard with cover + 2 soldiers on the baseplate (remove before release)
local old = workspace:FindFirstChild("EnemyTestYard")
if old then old:Destroy() end
local y = Instance.new("Model")
y.Name = "EnemyTestYard"
local sp = workspace:FindFirstChildOfClass("SpawnLocation")
local base = sp and sp.Position or Vector3.new(0, 0, 0)
local floorY = base.Y + (sp and sp.Size.Y / 2 or 0.5)
local O = Vector3.new(base.X, floorY, base.Z - 70)
local function box(name, size, pos, color, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.Position = O + pos + Vector3.new(0, size.Y / 2, 0)
	p.Color = color or Color3.fromRGB(120, 116, 108)
	p.Material = mat or Enum.Material.Concrete
	p.TopSurface = Enum.SurfaceType.Smooth
	p.Parent = y
	return p
end
local crate = Color3.fromRGB(110, 84, 56)
local wall = Color3.fromRGB(128, 122, 112)
-- player side cover
box("Wall", Vector3.new(14, 7, 1.2), Vector3.new(-10, 0, 40), wall)
box("Crates", Vector3.new(5, 6, 5), Vector3.new(12, 0, 38), crate, Enum.Material.WoodPlanks)
-- middle
box("Pillar", Vector3.new(3, 10, 3), Vector3.new(-18, 0, 15), wall)
box("Pillar", Vector3.new(3, 10, 3), Vector3.new(18, 0, 15), wall)
box("Crates", Vector3.new(6, 6, 4), Vector3.new(0, 0, 12), crate, Enum.Material.WoodPlanks)
box("Wall", Vector3.new(1.2, 7, 12), Vector3.new(-6, 0, -5), wall)
box("Wall", Vector3.new(1.2, 7, 12), Vector3.new(7, 0, -8), wall)
-- enemy side
box("Crates", Vector3.new(5, 6, 5), Vector3.new(-16, 0, -18), crate, Enum.Material.WoodPlanks)
box("Crates", Vector3.new(5, 6, 5), Vector3.new(16, 0, -20), crate, Enum.Material.WoodPlanks)
box("Wall", Vector3.new(16, 7, 1.2), Vector3.new(0, 0, -26), wall)
box("Container", Vector3.new(8, 8, 18), Vector3.new(-28, 0, -6), Color3.fromRGB(70, 90, 80), Enum.Material.CorrodedMetal)
box("Container", Vector3.new(8, 8, 18), Vector3.new(28, 0, 0), Color3.fromRGB(120, 60, 45), Enum.Material.CorrodedMetal)

local function spawnPart(name, pos, lookAt, attrs)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.Transparency = 1
	p.Size = Vector3.new(2, 1, 2)
	p.CanQuery = false
	local at = O + pos + Vector3.new(0, 0.5, 0)
	p.CFrame = CFrame.lookAt(at, O + lookAt + Vector3.new(0, 0.5, 0))
	for k, v in pairs(attrs) do p:SetAttribute(k, v) end
	p.Parent = y
	return p
end
-- guard who stands and watches, and a patroller
spawnPart("Spawn_Guard", Vector3.new(-4, 0, -20), Vector3.new(0, 0, 40), { Enemy = "Soldier", Respawn = 10 })
local pf = Instance.new("Folder")
pf.Name = "PatrolA"
pf.Parent = y
for i, v in ipairs({ Vector3.new(14, 0, -12), Vector3.new(14, 0, 6), Vector3.new(-12, 0, 4), Vector3.new(-12, 0, -12) }) do
	local p = spawnPart(tostring(i), v, v + Vector3.new(0, 0, 10), {})
	p.Parent = pf
end
spawnPart("Spawn_Patrol", Vector3.new(14, 0, -12), Vector3.new(14, 0, 6), { Enemy = "Soldier", Patrol = "PatrolA", Respawn = 10 })
y.Parent = workspace
return "yard at " .. tostring(O)
