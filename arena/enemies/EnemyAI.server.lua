local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SS = game:GetService("ServerStorage")
local PathfindingService = game:GetService("PathfindingService")

local templates = SS:WaitForChild("Enemies")
local folder = workspace:FindFirstChild("Enemies") or Instance.new("Folder")
folder.Name = "Enemies"
folder.Parent = workspace

local CFG = {
	Rookie = {
		health = 80, walk = 8, run = 15, sight = 45, fov = 0.2, hear = 14,
		reach = 4.4, dmg = 8, wind = 0.38, combo = 0.35, recover = 0.5,
		gap = { 0.8, 1.6 }, block = 0.3, notice = 0.6, forget = 8,
	},
}

local enemies = {}

local function now()
	return os.clock()
end

local function setAct(E, act)
	E.act = act
	E.model:SetAttribute("Act", act)
	E.model:SetAttribute("ActAt", workspace:GetServerTimeNow())
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function getTarget(E)
	local best, bestD
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if h and r and h.Health > 0 then
			local d = (r.Position - E.root.Position).Magnitude
			if not bestD or d < bestD then best, bestD = c, d end
		end
	end
	return best, bestD
end

local function canSee(E, c, dist)
	local cfg = E.cfg
	if dist > cfg.sight then return false end
	local head = c:FindFirstChild("Head")
	if not head then return false end
	local to = head.Position - E.head.Position
	if dist > 6 and flat(E.root.CFrame.LookVector).Unit:Dot(flat(to).Unit) < cfg.fov and E.mode == "calm" then return false end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { E.model, folder }
	local hit = workspace:Raycast(E.head.Position, to, params)
	return hit == nil or hit.Instance:IsDescendantOf(c)
end

local function face(E, pos, on)
	E.align.Enabled = on
	E.hum.AutoRotate = not on
	if on then
		local p = E.root.Position
		local look = flat(pos - p)
		if look.Magnitude > 0.1 then E.align.CFrame = CFrame.lookAt(p, p + look) end
	end
end

local function moveTo(E, pos, speed)
	E.hum.WalkSpeed = speed
	E.hum:MoveTo(pos)
end

local function stop(E)
	E.hum:MoveTo(E.root.Position)
	E.path = nil
end

local function followPath(E, goal, speed)
	local t = now()
	if not E.path or t - E.pathAt > 1.2 or (E.pathGoal - goal).Magnitude > 6 then
		E.pathAt, E.pathGoal = t, goal
		local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
		local ok = pcall(function() path:ComputeAsync(E.root.Position, goal) end)
		if ok and path.Status == Enum.PathStatus.Success then
			E.path, E.wp = path:GetWaypoints(), 2
		else
			E.path = nil
		end
	end
	if not E.path then
		moveTo(E, goal, speed)
		return
	end
	local wp = E.path[E.wp]
	if not wp then
		moveTo(E, goal, speed)
		return
	end
	if flat(wp.Position - E.root.Position).Magnitude < 2.5 then
		E.wp += 1
		wp = E.path[E.wp] or wp
	end
	if wp.Action == Enum.PathWaypointAction.Jump then E.hum.Jump = true end
	moveTo(E, wp.Position, speed)
end

local function hitTarget(E)
	local c = E.target
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if not h or not r or h.Health <= 0 or E.dead then return end
	local to = r.Position - E.root.Position
	if to.Magnitude > E.cfg.reach + 0.8 then return end
	if flat(E.root.CFrame.LookVector).Unit:Dot(flat(to).Unit) < 0.35 then return end
	h:TakeDamage(E.cfg.dmg)
end

local function attack(E)
	local cfg = E.cfg
	local token = {}
	E.token, E.busy = token, true
	local n = math.random() < 0.35 and 2 or 1
	local side = math.random() < 0.5 and "R" or "L"
	task.spawn(function()
		for i = 1, n do
			setAct(E, "wind" .. side)
			task.wait(i == 1 and cfg.wind or cfg.combo)
			if E.token ~= token then return end
			setAct(E, "punch" .. side)
			hitTarget(E)
			task.wait(0.22)
			if E.token ~= token then return end
			side = side == "R" and "L" or "R"
		end
		setAct(E, "")
		task.wait(cfg.recover)
		if E.token == token then
			E.busy = false
			E.nextAttack = now() + cfg.gap[1] + math.random() * (cfg.gap[2] - cfg.gap[1])
		end
	end)
