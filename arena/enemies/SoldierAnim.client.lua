-- Enemy soldier visuals (client only): poses, upper-body twist aim (+-90 deg, legs stay),
-- walk/run legs, reload, recoil, muzzle flash, tracer, impacts, shot sounds.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local CF = CFrame.new
local POSE = {
	idle = { -- low ready: stock at the chest, both hands on the gun, muzzle down to his left
		rs = CF(0.6796, -0.0483, -0.5585, 0.6602, 0.7511, 0, -0.5527, 0.4858, -0.6771, -0.5086, 0.447, 0.7359),
		ls = CF(-1.3117, -0.3551, -0.6311, 0.9949, -0.1011, 0, 0.0878, 0.864, -0.4958, 0.0501, 0.4933, 0.8684),
		neck = CF(0, 1.5, 0, 0.8988, 0, 0.4384, -0.0306, 0.9976, 0.0627, -0.4373, -0.0698, 0.8966),
		root = CF(0, 0, 0, 0.8988, 0, -0.4384, 0, 1, 0, 0.4384, 0, 0.8988),
		gun = CF(-0.2634, -0.7479, -0.2609, 0.7331, -0.6801, -0.0043, -0.1029, -0.1172, 0.9878, -0.6723, -0.7237, -0.1559),
	},
	aim = { -- stock in the shoulder, right arm level, left arm comes up from below, left hand ahead of the magazine
		rs = CF(0.4517, 0.3722, -0.6934, 0.8195, 0.5731, 0, 0.1075, -0.1538, -0.9822, -0.5629, 0.8049, -0.1876),
		ls = CF(-1.1132, 0.1117, -1.4754, 0.9797, 0.2002, 0, 0.0924, -0.4523, -0.887, -0.1776, 0.8691, -0.4617),
		neck = CF(0.04, 1.5, -0.05, 0.7061, 0.0619, 0.7054, -0.1561, 0.9853, 0.0698, -0.6907, -0.1593, 0.7054),
		root = CF(0, 0, 0, 0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, 0.7071),
		gun = CF(-0.0013, -0.6774, -0.3459, 0.9775, 0.1075, 0.1814, -0.1639, -0.1538, 0.9744, 0.1327, -0.9822, -0.1327),
	},
}
local BELT = CF(-1.48, 0.02, -0.42, 0.9752, -0.172, 0.1392, 0.2206, 0.8029, -0.5538, -0.0165, 0.5707, 0.821) -- left hand at the magazines on his belt (reload)
local HIP_R = CF(0.5996, -1.9913, 0, 0.9962, -0.0872, 0, 0.0872, 0.9962, 0, 0, 0, 1)
local HIP_L = CF(-0.5996, -1.9913, 0, 0.9962, 0.0872, 0, -0.0872, 0.9962, 0, 0, 0, 1)
local MAX_TWIST = math.rad(90)
local MAX_PITCH = math.rad(40)

local SND = {
	shot = "rbxassetid://92548218332516",
	tail = "rbxassetid://128307833126881",
	magOut = "rbxassetid://79353004725229",
	magIn = "rbxassetid://89348317732309",
}
local HOLE = "rbxassetid://134931750297274"

local enemyRemote = RS:WaitForChild("EnemyRemote")
local rigs = {}

local function find(m)
	local t = m:FindFirstChild("Torso")
	local hrp = m:FindFirstChild("HumanoidRootPart")
	local ra = m:FindFirstChild("Right Arm")
	if not (t and hrp and ra) then
		return
	end
	local gw
	for _, d in ipairs(m:GetDescendants()) do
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
	for _, v in pairs(j) do
		if not v then
			return
		end
	end
	local muzzle = m:FindFirstChild("MuzzleTip", true)
	return {
		m = m,
		hrp = hrp,
		hum = m:FindFirstChildOfClass("Humanoid"),
		j = j,
		muzzle = muzzle,
		t = math.random() * 3,
		aimK = 0,
		twist = 0,
		pitch = 0,
		kick = 0,
		walkK = 0,
		phase = 0,
		reloadAt = nil,
	}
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

local folder = workspace:WaitForChild("Enemies")
for _, m in ipairs(folder:GetChildren()) do
	track(m)
end
folder.ChildAdded:Connect(track)
folder.ChildRemoved:Connect(function(m)
	rigs[m] = nil
end)

local function yawOf(v)
	return math.atan2(-v.X, -v.Z)
end

