local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Building = ReplicatedStorage:WaitForChild("Building")
local Shared = require(Building:WaitForChild("Shared"))
local Pieces = Building:WaitForChild("Pieces")
local Place = Building:WaitForChild("Place")
local Upgrade = Building:WaitForChild("Upgrade")
local Demolish = Building:WaitForChild("Demolish")
local Fx = Building:WaitForChild("Fx")
local buildings = Workspace:WaitForChild("Buildings")
local deployables = Workspace:WaitForChild("Deployables")
local DeployFolder = ReplicatedStorage:WaitForChild("Deployables")
local DeployDefs = require(DeployFolder:WaitForChild("Shared")).Defs
local DeployTemplates = DeployFolder:WaitForChild("Templates")

local SNAP = 3.5
local CROSS_PENALTY = 1.5
local STICKY = 0.35
local SLOT_DEG = 360 / #Shared.Wheel
local DEAD_ZONE = 22
local POINTER_MAX = 120
local GHOST_OK = Color3.fromRGB(86, 176, 255)
local GHOST_BAD = Color3.fromRGB(255, 76, 70)
local GREY = Color3.fromRGB(170, 170, 170)
local STATUS_OK = Color3.fromRGB(132, 214, 120)
local STATUS_BAD = Color3.fromRGB(246, 104, 92)
local STATUS_INFO = Color3.fromRGB(190, 188, 182)
local STAB_MID = Color3.fromRGB(240, 190, 90)
local KEYS_PLAN = '<font color="#EEEAE2"><b>LMB</b></font> place\n<font color="#EEEAE2"><b>R</b></font> rotate\n<font color="#EEEAE2"><b>Hold RMB</b></font> pieces'
local KEYS_HAMMER = '<font color="#EEEAE2"><b>RMB</b></font> upgrade\n<font color="#EEEAE2"><b>LMB</b></font> hit to break'

local gui = player:WaitForChild("PlayerGui"):WaitForChild("BuildingUI")
local wheel = gui:WaitForChild("Wheel")
local hud = gui:WaitForChild("Hud")
local sheetImage, sheetRect = hud.Icon.Image, hud.Icon.ImageRectSize
local center = wheel:WaitForChild("Center")
local wheelScale = wheel:WaitForChild("Scale")

local reg = Shared.newRegistry()
for _, m in buildings:GetChildren() do
	reg:add(m)
end
buildings.ChildAdded:Connect(function(m)
	reg:add(m)
end)
buildings.ChildRemoved:Connect(function(m)
	reg:remove(m)
end)

local selected = "WoodFoundation"
local rot = 0
local equipped, mode = nil, nil
local wheelOpen = false
local hover = nil
local pointer = Vector2.zero
local wheelLook = nil
local current = { socket = nil, free = false, ok = false, reason = nil }
local lastSocket = nil
local flashText, flashUntil = nil, 0
local hammerPiece, hammerUpgradable = nil, false
local lastHammer, redUntil = 0, 0

local fxFolder = Instance.new("Folder")
fxFolder.Name = "BuildGhost"
fxFolder.Parent = Workspace

local ghost, ghostId, ghostOk, highlight = nil, nil, nil, nil
local ghostParts, ghostLegs = {}, {}

local function styleGhost(p)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.MaterialVariant = ""
	p.Transparency = 0.55
end

local function setGhost(id)
	if ghost and ghostId == id then
		return
	end
	if ghost then
		ghost:Destroy()
	end
	ghostParts, ghostLegs, ghostOk = {}, {}, nil
	ghost = Pieces[id]:Clone()
	for _, x in ghost:GetDescendants() do
		if x:IsA("BasePart") then
			if x.Name == "Collider" then
				x:Destroy()
			elseif x.Name ~= "Root" then
				styleGhost(x)
				table.insert(ghostParts, x)
			end
		end
	end
	highlight = Instance.new("Highlight")
	highlight.FillTransparency = 1
	highlight.OutlineTransparency = 0.1
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = ghost
	ghostId = id
	lastSocket = nil
	ghost.Parent = fxFolder