end

local function hurt(E)
	if E.dead then return end
	local token = {}
	E.token, E.busy = token, true
	E.aggro = true
	if E.mode ~= "fight" then
		E.mode = "fight"
		E.model:SetAttribute("Mode", "fight")
	end
	setAct(E, "hit")
	local c = E.target or getTarget(E)
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if r then E.root:ApplyImpulse(flat(E.root.Position - r.Position).Unit * E.root.AssemblyMass * 14) end
	task.spawn(function()
		task.wait(0.3)
		if E.token ~= token or E.dead then return end
		if math.random() < E.cfg.block then
			setAct(E, "block")
			E.model:SetAttribute("Blocking", true)
			task.wait(0.9)
			E.model:SetAttribute("Blocking", false)
			if E.token ~= token then return end
		end
		setAct(E, "")
		E.busy = false
		E.nextAttack = math.max(E.nextAttack, now() + 0.4)
	end)
end

local function ragdoll(m)
	for _, j in ipairs(m:GetDescendants()) do
		if j:IsA("Motor6D") and j.Part0 and j.Part1 then
			if j.Name == "RootJoint" then
				j:Destroy()
			else
				local a0 = Instance.new("Attachment")
				a0.CFrame = j.C0
				a0.Parent = j.Part0
				local a1 = Instance.new("Attachment")
				a1.CFrame = j.C1
				a1.Parent = j.Part1
				local b = Instance.new("BallSocketConstraint")
				b.Attachment0, b.Attachment1 = a0, a1
				b.LimitsEnabled = true
				b.UpperAngle = j.Name == "Neck" and 35 or 75
				b.TwistLimitsEnabled = true
				b.TwistLowerAngle, b.TwistUpperAngle = -30, 30
				b.Parent = j.Part0
				j.Enabled = false
			end
		end
	end
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") and (p.Name:find("Arm") or p.Name:find("Leg") or p.Name == "Head" or p.Name == "Torso") then
			p.CanCollide = true
		elseif p.Name == "HumanoidRootPart" then
			p.CanCollide = false
		end
	end
end

local function spawnEnemy(kind, cf, spawnPart)
	local cfg = CFG[kind]
	local t = templates:FindFirstChild(kind)
	if not cfg or not t then return end
	local m = t:Clone()
	local hum = m:FindFirstChildOfClass("Humanoid")
	local root = m:FindFirstChild("HumanoidRootPart")
	hum.MaxHealth, hum.Health = cfg.health, cfg.health
	hum.WalkSpeed = cfg.walk
	local att = Instance.new("Attachment")
	att.Name = "AlignAtt"
	att.Parent = root
	local align = Instance.new("AlignOrientation")
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = att
	align.MaxTorque = 1e6
	align.Responsiveness = 22
	align.Enabled = false
	align.Parent = root
	m:PivotTo(cf)
	m:SetAttribute("Mode", "calm")
	m:SetAttribute("Act", "")
	m.Parent = folder
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and p:CanSetNetworkOwnership() then p:SetNetworkOwner(nil) end
	end
	local E = {
		model = m, hum = hum, root = root, head = m:FindFirstChild("Head"), cfg = cfg, align = align,
		mode = "calm", act = "", busy = false, token = nil, aggro = false, dead = false,
		nextAttack = 0, lastSeen = 0, lastPos = nil, home = cf, target = nil,
		path = nil, pathAt = 0, pathGoal = Vector3.zero, wp = 1, strafe = 0, strafeAt = 0, acc = 0,
	}
	enemies[m] = E
	local last = hum.Health
	hum.HealthChanged:Connect(function(h)
		if h < last and h > 0 then hurt(E) end
		last = h
	end)
	hum.Died:Connect(function()
		E.dead = true
		E.token = {}
		align.Enabled = false
		m:SetAttribute("Mode", "dead")
		setAct(E, "dead")
		ragdoll(m)
		local torso = m:FindFirstChild("Torso")
		local c = E.target
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if torso then
			local dir = r and flat(torso.Position - r.Position) or -flat(torso.CFrame.LookVector)
			dir = dir.Magnitude > 0.01 and dir.Unit or Vector3.new(0, 0, 1)
			torso:ApplyImpulseAtPosition(dir * torso.AssemblyMass * 22, torso.Position + Vector3.new(0, 0.8, 0))
		end
		enemies[m] = nil
		local re = spawnPart and spawnPart:GetAttribute("Respawn")
		if re then
			task.delay(re, function()
				m:Destroy()
				spawnEnemy(kind, cf, spawnPart)
			end)
		end
	end)
	return m
