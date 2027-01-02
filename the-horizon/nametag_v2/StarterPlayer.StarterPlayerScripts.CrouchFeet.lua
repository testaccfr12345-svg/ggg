-- CrouchFeet (LocalScript - StarterPlayer.StarterPlayerScripts)
-- (2026-12-06, user: "yes fix crouch feet": the crouch idle / crouch walk clips put the feet ~0.3-0.5 studs into the
-- floor - the kneeling leg's toe edge most of all. Every crouched character on this screen (yours and everyone's):
-- the body lifted by the LESS sunk leg's depth (so the planted foot sits on the floor - lifting by the deepest
-- corner left the standing foot floating, the helm's lesson), then the other leg turned a few degrees on its hip
-- till its lowest corner is out of the floor too. All in the root's own space, from the pose this frame (no rays, no
-- physics, the HumanoidRootPart and the camera never moved). Seated (the helm has its own), swimming, dead or
-- in the air: nothing. Looks only.)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local IDS = { "107065804871620" } -- (crouch idle only - user: "the crouch walk i dont like it bring the old one")
local RANGE = 150 -- (studs from the camera)
local CAP = 0.6 -- (most lift)
local GIVE = 0.02 -- (left in the floor - no gap under a foot)
local MAX_TURN = math.rad(15) -- (most a leg is turned on its hip, each way - more looked like a different walk)
local TURN_STEP = math.rad(3)
local SMOOTH = 20
local ON_FEET = {
	[Enum.HumanoidStateType.Running] = true,
	[Enum.HumanoidStateType.RunningNoPhysics] = true,
	[Enum.HumanoidStateType.Landed] = true,
}

local states = setmetatable({}, { __mode = "k" })

local function same(a, b)
	return (a.Position - b.Position).Magnitude < 1e-3 and (a.LookVector - b.LookVector).Magnitude < 1e-3
		and (a.UpVector - b.UpVector).Magnitude < 1e-3
end
-- (a joint's pose from the animations this frame - never our own change on top of last frame's)
local function baseOf(st, motor)
	local cur = motor.Transform
	local rec = st.rec[motor]
	return (rec and same(cur, rec.out)) and rec.base or cur
end
local function set(st, motor, out, base)
	motor.Transform = out
	st.rec[motor] = { base = base, out = out }
end
local function untouched(st, motor)
	local rec = st.rec[motor]
	if rec then
		if same(motor.Transform, rec.out) then
			motor.Transform = rec.base
		end
		st.rec[motor] = nil
	end
end

local function crouchWeight(animator)
	local w = 0
	for _, t in ipairs(animator:GetPlayingAnimationTracks()) do
		local id = t.Animation and t.Animation.AnimationId or ""
		for _, c in ipairs(IDS) do
			if id:find(c, 1, true) then
				w = math.max(w, t.WeightCurrent)
			end
		end
	end
	return w
end

-- (a leg's lowest corner, in the root's space)
local function lowest(cf, half)
	local m = math.huge
	for _, x in ipairs({ -half.X, half.X }) do
		for _, z in ipairs({ -half.Z, half.Z }) do
			m = math.min(m, (cf * Vector3.new(x, -half.Y, z)).Y, (cf * Vector3.new(x, half.Y, z)).Y)
		end
	end
	return m
end

local function release(st)
	for motor in pairs(st.rec) do
		untouched(st, motor)
	end
	st.lift = 0
	st.turn = {}
end

local function step(character, dt)
	local st = states[character]
	if not st then
		st = { rec = {}, lift = 0, turn = {} }
		states[character] = st
	end
	local hum = character:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	local root = character:FindFirstChild("HumanoidRootPart")
	local torso = character:FindFirstChild("Torso")
	local rj = root and root:FindFirstChild("RootJoint")
	local lh, rh = torso and torso:FindFirstChild("Left Hip"), torso and torso:FindFirstChild("Right Hip")
	local ll, rl = character:FindFirstChild("Left Leg"), character:FindFirstChild("Right Leg")
	if not (hum and animator and rj and lh and rh and ll and rl) or hum.RigType ~= Enum.HumanoidRigType.R6 then
		release(st)
		return
	end
	local w = 0
	if hum.Health > 0 and not hum.Sit and not hum.SeatPart and ON_FEET[hum:GetState()] then
		w = crouchWeight(animator)
	end
	if w < 0.01 and st.lift < 0.002 then
		release(st)
		return
	end
	local stand = root.Size.Y / 2 + ll.Size.Y -- (the floor: this far under the root)
	local baseRJ = baseOf(st, rj)
	local torsoCF = rj.C0 * baseRJ * rj.C1:Inverse()
	local legs = {}
	for _, pair in ipairs({ { lh, ll }, { rh, rl } }) do
		local hip, leg = pair[1], pair[2]
		local base = baseOf(st, hip)
		local up = torsoCF * hip.C0
		local inv = hip.C1:Inverse()
		local half = leg.Size / 2
		table.insert(legs, {
			hip = hip, base = base, up = up, inv = inv, half = half,
			deep = -stand - lowest(up * base * inv, half),
		})
	end
	-- (the body up by the less sunk leg)
	local lift = math.clamp(math.min(legs[1].deep, legs[2].deep) - GIVE, 0, CAP) * w
	st.lift += (lift - st.lift) * math.min(1, dt * SMOOTH)
	set(st, rj, rj.C0:Inverse() * CFrame.new(0, st.lift, 0) * rj.C0 * baseRJ, baseRJ)
	-- (the other leg turned on its hip till its lowest corner is out of the floor: forward / back (Z) and out to the
	-- side (X), the smallest turn that does it - rings of TURN_STEP outwards; none does: the one that gets it highest)
	for _, L in ipairs(legs) do
		local wx, wz = 0, 0
		if L.deep - st.lift - GIVE > 0.01 then
			local floor = -stand - st.lift - GIVE
			local bx, bz, bestY, found = 0, 0, -math.huge, false
			local n = math.floor(MAX_TURN / TURN_STEP + 0.5)
			for r = 1, n do
				local bestD = math.huge
				for ix = -r, r do
					for iz = -r, r do
						if math.max(math.abs(ix), math.abs(iz)) == r then
							local x, z = ix * TURN_STEP, iz * TURN_STEP
							local y = lowest(L.up * CFrame.Angles(x, 0, z) * L.base * L.inv, L.half)
							local d = ix * ix + iz * iz
							if y >= floor then
								if d < bestD then
									bx, bz, bestD, found = x, z, d, true
								end
							elseif not found and y > bestY then
								bx, bz, bestY = x, z, y
							end
						end
					end
				end
				if found then
					break
				end
			end
			wx, wz = bx * w, bz * w
		end
		local cur = st.turn[L.hip] or Vector2.zero
		cur += (Vector2.new(wx, wz) - cur) * math.min(1, dt * SMOOTH)
		st.turn[L.hip] = cur
		if cur.Magnitude > 1e-4 then
			set(st, L.hip, CFrame.Angles(cur.X, 0, cur.Y) * L.base, L.base)
		else
			untouched(st, L.hip)
		end
	end
end

RunService.PreSimulation:Connect(function(dt)
	local camera = workspace.CurrentCamera
	local eye = camera and camera.CFrame.Position
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and eye and (root.Position - eye).Magnitude <= RANGE then
			step(character, dt)
		elseif character and states[character] then
			release(states[character])
		end
	end
end)
