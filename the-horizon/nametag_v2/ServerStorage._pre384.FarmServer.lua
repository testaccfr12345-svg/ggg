local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Farming = ReplicatedStorage:WaitForChild("Farming")
local F = require(Farming:WaitForChild("Shared"))
local Remote = Farming:WaitForChild("Farm")
local Stages = Farming:WaitForChild("Stages")
local Soil = Farming:WaitForChild("Soil")
local InvRemote = ReplicatedStorage:WaitForChild("Inventory"):WaitForChild("Remote")
local Action = ReplicatedStorage:WaitForChild("Stations"):WaitForChild("Action")
local Api = ServerStorage:WaitForChild("StationApi")
local InvApi = ServerStorage:WaitForChild("InventoryApi")
local PhysicsService = game:GetService("PhysicsService")

local LOOK_GROUP = "CropLook"
pcall(PhysicsService.RegisterCollisionGroup, PhysicsService, LOOK_GROUP)
for _, g in ipairs(PhysicsService:GetRegisteredCollisionGroups()) do
	PhysicsService:CollisionGroupSetCollidable(LOOK_GROUP, g.name, g.name == LOOK_GROUP)
end

local TICK = 1
local WATER_USE = 0.25
local FERT_USE = 0.2
local FERT_ITEM = 50
local FERT_SPEED = 1.5
local DIE_TIME = 240
local WILD_RESPAWN = 300
local WILD_YIELD = 2
local HARVEST_RANGE = 14
local DRY_COLOR = Color3.fromRGB(122, 92, 52)
local ACCEPT = { "carrot_seeds", "potato_seeds", "wheat_seeds", "fertilizer", "bucket_seawater" }

local function folder(name)
	local f = Workspace:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = Workspace
	end
	return f
end

local farms = folder("Farms")
local rng = Random.new()
local plots = {}
local byId = {}
local SPOTS = #F.ROWS * #F.COLS
local CROP_OF = {}
for id, d in pairs(F.CROPS) do
	CROP_OF[d.seed] = id
end

local function toast(player, id, message)
	InvRemote:FireClient(player, "toast", id, message)
end

