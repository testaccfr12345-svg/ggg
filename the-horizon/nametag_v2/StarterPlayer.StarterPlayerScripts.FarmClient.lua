local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local Farming = ReplicatedStorage:WaitForChild("Farming")
local F = require(Farming:WaitForChild("Shared"))
local Tool3P = require(ReplicatedStorage:WaitForChild("Tool3P"))
local Remote = Farming:WaitForChild("Farm")
local farms = Workspace:WaitForChild("Farms")

local OK = Color3.fromRGB(233, 185, 73)
local BAD = Color3.fromRGB(244, 164, 124)
local STATUS_OK = Color3.fromRGB(233, 185, 73)
local STATUS_BAD = Color3.fromRGB(244, 164, 124)

local playerGui = player:WaitForChild("PlayerGui")
local gui = playerGui:WaitForChild("FarmUI")
local hud = gui:WaitForChild("Hud")

local fx = Instance.new("Folder")
fx.Name = "FarmGhost"
fx.Parent = Workspace

local plotGhost = Instance.new("Part")
plotGhost.Name = "PlotGhost"
plotGhost.Size = Vector3.new(F.SIZE.X, 0.3, F.SIZE.Y)
plotGhost.Anchored = true
plotGhost.CanCollide = false
plotGhost.CanQuery = false
plotGhost.CanTouch = false
plotGhost.CastShadow = false
plotGhost.Material = Enum.Material.SmoothPlastic
plotGhost.Transparency = 1
plotGhost.Parent = fx
local plotLine = Instance.new("SelectionBox")
plotLine.Adornee = plotGhost
plotLine.LineThickness = 0.06
plotLine.SurfaceTransparency = 0.82
plotLine.Visible = false
plotLine.Parent = plotGhost

local equipped = nil
local rot = 0
local current = { ok = false }
local flashText, flashUntil = nil, 0
local SWING = { gap = 1.2, strike = 0.47 }
local lastSwing = 0

local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude

local function aim()
	local camera = Workspace.CurrentCamera
	aimParams.FilterDescendantsInstances = { player.Character, fx }
	local m = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(m.X, m.Y)
	return Workspace:Raycast(ray.Origin, ray.Direction.Unit * 120, aimParams)
end

local function updateHoe(root)
	local res = aim()
	if not (res and res.Instance == Workspace.Terrain) then
		plotLine.Visible = false
		current.ok, current.reason = false, "Aim at the ground"
		return
	end
	local look = Workspace.CurrentCamera.CFrame.LookVector
	local step = math.pi / 12
	local yaw = math.floor(math.atan2(-look.X, -look.Z) / step + 0.5) * step + rot * math.pi / 2
	local pos, y = F.snap(res.Position, yaw, farms:GetChildren())
	local cf, why, soil = F.fit(pos, y)
	local ok = cf ~= nil
	if ok and (cf.Position - root.Position).Magnitude > F.REACH + 6 then
		ok, why = false, "Too far away"
	end
	if ok then
		why = F.blocked(cf, { player.Character, fx })
		ok = why == nil
	end
	local show = cf or (CFrame.new(pos) * CFrame.Angles(0, y, 0))
	plotGhost.CFrame = show * CFrame.new(0, 0.35, 0)
	plotLine.Color3 = ok and OK or BAD
	plotLine.SurfaceColor3 = ok and OK or BAD
	plotLine.Visible = true
	current.ok, current.cf, current.yaw, current.pos = ok, cf, y, pos
	current.reason = ok and ("Dig here - " .. F.SOILS[soil].name) or why
end

local function refreshHud()
	hud.Visible = equipped ~= nil
	if not equipped then
		return
	end
	hud.Title.Text = "Crop Plot"
	if flashText and os.clock() < flashUntil then
		hud.Status.Text, hud.Status.TextColor3 = flashText, STATUS_BAD
	else
		hud.Status.Text = current.reason or ""
		hud.Status.TextColor3 = current.ok and STATUS_OK or STATUS_BAD
	end
	hud.Keys.Text = '<font color="#EDE8DC"><b>LMB</b></font> dig plot\n<font color="#EDE8DC"><b>R</b></font> turn'
end

local function use()
	local now = os.clock()
	if now - lastSwing < SWING.gap or player:GetAttribute("Sleeping") then
		return
	end
	lastSwing = now
	local tool = equipped
	Tool3P.swing(player.Character, "HoeSwingAnim1", 1)
	local WorldSound = require(game:GetService("ReplicatedStorage"):WaitForChild("WorldSound"))
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	task.delay(math.max(0, SWING.strike - 0.3), function()
		if root and root.Parent then
			WorldSound.play(root, WorldSound.IDS.swing, 1.6, 1.05, 30)
		end
	end)
	local ok, pos, yaw = current.ok, current.pos, current.yaw
	task.delay(SWING.strike, function()
		if equipped == tool and tool and ok and pos then
			Remote:FireServer("Plot", pos, yaw)
			WorldSound.play(pos, WorldSound.IDS.dig, 0.8, 1, 45)
		end
	end)
end

local conns = {}
local function unequip()
	for _, c in conns do
		c:Disconnect()
	end
	table.clear(conns)
	equipped = nil
	plotLine.Visible = false
	hud.Visible = false
end

local function equip(tool)
	if tool.Name ~= F.HOE then
		return
	end
	unequip()
	equipped = tool
	table.insert(conns, tool.Activated:Connect(use))
	table.insert(conns, tool.Unequipped:Connect(unequip))
end

local function watch(char)
	char.ChildAdded:Connect(function(c)
		if c:IsA("Tool") then
			equip(c)
		end
	end)
	for _, c in char:GetChildren() do
		if c:IsA("Tool") then
			equip(c)
		end
	end
end
if player.Character then
	watch(player.Character)
end
player.CharacterAdded:Connect(function(char)
	unequip()
	watch(char)
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not equipped then
		return
	end
	if input.KeyCode == Enum.KeyCode.R then
		rot = (rot + 1) % 2
	end
end)

local function showToast(text)
	local inv = playerGui:FindFirstChild("HorizonInventoryUI")
	local host = inv and inv:FindFirstChild("Station")
	if host then
		host:Fire("toast", "hoe", text)
	end
end

Remote.OnClientEvent:Connect(function(what, a)
	if what == "Deny" then
		flashText, flashUntil = a, os.clock() + 1.6
	elseif what == "Dug" then
		showToast("Crop plot dug - " .. F.SOILS[a].name)
	end
end)

RunService.RenderStepped:Connect(function()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if equipped and root then
		updateHoe(root)
	end
	refreshHud()
end)
