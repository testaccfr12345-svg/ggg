-- AnimalSpace (ModuleScript, ReplicatedStorage) - 2026-11-29 (user: "when big animals go close to each other some
-- parts join each other"). Every animal brain on this client tells it, each frame, where its animal is; it answers
-- how far to shift that animal so it isn't inside another animal's body - of ANY kind (each brain only kept away from
-- its own kind: an elephant walked through a giraffe, the elephants of one herd walked into each other in their line,
-- orcas swam through each other).
--   position += Space.step(model, position, facing, dt)
-- Each body is a flat capsule from its mesh: as long as its body, as wide as it (a little less - they may stand close).
-- Only a MOVING animal is shifted: one standing still / lying / asleep is never pushed (it would slide along without
-- walking - a moonwalk); the one walking into it goes round. Two moving ones each take half.
-- No jumps: at most MAX_SPEED studs a second.

local M = {}

local SHRINK = 0.8 -- (of the mesh's size: the body without the air round its legs / ears - close is fine, inside isn't)
local MAX_SPEED = 10 -- (studs a second it can be shifted)
local MOVING = 0.6 -- (studs a second: faster than this counts as moving)
local STALE = 1 -- (s: an animal not reported for this long - far off, paused - isn't in the way)

local entries = setmetatable({}, { __mode = "k" })

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

-- the closest points of two segments (flat)
local function closest(p1, q1, p2, q2)
	local d1, d2, r = q1 - p1, q2 - p2, p1 - p2
	local a, e, f = d1:Dot(d1), d2:Dot(d2), d2:Dot(r)
	local s, t
	if a <= 1e-6 and e <= 1e-6 then
		return p1, p2
	end
	if a <= 1e-6 then
		s, t = 0, math.clamp(f / e, 0, 1)
	else
		local c = d1:Dot(r)
		if e <= 1e-6 then
			t, s = 0, math.clamp(-c / a, 0, 1)
		else
			local b = d1:Dot(d2)
			local denom = a * e - b * b
			s = denom > 1e-9 and math.clamp((b * f - c * e) / denom, 0, 1) or 0
			t = (b * s + f) / e
			if t < 0 then
				t, s = 0, math.clamp(-c / a, 0, 1)
			elseif t > 1 then
				t, s = 1, math.clamp((b - c) / a, 0, 1)
			end
		end
	end
	return p1 + d1 * s, p2 + d2 * t
end

-- its body's size, once: half its length along the mesh's long flat axis, half its width, half its height
local function measure(model)
	local body, best = nil, 0
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("MeshPart") then
			local v = p.Size.X * p.Size.Y * p.Size.Z
			if v > best then
				body, best = p, v
			end
		end
	end
	if not body then
		return nil
	end
	local s = body.Size
	local len, wid = math.max(s.X, s.Z), math.min(s.X, s.Z)
	return len / 2 * SHRINK, wid / 2 * SHRINK, s.Y / 2
end

function M.step(model, pos, facing, dt)
	local e = entries[model]
	local now = os.clock()
	if not e then
		local hl, hw, hh = measure(model)
		if not hl then
			return Vector3.zero
		end
		e = { hl = hl, hw = hw, hh = hh, moving = false }
		entries[model] = e
	end
	if pos ~= pos then
		return Vector3.zero
	end
	-- (moving? from how far it has gone since it last reported)
	if e.pos and e.t and now > e.t then
		e.moving = flat(pos - e.pos).Magnitude / (now - e.t) > MOVING
	end
	local f = flat(facing or Vector3.zero)
	f = f.Magnitude > 0.01 and f.Unit or (e.f or Vector3.new(0, 0, -1))
	e.pos, e.f, e.t = pos, f, now
	if not e.moving then
		return Vector3.zero
	end
	local reachA = math.max(e.hl - e.hw, 0)
	local a0, a1 = flat(pos) - f * reachA, flat(pos) + f * reachA
	local push = Vector3.zero
	for m, o in pairs(entries) do
		if m ~= model and o.pos and now - o.t < STALE and m.Parent then
			local dy = math.abs(pos.Y - o.pos.Y)
			local far = e.hl + o.hl
			if dy < e.hh + o.hh and math.abs(pos.X - o.pos.X) < far and math.abs(pos.Z - o.pos.Z) < far then
				local reachB = math.max(o.hl - o.hw, 0)
				local b0, b1 = flat(o.pos) - o.f * reachB, flat(o.pos) + o.f * reachB
				local ca, cb = closest(a0, a1, b0, b1)
				local away = ca - cb
				local d = away.Magnitude
				local over = e.hw + o.hw - d
				if over > 0 then
					local dir = d > 1e-3 and away / d or Vector3.new(-f.Z, 0, f.X)
					push += dir * over * (o.moving and 0.5 or 1)
				end
			end
		end
	end
	local most = MAX_SPEED * math.max(dt or 0, 1 / 60)
	if push.Magnitude > most then
		push = push.Unit * most
	end
	return push
end

-- (an animal leaving: out of the list at once)
function M.remove(model)
	entries[model] = nil
end

return M