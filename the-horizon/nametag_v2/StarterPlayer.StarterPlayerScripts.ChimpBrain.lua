-- ChimpBrain: ONE client script that runs every chimpanzee in the game (instead of a script inside each model).
-- It finds the chimps (CollectionService tag "Chimp"), starts each one, and drives them all from one frame loop:
-- close ones every frame, further ones less often, ones far from the camera not at all. Animation data, tree
-- surveys and the island walk map are shared between chimps. Put it in StarterPlayer > StarterPlayerScripts as a
-- LocalScript. Each chimp model still needs its ChimpClips folder; the server side is ChimpServer.
local RunService = game:GetService("RunService")
-- (UPDATE 140, 2026-12-06: one screen runs each species, the others show it - ReplicatedStorage.AnimalSync. What this
-- script makes on an animal is tagged (`Instance`), so a restart can clear it)
local AnimalSync = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalSync"))
local Instance = AnimalSync.instances
-- (shot from far away: it runs off and settles somewhere new - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
-- (the zombies and cavemen: each one is gone for like this player - never crouching or down - NpcThreats, 2026-12-03;
-- an npc "info" has player = its model and npc = true; strikes on them go through NpcThreats.hit)
local NpcThreats = require(game:GetService("ReplicatedStorage"):WaitForChild("NpcThreats"))
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local BODY_UP = 1.81
local WALK_SPEED = 3.2
-- chimps outrun people: its charge is well over a walking player's 16 (and a little over a sprint)
local RUN_SPEED = 24
-- a brisk knuckle-run when the tree it's heading for is a way off
local TRAVEL_SPEED = 12
-- distance covered per second by each clip at normal rate (keeps the feet from sliding)
local WALK_STRIDE = 2.2
local RUN_STRIDE = 15
-- climbing: body centre this far off the bark, hands/feet this far off it (palm and sole thickness)
local CLIMB_GAP = 0.7
-- leans the chest in to the trunk (arms reaching up, hips out) like a chimp, not flat like a lizard
local CLIMB_TILT = 0.55
local HAND_OFF = 0.25
local FOOT_OFF = 0.23
-- climbing walks up the trunk at a steady speed: hand, opposite foot, other hand, other foot; each hand or foot
-- moves CLIMB_STRIDE per cycle (arms straight up to the bark, hips out, feet flat on the bark with knees bent)
local CLIMB_SPEED = 6
local DESCEND_SPEED = 7
local CLIMB_STRIDE = 2
-- the last bit down: it lets go of the trunk this high above the ground and drops onto all fours
local DROP_OFF = 4.5
local TREE_RANGE = 75
-- the leap: rolled every LEAP_EVERY seconds while it's in a tree (sitting or climbing) and a player is near on
-- the ground; the first roll comes 2 s after a player turns up
local LEAP_EVERY = 10
local LEAP_CHANCE = 0.4
local LEAP_RANGE = 28
-- won't jump from higher than this: higher up (the giant tree) it climbs down the trunk toward the player and
-- leaps from there
local LEAP_MAX_DROP = 30
-- on the ground it charges a player who comes this close, and leaves them alone this long after a fight
local CHARGE_RANGE = 14
local CALM_AFTER_FIGHT = 8
-- it won't chase a player further than this from where it lives (the whole island; the server counts hits out to
-- Territory 220 + 25)
local HOME_LEASH = 240
local GRAVITY = 50
local POUNCE_REACH = 1.7
-- comes down this far short of the player (the chest and outstretched arms do the hitting) and can correct
-- its flight by this much (studs/s per second) toward a player who moves
local LEAP_STOP = 2.4
local LEAP_STEER = 22
-- rearing up for a slap or a grab turns the body about the hips
local HIP_PIVOT = Vector3.new(0, 0.42, 1.13)
-- a blow only counts when the hand (or the head, biting) is this close to the player: you see it connect
local M1_REACH = 1.2
local FIGHT_TIME = 15
local FIGHT_GIVE_UP = 40

local rng = Random.new()

