-- PaddleRaftClient (StarterPlayer.StarterPlayerScripts, LocalScript) - paddling the small log raft (PaddleRaftServer),
-- 2026-12-06. User: "make good animation and use the crouch for it as sitting".
-- Whoever sits on a log raft (seat "PaddleSeat") - you or anyone else on this screen:
--   * crouches on the logs (your crouch idle, played here for you at Action priority - it replicates), the body set up /
--     down so the lowest knee / foot rests on the logs
--   * holds the paddle in both hands (the server's PaddleGrip joint, torso -> paddle; moved here every frame): across the
--     knees when not paddling; paddling, each stroke (PaddleRaftServer's StrokeT / StrokeSide / StrokeDir, the same timing)
--     swings the blade forward over the water to the side, dips it in, pulls it back along the raft's side (the body
--     unwinding with it), lifts it out behind the hip; the blade's face square to the pull in the water, flat in the air.
--     Changing sides, the blade goes up over the front and the hands slide along the shaft (top hand <-> lower hand)
--   * both arms reach for their spots on the shaft (R6 arms aimed from the shoulder)
-- Yours only: the camera stays on you, tools are put away and the hotbar hidden while paddling (both hands are on the paddle).
-- Riding in the back (seat "RaftPassengerSeat"): crouched on the logs the same way, no paddle, tools kept.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
-- (2026-12-06) your hands' spots on the shaft go to HelmFeel, which puts the first-person arms on them (paddlePose)
local Feel = require(game:GetService("ReplicatedStorage"):WaitForChild("HelmFeel"))

local STROKE = 1.15 -- (s, PaddleRaftServer's)
local SWING, REST = STROKE * 0.18, STROKE * 0.82 -- (s: the swing to the catch when it doesn't change sides, then the rest)
local CROUCH_IDLE = "rbxassetid://107065804871620" -- (LocalScript's crouchIdleAnimation)
local RANGE = 150
local HAND = Vector3.new(0, -0.9, 0) -- (an R6 arm's palm, in the arm's own space)
local TOP, LOW = 0.2, 2.0 -- (the two hands' places down the shaft from the handle end, studs)
-- the paddle mesh (as in PaddleRaftServer): handle end and blade tip in its own space, the blade flat in X-Z
local P_HANDLE, P_TIP = Vector3.new(2.5, 0, -2.3), Vector3.new(-2.4, 0, 2.2)
local P_AXIS = (P_TIP - P_HANDLE).Unit
local P_BASIS = CFrame.fromMatrix(Vector3.zero, P_AXIS, Vector3.yAxis, P_AXIS:Cross(Vector3.yAxis))
local function paddleAt(at, along, axis, face)
	local n = face - axis * face:Dot(axis)
	n = n.Magnitude > 1e-3 and n.Unit or (math.abs(axis.Y) < 0.9 and Vector3.yAxis or Vector3.xAxis)
	local r = CFrame.fromMatrix(Vector3.zero, axis, n, axis:Cross(n)) * P_BASIS:Inverse()
	return CFrame.new(at) * r * CFrame.new(-(P_HANDLE + P_AXIS * along))
end
local function arc(from, to)
	local axis = from:Cross(to)
	if axis.Magnitude < 1e-5 then
		return CFrame.identity
	end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(from:Dot(to), -1, 1)))
end
local function same(a, b)
	return a and b and (a.Position - b.Position).Magnitude < 1e-4 and a.LookVector:Dot(b.LookVector) > 0.99999
		and a.UpVector:Dot(b.UpVector) > 0.99999
end
local function lowCorner(cf, h)
	-- (a block's lowest corner: cf = its CFrame, h = half its size)
	local best
	for i = 0, 7 do
		local c = cf * Vector3.new(i % 2 == 0 and -h.X or h.X, i % 4 < 2 and -h.Y or h.Y, i < 4 and -h.Z or h.Z)
		if not best or c.Y < best.Y then
			best = c
		end
	end
	return best
end
local function ease(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function lerpPose(a, b, k)
	return { T = a.T:Lerp(b.T, k), B = a.B:Lerp(b.B, k), F = a.F:Lerp(b.F, k) }
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local recs = {} -- (per character: its pose, the hands' places on the shaft, the joints' last values)
local mine = { track = nil, animator = nil, paddling = false }

-- the stroke's poses: T = the top hand's spot, B = the blade's middle, F = the blade's face (all in the root part's space)
-- s: the side (+1 right), dir: +1 forward / -1 back, w: the water's height, ty: the torso's height
local function strokePoses(s, dir, w, ty)
	local zC, zE = -2.8, 1.3 -- (blade in at the front, out at the hip)
	if dir < 0 then
		zC, zE = 1.4, -2.6 -- (back stroke: in behind, pushed forward)
	end
	local Z = Vector3.zAxis
	return {
		-- (the top hand stays in front of the chest, on its own side of it - user video 13_39_39: reaching it across the
		-- chest / over the face made that arm look pulled off the body)
		above = { T = Vector3.new(s * 0.3, ty + 0.55, -1.4), B = Vector3.new(s * 4.4, w + 0.9, zC - 0.3 * dir), F = Vector3.yAxis },
		catch = { T = Vector3.new(s * 0.35, ty + 0.3, -1.4), B = Vector3.new(s * 4.4, w - 0.45, zC), F = Z },
		pulled = { T = Vector3.new(s * 0.4, ty + 0.25, -0.9), B = Vector3.new(s * 4.4, w - 0.45, zE), F = Z },
		out = { T = Vector3.new(s * 0.35, ty + 0.5, -0.9), B = Vector3.new(s * 3.9, w + 1.0, zE + 0.6 * dir), F = Vector3.yAxis },
	}
end
local function restPose(ty, side)
	-- across the knees: shaft level across the body, blade out over the logs on the side it was last paddling (user
	-- video 14_08_27: always resting it out to the right swung it round behind the body after strokes on the left)
	return { T = Vector3.new(-1.6 * side, ty - 0.95, -1.25), B = Vector3.new(3.9 * side, ty - 0.95, -1.25), F = Vector3.yAxis }
end

-- changing sides: from pose a (blade on one side) to pose b (the other), k 0..1 - the shaft turned round the front
-- (its heading through straight ahead), dipped only a little so the blade passes low over the logs, the hands drawn in
-- to the chest on the way
local function sweepPose(a, b, k, ty)
	local function heading(p)
		local d = p.B - p.T
		return math.atan2(d.X, -d.Z), math.atan2(d.Y, math.sqrt(d.X * d.X + d.Z * d.Z))
	end
	local ya, pa = heading(a)
	local yb, pb = heading(b)
	local bump = math.sin(math.pi * k)
	local yaw = ya + (yb - ya) * k
	local pitch = (pa + (pb - pa) * k) * (1 - bump) + math.rad(-8) * bump
	local mid = Vector3.new(0, ty + 0.35, -0.85)
	local T = a.T:Lerp(mid, k):Lerp(mid:Lerp(b.T, k), k)
	local d = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), -math.cos(yaw) * math.cos(pitch))
	return { T = T, B = T + d * 5, F = Vector3.yAxis }
end

local function aimArm(joint, torsoCf, target)
	-- (the arm turned at the shoulder so its palm points at target - torsoCf and target in the same space)
	local c0, c1 = joint.C0, joint.C1
	local pivot = c0.Position
	local restHand = (c0 * c1:Inverse()) * HAND
	local want = torsoCf:PointToObjectSpace(target)
	local rot = arc((restHand - pivot).Unit, (want - pivot).Unit)
	local r0 = c0 - c0.Position
	joint.Transform = r0:Inverse() * rot * r0
	local hand = pivot + rot:VectorToWorldSpace(restHand - pivot)
	return torsoCf * hand
end

local function animate(char, hum, seat, dt, now)
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local torso = char:FindFirstChild("Torso")
	local rj = hrp and hrp:FindFirstChild("RootJoint")
	local rs = torso and torso:FindFirstChild("Right Shoulder")
	local ls = torso and torso:FindFirstChild("Left Shoulder")
	local grip = torso and torso:FindFirstChild("PaddleGrip")
	local riding = seat.Name ~= "PaddleSeat" -- (the one in the back: only crouched on the logs, no paddle)
	if not (rj and rs and ls and (riding or grip and grip.Part1)) then
		return
	end
	local raft = seat.Parent
	local rec = recs[char]
	if not rec then
		rec = { w = 0, lift = 0, top = { L = TOP, R = LOW }, strokeT = nil }
		recs[char] = rec
	end
	local hcf = hrp.CFrame
	-- the stroke now
	local T0 = raft:GetAttribute("StrokeT") or 0
	local s = raft:GetAttribute("StrokeSide") or 1
	local dir = raft:GetAttribute("StrokeDir") or 1
	-- (u: 0 .. 0.18 the swing to the catch - StrokeSwing seconds, longer when it changes sides - then 0.18 .. 1 the dip,
	-- pull and lift out, REST seconds)
	local swing = raft:GetAttribute("StrokeSwing") or SWING
	local el = now - T0
	local u = el < swing and el / swing * 0.18 or 0.18 + (el - swing) / REST * 0.82
	if T0 ~= rec.strokeT then
		rec.strokeT = T0
		rec.from = rec.pose -- (where the paddle was: the swing forward starts there)
		rec.fromSide = rec.side
		rec.side = s
	end
	local active = not riding and u >= 0 and u < 1.25
	rec.w += ((active and 1 or 0) - rec.w) * math.min(1, dt * (active and 8 or 3))
	local w = rec.w
	-- the body: crouched (the animation's root joint) + set up / down to the logs + turned / leaning with the stroke
	if not same(rj.Transform, rec.rjOut) then
		rec.rjBase = rj.Transform
	end
	local base = rec.rjBase or rj.Transform
	local tw, ln = 0, 0
	if active then
		local k = u < 0.3 and ease(u / 0.3) or (u < 0.75 and 1 - ease((u - 0.3) / 0.45) * 1.3 or -0.3 + ease((u - 0.75) / 0.25) * 0.3)
		tw = math.rad(16) * s * k * w
		ln = math.rad(10) * math.max(k, -0.3) * w
	end
	-- (eased, so a stroke cut short for the other side - A / D - doesn't snap the body round)
	rec.tw = (rec.tw or 0) + (tw - (rec.tw or 0)) * math.min(1, dt * 15)
	rec.ln = (rec.ln or 0) + (ln - (rec.ln or 0)) * math.min(1, dt * 15)
	tw, ln = rec.tw, rec.ln
	-- (leaning out over the paddling side: weight shifted that way, that shoulder lower - so the blade reaches the water)
	rec.lean = (rec.lean or 0) + ((active and s * w or 0) - (rec.lean or 0)) * math.min(1, dt * 5)
	local turn = CFrame.new(rec.lean * 0.5, 0, 0) * CFrame.Angles(0, tw, 0) * CFrame.Angles(-ln, 0, 0)
		* CFrame.Angles(0, 0, -rec.lean * math.rad(12))
	local c0, c1 = rj.C0, rj.C1
	-- (set down onto the logs by the leg with the least way to go - it rests on the log under it, nothing hangs in the
	-- air - and the other, deeper leg turned a little on its hip to come out of its log. User video 13_39_39: going by
	-- the lowest corner of either leg left the kneeling leg and the body floating over the logs)
	local torso0 = c0 * (c0:Inverse() * turn * c0 * base) * c1:Inverse()
	-- (the rays find the logs only: not the paddle, the seats or anyone on the raft)
	local skip = { char, raft:FindFirstChild("paddle") or seat }
	for _, name in ipairs({ "PaddleSeat", "RaftPassengerSeat" }) do
		local st = raft:FindFirstChild(name)
		if st then
			table.insert(skip, st)
			if st.Occupant and st.Occupant.Parent then
				table.insert(skip, st.Occupant.Parent)
			end
		end
	end
	if grip and grip.Part1 then
		table.insert(skip, grip.Part1)
	end
	rayParams.FilterDescendantsInstances = skip
	rec.hipBase, rec.hipOut, rec.hipTurn = rec.hipBase or {}, rec.hipOut or {}, rec.hipTurn or {}
	local legs = {}
	for _, name in ipairs({ "Left Hip", "Right Hip" }) do
		local hip = torso:FindFirstChild(name)
		if hip and hip.Part1 then
			if not same(hip.Transform, rec.hipOut[hip]) then
				rec.hipBase[hip] = hip.Transform
			end
			local L = { hip = hip, base = rec.hipBase[hip], up = torso0 * hip.C0, inv = hip.C1:Inverse(), h = hip.Part1.Size * 0.5 }
			local lowP = lowCorner(L.up * L.base * L.inv, L.h)
			local hit = workspace:Raycast(hcf * (lowP + Vector3.new(0, 3, 0)), hcf.UpVector * -8, rayParams)
			if hit then
				L.floor = hcf:PointToObjectSpace(hit.Position).Y
				L.need = L.floor - lowP.Y
				table.insert(legs, L)
			end
		end
	end
	if #legs > 0 then
		local want = math.huge
		for _, L in ipairs(legs) do
			want = math.min(want, L.need)
		end
		rec.lift += (math.clamp(want + 0.03, -3, 2) - rec.lift) * math.min(1, dt * 10)
	end
	for _, L in ipairs(legs) do
		local goal = Vector2.zero
		local floor = L.floor - rec.lift -- (its log, before the lift)
		if L.need - rec.lift > 0.05 then
			local bestY, found = -math.huge, false
			for r = 1, 5 do
				local bestD = math.huge
				for ix = -r, r do
					for iz = -r, r do
						if math.max(math.abs(ix), math.abs(iz)) == r then
							local a = Vector2.new(ix, iz) * math.rad(4)
							local y = lowCorner(L.up * CFrame.Angles(a.X, 0, a.Y) * L.base * L.inv, L.h).Y
							if y >= floor - 0.05 then
								if ix * ix + iz * iz < bestD then
									goal, bestD, found = a, ix * ix + iz * iz, true
								end
							elseif not found and y > bestY then
								goal, bestY = a, y
							end
						end
					end
				end
				if found then
					break
				end
			end
		end
		local cur = rec.hipTurn[L.hip] or Vector2.zero
		cur += (goal - cur) * math.min(1, dt * 10)
		rec.hipTurn[L.hip] = cur
		local out = CFrame.Angles(cur.X, 0, cur.Y) * L.base
		L.hip.Transform = out
		rec.hipOut[L.hip] = out
	end
	local rjT = c0:Inverse() * CFrame.new(0, rec.lift, 0) * turn * c0 * base
	rj.Transform = rjT
	rec.rjOut = rjT
	if riding then
		return
	end
	local torsoCf = c0 * rjT * c1:Inverse() -- (in the root part's space)
	local ty = torsoCf.Y
	local water = (raft:GetAttribute("WaterY") or (hcf.Position.Y - 2.5)) - hcf.Position.Y
	-- the paddle's pose
	if not active then
		rec.restSide = rec.side or rec.restSide or 1
	end
	local rest = restPose(ty, rec.restSide or 1)
	local pose = rest
	rec.sweep, rec.slide = 0, nil
	if active then
		local P = strokePoses(s, dir, water, ty)
		local uu = math.min(u, 1)
		if uu < 0.18 then
			-- swing from where it was to above the catch
			local from = rec.from or rest
			local k = ease(uu / 0.18)
			if from.B.X * s < 0 then
				-- changing sides: carried round the front, low over the logs, turned flat about the hands - never over the
				-- head or through the body, never spun (user video 13_47_42)
				pose = sweepPose(from, P.above, k, ty)
				rec.sweep, rec.slide = math.sin(math.pi * k), k
			else
				local ctrl = lerpPose(from, P.above, 0.5)
				ctrl = { T = ctrl.T, B = ctrl.B + Vector3.new(0, 0.9, -0.6), F = ctrl.F }
				pose = lerpPose(lerpPose(from, ctrl, k), lerpPose(ctrl, P.above, k), k)
			end
		elseif uu < 0.3 then
			pose = lerpPose(P.above, P.catch, ease((uu - 0.18) / 0.12))
		elseif uu < 0.75 then
			pose = lerpPose(P.catch, P.pulled, ease((uu - 0.3) / 0.45))
		else
			pose = lerpPose(P.pulled, P.out, ease((uu - 0.75) / 0.25))
		end
		rec.last = pose -- (the swing already starts from where it was: no blend from the rest pose)
	elseif w > 0.01 and rec.last then
		-- stopping: laid down across the knees from the stroke's last pose, slow to start and slow to settle (it used
		-- to blend from its own last frame, so it snapped down in about 0.15 s)
		pose = lerpPose(rest, rec.last, ease(w))
	end
	rec.pose = pose
	-- the hands' places on the shaft: the hand on the far side from the blade on top (changing sides they slide past
	-- each other while the paddle comes round: the new top hand up to the grip first, then the other one down - so the
	-- handle never sticks back into the chest)
	local topSide = (active and s or rec.restSide or 1) > 0 and "L" or "R"
	for _, k in ipairs({ "L", "R" }) do
		local goal = k == topSide and TOP or LOW
		if rec.slide then
			goal = goal == TOP and LOW + (TOP - LOW) * ease(rec.slide / 0.55) or TOP + (LOW - TOP) * ease((rec.slide - 0.45) / 0.55)
		end
		rec.top[k] += (goal - rec.top[k]) * math.min(1, dt * (rec.slide and 20 or 9))
	end
	-- the paddle: its top grip (TOP down the shaft) at T, pointing at B - whichever hand holds where - then the arms
	-- reach for their spots and it's moved onto the top hand (shared between the two while they swap, so it never jumps
	-- from one hand to the other - user video 13_47_42)
	local axis = (pose.B - pose.T).Unit
	local paddle = paddleAt(pose.T, TOP, axis, pose.F)
	local function spots()
		return paddle * (P_HANDLE + P_AXIS * rec.top.L), paddle * (P_HANDLE + P_AXIS * rec.top.R)
	end
	local wL = math.clamp(0.5 + (rec.top.R - rec.top.L) / 3.6, 0, 1)
	local sL, sR = spots()
	local gL, gR = aimArm(ls, torsoCf, sL), aimArm(rs, torsoCf, sR)
	paddle = CFrame.new((gL - sL) * wL + (gR - sR) * (1 - wL)) * paddle
	-- (then turned about the top hand so the other one is on it too - only a small turn: none while it's carried round
	-- or the hands are together, and never a big one, where that arm just can't reach - that turn spun it round)
	sL, sR = spots()
	local pivot = sL:Lerp(sR, 1 - wL)
	local fw = (1 - rec.sweep) * math.clamp((math.abs(rec.top.L - rec.top.R) - 0.3) / 0.9, 0, 1)
	if fw > 0 then
		local lowS = wL >= 0.5 and sR or sL
		local lowG = aimArm(wL >= 0.5 and rs or ls, torsoCf, lowS)
		local d0, d1 = (lowS - pivot).Unit, (lowG - pivot).Unit
		fw *= math.clamp((60 - math.deg(math.acos(math.clamp(d0:Dot(d1), -1, 1)))) / 30, 0, 1)
		paddle = CFrame.new(pivot) * CFrame.identity:Lerp(arc(d0, d1), fw) * CFrame.new(-pivot) * paddle
		sL, sR = spots()
	end
	aimArm(ls, torsoCf, sL)
	aimArm(rs, torsoCf, sR)
	grip.Transform = grip.C0:Inverse() * torsoCf:Inverse() * paddle
	if char == Players.LocalPlayer.Character then
		local g = Feel.paddleGrip or {}
		g.char, g.joint, g.t = char, grip, os.clock()
		g.L, g.R = P_HANDLE + P_AXIS * rec.top.L, P_HANDLE + P_AXIS * rec.top.R
		Feel.paddleGrip = g
	end
end

local function crouchMine(animator, on)
	if on and animator and mine.animator ~= animator then
		if mine.track then
			mine.track:Stop(0)
		end
		local anim = Instance.new("Animation")
		anim.AnimationId = CROUCH_IDLE
		mine.track = animator:LoadAnimation(anim)
		mine.track.Looped = true
		mine.track.Priority = Enum.AnimationPriority.Action
		mine.animator = animator
	end
	local tr = mine.track
	if tr then
		if on and not tr.IsPlaying then
			tr:Play(0.25)
		elseif not on and tr.IsPlaying then
			tr:Stop(0.25)
		end
	end
end

local function paddleSeatOf(hum)
	-- (either place on a log raft: PaddleSeat = the paddler in front, RaftPassengerSeat = riding in the back)
	local seat = hum and hum.SeatPart
	return seat and (seat.Name == "PaddleSeat" or seat.Name == "RaftPassengerSeat") and seat or nil
end

RunService.PreSimulation:Connect(function(dt)
	local now = workspace:GetServerTimeNow()
	local cam = workspace.CurrentCamera
	local me = Players.LocalPlayer.Character
	local myHum = me and me:FindFirstChildOfClass("Humanoid")
	local mySeat = paddleSeatOf(myHum)
	local onRaft = mySeat ~= nil and myHum.Health > 0
	local paddling = onRaft and mySeat.Name == "PaddleSeat"
	if mySeat and cam and cam.CameraSubject == mySeat then
		cam.CameraSubject = myHum
	end
	crouchMine(myHum and myHum:FindFirstChildOfClass("Animator"), onRaft)
	if paddling ~= mine.paddling then
		mine.paddling = paddling
		pcall(game:GetService("StarterGui").SetCoreGuiEnabled, game:GetService("StarterGui"), Enum.CoreGuiType.Backpack, false)
	end
	if paddling and me:FindFirstChildOfClass("Tool") then
		myHum:UnequipTools()
	end
	for c in pairs(recs) do
		local h = c.Parent and c:FindFirstChildOfClass("Humanoid")
		if not h or not paddleSeatOf(h) then
			recs[c] = nil -- (got up / left / respawned)
		end
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local seat = paddleSeatOf(hum)
		if seat and hum.Health > 0 and (not cam or (cam.CFrame.Position - seat.Position).Magnitude < RANGE) then
			animate(char, hum, seat, math.min(dt, 0.1), now)
		end
	end
end)