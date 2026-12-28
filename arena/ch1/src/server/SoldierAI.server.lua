-- Enemy soldier brain (server). Solo game: one player per server.
-- Spawns: any BasePart in workspace with attribute Enemy = "Soldier".
--   optional attributes: Patrol = name of a sibling Folder/Model holding parts 1,2,3.. ; Respawn = seconds (TEST)
-- States: calm (patrol / stand) -> suspicious (heard or half saw something) -> alert (reaction) -> combat (cover, peek, long bursts, reload)
--         -> search (last known spot) -> return.
-- He only shoots at what he sees. He notices you with his eyes (cone, distance, how long, crouched = later) or his ears: running far, walking near, crouching never.
local Moves = require(game:GetService("ReplicatedStorage"):WaitForChild("SoldierMoves"))
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local PathfindingService = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")
local Hub = require(game:GetService("ServerScriptService"):WaitForChild("EnemyHub")) -- knows who is held by the neck and who is gone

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
		stroll = 4.6, -- calm: slow, he owns the place
		walk = 8, -- with the gun up
		run = 16,
		sight = 120,
		fov = math.cos(math.rad(62)), -- half of his view when he expects nothing
		fovWide = math.cos(math.rad(100)), -- in a fight the head turns all the time
		near = 3, -- this close he feels you, whatever you do
		hearLoud = 160,
		hearQuiet = 16,
		hearRun = 38,
		hearWalk = 18, -- steps behind his back. Crouched you are silent
		react = { 0.28, 0.48 },
		burst = { 9, 18 }, -- he keeps shooting
		gap = 0.1, -- AKM ~600 rpm
		pause = { 0.18, 0.5 },
		hit = { 0.65, 0.50 }, -- how many of his bullets hit: near, far (the user: 50 to 65 out of 100)
		mag = 30,
		reload = 2.6,
		dmg = 8,
		dmgLimb = 5,
		dmgHead = 16,
		keepAway = 11, -- does not walk closer than this while he can see you
		forget = 7,
		searchTime = 8,
	},
}

local LINES = {
	spot = { "There he is!", "Contact!", "¡AHÍ ESTÁ!", "Over there!" },
	suspicious = { "Huh?", "Who's there?", "Hey..." },
	heard = { "Shots fired!", "Gunfire!", "You hear that?" },
	reload = { "Reloading!", "Cover me!", "Changing mag!" },
	hurt = { "I'm hit!", "Agh!", "Ugh!" },
	lost = { "Where'd he go?", "I lost him!", "Find him!" },
	flank = { "Moving!", "Flanking!", "Pushing up!" },
	calm = { "Must be nothing.", "All clear.", "Back to it." },
	kill = { "Got him.", "He's down." },
	body = { "Man down!", "He's dead!", "Someone's here!" },
	suppress = { "Keep him down!", "Pin him!", "Suppressing!" },
}

local enemies = {}
local bodies = {} -- where somebody fell: the others can find him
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
	E.hum.WalkSpeed = run and E.C.run or E.state == "calm" and E.C.stroll or E.C.walk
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

-------------------------------------------------------------------- facing (the chest never turns against the legs: the whole man turns, head, arms and gun do the last bit on the client)
local BLADE = math.rad(14) -- he stands a little sideways, left foot in front, so both arms reach the gun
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
	E.align.CFrame = CFrame.lookAt(Vector3.zero, d.Unit) * CFrame.Angles(0, -BLADE, 0)
	E.align.Enabled = true
	E.hum.AutoRotate = false
end

local function freeBody(E)
	E.align.Enabled = false
	E.hum.AutoRotate = true
	E.turning = false
end

-- keeps the point in front of him. Standing he lets it go some degrees to the side before he steps around, walking he always faces it
local function follow(E, point, slack)
	local off = math.abs(yawTo(E, point) - BLADE)
	if E.moving or off > slack then
		E.turning = true
	elseif off < math.rad(4) then
		E.turning = false
	end
	if E.turning then
		faceBody(E, point)
	end
end

local function lookAt(E, point)
	E.aimAt = point
	E.model:SetAttribute("AimAt", point)
end

