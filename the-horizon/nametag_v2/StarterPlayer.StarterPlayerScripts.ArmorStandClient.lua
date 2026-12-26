local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local Shared = require(ReplicatedStorage:WaitForChild("Deployables"):WaitForChild("Shared"))
local deployables = Workspace:WaitForChild("Deployables")
local Items = require(ReplicatedStorage:WaitForChild("Inventory"):WaitForChild("Items")).ITEMS

local POSE_TIME = 0.45
local stands = {}

local function rotOf(model, key)
	local pose = Shared.ArmorPoses[model:GetAttribute("Pose") or 1] or Shared.ArmorPoses[1]
	local a = pose[2][key]
	if not a then
		return CFrame.identity
	end
	return CFrame.Angles(math.rad(a[1]), math.rad(a[2]), math.rad(a[3]))
end

local function apply(s, alpha)
	local torso = s.torso
	if not torso.Parent or not torso.Anchored then
		return
	end
	for key, j in pairs(Shared.ArmorJoints) do
		local rot = s.from[key]:Lerp(s.to[key], alpha)
		s.now[key] = rot
		local frame = torso.CFrame * CFrame.new(j.at) * rot
		for _, e in s.parts[key] do
			e.part.CFrame = frame * e.off
		end
	end
end

local function add(model)
	if stands[model] or model:GetAttribute("Deployable") ~= "ArmorStand" or model:GetAttribute("Raft") then
		return
	end
	local torso = model:WaitForChild("Torso", 10)
	if not torso or model.Parent ~= deployables then
		return
	end
	local s = { torso = torso, parts = {}, from = {}, to = {}, now = {}, t = 1 }
	for key, j in pairs(Shared.ArmorJoints) do
		local frame = torso.CFrame * CFrame.new(j.at)
		s.parts[key] = {}
		for _, name in j.parts do
			local p = model:WaitForChild(name, 10)
			if not p then
				return
			end
			table.insert(s.parts[key], { part = p, off = frame:ToObjectSpace(p.CFrame) })
		end
		s.to[key] = rotOf(model, key)
		s.from[key] = s.to[key]
	end
	if model.Parent ~= deployables then
		return
	end
	stands[model] = s
	apply(s, 1)
	model:GetAttributeChangedSignal("Pose"):Connect(function()
		for key in pairs(Shared.ArmorJoints) do
			s.from[key] = s.now[key] or s.to[key]
			s.to[key] = rotOf(model, key)
		end
		s.t = 0
	end)
end

for _, model in deployables:GetChildren() do
	task.spawn(add, model)
end
deployables.ChildAdded:Connect(function(model)
	task.defer(add, model)
end)
deployables.ChildRemoved:Connect(function(model)
	stands[model] = nil
end)

RunService.Heartbeat:Connect(function(dt)
	for _, s in stands do
		if s.t < 1 then
			s.t = math.min(1, s.t + dt / POSE_TIME)
			apply(s, TweenService:GetValue(s.t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut))
		end
	end
end)

local SHORT = { Helmet = "Helmet", Chest = "Chestplate", Gloves = "Gloves", Legs = "Leggings", Boots = "Boots" }
local remote = ReplicatedStorage:WaitForChild("Inventory"):WaitForChild("Remote")
local outline = Instance.new("Highlight")
outline.Name = "StandAim"
outline.FillTransparency = 1
outline.OutlineColor = Color3.fromRGB(255, 255, 255)
outline.OutlineTransparency = 0
outline.DepthMode = Enum.HighlightDepthMode.Occluded
local aimed = nil

local function rayHit(part, origin, dir)
	local cf, half = part.CFrame, part.Size / 2
	local o = cf:PointToObjectSpace(origin)
	local d = cf:VectorToObjectSpace(dir)
	local tmin, tmax = 0, math.huge
	for _, axis in { "X", "Y", "Z" } do
		local oa, da, h = o[axis], d[axis], half[axis]
		if math.abs(da) < 1e-6 then
			if oa < -h or oa > h then
				return nil
			end
		else
			local t1, t2 = (-h - oa) / da, (h - oa) / da
			if t1 > t2 then
				t1, t2 = t2, t1
			end
			tmin, tmax = math.max(tmin, t1), math.min(tmax, t2)
			if tmin > tmax then
				return nil
			end
		end
	end
	return tmin
end

RunService.Heartbeat:Connect(function()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local camera = Workspace.CurrentCamera
	local id = character and character:GetAttribute("HeldItem")
	local wear = id and Items[id] and Items[id].Wear
	local best, bestModel, bestT = nil, nil, 30
	if root and camera and not wear then
		local ray = camera:ViewportPointToRay(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
		for model in stands do
			local folder = model:FindFirstChild("Armor")
			if folder and (model:GetPivot().Position - root.Position).Magnitude < 10 then
				for _, set in folder:GetChildren() do
					for _, part in set:GetDescendants() do
						if part:IsA("BasePart") then
							local t = rayHit(part, ray.Origin, ray.Direction)
							if t and t < bestT then
								best, bestModel, bestT = set, model, t
							end
						end
					end
				end
			end
		end
	end
	if best ~= (aimed and aimed.set) then
		aimed = best and { model = bestModel, set = best } or nil
		outline.Adornee = best
		outline.Parent = best
	end
	for model, s in stands do
		local prompt = s.torso:FindFirstChild("ArmorPrompt")
		if prompt then
			if not s.hooked then
				s.hooked = true
				prompt.Triggered:Connect(function()
					local item = aimed and aimed.model == model and Items[aimed.set.Name]
					remote:FireServer("stand", model, item and item.Wear or nil)
				end)
			end
			local count, taken = 0, false
			for x in string.gmatch(model:GetAttribute("Worn") or "", "[^,]+") do
				count += 1
				taken = taken or (wear ~= nil and Items[x] ~= nil and Items[x].Wear == wear)
			end
			local text, sub
			local item = aimed and aimed.model == model and Items[aimed.set.Name]
			if wear then
				text, sub = taken and "Swap Armor" or "Put On Stand", Items[id].Name
			elseif item then
				text, sub = "Take " .. (SHORT[item.Wear] or item.Name), item.Name
			elseif count > 0 then
				text, sub = "Take All", count == 1 and "1 piece" or count .. " pieces"
			end
			local range = text and (not shared.PromptAimed or shared.PromptAimed(model)) and 8 or 0
			if prompt.MaxActivationDistance ~= range then
				prompt.MaxActivationDistance = range
			end
			if text and prompt.ActionText ~= text then
				prompt.ActionText = text
			end
			if sub and prompt:GetAttribute("Sub") ~= sub then
				prompt:SetAttribute("Sub", sub)
			end
		end
	end
end)
