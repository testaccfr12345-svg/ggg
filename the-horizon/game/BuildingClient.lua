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

local Costs = require(Building:WaitForChild("Costs"))
local Bridge = require(Building:WaitForChild("ClientBridge"))
local Repair = Building:WaitForChild("Repair")

local SNAP = 3.5
local CROSS_PENALTY = 1.5
local STICKY = 0.35
local TAKEN = { ["Something is already built there"] = true, ["There's already a wall on this edge"] = true, ["There's already a platform here"] = true, ["A raised platform is already there"] = true }
local GHOST_OK = Color3.fromRGB(86, 176, 255)
local GHOST_BAD = Color3.fromRGB(255, 76, 70)
local GREY = Color3.fromRGB(170, 170, 170)
local STATUS_OK = Color3.fromRGB(132, 214, 120)
local STATUS_BAD = Color3.fromRGB(246, 104, 92)
local STATUS_INFO = Color3.fromRGB(190, 188, 182)

local reg = Shared.newRegistry()
for _, m in buildings:GetChildren() do
	reg:add(m)
end
-- (2026-12-03) a piece on a raft that moored somewhere new: its CF changes - snapping uses where it now is
-- (2026-12-05, scan: one watch per piece - a piece streamed out and back in got another each time, never let go)
local following = {}
local function follow(m)
	if following[m] then
		return
	end
	following[m] = m:GetAttributeChangedSignal("CF"):Connect(function()
		if m.Parent == buildings then
			reg:add(m)
		end
	end)
end
for _, m in buildings:GetChildren() do
	follow(m)
end
buildings.ChildAdded:Connect(function(m)
	reg:add(m)
	follow(m)
end)
buildings.ChildRemoved:Connect(function(m)
	reg:remove(m)
	local c = following[m]
	if c then
		c:Disconnect()
		following[m] = nil
	end
end)

local selected = "WoodFoundation"
local rot = 0
local equipped, mode = nil, nil
local placing = false
local current = { socket = nil, free = false, ok = false, reason = nil }
local lastSocket = nil
local flashText, flashUntil = nil, 0
local hammerPiece, hammerUpgradable = nil, false
local lastHammer, redUntil = 0, 0

local fxFolder = Instance.new("Folder")
fxFolder.Name = "BuildGhost"
fxFolder.Parent = Workspace
local predicted = Instance.new("Folder")
predicted.Name = "Predicted"
predicted.Parent = fxFolder

local ghost, ghostId, ghostOk, highlight = nil, nil, nil, nil
local ghostParts, ghostLegs = {}, {}

