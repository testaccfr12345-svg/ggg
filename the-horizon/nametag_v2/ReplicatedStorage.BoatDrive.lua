-- BoatDrive (ReplicatedStorage, ModuleScript) - the big sail raft's driving under way, one copy for both sides
-- (2026-12-06, user: "make every thing client sided and server sided so nothing depends on ms and ping and wifi").
--   * at the helm your own screen runs it (StarterPlayerScripts.BoatDriveClient): the speed, the turn, the float and the
--     swell, every frame - W / A / S / D answer at once whatever the ping (that screen already runs the raft's physics)
--   * the server (BoatServer) runs these same steps when nobody's at the helm (it drifts to a stop and moors), checks a
--     driven raft never goes faster or turns harder than it can (if it does, it takes it back for 3 s), and moors /
--     builds / checks for shallows as before (BlockFwd / BlockBack - the screen at the helm reads them)
-- (moved here from BoatServer's Heartbeat - the numbers and their notes are as they were there)
local M = {}

M.MAX_SPEED = 48 -- (studs/s forward - user 2026-12-03: "make its speed 48 studs"; was 20)
M.MAX_BACK = 5
M.ACCEL, M.BRAKE, M.DRAG = 5.3, 12, 2.2 -- (studs/s^2: throttle on, throttle against the way it's going, coasting - x2.4
-- with the top speed, so it still takes ~9 s to get up to speed and ~22 s to drift to a stop)
M.TURN_RATE = 0.65 -- (rad/s at full speed; less on the spot, more with way on. 2026-12-03, user: "the turns left right
-- is so hard" - was 0.32 / 0.12: now ~37 deg/s under way, a ~75 stud turning circle at 48 studs/s)
M.TURN_STILL = 0.4
M.DRAFT = 3.3 -- (studs of its lowest point - the tiller post's foot - under the water. 2026-12-03, user: "maek it go
-- deepr in water" - was 1.6: the side logs now ~3/4 under, the middle logs half, the deck ~1.9 above the water)
M.STOP = 24 -- (studs/s^2 it brakes at with shallows / no sea ahead - it looks far enough ahead to stop short)

-- the swell (2026-12-03, user: "smoother float"): slow, layered waves on the server's clock + the raft's own phase
-- (SwellPhase) - BoatClient rocks a moored raft with the very same waves, so mooring / setting off never jumps; k = its
-- SwellScale (a raft built out rocks less)
function M.swell(now, phase, k)
	local t = now + phase
	local heave = math.sin(t * 0.9) * 0.2 + math.sin(t * 0.37 + 2) * 0.12
	local pitch = math.rad(0.8) * math.sin(t * 0.62) + math.rad(0.25) * math.sin(t * 1.15 + 1)
	local roll = math.rad(1.1) * math.sin(t * 0.5 + 0.5) + math.rad(0.3) * math.sin(t * 1.05 + 2)
	return heave, pitch * (k and k.Y or 1), roll * (k and k.X or 1)
end

-- one step under way (me: speed, steer, yaw, blockedFwd, blockedBack)
function M.step(me, dt, throttle, steer)
	-- speed: slow to gather, slow to lose
	local goal = throttle > 0 and M.MAX_SPEED * throttle or (throttle < 0 and -M.MAX_BACK * -throttle or 0)
	local stopping = (me.blockedFwd and me.speed > 0) or (me.blockedBack and me.speed < 0)
	if (me.blockedFwd and goal > 0 and me.speed >= 0) or (me.blockedBack and goal < 0 and me.speed <= 0) then
		goal = 0
	end
	local rate = stopping and M.STOP or (throttle == 0 and M.DRAG or ((goal - me.speed) * me.speed < 0 and M.BRAKE or M.ACCEL))
	if goal > me.speed then
		me.speed = math.min(goal, me.speed + rate * dt)
	else
		me.speed = math.max(goal, me.speed - rate * dt)
	end
	-- turning: with way on it answers the helm; still, only a little
	me.steer += (steer - me.steer) * math.min(1, dt * 6) -- (answers the helm in ~0.2 s - was dt * 3)
	local way = math.clamp(math.abs(me.speed) / M.MAX_SPEED, 0, 1)
	local turn = -me.steer * (M.TURN_STILL + (M.TURN_RATE - M.TURN_STILL) * way) * (me.speed < -0.2 and -1 or 1)
	me.yaw += turn * dt
end

-- where its constraints hold it (me: + water, bottom, phase, swellK): afloat, its draft under the water, riding the swell,
-- leaning into the turn. Returns the plane velocity, the root's level (the float adds its centre of mass's height) and
-- the turn's CFrame
function M.targets(me, now)
	local heave, pitch, roll = M.swell(now, me.phase or 0, me.swellK)
	local way = math.clamp(math.abs(me.speed) / M.MAX_SPEED, 0, 1)
	roll += math.rad(-3) * me.steer * way * (me.swellK and me.swellK.X or 1)
	local fwd = Vector3.new(math.sin(me.yaw), 0, math.cos(me.yaw))
	return Vector2.new(fwd.X, fwd.Z) * me.speed, me.water - M.DRAFT - me.bottom + heave,
		CFrame.Angles(0, me.yaw, 0) * CFrame.Angles(pitch, 0, roll)
end

return M
