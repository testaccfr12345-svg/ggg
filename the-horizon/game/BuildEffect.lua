local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local buildings = Workspace:WaitForChild("Buildings")
local localPlayer = Players.LocalPlayer

local FRESH = 2.5
local PART_TIME = 0.5
local STAGE_GAP = 0.14
local MATCH = 0.6
local DROP_TIME = 0.25
local HOLD_MAX = 1.5

local STAGE = {
	Leg = 0,
	Post = 1,
	Mortar = 1,
	Beam = 1,
	Stone = 2,
	Plank = 2,
	StoneB = 3,
	PlankB = 3,
	Iron = 3,
	Eave = 3,
	EaveStone = 3,
	Steel = 1, -- (metal - 2026-12-05)
	Sheet = 2,
	Plate = 2,
	SheetB = 3,
	PlateB = 3,
	EaveMetal = 3,
}

local ghosts = Instance.new("Folder")
ghosts.Name = "BuildGhosts"
ghosts.Parent = Workspace.CurrentCamera

local function isFresh(inst)
	local t = inst:GetAttribute("PlacedAt")
	return typeof(t) == "number" and Workspace:GetServerTimeNow() - t < FRESH
end

local function roleOf(part)
	return string.match(part.Name, "__(.+)$") or part.Name
end

local function ownParts(model)
	local list = {}
	local function walk(inst)
		for _, c in inst:GetChildren() do
			if c:IsA("Model") and (c:GetAttribute("Fill") or c.Name == "Joint") and c ~= model then
				continue
			end
			if c:IsA("BasePart") and c.Transparency < 1 then
				table.insert(list, c)
			end
			walk(c)
		end
	end
	walk(model)
	return list
end

local function sideways(model)
	local id = model:GetAttribute("Piece") or ""
	return string.find(id, "Wall") or string.find(id, "Door") or string.find(id, "Window") or model:GetAttribute("Fill")
end