local function rootOf(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or hum.Health <= 0 or not root then
		return nil
	end
	return root
end

local function slotsOf(list)
	local t = {}
	for _, e in ipairs(type(list) == "table" and list or {}) do
		t[e.i] = { id = e.id, n = e.n, d = e.d }
	end
	return t
end

local function encode(t)
	local out = {}
	for i = 1, F.SLOTS do
		local e = t[i]
		if e then
			table.insert(out, { i = i, id = e.id, n = e.n, d = e.d })
		end
	end
	return out
end

local function takeOne(t, test)
	for i = F.SLOTS, 1, -1 do
		local e = t[i]
		if e and test(e.id) then
			local id = e.id
			e.n -= 1
			if e.n <= 0 then
				t[i] = nil
			end
			return id
		end
	end
	return nil
end

local function spotPos(r, i)
	local row = F.ROWS[math.ceil(i / #F.COLS)]
	local col = F.COLS[(i - 1) % #F.COLS + 1]
	local w = r.cf * Vector3.new(col, 0, row)
	local hit = F.ground(w, r.cf.Y + 20)
	return Vector3.new(w.X, (hit and hit.Position.Y or r.cf.Y) + 0.15, w.Z)
end

local function tint(s, force)
	local w = math.floor(math.clamp(s.dry / DIE_TIME, 0, 1) * 10 + 0.5) / 10
	if s.tinted == w and not force then
		return
	end
	s.tinted = w
	for obj, c in pairs(s.colors) do
		obj.Color = c:Lerp(DRY_COLOR, w * 0.85)
	end
end

local harvest

local PLANT_SCALE = 0.7
local SINK = { ["carrot crop stage 3"] = 0.16, ["potato crop stage 4"] = 0.5 }

local function mark(r, s)
	local g = math.floor(s.prog * 100)
	if s.model:GetAttribute("Grow") ~= g then
		s.model:SetAttribute("Grow", g)
	end
	local dry = s.prog < 1 and r.water <= 0
	if s.model:GetAttribute("Dry") ~= dry then
		s.model:SetAttribute("Dry", dry)
	end
end

local function dress(r, i)
	local s = r.spots[i]
	local d = F.CROPS[s.crop]
	local n = #d.stages
	local stage = s.prog >= 1 and n or math.min(n - 1, 1 + math.floor(s.prog * (n - 1)))
	if s.stage == stage and s.model then
		mark(r, s)
		return
	end
	s.stage = stage
	if s.model then
		s.model:Destroy()
	end
	local t = Stages[d.stages[stage]]
	local m = t:Clone()
	m:ScaleTo(m:GetScale() * PLANT_SCALE)
	m:PivotTo(CFrame.new(s.at + Vector3.new(0, ((t:GetAttribute("Lift") or 0) - (SINK[t.Name] or 0.25)) * PLANT_SCALE, 0)) * CFrame.Angles(0, s.yaw, 0) * t:GetPivot().Rotation)
	s.colors = {}
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = p.Transparency < 1
			p.CollisionGroup = LOOK_GROUP
			s.colors[p] = p.Color
		elseif p:IsA("SurfaceAppearance") then
			s.colors[p] = p.Color
		end
	end
	m:SetAttribute("Crop", s.crop)
	m:SetAttribute("Stage", stage)
	m:SetAttribute("Ground", s.at.Y)
	m:AddTag("CropSway")
	m.Parent = r.crops
	s.model = m
	tint(s, true)
	if not s.anchor then
		local a = Instance.new("Part")
		a.Name = "Anchor"
		a.Size = Vector3.one
		a.Transparency = 1
		a.Anchored = true
		a.CanCollide = false
		a.CanQuery = false
		a.CanTouch = false
		a.CFrame = CFrame.new(s.at + Vector3.new(0, 1.2, 0))
		local pp = Instance.new("ProximityPrompt")
		pp.ObjectText = d.name
		pp.HoldDuration = 0
		pp.MaxActivationDistance = 7
		pp.RequiresLineOfSight = false
		pp.Parent = a
		pp.Triggered:Connect(function(player)
			harvest(r, i, s, player)
		end)
		a.Parent = r.crops
		s.anchor = a
		s.prompt = pp
	end
	s.prompt.ActionText = stage == n and "Harvest" or "Pick up"
	mark(r, s)
end

local function clearSpot(r, i)
	local s = r.spots[i]
	if not s then
		return
	end
	r.spots[i] = nil
	if s.model then
		s.model:Destroy()
	end
	if s.anchor then
		s.anchor:Destroy()
	end
end

local function stateOf(r)
	local growing, ripe = 0, 0
	for _, s in pairs(r.spots) do
		if s.prog >= 1 then
			ripe += 1
		else
			growing += 1
		end
	end
	local spots = {}
	for i = 1, SPOTS do
		local s = r.spots[i]
		table.insert(spots, not s and "" or s.prog >= 1 and "100" or tostring(math.floor(s.prog * 100) + (r.water <= 0 and 1000 or 0)))
	end
	return { Water = math.floor(r.water + 0.5), Fertilizer = math.floor(r.fert + 0.5), Growing = growing, Ripe = ripe, Spots = table.concat(spots, ",") }
end

local function push(r, items)
	local state = stateOf(r)
	local sent = r.sent
	if items then
		Api:Invoke("set", r.id, encode(items), state)
	elseif not sent or sent.Water ~= state.Water or sent.Fertilizer ~= state.Fertilizer or sent.Growing ~= state.Growing or sent.Ripe ~= state.Ripe or sent.Spots ~= state.Spots then
		Api:Invoke("state", r.id, state)
	else
		return
	end
	r.sent = state
end

harvest = function(r, i, s, player)
	if r.spots[i] ~= s or s.busy then
		return
	end
	local root = rootOf(player)
	if not root or (root.Position - s.at).Magnitude > HARVEST_RANGE then
		return
	end
	s.busy = true
	local items = slotsOf(Api:Invoke("get", r.id))
	local e = items[i]
	local seed = F.CROPS[s.crop].seed
	local ripe = s.prog >= 1 and e and e.id == s.crop
	local seeded = InvApi:Invoke("give", player, seed, 1)
	if seeded and (not ripe or InvApi:Invoke("give", player, s.crop, e.n)) then
		clearSpot(r, i)
		items[i] = nil
		push(r, items)
	else
		if seeded then
			InvApi:Invoke("take", player, seed, 1)
		end
		s.busy = false
	end
end

local function stepPlot(r, dt)
	local items = slotsOf(Api:Invoke("get", r.id))
	local dirty = false
	if r.fert <= 100 - FERT_ITEM and takeOne(items, function(id)
		return id == "fertilizer"
	end) then
		r.fert += FERT_ITEM
		WorldSound.play(r.cf.Position + Vector3.new(0, 0.5, 0), WorldSound.IDS.fert, 0.6, 1, 35)
		dirty = true
	end
	local pail = items[F.WATER_SLOT]
	if pail and pail.id == "bucket_seawater" and r.water <= F.MAX_WATER - F.BUCKET_WATER then
		items[F.WATER_SLOT] = { id = "wooden_bucket", n = 1 }
		r.water += F.BUCKET_WATER
		dirty = true
	end
	for i = 1, SPOTS do
		local e, s = items[i], r.spots[i]
		if s and not (e and e.id == (s.prog >= 1 and s.crop or F.CROPS[s.crop].seed)) then
			if s.prog >= 1 then
				local seed = F.CROPS[s.crop].seed
				local who = Api:Invoke("by", r.id)
				if not (who and InvApi:Invoke("give", who, seed, 1)) and not e then
					items[i] = { id = seed, n = 1 }
					dirty = true
				end
			else
				if #r.kept >= F.SLOTS then
					table.remove(r.kept, 1)
				end
				table.insert(r.kept, { crop = s.crop, prog = s.prog })
			end
			clearSpot(r, i)
		end
	end
	for i = 1, SPOTS do
		local e = items[i]
		if e and CROP_OF[e.id] and not r.spots[i] then
			local prog = 0
			for k, v in ipairs(r.kept) do
				if v.crop == CROP_OF[e.id] then
					prog = table.remove(r.kept, k).prog
					break
				end
			end
			r.spots[i] = { crop = CROP_OF[e.id], prog = prog, dry = 0, at = spotPos(r, i), yaw = rng:NextNumber(0, math.pi * 2) }
			dress(r, i)
			local at = r.spots[i].at
			WorldSound.play(typeof(at) == "CFrame" and at.Position or at, WorldSound.IDS.plant, 0.7, 1, 30)
		end
	end
	local growing = false
	for _, s in pairs(r.spots) do
		if s.prog < 1 then
			growing = true
			break
		end
	end
	if growing then
		local wet = r.water > 0
		local speed = r.fert > 0 and FERT_SPEED or 1
		r.water = math.max(0, r.water - WATER_USE * dt)
		r.fert = math.max(0, r.fert - FERT_USE * dt)
		for i, s in pairs(r.spots) do
			if s.prog < 1 then
				if wet then
					s.prog = math.min(1, s.prog + dt * speed / F.growTime(s.crop, r.soil))
					s.dry = math.max(0, s.dry - dt * 2)
				else
					s.dry += dt
				end
				if s.dry >= DIE_TIME then
					clearSpot(r, i)
					items[i] = nil
					dirty = true
				else
					dress(r, i)
					tint(s)
					if s.prog >= 1 then
						local d = F.CROPS[s.crop]
						items[i] = { id = s.crop, n = rng:NextInteger(d.yield[1], d.yield[2]) }
						dirty = true
					end
				end
			end
		end
	end
	push(r, dirty and items or nil)
end

local function water(r, amount)
	r.water = math.min(F.MAX_WATER, r.water + amount)
	push(r)
end

local SOFT = {}
for mat in F.SOIL_OF do
	SOFT[mat] = true
end

local function paint(cf, soilMat)
	local T = Workspace.Terrain
	local hx, hz = F.SIZE.X / 2 + 1, F.SIZE.Y / 2 + 1
	local lo, hi = Vector3.new(math.huge, cf.Y - 10, math.huge), Vector3.new(-math.huge, cf.Y + 8, -math.huge)
	for _, c in { Vector3.new(-hx, 0, -hz), Vector3.new(hx, 0, -hz), Vector3.new(hx, 0, hz), Vector3.new(-hx, 0, hz) } do
		local w = cf * c
		lo = Vector3.new(math.min(lo.X, w.X), lo.Y, math.min(lo.Z, w.Z))
		hi = Vector3.new(math.max(hi.X, w.X), hi.Y, math.max(hi.Z, w.Z))
	end
	local region = Region3.new(lo, hi):ExpandToGrid(4)
	local mats, occ = T:ReadVoxels(region, 4)
	local size = mats.Size
	local origin = region.CFrame.Position - region.Size / 2
	for x = 1, size.X do
		for z = 1, size.Z do
			local wx, wz = origin.X + (x - 0.5) * 4, origin.Z + (z - 0.5) * 4
			local l = cf:PointToObjectSpace(Vector3.new(wx, cf.Y, wz))
			if math.abs(l.X) <= hx - 0.5 and math.abs(l.Z) <= hz - 0.5 then
				for y = size.Y, 1, -1 do
					local m = mats[x][y][z]
					if occ[x][y][z] > 0.02 and m ~= Enum.Material.Air and m ~= Enum.Material.Water then
						if SOFT[m] then
							mats[x][y][z] = soilMat
							if y > 1 and SOFT[mats[x][y - 1][z]] then
								mats[x][y - 1][z] = soilMat
							end
						end
						break
					end
				end
			end
		end
	end
	T:WriteVoxels(region, 4, mats, occ)
end

local function ridges(plot, cf, soilMat)
	local base = Workspace.Terrain:GetMaterialColor(soilMat)
	local colour = Color3.new(base.R * 0.9, base.G * 0.88, base.B * 0.86)
	local variants = Soil:GetChildren()
	for _, z in F.ROWS do
		local n, sx, sy, sxx, sxy = 0, 0, 0, 0, 0
		for _, x in { -7, -3.5, 0, 3.5, 7 } do
			local hit = F.ground(cf * Vector3.new(x, 0, z), cf.Y + 20)
			local y = hit and hit.Position.Y or cf.Y
			n += 1
			sx += x
			sy += y
			sxx += x * x
			sxy += x * y
		end
		local slope = (n * sxy - sx * sy) / (n * sxx - sx * sx)
		local y0 = (sy - slope * sx) / n
		local a, b = cf * Vector3.new(-8, 0, z), cf * Vector3.new(8, 0, z)
		local pa, pb = Vector3.new(a.X, y0 - 8 * slope, a.Z), Vector3.new(b.X, y0 + 8 * slope, b.Z)
		local mid = (pa + pb) / 2
		local seg = CFrame.lookAt(mid, mid + (pb - pa)) * CFrame.Angles(0, math.pi / 2, 0)
		local t = variants[rng:NextInteger(1, #variants)]
		local flip = rng:NextNumber() < 0.5 and CFrame.Angles(0, math.pi, 0) or CFrame.identity
		local p = t:Clone()
		p.Name = "Ridge"
		p.CFrame = seg * flip * CFrame.new(t.Position) * CFrame.new(0, -0.04, 0)
		p.Material = soilMat
		p.Color = colour
		p.Parent = plot
	end
end

local WorldSound = require(ReplicatedStorage:WaitForChild("WorldSound"))

local function makePlot(owner, cf, soil)
	local s = F.SOILS[soil]
	local plot = Instance.new("Model")
	plot.Name = "FarmPlot"
	plot:SetAttribute("CF", cf)
	plot:SetAttribute("Soil", soil)
	plot:SetAttribute("Owner", owner)
	local bounds = Instance.new("Part")
	bounds.Name = "PlotBounds"
	bounds.Size = Vector3.new(F.SIZE.X - 0.2, 1, F.SIZE.Y - 0.2)
	bounds.CFrame = cf * CFrame.new(0, 0.3, 0)
	bounds.Transparency = 1
	bounds.Anchored = true
	bounds.CanCollide = false
	bounds.CanTouch = false
	bounds.CanQuery = true
	bounds.Parent = plot
	local crops = Instance.new("Folder")
	crops.Name = "Crops"
	crops.Parent = plot
	paint(cf, s.material)
	ridges(plot, cf, s.material)
	plot.Parent = farms
	local id = Api:Invoke("add", plot, "CropPlot", F.SLOTS, ACCEPT, { cap = 1, slot = F.WATER_SLOT, only = "bucket_seawater" })
	if not id then
		return plot
	end
	plot:SetAttribute("StationId", id)
	local r = { id = id, model = plot, cf = cf, soil = soil, crops = crops, water = 0, fert = 0, spots = {}, kept = {} }
	plots[plot] = r
	byId[id] = r
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Open"
	pp.ObjectText = "Crop Plot"
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 12
	pp.RequiresLineOfSight = false
	pp.Parent = bounds
	pp.Triggered:Connect(function(player)
		Api:Invoke("open", id, player)
	end)
	plot.Destroying:Connect(function()
		plots[plot] = nil
		byId[id] = nil
	end)
	push(r)
	return plot
end

local buckets = {}
local function consume(player)
	local now = os.clock()
	local b = buckets[player] or { tokens = 5, at = now }
	b.tokens = math.min(5, b.tokens + (now - b.at) * 3)
	b.at = now
	buckets[player] = b
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

local function deny(player, reason)
	Remote:FireClient(player, "Deny", reason)
end

Remote.OnServerEvent:Connect(function(player, kind, a, b)
	if not consume(player) then
		return
	end
	local char = player.Character
	local root = rootOf(player)
	if not root then
		return
	end
	if kind == "Plot" then
		if typeof(a) ~= "Vector3" or typeof(b) ~= "number" or b ~= b or not char:FindFirstChild(F.HOE) then
			return
		end
		if (a - root.Position).Magnitude > F.REACH + 8 then
			deny(player, "Too far away")
			return
		end
		local pos, yaw = F.snap(a, b, farms:GetChildren())
		local cf, why, soil = F.fit(pos, yaw)
		if not cf then
			deny(player, why)
			return
		end
		local blocked = F.blocked(cf, { char })
		if blocked then
			deny(player, blocked)
			return
		end
		makePlot(player.UserId, cf, soil)
		WorldSound.play(cf.Position, WorldSound.IDS.dig, 0.8, 1, 45)
		Remote:FireClient(player, "Dug", soil)
	end
end)

Action.OnServerEvent:Connect(function(player, id, verb)
	if verb ~= "water" or type(id) ~= "string" then
		return
	end
	local r = byId[id]
	local root = rootOf(player)
	if not r or not root or not consume(player) then
		return
	end
	if (root.Position - r.cf.Position).Magnitude > F.SIZE.X / 2 + 14 then
		return
	end
	if r.water >= F.MAX_WATER - 1 then
		toast(player, "bucket_seawater", "It's already full of water")
		return
	end
	local items = slotsOf(Api:Invoke("get", r.id))
	local pail = items[F.WATER_SLOT]
	if pail and pail.id == "bucket_seawater" then
		items[F.WATER_SLOT] = { id = "wooden_bucket", n = 1 }
		r.water = math.min(F.MAX_WATER, r.water + F.BUCKET_WATER)
		push(r, items)
		return
	end
	if not InvApi:Invoke("take", player, "bucket_seawater", 1) then
		toast(player, "bucket_seawater", "You need a Bucket of Seawater")
		return
	end
	InvApi:Invoke("give", player, "wooden_bucket", 1)
	water(r, F.BUCKET_WATER)
end)

local farmApi = Instance.new("BindableFunction")
farmApi.Name = "FarmApi"
farmApi.OnInvoke = function(command, point)
	if command ~= "splash" or typeof(point) ~= "Vector3" then
		return false
	end
	local plot = F.plotAt(point, farms:GetChildren(), 2)
	local r = plot and plots[plot]
	if not r then
		return false
	end
	water(r, F.BUCKET_WATER)
	return true
end
farmApi.Parent = ServerStorage

Players.PlayerRemoving:Connect(function(player)
	buckets[player] = nil
end)

local function setupWild(m)
	local crop = m:GetAttribute("WildCrop")
	local d = F.CROPS[crop or ""]
	local part = m:FindFirstChildWhichIsA("BasePart", true)
	if not d or not part then
		return
	end
	local t = Stages:FindFirstChild(m.Name)
	local k = m:GetScale()
	m:ScaleTo(k * PLANT_SCALE)
	m:PivotTo(m:GetPivot() - Vector3.new(0, (t and t:GetAttribute("Lift") or 0) * k * (1 - PLANT_SCALE), 0))
	m:AddTag("CropSway")
	local home = m.Parent
	local busy = false
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Collect"
	pp.ObjectText = d.name
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 8
	pp.RequiresLineOfSight = false
	pp.Parent = part
	pp.Triggered:Connect(function(player)
		local root = rootOf(player)
		if busy or not root or (root.Position - m:GetPivot().Position).Magnitude > HARVEST_RANGE then
			return
		end
		busy = true
		if not InvApi:Invoke("give", player, d.seed, 1) then
			busy = false
			return
		end
		if not InvApi:Invoke("give", player, crop, WILD_YIELD) then
			InvApi:Invoke("take", player, d.seed, 1)
			busy = false
			return
		end
		m.Parent = nil
		task.delay(WILD_RESPAWN, function()
			m.Parent = home
			busy = false
		end)
	end)
end

for _, m in ipairs(Workspace:GetChildren()) do
	if m:IsA("Model") and m:GetAttribute("WildCrop") then
		setupWild(m)
	end
end

task.spawn(function()
	while true do
		task.wait(TICK)
		for _, r in pairs(plots) do
			local ok, err = pcall(stepPlot, r, TICK)
			if not ok then
				warn("FarmServer: " .. tostring(err))
			end
		end
	end
end)
