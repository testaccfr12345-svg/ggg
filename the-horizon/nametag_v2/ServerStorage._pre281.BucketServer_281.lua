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

Players.PlayerRemoving:Connect(function(player)
	busy[player] = nil
end)