local function play(model, done)
	local parts = ownParts(model)
	if #parts == 0 then
		if done then
			done(model)
		end
		return
	end
	local pivot = model:GetPivot()
	local side = sideways(model)
	local live = {}
	local last = 0
	for i, part in parts do
		local stage = STAGE[roleOf(part)] or 2
		local delay = stage * STAGE_GAP + ((i * 0.618) % 1) * 0.06
		last = math.max(last, delay)
		local offset
		if stage <= 1 then
			offset = Vector3.new(0, stage == 0 and -2.5 or -1.6, 0)
		elseif stage == 2 then
			offset = side and pivot.LookVector * 1.4 or Vector3.new(0, 1.4, 0)
		else
			offset = Vector3.new(0, 1.1, 0)
		end
		local ghost = part:Clone()
		ghost:ClearAllChildren()
		-- (UPDATE 150, user video 09_24_47: "white color when i build") the merged pieces wear their wood / stone as a
		-- SurfaceAppearance (their Color is white) - clearing the copy's children left it plain white while it flew in
		local look = part:FindFirstChildOfClass("SurfaceAppearance")
		if look then
			look:Clone().Parent = ghost
		end
		ghost.Anchored = true
		ghost.CanCollide = false
		ghost.CanQuery = false
		ghost.CanTouch = false
		local target = part.CFrame
		local size = part.Size
		local alpha = part.Transparency
		-- (2026-12-04, user: a piece placed on a sailing raft "moves alone then ... gets back on the boat") the fly-in is
		-- worked out from the part itself every frame (rel = where it starts, seen from the part) - on a raft that sails
		-- the parts fly in onto it as it moves; it was a tween to the spot the part stood on when placed, left behind
		-- in the water while the raft sailed on, the real piece showing on the raft at the end
		local rel = target:ToObjectSpace((target + offset) * CFrame.Angles(math.rad(3 - (i % 3) * 3), 0, math.rad((i % 2) * 4 - 2)))
		ghost.CFrame = target * rel
		ghost.Size = size * 0.92
		ghost.Transparency = 1
		if ghosts.Parent ~= Workspace.CurrentCamera then
			ghosts.Parent = Workspace.CurrentCamera -- (2026-12-05, scan: the camera can be replaced)
		end
		ghost.Parent = ghosts
		part.LocalTransparencyModifier = 1
		local info = TweenInfo.new(PART_TIME, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, delay)
		TweenService:Create(ghost, info, { Size = size }):Play()
		TweenService:Create(ghost, TweenInfo.new(PART_TIME * 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delay), { Transparency = alpha }):Play()
		table.insert(live, { part = part, ghost = ghost, rel = rel, t0 = os.clock() + delay, parent = part.Parent, name = part.Name, size = size })
	end
	local follow = RunService.PreRender:Connect(function()
		local now = os.clock()
		for _, l in live do
			-- (2026-12-06, user video 09_43_12 + play test log: "the building animation glitching") on a sailing raft a piece
			-- built next to one still flying in makes the server swap that one's parts for fresh copies (same name, same
			-- place - BoatServer sail edit close); the old part, gone, stood still in the water and its ghost slid back off
			-- the raft at the raft's speed. Gone: follow the copy that took its place (and keep it hidden till the end)
			if not l.part.Parent and l.parent and l.parent.Parent then
				-- (a platform's edge is re-sized as the next one goes up beside it: same name, nearest - not same size)
				local best, bestD = nil, 6
				for _, c in l.parent:GetChildren() do
					if c:IsA("BasePart") and c.Name == l.name then
						local d = (c.Position - l.part.Position).Magnitude
						if d < bestD then
							best, bestD = c, d
						end
					end
				end
				if best then
					l.part = best
					best.LocalTransparencyModifier = 1
				end
			end
			local a = math.clamp((now - l.t0) / PART_TIME, 0, 1)
			local e = TweenService:GetValue(a, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			l.ghost.CFrame = l.part.CFrame * l.rel:Lerp(CFrame.identity, e)
		end
	end)
	local dropped = model:GetAttributeChangedSignal("Dropped"):Connect(function()
		for _, l in live do
			TweenService:Create(l.ghost, TweenInfo.new(DROP_TIME), { Transparency = 1 }):Play()
		end
	end)
	local function finish()
		follow:Disconnect()
		dropped:Disconnect()
		for _, l in live do
			if l.part.Parent then
				l.part.LocalTransparencyModifier = 0
			end
			l.ghost:Destroy()
		end
		table.clear(live)
		if done then
			done(model)
		end
	end
	local gone = model.AncestryChanged:Connect(function(_, parent)
		if not parent then
			finish()
		end
	end)
	task.delay(last + PART_TIME + 0.05, function()
		gone:Disconnect()
		finish()
	end)
end

local predictions = {}

local function release(pred)
	local p = predictions[pred]
	predictions[pred] = nil
	if p and p.parts then
		for _, part in p.parts do
			part.LocalTransparencyModifier = 0
		end
	end
	if p and p.real and pred.Parent then
		pred:Destroy()
	end
end

local function settle(pred)
	local p = predictions[pred]
	if p then
		p.done = true
		if p.real then
			release(pred)
		end
	end
end

local function claim(model)
	if not next(predictions) or model:GetAttribute("Owner") ~= localPlayer.UserId then
		return false
	end
	local id, cf = model:GetAttribute("Piece"), model:GetAttribute("CF")
	if typeof(cf) ~= "CFrame" then
		return false
	end
	local best, bestP = nil, nil
	for pred, p in predictions do
		local at = pred:GetAttribute("CF")
		if not p.real and pred.Parent and not pred:GetAttribute("Dropped") and pred:GetAttribute("Piece") == id
			and typeof(at) == "CFrame" and (at.Position - cf.Position).Magnitude < MATCH and (not bestP or p.at < bestP.at) then
			best, bestP = pred, p
		end
	end
	if not best then
		return false
	end
	best:SetAttribute("Matched", true)
	bestP.real = model
	if bestP.done then
		release(best)
		return true
	end
	task.defer(function()
		if predictions[best] == bestP then
			bestP.parts = ownParts(model)
			for _, part in bestP.parts do
				part.LocalTransparencyModifier = 1
			end
		end
	end)
	task.delay(HOLD_MAX, release, best)
	return true
end

local function consider(inst)
	if not inst:IsA("Model") then
		return
	end
	if inst.Parent == buildings and claim(inst) then
		return
	end
	if not isFresh(inst) then
		return
	end
	if inst.Parent == buildings or inst:GetAttribute("Fill") or inst.Name == "Joint" then
		task.defer(play, inst)
	end
end

buildings.DescendantAdded:Connect(consider)

task.spawn(function()
	local folder = Workspace:WaitForChild("BuildGhost"):WaitForChild("Predicted")
	folder.ChildAdded:Connect(function(model)
		if model:IsA("Model") then
			predictions[model] = { at = os.clock() }
			task.defer(play, model, settle)
		end
	end)
	folder.ChildRemoved:Connect(release)
end)

-- (2026-12-02: an upgraded piece's wood - BuildingServer keeps it a moment in Workspace.BuildingsFading - fades out while
-- the stone builds in over it, so there's no gap between them)
local FADE_DELAY, FADE_TIME = 0.25, 0.5
local function fadeOld(model)
	for _, x in model:GetDescendants() do
		if (x:IsA("BasePart") or x:IsA("Decal")) and x.Transparency < 1 then
			local info = TweenInfo.new(FADE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, FADE_DELAY)
			TweenService:Create(x, info, { Transparency = 1 }):Play()
		end
	end
end
task.spawn(function()
	local fading = Workspace:WaitForChild("BuildingsFading")
	fading.ChildAdded:Connect(function(model)
		if model:IsA("Model") then
			fadeOld(model)
		end
	end)
end)
