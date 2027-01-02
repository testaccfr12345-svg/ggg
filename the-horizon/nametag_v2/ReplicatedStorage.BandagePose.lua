local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local M = {}

M.TIME = 3.1
M.HEAL_AT = 2.45
M.HEAL = 20
M.BONES = 56
M.END_BONE = 25
M.SEG = 0.517
M.LEAD = 30
M.REACH = 1.2
M.ROLL = 1.6
M.ROLL_AX = 0.1385
M.DROP = 0.15
M.RISE = 0.45
M.WRAP = 2.3
M.LAY = 2.5
M.AWAY = 2.75
M.CANCEL = 0.25
M.FP = {
	HL = Vector3.new(-0.315, -0.61, -2.1),
	DIR = Vector3.new(0.69, 0.52, -0.5),
	SR = Vector3.new(3.6, -3.4, -0.6),
	FRONT = 0.5,
	OVER = 2,
	PAST = 1,
	TWIST = 0,
	LONG = 1,
	TURN = 0,
	WIDE = 2.8,
	CLIMB = 0.02,
	REACH = 0.86,
	FIST = 1.45,
	FAR = 0,
	LEAD = 30,
	GRIP = Vector3.new(0, 0.15, 0),
	OUT = Vector3.new(1, 0, 0),
	IN = 0.6,
	ROLL = 2,
	ROLL_END = 0.3,
	HOLD = 2,
	HOLD_AT = CFrame.fromMatrix(Vector3.new(0, -1.88, -0.72), -Vector3.zAxis, Vector3.yAxis, Vector3.xAxis),
}
M.TP = {
	LEFT = Vector3.new(-1.1, 0.15, -1.45),
	LOOK = Vector3.new(0, 0.12, 0),
	OUT = Vector3.new(0.6, -0.9, -0.2),
	NOD = 14,
	IN = 0.3,
	GRIP = 0.08,
	NEAR = 1.4,
	CIRCLE = 0.3,
	WIDE = 1.6,
	CLIMB = 0.024,
}

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function ramp(u, e)
	u = math.clamp(u, 0, 1)
	local v = 1 / (1 - e)
	if u < e then
		return v * u * u / (2 * e)
	elseif u > 1 - e then
		local w = 1 - u
		return 1 - v * w * w / (2 * e)
	end
	return v * (u - e / 2)
end

function M.progress(t)
	local f = 1 + (M.END_BONE - 1) * ramp((t - M.RISE) / (M.WRAP - M.RISE), 0.1)
	return f, smooth((t - M.WRAP) / (M.LAY - M.WRAP))
end

local function kit()
	local folder = ReplicatedStorage:FindFirstChild("BandageWrap")
	return folder and folder:FindFirstChild("Strip"), folder and folder:FindFirstChild("Roll")
end

function M.newStrip(scale, wide, climb)
	local template = kit()
	if not template then
		return nil
	end
	wide = wide or 1
	local part = template:Clone()
	local st = { part = part, bones = {}, rest = {}, base = {}, scale = scale }
	local acc = CFrame.identity
	local node = part
	for i = 1, M.BONES do
		local bone = node:FindFirstChild(string.format("bone %02d", i))
		if not bone then
			part:Destroy()
			return nil
		end
		st.bones[i] = bone
		acc = acc * bone.CFrame
		st.rest[i] = acc.Rotation + acc.Position * Vector3.new(1, wide, 1)
		node = bone
	end
	part.Size *= Vector3.new(scale, scale * wide, scale)
	local parent = CFrame.identity
	for i, bone in ipairs(st.bones) do
		local D = st.rest[i].Rotation + st.rest[i].Position * scale
		bone.CFrame = parent:Inverse() * D
		st.base[i] = bone.CFrame
		parent = D
	end
	if climb then
		local low = st.rest[1].Position.Y
		for i, D in ipairs(st.rest) do
			st.rest[i] = D.Rotation + Vector3.new(D.Position.X, low + (i - 1) * climb, D.Position.Z)
		end
	end
	return st
