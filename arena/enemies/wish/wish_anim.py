"""wish_anim.py : SoldierAnim for the wish list of 2026-12-22 (SoldierLife moves him, SoldierFall kills him, GunHit tells at once who was hit, Steps makes him heard)"""
s=open('anim_base.lua').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:140]); s=s.replace(a,b)
def cut(a,b,new):
    global s
    assert s.count(a)==1,(s.count(a),a[:100]); i=s.index(a); j=s.index(b,i+len(a)); s=s[:i]+new+s[j:]
r('''-- THE HIT: everything you see of a soldier (StarterPlayerScripts): stance, looking up and down, walking, recoil, reload, flash, tracer, falls, sounds of his gun.
-- How the body moves is worked out in SoldierMoves, the fire is the player's own (GunFx). The server only says: Aim, AimAt, ReloadAt, Dead, HitFrom, HitHead.
''','''-- THE HIT: everything you see and hear of a soldier (StarterPlayerScripts). How he moves is worked out in SoldierLife, how he falls in SoldierFall, his fire is the player's own (GunFx).
-- The server only says: State, Aim, AimAt, Crouch, ReloadAt, Dead. What the player's bullets do to him comes from GunHit in the same frame, the server confirms it later.
''')
r('local Sounds = require(RS:WaitForChild("GunSounds"))\n','local Sounds = require(RS:WaitForChild("GunSounds"))\nlocal Life = require(RS:WaitForChild("SoldierLife"))\nlocal Fall = require(RS:WaitForChild("SoldierFall"))\nlocal GunHit = require(RS:WaitForChild("GunHit"))\nlocal Steps = require(RS:WaitForChild("Steps"))\n')
r('local Motion = require(RS:WaitForChild("GunMotion"))\n','')
r('''local BODY_STAYS = 18.8''','''local LIMBS = { torso = "Torso", head = "Head", ra = "Right Arm", la = "Left Arm", rl = "Right Leg", ll = "Left Leg" }
local SHORT = {}
for k, n in pairs(LIMBS) do
	SHORT[n] = k
end
local BODY_STAYS = 18.8''')
r('''		fx = Fx.other("AKM", tip),
		t = math.random() * 3, aimK = 0, twist = 0, pitch = 0, kick = 0, walkK = 0, phase = 0, done = {},
	}
	return r
''','''		fx = Fx.other("AKM", tip), life = Life.new(math.random(1, 1e6)), hum = m:FindFirstChildOfClass("Humanoid"),
		aimK = 0, crouchK = 0, twist = 0, pitch = 0, kick = 0, turn = 0, vel = ZERO, done = {},
	}
	return r
''')
r('local CF, V3 = CFrame.new, Vector3.new\n','local CF, V3, ZERO = CFrame.new, Vector3.new, Vector3.zero\n')
# ---- dying: all new
cut('-- ===== dying =====\n','for _, m in ipairs(folder:GetChildren()) do\n	track(m)\nend\n','''-- ===== dying =====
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

''')
r('''	if r then
		r.fx:gone()
		endReload(r)
	end
	rigs[m], dead[m] = nil, nil
''','''	r = r or dead[m]
	if r then
		if not r.fall then
			r.fx:gone()
			endReload(r)
		end
	end
	rigs[m], dead[m] = nil, nil
''')
# ---- living
cut('local function stepAlive(r, dt)\n','	-- reload: the clock of the server, stretched to its length\n','''local function stepAlive(r, dt)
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

''')
cut('	local J = Moves.pose({ aim = r.aimK','	for n, jt in pairs(r.j) do\n','''	local J = r.life:step(dt, { vel = here:VectorToObjectSpace(r.vel), turn = r.turn, state = m:GetAttribute("State") or "calm", aim = r.aimK, twist = r.twist, pitch = r.pitch, crouch = r.crouchK, reload = t, kick = r.kick })
	if J.foot then
		Steps.npc(r.hrp, r.vel.Magnitude)
	end
''')
r('	r.fx.vel = v\n','	r.fx.vel = r.vel\n')
cut('		elseif m:GetAttribute("Dead") then\n','-- ===== shots =====\n','''		elseif m:GetAttribute("Dead") then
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

''')
open('SoldierAnim.client.lua','w').write(s); print(len(s.split('\n')),'lines')
