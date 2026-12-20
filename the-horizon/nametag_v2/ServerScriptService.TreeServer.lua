local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local WOOD_ID = "planks"
local TREE_HEALTH = 100
local RESPAWN_TIME = 600
local REACH = 12
local HIT_GAP = 0.3
local CHIMP_RANGE = 80

local TOOLS = {
	Fists = { damage = 4, wood = 4, kind = "fist" },
	AxeChopAnim1 = { damage = 20, wood = 10, kind = "tool" },
	MetalAxeChopAnim1 = { damage = 34, wood = 14, kind = "tool" },
	PickaxeSwingAnim1 = { damage = 8, wood = 5, kind = "tool" },
	MetalPickaxeSwingAnim1 = { damage = 10, wood = 6, kind = "tool" },
}
local OTHER = { damage = 6, wood = 5, kind = "tool" }

local MARK = {
	size = 1.3,
	hit = 1.1,
	damage = 1.5,
	wood = 1.5,
	low = -2.2,
	high = 0.4,
	turnMin = 12,
	turnMax = 38,
	turnWide = 75,
	arc = 4,
	small = 0.8,
	color = Color3.fromRGB(178, 26, 24),
	dark = Color3.fromRGB(118, 14, 14),
	lift = 0.004,
	thick = 0.004,
	grid = 20,
	skin = 1.15,
	skinLift = 0.008,
	jump = 0.3,
	apart = 0.7,
	edge = 0.8,
	stretch = 1.6,
	rough = 2.2,
	quick = 6,
	near = 5,
}
local MAP = { low = 1.5, step = 0.0625, rows = 81, cols = 120, twig = 0.6, tall = 8 }

local FALL = { min = 1.4, max = 2.6, bounce = 0.55, lie = 3, fade = 1.5, slice = 2, skip = 2.5, limit = 89, step = 2, crush = 0.8, hide = 0.1 }

local treeHit = ServerStorage:FindFirstChild("TreeHit")
if not treeHit then
	treeHit = Instance.new("BindableEvent")
	treeHit.Name = "TreeHit"
	treeHit.Parent = ServerStorage
end

local treeFx = ReplicatedStorage:FindFirstChild("TreeFx")
if not treeFx then
	treeFx = Instance.new("RemoteEvent")
	treeFx.Name = "TreeFx"
	treeFx.Parent = ReplicatedStorage
end

local felled = ServerStorage:FindFirstChild("FelledTrees")
if not felled then
	felled = Instance.new("Folder")
	felled.Name = "FelledTrees"
	felled.Parent = ServerStorage
end
local marks = workspace:FindFirstChild("TreeMarks")
if not marks then
	marks = Instance.new("Folder")
	marks.Name = "TreeMarks"
	marks.Parent = workspace
end

local states = {}
local lastHit = {}
local trees = {}
local maps = {}
local rng = Random.new()

