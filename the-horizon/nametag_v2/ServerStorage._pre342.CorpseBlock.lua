local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local corpses = workspace:WaitForChild("AnimalCorpses")

local MIN_SIZE = 2.5
local STEP = 0.25
local STILL = 0.05
local MARGIN = 1.5

local folder = Instance.new("Folder")
folder.Name = "CorpseBlocks"
folder.Parent = workspace

local records = {}

local function bonePoints(corpse)
	local points = {}
	for _, d in ipairs(corpse:GetDescendants()) do
		if d:IsA("Bone") then
			table.insert(points, d.TransformedWorldCFrame.Position)
		end
	end
	return points
end

local function build(points)
	local mid = Vector3.zero
	for _, p in ipairs(points) do
		mid += p
	end
	mid /= #points
	local xx, xz, zz = 0, 0, 0
	for _, p in ipairs(points) do
		local dx, dz = p.X - mid.X, p.Z - mid.Z
		xx += dx * dx
		xz += dx * dz
		zz += dz * dz
	end
	local angle = 0.5 * math.atan2(2 * xz, xx - zz)
	local frame = CFrame.fromMatrix(mid, Vector3.new(math.cos(angle), 0, math.sin(angle)), Vector3.yAxis)
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in ipairs(points) do
		local q = frame:PointToObjectSpace(p)
		lo, hi = lo:Min(q), hi:Max(q)
	end
	local size = hi - lo
	if math.max(size.X, size.Z) < MIN_SIZE then
		return nil
	end
	local pad = math.clamp(math.max(size.X, size.Z) * 0.1, 0.3, 1.2)
	local part = Instance.new("Part")
	part.Name = "CorpseBlock"
	part.Anchored = true
	part.Transparency = 1
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Size = Vector3.new(math.max(size.X * 0.9, 1), size.Y + pad * 2, math.max(size.Z * 0.9 + pad, 1))
	part.CFrame = frame * CFrame.new((lo + hi) / 2)
	part.Parent = folder
	return part
end

local function inside(part, position)
	local q = part.CFrame:PointToObjectSpace(position)
	local half = part.Size / 2
	return math.abs(q.X) < half.X + MARGIN and math.abs(q.Z) < half.Z + MARGIN and math.abs(q.Y) < half.Y + 3.5
end

local function drop(corpse)
	local rec = records[corpse]
	if rec then
		if rec.part then
			rec.part:Destroy()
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
				if not rec.part and not rec.skip then
					local points = bonePoints(corpse)
					local mark = points[1]
					if mark and rec.mark and (mark - rec.mark).Magnitude < STILL then
						rec.still += 1
					else
						rec.still = 0
					end
					rec.mark = mark
					if rec.still >= 4 then
						if #points >= 3 then
							rec.part = build(points)
						end
						rec.skip = rec.part == nil
					end
				end
				if rec.part and not rec.part.CanCollide and root and not inside(rec.part, root.Position) then
					rec.part.CanCollide = true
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
