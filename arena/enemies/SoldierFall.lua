-- THE HIT: how a soldier goes down (ReplicatedStorage). Only maths. FIRST VERSION: the keyed falls of SoldierMoves, laid along the bullet, his own speed carries on, he jolts when he is shot again.
local Motion = require(game:GetService("ReplicatedStorage"):WaitForChild("GunMotion"))
local Moves = require(game:GetService("ReplicatedStorage"):WaitForChild("SoldierMoves"))
local Fall = {}
Fall.__index = Fall
local CF, V3 = CFrame.new, Vector3.new
local NAMES = { "head", "ra", "la", "rl", "ll" }
local JOINT = { head = "neck", ra = "rs", la = "ls", rl = "rh", ll = "lh" }

-- parts = where the blocks are now, vel = how fast he was, hit = { part, point, dir, power }, world(from, to) = ray against the level
function Fall.new(parts, vel, hit, world, seed)
	math.randomseed(seed)
	local torso = parts.torso
	local look = torso.LookVector * V3(1, 0, 1)
	look = look.Magnitude > 0.05 and look.Unit or V3(0, 0, -1)
	local pos = torso.Position
	local base = CFrame.lookAt(pos, pos + look)
	local push = hit.dir * V3(1, 0, 1)
	push = push.Magnitude > 0.1 and push.Unit or -look
	local p = base:VectorToObjectSpace(push) -- where the shot throws him: -z = on his face, z = on his back
	local side = p.X >= 0 and 1 or -1
	local name = p.Z > 0.55 and (math.random() < 0.6 and "back" or "sit") or p.Z < -0.55 and "front" or "side"
	if hit.part == "head" and p.Z > -0.7 and math.random() < 0.8 then
		name = "drop"
		side = math.random() < 0.5 and 1 or -1
	elseif name ~= "side" then
		side = math.random() < 0.5 and 1 or -1
	end
	if hit.power > 2 and name == "sit" then
		name = "back"
	end
	local _, u, way = Moves.fall(name, 9, side)
	local want = math.atan2(-p.X, -p.Z) - math.atan2(-u.X, -u.Z) -- the rest of the way he turns until he falls exactly along the shot
	want = math.clamp((want + math.pi) % (2 * math.pi) - math.pi, -0.9, 0.9)
	local along = (base * CFrame.Angles(0, want, 0)):VectorToWorldSpace(u)
	local carry = vel * V3(1, 0, 1) / 6 + push * math.max(0, hit.power - 1) * 0.8 -- he keeps some of his speed, a shotgun throws him
	if carry.Magnitude > 0.1 and world(pos, pos + carry + carry.Unit * 1.5) then
		carry = Vector3.zero
	end
	local length, short = way + 1.9, 0
	for _, y in ipairs({ -1.6, 0.6 }) do
		local a = pos + carry + V3(0, y, 0)
		local w = world(a, a + along * length)
		if w then
			short = math.max(short, length - (w - a).Magnitude)
		end
	end
	local function ground(at, y)
		local g, n = world(at, at - V3(0, 7, 0))
		return g and g.Y or y, n or Vector3.yAxis
	end
	local y0 = ground(pos, pos.Y - 3)
	local y1, n = ground(pos + carry + along * (way - short) + V3(0, 0.5, 0), y0)
	if math.abs(y1 - y0) > 3.4 or n.Y < 0.6 then
		y1, n = math.abs(y1 - y0) > 3.4 and y0 or y1, Vector3.yAxis
	end
	local axis = Vector3.yAxis:Cross(n)
	local self = setmetatable({ parts = {}, t = 0.05, name = name, side = side, want = want, base = base - V3(0, pos.Y, 0) + V3(0, y0 + 3, 0), y1 = y1 - y0, way = way, short = short, u = u, carry = carry, from = torso, rel = {}, jolts = {},
		lean = axis.Magnitude > 1e-3 and CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(n.Y, -1, 1))) or CFrame.identity }, Fall)
	for _, k in ipairs(NAMES) do
		self.rel[k] = torso:ToObjectSpace(parts[k])
	end
	self:step(0)
	return self
end
function Fall:step(dt)
	self.t += dt * 1.2 -- faster than they were made: he has to go down at once
	local t = self.t
	local J, _, way = Moves.fall(self.name, t, self.side)
	local go = self.way > 0 and math.clamp(way / self.way, 0, 1) or 1
	local yaw = CFrame.Angles(0, self.want * Motion.smooth(t / 0.45), 0)
	local flat = self.base * yaw * CF(self.u * (-self.short * go) + V3(0, self.y1 * go, 0)) + self.carry * (1 - math.exp(-6 * t))
	local body = flat * J.root
	if go > 0 then
		local feet = flat * V3(self.u.X * way, -3, self.u.Z * way)
		body = CF(feet) * CFrame.identity:Lerp(self.lean, go * go) * CF(-feet) * body
	end
	local k = Motion.smooth(t / 0.12) -- out of whatever he was doing
	body = k < 1 and self.from:Lerp(body, k) or body
	local out = self.parts
	out.torso = body
	for _, n in ipairs(NAMES) do
		out[n] = body * (k < 1 and self.rel[n]:Lerp(J[JOINT[n]], k) or J[JOINT[n]])
	end
	-- shot again: the block jumps a little and falls back
	local busy = false
	for n, j in pairs(self.jolts) do
		j.t += dt
		if j.t < 0.22 then
			busy = true
			local move = j.dir * (j.power * 0.13 * math.sin(math.pi * j.t / 0.22))
			out[n] += move
			if n ~= "torso" then
				out.torso += move * 0.25
			end
		else
			self.jolts[n] = nil
		end
	end
	return not busy and t > Moves.FALLS[self.name] + 0.25
end
function Fall:hit(part, _, dir, power)
	self.jolts[part] = { t = 0, dir = (dir + V3(0, 0.5, 0)).Unit, power = math.clamp(power, 0.6, 1.8) }
end
return Fall