local function styleGhost(p)
	-- (UPDATE 148, user: "why it doesnt show blue when i come to place it" - a merged piece's mesh wears its wood as a
	-- SurfaceAppearance, which covers the ghost's blue / red; the ghost drops it)
	local sa = p:FindFirstChildOfClass("SurfaceAppearance")
	if sa then
		sa:Destroy()
	end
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
	local template = Pieces:FindFirstChild(id) -- (2026-12-05, scan: no template for it - nothing shown, no error each frame)
	if not template then
		ghost, ghostId = nil, id
		return
	end
	ghost = template:Clone()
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
	-- (2026-12-04, user: "center the cursor for the mobile players in middle so the cursor cant move") a phone / tablet (touch, no mouse): the middle of the screen, like first person
	local mouse = camera.ViewportSize / 2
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

-- (2026-12-04, user: "i cant build on the boat while its moving") standing on a raft that sails, building works in the
-- frame the raft last moored in (its builds' CF attributes are kept in it): the aim, you and the camera are mapped into
-- it by M = RaftFrame * RootPart:Inverse(), the piece is checked there (Shared.space = that raft), and the ghost is shown
-- back where the raft is now (M:Inverse()). The server is told which raft.
local function sailSpace(root) -- -> raft, M (or nil)
	for _, raft in game:GetService("CollectionService"):GetTagged("Raft") do
		local f, rp = raft:GetAttribute("RaftFrame"), raft:FindFirstChild("RootPart")
		if raft:GetAttribute("Moored") ~= true and typeof(f) == "CFrame" and rp then
			local M = f * rp.CFrame:Inverse()
			Shared.space = raft
			local on = Shared.raftAt(M * root.Position)
			Shared.space = nil
			if on == raft then
				return raft, M
			end
		end
	end
	return nil
end

local function updatePlan(root)
	Shared.space = nil
	local d = Shared.Pieces[selected]
	local camera = Workspace.CurrentCamera
	setGhost(selected)
	local origin, dir, res = aim(player.Character)
	local hitT = res and (res.Position - origin).Magnitude or 60
	local hitPos = res and res.Position or origin + dir * 60
	local raft, M = sailSpace(root)
	if not M then
		-- (2026-12-04, user video 07_46_34: a wall on a raft platform's edge red "Something is already built there", then
		-- fine, then red again - "bec the boat floats ... the snap gets under platform") moored, this screen rocks the raft
		-- and its builds on the swell round its grid (BoatClient; its RootPart is at RaftFrame on the server), so the
		-- platform rose into the wall's space where it was checked, at the still grid. Standing on it, the aim, the check
		-- and the ghost go with the raft where it's shown, as while it sails - the piece itself is placed as before (no
		-- raft sent: the server's grid is where it's moored)
		for _, r in game:GetService("CollectionService"):GetTagged("Raft") do
			local f, rp = r:GetAttribute("RaftFrame"), r:FindFirstChild("RootPart")
			if r:GetAttribute("Moored") == true and typeof(f) == "CFrame" and rp and Shared.raftAt(root.Position) == r then
				M = f * rp.CFrame:Inverse()
				break
			end
		end
	end
	local real = M and M:Inverse() or CFrame.identity
	local me = root.Position
	if M then
		origin, dir, hitPos, me = M * origin, M:VectorToWorldSpace(dir), M * hitPos, M * root.Position
		Shared.space = raft
	end
	local ctx = { origin = me, exclude = { fxFolder }, space = raft, real = M and real or nil }

	local scored = {}
	local onGround = d.cat == "foundation" and d.shape == "square" and res and res.Instance == Workspace.Terrain and not raft
	for _, s in Shared.candidates(d, reg, me, Shared.REACH + 16) do
		local score = aimScore(Shared.aimPoly(d, Shared.pivot(d, s, rot)), origin, dir, hitT, hitPos)
		if onGround then
			local l = s:PointToObjectSpace(hitPos)
			if math.max(math.abs(l.X), math.abs(l.Z)) > Shared.G / 2 + 0.25 then
				score = math.huge
			end
		end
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
	local best, taken = nil, nil
	for i = 1, math.min(#scored, 8) do
		local s = scored[i]
		if best and s.score > best + 1 then
			break
		end
		local o, r, l = Shared.check(d, s.socket, rot, reg, ctx)
		if o then
			socket, ok, reason, legs = s.socket, o, r, l
			break
		elseif TAKEN[r] then
			taken = taken or r
		elseif not best then
			best, socket, reason = s.score, s.socket, r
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
		local look = M and M:VectorToWorldSpace(camera.CFrame.LookVector) or camera.CFrame.LookVector
		local yaw = math.atan2(-look.X, -look.Z) + rot * math.pi / 2
		if d.cat == "foundation" and res and res.Instance == Workspace.Terrain and not raft then
			free = true
			local at
			at, yaw = Shared.gridSnap(reg, d, res.Position, yaw)
			local fit, why = Shared.fitFree(d, at, yaw)
			if fit then
				socket = fit
				ok, reason, legs = Shared.check(d, fit, 0, reg, ctx)
			else
				reason = why
			end
			cf = fit or CFrame.new(at + Vector3.new(0, d.D, 0)) * CFrame.Angles(0, yaw, 0)
		else
			cf = CFrame.new(hitPos) * CFrame.Angles(0, yaw, 0)
			if d.cat == "foundation" or d.cat == "floor" then
				cf += Vector3.new(0, d.D, 0)
			end
			reason = taken or Shared.needs(d)
		end
	end
	ghost:PivotTo(real * cf)
	setLegs(d, real * cf, ok and legs or nil)
	paint(ok)
	current.socket, current.free, current.ok, current.reason = socket, free, ok, reason
	current.raft = raft
	current.legs, current.onRaft = ok and legs or nil, M ~= nil
	current.stab = socket and Shared.stabilityAt(reg, d, socket, free and 0 or rot) or nil
	Shared.space = nil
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
	local m = res and not (player.Character and player.Character:GetAttribute("Trapped")) and pieceOf(res.Instance)
	if m and m.Parent == deployables then
		local id = m:GetAttribute("Deployable") or ""
		local dd = DeployDefs[id]
		local tpl = DeployTemplates:FindFirstChild(id)
		local inReach = (res.Position - root.Position).Magnitude <= Shared.REACH
		hammerPiece, hammerUpgradable = inReach and m or nil, false
		local c = os.clock() < redUntil and GHOST_BAD or GREY
		hammerLight.Adornee = m
		hammerLight.FillColor, hammerLight.OutlineColor = c, c
		hammerLight.Enabled = true
		current.hammerDef = dd and { name = dd.name, image = tpl and tpl:GetAttribute("Icon") or "" } or nil
		current.hammerStab = nil
		if not inReach then
			current.hammerStatus, current.hammerColor = "Too far away", STATUS_BAD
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
	-- (a piece on a raft that sails: its CF is in the frame the raft moored in - you mapped into it too)
	local me = root.Position
	if m:GetAttribute("OnRaft") then
		local raft, M = sailSpace(root)
		if raft and raft:GetAttribute("RaftId") == m:GetAttribute("OnRaft") then
			me = M * root.Position
		end
	end
	local inReach = (Shared.center(d, Shared.pivot(d, socket, m:GetAttribute("Rot") or 0)) - me).Magnitude
		<= Shared.REACH
	local to = Shared.Upgrades[d.id]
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
		current.hammerStatus, current.hammerColor = "Can be upgraded to " .. Shared.Pieces[to].mat, STATUS_OK
	elseif d.mat == "metal" then
		current.hammerStatus, current.hammerColor = "Already metal", STATUS_INFO
	else
		current.hammerStatus, current.hammerColor = "Can't be upgraded", STATUS_INFO
	end
end

-- (2026-12-02: the hammer's swing - the first-person tap + the user's Hammer Swing in third person -
-- ToolViewModelClient's ReplicatedStorage.BuildHammerSwing; the Building Plan has the same (user: "link the hammer with
-- the building plan so when I build this plays"). false while the swing cools down (0.75 s) - then nothing happens, so
-- that's the cooldown of placing / hitting / upgrading too. The action is sent as the head lands (HIT_DELAY - the tap's
-- 0.42 clip time at 1.25x), so its dust and sound come with the hit.)
local HIT_DELAY = 0.42 / 1.25
local function swing()
	if player:GetAttribute("Sleeping") then
		return false
	end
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

local notify = nil
task.spawn(function()
	local module = ReplicatedStorage:WaitForChild("Notification", 30)
	if module then
		local ok, fn = pcall(require, module)
		if ok and type(fn) == "function" then
			notify = fn
		end
	end
end)

local function flash(text, loud)
	flashText, flashUntil = text, os.clock() + 1.6
	if loud and notify then
		notify(text)
	end
end

local PREDICT_TIME, PREDICT_FADE = 1.5, 0.25
local pending, heard = {}, {}
local predict

local function dropPredicted(model)
	if not model.Parent or model:GetAttribute("Matched") or model:GetAttribute("Dropped") then
		return
	end
	model:SetAttribute("Dropped", true)
	for _, x in model:GetDescendants() do
		if (x:IsA("BasePart") or x:IsA("Decal")) and x.Transparency < 1 then
			TweenService:Create(x, TweenInfo.new(PREDICT_FADE, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1 }):Play()
		end
	end
	Debris:AddItem(model, PREDICT_FADE + 0.05)
end

local function clearPredicted()
	for _, model in predicted:GetChildren() do
		dropPredicted(model)
	end
end

local function place()
	if mode ~= "plan" then
		return
	end
	if current.ok and current.socket then
		if swing() then
			local id, socket, r, free, raft = selected, current.socket, rot, current.free, current.raft
			local legs, onRaft = current.legs, current.onRaft
			task.delay(HIT_DELAY, function()
				Place:FireServer(id, socket, r, free, raft)
				local entry = { t = os.clock() }
				table.insert(pending, entry)
				if equipped and not onRaft and predict then
					entry.model, entry.heard = predict(id, socket, r, legs)
				end
			end)
		end
	else
		flash(current.reason or "Can't build there")
	end
end

local function unequip()
	equipped, mode = nil, nil
	placing = false
	hammerLight.Enabled = false
	hammerPiece, hammerUpgradable = nil, false
	if ghost then
		ghost.Parent = nil
	end
	clearPredicted()
end

local function setMode()
	if equipped then
		mode = placing and "plan" or "hammer"
	end
end

local hooked = {}
local function hookTool(tool)
	if not tool:IsA("Tool") or hooked[tool] or tool.Name ~= Shared.HAMMER then
		return
	end
	hooked[tool] = true
	tool.Equipped:Connect(function()
		equipped = tool
		setMode()
	end)
	tool.Unequipped:Connect(function()
		if equipped == tool then
			unequip()
		end
	end)
	tool.Activated:Connect(function()
		if mode ~= "hammer" or Bridge.deploying then
			return
		end
		swing()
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

local function hookDeath(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid then
		humanoid.Died:Connect(clearPredicted)
	end
end

watch(player:WaitForChild("Backpack"))
player.CharacterAdded:Connect(function(character)
	watch(character)
	watch(player:WaitForChild("Backpack"))
	hookDeath(character)
end)
player.CharacterRemoving:Connect(clearPredicted)
if player.Character then
	watch(player.Character)
	task.spawn(hookDeath, player.Character)
end

Place.OnClientEvent:Connect(function(kind, info, id)
	if kind == "Placed" or kind == "Denied" then
		local now = os.clock()
		while pending[1] and now - pending[1].t > PREDICT_TIME * 2 do
			table.remove(pending, 1)
		end
		local entry = table.remove(pending, 1)
		if entry and kind == "Denied" then
			if entry.model then
				dropPredicted(entry.model)
			end
			local i = entry.heard and table.find(heard, entry.heard)
			if i then
				table.remove(heard, i)
			end
		end
	end
	if kind == "Denied" and typeof(info) == "string" then
		local inv = player:FindFirstChildOfClass("PlayerGui") and player.PlayerGui:FindFirstChild("HorizonInventoryUI")
		local toast = inv and inv:FindFirstChild("ShowToast")
		if toast then
			flash(info)
			toast:Fire(type(id) == "string" and id or nil, info)
		else
			flash(info, true)
		end
	end
end)

local pieceIds = setmetatable({}, { __mode = "k" })
local nextPieceId = 0
local function pieceId(model)
	local id = pieceIds[model]
	if not id then
		nextPieceId += 1
		id = nextPieceId
		pieceIds[model] = id
	end
	return id
end

local function act(remote, model)
	if mode ~= "hammer" or not model or model ~= hammerPiece or model.Parent ~= buildings then
		return
	end
	if swing() then
		task.delay(HIT_DELAY, function()
			remote:FireServer(model)
		end)
	end
end

Bridge.start = function(id)
	if not Shared.Pieces[id] then
		return
	end
	if id ~= selected then
		selected = id
		rot = 0
	end
	placing = true
	setMode()
end

Bridge.cancel = function()
	placing = false
	setMode()
end

Bridge.rotate = function()
	if mode == "plan" then
		rot = (rot + 1) % Shared.rotSteps(Shared.Pieces[selected])
	end
end

Bridge.place = function()
	place()
end

Bridge.stability = function()
	if mode ~= "plan" then
		return 0
	end
	return current.stab or 0
end

Bridge.blockReason = function()
	if mode ~= "plan" then
		return ""
	end
	if flashText and os.clock() < flashUntil then
		return flashText
	end
	if current.ok then
		return ""
	end
	return current.reason or "Can't build there"
end

Bridge.looked = function()
	local m = hammerPiece
	if mode ~= "hammer" or not m or (m.Parent ~= buildings and m.Parent ~= deployables) then
		return nil
	end
	if m.Parent == deployables then
		local dd = DeployDefs[m:GetAttribute("Deployable") or ""]
		if not dd then
			return nil
		end
		local maxHealth = Costs.MAX_HEALTH[dd.mat] or 250
		return {
			Id = pieceId(m),
			Model = m,
			Name = dd.name,
			Stone = false,
			Structure = false,
			Furniture = true,
			CanPickUp = dd.item ~= nil,
			Health = maxHealth,
			MaxHealth = maxHealth,
			RepairMaterial = Costs.MATERIAL[dd.mat] or "Planks",
		}
	end
	local id = m:GetAttribute("Piece")
	local d = Shared.Pieces[id or ""]
	if not d then
		return nil
	end
	local name, stone, structure = Costs.uiName(id)
	local maxHealth = tonumber(m:GetAttribute("MaxHealth")) or Costs.MAX_HEALTH[d.mat] or 250
	local health = tonumber(m:GetAttribute("Health")) or maxHealth
	local upgradeCost, upgradeMaterial = nil, nil
	local upgradeTo = Costs.upgradeTo(id)
	if upgradeTo then
		local material, amount = Costs.place(upgradeTo)
		upgradeCost, upgradeMaterial = amount, material
	end
	local fallback = Costs.MATERIAL[d.mat] or "Metal"
	local repairMaterial, repairCost = Costs.repair(id, health, maxHealth)
	local refundMaterial, refund = Costs.refund(id)
	return {
		Id = pieceId(m),
		Model = m,
		Name = name,
		Stone = stone,
		Structure = structure,
		Health = health,
		MaxHealth = maxHealth,
		UpgradeCost = upgradeCost,
		UpgradeMaterial = upgradeMaterial,
		RepairCost = repairCost,
		RepairMaterial = repairMaterial or fallback,
		Refund = refund,
		RefundMaterial = refundMaterial or fallback,
	}
end

Bridge.upgrade = function(model)
	act(Upgrade, model)
end

Bridge.repair = function(model)
	act(Repair, model)
end

-- (UPDATE 286) a placed thing picked up / broken with the hammer goes from this screen at once (and its item line
-- shows); it comes back if the server says no (Denied) or hasn't taken it in 2.5 s
local hiddenDeploy = {}
local function hideDeploy(model, item)
	local parts = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
			table.insert(parts, d)
		end
	end
	local h = { parts = parts, item = item }
	hiddenDeploy[model] = h
	local feed = item and player.PlayerGui:FindFirstChild("HorizonItemFeed")
	local e = feed and feed:FindFirstChild("ItemFeedPredict")
	if e then
		e:Fire(item, 1)
	end
	task.delay(2.5, function()
		if hiddenDeploy[model] == h then
			hiddenDeploy[model] = nil
			for _, p in ipairs(parts) do
				p.LocalTransparencyModifier = 0
			end
		end
	end)
end
Place.OnClientEvent:Connect(function(kind)
	if kind ~= "Denied" then
		return
	end
	for model, h in pairs(hiddenDeploy) do
		hiddenDeploy[model] = nil
		for _, p in ipairs(h.parts) do
			p.LocalTransparencyModifier = 0
		end
		local feed = h.item and player.PlayerGui:FindFirstChild("HorizonItemFeed")
		local e = feed and feed:FindFirstChild("ItemFeedCancel")
		if e then
			e:Fire(h.item)
		end
	end
end)

Bridge.destroy = function(model)
	if model and model.Parent == deployables then
		if mode == "hammer" and model == hammerPiece and swing() then
			task.delay(HIT_DELAY, function()
				DeployFolder.Deploy:FireServer("Break", model)
				if not model:GetAttribute("Caught") then
					hideDeploy(model, nil)
				end
			end)
		end
		return
	end
	act(Demolish, model)
end

Bridge.pickup = function(model)
	if mode == "hammer" and model and model == hammerPiece and model.Parent == deployables and not player:GetAttribute("Sleeping") then
		DeployFolder.Deploy:FireServer("PickUp", model)
		local d = DeployDefs[model:GetAttribute("Deployable") or ""]
		local mine = not model:GetAttribute("Owner") or model:GetAttribute("Owner") == player.UserId
		local wet = (model:GetAttribute("WaterCups") or 0) > 0 or (model:GetAttribute("Buckets") or 0) > 0
		if d and d.item and mine and not wet and not model:GetAttribute("Caught") and (not shared.InvRoom or shared.InvRoom(d.item, 1)) then
			hideDeploy(model, d.item)
		end
	end
end

local DUST = {
	wood = Color3.fromRGB(176, 146, 108),
	stone = Color3.fromRGB(196, 190, 178),
	metal = Color3.fromRGB(128, 96, 78),
}
local BITS = {
	wood = { Shared.Roles.Plank, Shared.Roles.PlankB, Shared.Roles.Beam },
	stone = { Shared.Roles.Stone, Shared.Roles.StoneB, Shared.Roles.Mortar },
	metal = { Shared.Roles.Sheet, Shared.Roles.SheetB, Shared.Roles.Steel },
}
local BREAK = { wood = Shared.Sounds.BreakWood, stone = Shared.Sounds.BreakStone, metal = Shared.Sounds.BreakMetal }
local PLACE = { wood = Shared.Sounds.PlaceWood, stone = Shared.Sounds.PlaceStone, metal = Shared.Sounds.PlaceMetal }
local DOOR = {
	wood = { doorOpen = Shared.Sounds.DoorOpenWood, doorClose = Shared.Sounds.DoorCloseWood },
	metal = { doorOpen = Shared.Sounds.DoorOpenMetal, doorClose = Shared.Sounds.DoorCloseMetal },
}
local DOOR_DELAY = { doorOpen = 0, doorClose = 0.3 }
local rng = Random.new()
-- (UPDATE 287) the door sounds this screen already played for your own E - the server's copy is skipped
local doorSoundSkip = {}
local function skipDoorSound(kind, pos)
	local now = os.clock()
	for i = #doorSoundSkip, 1, -1 do
		local s = doorSoundSkip[i]
		if now > s.untilT then
			table.remove(doorSoundSkip, i)
		elseif s.kind == kind and (s.pos - pos).Magnitude < 8 then
			table.remove(doorSoundSkip, i)
			return true
		end
	end
	return false
end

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
	local roles = BITS[mat] or BITS.wood
	local count = math.clamp(math.floor(size.X * size.Y * size.Z / 14), 10, 26)
	for _ = 1, count do
		local p = Instance.new("Part")
		if mat == "stone" then
			p.Size = Vector3.new(rng:NextNumber(0.8, 1.7), rng:NextNumber(0.6, 1.1), rng:NextNumber(0.6, 1.1))
		elseif mat == "metal" then
			p.Size = Vector3.new(rng:NextNumber(1.2, 2.6), rng:NextNumber(0.06, 0.12), rng:NextNumber(0.8, 1.8))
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

local function breakApart(template, pivot, cf, size)
	local pieces = {}
	for _, d in template:GetDescendants() do
		if d:IsA("MeshPart") and d.Transparency < 1 then
			table.insert(pieces, d)
		end
	end
	if #pieces == 0 then
		return false
	end
	local base = template:GetPivot()
	local function fling(src, at, newSize)
		local p = src.Parent and src:Clone() or src
		for _, c in p:GetChildren() do
			if not c:IsA("SurfaceAppearance") then
				c:Destroy()
			end
		end
		if newSize then
			p.Size = newSize
		end
		p.Anchored = false
		p.CanCollide = true
		p.CanQuery = false
		p.CanTouch = false
		p.CFrame = at
		p.Parent = fxFolder
		local off = at.Position - cf.Position
		local out = Vector3.new(off.X, 0, off.Z)
		out = out.Magnitude > 0.01 and out.Unit or Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit
		p.AssemblyLinearVelocity = out * rng:NextNumber(5, 14) + Vector3.new(0, rng:NextNumber(6, 14), 0)
		p.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(-8, 8), rng:NextNumber(-8, 8))
		task.delay(2.4, function()
			if p.Parent then
				TweenService:Create(p, TweenInfo.new(0.8), { Transparency = 1 }):Play()
			end
		end)
		Debris:AddItem(p, 3.4)
	end
	if template.Name == "Campfire" or template.Name == "CookingPot" then
		local CHUNK = {
			["campfire stones"] = "stone",
			["cooking pot stones"] = "stone",
			["campfire sticks"] = "FxCampStick",
			["cooking pot sticks"] = "FxPotStick",
		}
		for _, src in pieces do
			local at = pivot * base:ToObjectSpace(src.CFrame)
			local v = CHUNK[src.Name]
			if not v then
				fling(src, at)
			else
				local stone = v == "stone"
				local s = src.Size
				local n = stone and math.clamp(math.floor(math.pi * 0.76 * (s.X + s.Z) / 2 / (1.1 * s.Y) + 0.5), 6, 22)
					or math.clamp(math.floor(s.Y * 1.8 + 0.5), 4, 10)
				local k0 = stone and s.Y or math.clamp(s.Y / 3.4, 0.6, 1)
				for i = 1, n do
					local p = Instance.new("Part")
					local k = rng:NextNumber(0.85, 1.15)
					if stone then
						p.Size = Vector3.new(1.1 * rng:NextNumber(0.8, 1.25), 0.77 * k, 0.92 * rng:NextNumber(0.8, 1.25)) * k0
						p.Material = Enum.Material.Slate
						p.MaterialVariant = "FxCampStone"
					else
						p.Shape = Enum.PartType.Cylinder
						p.Size = Vector3.new(2.6 * rng:NextNumber(0.8, 1.25), 0.34 * k, 0.34 * k) * k0
						p.Material = Enum.Material.Wood
						p.MaterialVariant = v
					end
					p.Color = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(196, 192, 186), rng:NextNumber())
					p.TopSurface = Enum.SurfaceType.Smooth
					p.BottomSurface = Enum.SurfaceType.Smooth
					local a = (i + rng:NextNumber(-0.3, 0.3)) / n * math.pi * 2
					local off = stone and Vector3.new(math.cos(a) * s.X * 0.38, 0, math.sin(a) * s.Z * 0.38)
						or Vector3.new(rng:NextNumber(-0.25, 0.25) * s.X, rng:NextNumber(-0.35, 0.35) * s.Y, rng:NextNumber(-0.25, 0.25) * s.Z)
					fling(p, at * CFrame.new(off) * CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28)))
				end
			end
		end
		return true
	end
	for _, src in pieces do
		if math.max(src.Size.X, src.Size.Y, src.Size.Z) <= 1.6 then
			fling(src, pivot * base:ToObjectSpace(src.CFrame))
		end
	end
	local count = math.clamp(math.floor(size.X * size.Y * size.Z / 14), 10, 26)
	for _ = 1, count do
		local offset = Vector3.new(
			rng:NextNumber(-0.5, 0.5) * size.X,
			rng:NextNumber(-0.5, 0.5) * size.Y,
			rng:NextNumber(-0.5, 0.5) * size.Z
		)
		fling(pieces[rng:NextInteger(1, #pieces)],
			cf * CFrame.new(offset) * CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28)),
			Vector3.new(rng:NextNumber(0.6, 1.6), rng:NextNumber(0.15, 0.4), rng:NextNumber(0.3, 0.9)))
	end
	return true