-------------------------------------------------------------------- crouching (the client shows it, the server only needs to know how high his eyes are)
local EYE, EYE_LOW = 1.5, -0.1
local function setCrouch(E, on)
	if E.crouch ~= on then
		E.crouch = on
		E.model:SetAttribute("Crouch", on)
	end
end
local function eyeOf(E)
	return E.hrp.Position + Vector3.new(0, E.crouch and EYE_LOW or EYE, 0)
end

-- hidden: the gun comes down and close to him, else the barrel looks out of the wall. Out again: up, and only then he shoots
local function hide(E, on)
	E.hiding = on
	if on then
		E.hidAt = now()
	else
		E.fireAfter = math.max(E.fireAfter, now() + 0.3)
	end
	E.model:SetAttribute("Aim", not on)
end

-------------------------------------------------------------------- cover search: tall cover with a free spot next to it to step out, or low cover to kneel behind and shoot over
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

local PEEK = { 2.6, -2.6, 4, -4 }
local function findCover(E, threat, wantFlank)
	refreshFilter()
	overlap.FilterDescendantsInstances = envParams.FilterDescendantsInstances
	local here = E.hrp.Position
	local toThreat = flat(threat - here)
	local baseAng = math.atan2(toThreat.Z, toThreat.X)
	local best, bestScore
	for _, r in ipairs({ 0, 4, 7, 11, 16, 22 }) do
		if bestScore and bestScore <= r - (wantFlank and 16 or 2) then -- farther away it cannot get better
			break
		end
		for i = 0, r == 0 and 0 or 13 do
			local a = baseAng + i * math.pi / 7 + rnd(-0.12, 0.12)
			local s = standAt(here + Vector3.new(math.cos(a), 0, math.sin(a)) * r, here.Y)
			local dist = s and (threat - s).Magnitude or 0
			if dist > 9 then
				local low, high = s + Vector3.new(0, EYE_LOW - 0.4, 0), s + Vector3.new(0, EYE, 0)
				local wallLow = workspace:Raycast(low, threat - low, envParams)
				if wallLow and wallLow.Distance > 1.7 and wallLow.Distance < 6 and spotFree(s) then
					local wallHigh = workspace:Raycast(high, threat - high, envParams)
					local cover
					if not wallHigh then
						cover = { at = s, low = true }
					elseif wallHigh.Distance > 1.7 and wallHigh.Distance < 7 then
						local side = flat((threat - s):Cross(Vector3.yAxis))
						side = side.Magnitude > 0.1 and side.Unit or Vector3.xAxis
						for _, k in ipairs(PEEK) do
							local q = standAt(s + side * k, s.Y)
							if q and spotFree(q) then
								local eye = q + Vector3.new(0, EYE, 0)
								if not workspace:Raycast(eye, threat - eye, envParams) then
									cover = { at = s, peek = q }
									break
								end
							end
						end
					end
					if cover then
						local score = r + math.abs(dist - 28) * 0.35 - (cover.low and 2 or 0)
						if E.cover and (E.cover.at - s).Magnitude < 3 then
							score += 14 -- not the same place again
						end
						for _, o in pairs(enemies) do
							if o ~= E and o.alive and o.cover and (o.cover.at - s).Magnitude < 7 then
								score += 40
							end
						end
						if wantFlank and r > 0 then -- off to the side of the line to him
							score -= math.abs(flat(s - here).Unit:Dot(toThreat.Unit:Cross(Vector3.yAxis))) * 14
						end
						if not bestScore or score < bestScore then
							best, bestScore = cover, score
						end
					end
				end
			end
		end
	end
	if best then
		best.used, best.limit = 0, math.random(2, 4) -- so many times he comes out here, then he moves on
	end
	return best
end

-------------------------------------------------------------------- shooting
local function fire(E, plr)
	local c, _, root, head = playerParts(plr)
	if not c then
		return false
	end
	local C = E.C
	local origin = eyeOf(E) + Vector3.new(0, -0.25, 0)
	local dist = (root.Position - origin).Magnitude
	local pHum = c:FindFirstChildOfClass("Humanoid")
	-- how many hit is fixed (near 65, far 50 of 100). Only the first two of a fight go past you, so you know where it comes from
	E.shotsThisFight += 1
	local takes = plr:GetAttribute("Takes") -- he has a friend of theirs in his arms: they shoot worse and it hurts less
	local p = (C.hit[1] + (C.hit[2] - C.hit[1]) * math.clamp((dist - 15) / 60, 0, 1)) * (takes and 0.5 or 1)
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
		dmg *= takes or 1
		if dmg > 0 then
			pHum:TakeDamage(dmg)
			playerHit:FireClient(plr, origin, dmg)
		end
	end
	enemyRemote:FireAllClients("shot", E.model, origin, endPos, r and r.Normal, r and r.Instance)
	E.ammo -= 1
	return true
