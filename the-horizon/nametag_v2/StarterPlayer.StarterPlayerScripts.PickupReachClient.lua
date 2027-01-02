local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("WorldPickup")

local PICK_TEXT = { ["Pick up"] = true, Collect = true, Harvest = true }
local ARM_3P = 1.45
local TWO_HANDED = {
	SpearStabAnim1 = true, IronSpearStabAnim1 = true, BowShotAnim2 = true, FishingRodAnim1 = true,
	CrossbowGrappleAnim1 = true, BucketHoldAnim1 = true,
}
local RIG = { HumanoidRootPart = true, MainHolder = true, FakeCamera = true, Handle1 = true, AimPoint = true }
local LEFT, RIGHT, DIP = 1, 2, 4

local reaches = {}
local held = {}
local moved = {}
local groups = setmetatable({}, { __mode = "k" })
local rng = Random.new()
local lastHand = RIGHT

local PICK_IDS = { "rbxassetid://74966137460940", "rbxassetid://137947404207191" }
local PICK_SOUND = Instance.new("Sound")
PICK_SOUND.SoundId = PICK_IDS[1]
PICK_SOUND.Volume = 0.6
PICK_SOUND.RollOffMinDistance = 8
PICK_SOUND.RollOffMaxDistance = 70
task.spawn(pcall, function()
	local other = PICK_SOUND:Clone()
	other.SoundId = PICK_IDS[2]
	game:GetService("ContentProvider"):PreloadAsync({ PICK_SOUND, other })
end)

