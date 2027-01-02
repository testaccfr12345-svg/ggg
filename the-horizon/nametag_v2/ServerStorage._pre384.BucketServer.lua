local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Pose = require(ReplicatedStorage:WaitForChild("BucketPose"))
local api = ServerStorage:WaitForChild("InventoryApi")

local remote = ReplicatedStorage:FindFirstChild("BucketEvent")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "BucketEvent"
	remote.Parent = ReplicatedStorage
end

local REACH = 10
local ITEM = { empty = "wooden_bucket", sand = "bucket_sand", water = "bucket_seawater" }
local busy = {}

local function bucketOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	local tool = character:FindFirstChildOfClass("Tool")
	if tool and ITEM[tool:GetAttribute("Bucket") or ""] then
		return tool, character
	end
	return nil
end

local function setKind(tool, kind)
	tool:SetAttribute("Bucket", kind)
	for _, d in ipairs(tool:GetDescendants()) do
		if d:IsA("BasePart") and (d.Name == "sand" or d.Name == "water") then
			d.Transparency = d.Name == kind and 0 or 1
		end
	end
end

local function hasMaterial(point, material)
	local region = Region3.new(point - Vector3.new(2, 4, 2), point + Vector3.new(2, 2, 2)):ExpandToGrid(4)
	local ok, materials, occupancy = pcall(function()
		return workspace.Terrain:ReadVoxels(region, 4)
	end)
	if not ok then
		return nil
	end
	for x = 1, #materials do
		for y = 1, #materials[x] do
			for z = 1, #materials[x][y] do
				if occupancy[x][y][z] > 0 and materials[x][y][z] == material then
					return true
				end
			end
		end
	end
	return false
end

local landParams = RaycastParams.new()
landParams.FilterType = Enum.RaycastFilterType.Exclude
landParams.IgnoreWater = false

local function landing(character, origin, dir)
	landParams.FilterDescendantsInstances = { character }
	local pos, vel = origin, dir * 28
	for _ = 1, 60 do
		local nextVel = vel + Vector3.new(0, -60, 0) / 30
		local move = (vel + nextVel) / 60
		local hit = workspace:Raycast(pos, move, landParams)
		if hit then
			return hit.Position
		end
		pos, vel = pos + move, nextVel
	end
	return nil
end

local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e6
end

remote.OnServerEvent:Connect(function(player, action, arg, got)
	local now = os.clock()
	if (busy[player] or 0) > now then
		return
	end
	local tool, character = bucketOf(player)
	local head = character and character:FindFirstChild("Head")
	if not head or not finite(arg) then
		return
	end
	local kind = tool:GetAttribute("Bucket")
	if action == "scoop" then
		if kind ~= "empty" or (arg - head.Position).Magnitude > REACH + 3 then
			return
		end
		local material = got == "sand" and Enum.Material.Sand or got == "water" and Enum.Material.Water
		if not material or not hasMaterial(arg, material) then
			return
		end
		busy[player] = now + Pose.SCOOP_TIME - 0.25
		remote:FireAllClients("act", player, "scoop", got, workspace:GetServerTimeNow(), arg)
		task.delay(Pose.SCOOP_FILL, function()
			if tool.Parent ~= character or tool:GetAttribute("Bucket") ~= "empty" then
				return
			end
			if api:Invoke("swap", player, ITEM.empty, ITEM[got]) then
				setKind(tool, got)
			end
		end)
	elseif action == "throw" then
		if (kind ~= "sand" and kind ~= "water") or arg.Magnitude < 0.5 then
			return
		end
		busy[player] = now + Pose.THROW_TIME - 0.25
		remote:FireAllClients("act", player, "throw", kind, workspace:GetServerTimeNow(), arg.Unit)
		task.delay(Pose.RELEASE, function()
			if tool.Parent ~= character or tool:GetAttribute("Bucket") ~= kind then
				return
			end
			if api:Invoke("swap", player, ITEM[kind], ITEM.empty) then
				setKind(tool, "empty")
				local farm = kind == "water" and ServerStorage:FindFirstChild("FarmApi")
				local spot = farm and landing(character, head.Position + arg.Unit * 1.2 - Vector3.new(0, 0.4, 0), arg.Unit)
				if spot then
					farm:Invoke("splash", spot)
				end
			end
		end)
	end
end)

local BARREL_CAP = 10
local BARREL_FLOOR, BARREL_TOP = 0.3, 3.3
local CUP = 0.25
local CUP_SORT = { cup_clean = "clean", cup_sea = "sea" }
local CUP_FULL = { clean = "cup_clean", sea = "cup_sea" }
local WATER_COLOR = { clean = Color3.fromRGB(104, 178, 204), sea = Color3.fromRGB(62, 118, 140) }
local barrelParams = RaycastParams.new()
barrelParams.FilterType = Enum.RaycastFilterType.Include

local function barrelWater(model)
	local body, water = model:FindFirstChild("barrel"), model:FindFirstChild("BarrelWater")
	if not (body and water) then
		return nil
	end
	local n = model:GetAttribute("Buckets") or 0
	local at = model:GetPivot() * CFrame.new(0, BARREL_FLOOR + (BARREL_TOP - BARREL_FLOOR) * n / BARREL_CAP, 0)
	local r = 1.2
	barrelParams.FilterDescendantsInstances = { body }
	for i = 0, 7 do
		local a = i * math.pi / 4
		local hit = workspace:Raycast(at.Position, at:VectorToWorldSpace(Vector3.new(math.cos(a), 0, math.sin(a))) * 2, barrelParams)
		if hit then
			r = math.min(r, (hit.Position - at.Position).Magnitude)
		end
	end
	water.Size = Vector3.new(0.06, r * 2 - 0.06, r * 2 - 0.06)
	water.CFrame = at * CFrame.Angles(0, 0, math.pi / 2)
	water.Color = WATER_COLOR[model:GetAttribute("Water") or "sea"]
	water.Transparency = n > 0 and 0 or 1
	return at.Position
