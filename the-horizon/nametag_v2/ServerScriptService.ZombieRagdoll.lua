-- ZombieRagdoll (Script, ServerScriptService) - 2026-11-26
-- Zombies ("Zombie 1/2/3" models in Workspace, and any added later) fall as a ragdoll when they die, instead of
-- standing frozen (they're anchored R6 rigs: Roblox's death only broke their joints).
--   * the body: unanchored; its clothing meshes (Body, Hat, R_Arm, L_Leg ...) welded to the limb they cover
--   * the joints: neck / shoulders / hips become ball sockets with a body's real range - the head ~40 deg, the arms
--     ~95 deg, the legs ~70 deg, little twist - centred on where each limb rests (hanging down), with a little joint
--     friction so the limbs fold and settle instead of flailing; limbs touch the ground (no sinking), don't bounce
--   * the hit: BowServer marks the model before its damage (HitDir / HitAt / HitPart / HitPower): the body is pushed
--     along the shot, more where it was hit - a head shot snaps the head back; it buckles and drops from there
--   * at rest (still for SETTLE_TIME, or after FREEZE_AFTER s) it is anchored where it lies: no jitter, no cost
-- The body stays (nothing respawns these zombies).
-- Works with ZombieAI (it welds the clothes and holds the root upright with its "ZombieTurn" AlignOrientation - turned
-- off here at death, or the body stays standing) and ZombieClient (it stops posing a dead zombie).
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