end
-- he does not see you but knows the corner: bullets into it keep you there
local function fireAt(E, point)
	local origin = eyeOf(E) + Vector3.new(0, -0.25, 0)
	local dir = (point + Vector3.new(rnd(-1.3, 1.3), rnd(-0.8, 1.4), rnd(-1.3, 1.3)) - origin).Unit * 450
	local r = workspace:Raycast(origin, dir, losParams)
	if r and r.Distance < 6 then
		return false -- only his own cover
	end
	if r then
		local hum = r.Instance.Parent and r.Instance.Parent:FindFirstChildOfClass("Humanoid")
		local plr = hum and Players:GetPlayerFromCharacter(r.Instance.Parent)
		local dmg = plr and E.C.dmgLimb * (plr:GetAttribute("Takes") or 1) or 0
		if dmg > 0 then
			hum:TakeDamage(dmg)
			playerHit:FireClient(plr, origin, dmg)
		end
	end
	enemyRemote:FireAllClients("shot", E.model, origin, r and r.Position or origin + dir, r and r.Normal, r and r.Instance)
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

-- gun thread: long bursts while he sees you, short ones into your corner when you just went behind it
local function facing(E)
	local y = yawTo(E, E.aimAt or E.hrp.Position)
	return y > math.rad(-30) and y < math.rad(58) -- as far as his arms take the gun
end
local function gunLoop(E)
	while E.alive do
		local plr = E.target
		local free = not E.held and E.state == "combat" and plr and not E.reloading and not E.running and not E.hiding and now() >= E.fireAfter and facing(E)
		if free and E.ammo <= 0 then
			reload(E)
			task.wait(0.1)
		elseif free and E.visible then
			for _ = 1, math.random(E.C.burst[1], E.C.burst[2]) do
				if not (E.alive and not E.held and E.visible and E.ammo > 0 and not E.running and not E.hiding and E.state == "combat") then
					break
				end
				fire(E, plr)
				task.wait(E.C.gap)
			end
			task.wait(rnd(E.C.pause[1], E.C.pause[2]))
		elseif free and E.lastKnown and E.ammo > 10 and now() - E.lastSeen > 0.25 and now() - E.lastSeen < 2.4 and math.random() < 0.5 then
			for i = 1, math.random(3, 6) do
				if not E.alive or E.held or E.visible or E.running or E.hiding or E.state ~= "combat" or not fireAt(E, E.lastKnown + Vector3.new(0, 0.8, 0)) then
					break
				end
				if i == 2 then
					say(E, "suppress")
				end
				task.wait(E.C.gap)
			end
			task.wait(rnd(0.3, 0.7))
		else
			if E.ammo < E.C.mag * 0.4 and not E.reloading and E.state == "combat" and not E.visible then
				reload(E)
			end
			task.wait(0.08)
		end
	end
end