end

local function sortOf(model)
	return (model:GetAttribute("Buckets") or 0) > 0 and (model:GetAttribute("Water") or "sea") or nil
end

local function setWater(model, n, sort)
	model:SetAttribute("Water", n > 0 and sort or nil)
	model:SetAttribute("Buckets", n)
	barrelWater(model)
end

local function cupSound(model, pour)
	local water = model:FindFirstChild("BarrelWater")
	local holder = Instance.new("Attachment")
	holder.WorldPosition = water and water.Position or model:GetPivot().Position + Vector3.new(0, 2, 0)
	holder.Parent = workspace.Terrain
	local s = Instance.new("Sound")
	s.SoundId = pour and "rbxassetid://70502069531604" or "rbxassetid://132465816704865"
	s.Volume = pour and 0.45 or 0.4
	s.PlaybackSpeed = pour and 1.25 or 1.3
	s.RollOffMinDistance = 5
	s.RollOffMaxDistance = 40
	s.Parent = holder
	s:Play()
	task.delay(3, holder.Destroy, holder)
end

local function useCup(player, model)
	local now = os.clock()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local head = character and character:FindFirstChild("Head")
	if (busy[player] or 0) > now or not head or not humanoid or humanoid.Health <= 0 or not model.Parent or (model:GetPivot().Position - head.Position).Magnitude > REACH then
		return
	end
	local held = character:GetAttribute("HeldItem")
	local n = model:GetAttribute("Buckets") or 0
	local sort = sortOf(model)
	local from, to, m, into
	if CUP_SORT[held] and (sort == nil or sort == CUP_SORT[held]) and n + CUP <= BARREL_CAP then
		from, to, m, into = held, "cup_empty", n + CUP, CUP_SORT[held]
	elseif held == "cup_empty" and sort and n >= CUP then
		from, to, m, into = held, CUP_FULL[sort], n - CUP, sort
	else
		return
	end
	busy[player] = now + 0.35
	if not api:Invoke("take", player, from, 1) then
		return
	end
	if not api:Invoke("give", player, to, 1) then
		api:Invoke("give", player, from, 1)
		return
	end
	setWater(model, m, into)
	cupSound(model, from ~= "cup_empty")
end

local function useBarrel(player, model)
	local now = os.clock()
	local tool, character = bucketOf(player)
	local head = character and character:FindFirstChild("Head")
	if (busy[player] or 0) > now or not head or not model.Parent or (model:GetPivot().Position - head.Position).Magnitude > REACH then
		return
	end
	local kind = tool:GetAttribute("Bucket")
	local n = model:GetAttribute("Buckets") or 0
	local sort = sortOf(model)
	local from, to, step, action, arg
	if kind == "water" and sort ~= "clean" and n + 1 <= BARREL_CAP then
		from, to, step, action = "water", "empty", 1, "throw"
		arg = (model:GetPivot().Position + Vector3.new(0, 1, 0) - head.Position).Unit
	elseif kind == "empty" and sort == "sea" and n >= 1 then
		from, to, step, action = "empty", "water", -1, "scoop"
		arg = barrelWater(model)
	else
		return
	end
	busy[player] = now + (action == "throw" and Pose.THROW_TIME or Pose.SCOOP_TIME) - 0.25
	remote:FireAllClients("act", player, action, "water", workspace:GetServerTimeNow(), arg, true)
	task.delay(action == "throw" and Pose.RELEASE or Pose.SCOOP_FILL, function()
		local m = (model:GetAttribute("Buckets") or 0) + step
		if tool.Parent ~= character or tool:GetAttribute("Bucket") ~= from or not model.Parent or m < 0 or m > BARREL_CAP or sortOf(model) == "clean" then
			return
		end
		if api:Invoke("swap", player, ITEM[from], ITEM[to]) then
			setKind(tool, to)
			setWater(model, m, "sea")
		end
	end)
end

local function setupBarrel(model)
	local body = model:GetAttribute("Deployable") == "WaterBarrel" and model:FindFirstChild("barrel")
	if not body or model:FindFirstChild("BarrelWater") then
		return
	end
	model:SetAttribute("BucketCap", BARREL_CAP)
	local water = Instance.new("Part")
	water.Name = "BarrelWater"
	water.Shape = Enum.PartType.Cylinder
	water.Material = Enum.Material.SmoothPlastic
	water.Color = Color3.fromRGB(62, 118, 140)
	water.Reflectance = 0.05
	water.Transparency = 1
	water.CastShadow = false
	water.Anchored = true
	water.CanCollide = false
	water.CanQuery = false
	water.CanTouch = false
	water.Parent = model
	barrelWater(model)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "WaterPrompt"
	prompt.ActionText = "Pour In"
	prompt.ObjectText = "Water Barrel"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 6
	prompt.RequiresLineOfSight = false
	prompt.Parent = body
	prompt.Triggered:Connect(function(player)
		if bucketOf(player) then
			useBarrel(player, model)
		else
			useCup(player, model)
		end
	end)
end

task.spawn(function()
	local deployables = workspace:WaitForChild("Deployables")
	for _, model in deployables:GetChildren() do
		setupBarrel(model)
	end
	deployables.ChildAdded:Connect(function(model)
		task.defer(setupBarrel, model)
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	busy[player] = nil
end)