end

local function placeFx(cf, size, mat)
	dust(cf, size * Vector3.new(1, 0.5, 1), DUST[mat] or DUST.wood, 16)
	if PLACE[mat] then
		sound(PLACE[mat], cf.Position, 0.8, rng:NextNumber(0.95, 1.05))
	else
		sound(Shared.Sounds.Place, cf.Position, 0.7, 1.05)
	end
end

local function heardOwn(pos, mat)
	local now = os.clock()
	for i = #heard, 1, -1 do
		if now - heard[i].t > PREDICT_TIME * 2 then
			table.remove(heard, i)
		end
	end
	local best, bestD = nil, 10
	for i, h in heard do
		local dist = (h.pos - pos).Magnitude
		if h.mat == mat and dist < bestD then
			best, bestD = i, dist
		end
	end
	if best then
		table.remove(heard, best)
		return true
	end
	return false
end

predict = function(id, socket, r, legs)
	local d = Shared.Pieces[id]
	local template = Pieces:FindFirstChild(id)
	if not (d and template) then
		return nil
	end
	local model = template:Clone()
	local cf = Shared.pivot(d, socket, r)
	local shift = 0
	if d.cat == "wall" then
		cf += Vector3.new(0, Shared.wallLift(socket), 0)
	elseif d.cat == "door" then
		cf -= Vector3.new(0, Shared.platformDrop(reg, cf.Position), 0)
	elseif d.cat == "roof" then
		local lift
		lift, shift = Shared.roofSkin(cf)
		cf += Vector3.new(0, lift, 0)
	end
	model:PivotTo(cf)
	if shift ~= 0 then
		for _, p in model:GetChildren() do
			if p:IsA("MeshPart") and not string.find(p.Name, "__Eave") then
				p.CFrame += cf.RightVector * shift
			end
		end
	end
	for _, leg in legs or {} do
		Shared.makeLeg(d, socket, leg).Parent = model
	end
	for _, x in model:GetDescendants() do
		if x:IsA("BasePart") then
			if x.Name == "Collider" then
				x:Destroy()
			else
				x.Anchored = true
				x.CanCollide = false
				x.CanQuery = false
				x.CanTouch = false
			end
		elseif x:IsA("ProximityPrompt") then
			x:Destroy()
		end
	end
	model:SetAttribute("Piece", id)
	model:SetAttribute("CF", socket)
	model.Parent = predicted
	task.delay(PREDICT_TIME, dropPredicted, model)
	local bcf, size = model:GetBoundingBox()
	placeFx(bcf, size, d.mat)
	local h = { pos = bcf.Position, mat = d.mat, t = os.clock() }
	table.insert(heard, h)
	return model, h
