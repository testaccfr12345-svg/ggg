-- Metal boulders on this screen (UPDATE 286, bad ping): a pickaxe swing that hits one (ToolViewModelClient fires
-- ReplicatedStorage.BoulderLocalHit) shows the ore line at once and, on its last ore, hides the boulder. MiningServer
-- still decides everything (gives the ore, takes the boulder away); the same rules as there.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ORE_ID = "metal_ore"
local HITS = 6
local HIT_GAP = 0.7
local WAIT = 3 -- s a guess waits for the server
local PICKS = { PickaxeSwingAnim1 = true, MetalPickaxeSwingAnim1 = true }

local player = Players.LocalPlayer
local hitEvent = ReplicatedStorage:FindFirstChild("BoulderLocalHit")
if not hitEvent then
	hitEvent = Instance.new("BindableEvent")
	hitEvent.Name = "BoulderLocalHit"
	hitEvent.Parent = ReplicatedStorage
end

local pending = setmetatable({}, { __mode = "k" }) -- [boulder] = { os.clock() of each hit not yet seen in OreLeft }
local lastHit = 0

local function boulderOf(part)
	local template = workspace:FindFirstChild("Folder")
	local a = part.Parent
	while a and a ~= workspace do
		if a:IsA("Model") and a.Name:lower():sub(1, 13) == "metal boulder" then
			if template and a:IsDescendantOf(template) then
				return nil
			end
			return a
		end
		a = a.Parent
	end
	return nil
end

local function hide(boulder, on)
	for _, d in ipairs(boulder:GetDescendants()) do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = on and 1 or 0
		end
	end
end

local function watch(boulder)
	local list = {}
	pending[boulder] = list
	local last = boulder:GetAttribute("OreLeft") or HITS
	boulder:GetAttributeChangedSignal("OreLeft"):Connect(function()
		local now = boulder:GetAttribute("OreLeft") or HITS
		for _ = 1, last - now do
			table.remove(list, 1)
		end
		last = now
	end)
	boulder.AncestryChanged:Connect(function()
		if boulder:IsDescendantOf(workspace) then
			hide(boulder, false) -- (back after its respawn)
		end
	end)
	return list
end

hitEvent.Event:Connect(function(part, viewModel)
	if not PICKS[viewModel] or typeof(part) ~= "Instance" then
		return
	end
	local boulder = boulderOf(part)
	if not boulder then
		return
	end
	local now = os.clock()
	if now - lastHit < HIT_GAP then
		return
	end
	lastHit = now
	local list = pending[boulder] or watch(boulder)
	while list[1] and now - list[1] > WAIT do
		table.remove(list, 1)
	end
	local left = (boulder:GetAttribute("OreLeft") or HITS) - #list
	if left <= 0 or (shared.InvRoom and not shared.InvRoom(ORE_ID, 1)) then
		return
	end
	table.insert(list, now)
	local feed = player.PlayerGui:FindFirstChild("HorizonItemFeed")
	local predict = feed and feed:FindFirstChild("ItemFeedPredict")
	if predict then
		predict:Fire(ORE_ID, 1)
	end
	if left == 1 then
		hide(boulder, true)
		task.delay(WAIT, function()
			if boulder:IsDescendantOf(workspace) and (boulder:GetAttribute("OreLeft") or HITS) > 0 then
				hide(boulder, false)
			end
		end)
	end
end)