end

function M.newRoll(scale)
	local _, template = kit()
	if not template then
		return nil
	end
	local part = template:Clone()
	part.Size *= scale
	return part
end

function M.geom(st, f)
	local n = math.clamp(math.floor(f), 1, M.BONES - 1)
	local F = st.rest[n].Position:Lerp(st.rest[n + 1].Position, math.clamp(f - n, 0, 1))
	local g = f + M.LEAD / 45
	local m = math.clamp(math.floor(g), 1, M.BONES - 1)
	local y = st.rest[m].Position.Y + (st.rest[m + 1].Position.Y - st.rest[m].Position.Y) * math.clamp(g - m, 0, 1)
	local a = math.atan2(F.Z, F.X) - math.rad(M.LEAD)
	return F, Vector3.new(math.cos(a) * M.REACH, y, math.sin(a) * M.REACH)
end

function M.rollFrame(C, s, back)
	local X = Vector3.new(-back.X, 0, -back.Z)
	X = X.Magnitude > 1e-4 and X.Unit or Vector3.xAxis
	local Z = Vector3.yAxis
	return CFrame.fromMatrix(C - X * (M.ROLL_AX * s), X, Z:Cross(X), Z)
end

function M.poseStrip(st, f, tip, lay)
	local k = st.scale
	local n = math.clamp(math.floor(f), 1, M.BONES)
	local fr = n < M.BONES and f - n or 0
	local F = n < M.BONES and st.rest[n].Position:Lerp(st.rest[n + 1].Position, fr) or st.rest[n].Position
	local edge = st.rest[n]
	tip = tip:Lerp(F, lay)
	local line = tip - F
	local len = line.Magnitude
	local Y = len > 1e-4 and line / len or edge.UpVector
	local X = edge.RightVector - Y * edge.RightVector:Dot(Y)
	X = X.Magnitude > 1e-4 and X.Unit or edge.RightVector
	local rot = CFrame.fromMatrix(Vector3.zero, X, Y, X:Cross(Y)):Lerp(edge.Rotation, lay)
	local sink = edge.LookVector * (0.012 * lay)
	local parent = CFrame.identity
	for i = 1, M.BONES do
		local D = st.rest[i]
		if i > n then
			D = rot + (F + Y * math.min((i - f) * M.SEG, len) + sink)
			if i == n + 1 and fr > 0 then
				D = D:Lerp(st.rest[i], fr)
			end
		end
		D = D.Rotation + D.Position * k
		st.bones[i].Transform = st.base[i]:Inverse() * parent:Inverse() * D
		parent = D
	end
end

function M.canUse(player, character)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0 and humanoid.Health < humanoid.MaxHealth - 0.5
		and not player:GetAttribute("Sleeping")
end

local function armAt(hand, shoulder, twist, half)
	local up = (hand - shoulder).Unit
	local right = up:Cross(Vector3.zAxis)
	if right.Magnitude < 0.1 then
		right = up:Cross(Vector3.xAxis)
	end
	right = right.Unit
	local rot = CFrame.fromMatrix(Vector3.zero, right, up, right:Cross(up)) * CFrame.Angles(0, 0, math.pi) * CFrame.Angles(0, math.rad(twist), 0)
	return rot + (hand - rot * Vector3.new(0, -(half or 2.2), 0))
end

local function settle(part, anchored)
	part.Anchored = anchored
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = true
	part.LocalTransparencyModifier = 1
end

