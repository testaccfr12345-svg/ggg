local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local gameSettings = UserSettings():GetService("UserGameSettings")

local SENSITIVITY = Vector2.new(0.002 * math.pi, 0.0015 * math.pi)
local MAX_PITCH = math.rad(80)

local modals = {}
local looking = false
local lastMouse = nil
local promptsOff = false

local function track(d)
	if d:IsA("GuiButton") and d.Modal then
		table.insert(modals, d)
	end
end
for _, d in ipairs(playerGui:GetDescendants()) do
	track(d)
end
playerGui.DescendantAdded:Connect(track)

local function menuOpen()
	for i = #modals, 1, -1 do
		local b = modals[i]
		if not b:IsDescendantOf(playerGui) then
			table.remove(modals, i)
		elseif b.Modal then
			local node, shown = b, true
			while node and not node:IsA("LayerCollector") do
				if node:IsA("GuiObject") and not node.Visible then
					shown = false
					break
				end
				node = node.Parent
			end
			if shown and node and node.Enabled then
				return true
			end
		end
	end
	return false
end

local function overControl(position)
	local camera = workspace.CurrentCamera
	local screen = camera and camera.ViewportSize or Vector2.new(1920, 1080)
	for _, g in ipairs(playerGui:GetGuiObjectsAtPosition(position.X, position.Y)) do
		if g.Visible and (g:IsA("GuiButton") or g:IsA("TextBox"))
			and (g.AbsoluteSize.X < screen.X * 0.9 or g.AbsoluteSize.Y < screen.Y * 0.9) then
			return true
		end
	end
	return false
end

UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 and menuOpen() and not overControl(input.Position) then
		looking = true
		lastMouse = UserInputService:GetMouseLocation()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		looking = false
		lastMouse = nil
	end
end)

RunService:BindToRenderStep("MenuCamera", Enum.RenderPriority.Camera.Value - 1, function()
	local open = menuOpen()
	if open ~= promptsOff then
		promptsOff = open
		ProximityPromptService.Enabled = not open
	end
	if not looking then
		return
	end
	if not open or not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		looking = false
		lastMouse = nil
		return
	end
	local camera = workspace.CurrentCamera
	if not camera or camera.CameraType == Enum.CameraType.Scriptable then
		return
	end
	local mouse = UserInputService:GetMouseLocation()
	local delta = mouse - (lastMouse or mouse)
	lastMouse = mouse
	if delta.Magnitude < 1e-3 then
		return
	end
	local speed = SENSITIVITY * gameSettings.MouseSensitivity
	local cf = camera.CFrame
	local look = cf.LookVector
	local pitch = math.asin(math.clamp(look.Y, -1, 1))
	local newPitch = math.clamp(pitch - delta.Y * speed.Y, -MAX_PITCH, MAX_PITCH)
	local right = cf.RightVector * Vector3.new(1, 0, 1)
	right = right.Magnitude > 1e-3 and right.Unit or Vector3.xAxis
	local rot = CFrame.fromAxisAngle(Vector3.yAxis, -delta.X * speed.X) * CFrame.fromAxisAngle(right, newPitch - pitch)
	local focus = camera.Focus.Position
	camera.CFrame = CFrame.new(focus + rot:VectorToWorldSpace(cf.Position - focus)) * (rot * cf.Rotation)
end)
