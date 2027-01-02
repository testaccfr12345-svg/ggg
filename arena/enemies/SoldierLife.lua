-- THE HIT: how a living soldier moves (ReplicatedStorage). Only maths. FIRST VERSION: the poses of SoldierMoves, kneeling and being hit are new.
local Moves = require(game:GetService("ReplicatedStorage"):WaitForChild("SoldierMoves"))
local Life = {}
Life.__index = Life
function Life.new(seed)
	return setmetatable({ t = seed % 7, phase = 0, stepK = 0, way = Vector3.new(0, 0, -1), walkK = 0, runK = 0, p = Vector3.zero, v = Vector3.zero, look = Vector3.zero, lookAt = Vector3.zero, nextLook = 1 + seed % 3 }, Life)
end
-- s: vel (in the space of his feet), state, aim, twist, pitch, crouch, reload, kick. Returns the C0 of the joints like Moves.pose, foot = a foot lands
function Life:step(dt, s)
	self.t += dt
	local speed = s.vel.Magnitude
	self.walkK += ((speed > 1 and 1 or 0) - self.walkK) * (1 - math.exp(-9 * dt))
	self.runK += ((speed > 12 and 1 or 0) - self.runK) * (1 - math.exp(-8 * dt))
	local old = self.phase
	local spin = math.abs(s.turn or 0)
	self.stepK += ((speed < 1 and spin > 0.6 and 1 or 0) - self.stepK) * (1 - math.exp(-12 * dt)) -- turning on the spot: small steps
	self.phase = speed > 0.6 and self.phase + dt * speed * 0.75 or spin > 0.6 and self.phase + dt * 11 or self.phase * math.exp(-6 * dt)
	-- the legs swing in the direction he goes, not always forward
	local way = speed > 0.6 and s.vel / speed or Vector3.new(0, 0, -1)
	self.way += (way - self.way) * (1 - math.exp(-10 * dt))
	-- calm: he looks around on his own
	self.nextLook -= dt
	if self.nextLook <= 0 then
		self.nextLook = 1.4 + math.random() * 3.2
		self.lookAt = s.state == "calm" and math.random() < 0.75 and Vector3.new((math.random() - 0.6) * 0.3, (math.random() - 0.5) * 2, 0) or Vector3.zero
	end
	if s.state ~= "calm" and s.state ~= "search" then
		self.lookAt = Vector3.zero
	end
	self.look += (self.lookAt - self.look) * (1 - math.exp(-5 * dt))
	-- hit: thrown by the bullet, back in a third of a second
	self.v += (-self.p * 230 - self.v * 21) * math.min(dt, 1 / 30)
	self.p += self.v * math.min(dt, 1 / 30)
	local kneel = s.crouch * (1 - 0.7 * self.walkK) -- still walking he only ducks
	kneel = kneel * kneel * (3 - 2 * kneel)
	local size = (0.5 + 0.25 * self.runK) * self.walkK
	local swing = math.sin(self.phase) * (size * -self.way.Z + 0.16 * self.stepK)
	local open = (0.5 - 0.5 * math.cos(self.phase)) * size * 0.8 * math.abs(self.way.X) -- sideways: the feet open and close, they never cross
	local J = Moves.pose({ aim = s.aim, open = open, twist = s.twist + self.look.Y * 0.9 * (1 - s.aim), pitch = s.pitch, kick = s.kick, breath = math.sin(self.t * 1.6) * 0.012, reload = s.reload,
		swing = swing, kneel = kneel, bob = math.abs(math.cos(self.phase)) * (0.06 + 0.06 * self.runK) * self.walkK })
	J.root = J.root * CFrame.Angles(self.p.X, self.p.Y * 0.3, self.p.Z)
	J.neck = J.neck * CFrame.Angles(self.look.X * (1 - s.aim) - self.p.X * 0.8, 0, 0)
	if self.walkK + self.stepK > 0.3 and math.floor(self.phase / math.pi) ~= math.floor(old / math.pi) then
		J.foot = math.floor(self.phase / math.pi) % 2 == 0 and "l" or "r"
	end
	return J
end
function Life:flinch(part, dir, power) -- dir = the bullet in the space of his feet
	local k = math.clamp(power, 0.5, 2) * (part == "Head" and 1.2 or part == "Torso" and 1 or 0.6)
	local side = part:find("Right") and -1 or part:find("Left") and 1 or (math.random() - 0.5) * 1.4
	self.v += Vector3.new(-dir.Z * 3.4, side * 3.2, -dir.X * 2.6) * k * -1
end
return Life
