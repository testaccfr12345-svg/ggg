local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local M = {}

M.TIME = 1.7
M.AT = 1.2
M.IN = 0.35
M.OUT = 1.3
M.CANCEL = 0.2
M.FOODS = {
	berries = { hunger = 6, thirst = 4 },
	carrot = { hunger = 10, thirst = 2 },
	potato = { hunger = 8 },
	bread = { hunger = 30 },
	jerky = { hunger = 25 },
	cooked_meat = { hunger = 40 },
	cooked_fish = { hunger = 28 },
	cooked_clownfish = { hunger = 28 },
	cooked_blue_tang = { hunger = 28 },
	cooked_damsel = { hunger = 28 },
	cooked_sergeant_major = { hunger = 28 },
	raw_meat = { hunger = 12, health = -10 },
	raw_fish = { hunger = 9, health = -6 },
	raw_clownfish = { hunger = 9, health = -6 },
	raw_blue_tang = { hunger = 9, health = -6 },
	raw_damsel = { hunger = 9, health = -6 },
	raw_sergeant_major = { hunger = 9, health = -6 },
	spoiled_food = { hunger = 6, thirst = -8, health = -15 },
	spoiled_jerky = { hunger = 6, health = -12 },
	soup = { hunger = 30, thirst = 25, drink = true, leaves = "cup_empty" },
	cup_clean = { thirst = 35, drink = true, leaves = "cup_empty" },
	cup_sea = { thirst = -15, drink = true, leaves = "cup_empty" },
	cup_empty = { fill = true },
}
M.FILL = {
	TIME = 1,
	AT = 0.5,
	IN = 0.3,
	OUT = 0.75,
	HOLD = true,
	REACH = 10,
	FROM = "cup_empty",
	TO = "cup_sea",
	DIP = Vector3.new(-0.25, -1.1, -0.5),
	TILT = -45,
	TP = Vector3.new(0.9, -1.3, -1.3),
}
M.FP = {
	MOUTH = Vector3.new(0.04, -0.48, -1.9),
	BITE = Vector3.new(-0.02, -0.06, 0.3),
	BACK = 0.3,
	TILT = 55,
}
M.TP = {
	MOUTH = Vector3.new(0.25, 1, -0.9),
	BITE = Vector3.new(0, 0.12, 0.12),
	NOD = 8,
}

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

function M.weight(t, a)
	a = a or M
	return math.min(smooth(t / a.IN), 1 - smooth((t - a.OUT) / (a.TIME - a.OUT)))
end

function M.bite(t, drink)
	if drink then
		return smooth((t - M.IN) / 0.4) * (1 - smooth((t - M.OUT + 0.15) / 0.3))
	end
	local u = (t - M.IN) / (M.OUT - M.IN)
	if u <= 0 or u >= 1 then
		return 0
	end
	return 0.5 - 0.5 * math.cos(u * 6 * math.pi)
end

function M.canUse(player, character, id)
	local food = M.FOODS[id]
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not food or not humanoid or humanoid.Health <= 0 or player:GetAttribute("Sleeping")
		or humanoid:GetState() == Enum.HumanoidStateType.Swimming then
		return false
	end
	local hunger, thirst = food.hunger or 0, food.thirst or 0
	if hunger <= 0 and thirst <= 0 then
		return true
	end
	return (hunger > 0 and (tonumber(player:GetAttribute("Hunger")) or 100) < 100)
		or (thirst > 0 and (tonumber(player:GetAttribute("Thirst")) or 100) < 100)
end

local function armAt(hand, shoulder)
	local up = (hand - shoulder).Unit
	local right = up:Cross(Vector3.zAxis)
	if right.Magnitude < 0.1 then
		right = up:Cross(Vector3.xAxis)
	end
	right = right.Unit
	local rot = CFrame.fromMatrix(Vector3.zero, right, up, right:Cross(up)) * CFrame.Angles(0, 0, math.pi)
	return rot + (hand - rot * Vector3.new(0, -2.2, 0))
end

function M.setupFP(vm)
	local J = vm.joints
	local arm = vm.model:FindFirstChild("Right Arm")
	local item = vm.heldId and vm.model:FindFirstChild(vm.heldId)
	local grip = item and item.PrimaryPart
	if not (arm and grip and vm.rig and J["MainHolder>Right Arm"] and J["HumanoidRootPart>MainHolder"]) then
		return nil
	end
	local weld
	for _, d in ipairs(grip:GetChildren()) do
		if d:IsA("Weld") and d.Part0 == arm and d.Part1 == grip then
			weld = d
		end
	end
	if not weld then
		return nil
	end
	local parts = {}
	for _, d in ipairs(item:GetDescendants()) do
		if d:IsA("BasePart") and vm.shown[d] ~= nil then
			table.insert(parts, d)
		end
	end
	return { weld = weld, at = weld.C0, parts = parts, food = M.FOODS[vm.heldId] }
