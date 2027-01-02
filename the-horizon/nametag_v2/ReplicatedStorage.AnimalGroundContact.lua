-- AnimalGroundContact (ModuleScript, ReplicatedStorage) - 2026-11-26
-- Keeps an animal's DRAWN body on the ground. Its real skin (ReplicatedStorage.AnimalSkinMesh, posed from its bones
-- exactly as Roblox draws it, scaled for a scaled copy) is measured against the ground right under its low points:
-- the smallest gap is how far it hangs in the air (negative: sunk in). LYING / SITTING (and dead) it rests on its BODY:
-- its trunk - a hip, a paw, the tail tip or its head touching the ground is not "on the ground" (lions asleep on
-- their side hung 0.5-1 stud up, touching with a paw); paws / tail may go into the grass, at most SINK x its scale.
--   gap(model, species)    -> that gap, or nil (no data, bones not streamed, nothing under it, or water there)
--   offset(model, species) -> for the animal scripts: add it to the body's height every frame. Once the animal has
--                             kept still a moment (asleep, lying, sitting, standing) and is near the camera, the gap
--                             is measured every CHECK seconds and taken out, eased; moving again, it eases back to 0.
-- Used by the land animals' scripts and by AnimalDeathClient (dead bodies).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CHECK = 0.25 -- (seconds between measurements of one animal)
local STILL_FOR = 0.5 -- (it must have kept still this long - a walking animal's feet are its script's business)
local STILL_SPEED = 0.25 -- (studs a second it may drift and still count as keeping still)
local CAMERA_RANGE = 180 -- (only animals this close to the camera are measured)
local EASE = 4 -- (how fast the correction eases in / out)
local MAX_FIX = 4 -- (never moved more than this)
local SAMPLES = 40 -- (rays under its low points per measurement)
local SINK = 1.2 -- (lying: how far legs / tail may go into the ground so the trunk rests on it, x its scale)
local HEAD_SINK = 0.5 -- (lying: how far its head may go into the grass for that, x its scale)
local HEAD_WORDS = { "head", "jaw", "neck", "eye", "nose", "mouth", "snout", "beak", "skull", "lip" }
-- (its legs, tail and ends - what may go into the grass when it lies down: a hip or a paw on the ground is not the
-- body on the ground (a dead lion lay 0.45 up on one hip); everything else - trunk, neck, head - is its body)
local END_WORDS = { "tail", "hip", "shoulder", "scapula", "thigh", "clavicle", "arm", "leg", "toe", "finger", "ankle", "wrist", "knee", "elbow", "foot", "hand", "claw", "paw", "ear", "horn",
	"antler", "tusk", "trunk", "tongue", "whisker", "hoof", "heel", "thumb" }
-- (a Doing attribute with one of these: lying / sitting)
local LYING_WORDS = { "lie", "side", "sphinx", "sit", "sleep", "doze", "bask" }

local M = {}

local skinFolder = ReplicatedStorage:WaitForChild("AnimalSkinMesh", 10)
local refScaleModule = ReplicatedStorage:FindFirstChild("AnimalRefScales")
local refScales = refScaleModule and require(refScaleModule) or {}