-------------------------------------------------------------------- perception
local function perceive(E, dt)
	local best, bestD
	local eye = eyeOf(E)
	local look = flat(E.hrp.CFrame.LookVector)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.zAxis
	E.hearing = false
	for _, plr in ipairs(Players:GetPlayers()) do
		local c, _, root, head = playerParts(plr)
		if c then
			local d = head.Position - eye
			local dist = d.Magnitude
			local sneaking = c:GetAttribute("Crouching") == true
			local speed = plr:GetAttribute("Takes") and 0 or flat(root.AssemblyLinearVelocity).Magnitude -- while he holds somebody he stands still on his phone, but the server keeps the last speed it heard of
			local behind = Hub.now() - (plr:GetAttribute("BehindAt") or -9) < 0.8 -- the button to grab somebody is there: on a phone the thumb has to leave CROUCH for it, nobody hears that
			local seen = false
			local middle = 1 -- how much in the middle of his view
			if dist < E.C.sight then
				local dir = flat(d).Magnitude > 0.1 and flat(d).Unit or look
				local cone = (E.state == "calm" or E.state == "suspicious") and E.C.fov or E.C.fovWide
				local dot = dir:Dot(look)
				local ad = E.aimAt and flat(E.aimAt - eye)
				if ad and ad.Magnitude > 0.5 then
					dot = math.max(dot, dir:Dot(ad.Unit))
				end
				if (dist < E.C.near and not behind or dot > cone) and (canSee(eye, c, head.Position) or canSee(eye, c, root.Position)) then
					seen = true
					middle = math.clamp((dot - cone) / (1 - cone), 0, 1)
				end
			end
			-- ears: shots, and steps in his back
			local shotAt = plr:GetAttribute("ShotAt")
			if shotAt and shotAt ~= E.heardShot then
				E.heardShot = shotAt
				local sp, sd = plr:GetAttribute("ShotPos"), plr:GetAttribute("ShotDir")
				local range = plr:GetAttribute("ShotQuiet") and E.C.hearQuiet or E.C.hearLoud
				if typeof(sp) == "Vector3" and now() - shotAt < 1 then
					if typeof(sd) == "Vector3" then -- did it go past his head?
						local to = eye - (sp + Vector3.new(0, 1.5, 0))
						local along = to:Dot(sd)
						if along > 0 and (to - sd * along).Magnitude < 3.5 then
							E.nearMissAt = now()
							range = math.max(range, 200)
						end
					end
					if (sp - eye).Magnitude < range then
						E.heard, E.heardAt, E.heardKind = sp, now(), "shot"
					end
				end
			end
			local ear = behind and 0 or speed > 15 and E.C.hearRun or speed > 7 and not sneaking and E.C.hearWalk or 0
			if ear > 0 and not seen and dist < ear then
				if dist > ear * 0.55 and not canSee(eye, c, head.Position) then
					ear = 0 -- a wall in between swallows half of it
				end
				if ear > 0 then
					E.heard, E.heardAt, E.heardKind, E.hearing = root.Position, now(), "steps", true
				end
			end
			if seen and (not bestD or dist < bestD) then
				best, bestD = plr, dist
				E.notice = math.clamp(3.6 - dist / 28, 0.5, 3.4) * (0.45 + 0.55 * middle) * (sneaking and 0.55 or 1) * (speed < 1 and 0.75 or speed > 15 and 1.4 or 1)
				if plr:GetAttribute("Takes") then -- he sees how a friend is grabbed: no doubt any more
					E.notice = 12
				end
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
		E.aware = math.min(1.2, E.aware + dt * (E.state == "combat" and 10 or bestD < E.C.near and 8 or E.notice))
	else
		E.visible = false
		E.seenTime = math.max(0, E.seenTime - dt * 0.6)
		if E.hearing and (E.state == "calm" or E.state == "suspicious") then
			E.aware = math.min(1.2, math.max(E.aware, 0.4) + dt * 0.9) -- steps behind him: he turns around, about 0.7 s later he is sure
			E.lastKnown = E.heard
		elseif E.state == "calm" or E.state == "suspicious" then
			E.aware = math.max(0, E.aware - dt * 0.12)
		end
	end
end

-- a dead friend on the ground
local function findsBody(E)
	local eye = eyeOf(E)
	local look = flat(E.hrp.CFrame.LookVector)
	for i = #bodies, 1, -1 do
		local b = bodies[i]
		if now() - b.t > 18 then
			table.remove(bodies, i)
		elseif not b.found[E] and now() - b.t > 0.8 then
			local d = b.at - eye
			if d.Magnitude < 45 and flat(d).Unit:Dot(look) > 0.35 and not workspace:Raycast(eye, d * 0.95, envParams) then
				b.found[E] = true
				return b.at
			end
		end
	end
	return nil
end

-------------------------------------------------------------------- brain
local setState