end

local function setLegs(d, cf, legs)
	legs = legs or {}
	for _ = #ghostLegs + 1, #legs do
		local p = Instance.new("Part")
		styleGhost(p)
		p.Parent = ghost
		table.insert(ghostLegs, p)
		table.insert(ghostParts, p)
		ghostOk = nil
	end
	for i, p in ghostLegs do
		local leg = legs[i]
		if leg then
			Shared.makeLeg(d, cf, leg, p)
			p.Transparency = 0.55
		else
			p.Transparency = 1
		end
	end
end

local function paint(ok)
	if ghostOk == ok then
		return
	end
	ghostOk = ok
	local c = ok and GHOST_OK or GHOST_BAD
	for _, p in ghostParts do
		p.Color = c
	end
	highlight.OutlineColor = c
end

local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude

local function aim(character)
	local camera = Workspace.CurrentCamera
	aimParams.FilterDescendantsInstances = { character, fxFolder }
	local mouse = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	local dir = ray.Direction.Unit
	return ray.Origin, dir, Workspace:Raycast(ray.Origin, dir * 140, aimParams)
end

local function inside(poly, n, p)
	for i = 1, #poly do
		local a, b = poly[i], poly[i % #poly + 1]
		if (b - a):Cross(p - a):Dot(n) < -1e-3 then
			return false
		end
	end
	return true
end

local function segDist(p, a, b)
	local ab = b - a
	local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
	return (a + ab * t - p).Magnitude
end

local function aimScore(poly, origin, dir, hitT, hitPos)
	local a = poly[1]
	local n = (poly[2] - a):Cross(poly[3] - a).Unit
	local off = (hitPos - a):Dot(n)
	local score
	if inside(poly, n, hitPos - n * off) then
		score = math.abs(off)
	else
		score = math.huge
		for i = 1, #poly do
			score = math.min(score, segDist(hitPos, poly[i], poly[i % #poly + 1]))
		end
	end
	local denom = dir:Dot(n)
	if math.abs(denom) > 1e-4 then
		local t = (a - origin):Dot(n) / denom
		if t > 0 and t < hitT + 0.3 and inside(poly, n, origin + dir * t) then
			score = math.min(score, CROSS_PENALTY)
		end
	end
	return score
end

local function sameSocket(a, b)
	return a and b and (a.Position - b.Position).Magnitude < 0.05 and a.LookVector:Dot(b.LookVector) > 0.999
end

local function updatePlan(root)
	local d = Shared.Pieces[selected]
	local camera = Workspace.CurrentCamera
	setGhost(selected)
	local origin, dir, res = aim(player.Character)
	local hitT = res and (res.Position - origin).Magnitude or 60
	local hitPos = res and res.Position or origin + dir * 60
	local ctx = { origin = root.Position, exclude = { fxFolder } }

	local scored = {}
	for _, s in Shared.candidates(d, reg, root.Position, Shared.REACH + 16) do
		local score = aimScore(Shared.aimPoly(d, Shared.pivot(d, s, rot)), origin, dir, hitT, hitPos)
		if sameSocket(s, lastSocket) then
			score -= STICKY
		end
		if score < SNAP then
			table.insert(scored, { socket = s, score = score })
		end
	end
	table.sort(scored, function(a, b)
		return a.score < b.score
	end)

	local socket, free, ok, reason, legs = nil, false, false, nil, nil
	if scored[1] then
		socket = scored[1].socket
		ok, reason, legs = Shared.check(d, socket, rot, reg, ctx)
		if not ok then
			for i = 2, math.min(#scored, 4) do
				if scored[i].score > scored[1].score + 1 then
					break
				end
				local o, r, l = Shared.check(d, scored[i].socket, rot, reg, ctx)
				if o then
					socket, ok, reason, legs = scored[i].socket, o, r, l
					break
				end
			end
		end
	end
	lastSocket = socket
	local cf
	if socket then
		cf = Shared.pivot(d, socket, rot)
		if d.cat == "wall" then
			cf += Vector3.new(0, Shared.wallLift(socket), 0)
		end
	else
		local look = camera.CFrame.LookVector
		local yaw = math.atan2(-look.X, -look.Z) + rot * math.pi / 2
		if d.cat == "foundation" and res and res.Instance == Workspace.Terrain then
			free = true
			local fit, why = Shared.fitFree(d, res.Position, yaw)
			if fit then
				socket = fit
				ok, reason, legs = Shared.check(d, fit, 0, reg, ctx)
			else
				reason = why
			end
			cf = fit or CFrame.new(res.Position + Vector3.new(0, d.D, 0)) * CFrame.Angles(0, yaw, 0)
		else
			cf = CFrame.new(hitPos) * CFrame.Angles(0, yaw, 0)
			if d.cat == "foundation" or d.cat == "floor" then
				cf += Vector3.new(0, d.D, 0)
			end
			reason = Shared.needs(d)
		end
	end
	ghost:PivotTo(cf)
	setLegs(d, cf, ok and legs or nil)
	paint(ok)
	current.socket, current.free, current.ok, current.reason = socket, free, ok, reason
	current.stab = socket and Shared.stabilityAt(reg, d, socket, free and 0 or rot) or nil
end

local hammerLight = Instance.new("Highlight")
hammerLight.FillTransparency = 0.7
hammerLight.DepthMode = Enum.HighlightDepthMode.Occluded
hammerLight.Enabled = false
hammerLight.Parent = fxFolder

local function pieceOf(part)
	local m = part
	while m and m.Parent ~= buildings and m.Parent ~= deployables do
		m = m.Parent
	end
	return m
end

local function updateHammer(root)
	local _, _, res = aim(player.Character)
	local m = res and pieceOf(res.Instance)
	if m and m.Parent == deployables then
		local id = m:GetAttribute("Deployable") or ""
		local dd = DeployDefs[id]
		local tpl = DeployTemplates:FindFirstChild(id)
		local inReach = (res.Position - root.Position).Magnitude <= Shared.REACH
		local mine = (m:GetAttribute("Owner") or player.UserId) == player.UserId
		hammerPiece, hammerUpgradable = inReach and m or nil, false
		local c = os.clock() < redUntil and GHOST_BAD or GREY
		hammerLight.Adornee = m
		hammerLight.FillColor, hammerLight.OutlineColor = c, c
		hammerLight.Enabled = true
		current.hammerDef = dd and { name = dd.name, image = tpl and tpl:GetAttribute("Icon") or "" } or nil
		current.hammerStab = nil
		if not inReach then
			current.hammerStatus, current.hammerColor = "Too far away", STATUS_BAD
		elseif not mine then
			current.hammerStatus, current.hammerColor = "Not yours to break", STATUS_INFO
		else
			current.hammerStatus, current.hammerColor = "Hit to break", STATUS_INFO
		end
		return
	end
	local d = m and Shared.Pieces[m:GetAttribute("Piece") or ""]
	local socket = m and m:GetAttribute("CF")
	hammerPiece, hammerUpgradable = nil, false
	if not (d and typeof(socket) == "CFrame") then
		hammerLight.Enabled = false
		hammerLight.Adornee = nil
		current.hammerDef = nil
		current.hammerStab = nil
		current.hammerStatus, current.hammerColor = "Aim at something you built", STATUS_INFO
		return
	end
	local inReach = (Shared.center(d, Shared.pivot(d, socket, m:GetAttribute("Rot") or 0)) - root.Position).Magnitude
		<= Shared.REACH
	local to = Shared.Upgrades[d.id]
	local mine = (m:GetAttribute("Owner") or player.UserId) == player.UserId
	hammerPiece = inReach and m or nil
	hammerUpgradable = inReach and to ~= nil
	local c = os.clock() < redUntil and GHOST_BAD or (hammerUpgradable and GHOST_OK or GREY)
	hammerLight.Adornee = m
	hammerLight.FillColor, hammerLight.OutlineColor = c, c
	hammerLight.Enabled = true
	current.hammerDef = d
	local st = m:GetAttribute("Stability")
	current.hammerStab = typeof(st) == "number" and st or nil
	if not inReach then
		current.hammerStatus, current.hammerColor = "Too far away", STATUS_BAD
	elseif to then
		current.hammerStatus, current.hammerColor = "Can be upgraded to stone", STATUS_OK
	elseif d.mat == "stone" then
		current.hammerStatus, current.hammerColor = "Already stone", STATUS_INFO
	else
		current.hammerStatus, current.hammerColor = "Can't be upgraded", STATUS_INFO
	end
	if inReach and not mine then
		current.hammerStatus ..= " · not yours to break"
	end
end

-- (2026-12-02: the hammer's swing - the first-person tap + the user's Hammer Swing in third person -
-- ToolViewModelClient's ReplicatedStorage.BuildHammerSwing; the Building Plan has the same (user: "link the hammer with
-- the building plan so when I build this plays"). false while the swing cools down (0.75 s) - then nothing happens, so
-- that's the cooldown of placing / hitting / upgrading too. The action is sent as the head lands (HIT_DELAY - the tap's
-- 0.42 clip time at 1.25x), so its dust and sound come with the hit.)
local HIT_DELAY = 0.42 / 1.25
local function swing()
	local fn = ReplicatedStorage:FindFirstChild("BuildHammerSwing")
	if not fn then
		-- (no view model script: a plain cooldown)
		if os.clock() - lastHammer < 0.75 then
			return false
		end
		lastHammer = os.clock()
		return true
	end
	return fn:Invoke() == true
end

-- (the left click (hit to break) swings every time; the right click (upgrade) only when there's something to upgrade -
-- user 2026-12-02)
local function hammerAction(remote, allowed, always)
	if not (always or (hammerPiece and allowed)) then
		return
	end
	local piece = hammerPiece
	if swing() and piece and allowed then
		task.delay(HIT_DELAY, function()
			remote:FireServer(piece)
		end)
	end
end

local function flash(text)
	flashText, flashUntil = text, os.clock() + 1.6
end

local function showStability(v)
	local bar, txt = hud:FindFirstChild("StabilityBar"), hud:FindFirstChild("StabilityText")
	if not (bar and txt) then
		return
	end
	bar.Visible, txt.Visible = v ~= nil, v ~= nil
	if not v then
		return
	end
	local c = v >= 0.6 and STATUS_OK or (v >= Shared.STABLE_MIN and STAB_MID or STATUS_BAD)
	local fill = bar:FindFirstChild("Fill")
	if fill then
		fill.Size = UDim2.fromScale(math.clamp(v, 0, 1), 1)
		fill.BackgroundColor3 = c
	end
	txt.Text = ("%d%%"):format(math.floor(v * 100 + 0.5))
	txt.TextColor3 = c
end

local function refreshHud()
	local flashing = flashText and os.clock() < flashUntil
	showStability(mode == "hammer" and current.hammerStab or (mode == "plan" and current.stab) or nil)
	if mode == "hammer" then
		local d = current.hammerDef
		if d and d.image then
			hud.Icon.Image, hud.Icon.ImageRectSize, hud.Icon.ImageRectOffset = d.image, Vector2.zero, Vector2.zero
		else
			hud.Icon.Image, hud.Icon.ImageRectSize = sheetImage, sheetRect
			hud.Icon.ImageRectOffset = Shared.iconRect(d and d.icon or Shared.HammerIcon)
		end
		hud.PieceName.Text = d and d.name or "Hammer"
		hud.Keys.Text = KEYS_HAMMER
		if flashing then
			hud.Status.Text, hud.Status.TextColor3 = flashText, STATUS_BAD
		else
			hud.Status.Text, hud.Status.TextColor3 = current.hammerStatus or "", current.hammerColor or STATUS_INFO
		end
		return
	end
	local d = Shared.Pieces[selected]
	hud.PieceName.Text = d.name
	hud.Icon.Image, hud.Icon.ImageRectSize = sheetImage, sheetRect
	hud.Icon.ImageRectOffset = Shared.iconRect(d.icon)
	hud.Keys.Text = KEYS_PLAN
	if flashing then
		hud.Status.Text, hud.Status.TextColor3 = flashText, STATUS_BAD
	elseif current.ok then
		hud.Status.Text, hud.Status.TextColor3 = "Ready to place", STATUS_OK
	else
		hud.Status.Text, hud.Status.TextColor3 = current.reason or "", STATUS_BAD
	end
end

local function showHover(k)
	hover = k
	local d = Shared.Pieces[Shared.Wheel[k]]
	local deg = SLOT_DEG * (k - 0.5)
	wheel.Hover.Rotation = deg
	wheel.Hover.ImageColor3 = Shared.GroupColors[d.group]:Lerp(Color3.new(1, 1, 1), 0.25)
	wheel.Hover.Visible = true
	wheel.HoverBand.Rotation = deg
	wheel.HoverBand.ImageColor3 = Shared.GroupColors[d.group]
	wheel.HoverBand.Visible = true
	for i in Shared.Wheel do
		local icon = wheel.Icons:FindFirstChild(("Slot%02d"):format(i))
		if icon then
			icon.Size = i == k and UDim2.fromOffset(84, 84) or UDim2.fromOffset(68, 68)
			icon.ImageTransparency = i == k and 0 or 0.15
		end
	end
	center.Icon.ImageRectOffset = Shared.iconRect(d.icon)
	center.PieceName.Text = d.name
	center.Group.Text = string.upper(d.group)
	center.Group.TextColor3 = Shared.GroupColors[d.group]
end

local function openWheel()
	if wheelOpen then
		return
	end
	wheelOpen = true
	pointer = Vector2.zero
	local camera = Workspace.CurrentCamera
	wheelLook = camera.CFrame.Rotation
	UserInputService.MouseIconEnabled = false
	if ghost then
		ghost.Parent = nil
	end
	hud.Visible = false
	showHover(table.find(Shared.Wheel, selected) or 1)
	wheel.Pointer.Position = UDim2.fromScale(0.5, 0.5)
	local vp = camera.ViewportSize
	local base = math.clamp(math.min(vp.X, vp.Y) / 760, 0.55, 1.15)
	wheel.Visible = true
	if GuiService.ReducedMotionEnabled then
		wheelScale.Scale = base
	else
		wheelScale.Scale = base * 0.92
		TweenService:Create(wheelScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = base }):Play()
	end
end

local function closeWheel(pick)
	if not wheelOpen then
		return
	end
	wheelOpen = false
	wheel.Visible = false
	if pick and hover then
		local id = Shared.Wheel[hover]
		if id ~= selected then
			selected = id
			rot = 0
		end
	end
	wheelLook = nil
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	-- (still holding the plan: BowClient's crosshair is the cursor - the mouse's own icon stays hidden, 2026-12-02)
	UserInputService.MouseIconEnabled = equipped == nil
	if ghost then
		ghost.Parent = fxFolder
	end
	hud.Visible = equipped ~= nil
end

UserInputService.InputBegan:Connect(function(input, processed)
	if not equipped or processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		if mode == "plan" then
			openWheel()
		elseif mode == "hammer" then
			hammerAction(Upgrade, hammerUpgradable)
		end
	elseif input.KeyCode == Enum.KeyCode.R and mode == "plan" and not wheelOpen then
		rot = (rot + 1) % Shared.rotSteps(Shared.Pieces[selected])
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		closeWheel(true)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not wheelOpen or input.UserInputType ~= Enum.UserInputType.MouseMovement then
		return
	end
	pointer += Vector2.new(input.Delta.X, input.Delta.Y)
	if pointer.Magnitude > POINTER_MAX then
		pointer = pointer.Unit * POINTER_MAX
	end
	if pointer.Magnitude > DEAD_ZONE then
		local deg = math.deg(math.atan2(pointer.X, -pointer.Y)) % 360
		local k = math.floor(deg / SLOT_DEG) + 1
		if k ~= hover then
			showHover(k)
		end
	end
	wheel.Pointer.Position = UDim2.new(0.5, pointer.X * 0.85, 0.5, pointer.Y * 0.85)
end)

UserInputService.WindowFocusReleased:Connect(function()
	closeWheel(false)
end)

local function place()
	if wheelOpen or mode ~= "plan" then
		return
	end
	if current.ok and current.socket then
		if swing() then
			local id, socket, r, free = selected, current.socket, rot, current.free
			task.delay(HIT_DELAY, function()
				Place:FireServer(id, socket, r, free)
			end)
		end
	else
		flash(current.reason or "Can't build there")
	end
end

local function unequip()
	equipped, mode = nil, nil
	closeWheel(false)
	hud.Visible = false
	hammerLight.Enabled = false
	hammerPiece, hammerUpgradable = nil, false
	if ghost then
		ghost.Parent = nil
	end
end

local hooked = {}
local function hookTool(tool)
	if not tool:IsA("Tool") or hooked[tool] then
		return
	end
	local kind = (tool.Name == Shared.PLAN and "plan") or (tool.Name == Shared.HAMMER and "hammer") or nil
	if not kind then
		return
	end
	hooked[tool] = true
	tool.Equipped:Connect(function()
		equipped, mode = tool, kind
		hud.Visible = true
	end)
	tool.Unequipped:Connect(function()
		if equipped == tool then
			unequip()
		end
	end)
	tool.Activated:Connect(function()
		if kind == "plan" then
			place()
		else
			hammerAction(Demolish, true, true)
		end
	end)
	tool.Destroying:Connect(function()
		hooked[tool] = nil
	end)
end

local function watch(container)
	for _, t in container:GetChildren() do
		hookTool(t)
	end
	container.ChildAdded:Connect(hookTool)
end

watch(player:WaitForChild("Backpack"))
player.CharacterAdded:Connect(function(character)
	watch(character)
	watch(player:WaitForChild("Backpack"))
end)
if player.Character then
	watch(player.Character)
end

Place.OnClientEvent:Connect(function(kind, info)
	if kind == "Denied" and typeof(info) == "string" then
		flash(info)
	end
end)

local DUST_STONE = Color3.fromRGB(196, 190, 178)
local DUST_WOOD = Color3.fromRGB(176, 146, 108)
local BITS = {
	wood = { Shared.Roles.Plank, Shared.Roles.PlankB, Shared.Roles.Beam },
	stone = { Shared.Roles.Stone, Shared.Roles.StoneB, Shared.Roles.Mortar },
}
local rng = Random.new()

local function sound(id, pos, volume, speed)
	local at = Instance.new("Attachment")
	at.WorldPosition = pos
	at.Parent = Workspace.Terrain
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = speed
	s.RollOffMinDistance = 12
	s.RollOffMaxDistance = 160
	s.Parent = at
	s:Play()
	Debris:AddItem(at, 4)
end

local function dust(cf, size, color, count)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	p.Parent = fxFolder
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(color)
	e.LightInfluence = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 4.5) })
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(0.6, 0.75),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = NumberRange.new(0.9, 1.7)
	e.Speed = NumberRange.new(1, 4)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-40, 40)
	e.Drag = 2.5
	e.Acceleration = Vector3.new(0, 0.8, 0)
	e.Shape = Enum.ParticleEmitterShape.Box
	e.Rate = 0
	e.Parent = p
	e:Emit(count)
	Debris:AddItem(p, 3)