end

local function think(E)
	local cfg = E.cfg
	local c, dist = getTarget(E)
	E.target = c
	local t = now()
	if not c then
		if E.mode ~= "calm" then
			E.mode = "calm"
			E.model:SetAttribute("Mode", "calm")
		end
		face(E, Vector3.zero, false)
		stop(E)
		return
	end
	local r = c.HumanoidRootPart
	local seen = canSee(E, c, dist)
	local heard = dist < cfg.hear and (c:GetAttribute("Sprinting") == true or dist < 5)
	if seen then E.lastSeen, E.lastPos = t, r.Position end

	if E.mode == "calm" then
		if seen or heard or E.aggro then
			E.mode = "notice"
			E.lastSeen, E.lastPos = t, r.Position
			E.model:SetAttribute("Mode", "fight")
			setAct(E, "notice")
			E.noticeEnd = t + cfg.notice
			stop(E)
		else
			face(E, Vector3.zero, false)
			if (E.root.Position - E.home.Position).Magnitude > 3 then
				followPath(E, E.home.Position, cfg.walk)
			end
		end
		return
	end

	if E.mode == "notice" then
		face(E, r.Position, true)
		if t >= E.noticeEnd then
			E.mode = "fight"
			setAct(E, "")
		end
		return
	end

	if t - E.lastSeen > cfg.forget and not seen then
		E.mode, E.aggro = "calm", false
		E.model:SetAttribute("Mode", "calm")
		setAct(E, "")
		return
	end

	local goal = seen and r.Position or E.lastPos
	local near = dist < 14 and seen
	face(E, r.Position, near)
	if E.busy then
		if E.act:sub(1, 4) == "wind" and dist > 3 then
			moveTo(E, r.Position, 10)
		else
			stop(E)
		end
		return
	end
	if dist > cfg.reach then
		if seen then
			E.path = nil
			moveTo(E, r.Position - flat(r.Position - E.root.Position).Unit * 2.6, near and 13 or cfg.run)
		else
			followPath(E, goal, cfg.run)
		end
		return
	end
	if dist < 2.4 then
		moveTo(E, E.root.Position + flat(E.root.Position - r.Position).Unit * 2, cfg.walk)
	elseif t > E.strafeAt then
		E.strafeAt = t + 1 + math.random() * 1.2
		E.strafe = math.random(-1, 1)
	end
	if E.strafe ~= 0 and dist >= 2.4 then
		local right = flat(E.root.CFrame.RightVector).Unit
		moveTo(E, E.root.Position + right * E.strafe * 3, 6)
	elseif dist >= 2.4 then
		stop(E)
	end
	if t >= E.nextAttack then attack(E) end
end

RunService.Heartbeat:Connect(function(dt)
	for _, E in pairs(enemies) do
		if E.dead or not E.model.Parent then continue end
		E.acc += dt
		if E.acc >= 0.1 then
			E.acc = 0
			think(E)
		end
	end
end)

local spawns = workspace:FindFirstChild("EnemySpawns")
if spawns then
	for _, s in ipairs(spawns:GetChildren()) do
		if s:IsA("BasePart") and s:GetAttribute("Enemy") then
			spawnEnemy(s:GetAttribute("Enemy"), s.CFrame + Vector3.new(0, 3, 0), s)
		end
	end
end
