-- Enemy soldier brain (server). Solo game: one player per server.
-- Spawns: any BasePart in workspace with attribute Enemy = "Soldier".
--   optional attributes: Patrol = name of a sibling Folder/Model holding parts 1,2,3.. ; Respawn = seconds (TEST)
-- States: calm (patrol / stand) -> suspicious -> alert (reaction) -> combat (cover, peek, bursts, reload)
--         -> search (last known spot) -> return.
-- Built from: F.E.A.R. (cover-to-cover moves, callouts), first shots miss on purpose, reaction delay.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local PathfindingService = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")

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
local enemyRemote = remote("EnemyRemote")
local playerHit = remote("PlayerHit")

local CFG = {
	Soldier = {
		health = 100,
		walk = 8,
		run = 16,
		sight = 130,
		fov = math.cos(math.rad(75)), -- 150 deg view cone
		near = 9, -- sees you all around this close
		hearLoud = 160,
		hearQuiet = 14,
		hearSprint = 16,
		react = { 0.45, 0.75 },
		burst = { 3, 5 },
		gap = 0.1, -- AKM ~600 rpm
		pause = { 0.6, 1.3 },
		mag = 30,
		reload = 2.6,
		dmg = 7,
		dmgLimb = 5,
		dmgHead = 12,
		keepAway = 12, -- does not walk closer than this while he can see you
		forget = 7,
		searchTime = 8,
	},
}

local LINES = {
	spot = { "There he is!", "Contact!", "Ahí está!", "Over there!" },
	suspicious = { "Huh?", "Who's there?", "Hey..." },
	heard = { "Shots fired!", "Gunfire!", "You hear that?" },
	reload = { "Reloading!", "Cover me!", "Changing mag!" },
	hurt = { "I'm hit!", "Agh!", "Ugh!" },
	lost = { "Where'd he go?", "I lost him!", "Find him!" },
	flank = { "Moving!", "Flanking!", "Pushing up!" },
	calm = { "Must be nothing.", "All clear.", "Back to it." },
	kill = { "Got him.", "He's down." },
}

local enemies = {}
local lastLine = 0

local function now()
	return os.clock()
end
local function rnd(a, b)
	return a + math.random() * (b - a)
