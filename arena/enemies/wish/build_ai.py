"""build_ai.py : base.lua (the brain before the wish list of 2026-12-22) -> SoldierAI.server.lua"""
s=open('base.lua').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:140]); s=s.replace(a,b)
def cut(a,b,new): # everything from a up to (not with) b
    global s
    assert s.count(a)==1,(s.count(a),a[:100]); i=s.index(a); j=s.index(b,i+len(a)); s=s[:i]+new+s[j:]
r('''-- States: calm (patrol / stand) -> suspicious -> alert (reaction) -> combat (cover, peek, bursts, reload)
--         -> search (last known spot) -> return.
-- Built from: F.E.A.R. (cover-to-cover moves, callouts), first shots miss on purpose, reaction delay.
''','''-- States: calm (patrol / stand) -> suspicious (heard or half saw something) -> alert (reaction) -> combat (cover, peek, long bursts, reload)
--         -> search (last known spot) -> return.
-- He only shoots at what he sees. He notices you with his eyes (cone, distance, how long, crouched = later) or his ears: running far, walking near, crouching never.
''')
cut('''		walk = 8,
''','''		mag = 30,''','''		stroll = 4.6, -- calm: slow, he owns the place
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
''')
r('''		dmg = 7,
		dmgLimb = 5,
		dmgHead = 12,
		keepAway = 12, -- does not walk closer than this while he can see you
''','''		dmg = 8,
		dmgLimb = 5,
		dmgHead = 16,
		keepAway = 11, -- does not walk closer than this while he can see you
''')
r('''	kill = { "Got him.", "He's down." },
''','''	kill = { "Got him.", "He's down." },
	body = { "Man down!", "He's dead!", "Someone's here!" },
	suppress = { "Keep him down!", "Pin him!", "Suppressing!" },
''')
r('local enemies = {}\n','local enemies = {}\nlocal bodies = {} -- where somebody fell: the others can find him\n')
# ---- crouching and the height of his eyes
r('-------------------------------------------------------------------- cover search (spots that hide you from the threat, with a free peek spot next to them)\n','''-------------------------------------------------------------------- crouching (the client shows it, the server only needs to know how high his eyes are)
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

-------------------------------------------------------------------- cover search: tall cover with a free spot next to it to step out, or low cover to kneel behind and shoot over
''')
cut('local function findCover(E, threat, wantFlank)\n','-------------------------------------------------------------------- shooting\n','''local PEEK = { 2.6, -2.6, 4, -4 }
local function findCover(E, threat, wantFlank)
	refreshFilter()
	overlap.FilterDescendantsInstances = envParams.FilterDescendantsInstances
	local here = E.hrp.Position
	local toThreat = flat(threat - here)
	local baseAng = math.atan2(toThreat.Z, toThreat.X)
	local best, bestScore
	for _, r in ipairs({ 0, 4, 7, 11, 16, 22 }) do
		for i = 0, r == 0 and 0 or 13 do
			local a = baseAng + i * math.pi / 7 + rnd(-0.12, 0.12)
			local s = standAt(here + Vector3.new(math.cos(a), 0, math.sin(a)) * r, here.Y)
			local dist = s and (threat - s).Magnitude or 0
			if dist > 9 then
				local low, high = s + Vector3.new(0, EYE_LOW - 0.4, 0), s + Vector3.new(0, EYE, 0)
				local wallLow = workspace:Raycast(low, threat - low, envParams)
				if wallLow and wallLow.Distance < 6 and spotFree(s) then
					local wallHigh = workspace:Raycast(high, threat - high, envParams)
					local cover
					if not wallHigh then
						cover = { at = s, low = true }
					elseif wallHigh.Distance < 7 then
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

''')
# ---- shooting
cut('''	local origin = E.head.Position + Vector3.new(0, -0.25, 0)
''','	local aimPart\n','''	local origin = eyeOf(E) + Vector3.new(0, -0.25, 0)
	local dist = (root.Position - origin).Magnitude
	local pHum = c:FindFirstChildOfClass("Humanoid")
	-- how many hit is fixed (near 65, far 50 of 100). Only the first two of a fight go past you, so you know where it comes from
	E.shotsThisFight += 1
	local p = C.hit[1] + (C.hit[2] - C.hit[1]) * math.clamp((dist - 15) / 60, 0, 1)
	local hit = E.shotsThisFight > 2 and math.random() < p
''')
r('''	enemyRemote:FireAllClients("shot", E.model, origin, endPos, r and r.Normal, r and r.Instance)
	E.ammo -= 1
	return true
end
''','''	enemyRemote:FireAllClients("shot", E.model, origin, endPos, r and r.Normal, r and r.Instance)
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
		if plr then
			hum:TakeDamage(E.C.dmgLimb)
			playerHit:FireClient(plr, origin)
		end
	end
	enemyRemote:FireAllClients("shot", E.model, origin, r and r.Position or origin + dir, r and r.Normal, r and r.Instance)
	E.ammo -= 1
	return true
end
''')
cut('-- gun thread: bursts while the brain says the shot is clear\n','-------------------------------------------------------------------- perception\n','''-- gun thread: long bursts while he sees you, short ones into your corner when you just went behind it
local function facing(E)
	return math.abs(yawTo(E, E.aimAt or E.hrp.Position)) < math.rad(95)
end
local function gunLoop(E)
	while E.alive do
		local plr = E.target
		local free = E.state == "combat" and plr and not E.reloading and not E.running and now() >= E.fireAfter and facing(E)
		if free and E.ammo <= 0 then
			reload(E)
			task.wait(0.1)
		elseif free and E.visible then
			for _ = 1, math.random(E.C.burst[1], E.C.burst[2]) do
				if not (E.alive and E.visible and E.ammo > 0 and not E.running and E.state == "combat") then
					break
				end
				fire(E, plr)
				task.wait(E.C.gap)
			end
			task.wait(rnd(E.C.pause[1], E.C.pause[2]))
		elseif free and not E.hiding and E.lastKnown and E.ammo > 10 and now() - E.lastSeen > 0.25 and now() - E.lastSeen < 2.4 and math.random() < 0.5 then
			say(E, "suppress")
			for _ = 1, math.random(3, 6) do
				if not E.alive or E.visible or E.running or E.hiding or E.state ~= "combat" or not fireAt(E, E.lastKnown + Vector3.new(0, 0.8, 0)) then
					break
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

''')
# ---- senses
cut('local function perceive(E, dt)\n','-------------------------------------------------------------------- brain\n','''local function perceive(E, dt)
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
			local speed = flat(root.AssemblyLinearVelocity).Magnitude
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
				if (dist < E.C.near or dot > cone) and (canSee(eye, c, head.Position) or canSee(eye, c, root.Position)) then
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
			local ear = speed > 15 and E.C.hearRun or speed > 7 and not sneaking and E.C.hearWalk or 0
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

''')
# ---- brain
r('''			and (o.hrp.Position - E.hrp.Position).Magnitude < 80 then''','''			and (o.hrp.Position - E.hrp.Position).Magnitude < 65 then''')
r('''	if s == "calm" then
		E.model:SetAttribute("Aim", false)
		E.hum.WalkSpeed = E.C.walk
''','''	setCrouch(E, false)
	E.hiding = false
	if s == "calm" then
		E.model:SetAttribute("Aim", false)
''')
cut('local function combat(E)\n','local function search(E)\n','''local function strafe(E, threat, t)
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

local function combat(E)
	local t = now()
	if not E.visible and E.heard and t - (E.heardAt or 0) < 0.3 then
		E.lastKnown = E.heard
	end
	local threat = E.lastKnown or E.hrp.Position
	local tHead = threat + Vector3.new(0, 1.5, 0)
	lookAt(E, tHead)

	-- legs: when standing, turn the whole body only if the twist is not enough
	if not E.moving then
		if math.abs(yawTo(E, threat)) > math.rad(70) then
			faceBody(E, threat)
		end
	elseif E.running then
		freeBody(E)
	end

	-- lost him: first the gun stays on the corner, then he goes and looks
	local gone = t - E.lastSeen
	if not E.visible and gone > (E.patience or 3) and not E.reloading then
		if not E.hunting then
			E.hunting = true
			E.cover = nil
			setCrouch(E, false)
			E.hiding = false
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
	if (open or bad) and t >= (E.lookAgain or 0) then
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
			E.hiding, E.hidAt = true, t
			E.hideUntil = t + rnd(0.5, 1.2) + (far and 1.2 or 0.4)
			goTo(E, cov.at, far or hot)
		else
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
	if E.hiding then
		setCrouch(E, C.low == true)
		if not E.reloading and t > E.hideUntil then
			E.hiding = false
			C.used += 1
			E.outUntil = t + rnd(2.2, 4.2)
			if C.low then
				setCrouch(E, false)
			else
				goTo(E, C.peek, false)
			end
		end
	elseif E.reloading or t > E.outUntil or hot and math.random() < 0.25 or not E.visible and gone > 1.6 and math.random() < 0.2 then
		E.hiding, E.hidAt = true, t
		E.hideUntil = t + rnd(0.6, 1.5) * (E.hum.Health < 45 and 1.8 or 1)
		if C.low then
			setCrouch(E, true)
		else
			goTo(E, C.at, false)
		end
	end
end

''')
r('''		elseif E.heard and t - (E.heardAt or 0) < 0.3 and E.state ~= "search" then
			-- gunfire nearby: straight into a fight-ready search of that spot
			E.lastKnown = E.heard
			E.lastSeen = t - 4.5
			say(E, "heard", true)
			setState(E, "combat")
		elseif E.state == "calm" and E.aware > 0.3 then
			setState(E, "suspicious")
		end
''','''		elseif E.heard and E.heardKind == "shot" and t - (E.heardAt or 0) < 0.3 and E.state ~= "search" then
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
''')
r('''			lookAt(E, E.lastKnown + Vector3.new(0, 1.5, 0))
			if math.abs(yawTo(E, E.lastKnown)) > math.rad(80) then
				faceBody(E, E.lastKnown)
			end
		end
		if E.aware <= 0.05 then''','''			lookAt(E, E.lastKnown + Vector3.new(0, 1.5, 0))
			if math.abs(yawTo(E, E.lastKnown)) > math.rad(50) then
				faceBody(E, E.lastKnown)
			end
		end
		if E.aware <= 0.05 then''')
