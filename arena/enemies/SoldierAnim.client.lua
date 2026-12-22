-- THE HIT: everything you see of a soldier (StarterPlayerScripts): stance, looking up and down, walking, recoil, reload, flash, tracer, falls, sounds of his gun.
-- How the body moves is worked out in SoldierMoves, the fire is the player's own (GunFx). The server only says: Aim, AimAt, ReloadAt, Dead, HitFrom, HitHead.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local Moves = require(RS:WaitForChild("SoldierMoves"))
local Motion = require(RS:WaitForChild("GunMotion"))
local Fx = require(RS:WaitForChild("GunFx"))

local CF, V3 = CFrame.new, Vector3.new
local MAX_TWIST, MAX_PITCH = math.rad(90), math.rad(40)
local MUZZLE, PORT = V3(-0.021, 0.232, -2.845), CF(0.07, 0.40, -0.76) -- real end of the barrel, ejection port (gun space)
local SND = {
	shot = "rbxassetid://92548218332516",
	magOut = "rbxassetid://79353004725229",
	magIn = "rbxassetid://89348317732309",
	magFloor = "rbxassetid://83449917197051",
	boltPull = "rbxassetid://125672379880361",
	boltRelease = "rbxassetid://83017477788592",
}
local BODY_STAYS = 18.8 -- seconds until the body fades (the server takes it away at 20)

local enemyRemote = RS:WaitForChild("EnemyRemote")
local folder = workspace:WaitForChild("Enemies")
local rigs, dead = {}, {}
local rays = RaycastParams.new()
rays.FilterType, rays.IgnoreWater = Enum.RaycastFilterType.Exclude, true

local function sound(id, parent, vol, pitch, dist)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol
	s.PlaybackSpeed = pitch or 1
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 8
	s.RollOffMaxDistance = dist or 60
	s.Parent = parent
	s:Play()
	Debris:AddItem(s, 4)
end

-- ===== finding the parts of a new soldier =====
local function find(m)
	local t, hrp, ra, ak = m:FindFirstChild("Torso"), m:FindFirstChild("HumanoidRootPart"), m:FindFirstChild("Right Arm"), m:FindFirstChild("AKM")
	local handle = ak and ak.PrimaryPart
	if not (t and hrp and ra and handle) then
		return
	end
	local gw
	for _, d in ipairs(handle:GetChildren()) do
		if d:IsA("Weld") and d.Part0 == ra then
			gw = d
		end
	end
	local j = {
		rs = t:FindFirstChild("Right Shoulder"),
		ls = t:FindFirstChild("Left Shoulder"),
		rh = t:FindFirstChild("Right Hip"),
		lh = t:FindFirstChild("Left Hip"),
		neck = t:FindFirstChild("Neck"),
		root = hrp:FindFirstChild("RootJoint"),
		gun = gw,
	}
	for _, n in ipairs({ "rs", "ls", "rh", "lh", "neck", "root", "gun" }) do
		if not j[n] then
			return
		end
	end
	local mag, near -- the magazine is the part whose middle sits where the magazine belongs
	for _, p in ipairs(ak:GetDescendants()) do
		if p:IsA("BasePart") and p ~= handle then
			local d = (handle.CFrame:PointToObjectSpace(p.Position) - Moves.MAG).Magnitude
			if d < (near or 0.12) then
				mag, near = p, d
			end
		end
	end
	local grip = Instance.new("Motor6D") -- a Weld counts as rigid: changing it every frame makes Roblox go through the whole body every time
	grip.Name, grip.Part0, grip.Part1, grip.C0, grip.C1, grip.Parent = "Grip", ra, handle, gw.C0, gw.C1, handle
	gw:Destroy()
	j.gun = grip
	local tip = Instance.new("Attachment")
	tip.Name, tip.Position, tip.Parent = "BarrelEnd", MUZZLE, handle
	local r = {
		m = m, hrp = hrp, torso = t, j = j, ak = ak, handle = handle, mag = mag, tip = tip,
		magAt = mag and handle.CFrame:ToObjectSpace(mag.CFrame),
		fx = Fx.other("AKM", tip),
		t = math.random() * 3, aimK = 0, twist = 0, pitch = 0, kick = 0, walkK = 0, phase = 0, done = {},
	}
	return r
