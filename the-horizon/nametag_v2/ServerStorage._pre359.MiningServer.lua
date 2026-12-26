local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local ORE_ID = "metal_ore"
local HITS = 6
local RESPAWN_TIME = 300
local HIT_GAP = 0.7
local PICKS = {
	PickaxeSwingAnim1 = { 1, 1 },
	MetalPickaxeSwingAnim1 = { 1, 2 },
}

local mineHit = ServerStorage:FindFirstChild("MineHit")
if not mineHit then
	mineHit = Instance.new("BindableEvent")
	mineHit.Name = "MineHit"
	mineHit.Parent = ServerStorage
end

local mined = Instance.new("Folder")
mined.Name = "MinedBoulders"
mined.Parent = ServerStorage

local lastHit = {}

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

mineHit.Event:Connect(function(player, part, viewModel)
	local pick = PICKS[viewModel]
	if not pick or typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
		return
	end
	if typeof(part) ~= "Instance" or not part:IsA("BasePart") or not part:IsDescendantOf(workspace) then
		return
	end
	local boulder = boulderOf(part)
	if not boulder then
		return
	end
	local now = os.clock()
	if lastHit[player] and now - lastHit[player] < HIT_GAP then
		return
	end
	lastHit[player] = now
	local left = boulder:GetAttribute("OreLeft") or HITS
	if left <= 0 then
		return
	end
	local api = ServerStorage:FindFirstChild("InventoryApi")
	local ok, given = pcall(function()
		return api:Invoke("give", player, ORE_ID, math.random(pick[1], pick[2]))
	end)
	if not (ok and given == true) then
		return
	end
	left -= 1
	boulder:SetAttribute("OreLeft", left)
	if left > 0 then
		return
	end
	local home = boulder.Parent
	boulder.Parent = mined
	task.delay(RESPAWN_TIME, function()
		if boulder.Parent == mined and home and home.Parent then
			boulder:SetAttribute("OreLeft", HITS)
			boulder.Parent = home
		end
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	lastHit[player] = nil
end)