end
local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end
local function pick(t)
	return t[math.random(1, #t)]
end

-------------------------------------------------------------------- player helpers
local function playerParts(plr)
	local c = plr.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local head = c and c:FindFirstChild("Head")
	if not (hum and root and head) or hum.Health <= 0 then
		return
	end
	return c, hum, root, head
end

local envParams = RaycastParams.new()
envParams.FilterType = Enum.RaycastFilterType.Exclude
envParams.IgnoreWater = true
local function refreshFilter()
	local list = { folder }
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	envParams.FilterDescendantsInstances = list
end
local losParams = RaycastParams.new()
losParams.FilterType = Enum.RaycastFilterType.Exclude
losParams.IgnoreWater = true
losParams.FilterDescendantsInstances = { folder }

local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude

-- clear line from a point to a player? (hits the player first)
local function canSee(from, char, point)
	local d = point - from
	local r = workspace:Raycast(from, d, losParams)
	return r == nil or r.Instance:IsDescendantOf(char)
end

-------------------------------------------------------------------- callouts (text over the head)
local function say(E, group, force)
	local t = now()
	if not force and (t - (E.saidAt or 0) < 3.5 or t - lastLine < 1.2) then
		return
	end
	E.saidAt, lastLine = t, t
	local head = E.model:FindFirstChild("Head")
	if not head then
		return
	end
	local old = head:FindFirstChild("Callout")
	if old then
		old:Destroy()
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "Callout"
	bb.Size = UDim2.fromOffset(220, 30)
	bb.StudsOffset = Vector3.new(0, 2.4, 0)
	bb.MaxDistance = 90
	bb.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.Oswald
	l.TextSize = 20
	l.TextColor3 = Color3.fromRGB(233, 230, 225)
	l.TextStrokeTransparency = 0.45
	l.Text = string.upper(pick(LINES[group]))
	l.Parent = bb
	bb.Parent = head
	task.delay(1.7, function()
		if bb.Parent then
			bb:Destroy()
		end
	end)
end

-------------------------------------------------------------------- movement
local function makePath()
	return PathfindingService:CreatePath({
		AgentRadius = 1.6,
		AgentHeight = 5,
		AgentCanJump = false,
		WaypointSpacing = 4,
	})
end

local function stopMove(E)
	E.moveToken += 1
	E.moving = false
	E.running = false
	if E.hum.Health > 0 then
		E.hum:MoveTo(E.hrp.Position)
	end
end

-- keep goals apart so soldiers never stand inside each other
local function spread(E, goal)
	for _ = 1, 3 do
		local moved = false
		for _, o in pairs(enemies) do
			if o ~= E and o.alive then
				local op = o.moving and o.moveGoal or o.hrp.Position
				local d = flat(goal - op)
				if d.Magnitude < 4 then
					local away = d.Magnitude > 0.2 and d.Unit or flat(E.hrp.Position - op).Unit
					if away ~= away then
						away = Vector3.xAxis
					end
					goal = op + away * 4.5 + Vector3.new(0, goal.Y - op.Y, 0)
					moved = true
				end
			end
		end
		if not moved then
			break
		end
	end
	return goal
end

-- non-blocking: starts a movement thread, returns at once
local function goTo(E, goal, run, onDone)
	goal = spread(E, goal)
	E.moveToken += 1
	local token = E.moveToken
	E.moving = true
	E.running = run
	E.moveGoal = goal
	E.hum.WalkSpeed = run and E.C.run or E.C.walk
	task.spawn(function()
		local path = E.path
		local ok = pcall(function()
			path:ComputeAsync(E.hrp.Position, goal)
		end)
		if E.moveToken ~= token then
			return
		end
		local wps
		if ok and path.Status == Enum.PathStatus.Success then
			wps = path:GetWaypoints()
		else
			wps = { { Position = E.hrp.Position }, { Position = goal } }
		end
		local reached = true
		for i = 2, #wps do
			local wp = wps[i].Position
			E.hum:MoveTo(wp)
			local t0 = now()
			local limit = (flat(wp - E.hrp.Position).Magnitude / E.hum.WalkSpeed) + 1.2
			while true do
				task.wait(0.08)
				if E.moveToken ~= token or not E.alive then
					return
				end
				if flat(wp - E.hrp.Position).Magnitude < (i == #wps and 1.3 or 2.2) then
					break
				end
				if now() - t0 > limit then
					reached = false
					break
				end
			end
			if not reached then
				break
			end
		end
		if E.moveToken == token then
			E.moving = false
			E.running = false
			if onDone then
				onDone(reached)
			end
		end
	end)
end

-------------------------------------------------------------------- facing (legs turn only past ~80 deg; the upper body twists +-90 on the client)
local function yawTo(E, point)
	local d = flat(point - E.hrp.Position)
	if d.Magnitude < 0.5 then
		return 0
	end
	local look = E.hrp.CFrame.LookVector
	local a = math.atan2(-d.X, -d.Z) - math.atan2(-look.X, -look.Z)
	return (a + math.pi) % (2 * math.pi) - math.pi
end

local function faceBody(E, point)
	local d = flat(point - E.hrp.Position)
	if d.Magnitude < 0.5 then
		return
	end
	E.align.CFrame = CFrame.lookAt(Vector3.zero, d.Unit)
	E.align.Enabled = true
	E.hum.AutoRotate = false
end

local function freeBody(E)
	E.align.Enabled = false
	E.hum.AutoRotate = true
end

local function lookAt(E, point)
	E.aimAt = point
	E.model:SetAttribute("AimAt", point)
end

-------------------------------------------------------------------- cover search (spots that hide you from the threat, with a free peek spot next to them)
local function spotFree(pos)
	local parts = workspace:GetPartBoundsInBox(CFrame.new(pos + Vector3.new(0, 0.3, 0)), Vector3.new(2.2, 4.2, 2.2), overlap)
	for _, p in ipairs(parts) do
		if p.CanCollide and p.Transparency < 1 then
			return false
		end
	end
	return true
end

local function standAt(p, refY)
	local r = workspace:Raycast(p + Vector3.new(0, 7, 0), Vector3.new(0, -16, 0), envParams)
	if not r then
		return
	end
	local s = r.Position + Vector3.new(0, 3, 0)
	if math.abs(s.Y - refY) > 5 then
		return
	end
	return s
end

local function findCover(E, threat, wantFlank)
	refreshFilter()
	overlap.FilterDescendantsInstances = envParams.FilterDescendantsInstances
	local here = E.hrp.Position
	local best, bestPeek, bestScore
	local toThreat = flat(threat - here)
	local baseAng = math.atan2(toThreat.Z, toThreat.X)
	for _, r in ipairs({ 4, 8, 12, 17, 23 }) do
		for i = 0, 15 do
			local a = baseAng + i * math.pi / 8 + rnd(-0.12, 0.12)
			local s = standAt(here + Vector3.new(math.cos(a), 0, math.sin(a)) * r, here.Y)
			if s and spotFree(s) then
				local eye = s + Vector3.new(0, 1.5, 0)
				local d = threat - eye
				local dist = d.Magnitude
				if dist > 10 then
					local hit = workspace:Raycast(eye, d, envParams)
					if hit and hit.Distance < 7 then
						-- covered; find a peek spot to the side
						local side = d.Unit:Cross(Vector3.yAxis)
						side = flat(side).Magnitude > 0.1 and flat(side).Unit or Vector3.xAxis
						local peek
						for _, k in ipairs({ 2.6, -2.6, 4, -4 }) do
							local q = standAt(s + side * k, s.Y)
							if q and spotFree(q) then
								local qe = q + Vector3.new(0, 1.5, 0)
								if not workspace:Raycast(qe, threat - qe, envParams) then
									peek = q
									break
								end
							end
						end
						if peek then
							local score = (s - here).Magnitude + math.abs(dist - 30) * 0.35
							for _, o in pairs(enemies) do
								if o ~= E and o.alive and o.cover and (o.cover - s).Magnitude < 7 then
									score += 40
								end
							end
							if wantFlank then
								-- prefer spots off to the side of the line to the threat
								local off = math.abs(flat(s - here).Unit:Dot(toThreat.Unit:Cross(Vector3.yAxis)))
								score -= off * 12
							end
							if not bestScore or score < bestScore then
								best, bestPeek, bestScore = s, peek, score
							end
						end
					end
				end
			end
		end
	end
	return best, bestPeek
end

-------------------------------------------------------------------- shooting
local function fire(E, plr)
	local c, _, root, head = playerParts(plr)
	if not c then
		return false
	end
	local C = E.C
	local origin = E.head.Position + Vector3.new(0, -0.25, 0)
	local dist = (root.Position - origin).Magnitude
	local pHum = c:FindFirstChildOfClass("Humanoid")
	local pv = flat(root.AssemblyLinearVelocity).Magnitude
	-- hit chance: distance, time on target, how the player moves, first shots miss
	local p = math.clamp(0.5 - dist * 0.004, 0.12, 0.45)
	p *= 0.35 + 0.65 * math.clamp(E.seenTime / 2.5, 0, 1)
	if pv > 17 then
		p *= 0.55
	elseif pv > 4 then
		p *= 0.75
	end
	if pHum and pHum.WalkSpeed <= 7 then
		p *= 0.8
	end
	if E.moving then
		p *= 0.65
	end
	E.shotsThisFight += 1
	local hit = E.shotsThisFight > 2 and math.random() < p
	local aimPart
	local target
	if hit then
		local roll = math.random()
		if roll < 0.08 then
			aimPart = head
		elseif roll < 0.68 then
			aimPart = c:FindFirstChild("Torso") or root
		else
			local limbs = { "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
			aimPart = c:FindFirstChild(pick(limbs)) or root
		end
		target = aimPart.Position + Vector3.new(rnd(-0.25, 0.25), rnd(-0.25, 0.25), rnd(-0.25, 0.25))
	else
		-- near miss: off to a side and a little high, so bullets crack past
		local d = (root.Position - origin).Unit
		local side = d:Cross(Vector3.yAxis)
		side = side.Magnitude > 0.1 and side.Unit or Vector3.xAxis
		target = root.Position + side * (math.random() < 0.5 and -1 or 1) * rnd(1.8, 4) + Vector3.new(0, rnd(-1.2, 2.4), 0)
	end
	local dir = (target - origin).Unit * 450
	local r = workspace:Raycast(origin, dir, losParams)
	local endPos = r and r.Position or origin + dir
	if r and r.Instance:IsDescendantOf(c) then
		local name = r.Instance.Name
		local dmg = name == "Head" and C.dmgHead or (name:find("Arm") or name:find("Leg")) and C.dmgLimb or C.dmg
		pHum:TakeDamage(dmg)
		playerHit:FireClient(plr, origin)
	end
	enemyRemote:FireAllClients("shot", E.model, origin, endPos, r and r.Normal, r and r.Instance)
	E.ammo -= 1
	return true
end

local function reload(E)
	if E.reloading then
		return
	end
	E.reloading = true
	E.model:SetAttribute("ReloadAt", workspace:GetServerTimeNow())
	E.model:SetAttribute("ReloadLen", E.C.reload)
	enemyRemote:FireAllClients("reload", E.model, E.C.reload)
	if E.state == "combat" then
		say(E, "reload")
	end
	task.delay(E.C.reload, function()
		if E.alive then
			E.ammo = E.C.mag
			E.reloading = false
		end
	end)
end

-- gun thread: bursts while the brain says the shot is clear
local function gunLoop(E)
	while E.alive do
		local plr = E.target
		local ok = E.state == "combat" and plr and E.visible and not E.reloading and not E.running
			and now() >= E.fireAfter and math.abs(yawTo(E, E.aimAt or E.hrp.Position)) < math.rad(95)
		if ok then
			if E.ammo <= 0 then
				reload(E)
			else
				local n = math.random(E.C.burst[1], E.C.burst[2])
				for _ = 1, n do
					if not (E.alive and E.visible and E.ammo > 0 and not E.running and E.state == "combat") then
						break
					end
					fire(E, plr)
					task.wait(E.C.gap)
				end
				if E.ammo <= 0 then
					reload(E)
				end
				task.wait(rnd(E.C.pause[1], E.C.pause[2]))
			end
		else
			if E.ammo < E.C.mag * 0.35 and not E.reloading and E.state == "combat" and not E.visible then
				reload(E)
			end
			task.wait(0.1)
		end
	end
end

-------------------------------------------------------------------- perception
local function perceive(E, dt)
	local best, bestD
	for _, plr in ipairs(Players:GetPlayers()) do
		local c, hum, root, head = playerParts(plr)
		if c then
			local eye = E.head.Position
			local d = head.Position - eye
			local dist = d.Magnitude
			local seen = false
			if dist < E.C.sight then
				local look = E.hrp.CFrame.LookVector
				-- the head turns with the aim, so in a fight he sees wider
				local cone = E.state == "combat" and -0.2 or E.C.fov
				local inCone = dist < E.C.near or flat(d).Unit:Dot(flat(look).Unit) > cone
				if not inCone and E.aimAt then
					local ad = flat(E.aimAt - eye)
					inCone = ad.Magnitude > 0.5 and flat(d).Unit:Dot(ad.Unit) > 0.6
				end
				if inCone and (canSee(eye, c, head.Position) or canSee(eye, c, root.Position)) then
					seen = true
				end
			end
			-- hearing: gunshots and sprinting
			local shotAt = plr:GetAttribute("ShotAt")
			if shotAt and shotAt ~= E.heardShot then
				E.heardShot = shotAt
				local sp = plr:GetAttribute("ShotPos")
				local range = plr:GetAttribute("ShotQuiet") and E.C.hearQuiet or E.C.hearLoud
				if typeof(sp) == "Vector3" and (sp - eye).Magnitude < range then
					E.heard = sp
					E.heardAt = now()
				end
			end
			if not seen and dist < E.C.hearSprint and hum.MoveDirection.Magnitude > 0.1 and hum.WalkSpeed >= 18 then
				E.heard = root.Position
				E.heardAt = now()
			end
			if seen and (not bestD or dist < bestD) then
				best, bestD = plr, dist
			end
		end
	end
	if best then
		local _, _, root = playerParts(best)
		E.target = best
		E.visible = true
		E.lastKnown = root.Position
		E.lastSeen = now()
		E.seenTime += dt
		local rate = E.state == "combat" and 10 or math.clamp(3.2 - bestD / 30, 0.45, 3)
		E.aware = math.min(1.2, E.aware + dt * rate)
	else
		E.visible = false
		E.seenTime = math.max(0, E.seenTime - dt * 0.6)
		if E.state == "calm" or E.state == "suspicious" then
			E.aware = math.max(0, E.aware - dt * 0.12)
		end
	end
end

-------------------------------------------------------------------- brain
local setState

local function alertSquad(E, pos)
	for _, o in pairs(enemies) do
		if o ~= E and o.alive and (o.state == "calm" or o.state == "suspicious" or o.state == "search")
			and (o.hrp.Position - E.hrp.Position).Magnitude < 80 then
			task.delay(rnd(0.3, 0.9), function()
				if o.alive and o.state ~= "combat" and o.state ~= "alert" then
					o.lastKnown = pos
					o.target = E.target
					setState(o, "alert")
				end
			end)
		end
	end
end

function setState(E, s)
	if E.state == s then
		return
	end
	E.state = s
	E.stateAt = now()
	E.model:SetAttribute("State", s)
	if s == "calm" then
		E.model:SetAttribute("Aim", false)
		E.hum.WalkSpeed = E.C.walk
	elseif s == "suspicious" then
		stopMove(E)
		say(E, "suspicious")
	elseif s == "alert" then
		stopMove(E)
		E.model:SetAttribute("Aim", true)
		E.reactUntil = now() + rnd(E.C.react[1], E.C.react[2])
		if E.lastKnown then
			lookAt(E, E.lastKnown + Vector3.new(0, 1.5, 0))
		end
	elseif s == "combat" then
		E.model:SetAttribute("Aim", true)
		E.shotsThisFight = 0
		E.fireAfter = now() + 0.1
		E.nextMove = now() + rnd(0.3, 1.2)
		alertSquad(E, E.lastKnown)
	elseif s == "search" then
		E.searchUntil = now() + E.C.searchTime
		E.searchLook = 0
		say(E, "lost")
	end
end

local function patrol(E)
	if E.moving or now() < (E.waitUntil or 0) then
		return
	end
	local pts = E.patrol
	if #pts == 0 then
		-- guard: stand at home, look around now and then
		if (E.hrp.Position - E.home).Magnitude > 3 then
			goTo(E, E.home, false)
		elseif now() > (E.lookUntil or 0) then
			E.lookUntil = now() + rnd(3, 6)
			local a = rnd(-1.2, 1.2)
			local f = E.homeLook * CFrame.Angles(0, a, 0)
			lookAt(E, E.hrp.Position + f.LookVector * 20 + Vector3.new(0, 1.5, 0))
		end
		return
	end
	E.pi = E.pi % #pts + 1
	goTo(E, pts[E.pi].Position, false, function()
		E.waitUntil = now() + rnd(1.5, 4)
		local f = pts[E.pi].CFrame.LookVector
		lookAt(E, E.hrp.Position + f * 20 + Vector3.new(0, 1.5, 0))
	end)
end

local function combat(E)
	local t = now()
	if not E.visible and E.heard and t - (E.heardAt or 0) < 0.3 then
		E.lastKnown = E.heard
	end
	local threat = E.lastKnown or E.hrp.Position
	local tHead = threat + Vector3.new(0, 1.5, 0)
	lookAt(E, E.visible and tHead or E.aimAt or tHead)

	-- legs: when standing, turn the whole body only if the twist is not enough
	if not E.moving then
		if math.abs(yawTo(E, threat)) > math.rad(80) then
			faceBody(E, threat)
		end
	elseif E.running then
		freeBody(E)
	end

	-- lost him for a while: go hunt the last known spot, then search
	if not E.visible and t - E.lastSeen > 4 then
		if not E.hunting then
			E.hunting = true
			E.cover, E.peek = nil, nil
			goTo(E, threat, false, function(ok)
				E.hunting = false
				if E.alive and E.state == "combat" and not E.visible then
					setState(E, "search")
				end
			end)
		end
		if t - E.lastSeen > E.C.forget + 4 then
			setState(E, "search")
		end
		return
	end

	if E.moving then
		-- walking toward him and he is in sight and close: stop, hold distance
		if E.visible and not E.running and E.lastKnown and (E.lastKnown - E.hrp.Position).Magnitude < E.C.keepAway
			and (E.moveGoal - E.lastKnown).Magnitude < (E.hrp.Position - E.lastKnown).Magnitude then
			stopMove(E)
			E.hunting = false
		end
		return
	end
	E.hunting = false

	-- hurt and standing in the open: get to cover now
	local hurtRecently = t - (E.hurtAt or 0) < 1.5
	local inCover = E.cover and (E.hrp.Position - E.cover).Magnitude < 2
	if t >= E.nextMove or (hurtRecently and not inCover and not E.peeking) then
		local squad = 0
		for _, o in pairs(enemies) do
			if o.alive and o.state == "combat" then
				squad += 1
			end
		end
		local flank = squad > 1 and math.random() < 0.45
		local cov, peek = findCover(E, tHead, flank)
		E.nextMove = t + rnd(4.5, 8)
		if cov then
			E.cover, E.peek = cov, peek
			E.peeking = false
			local far = (cov - E.hrp.Position).Magnitude > 9
			if flank and far then
				say(E, "flank")
			end
			goTo(E, cov, far)
		else
			-- no cover around: strafe a few studs and keep shooting
			local side = (threat - E.hrp.Position):Cross(Vector3.yAxis)
			side = flat(side).Magnitude > 0.1 and flat(side).Unit or Vector3.xAxis
			local back = flat(E.hrp.Position - threat)
			back = back.Magnitude > 0.1 and back.Unit or Vector3.zero
			local tooClose = (threat - E.hrp.Position).Magnitude < E.C.keepAway + 2
			local s = standAt(E.hrp.Position + side * (math.random() < 0.5 and -1 or 1) * rnd(3, 6) + (tooClose and back * 5 or Vector3.zero), E.hrp.Position.Y)
			if s and spotFree(s) then
				goTo(E, s, false)
			end
			E.nextMove = t + rnd(2.5, 4.5)
		end
		return
	end

	-- in cover: peek out to shoot, duck back after a while or to reload
	if E.cover and E.peek then
		if E.reloading then
			if E.peeking then
				E.peeking = false
				goTo(E, E.cover, false)
			end
		elseif not E.peeking and not E.visible and t - (E.peekBackAt or 0) > rnd(0.6, 1.6) then
			E.peeking = true
			E.peekUntil = t + rnd(2.2, 4)
			goTo(E, E.peek, false)
		elseif E.peeking and t > (E.peekUntil or 0) and math.random() < 0.5 then
			E.peeking = false
			E.peekBackAt = t
			goTo(E, E.cover, false)
		end
	end
end

local function search(E)
	local t = now()
	if t > E.searchUntil then
		E.model:SetAttribute("Aim", false)
		say(E, "calm")
		setState(E, "calm")
		freeBody(E)
		goTo(E, E.home, false)
		return
	end
	if E.moving then
		return
	end
	if t > E.searchLook then
		E.searchLook = t + rnd(1.2, 2.2)
		local a = rnd(-2.6, 2.6)
		local base = E.lastKnown or E.hrp.Position
		local dir = CFrame.Angles(0, a, 0).LookVector
		lookAt(E, E.hrp.Position + dir * 25 + Vector3.new(0, 1.5, 0))
		if math.random() < 0.4 then
			local s = standAt(base + dir * rnd(6, 14), E.hrp.Position.Y)
			if s and spotFree(s) then
				goTo(E, s, false)
			end
		end
	end
end

local function think(E, dt)
	perceive(E, dt)
	local t = now()

	if E.state == "calm" or E.state == "suspicious" or E.state == "search" then
		if E.aware >= 1 or (E.state == "search" and E.visible) then
			say(E, "spot", true)
			setState(E, "alert")
		elseif E.heard and t - (E.heardAt or 0) < 0.3 and E.state ~= "search" then
			-- gunfire nearby: straight into a fight-ready search of that spot
			E.lastKnown = E.heard
			E.lastSeen = t - 4.5
			say(E, "heard", true)
			setState(E, "combat")
		elseif E.state == "calm" and E.aware > 0.3 then
			setState(E, "suspicious")
		end
	end

	if E.state == "calm" then
		freeBody(E)
		patrol(E)
	elseif E.state == "suspicious" then
		if E.lastKnown then
			lookAt(E, E.lastKnown + Vector3.new(0, 1.5, 0))
			if math.abs(yawTo(E, E.lastKnown)) > math.rad(80) then
				faceBody(E, E.lastKnown)
			end
		end
		if E.aware <= 0.05 then
			freeBody(E)
			setState(E, "calm")
		elseif t - E.stateAt > 3 and not E.moving and E.lastKnown then
			goTo(E, E.lastKnown, false)
		end
	elseif E.state == "alert" then
		if E.lastKnown then
			lookAt(E, E.lastKnown + Vector3.new(0, 1.5, 0))
			if math.abs(yawTo(E, E.lastKnown)) > math.rad(80) then
				faceBody(E, E.lastKnown)
			end
		end
		if t >= E.reactUntil then
			setState(E, "combat")
		end
	elseif E.state == "combat" then
		combat(E)
	elseif E.state == "search" then
		search(E)
	end
end

-------------------------------------------------------------------- death (ragdoll, gun drops, no blood)
local function ragdoll(E)
	local m = E.model
	m:SetAttribute("Dead", true)
	m:SetAttribute("Aim", false)
	E.align.Enabled = false
	local hrp = E.hrp
	local hum = E.hum
	hum.PlatformStand = true
	hum.AutoRotate = false
	for _, st in ipairs({ Enum.HumanoidStateType.GettingUp, Enum.HumanoidStateType.Running, Enum.HumanoidStateType.Jumping, Enum.HumanoidStateType.Climbing }) do
		hum:SetStateEnabled(st, false)
	end
	hum:ChangeState(Enum.HumanoidStateType.Physics)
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
				b.Attachment0 = a0
				b.Attachment1 = a1
				b.LimitsEnabled = true
				b.TwistLimitsEnabled = true
				b.UpperAngle = j.Name == "Neck" and 35 or 70
				b.TwistLowerAngle = -40
				b.TwistUpperAngle = 40
				b.Parent = j.Part0
				j.Enabled = false
			end
		end
	end
	for _, n in ipairs({ "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }) do
		local p = m:FindFirstChild(n)
		if p then
			p.CanCollide = true
		end
	end
	hrp.CanCollide = false
	local w = hrp:FindFirstChildOfClass("Weld")
	if not w then
		w = Instance.new("WeldConstraint")
		w.Part0 = hrp
		w.Part1 = m:FindFirstChild("Torso")
		w.Parent = hrp
	end
	hrp.Massless = true
	-- the AKM falls out of his hands
	local gun = m:FindFirstChild("AKM")
	if gun then
		for _, d in ipairs(gun:GetDescendants()) do
			if d:IsA("Weld") and d.Part0 == m:FindFirstChild("Right Arm") then
				d:Destroy()
			end
		end
		local h = gun.PrimaryPart
		if h then
			h.CanCollide = true
			h.Massless = false
		end
	end
	local torso = m:FindFirstChild("Torso")
	local from = m:GetAttribute("HitFrom")
	if torso and typeof(from) == "Vector3" then
		local d = flat(torso.Position - from)
		d = d.Magnitude > 0.1 and d.Unit or torso.CFrame.LookVector * -1
		torso:ApplyImpulse((d * 18 + Vector3.new(0, 6, 0)) * torso.AssemblyMass)
	end
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			pcall(function()
				p:SetNetworkOwner(nil)
			end)
		end
	end
end

-------------------------------------------------------------------- spawning
local spawned = setmetatable({}, { __mode = "k" })

local function spawnAt(sp)
	local kind = sp:GetAttribute("Enemy")
	local C = CFG[kind]
	local tpl = templates:FindFirstChild(kind)
	if not (C and tpl) then
		return
	end
	local m = tpl:Clone()
	local hum = m:FindFirstChildOfClass("Humanoid")
	local hrp = m:FindFirstChild("HumanoidRootPart")
	local head = m:FindFirstChild("Head")
	if not (hum and hrp and head) then
		m:Destroy()
		return
	end
	m.Name = kind
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	hum.MaxHealth = C.health
	hum.Health = C.health
	hum.WalkSpeed = C.walk
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = false
			local body = d.Parent == m and (d.Name == "Head" or d.Name == "Torso" or d.Name:find("Arm") or d.Name:find("Leg"))
			if not body and d ~= hrp then
				d.CanCollide = false
				d.Massless = true
				if d:FindFirstAncestor("AKM") or d.Name == "Handle" then
					d.CanQuery = false
				end
			end
		end
	end
	local base = sp.CFrame
	local look = flat(base.LookVector)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	local pos = base.Position + Vector3.new(0, 3 - sp.Size.Y / 2, 0)
	m:PivotTo(CFrame.lookAt(pos, pos + look) * hrp.CFrame:ToObjectSpace(m:GetPivot()))
	local att = Instance.new("Attachment")
	att.Name = "AlignAtt"
	att.Parent = hrp
	local align = Instance.new("AlignOrientation")
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = att
	align.MaxTorque = 1e6
	align.Responsiveness = 14
	align.Enabled = false
	align.Parent = hrp
	m.Parent = folder
	pcall(function()
		hrp:SetNetworkOwner(nil)
	end)

	local pts = {}
	local pname = sp:GetAttribute("Patrol")
	local pf = pname and sp.Parent and sp.Parent:FindFirstChild(pname)
	if pf then
		for _, p in ipairs(pf:GetChildren()) do
			if p:IsA("BasePart") then
				table.insert(pts, p)
			end
		end
		table.sort(pts, function(a, b)
			return (tonumber(a.Name) or 0) < (tonumber(b.Name) or 0)
		end)
	end

	local E = {
		model = m,
		hum = hum,
		hrp = hrp,
		head = head,
		align = align,
		C = C,
		alive = true,
		state = "calm",
		stateAt = now(),
		aware = 0,
		seenTime = 0,
		lastSeen = -100,
		ammo = C.mag,
		moveToken = 0,
		moving = false,
		path = makePath(),
		home = pos,
		homeLook = CFrame.lookAt(pos, pos + look),
		patrol = pts,
		pi = 0,
		fireAfter = 0,
		shotsThisFight = 0,
		nextMove = 0,
	}
	enemies[m] = E
	m:SetAttribute("State", "calm")
	m:SetAttribute("Aim", false)

	local lastHp = hum.Health
	hum.HealthChanged:Connect(function(hp)
		if hp < lastHp and E.alive then
			E.hurtAt = now()
			local from = m:GetAttribute("HitFrom")
			if typeof(from) == "Vector3" then
				E.lastKnown = from
				if E.state ~= "combat" then
					E.lastSeen = now() - 1
					say(E, "hurt", true)
					setState(E, "combat")
				elseif math.random() < 0.35 then
					say(E, "hurt")
				end
			end
			-- flinch: a short pause in his fire
			E.fireAfter = math.max(E.fireAfter, now() + 0.35)
		end
		lastHp = hp
	end)
	hum.Died:Connect(function()
		if not E.alive then
			return
		end
		E.alive = false
		stopMove(E)
		enemies[m] = nil
		ragdoll(E)
		local respawn = sp:GetAttribute("Respawn")
		task.delay(20, function()
			if m.Parent then
				m:Destroy()
			end
		end)
		if respawn and sp.Parent then
			task.delay(respawn, function()
				if sp.Parent then
					spawnAt(sp)
				end
			end)
		end
	end)
	task.spawn(gunLoop, E)
end

local function consider(d)
	if d:IsA("BasePart") and d:GetAttribute("Enemy") and not spawned[d] then
		spawned[d] = true
		d.Transparency = 1
		d.CanCollide = false
		d.CanQuery = false
		d.Anchored = true
		task.defer(spawnAt, d)
	end
end
for _, d in ipairs(workspace:GetDescendants()) do
	consider(d)
end
workspace.DescendantAdded:Connect(consider)

-------------------------------------------------------------------- tick (staggered)
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.12 then
		return
	end
	local step = acc
	acc = 0
	for _, E in pairs(enemies) do
		if E.alive and E.model.Parent then
			local ok, err = pcall(think, E, step)
			if not ok then
				warn("SoldierAI", err)
			end
		end
	end
end)

-- player died: enemies calm down after a moment
local function hookPlayer(plr)
	local function onChar(c)
		local hum = c:WaitForChild("Humanoid")
		hum.Died:Connect(function()
			for _, E in pairs(enemies) do
				if E.alive and E.target == plr and E.state == "combat" then
					say(E, "kill")
					E.lastSeen = -100
					setState(E, "search")
					E.searchUntil = now() + 2
				end
			end
		end)
	end
	plr.CharacterAdded:Connect(onChar)
	if plr.Character then
		task.spawn(onChar, plr.Character)
	end
end
Players.PlayerAdded:Connect(hookPlayer)
for _, plr in ipairs(Players:GetPlayers()) do
	hookPlayer(plr)
end