end
local function track(m)
	if rigs[m] or not m:IsA("Model") then
		return
	end
	task.spawn(function()
		for _ = 1, 40 do
			local r = find(m)
			if r then
				rigs[m] = r
				return
			end
			task.wait(0.1)
		end
	end)
end

-- ===== loose things: magazines and the gun of somebody who died =====
local function hide(p, on)
	p.LocalTransparencyModifier = on and 1 or 0
end
local function loose(p, vel, spin, stay, noise)
	p.Anchored, p.CanCollide, p.CanTouch, p.Massless = false, true, noise ~= nil, false
	p.LocalTransparencyModifier = 0
	pcall(function()
		p.CollisionGroup = "GunDebris"
	end)
	p.AssemblyLinearVelocity, p.AssemblyAngularVelocity = vel, spin
	if noise then
		local heard
		p.Touched:Connect(function(hit)
			if not heard and hit.CanCollide and not hit:IsDescendantOf(folder) then
				heard = true
				sound(noise, p, 0.5, 0.94 + math.random() * 0.12, 50)
			end
		end)
	end
	Debris:AddItem(p, stay)
end
local function bareMag(r)
	local p = r.mag:Clone()
	for _, d in ipairs(p:GetDescendants()) do
		if d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("Constraint") or d:IsA("Attachment") then
			d:Destroy()
		end
	end
	p.Name = "Mag"
	return p
end
local function endReload(r) -- finished or cut short: one magazine, in the gun
	if r.newMag then
		r.newMag:Destroy()
		r.newMag = nil
	end
	if r.mag then
		hide(r.mag, false)
	end
	r.reload = nil
end
local STEPS = { -- what is heard and thrown while he reloads
	{ Moves.RELOAD.knock - 0.02, function(r)
		sound(SND.magOut, r.handle, 0.8, 1)
	end },
	{ Moves.RELOAD.knock, function(r)
		if r.mag then
			local p = bareMag(r)
			p.CFrame = r.mag.CFrame
			p.Parent = workspace
			local g = r.handle.CFrame
			loose(p, g.LookVector * 7 - g.UpVector * 3 + Vector3.yAxis * 4 + r.hrp.AssemblyLinearVelocity, g.RightVector * 11 + Vector3.yAxis * (math.random() * 8 - 4), 12, SND.magFloor)
			hide(r.mag, true)
		end
	end },
	{ Moves.RELOAD.click - 0.01, function(r)
		sound(SND.magIn, r.handle, 0.9, 1)
	end },
	{ Moves.RELOAD.bolt - 0.02, function(r)
		sound(SND.boltPull, r.handle, 0.8, 1)
	end },
	{ Moves.RELOAD.release, function(r)
		sound(SND.boltRelease, r.handle, 0.85, 1)
	end },
}

-- ===== dying =====
-- The body stays anchored on the server, only the picture falls. Which way: away from the shot. A wall in the way shortens the fall, the ground may be higher, lower or tilted
local function down(from, length)
	return workspace:Raycast(from, V3(0, -(length or 9), 0), rays)
