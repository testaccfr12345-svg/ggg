-- What hung in the air gets something that holds it (30 Dec 2026, found by a run that asks every small thing what it touches): thin rods and cables, no body.
-- { from, to, thick, colour } in studs of the map. Old ones go first, so it can run over a kept map
local V = Vector3.new
local maps = game:GetService("ServerStorage"):WaitForChild("Maps")
local STEEL, CORD, CHAIN = { 74, 76, 78 }, { 26, 26, 28 }, { 96, 92, 84 }
local list = {
	Map_M5 = {}, Map_M4 = {}, Map_Hideout = {}, Map_M6 = {}, Map_M1 = {}, Map_M2 = {},
}
local function two(map, x, y, z, to, col, thick) -- a tube of 1.6 along x: two holders
	for _, dx in { -0.6, 0.6 } do
		table.insert(list[map], { V(x + dx, y, z), to(x + dx, y, z), thick or 0.05, col or STEEL })
	end
end
local function up(gap)
	return function(x, y, z)
		return V(x, y + gap, z)
	end
end
local function wall(gap)
	return function(x, y, z)
		return V(x, y, z + gap)
	end
end
for _, l in { { 1.5, 14.89, -17.2, 2.11 }, { 1.5, 14.89, -8.2, 2.11 }, { -17.5, 15.09, -20, 1.91 }, { -26, 15.69, -32.5, 0.31 }, { -26, 15.69, -47, 0.31 }, { -25, 15.69, -64, 0.31 }, { -4, 15.29, -69, 0.71 }, { 15, 15.89, -13, 1.11 }, { -17, 15.29, -70, 0.71 }, { 13, 15.29, -68, 0.71 } } do
	two("Map_M5", l[1], l[2], l[3], up(l[4]))
end
two("Map_M5", -5.5, 21.29, -44, up(4.71), CHAIN, 0.07) -- over the press: chains
two("Map_M5", 15, 9.6, 2.45, wall(-1.3))
two("Map_M5", 5.2, 15.6, 2.45, wall(-1.3))
two("Map_M5", -4, 15.2, -59.75, wall(-1.1))
two("Map_M5", 15, 15.2, -26.45, wall(1.3))
table.insert(list.Map_M5, { V(-18.4, 15.2, -53.8), V(-20, 15.2, -53.8), 0.09, STEEL })
table.insert(list.Map_M5, { V(-19.8, 8.8, 26.2), V(-20.05, 8.8, 26.2), 0.12, STEEL })
for _, p in { { 51, 30 }, { 48.6, 68 } } do
	for _, dz in { -1.2, 1.2 } do
		table.insert(list.Map_M4, { V(p[1], 10.3, p[2] + dz), V(p[1], 11.2, p[2] + dz), 0.05, STEEL })
	end
end
table.insert(list.Map_Hideout, { V(26.54, 8.7, -72.12), V(26.54, 10.02, -72.12), 0.05, CORD })
table.insert(list.Map_Hideout, { V(-20.5, 8.4, 6), V(-20.5, 9.32, 6), 0.14, STEEL })
table.insert(list.Map_M6, { V(54, 23.1, -50), V(54, 23.95, -50), 0.1, CHAIN })
for _, x in { -56.7, -43.3 } do
	table.insert(list.Map_M6, { V(x, 23.5, -48.31), V(x, 23.95, -48.31), 0.05, CORD })
end
for name, rods in list do
	local map = maps:FindFirstChild(name)
	if map then
		local old = map:FindFirstChild("Hangers")
		if old then
			old:Destroy()
		end
		local f = K.folder(map, "Hangers")
		for _, r in rods do
			local a, b = r[1], r[2]
			local p = K.new("Part", f, { Name = "Rod", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Metal })
			p.Color = Color3.fromRGB(r[4][1], r[4][2], r[4][3])
			p.Size = V(r[3], r[3], (b - a).Magnitude)
			p.CFrame = CFrame.lookAt((a + b) / 2, b, math.abs((b - a).Unit.Y) > 0.9 and Vector3.xAxis or Vector3.yAxis)
		end
	end
end
