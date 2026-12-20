-- FishingRodPose (ModuleScript, ReplicatedStorage) - 2026-12-01 (user: "I added a fishing rod - when I shoot it at the
-- water this UI shows ... make it clean").
-- The first-person fishing rod (ReplicatedStorage.ToolViewModels.FishingRodAnim1) is posed every frame from a few
-- numbers, like the grappling hook's crossbow (CrossbowPose). No keyframes.
-- Camera space, full size (x right, y up, -z ahead); ViewModelLook.present draws it small and close.
--   H     the right hand on the rod's handle, just in front of the reel
--   elev  how far the rod points up (degrees above level)      yaw  how far it points left of straight ahead
-- The left hand is on the reel's crank, turning it while reeling.
-- ToolViewModelClient calls:
--   vm.rod = FishingRodPose.setup(vm)                          (on equip)
--   FishingRodPose.step(vm, dt, shared.Fishing, visible, cam)  (every frame, before ViewModelLook.present)
-- FishingClient writes shared.Fishing = { state, since, fishX, inside, reeling, hookHome }.
--   state: "idle" | "cast" | "wait" | "fight" | "caught" | "lost"      since: os.clock() when it began
--   fishX: the fish on the bar (0 left .. 1 right)    inside: the fish is in the bar    reeling: 0..1
--   hookHome: the hook is on the rod (the user's own line + hook show); false while it's out
-- Every frame this module sets shared.FishingVMTip / shared.FishingVMHook (the rod tip and the hook on the first-person
-- rod) while the arms show; FishingClient runs the line from there and the hook flies out from there.

local M = {}

M.REST = {
	H = Vector3.new(0.95, -1.35, -1.9),
	SL = Vector3.new(-2.2, -3.0, -0.6),
	SR = Vector3.new(1.5, -2.05, 0.5),
	elev = 24,
	yaw = -5, -- (the tip a little right of the crosshair - the bobber hangs clear of the aim)
	roll = -6,
}
M.CAST = {
	wind = 0.28, -- (s: the rod goes back over the shoulder)
	flick = 0.13, -- (s: then whips forward - the line goes at RELEASE)
	settle = 0.45,
	windElev = 78,
	windH = Vector3.new(0.05, 0.4, 0.45),
	flickElev = 4,
	flickH = Vector3.new(-0.02, -0.12, -0.3),
}
M.RELEASE = M.CAST.wind + M.CAST.flick * 0.55 -- (s after the click: the bobber leaves the tip)
M.WAIT_ELEV = 20
M.FIGHT = { elev = 46, yaw = 26, shake = 0.035, H = Vector3.new(-0.05, 0.12, 0.12) }
M.CAUGHT = { time = 0.9, elev = 68 }
M.LOST = { time = 0.7, elev = 12 }
M.STRIKE = { time = 0.16, elev = 18 } -- (the bite: the rod snaps up)
M.CRANK = 0.11 -- (the crank's turning circle)
M.RAISE = 0.35

local function ease(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- an arm: its hand end on `hand`, lying back towards `shoulder` (as CrossbowPose armAt - the hand is the -Y end)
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

function M.setup(vm)
	local J = vm.joints
	local r = {
		clock = 0,
		raise = 0,
		crankA = 0,
		elev = M.REST.elev,
		yaw = M.REST.yaw,
		H = M.REST.H,
		joint = J["Right Arm>Rod"],
		onRod = {}, -- (the user's line and hook)
	}
	for _, d in ipairs(vm.model:GetDescendants()) do
		if d:IsA("BasePart") and (d.Name == "Line" or d.Name == "Hook") then
			table.insert(r.onRod, d)
			if d.Name == "Hook" then
				r.hook = d
			end
		elseif d:IsA("Attachment") and d.Name == "Tip" then
			r.tip = d
		elseif d:IsA("Attachment") and d.Name == "Crank" then
			r.crank = d
		end
	end
	if not (r.joint and r.tip and J["MainHolder>Left Arm"] and J["MainHolder>Right Arm"]) then
		return nil
	end
	r.grip = r.joint.C1.Position -- (the hand's spot on the rod, in rod space)
	return r
end

-- where the pose wants to be now: hand, elevation, yaw
local function target(r, f, now)
	local R = M.REST
	local state = f.state or "idle"
	local t = now - (f.since or now)
	local H, elev, yaw = R.H, R.elev, R.yaw
	if state == "cast" then
		local C = M.CAST
		if t < C.wind then
			local k = ease(t / C.wind)
			H, elev = R.H + C.windH * k, R.elev + (C.windElev - R.elev) * k
		elseif t < C.wind + C.flick then
			local k = (t - C.wind) / C.flick
			k = k * k -- (accelerating: a whip)
			H = R.H + C.windH + (C.flickH - C.windH) * k
			elev = C.windElev + (C.flickElev - C.windElev) * k
		else
			local k = ease((t - C.wind - C.flick) / C.settle)
			H = R.H + C.flickH * (1 - k)
			elev = C.flickElev + (M.WAIT_ELEV - C.flickElev) * k
		end
	elseif state == "wait" then
		elev = M.WAIT_ELEV + math.sin(now * 0.9) * 1.2
	elseif state == "fight" then
		local F = M.FIGHT
		local s = ease(t / M.STRIKE.time)
		elev = M.WAIT_ELEV + (F.elev - M.WAIT_ELEV) * s
		-- (the rod follows the fish: left on the bar - the tip goes left)
		yaw = R.yaw + (0.5 - (f.fishX or 0.5)) * F.yaw * s
		H = R.H + F.H * s
	elseif state == "caught" then
		local k = t / M.CAUGHT.time
		local up = math.sin(math.pi * math.min(1, k * 1.4))
		elev = R.elev + (M.CAUGHT.elev - R.elev) * up
		H = R.H + Vector3.new(0, 0.25, 0.15) * up
	elseif state == "lost" then
		local k = t / M.LOST.time
		local down = math.sin(math.pi * math.min(1, k))
		elev = R.elev + (M.LOST.elev - R.elev) * down
	end
	return H, elev, yaw
end

function M.step(vm, dt, f, visible, camera)
	local r = vm.rod
	if not r then
		return
	end
	f = type(f) == "table" and f or {}
	local now = os.clock()
	r.clock += dt
	r.raise = math.min(1, r.raise + dt / M.RAISE)
	local R = M.REST

	local H, elev, yaw = target(r, f, now)
	-- (the cast is followed exactly - it's fast; everything else eases in)
	local follow = f.state == "cast" and 1 or math.min(1, dt * 10)
	r.H = r.H + (H - r.H) * follow
	r.elev += (elev - r.elev) * follow
	r.yaw += (yaw - r.yaw) * follow
	H, elev, yaw = r.H, r.elev, r.yaw

	-- (the fight: the rod shakes - harder while the fish is out of the bar)
	if f.state == "fight" then
		local amp = M.FIGHT.shake * (f.inside and 0.5 or 1.4)
		local c = r.clock
		H = H + Vector3.new(math.sin(c * 41) * amp, math.sin(c * 53) * amp, 0)
		elev += math.sin(c * 29) * (f.inside and 0.6 or 1.8)
	end
	-- (breathing)
	H = H + Vector3.new(math.sin(r.clock * 1.1) * 0.006, math.sin(r.clock * 1.7) * 0.01, 0)
	-- (up into view on equip)
	local up = 1 - ease(r.raise)
	H = H + Vector3.new(0, -1.3, 0.3) * up
	elev -= 25 * up

	-- the rod's frame: Z toward the tip, the reel underneath (-Y), leaning over by `roll`
	local e, y = math.rad(elev), math.rad(yaw)
	local Z = Vector3.new(-math.sin(y) * math.cos(e), math.sin(e), -math.cos(y) * math.cos(e))
	local X = Vector3.yAxis:Cross(Z) -- (the rod's X is to the left: Y up, Z ahead)
	X = X.Magnitude > 1e-3 and X.Unit or -Vector3.xAxis
	local Y = Z:Cross(X).Unit
	local rollCF = CFrame.fromAxisAngle(Z, math.rad(R.roll))
	X, Y = rollCF * X, rollCF * Y
	local grip = CFrame.fromMatrix(H, X, Y, Z) -- (the hand's spot on the rod)
	local rodCF = grip * CFrame.new(-r.grip)

	-- the crank: the left hand on it, turning while reeling
	local reeling = f.reeling or 0
	r.crankA += dt * reeling * 14
	local L = rodCF * (r.crank and r.crank.Position or Vector3.new(-0.2, -0.3, -1.44))
	if reeling > 0.01 or r.crankA ~= 0 then
		L = L + (Y * math.cos(r.crankA) + Z * math.sin(r.crankA)) * M.CRANK
	end

	-- the joints
	local J = vm.joints
	local hm = J["HumanoidRootPart>MainHolder"]
	hm.Transform = CFrame.identity
	local holder = vm.offset * hm.C0 * hm.C1:Inverse()
	local function set(key, parent, child)
		local m = J[key]
		if m then
			m.Transform = (parent * m.C0):Inverse() * child * m.C1
		end
	end
	local rightArm = armAt(H - Y * 0.05, R.SR)
	local leftArm = armAt(L, R.SL)
	set("MainHolder>Left Arm", holder, leftArm)
	set("MainHolder>Right Arm", holder, rightArm)
	r.joint.Transform = (rightArm * r.joint.C0):Inverse() * grip
	vm.raw, vm.fadeFrom = nil, nil
	shared.FishingVMTip = visible and r.tip or nil
	shared.FishingVMHook = visible and r.hook or nil
	-- (the user's line + hook on the rod: shown while the hook is home; out in the water, FishingClient draws it)
	local home = f.hookHome ~= false
	for _, p in ipairs(r.onRod) do
		p.LocalTransparencyModifier = (visible and home) and 0 or 1
	end
end

return M
