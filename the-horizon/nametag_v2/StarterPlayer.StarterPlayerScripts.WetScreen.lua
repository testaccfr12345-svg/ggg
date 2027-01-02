-- WetScreen: ONE client script (LocalScript in StarterPlayer > StarterPlayerScripts) - coming out of the water
-- (2026-11-29; user: "ignore that idea - do something good, clean, not too much - your own call").
--
-- Clean, nothing drawn on the screen: the moment you come up, the picture is blurred and clears smoothly in about a
-- second (water blinked out of your eyes), and it's a little bright and cool for that moment, settling with it (eyes
-- going from the dark water to daylight). Climbing / walking out after a swim: lighter and shorter. Back under the
-- water: gone at once (UnderwaterFx's look takes over).

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

-- how much: the blur at the start, the brightness lift, how long it all takes to settle (s)
local STRONG = { blur = 14, bright = 0.08, time = 1.1 } -- coming up from under the water
local LIGHT = { blur = 6, bright = 0.03, time = 0.7 } -- climbing / walking out after a swim
-- the camera under for at least UNDER_MIN s before coming up counts; swimming at least SWIM_MIN s before getting out
local UNDER_MIN, SWIM_MIN = 0.35, 1.2
-- after one, not another for COOLDOWN s (bobbing at the surface)
local COOLDOWN = 1.5

local Terrain = workspace.Terrain

-- ---- the water: how far below the surface a point is (0 = not in water) - as UnderwaterFx tells it
local surfaceRay = RaycastParams.new()
surfaceRay.FilterType = Enum.RaycastFilterType.Include
surfaceRay.FilterDescendantsInstances = { Terrain }
surfaceRay.IgnoreWater = false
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
	return 1 -- (rock above - a sea cave: under all the same)
end

local blur = Instance.new("BlurEffect")
blur.Name = "WetScreen_Blur"
blur.Size = 0
blur.Enabled = false
blur.Parent = Lighting
local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "WetScreen_Grade"
grade.Enabled = false
grade.Parent = Lighting

local lastAt = -100
local tweens = {}
local showing = false

-- all gone at once (back under the water)
local function clear()
	for _, t in ipairs(tweens) do
		t:Cancel()
	end
	table.clear(tweens)
	blur.Size = 0
	blur.Enabled = false
	grade.Enabled = false
	showing = false
end

-- coming out of the water, `how` = STRONG / LIGHT
local function splash(how)
	local now = os.clock()
	if now - lastAt < COOLDOWN then
		return
	end
	lastAt = now
	clear()
	showing = true
	local info = TweenInfo.new(how.time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	blur.Size = how.blur
	blur.Enabled = true
	grade.Brightness = how.bright
	grade.Saturation = -how.bright
	grade.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(225, 238, 255), how.bright * 6)
	grade.Enabled = true
	for _, t in ipairs({
		TweenService:Create(blur, info, { Size = 0 }),
		TweenService:Create(grade, info, { Brightness = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) }),
	}) do
		table.insert(tweens, t)
		t:Play()
	end
	task.delay(how.time + 0.05, function()
		if os.clock() - lastAt >= how.time then
			clear()
		end
	end)
end

-- ---- when: the camera coming up out of the water; getting out after a swim
local underFor, swimFor, leftWaterAt = 0, 0, nil
local function watchCharacter(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	swimFor, leftWaterAt = 0, nil
	humanoid.StateChanged:Connect(function(old, new)
		if old == Enum.HumanoidStateType.Swimming and new ~= Enum.HumanoidStateType.Swimming then
			leftWaterAt = os.clock()
		elseif new == Enum.HumanoidStateType.Swimming then
			leftWaterAt = nil
		end
	end)
end
player.CharacterAdded:Connect(watchCharacter)
if player.Character then
	task.spawn(watchCharacter, player.Character)
end

local wasUnder = false
RunService.Heartbeat:Connect(function(dt)
	local cam = workspace.CurrentCamera
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not cam or not humanoid or humanoid.Health <= 0 then
		underFor, swimFor, wasUnder = 0, 0, false
		return
	end
	-- (the camera breaking the surface; back under: gone at once)
	local under = depthAt(cam.CFrame.Position) > 0.05
	if under then
		underFor += dt
		if showing then
			clear()
		end
	elseif wasUnder then
		if underFor >= UNDER_MIN then
			splash(STRONG)
			swimFor = 0
		end
		underFor = 0
	end
	wasUnder = under
	-- (out of the water after a swim: swimming stopped a moment ago, and it hasn't started again)
	if humanoid:GetState() == Enum.HumanoidStateType.Swimming then
		swimFor += dt
	elseif leftWaterAt and os.clock() - leftWaterAt > 0.35 then
		-- (stopped swimming in the shallows: it waits till they've walked out onto dry land - not after a long while)
		local root = character:FindFirstChild("HumanoidRootPart")
		if root and depthAt(root.Position) == 0 then
			if swimFor >= SWIM_MIN then
				splash(LIGHT)
			end
			swimFor, leftWaterAt = 0, nil
		elseif os.clock() - leftWaterAt > 8 then
			swimFor, leftWaterAt = 0, nil
		end
	end
end)