local function isBark(part)
	local n = part.Name:sub(#part.Parent.Name + 1):lower()
	return (part.CanCollide or part:GetAttribute("Soft") == true) and (n:find("bark") ~= nil or n:find("wood") ~= nil) and n:find("snow") == nil
end

local function isTree(model)
	local bark = false
	for _, c in ipairs(model:GetChildren()) do
		if c:IsA("BasePart") then
			if c.Name:sub(1, #model.Name) ~= model.Name then
				return false
			end
			if c.Name:lower():find("bark") then
				bark = true
			end
		end
	end
	return bark
end

local function treeOf(part)
	local a = part.Parent
	while a and a ~= workspace do
		if a:IsA("Model") and isTree(a) then
			return a
		end
		a = a.Parent
	end
	return nil
end

local function barksOf(tree)
	local list = {}
	for _, c in ipairs(tree:GetChildren()) do
		if c:IsA("BasePart") and isBark(c) then
			table.insert(list, c)
		end
	end
	return list
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function chimpNear(position)
	for _, m in ipairs(CollectionService:GetTagged("Chimp")) do
		if m:IsA("Model") and m:IsDescendantOf(workspace) and flat(m:GetPivot().Position - position).Magnitude < CHIMP_RANGE then
			return true
		end
	end
	return false
end

local function only(list)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = list
	return params
end

local function ring(barks, inner)
	local params = only(barks)
	local hits = {}
	local sum = Vector3.zero
	for i = 0, 7 do
		local a = i * math.pi / 4
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local hit = workspace:Raycast(inner + out * 14, -out * 14, params)
		if hit and (hit.Position - inner).Magnitude < 7 then
			table.insert(hits, hit.Position)
			sum += hit.Position
		end
	end
	if #hits < 4 then
		return nil
	end
	local centre = sum / #hits
	local radius = 0
	for _, p in ipairs(hits) do
		radius += (p - centre).Magnitude
	end
	return centre, radius / #hits
end

local function clearMark(tree, s)
	s.mark = nil
	tree:SetAttribute("MarkAt", nil)
	if s.folder then
		s.folder:Destroy()
		s.folder = nil
	end
end

local function prune(rows)
	local n = MAP.cols
	local fixes = {}
	for j, list in ipairs(rows) do
		local fix = {}
		local i = 0
		while i < n do
			local a, b = list[3 + i], list[3 + (i + 1) % n]
			local wide = 1
			if a > 0 and b - a > MARK.jump then
				local most = math.min(n - 2, math.floor(MAP.twig / (a * 2 * math.pi / n)))
				for k = 2, most + 1 do
					local c = list[3 + (i + k) % n]
					if c > 0 and math.abs(c - a) <= MARK.jump then
						wide = k
						for t = 1, k - 1 do
							fix[(i + t) % n] = a + (c - a) * t / k
						end
						break
					end
				end
			end
			i += wide
		end
		fixes[j] = fix
	end
	for j, list in ipairs(rows) do
		local up, down = fixes[math.min(j + MAP.tall, #rows)], fixes[math.max(j - MAP.tall, 1)]
		for i, value in pairs(fixes[j]) do
			if not (up[i] and down[i]) then
				list[3 + i] = value
			end
		end
	end
end

local function mapOf(barks)
	local ref = barks[1]
	for _, b in ipairs(barks) do
		if b.Size.Y > ref.Size.Y then
			ref = b
		end
	end
	local key = ref:IsA("MeshPart") and ref.MeshId:match("%d+")
	if not key then
		return false
	end
	local m = maps[key]
	if m == nil then
		m = false
		local store = ServerStorage:FindFirstChild("TrunkMaps")
		local value = store and store:FindFirstChild(key)
		local same = value and value:GetAttribute("Same")
		if same then
			value = store:FindFirstChild(same)
		end
		local size, rot = value and value:GetAttribute("Size"), value and value:GetAttribute("Rot")
		if value and value:IsA("StringValue") and typeof(size) == "number" and typeof(rot) == "CFrame" then
			local rows = {}
			for row in value.Value:gmatch("[^;]+") do
				local list = {}
				for v in row:gmatch("[^,]+") do
					table.insert(list, (tonumber(v) or 0) / 100)
				end
				if #list == MAP.cols + 2 then
					table.insert(rows, list)
				end
			end
			if #rows == MAP.rows then
				prune(rows)
				m = { rows = rows, size = size, rot = rot }
			end
		end
		maps[key] = m
	end
	if not m then
		return false
	end
	return { rows = m.rows, scale = ref.Size.Y / m.size, frame = CFrame.new(ref:GetPivot().Position) * ref.CFrame.Rotation * m.rot:Inverse() }
end

local function rowAt(m, h)
	local y = math.clamp(h / m.scale, MAP.low, MAP.low + (MAP.rows - 1) * MAP.step)
	local fr = (y - MAP.low) / MAP.step
	local r0 = math.min(math.floor(fr), MAP.rows - 2)
	return y, m.rows[r0 + 1], m.rows[r0 + 2], fr - r0
end

local function onTrunk(m, a, h)
	local y, A, B, tr = rowAt(m, h)
	local fc = (a / (2 * math.pi)) % 1 * MAP.cols
	local c0 = math.floor(fc) % MAP.cols
	local tc = fc - math.floor(fc)
	local c1 = (c0 + 1) % MAP.cols
	local a0, a1, b0, b1 = A[3 + c0], A[3 + c1], B[3 + c0], B[3 + c1]
	local least = math.min(a0, a1, b0, b1)
	if least <= 0 or math.max(a0, a1, b0, b1) - least > MARK.jump then
		return nil
	end
	local radius = (a0 + (a1 - a0) * tc) * (1 - tr) + (b0 + (b1 - b0) * tc) * tr
	local centre = Vector3.new(A[1] + (B[1] - A[1]) * tr, y, A[2] + (B[2] - A[2]) * tr)
	return m.frame * ((centre + Vector3.new(math.cos(a), 0, math.sin(a)) * radius) * m.scale), m.frame * (centre * m.scale), radius * m.scale
end

local function onHull(barks, s, a, y)
	local out = Vector3.new(math.cos(a), 0, math.sin(a))
	local centre = Vector3.new(s.centre.X, y, s.centre.Z)
	local far = s.radius + 6
	local hit = workspace:Raycast(centre + out * far, -out * far, only(barks))
	if not hit or (hit.Position - centre).Magnitude > s.radius * 2 + 1 then
		return nil
	end
	return hit.Position, centre, (hit.Position - centre).Magnitude
end

local function spots(size)
	local list = {}
	local roll = math.rad(rng:NextNumber(-12, 12))
	for _, turn in ipairs({ math.pi / 4 + roll, -math.pi / 4 + roll }) do
		local dx, dy = math.cos(turn), math.sin(turn)
		local wave, phase = rng:NextNumber(0.0015, 0.004) * size, rng:NextNumber(0, 6.28)
		for row = 1, 4 do
			local shade = MARK.dark:Lerp(MARK.color, rng:NextNumber())
			local width = size * rng:NextNumber(0.034, 0.044)
			local from, to = -0.47 + rng:NextNumber(0, 0.07), 0.47 - rng:NextNumber(0, 0.07)
			local dry = rng:NextNumber(0.72, 0.94)
			for i = 0, 19 do
				local along = i / 19
				if along < dry or rng:NextNumber() > 0.45 then
					local k = (from + (to - from) * along) * size
					local off = (row - 2.5) * 0.03 * size + wave * math.sin(k / size * 7 + phase + row)
					table.insert(list, { dx * k - dy * off, dy * k + dx * off, size * 0.09, shade, row * 0.0015, dx, dy, width })
				end
			end
		end
	end
	return list
end

local function daub(folder, sample, a, h, radius, spot, at, reach)
	local half = spot[3] / 2
	local p, axis = sample(a, h)
	if not p or (p - at).Magnitude > reach then
		return false
	end
	local ahead = sample(a + spot[6] * half / radius, h + spot[7] * half)
	local behind = sample(a - spot[6] * half / radius, h - spot[7] * half)
	local normal = p - axis
	if not ahead or not behind or normal.Magnitude < 1e-4 then
		return false
	end
	normal = normal.Unit
	local along = ahead - behind
	along -= normal * along:Dot(normal)
	if along.Magnitude < 1e-4 then
		return false
	end
	along = along.Unit
	local rise = math.max(0, (ahead - p):Dot(normal), (behind - p):Dot(normal))
	local top = p + normal * (math.min(rise, 0.12) + MARK.lift + spot[5] + MARK.thick / 2)
	local part = Instance.new("Part")
	part.Name = "Paint"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = spot[4]
	part.Size = Vector3.new(MARK.thick, spot[8], spot[3])
	part.CFrame = CFrame.fromMatrix(top, normal, along:Cross(normal), along)
	part.Parent = folder
	return true
end

local function skin(sample, a0, h0, at, radius, size)
	local n = MARK.grid
	local centre, core = sample(a0, h0)
	local left, right = sample(a0 - 0.1 / radius, h0), sample(a0 + 0.1 / radius, h0)
	local above, below = sample(a0, h0 + 0.1), sample(a0, h0 - 0.1)
	if not (centre and left and right and above and below) then
		return nil
	end
	local turn = (right - left):Dot((above - below):Cross(centre - core)) > 0 and 1 or -1
	local step, half = size / n, n / 2
	local reach = step * MARK.stretch
	local grid = {}
	for j = 0, n do
		local h = h0 + (0.5 - j / n) * size
		local row, over = {}, grid[j - 1]
		local mid, midCore = sample(a0, h)
		if not mid or (mid - midCore).Magnitude < 0.05 then
			return nil
		end
		row[half] = mid + (mid - midCore).Unit * MARK.skinLift
		if over and (row[half] - over[half]).Magnitude > reach then
			return nil
		end
		for _, side in ipairs({ 1, -1 }) do
			local a, r = a0, (mid - midCore).Magnitude
			for k = 1, half do
				a += side * turn * step / r
				local p, c = sample(a, h)
				if not p then
					return nil
				end
				r = (p - c).Magnitude
				if r < 0.05 then
					return nil
				end
				local i = half + side * k
				local q = p + (p - c).Unit * MARK.skinLift
				if (q - row[i - side]).Magnitude > reach or (over and (q - over[i]).Magnitude > reach) then
					return nil
				end
				row[i] = q
			end
		end
		grid[j] = row
	end
	local out = table.create((n + 1) ^ 2)
	for j = 0, n do
		for i = 0, n do
			local d = (grid[j][i] - at) * 500
			table.insert(out, string.format("%d,%d,%d", math.round(d.X), math.round(d.Y), math.round(d.Z)))
		end
	end
	return table.concat(out, ";")
end

local function wrap(sample, a0, h0, at, axis, radius, strict, shrink)
	local size = math.clamp(radius * 1.3, 0.75, MARK.size) * (shrink or 1)
	local folder = Instance.new("Folder")
	local data = skin(sample, a0, h0, at, radius, size * MARK.skin)
	if data then
		folder:SetAttribute("Skin", data)
		folder:SetAttribute("SkinGrid", MARK.grid)
	elseif strict then
		folder:Destroy()
		return nil
	end
	for _, spot in ipairs(spots(size)) do
		if not daub(folder, sample, a0 + spot[1] / radius, h0 + spot[2], radius, spot, at, size) then
			folder:Destroy()
			return nil
		end
	end
	return folder
end

local function project(barks, at, eye, outward, size, n)
	n = n or MARK.grid
	local right = Vector3.yAxis:Cross(outward)
	local params = only(barks)
	local out = table.create((n + 1) ^ 2)
	local rough, above, before = 0, {}, nil
	for j = 0, n do
		for i = 0, n do
			local q = at + right * ((i / n - 0.5) * size) + Vector3.yAxis * ((0.5 - j / n) * size)
			local ray = (q - eye).Unit
			local hit = workspace:Raycast(eye, ray * ((q - eye).Magnitude + 3), params)
			if not hit then
				return nil
			end
			local p = hit.Position
			if i > 0 then
				rough = math.max(rough, (p - before).Magnitude)
			end
			if j > 0 then
				rough = math.max(rough, (p - above[i]).Magnitude)
			end
			before, above[i] = p, p
			local d = (p + hit.Normal * MARK.skinLift - at) * 500
			table.insert(out, string.format("%d,%d,%d", math.round(d.X), math.round(d.Y), math.round(d.Z)))
		end
	end
	return table.concat(out, ";"), rough * n / size
end

local function placeMark(tree, s, barks, head, avoid)
	clearMark(tree, s)
	local function finish(folder, at)
		folder.Name = "TreeMark"
		CollectionService:AddTag(folder, "TreeMark")
		folder:SetAttribute("At", at)
		folder.Parent = marks
		s.folder = folder
		s.mark = at
		tree:SetAttribute("MarkAt", at)
	end
	local plans = {}
	local m = mapOf(barks)
	if m then
		local l = m.frame:PointToObjectSpace(head.Position)
		local _, A, B, t = rowAt(m, l.Y)
		table.insert(plans, {
			base = math.atan2(l.Z - (A[2] + (B[2] - A[2]) * t) * m.scale, l.X - (A[1] + (B[1] - A[1]) * t) * m.scale),
			level = l.Y,
			floor = MAP.low * m.scale + MARK.edge,
			roof = (MAP.low + (MAP.rows - 1) * MAP.step) * m.scale - MARK.edge,
			sample = function(a, h)
				return onTrunk(m, a, h)
			end,
		})
	end
	local to = flat(head.Position - s.centre)
	table.insert(plans, {
		base = math.atan2(to.Z, to.X),
		level = head.Position.Y,
		sample = function(a, h)
			return onHull(barks, s, a, h)
		end,
	})
	for _, plan in ipairs(plans) do
		local widest = math.max(MARK.turnMax, math.min(MARK.turnWide, math.deg(MARK.arc / s.radius)))
		for try = 1, plan.floor and 60 or 10 do
			local wide = try > 10
			local a0 = plan.base + math.rad(rng:NextNumber(MARK.turnMin, wide and widest or MARK.turnMax)) * (rng:NextNumber() < 0.5 and -1 or 1)
			local h0 = plan.level + rng:NextNumber(MARK.low, MARK.high)
			if plan.floor then
				h0 = math.clamp(h0, plan.floor, math.max(plan.floor, plan.roof))
			end
			local at, axis, radius = plan.sample(a0, h0)
			if at and radius > 0.05 and (plan.floor and try > 10 or (at - avoid).Magnitude > math.min(MARK.apart, radius + 0.2)) then
				local folder = wrap(plan.sample, a0, h0, at, axis, radius, true, wide and MARK.small or 1)
				if folder then
					finish(folder, at)
					return
				end
			end
		end
	end
	local shrink = math.clamp(s.radius * 1.3, 0.75, MARK.size) / MARK.size
	local params, spots = only(barks), {}
	for _ = 1, 30 do
		local toward = avoid + Vector3.new(rng:NextNumber(-2.5, 2.5), rng:NextNumber(-1.6, 0.6), rng:NextNumber(-2.5, 2.5)) - head.Position
		local hit = workspace:Raycast(head.Position, toward.Unit * MARK.near, params)
		local out = hit and flat(head.Position - hit.Position)
		if hit and out.Magnitude > 0.3 and math.abs(hit.Normal.Y) < 0.8 then
			out = out.Unit
			local right, bump = Vector3.yAxis:Cross(out), 0
			for _, corner in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
				local q = hit.Position + (right * corner[1] + Vector3.yAxis * corner[2]) * (MARK.size * shrink * 0.5)
				local ray = (q - head.Position).Unit
				local far = workspace:Raycast(head.Position, ray * ((q - head.Position).Magnitude + 3), params)
				bump = math.max(bump, far and math.abs((far.Position - q):Dot(ray)) or 9)
			end
			table.insert(spots, { at = hit.Position, out = out, normal = hit.Normal, bump = bump })
		end
	end
	table.sort(spots, function(a, b)
		return a.bump < b.bump
	end)
	local best
	for _, scale in ipairs({ 1, 0.7, 0.5 }) do
		for i = 1, math.min(4, #spots) do
			local size = MARK.size * shrink * scale * MARK.skin
			local _, coarse = project(barks, spots[i].at, head.Position, spots[i].out, size, MARK.quick)
			if coarse and coarse <= MARK.rough then
				local data, rough = project(barks, spots[i].at, head.Position, spots[i].out, size)
				if data and rough <= MARK.rough then
					best = { data = data, spot = spots[i], scale = shrink * scale }
					break
				end
			end
		end
		if best then
			break
		end
	end
	local spot = best and best.spot or spots[1]
	if spot then
		local smooth = best ~= nil
		local normal = smooth and spot.out or spot.normal
		local up = (Vector3.yAxis - normal * normal.Y).Unit
		local right = up:Cross(normal)
		local folder = wrap(function(a, h)
			local q = spot.at + right * a + up * h
			return q, q - normal
		end, 0, 0, spot.at, spot.at - normal, 1, false, smooth and best.scale or shrink * 0.7)
		if folder then
			if smooth then
				folder:SetAttribute("Skin", best.data)
			end
			finish(folder, spot.at)
			return
		end
	end
	for _, lift in ipairs({ 1, -1, 0.5 }) do
		local toward = avoid + Vector3.new(0, lift, 0) - head.Position
		local hit = workspace:Raycast(head.Position, toward.Unit * REACH, only(barks))
		if hit and math.abs(hit.Normal.Y) < 0.8 then
			local up = (Vector3.yAxis - hit.Normal * hit.Normal.Y).Unit
			local right = up:Cross(hit.Normal)
			local folder = wrap(function(a, h)
				local q = hit.Position + right * a + up * h
				return q, q - hit.Normal
			end, 0, 0, hit.Position, hit.Position - hit.Normal, 1)
			if folder then
				finish(folder, hit.Position)
				return
			end
		end
	end
end

local function onMark(s, head, position)
	local m = s.mark
	if not m then
		return false
	end
	if (position - m).Magnitude <= MARK.hit then
		return true
	end
	local ray = position - head.Position
	if ray.Magnitude < 0.05 then
		return false
	end
	local along = (m - head.Position):Dot(ray.Unit)
	return along > 0 and along < ray.Magnitude + MARK.hit and (head.Position + ray.Unit * along - m).Magnitude <= MARK.hit * 0.7
end

local function fall(tree, s, barks, head)
	s.falling = true
	tree:SetAttribute("TreeHealth", 0)
	clearMark(tree, s)
	local away = flat(s.centre - head.Position)
	local dir = away.Magnitude > 0.05 and away.Unit or Vector3.xAxis
	local lat = Vector3.yAxis:Cross(dir)
	local exclude = table.clone(trees)
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(exclude, p.Character)
		end
	end
	local groundParams = RaycastParams.new()
	groundParams.FilterType = Enum.RaycastFilterType.Exclude
	groundParams.FilterDescendantsInstances = exclude
	groundParams.RespectCanCollide = true
	local edge = s.centre + dir * s.radius
	local under = workspace:Raycast(edge + Vector3.new(0, 2, 0), Vector3.new(0, -40, 0), groundParams)
	local base = under and under.Position.Y or s.centre.Y - 4
	local pivot = Vector3.new(edge.X, base, edge.Z)
	local top, far = base, 0
	for _, b in ipairs(barks) do
		top = math.max(top, b.Position.Y + b.Size.Magnitude / 2)
		far = math.max(far, flat(b.Position - pivot).Magnitude + b.Size.Magnitude / 2)
	end
	local height = 0
	far += 2

	local barkParams = only(barks)
	local samples = {}
	for h = FALL.skip, top - base, FALL.slice do
		local origin = pivot + dir * far + Vector3.new(0, h + FALL.slice / 2, 0)
		local hit = workspace:Blockcast(CFrame.lookAt(origin, origin - dir), Vector3.new(far * 2, FALL.slice, 0.2), -dir * far * 2, barkParams)
		if hit then
			local rel = hit.Position - pivot
			table.insert(samples, { rel.Y, rel:Dot(dir), rel:Dot(lat) })
			height = math.max(height, rel.Y)
		end
	end

	local cols = math.ceil((height + far) / FALL.step)
	local grid = {}
	for i = 0, cols do
		grid[i] = {}
		for j = -2, 2 do
			local p = pivot + dir * (i * FALL.step) + lat * (j * 4)
			local hit = workspace:Raycast(Vector3.new(p.X, top + 4, p.Z), Vector3.new(0, base - top - 64, 0), groundParams)
			grid[i][j] = hit and hit.Position.Y - base or -60
		end
	end
	local function ground(d, l)
		return grid[math.clamp(math.floor(d / FALL.step + 0.5), 0, cols)][math.clamp(math.floor(l / 4 + 0.5), -2, 2)]
	end

	local function settle(list)
		for a = 1, FALL.limit do
			local c, sn = math.cos(math.rad(a)), math.sin(math.rad(a))
			for _, p in ipairs(list) do
				if p[1] * c - p[2] * sn < ground(p[1] * sn + p[2] * c, p[3]) then
					return a - 1
				end
			end
		end
		return FALL.limit
	end
	local live, trunk = {}, {}
	for _, p in ipairs(samples) do
		if p[1] > ground(p[2], p[3]) + 0.5 then
			table.insert(live, p)
			if p[2] < s.radius + 1.5 and math.abs(p[3]) < s.radius + 1.5 then
				table.insert(trunk, p)
			end
		end
	end
	local rest = settle(live)
	rest += (settle(trunk) - rest) * FALL.crush

	local time = FALL.min + (FALL.max - FALL.min) * rest / 90
	local collide = {}
	for _, d in ipairs(tree:GetDescendants()) do
		if d:IsA("BasePart") then
			collide[d] = d.CanCollide
			d.CanCollide = false
		end
	end
	treeFx:FireAllClients("fall", tree, pivot, lat, math.rad(rest), time, height)

	local home = tree.Parent
	task.delay(FALL.hide, function()
		if not tree.Parent then
			states[tree] = nil
			return
		end
		tree.Parent = felled
		for part, was in pairs(collide) do
			if part.Parent then
				part.CanCollide = was
			end
		end
		tree:SetAttribute("TreeHealth", nil)
		states[tree] = nil
		task.delay(RESPAWN_TIME, function()
			if tree.Parent == felled and home and home.Parent then
				tree.Parent = home
			end
		end)
	end)
end

for _, m in ipairs(workspace:GetDescendants()) do
	if m:IsA("Model") and isTree(m) then
		table.insert(trees, m)
	end
end

treeHit.Event:Connect(function(player, part, position, normal, toolName)
	if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
		return
	end
	if typeof(part) ~= "Instance" or not part:IsA("BasePart") or not part:IsDescendantOf(workspace) then
		return
	end
	if typeof(position) ~= "Vector3" or typeof(normal) ~= "Vector3" or not (normal.Magnitude > 0.5) then
		return
	end
	local tree = treeOf(part)
	if not tree then
		return
	end
	local s = states[tree]
	if s and s.falling then
		return
	end
	local head = player.Character and player.Character:FindFirstChild("Head")
	if not head then
		return
	end
	local now = os.clock()
	if lastHit[player] and now - lastHit[player] < HIT_GAP then
		return
	end
	local barks = barksOf(tree)
	if #barks == 0 then
		return
	end
	if not isBark(part) then
		local toward = position - head.Position
		local trunk = toward.Magnitude > 0.05 and workspace:Raycast(head.Position, toward.Unit * REACH, only(barks))
		if not trunk then
			return
		end
		position, normal = trunk.Position, trunk.Normal
	end
	if (position - head.Position).Magnitude > REACH + 3 or chimpNear(position) then
		return
	end
	lastHit[player] = now
	normal = normal.Unit
	if not s then
		local size = tree:GetAttribute("Wood")
		s = { health = TREE_HEALTH, falling = false, owed = 0, size = typeof(size) == "number" and math.clamp(size, 0.25, 4) or 1 }
		states[tree] = s
		if not table.find(trees, tree) then
			table.insert(trees, tree)
		end
	end
	if not s.centre then
		s.centre, s.radius = ring(barks, position - normal * 0.4)
		if not s.centre then
			s.centre, s.radius = position - normal * 1.5, 1.5
		end
	end

	local tool = TOOLS[toolName] or OTHER
	local marked = onMark(s, head, position)
	local markAt = marked and s.mark or nil
	s.streak = marked and (s.streak or 0) + 1 or 0
	local dealt = math.min(tool.damage * (marked and MARK.damage or 1), s.health)
	s.owed += dealt / TREE_HEALTH * tool.wood * s.size * (marked and MARK.wood or 1)
	local wood = math.floor(s.owed + (dealt >= s.health and 0.5 or 0.001))
	if wood > 0 then
		s.owed -= wood
		local api = ServerStorage:FindFirstChild("InventoryApi")
		if api then
			task.spawn(function()
				pcall(function()
					api:Invoke("give", player, WOOD_ID, wood)
				end)
			end)
		end
	end
	treeFx:FireAllClients("hit", player.UserId, tree, position, normal, tool.kind, s.streak, markAt)
	s.health -= dealt
	if s.health <= 0 then
		fall(tree, s, barks, head)
	else
		tree:SetAttribute("TreeHealth", s.health)
		if marked or not s.mark then
			placeMark(tree, s, barks, head, position)
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastHit[player] = nil
end)