end

Fx.OnClientEvent:Connect(function(kind, cf, size, mat, deployKind, pivot)
	if typeof(cf) ~= "CFrame" or typeof(size) ~= "Vector3" then
		return
	end
	local metal = mat == "metal"
	local tint = DUST[mat] or DUST.wood
	if kind == "upgrade" then
		dust(cf, size, tint, metal and 40 or 70)
		sound(metal and Shared.Sounds.UpgradeMetal or Shared.Sounds.UpgradeStone, cf.Position, 0.9, rng:NextNumber(0.97, 1.03))
	elseif kind == "place" then
		if not heardOwn(cf.Position, mat) then
			placeFx(cf, size, mat)
		end
	elseif kind == "hit" then
		dust(cf, size * 0.6, tint, metal and 5 or 10)
		if metal then
			sound(Shared.Sounds.HitMetal, cf.Position, 0.7, rng:NextNumber(0.95, 1.08))
		else
			sound(Shared.Sounds.UpgradeHit, cf.Position, 0.8, mat == "stone" and 0.9 or 1.1)
		end
		redUntil = os.clock() + 0.15
	elseif kind == "demolish" then
		local templates = DeployFolder:FindFirstChild("Templates")
		local template = type(deployKind) == "string" and typeof(pivot) == "CFrame" and templates and templates:FindFirstChild(deployKind)
		if not (template and breakApart(template, pivot, cf, size)) then
			shatter(cf, size, mat)
		end
		dust(cf, size, tint, metal and 30 or 50)
		sound(BREAK[(DeployDefs[deployKind] or {}).snd or mat] or BREAK.wood, cf.Position, 0.9, 1)
	elseif kind == "doorOpen" or kind == "doorClose" then
		local id = DOOR[mat] and DOOR[mat][kind]
		if id and not skipDoorSound(kind, cf.Position) then
			task.delay(DOOR_DELAY[kind], sound, id, cf.Position, 0.8, rng:NextNumber(0.96, 1.04))
		end
	end
end)

