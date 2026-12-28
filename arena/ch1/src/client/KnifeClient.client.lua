-- THE HIT: the knife in my hand (StarterPlayerScripts). Tool "Knife": hold, draw, first look, two slashes, stab. The keys are in KnifeKeys.
-- Tap = slash (right to left, then back). Hold = when the slash is over the arm goes back, letting go stabs. What it does to somebody goes through GunHit like a bullet.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")

local Control = require(RS:WaitForChild("Control"))
local Arms = require(RS:WaitForChild("Arms"))
local Take = require(RS:WaitForChild("Takedown")) -- block between two points, turns of a blade
local Keys = require(RS:WaitForChild("KnifeKeys"))
local Motion = require(RS:WaitForChild("GunMotion"))
local Guns = require(RS:WaitForChild("GunConfig"))
local GunHit = require(RS:WaitForChild("GunHit"))
local Sound = require(RS:WaitForChild("MoveSounds"))
local KnifeModel = require(RS:WaitForChild("KnifeModel"))

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local folder = workspace:WaitForChild("Enemies")
local V3, ZERO, smooth, deg = Vector3.new, Vector3.zero, Motion.smooth, Motion.deg
local GRIP, LEN = 0.13, Arms.SIZE.Y -- middle of the handle from the end of the hand
local function vec(k)
	return V3(k[1], k[2], k[3])
end

-- ===== the keys as paths =====
local I = Keys.idle
local HAND, LEFT, SHR, SHL = vec(I.hand), vec(I.left), vec(I.shoulderR), vec(I.shoulderL)
local HOLD = Take.blade(vec(I.tip), vec(I.edge))
local CLIPS = {}
local function path(list)
	local o = {}
	for i, k in ipairs(list) do
		o[i] = { k[1], V3(k[2], k[3], k[4]), k[5] }
	end
	return Motion.path(o)
end
for _, n in ipairs({ "slash1", "slash2", "stab", "draw", "look" }) do
	local k = Keys[n]
	CLIPS[n] = { name = n, length = k.length, hand = path(k.hand), turn = Take.turns(k.turn), left = path(k.left), head = path(k.head) }
end
-- when the blade is where, and in which direction (degrees beside the middle of the picture, + = right)
local CUTS = {
	slash1 = { next = 0.225, reach = 4.4, wide = 0.45, at = { { 0.108, 18 }, { 0.128, 0 }, { 0.150, -18 } }, dir = V3(-0.8, 0, -0.6), gun = Guns.Knife },
	slash2 = { next = 0.205, reach = 4.4, wide = 0.45, at = { { 0.085, -18 }, { 0.105, 0 }, { 0.128, 18 } }, dir = V3(0.8, 0, -0.6), gun = Guns.Knife },
	stab = { next = 0.30, reach = 5.0, wide = 0.40, at = { { 0.070, 0 }, { 0.085, 0 } }, dir = V3(0, 0, -1), gun = Guns.KnifeStab },
}
local PRESS, BACK = 0.22, 0.16 -- held so long = he wants to stab; so long the arm needs to go back
local AWAY, LEAD = 0.16, 0.12
local OUT = { hand = V3(0.70, -1.95, -1.05), left = V3(-0.62, -1.90, -1.30), turn = Take.blade(V3(-0.1, -0.96, -0.25), V3(-0.3, -0.2, -0.93)) } -- below the picture
local PULLED = { hand = CLIPS.stab.hand:at(0), left = CLIPS.stab.left:at(0), turn = Take.turn(CLIPS.stab.turn, 0) } -- drawn back

local S = { on = false, clip = nil, t = 0, rate = 1, slow = 0, hit = {}, cut = 0, near = 1, bob = 0, bobA = 0, crouch = 0, drawAt = -10, offAt = nil, pressed = false, pressAt = 0, queue = false, back = nil, known = false }
local life = Motion.life({ seed = 31, breathY = 0.009, breathRot = V3(0.010, 0.002, 0.006), drift = V3(0.005, 0.005, 0.005), driftRot = V3(0.010, 0.012, 0.012), lag = 0.15, lagMax = 0.045, lagPos = 0.7, strafeRoll = 0.010 })
local wall = Motion.wall({ pivot = HAND, front = V3(0.43, 0.13, -1.86), pos = V3(0.02, -0.08, 0.40), rot = deg(30, -12, 0), level = V3(0, -0.04, 0.34), workPos = V3(0, -0.1, 0.3), workRot = deg(10, 0, 0) })
local right, left = Motion.blend(5), Motion.blend(5) -- every jump between two moves melts away
local ready, jolt = Motion.num(), Motion.vec()
local model
local READY = { R = V3(0.06, 0.05, -0.05), L = V3(-0.06, 0.18, -0.18), turn = Take.blade(V3(-0.30, 0.80, -0.52), V3(-0.76, -0.52, -0.38)) } -- somebody can be grabbed: hands and tip come up

