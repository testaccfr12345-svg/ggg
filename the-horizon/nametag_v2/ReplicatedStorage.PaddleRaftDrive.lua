-- PaddleRaftDrive (ReplicatedStorage, ModuleScript) - the small paddle raft's driving, one copy for both sides
-- (2026-12-06, user: "make every thing client sided and server sided so nothing depends on ms and ping and wifi").
--   * the paddler's own screen runs it (StarterPlayerScripts.PaddleRaftDriveClient): the strokes, the speed, the turn and
--     the float, every frame - W / A / S / D answer at once whatever the ping (that screen already runs the raft's physics)
--   * the server (PaddleRaftServer) runs these same steps when nobody paddles it (it glides to a stop), checks a paddled
--     raft never goes faster than paddling can make it, and shows the paddler's strokes to everyone else
-- (moved here from PaddleRaftServer's Heartbeat - the numbers and their notes are as they were there)
local M = {}

M.STROKE = 1.15 -- (s: one stroke - reach, pull, out, swing forward. PaddleRaftClient uses the same)
M.PULL0, M.PULL1 = 0.3, 0.75 -- (the part of the stroke the blade is pulling through the water)
-- (a stroke: the swing to the catch - u 0 .. 0.18 - then dip, pull, lift out - u 0.18 .. 1. Changing sides the swing
-- takes longer: the paddle is carried round the front. User video 13_47_42: in 0.2 s it looked like a teleport)
M.SWING, M.SWING_SIDES, M.REST = M.STROKE * 0.18, 0.5, M.STROKE * 0.82
M.PER_SIDE = 3 -- (straight on: strokes a side before changing, like a canoeist)
M.PUSH = 36 -- (studs/s^2 while it pulls. 2026-12-06, user: "make the raft speed 28" - was 15: ~12 studs/s, peaks 15.
-- Now each stroke takes it up to MAX_SPEED 28, it eases to ~17 between strokes - ~24 on average, up to speed in ~2 s)
M.DRAG = 0.5 -- (per second: let go and it glides ~6 s before it's still)
M.MAX_SPEED = 28 -- (was 16; backing up: half of it)
M.YAW_PUSH = 2.9 -- (rad/s^2 while a straight stroke pulls: the little wiggle going straight on)
-- (2026-12-06, user: "when i turn left or right its very delayed ... make it very smooth") A / D turn it from the moment
-- they're pressed: the turn eases up to TURN_RATE in ~0.15 s and holds it while the key is held (it waited for the paddle's
-- swing and pull before - nothing for ~0.75 s - then surged and kept swinging round ~40 deg after letting go); the
-- strokes still play on that side. Let go and it eases out in about half a second
M.TURN_RATE = math.rad(55) -- (A / D alone; with W / S held too 80% of it)
M.TURN_RESP = 8
M.YAW_DRAG = 4.5
M.SHALLOW = 2.2 -- (studs of water it needs under it)
M.PROBE = 3 -- (studs past its end it looks for land / shallows, plus more the faster it goes)
M.LIFT = 0.05 -- (the logs' middle this far over the water: they float half under)

function M.strokeU(el, swing)
	return el < swing and el / swing * 0.18 or 0.18 + (el - swing) / M.REST * 0.82
end

local terrainOnly = RaycastParams.new()
terrainOnly.FilterType = Enum.RaycastFilterType.Include
terrainOnly.FilterDescendantsInstances = { workspace.Terrain }
terrainOnly.IgnoreWater = false
local floorOnly = RaycastParams.new()
floorOnly.FilterType = Enum.RaycastFilterType.Include
floorOnly.FilterDescendantsInstances = { workspace.Terrain }
floorOnly.IgnoreWater = true
-- the water's level at a spot (nil: no water there), and the ground under it
function M.waterAt(p)
	local hit = workspace:Raycast(Vector3.new(p.X, p.Y + 30, p.Z), Vector3.new(0, -90, 0), terrainOnly)
	return hit and hit.Material == Enum.Material.Water and hit.Position.Y or nil
end
function M.floorAt(p)
	local hit = workspace:Raycast(Vector3.new(p.X, p.Y + 30, p.Z), Vector3.new(0, -120, 0), floorOnly)
	return hit and hit.Position.Y or -math.huge
end

-- land / shallows / no sea ahead (dir 1) or behind (dir -1)
function M.blocked(me, dir)
	local cf = me.root.CFrame
	local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z).Unit
	local right = Vector3.new(-look.Z, 0, look.X)
	local reach = me.halfZ + M.PROBE + math.abs(me.speed) * 0.4
	for _, x in ipairs({ -me.halfX, 0, me.halfX }) do
		local p = cf.Position + look * reach * dir + right * x
		local w = M.waterAt(p)
		if not w or math.abs(w - me.water) > 2 or M.floorAt(p) > w - M.SHALLOW then
			return true
		end
	end
	return false
end

-- one step of the raft (me: speed, yawRate, yaw, stroke, strokeEnd, alt, run, lastSide, blockF, blockB). paddling: someone
-- is at the paddle. Returns the stroke it began this step, if it began one (the caller shows it)
function M.step(me, dt, now, throttle, steer, paddling)
	-- a new stroke when the last one is done and a key is held - or at once when A / D wants the other side (user:
	-- "kinda delayed, make it sync when i go left right": it used to wait for the stroke under way to finish)
	local dir = throttle < -0.1 and -1 or 1
	local turning = math.abs(steer) > 0.1
	-- (a forward stroke on the left turns it right; a back stroke on the right does too)
	local turnSide = turning and -(steer > 0 and 1 or -1) * dir
	local cur = me.stroke
	if cur and turning and turnSide == cur.side and dir == cur.dir then
		cur.turn = math.max(cur.turn, math.abs(throttle) > 0.1 and 1 or 1.3) -- (already on that side: it turns now)
	end
	local cut = cur and turning and turnSide ~= cur.side and now - cur.t >= cur.swing
	local began
	if paddling and (now >= me.strokeEnd or cut) and (math.abs(throttle) > 0.1 or turning) then
		local side
		if turning then
			side = turnSide
			me.alt, me.run = side, 1 -- (going straight on after, it carries on on this side)
		else
			me.run += 1
			if me.run > M.PER_SIDE then
				me.run = 1
				me.alt = -me.alt
			end
			side = me.alt
		end
		local swing = side ~= me.lastSide and M.SWING_SIDES or M.SWING
		me.lastSide = side
		me.stroke = {
			t = now, side = side, dir = dir, swing = swing,
			fwd = math.abs(throttle) > 0.1 and 1 or 0.35, -- (A / D alone: a turning sweep, little way)
			turn = turning and (math.abs(throttle) > 0.1 and 1 or 1.3) or 0.06, -- (straight strokes wiggle it a little)
		}
		me.strokeEnd = now + swing + M.REST
		began = me.stroke
	end
	-- the push: only while the blade pulls through the water, strongest mid-pull
	local st = me.stroke
	if st then
		local u = M.strokeU(now - st.t, st.swing)
		if u >= M.PULL0 and u <= M.PULL1 then
			local k = math.sin((u - M.PULL0) / (M.PULL1 - M.PULL0) * math.pi) * math.pi / 2
			me.speed += st.dir * M.PUSH * st.fwd * k * dt
			if st.turn < 0.5 then
				me.yawRate += st.side * st.dir * M.YAW_PUSH * st.turn * k * dt -- (turning strokes: the turn is set below)
			end
		elseif u > 1 then
			me.stroke = nil
		end
	end
	-- the water slows it; land / shallows ahead stop it short
	me.speed *= math.exp(-M.DRAG * dt)
	if turning then
		local target = (steer > 0 and -1 or 1) * M.TURN_RATE * (math.abs(throttle) > 0.1 and 0.8 or 1)
		me.yawRate += (target - me.yawRate) * (1 - math.exp(-M.TURN_RESP * dt))
	else
		me.yawRate *= math.exp(-M.YAW_DRAG * dt)
	end
	if (me.blockF and me.speed > 0) or (me.blockB and me.speed < 0) then
		me.speed *= math.exp(-8 * dt)
	end
	if math.abs(me.speed) < 0.05 then
		me.speed = 0
	end
	me.speed = math.clamp(me.speed, -M.MAX_SPEED * 0.5, M.MAX_SPEED)
	me.yaw += me.yawRate * dt
	return began
end

-- where its constraints hold it: afloat, half under, bobbing on the swell (on the server's clock + its BobPhase, so both
-- sides bob it the same), dipping a little to the side being paddled. Returns the plane velocity, the float's height and
-- the turn's CFrame
function M.targets(me, now)
	local t = now + (me.phase or 0)
	local heave = math.sin(t * 1.1) * 0.08
	local pitch = math.rad(1.4) * math.sin(t * 0.9 + 0.7)
	local roll = math.rad(1.8) * math.sin(t * 0.75 + 1.9)
	local st = me.stroke
	if st then
		local u = M.strokeU(now - st.t, st.swing)
		if u >= M.PULL0 and u <= M.PULL1 then
			roll -= math.rad(2) * st.side * math.sin((u - M.PULL0) / (M.PULL1 - M.PULL0) * math.pi)
		end
	end
	local look = Vector3.new(-math.sin(me.yaw), 0, -math.cos(me.yaw))
	return Vector2.new(look.X, look.Z) * me.speed, me.water + M.LIFT + heave,
		CFrame.Angles(0, me.yaw, 0) * CFrame.Angles(pitch, 0, roll)
end

return M