local function alertSquad(E, pos)
	for _, o in pairs(enemies) do
		if o ~= E and o.alive and not o.held and (o.state == "calm" or o.state == "suspicious" or o.state == "search")
			and (o.hrp.Position - E.hrp.Position).Magnitude < 65 then
			task.delay(rnd(0.3, 0.9), function()
				if o.alive and not o.held and o.state ~= "combat" and o.state ~= "alert" then
					o.lastKnown = pos
					o.lastSeen = now() - 2.5 -- he was told where: he goes there, he does not ask where you are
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
	Hub.state(E.model, s)
	setCrouch(E, false)
	E.hiding, E.hunting, E.arrives = false, false, false
	if s == "calm" then
		E.model:SetAttribute("Aim", false)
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
		E.fireAfter = now() + (E.model:GetAttribute("Aim") and 0.1 or 0.35) + (E.target and E.target:GetAttribute("Takes") and 1.2 or 0) -- the gun has to come up first. A friend in the line: he waits
		E.model:SetAttribute("Aim", true)
		E.shotsThisFight = 0
		E.nextMove = now() + rnd(0.3, 1.2)
		alertSquad(E, E.lastKnown)
	elseif s == "search" then
		E.aware = 0 -- he has to see him again, or he shouts "there he is" for ever
		E.model:SetAttribute("Aim", false) -- half up while he looks around (SoldierLife knows the state)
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
		E.waitUntil = now() + rnd(3, 9) -- stands there, looks around, does something with his gun
		local f = pts[E.pi].CFrame.LookVector
		lookAt(E, E.hrp.Position + f * 20 + Vector3.new(0, 1.5, 0))
	end)
end

local function strafe(E, threat, t)
	-- nothing to hide behind: he never stands still, he walks sideways and keeps shooting
	local away = flat(E.hrp.Position - threat)
	away = away.Magnitude > 0.1 and away.Unit or Vector3.xAxis
	E.side = math.random() < 0.65 and -(E.side or 1) or (E.side or 1)
	local close = (threat - E.hrp.Position).Magnitude < E.C.keepAway + 2
	for _, k in ipairs({ E.side, -E.side }) do
		local s = standAt(E.hrp.Position + away:Cross(Vector3.yAxis) * k * rnd(4, 7) + (close and away * 5 or Vector3.zero), E.hrp.Position.Y)
		if s and spotFree(s) then
			goTo(E, s, false)
			break
		end
	end
	E.nextMove = t + rnd(1.2, 2.2)
end

