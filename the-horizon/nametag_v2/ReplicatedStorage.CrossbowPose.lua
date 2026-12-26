-- CrossbowPose (ModuleScript, ReplicatedStorage) - 2026-11-29 (user: "make our grappling hook like ARK's ... first-person
-- view model and animations, the shot, boosts").
-- The first-person crossbow (ReplicatedStorage.ToolViewModels.CrossbowGrappleAnim1) is posed every frame from a few
-- numbers, like the bow (ToolViewModelClient BOW). There are no keyframes; a pack clip can't follow the hook.
-- Camera space, full size (x right, y up, -z ahead); ViewModelLook.present draws it small and close.
--   G   the right hand on the pistol grip      A   the way the rail points (at the crosshair; toward the hook)
--   cant  how far the crossbow leans over (degrees, its top to the left)
-- The left hand holds the fore-end under the riser (LH, in the crossbow's own frame).
-- ToolViewModelClient calls:
--   vm.xbow = CrossbowPose.setup(vm)                         (on equip)
--   CrossbowPose.step(vm, dt, shared.Grapple, visible, cam)  (every frame, before ViewModelLook.present)
-- GrappleClient writes shared.Grapple = { state, reel, reelRate, hookWorld, firedAt, reloadAt }.
--   state:     "loaded" | "flying" | "attached" | "returning" | "reload"
--   reel:      1 reeling in, -1 letting out, 0 neither
--   reelRate:  how fast the reel drum turns (rad/s, + pays out)
--   firedAt / reloadAt: change them to start the kick / the reload
-- Every frame this module sets shared.GrappleVMMuzzle (the cable's exit point on the first-person crossbow) while the
-- arms are shown; GrappleClient runs the cable from there.

local M = {}

M.REST = {
	G = Vector3.new(1.05, -1.3, -2.05), -- (the grip: low on the right, like ARK's first-person crossbow; far enough out
	-- that the stock's butt stays below the screen)
	SL = Vector3.new(-2.4, -2.9, -1.0), -- (the shoulders: the left arm comes in from low left)
	SR = Vector3.new(1.5, -2.05, 0.5),
	LH = Vector3.new(0, -0.2, -1.5), -- (the left hand, in the crossbow's frame: under the fore-end, behind the riser)
	cant = 6,
}
M.AIM_AT = Vector3.new(0, -0.02, -45) -- (the rail points here when idle: at the crosshair, far off)
M.RAIL_UP = 0.14 -- (the rail's height above the grip)
M.TO_HOOK = 0.55 -- (how far it turns toward the hook while hanging)
M.TO_HOOK_MAX = 28 -- (degrees at most)
M.KICK = { back = 0.22, up = 0.04, pitch = 7, time = 0.035, decay = 10 }
M.RELOAD = { time = 0.6, roll = 24, slide = 1.2, fadeIn = 0.12, cockFrom = 0.45, cockTo = 0.72 } -- (the hook fades in at
-- the front and slides back onto the rail; from cockFrom to cockTo of the way the string is drawn back to its catch)
M.SHOT = { time = 0.09, slide = 0.8, string = 0.05 } -- (the shot: the hook slides off the rail forward, fading, over `time`;
-- the string snaps forward onto the limbs' line in `string` s)
M.STRING_FWD = 0.3 -- (the cocked string's middle, behind the limbs' line - drawn back to the catch)
M.RAISE = 0.35 -- (s: up into view on equip)
M.HOOK_PREFIX = "Hook" -- (the hook's parts: HookShaft, HookHead, HookBlade*)

local function ease(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- an arm: its hand end on `hand`, lying back towards `shoulder` (as ToolViewModelClient armAt - the hand is the -Y end)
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
	local xb = {
		clock = 0,
		raise = 0,
		reelA = 0,
		reelW = 0,
		aimW = 0,
		hookParts = {},
		gun = J["Right Arm>Stock"],
		reel = J["Stock>ReelDrum"],
		hook = J["Stock>HookShaft"],
		string = J["Stock>Bowstring"],
	}
	for _, d in ipairs(vm.model:GetDescendants()) do
		if d:IsA("BasePart") and d.Name:sub(1, #M.HOOK_PREFIX) == M.HOOK_PREFIX then
			table.insert(xb.hookParts, d)
		elseif d:IsA("BasePart") and d.Name == "Bowstring" then
			xb.stringV = d
		elseif d:IsA("BasePart") and d.Name == "StringRest" then
			xb.stringRest = d
		elseif d:IsA("Attachment") and d.Name == "Muzzle" then
			xb.muzzle = d
		end
	end
	-- (a shot / reload from before this equip isn't played again)
	local g = shared.Grapple
	if type(g) == "table" then
		xb.firedAt, xb.reloadAt = g.firedAt, g.reloadAt
	end
	if not (xb.gun and J["MainHolder>Left Arm"] and J["MainHolder>Right Arm"]) then
		return nil
	end
	return xb
end

function M.step(vm, dt, g, visible, camera)
	local xb = vm.xbow
	if not xb then
		return
	end
	g = type(g) == "table" and g or {}
	local state = g.state or "loaded"
	xb.clock += dt
	xb.raise = math.min(1, xb.raise + dt / M.RAISE)
	local R = M.REST
	local G = R.G
	local A = (M.AIM_AT - (G + Vector3.new(0, M.RAIL_UP, 0))).Unit

	-- (hanging on it: the rail turns part of the way toward the hook)
	local hookCam
	if g.hookWorld and camera and (state == "attached" or state == "flying") then
		local rel = camera.CFrame:VectorToObjectSpace(g.hookWorld - camera.CFrame.Position)
		if rel.Magnitude > 0.5 then
			hookCam = rel.Unit
		end
	end
	local wantAim = (state == "attached" and hookCam) and 1 or 0
	xb.aimW += (wantAim - xb.aimW) * math.min(1, dt * 3)
	if hookCam then
		xb.hookCam = hookCam
	end
	if xb.hookCam and xb.aimW > 0.001 then
		-- (TO_HOOK of the way round, at most TO_HOOK_MAX degrees)
		local ang = math.acos(math.clamp(A:Dot(xb.hookCam), -1, 1))
		local axis = A:Cross(xb.hookCam)
		if ang > 1e-3 and axis.Magnitude > 1e-4 then
			local turn = math.min(ang * M.TO_HOOK, math.rad(M.TO_HOOK_MAX)) * ease(xb.aimW)
			A = CFrame.fromAxisAngle(axis.Unit, turn) * A
		end
	end

	-- (reeling in: pulled up and back against the cable, shaking; letting out: easing forward)
	local reel = g.reel or 0
	xb.reelW += ((reel ~= 0 and 1 or 0) - xb.reelW) * math.min(1, dt * 8)
	local pull = reel > 0 and Vector3.new(0, 0.07, 0.12) or Vector3.new(0, 0.02, -0.05)
	G = G + pull * xb.reelW
	if reel > 0 then
		local c = xb.clock
		G = G + Vector3.new(math.sin(c * 47) * 0.006, math.sin(c * 61) * 0.008, 0) * xb.reelW
	end
	xb.reelA += (g.reelRate or 0) * dt

	-- (breathing)
	G = G + Vector3.new(math.sin(xb.clock * 1.1) * 0.006, math.sin(xb.clock * 1.7) * 0.01, 0)

	-- (the shot: a hard kick back and up, dying away)
	if g.firedAt and g.firedAt ~= xb.firedAt then
		xb.firedAt, xb.kickT = g.firedAt, 0
	end
	local pitch = 0
	if xb.kickT then
		xb.kickT += dt
		local K = M.KICK
		local k = math.exp(-xb.kickT * K.decay) * math.min(1, xb.kickT / K.time)
		G = G + Vector3.new(0, K.up, K.back) * k
		pitch += math.rad(K.pitch) * k
		if xb.kickT > 1 then
			xb.kickT = nil
		end
	end

	-- (the reload: it tips over to the left, the hook slides back down the rail, the string clicks back)
	if g.reloadAt and g.reloadAt ~= xb.reloadAt then
		xb.reloadAt, xb.reloadT = g.reloadAt, 0
	end
	local roll = R.cant
	local slide = 0
	local onRail = state == "loaded" or state == "reload" -- (the reload's cooldown: on the rail once the reload has played)
	local hookA = onRail and 1 or 0 -- (how much of the hook on the rail shows)
	local stringFwd = onRail and 0 or nil -- (the cocked string: how far forward of its catch; nil = let off)
	if xb.kickT and xb.kickT < M.SHOT.time then
		local k = xb.kickT / M.SHOT.time
		slide = M.SHOT.slide * k
		hookA = 1 - k
		stringFwd = xb.kickT < M.SHOT.string and M.STRING_FWD * (xb.kickT / M.SHOT.string) or nil
	end
	if xb.reloadT then
		xb.reloadT += dt
		local RL = M.RELOAD
		local r = math.min(1, xb.reloadT / RL.time)
		local w = math.sin(math.pi * r)
		roll += RL.roll * w
		G = G + Vector3.new(-0.1, 0.07, 0.06) * w
		pitch += math.rad(9) * w
		slide = (1 - ease(r / 0.55)) * RL.slide
		hookA = math.min(1, xb.reloadT / RL.fadeIn)
		if r >= RL.cockFrom then
			stringFwd = M.STRING_FWD * (1 - ease((r - RL.cockFrom) / (RL.cockTo - RL.cockFrom)))
		else
			stringFwd = nil
		end
		if xb.reloadT >= RL.time then
			xb.reloadT = nil
		end
	end

	-- (up into view on equip)
	local up = 1 - ease(xb.raise)
	G = G + Vector3.new(0, -1.3, 0.3) * up
	pitch -= 0.6 * up

	-- the crossbow's frame
	local X = A:Cross(Vector3.yAxis)
	X = X.Magnitude > 1e-3 and X.Unit or Vector3.xAxis
	if pitch ~= 0 then
		A = CFrame.fromAxisAngle(X, pitch) * A
	end
	local U = X:Cross(A).Unit
	local rollCF = CFrame.fromAxisAngle(A, -math.rad(roll))
	X, U = rollCF * X, rollCF * U
	local grip = CFrame.fromMatrix(G, X, U, -A)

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
	local rightArm = armAt(G - U * 0.02, R.SR)
	local leftArm = armAt(grip * R.LH, R.SL)
	set("MainHolder>Left Arm", holder, leftArm)
	set("MainHolder>Right Arm", holder, rightArm)
	xb.gun.Transform = (rightArm * xb.gun.C0):Inverse() * grip
	if xb.reel then
		xb.reel.Transform = CFrame.Angles(xb.reelA, 0, 0)
	end
	if xb.hook then
		xb.hook.Transform = CFrame.new(0, 0, -slide)
	end
	if xb.string then
		xb.string.Transform = CFrame.new(0, 0, -(stringFwd or 0))
	end
	vm.raw, vm.fadeFrom = nil, nil

	-- what shows: the hook on the rail only while it's there; the cocked string or the straight one
	for _, p in ipairs(xb.hookParts) do
		p.LocalTransparencyModifier = visible and (1 - hookA) or 1
	end
	if xb.stringV then
		xb.stringV.LocalTransparencyModifier = (visible and stringFwd) and 0 or 1
	end
	if xb.stringRest then
		xb.stringRest.LocalTransparencyModifier = (visible and not stringFwd) and 0 or 1
	end
	shared.GrappleVMMuzzle = visible and xb.muzzle or nil
end

return M
