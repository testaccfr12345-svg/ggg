-- Underwater: ONE client script (LocalScript in StarterPlayer > StarterPlayerScripts) - how things sound with your
-- head under the water. (2026-11-22)
--
-- The moment the camera goes under the surface, every sound in the world - animals, zombies, footsteps, splashes, the
-- island ambience - turns deep and muffled: the highs are cut away, the middle dulled, the pitch dropped a little, and
-- Roblox's underwater reverb put on. A quiet underwater bed plays as well (soft water movement and small bubbles). It
-- all blends in and out over a moment as you go under / come up, the deeper part of it once you're a little under.
--
-- LOOPS: the uploaded audio ("rbxassetid://0" = not uploaded yet: skipped)

local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local LOOPS = {
	"rbxassetid://107981151585162", -- Underwater3_loop.wav / Underwater1_loop.wav
	"rbxassetid://102137229863757",
}
-- the underwater bed's loudness
local VOLUME = 0.35
-- fully under once the camera is this many studs below the surface; how fast it follows (s)
local FULL_DEPTH, EASE = 0.5, 0.12
-- fully under: the equalizer ({ low, mid, high } dB, bands split at 400 Hz / 4 kHz - nothing boosted) and the pitch
-- (2026-11-22, user: deeper, like real life - water lets the lows through and swallows the rest)
local EQ = { 0, -22, -60 }
local PITCH = 0.78
-- the two loops take turns every SWAP s, crossfading over CROSSFADE s
local SWAP, CROSSFADE = { 60, 120 }, 6

local Terrain = workspace.Terrain
local surfaceRay = RaycastParams.new()
surfaceRay.FilterType = Enum.RaycastFilterType.Include
surfaceRay.FilterDescendantsInstances = { Terrain }
surfaceRay.IgnoreWater = false

-- how far below the water's surface a point is (0 = not in water): the terrain cell there is water, and the water's
-- surface is above it
-- (2026-12-06, user: "fix all of them ... no lag ... same results") the terrain never changes while the game runs: a
-- 4-stud cell's water / not water is read once and kept - only where the terrain is surely loaded (within the streaming
-- minimum radius of you, the game not paused for streaming); anywhere else it's read every time, as before
local depthCells = shared.DepthAtCells or { n = 0 }
shared.DepthAtCells = depthCells
local function surelyLoaded(at)
	local me = game:GetService("Players").LocalPlayer
	local root = me and me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and not me.GameplayPaused and (at - root.Position).Magnitude < 48
end
local function depthAt(p)
	local region = Region3.new(p - Vector3.new(0.1, 0.1, 0.1), p + Vector3.new(0.1, 0.1, 0.1)):ExpandToGrid(4)
	local key = region.CFrame.Position
	local near = surelyLoaded(key)
	local water = if near then depthCells[key] else nil
	if water == nil then
		water = Terrain:ReadVoxels(region, 4)[1][1][1] == Enum.Material.Water
		if near then
			if depthCells.n > 20000 then
				table.clear(depthCells)
				depthCells.n = 0
			end
			depthCells[key] = water
			depthCells.n += 1
		end
	end
	if not water then
		return 0
	end
	local hit = workspace:Raycast(p + Vector3.new(0, 80, 0), Vector3.new(0, -80, 0), surfaceRay)
	if hit and hit.Material == Enum.Material.Water and hit.Position.Y > p.Y then
		return hit.Position.Y - p.Y
	end
	-- (rock above - a sea cave, an overhang, an arch: the ray from above met the rock, not the water, and the effects went
	-- off under it - 2026-11-26. Up through the terrain from here instead: water up to air - the surface is where the
	-- water ends; water up to rock - a flooded cave, under water all the same, to the rock)
	local column = Region3.new(p - Vector3.new(0.1, 0.1, 0.1), p + Vector3.new(0.1, 80, 0.1)):ExpandToGrid(4)
	local cm, co = Terrain:ReadVoxels(column, 4)
	local base = column.CFrame.Position.Y - column.Size.Y / 2
	local ceiling
	for j = 2, #cm[1] do
		local m = cm[1][j][1]
		if m == Enum.Material.Air then
			if cm[1][j - 1][1] == Enum.Material.Water then
				return math.max(0, base + (j - 2) * 4 + 4 * co[1][j - 1][1] - p.Y) -- (the top of the last water cell)
			end
			return math.max((ceiling or p.Y) - p.Y, FULL_DEPTH * 2) -- (rock up to air: under a cave roof)
		elseif m ~= Enum.Material.Water then
			ceiling = ceiling or base + (j - 1) * 4
		end
	end
	return 80 -- (water - and rock - all the way up)
