local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local corpses = workspace:WaitForChild("AnimalCorpses")

local MIN_SIZE = 2.5
local STEP = 0.25
local STILL = 0.05
local MARGIN = 1.5
local SNUG = 0.95

local folder = Instance.new("Folder")
folder.Name = "CorpseBlocks"
folder.Parent = workspace

local records = {}

local hitboxModule = ReplicatedStorage:FindFirstChild("AnimalHitboxes")
local hitboxes = hitboxModule and require(hitboxModule) or {}
local refScaleModule = ReplicatedStorage:FindFirstChild("AnimalRefScales")
local refScales = refScaleModule and require(refScaleModule) or {}

local function markOf(corpse)
	local bone = corpse:FindFirstChildWhichIsA("Bone", true)
	return bone and bone.TransformedWorldCFrame.Position
end

local function capsulesOf(corpse)
	local species = corpse:GetAttribute("Species")
	local ok, data = pcall(function()
		return hitboxes[species]
	end)
	local bones = {}
	for _, d in ipairs(corpse:GetDescendants()) do
		if d:IsA("Bone") then
			bones[d.Name] = d
		end
	end
	local list = {}
	if ok and type(data) == "table" then
		local ref = refScales[species]
		local scale = (type(ref) == "number" and ref > 0) and corpse:GetScale() / ref or 1
		for _, c in ipairs(data) do
			local bone = bones[c[1]]
			if bone and type(c[8]) == "number" then
				local cf = bone.TransformedWorldCFrame
				table.insert(list, { cf * (Vector3.new(c[2], c[3], c[4]) * scale), cf * (Vector3.new(c[5], c[6], c[7]) * scale), c[8] * scale })
			end
		end
	end
	if #list == 0 then
		local size = corpse:GetExtentsSize()
		local flesh = math.clamp(math.min(size.X, size.Y, size.Z) * 0.45, 0.35, 3.5)
		for _, bone in pairs(bones) do
			local at = bone.TransformedWorldCFrame.Position
			table.insert(list, { at, at, flesh })
		end
	end
	return list
end

local function solid(shape, size, cf, parent)
	local part = Instance.new("Part")
	part.Shape = shape
	part.Anchored = true
	part.Transparency = 1
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Size = size
	part.CFrame = cf
	part.Parent = parent
end

local function build(capsules)
	local mid, count = Vector3.zero, 0
	for _, c in ipairs(capsules) do
		mid += c[1] + c[2]
		count += 2
	end
	mid /= count
	local xx, xz, zz = 0, 0, 0
	for _, c in ipairs(capsules) do
		for i = 1, 2 do
			local dx, dz = c[i].X - mid.X, c[i].Z - mid.Z
			xx += dx * dx
			xz += dx * dz
			zz += dz * dz
		end
	end
	local angle = 0.5 * math.atan2(2 * xz, xx - zz)
	local frame = CFrame.fromMatrix(mid, Vector3.new(math.cos(angle), 0, math.sin(angle)), Vector3.yAxis)
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, c in ipairs(capsules) do
		local r = Vector3.one * c[3]
		for i = 1, 2 do
			local q = frame:PointToObjectSpace(c[i])
			lo, hi = lo:Min(q - r), hi:Max(q + r)
		end
	end
	local size = hi - lo
	if math.max(size.X, size.Z) < MIN_SIZE then
		return nil
	end
	local group = Instance.new("Model")
	group.Name = "CorpseBlock"
	for _, c in ipairs(capsules) do
		local a, b, r = c[1], c[2], c[3] * SNUG
		local span = b - a
		local length = span.Magnitude
		if length < 0.05 then
			solid(Enum.PartType.Ball, Vector3.one * (r * 2), CFrame.new(a), group)
		else
			local dir = span / length
			local ref = math.abs(dir.Y) < 0.9 and Vector3.yAxis or Vector3.xAxis
			local up = (ref - dir * ref:Dot(dir)).Unit
			solid(Enum.PartType.Cylinder, Vector3.new(length + r, r * 2, r * 2), CFrame.fromMatrix((a + b) / 2, dir, up), group)
		end
	end
	group.Parent = folder
	return { group = group, frame = frame * CFrame.new((lo + hi) / 2), half = size / 2 }
end

local function inside(rec, position)
	local q = rec.frame:PointToObjectSpace(position)
	return math.abs(q.X) < rec.half.X + MARGIN and math.abs(q.Z) < rec.half.Z + MARGIN and math.abs(q.Y) < rec.half.Y + 3.5
end

local function drop(corpse)
	local rec = records[corpse]
	if rec then
		if rec.group then
			rec.group:Destroy()
		end
		records[corpse] = nil
	end
end

corpses.ChildRemoved:Connect(drop)

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < STEP then
		return
	end
	acc = 0
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	for _, corpse in ipairs(corpses:GetChildren()) do
		if corpse:IsA("Model") then
			if corpse:GetAttribute("Fading") then
				drop(corpse)
			else
				local rec = records[corpse]
				if not rec then
					rec = { still = 0 }
					records[corpse] = rec
				end
				if not rec.group and not rec.skip then
					local mark = markOf(corpse)
					if mark and rec.mark and (mark - rec.mark).Magnitude < STILL then
						rec.still += 1
					else
						rec.still = 0
					end
					rec.mark = mark
					if rec.still >= 4 then
						local capsules = capsulesOf(corpse)
						local made = #capsules >= 2 and build(capsules) or nil
						if made then
							rec.group, rec.frame, rec.half = made.group, made.frame, made.half
						else
							rec.skip = true
						end
					end
				end
				if rec.group and not rec.solid and root and not inside(rec, root.Position) then
					rec.solid = true
					for _, part in ipairs(rec.group:GetChildren()) do
						part.CanCollide = true
					end
				end
			end
		end
	end
	for corpse in pairs(records) do
		if not corpse.Parent then
			drop(corpse)
		end
	end
end)
