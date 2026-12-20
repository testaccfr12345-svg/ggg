local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local TAG = "WindSway"
local NEAR = 45
local FAR = 110
local FADE = 25
local MAX_ON = 40
local SCAN = 0.5
local AMP = { 0.035, 0.09, 0.12, 0.15 }

local plants = {}
local on = {}
local frame = 0

local function windDir()
	local w = workspace.GlobalWind * Vector3.new(1, 0, 1)
	if w.Magnitude < 0.01 then
		return Vector3.new(1, 0, 0.35).Unit
	end
	return w.Unit
end

local function bounds(rec)
	local ok, cf, size = pcall(function()
		if rec.model:IsA("Model") then
			return rec.model:GetBoundingBox()
		end
		return rec.model.CFrame, rec.model.Size
	end)
	if ok and size.Magnitude > 0 then
		rec.mid, rec.r = cf.Position, size.Magnitude * 0.5
	else
		rec.mid, rec.r = rec.pos, 4
	end
end

local function build(rec)
	local rng = Random.new(math.floor(rec.pos.X * 7 + rec.pos.Z * 13))
	local wind = windDir()
	local bend = Vector3.yAxis:Cross(wind).Unit
	local scale = rec.model:GetAttribute("WindAmp") or 1
	local stiff = false
	for _, p in ipairs(rec.model:GetDescendants()) do
		if p:IsA("BasePart") and not p:FindFirstChildWhichIsA("Bone") then
			stiff = true
			break
		end
	end
	rec.bones = {}
	for _, b in ipairs(rec.model:GetDescendants()) do
		if b:IsA("Bone") then
			local depth, p = 0, b.Parent
			while p and p:IsA("Bone") do
				depth += 1
				p = p.Parent
			end
			if depth > 0 or not stiff then
				local cf = b.WorldCFrame
				table.insert(rec.bones, {
					bone = b,
					bend = cf:VectorToObjectSpace(bend),
					side = cf:VectorToObjectSpace(wind),
					amp = AMP[math.min(depth + 1, #AMP)] * scale,
					phase = rng:NextNumber(0, 6.28),
					speed = rng:NextNumber(0.85, 1.15),
				})
			end
		end
	end
	rec.wave = rec.pos:Dot(wind) * 0.06
	bounds(rec)
end

local function still(rec)
	if rec.bones then
		for _, s in ipairs(rec.bones) do
			if s.bone.Parent then
				s.bone.Transform = CFrame.identity
			end
		end
	end
end

local function add(model)
	if plants[model] or not (model:IsA("Model") or model:IsA("BasePart")) then
		return
	end
	local rec = { model = model, pos = model:GetPivot().Position, slot = math.random(0, 3) }
	bounds(rec)
	rec.watch = model.DescendantAdded:Connect(function(d)
		if rec.bones and (d:IsA("Bone") or d:IsA("BasePart")) then
			still(rec)
			rec.bones = nil
		end
	end)
	plants[model] = rec
end

local function remove(model)
	local rec = plants[model]
	if rec then
		rec.watch:Disconnect()
		plants[model] = nil
		on[model] = nil
	end
end

for _, m in ipairs(CollectionService:GetTagged(TAG)) do
	add(m)
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)

task.spawn(function()
	while true do
		local camera = workspace.CurrentCamera
		if camera then
			local cp = camera.CFrame.Position
			local list = {}
			for model, rec in pairs(plants) do
				local d = (rec.pos - cp).Magnitude
				if d < FAR then
					table.insert(list, { rec = rec, d = d })
				end
			end
			table.sort(list, function(a, b)
				return a.d < b.d
			end)
			local want = {}
			for i = 1, math.min(#list, MAX_ON) do
				local rec = list[i].rec
				rec.near = list[i].d < NEAR
				want[rec.model] = rec
			end
			for model, rec in pairs(on) do
				if not want[model] then
					still(rec)
				end
			end
			on = want
		end
		task.wait(SCAN)
	end
end)

RunService.PreRender:Connect(function()
	frame += 1
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local t = os.clock()
	local gustBase = math.noise(t * 0.12, 3.7)
	local cp = camera.CFrame.Position
	local view = camera.ViewportSize
	local lens = view.Y * 0.5 / math.tan(math.rad(camera.FieldOfView) * 0.5)
	for model, rec in pairs(on) do
		if (frame + rec.slot) % (rec.near and 2 or 4) == 0 then
			local v = camera:WorldToViewportPoint(rec.mid)
			local m = rec.r * lens / math.max(v.Z, 1)
			if (v.Z > -rec.r and v.X > -m and v.Y > -m and v.X < view.X + m and v.Y < view.Y + m) or (rec.mid - cp).Magnitude < rec.r + 12 then
				if not rec.bones or #rec.bones == 0 then
					build(rec)
				end
				local fade = math.clamp((FAR - (rec.pos - cp).Magnitude) / FADE, 0, 1)
				local gust = 0.55 + 0.45 * math.noise(t * 0.25 - rec.wave, 1.3) + 0.25 * gustBase
				for _, s in ipairs(rec.bones) do
					local a = fade * s.amp * (0.35 + gust * math.sin(t * 2.4 * s.speed + s.phase - rec.wave))
					local f = fade * s.amp * 0.3 * math.sin(t * 6.5 * s.speed + s.phase * 2)
					local r = (s.bend * a + s.side * f) * 0.5
					s.bone.Transform = CFrame.new(0, 0, 0, r.X, r.Y, r.Z, 1)
				end
			end
		end
	end
end)