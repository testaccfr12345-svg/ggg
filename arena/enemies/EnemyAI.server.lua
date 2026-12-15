local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SS = game:GetService("ServerStorage")
local PathfindingService = game:GetService("PathfindingService")

local templates = SS:WaitForChild("Enemies")
local folder = workspace:FindFirstChild("Enemies") or Instance.new("Folder")
folder.Name = "Enemies"
folder.Parent = workspace

local function remote(name)
	local r = RS:FindFirstChild(name) or Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = RS
	return r
end
local swingRemote = remote("PunchSwing")
local playerHit = remote("PlayerHit")

local CFG = {
	Rookie = {
		name = "Rookie", health = 80, walk = 8, run = 15, sight = 45, fov = 0.2, hear = 14,
		reach = 4.4, dmg = 10, wind = 0.34, quick = 0.2, combo = 0.3, recover = 0.4,
		gap = { 0.7, 1.4 }, notice = 0.6, forget = 8,
		block = 0.3, blockPerSwing = 0.15, blockMax = 0.75, dodge = 0.2, counter = 0.85, react = { 0.08, 0.15 },
	},
}

local LINES = {
	notice = { "Yo, you lost?", "Wrong alley, man.", "You lookin' for trouble?" },
	landHit = { "That's it?", "Too slow!", "Come on, man!" },
	block = { "Nah.", "Nice try.", "Saw that coming." },
	hurt = { "Agh!", "Ugh!", "Ow!" },
	stumble = { "Whoa-", "Okay, okay!" },
	low = { "Wait, hold up!", "Alright, chill!" },
	dodge = { "Missed me!", "Too slow." },
}
local SAY_CHANCE = { notice = 1, landHit = 0.4, block = 0.5, hurt = 0.3, stumble = 0.8, low = 1, dodge = 0.5 }

local enemies = {}

local function now()
	return os.clock()
end

local function rnd(a, b)
	return a + math.random() * (b - a)
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function unit(v)
	return v.Magnitude > 0.01 and v.Unit or Vector3.new(0, 0, 1)
end

local function setAct(E, act)
	E.act, E.actStart = act, now()
	E.model:SetAttribute("Act", act)
	E.model:SetAttribute("ActAt", workspace:GetServerTimeNow())
end