function M.setupFP(vm)
	local J = vm.joints
	local model = vm.model
	local left, right = model:FindFirstChild("Left Arm"), model:FindFirstChild("Right Arm")
	if not (left and right and vm.rig and J["MainHolder>Left Arm"] and J["MainHolder>Right Arm"] and J["HumanoidRootPart>MainHolder"]) then
		return nil
	end
	local S = vm.rig.scale
	local k = left.Size.X / S * (left:FindFirstChildWhichIsA("SpecialMesh") and 1.12 or 1.03)
	local st = M.newStrip(k * S, M.FP.WIDE, M.FP.CLIMB)
	local roll = M.newRoll(M.FP.ROLL * S)
	if not (st and roll) then
		if st then
			st.part:Destroy()
		end
		if roll then
			roll:Destroy()
		end
		return nil
	end
	settle(st.part, true)
	settle(roll, true)
	st.part.Name = "BandageStrip"
	roll.Name = "BandageRoll"
	local r = { st = st, roll = roll, k = k, held = {}, rollSize = roll.Size / M.FP.ROLL }
	r.limbs = {}
	for i, arm in ipairs({ left, right }) do
		local g = { arm = arm, size = arm.Size, mesh = arm:FindFirstChildWhichIsA("SpecialMesh"), pieces = {} }
		if g.mesh then
			g.scale, g.offset = g.mesh.Scale, g.mesh.Offset
		end
		for _, j in ipairs(vm.rig.joints) do
			if j.Part0 == arm and j.Part1 and j.Part1:GetAttribute("VMArmor") then
				table.insert(g.pieces, { j, j.C0, j.Part1, j.Part1.Size })
			end
		end
		r.limbs[i] = g
	end
	r.stripWeld = Instance.new("Weld")
	r.stripWeld.Part0 = left
	r.stripWeld.Part1 = st.part
	r.stripWeld.C0 = CFrame.new(0, -2.2 + 0.65 * M.FP.WIDE * k, 0) * CFrame.Angles(0, math.rad(M.FP.TURN), 0)
	r.stripAt = r.stripWeld.C0
	r.stripWeld.Parent = st.part
	r.rollWeld = Instance.new("Weld")
	r.rollWeld.Part0 = right
	r.rollWeld.Part1 = roll
	r.rollWeld.Parent = roll
	st.part.Parent = model
	roll.Parent = model
	table.insert(vm.rig.joints, r.stripWeld)
	table.insert(vm.rig.joints, r.rollWeld)
	local item = vm.heldId and model:FindFirstChild(vm.heldId)
	for _, d in ipairs(item and item:GetDescendants() or {}) do
		if d:IsA("BasePart") and vm.shown[d] ~= nil then
			table.insert(r.held, d)
		end
	end
	M.holdFP(item, right, S)
	return r
end

function M.holdFP(item, arm, S)
	local _, kitRoll = kit()
	local grip = item and item.PrimaryPart
	local roll = item and item:FindFirstChild("roll")
	if not (kitRoll and grip and roll) then
		return
	end
	for _, d in ipairs(grip:GetChildren()) do
		if d:IsA("Weld") and d.Part0 == arm and d.Part1 == grip then
			d.C0 = M.FP.HOLD_AT
		end
	end
	for _, d in ipairs(roll:GetChildren()) do
		if d:IsA("Weld") and d.Part0 == grip then
			d.C0 = CFrame.new(-M.ROLL_AX * M.FP.HOLD, 0, 0)
			roll.Size = kitRoll.Size * M.FP.HOLD * S
		end
	end
end

local function growArm(g, k, long)
	local s = Vector3.new(k, k * long, k)
	g.arm.Size = g.size * s
	if g.mesh then
		g.mesh.Scale = g.scale * s
		g.mesh.Offset = g.offset * s
	end
	for _, p in ipairs(g.pieces) do
		p[1].C0 = p[2].Rotation + p[2].Position * k - Vector3.new(0, 2.2 * k * (long - 1), 0)
		p[3].Size = p[4] * k
	end
end

local function setArm(m, holder, arm)
	m.Transform = (holder * m.C0):Inverse() * arm * m.C1
end