end

local function shatter(cf, size, mat)
	local stone = mat == "stone"
	local roles = BITS[stone and "stone" or "wood"]
	local count = math.clamp(math.floor(size.X * size.Y * size.Z / 14), 10, 26)
	for _ = 1, count do
		local p = Instance.new("Part")
		if stone then
			p.Size = Vector3.new(rng:NextNumber(0.8, 1.7), rng:NextNumber(0.6, 1.1), rng:NextNumber(0.6, 1.1))
		else
			p.Size = Vector3.new(rng:NextNumber(1.4, 3.2), rng:NextNumber(0.22, 0.4), rng:NextNumber(0.5, 1.1))
		end
		local role = roles[rng:NextInteger(1, #roles)]
		p.Material = role.material
		p.MaterialVariant = role.variant or ""
		p.Color = role.color
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CanQuery = false
		p.CanTouch = false
		local offset = Vector3.new(
			rng:NextNumber(-0.5, 0.5) * size.X,
			rng:NextNumber(-0.5, 0.5) * size.Y,
			rng:NextNumber(-0.5, 0.5) * size.Z
		)
		p.CFrame = cf
			* CFrame.new(offset)
			* CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28))
		p.Parent = fxFolder
		local out = Vector3.new(offset.X, 0, offset.Z)
		out = out.Magnitude > 0.01 and out.Unit or Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit
		p.AssemblyLinearVelocity = cf:VectorToWorldSpace(out) * rng:NextNumber(5, 15) + Vector3.new(0, rng:NextNumber(6, 15), 0)
		p.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(-8, 8), rng:NextNumber(-8, 8))
		task.delay(2.4, function()
			if p.Parent then
				TweenService:Create(p, TweenInfo.new(0.8), { Transparency = 1 }):Play()
			end
		end)
		Debris:AddItem(p, 3.4)
	end
