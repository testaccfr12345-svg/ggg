local V, CF, A, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local map = workspace:FindFirstChild("Map_M1") or game.ServerStorage.Maps.Map_M1
map.Parent = workspace
local w = workspace:FindFirstChild("PhotoSet") if w then w:Destroy() end
w = Instance.new("Folder") w.Name = "PhotoSet" w.Parent = workspace
local O = CF(18.05, 0, -60)
local gone = {}
for _, m in map:GetDescendants() do
	local n = m.Name
	if (n:find("^Marco[BC]") or n:find("^Hd_") or n:find("Soot") or n == "Shutter" or n == "MarcoSign" or n == "Awning" or n == "Lock" or n == "Truck" or n == "Rest") and m.Parent then gone[#gone + 1] = m end
end
local names = {}
for _, m in gone do
	local ok = pcall(function() local p = m:IsA("Model") and m:GetPivot().Position or m:IsA("BasePart") and m.Position or V(18, 0, -60) if (p - V(18, 5, -60)).Magnitude < 30 then names[m.Name] = true m.Parent = nil end end)
end
local s = game.ReplicatedStorage.Sets.ShopClean:Clone() s:PivotTo(O) s.Parent = w
local up = 3.5
for _, p in s.Slats:GetDescendants() do if p:IsA("BasePart") then p.CFrame += V(0, up, 0) if p.Position.Y > 8.7 then p.Transparency = 1 end end end
local function part(n, size, cf, c, mat) local p = Instance.new("Part") p.Name, p.Size, p.CFrame, p.Color, p.Material, p.Anchored = n, size, cf, Color3.fromRGB(c[1], c[2], c[3]), Enum.Material[mat or "Fabric"], true p.TopSurface, p.BottomSurface = 0, 0 p.Parent = w return p end
local B = O * CF(-1.3, 0, 0.35) * A(0, rad(4), 0) -- he looks to the shop (-z)
local shirt, trous, skin, red = { 92, 120, 130 }, { 52, 54, 62 }, { 186, 136, 102 }, { 186, 34, 34 }
local T = B * CF(0, 3, 0) * A(rad(-6), 0, 0)
part("T", V(2, 2, 1), T, shirt) part("LL", V(0.98, 2, 0.98), B * CF(-0.5, 1, 0.1), trous) part("RL", V(0.98, 2, 0.98), B * CF(0.5, 1, 0) * A(rad(5), 0, 0), trous)
for e = -1, 1, 2 do
	local sh = T * CF(1.5 * e, 0.5, 0) * A(rad(e > 0 and 166 or 160), 0, rad(-3 * e))
	part("A", V(0.98, 1.1, 0.98), sh * CF(0, 0.05 - 0.05, 0), shirt) part("H", V(0.94, 0.95, 0.94), sh * CF(0, -1.02, 0), skin)
end
local h = part("Head", V(1.2, 1.2, 1.2), T * CF(0, 1.5, 0) * A(rad(14), rad(-8), 0), skin) Instance.new("SpecialMesh", h).MeshType = Enum.MeshType.Head h.Mesh.Scale = V(1, 1, 1)
local crown = part("Crown", V(1.34, 0.55, 1.34), h.CFrame * CF(0, 0.52, 0), red) local cm = Instance.new("SpecialMesh", crown) cm.MeshType = Enum.MeshType.Sphere cm.Scale = V(1, 1.7, 1)
part("Peak", V(1.05, 0.07, 0.8), h.CFrame * CF(0, 0.42, -0.85) * A(rad(-10), 0, 0), red)
-- things of the evening: two cans on the kerb of the door, the bucket
local c1 = part("Can", V(0.5, 0.34, 0.34), O * CF(3.6, 0.27, 1.2) * A(0, 0, rad(90)), { 160, 36, 32 }, "Metal") c1.Shape = Enum.PartType.Cylinder
local lamp = part("Glow", V(0.2, 0.2, 0.2), O * CF(0.5, 6.6, -10.5), { 255, 200, 130 }, "Neon") lamp.Transparency = 1 local l = Instance.new("PointLight", lamp) l.Range, l.Brightness, l.Color, l.Shadows = 11, 3.4, Color3.fromRGB(255, 200, 132), false
local L = game.Lighting L.ClockTime = 17.2 L.Ambient, L.OutdoorAmbient, L.Brightness, L.ExposureCompensation = Color3.fromRGB(70, 74, 92), Color3.fromRGB(96, 100, 124), 1.6, 0.35
local k = {} for n in names do k[#k + 1] = n end return table.concat(k, " ")
