-- AmbientDay: ONE client script (LocalScript in StarterPlayer > StarterPlayerScripts) - the sound of the grass islands,
-- day and night. (2026-11-22)
--   day:   birds, breeze in the grass, a few insects, the sea far off
--   night: crickets in the grass, a few frogs, now and then an owl, a light breeze, the sea far off
--
-- It plays (not positional - all around you) while there's grass around you, and fades out smoothly as you walk onto
-- sand, rock, snow or wooden planks, or out to sea. Day fades into night at dusk and back at dawn. Each one has two
-- loops (takes of the same scene) that take turns every minute or two with a slow crossfade, so you don't hear the
-- same 30 s over and over.
--
-- LOOPS: the uploaded audio ("rbxassetid://0" = not uploaded yet: skipped)

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")

local SCENES = {
	day = {
		"rbxassetid://112440557207762", -- DayGrass1_loop.wav / DayGrass4_loop.wav
		"rbxassetid://73076290205934",
	},
	night = {
		"rbxassetid://107538780899016", -- NightGrass3_loop.wav / NightGrass4_loop.wav
		"rbxassetid://70664664749160",
	},
}
-- loudness at full (grass all round)
local VOLUME = { day = 0.3, night = 0.3 }
-- day: full between DAY_FROM and DAY_TO (ClockTime), turning to night over FADE_HOURS after DAY_TO / before DAY_FROM
-- (night is 20:00 - 5:30, as the animals sleep)
local DAY_FROM, DAY_TO, FADE_HOURS = 6.5, 18.5, 1
-- grass: rays down round you (RING studs out) every CHECK s; the share that land on grass sets how much plays
local GRASS = { [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true }
local RING = { 0, 14, 28 }
local CHECK = 0.5
-- how fast it follows (s to get most of the way), the crossfade between a scene's loops (s), how often they swap (s)
local EASE, CROSSFADE, SWAP = 2.5, 6, { 60, 120 }
-- swimming / under water: this much of it
local IN_WATER = 0.35

local scenes = {}
for name, loops in pairs(SCENES) do
	local sc = { name = name, sounds = {}, mix = {}, current = 1, swapAt = os.clock() + math.random(SWAP[1], SWAP[2]), target = 0, level = 0 }
	for i, id in ipairs(loops) do
		if id ~= "rbxassetid://0" then
			local s = Instance.new("Sound")
			s.Name = "Ambient_" .. name .. i
			s.SoundId = id
			s.Looped = true
			s.Volume = 0
			s.Parent = SoundService
			table.insert(sc.sounds, s)
			table.insert(sc.mix, #sc.sounds == 1 and 1 or 0)
		end
	end
	if #sc.sounds > 0 then
		table.insert(scenes, sc)
	end
end
if #scenes == 0 then
	return
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = false

-- 1 in the day, 0 at night, in between at dawn / dusk
local function dayLevel()
	local t = Lighting.ClockTime
	if t >= DAY_FROM and t <= DAY_TO then
		return 1
	end
	if t < DAY_FROM then
		return math.clamp((t - (DAY_FROM - FADE_HOURS)) / FADE_HOURS, 0, 1)
	end
	return math.clamp(((DAY_TO + FADE_HOURS) - t) / FADE_HOURS, 0, 1)
end

-- the share of grass round a point (rays from above, so standing in a dip or on a log still counts what's about)
local function grassLevel(at, char)
	rayParams.FilterDescendantsInstances = char and { char } or {}
	local hits, grass = 0, 0
	for _, r in ipairs(RING) do
		local n = r == 0 and 1 or 8
		for k = 1, n do
			local a = k / n * math.pi * 2
			local p = at + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			local hit = workspace:Raycast(p + Vector3.new(0, 25, 0), Vector3.new(0, -60, 0), rayParams)
			if hit then
				hits += 1
				if GRASS[hit.Material] then
					grass += 1
				end
			end
		end
	end
	if hits == 0 then
		return 0
	end
	-- (half the ground round you grass is enough for all of it)
	return math.clamp(grass / hits * 2, 0, 1)
end

task.spawn(function()
	while true do
		local player = Players.LocalPlayer
		local char = player and player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local at = root and root.Position or (workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position)
		if at then
			local g = grassLevel(at, char)
			local water = hum and hum:GetState() == Enum.HumanoidStateType.Swimming
			local here = g * (water and IN_WATER or 1)
			local d = dayLevel()
			for _, sc in ipairs(scenes) do
				-- (equal-power between day and night: no dip at dusk)
				local share = sc.name == "day" and math.sin(d * math.pi / 2) or math.cos(d * math.pi / 2)
				sc.target = here * share
			end
		end
		task.wait(CHECK)
	end
end)

RunService.Heartbeat:Connect(function(dt)
	for _, sc in ipairs(scenes) do
		sc.level += (sc.target - sc.level) * (1 - math.exp(-dt / EASE))
		-- (the scene's loops take turns)
		if #sc.sounds > 1 and os.clock() >= sc.swapAt then
			sc.current = sc.current % #sc.sounds + 1
			sc.swapAt = os.clock() + math.random(SWAP[1], SWAP[2])
		end
		for i, s in ipairs(sc.sounds) do
			local want = i == sc.current and 1 or 0
			sc.mix[i] += math.clamp(want - sc.mix[i], -dt / CROSSFADE, dt / CROSSFADE)
			-- (equal-power crossfade: no dip in the middle)
			local v = VOLUME[sc.name] * sc.level * math.sin(sc.mix[i] * math.pi / 2)
			s.Volume = v
			if v > 0.001 and not s.IsPlaying then
				s:Play()
			elseif v <= 0.001 and s.IsPlaying then
				s:Pause()
			end
		end
	end
end)