function M.poseFP(vm, r, tw, w)
	local fp = M.FP
	local J = vm.joints
	local hm = J["HumanoidRootPart>MainHolder"]
	local holder = vm.offset * hm.C0 * hm.Transform * hm.C1:Inverse()
	local f, lay = M.progress(tw)
	local long = 1 + (fp.LONG - 1) * w
	local L = armAt(fp.HL, fp.HL - fp.DIR.Unit * 4, fp.TWIST, 2.2 * long)
	local strip = L * CFrame.new(0, -2.2 * (long - 1), 0) * r.stripAt
	r.stripWeld.C0 = CFrame.new(0, -2.2 * (long - 1), 0) * r.stripAt
	growArm(r.limbs[1], 1, long)
	local n = math.clamp(math.floor(f), 1, M.BONES - 1)
	local p, q = r.st.rest[n].Position, r.st.rest[n + 1].Position
	local turn = math.atan2(p.Z, p.X)
	local a = turn + ((math.atan2(q.Z, q.X) - turn + math.pi) % (2 * math.pi) - math.pi) * math.clamp(f - n, 0, 1) - math.rad(fp.LEAD)
	local e = Vector3.new(math.cos(a), 0, math.sin(a))
	local ahead = Vector3.new(math.sin(a), 0, -math.cos(a))
	local scale = fp.ROLL + (fp.ROLL_END - fp.ROLL) * math.clamp((f - 1) / (M.END_BONE - 1), 0, 1) * w
	local size = scale / r.k
	r.roll.LocalTransparencyModifier = math.max(r.roll.LocalTransparencyModifier, lay)
	local slide = strip:VectorToObjectSpace(fp.OUT * smooth((tw - M.LAY) / 0.35)) / r.k
	local pivot = strip:PointToObjectSpace(fp.SR)
	local far = math.max(0, -(e.X * pivot.X + e.Z * pivot.Z) / math.max(math.sqrt(pivot.X * pivot.X + pivot.Z * pivot.Z), 1e-4))
	local reach = fp.REACH + 0.176 * size
	local away = -strip:VectorToWorldSpace(e).Z
	local first = r.st.rest[1].Position.Y
	local Q = Vector3.new(0, first - fp.OVER * away - fp.PAST, 0) + e * (reach + fp.FAR * far * far) + slide
	local hand = strip * ((Q + e * (fp.GRIP.X + math.max(0, fp.FIST - reach)) + Vector3.yAxis * fp.GRIP.Y + ahead * fp.GRIP.Z) * r.k)
	local deep = -(strip * (Vector3.new(0, first, 0) * r.k)).Z
	local lift = Vector3.new(0, 0, (-deep - hand.Z) * w)
	local grow = 1 + (fp.FRONT - 1) * w
	local R = armAt((hand + lift) * grow, fp.SR * grow, 0, 2.2 * grow * long)
	growArm(r.limbs[2], grow, long)
	r.roll.Size = Vector3.new(r.rollSize.X * scale, r.rollSize.Y * scale, r.rollSize.Z * fp.ROLL) * grow
	local tip = strip * ((Q - e * (0.176 * size)) * r.k)
	local seen = Vector3.new(tip.X * -tip.Z / deep, tip.Y * -tip.Z / deep, tip.Z)
	M.poseStrip(r.st, f, strip:PointToObjectSpace(tip:Lerp(seen, w)) / r.k, lay)
	local rollCF = CFrame.fromMatrix(Q - ahead * (M.ROLL_AX * size), ahead, e, -Vector3.yAxis)
	local rollAt = strip * (rollCF.Rotation + rollCF.Position * r.k)
	local grip = R:Inverse() * (rollAt.Rotation + Vector3.new(rollAt.X, rollAt.Y, rollAt.Z - (deep + rollAt.Z) * w) * grow)
	r.rollWeld.C0 = (fp.HOLD_AT * CFrame.new(-M.ROLL_AX * fp.HOLD, 0, 0)):Lerp(grip, w)
	for _, side in ipairs({ { "MainHolder>Left Arm", L, 2.2 * long }, { "MainHolder>Right Arm", R, 2.2 * grow * long } }) do
		local m, arm, half = J[side[1]], side[2], side[3]
		local clip = holder * m.C0 * m.Transform * m.C1:Inverse()
		local tip, back = Vector3.new(0, -half, 0), Vector3.new(0, half, 0)
		local twist = armAt(clip * tip, clip * back, 0, half):ToObjectSpace(clip):Lerp(armAt(arm * tip, arm * back, 0, half):ToObjectSpace(arm), w)
		setArm(m, holder, armAt((clip * tip):Lerp(arm * tip, w), (clip * back):Lerp(arm * back, w), 0, half) * twist)
	end
