-- Water barrel prompt on this screen (UPDATE 281): what E does depends on the bucket in hand - a bucket of seawater
-- "Pour In", an empty bucket "Fill Bucket" (BucketServer checks it and does it, with the bucket's own throw / scoop);
-- the line below shows how many buckets are in it. Hidden without a bucket that can be used.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local RANGE = 6
local CUP = 0.25
local CUP_SORT = { cup_clean = "clean", cup_sea = "sea" }
local SORT_NAME = { clean = "Clean water", sea = "Seawater" }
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
	local held = character and character:GetAttribute("HeldItem")
	for model in barrels do
		local prompt = model:FindFirstChild("WaterPrompt", true)
		if prompt then
			local n = shared.BarrelCount and shared.BarrelCount(model) or model:GetAttribute("Buckets") or 0
			local cap = model:GetAttribute("BucketCap") or 10
			local sort = n > 0 and (model:GetAttribute("Water") or "sea") or nil
			local text
			if kind == "water" then
				text = sort == "clean" and "Clean Water Inside" or n + 1 <= cap and "Pour In" or nil
			elseif kind == "empty" then
				text = sort == "sea" and n >= 1 and "Fill Bucket" or nil
			elseif CUP_SORT[held] then
				text = sort and sort ~= CUP_SORT[held] and (sort == "clean" and "Clean Water Inside" or "Seawater Inside") or n + CUP <= cap and "Pour In" or nil
			elseif held == "cup_empty" then
				text = n >= CUP and "Fill Cup" or nil
			end
			local range = text and (not shared.PromptAimed or shared.PromptAimed(model)) and RANGE or 0
			if prompt.MaxActivationDistance ~= range then
				prompt.MaxActivationDistance = range
			end
			if text and prompt.ActionText ~= text then
				prompt.ActionText = text
			end
			local sub = (sort and SORT_NAME[sort] .. ": " or "") .. string.format("%g", n) .. " / " .. cap .. " buckets"
			if prompt:GetAttribute("Sub") ~= sub then
				prompt:SetAttribute("Sub", sub)
			end
		end
	end
end)

game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt, who)
	if who ~= player or prompt.Name ~= "WaterPrompt" then
		return
	end
	local character = player.Character
	local held = character and character:GetAttribute("HeldItem")
	if not character or character:FindFirstChildOfClass("Tool") or not (CUP_SORT[held] or held == "cup_empty") then
		return
	end
	local pour = prompt.ActionText == "Pour In"
	if not pour and prompt.ActionText ~= "Fill Cup" then
		return
	end
	local model = prompt:FindFirstAncestorWhichIsA("Model")
	local water = model and model:FindFirstChild("BarrelWater")
	local at = water and water.Position or prompt.Parent.Position
	local sounds = require(game:GetService("ReplicatedStorage"):WaitForChild("WorldSound"))
	sounds.play(at, sounds.IDS[pour and "pour" or "scoop"], pour and 0.45 or 0.4, pour and 1.25 or 1.3, 40)
end)
