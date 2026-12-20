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

local textClock = 0
RunService.Heartbeat:Connect(function(dt)
	textClock += dt
	if textClock < 0.15 then
		return
	end
	textClock = 0
	local character = Players.LocalPlayer.Character
	local id = character and character:GetAttribute("HeldItem")
	local wear = id and Items[id] and Items[id].Wear
	local empty = character and not id and not character:FindFirstChildOfClass("Tool")
	for model, s in stands do
		local prompt = s.torso:FindFirstChildWhichIsA("ProximityPrompt")
		if prompt then
			local count, taken = 0, false
			for x in string.gmatch(model:GetAttribute("Worn") or "", "[^,]+") do
				count += 1
				taken = taken or (wear ~= nil and Items[x] ~= nil and Items[x].Wear == wear)
			end
			local text, sub
			if wear then
				text, sub = taken and "Swap Armor" or "Put On Stand", Items[id].Name
			elseif count > 0 and empty then
				text, sub = "Take Armor", count == 1 and "1 piece" or count .. " pieces"
			else
				local i = model:GetAttribute("Pose") or 1
				local pose = Shared.ArmorPoses[i] or Shared.ArmorPoses[1]
				text, sub = "Change Pose", pose[1] .. " (" .. i .. "/" .. #Shared.ArmorPoses .. ")"
			end
			if prompt.ActionText ~= text then
				prompt.ActionText = text
			end
			if prompt:GetAttribute("Sub") ~= sub then
				prompt:SetAttribute("Sub", sub)
			end
		end
	end
end)