end

local function showFP(r, on, visible, fade, stripOn)
	local v = (on and visible) and 1 - fade or 1
	r.st.part.LocalTransparencyModifier = stripOn and v or 1
	r.roll.LocalTransparencyModifier = v
	for _, part in ipairs(r.held) do
		part.LocalTransparencyModifier = (visible and not on) and 0 or 1
	end
	if not on then
		growArm(r.limbs[1], 1, 1)
		growArm(r.limbs[2], 1, 1)
		r.stripWeld.C0 = r.stripAt
	end
end

M.mine = nil

function M.use(vm)
	local player = Players.LocalPlayer
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if M.mine and os.clock() - M.mine.t0 > M.TIME + 2 then
		M.mine = nil
	end
	if M.mine or not vm.bandage or not humanoid or humanoid.Sit or humanoid:GetState() == Enum.HumanoidStateType.Swimming
		or not M.canUse(player, character) then
		return
	end
	M.mine = { t0 = os.clock(), vm = vm }
	vm.busy = true
	local inventory = ReplicatedStorage:FindFirstChild("Inventory")
	local remote = inventory and inventory:FindFirstChild("Remote")
	if remote then
		remote:FireServer("bandage")
	end
end

function M.stepFP(vm, dt, visible)
	local r = vm.bandage
	local mine = M.mine
	if not mine or mine.vm ~= vm then
		if r.on then
			r.on = false
			showFP(r, false, visible, 1, false)
		end
		return
	end
	local player = Players.LocalPlayer
	local character = player.Character
	local t = os.clock() - mine.t0
	local stamp = character and character:GetAttribute("Bandaging")
	if stamp then
		mine.seen = true
	end
	if not mine.stop and ((not stamp and (mine.seen or t > 1.5)) or player:GetAttribute("Sleeping")) then
		mine.stop = t
		mine.w0 = mine.w or 0
	end
	local w, fade, done
	local tw = mine.stop and math.min(t, mine.stop) or t
	if mine.stop then
		w = mine.w0 * (1 - smooth((t - mine.stop) / M.CANCEL))
		fade = w
		done = t - mine.stop >= M.CANCEL
	else
		w = t < M.AWAY and smooth(t / M.FP.IN) or 1 - smooth((t - M.AWAY) / (M.TIME - M.AWAY))
		fade = t < M.AWAY and 1 or w
		done = t >= M.TIME
	end
	mine.w = w
	if not mine.stop and not mine.wrapped and t >= M.RISE and character then
		mine.wrapped = true
		if t < M.RISE + 0.4 then
			M.wrapSound(character)
		end
	end
	if done then
		M.mine = nil
		r.on = false
		showFP(r, false, visible, 1, false)
		vm.busy = false
		vm.raise = 0
		return
	end
	r.on = true
	showFP(r, true, visible, fade, tw >= M.RISE)
	M.poseFP(vm, r, tw, w)
end

local function between(a, b)
	local d = a:Dot(b)
	if d > 0.99999 then
		return CFrame.identity
	elseif d < -0.99999 then
		return CFrame.fromAxisAngle(Vector3.xAxis, math.pi)
	end
	return CFrame.fromAxisAngle(a:Cross(b).Unit, math.acos(d))
end

local function armTransform(m, arm, attName, target)
	local C0, C1 = m.C0, m.C1
	local restArm = C0 * C1:Inverse()
	local att = arm:FindFirstChild(attName)
	local gripLocal = att and att.Position or Vector3.new(0, -1, 0)
	local pivot = C0.Position
	local g = restArm:VectorToWorldSpace(gripLocal - C1.Position)
	local q = between(g.Unit, (target - pivot).Unit)
	local armRel = CFrame.new(pivot) * q * CFrame.new(-pivot) * restArm
	return C0:Inverse() * armRel * C1, gripLocal
