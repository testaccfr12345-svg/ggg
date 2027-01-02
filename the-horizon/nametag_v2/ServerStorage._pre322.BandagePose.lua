local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local M = {}

M.TIME = 2.35
M.HEAL_AT = 1.8
M.HEAL = 20
M.BONES = 56
M.END_BONE = 27
M.SEG = 0.517
M.LEAD = 30
M.REACH = 1.2
M.ROLL = 0.9
M.ROLL_AX = 0.1385
M.DROP = 0.15
M.RISE = 0.4
M.WRAP = 1.6
M.LAY = 1.8
M.AWAY = 2.1
M.CANCEL = 0.25
M.FP = {
	SL = Vector3.new(-3.27, -1.83, -0.99),
	HL = Vector3.new(0.15, -1.35, -3.0),
	SR = Vector3.new(2.6, -3.8, 0.4),
	TWIST = 0,
	GRIP = 0.12,
	CLEAR = 0.82,
	FORE = 2.4,
	BEND = 12,
	PRESS = 0.32,
	LOOK = Vector3.new(0.05, 0.12, 0.1),
	LOOK_TWIST = 14,
	OUT = Vector3.new(1.2, -1.6, 0.6),
	DROP = Vector3.new(0, -1.6, 0.5),
	DROP_PITCH = -0.5,
}
M.TP = {
	LEFT = Vector3.new(-0.45, 0.15, -1.45),
	LOOK = Vector3.new(0, 0.12, 0),
	OUT = Vector3.new(0.6, -0.9, -0.2),
	NOD = 14,
	IN = 0.3,
	GRIP = 0.08,
	NEAR = 1.1,
	CIRCLE = 0.3,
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

function M.newStrip(scale)
	local template = kit()
	if not template then
		return nil
	end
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
		st.rest[i] = acc
		node = bone
	end
	part.Size *= scale
	for i, bone in ipairs(st.bones) do
		bone.CFrame = bone.CFrame.Rotation + bone.CFrame.Position * scale
		st.base[i] = bone.CFrame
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
	local st = M.newStrip(k * S)
	local roll = M.newRoll(M.ROLL * k * S)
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
	local r = { st = st, roll = roll, k = k, held = {} }
	r.stripWeld = Instance.new("Weld")
	r.stripWeld.Part0 = left
	r.stripWeld.Part1 = st.part
	r.stripWeld.C0 = CFrame.new(0, -2.2 + 0.65 * k, 0)
	r.stripWeld.Parent = st.part
	r.rollWeld = Instance.new("Weld")
	r.rollWeld.Part0 = right
	r.rollWeld.Part1 = roll
	r.rollWeld.Parent = roll
	st.part.Parent = model
	roll.Parent = model
	table.insert(vm.rig.joints, r.stripWeld)
	table.insert(vm.rig.joints, r.rollWeld)
	local fore = right:Clone()
	for _, d in ipairs(fore:GetChildren()) do
		if not d:IsA("SpecialMesh") then
			d:Destroy()
		end
	end
	r.foreLen = M.FP.FORE + 0.3
	fore.Name = "BandageForearm"
	fore.Size = Vector3.new(fore.Size.X, r.foreLen * S, fore.Size.Z)
	local mesh = fore:FindFirstChildWhichIsA("SpecialMesh")
	if mesh then
		mesh.Scale = Vector3.new(mesh.Scale.X, mesh.Scale.Y * r.foreLen / 4.4, mesh.Scale.Z)
	end
	settle(fore, true)
	r.fore = fore
	r.foreWeld = Instance.new("Weld")
	r.foreWeld.Part0 = right
	r.foreWeld.Part1 = fore
	r.foreWeld.Parent = fore
	fore.Parent = model
	table.insert(vm.rig.joints, r.foreWeld)
	local item = vm.heldId and model:FindFirstChild(vm.heldId)
	for _, d in ipairs(item and item:GetDescendants() or {}) do
		if d:IsA("BasePart") and vm.shown[d] ~= nil then
			table.insert(r.held, d)
		end
	end
	return r
end

local function segDist(p1, q1, p2, q2)
	local d1, d2, r = q1 - p1, q2 - p2, p1 - p2
	local a, e, f = d1:Dot(d1), d2:Dot(d2), d2:Dot(r)
	local c, b = d1:Dot(r), d1:Dot(d2)
	local den = a * e - b * b
	local s = den > 1e-6 and math.clamp((b * f - c * e) / den, 0, 1) or 0
	local t = (b * s + f) / e
	if t < 0 then
		t, s = 0, math.clamp(-c / a, 0, 1)
	elseif t > 1 then
		t, s = 1, math.clamp((b - c) / a, 0, 1)
	end
	return ((p1 + d1 * s) - (p2 + d2 * t)).Magnitude
end

local function elbowAt(L, C, shoulder)
	local fp = M.FP
	local top, bottom = L * Vector3.new(0, 2.2, 0), L * Vector3.new(0, -2.2, 0)
	local axis = (bottom - top).Unit
	local w = C - bottom
	local radial = w - axis * w:Dot(axis)
	radial = radial.Magnitude > 1e-4 and radial.Unit or Vector3.yAxis
	local function bend(b)
		local dir = axis * math.cos(b) + radial * math.sin(b)
		local hand = C + dir * fp.GRIP
		return dir, hand, hand + dir * fp.FORE
	end
	local function gap(b)
		local _, _, e = bend(b)
		return segDist(top, bottom, e, e + (shoulder - e).Unit * 4.4)
	end
	local b = math.rad(fp.BEND)
	if gap(b) < fp.CLEAR then
		local lo, hi = b, math.rad(80)
		for _ = 1, 12 do
			local mid = (lo + hi) / 2
			if gap(mid) < fp.CLEAR then
				lo = mid
			else
				hi = mid
			end
		end
		b = hi
	end
	return bend(b)
end

local function dropCF(k)
	return CFrame.new(M.FP.DROP * k) * CFrame.Angles(M.FP.DROP_PITCH * k, 0, 0)
end

local function setArm(m, holder, arm)
	m.Transform = (holder * m.C0):Inverse() * arm * m.C1
end

function M.poseFP(vm, r, t, tw, k)
	local fp = M.FP
	local J = vm.joints
	local hm = J["HumanoidRootPart>MainHolder"]
	local f, lay = M.progress(tw)
	local look = smooth((tw - M.LAY) / (M.AWAY - M.LAY))
	local L = armAt(fp.HL + fp.LOOK * look, fp.SL, fp.TWIST + fp.LOOK_TWIST * look)
	local strip = L * r.stripWeld.C0
	local F, Q = M.geom(r.st, f)
	local out = Vector3.new(F.X, 0, F.Z)
	out = out.Magnitude > 1e-4 and out.Unit or Vector3.xAxis
	Q = Q:Lerp(F + out * fp.PRESS, lay)
	M.poseStrip(r.st, f, Q, lay)
	local Ccam = strip * (Q * r.k)
	local dir, hand, elbow = elbowAt(L, Ccam, fp.SR)
	local rollCF = M.rollFrame(Q, M.ROLL, strip:VectorToObjectSpace(dir))
	local away = fp.OUT * smooth((tw - M.LAY) / 0.35)
	local rollCam = strip * (rollCF.Rotation + rollCF.Position * r.k) + away
	hand += away
	elbow += away
	local R = armAt(elbow, fp.SR, 0)
	local fore = armAt(hand, elbow, 0, r.foreLen / 2)
	local D = dropCF(k)
	hm.Transform = CFrame.identity
	local holder = vm.offset * hm.C0 * hm.C1:Inverse()
	setArm(J["MainHolder>Left Arm"], holder, D * L)
	setArm(J["MainHolder>Right Arm"], holder, D * R)
	r.rollWeld.C0 = R:Inverse() * rollCam
	r.foreWeld.C0 = R:Inverse() * fore
end

local function dropClip(vm, k)
	local J = vm.joints
	local hm = J["HumanoidRootPart>MainHolder"]
	local holder = vm.offset * hm.C0 * hm.Transform * hm.C1:Inverse()
	local D = dropCF(k)
	for _, key in ipairs({ "MainHolder>Left Arm", "MainHolder>Right Arm" }) do
		local m = J[key]
		local arm = holder * m.C0 * m.Transform * m.C1:Inverse()
		setArm(m, holder, D * arm)
	end
end

local function kAt(t)
	if t < M.DROP then
		return smooth(t / M.DROP)
	elseif t < M.RISE then
		return 1 - smooth((t - M.DROP) / (M.RISE - M.DROP))
	elseif t > M.AWAY then
		return smooth((t - M.AWAY) / (M.TIME - M.AWAY))
	end
	return 0
end

local function showFP(r, on, visible)
	local v = (on and visible) and 0 or 1
	r.st.part.LocalTransparencyModifier = v
	r.roll.LocalTransparencyModifier = v
	r.fore.LocalTransparencyModifier = v
	for _, part in ipairs(r.held) do
		part.LocalTransparencyModifier = (visible and not on) and 0 or 1
	end
end

M.mine = nil

local prompts = {}

function M.prompted()
	for prompt in pairs(prompts) do
		if not prompt.Parent then
			prompts[prompt] = nil
		elseif prompt.Enabled and prompt.KeyboardKeyCode == Enum.KeyCode.E then
			return true
		end
	end
	return false
end

function M.use(vm)
	local player = Players.LocalPlayer
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if M.mine and os.clock() - M.mine.t0 > M.TIME + 2 then
		M.mine = nil
	end
	if M.mine or not vm.bandage or not humanoid or humanoid.Sit or humanoid:GetState() == Enum.HumanoidStateType.Swimming
		or not M.canUse(player, character) or M.prompted() then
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
			showFP(r, false, visible)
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
	end
	local k, done
	local tw = mine.stop and math.min(t, mine.stop) or t
	if mine.stop then
		local k0 = kAt(mine.stop)
		k = k0 + (1 - k0) * smooth((t - mine.stop) / M.CANCEL)
		done = t - mine.stop >= M.CANCEL
	else
		k = kAt(t)
		done = t >= M.TIME
	end
	if done then
		M.mine = nil
		r.on = false
		showFP(r, false, visible)
		vm.busy = false
		vm.raise = 0
		return
	end
	if tw < M.DROP then
		dropClip(vm, k)
		return
	end
	r.on = true
	showFP(r, true, visible)
	M.poseFP(vm, r, t, tw, k)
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
	st.strip = M.newStrip(1.06)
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
	st.stripWeld.C0 = CFrame.new(0, -0.35, 0)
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
	local promptService = game:GetService("ProximityPromptService")
	promptService.PromptShown:Connect(function(prompt)
		prompts[prompt] = true
	end)
	promptService.PromptHidden:Connect(function(prompt)
		prompts[prompt] = nil
	end)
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
