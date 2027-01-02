local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local modals = {}
local lockLook = nil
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

RunService:BindToRenderStep("MenuCamera", Enum.RenderPriority.Camera.Value + 1, function()
	local open = menuOpen()
	if open ~= promptsOff then
		promptsOff = open
		ProximityPromptService.Enabled = not open
	end
	local camera = workspace.CurrentCamera
	if not open or not camera or camera.CameraType == Enum.CameraType.Scriptable then
		lockLook = nil
		return
	end
	if not lockLook then
		lockLook = camera.CFrame.LookVector
		return
	end
	local focus = camera.Focus.Position
	local dist = (camera.CFrame.Position - focus).Magnitude
	local pos = focus - lockLook * dist
	camera.CFrame = CFrame.lookAt(pos, pos + lockLook)
end)