end
local function die(r)
	local m = r.m
	endReload(r)
	r.fx:gone()
	rays.FilterDescendantsInstances = { folder, workspace.CurrentCamera, Players.LocalPlayer.Character }
	local hrp = r.hrp.CFrame
	local flat = V3(hrp.LookVector.X, 0, hrp.LookVector.Z).Unit
	local base = CFrame.lookAt(hrp.Position, hrp.Position + flat)
	local from = m:GetAttribute("HitFrom")
	local push = typeof(from) == "Vector3" and (hrp.Position - from) * V3(1, 0, 1) or -flat
	push = push.Magnitude > 0.2 and push.Unit or -flat
	local p = base:VectorToObjectSpace(push) -- where the shot throws him: -z = on his face, z = on his back
	local side = p.X >= 0 and 1 or -1
	local name = p.Z > 0.55 and (math.random() < 0.6 and "back" or "sit") or p.Z < -0.55 and "front" or "side"
	if m:GetAttribute("HitHead") and p.Z > -0.7 and math.random() < 0.75 then
		name = "drop"
		side = math.random() < 0.5 and 1 or -1
	elseif name ~= "side" then
		side = math.random() < 0.5 and 1 or -1
	end
	local _, u, way = Moves.fall(name, 9, side)
	local want = math.atan2(-p.X, -p.Z) - math.atan2(-u.X, -u.Z) -- the rest of the way he turns until he falls exactly along the shot
	want = math.clamp((want + math.pi) % (2 * math.pi) - math.pi, -0.9, 0.9)
	local world = (base * CFrame.Angles(0, want, 0)):VectorToWorldSpace(u)
	local length = way + 1.9
	local wall = workspace:Raycast(hrp.Position - V3(0, 1.6, 0), world * length, rays) or workspace:Raycast(hrp.Position + V3(0, 0.6, 0), world * length, rays)
	local short = wall and math.max(0, length - wall.Distance) or 0
	local g0 = down(hrp.Position)
	local y0 = g0 and g0.Position.Y or hrp.Position.Y - 3
	local g1 = down(hrp.Position + world * (way - short) + V3(0, 0.5, 0), 7)
	local y1, n = y0, Vector3.yAxis
	if g1 and math.abs(g1.Position.Y - y0) < 3.4 then
		y1, n = g1.Position.Y, g1.Normal.Y > 0.6 and g1.Normal or n
	end
	local last = {}
	for k, jt in pairs(r.j) do
		last[k] = jt.C0
	end
	local axis = Vector3.yAxis:Cross(n)
	r.fall = { name = name, side = side, at = os.clock(), want = want, base = base, inv = r.hrp.CFrame:Inverse(), y0 = y0 - (hrp.Position.Y - 3), y1 = y1 - (hrp.Position.Y - 3), way = way, short = short, u = u,
		lean = axis.Magnitude > 1e-3 and CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(n.Y, -1, 1))) or CFrame.identity, normal = n, last = last, push = push }
	dead[m] = r