local function play(name)
	S.clip, S.t, S.cut, S.back = CLIPS[name], 0, 1, nil
	table.clear(S.hit)
	right:cut()
	left:cut()
	if CUTS[name] then
		Sound.play("knife_swish")
	end
end
local function mayStrike() -- the last one is far enough
	local c = S.clip
	if not c then
		return true
	elseif c.name == "draw" then
		return S.t > 0.30
	elseif c.name == "look" then
		return S.t > 0.35
	end
	return S.t >= CUTS[c.name].next
end
local function slash()
	local before = S.clip and S.clip.name
	play(before == "slash1" and "slash2" or "slash1")
	if before == "slash2" then
		S.t = 0.05 -- the arm is on the right side already
	end
end
local function down()
	if not S.on or not Control.free("act") then
		return
	end
	S.pressed, S.pressAt = true, os.clock()
	if S.back then
		return
	elseif mayStrike() then
		slash()
	else
		S.queue = true
	end
end
local function up()
	S.pressed = false
end
local function reset()
	S.clip, S.queue, S.pressed, S.back, S.rate, S.slow = nil, false, false, nil, 1, 0
end

-- ===== what it reaches =====
local bodies, walls = RaycastParams.new(), RaycastParams.new()
bodies.FilterType, walls.FilterType, walls.IgnoreWater = Enum.RaycastFilterType.Include, Enum.RaycastFilterType.Exclude, true
local METAL = { Metal = true, DiamondPlate = true, CorrodedMetal = true, Foil = true }
local STONE = { Concrete = true, Brick = true, Slate = true, Granite = true, Asphalt = true, Pavement = true, Cobblestone = true, Rock = true, Marble = true, Limestone = true, Sandstone = true, Basalt = true, Plaster = true }
local WOOD = { Wood = true, WoodPlanks = true }
local function reach(cut, angle, name)
	local eye = camera.CFrame
	local dir = (eye * CFrame.Angles(0, math.rad(-angle), 0)).LookVector
	bodies.FilterDescendantsInstances = { folder }
	walls.FilterDescendantsInstances = { folder, camera, player.Character }
	local from = eye.Position - dir * 0.6 -- a ball does not see what it starts in: a man right in front of me
	local hit = workspace:Spherecast(from, cut.wide, dir * (cut.reach + 0.6), bodies)
	local m = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	while m and m.Parent ~= folder do
		m = m:FindFirstAncestorOfClass("Model")
	end
	local hum = m and m:FindFirstChildOfClass("Humanoid")
	if hum and not S.hit[m] and (S.hit.n or 0) < 2 and not workspace:Raycast(eye.Position, (hit.Position - eye.Position) * 0.97, walls) then
		S.hit[m], S.hit.n = true, (S.hit.n or 0) + 1
		local root = m:FindFirstChild("HumanoidRootPart")
		local flat = V3(eye.LookVector.X, 0, eye.LookVector.Z)
		local behind = name == "stab" and root and flat.Magnitude > 0.1 and flat.Unit:Dot(root.CFrame.LookVector) > 0.5 -- into his back: that always ends him
		GunHit.send(cut.gun, m, hum, { { Instance = hit.Instance, Position = hit.Position, Normal = hit.Normal, Zone = behind and "Head" or nil } }, eye.Position, eye:VectorToWorldSpace(cut.dir).Unit)
		Sound.play("knife_body", hit.Instance)
		S.slow = name == "stab" and 0.12 or 0.095 -- the blade is stopped for a moment
		S.slowAt = os.clock()
		jolt.v += V3(name == "stab" and -1.0 or -0.5, name == "slash1" and 0.6 or name == "slash2" and -0.6 or 0, name == "slash1" and 0.7 or name == "slash2" and -0.7 or 0.4) * Motion.push(1, 4.8, 0.4)
	elseif angle == 0 and not S.hit.wall and not S.hit.n then
		local w = workspace:Raycast(eye.Position, dir * 3.6, walls)
		if w then
			S.hit.wall = true
			local kind = w.Material.Name
			local hard = METAL[kind] and 1 or STONE[kind] and 0.6
			if hard then -- it bounces off: the move runs backwards for a moment, then home
				S.bounce = os.clock() + 0.09 * hard
				jolt.v += V3(0.8, 0.4 * (name == "slash2" and -1 or 1), 0.9 * (name == "slash2" and -1 or 1)) * (hard * Motion.push(1, 4.8, 0.4))
			elseif WOOD[kind] then
				S.slow, S.slowAt = 0.10, os.clock()
			end
			Sound.play(METAL[kind] and "knife_metal" or STONE[kind] and "knife_stone" or WOOD[kind] and "knife_wood" or "cloth_struggle", nil, 0.8)
		end
	end
