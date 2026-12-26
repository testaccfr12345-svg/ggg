local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldSound = require(ReplicatedStorage:WaitForChild("WorldSound"))
local RANGE = 150
local GAP = { 18, 45 }
local rng = Random.new()
local nextCall = setmetatable({}, { __mode = "k" })

while true do
	task.wait(2)
	local camera = workspace.CurrentCamera
	local now = os.clock()
	for _, model in ipairs(CollectionService:GetTagged("Orca")) do
		local body = model:FindFirstChildWhichIsA("MeshPart")
		if body and camera and (body.Position - camera.CFrame.Position).Magnitude < RANGE then
			if not nextCall[model] then
				nextCall[model] = now + rng:NextNumber(3, GAP[2])
			elseif now >= nextCall[model] then
				nextCall[model] = now + rng:NextNumber(GAP[1], GAP[2])
				WorldSound.play(body, WorldSound.IDS.orca, 1, 1.25, RANGE)
			end
		end
	end
end