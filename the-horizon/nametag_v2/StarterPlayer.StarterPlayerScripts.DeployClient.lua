local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Folder = ReplicatedStorage:WaitForChild("Deployables")
local Shared = require(Folder:WaitForChild("Shared"))
local Templates = Folder:WaitForChild("Templates")
local Remote = Folder:WaitForChild("Deploy")
local deployables = Workspace:WaitForChild("Deployables")
local Bridge = require(ReplicatedStorage:WaitForChild("Building"):WaitForChild("ClientBridge"))

local GHOST_OK = Color3.fromRGB(86, 176, 255)
local GHOST_BAD = Color3.fromRGB(255, 76, 70)
local STATUS_OK = Color3.fromRGB(132, 214, 120)
local STATUS_BAD = Color3.fromRGB(246, 104, 92)
local STATUS_INFO = Color3.fromRGB(190, 188, 182)
local KEYS = '<font color="#EEEAE2"><b>LMB</b></font> place\n<font color="#EEEAE2"><b>Hold R</b></font> rotate'
local SMOOTH = 18

local gui = player:WaitForChild("PlayerGui"):WaitForChild("BuildingUI")
local hud = gui:WaitForChild("Hud")
local sheetImage, sheetRect = hud.Icon.Image, hud.Icon.ImageRectSize

local fx = Instance.new("Folder")
fx.Name = "DeployGhost"
fx.Parent = Workspace

local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude

local boxCache = {}
local tool, kind = nil, nil
local ghost, ghostParts, ghostOk, outline = nil, {}, nil, nil
local shown, target, ok, reason = nil, nil, false, nil
local turn, turning = 0, false
local flashText, flashUntil = nil, 0
local viaHammer, wallHit = false, nil

local function boxesFor(k)
	if not boxCache[k] then
		boxCache[k] = Shared.boxes(Templates:WaitForChild(k))
	end
	return boxCache[k]
end

local function clearGhost()
	if ghost then
		ghost:Destroy()
	end
	ghost, ghostParts, ghostOk, outline, shown = nil, {}, nil, nil, nil
end

local function makeGhost(k)
	clearGhost()
	local g = Templates:WaitForChild(k):Clone()
	for _, x in g:GetDescendants() do
		if x:IsA("BasePart") then
			if string.match(x.Name, "^Collider") or x.Name == "TopGuard" or x.Name == "PromptPart" or x.Name == "Hinge" then
				x:Destroy()
			else
				x.Anchored = true
				x.CanCollide = false
				x.CanQuery = false
				x.CanTouch = false
				x.CastShadow = false
				x.Material = Enum.Material.SmoothPlastic
				x.MaterialVariant = ""
				if x.Transparency < 0.99 then
					x.Transparency = 0.55
					table.insert(ghostParts, x)
				end
			end
		elseif x:IsA("ProximityPrompt") or x:IsA("WeldConstraint") or x:IsA("BaseScript") or x:IsA("SurfaceAppearance") or x:IsA("Decal") then
			x:Destroy()
		end
		if x:IsA("MeshPart") then
			x.TextureID = ""
		end
	end
	outline = Instance.new("Highlight")
	outline.FillTransparency = 1
	outline.OutlineTransparency = 0.1
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Parent = g
	ghost = g
end

local function paint(good)
	if ghostOk == good then
		return
	end
	ghostOk = good
	local c = good and GHOST_OK or GHOST_BAD
	for _, p in ghostParts do
		p.Color = c
	end
	if outline then
		outline.OutlineColor = c
	end
end

local function showHud()
	local d = Shared.Defs[kind]
	local template = Templates:FindFirstChild(kind)
	hud.Visible = true
	hud.Icon.Image = template and template:GetAttribute("Icon") or ""
	hud.Icon.ImageRectSize = Vector2.zero
	hud.Icon.ImageRectOffset = Vector2.zero
	hud.PieceName.Text = d.name
	hud.Keys.Text = KEYS
	for _, n in { "StabilityBar", "StabilityText" } do
		local x = hud:FindFirstChild(n)
		if x then
			x.Visible = false
		end
	end
	if flashText and os.clock() < flashUntil then
		hud.Status.Text, hud.Status.TextColor3 = flashText, STATUS_BAD
	elseif ok then
		hud.Status.Text, hud.Status.TextColor3 = "Ready to place", STATUS_OK
	else
		hud.Status.Text, hud.Status.TextColor3 = reason or "Aim at the ground", reason and STATUS_BAD or STATUS_INFO
	end
end

local function restoreHud()
	hud.Visible = false
	hud.Icon.Image = sheetImage
	hud.Icon.ImageRectSize = sheetRect
end

local function flash(text)
	flashText, flashUntil = text, os.clock() + 1.6
end