end

-- ---- the underwater bed
local bed = {}
for i, id in ipairs(LOOPS) do
	if id ~= "rbxassetid://0" then
		local s = Instance.new("Sound")
		s.Name = "UnderwaterBed" .. i
		s.SoundId = id
		s.Looped = true
		s.Volume = 0
		s.Parent = SoundService
		table.insert(bed, { snd = s, mix = #bed == 0 and 1 or 0 })
	end
end
local current, swapAt = 1, os.clock() + math.random(SWAP[1], SWAP[2])

-- ---- every other sound: muffled while under. (2026-11-22 fix, a frame-rate drop going into the water: the effects
-- used to be put on each sound one by one - hundreds of them, made, changed every frame and removed again as the
-- camera dipped in and out. Now every sound plays through ONE sound group, and only that group's two effects change.)
local mixGroup = Instance.new("SoundGroup")
mixGroup.Name = "UnderwaterMix"
mixGroup.Volume = 1
mixGroup.Parent = SoundService
local eq = Instance.new("EqualizerSoundEffect")
eq.Name = "UW_Eq"
eq.Priority = 100
eq.Enabled = false
eq.Parent = mixGroup
local ps = Instance.new("PitchShiftSoundEffect")
ps.Name = "UW_Pitch"
ps.Priority = 99
ps.Enabled = false
ps.Parent = mixGroup

local function isBed(s)
	return s.Name:sub(1, 13) == "UnderwaterBed"
end
-- (a sound already in a group of its own is left there)
local function consider(inst)
	if inst:IsA("Sound") and not isBed(inst) and not inst.SoundGroup then
		inst.SoundGroup = mixGroup
	end
end
for _, root in ipairs({ workspace, SoundService }) do
	for _, d in ipairs(root:GetDescendants()) do
		consider(d)
	end
	root.DescendantAdded:Connect(consider)
end

local under, applied = 0, 0
local normalReverb = SoundService.AmbientReverb
local reverbOn = false

local function muffle(u)
	local on = u > 0.001
	eq.Enabled, ps.Enabled = on, on
	eq.LowGain, eq.MidGain, eq.HighGain = EQ[1] * u, EQ[2] * u, EQ[3] * u
	ps.Octave = 1 + (PITCH - 1) * u
end

RunService.PreRender:Connect(function(dt)
	local camera = workspace.CurrentCamera
	local depth = camera and depthAt(camera.CFrame.Position) or 0
	local want = math.clamp(depth / FULL_DEPTH, 0, 1)
	under += (want - under) * (1 - math.exp(-dt / EASE))
	if want == 0 and under < 0.002 then
		under = 0
	end
	-- (the muffle: only touched while it's changing)
	if math.abs(under - applied) > 0.01 or (under == 0 and applied ~= 0) then
		applied = under
		muffle(applied)
	end
	-- (Roblox's underwater reverb on all sounds)
	local wantReverb = under > 0.5
	if wantReverb ~= reverbOn then
		reverbOn = wantReverb
		if reverbOn then
			normalReverb = SoundService.AmbientReverb
			SoundService.AmbientReverb = Enum.ReverbType.UnderWater
		else
			SoundService.AmbientReverb = normalReverb
		end
	end
	-- (the bed, its loops taking turns)
	if #bed > 1 and os.clock() >= swapAt then
		current = current % #bed + 1
		swapAt = os.clock() + math.random(SWAP[1], SWAP[2])
	end
	for i, b in ipairs(bed) do
		b.mix += math.clamp((i == current and 1 or 0) - b.mix, -dt / CROSSFADE, dt / CROSSFADE)
		local v = VOLUME * under * math.sin(b.mix * math.pi / 2)
		b.snd.Volume = v
		if v > 0.001 and not b.snd.IsPlaying then
			b.snd:Play()
		elseif v <= 0.001 and b.snd.IsPlaying then
			b.snd:Pause()
		end
	end
end)
