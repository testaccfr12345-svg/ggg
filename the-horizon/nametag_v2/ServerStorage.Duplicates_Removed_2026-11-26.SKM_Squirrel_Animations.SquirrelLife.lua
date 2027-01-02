local RunService = game:GetService("RunService")
-- (shot from far away: it runs off and settles somewhere new - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local model = script.Parent
local body = model:WaitForChild("Squirrel")
local terrain = workspace.Terrain

local FOOT_UP = 0.59
local FOOT_BACK = 0.8
local HOME_RANGE = 22
local TREE_RANGE = 70
local TREE_WORDS = { "tree", "bark", "trunk", "birch", "maple", "pine", "oak", "spruce", "willow", "palm" }
local WALK_SPEED = 2.4
local DASH_SPEED = 9
local FLEE_SPEED = 17
local CLIMB_SPEED = 6
local CLIMB_FLEE_SPEED = 11
local DESCEND_SPEED = 4
local BRANCH_SPEED = 3
local ALERT_RANGE = 20
local FLEE_RANGE = 8
local WALK_AT_RANGE = 10
local RUN_AT_RANGE = 18
local CROUCH_ALERT_RANGE = 9
local CROUCH_FLEE_RANGE = 4.5
local CROUCH_SPEED = 9
local TREE_SAFE_HEIGHT = 6
local GROUND_TIME_MIN, GROUND_TIME_MAX = 30, 80
local PERCH_TIME_MIN, PERCH_TIME_MAX = 30, 120
local REST_IN_TREE_CHANCE = 0.65
local PERCH_MAX_OUT = 3.2
local PERCH_FLAT = 0.65
local PERCH_HALF = 0.3
local PERCH_MAX_SLOPE = 0.75


local rng = Random.new()

-- ============================================================================================
-- SOUNDS (2026-11-21, made with ElevenLabs - files in "Sounds/Squirrel", measured against a real grey squirrel: its
-- alarm calls are short "kuk" barks (0.1-0.15 s, strongest at ~2.1-2.4 kHz, one every 0.5-0.7 s) running into longer
-- "quaa" calls (0.35-0.45 s, same pitch); ids are the uploaded Roblox audio, "rbxassetid://0" = not uploaded yet:
-- skipped). start / stop = the part of the file that is the sound, vol = loudness (vol * 0.5 is used), rate = played
-- faster / slower. A sharp alarm bark as it bolts, scolding (kuk-kuk-kuk) from the branch at someone close, a
-- squeal when hit, the claws scrabbling on the bark as it climbs, nibbling as it eats. One voice at a time: a voice
-- that cuts in stops the old one first.
-- ============================================================================================
local SQUIRREL_SOUNDS = {
	scold = { { id = "rbxassetid://0", start = 0.08, stop = 1.42, vol = 2.4, rate = 1.2 }, { id = "rbxassetid://0", start = 0.08, stop = 2.26, vol = 2.2, rate = 1.12 }, { id = "rbxassetid://0", start = 0.24, stop = 2.14, vol = 2.4 } },
	alarm = { { id = "rbxassetid://0", start = 0.06, stop = 0.56, vol = 3 }, { id = "rbxassetid://0", start = 0.48, stop = 0.68, vol = 3 }, { id = "rbxassetid://0", start = 0.12, stop = 0.74, vol = 3 } },
	hurt = { { id = "rbxassetid://78833631495290", start = 0.06, stop = 0.36, vol = 3 }, { id = "rbxassetid://116076142264385", start = 0.02, stop = 0.38, vol = 2 }, { id = "rbxassetid://76261448195118", start = 0.02, stop = 0.32, vol = 2.6 } },
	claws = { { id = "rbxassetid://0", start = 0.26, stop = 0.9, vol = 12 }, { id = "rbxassetid://0", start = 0.22, stop = 0.9, vol = 12 } },
	nibble = { { id = "rbxassetid://116491298332148", start = 0.14, stop = 1.36, vol = 5 }, { id = "rbxassetid://0", start = 0.22, stop = 1.4, vol = 8 } },
}
-- how far each carries (studs): the scolding carries well (it is meant to be heard)
local SQUIRREL_SOUND_RANGE = { scold = 70, alarm = 55, hurt = 55, claws = 26, nibble = 16 }
-- the voice: one at a time (hurt > alarm > scold); the claws and the nibbling go alongside
local SQUIRREL_VOICE = { hurt = 3, alarm = 2, scold = 1 }

local function isWater(p)
	local corner = Vector3.new(math.floor(p.X / 4) * 4, math.floor(p.Y / 4) * 4, math.floor(p.Z / 4) * 4)
	local materials = terrain:ReadVoxels(Region3.new(corner, corner + Vector3.new(4, 4, 4)), 4)
	return materials[1][1][1] == Enum.Material.Water
end

local function damp(current, goal, sharpness, dt)
	return current + (goal - current) * (1 - math.exp(-sharpness * dt))
end

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function flatOf(v)
	local flat = Vector3.new(v.X, 0, v.Z)
	return flat.Magnitude > 0.001 and flat.Unit or Vector3.new(0, 0, -1)
end

local function flatDist(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function signedAngle(from, to)
	return math.atan2(from:Cross(to).Y, from:Dot(to))
end

local function turnToward(current, desired, maxAngle)
	local angle = signedAngle(current, desired)
	return CFrame.Angles(0, math.clamp(angle, -maxAngle, maxAngle), 0):VectorToWorldSpace(current)
end

local function rotateFlat(v, angle)
	return CFrame.Angles(0, angle, 0):VectorToWorldSpace(v)
end

local function angleDiff(a, b)
	return (b - a + math.pi) % (math.pi * 2) - math.pi
end

local allBones = {}
for _, bone in ipairs(body:GetDescendants()) do
	if bone:IsA("Bone") then
		allBones[bone.Name] = bone
	end
end

local rig = {}
for name, bone in pairs(allBones) do
	local rest = body.CFrame:ToObjectSpace(bone.WorldCFrame)
	rig[name] = {
		side = rest:VectorToObjectSpace(Vector3.xAxis),
		up = rest:VectorToObjectSpace(Vector3.yAxis),
	}
end

local clips = {}
do
	local folder = model:WaitForChild("SquirrelClips", 10)
	if folder then
		for _, ms in ipairs(folder:GetChildren()) do
			if ms:IsA("ModuleScript") then
				local ok, clip = pcall(require, ms)
				if ok and clip then
					local frames = {}
					for boneName, nums in pairs(clip.data) do
						local list = {}
						for i = 1, #nums, 7 do
							table.insert(list, CFrame.new(nums[i], nums[i + 1], nums[i + 2], nums[i + 3], nums[i + 4], nums[i + 5], nums[i + 6]))
						end
						frames[boneName] = list

					end
					clips[ms.Name] = { length = clip.length, loop = clip.loop, count = clip.frames, frames = frames }
				end
			end
		end
	end
end
local hasClips = clips.Idle ~= nil and clips.Walk ~= nil and clips.Run ~= nil

local function sampleClip(clip, t, out, weight)
	local length = clip.length
	if clip.loop then
		t = t % length
	else
		t = math.clamp(t, 0, length)
	end
	local f = (t / length) * (clip.count - 1)
	local i0 = math.floor(f)
	local k = f - i0
	for boneName, list in pairs(clip.frames) do
		local cf
		if #list == 1 then
			cf = list[1]
		else
			local a = list[math.clamp(i0 + 1, 1, #list)]
			local b = list[math.clamp(i0 + 2, 1, #list)]
			cf = a:Lerp(b, k)
		end
		if weight >= 1 or not out[boneName] then
			out[boneName] = cf
		else
			out[boneName] = out[boneName]:Lerp(cf, weight)
		end
	end
end

local TAIL_BONES = { "Tail0_M", "Tail1_M", "Tail2_M", "Tail3_M", "Tail4_M" }
local TAIL_CLIMB_BEND = { 0.45, 0.36, 0.27, 0.18, 0.1 }
local idleTail = {}
if clips.Idle then
	local tmp = {}
	sampleClip(clips.Idle, 0.3, tmp, 1)
	for _, n in ipairs(TAIL_BONES) do
		idleTail[n] = tmp[n]
	end
end

local anim = { name = "Idle", t = 0, speed = 1, prevName = nil, prevT = 0, prevSpeed = 0, fade = 1, fadeTime = 0.3, loopFrom = nil, loopTo = nil }

local function playClip(name, speed, fadeTime, startT)
	if not clips[name] then
		return
	end
	anim.loopFrom, anim.loopTo = nil, nil
	if anim.name == name and not startT then
		anim.speed = speed
		return
	end
	anim.prevName, anim.prevT, anim.prevSpeed = anim.name, anim.t, anim.speed
	anim.name, anim.t, anim.speed = name, startT or 0, speed
	anim.fade, anim.fadeTime = 0, math.max(fadeTime, 0.01)
end

local function clipPose(dt)
	anim.t += dt * anim.speed
	if anim.loopFrom and anim.t > anim.loopTo then
		anim.prevName, anim.prevT, anim.prevSpeed = anim.name, anim.loopTo, 0
		anim.t = anim.loopFrom + (anim.t - anim.loopTo)
		anim.fade, anim.fadeTime = 0, 0.9
	end
	anim.prevT += dt * anim.prevSpeed
	anim.fade = math.min(1, anim.fade + dt / anim.fadeTime)
	local out = {}
	if not hasClips then
		return out
	end
	if anim.fade < 1 and anim.prevName and clips[anim.prevName] then
		sampleClip(clips[anim.prevName], anim.prevT, out, 1)
		sampleClip(clips[anim.name], anim.t, out, smooth(anim.fade))
	else
		sampleClip(clips[anim.name], anim.t, out, 1)
	end
	return out
end

local SIT_FROM, SIT_TO = 3.0, 6.4

local function sitUp(fadeTime)
	if clips.Idle2 then
		playClip("Idle2", 1, fadeTime or 0.3, SIT_FROM)
		anim.loopFrom, anim.loopTo = SIT_FROM, SIT_TO
	end
end

local start = body.Position

do
	local player = Players.LocalPlayer
	if player then
		task.spawn(function()
			pcall(function()
				player:RequestStreamAroundAsync(start, 10)
			end)
		end)
	end
	local probe = RaycastParams.new()
	probe.FilterType = Enum.RaycastFilterType.Exclude
	probe.FilterDescendantsInstances = { model }
	-- with streaming the terrain can arrive after this script starts; wait for the ground right under the body,
	-- not just anything below (the baseplate under the island would count and the animal would map an empty world)
	local deadline = os.clock() + 20
	while os.clock() < deadline do
		local hit = workspace:Raycast(start + Vector3.new(0, 5, 0), Vector3.new(0, -60, 0), probe)
		if hit and hit.Position.Y > start.Y - 8 then
			break
		end
		task.wait(0.3)
	end
end

local solidParams = RaycastParams.new()
solidParams.FilterType = Enum.RaycastFilterType.Exclude
solidParams.IgnoreWater = true
solidParams.RespectCanCollide = true
local filterAge = 1

local function refreshFilter(dt)
	filterAge += dt
	if filterAge < 1 then
		return
	end
	filterAge = 0
	local ignore = { model }
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	solidParams.FilterDescendantsInstances = ignore
end
refreshFilter(1)

local function groundAt(x, z, fromY)
	local hit = workspace:Raycast(Vector3.new(x, fromY + 1.2, z), Vector3.new(0, -4, 0), solidParams)
	if hit then
		return hit.Position.Y, hit
	end
	return nil, nil
end

local function standable(x, z, fromY)
	local g, hit = groundAt(x, z, fromY)
	if not g or hit.Normal.Y < 0.6 or math.abs(g - fromY) > 1.6 then
		return false
	end
	if isWater(Vector3.new(x, g + 0.3, z)) or isWater(Vector3.new(x, g + 1.6, z)) then

		return false
	end
	return true, g, hit
end

-- ===== tree mapping =====

local function fitCircle(pts)
	local n = #pts
	local sx, sz = 0, 0
	for _, p in ipairs(pts) do
		sx += p.X
		sz += p.Z
	end
	local mx, mz = sx / n, sz / n
	local suu, svv, suv, suuu, svvv, suvv, svuu = 0, 0, 0, 0, 0, 0, 0
	for _, p in ipairs(pts) do
		local u, v = p.X - mx, p.Z - mz
		suu += u * u
		svv += v * v
		suv += u * v
		suuu += u * u * u
		svvv += v * v * v
		suvv += u * v * v
		svuu += v * u * u
	end
	local det = suu * svv - suv * suv
	local uc, vc = 0, 0
	if math.abs(det) > 1e-9 then
		local b1 = 0.5 * (suuu + suvv)
		local b2 = 0.5 * (svvv + svuu)
		uc = (b1 * svv - b2 * suv) / det
		vc = (b2 * suu - b1 * suv) / det
	end
	local c = Vector3.new(mx + uc, 0, mz + vc)
	local rs, maxDev = 0, 0
	for _, p in ipairs(pts) do
		rs += Vector3.new(p.X - c.X, 0, p.Z - c.Z).Magnitude
	end
	local r = rs / n
	for _, p in ipairs(pts) do
		maxDev = math.max(maxDev, math.abs(Vector3.new(p.X - c.X, 0, p.Z - c.Z).Magnitude - r))
	end
	return c, r, maxDev
end

local function ring(params, center, y, reach, count)
	local pts = {}
	for a = 0, count - 1 do
		local ang = a * math.pi * 2 / count
		local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
		local hit = workspace:Raycast(Vector3.new(center.X, y, center.Z) + dir * reach, -dir * reach, params)
		if hit then
			table.insert(pts, hit.Position)
		end
	end
	return pts
end

local function crawl(params, p, n, target, maxSteps)
	local STEP = 0.18
	local route = { { p = p, n = n } }
	local bestDist = (target - p).Magnitude
	local stall = 0
	for _ = 1, maxSteps do
		local t = target - p
		if t.Magnitude < 0.45 then
			return route, true
		end
		local tan = t - n * t:Dot(n)
		if tan.Magnitude < 1e-3 then
			return route, false
		end
		tan = tan.Unit
		local moved = false
		local block = workspace:Raycast(p + n * 0.15, tan * (STEP + 0.12), params)
		if block and block.Normal:Dot(n) < 0.9 then
			p, n = block.Position, (n + block.Normal).Unit
			moved = true
		else
			local hit = workspace:Raycast(p + tan * STEP + n * 0.35, -n * 0.9, params)
			if hit then
				p = hit.Position
				n = (n * 0.4 + hit.Normal * 0.6).Unit
				moved = true
			else
				local hit2 = workspace:Raycast(p + tan * STEP - n * 0.35, -tan * (STEP + 0.4), params)
				if hit2 then
					p = hit2.Position
					n = (n * 0.3 + hit2.Normal * 0.7).Unit
					moved = true
				end
			end
		end
		if not moved then
			return route, false
		end
		table.insert(route, { p = p, n = n })
		local d = (target - p).Magnitude
		if d < bestDist - 0.02 then
			bestDist = d
			stall = 0
		else
			stall += 1
		end
		if stall > 40 then
			return route, false
		end
	end
	return route, false
end

local function smoothRoute(route, params)
	local out = {}
	local acc = 0
	local last = nil
	for i, r in ipairs(route) do
		if i == 1 or i == #route then
			table.insert(out, r)
			last = r.p
		else
			acc = (r.p - last).Magnitude
			if acc >= 0.3 then
				table.insert(out, r)
				last = r.p
			end
		end
	end
	local raw = table.clone(out)
	for _ = 1, 2 do
		for i = 2, #out - 1 do
			local a, b, c = out[i - 1], out[i], out[i + 1]
			out[i] = { p = b.p:Lerp((a.p + c.p) / 2, 0.35), n = (a.n + b.n * 2 + c.n).Unit }
		end
	end
	if params then
		for i = 2, #out - 1 do
			local q = out[i]
			local hit = workspace:Raycast(q.p + q.n * 0.8, -q.n * 1.6, params)
			if hit and (hit.Position - q.p).Magnitude < 0.6 then
				out[i] = { p = hit.Position, n = q.n }
			else
				out[i] = raw[i]
			end
		end
	end
	return out
end

local function findRest(params, pts)
	local function top(p)
		local hit = workspace:Raycast(p + Vector3.new(0, 1.2, 0), Vector3.new(0, -2.2, 0), params)
		return hit and hit.Position or nil
	end
	local function supported(p)
		local t = top(p)
		return t ~= nil and math.abs(t.Y - p.Y) < 0.32
	end
	local best, bestScore
	for i = #pts, 2, -1 do
		local here = pts[i].p
		local back = pts[math.max(1, i - 3)].p
		local along = here - back
		if along.Magnitude > 0.05 and math.abs(along.Unit.Y) < PERCH_MAX_SLOPE then
			along = along.Unit
			local t = top(here)
			if t then
				local side = along:Cross(Vector3.yAxis)
				side = side.Magnitude > 0.05 and side.Unit or Vector3.xAxis
				local probe = t - Vector3.new(0, 0.12, 0)
				local a = workspace:Raycast(probe + side * 1.2, -side * 1.2, params)
				local b = workspace:Raycast(probe - side * 1.2, side * 1.2, params)
				if a and b then
					local w = (a.Position - b.Position):Dot(side)
					if w > 0.05 and w < 1.6 then
						local mid = (a.Position + b.Position) / 2
						t = top(Vector3.new(mid.X, t.Y, mid.Z)) or t
					end
				end
				local ok = true
				for _, k in ipairs({ -PERCH_HALF, -PERCH_HALF / 2, 0, PERCH_HALF / 2, PERCH_HALF }) do
					for _, sd in ipairs({ -0.06, 0.06 }) do
						if ok and not supported(t + along * k + side * sd) then
							ok = false
						end
					end
				end
				if ok then
					local score = t.Y - math.abs(along.Y) * 3 - (#pts - i) * 0.02
					if not bestScore or score > bestScore then
						bestScore, best = score, { pos = t, along = along, idx = i }
					end
				end
			end
		end
	end
	return best
end

local function mapTree(treeModel)
	local parts = {}
	for _, d in ipairs(treeModel:GetDescendants()) do
		if d:IsA("BasePart") and d.CanCollide and d.CanQuery then
			table.insert(parts, d)
		end
	end
	if #parts == 0 then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = parts
	local gParams = RaycastParams.new()
	gParams.FilterType = Enum.RaycastFilterType.Exclude
	gParams.FilterDescendantsInstances = { treeModel, model }
	gParams.IgnoreWater = true
	local cf, size
	if treeModel:IsA("Model") then
		cf, size = treeModel:GetBoundingBox()
	else
		cf, size = treeModel.CFrame, treeModel.Size
	end
	local lowest
	for _, p in ipairs(parts) do
		if not lowest or p.Position.Y - p.Size.Y / 2 < lowest.Position.Y - lowest.Size.Y / 2 then
			lowest = p
		end
	end
	local guess = Vector3.new(lowest.Position.X, 0, lowest.Position.Z)
	local g = workspace:Raycast(Vector3.new(guess.X, cf.Position.Y + size.Y, guess.Z), Vector3.new(0, -size.Y * 2, 0), gParams)
	local groundY = g and g.Position.Y or (cf.Position.Y - size.Y / 2)
	for _ = 1, 6 do
		local pts = ring(params, guess, groundY + 2, 8, 16)
		if #pts >= 3 then
			guess = fitCircle(pts)
		end
	end
	local center = guess
	local path = {}
	local lastR
	for h = 0.6, size.Y, 0.6 do
		local y = groundY + h
		local pts = ring(params, center, y, 6, 24)
		if #pts < 18 then
			break
		end
		local c, r, maxDev = fitCircle(pts)
		if h > 3 and (maxDev > 0.45 + r * 0.5 or (lastR and r > lastR * 1.6 + 0.2)) then
			break
		end
		if r < 0.15 or r > 3 or Vector3.new(c.X - center.X, 0, c.Z - center.Z).Magnitude > 0.8 then
			break
		end
		table.insert(path, { y = y, c = c, r = r, dev = maxDev })
		center = c
		lastR = r
	end
	if #path < 8 then
		return nil
	end
	do
		local rs = {}
		for i = 2, math.min(#path, 10) do
			table.insert(rs, path[i].r)
		end
		table.sort(rs)
		local rMed = rs[math.ceil(#rs / 2)]
		while #path > 8 do
			local last = path[#path]
			if last.r > rMed * 1.3 + 0.08 or last.dev > 0.22 then
				table.remove(path)
			else
				break
			end
		end
	end
	local leafBottom = math.huge
	for _, d in ipairs(treeModel:GetDescendants()) do
		if d:IsA("BasePart") and not (d.CanCollide and d.CanQuery) then
			leafBottom = math.min(leafBottom, d.Position.Y - d.Size.Y / 2)
		end
	end
	local tree = { model = treeModel, params = params, groundY = groundY, path = path, routes = {}, leafBottom = leafBottom < math.huge and leafBottom or nil }
	task.wait()
	-- branch surface samples above the fork
	local s = path[math.max(1, #path - 1)]
	local top = path[#path]
	local axis = Vector3.new(s.c.X, 0, s.c.Z)
	local nodes = {}
	for ix = -14, 14 do
		for iz = -14, 14 do
			local p = axis + Vector3.new(ix * 0.5, 0, iz * 0.5)
			local fromY = top.y + 14
			for _ = 1, 4 do
				local hit = workspace:Raycast(Vector3.new(p.X, fromY, p.Z), Vector3.new(0, -(fromY - (top.y - 3)), 0), params)
				if not hit then
					break
				end
				if hit.Normal.Y > PERCH_FLAT and hit.Position.Y > top.y - 1 and hit.Position.Y - groundY > 8 then
					table.insert(nodes, { p = hit.Position, n = hit.Normal })
				end
				fromY = hit.Position.Y - 0.6
			end
		end
		if ix % 4 == 0 then
			task.wait()
		end
	end
	local starts = {}
	for back = 1, 3 do
		local sb = path[math.max(1, #path - back)]
		for a = 0, 7 do
			local ang = a * math.pi / 4
			local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
			local hit = workspace:Raycast(Vector3.new(sb.c.X, sb.y, sb.c.Z) + dir * 3, -dir * 3, params)
			if hit then
				table.insert(starts, { p = hit.Position, n = hit.Normal, ang = ang, y = sb.y })
			end
		end
	end
	local good = {}
	local tried = 0
	for _, node in ipairs(nodes) do
		local target = node.p
		local bestRoute, bestScore, bestStart
		for _, st in ipairs(starts) do
			tried += 1
			local route, success = crawl(params, st.p, st.n, target, 200)
			if success then
				table.insert(route, { p = target, n = node.n })

				local minNy = 1
				for _, r in ipairs(route) do
					minNy = math.min(minNy, r.n.Y)
				end
				if minNy > -0.35 then
					local score = minNy - #route * 0.002
					if not bestScore or score > bestScore then
						bestScore, bestRoute, bestStart = score, route, st
					end
				end
			end
			if tried % 30 == 0 then
				task.wait()
			end
		end
		if bestRoute then
			local pts = smoothRoute(bestRoute, params)
			local restIdx = nil
			for i = #pts, 2, -1 do
				local q = pts[i]
				local c = s.c
				if Vector3.new(q.p.X - c.X, 0, q.p.Z - c.Z).Magnitude <= PERCH_MAX_OUT and q.n.Y > 0.55 then
					restIdx = i
					break
				end
			end
			if restIdx and restIdx >= 2 then
				local cut = {}
				for i = 1, restIdx do
					cut[i] = pts[i]
				end
				local rest = findRest(params, cut)
				if rest then
					local trimmed = {}
					for k = 1, rest.idx do
						trimmed[k] = cut[k]
					end
					table.insert(good, { perch = rest.pos, pts = trimmed, start = bestStart, rest = rest })
				end
			end
		end
	end
	table.sort(good, function(a, b)
		return a.perch.Y > b.perch.Y
	end)
	for _, gd in ipairs(good) do
		local far = true
		for _, k in ipairs(tree.routes) do
			if (k.perch - gd.perch).Magnitude < 2 then
				far = false
				break
			end
		end
		if far then
			table.insert(tree.routes, gd)
		end
		if #tree.routes >= 6 then
			break
		end
	end
	return tree
end

local function looksLikeTree(inst)
	local name = string.lower(inst.Name)
	for _, w in ipairs(TREE_WORDS) do
		if string.find(name, w, 1, true) then
			return true
		end
	end
	return false
end

local trees = {}
local treesReady = false

task.spawn(function()
	local found = {}
	local seen = {}
	for _, inst in ipairs(CollectionService:GetTagged("SquirrelTree")) do
		if not seen[inst] then
			seen[inst] = true
			table.insert(found, inst)
		end
	end
	for _, inst in ipairs(workspace:GetDescendants()) do
		if inst:IsA("Model") and inst ~= model and not seen[inst] and looksLikeTree(inst) then
			local ok, cf, size = pcall(function()
				return inst:GetBoundingBox()
			end)
			if ok and size.Y > 8 and flatDist(cf.Position, start) < TREE_RANGE then
				local parentTree = false
				local p = inst.Parent
				while p and p ~= workspace do
					if seen[p] then
						parentTree = true
						break
					end
					p = p.Parent
				end
				if not parentTree then
					seen[inst] = true
					table.insert(found, inst)
				end
			end
		end
	end
	for _, inst in ipairs(found) do
		local ok, tree = pcall(mapTree, inst)
		if ok and tree then
			table.insert(trees, tree)
		end
		task.wait()
	end
	treesReady = true
	model:SetAttribute("Trees", #trees)
end)

local function trunkAt(tree, y)
	local path = tree.path
	if y <= path[1].y then
		return path[1].c, path[1].r
	end
	for i = 1, #path - 1 do
		local a, b = path[i], path[i + 1]
		if y <= b.y then
			local k = (y - a.y) / (b.y - a.y)
			return a.c:Lerp(b.c, k), a.r + (b.r - a.r) * k
		end
	end
	local last = path[#path]
	return last.c, last.r
end

local function trunkSurface(tree, y, ang)
	local c, r = trunkAt(tree, y)
	for _, off in ipairs({ 0, 0.18, -0.18, 0.4, -0.4 }) do
		local dir = Vector3.new(math.cos(ang + off), 0, math.sin(ang + off))
		local reach = r + 1.5
		local hit = workspace:Raycast(Vector3.new(c.X, y, c.Z) + dir * reach, -dir * reach, tree.params)
		if hit and Vector3.new(hit.Position.X - c.X, 0, hit.Position.Z - c.Z).Magnitude < r + 0.45 then
			local n = Vector3.new(hit.Normal.X, hit.Normal.Y * 0.35, hit.Normal.Z)
			if n.Magnitude < 0.2 then
				n = dir
			end
			return hit.Position, (dir + n.Unit * 0.25).Unit
		end
	end
	return nil, nil
end

local function trunkUp(tree, y)
	local a = trunkAt(tree, y - 0.6)
	local b = trunkAt(tree, y + 0.6)
	local d = Vector3.new(b.X - a.X, 1.2, b.Z - a.Z)
	return d.Unit
end

-- ===== state =====

local localPlayer = Players.LocalPlayer
local position = start - Vector3.new(0, FOOT_UP, 0)
do
	local g = groundAt(start.X, start.Z, start.Y)
	if g then
		position = Vector3.new(start.X, g, start.Z)
	end
end
local home = position
local facing = flatOf(body.CFrame.LookVector)
local upVec = Vector3.yAxis
local fwdVec = facing
local smoothUp = Vector3.yAxis
local smoothFwd = facing
local speed = 0
local mode = "ground"
local state = "forage"
local stateTime = 0
local stateLeft = rng:NextNumber(10, 25)
local clock = 0
local action = "look"
local actionLeft = 1
local neckPitch, neckGoal = 0, 0
local headYaw, headYawGoal = 0, 0
local tailCurl, tailGoal = 0, 0
local tailFlick = 0
local flickT = -1
local flickWait = 0.4

local lower, lowerGoal = 0, 0
local moveTarget = nil
local tree = nil
local route = nil
local routeIdx = 1
local routeK = 0
local trunkY = 0
local trunkAng = 0
local climbGoalY = 0
local climbGoalAng = nil
local pauseLeft = 0
local pauseIn = 1.5
local threatRoot = nil
local safeTime = 0
local fleeDir = facing
local zigIn = 0
local zigSide = 1
local hopFrom, hopTo, hopT = nil, nil, 0
local lastDoing = nil
local mountFrom, mountTo, mountN, mountFwd, mountY, mountT = nil, nil, nil, nil, 0, 0
local routeFlee = false
local perchPos, perchUp = Vector3.zero, Vector3.yAxis
local perchAlong = Vector3.new(0, 0, -1)
local perchFace = perchAlong
local flipWait = 0



local peekIn, peekSide = 0, 0
local climbTail = 0
local renderRot = body.CFrame.Rotation
local lastFwdGood = facing


local renderPos = position
local groundTime = 0
local groundGoal = rng:NextNumber(GROUND_TIME_MIN, GROUND_TIME_MAX)

local function setState(newState, duration)
	state = newState
	stateTime = 0
	stateLeft = duration or 0
end

-- ---- sounds: a few ready Sound objects on the squirrel (loaded at the start, reused - they play on the exact frame)
local snd = { pool = {}, voice = { untilT = 0 }, hitSeen = model:GetAttribute("AttackUntil"), lastState = state, nextScold = 0, nextClaws = 0, nextNibble = 0, alarmUntil = 0 }
do
	local preload = {}
	for kind, list in pairs(SQUIRREL_SOUNDS) do
		snd.pool[kind] = {}
		local range = SQUIRREL_SOUND_RANGE[kind] or 30
		for _, e in ipairs(list) do
			if e.id and e.id ~= "rbxassetid://0" then
				local att = Instance.new("Attachment")
				att.Name = "Sound_" .. kind
				att.Parent = body
				local so = Instance.new("Sound")
				so.SoundId = e.id
				so.RollOffMode = Enum.RollOffMode.LinearSquare
				so.RollOffMinDistance = math.min(6, range * 0.25)
				so.RollOffMaxDistance = range
				so.Parent = att
				table.insert(snd.pool[kind], { snd = so, att = att, e = e, busyUntil = 0 })
				table.insert(preload, so)
			end
		end
	end
	task.spawn(function()
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(preload)
		end)
	end)
end
function snd.play(kind, volMul)
	local list = snd.pool[kind]
	if not list or #list == 0 then
		return
	end
	local where = body.Position
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - where).Magnitude > (SQUIRREL_SOUND_RANGE[kind] or 30) then
		return
	end
	local prio = SQUIRREL_VOICE[kind]
	local v = snd.voice
	-- (cutting in: the old one is gone in 0.06 s and the new one starts right after it)
	local wait = 0
	if prio and clock < v.untilT + 0.1 then
		if v.snd and prio > (SQUIRREL_VOICE[v.kind] or 0) then
			local old, oldP = v.snd, v.p
			if oldP then
				oldP.token = (oldP.token or 0) + 1
				oldP.busyUntil = clock
			end
			game:GetService("TweenService"):Create(old, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Volume = 0 }):Play()
			task.delay(0.06, function()
				if not oldP or oldP.busyUntil <= clock then
					old:Stop()
				end
			end)
			wait = 0.06
		else
			return
		end
	end
	local free = {}
	for _, p in ipairs(list) do
		if clock >= p.busyUntil and p.snd.IsLoaded then
			table.insert(free, p)
		end
	end
	local p = free[rng:NextInteger(1, math.max(1, #free))]
	if not p then
		return
	end
	local e, so = p.e, p.snd
	p.att.WorldPosition = where
	so.Volume = math.min(10, (e.vol or 1) * (volMul or 1) * 0.5)
	so.PlaybackSpeed = (e.rate or 1) * rng:NextNumber(0.92, 1.08)
	local length = ((e.stop or 1) - (e.start or 0)) / so.PlaybackSpeed
	p.busyUntil = clock + wait + length
	p.token = (p.token or 0) + 1
	local token = p.token
	so.TimePosition = e.start or 0
	if wait > 0 then
		local volume = so.Volume
		so.Volume = 0
		task.delay(wait, function()
			if p.token == token then
				so.Volume = volume
				so.TimePosition = e.start or 0
				so:Play()
			end
		end)
	else
		so:Play()
	end
	if prio then
		v.snd, v.p, v.kind, v.untilT = so, p, kind, clock + wait + length
	end
	-- (a short fade at the end of the sound - no hard cut)
	local fadeT = math.min(0.3, length * 0.3)
	task.delay(wait + length - fadeT, function()
		if p.token == token then
			game:GetService("TweenService"):Create(so, TweenInfo.new(fadeT, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = 0 }):Play()
		end
	end)
	task.delay(wait + length, function()
		if p.token == token then
			so:Stop()
		end
	end)
end
-- once a frame: the squeal when hit; a sharp alarm bark as it bolts; scolding (kuk-kuk-kuk) from the branch at
-- someone close; the claws scrabbling on the bark as it climbs; nibbling as it eats
local SQUIRREL_FLEE = { flee = true, toTreeFlee = true, climbFlee = true, mountFlee = true }
function snd.update()
	local hb = model:GetAttribute("AttackUntil")
	if hb ~= snd.hitSeen then
		if typeof(hb) == "number" and (typeof(snd.hitSeen) ~= "number" or hb > snd.hitSeen) then
			snd.play("hurt")
		end
		snd.hitSeen = hb
	end
	if state ~= snd.lastState then
		-- (bolting: one alarm bark - not on every change between its fleeing steps)
		if SQUIRREL_FLEE[state] and not SQUIRREL_FLEE[snd.lastState] and clock >= snd.alarmUntil then
			snd.alarmUntil = clock + 3
			snd.play("alarm")
			-- (the scolding starts once it is safe up the tree, not straight away)
			snd.nextScold = clock + rng:NextNumber(1.5, 3)
		end
		snd.lastState = state
	end
	-- (on a branch on alert, or flattened on the trunk watching someone close: safeTime stays 0 while they are near)
	local watching = (mode == "perch" and action == "alert") or ((state == "lookout" or state == "cling") and safeTime < 0.5 and stateTime > 0.8)
	if watching and clock >= snd.nextScold then
		snd.nextScold = clock + rng:NextNumber(3.5, 6)
		snd.play("scold")
	end
	if mode == "trunk" and (state == "climb" or state == "climbFlee" or state == "climbAway") and speed > 0.5 and clock >= snd.nextClaws then
		local fleeing = state ~= "climb"
		snd.nextClaws = clock + rng:NextNumber(0.8, 1.1)
		snd.play("claws", fleeing and 1 or 0.6)
	end
	if mode == "ground" and state == "forage" and action == "eat" and clock >= snd.nextNibble then
		snd.nextNibble = clock + rng:NextNumber(1.6, 2.4)
		snd.play("nibble")
	end
end

local function readProvoked()
	local id = model:GetAttribute("AttackTarget")
	local untilTime = model:GetAttribute("AttackUntil")
	if typeof(id) ~= "number" or typeof(untilTime) ~= "number" or workspace:GetServerTimeNow() >= untilTime then
		return nil
	end
	local attacker = Players:GetPlayerByUserId(id)
	local character = attacker and attacker.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return root
end

local function senseThreat()
	local best = nil
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 then
			local toMe = Vector3.new(position.X - root.Position.X, 0, position.Z - root.Position.Z)
			local d = toMe.Magnitude
			local vel = root.AssemblyLinearVelocity
			local flatVel = Vector3.new(vel.X, 0, vel.Z)
			local info = {
				root = root,
				dist = d,
				dist3 = (position - root.Position).Magnitude,
				approach = d > 0.01 and flatVel:Dot(toMe.Unit) or 0,
				moving = flatVel.Magnitude,
				crouch = humanoid.WalkSpeed <= CROUCH_SPEED and flatVel.Magnitude < 10,
			}
			if not best or d < best.dist then
				best = info
			end
		end
	end
	return best
end

local function groundThreatLevel(threat)
	if not threat then
		return 0
	end
	if threat.crouch then
		if threat.dist < CROUCH_FLEE_RANGE then
			return 2
		end
		return threat.dist < CROUCH_ALERT_RANGE and 1 or 0
	end
	if threat.dist < FLEE_RANGE or (threat.approach > 18 and threat.dist < RUN_AT_RANGE) or (threat.approach > 6 and threat.dist < WALK_AT_RANGE) or (threat.moving > 19 and threat.dist < RUN_AT_RANGE * 0.8) then
		return 2
	end
	return threat.dist < ALERT_RANGE and 1 or 0
end

local function moveFlat(dir, dist)
	dist *= Relocate.limpFactor(model) -- (a leg shot: it limps - slower)
	if dist <= 1e-4 then
		return true
	end
	local wall = workspace:Raycast(position + Vector3.new(0, 0.3, 0), dir * (dist + 0.6), solidParams)
	if wall and wall.Normal.Y < 0.5 then
		return false
	end
	local nextP = position + dir * dist
	local ok, g, hit = standable(nextP.X, nextP.Z, position.Y)
	if not ok then
		return false
	end
	position = Vector3.new(nextP.X, damp(position.Y, g, 20, 1 / 60), nextP.Z)
	upVec = upVec:Lerp(hit.Normal, 0.25).Unit
	return true
end

local function settleGround(dt)
	local g, hit = groundAt(position.X, position.Z, position.Y + 0.5)
	if g then
		position = Vector3.new(position.X, damp(position.Y, g, 14, dt), position.Z)
		upVec = upVec:Lerp(hit.Normal, math.min(1, dt * 8)).Unit
	end
end

local function nearestTree(fromPos, maxDist, needRoute)
	local best, bestD = nil, maxDist
	for _, t in ipairs(trees) do
		if not needRoute or #t.routes > 0 then
			local d = flatDist(t.path[1].c, fromPos)
			if d < bestD then
				best, bestD = t, d
			end
		end
	end
	return best, bestD
end

local function pickForageSpot()
	for _ = 1, 10 do
		local d = rotateFlat(facing, rng:NextNumber(-1.6, 1.6))
		if flatDist(position, home) > HOME_RANGE * 0.6 then
			d = rotateFlat(flatOf(home - position), rng:NextNumber(-0.6, 0.6))
		end
		local dist = rng:NextNumber(0.8, 2.5)
		local p = position + d * dist
		local ok = standable(p.X, p.Z, position.Y)
		if ok then
			return p
		end
	end
	return nil
end

local function startForage(duration)
	mode = "ground"
	setState("forage", duration or rng:NextNumber(10, 25))
	action = "look"
	actionLeft = rng:NextNumber(0.6, 1.5)
	playClip("Idle", 1, 0.3)
end

local function pickAction()
	local r = rng:NextNumber()
	if r < 0.3 then
		action = "walk"
		moveTarget = pickForageSpot()
		actionLeft = 3
		playClip("Walk", 1, 0.2)
	elseif r < 0.55 then
		action = "sniff"
		actionLeft = rng:NextNumber(1.2, 3)
		playClip("Idle", 0.6, 0.25)
	elseif r < 0.68 then
		action = "dig"
		actionLeft = rng:NextNumber(1, 2.2)
		playClip("Idle", 1.4, 0.2)
	elseif r < 0.82 and clips.Idle2 then
		action = "eat"
		actionLeft = rng:NextNumber(3, 6)
		sitUp(0.3)
	elseif r < 0.92 then
		action = "dash"
		local d = rotateFlat(facing, rng:NextNumber(-1.2, 1.2))
		if flatDist(position, home) > HOME_RANGE * 0.6 then
			d = rotateFlat(flatOf(home - position), rng:NextNumber(-0.5, 0.5))
		end
		moveTarget = position + d * rng:NextNumber(3, 7)
		actionLeft = 1.5
		playClip("Run", 1.2, 0.1)
	else
		action = "look"
		actionLeft = rng:NextNumber(1, 2.4)
		if clips.Idle2 then
			playClip("Idle2", 1, 0.3, 0)
		end
	end
end

local function startClimb(t, goalY, goalAng, fleeing)
	tree = t
	mode = "ground"
	local c = t.path[1].c
	trunkAng = goalAng or math.atan2(position.Z - c.Z, position.X - c.X)
	climbGoalAng = goalAng
	climbGoalY = goalY
	setState(fleeing and "toTreeFlee" or "toTree")
	playClip("Run", fleeing and 2.4 or 1.4, 0.1)
end

local function routeStartY(r)
	return r.start.y
end

local function branchTop(p)
	if not tree then
		return p
	end
	local hit = workspace:Raycast(p + Vector3.new(0, 1.2, 0), Vector3.new(0, -2.2, 0), tree.params)
	return hit and hit.Position or nil
end

local function centerOnBranch(top, along)
	if not tree then
		return top
	end
	local side = along:Cross(Vector3.yAxis)
	if side.Magnitude < 0.05 then
		return top
	end
	side = side.Unit
	local probe = top - Vector3.new(0, 0.12, 0)
	local a = workspace:Raycast(probe + side * 1.2, -side * 1.2, tree.params)
	local b = workspace:Raycast(probe - side * 1.2, side * 1.2, tree.params)
	if a and b then
		local w = (a.Position - b.Position):Dot(side)
		if w > 0.05 and w < 1.6 then
			local mid = (a.Position + b.Position) / 2
			return branchTop(Vector3.new(mid.X, top.Y, mid.Z)) or top
		end
	end
	return top
end

local function footSupported(p)
	local t = branchTop(p)
	return t ~= nil and math.abs(t.Y - p.Y) < 0.28
end

local function startPerch()
	local pts = route.pts
	local best = route.rest
	if not best then
		local last = pts[#pts]
		local prev = pts[math.max(1, #pts - 3)]
		local along = last.p - prev.p
		along = along.Magnitude > 0.05 and along.Unit or fwdVec
		best = { pos = branchTop(last.p) or last.p, along = along, idx = #pts }
	end
	local along = best.along
	if along.Y < -0.2 then
		along = -along
	end
	local up = Vector3.yAxis - along * along.Y
	up = up.Magnitude > 0.05 and up.Unit or Vector3.yAxis
	up = (up * 0.7 + Vector3.yAxis * 0.3).Unit
	perchPos = best.pos
	perchUp = up
	perchAlong = along
	perchFace = along
	flipWait = 0
	fwdVec = along
	mode = "perch"
	setState("perch", rng:NextNumber(PERCH_TIME_MIN, PERCH_TIME_MAX))
	if routeFlee then
		action = "alert"
		actionLeft = rng:NextNumber(6, 10)
		sitUp(0.25)
	else
		action = "sploot"
		actionLeft = rng:NextNumber(10, 30)
		playClip("Idle", 0.4, 0.5)
	end
	routeFlee = false
end

local function startDescend()
	mode = "trunk"
	setState("descend")
	playClip("Walk", 1, 0.3)
end

local function planRest()
	local t = nearestTree(position, 40, true)
	if not t then
		return false
	end
	route = t.routes[rng:NextInteger(1, #t.routes)]
	startClimb(t, routeStartY(route), route.start.ang, false)
	return true
end

local function startGroundFlee(threatPos)
	local t, d = nearestTree(position, 30, false)
	if t then
		local c = t.path[1].c
		local away = math.atan2(c.Z - threatPos.Z, c.X - threatPos.X)
		route = nil
		local bestScore = math.huge
		for _, r in ipairs(t.routes) do
			local depth = t.leafBottom and math.max(0, r.perch.Y - t.leafBottom) or 0
			local score = depth * 3 - flatDist(r.perch, threatPos) * 0.1
			if score < bestScore then
				bestScore, route = score, r
			end
		end
		local goalY
		if route then
			goalY = route.start.y
		else
			local base, top = t.path[1].y, t.path[#t.path].y
			goalY = math.min((t.leafBottom or top) - 1.4, top - 0.6)
			goalY = math.clamp(goalY, math.min(base + TREE_SAFE_HEIGHT, top - 0.6), top - 0.6)
		end
		startClimb(t, goalY, away, true)
		return
	end
	mode = "ground"
	fleeDir = flatOf(position - threatPos)
	zigIn = 0.2
	setState("flee")
	playClip("Run", 2.4, 0.08)
end

body.CanCollide = false
body.CanTouch = false
body.CanQuery = false
startForage(rng:NextNumber(3, 8))

-- ===== per-mode updates =====

local function updateForage(dt, threat)
	actionLeft -= dt
	groundTime += dt
	if action == "walk" or action == "dash" then
		if moveTarget then
			local to = Vector3.new(moveTarget.X - position.X, 0, moveTarget.Z - position.Z)
			if to.Magnitude < 0.2 then
				actionLeft = 0
			else
				facing = turnToward(facing, to.Unit, 6 * dt)
				local sp = action == "dash" and DASH_SPEED or WALK_SPEED
				speed = damp(speed, sp, 8, dt)
				if not moveFlat(facing, math.min(speed * dt, to.Magnitude)) then
					actionLeft = 0
				end
			end
		else
			actionLeft = 0
		end
		neckGoal = action == "walk" and -0.25 or 0
	else
		speed = damp(speed, 0, 10, dt)
		if action == "sniff" then
			neckGoal = -0.7 + math.sin(clock * 7) * 0.08
			headYawGoal = math.sin(clock * 1.3) * 0.3
		elseif action == "dig" then
			neckGoal = -0.9 + math.sin(clock * 16) * 0.12
		elseif action == "eat" then
			neckGoal = 0
			headYawGoal = math.sin(clock * 0.8) * 0.2
			tailGoal = -1
		else
			neckGoal = 0.15
			headYawGoal = math.sin(clock * 1.7) * 0.55
		end
	end
	if actionLeft <= 0 then
		pickAction()
	end
	if clock % 6 < dt and rng:NextNumber() < 0.4 then
		tailFlick = 0.6
	end
	stateLeft -= dt
	if stateLeft <= 0 then
		if groundTime > groundGoal and treesReady and rng:NextNumber() < REST_IN_TREE_CHANCE and planRest() then
			groundTime = 0
			groundGoal = rng:NextNumber(GROUND_TIME_MIN, GROUND_TIME_MAX)
		else
			startForage()
		end
	end
end

local function updateToTree(dt)
	local base = tree.path[1]
	local goal = Vector3.new(base.c.X + math.cos(trunkAng) * (base.r + 0.3), position.Y, base.c.Z + math.sin(trunkAng) * (base.r + 0.3))
	local to = Vector3.new(goal.X - position.X, 0, goal.Z - position.Z)
	local fleeing = state == "toTreeFlee"
	if to.Magnitude < 0.35 or flatDist(position, base.c) < base.r + 1.0 then
		local y = math.max(position.Y + 0.55, base.y + 0.5)
		local actual = math.atan2(position.Z - base.c.Z, position.X - base.c.X)
		local p, n = trunkSurface(tree, y, actual)
		if p then
			trunkAng = actual
			mode = "trunk"
			mountFrom, mountTo, mountN, mountFwd, mountY, mountT = position, p, n, facing, y, 0
			setState(fleeing and "mountFlee" or "mount")
			playClip("Run", fleeing and 2.2 or 1.4, 0.12)
			return
		end
	end
	facing = turnToward(facing, to.Unit, 9 * dt)
	speed = damp(speed, fleeing and FLEE_SPEED or DASH_SPEED, 8, dt)
	if not moveFlat(facing, math.min(speed * dt, to.Magnitude)) then
		-- go around the trunk: step sideways
		local side = rotateFlat(facing, math.pi / 2)
		if not moveFlat(side, speed * dt * 0.6) then
			trunkAng += dt
		end
	end
	if stateTime > 12 then
		startForage()
	end
end

local function trunkPose(y, ang, headDown)
	local p, n = trunkSurface(tree, y, ang)
	if not p then
		return false
	end
	local up = trunkUp(tree, y)
	local fwd = headDown and -up or up
	fwd = (fwd - n * fwd:Dot(n)).Unit
	position = p
	upVec = n
	fwdVec = fwd
	return true
end

local function updateMount(dt)
	mountT += dt / 0.5

	local k = smooth(mountT)
	local tUp = trunkUp(tree, mountY)
	position = mountFrom:Lerp(mountTo, k) + mountN * math.sin(k * math.pi) * 0.15
	upVec = Vector3.yAxis:Lerp(mountN, k).Unit
	local f = mountFwd:Lerp(tUp, k)
	fwdVec = f.Magnitude > 0.01 and f.Unit or tUp
	neckGoal = 0.3 * (1 - k)
	if mountT >= 1 then
		trunkY = mountY
		setState(state == "mountFlee" and "climbFlee" or "climb")
		pauseIn = rng:NextNumber(0.8, 2)
	end
end

local function updateClimb(dt, threat)
	local fleeing = state == "climbFlee" or state == "climbAway"
	local top = tree.path[#tree.path].y - 0.3
	climbGoalY = math.min(climbGoalY, top)
	if fleeing and route and trunkY > route.start.y - 2.5 then
		climbGoalAng = route.start.ang
	elseif threat and fleeing then
		local c = trunkAt(tree, trunkY)
		climbGoalAng = math.atan2(c.Z - threat.root.Position.Z, c.X - threat.root.Position.X)
	end
	if climbGoalAng then
		local diff = angleDiff(trunkAng, climbGoalAng)
		trunkAng += math.clamp(diff, -(fleeing and 2.5 or 1.2) * dt, (fleeing and 2.5 or 1.2) * dt)
	end
	if pauseLeft > 0 then
		pauseLeft -= dt
		speed = damp(speed, 0, 12, dt)
		headYawGoal = math.sin(clock * 1.5) * 0.6
		neckGoal = 0.2
		if hasClips then
			anim.speed = 0
		end
	else
		speed = damp(speed, fleeing and CLIMB_FLEE_SPEED or CLIMB_SPEED, 10, dt)
		if hasClips then
			playClip("Run", (fleeing and 2.6 or 1.6) * math.max(0.3, speed / CLIMB_SPEED), 0.15)
		end
		local dirY = climbGoalY >= trunkY and 1 or -1
		local nextY = trunkY + dirY * speed * dt
		if (dirY > 0 and nextY > climbGoalY) or (dirY < 0 and nextY < climbGoalY) then
			nextY = climbGoalY
		end
		if trunkSurface(tree, nextY, trunkAng) then
			trunkY = nextY
		else
			trunkAng += (fleeing and 2 or 1) * dt
		end
		if not fleeing then
			pauseIn -= dt
			if pauseIn <= 0 then
				pauseIn = rng:NextNumber(1.2, 3)
				pauseLeft = rng:NextNumber(0.4, 1.4)
			end
		end
	end
	trunkPose(trunkY, trunkAng, false)
	if math.abs(trunkY - climbGoalY) < 0.05 and (not climbGoalAng or math.abs(angleDiff(trunkAng, climbGoalAng)) < 0.15) then
		if route then
			mode = "route"
			routeIdx, routeK = 1, 0
			routeFlee = fleeing
			setState("toPerch")
			playClip("Walk", fleeing and 2 or 1.2, 0.2)
		elseif fleeing then
			mode = "trunk"
			setState("lookout")
			playClip("Idle", 0.4, 0.3)
			safeTime = 0
			peekIn = rng:NextNumber(0.8, 1.6)
			peekSide = 0
		else
			mode = "trunk"
			setState("cling")
			playClip("Idle", 0.5, 0.3)
			safeTime = 0
		end
	end
end

local function updateLookout(dt, threat)
	speed = 0
	if threat and threat.dist < 24 then
		safeTime = 0
		local c = trunkAt(tree, trunkY)
		local farAng = math.atan2(c.Z - threat.root.Position.Z, c.X - threat.root.Position.X)
		peekIn -= dt
		if peekIn <= 0 then
			peekIn = rng:NextNumber(2, 4)
			local r = rng:NextNumber()
			peekSide = r < 0.4 and -1 or (r < 0.8 and 1 or 0)
		end
		local goalAng = farAng + peekSide * 1.0
		local diff = angleDiff(trunkAng, goalAng)
		if math.abs(diff) > 0.08 then
			local stepA = math.clamp(diff, -1.4 * dt, 1.4 * dt)
			if trunkSurface(tree, trunkY, trunkAng + stepA) then
				trunkAng += stepA
			end
			if hasClips then
				playClip("Walk", 0.9, 0.25)
			end
		elseif hasClips and anim.name ~= "Idle" then
			playClip("Idle", 0.4, 0.3)
		end
		tailFlick = math.max(tailFlick, 0.5)
		local toP = threat.root.Position - position
		local right = fwdVec:Cross(upVec)
		if toP.Magnitude > 0.1 and right.Magnitude > 0.1 then
			headYawGoal = math.clamp(-toP.Unit:Dot(right.Unit), -0.8, 0.8)
		end
		neckGoal = 0.3
	else
		safeTime += dt
		neckGoal = 0.2
		headYawGoal = math.sin(clock * 0.9) * 0.4
		if hasClips and anim.name ~= "Idle" then
			playClip("Idle", 0.4, 0.3)
		end
		if safeTime > 5 then
			local best
			for _, r in ipairs(tree.routes) do
				if not best or math.abs(r.start.y - trunkY) < math.abs(best.start.y - trunkY) then
					best = r
				end
			end
			if best and rng:NextNumber() < 0.7 then
				route = best
				climbGoalY = best.start.y
				climbGoalAng = best.start.ang
				setState("climb")
				playClip("Run", 1.6, 0.25)
			else
				route = nil
				startDescend()
			end
		end
	end
	trunkPose(trunkY, trunkAng, true)
end

local function updateCling(dt, threat)
	speed = 0
	if threat and threat.dist < 22 then
		safeTime = 0
		local c = trunkAt(tree, trunkY)
		local goalAng = math.atan2(c.Z - threat.root.Position.Z, c.X - threat.root.Position.X)
		local diff = angleDiff(trunkAng, goalAng)
		if math.abs(diff) > 0.5 then
			trunkAng += math.clamp(diff, -3 * dt, 3 * dt)
			if hasClips then
				playClip("Run", 1.2, 0.15)
			end
		elseif hasClips and anim.name ~= "Idle" then
			playClip("Idle", 0.5, 0.25)
		end
		if threat.dist < 4 and trunkY < tree.path[#tree.path].y - 2 then
			climbGoalY = math.min(trunkY + 4, tree.path[#tree.path].y - 0.5)
			climbGoalAng = goalAng
			setState("climbAway")
			return
		end
		tailFlick = math.max(tailFlick, 0.4)
		neckGoal = 0.35
		headYawGoal = math.clamp(diff * 0.4, -0.5, 0.5)
	else
		safeTime += dt
		neckGoal = 0.25
		headYawGoal = math.sin(clock * 0.9) * 0.4
		if safeTime > 6 then
			local best
			for _, r in ipairs(tree.routes) do
				if not best or math.abs(r.start.y - trunkY) < math.abs(best.start.y - trunkY) then
					best = r
				end
			end
			if best and rng:NextNumber() < 0.6 then
				route = best
				climbGoalY = best.start.y
				climbGoalAng = best.start.ang
				setState("climb")
				playClip("Run", 1.6, 0.2)
			else
				route = nil
				startDescend()
			end
		end
	end
	trunkPose(trunkY, trunkAng, false)
end

local function routePoint(idx, k)
	local pts = route.pts
	local a = pts[math.clamp(idx, 1, #pts)]
	local b = pts[math.clamp(idx + 1, 1, #pts)]
	return a.p:Lerp(b.p, k), (a.n:Lerp(b.n, k)).Unit, (b.p - a.p)
end

local function updateRoute(dt, forward)
	local pts = route.pts
	speed = damp(speed, routeFlee and BRANCH_SPEED * 2 or BRANCH_SPEED, 8, dt)
	local remaining = speed * dt
	while remaining > 0 do
		local a = pts[routeIdx]
		local b = pts[routeIdx + (forward and 1 or -1)]
		if not b then
			break
		end
		local seg = (b.p - a.p).Magnitude
		local left = seg * (1 - routeK)
		if remaining < left then
			routeK += remaining / math.max(seg, 1e-3)
			remaining = 0
		else
			remaining -= left
			routeIdx += forward and 1 or -1
			routeK = 0
		end
	end
	local nextIdx = routeIdx + (forward and 1 or -1)
	local a = pts[routeIdx]
	local b = pts[nextIdx]
	if not b then
		return true
	end
	local p = a.p:Lerp(b.p, routeK)
	local n = a.n:Lerp(b.n, routeK).Unit
	if tree then
		local hit = workspace:Raycast(p + n * 0.7, -n * 1.4, tree.params)
		if hit then
			p = hit.Position
		else
			local hit2 = workspace:Raycast(p + Vector3.new(0, 0.8, 0), Vector3.new(0, -1.6, 0), tree.params)
			if hit2 then
				p = hit2.Position
			end
		end
	end

	local dir = b.p - a.p
	dir = dir - n * dir:Dot(n)
	if dir.Magnitude > 1e-3 then
		fwdVec = dir.Unit
	end
	position = p
	upVec = n
	if hasClips then
		playClip("Walk", 1.3, 0.2)
	end
	neckGoal = 0
	return false
end

local function updatePerch(dt, threat)
	actionLeft -= dt
	local endP = { p = perchPos, n = perchUp }
	position = perchPos
	upVec = upVec:Lerp(perchUp, math.min(1, dt * 4)).Unit
	if action == "sploot" then
		lowerGoal = 0.06
		neckGoal = -0.1
		headYawGoal = math.sin(clock * 0.3) * 0.25
		tailGoal = 1.2
		if hasClips and (anim.name ~= "Idle" or anim.speed > 0.3) then
			playClip("Idle", 0.25, 0.6)
		end
	elseif action == "sit" then
		tailGoal = -1
		neckGoal = 0
		headYawGoal = math.sin(clock * 0.7) * 0.35
	elseif action == "groom" then
		tailGoal = -1
		neckGoal = -0.5 + math.sin(clock * 9) * 0.15
		headYawGoal = math.sin(clock * 2.2) * 0.4
	else
		neckGoal = 0.2
		headYawGoal = math.sin(clock * 1.1) * 0.7
	end
	if actionLeft <= 0 then
		local r = rng:NextNumber()
		if r < 0.45 then
			action = "sploot"
			actionLeft = rng:NextNumber(10, 30)
			playClip("Idle", 0.25, 0.6)
		elseif r < 0.7 and clips.Idle2 then
			action = "sit"
			actionLeft = rng:NextNumber(4, 9)
			sitUp(0.4)
		elseif r < 0.85 and clips.Idle2 then
			action = "groom"
			actionLeft = rng:NextNumber(3, 6)
			sitUp(0.3)
		else
			action = "look"
			actionLeft = rng:NextNumber(2, 4)
			if clips.Idle2 then
				playClip("Idle2", 1, 0.3, 0)
			end
		end
	end
	if threat and threat.dist < 22 then
		if action ~= "alert" then
			action = "alert"
			sitUp(0.3)
		end
		actionLeft = math.max(actionLeft, 2)
		stateLeft = math.max(stateLeft, 4)
		local n = endP.n
		local toP = threat.root.Position - position
		local want = Vector3.new(toP.X, 0, toP.Z)
		want = want - n * want:Dot(n)
		local cur = fwdVec - n * fwdVec:Dot(n)
		if want.Magnitude > 0.1 and cur.Magnitude > 0.01 then
			want, cur = want.Unit, cur.Unit
			flipWait -= dt
			if perchFace:Dot(want) < -0.45 and flipWait <= 0 and math.abs(perchAlong.Y) < 0.42 then

				perchFace = -perchFace
				flipWait = 4
			end
			local goal = perchFace - n * perchFace:Dot(n)
			goal = goal.Magnitude > 0.01 and goal.Unit or cur
			local a = math.atan2(cur:Cross(goal):Dot(n), cur:Dot(goal))
			local stepA = math.clamp(a, -4 * dt, 4 * dt)
			fwdVec = CFrame.fromAxisAngle(n, stepA):VectorToWorldSpace(cur)
			local look = math.atan2(fwdVec:Cross(want):Dot(n), fwdVec:Dot(want))
			headYawGoal = math.clamp(look * 0.7, -0.9, 0.9)
			if math.abs(a) > 0.3 and hasClips and anim.name ~= "Walk" then
				playClip("Walk", 1, 0.2)
			elseif math.abs(a) <= 0.3 and anim.name == "Walk" then
				sitUp(0.3)
			end
		end
		neckGoal = 0.1

		tailGoal = -1
		if threat.dist < 12 then
			tailFlick = math.max(tailFlick, 0.5)
		end
	elseif action == "alert" and actionLeft <= 0 then
		action = "look"
		actionLeft = rng:NextNumber(2, 4)
	end
	stateLeft -= dt
	if stateLeft <= 0 then
		mode = "route"
		setState("fromPerch")
		routeIdx, routeK = #route.pts, 0
		lowerGoal = 0
		playClip("Walk", 1.3, 0.3)
	end
end

local function updateDescend(dt, threat)
	local fleeUp = threat and (threat.dist < 12 or (threat.approach > 6 and threat.dist < 20))
	local wary = threat and (threat.dist < 15 or (threat.approach > 4 and threat.dist < 30))
	if fleeUp then
		climbGoalY = math.min(trunkY + 5, tree.path[#tree.path].y - 0.5)
		local c = trunkAt(tree, trunkY)
		climbGoalAng = math.atan2(c.Z - threat.root.Position.Z, c.X - threat.root.Position.X)
		route = nil
		setState("climbFlee")
		playClip("Run", 2.6, 0.15)
		return
	end
	local stopY = tree.path[1].y + 1.6
	if state == "descend" then
		speed = damp(speed, DESCEND_SPEED, 8, dt)
		trunkY = math.max(stopY, trunkY - speed * dt)
		if hasClips then
			playClip("Walk", 1.1, 0.2)
		end
		if trunkY <= stopY + 0.01 then
			setState("scanDown", rng:NextNumber(1, 2.5))
			playClip("Idle", 0.6, 0.25)
		end
		neckGoal = 0.1
	else
		speed = 0
		neckGoal = 0.35
		headYawGoal = math.sin(clock * 2) * 0.6
		if wary then
			stateLeft = math.max(stateLeft, 1.2)
			tailFlick = math.max(tailFlick, 0.4)
		end
		stateLeft -= dt

		if stateLeft <= 0 then
			local out = Vector3.new(math.cos(trunkAng), 0, math.sin(trunkAng))
			local landing = position + out * 1.6
			local g = groundAt(landing.X, landing.Z, position.Y)
			hopFrom = position
			hopTo = Vector3.new(landing.X, g or tree.groundY, landing.Z)
			hopT = 0
			facing = out
			mode = "air"
			setState("hop")
			playClip("Run", 1.2, 0.1, 0.1)
			return
		end
	end
	trunkPose(trunkY, trunkAng, true)
end

local function updateHop(dt)
	hopT += dt / 0.4
	local k = math.clamp(hopT, 0, 1)
	local p = hopFrom:Lerp(hopTo, smooth(k))
	position = p + Vector3.new(0, math.sin(k * math.pi) * 0.5, 0)
	fwdVec = flatOf(hopTo - hopFrom)
	upVec = upVec:Lerp(Vector3.yAxis, math.min(1, dt * 10)).Unit
	if k >= 1 then
		position = hopTo
		facing = flatOf(hopTo - hopFrom)
		upVec = Vector3.yAxis
		tree = nil
		route = nil
		startForage(rng:NextNumber(10, 20))
	end
end

local function updateGroundFlee(dt, threat)
	local threatPos = threatRoot and threatRoot.Parent and threatRoot.Position or (position - fleeDir * 10)
	zigIn -= dt
	if zigIn <= 0 then
		zigIn = rng:NextNumber(0.3, 0.6)
		zigSide = -zigSide
		fleeDir = rotateFlat(flatOf(position - threatPos), zigSide * rng:NextNumber(0.3, 0.7))
	end
	facing = turnToward(facing, fleeDir, 12 * dt)
	speed = damp(speed, FLEE_SPEED, 10, dt)
	if not moveFlat(facing, speed * dt) then
		fleeDir = rotateFlat(fleeDir, zigSide * 1.2)
	end
	if flatDist(position, threatPos) > 28 or stateTime > 5 then
		startForage(rng:NextNumber(5, 10))
		action = "look"
		actionLeft = 2
		if clips.Idle2 then
			sitUp(0.2)
		end
	end
end

RunService.PreRender:Connect(function(dt)
	dt = math.min(dt, 0.1)
	clock += dt
	stateTime += dt
	refreshFilter(dt)

	neckGoal, headYawGoal, tailGoal, lowerGoal = 0, 0, 0, 0
	local threat = senseThreat()
	local provokedRoot = readProvoked()
	-- (shot from far off: it bolts as always, and its home moves to a new place away from the shooter, where it settles)
	local hitTime = model:GetAttribute("AttackUntil")
	if provokedRoot and hitTime ~= snd.relocSeen then
		snd.relocSeen = hitTime
		if Relocate.isFar(position, provokedRoot.Position) then
			local spot = Relocate.pickSpot(position, provokedRoot.Position, Random.new(math.floor((tonumber(hitTime) or 0) * 1000) % 2147483647))
			if spot then
				home = spot
			end
		end
	end

	-- (an arrow landed near it: on the ground it bolts; its home moves to the new spot either way)
	local spookSpot, _, spookFrom = Relocate.claim(model, position)
	if spookSpot then
		home = spookSpot
		if mode == "ground" and not provokedRoot and state ~= "toTreeFlee" and state ~= "flee" then
			threatRoot = { Position = spookFrom, Parent = workspace }
			startGroundFlee(spookFrom)
		end
	end

	if mode == "ground" then
		local level = groundThreatLevel(threat)
		if provokedRoot and state ~= "toTreeFlee" and state ~= "flee" then
			threatRoot = provokedRoot
			startGroundFlee(provokedRoot.Position)
		elseif level >= 2 and state ~= "toTreeFlee" and state ~= "flee" then
			threatRoot = threat.root
			startGroundFlee(threat.root.Position)
		end
		if state == "forage" then
			if level == 1 then
				speed = damp(speed, 0, 10, 1 / 60)
				facing = turnToward(facing, flatOf(threat.root.Position - position), 4 * dt)
				if anim.name ~= "Idle2" or not anim.loopFrom then
					sitUp(0.25)
				end
				neckGoal = 0.15
				tailFlick = math.max(tailFlick, 0.5)
			else
				updateForage(dt, threat)
			end
		elseif state == "toTree" or state == "toTreeFlee" then
			updateToTree(dt)
		elseif state == "flee" then
			updateGroundFlee(dt, threat)
		end
		if mode == "ground" then
			settleGround(dt)
			fwdVec = facing
		end
	elseif mode == "trunk" then
		if state == "climb" or state == "climbFlee" or state == "climbAway" then
			if not (state == "climb") or not threat or groundThreatLevel(threat) < 2 or trunkY - tree.path[1].y > TREE_SAFE_HEIGHT then
				updateClimb(dt, threat)
			else
				state = "climbFlee"
				route = nil
				updateClimb(dt, threat)
			end
		elseif state == "mount" or state == "mountFlee" then
			updateMount(dt)
		elseif state == "lookout" then
			updateLookout(dt, threat)
		elseif state == "cling" then

			updateCling(dt, threat)
		elseif state == "descend" or state == "scanDown" then
			updateDescend(dt, threat)
		end
	elseif mode == "route" then
		if updateRoute(dt, state == "toPerch") then
			if state == "toPerch" then
				startPerch()
			else
				mode = "trunk"
				trunkY = route.start.y
				trunkAng = route.start.ang
				startDescend()
			end
		end
	elseif mode == "perch" then
		updatePerch(dt, threat)
	elseif mode == "air" then
		updateHop(dt)
	end

	neckPitch = damp(neckPitch, neckGoal, 6, dt)
	headYaw = damp(headYaw, headYawGoal, 5, dt)
	tailCurl = damp(tailCurl, tailGoal, 3, dt)
	tailFlick = math.max(0, tailFlick - dt)
	if flickT >= 0 then
		flickT += dt / 0.3
		if flickT >= 1 then
			flickT = -1
			flickWait = rng:NextNumber() < 0.35 and 0.08 or rng:NextNumber(0.7, 2.2)
		end
	elseif tailFlick > 0 then
		flickWait -= dt
		if flickWait <= 0 then
			flickT = 0
		end
	end
	lower = damp(lower, lowerGoal, 4, dt)

	local pose = clipPose(dt)
	local function add(name, cf)
		if allBones[name] then
			pose[name] = (pose[name] or CFrame.new()) * cf
		end
	end
	if math.abs(neckPitch) > 0.002 or math.abs(headYaw) > 0.002 then
		for _, entry in ipairs({ { "Neck_M", 0.55 }, { "Head_M", 0.45 } }) do
			local r = rig[entry[1]]
			if r then
				add(entry[1], CFrame.fromAxisAngle(r.up, headYaw * entry[2]) * CFrame.fromAxisAngle(r.side, neckPitch * entry[2]))
			end
		end
	end
	climbTail = damp(climbTail, (mode == "trunk" or mode == "route") and 1 or 0, 6, dt)
	if climbTail > 0.01 then
		local extra = 0
		local rootBone, tail0 = allBones.Root_M, allBones.Tail0_M
		if rootBone and tail0 then
			local baseY = (rootBone.CFrame * (pose.Root_M or CFrame.new()) * tail0.CFrame).Y + FOOT_UP
			extra = math.max(0, baseY - 0.25) * 1.2
		end
		for i, name in ipairs(TAIL_BONES) do
			if idleTail[name] then
				pose[name] = (pose[name] or idleTail[name]):Lerp(idleTail[name], climbTail)
			end
			local r = rig[name]
			if r then
				local bend = TAIL_CLIMB_BEND[i] + (i <= 2 and extra or 0) + math.sin(clock * 5 + i * 0.7) * 0.03
				add(name, CFrame.fromAxisAngle(r.side, bend * climbTail))
			end
		end
	end
	local flick = flickT >= 0 and -math.sin(math.pi * flickT) * 0.45 or 0
	if math.abs(tailCurl) > 0.01 or flick ~= 0 then
		for i, name in ipairs({ "Tail0_M", "Tail1_M", "Tail2_M", "Tail3_M", "Tail4_M" }) do
			local r = rig[name]
			if r then
				add(name, CFrame.fromAxisAngle(r.side, tailCurl * 0.22 + flick * (i / 5)))
			end
		end
	end
	for name, bone in pairs(allBones) do
		bone.Transform = pose[name] or CFrame.new()
	end

	local up = upVec.Magnitude > 0.01 and upVec.Unit or Vector3.yAxis
	local f = fwdVec - up * fwdVec:Dot(up)
	if f.Magnitude < 0.01 then
		f = lastFwdGood - up * lastFwdGood:Dot(up)
	end
	if f.Magnitude < 0.01 then
		f = up:Cross(Vector3.xAxis)
	end
	f = f.Unit
	lastFwdGood = f
	local right = f:Cross(up)
	local targetRot = CFrame.fromMatrix(Vector3.zero, right, up, -f)
	local _, turnAngle = (renderRot:Inverse() * targetRot):ToAxisAngle()
	local alpha = 1 - math.exp(-11 * dt)
	local maxStep = math.rad(420) * dt
	if turnAngle * alpha > maxStep and turnAngle > 1e-4 then
		alpha = maxStep / turnAngle
	end
	renderRot = renderRot:Lerp(targetRot, alpha)

	renderPos = renderPos:Lerp(position - up * lower, 1 - math.exp(-28 * dt))
	body.CFrame = CFrame.new(renderPos) * renderRot * CFrame.new(0, FOOT_UP, FOOT_BACK)

	snd.update()
	if state ~= lastDoing then
		lastDoing = state
		model:SetAttribute("Doing", mode .. ":" .. state)
	end
end)