local searchedAt = -9
local function combat(E)
	local t = now()
	if not E.visible and E.heard and t - (E.heardAt or 0) < 0.3 then
		E.lastKnown = E.heard
	end
	local threat = E.lastKnown or E.hrp.Position
	local tHead = threat + Vector3.new(0, 1.5, 0)
	lookAt(E, tHead)

	-- running, or walking to where he lost you: he looks where he goes. Else he faces you
	if E.moving and (E.running or E.hunting and not E.visible) then
		freeBody(E)
	else
		follow(E, threat, math.rad(26))
	end

	-- lost him: first the gun stays on the corner, then he goes and looks
	local gone = t - E.lastSeen
	if not E.visible and gone > (E.patience or 3) and not E.reloading then
		if not E.hunting then
			E.hunting = true
			E.cover = nil
			setCrouch(E, false)
			hide(E, false)
			goTo(E, threat, false, function()
				E.hunting = false
				if E.alive and E.state == "combat" and not E.visible then
					setState(E, "search")
				end
			end)
		end
		if gone > E.C.forget + 4 then
			setState(E, "search")
		end
		return
	end
	if E.moving then
		-- walking toward him and he is in sight and close: stop, hold distance
		if E.visible and not E.running and (threat - E.hrp.Position).Magnitude < E.C.keepAway
			and (E.moveGoal - threat).Magnitude < (E.hrp.Position - threat).Magnitude then
			stopMove(E)
			E.hunting = false
		end
		return
	end
	E.hunting = false

	local C = E.cover
	local inCover = C and ((E.hrp.Position - C.at).Magnitude < 2.2 or C.peek and (E.hrp.Position - C.peek).Magnitude < 2.2)
	local hot = t - (E.hurtAt or -9) < 1.2 or t - (E.nearMissAt or -9) < 0.6

	-- a place to fight from: at once when he is shot at in the open, or when this one is used up or does not hide him any more
	local open = not inCover and (hot or E.reloading or t >= E.nextMove)
	local bad = inCover and (C.used >= C.limit and not E.hiding or E.hiding and E.visible and t - E.hidAt > 0.5)
	if (open or bad) and t >= (E.lookAgain or 0) and t - searchedAt > 0.05 then -- one after the other, every search costs up to 300 rays
		searchedAt = t
		local squad = 0
		for _, o in pairs(enemies) do
			if o.alive and o.state == "combat" then
				squad += 1
			end
		end
		local flank = squad > 1 and math.random() < 0.5
		local cov = findCover(E, tHead, flank)
		E.lookAgain = t + 0.7
		E.cover = cov
		setCrouch(E, false)
		if cov then
			local far = (cov.at - E.hrp.Position).Magnitude > 7
			if flank and far then
				say(E, "flank")
			end
			E.nextMove = t + rnd(5, 9)
			E.arrives = true
			hide(E, false)
			goTo(E, cov.at, far or hot)
		else
			hide(E, false)
			strafe(E, threat, t)
		end
		return
	end
	if not inCover then
		if E.visible and (threat - E.hrp.Position).Magnitude < E.C.keepAway - 2 then
			strafe(E, threat, t)
		end
		return
	end

	-- behind it: hide, come out and shoot, hide again
	if E.arrives then
		E.arrives = false
		hide(E, true)
		E.hideUntil = t + rnd(0.4, 1.1)
	end
	if E.hiding then
		setCrouch(E, C.low == true)
		if not E.reloading and t > E.hideUntil then
			hide(E, false)
			C.used += 1
			E.outUntil = t + rnd(3, 5.5)
			if C.low then
				setCrouch(E, false)
			else
				goTo(E, C.peek, false)
			end
		end
	elseif E.reloading or t > E.outUntil or hot and math.random() < 0.25 or not E.visible and gone > 1.6 and math.random() < 0.2 then
		hide(E, true)
		E.hideUntil = t + rnd(0.5, 1.2) * (E.hum.Health < 45 and 1.8 or 1)
		if C.low then
			setCrouch(E, true)
		else
			goTo(E, C.at, false)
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
		freeBody(E)
		return
	end
	if E.aimAt then
		follow(E, E.aimAt, math.rad(40))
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
		elseif E.heard and E.heardKind == "shot" and t - (E.heardAt or 0) < 0.3 and E.state ~= "search" then
			-- gunfire nearby: he goes there, ready to fight
			E.lastKnown = E.heard
			E.lastSeen = t - 4.5
			say(E, "heard", true)
			setState(E, "combat")
		elseif E.state == "search" and E.heard and t - (E.heardAt or 0) < 0.3 then
			E.lastKnown = E.heard
			lookAt(E, E.heard + Vector3.new(0, 1.5, 0))
			faceBody(E, E.heard)
			E.searchLook = t + 1.2
		elseif E.state == "calm" and E.aware > 0.3 then
			setState(E, "suspicious")
		else
			local dead = findsBody(E)
			if dead then
				say(E, "body", true)
				E.lastKnown = dead
				E.lastSeen = t - 4.5
				alertSquad(E, dead)
				setState(E, "combat")
			end
		end
	end

	if E.state == "calm" then
		if E.moving or not E.aimAt then
			freeBody(E)
		else
			follow(E, E.aimAt, math.rad(75)) -- the head looks around, he only steps around when it is behind him
		end
		patrol(E)
	elseif E.state == "suspicious" then
		if E.lastKnown then
			lookAt(E, E.lastKnown + Vector3.new(0, 1.5, 0))
			follow(E, E.lastKnown, math.rad(45))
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
			follow(E, E.lastKnown, math.rad(26))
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