local function wrap(a)
	return (a + math.pi) % (2 * math.pi) - math.pi
end

local function lerpPose(a, b, k)
	local o = {}
	for name, cf in pairs(a) do
		o[name] = cf:Lerp(b[name], k)
	end
	return o
end

RunService.RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera
	for m, r in pairs(rigs) do
		if not m.Parent or m:GetAttribute("Dead") then
			rigs[m] = nil
			continue
		end
		if cam and (r.hrp.Position - cam.CFrame.Position).Magnitude > 350 then
			continue
		end
		r.t += dt
		local aiming = m:GetAttribute("Aim") == true
		r.aimK += ((aiming and 1 or 0) - r.aimK) * (1 - math.exp(-9 * dt))

		-- twist + pitch toward the aim point; legs stay with the root part
		local tw, pt = 0, 0
		local at = m:GetAttribute("AimAt")
		if typeof(at) == "Vector3" then
			local d = at - (r.hrp.Position + Vector3.new(0, 1.4, 0))
			local flat = Vector3.new(d.X, 0, d.Z)
			if flat.Magnitude > 0.5 then
				local look = r.hrp.CFrame.LookVector
				tw = math.clamp(wrap(yawOf(flat) - yawOf(look)), -MAX_TWIST, MAX_TWIST)
				pt = math.clamp(math.atan2(d.Y, flat.Magnitude), -MAX_PITCH, MAX_PITCH) * r.aimK
			end
		end
		local ease = 1 - math.exp(-10 * dt)
		r.twist += (tw - r.twist) * ease
		r.pitch += (pt - r.pitch) * ease

		-- legs: walk / run cycle from real ground speed
		local v = r.hrp.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		local moving = speed > 1.5
		r.walkK += ((moving and 1 or 0) - r.walkK) * (1 - math.exp(-8 * dt))
		local run = speed > 12
		r.phase += dt * (run and 11 or 7.5) * math.clamp(speed / (run and 16 or 9), 0.5, 1.3)
		local swing = math.sin(r.phase) * (run and 0.75 or 0.5) * r.walkK
		local bob = math.abs(math.cos(r.phase)) * (run and 0.12 or 0.06) * r.walkK

		-- breathing (moving hold)
		local br = math.sin(r.t * 1.6) * 0.012

		local p = lerpPose(POSE.idle, POSE.aim, r.aimK)

		-- reload: left hand goes down to the belt and back, gun cants
		local rl = 0
		local rAt = m:GetAttribute("ReloadAt")
		if typeof(rAt) == "number" then
			local e = workspace:GetServerTimeNow() - rAt
			local len = m:GetAttribute("ReloadLen") or 2.6
			if e >= 0 and e <= len then
				rl = math.sin(math.clamp(e / len, 0, 1) * math.pi)
			end
		end

		r.kick = math.max(0, r.kick - dt * 14)
		local k = r.kick

		-- legs stay, the chest turns to the target and takes half of the up and down. Then his stance (left shoulder forward)
		local rootRot = CFrame.Angles(0, r.twist, 0) * CFrame.Angles(r.pitch * 0.55 - k * 0.04, 0, 0) * p.root
		r.j.root.C0 = CF(0, -bob, 0) * rootRot
		local inv = rootRot:Inverse()
		local legR = HIP_R * CF(0, 1, 0) * CFrame.Angles(swing, 0, 0) * CF(0, -1, 0)
		local legL = HIP_L * CF(0, 1, 0) * CFrame.Angles(-swing, 0, 0) * CF(0, -1, 0)
		r.j.rh.C0 = inv * legR
		r.j.lh.C0 = inv * legL
		-- the rest of the up and down, breathing and recoil move gun and both arms as ONE piece around the shoulders, in the direction he aims,
		-- so the hands never leave the gun
		local stance = p.root.Rotation
		local turn = stance:Inverse() * CFrame.Angles(r.pitch * 0.45 + k * 0.09 + br, 0, 0) * CF(0, 0, k * 0.12) * stance
		local lift = CF(0, 0.5, 0) * turn * CF(0, -0.5, 0)
		r.j.rs.C0 = lift * p.rs
		r.j.ls.C0 = lift * p.ls:Lerp(BELT, rl)
		r.j.gun.C0 = p.gun * CFrame.Angles(0, 0, rl * 0.35)
		r.j.neck.C0 = p.neck * CFrame.Angles(r.pitch * 0.35 + br * 0.5, 0, 0) -- the head stays on the stock
	end