end
local function dropGun(r) -- the gun leaves his hands: a copy that really falls
	local ak = r.ak:Clone()
	for _, d in ipairs(ak:GetDescendants()) do
		if d:IsA("Attachment") or d:IsA("Beam") or d:IsA("Light") or d:IsA("ParticleEmitter") or (d:IsA("JointInstance") and not (d.Part1 and d.Part1:IsDescendantOf(ak) and d.Part0 and d.Part0:IsDescendantOf(ak))) then
			d:Destroy()
		end
	end
	for _, d in ipairs(r.ak:GetDescendants()) do
		if d:IsA("BasePart") then
			hide(d, true)
		end
	end
	local main = ak.PrimaryPart
	for _, d in ipairs(ak:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored, d.CanTouch, d.CanCollide, d.LocalTransparencyModifier = false, false, d.Size.Magnitude > 0.9, 0
			pcall(function()
				d.CollisionGroup = "GunDebris"
			end)
		end
	end
	ak.Name = "DroppedAKM"
	ak.Parent = workspace
	r.drop = ak
	local aside = Vector3.yAxis:Cross(r.fall.push) * (math.random() < 0.5 and 1 or -1) -- beside him, not under him
	loose(main, aside * (5.5 + math.random() * 2) + r.fall.push * 1.5 + V3(0, 3.5, 0), V3(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 9, 20, nil)
	Debris:AddItem(ak, 20)
end
local function stepFall(r, now)
	local f = r.fall
	local t = now - f.at
	local J, _, way = Moves.fall(f.name, t, f.side)
	local go = f.way > 0 and math.clamp(way / f.way, 0, 1) or 1
	local yaw = CFrame.Angles(0, f.want * Motion.smooth(t / 0.45), 0)
	-- the whole fall in the world: turned along the shot, shortened at a wall, down or up to the ground it lands on, laid flat on a slope
	local shift = f.u * (-f.short * go) + V3(0, f.y0 * Motion.smooth(t / 0.25) * (1 - go) + f.y1 * go, 0)
	local body = f.base * yaw * CF(shift) * J.root
	if go > 0 then
		local feet = f.base * yaw * V3(f.u.X * (way - f.short * go), -3, f.u.Z * (way - f.short * go)) + V3(0, f.y1, 0)
		body = CF(feet) * CFrame.identity:Lerp(f.lean, go * go) * CF(-feet) * body
	end
	local k = Motion.smooth(t / 0.17) -- out of whatever he was doing
	local root = f.inv * body
	r.j.root.C0 = k < 1 and f.last.root:Lerp(root, k) or root
	for _, n in ipairs({ "neck", "rs", "ls", "rh", "lh" }) do
		r.j[n].C0 = k < 1 and f.last[n]:Lerp(J[n], k) or J[n]
	end
	if t > 0.07 and not f.gun then
		f.gun = true
		dropGun(r)
	end
	if t > Moves.FALLS[f.name] and not f.stain then
		f.stain = true
		local chest = body.Position
		local g = down(chest + V3(0, 0.5, 0), 4)
		if g then
			Fx.stain(g.Position, g.Normal)
		end
	end
	if t > BODY_STAYS then
		for _, m in ipairs({ r.m, r.drop }) do
			for _, d in ipairs(m:GetDescendants()) do
				if (d:IsA("BasePart") or d:IsA("Decal")) and not d:IsDescendantOf(r.ak) then
					d.LocalTransparencyModifier = math.clamp((t - BODY_STAYS) / 0.9, 0, 1)
				end
			end
		end
	end
end

for _, m in ipairs(folder:GetChildren()) do
	track(m)
end
folder.ChildAdded:Connect(track)
folder.ChildRemoved:Connect(function(m)
	local r = rigs[m]
	if r then
		r.fx:gone()
		endReload(r)
	end
	rigs[m], dead[m] = nil, nil
end)

-- ===== every frame =====
local function yawOf(v)
	return math.atan2(-v.X, -v.Z)
end
local function wrap(a)
	return (a + math.pi) % (2 * math.pi) - math.pi
end
local function stepAlive(r, dt)
	local m = r.m
	r.t += dt
	local aiming = m:GetAttribute("Aim") == true
	r.aimK += ((aiming and 1 or 0) - r.aimK) * (1 - math.exp(-9 * dt))

	-- the chest turns to the target, head, gun and arms look up and down to it; the legs stay with the root part
	local tw, pt = 0, 0
	local at = m:GetAttribute("AimAt")
	if typeof(at) == "Vector3" then
		local d = at - (r.hrp.Position + V3(0, 1.4, 0))
		local flat = V3(d.X, 0, d.Z)
		if flat.Magnitude > 0.5 then
			tw = math.clamp(wrap(yawOf(flat) - yawOf(r.hrp.CFrame.LookVector)), -MAX_TWIST, MAX_TWIST)
			pt = math.clamp(math.atan2(d.Y, flat.Magnitude), -MAX_PITCH, MAX_PITCH)
		end
	end
	local ease = 1 - math.exp(-10 * dt)
	r.twist += (tw - r.twist) * ease
	r.pitch += (pt - r.pitch) * ease

	-- legs: walk / run cycle from real ground speed
	local v = r.hrp.AssemblyLinearVelocity
	local speed = V3(v.X, 0, v.Z).Magnitude
	r.walkK += ((speed > 1.5 and 1 or 0) - r.walkK) * (1 - math.exp(-8 * dt))
	local run = speed > 12
	r.phase += dt * (run and 11 or 7.5) * math.clamp(speed / (run and 16 or 9), 0.5, 1.3)
	r.kick = math.max(0, r.kick - dt * 14)

	-- reload: the clock of the server, stretched to its length
	local t
	local started = m:GetAttribute("ReloadAt")
	if typeof(started) == "number" then
		local full = Moves.RELOAD.length
		t = (workspace:GetServerTimeNow() - started) * full / (m:GetAttribute("ReloadLen") or full)
		if t < 0 or t >= full then
			t = nil
		end
	end
	if t then
		if r.reload ~= started then
			endReload(r)
			r.reload, r.done = started, {}
		end
		for i, s in ipairs(STEPS) do
			if t >= s[1] and not r.done[i] then
				r.done[i] = true
				if t - s[1] < 0.3 then
					s[2](r)
				end
			end
		end
	elseif r.reload then
		endReload(r)
	end

	local J = Moves.pose({ aim = r.aimK, twist = r.twist, pitch = r.pitch, kick = r.kick, breath = math.sin(r.t * 1.6) * 0.012, reload = t,
		swing = math.sin(r.phase) * (run and 0.75 or 0.5) * r.walkK, bob = math.abs(math.cos(r.phase)) * (run and 0.12 or 0.06) * r.walkK })
	for n, jt in pairs(r.j) do
		jt.C0 = J[n]
	end
	if r.mag then
		if J.newMag then
			if not r.newMag then
				r.newMag = bareMag(r)
				r.newMag.Anchored, r.newMag.CanCollide, r.newMag.CanQuery, r.newMag.CanTouch = true, false, false, false
				r.newMag.Parent = workspace.CurrentCamera
			end
			local chest = r.hrp.CFrame * J.root
			r.newMag.CFrame = chest * J.newMag * CF(-Moves.MAG) * r.magAt
		elseif r.newMag then -- it is in
			r.newMag:Destroy()
			r.newMag = nil
			hide(r.mag, false)
		end
	end
	r.fx.port = r.handle.CFrame * PORT
	r.fx.vel = v
end
RunService.RenderStepped:Connect(function(dt)
	local eye = workspace.CurrentCamera.CFrame.Position
	for m, r in pairs(rigs) do
		if not m.Parent then
			rigs[m] = nil
		elseif m:GetAttribute("Dead") then
			rigs[m] = nil
			die(r)
		elseif (r.hrp.Position - eye).Magnitude < 350 then
			stepAlive(r, dt)
		end
	end
	local now = os.clock()
	for m, r in pairs(dead) do
		if m.Parent and r.fall then
			if not r.rest then
				stepFall(r, now)
				r.rest = now - r.fall.at > 3 -- it lies still, nothing to do until it fades
			elseif now - r.fall.at > BODY_STAYS then
				stepFall(r, now)
			end
		else
			dead[m] = nil
		end
	end
end)

-- ===== shots =====
local function tracer(from, to)
	local dir = to - from
	local len = dir.Magnitude
	if len < 4 then
		return
	end
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(255, 205, 140)
	p.Transparency = 0.35
	local seg = math.min(6, len * 0.4)
	p.Size = V3(0.05, 0.05, seg)
	p.Parent = workspace
	local unit = dir.Unit
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local d = (os.clock() - t0) * 900
		if d >= len then
			conn:Disconnect()
			p:Destroy()
			return
		end
		local head = from + unit * math.min(len, d + seg)
		p.CFrame = CFrame.lookAt(head - unit * seg * 0.5, head)
	end)
end
enemyRemote.OnClientEvent:Connect(function(kind, m, a, to, normal, inst)
	if kind ~= "shot" or typeof(m) ~= "Instance" then
		return
	end
	local r = rigs[m]
	local from = r and r.tip.WorldPosition or a
	if r then
		r.kick = math.min(1.4, r.kick + 1)
		r.fx:shot()
	end
	local sp = Instance.new("Attachment")
	sp.Parent = workspace.Terrain
	sp.WorldPosition = from
	sound(SND.shot, sp, 1.3, 0.97 + math.random() * 0.06, 450)
	Debris:AddItem(sp, 4)
	tracer(from, to)
	if typeof(normal) == "Vector3" and inst and inst:IsA("BasePart") and not inst:IsDescendantOf(folder) and not Players:GetPlayerFromCharacter(inst:FindFirstAncestorOfClass("Model")) then
		Fx.hit({ Instance = inst, Normal = normal, Position = to, Material = inst.Material })
	end
end)