r('E.hum.WalkSpeed = run and E.C.run or E.C.walk\n','E.hum.WalkSpeed = run and E.C.run or E.state == "calm" and E.C.stroll or E.C.walk\n')
r('	hum.WalkSpeed = C.walk\n','	hum.WalkSpeed = C.stroll\n')
r('''		shotsThisFight = 0,
		nextMove = 0,
''','''		shotsThisFight = 0,
		nextMove = 0,
		hideUntil = 0, -- cover: hides until, comes out until
		outUntil = 0,
		hidAt = 0,
		patience = rnd(2, 4.5), -- how long the gun stays on the corner you went behind
''')
r('''		enemies[m] = nil
		fallen(E)
''','''		enemies[m] = nil
		table.insert(bodies, { at = hrp.Position - Vector3.new(0, 2, 0), t = now(), found = {} })
		fallen(E)
''')
r('	if acc < 0.12 then\n','	if acc < 0.1 then\n')
s=s.replace('E.peeking = false\n','E.hiding = false\n') if 'E.peeking' in s and 0 else s
# ---- what the reviewers found (2026-12-22): the barrel came out of the wall while he hid, the first shot came before the gun was up
r("""				if wallLow and wallLow.Distance < 6 and spotFree(s) then""","""				if wallLow and wallLow.Distance > 1.7 and wallLow.Distance < 6 and spotFree(s) then""")
r("""					elseif wallHigh.Distance < 7 then""","""					elseif wallHigh.Distance > 1.7 and wallHigh.Distance < 7 then""")
r("""		E.model:SetAttribute("Aim", true)
		E.shotsThisFight = 0
		E.fireAfter = now() + 0.1
""","""		E.fireAfter = now() + (E.model:GetAttribute("Aim") and 0.1 or 0.35) -- the gun has to come up first
		E.model:SetAttribute("Aim", true)
		E.shotsThisFight = 0
""")
r("""-------------------------------------------------------------------- cover search""","""-- hidden: the gun comes down and close to him, else the barrel looks out of the wall. Out again: up, and only then he shoots
local function hide(E, on)
	E.hiding = on
	if on then
		E.hidAt = now()
	else
		E.fireAfter = math.max(E.fireAfter, now() + 0.3)
	end
	E.model:SetAttribute("Aim", not on)
end

-------------------------------------------------------------------- cover search""")
r("""			E.hiding, E.hidAt = true, t
			E.hideUntil = t + rnd(0.5, 1.2) + (far and 1.2 or 0.4)
""","""			E.hideUntil = t + rnd(0.5, 1.2) + (far and 1.2 or 0.4)
			hide(E, true)
""")
r("""			E.hiding = false
			C.used += 1
""","""			hide(E, false)
			C.used += 1
""")
r("""		E.hiding, E.hidAt = true, t
		E.hideUntil = t + rnd(0.6, 1.5) * (E.hum.Health < 45 and 1.8 or 1)
""","""		hide(E, true)
		E.hideUntil = t + rnd(0.6, 1.5) * (E.hum.Health < 45 and 1.8 or 1)
""")
r("""			setCrouch(E, false)
			E.hiding = false
			goTo(E, threat, false, function()""","""			setCrouch(E, false)
			hide(E, false)
			goTo(E, threat, false, function()""")
