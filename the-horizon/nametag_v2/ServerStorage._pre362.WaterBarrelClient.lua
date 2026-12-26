-- Water barrel prompt on this screen (UPDATE 281): what E does depends on the bucket in hand - a bucket of seawater
-- "Pour In", an empty bucket "Fill Bucket" (BucketServer checks it and does it, with the bucket's own throw / scoop);
-- the line below shows how many buckets are in it. Hidden without a bucket that can be used.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local RANGE = 6
local player = Players.LocalPlayer
local barrels = {}

local function add(model)
	if model:GetAttribute("Deployable") == "WaterBarrel" then
		barrels[model] = true
	end
end

task.spawn(function()
	local deployables = Workspace:WaitForChild("Deployables")
	for _, model in deployables:GetChildren() do
		add(model)
	end
	deployables.ChildAdded:Connect(add)
	deployables.ChildRemoved:Connect(function(model)
		barrels[model] = nil
	end)
end)

local wait = 0
RunService.Heartbeat:Connect(function(dt)
	wait -= dt
	if wait > 0 then
		return
	end
	wait = 0.15
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local kind = tool and (shared.BucketKind and shared.BucketKind(tool) or tool:GetAttribute("Bucket"))
	for model in barrels do
		local prompt = model:FindFirstChild("WaterPrompt", true)
		if prompt then
			local n = shared.BarrelCount and shared.BarrelCount(model) or model:GetAttribute("Buckets") or 0
			local cap = model:GetAttribute("BucketCap") or 10
			local text = kind == "water" and n < cap and "Pour In" or kind == "empty" and n > 0 and "Fill Bucket" or nil
			local range = text and RANGE or 0
			if prompt.MaxActivationDistance ~= range then
				prompt.MaxActivationDistance = range
			end
			if text and prompt.ActionText ~= text then
				prompt.ActionText = text
			end
			local sub = n .. " / " .. cap .. " buckets"
			if prompt:GetAttribute("Sub") ~= sub then
				prompt:SetAttribute("Sub", sub)
			end
		end
	end
end)
