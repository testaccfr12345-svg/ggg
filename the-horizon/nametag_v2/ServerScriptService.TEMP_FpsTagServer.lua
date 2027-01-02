-- TEMP_FpsTagServer (Script, ServerScriptService) - 2026-12-06, TEMPORARY (user: "add a fps teller above each player this
-- is tempo we will remove later"). Each player's own screen reports its real FPS once a second (TEMP_FpsTagClient); shown
-- above that player's head to everyone. To remove: delete TEMP_FpsTagServer, TEMP_FpsTagClient and
-- ReplicatedStorage.TEMP_FpsReport.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remote = ReplicatedStorage:FindFirstChild("TEMP_FpsReport") or Instance.new("RemoteEvent")
remote.Name = "TEMP_FpsReport"
remote.Parent = ReplicatedStorage

local function tagOf(character)
	local head = character and character:FindFirstChild("Head")
	if not head then
		return nil
	end
	local gui = head:FindFirstChild("TEMP_FpsTag")
	if not gui then
		gui = Instance.new("BillboardGui")
		gui.Name = "TEMP_FpsTag"
		gui.Size = UDim2.fromOffset(110, 26)
		gui.StudsOffset = Vector3.new(0, 3, 0)
		gui.AlwaysOnTop = true
		gui.MaxDistance = 200
		local label = Instance.new("TextLabel")
		label.Name = "Text"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 0.4
		label.BackgroundColor3 = Color3.new(0, 0, 0)
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextScaled = true
		label.Font = Enum.Font.GothamBold
		label.Text = "FPS ..."
		label.Parent = gui
		gui.Parent = head
	end
	return gui:FindFirstChild("Text")
end

local lastAt = {}
remote.OnServerEvent:Connect(function(player, fps)
	if type(fps) ~= "number" or fps ~= fps then
		return
	end
	local now = os.clock()
	if lastAt[player] and now - lastAt[player] < 0.5 then
		return
	end
	lastAt[player] = now
	fps = math.clamp(math.floor(fps + 0.5), 0, 999)
	local label = tagOf(player.Character)
	if label then
		label.Text = "FPS " .. fps
		label.TextColor3 = fps >= 50 and Color3.fromRGB(120, 255, 120) or fps >= 30 and Color3.fromRGB(255, 220, 90)
			or Color3.fromRGB(255, 90, 90)
	end
end)
Players.PlayerRemoving:Connect(function(player)
	lastAt[player] = nil
end)