local function say(E, kind, force)
	local t = now()
	if not force and t - E.saidAt < 2.5 then return end
	if math.random() > (SAY_CHANCE[kind] or 1) then return end
	local list = LINES[kind]
	local line = list[math.random(#list)]
	if line == E.lastLine then line = list[(table.find(list, line) % #list) + 1] end
	E.saidAt, E.lastLine = t, line
	E.model:SetAttribute("Say", line)
	E.model:SetAttribute("SayAt", workspace:GetServerTimeNow())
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
	if dist > 6 and E.mode == "calm" and unit(flat(E.root.CFrame.LookVector)):Dot(unit(flat(to))) < cfg.fov then return false end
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
	local wp = E.path and E.path[E.wp]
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

local function targetPlayer(E)
	return E.target and Players:GetPlayerFromCharacter(E.target)
end

local function hitTarget(E, side)
	local c = E.target
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if not h or not r or h.Health <= 0 or E.dead then return end
	local to = r.Position - E.root.Position
	if to.Magnitude > E.cfg.reach + 0.8 then return end
	if unit(flat(E.root.CFrame.LookVector)):Dot(unit(flat(to))) < 0.35 then return end
	h:TakeDamage(E.cfg.dmg)
	local p = targetPlayer(E)
	if p then playerHit:FireClient(p, E.root.Position, side) end
	say(E, "landHit")
end

local function settle(E, token, gapScale)
	if E.token ~= token or E.dead then return end
	setAct(E, "")
	E.busy = false
	local gap = rnd(E.cfg.gap[1], E.cfg.gap[2]) * (gapScale or 1)
	if now() - E.lastSwing > 1.5 then gap *= 0.6 end
	E.nextAttack = now() + gap
end

local function attack(E, quick)
	local cfg = E.cfg
	local token = {}
	E.token, E.busy, E.armor = token, true, quick == true
	local n = math.random() < 0.4 and 2 or 1
	local side = math.random() < 0.5 and "R" or "L"
	task.spawn(function()
		for i = 1, n do
			setAct(E, "wind" .. side)
			task.wait(i == 1 and (quick and cfg.quick or cfg.wind) or cfg.combo)
			if E.token ~= token then return end
			setAct(E, "punch" .. side)
			hitTarget(E, side)
			task.wait(0.22)
			if E.token ~= token then return end
			side = side == "R" and "L" or "R"
		end
		E.armor = false
		setAct(E, "")
		task.wait(cfg.recover)
		settle(E, token)
	end)
end

local function block(E, dur)
	local token = {}
	E.token, E.busy, E.blockedHit, E.armor = token, true, false, false
	setAct(E, "block")
	E.model:SetAttribute("Blocking", true)
	local t0 = now()
	E.blockUntil = t0 + dur
	task.spawn(function()
		while now() < math.min(E.blockUntil, t0 + 1.6) and E.token == token do task.wait() end
		if E.token ~= token then
			E.model:SetAttribute("Blocking", false)
			return
		end
		E.model:SetAttribute("Blocking", false)
		if E.token ~= token or E.dead then return end
		if E.blockedHit and math.random() < E.cfg.counter then
			attack(E, true)
		else
			settle(E, token, 0.5)
		end
	end)
end

local function dodge(E)
	local token = {}
	E.token, E.busy = token, true
	setAct(E, "dodge")
	local c = E.target
	local r = c and c:FindFirstChild("HumanoidRootPart")
	local away = r and unit(flat(E.root.Position - r.Position)) or -unit(flat(E.root.CFrame.LookVector))
	local side = flat(E.root.CFrame.RightVector) * (math.random() < 0.5 and -1 or 1)
	moveTo(E, E.root.Position + away * 3.5 + side * 1.5, 24)
	say(E, "dodge")
	task.delay(0.38, function()
		if E.token ~= token or E.dead then return end
		if math.random() < 0.5 then
			attack(E, true)
		else
			settle(E, token, 0.6)
		end
	end)
end

local function onSwing(E, attackerRoot)
	if E.dead or E.mode ~= "fight" then return end
	if (attackerRoot.Position - E.root.Position).Magnitude > 7.5 then return end
	local t = now()
	E.lastSwing = t
	table.insert(E.swings, t)
	while E.swings[1] and t - E.swings[1] > 3 do table.remove(E.swings, 1) end
	local cfg = E.cfg
	local blockChance = math.min(cfg.blockMax, cfg.block + cfg.blockPerSwing * (#E.swings - 1))
	if E.act == "block" then
		E.blockUntil = math.max(E.blockUntil, t + 0.5)
		return
	end
	if E.busy then
		local committed = E.armor or (E.act:sub(1, 4) == "wind" and t - E.actStart > cfg.wind * 0.5)
		if E.act:sub(1, 4) == "wind" and not committed and math.random() < blockChance * 0.5 then
			block(E, 0.6)
		end
		return
	end
	task.delay(rnd(cfg.react[1], cfg.react[2]), function()
		if E.dead or E.busy then return end
		local r = math.random()
		if r < blockChance then
			block(E, 0.6)
		elseif r < blockChance + cfg.dodge then
			dodge(E)
		end
	end)
end

local function hurt(E)
	if E.dead then return end
	local m = E.model
	local blocked = m:GetAttribute("Blocking") == true
	local hitSide = m:GetAttribute("HitSide") or "L"
	local from = m:GetAttribute("HitFrom")
	E.aggro = true
	if E.mode ~= "fight" then
		E.mode = "fight"
		m:SetAttribute("Mode", "fight")
	end
	if blocked then
		E.blockedHit = true
		E.blockUntil = math.max(E.blockUntil or 0, now() + 0.35)
		m:SetAttribute("BlockAt", workspace:GetServerTimeNow())
		say(E, "block")
		return
	end
	m:SetAttribute("HitAt", workspace:GetServerTimeNow())
	local t = now()
	table.insert(E.hits, t)
	while E.hits[1] and t - E.hits[1] > 1.6 do table.remove(E.hits, 1) end
	if not E.saidLow and E.hum.Health < E.hum.MaxHealth * 0.25 then
		E.saidLow = true
		say(E, "low", true)
	end
	local away = from and unit(flat(E.root.Position - from)) or -unit(flat(E.root.CFrame.LookVector))
	if #E.hits >= 3 then
		E.hits = {}
		local token = {}
		E.token, E.busy, E.armor = token, true, false
		setAct(E, "stumble")
		E.root:ApplyImpulse(away * E.root.AssemblyMass * 30)
		moveTo(E, E.root.Position + away * 5, 18)
		say(E, "stumble")
		task.delay(0.9, function() settle(E, token, 0.3) end)
		return
	end
	local committed = E.armor or (E.act:sub(1, 4) == "wind" and now() - E.actStart > E.cfg.wind * 0.5)
	if committed then return end
	if #E.hits == 2 then
		block(E, 0.9)
		return
	end
	local token = {}
	E.token, E.busy = token, true
	local act
	local right = flat(E.root.CFrame.RightVector)
	local side = from and right:Dot(unit(flat(from - E.root.Position))) or 0
	if math.abs(side) > 0.6 then
		act = side < 0 and "hitSpinL" or "hitSpinR"
	else
		act = hitSide == "R" and "hitBody" or "hitHead"
	end
	setAct(E, act)
	E.root:ApplyImpulse(away * E.root.AssemblyMass * 9)
	say(E, "hurt")
	task.delay(0.25, function()
		if E.token ~= token or E.dead then return end
		if math.random() < 0.5 then
			block(E, 0.7)
		else
			attack(E, true)
		end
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
	m:SetAttribute("Name", cfg.name)
	m.Parent = folder
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and p:CanSetNetworkOwnership() then p:SetNetworkOwner(nil) end
	end
	local E = {
		model = m, hum = hum, root = root, head = m:FindFirstChild("Head"), cfg = cfg, align = align,
		mode = "calm", act = "", actStart = 0, busy = false, token = nil, aggro = false, dead = false,
		nextAttack = 0, lastSeen = 0, lastPos = nil, home = cf, target = nil,
		path = nil, pathAt = 0, pathGoal = Vector3.zero, wp = 1, strafe = 0, strafeAt = 0, acc = 0,
		swings = {}, hits = {}, armor = false, blockUntil = 0, lastSwing = 0, blockedHit = false, saidAt = -10, lastLine = nil, saidLow = false,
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
		m:SetAttribute("HitAt", workspace:GetServerTimeNow())
		m:SetAttribute("Mode", "dead")
		m:SetAttribute("Blocking", false)
		setAct(E, "dead")
		ragdoll(m)
		local torso = m:FindFirstChild("Torso")
		local c = E.target
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if torso then
			local dir = r and flat(torso.Position - r.Position) or -flat(torso.CFrame.LookVector)
			torso:ApplyImpulseAtPosition(unit(dir) * torso.AssemblyMass * 22, torso.Position + Vector3.new(0, 0.8, 0))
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
			say(E, "notice", true)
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
			E.nextAttack = t + 0.4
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
		local a = E.act
		if a:sub(1, 4) == "wind" and dist > 3 then
			moveTo(E, r.Position, 10)
		elseif a ~= "dodge" and a ~= "stumble" then
			stop(E)
		end
		return
	end
	if dist > cfg.reach then
		if seen then
			E.path = nil
			moveTo(E, r.Position - unit(flat(r.Position - E.root.Position)) * 2.6, near and 13 or cfg.run)
		else
			followPath(E, goal, cfg.run)
		end
		return
	end
	if dist < 2.4 then
		moveTo(E, E.root.Position + unit(flat(E.root.Position - r.Position)) * 2, cfg.walk)
	elseif t > E.strafeAt then
		E.strafeAt = t + rnd(0.8, 1.8)
		E.strafe = math.random(-1, 1)
	end
	if E.strafe ~= 0 and dist >= 2.4 then
		moveTo(E, E.root.Position + flat(E.root.CFrame.RightVector) * E.strafe * 3, 6)
	elseif dist >= 2.4 then
		stop(E)
	end
	if t >= E.nextAttack then attack(E) end
end

local lastSwingBy = {}
swingRemote.OnServerEvent:Connect(function(p)
	local t = now()
	if t - (lastSwingBy[p] or 0) < 0.2 then return end
	lastSwingBy[p] = t
	local c = p.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if not root then return end
	for _, E in pairs(enemies) do onSwing(E, root) end
end)
Players.PlayerRemoving:Connect(function(p) lastSwingBy[p] = nil end)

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
