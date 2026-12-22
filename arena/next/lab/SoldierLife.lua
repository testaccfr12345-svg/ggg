-- stand-in until the motion team delivers: today's poses through the new interface
local Moves = require(game:GetService("ReplicatedStorage"):WaitForChild("SoldierMoves"))
local Life = {}
Life.__index = Life
function Life.new(seed)
	return setmetatable({ t = seed % 7, phase = 0, walkK = 0 }, Life)
end
function Life:step(dt, s)
	self.t += dt
	local speed = s.vel.Magnitude
	local run = speed > 12
	self.walkK += ((speed > 1 and 1 or 0) - self.walkK) * (1 - math.exp(-10 * dt))
	local old = self.phase
	self.phase += dt * speed * 0.75
	local J = Moves.pose({ aim = s.aim, twist = s.twist, pitch = s.pitch, kick = s.kick, breath = math.sin(self.t * 1.6) * 0.012, reload = s.reload,
		swing = math.sin(self.phase) * (run and 0.75 or 0.5) * self.walkK, bob = math.abs(math.cos(self.phase)) * (run and 0.12 or 0.06) * self.walkK + 1.5 * s.crouch })
	if self.walkK > 0.3 and math.floor(self.phase / math.pi) ~= math.floor(old / math.pi) then
		J.foot = "l"
	end
	return J
end
function Life:flinch(part, dir, power)
	_G.FLINCHES = (_G.FLINCHES or 0) + 1
end
return Life