-------------------------------------------------------------------- death
-- The server only turns him into a still thing that nothing bumps into. How he falls, the gun that drops and the rest is shown by SoldierAnim (attribute Dead)
local function fallen(E)
	local m = E.model
	m:SetAttribute("Aim", false)
	E.align.Enabled = false
	E.hum.PlatformStand = true
	E.hum.AutoRotate = false
	E.hrp.Anchored = true
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		end
	end
	m:SetAttribute("Dead", true)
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
	hum.WalkSpeed = C.stroll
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
	-- the server's own copy stands in the same straight pose the clients draw, else its old one shines through on the screen
	local J = Moves.pose({ aim = 0, twist = 0, pitch = 0, breath = 0 })
	local ra = m["Right Arm"]
	for n, jt in pairs({ root = hrp:FindFirstChild("RootJoint"), neck = m.Torso:FindFirstChild("Neck"), rs = m.Torso:FindFirstChild("Right Shoulder"), ls = m.Torso:FindFirstChild("Left Shoulder"), rh = m.Torso:FindFirstChild("Right Hip"), lh = m.Torso:FindFirstChild("Left Hip") }) do
		jt.C0 = J[n]
	end
	for _, w in ipairs(m:GetDescendants()) do
		if w:IsA("Weld") and w.Part0 == ra and w:FindFirstAncestor("AKM") then
			w.C0 = J.gun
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
	align.MaxAngularVelocity = 7 -- he steps around, he does not snap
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
		hideUntil = 0, -- cover: hides until, comes out until
		outUntil = 0,
		hidAt = 0,
		patience = rnd(2, 4.5), -- how long the gun stays on the corner you went behind
	}
	enemies[m] = E
	m:SetAttribute("State", "calm")
	m:SetAttribute("Aim", false)

	local lastHp = hum.Health
	hum.HealthChanged:Connect(function(hp)
		if m:GetAttribute("Killed") then -- from behind, without a sound: he tells nobody anything
			return
		end
		if hp < lastHp and E.alive then
			E.hurtAt = now()
			local from = m:GetAttribute("HitFrom")
			if typeof(from) == "Vector3" then
				E.lastKnown = from
				if E.state ~= "combat" then
					E.lastSeen = now() - 1
					if hp > 0 then
						say(E, "hurt", true)
					end
					setState(E, "combat")
				elseif hp > 0 and math.random() < 0.35 then
					say(E, "hurt")
				end
			end
			-- flinch: a short pause in his fire
			E.fireAfter = math.max(E.fireAfter, now() + 0.35)
		end
		lastHp = hp
	end)
	function E.finish()
		if not E.alive then
			return
		end
		E.alive = false
		stopMove(E)
		enemies[m] = nil
		Hub.gone(m, m:GetAttribute("Killed"))
		table.insert(bodies, { at = m:GetAttribute("Lies") or hrp.Position - Vector3.new(0, 2, 0), t = now(), found = {} })
		fallen(E)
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
	end
	hum.Died:Connect(E.finish)
	Hub.add(m, sp, function(on) -- somebody has him by the neck (on), or had to let him go
		if on then
			E.held = true
			stopMove(E)
			align.Enabled = false
			m:SetAttribute("Aim", false)
			hrp.Anchored = true -- the client draws him against this root: it may not move under him
			local words = head:FindFirstChild("Callout")
			if words then
				words:Destroy()
			end
			return
		elseif not (E.alive and E.held) then
			return
		end
		hrp.Anchored = false
		pcall(function() -- anchoring forgot that he belongs to the server: else my phone would move him, because I stand next to him
			hrp:SetNetworkOwner(nil)
		end)
		hum:MoveTo(hrp.Position) -- he stands somewhere else now: not back to where he was grabbed
		local wait = (m:GetAttribute("Stun") or 0) - Hub.now()
		if wait <= 0 then
			E.held = false
			return
		end
		task.delay(wait, function() -- dazed for a moment, then he knows very well who that was
			if not E.alive or Hub.held(m) then
				return
			end
			E.held = false
			for _, plr in ipairs(Players:GetPlayers()) do
				local _, _, root = playerParts(plr)
				if root then
					E.target, E.lastKnown, E.lastSeen, E.aware = plr, root.Position, now(), 1.2
					setState(E, "alert")
				end
			end
		end)
	end)
	task.spawn(gunLoop, E)
end

Hub.Died:Connect(function(m) -- the engine did not say Died for an anchored man: he is gone all the same
	local E = enemies[m]
	if E then
		E.finish()
	end
end)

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
	if acc < 0.1 then
		return
	end
	local step = acc
	acc = 0
	for _, E in pairs(enemies) do
		if E.alive and not E.held and E.model.Parent then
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