end)

local function sound(id, parent, vol, pitch, dist)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol
	s.PlaybackSpeed = pitch
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 8
	s.RollOffMaxDistance = dist or 400
	s.Parent = parent
	s:Play()
	Debris:AddItem(s, 4)
end

local function flash(at, dir)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = CFrame.lookAt(at, at + dir)
	p.Parent = workspace
	local a0 = Instance.new("Attachment", p)
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 190, 110)
	l.Range = 14
	l.Brightness = 6
	l.Shadows = false
	l.Parent = p
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(1.05, 1.05)
	bb.LightInfluence = 0
	bb.AlwaysOnTop = false
	bb.Adornee = p
	bb.Parent = p
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.BackgroundColor3 = Color3.fromRGB(255, 214, 140)
	f.BorderSizePixel = 0
	f.Rotation = math.random(0, 90)
	f.Parent = bb
	Instance.new("UICorner", f).CornerRadius = UDim.new(0.3, 0)
	local g = Instance.new("UIGradient", f)
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.5, 0.25), NumberSequenceKeypoint.new(1, 1) })
	local a1 = Instance.new("Attachment", p)
	a1.Position = Vector3.new(0, 0, -1.3)
	local b = Instance.new("Beam")
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.Width0 = 0.35
	b.Width1 = 0.05
	b.FaceCamera = true
	b.LightEmission = 1
	b.Color = ColorSequence.new(Color3.fromRGB(255, 200, 120))
	b.Transparency = NumberSequence.new(0.15, 0.9)
	b.Parent = p
	Debris:AddItem(p, 0.05)
	return p
end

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
	p.Size = Vector3.new(0.05, 0.05, seg)
	p.Parent = workspace
	local unit = dir.Unit
	local t0 = os.clock()
	local speed = 900
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local d = (os.clock() - t0) * speed
		if d >= len then
			conn:Disconnect()
			p:Destroy()
			return
		end
		local head = from + unit * math.min(len, d + seg)
		p.CFrame = CFrame.lookAt(head - unit * seg * 0.5, head)
	end)
end

local function impact(pos, normal, inst)
	if not inst or not inst:IsA("BasePart") or inst:IsDescendantOf(folder) then
		return
	end
	local plr = Players:GetPlayerFromCharacter(inst:FindFirstAncestorOfClass("Model"))
	if plr then
		return
	end
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(0.35, 0.35, 0.02)
	p.CFrame = CFrame.lookAt(pos + normal * 0.01, pos + normal * 2)
	local d = Instance.new("Decal")
	d.Texture = HOLE
	d.Face = Enum.NormalId.Back
	d.Parent = p
	local a = Instance.new("Attachment", p)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(inst.Color:Lerp(Color3.fromRGB(200, 195, 185), 0.5))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1.1) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.35, 0.6)
	e.Speed = NumberRange.new(3, 6)
	e.SpreadAngle = Vector2.new(25, 25)
	e.EmissionDirection = Enum.NormalId.Back
	e.Rate = 0
	e.Parent = a
	p.Parent = workspace
	e:Emit(4)
	Debris:AddItem(p, 12)
end

enemyRemote.OnClientEvent:Connect(function(kind, m, a, b, c, d)
	if typeof(m) ~= "Instance" then
		return
	end
	local r = rigs[m]
	if kind == "shot" then
		local from = (r and r.muzzle and r.muzzle.WorldPosition) or a
		local to, normal, inst = b, c, d
		if r then
			r.kick = math.min(1.4, r.kick + 1)
		end
		flash(from, (to - from).Unit)
		local sp = Instance.new("Part")
		sp.Anchored = true
		sp.CanCollide = false
		sp.CanQuery = false
		sp.CanTouch = false
		sp.Transparency = 1
		sp.Size = Vector3.new(0.2, 0.2, 0.2)
		sp.Position = from
		sp.Parent = workspace
		sound(SND.shot, sp, 1.3, 0.97 + math.random() * 0.06, 450)
		Debris:AddItem(sp, 3)
		tracer(from, to)
		if typeof(normal) == "Vector3" then
			impact(to, normal, inst)
		end
	elseif kind == "reload" and r then
		local hrp = r.hrp
		sound(SND.magOut, hrp, 0.8, 1, 60)
		task.delay((a or 2.6) * 0.62, function()
			if hrp.Parent then
				sound(SND.magIn, hrp, 0.9, 1, 60)
			end
		end)
	end
end)
