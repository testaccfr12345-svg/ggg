local kit = workspace["THE COMPREHENSIVE GUNK KIT, BIG UPDATE 1"].WEAPONS
local ROWS = {
	{ "Pistols", { "GLOCK 17", "H&K USP COMPACT", "DESERT EAGLE MARK XIX L5, .357", "DESERT EAGLE, .50 AE" } },
	{ "Long guns", { "AKM", "MINI UZI, COLLAPSED STOCK", "REMINGTON 870, PICATINNY RAIL", "REMINGTON 700" } },
}
local LABEL = {
	["GLOCK 17"] = "1 Pistol (Glock 17)", ["H&K USP COMPACT"] = "2 Silenced pistol (USP)", ["DESERT EAGLE MARK XIX L5, .357"] = "7 Strong pistol (Deagle .357)",
	["DESERT EAGLE, .50 AE"] = "8 Gold pistol (Deagle .50)", ["AKM"] = "3 AK (AKM)", ["MINI UZI, COLLAPSED STOCK"] = "4 SMG (Mini Uzi)",
	["REMINGTON 870, PICATINNY RAIL"] = "6 Shotgun (870)", ["REMINGTON 700"] = "5 Sniper (R700)",
}
local FLIP_FRONT = { ["BERETTA M9A3"] = true, ["CZ-75 B"] = true, ["M45A1"] = true, ["WALTHER PPK"] = true, ["H&K USP COMPACT"] = true, ["AMT AUTOMAG"] = true, ["HOWA TYPE 64"] = true }
local FLIP_UP = { ["H&K MP7A1"] = true }
local old = workspace:FindFirstChild("GunShowcase")
if old then old:Destroy() end
local root = Instance.new("Folder")
root.Name = "GunShowcase"
root.Parent = workspace
local info = {}
for r, row in ipairs(ROWS) do
	local y = 400 + (r - 1) * 40
	local x = 0
	local placed = {}
	for i, name in ipairs(row[2]) do
		local src = kit:FindFirstChild(name, true)
		if src then
			local m = src:Clone()
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") then d.Anchored = true d.CanCollide = false end
				if d:IsA("LuaSourceContainer") then d:Destroy() end
			end
			m.Parent = root
			if name == "DESERT EAGLE, .50 AE" then
				for _, d in ipairs(m:GetDescendants()) do
					if d:IsA("BasePart") then
						d.Color = Color3.fromRGB(212, 175, 55)
						d.Material = Enum.Material.Metal
						if d:IsA("MeshPart") then pcall(function() d.TextureID = "" end) end
					end
				end
			end
			local cf, size = m:GetBoundingBox()
			local axes = { cf.RightVector, cf.UpVector, cf.LookVector }
			local sz = { size.X, size.Y, size.Z }
			local order = { 1, 2, 3 }
			table.sort(order, function(p, q) return sz[p] > sz[q] end)
			local LA, HA = axes[order[1]], axes[order[2]]
			local len, hgt = sz[order[1]], sz[order[2]]
			local parts = {}
			for _, p in ipairs(m:GetDescendants()) do
				if p:IsA("BasePart") and p.Transparency < 1 then
					local lmin, lmax, hmin, hmax = math.huge, -math.huge, math.huge, -math.huge
					local h = p.Size / 2
					for _, sx in ipairs({ -1, 1 }) do
						for _, sy in ipairs({ -1, 1 }) do
							for _, sz2 in ipairs({ -1, 1 }) do
								local w = p.CFrame:PointToWorldSpace(Vector3.new(sx * h.X, sy * h.Y, sz2 * h.Z)) - cf.Position
								local l, hh = w:Dot(LA), w:Dot(HA)
								lmin, lmax = math.min(lmin, l), math.max(lmax, l)
								hmin, hmax = math.min(hmin, hh), math.max(hmax, hh)
							end
						end
					end
					table.insert(parts, { lmin, lmax, hmin, hmax })
				end
			end
			local L0, L1, H0, H1 = math.huge, -math.huge, math.huge, -math.huge
			for _, q in ipairs(parts) do
				L0, L1 = math.min(L0, q[1]), math.max(L1, q[2])
				H0, H1 = math.min(H0, q[3]), math.max(H1, q[4])
			end
			local er, hr = (L1 - L0) * 0.12, (H1 - H0) * 0.15
			local hRear, hFront, spanTop, spanBot = 0, 0, 0, 0
			for _, q in ipairs(parts) do
				if q[1] <= L0 + er then hRear = math.max(hRear, q[4] - q[3]) end
				if q[2] >= L1 - er then hFront = math.max(hFront, q[4] - q[3]) end
				if q[4] >= H1 - hr then spanTop += q[2] - q[1] end
				if q[3] <= H0 + hr then spanBot += q[2] - q[1] end
			end
			local front = hFront <= hRear and LA or -LA
			local up = spanTop >= spanBot and HA or -HA
			if FLIP_FRONT[name] then front = -front end
			if FLIP_UP[name] then up = -up end
			local src0 = CFrame.fromMatrix(cf.Position, front, up)
			local dst = CFrame.fromMatrix(Vector3.new(x + len / 2, y, 0), Vector3.new(1, 0, 0), Vector3.new(0, 1, 0))
			m:PivotTo(dst * src0:Inverse() * m:GetPivot())
			local axes = { nil, { nil, hgt } }
			local lab = Instance.new("Part")
			lab.Anchored = true
			lab.CanCollide = false
			lab.Transparency = 1
			lab.Size = Vector3.new(math.max(len, 3.4), 0.5, 0.1)
			lab.CFrame = CFrame.new(x + len / 2, y - axes[2][2] / 2 - 0.9, 0)
			lab.Parent = root
			local g = Instance.new("SurfaceGui")
			g.Face = Enum.NormalId.Back
			g.CanvasSize = Vector2.new(700, 80)
			g.LightInfluence = 0
			g.Parent = lab
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(1, 1)
			t.BackgroundTransparency = 1
			t.TextColor3 = Color3.fromRGB(20, 20, 20)
			t.Font = Enum.Font.GothamBold
			t.TextScaled = true
			t.Text = LABEL[name] or name
			t.Parent = g
			table.insert(placed, name)
			x += math.max(len, 3.4) + 1.2
		end
	end
	local bg = Instance.new("Part")
	bg.Anchored = true
	bg.Size = Vector3.new(x + 6, 14, 0.5)
	bg.CFrame = CFrame.new(x / 2 - 0.75, y, -3)
	bg.Color = Color3.fromRGB(205, 205, 200)
	bg.Material = Enum.Material.SmoothPlastic
	bg.Parent = root
	table.insert(info, row[1] .. "|" .. x .. "|" .. y .. "|" .. table.concat(placed, ";"))
end
return table.concat(info, "\n")