-- ============================================================================================
-- SOUNDS (2026-11-21, made with ElevenLabs - files in "Sounds/Chimp", measured against real chimp recordings;
-- ids are the uploaded Roblox audio, "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the
-- file that is the sound, vol = loudness (vol * 0.5 is used), rate = played faster / slower.
-- The pant-hoot (now and then up a tree or on the ground; the others nearby join in, like a real group's chorus),
-- soft hoos sitting in the tree, the chest-beat display, the waa-bark warning (and the others bark with it when one
-- goes for a player), screams leaping and charging in, barks through the combo, the slap / bite / smash landing,
-- a shriek when hit.
-- ============================================================================================
local CHIMP_SOUNDS = {
	hoot = { { id = "rbxassetid://127314004280168", start = 1.6, stop = 5, vol = 1.6 }, { id = "rbxassetid://97114112226426", start = 1.9, stop = 5.3, vol = 1.7 }, { id = "rbxassetid://126827181127198", start = 2.8, stop = 5.5, vol = 1.3 } },
	hoo = { { id = "rbxassetid://125137099617552", start = 0.25, stop = 1.45, vol = 7 }, { id = "rbxassetid://132973030954711", start = 0.85, stop = 1.2, vol = 3.8 } },
	bark = {  },
	scream = { { id = "rbxassetid://95860685816469", start = 0.05, stop = 1.3, vol = 1.5 }, { id = "rbxassetid://99817099166345", start = 0.05, stop = 1.3, vol = 1.5 }, { id = "rbxassetid://107564952465584", start = 0.05, stop = 1.3, vol = 1.3 } },
	drum = { { id = "rbxassetid://90396967948547", start = 0.1, stop = 1.75, vol = 1.3 }, { id = "rbxassetid://92829404851856", start = 0.05, stop = 1.8, vol = 1.8 } },
	hurt = { { id = "rbxassetid://82528404881105", start = 0, stop = 0.8, vol = 1.6 }, { id = "rbxassetid://138045630005185", start = 0.1, stop = 0.85, vol = 1.6 } },
	slap = {  },
	bite = {  },
	smash = { { id = "rbxassetid://120123033627349", start = 0.25, stop = 0.65, vol = 1.2 }, { id = "rbxassetid://117625136831256", start = 0, stop = 0.45, vol = 1.8 } },
}
-- how far each carries (studs): the pant-hoot a long way (it's how they keep in touch across the forest)
local CHIMP_SOUND_RANGE = { hoot = 260, hoo = 35, bark = 120, scream = 150, drum = 90, hurt = 110, slap = 45, bite = 45, smash = 50 }
-- the voice: one at a time (hurt > scream > bark > hoot > hoo); the drumming and the blows go alongside
local CHIMP_VOICE = { hurt = 6, scream = 5, bark = 4, hoot = 3, hoo = 1 }
local localPlayer = Players.LocalPlayer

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

-- ============================================================================================
-- shared between all chimps
-- ============================================================================================
-- baked clips, turned into CFrames once (every chimp has the same rig)
local clipCache = {}
-- tree surveys, once per tree
local treeCache = {}
-- island walk maps: chimps living near each other share one
local navCaches = {}
local function sharedNav(home)
	for _, e in ipairs(navCaches) do
		if flatDist(e.origin, home) < 120 and math.abs(e.origin.Y - home.Y) < 30 then
			return e
		end
	end
	local e = { origin = home, grid = nil, age = -math.huge, building = false, trees = {} }
	table.insert(navCaches, e)
	return e
end
-- the camera shake when a chimp's blow lands on this player (one for all chimps)
local shakeTrauma = 0
if localPlayer and RunService.BindToRenderStep then
	RunService:BindToRenderStep("ChimpHitShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
		if shakeTrauma <= 0 then
			return
		end
		local shake = shakeTrauma * shakeTrauma
		local t = os.clock() * 25
		local camera = workspace.CurrentCamera
		camera.CFrame *= CFrame.Angles(math.noise(t, 0) * shake * math.rad(2.5), math.noise(0, t) * shake * math.rad(2.5), math.noise(t, t) * shake * math.rad(1.2))
		shakeTrauma = math.max(0, shakeTrauma - dt * 2.5)
	end)
end

-- ============================================================================================
-- one chimp: everything below runs once per chimp model; it returns the chimp's per-frame update
-- ============================================================================================
local function startChimp(model)
	local body = model:WaitForChild("chimpanzee", 10)
	if not body then
		return nil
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
			fwd = rest:VectorToObjectSpace(Vector3.zAxis),
		}
	end

	local clips = {}
	do
		local folder = model:WaitForChild("ChimpClips", 10)
		if folder then
			for _, ms in ipairs(folder:GetChildren()) do
				if ms:IsA("ModuleScript") then
					local ok, clip = pcall(require, ms)
					local key = ok and clip and (ms.Name .. "|" .. tostring(clip.length) .. "|" .. tostring(clip.frames))
					if key and clipCache[key] then
						clips[ms.Name] = clipCache[key]
					elseif ok and clip then
						local frames = {}
						for boneName, nums in pairs(clip.data) do
							local list = {}
							for i = 1, #nums, 7 do
								table.insert(list, CFrame.new(nums[i], nums[i + 1], nums[i + 2], nums[i + 3], nums[i + 4], nums[i + 5], nums[i + 6]))
							end
							frames[boneName] = list
						end
						clips[ms.Name] = { length = clip.length, loop = clip.loop, count = clip.frames, frames = frames }
						clipCache[key] = clips[ms.Name]
						task.wait() -- (one clip a frame: every brain doing all its clips at once made the first seconds after joining stutter - 2026-11-29)
					end
				end
			end
		end
	end
	local hasClips = clips.Idle ~= nil and clips.Walk ~= nil and clips.Run ~= nil
	-- a chimp model with clips or bones missing (bones deleted by accident, or a copy without its ChimpClips folder)
	-- can't run: it says which and is left standing, instead of erroring every frame
	do
		local missing = {}
		for _, n in ipairs({ "Idle", "Walk", "Run", "Attack", "ChestBang" }) do
			if not clips[n] then
				table.insert(missing, "clip " .. n)
			end
		end
		for _, n in ipairs({ "Root_M", "Head_M", "Shoulder_L", "Elbow_L", "Wrist_L", "Shoulder_R", "Elbow_R", "Wrist_R", "Hip_L", "Knee_L", "Ankle_L", "Hip_R", "Knee_R", "Ankle_R" }) do
			if not allBones[n] then
				table.insert(missing, "bone " .. n)
			end
		end
		if #missing > 0 then
			warn("ChimpBrain: " .. model:GetFullName() .. " can't run, it is missing " .. table.concat(missing, ", ") .. " (copy a working chimp instead)")
			return nil
		end
	end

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

	local anim = { name = "Idle", t = 0, speed = 1, prevName = nil, prevT = 0, prevSpeed = 1, fade = 1, fadeTime = 0.3 }

	local function playClip(name, speed, fadeTime, startT)
		if not clips[name] then
			return
		end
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

	local start = body.Position

	do
		if localPlayer then
			task.spawn(function()
				pcall(function()
					local near = localPlayer.Character and localPlayer.Character.PrimaryPart -- (only one near the player: every animal asking at join was a stall - 2026-11-29)
				if near and (near.Position - start).Magnitude < 300 then
					localPlayer:RequestStreamAroundAsync(start, 10)
				end
				end)
			end)
		end
		local probe = RaycastParams.new()
		probe.FilterType = Enum.RaycastFilterType.Exclude
		probe.FilterDescendantsInstances = { model }
		-- with streaming the terrain can arrive after this script starts; wait for the ground right under the feet,
		-- not just anything below (the baseplate under the island would count and it would snap into the island)
		local deadline = os.clock() + 20
		while os.clock() < deadline do
			local hit = workspace:Raycast(start + Vector3.new(0, 5, 0), Vector3.new(0, -60, 0), probe)
			if hit and hit.Position.Y > start.Y - BODY_UP - 3 then
				break
			end
			task.wait(0.3)
		end
	end

	local dryParams = RaycastParams.new()
	dryParams.FilterType = Enum.RaycastFilterType.Exclude
	dryParams.IgnoreWater = true
	dryParams.RespectCanCollide = true
	local wetParams = RaycastParams.new()
	wetParams.FilterType = Enum.RaycastFilterType.Exclude
	wetParams.IgnoreWater = false
	wetParams.RespectCanCollide = true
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
		for _, e in ipairs(NpcThreats.list()) do
			table.insert(ignore, e.model)
		end
		dryParams.FilterDescendantsInstances = ignore
		wetParams.FilterDescendantsInstances = ignore
	end
	refreshFilter(1)

	local function groundAt(x, z, fromY)
		local hit = workspace:Raycast(Vector3.new(x, fromY + 2.5, z), Vector3.new(0, -12, 0), dryParams)
		if hit then
			return hit.Position.Y, hit
		end
		return nil, nil
	end

	local function waterDepth(x, z, fromY, g)
		local hit = workspace:Raycast(Vector3.new(x, fromY + 6, z), Vector3.new(0, -14, 0), wetParams)
		if hit and hit.Material == Enum.Material.Water then
			return math.max(0, hit.Position.Y - g)
		end
		return 0
	end

	local position = start - Vector3.new(0, BODY_UP, 0)
	do
		local g = groundAt(start.X, start.Z, start.Y - BODY_UP)
		if g and g > start.Y - BODY_UP - 4 then
			position = Vector3.new(start.X, g, start.Z)
		end
	end
	local home = AnimalSync.home(model, position) -- (UPDATE 140: its home from its first start, on any screen)

	-- ============================================================================================
	-- the trees it lives in: each one is surveyed with rays (trunk line, where it forks, a seat)
	-- ============================================================================================
	local TREE_WORDS = { "tree", "palm", "giant", "jungle", "oak", "pine", "birch", "kapok", "acacia", "baobab" }

	local function treeParams(barks)
		local p = RaycastParams.new()
		p.FilterType = Enum.RaycastFilterType.Include
		p.FilterDescendantsInstances = barks
		return p
	end

	local function analyseTree(treeModel, barks)
		local params = treeParams(barks)
		local pivot = treeModel:GetPivot().Position
		local groundProbe = RaycastParams.new()
		groundProbe.FilterType = Enum.RaycastFilterType.Exclude
		groundProbe.FilterDescendantsInstances = { treeModel, model }
		local gHit = workspace:Raycast(Vector3.new(pivot.X, pivot.Y + 6, pivot.Z), Vector3.new(0, -40, 0), groundProbe)
		local gy = gHit and gHit.Position.Y or pivot.Y
		-- slices up the trunk: 12 rays aimed at the trunk line give its centre and radius at each height
		local slices = {}
		local c = Vector3.new(pivot.X, 0, pivot.Z)
		local y = gy + 0.8
		while y < gy + 130 do
			local hits = {}
			for k = 0, 11 do
				local a = k * math.pi / 6
				local dir = Vector3.new(math.cos(a), 0, math.sin(a))
				local from = Vector3.new(c.X, y, c.Z) + dir * 12
				local r = workspace:Raycast(from, -dir * 12.5, params)
				if r then
					table.insert(hits, r.Position)
				end
			end
			local good = false
			if #hits >= 9 then
				local sum = Vector3.zero
				for _, q in ipairs(hits) do
					sum += q
				end
				local centre = Vector3.new(sum.X / #hits, 0, sum.Z / #hits)
				local rmin, rmax, rsum = math.huge, 0, 0
				for _, q in ipairs(hits) do
					local d = Vector3.new(q.X - centre.X, 0, q.Z - centre.Z).Magnitude
					rmin = math.min(rmin, d)
					rmax = math.max(rmax, d)
					rsum += d
				end
				if rmax - rmin < 1.6 and rmax < 4 then
					good = true
					table.insert(slices, { y = y, c = centre, r = rsum / #hits })
					c = centre
				end
			end
			if not good and #slices > 0 and y > slices[1].y + 4 then
				break
			end
			y += 1.5
		end
		if #slices < 4 then
			return nil
		end
		local topY = slices[#slices].y
		local topC = slices[#slices].c
		-- a seat: flat upward-facing bark near the top of the trunk with room above it to sit
		local best, bestScore = nil, -math.huge
		local R = math.clamp(slices[#slices].r * 4 + 1.5, 2.5, 6)
		for x = -R, R, 0.5 do
			for z = -R, R, 0.5 do
				if x * x + z * z <= R * R then
					local from = Vector3.new(topC.X + x, topY + 14, topC.Z + z)
					local r = workspace:Raycast(from, Vector3.new(0, -17, 0), params)
					if r and r.Normal.Y > 0.65 and r.Position.Y >= topY - 1 then
						local above = workspace:Raycast(r.Position + Vector3.new(0, 0.05, 0), Vector3.new(0, 3.2, 0), params)
						if not above then
							local flat = 0
							for _, o in ipairs({ Vector3.new(0.6, 0, 0), Vector3.new(-0.6, 0, 0), Vector3.new(0, 0, 0.6), Vector3.new(0, 0, -0.6) }) do
								local q = workspace:Raycast(r.Position + o + Vector3.new(0, 1, 0), Vector3.new(0, -2, 0), params)
								if q and math.abs(q.Position.Y - r.Position.Y) < 0.5 then
									flat += 1
								end
							end
							local score = flat * 2 + r.Normal.Y * 2 - math.sqrt(x * x + z * z) * 0.3 - math.max(0, r.Position.Y - topY - 8) * 0.5
							if score > bestScore then
								best, bestScore = r, score
							end
						end
					end
				end
			end
		end
		if not best then
			return nil
		end
		local seat = best.Position
		-- climb on the side of the trunk facing the seat (or facing home if the seat sits on the trunk line),
		-- where there is open ground at the foot of the tree
		local side = Vector3.new(seat.X - topC.X, 0, seat.Z - topC.Z)
		if side.Magnitude < 0.6 then
			side = Vector3.new(home.X - topC.X, 0, home.Z - topC.Z)
		end
		side = flatOf(side)
		-- the side to go up: bark close to the trunk line at the foot (not up a buttress root), open ground to
		-- stand on, and as near the seat's side as possible
		local baseC = slices[1].c
		local foot = nil
		local bestSide, bestSideScore = nil, math.huge
		for k = 0, 15 do
			local turn = k * math.pi / 8
			local dir = rotateFlat(side, turn)
			local outR = 0
			for _, h in ipairs({ 1, 2.5, 4 }) do
				local surf = workspace:Raycast(Vector3.new(baseC.X, gy + h, baseC.Z) + dir * 12, -dir * 12.5, params)
				outR = math.max(outR, surf and Vector3.new(surf.Position.X - baseC.X, 0, surf.Position.Z - baseC.Z).Magnitude or slices[1].r)
			end
			local spot = Vector3.new(baseC.X, 0, baseC.Z) + dir * (outR + 1.5)
			local g = workspace:Raycast(Vector3.new(spot.X, gy + 6, spot.Z), Vector3.new(0, -12, 0), groundProbe)
			if g and g.Normal.Y > 0.6 and math.abs(g.Position.Y - gy) < 2.5 then
				local angle = math.min(turn, 2 * math.pi - turn)
				local reachTop = topY
				local yy = topY + 0.5
				while yy < seat.Y do
					local hit = workspace:Raycast(Vector3.new(topC.X, yy, topC.Z) + dir * 12, -dir * 12.5, params)
					if not hit or Vector3.new(hit.Position.X - topC.X, 0, hit.Position.Z - topC.Z).Magnitude > 3.5 then
						break
					end
					reachTop = yy
					yy += 0.5
				end
				local score = (outR - slices[1].r) * 2 + angle * 1.2 + math.max(0, seat.Y - reachTop - 1) * 0.9
				if score < bestSideScore then
					bestSide, bestSideScore = dir, score
					foot = Vector3.new(spot.X, g.Position.Y, spot.Z)
				end
			end
		end
		if bestSide then
			side = bestSide
		end
		if not foot then
			return nil
		end
		-- keeps climbing into the fork as long as there is bark close to the trunk line on its side
		local climbTop = topY
		local yy = topY + 0.5
		while yy < seat.Y do
			local hit = workspace:Raycast(Vector3.new(topC.X, yy, topC.Z) + side * 12, -side * 12.5, params)
			if not hit or Vector3.new(hit.Position.X - topC.X, 0, hit.Position.Z - topC.Z).Magnitude > 3.5 then
				break
			end
			climbTop = yy
			yy += 0.5
		end
		return {
			model = treeModel,
			climbTop = climbTop,
			params = params,
			ground = gy,
			slices = slices,
			topY = topY,
			seat = seat,
			seatNormal = best.Normal,
			side = side,
			foot = foot,
		}
	end

	local trees = {}
	do
		local named = model:GetAttribute("Trees")
		local wanted = nil
		if typeof(named) == "string" and named ~= "" then
			wanted = {}
			for name in named:gmatch("[^,]+") do
				wanted[name:gsub("^%s+", ""):gsub("%s+$", "")] = true
			end
		end
		local candidates = {}
		for _, inst in ipairs(workspace:GetChildren()) do
			if inst:IsA("Model") and inst ~= model then
				local n = inst.Name:lower()
				local treeish = inst:HasTag("ChimpTree")
				if wanted then
					treeish = wanted[inst.Name] == true
				else
					for _, word in ipairs(TREE_WORDS) do
						if n:find(word) then
							treeish = true
							break
						end
					end
				end
				if treeish then
					local pivot = inst:GetPivot().Position
					local d = flatDist(pivot, home)
					if d < TREE_RANGE then
						local barks = {}
						for _, p in ipairs(inst:GetDescendants()) do
							if p:IsA("BasePart") and p.CanCollide then
								table.insert(barks, p)
							end
						end
						if #barks > 0 then
							table.insert(candidates, { inst = inst, barks = barks, d = d })
						end
					end
				end
			end
		end
		table.sort(candidates, function(a, b)
			return a.d < b.d
		end)
		for _, cand in ipairs(candidates) do
			if #trees >= 3 then
				break
			end
			local info = treeCache[cand.inst]
			if info == nil then
				info = analyseTree(cand.inst, cand.barks)
				if info then
					info.barkHome = {}
					for _, part in ipairs(cand.barks) do
						info.barkHome[part] = part.CFrame
					end
				end
				treeCache[cand.inst] = info or false
			end
			if info then
				table.insert(trees, info)
			end
		end
	end

	local function trunkCentre(tree, y)
		local s = tree.slices
		if y <= s[1].y then
			return Vector3.new(s[1].c.X, y, s[1].c.Z)
		end
		for i = 1, #s - 1 do
			if y <= s[i + 1].y then
				local k = (y - s[i].y) / (s[i + 1].y - s[i].y)
				local c = s[i].c:Lerp(s[i + 1].c, k)
				return Vector3.new(c.X, y, c.Z)
			end
		end
		return Vector3.new(s[#s].c.X, y, s[#s].c.Z)
	end

	local function trunkAxis(tree, y)
		local a = trunkCentre(tree, y - 1.5)
		local b = trunkCentre(tree, y + 1.5)
		local v = b - a
		return v.Magnitude > 0.01 and v.Unit or Vector3.yAxis
	end

	-- a point on the bark at height y, around the trunk from the climbing side by angle (radians); plus its normal
	local function barkPoint(tree, y, dir, angle, off)
		local c = trunkCentre(tree, y)
		local d = rotateFlat(dir, angle)
		local hit = workspace:Raycast(c + d * 12, -d * 12.5, tree.params)
		if hit then
			return hit.Position + hit.Normal * off, hit.Normal
		end
		local r = 1
		for _, s in ipairs(tree.slices) do
			if s.y <= y then
				r = s.r
			end
		end
		return c + d * (r + off), d
	end

	-- the body against the trunk: belly to the bark, head up the trunk
	local function climbFrame(tree, y, dir)
		local c = trunkCentre(tree, y)
		local hit = workspace:Raycast(c + dir * 12, -dir * 12.5, tree.params)
		local surf = hit and hit.Position or (c + dir * 1)
		local axis = trunkAxis(tree, y)
		local back = dir - axis * dir:Dot(axis)
		back = back.Magnitude > 0.01 and back.Unit or dir
		local zv = -axis
		local xv = back:Cross(zv)
		-- hugs a fat trunk closer so the arms still reach round it
		local r = tree.slices[1].r
		for _, s in ipairs(tree.slices) do
			if s.y <= y then
				r = s.r
			end
		end
		local gap = math.clamp(CLIMB_GAP - (r - 1) * 0.15, 0.6, CLIMB_GAP)
		return CFrame.fromMatrix(surf + back * gap, xv, back, zv) * CFrame.Angles(-CLIMB_TILT, 0, 0)
	end

	-- ============================================================================================
	-- up to three chimps in one tree, each with its own spot: sitting in the fork (the seat), hanging by its arms
	-- under a branch (swinging, sometimes by one arm), or clinging to the trunk part-way up. Each spot has its own
	-- side of the trunk to climb, so they don't climb over each other. A spot is a copy of the tree's survey with its
	-- own kind, side, foot and target height
	-- ============================================================================================
	-- hanging: the body centre is this far under the branch (arms nearly straight), shoulders right under the hands
	local HANG_DROP = 3.43

	-- another side of the trunk to climb: open ground at the foot, bark close to the trunk line, as near "want" as
	-- possible and well away from the sides already used
	local function sideFor(info, want, avoid)
		local probe = RaycastParams.new()
		probe.FilterType = Enum.RaycastFilterType.Exclude
		probe.FilterDescendantsInstances = { info.model, model }
		local baseC = info.slices[1].c
		local best, bestScore, bestFoot = nil, math.huge, nil
		for k = 0, 15 do
			local dir = rotateFlat(Vector3.xAxis, k * math.pi / 8)
			local clear = true
			for _, a in ipairs(avoid) do
				if dir:Dot(a) > math.cos(1.3) then
					clear = false
				end
			end
			if clear then
				local outR = 0
				for _, h in ipairs({ 1, 2.5, 4 }) do
					local surf = workspace:Raycast(Vector3.new(baseC.X, info.ground + h, baseC.Z) + dir * 12, -dir * 12.5, info.params)
					outR = math.max(outR, surf and flatDist(surf.Position, baseC) or info.slices[1].r)
				end
				local spot = Vector3.new(baseC.X, 0, baseC.Z) + dir * (outR + 1.5)
				local g = workspace:Raycast(Vector3.new(spot.X, info.ground + 6, spot.Z), Vector3.new(0, -12, 0), probe)
				if g and g.Normal.Y > 0.6 and math.abs(g.Position.Y - info.ground) < 2.5 then
					local score = (outR - info.slices[1].r) * 2 + math.acos(math.clamp(dir:Dot(want), -1, 1)) * 1.2
					if score < bestScore then
						best, bestScore, bestFoot = dir, score, Vector3.new(spot.X, g.Position.Y, spot.Z)
					end
				end
			end
		end
		return best, bestFoot
	end

	-- a branch to hang from: bark overhead a little out from the trunk, long enough along it for both hands, with
	-- nothing under it for the length of a hanging chimp; low enough to reach from the trunk
	local function findHang(info, avoid)
		local probe = RaycastParams.new()
		probe.FilterType = Enum.RaycastFilterType.Exclude
		probe.FilterDescendantsInstances = { model }
		local best, bestScore = nil, -math.huge
		local top = math.min(info.topY - 0.5, info.ground + 40) + HANG_DROP
		local gripY = info.ground + 2.6 + 7
		while gripY <= top do
			local y = gripY - 1.5
			local c = trunkCentre(info, y)
			local r0 = info.slices[1].r
			for _, s in ipairs(info.slices) do
				if s.y <= y then
					r0 = s.r
				end
			end
			for k = 0, 11 do
				local dir = rotateFlat(Vector3.xAxis, k * math.pi / 6)
				local ok = true
				for _, a in ipairs(avoid) do
					if dir:Dot(a) > math.cos(1.1) then
						ok = false
					end
				end
				if ok then
					for _, extra in ipairs({ 1.5, 2.5, 3.5 }) do
						local p = Vector3.new(c.X, y, c.Z) + dir * (r0 + extra)
						local up = workspace:Raycast(p, Vector3.new(0, 3, 0), info.params)
						if up and up.Normal.Y < -0.2 then
							local grip = up.Position
							for _, axis in ipairs({ dir, rotateFlat(dir, math.pi / 2) }) do
								local a1 = workspace:Raycast(p + axis * 0.5, Vector3.new(0, 3, 0), info.params)
								local a2 = workspace:Raycast(p - axis * 0.5, Vector3.new(0, 3, 0), info.params)
								if a1 and a2 and math.abs(a1.Position.Y - grip.Y) < 0.6 and math.abs(a2.Position.Y - grip.Y) < 0.6 then
									local side = rotateFlat(axis, math.pi / 2)
									local clear = true
									for _, o in ipairs({ Vector3.zero, side * 0.9, -side * 0.9, axis * 0.6, -axis * 0.6 }) do
										if workspace:Raycast(grip + o - Vector3.new(0, 0.4, 0), Vector3.new(0, -(HANG_DROP + 2.2), 0), probe) then
											clear = false
											break
										end
									end
									if clear then
										local score = -math.abs(grip.Y - (info.ground + 14)) * 0.2 - extra * 0.4
										if score > bestScore then
											bestScore = score
											best = { grip = grip, axis = axis, out = dir }
										end
										break
									end
								end
							end
						end
					end
				end
			end
			gripY += 1
		end
		return best
	end

	-- where the chimp hangs: under the grip, its sides along the branch, facing out from the trunk; "swing" turns it
	-- about the branch, "shift" slides it toward one hand (hanging by that arm)
	local function hangFrame(tree, swing, shift)
		local h = tree.hang
		local axis = h.axis
		local front = Vector3.new(-axis.Z, 0, axis.X)
		if front:Dot(h.out) < 0 then
			front = -front
		end
		local back = -front
		local zv = -Vector3.yAxis
		local xv = back:Cross(zv)
		-- shoulders (0.83 above and 1.29 behind the body centre) right under the hands, arms nearly straight
		local centre = h.grip - Vector3.yAxis * (HANG_DROP - 0.83 + 0.83) - back * 1.29 + xv * (shift or 0)
		local frame = CFrame.fromMatrix(centre, xv, back, zv)
		if swing and swing ~= 0 then
			frame = CFrame.new(h.grip) * CFrame.fromAxisAngle(xv, swing) * CFrame.new(-h.grip) * frame
		end
		return frame
	end

	-- the spots in one tree (worked out once per tree, shared by every chimp)
	local function treeSpots(info)
		if info.spots then
			return info.spots
		end
		local spots = {}
		local sit = table.clone(info)
		sit.kind, sit.slot = "sit", 1
		table.insert(spots, sit)
		local avoid = { info.side }
		local hang = findHang(info, avoid)
		if hang then
			local side, foot = sideFor(info, hang.out, avoid)
			if side then
				local v = table.clone(info)
				v.kind, v.slot, v.side, v.foot, v.hang = "hang", #spots + 1, side, foot, hang
				local y = hang.grip.Y - HANG_DROP
				v.seat = Vector3.new(hang.grip.X, y + 0.9, hang.grip.Z)
				v.climbTop = math.max(info.topY, y)
				table.insert(spots, v)
				table.insert(avoid, side)
			end
		end
		-- clinging to the trunk (two of them, at different heights, when there's no branch to hang from)
		for n = 1, 2 do
			if #spots >= 3 then
				break
			end
			local side, foot = sideFor(info, -info.side, avoid)
			if not side then
				break
			end
			local v = table.clone(info)
			v.kind, v.slot, v.side, v.foot = "cling", #spots + 1, side, foot
			v.clingY = info.ground + 2.6 + math.clamp((info.topY - info.ground) * (n == 1 and 0.45 or 0.25), n == 1 and 6 or 4, n == 1 and 14 or 8)
			v.clingY = math.min(v.clingY, info.topY - 1)
			v.seat = Vector3.new(info.slices[1].c.X, v.clingY + 0.9, info.slices[1].c.Z)
			v.climbTop = info.topY
			table.insert(spots, v)
			table.insert(avoid, side)
		end
		info.spots = spots
		return spots
	end

	do
		local all = {}
		for _, t in ipairs(trees) do
			for _, s in ipairs(treeSpots(t)) do
				table.insert(all, s)
			end
		end
		trees = all
	end

	-- a spot's name (the tree and which spot), for claiming it
	local function spotId(t)
		return t.model:GetFullName() .. "#" .. tostring(t.slot or 1)
	end

	-- sitting on the seat: rump on the bark, facing out from the trunk, back fairly upright
	local SIT_PITCH = 1.05
	local RUMP = Vector3.new(0, -0.15, 1.55)
	local function perchFrame(tree, lean)
		if tree.kind == "hang" then
			return hangFrame(tree, 0, 0)
		elseif tree.kind == "cling" then
			return climbFrame(tree, tree.clingY, tree.side)
		end
		local out = flatOf(tree.seat - trunkCentre(tree, tree.seat.Y))
		if flatDist(tree.seat, trunkCentre(tree, tree.seat.Y)) < 0.5 then
			out = tree.side
		end
		local yaw = CFrame.lookAt(Vector3.zero, out)
		local rot = yaw * CFrame.Angles(SIT_PITCH - (lean or 0), 0, 0)
		local centre = tree.seat + Vector3.new(0, 0.05, 0) - rot:VectorToWorldSpace(RUMP)
		return CFrame.new(centre) * rot
	end

	-- ============================================================================================
	-- two-bone inverse kinematics: puts a hand or foot exactly on a point (the bark, a knee, a player)
	-- ============================================================================================
	local function parentWorld(bone)
		local p = bone.Parent
		if p:IsA("Bone") then
			return p.TransformedWorldCFrame
		end
		return p.CFrame
	end

	local function rotBetween(u, v)
		local axis = u:Cross(v)
		if axis.Magnitude < 1e-6 then
			return CFrame.new()
		end
		return CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(u:Dot(v), -1, 1)))
	end

	local function aimBone(bone, from, to)
		local w = bone.TransformedWorldCFrame
		local newW = CFrame.new(w.Position) * rotBetween(from, to) * w.Rotation
		bone.Transform = (parentWorld(bone) * bone.CFrame):Inverse() * newW
	end

	local function solveIK(upper, lower, tip, target, pole)
		local a = upper.TransformedWorldCFrame.Position
		local b = lower.TransformedWorldCFrame.Position
		local c = tip.TransformedWorldCFrame.Position
		local l1, l2 = (b - a).Magnitude, (c - b).Magnitude
		local toT = target - a
		if toT.Magnitude < 1e-3 or l1 < 1e-3 or l2 < 1e-3 then
			return
		end
		local d = math.clamp(toT.Magnitude, math.abs(l1 - l2) + 0.01, l1 + l2 - 0.01)
		local dir = toT.Unit
		local cosA = math.clamp((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1)
		local sinA = math.sqrt(1 - cosA * cosA)
		local pd = pole - dir * pole:Dot(dir)
		pd = pd.Magnitude > 1e-4 and pd.Unit or Vector3.yAxis
		local bWant = a + dir * (l1 * cosA) + pd * (l1 * sinA)
		aimBone(upper, (b - a).Unit, (bWant - a).Unit)
		local b2 = lower.TransformedWorldCFrame.Position
		local c2 = tip.TransformedWorldCFrame.Position
		aimBone(lower, (c2 - b2).Unit, (a + dir * d - b2).Unit)
	end

	-- limbs: which bones, which side, how far off a surface the joint sits
	local LIMBS = {
		LH = { "Shoulder_L", "Elbow_L", "Wrist_L", -1, HAND_OFF, true },
		RH = { "Shoulder_R", "Elbow_R", "Wrist_R", 1, HAND_OFF, true },
		LF = { "Hip_L", "Knee_L", "Ankle_L", -1, FOOT_OFF, false },
		RF = { "Hip_R", "Knee_R", "Ankle_R", 1, FOOT_OFF, false },
	}
	-- each limb's goal this frame (world point), its blend weight, and its pole (bend direction)
	local limbGoal = { LH = nil, RH = nil, LF = nil, RF = nil }
	local limbW = { LH = 0, RH = 0, LF = 0, RF = 0 }
	local limbWGoal = { LH = 0, RH = 0, LF = 0, RF = 0 }
	local limbPole = { LH = Vector3.yAxis, RH = Vector3.yAxis, LF = Vector3.yAxis, RF = Vector3.yAxis }
	local freeHand = { LH = nil, RH = nil }
	local LIMB_ORDER = { "LF", "RF", "LH", "RH" }

	-- ============================================================================================
	-- state
	-- ============================================================================================
	local facing = flatOf(body.CFrame.LookVector)
	local speed = 0
	local state = "ground"
	local stateTime = 0
	local clock = 0
	local action = "idle"
	local actionLeft = rng:NextNumber(1, 3)
	local moveTarget = nil
	local lastDoing = nil
	local renderPos = position
	-- how fast it's really moving over the ground (drives the walk/run clips)
	local lastFootPos = position
	local gaitVel = 0
	local renderRot = body.CFrame.Rotation
	local groundUp = Vector3.yAxis
	local tree = nil
	local nextTree = nil
	-- climbing
	local climbY = 0
	local climbDir = Vector3.new(0, 0, -1)
	local climbGoal = 0
	-- the climbing gait: how far through the cycle (0..1), climbing speed, how long a hand/foot has held it back
	local gaitPhase = 0
	local climbVel = 0
	local haltTime = 0
	local forceT = 0
	-- going down the trunk toward a player to leap at them; a player near (for the first quick roll)
	local hunting = false
	local playerNear = false
	-- after a fight it leaves players alone on the ground for a while; hit-stop (the pose freezes on a hit)
	local calmTime = 0
	local hitStop = 0
	local atFoot = false
	local detour = nil
	local approached = false
	local climbing = "up"
	local grips = {}
	local frameFrom = nil
	local blendT = 0
	local blendTime = 1
	local perchLeft = 0
	local perchAct = "rest"
	local perchActLeft = 0
	-- hanging from a branch: how long, the swing, which arm it's hanging by (0 both, -1 left only, 1 right only), the
	-- slide toward that arm, and when it changes arms
	local hangT, hangSwing, hangArm, hangShift, hangArmLeft = 0, 0, 0, 0, 5
	local leapTimer = 0
	-- leap and fight
	local leap = nil
	local foeRoot = nil
	local foePlayer = nil
	local fightTime = 0
	local attackCool = 0
	local m1Sent = false
	local landT = -1
	local screamT = -1
	-- the combo: the move it's doing ({ step, t }), the next one, how far it's reared up
	local move = nil
	local comboStep = 1
	local rearAngle = 0
	local moveW = {}
	-- chasing round things: the route to the player, where it is on it, when to work it out again, how long it's been stuck
	local chaseRoute, chaseAt, chaseReplan, chaseStuck = nil, 1, 0, 0
	-- hit by a player: the last hit it reacted to, and a hit it still has to act on; how often it checks its tree
	local lastProvoke = nil
	-- near a trunk but not at its foot yet (a root in the way): for how long
	local toTreeStill = 0
	local provokePending = false
	local treeCheck = 0
	-- head
	local neckYaw, neckYawGoal = 0, 0
	local neckPitch, neckPitchGoal = 0, 0
	local jawOpen, jawGoal = 0, 0
	local strikeRemote = model:WaitForChild("Strike", 10)

	body.CanCollide = false
	body.CanTouch = false
	body.CanQuery = false
	-- something solid for the player to bump into while it's on its feet (the mesh itself doesn't collide), so it
	-- never walks through them
	local collider = Instance.new("Part")
	collider.Name = "ChimpCollider"
	collider.Size = Vector3.new(1.8, 2.4, 2.6)
	collider.Transparency = 1
	collider.Anchored = true
	collider.CanCollide = false
	collider.CanQuery = false
	collider.CanTouch = false
	collider.Parent = model

	-- other chimps (each one's script tags its own model on this client): they keep apart, come at a player they're
	-- all after from different sides, and don't share a tree
	local CollectionService = game:GetService("CollectionService")
	CollectionService:AddTag(model, "ChimpAI")
	local chimpKey = rng:NextNumber()
	local SPACING = 3.2
	local others, othersAge = {}, 1
	local function otherChimps(dt)
		othersAge += dt
		if othersAge >= 1 then
			othersAge = 0
			others = {}
			for _, m in ipairs(CollectionService:GetTagged("ChimpAI")) do
				local b = m ~= model and m.Parent and m:FindFirstChild("chimpanzee")
				if b then
					table.insert(others, { model = m, body = b })
				end
			end
		end
		return others
	end

	-- is that tree taken by another chimp (in it, or on the way to it)?
	local function claimedByOther(t)
		local id = spotId(t)
		for _, o in ipairs(otherChimps(0)) do
			if o.model:GetAttribute("ChimpTree") == id then
				return true
			end
		end
		return false
	end

	local function setState(newState)
		state = newState
		stateTime = 0
	end

	-- ---- sounds: a few ready Sound objects on the chimp (loaded at the start, reused - they play on the exact frame)
	-- (one table: this function is close to Luau's 200-local limit)
	local snd = { pool = {}, voice = { untilT = 0 }, queue = {}, hitSeen = model:GetAttribute("AttackUntil"), lastDo = "", lastMove = nil, seen = {}, nextHoot = rng:NextNumber(20, 80), nextHoo = rng:NextNumber(5, 15) }
	do
		local preload = {}
		for kind, list in pairs(CHIMP_SOUNDS) do
			snd.pool[kind] = {}
			local range = CHIMP_SOUND_RANGE[kind] or 40
			for _, e in ipairs(list) do
				if e.id and e.id ~= "rbxassetid://0" then
					local att = Instance.new("Attachment")
					att.Name = "Sound_" .. kind
					att.Parent = body
					local so = Instance.new("Sound")
					so.SoundId = e.id
					so.RollOffMode = Enum.RollOffMode.LinearSquare
					so.RollOffMinDistance = math.min(20, range * 0.2)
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
		local where = body.Position + facing * 0.6 + Vector3.new(0, 1, 0)
		local cam = workspace.CurrentCamera
		if cam and (cam.CFrame.Position - where).Magnitude > (CHIMP_SOUND_RANGE[kind] or 40) then
			return
		end
		local prio = CHIMP_VOICE[kind]
		local v = snd.voice
		if prio and clock < v.untilT + 0.1 then
			if v.snd and prio > (CHIMP_VOICE[v.kind] or 0) then
				-- (the one it cuts in over fades out quickly under it - never a hard stop)
				game:GetService("TweenService"):Create(v.snd, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Volume = 0 }):Play()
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
		so.PlaybackSpeed = (e.rate or 1) * rng:NextNumber(0.94, 1.06)
		local length = ((e.stop or 1) - (e.start or 0)) / so.PlaybackSpeed
		p.busyUntil = clock + length
		p.token = (p.token or 0) + 1
		local token = p.token
		so.TimePosition = e.start or 0
		so:Play()
		if prio then
			v.snd, v.kind, v.untilT = so, kind, clock + length
		end
		-- (a short fade at the end of the sound - no hard cut)
		local fadeT = math.min(0.3, length * 0.3)
		task.delay(length - fadeT, function()
			if p.token == token then
				game:GetService("TweenService"):Create(so, TweenInfo.new(fadeT, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = 0 }):Play()
			end
		end)
		task.delay(length, function()
			if p.token == token then
				so:Stop()
			end
		end)
	end
	function snd.later(delay, kind, volMul)
		table.insert(snd.queue, { t = clock + delay, kind = kind, vol = volMul })
	end
	-- the blows landing on the player (every blow - the punches, the slap, the bite - lands with the smash: the user's choice)
	function snd.hit(kind)
		snd.play("smash")
	end
	-- the chest-beat display (as the clip starts): the drumming, with a pant-hoot if it hasn't called for a while
	function snd.display()
		snd.later(0.3, "drum")
		snd.later(1.9, "drum", 0.85)
		if clock >= snd.nextHoot - 40 then
			snd.call("hoot", "ChimpHoot")
			snd.nextHoot = clock + rng:NextNumber(60, 150)
		end
	end
	-- calling out: the pant-hoot (the others hear it - "ChimpHoot") or the alarm bark ("ChimpAlarm")
	function snd.call(kind, attr)
		snd.play(kind)
		model:SetAttribute(attr, os.clock())
	end
	-- once a frame: what's due; the shriek when hit; what each new thing it does sounds like; the group joining in
	-- with another chimp's pant-hoot or alarm; a pant-hoot now and then; soft hoos sitting up the tree
	function snd.update(info)
		for i = #snd.queue, 1, -1 do
			local q = snd.queue[i]
			if clock >= q.t then
				table.remove(snd.queue, i)
				snd.play(q.kind, q.vol)
			end
		end
		local hb = model:GetAttribute("AttackUntil")
		if hb ~= snd.hitSeen then
			if typeof(hb) == "number" and (typeof(snd.hitSeen) ~= "number" or hb > snd.hitSeen) then
				snd.play("hurt")
			end
			snd.hitSeen = hb
		end
		local doNow = state .. ":" .. action
		if doNow ~= snd.lastDo then
			if action == "windup" then
				-- fixes on the player from the tree: the waa-bark (the others bark with it)
				snd.call("bark", "ChimpAlarm")
			elseif state == "leap" and (action == "flight" or (action == "drop" and (hunting or foePlayer ~= nil))) then
				-- (leaping / dropping at a player - not the calm drop off the trunk at the bottom)
				snd.play("scream")
			elseif state == "fight" and not snd.lastDo:find("^fight") then
				-- the charge, screaming
				snd.play("scream")
				model:SetAttribute("ChimpAlarm", os.clock())
			elseif action == "hopwind" and rng:NextNumber() < 0.4 then
				snd.play("hoo", 0.8)
			end
			snd.lastDo = doNow
		end
		-- each move of the combo: barks and screams through the beating
		if move ~= snd.lastMove then
			if move then
				if move.step == 3 then
					snd.play("scream", 0.9)
				elseif rng:NextNumber() < 0.6 then
					snd.play("bark", 0.85)
				end
			end
			snd.lastMove = move
		end
		local calm = state ~= "fight" and state ~= "leap" and state ~= "swim" and not hunting and action ~= "windup"
		-- the others: joins another chimp's pant-hoot (a chorus), barks with its alarm
		for _, o in ipairs(otherChimps(0)) do
			local h, a = o.model:GetAttribute("ChimpHoot"), o.model:GetAttribute("ChimpAlarm")
			local seen = snd.seen[o.model]
			if not seen then
				seen = { h = h, a = a }
				snd.seen[o.model] = seen
			end
			local near = (o.body.Position - body.Position).Magnitude
			if h ~= seen.h then
				seen.h = h
				if calm and near < 120 and rng:NextNumber() < 0.65 then
					snd.later(rng:NextNumber(0.8, 2.6), "hoot", 0.9)
					snd.nextHoot = clock + rng:NextNumber(60, 150)
				end
			end
			if a ~= seen.a then
				seen.a = a
				if state ~= "fight" and near < 120 and rng:NextNumber() < 0.8 then
					snd.later(rng:NextNumber(0.2, 1), "bark", 0.9)
				end
			end
		end
		if calm and clock >= snd.nextHoot then
			snd.nextHoot = clock + rng:NextNumber(60, 150)
			snd.call("hoot", "ChimpHoot")
		end
		if state == "perch" and action == "sit" and clock >= snd.nextHoo then
			snd.nextHoo = clock + rng:NextNumber(8, 20)
			if perchAct ~= "rest" or rng:NextNumber() < 0.4 then
				snd.play("hoo", 0.8)
			end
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
		return root, attacker
	end

	local function playerInfo(player)
		local character = player and player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 then
			return nil
		end
		return {
			player = player,
			character = character,
			root = root,
			humanoid = humanoid,
			ragdolled = character:GetAttribute("Ragdolled") == true,
			onGround = humanoid.FloorMaterial ~= Enum.Material.Air,
		}
	end

	-- one step on the ground; it keeps out of water and doesn't climb walls on foot (steep banks it scrambles up)
	local function tryStep(dir, dist)
		local wall = workspace:Raycast(position + Vector3.new(0, 1, 0), dir * (dist + 2.2), dryParams)
		if wall and wall.Normal.Y < 0.3 then
			return false, wall.Normal
		end
		local nextP = position + dir * dist
		local g, hit = groundAt(nextP.X, nextP.Z, position.Y)
		if not g then
			return false
		end
		-- wades the shallow edge, no deeper
		if waterDepth(nextP.X, nextP.Z, position.Y, g) > 1 then
			return false
		end
		if hit.Normal.Y < 0.3 and g > position.Y + 0.05 or g - position.Y > 1.5 or position.Y - g > 2.5 then
			return false
		end
		-- (2026-12-03, user: "no animals interfering") its body clear of anything built (BuildCover)
		do
			local blocked, wallN = require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).step(model, position, dir, nextP, facing)
			if blocked then
				return false, wallN
			end
		end
		position = Vector3.new(nextP.X, math.max(g, position.Y - 0.6), nextP.Z)
		return true
	end

	local function moveFlat(dir, dist)
		if dist <= 1e-4 then
			return true
		end
		local ok, normal = tryStep(dir, dist)
		if ok then
			return true
		end
		if normal then
			local n = Vector3.new(normal.X, 0, normal.Z)
			if n.Magnitude > 0.01 then
				n = n.Unit
				local along = dir - n * dir:Dot(n)
				if along.Magnitude > 0.3 and tryStep(along.Unit, dist * 0.8) then
					return true
				end
			end
		end
		return false
	end

	local function moveToward(target, spd, dt, turnRate)
		spd *= Relocate.limpFactor(model) -- (a leg shot: it limps - slower)
		local to = Vector3.new(target.X - position.X, 0, target.Z - position.Z)
		if to.Magnitude < 0.4 then
			speed = damp(speed, 0, 8, dt)
			return true
		end
		facing = turnToward(facing, to.Unit, (turnRate or 3) * dt)
		-- a run gets going fast (a charge), a walk eases in
		speed = damp(speed, spd, spd > 10 and 8 or 5, dt)
		local stepLen = math.min(speed * dt, to.Magnitude)
		if math.abs(signedAngle(facing, to.Unit)) > 1 then
			stepLen *= 0.3
		end
		if not moveFlat(facing, stepLen) then
			if math.abs(signedAngle(facing, to.Unit)) > 0.4 then
				speed = damp(speed, 0, 8, dt)
				return false
			end
			return true, true
		end
		return false
	end

	local function groundFrame()
		local up = groundUp
		local f = facing - up * facing:Dot(up)
		f = f.Magnitude > 0.01 and f.Unit or facing
		local right = f:Cross(up)
		return CFrame.new(position + Vector3.new(0, BODY_UP, 0)) * CFrame.fromMatrix(Vector3.zero, right, up, -f)
	end

	-- the nearest tree no other chimp has (in it or on the way to it); never one that's taken: if nothing else is
	-- free it tries the same one again, or waits on the ground (nil) and looks again later
	local function nearestTree(except)
		local best, bestD = nil, math.huge
		for _, t in ipairs(trees) do
			if t ~= except and not claimedByOther(t) then
				local d = flatDist(position, t.foot)
				if d < bestD then
					best, bestD = t, d
				end
			end
		end
		if best then
			return best
		end
		if except and not claimedByOther(except) then
			return except
		end
		return nil
	end

	-- getting about the island (a ring of land round a lake): a walk map of dry, not-too-steep ground on the island
	-- (a NAV_STEP grid made with rays, so not the lake, not the baseplate under the island) and A* over it, so it goes
	-- round the water instead of walking into it; it follows the route cell by cell (no corner-cutting across the
	-- water). The map is remade now and then (terrain streams in and out)
	local NAV_STEP = 4
	local NAV_RADIUS = 240
	-- cells checked per frame while the walk map is made (a few hundred rays a frame, no hitch)
	local NAV_CHUNK = 300
	local navDry = RaycastParams.new()
	navDry.FilterType = Enum.RaycastFilterType.Include
	navDry.FilterDescendantsInstances = { workspace.Terrain }
	navDry.IgnoreWater = true
	local navWet = RaycastParams.new()
	navWet.FilterType = Enum.RaycastFilterType.Include
	navWet.FilterDescendantsInstances = { workspace.Terrain }
	navWet.IgnoreWater = false
	local navShared = sharedNav(home)
	local navOrigin = navShared.origin
	local nav, navAge = navShared.grid, navShared.age
	for _, t in ipairs(trees) do
		local known = false
		for _, o in ipairs(navShared.trees) do
			if o.model == t.model then
				known = true
			end
		end
		if not known then
			table.insert(navShared.trees, t)
		end
	end

	local function navKey(ix, iz)
		return ix * 4096 + iz
	end

	local function navCell(p)
		return math.floor((p.X - navOrigin.X) / NAV_STEP + 0.5), math.floor((p.Z - navOrigin.Z) / NAV_STEP + 0.5)
	end

	-- dry, firm ground at this spot: its height, or nil (water, a steep bank, the baseplate under the island);
	-- "edge" checks only for water (the land ring is narrow, a slope beside the path is fine)
	local function navGround(x, z, edge)
		local top = Vector3.new(x, navOrigin.Y + 80, z)
		local g = workspace:Raycast(top, Vector3.new(0, -110, 0), navDry)
		if not g or (not edge and g.Normal.Y < 0.45) or g.Position.Y < navOrigin.Y - 15 then
			return nil
		end
		local w = workspace:Raycast(top, Vector3.new(0, -110, 0), navWet)
		if w and w.Material == Enum.Material.Water and w.Position.Y - g.Position.Y > 0.4 then
			return nil
		end
		return g.Position.Y
	end

	local function buildNav()
		local grid = {}
		local n = NAV_RADIUS // NAV_STEP
		local count = 0
		for ix = -n, n do
			for iz = -n, n do
				local x, z = navOrigin.X + ix * NAV_STEP, navOrigin.Z + iz * NAV_STEP
				local y = navGround(x, z)
				-- and no water right beside it, so a route never runs along the very edge of the lake
				if y and navGround(x + 1.5, z, true) and navGround(x - 1.5, z, true) and navGround(x, z + 1.5, true) and navGround(x, z - 1.5, true) then
					grid[navKey(ix, iz)] = y
				end
				count += 1
				if count % NAV_CHUNK == 0 then
					task.wait()
				end
			end
		end
		-- the trees' trunks and buttress roots block the cells under them (measured with level rays round each trunk)
		for _, t in ipairs(navShared.trees) do
			local c = t.slices[1].c
			-- (48 directions: buttress roots are thin fins that fall between fewer rays)
			local outs = {}
			for k = 0, 47 do
				local dir = rotateFlat(Vector3.xAxis, k * math.pi / 24)
				local best = t.slices[1].r
				for _, h in ipairs({ 0.8, 1.6, 2.4 }) do
					local hit = workspace:Raycast(Vector3.new(c.X, t.ground + h, c.Z) + dir * 24, -dir * 24.5, t.params)
					if hit then
						best = math.max(best, flatDist(hit.Position, c))
					end
				end
				outs[k] = best
			end
			local cx, cz = navCell(c)
			local reach = math.ceil(26 / NAV_STEP)
			for dx = -reach, reach do
				for dz = -reach, reach do
					local p = Vector3.new(navOrigin.X + (cx + dx) * NAV_STEP, 0, navOrigin.Z + (cz + dz) * NAV_STEP)
					local off = Vector3.new(p.X - c.X, 0, p.Z - c.Z)
					local k = math.floor((math.atan2(-off.Z, off.X) / (math.pi / 24)) + 0.5) % 48
					local out = math.max(outs[k], outs[(k + 1) % 48], outs[(k + 47) % 48])
					if off.Magnitude < out + 1 then
						grid[navKey(cx + dx, cz + dz)] = nil
					end
				end
			end
		end
		navShared.grid, navShared.age = grid, os.clock()
		nav, navAge = navShared.grid, navShared.age
	end

	-- A* over the walk map; returns a list of points (every few cells) or nil
	local function findRoute(from, to)
		if not nav then
			return nil
		end
		local function snap(ix, iz)
			for r = 0, 4 do
				for dx = -r, r do
					for dz = -r, r do
						if nav[navKey(ix + dx, iz + dz)] then
							return ix + dx, iz + dz
						end
					end
				end
			end
			return nil, nil
		end
		local sx, sz = snap(navCell(from))
		local gx, gz = snap(navCell(to))
		if not sx or not gx then
			return nil
		end
		-- near a tree: is the straight line between two cells clear of bark? (thin buttress roots fall between cells)
		local function edgeClear(x0, z0, y0, x1, z1)
			local a = Vector3.new(navOrigin.X + x0 * NAV_STEP, y0 + 1, navOrigin.Z + z0 * NAV_STEP)
			local b = Vector3.new(navOrigin.X + x1 * NAV_STEP, y0 + 1, navOrigin.Z + z1 * NAV_STEP)
			local mid = (a + b) / 2
			for _, t in ipairs(navShared.trees) do
				if flatDist(mid, t.slices[1].c) < 30 then
					local along = b - a
					local side = Vector3.new(-along.Z, 0, along.X).Unit * 0.9
					for _, off in ipairs({ Vector3.zero, side, -side }) do
						if workspace:Raycast(a + off, along, t.params) then
							return false
						end
					end
				end
			end
			return true
		end
		local startK, goalK = navKey(sx, sz), navKey(gx, gz)
		local heap, cost, came, cellOf = {}, { [startK] = 0 }, {}, { [startK] = { sx, sz } }
		local function push(k, f)
			table.insert(heap, { k, f })
			local i = #heap
			while i > 1 do
				local p = i // 2
				if heap[p][2] <= heap[i][2] then
					break
				end
				heap[p], heap[i] = heap[i], heap[p]
				i = p
			end
		end
		local function pop()
			local top = heap[1]
			local last = table.remove(heap)
			if #heap > 0 then
				heap[1] = last
				local i = 1
				while true do
					local l, r, m = i * 2, i * 2 + 1, i
					if heap[l] and heap[l][2] < heap[m][2] then
						m = l
					end
					if heap[r] and heap[r][2] < heap[m][2] then
						m = r
					end
					if m == i then
						break
					end
					heap[m], heap[i] = heap[i], heap[m]
					i = m
				end
			end
			return top[1]
		end
		push(startK, 0)
		local steps = 0
		while #heap > 0 and steps < 20000 do
			steps += 1
			local k = pop()
			if k == goalK then
				break
			end
			local c = cellOf[k]
			local h0 = nav[k]
			for dx = -1, 1 do
				for dz = -1, 1 do
					if dx ~= 0 or dz ~= 0 then
						local nx, nz = c[1] + dx, c[2] + dz
						local nk = navKey(nx, nz)
						local h1 = nav[nk]
						if h1 and math.abs(h1 - h0) < 3 and edgeClear(c[1], c[2], h0, nx, nz) then
							local step = (dx ~= 0 and dz ~= 0) and 1.414 or 1
							local nc = cost[k] + step + math.abs(h1 - h0) * 0.3
							if not cost[nk] or nc < cost[nk] then
								cost[nk], came[nk], cellOf[nk] = nc, k, { nx, nz }
								push(nk, nc + math.sqrt((nx - gx) ^ 2 + (nz - gz) ^ 2))
							end
						end
					end
				end
			end
		end
		if not came[goalK] and goalK ~= startK then
			return nil
		end
		local cells = {}
		local k = goalK
		while k do
			table.insert(cells, 1, k)
			k = came[k]
		end
		local pts = {}
		for i = 1, #cells do
			local c = cellOf[cells[i]]
			table.insert(pts, Vector3.new(navOrigin.X + c[1] * NAV_STEP, nav[cells[i]], navOrigin.Z + c[2] * NAV_STEP))
		end
		local last = cellOf[goalK]
		table.insert(pts, Vector3.new(navOrigin.X + last[1] * NAV_STEP, nav[goalK], navOrigin.Z + last[2] * NAV_STEP))
		return pts
	end

	-- the walk map is made the first time it's needed (in the background)
	local function ensureNav()
		nav, navAge = navShared.grid, navShared.age
		if (not nav or os.clock() - navAge > 120) and not navShared.building then
			navShared.building = true
			task.spawn(function()
				buildNav()
				navShared.building = false
			end)
		end
	end

	-- can it run straight there? (every walk-map cell on the line is dry, firm ground)
	local function navLineClear(from, to)
		if not nav then
			return true
		end
		local flat = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
		local n = math.floor(flat.Magnitude / 2)
		for i = 1, n do
			local p = from + flat * (i / n)
			local ix, iz = navCell(p)
			if not nav[navKey(ix, iz)] then
				return false
			end
		end
		return true
	end

	local route, routeAt, routeFor, routePending, routeStuck, replans = nil, 1, nil, false, 0, 0
	local function planRoute(t, again)
		route, routeAt, routeFor, routePending, routeStuck = nil, 1, t, true, 0
		replans = again and replans + 1 or 0
		local from = position
		task.spawn(function()
			if (not navShared.grid or os.clock() - navShared.age > 120) and not navShared.building then
				navShared.building = true
				buildNav()
				navShared.building = false
			end
			while navShared.building do
				task.wait(0.1)
			end
			nav, navAge = navShared.grid, navShared.age
			if routeFor ~= t then
				return
			end
			routePending = false
			local pts = findRoute(from, t.foot)
			if pts then
				route, routeAt = pts, 1
			end
		end)
	end

	local function goToTree(t)
		if t and flatDist(position, t.foot) > 6 then
			planRoute(t)
		else
			route, routeFor, routePending = nil, nil, false
		end
		nextTree = t
		-- claimed straight away, so another chimp picking a tree right now goes elsewhere
		model:SetAttribute("ChimpTree", t and spotId(t) or nil)
		atFoot = false
		detour = nil
		approached = false
		setState("ground")
		action = "toTree"
		actionLeft = 60
		for k in pairs(limbWGoal) do
			limbWGoal[k] = 0
		end
	end

	-- ============================================================================================
	-- climbing: walks up the trunk like a chimp - arms reaching straight up to the bark, hips out, feet flat on the
	-- bark with the knees bent out; hand, opposite foot, other hand, other foot, each swinging out round the bark to
	-- its next hold while the body rises at a steady speed (swaying toward the side that's reaching). Going down it's
	-- the same the other way round, feet leading. Every grip is a ray hit on the bark, so hands and feet are always on
	-- the tree
	-- ============================================================================================
	local HAND_ANGLE, FOOT_ANGLE = 0.6, 1.0
	-- how far above (below) the body centre a hand or foot is planted when it lands going up, and where it lets go
	-- (going down it lands at the second and lets go at the first)
	local OFFSETS = { LH = { 3.3, 1.9 }, RH = { 3.3, 1.9 }, LF = { 0.2, -1.2 }, RF = { 0.2, -1.2 } }
	-- when in the cycle each one swings (going up / going down), and for how much of the cycle
	local GAIT_UP = { LH = 0, RF = 0.25, RH = 0.5, LF = 0.75 }
	local GAIT_DOWN = { LF = 0, RH = 0.25, RF = 0.5, LH = 0.75 }
	local SWING = 0.3

	local function gripAngle(key)
		local r = tree.slices[1].r
		for _, s in ipairs(tree.slices) do
			if s.y <= climbY then
				r = s.r
			end
		end
		-- about a shoulder (hip) width apart: wraps far round a thin trunk, stays near the front of a fat one
		local isHand = LIMBS[key][6]
		local span = isHand and 0.9 or 0.8
		local base = math.asin(math.clamp(span / (r + 0.25), 0, 1))
		base = math.clamp(base, 0.3, isHand and HAND_ANGLE or FOOT_ANGLE)
		return LIMBS[key][4] * base
	end

	-- where each limb starts (shoulder / hip) in the body's frame, and how far it can reach
	local LIMB_ROOT = {
		LH = Vector3.new(-0.73, 1.29, -0.83),
		RH = Vector3.new(0.73, 1.29, -0.83),
		LF = Vector3.new(-0.56, 0.03, 0.97),
		RF = Vector3.new(0.56, 0.03, 0.97),
	}
	local REACH = {}
	for key, L in pairs(LIMBS) do
		local a, b, c = allBones[L[1]], allBones[L[2]], allBones[L[3]]
		REACH[key] = (a and b and c) and ((b.WorldPosition - a.WorldPosition).Magnitude + (c.WorldPosition - b.WorldPosition).Magnitude) or 2.5
	end

	local function radiusAt(y)
		local r = tree.slices[1].r
		for _, s in ipairs(tree.slices) do
			if s.y <= y then
				r = s.r
			end
		end
		return r
	end

	-- a hold for one limb: bark close to the trunk line (not a branch out in the crown) and within that limb's reach
	-- from where its shoulder/hip will be; tries a tighter angle and a little higher/lower before giving up
	local function placeGrip(key, y, bodyY)
		local frame = climbFrame(tree, bodyY or climbY, climbDir)
		local rootPos = frame:PointToWorldSpace(LIMB_ROOT[key])
		local base = gripAngle(key)
		-- up in the fork the bark spreads wider (the same limit that decides how high it climbs)
		local maxR = y > tree.topY and 3.5 or (y < tree.slices[1].y + 1 and 9 or radiusAt(y) + 1.2)
		for _, f in ipairs({ 1, 0.75, 0.5, 1.15 }) do
			for _, dy in ipairs({ 0, -0.35, 0.35, -0.7 }) do
				local yy = y + dy
				local c = trunkCentre(tree, yy)
				local d = rotateFlat(climbDir, base * f)
				local hit = workspace:Raycast(c + d * 12, -d * 12.5, tree.params)
				if hit and flatDist(hit.Position, c) < maxR then
					local p = hit.Position + hit.Normal * LIMBS[key][5]
					if (p - rootPos).Magnitude < REACH[key] * 0.95 then
						return { point = p, normal = hit.Normal, from = nil, t = -1 }
					end
				end
			end
		end
		return nil
	end

	-- where a hand or foot sits (above the body centre) at this point of the cycle
	local function gaitHeight(key, phase)
		local up = climbing == "up"
		local a = (up and GAIT_UP or GAIT_DOWN)[key]
		local planted = (phase - (a + SWING)) % 1
		local off = OFFSETS[key]
		if up then
			return off[1] - CLIMB_STRIDE * planted
		end
		return off[2] + CLIMB_STRIDE * planted
	end

	-- every hand and foot on a hold, each at its own point of the gait
	local function resetGrips()
		for key, off in pairs(OFFSETS) do
			local y = climbY + gaitHeight(key, gaitPhase)
			local g = placeGrip(key, y)
			if not g then
				-- search the whole reach of that limb for something to hold before anything else
				local h = math.max(off[1], off[2]) + 0.5
				while not g and h >= math.min(off[1], off[2]) - 0.8 do
					g = placeGrip(key, climbY + h)
					h -= 0.3
				end
			end
			if not g then
				local p, n = barkPoint(tree, y, climbDir, gripAngle(key), LIMBS[key][5])
				g = { point = p, normal = n, from = nil, t = -1 }
			end
			grips[key] = g
		end
	end

	-- moves each hand and foot in its turn: lets go, swings it out round the bark and plants it where it'll be wanted
	-- when it lands (going up: high above where the body will be; going down: low)
	local function updateGrips(prevPhase)
		local up = climbing == "up"
		local slots = up and GAIT_UP or GAIT_DOWN
		for key, g in pairs(grips) do
			local a = slots[key]
			local since = (gaitPhase - a) % 1
			local before = (prevPhase - a) % 1
			if since < before and since < SWING then
				local landBody = climbY + (up and 1 or -1) * CLIMB_STRIDE * SWING
				local off = OFFSETS[key]
				local y = landBody + (up and off[1] or off[2])
				local ng = placeGrip(key, y, landBody)
				if not ng then
					-- nothing there: the nearest hold on the way to it that it can still reach
					local stepH = y > g.point.Y and -0.3 or 0.3
					local yy = y + stepH
					while not ng and math.abs(yy - g.point.Y) > 0.3 and math.abs(yy - y) < 3 do
						ng = placeGrip(key, yy, landBody)
						yy += stepH
					end
				end
				if ng then
					g.from = g.point
					g.to, g.toNormal = ng.point, ng.normal
					g.t = 0
				end
			end
			if g.t >= 0 then
				if since >= SWING then
					g.point, g.normal, g.t = g.to, g.toNormal, -1
				else
					g.t = since / SWING
					g.point = g.from:Lerp(g.to, smooth(g.t)) + g.toNormal * (math.sin(g.t * math.pi) * 0.45)
				end
			end
		end
	end

	local function climbPoles(frame)
		local up = frame.LookVector * -1
		local out = frame.UpVector
		local right = frame.RightVector
		limbPole.LH = -up * 0.4 - right * 0.4 + out * 0.8
		limbPole.RH = -up * 0.4 + right * 0.4 + out * 0.8
		limbPole.LF = -right * 1 + out * 0.6 + up * 0.2
		limbPole.RF = right * 1 + out * 0.6 + up * 0.2
	end

	local function startClimb(t)
		tree = t
		climbDir = t.side
		climbY = t.ground + 2.6
		climbing = "up"
		climbGoal = math.min(t.climbTop, t.seat.Y - 0.9)
		frameFrom = groundFrame()
		blendT, blendTime = 0, 0.8
		gaitPhase = 0
		climbVel = 0
		hunting = false
		resetGrips()
		for key in pairs(limbWGoal) do
			limbWGoal[key] = 1
		end
		setState("climb")
		action = "mount"
	end

	local function startDescend()
		climbing = "down"
		climbGoal = tree.ground + 2.6
		setState("climb")
		action = "down"
		gaitPhase = 0
		resetGrips()
	end

	-- perch activities: resting, looking about, grooming an arm, scratching, watching a player
	local function pickPerchAct()
		if tree and tree.kind ~= "sit" then
			perchAct = rng:NextNumber() < 0.5 and "rest" or "look"
			perchActLeft = rng:NextNumber(5, 12)
			return
		end
		local r = rng:NextNumber()
		if r < 0.35 then
			perchAct = "rest"
			perchActLeft = rng:NextNumber(8, 20)
		elseif r < 0.6 then
			perchAct = "look"
			perchActLeft = rng:NextNumber(5, 12)
		elseif r < 0.82 then
			perchAct = "groom"
			perchActLeft = rng:NextNumber(6, 14)
		else
			perchAct = "scratch"
			perchActLeft = rng:NextNumber(3, 6)
		end
	end

	local function startPerch()
		hangT, hangSwing, hangArm, hangShift, hangArmLeft = 0, 0, 0, 0, rng:NextNumber(3, 7)
		frameFrom = body.CFrame
		blendT, blendTime = 0, 1.1
		setState("perch")
		action = "clamber"
		perchLeft = rng:NextNumber(45, 120)
		leapTimer = 0
		pickPerchAct()
	end

	-- a hold for a hand near the shoulder: the nearest bark within reach (prefers the trunk side)
	local function findHold(shoulder, prefer)
		local best, bestD = nil, math.huge
		for k = 0, 11 do
			local a = k * math.pi / 6
			for _, tilt in ipairs({ 0, 0.5, -0.4 }) do
				local d = Vector3.new(math.cos(a), tilt, math.sin(a)).Unit
				local hit = workspace:Raycast(shoulder, d * 2.6, tree.params)
				if hit then
					local score = hit.Distance - (prefer and d:Dot(prefer) * 0.6 or 0)
					if score < bestD then
						best, bestD = hit, score
					end
				end
			end
		end
		return best
	end

	local perchTargets = nil
	local function computePerchTargets(frame)
		if tree.kind == "hang" then
			-- both hands round the branch, a shoulder's width apart (palms just under the bark)
			local h = tree.hang
			local s = frame.RightVector:Dot(h.axis) >= 0 and 1 or -1
			local palm = Vector3.new(0, -HAND_OFF, 0)
			return {
				LH = { point = h.grip - h.axis * (0.45 * s) + palm, contact = true },
				RH = { point = h.grip + h.axis * (0.45 * s) + palm, contact = true },
			}
		elseif tree.kind == "cling" then
			-- holding on where it stopped climbing
			local targets = {}
			for key, g in pairs(grips) do
				targets[key] = { point = g.point, contact = true }
			end
			return targets
		end
		local out = frame.LookVector
		out = flatOf(out)
		local right = Vector3.new(-out.Z, 0, out.X)
		local seat = tree.seat
		local targets = {}
		-- feet: on the bark in front of the seat if there is any, otherwise hanging down
		for key, sgn in pairs({ LF = -1, RF = 1 }) do
			local probe = seat + out * 1.1 + right * (0.55 * sgn) + Vector3.new(0, 1.5, 0)
			local hit = workspace:Raycast(probe, Vector3.new(0, -3.7, 0), tree.params)
			if hit and hit.Normal.Y > 0.4 then
				targets[key] = { point = hit.Position + hit.Normal * FOOT_OFF, contact = true }
			else
				-- dangling: wrap the trunk below the seat if it's right there (palm), else hang
				local hold = workspace:Raycast(seat + right * (0.9 * sgn) + Vector3.new(0, -1.1, 0), -right * (1.3 * sgn), tree.params)
				if hold then
					targets[key] = { point = hold.Position + hold.Normal * FOOT_OFF, contact = true }
				else
					targets[key] = { point = seat + out * 0.8 + right * (0.5 * sgn) + Vector3.new(0, -1.5, 0), contact = false }
				end
			end
		end
		-- hands: one holds the nearest bark beside it, the other rests on its knee (swaps for grooming)
		local trunkward = flatOf(trunkCentre(tree, seat.Y) - seat)
		for key, sgn in pairs({ LH = -1, RH = 1 }) do
			local shoulder = frame:PointToWorldSpace(Vector3.new(0.73 * sgn, 1.29, -0.83))
			local hold = findHold(shoulder, trunkward + right * (0.6 * sgn))
			targets[key] = hold and { point = hold.Position + hold.Normal * HAND_OFF, contact = true } or nil
		end
		return targets
	end

	-- ============================================================================================
	-- the leap
	-- ============================================================================================
	local function lineOfSight(from, to, character)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		-- its own tree doesn't count: the leap goes out past its branches
		params.FilterDescendantsInstances = tree and { model, character, tree.model } or { model, character }
		return workspace:Raycast(from, to - from, params) == nil
	end

	local function startLeapWindup(info)
		foePlayer = info.player
		foeRoot = info.root
		hunting = false
		-- from the seat, or hanging on the trunk where it is
		if state ~= "climb" then
			setState("perch")
		end
		action = "windup"
		screamT = 0
	end

	-- can it leap at this player from here? "ok", "high" (too high: it climbs down toward them first) or nil
	local function leapCheck(info)
		-- (UPDATE 140: any player, not just this screen's - it runs the chimps for everyone, AnimalSync)
		if not info or (info.player == nil and not info.npc) or not info.onGround or info.ragdolled then
			return nil
		end
		local pr = info.root.Position
		local below = body.Position.Y - pr.Y
		if flatDist(pr, body.Position) > LEAP_RANGE or below < 3 then
			return nil
		end
		-- not at someone in the water (it would dive into the lake after them)
		local pg = groundAt(pr.X, pr.Z, pr.Y - 2)
		if not pg or waterDepth(pr.X, pr.Z, pg, pg) >= 0.5 then
			return nil
		end
		if below > LEAP_MAX_DROP then
			return "high"
		end
		local head = allBones.Head_M and allBones.Head_M.TransformedWorldCFrame.Position or body.Position
		if lineOfSight(head, pr, info.character) or lineOfSight(body.Position, pr + Vector3.new(0, 1.5, 0), info.character) then
			return "ok"
		end
		return nil
	end

	-- a tree's buttress roots: how far out from the trunk centre they reach, in 48 directions (measured once per tree,
	-- with level rays like the walk map). A chimp never comes down among them (it would be boxed in between the
	-- fins), and one that finds itself in there anyway clambers straight out
	-- (one table: the chimp is near Luau's limit of 200 locals)
	local roots = { cache = {}, check = 0, inside = nil }
	function roots.outs(t)
		local outs = roots.cache[t.model]
		if outs then
			return outs
		end
		outs = {}
		local c = t.slices[1].c
		for k = 0, 47 do
			local dir = rotateFlat(Vector3.xAxis, k * math.pi / 24)
			local best = t.slices[1].r
			for _, h in ipairs({ 0.8, 1.6, 2.4 }) do
				local hit = workspace:Raycast(Vector3.new(c.X, t.ground + h, c.Z) + dir * 24, -dir * 24.5, t.params)
				if hit then
					best = math.max(best, flatDist(hit.Position, c))
				end
			end
			outs[k] = best
		end
		roots.cache[t.model] = outs
		return outs
	end
	-- how far the roots reach toward p (exact: that direction only; otherwise the widest of it and its neighbours)
	function roots.reach(t, p, exact)
		local outs = roots.outs(t)
		local c = t.slices[1].c
		local off = Vector3.new(p.X - c.X, 0, p.Z - c.Z)
		local k = math.floor(math.atan2(-off.Z, off.X) / (math.pi / 24) + 0.5) % 48
		if exact then
			return outs[k], off, c
		end
		return math.max(outs[k], outs[(k + 1) % 48], outs[(k + 47) % 48]), off, c
	end
	-- p moved out past the roots of every tree near it (with "margin" to spare); p itself if it's already clear
	function roots.clear(p, margin)
		for _, t in ipairs(trees) do
			local reach, off, c = roots.reach(t, p)
			if off.Magnitude < reach + margin and off.Magnitude < 30 then
				local dir = off.Magnitude > 0.05 and off.Unit or Vector3.xAxis
				p = Vector3.new(c.X, p.Y, c.Z) + dir * (reach + margin)
			end
		end
		return p
	end

	-- ============================================================================================
	-- tree to tree: when the next tree it's off to is close, it doesn't climb down and walk - it leaps across from
	-- where it sits, catches hold of the other trunk on its climbing side, and climbs on up to its spot there. Only
	-- when that side faces it, the gap is at most RANGE studs and the arc through the air is clear (its own tree and
	-- the other one don't count)
	-- ============================================================================================
	-- (one table: the chimp is near Luau's limit of 200 locals)
	local hop = { RANGE = 30, MIN = 4, WIND = 0.6, pending = nil }

	function hop.plan(t)
		if not t or not tree or t.model == tree.model or not t.model.Parent then
			return nil
		end
		local p0 = body.Position
		local base = t.slices[1].c
		if t.side:Dot(flatOf(Vector3.new(p0.X - base.X, 0, p0.Z - base.Z))) < 0.2 then
			-- its climbing side is round the back of the trunk
			return nil
		end
		local goal = math.min(t.climbTop, t.seat.Y - 0.9)
		-- a fast, fairly flat leap that dips toward the other trunk (it catches hold a little lower than it sits)
		local y = math.clamp(p0.Y - 5, math.min(t.ground + 2.6 + 3, goal), goal)
		local land = climbFrame(t, y, t.side).Position
		local flat = Vector3.new(land.X - p0.X, 0, land.Z - p0.Z)
		if flat.Magnitude > hop.RANGE or flat.Magnitude < hop.MIN then
			return nil
		end
		local T = math.clamp(flat.Magnitude / 24 + 0.2, 0.5, 1.1)
		local vy = (land.Y - p0.Y + 0.5 * GRAVITY * T * T) / T
		local ignore = { model, tree.model, t.model }
		for _, player in ipairs(Players:GetPlayers()) do
			if player.Character then
				table.insert(ignore, player.Character)
			end
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = ignore
		params.RespectCanCollide = true
		params.IgnoreWater = true
		local prev = p0
		for i = 1, 8 do
			local s = T * i / 8
			local p = p0 + flat * (s / T) + Vector3.new(0, vy * s - 0.5 * GRAVITY * s * s, 0)
			if workspace:Spherecast(prev, 0.7, p - prev, params) then
				return nil
			end
			prev = p
		end
		return { target = t, land = land, y = y, T = T, vflat = flat / T, vy = vy, dir = flatOf(flat), params = params }
	end

	function hop.launch(plan)
		local from = {}
		for key in pairs(LIMBS) do
			from[key] = limbGoal[key]
		end
		leap = {
			params = plan.params,
			paramsAll = plan.params,
			vflat = plan.vflat,
			vy = plan.vy,
			t = 0,
			pos = body.Position,
			p0 = body.Position,
			hit = true,
			dir = plan.dir,
			rot0 = body.CFrame.Rotation,
			from = from,
			drop = true,
			hop = plan,
		}
		facing = plan.dir
		nextTree = plan.target
		tree = nil
		setState("leap")
		action = "hop"
		for key in pairs(limbWGoal) do
			limbWGoal[key] = 1
		end
	end

	-- the planned arc (no steering); at the end it grabs the trunk and goes on climbing
	function hop.update(L, dt)
		local s = math.min(L.t, L.hop.T)
		L.vy = L.hop.vy - GRAVITY * s
		L.pos = L.p0 + L.vflat * s + Vector3.new(0, L.hop.vy * s - 0.5 * GRAVITY * s * s, 0)
		if L.t >= L.hop.T then
			local plan = L.hop
			local fromFrame = body.CFrame
			-- the hands and feet go from reaching out in the air onto their holds on the bark
			hop.catchFrom = table.clone(limbGoal)
			leap = nil
			startClimb(plan.target)
			climbY = plan.y
			resetGrips()
			frameFrom = fromFrame
			blendT, blendTime = 0, 0.3
		end
	end

	local function launchLeap()
		local root = foeRoot
		if not root or not root.Parent then
			action = state == "climb" and climbing or "sit"
			return
		end
		local p0 = body.Position
		local vel = root.AssemblyLinearVelocity
		local horiz = flatDist(p0, root.Position)
		-- at least as long as a free fall from that height, so it drops in a natural arc instead of being flung down
		local drop = math.max(0, p0.Y - root.Position.Y)
		local T = math.clamp(math.max(horiz / 17 + 0.3, math.sqrt(2 * drop / GRAVITY) * 0.95), 0.65, 2)
		-- leads a moving player (where they'll be when it comes down) and comes down just short of them
		local aim = root.Position + Vector3.new(vel.X, 0, vel.Z) * T
		local toAim = Vector3.new(aim.X - p0.X, 0, aim.Z - p0.Z)
		if toAim.Magnitude > LEAP_STOP + 0.5 then
			aim -= toAim.Unit * LEAP_STOP
		end
		local g = groundAt(aim.X, aim.Z, aim.Y + 2) or (root.Position.Y - 3)
		local land = Vector3.new(aim.X, g + BODY_UP, aim.Z)
		-- not among a tree's buttress roots (a player at the foot of the trunk): just outside them
		local clear = roots.clear(land, 1.2)
		if clear ~= land then
			land = Vector3.new(clear.X, (groundAt(clear.X, clear.Z, g + 1) or g) + BODY_UP, clear.Z)
		end
		local flat = Vector3.new(land.X - p0.X, 0, land.Z - p0.Z)
		local ignore = { model }
		for _, player in ipairs(Players:GetPlayers()) do
			if player.Character then
				table.insert(ignore, player.Character)
			end
		end
		for _, e in ipairs(NpcThreats.list()) do
			table.insert(ignore, e.model)
		end
		local sweepAll = RaycastParams.new()
		sweepAll.FilterType = Enum.RaycastFilterType.Exclude
		sweepAll.FilterDescendantsInstances = table.clone(ignore)
		sweepAll.RespectCanCollide = true
		sweepAll.IgnoreWater = true
		if tree then
			table.insert(ignore, tree.model)
		end
		local sweep = RaycastParams.new()
		sweep.FilterType = Enum.RaycastFilterType.Exclude
		sweep.FilterDescendantsInstances = ignore
		sweep.RespectCanCollide = true
		sweep.IgnoreWater = true
		-- where the hands and feet were on the branch, so they swing out into the leap
		local from = {}
		for key in pairs(LIMBS) do
			from[key] = limbGoal[key]
		end
		leap = {
			params = sweep,
			paramsAll = (tree and table.find(trees, tree)) and sweepAll or sweep,
			vflat = flat / T,
			vy = (land.Y - p0.Y + 0.5 * GRAVITY * T * T) / T,
			t = 0,
			pos = p0,
			hit = false,
			dir = flatOf(flat),
			rot0 = body.CFrame.Rotation,
			from = from,
		}
		facing = leap.dir
		tree = nil
		setState("leap")
		action = "flight"
		for key in pairs(limbWGoal) do
			limbWGoal[key] = 1
		end
	end

	-- the last bit down the trunk: lets go, twists round and drops onto all fours a little out from it
	local function launchDrop()
		local p0 = body.Position
		local spot = tree.foot + tree.side * 1
		local g = groundAt(spot.X, spot.Z, tree.ground + 2) or tree.ground
		local land = Vector3.new(spot.X, g + BODY_UP, spot.Z)
		local flat = Vector3.new(land.X - p0.X, 0, land.Z - p0.Z)
		local T = math.max(0.4, math.sqrt(2 * math.max(0.5, p0.Y - land.Y) / GRAVITY) * 1.1)
		local ignore = { model }
		for _, player in ipairs(Players:GetPlayers()) do
			if player.Character then
				table.insert(ignore, player.Character)
			end
		end
		local sweepAll = RaycastParams.new()
		sweepAll.FilterType = Enum.RaycastFilterType.Exclude
		sweepAll.FilterDescendantsInstances = table.clone(ignore)
		sweepAll.RespectCanCollide = true
		sweepAll.IgnoreWater = true
		table.insert(ignore, tree.model)
		local sweep = RaycastParams.new()
		sweep.FilterType = Enum.RaycastFilterType.Exclude
		sweep.FilterDescendantsInstances = ignore
		sweep.RespectCanCollide = true
		sweep.IgnoreWater = true
		local from = {}
		for key in pairs(LIMBS) do
			from[key] = limbGoal[key]
		end
		leap = {
			params = sweep,
			paramsAll = (tree and table.find(trees, tree)) and sweepAll or sweep,
			vflat = flat / T,
			vy = (land.Y - p0.Y + 0.5 * GRAVITY * T * T) / T,
			t = 0,
			pos = p0,
			hit = true,
			dir = flatOf(flat),
			rot0 = body.CFrame.Rotation,
			from = from,
			drop = true,
		}
		facing = leap.dir
		tree = nil
		setState("leap")
		action = "drop"
		for key in pairs(limbWGoal) do
			limbWGoal[key] = 1
		end
	end

	local function startFight()
		setState("fight")
		action = "chase"
		fightTime = 0
		attackCool = 0.3
		move = nil
		comboStep = 1
		for key in pairs(limbWGoal) do
			limbWGoal[key] = 0
		end
	end

	-- the tree's gone: cut down, destroyed or falling (the model or a piece of its bark removed or moved), or marked
	-- with the attribute Felled = true on the tree model (for the chopping code to set later)
	local function treeGone(t)
		if not t.model.Parent or t.model:GetAttribute("Felled") then
			return true
		end
		for part, cf in pairs(t.barkHome or {}) do
			if not part.Parent or (part.Position - cf.Position).Magnitude > 1.5 then
				return true
			end
		end
		return false
	end

	-- off the trees it uses, and the walk map is made again without it
	local function forgetTree(t)
		for i, other in ipairs(trees) do
			if other == t then
				table.remove(trees, i)
				break
			end
		end
		if nextTree == t then
			nextTree = nil
		end
		local i = table.find(navShared.trees, t)
		if i then
			table.remove(navShared.trees, i)
		end
		navShared.age = -math.huge
		navAge = -math.huge
	end

	-- its tree is coming down under it: it jumps straight at a player who's near (no wind-up), otherwise it jumps
	-- clear and drops to the ground
	local function leaveFallenTree(info)
		forgetTree(tree)
		hunting = false
		-- (UPDATE 140: any player, not just this screen's - AnimalSync)
		if info and (info.player ~= nil or info.npc) and not info.ragdolled and flatDist(info.root.Position, body.Position) < LEAP_RANGE + 12 then
			foePlayer, foeRoot = info.player, info.root
			calmTime = 0
			launchLeap()
		else
			launchDrop()
		end
	end

	-- touched down: after a pounce it goes straight into the fight; after a drop off a trunk it's on all fours
	local function landed()
		local L = leap
		leap = nil
		if L and L.drop then
			setState("ground")
			action = "idle"
			actionLeft = rng:NextNumber(3, 8)
			speed = 0
			landT = -1
			for key in pairs(limbWGoal) do
				limbWGoal[key] = 0
			end
			return
		end
		landT = 0
		startFight()
		action = "land"
	end

	-- the client of the player who is hit reports it; the server does the damage and the ragdoll
	local function closestPartDistance(worldPos, character)
		local best = math.huge
		for _, part in ipairs(character:GetChildren()) do
			if part:IsA("BasePart") then
				local rel = part.CFrame:PointToObjectSpace(worldPos)
				local half = part.Size / 2
				local c = Vector3.new(math.clamp(rel.X, -half.X, half.X), math.clamp(rel.Y, -half.Y, half.Y), math.clamp(rel.Z, -half.Z, half.Z))
				best = math.min(best, (rel - c).Magnitude)
			end
		end
		return best
	end

	-- ============================================================================================
	-- in the water (it came down in it after a leap, or got pushed in): it doesn't stay there or walk about on the
	-- bottom - it paddles at the surface, head up, to the nearest bank it can get out on, and hauls itself out
	-- ============================================================================================
	-- swimming deeper than IN under its feet (it wades the edge on foot); stands up again where it's shallower than
	-- OUT; hauls itself up a bank at most CLIMB above the water; body centre SINK under the surface; STROKE paddles
	-- a second
	-- (one table: the chimp is already near Luau's limit of 200 locals)
	local swim = { IN = 1.1, OUT = 0.8, SPEED = 7, CLIMB = 4.5, SINK = 0.55, STROKE = 1.1 }
	swim.goal, swim.tried, swim.stuck, swim.lastD, swim.look, swim.check = nil, {}, 0, math.huge, 0, 0
	-- (UPDATE 140: the player it goes by - the one it's after while that lasts, else the nearest of them all: this
	-- screen runs the chimps for everyone, AnimalSync; kept in swim, no new local - the 200 limit)
	function swim.playerFoe(locked)
		if locked and foePlayer and not NpcThreats.isNpc(foePlayer) then
			return playerInfo(foePlayer)
		end
		local best, bestD = nil, math.huge
		for _, player in ipairs(Players:GetPlayers()) do
			local pi = playerInfo(player)
			if pi then
				local d = flatDist(pi.root.Position, body.Position)
				if d < bestD then
					best, bestD = pi, d
				end
			end
		end
		return best
	end

	function swim.surface(p)
		local hit = workspace:Raycast(Vector3.new(p.X, p.Y + 8, p.Z), Vector3.new(0, -16, 0), wetParams)
		if hit and hit.Material == Enum.Material.Water then
			return hit.Position.Y
		end
		return nil
	end

	-- dry, fairly flat land here, low enough above the water to climb out onto: where, or nil
	function swim.bankTop(p, surface)
		local hit = workspace:Raycast(Vector3.new(p.X, surface + swim.CLIMB + 3, p.Z), Vector3.new(0, -(swim.CLIMB + 3 + swim.OUT + 0.5), 0), navDry)
		if not hit or hit.Position.Y > surface + swim.CLIMB or hit.Position.Y < surface - swim.OUT or hit.Normal.Y < 0.5 then
			return nil
		end
		if waterDepth(p.X, p.Z, hit.Position.Y, hit.Position.Y) > 0.5 then
			return nil
		end
		return hit.Position
	end

	-- the nearest way out: the first bank in each direction (not the baseplate under the island, not a cliff too high
	-- to climb, not one it already failed to reach)
	function swim.findWayOut(surface)
		local best, bestD = nil, math.huge
		for k = 0, 23 do
			local dir = rotateFlat(Vector3.xAxis, k * math.pi / 12)
			for d = 2, 90, 2 do
				if d >= bestD then
					break
				end
				local p = position + dir * d
				local hit = workspace:Raycast(Vector3.new(p.X, surface + swim.CLIMB + 3, p.Z), Vector3.new(0, -(swim.CLIMB + 8), 0), navDry)
				if hit and hit.Position.Y > surface - swim.OUT then
					if hit.Position.Y > surface + swim.CLIMB then
						break
					end
					local top = swim.bankTop(p, surface)
					if top then
						local tried = false
						for _, q in ipairs(swim.tried) do
							if flatDist(q, top) < 8 then
								tried = true
							end
						end
						if not tried then
							best, bestD = top, d
						end
						break
					end
				end
			end
		end
		return best
	end

	function swim.start()
		setState("swim")
		action = "paddle"
		leap = nil
		move = nil
		landT = -1
		swim.goal, swim.look, swim.stuck, swim.lastD = nil, 0, 0, math.huge
		table.clear(swim.tried)
		for key in pairs(limbWGoal) do
			limbWGoal[key] = 1
		end
	end

	-- out of the water: climbs up onto the bank (or stands up in the shallows) and carries on
	function swim.leave(at)
		frameFrom = body.CFrame
		blendT, blendTime = 0, at and 0.6 or 0.3
		if at then
			position = at
		end
		setState("ground")
		action = "dismount"
		actionLeft = rng:NextNumber(0.5, 1.5)
		speed = 0
		swim.goal = nil
		for key in pairs(limbWGoal) do
			limbWGoal[key] = 0
		end
	end

	function swim.update(dt)
		local surface = swim.surface(position)
		local g = groundAt(position.X, position.Z, position.Y + BODY_UP)
		if not surface or (g and surface - g < swim.OUT) then
			if g then
				position = Vector3.new(position.X, g, position.Z)
			end
			swim.leave(nil)
			return
		end
		swim.look -= dt
		if not swim.goal and swim.look <= 0 then
			swim.goal = swim.findWayOut(surface)
			swim.look = 1.5
			swim.lastD, swim.stuck = math.huge, 0
			if not swim.goal and #swim.tried > 0 then
				-- every way out it knows failed: tries them all again
				table.clear(swim.tried)
			end
		end
		-- nowhere found yet: back toward where it lives
		local goal = swim.goal or home
		local to = Vector3.new(goal.X - position.X, 0, goal.Z - position.Z)
		local d = to.Magnitude
		if d > 0.1 then
			facing = turnToward(facing, to.Unit, 2.5 * dt)
		end
		local off = d > 0.1 and math.abs(signedAngle(facing, to.Unit)) or 0
		speed = damp(speed, off > 1 and swim.SPEED * 0.4 or swim.SPEED, 3, dt)
		local step = facing * (speed * dt)
		-- the bank ahead: hauls out if it's low enough and dry on top, otherwise swims along it
		local wall = workspace:Raycast(Vector3.new(position.X, surface - 0.3, position.Z), facing * (speed * dt + 1.8), dryParams)
		if wall then
			local top = swim.bankTop(wall.Position + facing * 1.4, surface)
			if top then
				swim.leave(top)
				return
			end
			local n = flatOf(wall.Normal)
			step -= n * math.min(0, step:Dot(n))
		end
		if swim.goal and d < 1.6 then
			local top = swim.bankTop(swim.goal, surface)
			if top then
				swim.leave(top)
				return
			end
		end
		local newPos = position + step
		local g2 = groundAt(newPos.X, newPos.Z, surface)
		local y = surface - BODY_UP - swim.SINK
		if g2 and g2 < surface + 0.5 then
			y = math.max(y, g2)
		end
		position = Vector3.new(newPos.X, y, newPos.Z)
		-- not getting any closer: tries the next way out
		swim.stuck += dt
		if d < swim.lastD - 0.5 then
			swim.lastD, swim.stuck = d, 0
		end
		if swim.stuck > 2.5 then
			table.insert(swim.tried, goal)
			swim.goal, swim.look, swim.stuck, swim.lastD = nil, 0, 0, math.huge
		end
	end

	-- a hit lands: the chimp's pose freezes for a moment (hit-stop), and the player who's hit gets a short, decaying
	-- camera shake (only on their own screen)
	local function hitFeel(strength)
		hitStop = 0.05 + 0.1 * strength
		shakeTrauma = math.min(1, shakeTrauma + strength)
	end
	local function updateLeap(dt)
		local L = leap
		L.t += dt
		if L.hop then
			hop.update(L, dt)
			return
		end
		-- steers a little in the air (twisting, reaching) to stay on a player who moves; once it has hit them it
		-- aims to come down just in front of them instead of on top
		if foeRoot and foeRoot.Parent and not L.drop then
			local target = foeRoot.Position
			local gy = groundAt(target.X, target.Z, target.Y) or (target.Y - 3)
			local h = L.pos.Y - (gy + BODY_UP)
			local left = (L.vy + math.sqrt(math.max(0, L.vy * L.vy + 2 * GRAVITY * h))) / GRAVITY
			if left > 0.1 then
				local here = Vector3.new(L.pos.X, 0, L.pos.Z)
				local want = Vector3.new(target.X, 0, target.Z)
				if not L.hit then
					local tv = foeRoot.AssemblyLinearVelocity
					want += Vector3.new(tv.X, 0, tv.Z) * left
				end
				local stop = L.hit and 2.8 or LEAP_STOP
				local toWant = want - here
				want = toWant.Magnitude > stop and want - toWant.Unit * stop or here
				want = roots.clear(want, 1.2)
				local need = (want - here) / left
				if need.Magnitude > 28 then
					need = need.Unit * 28
				end
				local dv = need - L.vflat
				if dv.Magnitude > LEAP_STEER * dt then
					dv = dv.Unit * (LEAP_STEER * dt)
				end
				L.vflat += dv
			end
		end
		L.vy -= GRAVITY * dt
		local newPos = L.pos + L.vflat * dt + Vector3.new(0, L.vy * dt, 0)
		if L.vflat.Magnitude > 0.5 then
			L.dir = turnToward(L.dir, flatOf(L.vflat), 5 * dt)
		end
		-- coming down into deep water (a player at the water's edge, the bank in the way): it doesn't land on the
		-- surface or sink to the bottom - it swims from where it hits the water
		if L.vy < 0 and L.t > 0.15 then
			local surface = swim.surface(newPos - Vector3.new(0, BODY_UP, 0))
			if surface and newPos.Y < surface + 0.2 then
				local g = groundAt(newPos.X, newPos.Z, surface)
				if not g or surface - g > swim.IN then
					position = Vector3.new(newPos.X, surface - BODY_UP - swim.SINK, newPos.Z)
					facing = flatOf(L.dir)
					swim.start()
					return
				end
			end
		end
		-- swept collision against the world (branches, trunks, rocks, the ground)
		local step = newPos - L.pos
		if step.Magnitude > 1e-4 then
			local hit = workspace:Spherecast(L.pos, 0.8, step, L.t > 0.25 and L.paramsAll or L.params)
			if hit then
				if hit.Normal.Y > 0.55 then
					-- landed on something
					position = hit.Position
					landed()
					return
				else
					-- brushed a trunk or a wall: stops at it, slides off and drops
					local n = Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
					n = n.Magnitude > 0.01 and n.Unit or Vector3.zero
					L.vflat = (L.vflat - n * math.min(0, L.vflat:Dot(n))) * 0.5
					newPos = L.pos + step.Unit * hit.Distance + n * 0.05
				end
			end
		end
		L.pos = newPos
		-- the pounce: chest and outstretched hands into the player
		-- (UPDATE 140: into any player, not just this screen's - AnimalSync)
		if not L.hit and (foePlayer ~= nil or NpcThreats.isNpc(foePlayer)) then
			local info = NpcThreats.isNpc(foePlayer) and { character = foePlayer, npc = true } or playerInfo(foePlayer)
			if info then
				local reach = closestPartDistance(L.pos + L.dir * 0.9, info.character)
				for _, hand in ipairs({ "Wrist_L", "Wrist_R" }) do
					local b = allBones[hand]
					if b then
						reach = math.min(reach, closestPartDistance(b.TransformedWorldCFrame.Position, info.character) + 0.6)
					end
				end
				if reach < POUNCE_REACH then
					L.hit = true
					if info.npc then
						-- (a zombie / caveman: just the damage - ChimpServer's pounce 45, capped at 40)
						NpcThreats.hit(model, foePlayer, 40, L.pos, 3)
					elseif foePlayer == localPlayer then
						hitFeel(0.75)
					else
						-- (UPDATE 140: another player's - the pose still holds a moment, no camera shake on this screen)
						hitStop = 0.05 + 0.1 * 0.75
					end
					snd.play("smash", 0.8)
					if strikeRemote and not info.npc then
						-- (not through a wall / gate someone built - BuildCover, 2026-12-01)
						if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
							if foePlayer == localPlayer then
								strikeRemote:FireServer("pounce", L.dir)
							elseif strikeRemote:IsA("RemoteEvent") then
								-- (UPDATE 140: another player's - their own screen sends it, AnimalSync)
								AnimalSync.strike(foePlayer, strikeRemote, "pounce", L.dir)
							end
						end
					end
				end
			end
		end
		-- touching down on the ground (not on the branch it just leapt off)
		local down = workspace:Raycast(Vector3.new(L.pos.X, L.pos.Y - BODY_UP + 3, L.pos.Z), Vector3.new(0, -12, 0), L.t > 0.25 and L.paramsAll or L.params)
		local g = down and down.Position.Y
		if L.t > 0.15 and L.vy < 0 and g and L.pos.Y - BODY_UP <= g + 0.05 then
			position = Vector3.new(L.pos.X, g, L.pos.Z)
			landed()
			return
		end
		if L.t > 4 then
			position = L.pos - Vector3.new(0, BODY_UP, 0)
			landed()
		end
	end
	-- ============================================================================================
	-- ragdoll from the pounce: the server breaks the joints, this client (the owner of the character)
	-- does the physics
	-- ============================================================================================
	do
		local ragdollConn = nil
		local function setLimbCollide(character, on)
			for _, part in ipairs(character:GetChildren()) do
				if part:IsA("BasePart") then
					local isLimb = part.Name:find("Arm") or part.Name:find("Leg") or part.Name:find("Hand") or part.Name:find("Foot")
					if isLimb then
						part.CanCollide = on
					end
				end
			end
		end
		local function getUp()
			if ragdollConn then
				ragdollConn:Disconnect()
				ragdollConn = nil
			end
			local character = localPlayer and localPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if character then
				setLimbCollide(character, false)
			end
			if humanoid and humanoid.Health > 0 then
				humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
		end
		if strikeRemote and localPlayer and strikeRemote:IsA("RemoteEvent") then
			strikeRemote.OnClientEvent:Connect(function(kind, velocity, duration)
				local character = localPlayer.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if not humanoid or not root then
					return
				end
				if kind == "ragdoll" and typeof(velocity) == "Vector3" then
					humanoid:ChangeState(Enum.HumanoidStateType.Physics)
					for _, part in ipairs(character:GetDescendants()) do
						if part:IsA("BasePart") then
							part.AssemblyLinearVelocity = velocity
						end
					end
					local flat = Vector3.new(velocity.X, 0, velocity.Z)
					if flat.Magnitude > 0.01 then
						root.AssemblyAngularVelocity = flat.Unit:Cross(Vector3.yAxis) * -5
					end
					if ragdollConn then
						ragdollConn:Disconnect()
					end
					local endAt = os.clock() + (typeof(duration) == "number" and duration or 3) + 3
					ragdollConn = RunService.Stepped:Connect(function()
						if not character.Parent or os.clock() > endAt then
							getUp()
							return
						end
						setLimbCollide(character, true)
						if humanoid:GetState() ~= Enum.HumanoidStateType.Physics and humanoid:GetState() ~= Enum.HumanoidStateType.Dead then
							humanoid:ChangeState(Enum.HumanoidStateType.Physics)
						end
					end)
				elseif kind == "knock" and typeof(velocity) == "Vector3" then
					-- the smash knocks the player back a step
					root.AssemblyLinearVelocity += velocity
				elseif kind == "getup" then
					getUp()
				end
			end)
		end
	end

	-- ============================================================================================
	-- behaviour
	-- ============================================================================================
	local function updateGround(dt, info)
		actionLeft -= dt
		-- a player coming close on the ground: it screams and charges
		-- (UPDATE 140: any player, not just this screen's - AnimalSync)
		if calmTime <= 0 and info and (info.player ~= nil or info.npc) and not info.ragdolled and flatDist(info.root.Position, position) < CHARGE_RANGE and math.abs(info.root.Position.Y - position.Y) < 8 then
			foePlayer, foeRoot = info.player, info.root
			startFight()
			return
		end
		if action == "toTree" then
			if not nextTree then
				nextTree = nearestTree()
			end
			if not nextTree then
				action = "idle"
				actionLeft = rng:NextNumber(4, 10)
				return
			end
			local footDist = flatDist(position, nextTree.foot)
			if footDist < 6 and not atFoot then
				-- close to the trunk but can't get round a root to its foot: after a moment it jumps onto the trunk
				-- from where it is
				toTreeStill += dt
				if toTreeStill > 2.5 then
					toTreeStill = 0
					startClimb(nextTree)
					return
				end
			elseif footDist > 8 then
				toTreeStill = 0
			end
			if routePending and routeFor == nextTree and footDist > 15 then
				-- works out the way first (a moment) rather than heading straight for the water
				speed = damp(speed, 0, 8, dt)
				return
			end
			if route and routeFor == nextTree and footDist > 2 and not atFoot and not approached then
				-- round the lake on the planned path
				local wp = route[routeAt]
				while wp and flatDist(position, wp) < 2 do
					routeAt += 1
					wp = route[routeAt]
				end
				if not wp then
					-- at the end of the route: out in front of the climbing side
					approached = true
				else
					local done, stuck = moveToward(wp, footDist > 12 and TRAVEL_SPEED or WALK_SPEED, dt)
					if stuck or (not done and speed < 0.5) then
						-- something in the way: works the way out again from where it is (a few times, then gives up on
						-- the route and heads straight there)
						routeStuck += dt
						if routeStuck > 1.5 then
							if replans < 3 then
								planRoute(nextTree, true)
							else
								route = nil
							end
						end
					else
						routeStuck = 0
					end
					return
				end
			end
			local arrived, blocked = footDist < 0.6, false
			if not arrived and not (atFoot and footDist < 2.5) then
				if detour then
					-- going round the trunk to the side it climbs from
					local done, stuck = moveToward(detour, WALK_SPEED, dt)
					if (done and not stuck) or flatDist(position, detour) < 0.8 then
						detour = nil
					elseif stuck then
						detour = nil
						blocked = true
					end
				else
					-- first out in front of the climbing side, then in to the foot of the trunk
					local approach = nextTree.foot + nextTree.side * 4
					local goal = nextTree.foot
					if not approached and footDist > 4.5 then
						goal = approach
						if flatDist(position, approach) < 1.2 then
							approached = true
						end
					end
					local done, stuck = moveToward(goal, footDist > 12 and TRAVEL_SPEED or WALK_SPEED, dt)
					arrived = done and not stuck and goal == nextTree.foot
					blocked = stuck == true
					if blocked and footDist >= 2.5 and nav and replans < 3 then
						-- the trunk (or a root) is in the way: works a way round it on the walk map
						approached = false
						planRoute(nextTree, true)
						blocked = false
					elseif blocked and footDist >= 2.5 then
						-- the trunk (or a root) is in the way: step round it
						local c = trunkCentre(nextTree, position.Y + 1)
						local a1 = math.atan2(position.Z - c.Z, position.X - c.X)
						local a2 = math.atan2(nextTree.foot.Z - c.Z, nextTree.foot.X - c.X)
						local diff = (a2 - a1 + math.pi) % (2 * math.pi) - math.pi
						local step = math.clamp(diff, -0.9, 0.9)
						local r = math.max(flatDist(position, c), 6) + 1.5
						detour = Vector3.new(c.X + math.cos(a1 + step) * r, position.Y, c.Z + math.sin(a1 + step) * r)
						blocked = false
					end
				end
			end
			if arrived or (blocked and footDist < 2.5) or (atFoot and footDist < 2.5) then
				atFoot = true
				-- turns to face the trunk, then goes up
				speed = damp(speed, 0, 8, dt)
				local toTrunk = flatOf(trunkCentre(nextTree, position.Y + 1) - position)
				facing = turnToward(facing, toTrunk, 3 * dt)
				if math.abs(signedAngle(facing, toTrunk)) < 0.12 then
					atFoot = false
					startClimb(nextTree)
				end
			elseif blocked or actionLeft <= 0 then
				-- can't get to this one: off to another (with a route of its own)
				goToTree(nearestTree(nextTree))
			end
			return
		end
		speed = damp(speed, 0, 6, dt)
		if action == "display" then
			if anim.name ~= "ChestBang" then
				-- (stops first: beating its chest while still gliding along from a walk was a moonwalk - 2026-11-29)
				if speed > 0.3 or gaitVel > 0.4 then
					return
				end
				playClip("ChestBang", 1, 0.3, 0)
				snd.display()
			end
			if anim.t >= clips.ChestBang.length - 0.05 then
				action = "idle"
				actionLeft = rng:NextNumber(2, 5)
			end
			return
		end
		neckYawGoal = math.noise(clock * 0.4, 5.1) * 0.8
		if actionLeft <= 0 then
			if action ~= "display" and rng:NextNumber() < 0.15 then
				action = "display"
				return
			end
			if #trees > 0 then
				goToTree((nextTree and not claimedByOther(nextTree)) and nextTree or nearestTree())
			else
				action = "idle"
				actionLeft = rng:NextNumber(5, 12)
			end
		end
	end

	-- the leap roll while it's in a tree (sitting or climbing): every LEAP_EVERY s with a player near on the ground,
	-- the first one 2 s after they turn up. true = it's winding up to leap, "hunt" = too high, it climbs down first
	local function rollLeap(dt, info)
		-- (UPDATE 140: any player, not just this screen's - AnimalSync)
		local near = info ~= nil and (info.player ~= nil or info.npc) and flatDist(info.root.Position, body.Position) < LEAP_RANGE and body.Position.Y - info.root.Position.Y > 3
		if near and not playerNear then
			leapTimer = math.max(leapTimer, LEAP_EVERY - 2)
		end
		playerNear = near
		if not near then
			return false
		end
		leapTimer += dt
		if leapTimer < LEAP_EVERY then
			return false
		end
		leapTimer = 0
		if rng:NextNumber() >= LEAP_CHANCE then
			return false
		end
		local check = leapCheck(info)
		if check == "ok" then
			startLeapWindup(info)
			return true
		elseif check == "high" then
			hunting = true
			foePlayer, foeRoot = info.player, info.root
			return "hunt"
		end
		return false
	end

	local function updateClimb(dt, info)
		if action == "mount" then
			-- rears up from all fours onto the trunk, hands reaching for the first holds
			blendT += dt / blendTime
			local frame = climbFrame(tree, climbY, climbDir)
			climbPoles(frame)
			if blendT >= 1 then
				action = "up"
				hop.catchFrom = nil
			end
			return
		end
		if action == "windup" then
			-- hangs on the trunk, fixes on the player and screams, then pushes off
			screamT += dt
			jawGoal = 0.35 + 0.15 * math.sin(clock * 18)
			if foeRoot and foeRoot.Parent then
				local rel = body.CFrame:VectorToObjectSpace(foeRoot.Position - body.Position)
				neckYawGoal = math.clamp(math.atan2(-rel.X, -rel.Z), -1.2, 1.2)
				neckPitchGoal = math.clamp(math.atan2(rel.Y, Vector3.new(rel.X, 0, rel.Z).Magnitude), -1, 0.6)
			end
			if screamT > 0.7 then
				launchLeap()
			end
			return
		end
		local goingUp = climbing == "up"
		if hunting then
			-- coming down the trunk at a player: leaps as soon as it can
			if leapCheck(info) == "ok" then
				startLeapWindup(info)
				return
			end
			if not info or flatDist(info.root.Position, body.Position) > LEAP_RANGE + 8 then
				hunting = false
			end
		else
			local roll = rollLeap(dt, info)
			if roll == true then
				return
			elseif roll == "hunt" and goingUp then
				climbing = "down"
				action = "down"
				goingUp = false
			end
		end
		-- goes down to DROP_OFF above the ground, then lets go
		local target = goingUp and climbGoal or tree.ground + 2.6 + DROP_OFF
		local remaining = goingUp and (target - climbY) or (climbY - target)
		local base = goingUp and CLIMB_SPEED or DESCEND_SPEED
		local want = base * math.clamp(remaining / 1.5, 0.35, 1)
		-- the body only goes as far as the planted hands and feet can follow
		local stepY = math.min(climbVel * dt, math.max(remaining, 0))
		local nextFrame = climbFrame(tree, climbY + (goingUp and stepY or -stepY), climbDir)
		local held = false
		for key, g in pairs(grips) do
			if g.t < 0 and (g.point - nextFrame:PointToWorldSpace(LIMB_ROOT[key])).Magnitude > REACH[key] * 0.94 then
				held = true
				break
			end
		end
		if held and forceT <= 0 then
			haltTime += dt
			if goingUp and haltTime > 0.8 and climbGoal - climbY < 3 then
				-- right under the seat with nothing more to hold: pulls itself up onto it
				haltTime = 0
				startPerch()
				return
			end
			if haltTime > 1.2 then
				-- never stuck for good: makes the move anyway (the hands and feet catch up on their next turn)
				haltTime = 0
				forceT = 0.6
			end
			climbVel = damp(climbVel, 0, 25, dt)
			stepY = 0
		else
			if not held then
				haltTime = math.max(0, haltTime - dt)
			end
			forceT = math.max(0, forceT - dt)
			climbVel = damp(climbVel, want, 6, dt)
		end
		climbY += goingUp and stepY or -stepY
		-- the gait runs with the body, and keeps going slowly while it waits so the one holding it gets its turn
		local prev = gaitPhase
		gaitPhase = (gaitPhase + math.max(stepY, base * 0.35 * dt) / CLIMB_STRIDE) % 1
		updateGrips(prev)
		climbPoles(climbFrame(tree, climbY, climbDir))
		if remaining - stepY <= 0.02 then
			if goingUp then
				startPerch()
			else
				launchDrop()
			end
		end
	end

	local function updatePerch(dt, info)
		if action == "clamber" then
			blendT += dt / blendTime
			if blendT >= 1 then
				action = "sit"
			end
			return
		end
		perchLeft -= dt
		perchActLeft -= dt
		if tree.kind == "hang" then
			-- swings gently under the branch; now and then lets go with one arm and swings under the other
			hangT += dt
			hangArmLeft -= dt
			if hangArmLeft <= 0 then
				hangArm = hangArm == 0 and (rng:NextNumber() < 0.5 and -1 or 1) or 0
				hangArmLeft = rng:NextNumber(4, 9)
			end
			hangShift = damp(hangShift, hangArm * 0.45, 3, dt)
			hangSwing = math.sin(hangT * 1.4) * (hangArm == 0 and 0.07 or 0.13)
		end
		-- looks at a player below it, otherwise about
		local watching = info and flatDist(info.root.Position, body.Position) < 35
		if action == "hopwind" then
			-- eyes on the other trunk, gathers itself, then leaps across (unless another chimp took that spot)
			screamT += dt
			local plan = hop.pending
			local rel = body.CFrame:VectorToObjectSpace(plan.land - body.Position)
			neckYawGoal = math.clamp(math.atan2(-rel.X, -rel.Z), -1.2, 1.2)
			neckPitchGoal = math.clamp(math.atan2(rel.Y, Vector3.new(rel.X, 0, rel.Z).Magnitude), -1, 0.6)
			if screamT > hop.WIND then
				hop.pending = nil
				plan = (not claimedByOther(plan.target)) and hop.plan(plan.target) or nil
				if plan then
					hop.launch(plan)
				else
					action = "sit"
					perchLeft = rng:NextNumber(5, 15)
				end
			end
			return
		end
		if action == "windup" then
			-- fixes on the player, screams, gathers itself
			screamT += dt
			if foeRoot and foeRoot.Parent then
				local x = (foeRoot.Position - body.Position)
				local rel = body.CFrame:VectorToObjectSpace(x)
				neckYawGoal = math.clamp(math.atan2(-rel.X, -rel.Z), -1.2, 1.2)
				neckPitchGoal = math.clamp(math.atan2(rel.Y, Vector3.new(rel.X, 0, rel.Z).Magnitude), -1, 0.6)
			end
			jawGoal = 0.35 + 0.15 * math.sin(clock * 18)
			if screamT > 1.1 then
				launchLeap()
			end
			return
		end
		if watching then
			local rel = body.CFrame:VectorToObjectSpace(info.root.Position - body.Position)
			neckYawGoal = math.clamp(math.atan2(-rel.X, -rel.Z), -1.1, 1.1)
			neckPitchGoal = math.clamp(math.atan2(rel.Y, Vector3.new(rel.X, 0, rel.Z).Magnitude) * 0.7, -0.8, 0.5)
		elseif perchAct == "look" then
			neckYawGoal = math.noise(clock * 0.35, 8.3) * 1.2
			neckPitchGoal = math.noise(clock * 0.3, 2.9) * 0.4
		elseif perchAct == "rest" then
			neckPitchGoal = -0.25
		elseif perchAct == "groom" then
			neckPitchGoal = -0.45
			neckYawGoal = 0.4
		end
		if perchActLeft <= 0 then
			pickPerchAct()
		end
		-- the leap roll; from too high up it climbs down the trunk toward the player instead
		local roll = rollLeap(dt, info)
		if roll == true then
			return
		elseif roll == "hunt" then
			nextTree = tree
			frameFrom = body.CFrame
			blendT, blendTime = 0, 0.6
			climbY = math.min(tree.climbTop, tree.seat.Y - 0.9)
			startDescend()
			action = "unclamber"
			return
		end
		if perchLeft <= 0 then
			-- a free spot in a tree close enough to leap across to: usually goes that way
			if rng:NextNumber() < 0.75 then
				local plans = {}
				for _, t in ipairs(trees) do
					if t.model ~= tree.model and not claimedByOther(t) then
						local plan = hop.plan(t)
						if plan then
							table.insert(plans, plan)
						end
					end
				end
				if #plans > 0 then
					hop.pending = plans[rng:NextInteger(1, #plans)]
					screamT = 0
					action = "hopwind"
					return
				end
			end
			-- back down, sometimes off to another tree
			if #trees > 1 and rng:NextNumber() < 0.6 then
				nextTree = nearestTree(tree)
				for _ = 1, 3 do
					local pick = trees[rng:NextInteger(1, #trees)]
					if pick ~= tree and not claimedByOther(pick) then
						nextTree = pick
						break
					end
				end
			else
				nextTree = tree
			end
			frameFrom = body.CFrame
			blendT, blendTime = 0, 1
			climbY = math.min(tree.climbTop, tree.seat.Y - 0.9)
			startDescend()
			action = "unclamber"
		end
	end

	-- three moves it chains together: a one-handed slap, a lunging grab with a shake and a bite, then the
	-- two-handed overhead smash (the Attack clip); short pauses between them and a breather after the smash
	local MOVES = {
		{ length = 0.75, hitFrom = 0.28, hitTo = 0.5, kind = "m1" },
		{ length = 0.85, hitFrom = 0.28, hitTo = 0.55, kind = "m2" },
		{ kind = "m3" },
	}
	local COMBO_GAP = { 0.22, 0.3 }

	local function bonePos(name)
		local b = allBones[name]
		return b and b.TransformedWorldCFrame.Position or body.Position
	end

	local function touches(info, names)
		for _, name in ipairs(names) do
			if closestPartDistance(bonePos(name), info.character) < M1_REACH then
				return true
			end
		end
		return false
	end

	local HIT_FEEL = { m1 = 0.3, m2 = 0.4, m3 = 0.65 }
	local function sendHit(kind)
		m1Sent = true
		-- (a zombie / caveman: just ChimpServer's damage for that blow - no camera shake, no remote)
		if NpcThreats.isNpc(foePlayer) then
			snd.hit(kind)
			NpcThreats.hit(model, foePlayer, kind == "m3" and 18 or kind == "m2" and 13 or 10, position)
			return
		end
		if foePlayer == localPlayer then
			hitFeel(HIT_FEEL[kind] or 0.3)
		else
			-- (UPDATE 140: another player's - the pose still holds a moment, no camera shake on this screen)
			hitStop = 0.05 + 0.1 * (HIT_FEEL[kind] or 0.3)
		end
		snd.hit(kind)
		if strikeRemote then
			-- the direction it hit them in (the smash knocks them back along it)
			-- (not through a wall / gate someone built - BuildCover, 2026-12-01)
			if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
				if foePlayer == localPlayer then
					strikeRemote:FireServer(kind, foeRoot and flatOf(foeRoot.Position - position) or facing)
				elseif foePlayer and strikeRemote:IsA("RemoteEvent") then
					-- (UPDATE 140: another player's - their own screen sends it, AnimalSync)
					AnimalSync.strike(foePlayer, strikeRemote, kind, foeRoot and flatOf(foeRoot.Position - position) or facing)
				end
			end
		end
	end

	-- mid-swing it doesn't stop dead: if the player is getting away it carries on after them at their speed (and
	-- closes to striking distance), so they can't just walk out of a blow; it never presses in closer than that
	local function keepUp(dt, d, to, ideal)
		if d <= ideal then
			if d < ideal - 0.6 then
				moveFlat(-to, math.min(ideal - 0.6 - d, 3 * dt))
			end
			return
		end
		local pv = foeRoot.AssemblyLinearVelocity
		local away = math.max(0, Vector3.new(pv.X, 0, pv.Z):Dot(to))
		moveFlat(to, math.min(d - ideal, (away + math.min(d - ideal, 2) * 4) * dt))
	end

	-- several chimps after the same player: each comes at them from its own side (a spot at arm's length, turned
	-- away from the others' sides) instead of all piling in behind them
	local function attackSpot(foe)
		local myDir = flatOf(position - foe)
		local shift = 0
		for _, o in ipairs(otherChimps(0)) do
			if foePlayer and not NpcThreats.isNpc(foePlayer) and o.model:GetAttribute("ChimpFoe") == foePlayer.UserId then
				local od = Vector3.new(o.body.Position.X - foe.X, 0, o.body.Position.Z - foe.Z)
				if od.Magnitude > 0.1 then
					local a = signedAngle(od.Unit, myDir)
					if math.abs(a) < 1.6 then
						shift += (a >= 0 and 1 or -1) * (1.6 - math.abs(a))
					end
				end
			end
		end
		if shift == 0 then
			return foe
		end
		return foe + rotateFlat(myDir, math.clamp(shift, -1.6, 1.6)) * 3
	end

	local function updateFight(dt, info)
		fightTime += dt
		attackCool = math.max(0, attackCool - dt)
		if action == "land" then
			-- soaks up the landing on its hands, then straight into it
			speed = 0
			if landT > 0.45 then
				action = "chase"
			end
			return
		end
		if not info or info.player ~= foePlayer or fightTime > FIGHT_TIME or flatDist(position, info.root.Position) > FIGHT_GIVE_UP or flatDist(position, home) > HOME_LEASH then
			foeRoot, foePlayer = nil, nil
			move = nil
			comboStep = 1
			-- back up a tree; it leaves them alone on the ground for a bit, but the leap rolls start again up there
			calmTime = CALM_AFTER_FIGHT
			playerNear = false
			leapTimer = 0
			-- (given up on this hit: not started again on it - only on a fresh one; it froze, 2026-11-29)
			swim.gaveUpOn = model:GetAttribute("AttackUntil")
			goToTree(nearestTree())
			return
		end
		if fightTime < 0.7 then
			-- the charge: mouth open, screaming
			jawGoal = 0.45 + 0.15 * math.sin(clock * 20)
		end
		foeRoot = info.root
		local d = flatDist(position, foeRoot.Position)
		local to = flatOf(foeRoot.Position - position)
		if move then
			speed = damp(speed, 0, 10, dt)
			facing = turnToward(facing, to, 5 * dt)
			if move.step == 3 then
				-- the smash: both fists come down where the player is (standing or on the floor)
				local t = anim.t
				keepUp(dt, d, to, 2.9)
				-- (UPDATE 140: any player, not just this screen's - AnimalSync)
				if not m1Sent and (info.player ~= nil or info.npc) and t > 0.42 and t < 0.66 and touches(info, { "Wrist_L", "Wrist_R" }) then
					sendHit("m3")
				end
				if anim.name ~= "Attack" or t >= clips.Attack.length - 0.05 then
					playClip("Idle", 1, 0.3)
					move = nil
					comboStep = 1
					-- a breather after the combo
					attackCool = rng:NextNumber(1.1, 1.8)
				end
				return
			end
			if hitStop <= 0 then
				move.t += dt
			end
			local m = MOVES[move.step]
			local t = move.t
			if move.step == 2 then
				-- lunges in to grab, head down for the bite, shakes them
				keepUp(dt, d, to, t < 0.3 and 2.4 or 2.6)
				neckPitchGoal = t > 0.2 and -0.5 or 0
				jawGoal = (t > 0.2 and t < 0.4) and 0.6 or (t < 0.6 and 0.1 or 0)
				neckYawGoal = (t > 0.3 and t < 0.55) and math.sin(t * 32) * 0.3 or 0
			else
				keepUp(dt, d, to, 2.9)
				jawGoal = 0.25
			end
			-- (UPDATE 140: any player, not just this screen's - AnimalSync)
			if not m1Sent and (info.player ~= nil or info.npc) and t > m.hitFrom and t < m.hitTo then
				if touches(info, move.step == 1 and { "Wrist_R" } or { "Wrist_L", "Wrist_R", "Head_M" }) then
					sendHit(m.kind)
				end
			end
			if t >= m.length then
				local done = move.step
				move = nil
				comboStep = done + 1
				attackCool = COMBO_GAP[done]
			end
			return
		end
		-- lost them for a while: the next go starts with the slap again
		if d > 6 then
			comboStep = 1
		end
		if d > 3.6 then
			-- runs them down: always faster than they're getting away; round the water (or whatever's in the way)
			-- on the walk map when it can't run straight at them
			local pv = foeRoot.AssemblyLinearVelocity
			local away = math.max(0, Vector3.new(pv.X, 0, pv.Z):Dot(to))
			local spot = attackSpot(foeRoot.Position)
			local goal = spot
			ensureNav()
			chaseReplan -= dt
			if nav and (chaseStuck > 0.4 or not navLineClear(position, goal)) then
				if not chaseRoute or chaseReplan <= 0 then
					chaseRoute, chaseAt, chaseReplan = findRoute(position, goal), 1, 0.8
				end
				local wp = chaseRoute and chaseRoute[chaseAt]
				while wp and flatDist(position, wp) < 2 do
					chaseAt += 1
					wp = chaseRoute[chaseAt]
				end
				if wp then
					goal = wp
				end
			else
				chaseRoute = nil
			end
			local before = position
			moveToward(goal, goal == spot and math.clamp(away + (d - 3) * 5, 6, RUN_SPEED) or RUN_SPEED, dt, 8)
			-- not getting anywhere (a bank, a root): takes the walk map next time
			if flatDist(before, position) < 0.3 * RUN_SPEED * dt * 0.3 then
				chaseStuck += dt
			else
				chaseStuck = math.max(0, chaseStuck - dt * 0.5)
			end
		else
			speed = damp(speed, 0, 10, dt)
			facing = turnToward(facing, to, 6 * dt)
			if d < 2.8 then
				-- right on top of them (after the pounce): shuffles back to arm's length
				moveFlat(-to, math.min(3 - d, 3 * dt))
			end
			if attackCool <= 0 and math.abs(signedAngle(facing, to)) < 0.5 then
				m1Sent = false
				move = { step = comboStep, t = 0 }
				if comboStep == 3 then
					playClip("Attack", 1.35, 0.15, 0)
				end
			end
		end
	end

	-- start out: off to the nearest tree
	if #trees > 0 then
		goToTree(nearestTree())
	end

	-- ============================================================================================
	local function update(dt)
		-- (far-off chimps are updated less often, so a step can be a few frames long)
		dt = math.min(dt, 0.35)
		nav, navAge = navShared.grid, navShared.age
		clock += dt
		stateTime += dt
		refreshFilter(dt)

		neckYawGoal, neckPitchGoal, jawGoal = 0, 0, 0
		calmTime = math.max(0, calmTime - dt)
		-- hit-stop: the pose holds still for a moment when a blow lands
		local animDt = dt
		if hitStop > 0 then
			hitStop -= dt
			animDt = 0
		end
		-- (UPDATE 140: any player, not just this screen's - the one it's locked on, else the nearest; AnimalSync)
		local info = swim.playerFoe(foePlayer ~= nil and (state == "fight" or state == "leap" or hunting or action == "windup"))
		-- (zombies / cavemen: one it's after - leaping, fighting, climbing down at - stays the one; else whichever of this
		-- player and them is nearest is the one it goes by, by the same rules)
		do
			local locked = foePlayer ~= nil and (state == "fight" or state == "leap" or hunting or action == "windup")
			local pick = nil
			if locked and NpcThreats.isNpc(foePlayer) then
				info = nil
				for _, e in ipairs(NpcThreats.list()) do
					if e.model == foePlayer then
						pick = e
					end
				end
			elseif not locked then
				local e = NpcThreats.near(body.Position, 60)[1]
				if e and (not info or e.dist < flatDist(info.root.Position, body.Position)) then
					pick = e
				end
			end
			if pick then
				local st = pick.humanoid:GetState()
				info = { player = pick.model, character = pick.model, root = pick.root, humanoid = pick.humanoid, ragdolled = false,
					onGround = st ~= Enum.HumanoidStateType.Freefall and st ~= Enum.HumanoidStateType.Jumping, npc = true }
			end
		end
		otherChimps(dt)
		do
			local t = tree or nextTree
			local claim = t and spotId(t) or nil
			if model:GetAttribute("ChimpTree") ~= claim then
				model:SetAttribute("ChimpTree", claim)
			end
			local foe = state == "fight" and foePlayer and not NpcThreats.isNpc(foePlayer) and foePlayer.UserId or nil
			if model:GetAttribute("ChimpFoe") ~= foe then
				model:SetAttribute("ChimpFoe", foe)
			end
		end
		-- hit by a player's weapon (the server's Hit event sets AttackTarget/AttackUntil): every fresh hit, whatever it's
		-- doing, it goes for them again - even if it had let them go; a hit during a fight starts the fight over
		local provokedRoot, provoker = readProvoked()
		-- (UPDATE 140: a hit from any player, not just this screen's - AnimalSync)
		if provokedRoot and provoker ~= nil then
			local untilNow = model:GetAttribute("AttackUntil")
			if untilNow ~= lastProvoke then
				lastProvoke = untilNow
				provokePending = true
				calmTime = 0
			end
		end
		-- (shot from far off: no going for them - it heads for the tree farthest from the shooter, within reach, and
		-- settles in that one; up a tree it climbs down first. Up close: a fight, as before)
		-- (an arrow landing near it or whooshing past - not in a fight: it moves to the tree farthest from the shooter,
		-- the same as being shot from far off)
		do
			local spookSpot, spookFrom = Relocate.claim(model, position)
			if spookSpot and state ~= "fight" then
				swim.spookFrom = spookFrom
			end
		end
		-- (UPDATE 140: shot from far off by any player, not just this screen's - AnimalSync)
		local farFrom = swim.spookFrom
			or (provokePending and provokedRoot and provoker ~= nil and Relocate.isFar(position, provokedRoot.Position) and provokedRoot.Position)
		swim.spookFrom = nil
		if farFrom then
			local far, farScore = nil, -math.huge
			for _, t in ipairs(trees) do
				if t ~= tree and not claimedByOther(t) then
					local d = flatDist(position, t.foot)
					if d > 25 and d < 160 then
						local score = flatDist(t.foot, farFrom)
						if score > farScore then
							far, farScore = t, score
						end
					end
				end
			end
			if far then
				provokePending = false
				hunting = false
				if state == "perch" and action == "sit" and tree then
					swim.relocTree = far
					nextTree = tree
					frameFrom = body.CFrame
					blendT, blendTime = 0, 0.6
					climbY = math.min(tree.climbTop, tree.seat.Y - 0.9)
					startDescend()
					action = "unclamber"
				elseif state == "climb" then
					swim.relocTree = far
					climbing = "down"
					action = "down"
				else
					swim.relocTree = far
				end
			end
		end
		if swim.relocTree and state == "ground" and action ~= "dismount" then
			local t = swim.relocTree
			swim.relocTree = nil
			goToTree(t)
		end
		-- (UPDATE 140: a hit from any player, not just this screen's; and it goes by that one from this frame on, even
		-- with someone else nearer - else the fight gave up at once on "not the one it's after"; AnimalSync)
		if provokePending and provokedRoot and provoker ~= nil then
			local pInfo = playerInfo(provoker)
			if state == "fight" then
				provokePending = false
				foePlayer, foeRoot, info = provoker, provokedRoot, pInfo
				fightTime = 0
			elseif state == "ground" and action ~= "dismount" then
				provokePending = false
				foePlayer, foeRoot, info = provoker, provokedRoot, pInfo
				startFight()
			elseif (state == "perch" and action == "sit") or (state == "climb" and (action == "up" or action == "down")) then
				provokePending = false
				if pInfo and leapCheck(pInfo) == "ok" then
					startLeapWindup(pInfo)
				else
					-- can't jump at them from here: comes down the trunk after them (leaps as soon as it can, or
					-- drops off and goes for them on the ground)
					foePlayer, foeRoot, info = provoker, provokedRoot, pInfo -- (UPDATE 140: goes by that one now)
					hunting = true
					if state == "perch" then
						nextTree = tree
						frameFrom = body.CFrame
						blendT, blendTime = 0, 0.6
						climbY = math.min(tree.climbTop, tree.seat.Y - 0.9)
						startDescend()
						action = "unclamber"
					else
						climbing = "down"
						action = "down"
					end
				end
			end
		elseif provokedRoot and provoker ~= nil and state == "ground" and action ~= "dismount" and model:GetAttribute("AttackUntil") ~= swim.gaveUpOn then
			-- still angry (the hit lasts a while): back at them as soon as it's on the ground again
			-- (UPDATE 140: any player, and it goes by that one from this frame on, even with someone else nearer)
			foePlayer, foeRoot, info = provoker, provokedRoot, playerInfo(provoker)
			startFight()
		end
		-- its tree: cut down or falling under it, or gone from the trees it walks to
		treeCheck -= dt
		if treeCheck <= 0 then
			treeCheck = 0.2
			if tree and (state == "climb" or state == "perch") and treeGone(tree) then
				leaveFallenTree(info)
			end
			for i = #trees, 1, -1 do
				local t = trees[i]
				if t ~= tree and treeGone(t) then
					forgetTree(t)
					if nextTree == t and state == "ground" then
						if #trees > 0 then
							goToTree(nearestTree())
						else
							nextTree = nil
						end
					end
				end
			end
		end

		if state ~= "climb" then
			hop.catchFrom = nil
		end
		-- came down in deep water or got pushed in: swims out
		if (state == "ground" or state == "fight") and action ~= "dismount" then
			swim.check -= dt
			if swim.check <= 0 then
				swim.check = 0.25
				local surface = swim.surface(position)
				if surface and position.Y < surface + 0.5 then
					local g = groundAt(position.X, position.Z, surface)
					if surface - position.Y > swim.IN or not g or surface - g > swim.IN then
						swim.start()
					end
				end
			end
		end

		if state == "ground" then
			if action == "dismount" then
				blendT += dt / blendTime
				if blendT >= 1 then
					action = "idle"
				end
				speed = 0
			else
				updateGround(dt, info)
			end
		elseif state == "climb" then
			if action == "unclamber" then
				blendT += dt / blendTime
				climbPoles(climbFrame(tree, climbY, climbDir))
				if blendT >= 1 then
					action = "down"
				end
			else
				updateClimb(dt, info)
			end
		elseif state == "perch" then
			updatePerch(dt, info)
		elseif state == "leap" then
			updateLeap(dt)
		elseif state == "swim" then
			swim.update(dt)
		elseif state == "fight" then
			if landT >= 0 then
				landT += dt
			end
			updateFight(dt, info)
		end

		-- ground height when on foot
		local onFoot = state == "ground" or state == "fight"
		if onFoot and action ~= "dismount" then
			-- boxed in among a tree's buttress roots (came down in there): clambers straight out over them
			roots.check -= dt
			if roots.check <= 0 then
				roots.check = 0.3
				roots.inside = nil
				for _, t in ipairs(trees) do
					local reach, off = roots.reach(t, position, true)
					if off.Magnitude < reach - 0.2 and not (state == "ground" and nextTree and nextTree.model == t.model) then
						roots.inside = t
					end
				end
			end
			if roots.inside then
				local q = roots.clear(position, 0.8)
				local to = Vector3.new(q.X - position.X, 0, q.Z - position.Z)
				if to.Magnitude > 0.05 then
					local p = position + to.Unit * math.min(to.Magnitude, 5 * dt)
					position = Vector3.new(p.X, groundAt(p.X, p.Z, position.Y + 1) or position.Y, p.Z)
					facing = turnToward(facing, to.Unit, 6 * dt)
				else
					roots.inside = nil
				end
			end
			-- never in the same spot as another chimp: steps apart
			for _, o in ipairs(otherChimps(0)) do
				local p = o.body.Position
				local off = Vector3.new(position.X - p.X, 0, position.Z - p.Z)
				if math.abs(p.Y - BODY_UP - position.Y) < 4 and off.Magnitude < SPACING then
					local away = off.Magnitude > 0.05 and off.Unit or rotateFlat(Vector3.xAxis, chimpKey * math.pi * 2)
					moveFlat(away, math.min(SPACING - off.Magnitude, 6 * dt))
					-- (it turns and steps away - slid sideways / backwards under its walk it moonwalked; in a fight it keeps
					-- facing its foe - 2026-11-29)
					if state ~= "fight" and anim.name ~= "ChestBang" then
						facing = turnToward(facing, away, 5 * dt)
					end
				end
			end
		end
		if onFoot then
			local g, hit = groundAt(position.X, position.Z, position.Y)
			if g and position.Y - g < 4 then
				position = Vector3.new(position.X, damp(position.Y, g, 14, dt), position.Z)
				groundUp = groundUp:Lerp(hit.Normal.Y > 0.6 and Vector3.yAxis:Lerp(hit.Normal, 0.5) or Vector3.yAxis, math.min(1, dt * 6)).Unit
			end
		end

		-- clips on foot follow how fast it really moves over the ground (so the feet don't slide), and play backwards
		-- when it backs off; the smash and the chest-beat play as they are
		local moved = Vector3.new(position.X - lastFootPos.X, 0, position.Z - lastFootPos.Z)
		lastFootPos = position
		gaitVel = damp(gaitVel, moved.Magnitude / math.max(dt, 1e-3), 12, dt)
		local backwards = moved.Magnitude > 1e-3 and moved.Unit:Dot(facing) < -0.3
		if state == "swim" then
			if anim.name ~= "Walk" then
				playClip("Walk", 1, 0.3)
			end
			anim.speed = 0.6
		elseif onFoot and anim.name ~= "Attack" and anim.name ~= "ChestBang" then
			if gaitVel > 0.4 then
				if gaitVel > 5 then
					if anim.name ~= "Run" then
						playClip("Run", 1, 0.2)
					end
					anim.speed = math.clamp(gaitVel / RUN_STRIDE, 0.4, 1.7)
				else
					if anim.name ~= "Walk" then
						playClip("Walk", 1, 0.25)
					end
					anim.speed = math.clamp(gaitVel / WALK_STRIDE, 0.3, 2.4) * (backwards and -1 or 1)
				end
			elseif anim.name ~= "Idle" then
				playClip("Idle", 1, 0.35)
			end
		elseif not onFoot and anim.name ~= "Idle" then
			playClip("Idle", 1, 0.3)
		end

		-- the body's frame for this state
		local frame
		if state == "climb" and tree then
			frame = climbFrame(tree, climbY, climbDir)
			if action == "mount" or action == "unclamber" then
				-- from the ground (or the seat) onto the trunk
				frame = (frameFrom or frame):Lerp(frame, smooth(blendT))
			elseif action == "up" or action == "down" then
				-- sways toward the side that's reaching, hips rolling with the legs
				local w = math.clamp(climbVel / CLIMB_SPEED, 0, 1)
				local a = gaitPhase * math.pi * 2
				frame = frame * CFrame.Angles(0, math.sin(a) * 0.06 * w, math.sin(a + 1.2) * 0.04 * w)
			end
		elseif state == "perch" and tree then
			local lean = action == "windup" and smooth(screamT / 1.1) * 0.5 or 0
			frame = tree.kind == "hang" and hangFrame(tree, hangSwing, hangShift) or perchFrame(tree, lean)
			if action == "clamber" then
				frame = (frameFrom or frame):Lerp(frame, smooth(blendT))
			end
		elseif state == "swim" then
			-- at the surface, chest and head up, bobbing with the strokes
			local right = facing:Cross(Vector3.yAxis)
			local bob = math.sin(clock * swim.STROKE * math.pi * 4) * 0.06
			frame = CFrame.new(position + Vector3.new(0, BODY_UP + bob, 0)) * CFrame.fromMatrix(Vector3.zero, right, Vector3.yAxis, -facing) * CFrame.Angles(0.3, 0, 0)
		elseif state == "leap" and leap then
			-- nose follows the arc
			local vy = leap.vy
			local vh = leap.vflat.Magnitude
			local pitch = math.clamp(math.atan2(vy, math.max(vh, 1)), -0.9, 0.5)
			local flight = CFrame.lookAt(Vector3.zero, leap.dir) * CFrame.Angles(pitch, 0, 0)
			-- turns out of the sitting pose into the dive over the first moments instead of all at once
			frame = CFrame.new(leap.pos) * leap.rot0:Lerp(flight, smooth(leap.t / 0.3))
		else
			-- (2026-12-03) on the ground: never in anything built - a turn / push into a wall undone, head in one - backs off
			if state ~= "climb" and state ~= "perch" then
				position, facing = require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).keep(model, position, facing, dt)
			end
			frame = groundFrame()
			if state == "ground" and action == "dismount" and frameFrom then
				frame = frameFrom:Lerp(frame, smooth(blendT))
			end
			if state == "fight" and action == "land" then
				-- absorbs the landing: dips, then pushes back up
				local dip = math.sin(math.clamp(landT / 0.45, 0, 1) * math.pi) * 0.45
				frame = frame * CFrame.new(0, -dip, 0) * CFrame.Angles(-dip * 0.5, 0, 0)
			end
		end
		renderPos = renderPos:Lerp(frame.Position, 1 - math.exp(-20 * dt))
		renderRot = renderRot:Lerp(frame.Rotation, 1 - math.exp(-12 * dt))
		if state == "climb" or state == "perch" or state == "leap" then
			-- on the tree the frame is exact (the limbs are fixed to the bark)
			renderPos, renderRot = frame.Position, frame.Rotation
		end
		body.CFrame = CFrame.new(renderPos) * renderRot
		rearAngle = 0
		if state == "fight" and move and move.step < 3 then
			-- rears up on its hind legs for the slap and the grab
			local s = math.clamp(move.t / MOVES[move.step].length, 0, 1)
			if move.step == 1 then
				rearAngle = s < 0.4 and 0.4 * smooth(s / 0.4) or 0.4 * (1 - smooth((s - 0.4) / 0.55))
			else
				rearAngle = s < 0.3 and 0.5 * smooth(s / 0.3) or (s < 0.65 and 0.5 or 0.5 * (1 - smooth((s - 0.65) / 0.35)))
			end
			body.CFrame *= CFrame.new(HIP_PIVOT) * CFrame.Angles(rearAngle, 0, 0) * CFrame.new(-HIP_PIVOT)
		end
		collider.CanCollide = (state == "ground" and action ~= "dismount") or (state == "fight" and action ~= "land")
		collider.CFrame = CFrame.new(renderPos) * renderRot * CFrame.new(0, 0.1, 0)

		-- pose: clip, then the spine/neck shaping for each state
		local pose = clipPose(animDt)
		local function add(name, cf)
			if allBones[name] then
				pose[name] = (pose[name] or CFrame.new()) * cf
			end
		end
		local function rot(name, axis, angle)
			local r = rig[name]
			if r and math.abs(angle) > 1e-4 then
				add(name, CFrame.fromAxisAngle(r[axis], angle))
			end
		end
		if state == "climb" then
			-- back straightened out along the trunk, face tipped up the tree
			rot("Spine_M", "side", 0.1)
			rot("Chest_M", "side", 0.05)
			rot("Neck_M", "side", -0.2)
		elseif state == "perch" and tree and tree.kind ~= "sit" then
			-- stretched out on the trunk or under the branch, face up
			rot("Spine_M", "side", 0.1)
			rot("Chest_M", "side", 0.05)
			rot("Neck_M", "side", tree.kind == "hang" and -0.35 or -0.2)
		elseif state == "perch" then
			rot("Spine_M", "side", -0.15)
		elseif state == "swim" then
			rot("Neck_M", "side", -0.4)
			rot("Head_M", "side", -0.15)
		elseif state == "fight" and move and move.step == 1 then
			-- winds the chest round for the slap, then swings it through
			local s = math.clamp(move.t / MOVES[1].length, 0, 1)
			local twist = s < 0.4 and smooth(s / 0.4) * 0.5 or (s < 0.58 and 0.5 - smooth((s - 0.4) / 0.18) * 1 or -0.5 * (1 - smooth((s - 0.58) / 0.42)))
			rot("Chest_M", "up", twist)
			rot("Spine_M", "up", twist * 0.5)
		end
		neckYaw = damp(neckYaw, neckYawGoal, 4, dt)
		neckPitch = damp(neckPitch, neckPitchGoal, 4, dt)
		jawOpen = damp(jawOpen, jawGoal, 14, dt)
		rot("Neck_M", "up", neckYaw * 0.6)
		rot("Head_M", "up", neckYaw * 0.4)
		rot("Neck_M", "side", neckPitch * 0.6)
		rot("Head_M", "side", neckPitch * 0.4)
		if jawOpen > 0.01 then
			rot("Jaw_M", "side", -jawOpen)
		end
		for name, bone in pairs(allBones) do
			bone.Transform = pose[name] or CFrame.new()
		end

		-- limbs: where each hand and foot must be this frame
		freeHand.LH, freeHand.RH, freeHand.LF, freeHand.RF = nil, nil, nil, nil
		table.clear(moveW)
		if state == "climb" and tree then
			local k = (action == "mount" or action == "unclamber") and smooth(blendT) or 1
			for key, g in pairs(grips) do
				limbGoal[key] = g.point
				limbWGoal[key] = 1
			end
			if action == "unclamber" and perchTargets then
				for key, g in pairs(grips) do
					local from = perchTargets[key] and perchTargets[key].point
					if from then
						limbGoal[key] = from:Lerp(g.point, k)
					end
				end
			elseif action == "mount" and hop.catchFrom then
				for key, g in pairs(grips) do
					local from = hop.catchFrom[key]
					limbGoal[key] = from and from:Lerp(g.point, k) or g.point
				end
			elseif action == "mount" then
				for key in pairs(grips) do
					limbW[key] = k
				end
			end
		elseif state == "perch" and tree and tree.kind ~= "sit" then
			-- hanging: hands round the branch (one lets go now and then and hangs down), legs dangling and kicking
			-- a little; clinging: hands and feet stay on their holds on the trunk
			if action == "clamber" or not perchTargets then
				perchTargets = computePerchTargets(perchFrame(tree, 0))
			end
			local k = action == "clamber" and smooth(blendT) or 1
			local f = body.CFrame
			local front = -f.UpVector
			for key, t2 in pairs(perchTargets) do
				local goal = t2.point
				if tree.kind == "hang" and hangArm ~= 0 and key == (hangArm < 0 and "RH" or "LH") then
					local sh = f:PointToWorldSpace(Vector3.new(key == "LH" and -0.73 or 0.73, 1.29, -0.83))
					goal = sh - Vector3.yAxis * 2.3 + front * 0.35 + Vector3.new(0, math.sin(clock * 2.1) * 0.1, 0)
				end
				if action == "clamber" and grips[key] then
					goal = grips[key].point:Lerp(goal, k)
				end
				limbGoal[key] = goal
				limbWGoal[key] = 1
			end
			if tree.kind == "hang" then
				for key, x in pairs({ LF = -0.56, RF = 0.56 }) do
					local hip = f:PointToWorldSpace(Vector3.new(x, 0.03, 0.97))
					local kick = math.sin(clock * 1.7 + x * 3) * 0.25
					local goal = hip - Vector3.yAxis * 1.75 + front * (0.45 + kick)
					if action == "clamber" and grips[key] then
						goal = grips[key].point:Lerp(goal, k)
					end
					limbGoal[key] = goal
					limbWGoal[key] = 1
				end
				local right = f.RightVector
				limbPole.LH = front * 0.8 - Vector3.yAxis * 0.4 - right * 0.3
				limbPole.RH = front * 0.8 - Vector3.yAxis * 0.4 + right * 0.3
				limbPole.LF = front * 1 - right * 0.3
				limbPole.RF = front * 1 + right * 0.3
			else
				climbPoles(f)
			end
		elseif state == "perch" and tree then
			if action == "clamber" or not perchTargets then
				perchTargets = computePerchTargets(perchFrame(tree, 0))
			end
			local k = action == "clamber" and smooth(blendT) or 1
			local frameNow = body.CFrame
			for key, info2 in pairs(perchTargets) do
				local goal = info2.point
				if action == "clamber" and grips[key] then
					goal = grips[key].point:Lerp(goal, k)
				end
				limbGoal[key] = goal
				limbWGoal[key] = 1
			end
			-- a free hand: rests on the knee, grooms the other arm, or scratches (worked out once the legs are placed)
			for key, sgn in pairs({ LH = -1, RH = 1 }) do
				if not perchTargets[key] or (perchAct == "groom" and key == "RH") or (perchAct == "scratch" and key == "LH") then
					freeHand[key] = function()
						if perchAct == "groom" and key == "RH" then
							local other = allBones.Elbow_L.TransformedWorldCFrame.Position
							return other + frameNow.LookVector * 0.25 + Vector3.new(0, math.sin(clock * 5) * 0.12, 0)
						elseif perchAct == "scratch" and key == "LH" then
							return allBones.Head_M.TransformedWorldCFrame.Position + frameNow.RightVector * -0.45 + frameNow.UpVector * 0.25 + Vector3.new(0, math.sin(clock * 9) * 0.08, 0)
						end
						local knee = allBones[sgn < 0 and "Knee_L" or "Knee_R"].TransformedWorldCFrame.Position
						return knee + Vector3.new(0, 0.35, 0)
					end
					limbWGoal[key] = 1
				end
			end
			local out = flatOf(frameNow.LookVector)
			local right = Vector3.new(-out.Z, 0, out.X)
			limbPole.LH = -Vector3.yAxis * 0.5 - right * 0.8 + out * 0.2
			limbPole.RH = -Vector3.yAxis * 0.5 + right * 0.8 + out * 0.2
			limbPole.LF = out * 1 + Vector3.yAxis * 0.5 - right * 0.5
			limbPole.RF = out * 1 + Vector3.yAxis * 0.5 + right * 0.5
		elseif state == "swim" then
			-- paddling: each hand in turn reaches forward, pulls down and back, and comes up again; the legs kick
			local fwd = facing
			local right = fwd:Cross(Vector3.yAxis)
			local down = -Vector3.yAxis
			for key, side in pairs({ LH = -1, RH = 1 }) do
				local a = (clock * swim.STROKE + (side < 0 and 0 or 0.5)) * math.pi * 2
				local shoulder = allBones[LIMBS[key][1]].TransformedWorldCFrame.Position
				limbGoal[key] = shoulder + fwd * (0.9 + 0.7 * math.cos(a)) + down * (1 + 0.45 * math.sin(a)) + right * (side * 0.35)
				limbWGoal[key] = 1
				limbPole[key] = -fwd * 0.6 + right * (side * 0.8) - Vector3.yAxis * 0.2
			end
			for key, side in pairs({ LF = -1, RF = 1 }) do
				local a = (clock * swim.STROKE * 1.3 + (side < 0 and 0.25 or 0.75)) * math.pi * 2
				local hip = allBones[LIMBS[key][1]].TransformedWorldCFrame.Position
				limbGoal[key] = hip - fwd * (0.8 + 0.25 * math.sin(a)) + down * (0.8 + 0.3 * math.cos(a)) + right * (side * 0.4)
				limbWGoal[key] = 1
				limbPole[key] = fwd * 0.6 + down * 0.6 + right * (side * 0.3)
			end
		elseif state == "leap" and leap then
			-- arms flung forward to grab, legs trailing
			local f = body.CFrame
			local fwd = flatOf(leap.dir)
			local right = Vector3.new(-fwd.Z, 0, fwd.X)
			local chest = f.Position + fwd * 0.6 + Vector3.new(0, 0.6, 0)
			local hips = f.Position - fwd * 1.2
			limbGoal.LH = chest + fwd * 2.3 - right * 0.6 + Vector3.new(0, 0.3, 0)
			limbGoal.RH = chest + fwd * 2.3 + right * 0.6 + Vector3.new(0, 0.3, 0)
			limbGoal.LF = hips - fwd * 1.4 - right * 0.5 - Vector3.new(0, 0.7, 0)
			limbGoal.RF = hips - fwd * 1.4 + right * 0.5 - Vector3.new(0, 0.7, 0)
			limbPole.LH, limbPole.RH = -Vector3.yAxis - right * 0.5, -Vector3.yAxis + right * 0.5
			limbPole.LF, limbPole.RF = -fwd + Vector3.yAxis * 0.2, -fwd + Vector3.yAxis * 0.2
			-- hands and feet leave the branch and swing out, not jump into place
			local k = smooth(leap.t / 0.3)
			if k < 1 then
				for key, from in pairs(leap.from) do
					limbGoal[key] = from:Lerp(limbGoal[key], k)
				end
			end
		elseif state == "fight" and move and move.step < 3 and foeRoot then
			local f = body.CFrame
			local fwd = flatOf(f.LookVector)
			local right = Vector3.new(-fwd.Z, 0, fwd.X)
			local up = Vector3.yAxis
			local s = math.clamp(move.t / MOVES[move.step].length, 0, 1)
			local tgt = foeRoot.Position + Vector3.new(0, 0.3, 0)
			local toT = flatOf(tgt - f.Position)
			local near = tgt - toT * 0.5
			-- the hind feet stay on the ground while the front rears up
			move.footY = move.footY or {}
			for key, ankle in pairs({ LF = "Ankle_L", RF = "Ankle_R" }) do
				freeHand[key] = function()
					local nat = allBones[ankle].TransformedWorldCFrame.Position
					move.footY[key] = move.footY[key] or nat.Y
					return Vector3.new(nat.X, math.min(nat.Y, move.footY[key]), nat.Z)
				end
				moveW[key] = math.clamp(rearAngle / 0.12, 0, 1)
			end
			local w = s < 0.3 and smooth(s / 0.3) or (s < 0.7 and 1 or 1 - smooth((s - 0.7) / 0.3))
			if move.step == 1 then
				-- the slap: right arm drawn back and up, then swung across through the player
				local chest = f.Position + fwd * 0.5 + up * 1.4
				local wind = chest + right * 1.4 + up * 0.7 - fwd * 0.2
				local finish = near - right * 1.3 + fwd * 0.3 + up * 0.2
				if s < 0.4 then
					limbGoal.RH = wind
				elseif s < 0.5 then
					limbGoal.RH = wind:Lerp(near, smooth((s - 0.4) / 0.1))
				elseif s < 0.62 then
					limbGoal.RH = near:Lerp(finish, smooth((s - 0.5) / 0.12))
				else
					limbGoal.RH = finish
				end
				moveW.RH = s < 0.25 and smooth(s / 0.25) or (s < 0.75 and 1 or 1 - smooth((s - 0.75) / 0.25))
				limbPole.RH = -up * 0.6 + right * 0.8
			else
				-- the grab: both hands onto the player's shoulders, a shake, then lets go
				local side = Vector3.new(-toT.Z, 0, toT.X)
				local shake = (s > 0.35 and s < 0.65) and math.sin(move.t * 32) * 0.18 or 0
				limbGoal.LH = near + up * 0.35 - side * 0.7 + side * shake
				limbGoal.RH = near + up * 0.35 + side * 0.7 + side * shake
				moveW.LH, moveW.RH = w, w
				limbPole.LH = -up * 0.5 - right * 0.8
				limbPole.RH = -up * 0.5 + right * 0.8
			end
		end
		for _, key in ipairs(LIMB_ORDER) do
			local L = LIMBS[key]
			if freeHand[key] then
				limbGoal[key] = freeHand[key]()
			end
			local wGoal = limbWGoal[key]
			if moveW[key] then
				limbW[key] = moveW[key]
			elseif state == "climb" and action == "mount" then
				limbW[key] = limbW[key]
			else
				limbW[key] = damp(limbW[key], wGoal, 10, dt)
			end
			local w = limbW[key]
			local goal = limbGoal[key]
			if w > 0.01 and goal then
				local tip = allBones[L[3]]
				local natural = tip.TransformedWorldCFrame.Position
				solveIK(allBones[L[1]], allBones[L[2]], tip, natural:Lerp(goal, w), limbPole[key])
			end
		end

		snd.update(info)
		local doing = state .. ":" .. action
		if doing ~= lastDoing then
			lastDoing = doing
			model:SetAttribute("Doing", doing)
		end
	end

	return update
end

-- ============================================================================================
-- every chimp from one loop
-- ============================================================================================
-- updated every frame within LOD_NEAR studs of the camera, every 2nd frame within LOD_MID, every 4th within
-- LOD_FAR; further away it waits where it is until the player comes back
local LOD_NEAR, LOD_MID, LOD_FAR = 120, 260, 450
local running = {}

local function tryStart(m)
	if running[m] or not m:IsA("Model") then
		return
	end
	-- (its own start: put back while still starting, the newer start owns it - two ran for one animal, 2026-11-29)
	local token = { starting = true }
	running[m] = token
	task.spawn(function()
		local ok, update = pcall(startChimp, m)
		if not ok then
			warn("ChimpBrain: " .. m:GetFullName() .. ": " .. tostring(update))
		end
		if ok and update and m.Parent and running[m] == token then
			running[m] = { update = update, acc = 0, stagger = rng:NextInteger(0, 3) }
		else
			if running[m] == token then
				running[m] = nil
			end
		end
	end)
end

for _, m in ipairs(CollectionService:GetTagged("Chimp")) do
	tryStart(m)
end
CollectionService:GetInstanceAddedSignal("Chimp"):Connect(tryStart)
CollectionService:GetInstanceRemovedSignal("Chimp"):Connect(function(m)
	running[m] = nil
end)
-- (UPDATE 140: this screen takes the chimps over - each starts again from where it is now, AnimalSync)
AnimalSync.onGain("Chimp", function()
	for m in pairs(running) do
		running[m] = nil
		AnimalSync.cleanLocal(m)
	end
	for _, m in ipairs(CollectionService:GetTagged("Chimp")) do
		tryStart(m)
	end
end)

local frame = 0
-- (one stopped by an error, or whose body came in late: started again - 2026-11-29, it stood frozen for good)
local rescanAt = 2
RunService.PreRender:Connect(function(dt)
	rescanAt -= dt
	if rescanAt <= 0 then
		rescanAt = 2
		for _, m in ipairs(CollectionService:GetTagged("Chimp")) do
			if not running[m] and m.Parent and m:FindFirstChild("chimpanzee") then
				tryStart(m)
			end
		end
	end
	frame += 1
	local camera = workspace.CurrentCamera
	local camPos = camera and camera.CFrame.Position or Vector3.zero
	-- (UPDATE 140: only on the screen that runs this species - AnimalSync; the LOD by the nearest player too, not just
	-- this camera: it runs them for everyone)
	local syncOwned = AnimalSync.owns("Chimp")
	for m, c in pairs(running) do
		if c.update then
			local b = m.Parent and m:FindFirstChild("chimpanzee")
			if not b then
				running[m] = nil
			elseif syncOwned then
				local d = AnimalSync.near(b.Position, camPos)
				local every = d < LOD_NEAR and 1 or (d < LOD_MID and 2 or (d < LOD_FAR and 4 or 0))
				c.acc += dt
				if every == 0 then
					c.acc = 0
				elseif (frame + c.stagger) % every == 0 then
					local ok, err = pcall(c.update, c.acc)
					c.acc = 0
					if not ok then
						warn("ChimpBrain: " .. m:GetFullName() .. ": " .. tostring(err))
						running[m] = nil
					end
				end
			end
		end
	end
end)