local function pickSound(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local s = PICK_SOUND:Clone()
	s.SoundId = PICK_IDS[rng:NextInteger(1, #PICK_IDS)]
	s.PlaybackSpeed = rng:NextNumber(0.93, 1.07)
	s.Parent = root
	s:Play()
	task.delay(1, s.Destroy, s)
end

local function same(a, b)
	return (a.Position - b.Position).Magnitude < 1e-3 and (a.LookVector - b.LookVector).Magnitude < 1e-3
		and (a.UpVector - b.UpVector).Magnitude < 1e-3
end

local function rise(x)
	x = math.clamp(x, 0, 1)
	return 1 - (1 - x) ^ 4 * (1 + 4 * x)
end

local function ease(x)
	x = math.clamp(x, 0, 1)
	return x * x * x * (x * (6 * x - 15) + 10)
end

local function sample(r, t)
	local back = r.reach + r.hold
	return rise(t / r.reach) - ease((t - back) / r.back), rise((t - 0.04) / r.reach) - ease((t - back - 0.05) / r.back)
end

local function values(rec, t)
	local a, ro = sample(rec.plan, t)
	local c = rec.carry
	if c then
		local k = 1 - ease((os.clock() - rec.carryAt) / 0.12)
		if k <= 0 then
			rec.carry = nil
		else
			a, ro = a + c[1] * k, ro + c[2] * k
		end
	end
	return a, ro
end

local function plan(kind, aim, tool)
	local r = {
		kind = kind,
		arms = {},
		reach = rng:NextNumber(0.19, 0.22),
		hold = rng:NextNumber(0.06, 0.08),
		back = rng:NextNumber(0.28, 0.32),
	}
	r.length = r.reach + r.hold + r.back + 0.06
	local function arm(side, amp, x)
		local s = side == "Left" and -1 or 1
		r.arms[side] = {
			amp = amp,
			side = s,
			inward = x,
			forward = tool and rng:NextNumber(0.2, 0.22) or rng:NextNumber(0.26, 0.28),
			pitch = -rng:NextNumber(0.03, 0.06),
			twist = s * rng:NextNumber(0.25, 0.35),
		}
	end
	if kind == DIP then
		r.dip = { push = rng:NextNumber(0.1, 0.14), roll = rng:NextNumber(-0.06, 0.06) }
		arm("Left", 0.45, 0.1)
		arm("Right", 0.45, 0.1)
	else
		local s = kind == RIGHT and 1 or -1
		local x = rng:NextNumber(0.01, 0.03)
		if aim then
			x = math.clamp(0.04 * (aim - s * 0.45) * -s, 0, 0.06) + rng:NextNumber(0, 0.01)
		end
		arm(s == 1 and "Right" or "Left", 1, x)
	end
	return r
end

local function choose(character)
	local tool = character:FindFirstChildOfClass("Tool")
	local vm = tool and tool:GetAttribute("ViewModel")
	if vm and TWO_HANDED[vm] then
		return DIP
	end
	if rng:NextNumber() < 0.75 then
		lastHand = lastHand == LEFT and RIGHT or LEFT
	end
	return lastHand
end

local function start(character, kind, aim)
	local now = os.clock()
	local cur = reaches[character]
	if cur and now - cur.at < cur.plan.length then
		local r = cur.plan
		local t = now - cur.at
		local to = t
		if t > r.reach + r.hold then
			local a = sample(r, t)
			local lo, hi = 0, r.reach
			for _ = 1, 16 do
				local mid = (lo + hi) / 2
				if sample(r, mid) < a then
					lo = mid
				else
					hi = mid
				end
			end
			to = lo
		elseif t > r.reach then
			to = r.reach
		end
		if to ~= t then
			local c, d = { values(cur, t) }, { sample(r, to) }
			for i = 1, 2 do
				c[i] -= d[i]
			end
			cur.carry, cur.carryAt, cur.at = c, now, now - to
		end
		return
	end
	reaches[character] = { at = now, plan = plan(kind, aim, character:FindFirstChildOfClass("Tool") ~= nil) }
end

local function longAxis(part)
	local s = part.Size
	if s.X >= s.Y and s.X >= s.Z then
		return Vector3.xAxis, s.X / 2
	elseif s.Z >= s.Y then
		return Vector3.zAxis, s.Z / 2
	end
	return Vector3.yAxis, s.Y / 2
end

local function ends(part, view)
	local axis, half = longAxis(part)
	local a, b = part.CFrame * (axis * half), part.CFrame * (-axis * half)
	if view:PointToObjectSpace(a).Z < view:PointToObjectSpace(b).Z then
		return b, a
	end
	return a, b
end

local function groupOf(vm, arm)
	local g = groups[vm]
	if not g then
		g = {}
		groups[vm] = g
	end
	if g[arm] then
		return g[arm]
	end
	local links = {}
	for _, d in ipairs(vm:GetDescendants()) do
		if (d:IsA("JointInstance") or d:IsA("WeldConstraint")) and d.Part0 and d.Part1 then
			links[d.Part0] = links[d.Part0] or {}
			links[d.Part1] = links[d.Part1] or {}
			table.insert(links[d.Part0], d.Part1)
			table.insert(links[d.Part1], d.Part0)
		end
	end
	local list, seen, queue = {}, { [arm] = true }, { arm }
	while #queue > 0 do
		local p = table.remove(queue)
		table.insert(list, p)
		for _, q in ipairs(links[p] or {}) do
			if not seen[q] and not RIG[q.Name] and not q.Name:find(" Arm") then
				seen[q] = true
				table.insert(queue, q)
			end
		end
	end
	g[arm] = list
	return list
end

local function shift(parts, delta)
	for _, p in ipairs(parts) do
		if p.Anchored and p.Parent then
			local out = delta * p.CFrame
			moved[p] = { base = moved[p] and moved[p].base or p.CFrame, out = out }
			p.CFrame = out
		end
	end
end

local function shown(arm)
	return arm and arm:IsA("BasePart") and arm.Anchored and arm.LocalTransparencyModifier < 1 and arm.Transparency < 1
end

local function reachArm(vm, arm, view, spec, a, ro)
	local shoulder, hand = ends(arm, view)
	local rot = CFrame.fromAxisAngle(view.RightVector, spec.pitch * a)
	rot = CFrame.fromAxisAngle(rot:VectorToWorldSpace((hand - shoulder).Unit), spec.twist * ro) * rot
	local move = view:VectorToWorldSpace(Vector3.new(-spec.side * spec.inward * a, 0, -spec.forward * a))
	local delta = CFrame.new(shoulder + move) * rot * CFrame.new(-shoulder)
	local from, to = view:PointToObjectSpace(hand), view:PointToObjectSpace(delta * hand)
	if to.Z < -0.05 then
		delta = CFrame.new(view:VectorToWorldSpace(to * (from.Z / to.Z) - to)) * delta
	end
	shift(groupOf(vm, arm), delta)
end

local function bodyOf(vm)
	local parts = {}
	for _, p in ipairs(vm:GetDescendants()) do
		if p:IsA("BasePart") and not RIG[p.Name] then
			table.insert(parts, p)
		end
	end
	return parts
end

local function dip(vm, view, r, w)
	local left, right = vm:FindFirstChild("Left Arm"), vm:FindFirstChild("Right Arm")
	if not (shown(left) or shown(right)) then
		return
	end
	local parts = bodyOf(vm)
	local mid, n = Vector3.zero, 0
	for _, arm in ipairs({ left, right }) do
		if shown(arm) then
			local _, hand = ends(arm, view)
			mid, n = mid + hand, n + 1
		end
	end
	local pivot = mid / n
	local rot = CFrame.fromAxisAngle(view.LookVector, r.dip.roll * w)
	local to = pivot + (pivot - view.Position).Unit * (r.dip.push * w)
	shift(parts, CFrame.new(to) * rot * CFrame.new(-pivot))
end

local function viewPose(camera, rec, t)
	local r = rec.plan
	local a, ro = values(rec, t)
	for _, vm in ipairs(camera:GetChildren()) do
		if vm:IsA("Model") then
			local eye = vm:FindFirstChild("FakeCamera")
			local view = eye and eye:IsA("BasePart") and eye.CFrame or camera.CFrame
			if r.dip then
				dip(vm, view, r, a)
			else
				for side, spec in pairs(r.arms) do
					local arm = vm:FindFirstChild(side .. " Arm")
					if shown(arm) then
						reachArm(vm, arm, view, spec, a, ro)
					end
				end
			end
		end
	end
end

local function apply(motor, pre)
	local base = motor.Transform
	local out = pre * base
	motor.Transform = out
	held[motor] = { base = base, out = out }
end

local function lift(character, side, angle)
	local torso = character:FindFirstChild("Torso")
	local motor = torso and torso:FindFirstChild(side .. " Shoulder")
	if motor and motor:IsA("Motor6D") then
		local axis = (torso.CFrame * motor.C0):VectorToObjectSpace(torso.CFrame.RightVector)
		apply(motor, CFrame.fromAxisAngle(axis, angle))
	end
end

local function aimOf(pp)
	local camera = workspace.CurrentCamera
	local host = typeof(pp) == "Instance" and pp.Parent
	local pos = host and (host:IsA("Attachment") and host.WorldPosition or host:IsA("BasePart") and host.Position or host:IsA("Model") and host:GetPivot().Position)
	if camera and pos then
		local p = camera.CFrame:PointToObjectSpace(pos)
		if p.Z < -0.5 then
			return math.clamp(p.X / -p.Z, -1, 1)
		end
	end
	return nil
end

local function reach(pp)
	local character = player.Character
	if character then
		local kind = reaches[character] and reaches[character].plan.kind or choose(character)
		start(character, kind, aimOf(pp))
		pickSound(character)
		remote:FireServer("reach", kind)
	end
end

ProximityPromptService.PromptTriggered:Connect(function(pp, who)
	if who == player and PICK_TEXT[pp.ActionText] then
		reach(pp)
	end
end)

remote.OnClientEvent:Connect(function(who, kind)
	if typeof(who) == "Instance" and who:IsA("Player") and who ~= player and who.Character then
		start(who.Character, (kind == RIGHT or kind == DIP) and kind or LEFT)
		pickSound(who.Character)
	end
end)

local hook = Instance.new("BindableEvent")
hook.Name = "Reach"
hook.Event:Connect(reach)
hook.Parent = script

RunService:BindToRenderStep("PickupReach", Enum.RenderPriority.Camera.Value + 10, function()
	local camera = workspace.CurrentCamera
	local now = os.clock()
	for character, rec in pairs(reaches) do
		local t = now - rec.at
		if t > rec.plan.length or not character.Parent then
			reaches[character] = nil
		else
			if character == player.Character and camera then
				viewPose(camera, rec, t)
			end
			local a = values(rec, t)
			for side, spec in pairs(rec.plan.arms) do
				lift(character, side, ARM_3P * spec.amp * a)
			end
		end
	end
end)

RunService.PreAnimation:Connect(function()
	for motor, rec in pairs(held) do
		if motor.Parent and same(motor.Transform, rec.out) then
			motor.Transform = rec.base
		end
		held[motor] = nil
	end
	for part, rec in pairs(moved) do
		if part.Parent and same(part.CFrame, rec.out) then
			part.CFrame = rec.base
		end
		moved[part] = nil
	end
end)