local skinData = {}
-- (when the last species' skin was loaded: at most one a 0.05 s from offset() - every animal near the camera asked for
-- its species' at once half a second after joining, a stall - 2026-11-29)
local lastSkinLoad = -1
local function load(species)
	if skinData[species] == nil then
		local mod = skinFolder and skinFolder:FindFirstChild(species)
		local ok, d = false, nil
		if mod then
			ok, d = pcall(require, mod)
		end
		if ok and type(d) == "table" and d.v then
			local verts = {}
			local i = 1
			while i <= #d.v do
				local n = d.v[i]
				local bi, w, l, ws = {}, {}, {}, 0
				for k = 0, n - 1 do
					local q = i + 1 + k * 5
					bi[k + 1], w[k + 1], l[k + 1] = d.v[q], d.v[q + 1], Vector3.new(d.v[q + 2], d.v[q + 3], d.v[q + 4])
					ws += d.v[q + 1]
				end
				for k = 1, n do
					w[k] /= ws -- (weights were rounded: they must add up to 1 exactly)
				end
				verts[#verts + 1] = { bi, w, l }
				i += 1 + n * 5
			end
			local isEnd = {}
			for bi, name in ipairs(d.b) do
				local n = name:lower()
				for _, w in ipairs(END_WORDS) do
					if n:find(w) then
						isEnd[bi] = true
						break
					end
				end
			end
			local isHead = {}
			for bi, name in ipairs(d.b) do
				local n = name:lower()
				for _, w in ipairs(HEAD_WORDS) do
					if not isEnd[bi] and n:find(w) then
						isHead[bi] = true
						break
					end
				end
			end
			-- (each point: body, head or end, by how much of it each kind of bone moves - a lion's flank is moved mostly
			-- by its shoulder / hip bones, so "the bone that moves it most" left almost nothing as its body)
			local cls = {}
			for vi, v in ipairs(verts) do
				local we, wh = 0, 0
				for k, b in ipairs(v[1]) do
					if isEnd[b] then
						we += v[2][k]
					elseif isHead[b] then
						wh += v[2][k]
					end
				end
				local wb = 1 - we - wh
				cls[vi] = (we >= wb and we >= wh) and "end" or (wh > wb) and "head" or "body"
			end
			skinData[species] = { bones = d.b, verts = verts, isEnd = isEnd, isHead = isHead, cls = cls }
		else
			skinData[species] = false
		end
	end
	return skinData[species] or nil
end

-- (what the rays skip: animals, bodies, players, arrows - refreshed once a second)
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
groundParams.IgnoreWater = true
groundParams.RespectCanCollide = true
local wetParams = RaycastParams.new()
wetParams.FilterType = Enum.RaycastFilterType.Exclude
wetParams.IgnoreWater = false
wetParams.RespectCanCollide = true
local FLOAT = 0.3 -- (a dead body on water: this much of its lying height under the surface)
local ignoreAt, ignoreFor = -10, nil
-- (a body already in the list - an animal, a dead one - needs no new one: it was rebuilt for every animal measured,
-- every time, 2026-11-29)
local function covered(m)
	return (m.Parent == workspace and m.Name:sub(1, 4) == "SKM_") or (m.Parent ~= nil and m.Parent.Name == "AnimalCorpses")
end
local function refreshIgnore(model)
	if os.clock() - ignoreAt < 1 and (ignoreFor == model or covered(model)) then
		return
	end
	ignoreAt = os.clock()
	local list = {}
	for _, m in ipairs(workspace:GetChildren()) do
		if m:IsA("Model") and (m.Name:sub(1, 4) == "SKM_" or m:FindFirstChildOfClass("Humanoid")) then
			table.insert(list, m)
		elseif m.Name == "AnimalCorpses" or m.Name == "BowFx" or m.Name == "StuckArrows" then
			table.insert(list, m)
		end
	end
	table.insert(list, model) -- (and always the body being measured itself)
	ignoreFor = model
	groundParams.FilterDescendantsInstances = list
	wetParams.FilterDescendantsInstances = list
end

local boneMaps = setmetatable({}, { __mode = "k" })
local lastLook = setmetatable({}, { __mode = "k" }) -- (the last measurement: what it rests on, and its body's lowest point)
-- (reach: how far under its points the ground is looked for - MAX_FIX unless given. wet: a dead body - water under it
-- is a surface it floats on, not "swimming, leave it")
function M.gap(model, species, lying, sinkMul, reach, wet)
	lastLook[model] = nil -- (nothing measured yet: never an old measurement taken for this one)
	reach = reach or MAX_FIX
	sinkMul = sinkMul or 1 -- (dead bodies: their legs may go deeper - a dead cow with its legs in the grass, not one in the air)
	species = species or model:GetAttribute("Species") or model.Name
	local d = load(species)
	if not d then
		return nil
	end
	refreshIgnore(model)
	local map = boneMaps[model]
	if not map or map.d ~= d then
		local byName = {}
		for _, b in ipairs(model:GetDescendants()) do
			if b:IsA("Bone") then
				byName[b.Name] = b
			end
		end
		map = { d = d, bones = {} }
		for i, name in ipairs(d.bones) do
			map.bones[i] = byName[name] or false
		end
		boneMaps[model] = map
	end
	local cfs = {}
	for i, b in ipairs(map.bones) do
		if not b or not b.Parent then
			boneMaps[model] = nil -- (not all streamed in yet: look again next time)
			return nil
		end
		cfs[i] = b.TransformedWorldCFrame
	end
	local sc = 1
	local ref = refScales[species]
	if ref and ref > 0 then
		local ok, s = pcall(function()
			return model:GetScale()
		end)
		if ok and s then
			sc = s / ref
		end
	end
	-- (its skin as drawn now)
	local pts, lo, hi, lowestI = {}, math.huge, -math.huge, nil
	for vi, v in ipairs(d.verts) do
		local bi, w, l = v[1], v[2], v[3]
		local p = Vector3.zero
		for k = 1, #bi do
			p += (cfs[bi[k]] * (l[k] * sc)) * w[k]
		end
		pts[vi] = p
		if p.Y < lo then
			lo, lowestI = p.Y, vi
		end
		if p.Y > hi then
			hi = p.Y
		end
	end
	if not lowestI then
		return nil
	end
	-- (its low points: the lowest third of it (lying: two thirds, to take in its body), spread out - on a slope the low
	-- side and the high side both count; lying, every low point of its body is looked under, they are few)
	local band = lo + math.max((hi - lo) * (lying and 0.65 or 0.3), 0.3)
	local others, body = { lowestI }, {}
	for vi, p in ipairs(pts) do
		if p.Y <= band then
			if lying and d.cls[vi] == "body" then
				table.insert(body, vi)
			else
				table.insert(others, vi)
			end
		end
	end
	local look = {}
	local step = math.max(1, math.floor(#others / SAMPLES))
	for i = 1, #others, step do
		table.insert(look, others[i])
	end
	local bstep = math.max(1, math.floor(#body / (SAMPLES * 2)))
	for i = 1, #body, bstep do
		table.insert(look, body[i])
	end
	-- (water under its lowest point: it swims / wades - not for this)
	do
		local from = pts[lowestI] + Vector3.new(0, 2, 0)
		local dry = workspace:Raycast(from, Vector3.new(0, -(2 + reach + 2), 0), groundParams)
		local wetHit = workspace:Raycast(from, Vector3.new(0, -(2 + reach + 2), 0), wetParams)
		if wetHit and wetHit.Material == Enum.Material.Water and (not dry or wetHit.Position.Y > dry.Position.Y + 0.05) then
			-- (a dead body over the water, not in it, floats on it - below)
			if not wet or wetHit.Position.Y > pts[lowestI].Y then
				return nil
			end
		end
	end
	local floatDepth = (hi - lo) * FLOAT
	local gap, bodyGap, endGap, headGap
	local supP, bodP, headP, endP
	local bodyList = {}
	for _, vi in ipairs(look) do
		local p = pts[vi]
		local from = p + Vector3.new(0, 2, 0)
		local hit = workspace:Raycast(from, Vector3.new(0, -(2 + reach + 2), 0), wet and wetParams or groundParams)
		if hit then
			local g = p.Y - (hit.Position.Y - (wet and hit.Material == Enum.Material.Water and floatDepth or 0))
			if not gap or g < gap then
				gap, supP = g, p
			end
			local c = d.cls[vi]
			if c == "end" then
				if not endGap or g < endGap then
					endP = p
				end
				endGap = math.min(endGap or math.huge, g)
			elseif c == "head" then
				if not headGap or g < headGap then
					headP = p
				end
				headGap = math.min(headGap or math.huge, g)
			else
				if not bodyGap or g < bodyGap then
					bodP = p
				end
				bodyGap = math.min(bodyGap or math.huge, g)
				table.insert(bodyList, { p, g })
			end
		end
	end
	-- (what stops it going lower: its head or a leg / the tail at the most they may go into the ground)
	local endLimit = endGap and endGap + math.max(SINK * sc, (hi - lo) * 0.35) * sinkMul
	local headLimit = headGap and headGap + HEAD_SINK * sc
	lastLook[model] = { gap = gap, bodyGap = bodyGap, bodP = bodP, headP = headP, endP = endP, headLimit = headLimit, endLimit = endLimit, bodyList = bodyList, headGap = headGap, endGap = endGap }
	if lying and bodyGap and gap then
		-- (its trunk onto the ground - unless that would push a leg / the tail deeper than SINK, or its head deeper
		-- than HEAD_SINK, into it)
		return math.max(gap, math.min(bodyGap, (endGap or bodyGap) + math.max(SINK * sc, (hi - lo) * 0.35) * sinkMul, -- (a big animal's legs are longer)
			 (headGap or bodyGap) + HEAD_SINK * sc))
	end
	return gap
end

-- a dead body propped up on something - its tusks, head, a leg - with its trunk hanging in the air (a dead elephant
-- lay on its head and tusks, the body high up): it tips over that point until the trunk comes down, as a body would
-- fall - at most 25 degrees a go, a few goes. Moves the model; returns how far it turned (radians).
-- a dead body on a slope lies along it (2026-11-27: kept level, the uphill end - a male elephant's head - touched first
-- and held the rest up, its trunk 3.2 studs in the air): the ground under its trunk's low points is fitted with a plane
-- and the body turned so its up follows that ground's up, about the middle of those points - at most SLOPE_MAX degrees;
-- a body on flat ground (under SLOPE_MIN) is left as it is. Moves the model; returns how far it turned (radians).
local SLOPE_MIN, SLOPE_MAX = math.rad(3), math.rad(65) -- (65: a dead pigeon on a steep hill lay level, out of it)
local FIT_GAP = 3
function M.slope(model, species)
	M.gap(model, species, true, 2.2, nil, true)
	local s = lastLook[model]
	-- (only where the ground is close under its trunk - points over a drop would make any edge look like a steep slope)
	local list = {}
	for _, q in ipairs(s and s.bodyList or {}) do
		if q[2] < FIT_GAP then
			table.insert(list, q)
		end
	end
	if #list < 6 then
		return 0
	end
	-- (the ground under each low point of its trunk; a plane y = a x + b z + c through them)
	local cx, cy, cz = 0, 0, 0
	for _, q in ipairs(list) do
		cx, cy, cz = cx + q[1].X, cy + q[1].Y - q[2], cz + q[1].Z
	end
	cx, cy, cz = cx / #list, cy / #list, cz / #list
	local sxx, sxz, szz, sxy, szy = 0, 0, 0, 0, 0
	for _, q in ipairs(list) do
		local x, y, z = q[1].X - cx, q[1].Y - q[2] - cy, q[1].Z - cz
		sxx, sxz, szz, sxy, szy = sxx + x * x, sxz + x * z, szz + z * z, sxy + x * y, szy + z * y
	end
	local det = sxx * szz - sxz * sxz
	if det < 1e-6 or sxx + szz < #list * 0.06 then
		return 0 -- (its trunk's points too close together to tell a slope)
	end
	local a = (sxy * szz - szy * sxz) / det
	local b = (szy * sxx - sxy * sxz) / det
	local n = Vector3.new(-a, 1, -b).Unit
	local angle = math.acos(math.clamp(n.Y, -1, 1))
	if angle < SLOPE_MIN then
		return 0
	end
	local axis = Vector3.yAxis:Cross(n)
	if axis.Magnitude < 1e-4 then
		return 0
	end
	angle = math.min(angle, SLOPE_MAX)
	local about = CFrame.new(cx, cy, cz)
	local turn = about * CFrame.fromAxisAngle(axis.Unit, angle) * about:Inverse()
	model:PivotTo(turn * model:GetPivot())
	-- (none of its trunk left in the slope it was fitted to - the gap's own rays start only 2 studs above a point, too
	-- close to see one deeper in)
	local sunk = 0
	for _, q in ipairs(list) do
		local p = turn * q[1]
		sunk = math.max(sunk, cy + a * (p.X - cx) + b * (p.Z - cz) - p.Y)
	end
	if sunk > 0.01 then
		model:PivotTo(model:GetPivot() + Vector3.yAxis * sunk)
	end
	return angle
end

-- a dead body still hanging after lying along the slope - held up by its legs / head at a slope's edge, its trunk over
-- the drop - slides down the slope SLIDE_STEP studs at a time, dropping onto what is under it (looked for FALL_REACH
-- studs down), until its trunk rests on the ground - at most SLIDE_MAX studs. Moves the model; returns how far.
local SLIDE_STEP, SLIDE_MAX, FALL_REACH, HANG, EDGE_DROP = 0.75, 24, 40, 0.3, 2
-- (a point inside solid terrain: the 4-stud voxel round it full and not water)
local function inRock(p)
	local ok, m, o = pcall(function()
		return workspace.Terrain:ReadVoxels(Region3.new(p, p):ExpandToGrid(4), 4)
	end)
	return ok and m[1] and m[1][1] and m[1][1][1] ~= Enum.Material.Air and m[1][1][1] ~= Enum.Material.Water and o[1][1][1] > 0.9
end
function M.slide(model, species)
	local moved, buried = 0, false
	while true do
		local g = M.gap(model, species, true, 2.2, FALL_REACH, true)
		if g and math.abs(g) > 0.02 then
			model:PivotTo(model:GetPivot() - Vector3.yAxis * g)
		end
		M.gap(model, species, true, 2.2, FALL_REACH, true)
		local s = lastLook[model]
		if moved >= SLIDE_MAX or not (s and s.bodyGap and #s.bodyList > 0) then
			break
		end
		-- (resting - unless, having slid off an edge, part of it is inside the cliff it came down)
		buried = false
		if moved > 0 then
			local step = math.max(1, math.floor(#s.bodyList / 12))
			for i = 1, #s.bodyList, step do
				if inRock(s.bodyList[i][1]) then
					buried = true
					break
				end
			end
		end
		if s.bodyGap < HANG and not buried then
			break
		end
		-- (downhill under the middle of its trunk: the ground a little each way - nothing there counts as far below)
		local c = Vector3.zero
		for _, q in ipairs(s.bodyList) do
			c += q[1]
		end
		c /= #s.bodyList
		local function groundAt(x, z)
			local hit = workspace:Raycast(Vector3.new(x, c.Y + 3, z), Vector3.new(0, -(3 + FALL_REACH), 0), wetParams)
			return hit and hit.Position.Y or c.Y - FALL_REACH
		end
		-- (something under the middle of its trunk: it lies there - only a body over an edge slides on)
		local bottom = math.huge
		for _, q in ipairs(s.bodyList) do
			bottom = math.min(bottom, q[1].Y)
		end
		if not buried and bottom - groundAt(c.X, c.Z) < EDGE_DROP then
			break
		end
		local d = 1.5
		local dir = Vector3.new(groundAt(c.X - d, c.Z) - groundAt(c.X + d, c.Z), 0, groundAt(c.X, c.Z - d) - groundAt(c.X, c.Z + d))
		if dir.Magnitude < 0.1 then
			break -- (flat under it: nowhere to slide)
		end
		model:PivotTo(model:GetPivot() + dir.Unit * SLIDE_STEP)
		moved += SLIDE_STEP
	end
	return moved
end

function M.tip(model, species)
	-- (on a slope: along it first - and off its edge if it still hangs there)
	local turned = M.slope(model, species)
	if M.slide(model, species) > 0 then
		-- (slid: counted as a turn too - the body is then eased there, not jumped)
		turned = math.max(turned + M.slope(model, species), 0.05)
	end
	for _ = 1, 5 do
		-- (down as far as it may go first)
		local g = M.gap(model, species, true, 2.2, nil, true)
		if g and math.abs(g) > 0.02 then
			model:PivotTo(model:GetPivot() - Vector3.yAxis * g)
		end
		M.gap(model, species, true, 2.2, nil, true)
		local s = lastLook[model]
		if not (s and s.bodP and s.bodyGap and #s.bodyList > 0) then
			break
		end
		-- (where it rests: its trunk if that touches - else what holds the trunk up, the head or a leg at its limit)
		local A, aGap
		if s.bodyGap < 0.3 then
			A, aGap = s.bodP, s.bodyGap
		elseif s.headLimit and (not s.endLimit or s.headLimit <= s.endLimit) then
			A, aGap = s.headP, s.headGap
		else
			A, aGap = s.endP, s.endGap
		end
		if not A then
			break
		end
		-- (the other end of its trunk: the lowest trunk point well away from there - lying slanted, a dead elephant's
		-- chest was down and its hindquarters a few studs in the air)
		local far = 0
		for _, q in ipairs(s.bodyList) do
			far = math.max(far, Vector3.new(q[1].X - A.X, 0, q[1].Z - A.Z).Magnitude)
		end
		local B, bGap
		for _, q in ipairs(s.bodyList) do
			local d = Vector3.new(q[1].X - A.X, 0, q[1].Z - A.Z).Magnitude
			if d >= far * 0.45 and (not bGap or q[2] < bGap) then
				B, bGap = q[1], q[2]
			end
		end
		if not B then
			break
		end
		local rise = bGap - math.max(aGap, 0)
		local across = Vector3.new(B.X - A.X, 0, B.Z - A.Z)
		if rise < 0.3 or across.Magnitude < 1 then
			break -- (lies flat enough)
		end
		local angle = math.min(math.atan2(rise, across.Magnitude), math.rad(25))
		local axis = across.Unit:Cross(Vector3.yAxis)
		local rot = CFrame.fromAxisAngle(axis, angle)
		if (rot * (B - A)).Y > (B - A).Y then
			rot = CFrame.fromAxisAngle(axis, -angle)
		end
		local about = CFrame.new(A)
		model:PivotTo(about * rot * about:Inverse() * model:GetPivot())
		turned += angle
	end
	return turned
end

local live = setmetatable({}, { __mode = "k" })
function M.offset(model, species)
	local now = os.clock()
	local s = live[model]
	if not s then
		-- (each animal's check at its own moment - all at once, every CHECK s, was a stutter - 2026-11-29)
		s = { off = 0, goal = 0, at = now - math.random() * CHECK, last = now, still = 0 }
		live[model] = s
	end
	local dt = math.min(now - s.last, 0.1)
	s.last = now
	if now - s.at >= CHECK then
		local span = now - s.at
		s.at = now
		local pos = model:GetPivot().Position
		local moved = s.p and Vector3.new(pos.X - s.p.X, 0, pos.Z - s.p.Z).Magnitude or math.huge
		s.p = pos
		if moved <= STILL_SPEED * span then
			s.still += span
		else
			s.still = 0
			s.goal = 0
		end
		local cam = workspace.CurrentCamera
		if s.still >= STILL_FOR and cam and (cam.CFrame.Position - pos).Magnitude < CAMERA_RANGE then
			-- (what is measured is drawn with the correction already in: take out what is left)
			local doing = tostring(model:GetAttribute("Doing") or ""):lower()
			local lying = false
			for _, w in ipairs(LYING_WORDS) do
				if doing:find(w) then
					lying = true
					break
				end
			end
			if not lying and doing:find("rest") and not doing:find("stand") then
				lying = true
			end
			local sp = species or model:GetAttribute("Species") or model.Name
			if skinData[sp] == nil and now - lastSkinLoad < 0.05 then
				s.at = now - CHECK + 0.05 -- (another species' skin was just loaded: this one's turn comes in a moment)
			else
				if skinData[sp] == nil then
					lastSkinLoad = now
				end
				local g = M.gap(model, species, lying)
				-- (what it found, on this screen only - to look at in a test: GroundGap = hanging this far, GroundFix = moved)
				model:SetAttribute("GroundGap", g and math.floor(g * 1000 + 0.5) / 1000 or -99)
				if g and math.abs(g) > 0.03 then
					s.goal = math.clamp(s.off - g, -MAX_FIX, 0) -- (down onto the ground; never lifted above where its script put it)
				end
			end
		end
	end
	if now - (s.shown or 0) > 1 then
		s.shown = now
		model:SetAttribute("GroundFix", math.floor(s.off * 1000 + 0.5) / 1000)
		model:SetAttribute("GroundStill", math.floor(s.still * 10 + 0.5) / 10)
	end
	s.off += (s.goal - s.off) * math.min(1, dt * EASE)
	if math.abs(s.off - s.goal) < 0.002 then
		s.off = s.goal
	end
	return s.off
end

return M