-- (UPDATE 287, bad ping) E on a door or a gate swings it on this screen at once (a door's sound too); the server still
-- opens it for everyone - its own swing takes over once it has caught up, or it swings back after 4 s if the server
-- didn't move it. Doors on a sailing raft swing by their raft welds: those still wait for the server.
local DOOR_ANGLE, DOOR_TIME = -100, 0.45 -- (BuildingServer's DOOR_OPEN / DOOR_TWEEN)
local GATE_ANGLE, GATE_TIME = math.rad(95), 1.6 -- (DeployServer's OPEN_ANGLE / SWING)
local DOOR_WAIT = 4
local doorPred, gatePred = {}, {}
local gateClosed = setmetatable({}, { __mode = "k" })
-- (what swings here is a stand-in on this screen only, the real door hidden behind it: the server's swing moves the real
-- parts as it arrives, late, which would otherwise jump the door back first. Opening, the real one stops blocking you here
-- straight away too.)
local function standIn(parts, frame, opening)
	local list, solid = {}, {}
	for _, part in parts do
		if part.Transparency < 1 then
			local copy = part:Clone()
			for _, d in copy:GetChildren() do
				if not (d:IsA("Decal") or d:IsA("Texture") or d:IsA("SurfaceAppearance") or d:IsA("SpecialMesh")) then
					d:Destroy()
				end
			end
			copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CanTouch = true, false, false, false
			copy.Parent = Workspace.CurrentCamera
			table.insert(list, { real = part, copy = copy, off = frame:ToObjectSpace(part.CFrame) })
		end
		part.LocalTransparencyModifier = 1
		if opening and part.CanCollide then
			solid[part] = true
			part.CanCollide = false
		end
	end
	return { list = list, parts = parts, solid = solid }
end
local function endStandIn(s)
	for _, c in s.list do
		c.copy:Destroy()
	end
	for _, part in s.parts do
		part.LocalTransparencyModifier = 0
	end
	for part in s.solid do
		part.CanCollide = true
	end
end
local function moveStandIn(s, frame)
	for _, c in s.list do
		c.copy.CFrame = frame * c.off
	end
end
local function doorAngle(p, now)
	local u = math.clamp((now - p.at) / DOOR_TIME, 0, 1)
	return p.from + (p.to - p.from) * (1 - (1 - u) * (1 - u)) -- (Quad Out)
end
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt, who)
	if who ~= player or (prompt.ActionText ~= "Open" and prompt.ActionText ~= "Close") then
		return
	end
	local now = os.clock()
	local model = prompt:FindFirstAncestorOfClass("Model")
	while model and model.Parent ~= buildings do
		model = model:FindFirstAncestorOfClass("Model")
	end
	local swing = model and model:FindFirstChild("Swing")
	local d = swing and Shared.Pieces[model:GetAttribute("Piece") or ""]
	if d and d.cat == "door" and not model:GetAttribute("OnRaft") then
		local old = doorPred[model]
		local open = if old then old.to == 0 else prompt.ActionText == "Open"
		local p = old
		if not p then
			-- (the hinge the way BuildingServer's setupDoor works it out; every part but the Root swings round it)
			p = { swing = swing, v0 = swing.Value, prompt = prompt }
			p.hinge = (Shared.pivot(d, model:GetAttribute("CF"), model:GetAttribute("Rot") or 0) - Vector3.new(0, model:GetAttribute("Drop") or 0, 0)) * CFrame.new(-2.35, 0, 0)
			local parts = {}
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") and part.Name ~= "Root" then
					table.insert(parts, part)
				end
			end
			p.stand = standIn(parts, p.hinge * CFrame.Angles(0, math.rad(swing.Value), 0), open)
		end
		p.from = old and doorAngle(old, now) or swing.Value
		p.to = open and DOOR_ANGLE or 0
		p.at = now
		doorPred[model] = p
		prompt.ActionText = open and "Close" or "Open"
		local kind = open and "doorOpen" or "doorClose"
		local id = DOOR[d.mat] and DOOR[d.mat][kind]
		if id then
			task.delay(DOOR_DELAY[kind], sound, id, p.hinge.Position, 0.8, rng:NextNumber(0.96, 1.04))
			table.insert(doorSoundSkip, { kind = kind, pos = p.hinge.Position, untilT = now + DOOR_WAIT })
		end
		return
	end
	local gate = prompt.Parent and prompt.Parent.Name == "PromptPart" and prompt.Parent.Parent
	if not (gate and game:GetService("CollectionService"):HasTag(gate, "HighGate")) or gatePred[gate] then
		return -- (a gate already swinging here: the server doesn't take E while it swings either)
	end
	local open = gate:GetAttribute("Open") ~= true
	local leaves = {}
	for name, sign in { LeafL = 1, LeafR = -1 } do
		local leaf = gate:FindFirstChild(name)
		local hinge = leaf and leaf:FindFirstChild("Hinge")
		if hinge and hinge:IsA("BasePart") then
			local closed = gateClosed[hinge]
			if not closed then
				closed = open and hinge.CFrame or hinge.CFrame * CFrame.Angles(0, -sign * GATE_ANGLE, 0)
				gateClosed[hinge] = closed
			end
			local mine = {}
			for _, part in leaf:GetDescendants() do
				if part:IsA("BasePart") then
					table.insert(mine, part)
				end
			end
			table.insert(leaves, { sign = sign, closed = closed, stand = standIn(mine, hinge.CFrame, open) })
		end
	end
	if #leaves > 0 then
		gatePred[gate] = { leaves = leaves, open = open, at = now, prompt = prompt }
		prompt.ActionText = open and "Close" or "Open"
	end
end)
RunService.PreRender:Connect(function()
	local now = os.clock()
	for model, p in doorPred do
		local v = p.swing.Value
		if math.abs(v - p.v0) > 0.5 then
			p.moved = true
		end
		if not model.Parent or (p.moved and math.abs(v - p.to) < 0.5 and now - p.at >= DOOR_TIME) then
			doorPred[model] = nil -- (the server's swing is here and the same: the real door again)
			endStandIn(p.stand)
		elseif now - p.at > DOOR_WAIT then
			doorPred[model] = nil
			endStandIn(p.stand)
			p.prompt.ActionText = v < DOOR_ANGLE / 2 and "Close" or "Open"
		else
			moveStandIn(p.stand, p.hinge * CFrame.Angles(0, math.rad(doorAngle(p, now)), 0))
		end
	end
	for gate, p in gatePred do
		if not p.seenAt and (gate:GetAttribute("Open") == true) == p.open then
			p.seenAt = now
		end
		local over = not gate.Parent or (p.seenAt and now - p.seenAt > GATE_TIME + 0.15)
		if over or (not p.seenAt and now - p.at > DOOR_WAIT) then
			gatePred[gate] = nil
			for _, l in p.leaves do
				endStandIn(l.stand)
			end
			if not over then
				p.prompt.ActionText = p.open and "Open" or "Close"
			end
		else
			local u = math.clamp((now - p.at) / GATE_TIME, 0, 1)
			u = u < 0.5 and 2 * u * u or 1 - (2 - 2 * u) ^ 2 / 2 -- (Quad InOut)
			local k = p.open and u or 1 - u
			for _, l in p.leaves do
				moveStandIn(l.stand, l.closed * CFrame.Angles(0, l.sign * GATE_ANGLE * k, 0))
			end
		end
	end
end)

RunService:BindToRenderStep("BuildingPlan", Enum.RenderPriority.Camera.Value + 1, function()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if mode == "plan" and root then
		if hammerLight.Enabled then
			hammerLight.Enabled = false
			hammerPiece, hammerUpgradable = nil, false
		end
		-- (2026-12-05, scan: an error part-way left Shared.space on a raft for every other script using Shared)
		local fine, why = pcall(updatePlan, root)
		Shared.space = nil
		if not fine then
			warn("BuildingClient: " .. tostring(why))
		end
		if ghost and ghost.Parent ~= fxFolder then
			ghost.Parent = fxFolder
		end
	elseif mode == "hammer" and root then
		if not pcall(updateHammer, root) then
			Shared.space = nil
			hammerLight.Enabled = false
			hammerPiece, hammerUpgradable = nil, false
		end
		if ghost and ghost.Parent then
			ghost.Parent = nil
		end
	else
		if ghost and ghost.Parent then
			ghost.Parent = nil
		end
		if hammerLight.Enabled then -- (2026-12-06 lag pass, same results: not switched off again every frame)
			hammerLight.Enabled = false
		end
	end
end)

-- (2026-12-04, user video: a platform built on a sailing raft first showed floating still in the water - left behind
-- where the raft was - and up to a second later jumped onto it) a piece just welded onto a raft (BoatServer's RaftWeld,
-- a Weld whose C0 = where on the raft it goes) isn't carried along on this screen until the server's physics catches
-- up with it; for its first few seconds it's held at its spot on the raft here, every frame - once the engine carries
-- it, it's already there and nothing is moved
do
	local SETTLE = 4
	local settling = {} -- (part -> until)
	buildings.DescendantAdded:Connect(function(d)
		if d.Name == "RaftWeld" and d:IsA("Weld") and d.Parent and d.Parent:IsA("BasePart") then
			settling[d.Parent] = os.clock() + SETTLE
		end
	end)
	RunService.PreRender:Connect(function()
		if not next(settling) then
			return
		end
		local now = os.clock()
		for p, untilT in settling do
			local w = p.Parent and p:FindFirstChild("RaftWeld")
			if now > untilT or not (w and w:IsA("Weld") and w.Part0 and w.Part1 == p) then
				settling[p] = nil
				continue
			end
			local want = w.Part0.CFrame * w.C0 * w.C1:Inverse()
			if (p.Position - want.Position).Magnitude > 0.05 or p.CFrame.LookVector:Dot(want.LookVector) < 0.9999 then
				p.CFrame = want
			end
		end
	end)
end
