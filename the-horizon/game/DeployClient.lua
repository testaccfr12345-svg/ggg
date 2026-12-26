local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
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

local BuildShared = require(ReplicatedStorage:WaitForChild("Building"):WaitForChild("Shared"))
local Pieces = ReplicatedStorage:WaitForChild("Building"):WaitForChild("Pieces")
local buildings = Workspace:WaitForChild("Buildings")

local DOOR_OPEN = -100
local DOOR_SWING = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local GATE_OPEN = math.rad(95)
local GATE_SWING = TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
local GUESS_TIME = 0.6
local DOOR_SOUND = {
	wood = { BuildShared.Sounds.DoorOpenWood, BuildShared.Sounds.DoorCloseWood },
	metal = { BuildShared.Sounds.DoorOpenMetal, BuildShared.Sounds.DoorCloseMetal },
}

local swings, moving = {}, {}
local rng = Random.new()

local function isDoor(m)
	local d = BuildShared.Pieces[m:GetAttribute("Piece") or ""]
	return d ~= nil and d.cat == "door"
end

local function posed(m, gate, x)
	if gate then
		local tmpl = Templates:FindFirstChild(m:GetAttribute("Deployable") or "")
		local pp = m:FindFirstChild("PromptPart")
		local tpp = tmpl and tmpl:FindFirstChild("PromptPart")
		if not (pp and tpp) then
			return false
		end
		for name, sign in { LeafL = 1, LeafR = -1 } do
			local leaf, tleaf = m:FindFirstChild(name), tmpl:FindFirstChild(name)
			local hinge, th = leaf and leaf:FindFirstChild("Hinge"), tleaf and tleaf:FindFirstChild("Hinge")
			if hinge and th and hinge:IsA("BasePart") and hinge.Anchored then
				hinge.CFrame = pp.CFrame * tpp.CFrame:ToObjectSpace(th.CFrame) * CFrame.Angles(0, sign * GATE_OPEN * x, 0)
			end
		end
		return true
	end
	local id = m:GetAttribute("Piece") or ""
	local d = BuildShared.Pieces[id]
	local tmpl = Pieces:FindFirstChild(id)
	local socket = m:GetAttribute("CF")
	if not (d and tmpl and typeof(socket) == "CFrame") or m:GetAttribute("OnRaft") then
		return false
	end
	local th = tmpl:GetPivot() * CFrame.new(-2.35, 0, 0)
	local hinge = (BuildShared.pivot(d, socket, m:GetAttribute("Rot") or 0) - Vector3.new(0, m:GetAttribute("Drop") or 0, 0)) * CFrame.new(-2.35, 0, 0)
	local turned = hinge * CFrame.Angles(0, math.rad(DOOR_OPEN * x), 0)
	for _, tp in tmpl:GetDescendants() do
		local p = tp:IsA("BasePart") and tp.Name ~= "Root" and m:FindFirstChild(tp.Name, true)
		if p and p:IsA("BasePart") and p.Anchored then
			p.CFrame = turned * th:ToObjectSpace(tp.CFrame)
		end
	end
	return true
end

local function swingTo(s, open, late)
	s.want = open
	local b = open and 1 or 0
	if (moving[s] and s.b == b) or (not moving[s] and s.x == b) then
		return
	end
	s.a, s.b, s.t0 = s.x, b, os.clock() - late
	moving[s] = true
end

local function heard(s)
	local open = s.model:GetAttribute("Open") == true
	if s.guess then
		if open == s.want then
			s.guess = nil
		end
		return
	end
	local at = s.model:GetAttribute("OpenAt")
	swingTo(s, open, typeof(at) == "number" and math.max(Workspace:GetServerTimeNow() - at, 0) or 0)
end

local function track(m, gate)
	if swings[m] or not m:IsA("Model") then
		return swings[m]
	end
	local open = m:GetAttribute("Open") == true
	local s = { model = m, gate = gate, want = open, x = open and 1 or 0 }
	swings[m] = s
	local at = m:GetAttribute("OpenAt")
	local late = typeof(at) == "number" and math.max(Workspace:GetServerTimeNow() - at, 0) or math.huge
	if late < (gate and GATE_SWING or DOOR_SWING).Time then
		s.x = open and 0 or 1
		swingTo(s, open, late)
	end
	local conns = {}
	table.insert(conns, m:GetAttributeChangedSignal("OpenAt"):Connect(function()
		heard(s)
	end))
	table.insert(conns, m.AncestryChanged:Connect(function()
		if not m:IsDescendantOf(Workspace) then
			swings[m], moving[s] = nil, nil
			for _, c in conns do
				c:Disconnect()
			end
		end
	end))
	return s
end

local function doorSound(id, pos)
	local at = Instance.new("Attachment")
	at.WorldPosition = pos
	at.Parent = Workspace.Terrain
	local snd = Instance.new("Sound")
	snd.SoundId = id
	snd.Volume = 0.8
	snd.PlaybackSpeed = rng:NextNumber(0.96, 1.04)
	snd.RollOffMinDistance = 12
	snd.RollOffMaxDistance = 160
	snd.Parent = at
	snd:Play()
	Debris:AddItem(at, 4)
end

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local m = prompt:FindFirstAncestorWhichIsA("Model")
	local s
	if m and m.Parent == deployables and CollectionService:HasTag(m, "HighGate") then
		s = track(m, true)
	elseif m and m.Parent == buildings and isDoor(m) then
		s = track(m, false)
	end
	if not s then
		return
	end
	if s.gate then
		local at = m:GetAttribute("OpenAt")
		if s.guess or (typeof(at) == "number" and Workspace:GetServerTimeNow() - at < GATE_SWING.Time) then
			return
		end
	end
	local open = not s.want
	local guess = os.clock()
	s.guess = guess
	swingTo(s, open, 0)
	if not s.gate then
		local d = BuildShared.Pieces[m:GetAttribute("Piece") or ""]
		local ids = d and DOOR_SOUND[d.mat]
		if ids then
			task.delay(open and 0 or 0.3, doorSound, open and ids[1] or ids[2], (m:GetBoundingBox()).Position)
		end
	end
	task.delay(GUESS_TIME, function()
		if s.guess == guess then
			s.guess = nil
			swingTo(s, m:GetAttribute("Open") == true, 0)
		end
	end)
end)

RunService.PreRender:Connect(function()
	if not next(moving) then
		return
	end
	local now = os.clock()
	for s in moving do
		local info = s.gate and GATE_SWING or DOOR_SWING
		local k = math.clamp((now - s.t0) / info.Time, 0, 1)
		s.x = s.a + (s.b - s.a) * TweenService:GetValue(k, info.EasingStyle, info.EasingDirection)
		local fine, drawn = pcall(posed, s.model, s.gate, s.x)
		if k >= 1 or not (fine and drawn) then
			s.x = s.b
			moving[s] = nil
		end
	end
end)

local function watchDoor(m)
	if m:IsA("Model") and isDoor(m) then
		track(m, false)
	end
end
for _, m in buildings:GetChildren() do
	watchDoor(m)
end
buildings.ChildAdded:Connect(watchDoor)

local function watchGate(m)
	if m.Parent == deployables then
		track(m, true)
	end
end
for _, m in CollectionService:GetTagged("HighGate") do
	watchGate(m)
end
CollectionService:GetInstanceAddedSignal("HighGate"):Connect(watchGate)