end

local waterParams = RaycastParams.new()
waterParams.FilterType = Enum.RaycastFilterType.Exclude
waterParams.IgnoreWater = false

function M.waterAt(character)
	local head = character and character:FindFirstChild("Head")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local camera = workspace.CurrentCamera
	if not (head and root and camera) then
		return nil
	end
	waterParams.FilterDescendantsInstances = { character, camera }
	local hit = workspace:Raycast(camera.CFrame.Position, camera.CFrame.LookVector * 60, waterParams)
	if hit and hit.Material == Enum.Material.Water and (hit.Position - head.Position).Magnitude <= M.FILL.REACH then
		return hit.Position
	end
	local down = workspace:Raycast(root.Position, Vector3.new(0, -6, 0), waterParams)
	if down and down.Material == Enum.Material.Water then
		return down.Position
	end
	return nil
end

M.mine = nil

function M.use(vm)
	local player = Players.LocalPlayer
	local character = player.Character
	if M.mine and os.clock() - M.mine.t0 > M.TIME + 2 then
		M.mine = nil
	end
	local food = M.FOODS[vm.heldId]
	local point = food and food.fill and M.waterAt(character)
	if M.mine or not vm.eat or vm.busy or not M.canUse(player, character, vm.heldId) or (food.fill and not point) then
		return
	end
	M.mine = { t0 = os.clock(), vm = vm, a = food.fill and M.FILL or M }
	vm.busy = true
	local inventory = ReplicatedStorage:FindFirstChild("Inventory")
	local remote = inventory and inventory:FindFirstChild("Remote")
	if remote and food.fill then
		remote:FireServer("fill", point)
		local sounds = require(ReplicatedStorage:WaitForChild("WorldSound"))
		sounds.play(point, sounds.IDS.scoop, 0.4, 1.3, 40)
	elseif remote then
		remote:FireServer("eat")
	end
end

function M.stepFP(vm, dt, visible)
	local r = vm.eat
	local mine = M.mine
	if not mine or mine.vm ~= vm then
		return
	end
	local player = Players.LocalPlayer
	local character = player.Character
	local a = mine.a
	local t = os.clock() - mine.t0
	local stamp = character and character:GetAttribute("Eating")
	if stamp then
		mine.seen = true
	end
	local kept = a.HOLD and t >= a.TIME and character ~= nil and character:GetAttribute("HeldItem") == vm.heldId
	if not mine.stop and ((not stamp and not a.HOLD and (mine.seen or t > 1)) or kept or player:GetAttribute("Sleeping")) then
		mine.stop = t
		mine.w0 = mine.w or 0
	end
	local w, done
	local tw = mine.stop and math.min(t, mine.stop) or t
	if mine.stop then
		w = mine.w0 * (1 - smooth((t - mine.stop) / M.CANCEL))
		done = t - mine.stop >= M.CANCEL
	else
		w = a.HOLD and smooth(t / a.IN) or M.weight(t, a)
		done = t >= a.TIME
	end
	mine.w = w
	if not mine.stop and mine.a ~= M.FILL and character then
		local kind = r.food.drink and "gulp" or "bite"
		mine.cue = mine.cue or 1
		while M.CUES[kind][mine.cue] and t >= M.CUES[kind][mine.cue] do
			M.mouthSound(character, kind)
			mine.cue += 1
		end
	end
	if done then
		M.mine = nil
		r.weld.C0 = r.at
		vm.busy = false
		M.swapAt = not a.HOLD and os.clock() or nil
		return
	end
	if mine.seen and character and character:GetAttribute("HeldItem") == nil then
		for _, part in ipairs(r.parts) do
			part.LocalTransparencyModifier = 1
		end
	end
	local J = vm.joints
	local hm, m = J["HumanoidRootPart>MainHolder"], J["MainHolder>Right Arm"]
	local holder = vm.offset * hm.C0 * hm.Transform * hm.C1:Inverse()
	local clip = holder * m.C0 * m.Transform * m.C1:Inverse()
	local bite = r.food.fill and 0 or M.bite(tw, r.food.drink)
	local move = r.food.fill and M.FILL.DIP or M.FP.MOUTH + M.FP.BITE * bite - clip * r.at.Position
	local tipAt, backAt = clip * Vector3.new(0, -2.2, 0), clip * Vector3.new(0, 2.2, 0)
	local twist = armAt(tipAt, backAt):ToObjectSpace(clip)
	local arm = armAt(tipAt + move * w, backAt + move * (M.FP.BACK * w)) * twist
	m.Transform = (holder * m.C0):Inverse() * arm * m.C1
	local tilt = r.food.fill and math.rad(M.FILL.TILT) * w or r.food.drink and math.rad(M.FP.TILT) * bite * w or 0
	if tilt ~= 0 then
		local at = arm * r.at
		r.weld.C0 = arm:Inverse() * (CFrame.new(at.Position) * CFrame.Angles(tilt, 0, 0) * CFrame.new(-at.Position) * at)
	else
		r.weld.C0 = r.at
	end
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
	return C0:Inverse() * armRel * C1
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