end

-- ===== in the hand, out of the hand =====
local function equip(on)
	if on == S.on then
		return
	end
	S.on = on
	local now = os.clock()
	if on then
		local lead = player:GetAttribute("Holding") and 0 or LEAD -- the bare hands go down first
		player:SetAttribute("Holding", true)
		player:SetAttribute("MainWord", "KNIFE")
		S.drawAt, S.offAt, S.up = math.max(now + lead, player:GetAttribute("GunHolsterUntil") or 0), nil, false
	else
		if S.up then
			S.offAt = now
			Sound.play("knife_in")
		else
			S.offAt = now - AWAY
		end
		player:SetAttribute("GunHolsterUntil", S.offAt + AWAY)
		player:SetAttribute("MainWord", nil)
		reset()
	end
end
local function gone() -- put away: the bare hands may come, if nothing else is in them
	S.offAt, S.up = nil, false
	if model then
		model:hide()
	end
	Control.lean("knife", nil)
	local c = player.Character
	if not (c and c:FindFirstChildOfClass("Tool")) then
		player:SetAttribute("Holding", nil)
	end
end

local function bobAmp(v)
	return v <= 12 and v / 12 or math.max(0.7, 1 - (v - 12) / 8 * 0.3)
end
local function stepRate(v)
	return (v <= 6 and 1.4 * v / 6 or (v <= 12 and 1.4 + (v - 6) / 12 or 1.9 + (v - 12) * 0.1)) * math.pi
