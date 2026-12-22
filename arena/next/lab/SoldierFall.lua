-- stand-in until the motion team delivers: he tips over like a plank
local Fall = {}
Fall.__index = Fall
function Fall.new(parts, vel, hit, world, seed)
	local self = setmetatable({ parts = parts, t = 0, start = table.clone(parts), dir = hit.dir * Vector3.new(1, 0, 1), jolts = 0 }, Fall)
	self.feet = parts.torso.Position - Vector3.new(0, 3, 0)
	local p = world(parts.torso.Position, parts.torso.Position - Vector3.new(0, 8, 0))
	if p then self.feet = p end
	return self
end
function Fall:step(dt)
	self.t += dt
	local k = math.min(1, (self.t / 0.7) ^ 2)
	local axis = Vector3.yAxis:Cross(self.dir)
	local spin = CFrame.fromAxisAngle(axis.Magnitude > 0.01 and axis.Unit or Vector3.xAxis, k * math.pi / 2)
	local up = CFrame.new(self.feet + Vector3.new(0, 0.55 * k, 0)) * spin * CFrame.new(-self.feet)
	for n, cf in pairs(self.start) do self.parts[n] = up * cf end
	return self.t > 1
end
function Fall:hit(part, point, dir, power) self.jolts += 1 _G.JOLTS = (_G.JOLTS or 0) + 1 self.t = math.min(self.t, 0.95) end
return Fall
