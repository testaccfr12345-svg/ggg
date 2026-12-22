-- THE HIT: everything you see and hear of a soldier (StarterPlayerScripts). How he moves is worked out in SoldierLife, how he falls in SoldierFall, his fire is the player's own (GunFx).
-- The server only says: State, Aim, AimAt, Crouch, ReloadAt, Dead. What the player's bullets do to him comes from GunHit in the same frame, the server confirms it later.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local Moves = require(RS:WaitForChild("SoldierMoves"))
local Fx = require(RS:WaitForChild("GunFx"))
local Sounds = require(RS:WaitForChild("GunSounds"))
local Life = require(RS:WaitForChild("SoldierLife"))
local Fall = require(RS:WaitForChild("SoldierFall"))
local GunHit = require(RS:WaitForChild("GunHit"))
local Steps = require(RS:WaitForChild("Steps"))

local CF, V3, ZERO = CFrame.new, Vector3.new, Vector3.zero
local MAX_TWIST, MAX_PITCH = math.rad(90), math.rad(40)
local MUZZLE, PORT = V3(-0.021, 0.232, -2.845), CF(0.07, 0.40, -0.76) -- real end of the barrel, ejection port (gun space)
local SND = {
	shot = "rbxassetid://92548218332516",
}
local LIMBS = { torso = "Torso", head = "Head", ra = "Right Arm", la = "Left Arm", rl = "Right Leg", ll = "Left Leg" }
local SHORT = {}
for k, n in pairs(LIMBS) do
	SHORT[n] = k
end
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
		fx = Fx.other("AKM", tip), life = Life.new(math.random(1, 1e6)), hum = m:FindFirstChildOfClass("Humanoid"),
		aimK = 0, crouchK = 0, twist = 0, pitch = 0, kick = 0, turn = 0, vel = ZERO, done = {},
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
		Sounds.lands(p, noise, folder)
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
	{ Moves.RELOAD.knock, function(r)
		if r.mag then
			local p = bareMag(r)
			p.CFrame = r.mag.CFrame
			p.Parent = workspace
			local g = r.handle.CFrame
			loose(p, g.LookVector * 7 - g.UpVector * 3 + Vector3.yAxis * 4 + r.hrp.AssemblyLinearVelocity, g.RightVector * 11 + Vector3.yAxis * (math.random() * 8 - 4), 12, "mag_floor_rifle")
			hide(r.mag, true)
		end
	end },
}
for name, at in pairs({ ak_knock = Moves.RELOAD.knock, ak_slam = Moves.RELOAD.click, ak_bolt_back = Moves.RELOAD.release - 0.01, ak_bolt_fwd = Moves.RELOAD.release + 0.045 }) do
	table.insert(STEPS, { Sounds.before(name, at), function(r)
		Sounds.at(r.handle, name, 1, 6, 60)
	end })
end

-- ===== dying =====
-- He falls here, in the frame the bullet arrives (SoldierFall). The body stays where the server anchored it, only the picture falls.
local function world(from, to)
	local hit = workspace:Raycast(from, to - from, rays)
	if hit then
		return hit.Position, hit.Normal
	end
	return nil, nil
end
-- X for the eyes and a dead mouth: small black strips glued to the front of his head
local FACE = {
	{ -0.20, 0.10, 45, 0.27, 0.05 }, { -0.20, 0.10, -45, 0.27, 0.05 }, { 0.20, 0.10, 45, 0.27, 0.05 }, { 0.20, 0.10, -45, 0.27, 0.05 }, { -0.05, -0.245, 9, 0.13, 0.045 }, { 0.055, -0.247, -13, 0.12, 0.045 },
}
local function deadFace(r)
	local head = r.m.Head
	local decal = head:FindFirstChildOfClass("Decal")
	if decal then
		decal.LocalTransparencyModifier = 1
	end
	r.face = {}
	for i, f in ipairs(FACE) do
		local p, w = Instance.new("Part"), Instance.new("Weld")
		p.Size, p.Color, p.Material = V3(f[4], f[5], 0.02), Color3.fromRGB(16, 12, 12), Enum.Material.SmoothPlastic
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
		w.Part0, w.Part1 = head, p
		w.C0 = CFrame.Angles(0, -math.asin(f[1] / 0.63), 0) * CF(0, f[2], -0.632) * CFrame.Angles(0, 0, math.rad(f[3])) -- the front of the head is round
		w.Parent = p
		p.Parent = r.m
		r.face[i] = p
	end