-- joint range: { cone (deg) from the limb's resting direction, twist (deg) either way }
local LIMITS = {
	Neck = { 40, 45 },
	["Left Shoulder"] = { 95, 60 },
	["Right Shoulder"] = { 95, 60 },
	["Left Hip"] = { 70, 20 },
	["Right Hip"] = { 70, 20 },
}
-- (joint friction: none while it collapses - a body's muscles let go - then FRICTION_AFTER s on a little eases in, so
-- the limbs settle smoothly instead of wobbling; x the limb's weight)
local JOINT_FRICTION, FRICTION_AFTER = 0.12, 0.7
local BODY = PhysicalProperties.new(0.9, 0.9, 0, 1, 100) -- (density, friction, no bounce)
-- (t: a caveman's hair - the cavemen, 2026-12-03, fall like the zombies)
local CLOTHES = { Body = "Torso", Hat = "Head", R_Arm = "Right Arm", L_Arm = "Left Arm", R_Leg = "Right Leg", L_Leg = "Left Leg", t = "Head" }
local CORE = { Head = true, Torso = true, ["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true }
-- the push (studs/s): the whole body a little, the part that was hit more - BowServer sets HitPower per weapon
local PUSH_BODY, PUSH_PART = 0.35, 1.6
local SETTLE_TIME, FREEZE_AFTER = 1.5, 14

local function isZombie(m)
	return m:IsA("Model") and (m.Name:match("^Zombie") ~= nil or CollectionService:HasTag(m, "Zombie")) and m:FindFirstChildOfClass("Humanoid") ~= nil
		and not Players:GetPlayerFromCharacter(m)
end

local done = setmetatable({}, { __mode = "k" })
-- at rest: anchored where it lies (still SETTLE_TIME, or after FREEZE_AFTER s) - watched again after every poke
local watching = setmetatable({}, { __mode = "k" })
local function settle(model)
	local torso = model:FindFirstChild("Torso")
	if watching[model] then
		watching[model]:Disconnect()
	end
	local started, stillFor = os.clock(), 0
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		if not model.Parent or not torso or not torso.Parent then
			conn:Disconnect()
			return
		end
		local moving = false
		for name in pairs(CORE) do
			local p = model:FindFirstChild(name)
			if p and (p.AssemblyLinearVelocity.Magnitude > 0.5 or p.AssemblyAngularVelocity.Magnitude > 0.8) then
				moving = true
				break
			end
		end
		stillFor = moving and 0 or stillFor + dt
		local age = os.clock() - started
		if (age > 1.5 and stillFor > SETTLE_TIME) or age > FREEZE_AFTER or torso.Position.Y < workspace.FallenPartsDestroyHeight + 50 then
			conn:Disconnect()
			watching[model] = nil
			for _, p in ipairs(model:GetDescendants()) do
				if p:IsA("BasePart") then
					p.Anchored = true
				end
			end
		end
	end)
	watching[model] = conn
end
local function ragdoll(model, humanoid)
	-- (not Ragdolled: a zombie knocked down (ZombieKnock below) that dies on the ground still falls as a body - 2026-12-03)
	if done[model] then
		return
	end
	done[model] = true
	model:SetAttribute("Ragdolled", true)
	local root = model:FindFirstChild("HumanoidRootPart")
	local torso = model:FindFirstChild("Torso")
	if not torso then
		return
	end
	local parts = {}
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			table.insert(parts, p)
		end
	end
	-- (nothing holds it up any more: ZombieAI's turn-holder and any other movers off)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("AlignOrientation") or d:IsA("AlignPosition") or d:IsA("LinearVelocity") or d:IsA("AngularVelocity")
			or d:IsA("VectorForce") or d:IsA("Torque") then
			d.Enabled = false
		elseif d:IsA("BodyMover") then
			d:Destroy()
		end
	end
	-- (clothing meshes: welded to the limb they cover - by name, else the nearest limb - and carried by it; ZombieAI's
	-- own welds are kept)
	for _, p in ipairs(parts) do
		local welded = p:FindFirstChildWhichIsA("WeldConstraint") ~= nil or p:FindFirstChildWhichIsA("Weld") ~= nil
		if p ~= root and not CORE[p.Name] and p.Parent == model and not welded then
			local limb = model:FindFirstChild(CLOTHES[p.Name] or "")
			if not limb then
				local best
				for name in pairs(CORE) do
					local c = model:FindFirstChild(name)
					if c and (not best or (c.Position - p.Position).Magnitude < (best.Position - p.Position).Magnitude) then
						best = c
					end
				end
				limb = best
			end
			if limb then
				local w = Instance.new("WeldConstraint")
				w.Name = "RagdollWeld"
				w.Part0, w.Part1 = limb, p
				w.Parent = p
			end
			p.CanCollide = false
			p.CanTouch = false
			p.Massless = true
		end
	end
	-- (the limbs: solid, heavy, no bounce; the root rides along inside the torso)
	for name in pairs(CORE) do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p.CanCollide = true
			p.CustomPhysicalProperties = BODY
		end
	end
	if root then
		root.CanCollide = false
		root.Massless = true
	end
	-- (the joints: ball sockets at each joint, where it is now - no snap)
	local function frame(at, down, side)
		return CFrame.fromMatrix(at, down, side)
	end
	for _, j in ipairs(model:GetDescendants()) do
		-- (its head already cut off - the sword's finisher: no joint for it)
		if j:IsA("Motor6D") and j.Name == "Neck" and model:GetAttribute("Beheaded") then
			j.Enabled = false
		elseif j:IsA("Motor6D") and j.Enabled and LIMITS[j.Name] and j.Part0 and j.Part1 then
			local p0, p1 = j.Part0, j.Part1
			local at = (p1.CFrame * j.C1).Position
			-- (the limb's direction away from the body: down for arms / legs, up for the head; at rest (hanging) for the
			-- body's side, as it is now for the limb's side - the cone is round the resting direction)
			local sign = j.Name == "Neck" and 1 or -1
			local rest = p0.CFrame * j.C0 * j.C1:Inverse()
			local a0 = Instance.new("Attachment")
			a0.Name = "RagdollA0"
			a0.CFrame = p0.CFrame:ToObjectSpace(frame(at, rest.UpVector * sign, rest.RightVector))
			a0.Parent = p0
			local a1 = Instance.new("Attachment")
			a1.Name = "RagdollA1"
			a1.CFrame = p1.CFrame:ToObjectSpace(frame(at, p1.CFrame.UpVector * sign, p1.CFrame.RightVector))
			a1.Parent = p1
			local lim = LIMITS[j.Name]
			local b = Instance.new("BallSocketConstraint")
			b.Name = "RagdollJoint"
			b.Attachment0, b.Attachment1 = a0, a1
			b.LimitsEnabled = true
			b.UpperAngle = lim[1]
			b.TwistLimitsEnabled = true
			b.TwistLowerAngle, b.TwistUpperAngle = -lim[2], lim[2]
			b.MaxFrictionTorque = 0
			local friction = JOINT_FRICTION * p1:GetMass() * workspace.Gravity
			task.delay(FRICTION_AFTER, function()
				if b.Parent then
					b.MaxFrictionTorque = friction
				end
			end)
			b.Restitution = 0
			b.Parent = p1
			-- (the limb doesn't fight the torso it overlaps at the joint)
			local nc = Instance.new("NoCollisionConstraint")
			nc.Name = "RagdollNoCollide"
			nc.Part0, nc.Part1 = p0, p1
			nc.Parent = p1
			j.Enabled = false
		end
	end
	-- (the legs touch each other at the hips)
	local ll, rl = model:FindFirstChild("Left Leg"), model:FindFirstChild("Right Leg")
	if ll and rl then
		local nc = Instance.new("NoCollisionConstraint")
		nc.Name = "RagdollNoCollide"
		nc.Part0, nc.Part1 = ll, rl
		nc.Parent = ll
	end
	-- (arrows stuck in it come along - BowServer welds them in)
	humanoid.PlatformStand = true
	humanoid.AutoRotate = false
	for _, p in ipairs(parts) do
		p.Anchored = false
	end
	for _, p in ipairs(parts) do
		if p:CanSetNetworkOwnership() then
			p:SetNetworkOwner(nil) -- (the server runs it: everyone sees the same fall)
		end
	end
	-- the push from the hit: along the shot, the body a little, the part hit more (at the point it went in)
	local dir = model:GetAttribute("HitDir")
	local hitAt = model:GetAttribute("HitAt")
	local power = model:GetAttribute("HitPower") or 6
	local fresh = (model:GetAttribute("HitTime") or 0) > workspace:GetServerTimeNow() - 2
	if typeof(dir) ~= "Vector3" or dir.Magnitude < 0.1 or not fresh then
		dir = -torso.CFrame.LookVector -- (no shot to go by: it falls back)
		hitAt = nil
	end
	dir = Vector3.new(dir.X, math.max(dir.Y, -0.2), dir.Z).Unit
	local total = 0
	for name in pairs(CORE) do
		local p = model:FindFirstChild(name)
		if p then
			total += p:GetMass()
		end
	end
	torso:ApplyImpulse(dir * total * power * PUSH_BODY)
	local hitPart = model:FindFirstChild(model:GetAttribute("HitPart") or "") or torso
	if not CORE[hitPart.Name] then
		hitPart = torso
	end
	if typeof(hitAt) == "Vector3" and (hitAt - hitPart.Position).Magnitude < 4 then
		hitPart:ApplyImpulseAtPosition(dir * hitPart:GetMass() * power * PUSH_PART, hitAt)
	else
		hitPart:ApplyImpulse(dir * hitPart:GetMass() * power * PUSH_PART)
	end
	-- (it tips over the way it was hit - the top going with the shot - and turns a little as it goes)
	local tip = Vector3.yAxis:Cross(dir)
	tip = tip.Magnitude > 0.05 and tip.Unit or torso.CFrame.RightVector
	torso:ApplyAngularImpulse(tip * total * 0.6 + Vector3.yAxis * total * (math.random() - 0.5) * 0.6)
	settle(model)
end

-- a downed body stabbed (BowServer, through ServerStorage.RagdollPoke): it gives under the blow - woken, pushed along it
-- at the point the spear went in (a smaller push than the kill), then it settles again where it ends up
local POKE_BODY, POKE_PART = 0.15, 1.6
local function poke(model, dir, at, partName, power)
	local torso = model:FindFirstChild("Torso")
	if not done[model] or not torso or typeof(dir) ~= "Vector3" or dir.Magnitude < 0.01 then
		return
	end
	-- (a spear comes down into a body lying there: pushed straight down it would only press it into the ground - the
	-- jolt goes along the ground the way the blow came, lifting it a little)
	local flat = Vector3.new(dir.X, 0, dir.Z)
	dir = ((flat.Magnitude > 0.05 and flat.Unit or Vector3.zero) * 0.85 + Vector3.yAxis * 0.4).Unit
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = false
		end
	end
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p:CanSetNetworkOwnership() then
			p:SetNetworkOwner(nil)
		end
	end
	local part = model:FindFirstChild(partName or "")
	if not (part and CORE[part.Name]) then
		part = torso
	end
	local total = 0
	for name in pairs(CORE) do
		local p = model:FindFirstChild(name)
		if p then
			total += p:GetMass()
		end
	end
	power = math.clamp(power or 8, 0, 20)
	torso:ApplyImpulse(dir * total * power * POKE_BODY)
	if typeof(at) == "Vector3" and (at - part.Position).Magnitude < 4 then
		part:ApplyImpulseAtPosition(dir * part:GetMass() * power * POKE_PART, at)
	else
		part:ApplyImpulse(dir * part:GetMass() * power * POKE_PART)
	end
	settle(model)
end
-- the fall the killer's screen drew (ZombieClient FALL, 2026-11-30): it falls its own copy at once (a body the server
-- moves shows there ~0.25 s late) and, once that lies still, says where it lies - the body is laid there (each part
-- within 12 studs of where it is), so that screen hands over to the real body with nothing moving; everyone else sees
-- it ease there in 0.3 s. Once per body; FallPosed = true while it eases, 2 when it's there.
local fallPose = game:GetService("ReplicatedStorage"):FindFirstChild("ZombieFallPose") or Instance.new("RemoteEvent")
fallPose.Name = "ZombieFallPose"
fallPose.Parent = game:GetService("ReplicatedStorage")
fallPose.OnServerEvent:Connect(function(player, model, poses)
	if typeof(model) ~= "Instance" or not model:IsA("Model") or not done[model] or model:GetAttribute("FallPosed")
		or typeof(poses) ~= "table" then
		return
	end
	local torso = model:FindFirstChild("Torso")
	local char = player.Character
	local from = char and char:FindFirstChild("HumanoidRootPart")
	if not torso or not from or not ((from.Position - torso.Position).Magnitude <= 200) then
		return
	end
	-- (only the screen that drew the fall - the player nearest the body, as ZombieClient picks it; anyone else's pose
	-- was taken first, 2026-11-30)
	local nearest = math.huge
	for _, pl in ipairs(Players:GetPlayers()) do
		local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
		if r then
			nearest = math.min(nearest, (r.Position - torso.Position).Magnitude)
		end
	end
	if not ((from.Position - torso.Position).Magnitude <= nearest + 6) then
		return
	end
	-- (all or nothing: one part refused while the rest moved tore the body apart - a limb left 11 studs off; and a
	-- real turn on each, a NaN one made it vanish, 2026-11-30)
	local list, n = {}, 0
	for name, cf in pairs(poses) do
		n += 1
		if n > 40 then
			return
		end
		local p = typeof(name) == "string" and model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			if typeof(cf) ~= "CFrame" or not ((cf.Position - p.Position).Magnitude < 12)
				or not (math.abs(cf.LookVector.Magnitude - 1) < 0.01 and math.abs(cf.UpVector.Magnitude - 1) < 0.01) then
				return
			end
			list[p] = cf
		end
	end
	if not list[torso] then
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if root then
		list[root] = list[torso]
	end
	model:SetAttribute("FallPosed", true)
	if watching[model] then
		watching[model]:Disconnect()
		watching[model] = nil
	end
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
		end
	end
	local start = {}
	for p in pairs(list) do
		start[p] = p.CFrame
	end
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local k = math.min(1, (os.clock() - t0) / 0.3)
		k = k * k * (3 - 2 * k)
		for p, cf in pairs(list) do
			if p.Parent then
				p.CFrame = start[p]:Lerp(cf, k)
			end
		end
		if k >= 1 or not model.Parent then
			conn:Disconnect()
			model:SetAttribute("FallPosed", 2)
		end
	end)
end)

local pokeEvent = game:GetService("ServerStorage"):FindFirstChild("RagdollPoke") or Instance.new("BindableEvent")
pokeEvent.Name = "RagdollPoke"
pokeEvent.Parent = game:GetService("ServerStorage")
pokeEvent.Event:Connect(poke)

-- the sword's finisher (BowServer, through ServerStorage.ZombieBehead - 2026-11-27): the head comes off. Not realistic -
-- the user's call: the neck lets go, the body falls (a ragdoll as for any death), the head (with its hat) flies up and
-- along the cut, spinning, and falls and rolls on its own; both settle like any body
local function behead(model, dir)
	local head = model:FindFirstChild("Head")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not head or not humanoid or model:GetAttribute("Beheaded") then
		return
	end
	model:SetAttribute("Beheaded", true)
	if not done[model] then
		ragdoll(model, humanoid)
	end
	-- (the neck: its joint gone - the ragdoll's ball socket or the standing pose's Motor6D; its no-collide with the torso
	-- kept, so it doesn't pop off the shoulders)
	for _, d in ipairs(model:GetDescendants()) do
		if (d:IsA("Motor6D") and d.Name == "Neck") or (d.Name == "RagdollJoint" and d.Parent == head) then
			d:Destroy()
		end
	end
	head.CanCollide = true
	head.CustomPhysicalProperties = BODY
	-- (the head and what's welded to it - its hat, arrows in it: free, even on a body already at rest)
	local mass = 0
	for _, p in ipairs(head:GetConnectedParts(true)) do
		p.Anchored = false
		mass += p:GetMass()
	end
	if head:CanSetNetworkOwnership() then
		head:SetNetworkOwner(nil)
	end
	local flat = typeof(dir) == "Vector3" and Vector3.new(dir.X, 0, dir.Z) or Vector3.zero
	flat = flat.Magnitude > 0.05 and flat.Unit or Vector3.zero
	head:ApplyImpulse((flat * 0.55 + Vector3.yAxis * 0.85).Unit * mass * 24)
	head:ApplyAngularImpulse(Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * mass * 6)
	settle(model)
end
local beheadEvent = game:GetService("ServerStorage"):FindFirstChild("ZombieBehead") or Instance.new("BindableEvent")
beheadEvent.Name = "ZombieBehead"
beheadEvent.Parent = game:GetService("ServerStorage")
beheadEvent.Event:Connect(behead)

-- knocked down and back up again (2026-12-03, user: "the npcs dont get ragdolled" - an animal's pounce / bite / ram
-- downs a zombie / caveman like it downs a player): AnimalNpcHit fires ServerStorage.ZombieKnock (model, dir, speed,
-- time). The same joints as the death ragdoll for `time` s - Ragdolled = true meanwhile (ZombieAI stands still, no
-- swipes; ZombieClient doesn't pose it; the animals treat it as down) - then it gets up where it lies, facing the way
-- its head was. Dying while down: the death ragdoll carries on from there (its joints are already loose).
local knocked = setmetatable({}, { __mode = "k" })
local function getUp(model)
	local k = knocked[model]
	if not k then
		return
	end
	knocked[model] = nil
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	local torso = model:FindFirstChild("Torso")
	if done[model] or not humanoid or humanoid.Health <= 0 or not root or not torso then
		return -- (died down there: the death ragdoll has it)
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d.Name == "KnockJoint" or d.Name == "KnockA0" or d.Name == "KnockA1" or d.Name == "KnockNoCollide" then
			d:Destroy()
		end
	end
	for _, j in ipairs(k.motors) do
		if j.Parent then
			j.Enabled = true
		end
	end
	for p, c in pairs(k.collide) do
		if p.Parent then
			p.CanCollide = c
		end
	end
	-- (up on its feet where it lies: facing the way its head was, feet on the ground under it)
	local face = Vector3.new(torso.CFrame.UpVector.X, 0, torso.CFrame.UpVector.Z)
	if face.Magnitude < 0.2 then
		face = Vector3.new(torso.CFrame.LookVector.X, 0, torso.CFrame.LookVector.Z)
	end
	face = face.Magnitude > 0.01 and face.Unit or Vector3.new(0, 0, -1)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { model }
	local at = torso.Position
	local hit = workspace:Raycast(at + Vector3.new(0, 3, 0), Vector3.new(0, -14, 0), params)
	local y = hit and hit.Position.Y + 3 or at.Y + 1.5
	root.CFrame = CFrame.lookAt(Vector3.new(at.X, y, at.Z), Vector3.new(at.X, y, at.Z) + face)
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.AssemblyLinearVelocity = Vector3.zero
			p.AssemblyAngularVelocity = Vector3.zero
		end
	end
	humanoid.PlatformStand = false
	humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	for _, d in ipairs(k.movers) do
		if d.Parent then
			if d:IsA("AlignOrientation") then
				d.CFrame = CFrame.lookAt(Vector3.zero, face)
			end
			d.Enabled = true
		end
	end
	model:SetAttribute("Ragdolled", nil)
end
local function knock(model, dir, speed, time)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local torso = model:FindFirstChild("Torso")
	local root = model:FindFirstChild("HumanoidRootPart")
	if done[model] or knocked[model] or not humanoid or humanoid.Health <= 0 or not torso or not root then
		return
	end
	if model:GetAttribute("Ragdolled") == true then
		return
	end
	dir = typeof(dir) == "Vector3" and Vector3.new(dir.X, 0, dir.Z) or Vector3.zero
	dir = dir.Magnitude > 0.05 and dir.Unit or -Vector3.new(torso.CFrame.LookVector.X, 0, torso.CFrame.LookVector.Z).Unit
	speed = math.clamp(tonumber(speed) or 16, 0, 30)
	time = math.clamp(tonumber(time) or 2, 0.6, 4)
	local k = { motors = {}, movers = {}, collide = {} }
	knocked[model] = k
	model:SetAttribute("Ragdolled", true)
	-- (nothing holds it up: ZombieAI's turn-holder off till it's up)
	for _, d in ipairs(model:GetDescendants()) do
		if (d:IsA("AlignOrientation") or d:IsA("AlignPosition") or d:IsA("LinearVelocity") or d:IsA("AngularVelocity")) and d.Enabled then
			d.Enabled = false
			table.insert(k.movers, d)
		end
	end
	for name in pairs(CORE) do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			k.collide[p] = p.CanCollide
			p.CanCollide = true
		end
	end
	-- (the joints: ball sockets where they are now, as in the death ragdoll - with a little friction from the start)
	for _, j in ipairs(model:GetDescendants()) do
		if j:IsA("Motor6D") and j.Enabled and LIMITS[j.Name] and j.Part0 and j.Part1 and not (j.Name == "Neck" and model:GetAttribute("Beheaded")) then
			local p0, p1 = j.Part0, j.Part1
			local at = (p1.CFrame * j.C1).Position
			local sign = j.Name == "Neck" and 1 or -1
			local rest = p0.CFrame * j.C0 * j.C1:Inverse()
			local a0 = Instance.new("Attachment")
			a0.Name = "KnockA0"
			a0.CFrame = p0.CFrame:ToObjectSpace(CFrame.fromMatrix(at, rest.UpVector * sign, rest.RightVector))
			a0.Parent = p0
			local a1 = Instance.new("Attachment")
			a1.Name = "KnockA1"
			a1.CFrame = p1.CFrame:ToObjectSpace(CFrame.fromMatrix(at, p1.CFrame.UpVector * sign, p1.CFrame.RightVector))
			a1.Parent = p1
			local lim = LIMITS[j.Name]
			local b = Instance.new("BallSocketConstraint")
			b.Name = "KnockJoint"
			b.Attachment0, b.Attachment1 = a0, a1
			b.LimitsEnabled = true
			b.UpperAngle = lim[1]
			b.TwistLimitsEnabled = true
			b.TwistLowerAngle, b.TwistUpperAngle = -lim[2], lim[2]
			b.MaxFrictionTorque = JOINT_FRICTION * p1:GetMass() * workspace.Gravity
			b.Restitution = 0
			b.Parent = p1
			local nc = Instance.new("NoCollisionConstraint")
			nc.Name = "KnockNoCollide"
			nc.Part0, nc.Part1 = p0, p1
			nc.Parent = p1
			j.Enabled = false
			table.insert(k.motors, j)
		end
	end
	local ll, rl = model:FindFirstChild("Left Leg"), model:FindFirstChild("Right Leg")
	if ll and rl then
		local nc = Instance.new("NoCollisionConstraint")
		nc.Name = "KnockNoCollide"
		nc.Part0, nc.Part1 = ll, rl
		nc.Parent = ll
	end
	humanoid.PlatformStand = true
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = false
			if p:CanSetNetworkOwnership() then
				p:SetNetworkOwner(nil)
			end
		end
	end
	-- (knocked along the blow, a little up, tipping over backwards the way it goes)
	local v = dir * speed + Vector3.new(0, 4 + speed * 0.25, 0)
	for name in pairs(CORE) do
		local p = model:FindFirstChild(name)
		if p then
			p.AssemblyLinearVelocity = v
		end
	end
	local tip = Vector3.yAxis:Cross(dir)
	torso.AssemblyAngularVelocity = (tip.Magnitude > 0.05 and tip.Unit or torso.CFrame.RightVector) * 5
	task.delay(time, getUp, model)
end
local knockEvent = game:GetService("ServerStorage"):FindFirstChild("ZombieKnock") or Instance.new("BindableEvent")
knockEvent.Name = "ZombieKnock"
knockEvent.Parent = game:GetService("ServerStorage")
knockEvent.Event:Connect(knock)

local function setUp(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid or model:GetAttribute("RagdollReady") then
		return
	end
	model:SetAttribute("RagdollReady", true)
	humanoid.BreakJointsOnDeath = false -- (it falls as a body, not in pieces)
	humanoid.RequiresNeck = false
	humanoid.Died:Connect(function()
		ragdoll(model, humanoid)
	end)
	-- (killed by setting Health directly, or already dead)
	humanoid.HealthChanged:Connect(function(h)
		if h <= 0 then
			ragdoll(model, humanoid)
		end
	end)
end

for _, m in ipairs(workspace:GetChildren()) do
	if isZombie(m) then
		setUp(m)
	end
end
workspace.ChildAdded:Connect(function(m)
	task.defer(function()
		if m.Parent == workspace and isZombie(m) then
			setUp(m)
		end
	end)
end)