r("""		else
			strafe(E, threat, t)
		end
		return
	end
	if not inCover then""","""		else
			hide(E, false)
			strafe(E, threat, t)
		end
		return
	end
	if not inCover then""")
# he hides when he has arrived, on the way he may still shoot
r("""			E.hideUntil = t + rnd(0.5, 1.2) + (far and 1.2 or 0.4)
			hide(E, true)
""","""			E.arrives = true
			hide(E, false)
""")
r("""	-- behind it: hide, come out and shoot, hide again
	if E.hiding then
""","""	-- behind it: hide, come out and shoot, hide again
	if E.arrives then
		E.arrives = false
		hide(E, true)
		E.hideUntil = t + rnd(0.4, 1.1)
	end
	if E.hiding then
""")
r("""		local free = E.state == "combat" and plr and not E.reloading and not E.running and now() >= E.fireAfter and facing(E)
""","""		local free = E.state == "combat" and plr and not E.reloading and not E.running and not E.hiding and now() >= E.fireAfter and facing(E)
""")
r("""		elseif free and not E.hiding and E.lastKnown and E.ammo > 10""","""		elseif free and E.lastKnown and E.ammo > 10""")
r("""				if not (E.alive and E.visible and E.ammo > 0 and not E.running and E.state == "combat") then""","""				if not (E.alive and E.visible and E.ammo > 0 and not E.running and not E.hiding and E.state == "combat") then""")
# phones: nearest places first and stop as soon as nothing farther can be better, one search per moment for the whole squad
r("""	for _, r in ipairs({ 0, 4, 7, 11, 16, 22 }) do
		for i = 0, r == 0 and 0 or 13 do
""","""	for _, r in ipairs({ 0, 4, 7, 11, 16, 22 }) do
		if bestScore and bestScore <= r - (wantFlank and 16 or 2) then -- farther away it cannot get better
			break
		end
		for i = 0, r == 0 and 0 or 13 do
""")
r("""	if (open or bad) and t >= (E.lookAgain or 0) then
""","""	if (open or bad) and t >= (E.lookAgain or 0) and t - searchedAt > 0.05 then -- one after the other, every search costs up to 300 rays
		searchedAt = t
""")
r("""local function combat(E)
""","""local searchedAt = -9
local function combat(E)
""")
# the player's screen reacts to how hard it was; longer out of cover than behind it
r("""		pHum:TakeDamage(dmg)
		playerHit:FireClient(plr, origin)
""","""		pHum:TakeDamage(dmg)
		playerHit:FireClient(plr, origin, dmg)
""")
r("""			hum:TakeDamage(E.C.dmgLimb)
			playerHit:FireClient(plr, origin)
""","""			hum:TakeDamage(E.C.dmgLimb)
			playerHit:FireClient(plr, origin, E.C.dmgLimb)
""")
r("""			E.outUntil = t + rnd(2.2, 4.2)
""","""			E.outUntil = t + rnd(3, 5.5)
""")
r("""		E.hideUntil = t + rnd(0.6, 1.5) * (E.hum.Health < 45 and 1.8 or 1)
""","""		E.hideUntil = t + rnd(0.5, 1.2) * (E.hum.Health < 45 and 1.8 or 1)
""")
# second reading (2026-12-22)
r("""			task.delay(rnd(0.3, 0.9), function()
				if o.alive and o.state ~= "combat" and o.state ~= "alert" then
					o.lastKnown = pos
""","""			task.delay(rnd(0.3, 0.9), function()
				if o.alive and o.state ~= "combat" and o.state ~= "alert" then
					o.lastKnown = pos
					o.lastSeen = now() - 2.5 -- he was told where: he goes there, he does not ask where you are
""")
r("""	setCrouch(E, false)
	E.hiding = false
	if s == "calm" then
""","""	setCrouch(E, false)
	E.hiding, E.hunting, E.arrives = false, false, false
	if s == "calm" then
""")
r("""		E.aware = 0 -- he has to see him again, or he shouts "there he is" for ever
""","""		E.aware = 0 -- he has to see him again, or he shouts "there he is" for ever
		E.model:SetAttribute("Aim", false) -- half up while he looks around (SoldierLife knows the state)
""")
r("""			say(E, "suppress")
			for _ = 1, math.random(3, 6) do
				if not E.alive or E.visible or E.running or E.hiding or E.state ~= "combat" or not fireAt(E, E.lastKnown + Vector3.new(0, 0.8, 0)) then
					break
				end
				task.wait(E.C.gap)
			end
""","""			for i = 1, math.random(3, 6) do
				if not E.alive or E.visible or E.running or E.hiding or E.state ~= "combat" or not fireAt(E, E.lastKnown + Vector3.new(0, 0.8, 0)) then
					break
				end
				if i == 2 then
					say(E, "suppress")
				end
				task.wait(E.C.gap)
			end
""")
r("""		E.waitUntil = now() + rnd(1.5, 4)
""","""		E.waitUntil = now() + rnd(3, 9) -- stands there, looks around, does something with his gun
""")
# he kneels and shoots (user, 2026-12-22)
r("""	E.side = math.random() < 0.65 and -(E.side or 1) or (E.side or 1)
	local close = (threat - E.hrp.Position).Magnitude < E.C.keepAway + 2
""","""	E.side = math.random() < 0.65 and -(E.side or 1) or (E.side or 1)
	local dist = (threat - E.hrp.Position).Magnitude
	local close = dist < E.C.keepAway + 2
	-- not right after somebody shot at him: down on one knee, steady, a long burst from there
	if not E.crouch and dist > 15 and E.visible and t - (E.hurtAt or -9) > 1 and math.random() < 0.28 and canSeeLow(E) then
		setCrouch(E, true)
		E.fireAfter = math.max(E.fireAfter, t + 0.45)
		E.nextMove = t + rnd(1.6, 3.2)
		return
	end
	setCrouch(E, false)
""")
r("""local function strafe(E, threat, t)
""","""local function canSeeLow(E) -- would he still see you from down there?
	local c, _, root = playerParts(E.target or {})
	return c ~= nil and canSee(E.hrp.Position + Vector3.new(0, EYE_LOW, 0), c, root.Position)
end
local function strafe(E, threat, t)
""")
r("""				goTo(E, C.peek, false)
""","""				local low = math.random() < 0.4
				goTo(E, C.peek, false, function()
					if low and E.alive and E.state == "combat" and not E.hiding and canSeeLow(E) then -- now and then round the corner on one knee
						setCrouch(E, true)
						E.fireAfter = math.max(E.fireAfter, now() + 0.4)
					end
				end)
""")
r("""			setCrouch(E, true)
		else
			goTo(E, C.at, false)
""","""			setCrouch(E, true)
		else
			setCrouch(E, false)
			goTo(E, C.at, false)
""")
r("""		if E.visible and (threat - E.hrp.Position).Magnitude < E.C.keepAway - 2 then
""","""		if E.visible and (threat - E.hrp.Position).Magnitude < E.C.keepAway - 2 then
			setCrouch(E, false)
""")
r('"Ahí está!"','"¡AHÍ ESTÁ!"')
open('SoldierAI.server.lua','w').write(s); print(len(s.split('\n')),'lines')
