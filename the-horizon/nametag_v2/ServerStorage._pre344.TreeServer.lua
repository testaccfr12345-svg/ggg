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
	Fists = { damage = 4, rate = 0.06, kind = "fist" },
	AxeChopAnim1 = { damage = 20, rate = 0.1, kind = "tool" },
	MetalAxeChopAnim1 = { damage = 34, rate = 0.1, kind = "tool" },
	PickaxeSwingAnim1 = { damage = 8, rate = 0.06, kind = "tool" },
	MetalPickaxeSwingAnim1 = { damage = 10, rate = 0.06, kind = "tool" },
}
local OTHER = { damage = 6, rate = 0.06, kind = "tool" }

local MARK = {
	size = 1.3,
	hit = 1.1,
	damage = 1.5,
	wood = 1,
	low = -2.2,
	high = 0.4,
	turnMin = 20,
	turnMax = 55,
	color = Color3.fromRGB(196, 28, 28),
}

local FALL = { min = 1.4, max = 2.6, bounce = 0.55, lie = 3, fade = 1.5, slice = 2, skip = 2.5, limit = 89, step = 2, crush = 0.8 }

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

local states = {}
local lastHit = {}
local trees = {}
local rng = Random.new()

local function isBark(part)
	local n = part.Name:sub(#part.Parent.Name + 1):lower()
	return part.CanCollide and (n:find("bark") ~= nil or n:find("wood") ~= nil) and n:find("snow") == nil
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
	local old = tree:FindFirstChild("TreeMark")
	if old then
		old:Destroy()
	end
end

local function bar(gui, turn)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromScale(1.12, 0.17)
	f.Rotation = turn
	f.BackgroundColor3 = MARK.color
	f.BackgroundTransparency = 0.05
	f.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = f
	f.Parent = gui
end

local function placeMark(tree, s, barks, head, avoid)
	clearMark(tree, s)
	local toPlayer = flat(head.Position - s.centre)
	if toPlayer.Magnitude < 0.05 then
		return
	end
	local params = only(barks)
	local base = math.atan2(toPlayer.Z, toPlayer.X)
	local far = s.radius + 6
	for _ = 1, 8 do
		local a = base + math.rad(rng:NextNumber(MARK.turnMin, MARK.turnMax)) * (rng:NextNumber() < 0.5 and -1 or 1)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local y = head.Position.Y + rng:NextNumber(MARK.low, MARK.high)
		local hit = workspace:Raycast(Vector3.new(s.centre.X, y, s.centre.Z) + out * far, -out * far, params)
		if hit and math.abs(hit.Normal.Y) < 0.6 and (hit.Position - avoid).Magnitude > 1.2 then
			local size = math.clamp(s.radius * 0.9, 0.7, MARK.size)
			local folder = Instance.new("Folder")
			folder.Name = "TreeMark"
			local part = Instance.new("Part")
			part.Name = "X"
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Transparency = 1
			part.Size = Vector3.new(size, size, 0.05)
			part.CFrame = CFrame.lookAt(hit.Position + hit.Normal * 0.06, hit.Position + hit.Normal)
				* CFrame.Angles(0, 0, math.rad(rng:NextNumber(-12, 12)))
			local gui = Instance.new("SurfaceGui")
			gui.Face = Enum.NormalId.Front
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 80
			gui.LightInfluence = 1
			bar(gui, 45)
			bar(gui, -45)
			gui.Parent = part
			part.Parent = folder
			folder.Parent = tree
			s.mark = hit.Position
			return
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
	return along > 0 and (head.Position + ray.Unit * along - m).Magnitude <= MARK.hit * 0.7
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
	task.delay(time + FALL.bounce + FALL.lie + FALL.fade + 0.2, function()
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
		s = { health = TREE_HEALTH, falling = false, owed = 0 }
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
	s.owed += tool.damage * tool.rate + (marked and MARK.wood or 0)
	local wood = math.floor(s.owed + 0.001)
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
	treeFx:FireAllClients("hit", player.UserId, position, normal, tool.kind, marked)
	s.health -= tool.damage * (marked and MARK.damage or 1)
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
