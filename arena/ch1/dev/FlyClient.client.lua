--@in StarterGui.BugReport
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local gui = script.Parent
local button = gui:WaitForChild("Fly")
local flying = false
local bv, bg
local SPEED = 50

local function stop()
	flying = false
	if bv then bv:Destroy() bv = nil end
	if bg then bg:Destroy() bg = nil end
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if h then h.PlatformStand = false end
	button.Text = "FLY"
end

local function start()
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if not root or not h then return end
	flying = true
	h.PlatformStand = true
	bv = Instance.new("BodyVelocity")
	bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
	bv.Velocity = Vector3.zero
	bv.Parent = root
	bg = Instance.new("BodyGyro")
	bg.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
	bg.P = 2e4
	bg.CFrame = root.CFrame
	bg.Parent = root
	button.Text = "STOP"
end

button.Activated:Connect(function()
	if flying then stop() else start() end
end)

player.CharacterAdded:Connect(stop)

RunService.RenderStepped:Connect(function()
	if not flying then return end
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if not h or not bv then return end
	local cam = workspace.CurrentCamera.CFrame
	local look = cam.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) end
	flat = flat.Unit
	local right = Vector3.new(cam.RightVector.X, 0, cam.RightVector.Z).Unit
	local md = h.MoveDirection
	local f = md:Dot(flat)
	local r = md:Dot(right)
	local v = look * f + right * r
	bv.Velocity = v.Magnitude > 0.01 and v.Unit * SPEED * math.min(1, md.Magnitude) or Vector3.zero
	bg.CFrame = CFrame.lookAt(Vector3.zero, flat)
end)
