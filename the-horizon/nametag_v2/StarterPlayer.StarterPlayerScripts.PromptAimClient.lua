local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LOOK_RANGE = 24
local WIDE = 0.35
local STEP = 0.05
local TIGHT = 0.75
local SKIP = { ArmorPrompt = true, WaterPrompt = true }

local player = Players.LocalPlayer
local folder = workspace:WaitForChild("Deployables")
local templates = ReplicatedStorage:WaitForChild("Deployables"):WaitForChild("Templates")
local prompts = {}
local states = setmetatable({}, { __mode = "k" })
local tightKind = {}
local skip = {}
local stale = true
local aimed = nil
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

for _, template in ipairs(templates:GetChildren()) do
	local box = template:FindFirstChild("Collider")
	local total, query = 0, 0
	for _, d in ipairs(template:GetDescendants()) do
		if d:IsA("BasePart") and d ~= box and d.Transparency < 1 then
			total += 1
			if d.CanQuery then
				query += 1
			end
		end
	end
	tightKind[template.Name] = box ~= nil and query >= 1 and query >= total * TIGHT
end

local function ownerOf(instance)
	local a = instance
	while a and a.Parent ~= folder do
		a = a.Parent
	end
	return a
end

local function track(prompt)
	if not prompt:IsA("ProximityPrompt") or SKIP[prompt.Name] or prompts[prompt] then
		return
	end
	local owner = ownerOf(prompt)
	if not owner then
		return
	end
	local s = states[prompt]
	if not s then
		s = { base = prompt.MaxActivationDistance }
		states[prompt] = s
		prompt:GetPropertyChangedSignal("MaxActivationDistance"):Connect(function()
			if prompt.MaxActivationDistance ~= s.wrote then
				s.base = prompt.MaxActivationDistance
			end
		end)
	end
	s.owner = owner
	prompts[prompt] = s
end

local function rebuild()
	stale = false
	table.clear(skip)
	for _, model in ipairs(folder:GetChildren()) do
		local box = tightKind[model:GetAttribute("Deployable") or ""] and model:FindFirstChild("Collider")
		if box then
			table.insert(skip, box)
		end
	end
	local filter = table.clone(skip)
	table.insert(filter, player.Character)
	params.FilterDescendantsInstances = filter
end

local function look()
	local camera = workspace.CurrentCamera
	if not camera then
		return nil
	end
	local ray = camera:ViewportPointToRay(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
	local hit = workspace:Raycast(ray.Origin, ray.Direction * LOOK_RANGE, params)
	if hit and hit.Instance:IsDescendantOf(folder) then
		return ownerOf(hit.Instance)
	end
	local wide = workspace:Spherecast(ray.Origin, WIDE, ray.Direction * LOOK_RANGE, params)
	if wide and wide.Instance:IsDescendantOf(folder) and (not hit or wide.Distance <= hit.Distance + 1) then
		return ownerOf(wide.Instance)
	end
	return nil
end

shared.AimSkip = function()
	return skip
end
shared.PromptAimed = function(model)
	return aimed == model
end

for _, d in ipairs(folder:GetDescendants()) do
	track(d)
end
folder.DescendantAdded:Connect(function(d)
	stale = true
	track(d)
end)
folder.DescendantRemoving:Connect(function(d)
	stale = true
	prompts[d] = nil
end)
player.CharacterAdded:Connect(function()
	stale = true
end)

local wait = 0
RunService.Heartbeat:Connect(function(dt)
	wait -= dt
	if wait > 0 then
		return
	end
	wait = STEP
	if stale then
		rebuild()
	end
	aimed = look()
	for prompt, s in pairs(prompts) do
		local want = s.owner == aimed and s.base or 0
		if prompt.MaxActivationDistance ~= want then
			s.wrote = want
			prompt.MaxActivationDistance = want
		end
	end
end)