end
RunService:BindToRenderStep("KnifeView", Enum.RenderPriority.Camera.Value + 3, function(dt)
	if not S.on and not S.offAt then
		return
	end
	local now = os.clock()
	local c = player.Character
	local hum, root = c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 or S.offAt and now - S.offAt >= AWAY then
		if S.offAt or not hum or hum.Health <= 0 then
			reset()
			if S.offAt then
				gone()
			elseif model then
				model:hide()
			end
		end
		return
	elseif now < S.drawAt then
		if model then
			model:hide()
		end
		return
	end
	local real = dt
	dt = math.min(dt, 0.05)
	model = model or KnifeModel.new()
	local mine = Control.free("arms")
	if not S.up then -- it comes up. The very first time he looks at it
		S.up = true
		right:reset()
		left:reset()
		life:reset()
		play(S.known and "draw" or "look")
		S.known = true
		Sound.play("knife_out")
	end
	if not mine then
		reset()
	end

	-- the clock of the move: stopped by a body, thrown back by a wall
	local rate = 1
	local held = S.slowAt and now - S.slowAt or 9
	if S.bounce then
		rate = -1
		if now > S.bounce then
			S.bounce, S.clip = nil, nil
			right:cut()
			left:cut()
		end
	elseif held < S.slow then
		rate = held < S.slow - 0.05 and 0.08 or 0.7
	end
	local clip = S.clip
	if clip then
		local before = S.t
		S.t = math.max(0, S.t + real * rate)
		local cut = CUTS[clip.name]
		if cut and rate > 0 and S.on then
			while cut.at[S.cut] and S.t >= cut.at[S.cut][1] do
				reach(cut, cut.at[S.cut][2], clip.name)
				S.cut += 1
			end
		end
		if S.t >= clip.length and before <= S.t then
			S.clip, clip = nil, nil
		end
	end
	-- a press that is kept, the stab
	if S.on and mine then
		if S.back then
			if not S.pressed and now - S.back >= BACK then
				play("stab")
			end
		elseif S.pressed and now - S.pressAt > PRESS and mayStrike() then
			S.back, S.clip, S.queue = now, nil, false
			right:cut()
			left:cut()
		elseif S.queue and mayStrike() then
			S.queue = false
			slash()
		end
		clip = S.clip
	end

	local hand, turn, other, head = HAND, HOLD, LEFT, ZERO
	if clip then
		hand, turn, other, head = clip.hand:at(S.t), Take.turn(clip.turn, S.t), clip.left:at(S.t), clip.head:at(S.t)
	elseif S.back then
		local shake = math.sin(now * 61) * 0.004
		hand, turn, other = PULLED.hand + V3(shake, -shake, 0), PULLED.turn, PULLED.left
	end
	if S.offAt then
		local u = math.clamp((now - S.offAt) / AWAY, 0, 1)
		u *= u
		hand, turn, other = hand:Lerp(OUT.hand, u), turn:Lerp(OUT.turn, u), other:Lerp(OUT.left, u)
	end
	local r = right:step(turn + hand, real)
	local l = left:step(CFrame.new(other), real).Position

	-- the body around it: breath, steps, crouch, a wall in front, somebody to grab
	local cam = camera.CFrame
	local vel = root.AssemblyLinearVelocity
	local planar = V3(vel.X, 0, vel.Z).Magnitude
	local moving = hum.FloorMaterial ~= Enum.Material.Air and planar > 1
	S.bobA += ((moving and bobAmp(planar) or 0) - S.bobA) * (1 - math.exp(-dt * 8))
	S.bob += dt * stepRate(planar)
	S.crouch += ((player:GetAttribute("Crouch") and 1 or 0) - S.crouch) * (1 - math.exp(-dt * 8))
	local bob = V3(math.sin(S.bob) * 0.0025, (math.cos(2 * S.bob) - 1) * 0.5 * 0.012, 0) * S.bobA - V3(0, 0.05 * S.crouch, 0)
	local lp, lr = life:step(dt, cam, root, hum, 1, not mine)
	local gave = wall:step(dt, cam, c, clip ~= nil and CUTS[clip.name] ~= nil, false)
	local k = Motion.spring(ready, mine and Arms.ready or 0, 2.4, 0.8, dt)
	local near = mine and Arms.near or 1
	S.near = math.min(near, S.near + (near - S.near) * (1 - math.exp(-dt * 16))) -- nearer at once (nobody sees it), back slowly: else the blade goes into his back when I run up to him
	r = Motion.around(HAND, lp + bob, lr) * gave * r
	r = r.Rotation:Lerp(r.Rotation * HOLD:Inverse() * READY.turn, k) + r.Position + READY.R * k
	l += lp * 0.8 + bob + READY.L * k
	local sr, sl = SHR + lp * 0.3 + READY.R * (0.5 * k), SHL + lp * 0.3 + READY.L * (0.5 * k)
	local R = Take.block(sr, r.Position, Vector3.xAxis, LEN)
	local L = Take.block(sl, l, Vector3.xAxis, LEN)
	Arms.rest.R, Arms.rest.L = { r.Position, r.Position + R.UpVector * LEN, 0 }, { l, l + L.UpVector * LEN, 0 }

	Motion.spring(jolt, ZERO, 4.8, 0.4, dt)
	local lean = head + jolt.p
	Control.lean("knife", lean.Magnitude > 0.003 and lean or nil)
	if not mine then
		model:hide()
		return
	end
	local n = S.near
	local function put(cf)
		return cam * (cf.Rotation + cf.Position * n)
	end
	Arms.pose("play", put(R), put(L), { scale = n })
	model:show(put(r.Rotation + R * V3(0, -LEN / 2 + GRIP, 0)), n, camera)
end)

-- ===== input, tool =====
UIS.InputBegan:Connect(function(i, typed)
	if not typed and i.UserInputType == Enum.UserInputType.MouseButton1 then
		down()
	end
end)
UIS.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 then
		up()
	end
end)
task.spawn(function()
	local hud = player:WaitForChild("PlayerGui"):WaitForChild("HitHUD", 60)
	if hud then
		hud:WaitForChild("FireDown").Event:Connect(down)
		hud:WaitForChild("FireUp").Event:Connect(up)
	end
end)
local function hookTool(tool)
	if tool:IsA("Tool") and tool.Name == "Knife" and not tool:GetAttribute("KnifeHooked") then
		tool:SetAttribute("KnifeHooked", true)
		tool.RequiresHandle = false -- it has no handle: without this Roblox never says Equipped
		tool.Equipped:Connect(function()
			equip(true)
		end)
		tool.Unequipped:Connect(function()
			equip(false)
		end)
	end
end
local function hookChar(char)
	if S.on or S.offAt then
		equip(false)
		gone()
	end
	char.ChildAdded:Connect(hookTool)
	local bag = player:WaitForChild("Backpack")
	bag.ChildAdded:Connect(hookTool)
	for _, x in ipairs({ bag, char }) do
		for _, t in ipairs(x:GetChildren()) do
			hookTool(t)
		end
	end
	if char:FindFirstChild("Knife") then
		equip(true)
	end
end
player.CharacterAdded:Connect(hookChar)
if player.Character then
	task.spawn(hookChar, player.Character)
end