end

local function base(st, m)
	local wrote = st.wrote[m]
	if wrote and m.Transform == wrote then
		return st.base[m] or CFrame.identity
	end
	st.base[m] = m.Transform
	return m.Transform
end

local function write(st, m, value)
	m.Transform = value
	st.wrote[m] = value
end

M.WRAP_SOUNDS = { "rbxassetid://87142642277825", "rbxassetid://77308975208290" }
local wrapRng = Random.new()
task.spawn(function()
	local list = {}
	for _, id in ipairs(M.WRAP_SOUNDS) do
		local s = Instance.new("Sound")
		s.SoundId = id
		table.insert(list, s)
	end
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(list)
	end)
end)

local function wrapSound(character)
	local arm = character:FindFirstChild("Left Arm") or character:FindFirstChild("Head")
	if not arm then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = M.WRAP_SOUNDS[wrapRng:NextInteger(1, #M.WRAP_SOUNDS)]
	s.Volume = 0.6
	s.PlaybackSpeed = 0.85 * wrapRng:NextNumber(0.97, 1.03)
	s.RollOffMinDistance = 6
	s.RollOffMaxDistance = 40
	s.Parent = arm
	s:Play()
	task.delay(3, s.Destroy, s)
end
M.wrapSound = wrapSound

local live = {}

local function clear3P(character, st)
	if st.strip then
		st.strip.part:Destroy()
	end
	if st.roll then
		st.roll:Destroy()
	end
	for part in pairs(st.hidden) do
		if part.Parent then
			part.LocalTransparencyModifier = st.restore and st.restore() or 0
		end
	end
	live[character] = nil
end

local function build3P(character, la, ra)
	local st = { wrote = {}, base = {}, hidden = {}, w = 0 }
	st.strip = M.newStrip(1.06, M.TP.WIDE, M.TP.CLIMB)
	st.roll = M.newRoll(M.ROLL)
	if not (st.strip and st.roll) then
		if st.strip then
			st.strip.part:Destroy()
		end
		if st.roll then
			st.roll:Destroy()
		end
		return nil
	end
	settle(st.strip.part, false)
	settle(st.roll, false)
	st.strip.part.Name = "BandageStrip"
	st.roll.Name = "BandageRoll"
	st.stripWeld = Instance.new("Weld")
	st.stripWeld.Part0 = la
	st.stripWeld.Part1 = st.strip.part
	st.stripWeld.C0 = CFrame.new(0, -1 + 0.69 * M.TP.WIDE, 0)
	st.stripWeld.Parent = st.strip.part
	st.rollWeld = Instance.new("Weld")
	st.rollWeld.Part0 = ra
	st.rollWeld.Part1 = st.roll
	st.rollWeld.Parent = st.roll
	st.strip.part.Parent = character
	st.roll.Parent = character
	return st
end

local function step3P(player, character, dt)
	local st = live[character]
	local stamp = character:GetAttribute("Bandaging")
	local torso = character:FindFirstChild("Torso")
	local hum = character:FindFirstChildOfClass("Humanoid")
	local la, ra = character:FindFirstChild("Left Arm"), character:FindFirstChild("Right Arm")
	local ls = torso and torso:FindFirstChild("Left Shoulder")
	local rs = torso and torso:FindFirstChild("Right Shoulder")
	local neck = torso and torso:FindFirstChild("Neck")
	if not (torso and hum and la and ra and ls and rs) then
		if st then
			clear3P(character, st)
		end
		return
	end
	local t = stamp and workspace:GetServerTimeNow() - stamp
	local on = t ~= nil and t < M.TIME and hum.Health > 0 and not player:GetAttribute("Sleeping")
	if not st then
		if not on then
			return
		end
		st = build3P(character, la, ra)
		if not st then
			return
		end
		live[character] = st
		if player == Players.LocalPlayer then
			local head = character:FindFirstChild("Head")
			st.restore = function()
				return head and head.LocalTransparencyModifier or 0
			end
		end
	end
	if on then
		st.t = math.max(t, 0)
		st.stamp = stamp
		if st.wrapped ~= stamp and st.t >= M.RISE then
			st.wrapped = stamp
			if st.t < M.RISE + 0.4 and player ~= Players.LocalPlayer then
				wrapSound(character)
			end
		end
	elseif st.stamp ~= stamp or not st.closing then
		st.closing = true
	end
	local tw = st.t or 0
	local target = on and math.min(smooth(tw / M.TP.IN), 1 - smooth((tw - M.AWAY) / (M.TIME - M.AWAY))) or 0
	if on then
		st.w = target
	else
		st.w = math.max(0, st.w - dt / M.CANCEL)
	end
	if st.w <= 0 and not on then
		clear3P(character, st)
		return
	end
	local w = smooth(st.w)
	local f, lay = M.progress(tw)
	local look = smooth((tw - M.LAY) / (M.AWAY - M.LAY))
	local lT = armTransform(ls, la, "LeftGripAttachment", M.TP.LEFT + M.TP.LOOK * look)
	local lFinal = base(st, ls):Lerp(lT, w)
	write(st, ls, lFinal)
	local strip = ls.C0 * lFinal * ls.C1:Inverse() * st.stripWeld.C0
	local F = M.geom(st.strip, f)
	local pivot = strip:PointToObjectSpace(rs.C0.Position)
	local n = Vector3.new(pivot.X, 0, pivot.Z)
	n = n.Magnitude > 1e-4 and n.Unit or Vector3.xAxis
	local side = Vector3.new(F.X, 0, F.Z)
	side = side.Magnitude > 1e-4 and side.Unit or n
	local away = smooth((tw - M.LAY) / 0.35)
	local aim = strip * (Vector3.new(0, F.Y, 0) + n * M.TP.NEAR + side * (M.TP.CIRCLE * (1 - lay))) + M.TP.OUT * away
	local rT, grip = armTransform(rs, ra, "RightGripAttachment", aim)
	local rFinal = base(st, rs):Lerp(rT, w)
	write(st, rs, rFinal)
	local rightCF = rs.C0 * rFinal * rs.C1:Inverse()
	local hand = strip:PointToObjectSpace(rightCF * (grip - Vector3.new(0, M.TP.GRIP, 0)))
	local rollCF = M.rollFrame(hand, M.ROLL, strip:VectorToObjectSpace(rightCF.UpVector))
	M.poseStrip(st.strip, f, hand, lay)
	st.rollWeld.C0 = rightCF:Inverse() * strip * rollCF
	if neck then
		write(st, neck, base(st, neck) * CFrame.Angles(math.rad(M.TP.NOD) * w, 0, 0))
	end
	local head = character:FindFirstChild("Head")
	local hidden = player == Players.LocalPlayer and head and head.LocalTransparencyModifier > 0.9
	local fade = on and 1 - smooth((tw - M.AWAY) / (M.TIME - M.AWAY)) or st.w
	local v = (hidden or tw < M.DROP) and 1 or 1 - fade
	st.strip.part.LocalTransparencyModifier = v
	st.roll.LocalTransparencyModifier = v
	local item = character:FindFirstChild("HeldItem")
	for _, part in ipairs(item and item:GetDescendants() or {}) do
		if part:IsA("BasePart") and tw >= M.DROP then
			st.hidden[part] = true
			part.LocalTransparencyModifier = 1
		end
	end
end

function M.start3P()
	if M.started then
		return
	end
	M.started = true
	RunService.PreSimulation:Connect(function(dt)
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			if character and (live[character] or character:GetAttribute("Bandaging")) then
				step3P(player, character, dt)
			end
		end
		for character, st in pairs(live) do
			if not character.Parent then
				clear3P(character, st)
			end
		end
	end)
end

return M
