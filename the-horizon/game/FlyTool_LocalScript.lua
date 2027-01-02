local userinput = game:GetService("UserInputService")
local tool = script.Parent
local player = game.Players.LocalPlayer
local cam = workspace.CurrentCamera
local equipped = false

local speed = 7 -- This is the default

local controls = nil
task.spawn(function()
	pcall(function()
		local module = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 10)
		if module then
			controls = require(module):GetControls()
		end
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
	if nextMove.X == 0 and nextMove.Z == 0 then
		local mv = Vector3.new(0, 0, 0)
		if controls then
			local ok, v = pcall(function()
				return controls:GetMoveVector()
			end)
			if ok and typeof(v) == "Vector3" then
				mv = v
			end
		end
		if mv.Magnitude < 0.01 then
			local human = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			local md = human and human.MoveDirection or Vector3.new(0, 0, 0)
			if md.Magnitude > 0.01 then
				local cf = cam.CFrame
				local fwd = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
				local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
				if fwd.Magnitude > 0.001 then
					fwd = fwd.Unit
				end
				if right.Magnitude > 0.001 then
					right = right.Unit
				end
				mv = Vector3.new(md:Dot(right), 0, -md:Dot(fwd))
			end
		end
		nextMove = nextMove + Vector3.new(mv.X, 0, mv.Z)
	end
	return CFrame.new(nextMove*speed)
	
end

tool.Equipped:Connect(function()
	local character = tool.Parent
	local human = character and character:WaitForChild("Humanoid", 5)
	local rootpart = character and character:WaitForChild("HumanoidRootPart", 5)
	if not (human and rootpart) or tool.Parent ~= character then
		return
	end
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
	local character = player.Character
	local human = character and character:FindFirstChildOfClass("Humanoid")
	local rootpart = character and character:FindFirstChild("HumanoidRootPart")
	if human then
		human.PlatformStand = false
	end
	if rootpart then
		rootpart.Anchored = false
	end
end)



