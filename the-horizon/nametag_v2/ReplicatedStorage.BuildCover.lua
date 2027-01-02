-- BuildCover (ModuleScript, ReplicatedStorage) - 2026-12-01 (user's video: "animals see me behind walls and can go
-- through them - the trunk goes through"). What the players' builds (Workspace.Buildings / Workspace.Deployables -
-- walls, high external walls, gates, barricades ...) do to the animals:
--   M.between(a, b)    - true if a built piece is between the two points (it blocks seeing, hearing, smelling)
--   M.clear(animalPos) - no built piece between the animal and this screen's player (a bite / kick / trunk only lands
--                        then - every animal script asks before it reports a hit)
--   M.isAnimal(part)   - the part belongs to an animal (building / deploy checks: nothing is built on top of one)
-- (2026-12-03, user's video: an elephant pushed its head and trunk through a house's walls) the animals' bodies:
--   M.any()                 - is anything built at all (skip the checks when not)
--   M.boxHits(cf, size)     - a box (an animal's whole body) overlaps something built (its real shape, not bounds)
--   M.sweep(cf, size, move) - the first built thing a box runs into moving by "move" (a RaycastResult or nil)
--   M.pointIn(p, pad)       - a point (a trunk's tip, a head) is in (or within pad of) something built
-- (2026-12-03, user: "no animals interfering" - every animal's body kept out of builds, one hook per script):
--   M.step(model, pos, dir, nextPos, facing) - in the animal's step: true (+ the wall's normal, to slide along it)
--                                              when its body box would run into something built
--   M.keep(model, pos, facing, dt) -> pos, facing - once a frame before the body is placed: a turn / push that put it
--                                              in a build is undone, a head / horns / trunk in one backs it off, and
--                                              one built round it walks out
--   The box: the body mesh's bounds measured once in the animal's own frame (pos = the ground under its middle,
--   facing = where its head points), from just off the ground up, plus room for the head / tail / ears swinging
--   past the mesh in its clips (parts of its length)
local Players = game:GetService("Players")

local M = {}

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.IgnoreWater = true
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Include
overlap.RespectCanCollide = true
local folders = {}
local listAge = -math.huge
local function refresh()
	local now = os.clock()
	if now - listAge < 1 then
		return
	end
	listAge = now
	local list = {}
	for _, n in ipairs({ "Buildings", "Deployables" }) do
		local f = workspace:FindFirstChild(n)
		if f then
			table.insert(list, f)
		end
	end
	params.FilterDescendantsInstances = list
	overlap.FilterDescendantsInstances = list
	folders = list
end

function M.between(a, b)
	if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then
		return false
	end
	refresh()
	local d = b - a
	if d.Magnitude < 0.05 then
		return false
	end
	return workspace:Raycast(a, d, params) ~= nil
end

-- (from the animal's chest height to the player's middle - and to their head, so a low wall doesn't hide a standing
-- player from a big animal)
function M.clear(animalPos)
	local player = Players.LocalPlayer
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or typeof(animalPos) ~= "Vector3" then
		return true
	end
	local from = animalPos + Vector3.new(0, 2, 0)
	local head = character:FindFirstChild("Head")
	if not M.between(from, root.Position) then
		return true
	end
	return head ~= nil and not M.between(from + Vector3.new(0, 2, 0), head.Position)
end

function M.isAnimal(part)
	local m = part and part:FindFirstAncestorOfClass("Model")
	while m do
		if string.sub(m.Name, 1, 4) == "SKM_" or string.find(string.lower(m.Name), "chimp") then
			return true
		end
		m = m:FindFirstAncestorOfClass("Model")
	end
	return false
end

function M.any()
	refresh()
	for _, f in ipairs(folders) do
		if f.Parent and #f:GetChildren() > 0 then
			return true
		end
	end
	return false
end

-- (one invisible probe part on this client - in the camera, so it is never replicated nor hit by anything)
local probe
function M.boxHits(cf, size)
	refresh()
	if not probe or not probe.Parent then
		probe = Instance.new("Part")
		probe.Name = "BuildCoverProbe"
		probe.Anchored = true
		probe.CanCollide = false
		probe.CanQuery = false
		probe.CanTouch = false
		probe.Transparency = 1
		probe.Parent = workspace.CurrentCamera
	end
	probe.Size = size
	probe.CFrame = cf
	return #workspace:GetPartsInPart(probe, overlap) > 0
end

function M.pointIn(p, pad)
	refresh()
	pad = pad or 0
	for _, q in ipairs(workspace:GetPartBoundsInRadius(p, pad + 0.1, overlap)) do
		local l = q.CFrame:PointToObjectSpace(p)
		local h = q.Size / 2
		if math.abs(l.X) < h.X + pad and math.abs(l.Y) < h.Y + pad and math.abs(l.Z) < h.Z + pad then
			return true
		end
	end
	return false
end

-- M.reachClear(part, points) - a blow's whole reach is free of builds: each point (in the part's own space - where
-- a clip swings a head / neck) is not in anything built nor behind a wall from the part's middle
function M.reachClear(part, points)
	if not part or not M.any() then
		return true
	end
	for _, p in ipairs(points) do
		local w = part.CFrame * p
		if M.pointIn(w, 0.3) or M.between(part.Position, w) then
			return false
		end
	end
	return true
end

local bodies = setmetatable({}, { __mode = "k" })
local REACH = { "Head", "Jaw", "Neck", "Trunk", "Tusk", "Horn", "Antler", "Nose", "Snout", "Mouth", "Beak", "Tongue", "Lip", "Muzzle", "Chin" }

local function flat(v)
	local f = Vector3.new(v.X, 0, v.Z)
	return f.Magnitude > 1e-3 and f.Unit or Vector3.new(0, 0, -1)
end

local function frameAt(pos, fwd)
	fwd = flat(fwd)
	return CFrame.fromMatrix(pos, fwd:Cross(Vector3.yAxis), Vector3.yAxis, -fwd)
end

local function bodyOf(model, pos, facing)
	local b = bodies[model]
	if b then
		return b
	end
	local root = model:FindFirstChildWhichIsA("MeshPart") or model:FindFirstChildWhichIsA("MeshPart", true)
	if not root then
		return nil
	end
	local f = frameAt(pos, facing)
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, x in { -1, 1 } do
		for _, y in { -1, 1 } do
			for _, z in { -1, 1 } do
				local p = f:PointToObjectSpace((root.CFrame * CFrame.new(root.Size * Vector3.new(x, y, z) / 2)).Position)
				lo, hi = lo:Min(p), hi:Max(p)
			end
		end
	end
	local len = hi.Z - lo.Z
	-- (from the mesh's own bottom: some animals keep "pos" at their middle, not on the ground)
	local height = math.max(0.4, hi.Y - lo.Y)
	local bottom = lo.Y + math.min(0.5, height * 0.3)
	local top = hi.Y + math.min(0.6, height * 0.15)
	local fz, bz = lo.Z - len * 0.22, hi.Z + len * 0.07
	local sx = len * 0.06
	b = {
		c = Vector3.new((lo.X + hi.X) / 2, (top + bottom) / 2, (fz + bz) / 2),
		size = Vector3.new(hi.X - lo.X + sx * 2, top - bottom, bz - fz),
		len = len,
		bones = {},
	}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Bone") then
			for _, k in ipairs(REACH) do
				if string.find(d.Name, k, 1, true) then
					table.insert(b.bones, d)
					break
				end
			end
		end
	end
	bodies[model] = b
	return b
end

local function boxAt(b, pos, fwd)
	return frameAt(pos, fwd) * CFrame.new(b.c)
end

local function near(b, pos)
	return #workspace:GetPartBoundsInRadius(pos, b.len * 0.75 + 6, overlap) > 0
end

local trapped = setmetatable({}, { __mode = "k" })
local function held(model, pos, facing)
	if model:GetAttribute("TrapAt") == nil then
		trapped[model] = nil
		return nil
	end
	local h = trapped[model]
	if not h then
		h = { pos = pos, facing = facing }
		trapped[model] = h
	end
	return h
end

function M.step(model, pos, dir, nextPos, facing)
	if held(model, pos, facing) then
		return true, -flat(dir)
	end
	if not M.any() then
		return false
	end
	local b = bodyOf(model, pos, facing)
	if not b or not near(b, pos) then
		return false
	end
	local look = dir:Dot(facing) < -0.3 and facing or dir
	local from = boxAt(b, pos, look)
	if M.boxHits(from, b.size) then
		return false -- (already in one - built round it: keep() walks it out, every step is let through)
	end
	local hit = M.sweep(from, b.size, Vector3.new(nextPos.X - pos.X, 0, nextPos.Z - pos.Z))
	if hit then
		return true, hit.Normal
	end
	return M.boxHits(boxAt(b, nextPos, look), b.size)
end

function M.keep(model, pos, facing, dt)
	local h = held(model, pos, facing)
	if h then
		return Vector3.new(h.pos.X, pos.Y, h.pos.Z), h.facing
	end
	if not M.any() then
		return pos, facing
	end
	local b = bodyOf(model, pos, facing)
	if not b or not near(b, pos) then
		if b then
			b.safePos, b.safeFacing, b.exitTo = pos, facing, nil
		end
		return pos, facing
	end
	local fwd = flat(facing)
	local function inside(p, f)
		return M.boxHits(boxAt(b, p, f), b.size)
	end
	-- its head / horns / trunk as posed last frame (= where it stood last frame) in something built: it goes back to
	-- where its head was last clear and backs off, and is held there (no further that way) till it turns away -
	-- a charge / a push into a wall stops at it instead of poking in every other frame
	b.t = (b.t or 0) + dt -- (its own clock: the hold counts the time it is near a build)
	local now = b.t
	local hit = false
	for _, bone in ipairs(b.bones) do
		if bone.Parent and M.pointIn(bone.TransformedWorldCFrame.Position, 0.15) then
			hit = true
			break
		end
	end
	if hit then
		local stop = b.headSafe and (Vector3.new(b.headSafe.X - pos.X, 0, b.headSafe.Z - pos.Z)).Magnitude < 3 and b.headSafe or pos
		b.holdAt, b.holdDir, b.holdUntil = stop, fwd, now + 1.5
		local back = stop - fwd * math.min(b.len * 0.03 + 0.15, (b.len * 0.25 + 3) * dt)
		if not inside(back, facing) then
			pos = Vector3.new(back.X, pos.Y, back.Z)
		elseif not inside(stop, facing) then
			pos = Vector3.new(stop.X, pos.Y, stop.Z)
		end
	else
		b.headSafe = b.lastPos
		if b.holdAt and (now > b.holdUntil or fwd:Dot(b.holdDir) < 0.5) then
			b.holdAt = nil
		end
		if b.holdAt then
			local ahead = Vector3.new(pos.X - b.holdAt.X, 0, pos.Z - b.holdAt.Z):Dot(b.holdDir)
			if ahead > 0 then
				pos -= b.holdDir * ahead
			end
		end
	end
	if inside(pos, facing) then
		local fixed = false
		for _, c in ipairs({ { pos - fwd * math.min(0.35, b.len * 0.05), facing }, { b.safePos, facing }, { b.safePos, b.safeFacing } }) do
			if c[1] and c[2] and (Vector3.new(c[1].X - pos.X, 0, c[1].Z - pos.Z)).Magnitude < math.max(2, b.len * 0.2) and not inside(c[1], c[2]) then
				pos, facing = Vector3.new(c[1].X, pos.Y, c[1].Z), c[2]
				fixed = true
				break
			end
		end
		if not fixed then
			local now = os.clock()
			if not b.exitTo or now > (b.exitAt or 0) then
				b.exitTo, b.exitAt = nil, now + 1
				local stepR = math.max(0.5, b.len * 0.1)
				for r = stepR, b.len * 1.5 + 4, stepR do
					for k = 0, 15 do
						local p = pos + CFrame.Angles(0, k * math.pi / 8, 0):VectorToWorldSpace(Vector3.xAxis) * r
						if not inside(p, facing) then
							b.exitTo = p
							break
						end
					end
					if b.exitTo then
						break
					end
				end
			end
			if b.exitTo then
				local d = Vector3.new(b.exitTo.X - pos.X, 0, b.exitTo.Z - pos.Z)
				if d.Magnitude > 1e-3 then
					pos += d.Unit * math.min(d.Magnitude, (b.len * 0.3 + 2) * dt)
				end
			end
		end
	end
	if not inside(pos, facing) then
		b.safePos, b.safeFacing, b.exitTo = pos, facing, nil
	end
	b.lastPos = pos
	return pos, facing
end

function M.sweep(cf, size, move)
	refresh()
	if typeof(move) ~= "Vector3" or move.Magnitude < 1e-3 then
		return nil
	end
	return workspace:Blockcast(cf, size, move, params)
end

return M
