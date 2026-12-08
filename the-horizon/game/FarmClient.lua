local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local Farming = ReplicatedStorage:WaitForChild("Farming")
local F = require(Farming:WaitForChild("Shared"))
local Remote = Farming:WaitForChild("Farm")
local Crops = Farming:WaitForChild("Crops")
local farms = Workspace:WaitForChild("Farms")

local OK = Color3.fromRGB(86, 176, 255)
local BAD = Color3.fromRGB(255, 76, 70)
local STATUS_OK = Color3.fromRGB(132, 214, 120)
local STATUS_BAD = Color3.fromRGB(246, 104, 92)

local gui = player:WaitForChild("PlayerGui"):WaitForChild("FarmUI")
local hud = gui:WaitForChild("Hud")
local toast = gui:WaitForChild("Toast")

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

local equipped, kind, crop = nil, nil, nil
local rot = 0
local cropGhost, ghostCrop = nil, nil
local current = { ok = false }
local flashText, flashUntil = nil, 0

local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude

local function aim()
	local camera = Workspace.CurrentCamera
	aimParams.FilterDescendantsInstances = { player.Character, fx }
	local m = camera.ViewportSize / 2
	local ray = camera:ViewportPointToRay(m.X, m.Y)
	return Workspace:Raycast(ray.Origin, ray.Direction.Unit * 120, aimParams)
end

local function setGhost(c)
	if ghostCrop == c then
		return
	end
	if cropGhost then
		cropGhost:Destroy()
		cropGhost = nil
	end
	ghostCrop = c
	if not c then
		return
	end
	local d = F.CROPS[c]
	local m = Crops[d.stages and d.stages[1] or d.model]:Clone()
	if d.scales then
		m:ScaleTo(d.scales[1])
	end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Transparency = 0.35
			local role = string.match(p.Name, "_([^_]+)$")
			if d.fruit and role and d.fruit[role] then
				p.Transparency = 1
			end
		end
	end
	local h = Instance.new("Highlight")
	h.FillTransparency = 0.75
	h.OutlineTransparency = 0.2
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = m
	m.Parent = fx
	cropGhost = m
end

local function hideAll()
	plotLine.Visible = false
	if cropGhost then
		cropGhost.Parent = nil
	end
end

local function updateHoe(root)
	setGhost(nil)
	local res = aim()
	if not (res and res.Instance == Workspace.Terrain) then
		plotLine.Visible = false
		current.ok, current.reason, current.title = false, "Aim at the ground", "Farm Plot"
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
	current.title = "Farm Plot"
	current.reason = ok and ("Dig here · " .. F.SOILS[soil].name) or why
end

local function updateSeed(root)
	plotLine.Visible = false
	setGhost(crop)
	local res = aim()
	local plot = res and F.plotAt(res.Position, farms:GetChildren())
	local d = F.CROPS[crop]
	current.title = equipped and equipped.Name or d.name
	current.plot, current.at = nil, nil
	if not plot then
		cropGhost.Parent = nil
		current.ok, current.reason = false, "Aim at a farm plot"
		return
	end
	local at, why = F.slot(plot, crop, res.Position)
	if at and (at - root.Position).Magnitude > F.REACH then
		at, why = nil, "Too far away"
	end
	cropGhost.Parent = fx
	local spot = at or res.Position
	cropGhost:PivotTo(CFrame.new(spot))
	local h = cropGhost:FindFirstChildOfClass("Highlight")
	if h then
		h.FillColor = at and OK or BAD
		h.OutlineColor = at and OK or BAD
	end
	current.ok, current.reason, current.plot, current.at = at ~= nil, at and ("Plant " .. d.name) or why, plot, res.Position
end

local function refreshHud()
	hud.Visible = kind ~= nil
	if not kind then
		return
	end
	hud.Title.Text = current.title or ""
	if flashText and os.clock() < flashUntil then
		hud.Status.Text, hud.Status.TextColor3 = flashText, STATUS_BAD
	else
		hud.Status.Text = current.reason or ""
		hud.Status.TextColor3 = current.ok and STATUS_OK or STATUS_BAD
	end
	hud.Keys.Text = kind == "hoe" and '<font color="#EEEAE2"><b>LMB</b></font> dig plot\n<font color="#EEEAE2"><b>R</b></font> turn'
		or '<font color="#EEEAE2"><b>LMB</b></font> plant'
end

local function swing()
	if equipped then
		local v = Instance.new("StringValue")
		v.Name = "toolanim"
		v.Value = "Slash"
		v.Parent = equipped
		Debris:AddItem(v, 1)
	end
end

local function use()
	if kind == "hoe" then
		swing()
		if current.ok and current.pos then
			Remote:FireServer("Plot", current.pos, current.yaw)
		end
	elseif kind == "seed" then
		if current.ok and current.plot then
			Remote:FireServer("Plant", current.plot, crop, current.at)
		end
	end
end

local conns = {}
local function unequip()
	for _, c in conns do
		c:Disconnect()
	end
	table.clear(conns)
	equipped, kind, crop = nil, nil, nil
	setGhost(nil)
	hideAll()
	hud.Visible = false
end

local function equip(tool)
	unequip()
	if tool.Name == F.HOE then
		kind = "hoe"
	elseif tool:GetAttribute("Seed") then
		kind, crop = "seed", tool:GetAttribute("Seed")
	else
		return
	end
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
	if processed or kind ~= "hoe" then
		return
	end
	if input.KeyCode == Enum.KeyCode.R then
		rot = (rot + 1) % 2
	end
end)

local toastId = 0
local function showToast(text)
	toastId += 1
	local id = toastId
	toast.Text = text
	toast.TextTransparency = 0
	toast.Visible = true
	task.delay(2.2, function()
		if toastId == id then
			for i = 1, 10 do
				if toastId ~= id then
					return
				end
				toast.TextTransparency = i / 10
				task.wait(0.03)
			end
			toast.Visible = false
		end
	end)
end

Remote.OnClientEvent:Connect(function(what, a, b)
	if what == "Got" then
		showToast(("+%d %s Seeds"):format(b, F.CROPS[a].name))
	elseif what == "Deny" then
		flashText, flashUntil = a, os.clock() + 1.6
	elseif what == "Dug" then
		showToast("Farm plot dug · " .. F.SOILS[a].name)
	end
end)

RunService.RenderStepped:Connect(function()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if kind and root then
		if kind == "hoe" then
			updateHoe(root)
		else
			updateSeed(root)
		end
	end
	refreshHud()
end)