end

Fx.OnClientEvent:Connect(function(kind, cf, size, mat)
	if typeof(cf) ~= "CFrame" or typeof(size) ~= "Vector3" then
		return
	end
	local stone = mat == "stone"
	if kind == "upgrade" then
		dust(cf, size, DUST_STONE, 70)
		sound(Shared.Sounds.UpgradeHit, cf.Position, 0.9, 1)
		sound(Shared.Sounds.UpgradeStone, cf.Position, 0.8, 1)
	elseif kind == "place" then
		dust(cf, size * Vector3.new(1, 0.5, 1), stone and DUST_STONE or DUST_WOOD, 16)
		sound(Shared.Sounds.Place, cf.Position, 0.7, 1.05)
	elseif kind == "hit" then
		dust(cf, size * 0.6, stone and DUST_STONE or DUST_WOOD, 10)
		sound(Shared.Sounds.UpgradeHit, cf.Position, 0.8, stone and 0.9 or 1.1)
		redUntil = os.clock() + 0.15
	elseif kind == "demolish" then
		shatter(cf, size, mat)
		dust(cf, size, stone and DUST_STONE or DUST_WOOD, 50)
		sound(stone and Shared.Sounds.BreakStone or Shared.Sounds.BreakWood, cf.Position, 0.9, 1)
	end
end)

RunService:BindToRenderStep("BuildingPlan", Enum.RenderPriority.Camera.Value + 1, function()
	if wheelOpen then
		if not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
			closeWheel(true)
			return
		end
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
		local camera = Workspace.CurrentCamera
		if wheelLook and camera.CameraType ~= Enum.CameraType.Scriptable then
			local focus = camera.Focus.Position
			local dist = (camera.CFrame.Position - focus).Magnitude
			camera.CFrame = CFrame.new(focus) * wheelLook * CFrame.new(0, 0, dist)
		end
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if mode == "plan" and root then
		updatePlan(root)
		refreshHud()
		if ghost and ghost.Parent ~= fxFolder then
			ghost.Parent = fxFolder
		end
	elseif mode == "hammer" and root then
		updateHammer(root)
		refreshHud()
		if ghost and ghost.Parent then
			ghost.Parent = nil
		end
	else
		if ghost and ghost.Parent then
			ghost.Parent = nil
		end
		hammerLight.Enabled = false
	end
end)