end
local function dropGun(r, push) -- the gun leaves his hands: a copy that really falls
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
	local aside = Vector3.yAxis:Cross(push) * (math.random() < 0.5 and 1 or -1) -- beside him, not under him
	loose(ak.PrimaryPart, aside * (4.5 + math.random() * 2) + push * 1.5 + r.vel + V3(0, 3, 0), V3(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 9, 20, nil)
	Debris:AddItem(ak, 20)
end
local function showFall(r) -- the falling blocks, written into the joints
	local p, j = r.fall.parts, r.j
	local inv = p.torso:Inverse()
	j.root.C0 = r.hrp.CFrame:Inverse() * p.torso
	j.neck.C0, j.rs.C0, j.ls.C0, j.rh.C0, j.lh.C0 = inv * p.head, inv * p.ra, inv * p.la, inv * p.rl, inv * p.ll
end
local function die(r, hit)
	if r.newMag then -- it falls out of his hand
		local p = r.newMag
		r.newMag = nil
		p.Parent = workspace
		loose(p, V3(0, 2, 0) + r.vel, V3(6, 0, 0), 12, "mag_floor_rifle")
	end
	endReload(r)
	r.fx:gone()
	rays.FilterDescendantsInstances = { folder, workspace.CurrentCamera, Players.LocalPlayer.Character }
	if not hit then -- not a bullet of the player: he goes down away from whoever did it
		local from = r.m:GetAttribute("HitFrom")
		local d = typeof(from) == "Vector3" and (r.torso.Position - from) * V3(1, 0, 1) or -r.hrp.CFrame.LookVector
		d = d.Magnitude > 0.1 and d.Unit or -r.hrp.CFrame.LookVector
		hit = { part = "torso", point = r.torso.Position - d * 0.5, dir = d, power = 1 }
	end
	local parts = {}
	for k, n in pairs(LIMBS) do
		parts[k] = r.m[n].CFrame
	end
	r.fall, r.fellAt, r.rest = Fall.new(parts, r.vel, hit, world, math.random(1, 1e6)), os.clock(), false
	deadFace(r)
	dropGun(r, (hit.dir * V3(1, 0, 1)).Magnitude > 0.1 and (hit.dir * V3(1, 0, 1)).Unit or Vector3.zAxis)
	rigs[r.m], dead[r.m] = nil, r
end
local function stepDead(r, now, dt)
	local t = now - r.fellAt
	if not r.torso.CanQuery then -- the server switches it off: bullets must still find the body
		for _, n in pairs(LIMBS) do
			r.m[n].CanQuery = true
		end
	end
	if not r.rest then
		r.rest = r.fall:step(math.min(dt, 1 / 20))
		showFall(r)
		if r.rest and not r.stain then -- a small puddle that looks out from under him
			r.stain = true
			local a = math.random() * 6.28
			local at = r.fall.parts.torso.Position + V3(math.cos(a), 0, math.sin(a)) * 1.15
			local ground = workspace:Raycast(at + V3(0, 0.6, 0), V3(0, -3, 0), rays)
			if ground then
				Fx.stain(ground.Position, ground.Normal)
			end
		end
	end
	if t > BODY_STAYS then
		local k = math.clamp((t - BODY_STAYS) / 0.9, 0, 1)
		for _, m in ipairs({ r.m, r.drop }) do
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") and not d:IsDescendantOf(r.ak) then
					d.LocalTransparencyModifier = k
				end
			end
		end
	elseif t > 1.5 and not r.m:GetAttribute("Dead") and r.hum.Health > 0 then -- the server counted differently: he lives
		for _, f in ipairs(r.face) do
			f:Destroy()
		end
		local decal = r.m.Head:FindFirstChildOfClass("Decal")
		if decal then
			decal.LocalTransparencyModifier = 0
		end
		for _, d in ipairs(r.ak:GetDescendants()) do
			if d:IsA("BasePart") then
				hide(d, false)
			end
		end
		GunHit.alive(r.m)
		r.fall, r.stain, r.fx = nil, nil, Fx.other("AKM", r.tip)
		dead[r.m], rigs[r.m] = nil, r
	end
end
GunHit.Felt:Connect(function(m, part, point, dir, power, kills, lies)
	local r = rigs[m] or dead[m]
	if not r then
		return
	end
	if r.fall then
		r.fall:hit(SHORT[part] or "torso", point, dir, power)
		r.rest = false
	elseif kills then
		die(r, { part = SHORT[part] or "torso", point = point, dir = dir, power = power })
	elseif not lies then
		r.life:flinch(part, r.hrp.CFrame:VectorToObjectSpace(dir), power)
	end
end)

for _, m in ipairs(folder:GetChildren()) do
	track(m)
end
folder.ChildAdded:Connect(track)
folder.ChildRemoved:Connect(function(m)
	local r = rigs[m]
	r = r or dead[m]
	if r then
		if not r.fall then
			r.fx:gone()
			endReload(r)
		end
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
	local aiming = m:GetAttribute("Aim") == true
	r.aimK += ((aiming and 1 or 0) - r.aimK) * (1 - math.exp(-9 * dt))
	r.crouchK += ((m:GetAttribute("Crouch") == true and 1 or 0) - r.crouchK) * (1 - math.exp(-8 * dt))

	-- the chest turns to the target, head, gun and arms look up and down to it; when the legs turn under him the chest stays on the target
	local here = r.hrp.CFrame
	local yaw = yawOf(here.LookVector)
	local turned = wrap(yaw - (r.yaw or yaw))
	r.yaw = yaw
	r.turn += (turned / math.max(dt, 1e-3) - r.turn) * (1 - math.exp(-12 * dt))
	r.twist = math.clamp(wrap(r.twist - turned), -MAX_TWIST, MAX_TWIST)
	local tw, pt = 0, 0
	local at = m:GetAttribute("AimAt")
	if typeof(at) == "Vector3" then
		local d = at - (here.Position + V3(0, 1.4 - 1.5 * r.crouchK, 0))
		local flat = V3(d.X, 0, d.Z)
		if flat.Magnitude > 0.5 then
			tw = math.clamp(wrap(yawOf(flat) - yaw), -MAX_TWIST, MAX_TWIST)
			pt = math.clamp(math.atan2(d.Y, flat.Magnitude), -MAX_PITCH, MAX_PITCH)
		end
	end
	local ease = 1 - math.exp(-(aiming and 11 or 5) * dt)
	r.twist += (tw - r.twist) * ease
	r.pitch += (pt - r.pitch) * ease
	r.vel = r.hrp.AssemblyLinearVelocity * V3(1, 0, 1)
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

	local J = r.life:step(dt, { vel = here:VectorToObjectSpace(r.vel), turn = r.turn, state = m:GetAttribute("State") or "calm", aim = r.aimK, twist = r.twist, pitch = r.pitch, crouch = r.crouchK, reload = t, kick = r.kick })
	if J.foot then
		Steps.npc(r.hrp, r.vel.Magnitude)
	end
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
	r.fx.vel = r.vel
end
RunService.RenderStepped:Connect(function(dt)
	local eye = workspace.CurrentCamera.CFrame.Position
	for m, r in pairs(rigs) do
		if not m.Parent then
			rigs[m] = nil
		elseif m:GetAttribute("Dead") then
			die(r, nil)
		elseif (r.hrp.Position - eye).Magnitude < 350 then
			stepAlive(r, dt)
		end
	end
	local now = os.clock()
	for m, r in pairs(dead) do
		if m.Parent then
			stepDead(r, now, dt)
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