M.SOUNDS = {
	bite = { "rbxassetid://140335522853536", "rbxassetid://103040662475228" },
	gulp = { "rbxassetid://85342906703894", "rbxassetid://116857558218950" },
}
M.CUES = {
	bite = { M.IN + (M.OUT - M.IN) / 6, M.IN + (M.OUT - M.IN) / 2, M.IN + (M.OUT - M.IN) * 5 / 6 },
	gulp = { 0.72, 0.98 },
}

local soundRng = Random.new()
task.spawn(function()
	local list = {}
	for _, ids in pairs(M.SOUNDS) do
		for _, id in ipairs(ids) do
			local s = Instance.new("Sound")
			s.SoundId = id
			table.insert(list, s)
		end
	end
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(list)
	end)
end)

local function mouthSound(character, kind)
	local head = character:FindFirstChild("Head")
	local ids = M.SOUNDS[kind]
	if not (head and ids) then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = ids[soundRng:NextInteger(1, #ids)]
	s.Volume = kind == "gulp" and 0.55 or 0.6
	s.PlaybackSpeed = soundRng:NextNumber(0.94, 1.06)
	s.RollOffMinDistance = 6
	s.RollOffMaxDistance = 45
	s.Parent = head
	s:Play()
	task.delay(1, s.Destroy, s)
end
M.mouthSound = mouthSound

local live = {}

local function step3P(player, character, dt)
	local st = live[character]
	local stamp = character:GetAttribute("Eating")
	local torso = character:FindFirstChild("Torso")
	local hum = character:FindFirstChildOfClass("Humanoid")
	local ra = character:FindFirstChild("Right Arm")
	local rs = torso and torso:FindFirstChild("Right Shoulder")
	local neck = torso and torso:FindFirstChild("Neck")
	if not (torso and hum and ra and rs) then
		live[character] = nil
		return
	end
	local t = stamp and workspace:GetServerTimeNow() - stamp
	local a = st and st.fill and M.FILL or M
	local on = t ~= nil and t < a.TIME and hum.Health > 0 and not player:GetAttribute("Sleeping")
	if not st then
		if not on then
			return
		end
		local food = M.FOODS[character:GetAttribute("HeldItem")]
		st = { wrote = {}, base = {}, w = 0, drink = food ~= nil and food.drink == true, fill = food ~= nil and food.fill == true, cue = 1 }
		st.kind = not st.fill and (st.drink and "gulp" or "bite") or nil
		a = st.fill and M.FILL or M
		on = t < a.TIME
		live[character] = st
	end
	if on then
		st.t = math.max(t, 0)
		st.w = M.weight(st.t, a)
		local cues = st.kind and M.CUES[st.kind]
		while cues and cues[st.cue] and st.t >= cues[st.cue] do
			if st.t - cues[st.cue] < 0.2 and player ~= Players.LocalPlayer then
				mouthSound(character, st.kind)
			end
			st.cue += 1
		end
	else
		st.w = math.max(0, st.w - dt / M.CANCEL)
	end
	if st.w <= 0 and not on then
		live[character] = nil
		return
	end
	local w = on and st.w or smooth(st.w)
	local bite = st.fill and 1 or M.bite(st.t or 0, st.drink)
	local rT = armTransform(rs, ra, "RightGripAttachment", st.fill and M.FILL.TP or M.TP.MOUTH + M.TP.BITE * bite)
	write(st, rs, base(st, rs):Lerp(rT, w))
	if neck then
		local nod = st.drink and -M.TP.NOD * bite or M.TP.NOD * (0.6 + 0.4 * bite)
		write(st, neck, base(st, neck) * CFrame.Angles(math.rad(nod) * w, 0, 0))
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
			if character and (live[character] or character:GetAttribute("Eating")) then
				step3P(player, character, dt)
			end
		end
		for character in pairs(live) do
			if not character.Parent then
				live[character] = nil
			end
		end
	end)
end

return M
