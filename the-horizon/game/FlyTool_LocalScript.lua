local userinput = game:GetService("UserInputService")
local tool = script.Parent
local player = game.Players.LocalPlayer
local cam = workspace.CurrentCamera
local equipped = false

local speed = 7 -- This is the default

local controls = nil
task.spawn(function()
	pcall(function()
		controls = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
	end)
end)

function getNextMovement()
	local nextMove = Vector3.new(0,0,0)
	if userinput:IsKeyDown("W") then
		nextMove = nextMove + Vector3.new(0,0,-1)
	end
	if userinput:IsKeyDown("S") then
		nextMove = nextMove + Vector3.new(0,0,1)
	end
	if userinput:IsKeyDown("A") then
		nextMove = nextMove + Vector3.new(-1,0,0)
	end
	if userinput:IsKeyDown("D") then
		nextMove = nextMove + Vector3.new(1,0,0)
	end
	
	if userinput:IsKeyDown("Space") then
		nextMove = nextMove + Vector3.new(0,1,0)
	elseif userinput:IsKeyDown("LeftControl") then
		nextMove = nextMove + Vector3.new(0,-1,0)
	end
	if nextMove.X == 0 and nextMove.Z == 0 and controls then
		local ok, mv = pcall(function()
			return controls:GetMoveVector()
		end)
		if ok and mv then
			nextMove = nextMove + Vector3.new(mv.X, 0, mv.Z)
		end
	end
	local human = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if nextMove.Y == 0 and human then
		if human.Jump then
			nextMove = nextMove + Vector3.new(0,1,0)
			human.Jump = false
		elseif player:GetAttribute("Crouching") == true then
			nextMove = nextMove + Vector3.new(0,-1,0)
		end
	end
	return CFrame.new(nextMove*speed)
	
end

tool.Equipped:Connect(function()
	local human = player.Character.Humanoid
	local rootpart = player.Character.HumanoidRootPart
	human.PlatformStand = true
	rootpart.Anchored = true
	selected = true
	while selected do
		wait()
		local look = (cam.Focus.Position - cam.CFrame.Position).Unit
		local pos = rootpart.Position
		local nextMove = getNextMovement()
		rootpart.CFrame = CFrame.new(pos,pos+look) * nextMove
	end
end)

tool.Unequipped:Connect(function()
	selected = false
	player.Character.Humanoid.PlatformStand = false
	player.Character.HumanoidRootPart.Anchored = false
end)



