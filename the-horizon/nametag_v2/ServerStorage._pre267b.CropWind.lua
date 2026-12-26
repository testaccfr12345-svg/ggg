local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local RANGE = 150
local NEAR = 60
local WIND = Vector3.new(1, 0, 0.35).Unit
local BEND = WIND:Cross(Vector3.yAxis)

local plants = {}
local count = 0

local function add(m, tries)
	if plants[m] or not m:IsDescendantOf(workspace) then
		return
	end
	local list = {}
	for _, b in ipairs(m:GetDescendants()) do
		if b:IsA("Bone") then
			local depth = 0
			local p = b.Parent
			while p and p:IsA("Bone") do
				depth += 1
				p = p.Parent
			end
			if depth > 0 then
				local cf = b.WorldCFrame
				table.insert(list, { bone = b, bend = cf:VectorToObjectSpace(BEND), side = cf:VectorToObjectSpace(WIND), amp = math.rad(math.min(depth, 3) * 1.3), ph = math.random() * 6.3 })
			end
		end
	end
	if #list == 0 then
		if (tries or 0) < 3 then
			task.delay(1, add, m, (tries or 0) + 1)
		end
		return
	end
	count += 1
	local pos = m:GetPivot().Position
	plants[m] = { pos = pos, bones = list, phase = pos.X * 0.07 + pos.Z * 0.05, slot = count % 2 }
end

CollectionService:GetInstanceAddedSignal("CropSway"):Connect(add)
CollectionService:GetInstanceRemovedSignal("CropSway"):Connect(function(m)
	plants[m] = nil
end)
for _, m in ipairs(CollectionService:GetTagged("CropSway")) do
	task.spawn(add, m)
end

local frame = 0
RunService.PreRender:Connect(function()
	local cam = workspace.CurrentCamera
	if not cam or next(plants) == nil then
		return
	end
	frame += 1
	local eye = cam.CFrame.Position
	local now = os.clock()
	local gust = 0.8 + 0.2 * math.sin(now * 0.37) + 0.15 * math.sin(now * 1.13)
	for _, pl in pairs(plants) do
		local d = (pl.pos - eye).Magnitude
		if d < RANGE then
			local _, seen = cam:WorldToViewportPoint(pl.pos)
			if (seen or d < 12) and (d < NEAR or frame % 2 == pl.slot) then
				local w = now * 1.7 + pl.phase
				local lean = (math.sin(w) * 0.7 + math.sin(w * 2.3 + 1.3) * 0.3 + 0.3) * gust
				for _, e in ipairs(pl.bones) do
					e.bone.Transform = CFrame.fromAxisAngle(e.bend, e.amp * lean) * CFrame.fromAxisAngle(e.side, e.amp * 0.3 * math.sin(now * 3.1 + e.ph))
				end
				pl.moving = true
			end
		elseif pl.moving then
			pl.moving = false
			for _, e in ipairs(pl.bones) do
				e.bone.Transform = CFrame.identity
			end
		end
	end
end)