local function compute(root)
	local camera = Workspace.CurrentCamera
	aimParams.FilterDescendantsInstances = { player.Character, fx }
	local mouse = (UserInputService.TouchEnabled and not UserInputService.MouseEnabled) and camera.ViewportSize / 2 or UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	local hit = Workspace:Raycast(ray.Origin, ray.Direction.Unit * 160, aimParams)
	if not hit then
		return nil, nil
	end
	local pos = hit.Position
	local flat = Vector3.new(pos.X - root.Position.X, 0, pos.Z - root.Position.Z)
	if flat.Magnitude > Shared.REACH then
		pos = Vector3.new(root.Position.X, pos.Y, root.Position.Z) + flat.Unit * Shared.REACH
	end
	local look = camera.CFrame.LookVector
	local yaw = math.atan2(look.X, look.Z) + turn
	local cf = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
	if Shared.Defs[kind].wall then
		local flat = Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
		if math.abs(hit.Normal.Y) > 0.35 or flat.Magnitude < 0.1 then
			return cf, "Aim at a wall"
		end
		cf = CFrame.lookAt(pos, pos + flat.Unit)
	end
	cf = Shared.snap(kind, cf, deployables:GetChildren())
	local fit, why, wall = Shared.fit(kind, cf.Position, Shared.yawOf(cf))
	if not fit then
		return CFrame.new(cf.X, pos.Y + 0.12, cf.Z) * cf.Rotation, why
	end
	return fit, Shared.blocked(kind, fit, boxesFor(kind), { fx, wall })
end

local function equip(t)
	tool, kind = t, t:GetAttribute("Deployable")
	turn = 0
	makeGhost(kind)
	Bridge.deployTool = true
	if Bridge.toolPrompt then
		Bridge.toolPrompt(Shared.Defs[kind].name)
	end
end

local function unequip(t)
	if tool ~= t then
		return
	end
	tool, kind, turning = nil, nil, false
	Bridge.deployTool = false
	clearGhost()
	restoreHud()
	if Bridge.toolPrompt then
		Bridge.toolPrompt(nil)
	end
end

local hooked = {}
local function hook(t)
	if not t:IsA("Tool") or hooked[t] or not Shared.Defs[t:GetAttribute("Deployable") or ""] then
		return
	end
	hooked[t] = true
	t.Equipped:Connect(function()
		equip(t)
	end)
	t.Unequipped:Connect(function()
		unequip(t)
	end)
	t.Activated:Connect(function()
		if tool ~= t or not target or player:GetAttribute("Sleeping") then
			return
		end
		if ok then
			Remote:FireServer("Place", kind, target)
		else
			flash(reason or "Can't place that here")
		end
	end)
	t.Destroying:Connect(function()
		hooked[t] = nil
	end)
end

local function watch(container)
	for _, t in container:GetChildren() do
		hook(t)
	end
	container.ChildAdded:Connect(hook)
end

watch(player:WaitForChild("Backpack"))
player.CharacterAdded:Connect(function(c)
	watch(c)
	task.defer(function()
		watch(player:WaitForChild("Backpack"))
	end)
end)
if player.Character then
	watch(player.Character)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not tool or viaHammer then
		return
	end
	if input.KeyCode == Enum.KeyCode.R then
		if Shared.Defs[kind] and not Shared.Defs[kind].ends then
			turn += math.pi / 2
		else
			turning = true
		end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.R then
		turning = false
	end
end)

Remote.OnClientEvent:Connect(function(what, info)
	if what == "Denied" then
		flash(info or "Can't place that here")
	end
end)

RunService:BindToRenderStep("Deploy", Enum.RenderPriority.Camera.Value + 2, function(dt)
	if not tool or not ghost then
		return
	end
	if viaHammer and tool.Parent ~= player.Character then
		Bridge.deployCancel()
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	if turning then
		turn += Shared.TURN_RATE * dt
	end
	local cf, why = compute(root)
	target, reason = cf, why
	ok = cf ~= nil and why == nil
	if not cf then
		ghost.Parent = nil
		shown = nil
	else
		shown = shown and shown:Lerp(cf, 1 - math.exp(-dt * SMOOTH)) or cf
		ghost:PivotTo(shown)
		ghost.Parent = fx
		paint(ok)
	end
end)

Bridge.deployStart = function(k)
	local hammer = player.Character and player.Character:FindFirstChild(Shared.HAMMER)
	if not hammer or not Shared.Defs[k] then
		return
	end
	tool, kind, viaHammer, turning = hammer, k, true, false
	Bridge.deploying = true
	turn = 0
	target, ok, reason = nil, false, nil
	makeGhost(k)
end

Bridge.deployCancel = function()
	if not viaHammer then
		return
	end
	viaHammer = false
	Bridge.deploying = false
	tool, kind, turning, target = nil, nil, false, nil
	clearGhost()
	restoreHud()
end

Bridge.deployRotate = function()
	if viaHammer then
		turn += math.rad(45)
	elseif tool and kind then
		turn += (Shared.Defs[kind] and not Shared.Defs[kind].ends) and math.pi / 2 or math.rad(45)
	end
end

Bridge.deployPlace = function()
	if not viaHammer or not target then
		return
	end
	if not ok then
		flash(reason or "Can't place that here")
		return
	end
	local fn = ReplicatedStorage:FindFirstChild("BuildHammerSwing")
	if fn and fn:Invoke() ~= true then
		return
	end
	local k, cf = kind, target
	task.delay(0.42 / 1.25, function()
		Remote:FireServer("Place", k, cf)
	end)
end

Bridge.deployReason = function()
	if flashText and os.clock() < flashUntil then
		return flashText
	end
	if ok then
		return ""
	end
	return reason or "Aim at the ground"
end
