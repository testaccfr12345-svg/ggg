local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local WorldSound = require(ReplicatedStorage:WaitForChild("WorldSound"))
local SEAT_AT = CFrame.new(0, 1.46, 0.25)
local SEAT_SIZE = Vector3.new(1.6, 0.2, 1.4)
local REACH = 10

local function wire(model)
	if model:GetAttribute("Deployable") ~= "Chair" or model:FindFirstChild("ChairSeat") then
		return
	end
	local seat = Instance.new("Seat")
	seat.Name = "ChairSeat"
	seat.Size = SEAT_SIZE
	seat.CFrame = model:GetPivot() * SEAT_AT
	seat.Transparency = 1
	seat.Anchored = true
	seat.CanCollide = false
	seat.CanTouch = false
	seat.CanQuery = false
	seat.Parent = model
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SitPrompt"
	prompt.ActionText = "Sit"
	prompt.ObjectText = "Chair"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 6
	prompt.RequiresLineOfSight = false
	prompt.Parent = seat
	prompt.Triggered:Connect(function(player)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not (humanoid and root) or humanoid.Health <= 0 or humanoid.Sit or seat.Occupant
			or player:GetAttribute("Sleeping") or (root.Position - seat.Position).Magnitude > REACH then
			return
		end
		seat:Sit(humanoid)
	end)
	local sitter = nil
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occupant = seat.Occupant
		prompt.Enabled = occupant == nil
		if occupant then
			sitter = Players:GetPlayerFromCharacter(occupant.Parent)
			WorldSound.others(sitter, seat, "chair", 0.7, 1, 35)
		else
			WorldSound.others(sitter, seat, "chair", 0.55, 1.1, 35)
			sitter = nil
		end
	end)
end

local folder = Workspace:WaitForChild("Deployables")
for _, model in ipairs(folder:GetChildren()) do
	task.spawn(wire, model)
end
folder.ChildAdded:Connect(function(model)
	task.defer(wire, model)
end)